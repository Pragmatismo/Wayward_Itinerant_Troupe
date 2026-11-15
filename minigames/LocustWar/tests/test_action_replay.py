"""Regressions for geometry, visible action, telemetry and medal progression."""
import json
import math
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from minigames.LocustWar.art import FieldRenderer, water_jet_span
from minigames.LocustWar.navigation import CORE_RADIUS, PADDING, segment_distance
from minigames.LocustWar.progression import Profile
from minigames.LocustWar.replay import PackedFrames, interpolate_frame, write_replay
from minigames.LocustWar.report import SPECIES_COLORS
from minigames.LocustWar.simulation import BattleConfig, BattleResult, Locust, Simulation


class NavigationTests(unittest.TestCase):
    def simulation(self, kind='chicken'):
        sim = Simulation(BattleConfig(rows=3, cols=3, locusts=10), [{'kind': kind, 'lane': 0}], [], {})
        unit = sim.units[0]
        unit.x, unit.y, unit.status = 0., .5, 'active'
        unit.motion = [(unit.x, unit.y)]
        return sim, unit

    def test_ground_route_and_all_intermediate_positions_avoid_every_core(self):
        sim, unit = self.simulation()
        sim._snapshot()
        before = sim.frames[-1]
        sim._move(unit, 3., .5, 10)
        self.assertAlmostEqual(unit.x, 3.)
        self.assertGreater(len(unit.motion), 2)
        for a, b in zip(unit.motion, unit.motion[1:]):
            for plant in sim.plants:
                self.assertGreaterEqual(segment_distance((plant.x, plant.y), a, b), CORE_RADIUS)
        sim.turn = 1
        sim._snapshot()
        for sample in range(41):
            frame = interpolate_frame(before, sim.frames[-1], sample/40)
            bird = frame['units'][0]
            for plant in sim.plants:
                self.assertGreaterEqual(math.hypot(bird['x']-plant.x, bird['y']-plant.y), CORE_RADIUS)

    def test_flying_animals_cross_cores_but_airborne_launches_land_outside_them(self):
        sim, bird = self.simulation('starling')
        sim._move(bird, 3., .5, 10)
        self.assertEqual(len(bird.motion), 2)
        self.assertEqual(bird.y, .5)
        self.assertTrue(bird.airborne)
        sim, walker = self.simulation('dragon')
        sim._move(walker, 2.5, .5, 10, airborne=True)
        self.assertTrue(walker.airborne)
        self.assertGreaterEqual(math.dist((walker.x, walker.y), (2.5, .5)), CORE_RADIUS)

    def test_destroyed_core_is_walkable(self):
        sim, unit = self.simulation()
        for plant in sim.plants:
            plant.stalk = False
        sim.navigator.update(sim.plants)
        sim._move(unit, 3., .5, 10)
        self.assertEqual(unit.motion, [(0., .5), (3., .5)])

    def test_deployment_is_between_rows_and_aprons_are_clear(self):
        sim = Simulation(BattleConfig(rows=6), [{'kind': 'chicken', 'lane': i} for i in range(6)], [], {})
        self.assertEqual([u.y for u in sim.units], [1, 2, 3, 4, 5, 5])
        sim.turn = 1
        sim._step()
        self.assertTrue(all(locust.x > 6 for locust in sim.locusts.values()))
        self.assertTrue(all(-PADDING <= source['x'] < 0 for source in sim.natural_water))


class VisibleActionTests(unittest.TestCase):
    def test_eaten_insects_leave_red_then_black_effects_with_attribution(self):
        sim = Simulation(BattleConfig(), [{'kind': 'chicken'}], [], {})
        unit = sim.units[0]
        unit.x, unit.y = 2, 2
        sim.locusts = {10: Locust(10, 2.05, 2)}
        sim.turn = 1
        sim._attack(unit)
        self.assertNotIn(10, sim.locusts)
        effect = sim.effects[0]
        self.assertEqual((effect['kind'], effect['locust_id'], effect['unit_id']), ('eaten', 10, unit.id))
        self.assertGreaterEqual(effect['duration'], 6)
        self.assertEqual(sim.statistics[unit.id]['total'], 1)
        sim._eat(Locust(10, 2, 2), unit)
        self.assertEqual(sim.eaten, 1)

    def test_chain_records_each_stop_and_area_special_records_its_semicircle(self):
        sim = Simulation(BattleConfig(), [{'kind': 'starling'}], [], {'starling': {'specials': [1, 0]}})
        unit = sim.units[0]
        unit.x, unit.y, unit.motion = 1, 1, [(1, 1)]
        unit.charges[0] = 1
        sim.locusts = {i: Locust(i, 1.1+i*.1, 1) for i in range(4)}
        with patch.object(sim.rng, 'random', return_value=0):
            self.assertTrue(sim._special_turn(unit, list(sim.locusts.values()), sim.locusts[0], [1, 0]))
        skill = next(e for e in sim.effects if e['kind'] == 'skill')
        self.assertTrue(unit.rapid)
        self.assertGreaterEqual(len(skill['path']), 5)
        self.assertEqual(skill['special'], 'Dive Frenzy')
        sim = Simulation(BattleConfig(), [{'kind': 'duck'}], [], {})
        unit = sim.units[0]
        unit.x, unit.y, unit.motion, unit.charges[0] = 1, 1, [(1, 1)], 1
        prey = Locust(0, 1.2, 1)
        sim.locusts = {0: prey}
        self.assertTrue(sim._special_turn(unit, [prey], prey, [1, 0]))
        effect = next(e for e in sim.effects if e['kind'] == 'skill')
        self.assertEqual(effect['shape'], 'cone')
        self.assertEqual(effect['attack_angle'], 90)
        self.assertGreater(effect['radius'], 0)
        self.assertEqual(effect['facing'], list(unit.facing))

    def test_water_jet_grows_then_holds_both_endpoints_before_fading_from_source(self):
        self.assertEqual(water_jet_span(0), (0, 0, 1))
        for age in (.4, .8, 1, 1.2):
            self.assertEqual(water_jet_span(age), (0, 1, 1))
        start, end, opacity = water_jet_span(2)
        self.assertGreater(start, 0)
        self.assertEqual(end, 1)
        self.assertGreater(opacity, 0)
        self.assertEqual(water_jet_span(3)[2], 0)

    def test_turret_effect_contains_both_exact_endpoints_and_one_drinking_event(self):
        sim = Simulation(BattleConfig(), [{'kind': 'chicken'}], [], {})
        unit = sim.units[0]
        unit.status, unit.x, unit.y = 'fetching water', 2., 2.
        unit.water_target = {'x': 1., 'y': 2., 'level': 4}
        sim.turn = 12
        sim._fetch_water(unit)
        jet = next(e for e in sim.effects if e['kind'] == 'water_jet')
        self.assertEqual((jet['x'], jet['y'], jet['tx'], jet['ty']), (1, 2, 2, 2))
        sim._predator_turn(unit)
        self.assertEqual(sim.statistics[unit.id]['events'], [{'turn': 12, 'kind': 'drink', 'eaten': 0}])

    def test_full_run_records_every_turn_and_each_kill_is_accounted_for_once(self):
        sim = Simulation(BattleConfig(rows=3, cols=3, locusts=60, seed=7),
                         [{'kind': 'chicken', 'lane': i % 2} for i in range(4)],
                         [{'kind': 'caller', 'x': -.25, 'y': 2, 'level': 10}], {})
        result = sim.run()
        self.assertEqual([f['turn'] for f in result.frames], list(range(result.turns+1)))
        self.assertEqual(sum(record['total'] for record in result.animal_stats), result.eaten)
        for record in result.animal_stats:
            self.assertEqual(record['series'][-1], [result.turns, record['total']])
            self.assertEqual(sorted(value for _, value in record['series']), [value for _, value in record['series']])
        self.assertEqual(len(SPECIES_COLORS), len(set(SPECIES_COLORS.values())))

    def test_swept_kills_are_timed_in_path_order_and_never_outside_the_footprint(self):
        sim = Simulation(BattleConfig(rows=3, cols=3), [{'kind': 'dragon'}], [], {})
        unit = sim.units[0]
        unit.motion, unit.x, unit.y, unit.rapid = [(0, 1), (2, 1)], 2, 1, True
        sim.locusts = {0: Locust(0, .3, 1), 1: Locust(1, 1.8, 1), 2: Locust(2, 1, 2)}
        sim.turn = 1
        sim._swept_attack(unit, unit.motion, .2, 20)
        sim._snapshot()
        ghosts = [e for e in sim.frames[-1]['effects'] if e['kind'] == 'eaten']
        self.assertEqual([e['locust_id'] for e in ghosts], [0, 1])
        self.assertLess(ghosts[0]['eat_at'], ghosts[1]['eat_at'])
        self.assertIn(2, sim.locusts)

    def test_reserve_and_flypast_curves_start_when_they_arrive(self):
        sim = Simulation(BattleConfig(rows=3, cols=3), [], [], {})
        sim.turn = 20
        reserve = sim._add_unit('robin', 1, 1, 20)
        reserve.status = 'active'
        sim.locusts = {0: Locust(0, 1, 1)}
        sim._eat(sim.locusts[0], reserve)
        # A reserve's first-turn kill must not be lost or spread over earlier turns.
        self.assertEqual(sim.statistics[reserve.id]['series'], [[19, 0]])
        sim.locusts = {1: Locust(1, 1, 1)}
        sim._eat(sim.locusts[1])
        self.assertEqual(sim.statistics['flypast']['series'], [[0, 0], [19, 0]])


class ReplayAndMedalTests(unittest.TestCase):
    def test_interpolation_moves_all_entities_without_mutating_snapshots(self):
        a = {'turn': 0, 'units': [{'id': 1, 'x': 0, 'y': 0}], 'locusts': [{'id': 3, 'x': 4, 'y': 2}], 'apparatus': [{'x': 0, 'y': 0}]}
        b = {'turn': 1, 'units': [{'id': 1, 'x': 2, 'y': 2, 'path': [[0, 0], [0, 2], [2, 2]]}],
             'locusts': [{'id': 3, 'x': 2, 'y': 2, 'leaf': [0, 0]}], 'apparatus': [{'x': 2, 'y': 0}]}
        saved = json.dumps([a, b])
        mid = interpolate_frame(a, b, .5)
        self.assertEqual((mid['units'][0]['x'], mid['units'][0]['y']), (0, 2))
        self.assertEqual(mid['locusts'][0]['x'], 3)
        self.assertEqual(mid['apparatus'][0]['x'], 1)
        self.assertIsNone(mid['locusts'][0]['leaf'])
        self.assertEqual(json.dumps([a, b]), saved)

    def test_packed_replay_keeps_every_turn_and_streams_valid_json(self):
        packed = PackedFrames()
        for turn in range(40):
            packed.append({'turn': turn, 'units': [], 'locusts': [], 'plants': [], 'effects': []})
        self.assertEqual(packed[-1]['turn'], 39)
        self.assertEqual(len(packed[10:20]), 10)
        result = BattleResult(packed, 39, 1, 8, 10, True, 'done')
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory)/'replay.json'
            write_replay(path, BattleConfig(locusts=1), result)
            content = json.loads(path.read_text())
        self.assertEqual(len(content['result']['frames']), 40)
        self.assertEqual(content['result']['medal'], 'gold')
        self.assertEqual(content['result']['saved_percent'], 80)

    def test_exact_medal_boundaries_and_unrounded_failures(self):
        for plants, expected in ((0, None), (39, None), (40, 'bronze'), (59, 'bronze'),
                                  (60, 'silver'), (79, 'silver'), (80, 'gold'), (100, 'gold')):
            result = BattleResult([], 10, 10, plants, 100, plants >= 40, 'done')
            self.assertEqual(result.medal, expected)
        result = BattleResult([], 10, 10, 2, 6, False, 'done')
        self.assertIsNone(result.medal)

    def test_engine_does_not_pass_a_cleared_wave_below_forty_percent(self):
        for survivors, passed in ((3, False), (4, True)):
            sim = Simulation(BattleConfig(rows=2, cols=5, locusts=1), [{'kind': 'chicken'}], [], {})
            def finish():
                sim.spawned = sim.eaten = 1
                for i, plant in enumerate(sim.plants):
                    plant.stalk = i < survivors
            with patch.object(sim, '_step', side_effect=finish):
                result = sim.run()
            self.assertEqual(result.victory, passed)

    def test_less_than_bronze_cannot_advance_even_with_legacy_victory_flag(self):
        with tempfile.TemporaryDirectory() as directory:
            profile = Profile(Path(directory)/'profile.json')
            result = BattleResult([], 10, 20, 39, 100, True, 'legacy')
            self.assertEqual(profile.award(result, 'campaign', 1, 'fail'), 20)
            self.assertEqual(profile.campaign_level, 1)
            result.plants_remaining = 40
            profile.award(result, 'campaign', 1, 'bronze')
            self.assertEqual(profile.campaign_level, 2)

    def test_hit_testing_tracks_zoom_pan_and_excludes_corner_deployment(self):
        class Canvas:
            def canvasx(self, value): return value+200
            def canvasy(self, value): return value+100
        renderer = FieldRenderer(Canvas(), None)
        renderer.layout = dict(left=400, top=100, right=1000, bottom=700, cell=100,
                               rows=6, cols=6, deploy_left=220, deploy_right=340, deploy_width=40)
        self.assertIsNone(renderer.hit_test(120, 10))
        self.assertEqual(renderer.hit_test(120, 100), {'area': 'deployment', 'row': 0, 'lane': 0})
        hit = renderer.hit_test(175, 100)
        self.assertEqual(hit['area'], 'apparatus')
        self.assertEqual(hit['x'], -.25)


if __name__ == '__main__':
    unittest.main()
