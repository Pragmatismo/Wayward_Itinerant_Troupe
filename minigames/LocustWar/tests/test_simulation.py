"""Determinism, replay, and resource invariants for autonomous battles."""
import unittest
from unittest.mock import patch

from minigames.LocustWar.simulation import BattleConfig, Locust, Simulation


def defenders():
    return [
        {"kind": "guinea", "row": 0, "lane": 0},
        {"kind": "chicken", "row": 1, "lane": 1},
        {"kind": "chicken", "row": 2, "lane": 2},
    ]


class BattleTests(unittest.TestCase):
    def small_battle(self, seed=17):
        return Simulation(BattleConfig(rows=3, cols=3, locusts=24, seed=seed,
                                      spawn_per_turn=2, max_turns=500),
                          defenders(), [], {}).run()

    def test_seed_and_plan_reproduce_the_complete_replay(self):
        first, second = self.small_battle(), self.small_battle()
        self.assertEqual(first.frames, second.frames)
        self.assertEqual((first.turns, first.eaten, first.plants_remaining, first.victory),
                         (second.turns, second.eaten, second.plants_remaining, second.victory))

    def test_every_replay_frame_conserves_the_wave_and_has_bounded_states(self):
        result = self.small_battle()
        self.assertTrue(result.frames)
        previous_turn = -1
        previous_eaten = 0
        previous_spawned = 0
        for frame in result.frames:
            with self.subTest(turn=frame["turn"]):
                self.assertGreater(frame["turn"], previous_turn)
                self.assertGreaterEqual(frame["eaten"], previous_eaten)
                self.assertGreaterEqual(frame["spawned"], previous_spawned)
                self.assertLessEqual(frame["spawned"], 24)
                self.assertEqual(len(frame["locusts"]) + frame["eaten"], frame["spawned"])
                ids = [locust["id"] for locust in frame["locusts"]]
                self.assertEqual(len(ids), len(set(ids)))
                self.assertEqual(len(frame["plants"]), 9)
                for plant in frame["plants"]:
                    self.assertEqual(len(plant["leaves"]), 24)
                    self.assertTrue(all(state in (0, 1, 2, 3) for state in plant["leaves"]))
                for unit in frame["units"]:
                    for key in ("thirst_ratio", "fullness_ratio", "charge1", "charge2"):
                        self.assertGreaterEqual(unit[key], 0)
                        self.assertLessEqual(unit[key], 1)
                previous_turn, previous_eaten, previous_spawned = (
                    frame["turn"], frame["eaten"], frame["spawned"])
        self.assertEqual(result.frames[-1]["eaten"], result.eaten)
        if result.victory:
            self.assertEqual(result.eaten, 24)
            self.assertEqual(result.frames[-1]["locusts"], [])

    def test_deadline_is_a_real_defeat_without_fabricating_kills(self):
        result = Simulation(BattleConfig(rows=3, cols=3, locusts=100, seed=8,
                                         spawn_per_turn=2, max_turns=8),
                            [{"kind": "chicken", "row": 2, "lane": 0}], [], {}).run()
        self.assertFalse(result.victory)
        self.assertEqual(result.eaten, 0)
        self.assertLessEqual(result.turns, 8)
        self.assertTrue(result.reason)
        self.assertGreater(len(result.frames[-1]["locusts"]), 0)

    def test_invalid_wave_and_field_sizes_fail_with_clear_errors(self):
        for changes in ({"locusts": 0}, {"rows": 1}, {"cols": 17},
                        {"spawn_per_turn": 0}, {"max_turns": 0}):
            with self.subTest(config=changes), self.assertRaises(ValueError):
                BattleConfig(**changes)

    def test_three_release_rows_join_on_turns_one_five_and_ten(self):
        simulation = Simulation(BattleConfig(rows=3, cols=3, locusts=1, max_turns=12),
                                defenders(), [], {})
        for turn in range(1, 11):
            simulation.turn = turn
            simulation._step()
            for unit, release in zip(simulation.units, (1, 5, 10)):
                with self.subTest(turn=turn, release=release):
                    self.assertEqual(unit.status == "waiting", turn < release)
                    if turn < release:
                        self.assertEqual(unit.thirst, 0)


class FeedingTests(unittest.TestCase):
    def setUp(self):
        self.simulation = Simulation(BattleConfig(rows=3, cols=3, locusts=1), [], [], {})
        self.plant = self.simulation.plants[0]

    def add_locust_at_leaf(self, identity=0, index=0):
        x, y = self.simulation._leaf_position(self.plant, index)
        locust = Locust(identity, x, y)
        self.simulation.locusts[identity] = locust
        return locust

    def test_leaf_is_reserved_for_a_full_turn_before_bite_then_vacated(self):
        locust = self.add_locust_at_leaf()
        self.simulation._locust_turn(locust)
        self.assertEqual(locust.leaf, (0, 0))
        self.assertEqual(self.plant.leaves[0], 3)
        self.simulation._locust_turn(locust)
        self.assertEqual(self.plant.leaves[0], 2)
        self.assertNotEqual(locust.leaf, (0, 0))
        self.assertNotIn((0, 0), self.simulation._occupancy)

    def test_two_locusts_cannot_reserve_the_same_leaf(self):
        first, second = self.add_locust_at_leaf(0), self.add_locust_at_leaf(1)
        self.simulation._locust_turn(first)
        self.simulation._locust_turn(second)
        occupied = [locust.leaf for locust in (first, second) if locust.leaf is not None]
        self.assertEqual(len(occupied), len(set(occupied)))
        self.assertEqual(self.simulation._occupancy[(0, 0)], first.id)

    def test_stalk_only_becomes_edible_after_last_leaf_and_takes_a_full_turn(self):
        self.plant.leaves = [0] * 24
        locust = Locust(0, self.plant.x, self.plant.y)
        self.simulation.locusts[0] = locust
        self.simulation._locust_turn(locust)
        self.assertEqual(locust.leaf, (0, 24))
        self.assertTrue(self.plant.stalk)
        self.simulation._locust_turn(locust)
        self.assertFalse(self.plant.stalk)
        self.assertNotEqual(locust.leaf, (0, 24))

    def test_wing_interruption_cancels_that_turns_bite(self):
        locust = self.add_locust_at_leaf()
        self.simulation._locust_turn(locust)
        locust.interrupted = True
        self.simulation._locust_turn(locust)
        self.assertEqual(self.plant.leaves[0], 3)
        self.assertFalse(locust.interrupted)


class PredatorStateTests(unittest.TestCase):
    def make_unit(self, upgrades=None):
        simulation = Simulation(BattleConfig(rows=3, cols=3, locusts=1),
                                [{"kind": "chicken", "row": 0, "lane": 1}], [],
                                {"chicken": upgrades or {}})
        unit = simulation.units[0]
        unit.status = "active"
        unit.x, unit.y = 2.5, 1.5
        return simulation, unit

    def test_full_bird_retreats_then_spends_one_turn_pooping(self):
        simulation, unit = self.make_unit()
        initial_plants = [plant.leaves[:] for plant in simulation.plants]
        unit.fullness = simulation._capacity(unit)
        initial_x = unit.x
        for expected_status in ("retreating", "retreating", "pooping", "active"):
            simulation._predator_turn(unit)
            self.assertEqual(unit.status, expected_status)
        self.assertLess(unit.x, initial_x)
        self.assertEqual(unit.fullness, 0)
        self.assertTrue(any(effect["kind"] == "poop" for effect in simulation.effects))
        self.assertEqual([plant.leaves for plant in simulation.plants], initial_plants)

    def test_poop_upgrade_shortens_retreat(self):
        simulation, unit = self.make_unit({"poop": 2})
        unit.fullness = simulation._capacity(unit)
        simulation._predator_turn(unit)
        self.assertEqual(unit.status, "pooping")
        simulation._predator_turn(unit)
        self.assertEqual(unit.status, "active")
        self.assertEqual(unit.fullness, 0)

    def test_water_tiers_and_drink_upgrade_reduce_stationary_drinking(self):
        for source_level, drink_upgrade, duration in ((1, 0, 3), (2, 0, 2),
                                                       (3, 0, 1), (1, 2, 1)):
            with self.subTest(source=source_level, upgrade=drink_upgrade):
                simulation, unit = self.make_unit({"drink": drink_upgrade})
                unit.status = "fetching water"
                unit.thirst = simulation._max_thirst(unit) + 1
                unit.water_target = {"x": unit.x, "y": unit.y, "level": source_level}
                simulation._predator_turn(unit)
                self.assertEqual(unit.status, "drinking")
                self.assertEqual(unit.timer, duration)
                for _ in range(duration):
                    simulation._predator_turn(unit)
                self.assertEqual(unit.status, "active")
                self.assertEqual(unit.thirst, 0)

    def test_water_turret_waters_from_range_without_walking(self):
        simulation, unit = self.make_unit()
        unit.status = "fetching water"
        unit.thirst = simulation._max_thirst(unit) + 1
        unit.water_target = {"x": unit.x - .8, "y": unit.y, "level": 4}
        position = (unit.x, unit.y)
        simulation._predator_turn(unit)
        self.assertEqual(unit.status, "drinking")
        self.assertEqual((unit.x, unit.y), position)
        simulation._predator_turn(unit)
        self.assertEqual(unit.status, "active")

    def test_cannon_carries_idle_predator_further_than_springboard(self):
        distances = []
        for level in (1, 5):
            simulation, unit = self.make_unit()
            unit.x = .1
            simulation._launch(unit, {"kind": "catapult", "level": level,
                                      "x": .1, "y": unit.y})
            distances.append(unit.x - .1)
            self.assertGreater(unit.launch_cooldown, 0)
        self.assertGreater(distances[1], distances[0] * 2)


class TargetingAndApparatusTests(unittest.TestCase):
    def test_scanning_uses_forward_vision(self):
        simulation = Simulation(BattleConfig(), [{"kind": "chicken", "lane": 2}], [], {})
        unit = simulation.units[0]
        unit.x, unit.y, unit.facing = 3, 3, (1, 0)
        simulation.locusts = {0: Locust(0, 3.5, 3), 1: Locust(1, 2.5, 3),
                              2: Locust(2, 6, 3)}
        self.assertEqual([locust.id for locust in simulation._visible(unit)], [0])

    def test_meerkats_share_actual_sight_only_from_released_pack_members(self):
        simulation = Simulation(BattleConfig(),
                                [{"kind": "meerkat", "lane": 2},
                                 {"kind": "meerkat", "lane": 2}], [], {})
        first, friend = simulation.units
        first.x, first.y, first.status = .5, 3, "active"
        friend.x, friend.y, friend.status = 4.5, 3, "active"
        simulation.locusts = {0: Locust(0, 5.5, 3)}
        self.assertEqual([locust.id for locust in simulation._visible(first)], [0])
        friend.status = "waiting"
        self.assertEqual(simulation._visible(first), [])

    def test_area_attack_eats_multiple_locusts_and_never_overfills(self):
        simulation = Simulation(BattleConfig(), [{"kind": "duck", "lane": 2}], [], {})
        unit = simulation.units[0]
        unit.x, unit.y = 3, 3
        simulation.locusts = {i: Locust(i, 3 + .01 * i, 3) for i in range(6)}
        simulation._attack(unit)
        self.assertEqual(simulation.eaten, 3)
        unit.fullness = simulation._capacity(unit) - 1
        simulation._attack(unit, quantity=20)
        self.assertEqual(unit.fullness, simulation._capacity(unit))
        self.assertEqual(simulation.eaten, 4)

    def test_machine_multiplies_completed_stat_branches_and_requires_gate(self):
        incomplete = {"speed": 0, "appetite": 0, "awareness": 0, "machine": True}
        completed = {"speed": 3, "appetite": 3, "awareness": 3, "machine": True}
        basic = Simulation(BattleConfig(), [{"kind": "chicken"}], [], {}).units[0]
        rejected = Simulation(BattleConfig(), [{"kind": "chicken"}], [],
                              {"chicken": incomplete}).units[0]
        machine = Simulation(BattleConfig(), [{"kind": "chicken"}], [],
                             {"chicken": completed}).units[0]
        self.assertEqual(rejected.stats, basic.stats)
        for name in ("speed", "range", "consumption", "capacity", "intelligence", "vision"):
            self.assertAlmostEqual(machine.stats[name], basic.stats[name] * 1.75 * 1.25)
        self.assertAlmostEqual(machine.stats["thirst"], basic.stats["thirst"] * 1.25)

    def test_effective_upgrade_stats_follow_the_advertised_multipliers(self):
        base = Simulation(BattleConfig(), [{"kind": "chicken"}], [], {})
        base_unit = base.units[0]
        for tier, multiplier in ((1, 1.2), (2, 1.45), (3, 1.75)):
            with self.subTest(tier=tier):
                upgrades = {"chicken": {"speed": tier, "appetite": tier,
                                         "awareness": tier}}
                upgraded = Simulation(BattleConfig(), [{"kind": "chicken"}], [], upgrades)
                unit = upgraded.units[0]
                for accessor in ("_speed", "_range", "_vision", "_capacity"):
                    expected = getattr(base, accessor)(base_unit) * multiplier
                    if accessor == "_capacity":
                        expected = round(expected)
                    self.assertAlmostEqual(getattr(upgraded, accessor)(unit),
                                           expected)
        upgraded.upgrades["chicken"]["machine"] = True
        machine = Simulation(BattleConfig(), [{"kind": "chicken"}], [], upgraded.upgrades)
        for accessor in ("_speed", "_range", "_vision", "_capacity"):
            expected = getattr(upgraded, accessor)(unit) * 1.25
            if accessor == "_capacity":
                expected = round(expected)
            self.assertAlmostEqual(getattr(machine, accessor)(machine.units[0]),
                                   expected)
        self.assertAlmostEqual(machine._max_thirst(machine.units[0]),
                               base._max_thirst(base_unit) * 1.25)

    def test_bird_caller_can_add_a_lasting_reserve_from_the_north(self):
        simulation = Simulation(BattleConfig(), [{"kind": "chicken"}],
                                [{"kind": "caller", "level": 2, "x": .2, "y": 2}], {})
        simulation.turn = 5
        simulation.locusts = {0: Locust(0, 4, 2)}
        with patch.object(simulation.rng, "random", return_value=0):
            simulation._apparatus_turn()
        self.assertEqual(len(simulation.units), 2)
        reserve = simulation.units[-1]
        self.assertIn(reserve.kind, ("robin", "lark", "bat"))
        self.assertEqual(reserve.status, "active")
        self.assertEqual(reserve.y, .05)
        self.assertEqual(reserve.release, 5)

    def test_robot_water_source_follows_a_thirsty_predator(self):
        simulation = Simulation(BattleConfig(), [{"kind": "chicken"}],
                                [{"kind": "water", "level": 5, "x": .2, "y": 2}], {})
        unit = simulation.units[0]
        unit.x, unit.y, unit.status = 4, 2, "fetching water"
        source = simulation.apparatus[0]
        simulation._apparatus_turn()
        self.assertGreater(source["x"], .2)
        unit.x = source["x"] + .5
        simulation._apparatus_turn()
        self.assertIs(unit.water_target, source)


if __name__ == "__main__":
    unittest.main()
