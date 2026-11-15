"""Combat boundaries must survive upgrades, random rolls and many group callers."""
import unittest
from unittest.mock import patch

from minigames.LocustWar.balance import BalanceSettings
from minigames.LocustWar.simulation import BattleConfig, Locust, Simulation


class LiveBalanceTests(unittest.TestCase):
    def battle(self, kind, count=1, settings=None):
        upgrades = {kind: dict(speed=3, appetite=3, awareness=3, machine=True)}
        sim = Simulation(BattleConfig(rows=3, cols=3, locusts=50, seed=17),
            [dict(kind=kind, row=i // 2, lane=i % 2) for i in range(count)],
            [], upgrades, balance=settings, record_replay=False)
        for unit in sim.units:
            unit.x, unit.y, unit.status, unit.facing = 1., 1., "active", (1., 0.)
        sim.locusts = {i: Locust(i, 1.05 + i*.002, 1.) for i in range(50)}
        return sim

    def test_single_target_ordinary_attacks_survive_extreme_balancing_rolls(self):
        for kind in ("chicken", "starling"):
            settings = BalanceSettings({f"creature.{kind}.consumption": 100,
                                       f"random.{kind}.consumption": 100,
                                       "upgrade.appetite.3": 20, "upgrade.machine": 20})
            for seed in range(10):
                sim = self.battle(kind, settings=settings)
                sim.rng.seed(seed)
                self.assertEqual(sim._attack(sim.units[0]), 1)
            preview = settings.preview(kind, "consumption", 4)
            self.assertEqual((preview["value"], preview["low"], preview["high"]), (1, 0, 1))

    def test_special_bursts_and_area_animals_keep_multiple_targets(self):
        sim = self.battle("chicken")
        self.assertEqual(sim._attack(sim.units[0], radius=1, quantity=4), 4)
        for kind in ("guinea", "duck", "meerkat", "dragon"):
            sim = self.battle(kind)
            self.assertGreater(sim._attack(sim.units[0]), 1, kind)

    def test_each_ally_receives_only_one_group_activation_per_turn(self):
        for kind, tiers in (("guinea", [0, 1, 0]), ("meerkat", [0, 1])):
            with self.subTest(kind=kind):
                sim = self.battle(kind, count=3)
                target = sim.locusts[0]
                for unit in sim.units:
                    unit.charges[1] = 1.
                with patch.object(sim, "_move"), patch.object(sim, "_attack") as attack:
                    self.assertTrue(sim._special_turn(sim.units[0], [target], target, tiers))
                    self.assertEqual(attack.call_count, 3)
                    for unit in sim.units[1:]:
                        self.assertFalse(sim._special_turn(unit, [target], target, tiers))
                        self.assertEqual(unit.charges[1], 1.)  # No charge wasted.
                    self.assertEqual(attack.call_count, 3)
                    sim.turn += 1
                    self.assertTrue(sim._special_turn(sim.units[1], [target], target, tiers))
                    self.assertEqual(attack.call_count, 6)


if __name__ == "__main__":
    unittest.main()
