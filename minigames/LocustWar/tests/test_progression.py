"""Persistence and economy tests use isolated temporary profiles only."""
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from minigames.LocustWar.balance import BalanceSettings
from minigames.LocustWar.catalog import APPARATUS, UNITS
from minigames.LocustWar.progression import Profile, campaign_config
from minigames.LocustWar.simulation import BattleConfig


class ProfileTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.path = Path(self.temporary.name) / "progress" / "profile.json"
        self.profile = Profile(self.path)

    def fund(self):
        self.profile.manure = 100_000

    def test_new_profile_does_not_write_until_needed(self):
        self.assertFalse(self.path.exists())
        self.assertEqual(self.profile.unlocked, ["guinea", "chicken"])
        self.assertEqual(self.profile.campaign_level, 1)

    def test_unlock_is_paid_once_and_survives_restart(self):
        self.fund()
        cost = self.profile.unlock_cost("duck")
        old_balance = self.profile.manure
        self.assertTrue(self.profile.unlock("duck"))
        self.assertEqual(self.profile.manure, old_balance - cost)
        self.assertFalse(self.profile.unlock("duck"))
        reloaded = Profile(self.path)
        self.assertIn("duck", reloaded.unlocked)
        self.assertEqual(reloaded.manure, self.profile.manure)

    def test_cannot_purchase_with_insufficient_manure_or_upgrade_locked_units(self):
        self.profile.manure = 0
        self.assertFalse(self.profile.unlock("duck"))
        self.assertFalse(self.profile.upgrade_unit("chicken", "speed"))
        self.assertFalse(self.profile.upgrade_unit("duck", "speed"))
        self.assertFalse(self.path.exists())

    def test_eating_machine_requires_all_three_maxed_channels(self):
        self.fund()
        self.assertIsNone(self.profile.upgrade_cost("chicken", "machine"))
        self.assertFalse(self.profile.upgrade_unit("chicken", "machine"))
        for channel in ("speed", "appetite", "awareness"):
            for expected_level in (1, 2, 3):
                self.assertTrue(self.profile.upgrade_unit("chicken", channel))
                self.assertEqual(self.profile.upgrades["chicken"][channel], expected_level)
            self.assertFalse(self.profile.upgrade_unit("chicken", channel))
        self.assertIsNotNone(self.profile.upgrade_cost("chicken", "machine"))
        self.assertTrue(self.profile.upgrade_unit("chicken", "machine"))
        self.assertTrue(Profile(self.path).upgrades["chicken"]["machine"])
        self.assertFalse(self.profile.upgrade_unit("chicken", "machine"))

    def test_special_and_recovery_channels_stop_at_their_caps(self):
        self.fund()
        for channel, cap in (("special_0", 3), ("poop", 2), ("drink", 2)):
            for _ in range(cap):
                self.assertTrue(self.profile.upgrade_unit("guinea", channel))
            self.assertIsNone(self.profile.upgrade_cost("guinea", channel))
            self.assertFalse(self.profile.upgrade_unit("guinea", channel))
        self.assertIsNone(self.profile.upgrade_cost("chicken", "special_99"))

    def test_apparatus_caps_match_all_authored_levels(self):
        self.fund()
        for kind, data in APPARATUS.items():
            for _ in range(1, data["max_level"]):
                self.assertTrue(self.profile.upgrade_apparatus(kind))
            self.assertEqual(self.profile.apparatus_levels[kind], data["max_level"])
            self.assertFalse(self.profile.upgrade_apparatus(kind))
        self.assertEqual(Profile(self.path).apparatus_levels, self.profile.apparatus_levels)

    def test_reward_is_idempotent_after_restart(self):
        result = {"eaten": 27, "plants_remaining": 3, "victory": True}
        earned = self.profile.award(result, "campaign", 1, "battle-a")
        self.assertEqual(earned, 33)
        self.assertEqual(self.profile.campaign_level, 2)
        reloaded = Profile(self.path)
        balance = reloaded.manure
        self.assertEqual(reloaded.award(result, "campaign", 1, "battle-a"), 0)
        self.assertEqual(reloaded.manure, balance)
        self.assertEqual(reloaded.campaign_level, 2)

    def test_sandbox_defeat_and_old_campaign_levels_do_not_advance_campaign(self):
        win = {"eaten": 10, "plants_remaining": 2, "victory": True}
        defeat = {"eaten": 3, "plants_remaining": 0, "victory": False}
        self.assertEqual(self.profile.award(win, "sandbox", 1, "sandbox"), 14)
        self.assertEqual(self.profile.campaign_level, 1)
        self.assertEqual(self.profile.award(defeat, "campaign", 1, "defeat"), 3)
        self.assertEqual(self.profile.campaign_level, 1)
        self.profile.award(win, "campaign", 1, "first-win")
        self.profile.award(win, "campaign", 1, "old-level")
        self.assertEqual(self.profile.campaign_level, 2)

    def test_invalid_json_is_preserved_before_defaults_are_used(self):
        self.path.parent.mkdir()
        self.path.write_text("{broken profile", encoding="utf-8")
        loaded = Profile(self.path)
        self.assertEqual(loaded.campaign_level, 1)
        self.assertIsNotNone(loaded.last_error)
        backups = list(self.path.parent.glob("profile.json.corrupt-*"))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].read_bytes(), self.path.read_bytes())

    def test_non_utf8_profile_is_treated_as_corruption(self):
        self.path.parent.mkdir()
        self.path.write_bytes(b"\xff\xfeinvalid")
        loaded = Profile(self.path)
        self.assertIsNotNone(loaded.last_error)
        self.assertEqual(loaded.campaign_level, 1)
        self.assertEqual(len(list(self.path.parent.glob("profile.json.corrupt-*"))), 1)

    def test_loaded_values_are_sanitized_and_machine_gate_still_applies(self):
        self.path.parent.mkdir()
        self.path.write_text(json.dumps({
            "manure": -500, "campaign_level": -2,
            "unlocked": ["dragon", "unknown"],
            "upgrades": {"chicken": {"speed": 999, "appetite": -5, "awareness": 1,
                                         "machine": True, "specials": [99, -1, "bad"]}},
            "apparatus_levels": {"water": 999, "caller": -2},
        }), encoding="utf-8")
        loaded = Profile(self.path)
        self.assertEqual(loaded.manure, 0)
        self.assertEqual(loaded.campaign_level, 1)
        self.assertNotIn("unknown", loaded.unlocked)
        self.assertEqual(loaded.upgrades["chicken"]["speed"], 3)
        self.assertFalse(loaded.upgrades["chicken"]["machine"])
        self.assertEqual(loaded.upgrades["chicken"]["specials"], [3, 0, 0])
        self.assertEqual(loaded.apparatus_levels["water"], 5)
        self.assertEqual(loaded.apparatus_levels["caller"], 1)

    def test_failed_atomic_replace_rolls_back_purchase(self):
        self.fund()
        self.assertTrue(self.profile.save())
        before = self.path.read_bytes()
        balance = self.profile.manure
        with patch("minigames.LocustWar.progression.os.replace", side_effect=OSError("disk unavailable")):
            self.assertFalse(self.profile.unlock("duck"))
        self.assertNotIn("duck", self.profile.unlocked)
        self.assertEqual(self.profile.manure, balance)
        self.assertEqual(self.path.read_bytes(), before)
        self.assertIn("disk unavailable", self.profile.last_error)
        self.assertEqual(list(self.path.parent.glob("*.tmp")), [])

    def test_training_is_paid_once_and_new_species_inherit_it(self):
        self.assertTrue(self.profile.upgrade_training("speed"))
        self.assertEqual(self.profile.manure, 65)
        self.assertEqual(self.profile.training_cost("speed"), 75)
        self.assertTrue(all(u["speed"] == 1 for u in self.profile.effective_upgrades().values()))
        self.fund()
        self.assertTrue(self.profile.unlock("duck"))
        self.assertEqual(self.profile.upgrades["duck"]["speed"], 1)
        self.assertTrue(self.profile.upgrade_unit("duck", "special_0"))
        self.assertEqual(self.profile.upgrades["chicken"]["specials"][0], 0)
        snapshot = self.profile.effective_upgrades()
        snapshot["duck"]["speed"] = 3
        self.assertEqual(self.profile.training["speed"], 1)
        reloaded = Profile(self.path)
        self.assertEqual(reloaded.training, self.profile.training)
        self.assertEqual(reloaded.effective_upgrades(), self.profile.effective_upgrades())

    def test_legacy_save_migrates_highest_tiers_and_refunds_duplicates_once(self):
        self.path.parent.mkdir()
        original = json.dumps({"version": 1, "manure": 17, "campaign_level": 7,
            "unlocked": ["guinea", "chicken", "duck"], "rewarded_runs": ["old-round"],
            "apparatus_levels": {"water": 4},
            "upgrades": {"chicken": {"speed": 2, "appetite": 1, "specials": [2, 1, 0], "drink": 1},
                         "duck": {"speed": 1, "poop": 2}}}).encode()
        self.path.write_bytes(original)
        loaded = Profile(self.path)
        self.assertIsNone(loaded.last_error)
        self.assertEqual(loaded.manure, 52)  # Duplicate Speed I refunded.
        self.assertEqual(loaded.training, dict(speed=2, appetite=1, awareness=0, machine=False))
        self.assertTrue(all(u["speed"] == 2 for u in loaded.effective_upgrades().values()))
        self.assertEqual(loaded.campaign_level, 7)
        self.assertEqual(loaded.rewarded_runs, ["old-round"])
        self.assertIn("duck", loaded.unlocked)
        self.assertEqual(loaded.apparatus_levels["water"], 4)
        self.assertEqual(loaded.upgrades["chicken"]["specials"], [2, 1, 0])
        self.assertEqual(loaded.upgrades["chicken"]["drink"], 1)
        self.assertEqual(loaded.upgrades["duck"]["poop"], 2)
        self.assertEqual(loaded.migration_backup.read_bytes(), original)
        self.assertEqual(json.loads(self.path.read_text())["version"], 2)
        self.assertEqual(Profile(self.path).manure, 52)
        self.assertEqual(len(list(self.path.parent.glob("*.pre-shared-training-*"))), 1)

    def test_legacy_duplicate_capstones_refund_and_survive_failed_migration(self):
        self.path.parent.mkdir()
        trained = dict(speed=3, appetite=3, awareness=3, machine=True)
        original = json.dumps({"manure": 5, "upgrades": {"chicken": trained, "guinea": trained}}).encode()
        self.path.write_bytes(original)
        with patch("minigames.LocustWar.progression.os.replace", side_effect=OSError("read-only disk")):
            loaded = Profile(self.path)
        self.assertIsNotNone(loaded.last_error)
        self.assertEqual(self.path.read_bytes(), original)
        self.assertEqual(loaded.migration_backup.read_bytes(), original)
        self.assertEqual(loaded.manure, 1235)  # 780 duplicate branches + 450 capstone.
        self.assertTrue(loaded.training["machine"])
        self.assertTrue(loaded.save())
        self.assertEqual(Profile(self.path).manure, 1235)

    def test_shared_purchase_rolls_back_every_species_when_save_fails(self):
        self.assertTrue(self.profile.save())
        original = self.profile._state()
        content = self.path.read_bytes()
        with patch("minigames.LocustWar.progression.os.replace", side_effect=OSError("full disk")):
            self.assertFalse(self.profile.upgrade_training("appetite"))
        self.assertEqual(self.profile._state(), original)
        self.assertEqual(self.path.read_bytes(), content)

    def test_new_game_resets_progress_and_balance_and_persists_after_restart(self):
        self.fund()
        self.profile.campaign_level = 8
        self.profile.rewarded_runs = ["last-win"]
        self.assertTrue(self.profile.unlock("duck"))
        self.assertTrue(self.profile.upgrade_training("speed"))
        self.assertTrue(self.profile.upgrade_unit("duck", "special_0"))
        self.assertTrue(self.profile.upgrade_apparatus("water"))
        balance_path = self.path.with_suffix(".balance.json")
        BalanceSettings({"creature.chicken.speed": 12}).save(balance_path)
        self.assertTrue(self.profile.reset(balance_path))
        fresh = Profile(Path(self.temporary.name) / "unwritten.json")
        self.assertEqual(Profile(self.path)._state(), fresh._state())
        self.assertEqual(self.profile._state(), fresh._state())
        self.assertEqual(BalanceSettings.load(balance_path).to_dict(), BalanceSettings().to_dict())
        self.assertEqual(list(self.path.parent.glob("*.tmp")), [])

    def test_new_game_restores_both_files_if_second_write_fails(self):
        self.fund()
        self.assertTrue(self.profile.upgrade_training("speed"))
        balance_path = self.path.with_suffix(".balance.json")
        BalanceSettings({"creature.chicken.speed": 12}).save(balance_path)
        original = self.profile._state()
        files = {p: p.read_bytes() for p in (self.path, balance_path)}
        import os
        replace = os.replace
        def fail_balance(source, target):
            if Path(target) == balance_path:
                raise OSError("balance file locked")
            return replace(source, target)
        with patch("minigames.LocustWar.progression.os.replace", side_effect=fail_balance):
            self.assertFalse(self.profile.reset(balance_path))
        self.assertEqual(self.profile._state(), original)
        for path, content in files.items():
            self.assertEqual(path.read_bytes(), content)
        self.assertIn("balance file locked", self.profile.last_error)
        self.assertEqual(list(self.path.parent.glob("*.tmp")), [])


class CampaignTests(unittest.TestCase):
    def test_campaign_continues_scaling_beyond_board_size_cap(self):
        first, middle, late = (campaign_config(level) for level in (1, 12, 40))
        self.assertEqual((first["rows"], first["cols"]), (6, 6))
        self.assertLess(first["locusts"], middle["locusts"])
        self.assertLess(middle["locusts"], late["locusts"])
        self.assertLess(first["budget"], late["budget"])
        self.assertLessEqual(late["rows"], 10)
        self.assertLessEqual(late["cols"], 10)

    def test_late_campaign_stays_playable_at_engine_limits(self):
        for level in (46, 100, 1_000_000):
            with self.subTest(level=level):
                settings = campaign_config(level)
                config = BattleConfig(**{key: value for key, value in settings.items()
                                        if key != "budget"})
                self.assertLessEqual(config.locusts, 10_000)
        earlier, later = campaign_config(120), campaign_config(150)
        self.assertEqual(earlier["locusts"], later["locusts"])
        self.assertEqual(earlier["budget"], later["budget"])
        self.assertGreater(later["spawn_per_turn"], earlier["spawn_per_turn"])

    def test_opening_curve_matches_the_reviewed_pressure_table(self):
        curve_path = Path(__file__).resolve().parents[1] / "balance_reports" / "cone_study" / "proposed_curve.json"
        for level, expected in json.loads(curve_path.read_text()).items():
            self.assertEqual(campaign_config(int(level)), expected)


if __name__ == "__main__":
    unittest.main()
