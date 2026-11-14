"""Balancing presets must change the real simulation, not only its diagrams."""
import math
from pathlib import Path
import random
import tempfile
import unittest

from minigames.LocustWar.balance import BalanceSettings, PARAMS, roll
from minigames.LocustWar.simulation import BattleConfig, Locust, Simulation


def fixed_settings(**changes):
    """Remove incidental action variance when isolating one balancing control."""
    settings = BalanceSettings()
    for key in PARAMS:
        if key.startswith("random."):
            settings.set(key, 0)
    for key, value in changes.items():
        settings.set(key, value)
    return settings


def battle(settings=None, kind="chicken", upgrades=None, apparatus=None):
    sim = Simulation(BattleConfig(rows=3, cols=3, locusts=12, seed=37,
                                  spawn_per_turn=2, max_turns=100),
                     [{"kind": kind, "lane": 0}], apparatus or [],
                     {kind: upgrades or {}}, balance=settings)
    unit = sim.units[0]
    # A clear corridor avoids confounding movement with plant-core routing.
    unit.x, unit.y, unit.status, unit.motion = 1., 1., "active", [(1., 1.)]
    return sim, unit


class BalancePresetTests(unittest.TestCase):
    def test_rejects_nonfinite_out_of_range_and_unknown_settings(self):
        key = "creature.chicken.speed"
        parameter = PARAMS[key]
        settings = BalanceSettings()
        original = settings.to_dict()
        for value in (float("nan"), float("inf"), -float("inf"), True, "4", None,
                      parameter.minimum - max(1, parameter.step),
                      parameter.maximum + max(1, parameter.step)):
            with self.subTest(value=value), self.assertRaises(ValueError):
                settings.set(key, value)
            self.assertEqual(settings.to_dict(), original)
        with self.assertRaises((ValueError, KeyError)):
            settings.set("creature.chickne.speed", 4)
        with self.assertRaises(ValueError):
            BalanceSettings({key: float("nan")})

    def test_clone_and_json_roundtrip_keep_independent_validated_values(self):
        settings = fixed_settings(**{"creature.chicken.speed": 9,
                                     "upgrade.speed.1": 1.8,
                                     "random.chicken.thirst_per_turn": 20})
        clone = settings.clone()
        clone.set("creature.chicken.speed", 2)
        self.assertEqual(settings.get("creature.chicken.speed"), 9)
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "nested" / "experiment.json"
            settings.save(path)
            loaded = BalanceSettings.load(path)
            self.assertEqual(loaded.to_dict(), settings.to_dict())
            loaded.set("creature.chicken.speed", 3)
            self.assertEqual(BalanceSettings.load(path).get("creature.chicken.speed"), 9)
            self.assertEqual(list(path.parent.glob("*.tmp")), [])

    def test_invalid_json_and_tuning_values_fail_to_load(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "experiment.json"
            settings = BalanceSettings()
            settings.save(path)
            good = path.read_text()
            for invalid in ("{", "[]", "null", '"not a preset"',
                            '{"creature.chicken.speed": NaN}',
                            '{"creature.chicken.speed": -1}',
                            '{"creature.chicken.speed": true}',
                            '{"creature.chicken.speed": "4"}',
                            '{"creature.chicken.speed": 4, "creature.chicken.speed": 5}',
                            '{"creature.chickne.speed": 4}'):
                path.write_text(invalid)
                with self.subTest(preset=invalid), self.assertRaises(ValueError):
                    BalanceSettings.load(path)
            path.write_text(good)
            self.assertEqual(BalanceSettings.load(path).to_dict(), settings.to_dict())

    def test_invalid_direct_values_edit_cannot_overwrite_a_saved_preset(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "experiment.json"
            settings = BalanceSettings()
            settings.save(path)
            original = path.read_text()
            settings.values["creature.chicken.speed"] = float("nan")
            with self.assertRaises(ValueError):
                settings.save(path)
            self.assertEqual(path.read_text(), original)
            self.assertEqual(list(path.parent.glob("*.tmp")), [])

    def test_simulation_and_result_capture_the_settings_at_battle_start(self):
        settings = fixed_settings(**{"creature.chicken.speed": 3})
        expected = settings.to_dict()
        sim, unit = battle(settings)
        starting_speed = sim._speed(unit)
        settings.set("creature.chicken.speed", 9)
        settings.set("base.speed", settings.get("base.speed") * 2)
        self.assertEqual(sim._speed(unit), starting_speed)
        later, later_unit = battle(settings)
        self.assertGreater(later._speed(later_unit), starting_speed)
        result = sim.run()
        self.assertEqual(result.balance_snapshot, expected)
        sim.balance.set("base.speed", sim.balance.get("base.speed") * 2)
        self.assertEqual(result.balance_snapshot, expected)

    def test_every_creature_and_apparatus_has_a_finite_preview(self):
        settings = BalanceSettings()
        kinds = ("guinea", "chicken", "duck", "starling", "meerkat", "dragon",
                 "robin", "lark", "bat", "locust")
        for kind in kinds:
            for metric in ("speed", "range", "intelligence", "consumption", "vision"):
                for tier in range(5 if kind not in ("locust", "robin", "lark", "bat") else 1):
                    with self.subTest(kind=kind, metric=metric, tier=tier):
                        preview = settings.preview(kind, metric, tier)
                        for key in ("value", "low", "high"):
                            self.assertTrue(math.isfinite(preview[key]))
                        self.assertLessEqual(preview["low"], preview["value"])
                        self.assertGreaterEqual(preview["high"], preview["value"])
        for kind, levels in (("water", 5), ("catapult", 5), ("caller", 10)):
            for level in range(1, levels + 1):
                with self.subTest(apparatus=kind, level=level):
                    self.assertTrue(settings.apparatus_preview(kind, level))


class RandomizationTests(unittest.TestCase):
    def test_percentage_rolls_are_bounded_seeded_and_not_constant(self):
        first = random.Random(91)
        second = random.Random(91)
        values = [roll(10, 20, first) for _ in range(200)]
        self.assertEqual(values, [roll(10, 20, second) for _ in range(200)])
        self.assertTrue(all(8 <= value <= 12 for value in values))
        self.assertLess(min(values), 9)
        self.assertGreater(max(values), 11)
        self.assertEqual(roll(0, 20, first), 0)

    def test_zero_percent_is_fixed_and_does_not_consume_seeded_randomness(self):
        rng = random.Random(91)
        state = rng.getstate()
        self.assertEqual([roll(10, 0, rng) for _ in range(20)], [10] * 20)
        self.assertEqual(rng.getstate(), state)

    def test_thirst_randomizer_changes_actual_per_turn_increments(self):
        settings = fixed_settings(**{"creature.chicken.thirst_per_turn": 10,
                                     "random.chicken.thirst_per_turn": 20})
        sim, unit = battle(settings)
        increments = []
        for _ in range(100):
            unit.thirst = 0
            sim._predator_turn(unit)
            increments.append(unit.thirst)
        self.assertTrue(all(8 <= value <= 12 for value in increments))
        self.assertLess(min(increments), 9)
        self.assertGreater(max(increments), 11)
        settings.set("random.chicken.thirst_per_turn", 0)
        fixed, fixed_unit = battle(settings)
        fixed._predator_turn(fixed_unit)
        self.assertEqual(fixed_unit.thirst, 10)

    def test_custom_randomizers_reproduce_a_complete_seeded_battle(self):
        settings = fixed_settings(**{"random.chicken.speed": 35,
                                     "random.chicken.thirst_per_turn": 20,
                                     "random.locust.speed": 45})
        first, _ = battle(settings)
        second, _ = battle(settings)
        first_result, second_result = first.run(), second.run()
        self.assertEqual(first_result.frames, second_result.frames)
        self.assertEqual(first_result.balance_snapshot, settings.to_dict())


class ActualBehaviorTests(unittest.TestCase):
    def movement(self, settings, upgrades=None):
        sim, unit = battle(settings, upgrades=upgrades)
        sim.locusts = {0: Locust(0, 2.5, 1)}
        sim._predator_turn(unit)
        return math.dist((1, 1), (unit.x, unit.y)), sim, unit

    def test_speed_stat_conversion_and_upgrade_multiplier_move_the_animal(self):
        base = fixed_settings()
        distance, _, _ = self.movement(base)
        faster = base.clone()
        faster.set("creature.chicken.speed", base.get("creature.chicken.speed") * 2)
        fast_distance, _, _ = self.movement(faster)
        self.assertAlmostEqual(fast_distance, distance * 2)
        faster.set("base.speed", base.get("base.speed") * 2)
        converted_distance, _, _ = self.movement(faster)
        self.assertAlmostEqual(converted_distance, distance * 4)
        base.set("upgrade.speed.1", 1.8)
        upgraded_distance, _, _ = self.movement(base, {"speed": 1})
        self.assertAlmostEqual(upgraded_distance, distance * 1.8)
        self.assertAlmostEqual(upgraded_distance, base.preview("chicken", "speed", 1)["value"])

    def test_attack_quantity_controls_real_kills_and_respects_capacity(self):
        for quantity in (1, 4):
            with self.subTest(quantity=quantity):
                settings = fixed_settings(**{"creature.duck.consumption": quantity})
                sim, unit = battle(settings, "duck")
                sim.locusts = {i: Locust(i, 1 + i * .01, 1) for i in range(8)}
                sim._attack(unit)
                self.assertEqual(sim.eaten, quantity)
                unit.fullness = sim._capacity(unit) - 1
                sim._attack(unit)
                self.assertEqual(sim.eaten, quantity + 1)
                self.assertEqual(unit.fullness, sim._capacity(unit))

    def test_attack_area_changes_whether_distant_prey_are_consumed(self):
        for area, expected in ((.5, 0), (2, 1)):
            with self.subTest(area=area):
                settings = fixed_settings(**{"creature.duck.attack_area": area})
                sim, unit = battle(settings, "duck")
                sim.locusts = {0: Locust(0, 1.6, 1)}
                sim._attack(unit)
                self.assertEqual(sim.eaten, expected)

    def test_vision_edits_change_which_live_targets_can_be_seen(self):
        short, long = fixed_settings(), fixed_settings(**{"creature.chicken.vision": 8})
        for settings, expected in ((short, [0]), (long, [0, 1])):
            sim, unit = battle(settings)
            unit.facing = (1, 0)
            sim.locusts = {0: Locust(0, 1.5, 1), 1: Locust(1, 3.5, 1),
                           2: Locust(2, .5, 1)}
            self.assertEqual([locust.id for locust in sim._visible(unit)], expected)

    def test_reserve_creatures_use_their_own_edited_stats(self):
        settings = fixed_settings(**{"creature.robin.speed": 2})
        slow, _ = battle(settings)
        robin = slow._add_unit("robin", 1., 1., 1)
        slow.locusts = {0: Locust(0, 2.5, 1)}
        slow._predator_turn(robin)
        slow_distance = robin.x - 1
        settings.set("creature.robin.speed", 8)
        fast, _ = battle(settings)
        robin = fast._add_unit("robin", 1., 1., 1)
        fast.locusts = {0: Locust(0, 2.5, 1)}
        fast._predator_turn(robin)
        self.assertAlmostEqual(robin.x - 1, slow_distance * 4)

    def test_retreat_and_poop_pause_controls_change_time_until_active(self):
        durations = []
        for retreat, pause in ((1, 1), (3, 2)):
            settings = fixed_settings(**{"creature.chicken.poop_turns": retreat,
                                         "creature.chicken.poop_pause": pause})
            sim, unit = battle(settings)
            unit.fullness = sim._capacity(unit)
            turns = 0
            while unit.fullness and turns < 20:
                sim._predator_turn(unit)
                turns += 1
            self.assertEqual(unit.status, "active")
            self.assertEqual(turns, retreat + pause)
            durations.append(turns)
        self.assertGreater(durations[1], durations[0])

    def test_locust_speed_and_feeding_duration_change_real_crop_damage(self):
        distances = []
        for speed in (.05, .2):
            settings = fixed_settings(**{"creature.locust.speed": speed})
            sim, _ = battle(settings)
            locust = Locust(0, 3.4, 1)
            sim.locusts = {0: locust}
            sim._locust_turn(locust)
            distances.append(math.dist((3.4, 1), (locust.x, locust.y)))
        self.assertGreater(distances[1], distances[0] * 2)
        settings = fixed_settings(**{"creature.locust.feeding_turns": 3})
        sim, _ = battle(settings)
        plant = sim.plants[0]
        x, y = sim._leaf_position(plant, 0)
        locust = Locust(0, x, y)
        sim.locusts = {0: locust}
        sim._locust_turn(locust)
        self.assertEqual(locust.leaf, (0, 0))
        for _ in range(2):
            sim._locust_turn(locust)
            self.assertEqual(plant.leaves[0], 3)
        sim._locust_turn(locust)
        self.assertLess(plant.leaves[0], 3)

    def test_personal_and_water_tier_drink_times_change_stationary_turns(self):
        for changes, expected in (({}, 3),
                                  ({"creature.chicken.drink_turns": 6}, 6),
                                  ({"water.1.drink_turns": 6}, 6)):
            with self.subTest(changes=changes):
                sim, unit = battle(fixed_settings(**changes))
                unit.thirst = 70
                sim._begin_drink(unit, 1)
                self.assertEqual(unit.timer, expected)
                for _ in range(expected - 1):
                    sim._predator_turn(unit)
                    self.assertEqual(unit.status, "drinking")
                sim._predator_turn(unit)
                self.assertEqual(unit.status, "active")
                self.assertEqual(unit.thirst, 0)

    def test_turret_range_control_changes_remote_watering_to_walking(self):
        for fraction, remote in ((.1, False), (.5, True)):
            with self.subTest(range_fraction=fraction):
                settings = fixed_settings(**{"water.4.range_fraction": fraction})
                sim, unit = battle(settings)
                unit.status = "fetching water"
                unit.water_target = {"kind": "water", "level": 4, "x": 0., "y": 1.}
                sim._fetch_water(unit)
                self.assertEqual(unit.status == "drinking", remote)
                if remote:
                    self.assertEqual((unit.x, unit.y), (1, 1))
                    self.assertTrue(any(effect["kind"] == "water_jet" for effect in sim.effects))
                else:
                    self.assertLess(unit.x, 1)

    def test_catapult_distance_control_changes_the_real_landing_point(self):
        distances = []
        for fraction in (.1, .5):
            settings = fixed_settings(**{"catapult.1.distance_fraction": fraction,
                                         "catapult.1.distance_random_min": 1,
                                         "catapult.1.distance_random_max": 1,
                                         "catapult.1.angle_error": 0})
            sim, unit = battle(settings)
            unit.x, unit.y, unit.motion = 0., 1., [(0., 1.)]
            sim._launch(unit, {"kind": "catapult", "level": 1, "x": 0., "y": 1.})
            distances.append(unit.x)
            self.assertAlmostEqual(unit.y, 1)
        self.assertAlmostEqual(distances[1], distances[0] * 5)

    def test_caller_probability_and_flock_controls_change_actual_flypasts(self):
        for chance, expected in ((0, 0), (1, 3)):
            settings = fixed_settings(**{"caller.1.chance": chance,
                                         "caller.1.flock": 3,
                                         "caller.1.reserve_chance": 0})
            sim, _ = battle(settings, apparatus=[{"kind": "caller", "level": 1,
                                                  "x": -.25, "y": 1.}])
            sim.locusts = {0: Locust(0, 2, 1)}
            sim._apparatus_turn()
            sweeps = [effect for effect in sim.effects if effect["kind"] == "sweep"]
            self.assertEqual(len(sweeps), expected)

    def test_special_quantity_and_area_controls_change_scratch_storm(self):
        for quantity, radius, expected in ((1, 2, 1), (4, .2, 1), (4, 2, 4)):
            with self.subTest(quantity=quantity, radius=radius):
                settings = fixed_settings(**{"specials.chicken.0.quantity_base": quantity,
                                             "specials.chicken.0.quantity_per_tier": 0,
                                             "specials.chicken.0.radius_multiplier": radius})
                # Preview tier one includes tier-one stat branches as well as
                # the first special tier; use the same upgrade combination.
                sim, unit = battle(settings, upgrades={"speed": 1, "appetite": 1,
                                                       "awareness": 1,
                                                       "specials": [1, 0, 0]})
                unit.charges[0] = 1
                sim.locusts = {i: Locust(i, x, 1) for i, x in enumerate((1.1, 1.2, 1.4, 1.6))}
                self.assertTrue(sim._special_turn(unit, list(sim.locusts.values()), sim.locusts[0], [1]))
                self.assertEqual(sim.eaten, expected)
                effect = next(effect for effect in sim.effects if effect["kind"] == "skill")
                self.assertAlmostEqual(effect["radius"], settings.preview("chicken", "special_0", 1)["radius"])

    def test_chain_length_controls_the_number_of_actual_darting_stops(self):
        for length in (1, 4):
            with self.subTest(chain_length=length):
                settings = fixed_settings(**{"specials.starling.0.chain_base": length,
                                             "specials.starling.0.chain_per_tier": 0,
                                             "specials.starling.0.continue_chance": 1,
                                             "specials.starling.0.decay_base": 1,
                                             "specials.starling.0.decay_per_tier": 0})
                sim, unit = battle(settings, "starling", {"specials": [1, 0]})
                unit.charges[0] = 1
                sim.locusts = {i: Locust(i, 1.1 + i * .1, 1) for i in range(6)}
                self.assertTrue(sim._special_turn(unit, list(sim.locusts.values()), sim.locusts[0], [1]))
                self.assertEqual(sim.eaten, length)
                self.assertAlmostEqual(unit.x, 1 + length * .1)
                self.assertTrue(unit.rapid)


if __name__ == "__main__":
    unittest.main()
