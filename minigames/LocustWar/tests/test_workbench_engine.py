"""Cone boundaries and metrics-only execution share the real battle rules."""
from dataclasses import asdict
import math
import unittest

from minigames.LocustWar.balance import BalanceSettings
from minigames.LocustWar.catalog import UNITS
from minigames.LocustWar.simulation import BattleConfig, Locust, Simulation, in_cone, swept_cone_contains


class ConeAttackTests(unittest.TestCase):
    def simulation(self, kind='duck', angle=90, record=True, upgrades=None):
        settings = BalanceSettings({f'creature.{kind}.attack_angle': angle})
        sim = Simulation(BattleConfig(rows=4, cols=4, locusts=10),
                         [{'kind': kind, 'row': 0, 'lane': 0}], [],
                         {kind: upgrades or {}}, settings, record_replay=record)
        unit = sim.units[0]
        unit.x, unit.y, unit.facing, unit.status = 1., 1., (1., 0.), 'active'
        unit.motion = [(1., 1.)]
        return sim, unit

    def test_closed_cone_boundaries_rotation_and_aperture(self):
        self.assertTrue(in_cone((1, 1), (0, 0), (1, 0), 90, 2))
        self.assertFalse(in_cone((1, 1.01), (0, 0), (1, 0), 90, 2))
        self.assertFalse(in_cone((1, .6), (0, 0), (1, 0), 45, 2))
        self.assertTrue(in_cone((0, 1), (0, 0), (0, 1), 45, 2))
        self.assertFalse(in_cone((-.1, 0), (0, 0), (1, 0), 90, 2))
        self.assertFalse(in_cone((3, 0), (0, 0), (1, 0), 90, 2))

    def test_standard_area_attack_excludes_sides_and_rear(self):
        sim, unit = self.simulation()
        sim.locusts = {i: Locust(i, x, y) for i,(x,y) in enumerate(((1.2,1),(.8,1),(1,1.2),(1.15,1.15)))}
        self.assertEqual(sim._attack(unit, radius=.5, quantity=9), 2)
        self.assertEqual(set(sim.locusts), {1,2})
        self.assertEqual(sim.statistics[0]['metrics']['attacks'], 1)
        self.assertEqual(sim.statistics[0]['metrics']['successful_attacks'], 1)

    def test_45_degree_cone_is_narrower_than_90(self):
        sim, unit = self.simulation(angle=45)
        sim.locusts = {0: Locust(0, 1.2, 1.1)}
        self.assertEqual(sim._attack(unit, radius=.5), 0)
        sim.balance.set('creature.duck.attack_angle', 90)
        self.assertEqual(sim._attack(unit, radius=.5), 1)

    def test_chain_does_not_pick_a_target_behind_its_current_facing(self):
        sim, unit = self.simulation('starling')
        sim.locusts = {0: Locust(0, .9, 1), 1: Locust(1, 1.2, 1)}
        sim._chain_attack(unit, 1, .5)
        self.assertIn(0, sim.locusts)
        self.assertNotIn(1, sim.locusts)

    def test_swept_sector_excludes_rear_and_checks_local_segment_direction(self):
        self.assertFalse(swept_cone_contains((-.1,0), (0,0), (1,0), 90, .4))
        self.assertTrue(swept_cone_contains((.5,.1), (0,0), (1,0), 90, .4))
        self.assertTrue(swept_cone_contains((1.1,.5), (1,0), (1,1), 90, .4))
        sim, unit = self.simulation('dragon')
        sim.locusts = {0: Locust(0, .9, 1), 1: Locust(1, 1.5, 1.1), 2: Locust(2, 1, 1.35)}
        sim._swept_attack(unit, [(1,1),(2,1)], .4, 9)
        self.assertEqual(set(sim.locusts), {0,2})

    def test_enemy_targeting_stun_and_interrupt_are_forward_cones(self):
        for kind, effect in (('guinea', 'stun'), ('chicken', 'interrupted')):
            with self.subTest(kind=kind):
                sim, unit = self.simulation(kind, upgrades={'specials': [0,0,1]})
                unit.charges[2] = 1
                front, rear = Locust(0,1.2,1), Locust(1,.8,1)
                sim.locusts = {0:front,1:rear}
                self.assertTrue(sim._special_turn(unit, [front,rear], front, [0,0,1]))
                self.assertTrue(getattr(front,effect))
                self.assertFalse(getattr(rear,effect))


class FastBattleTests(unittest.TestCase):
    def test_metrics_only_matches_replay_outcomes_and_rng_with_specials(self):
        placements = [{'kind': kind, 'row': i%3, 'lane': i%5} for i,kind in enumerate(UNITS)]
        upgrades = {kind: {'speed':2, 'awareness':2, 'appetite':2, 'specials':[3]*len(data['specials'])}
                    for kind,data in UNITS.items()}
        for seed in (7,19,42):
            with self.subTest(seed=seed):
                config = BattleConfig(locusts=180, seed=seed)
                apparatus = [{'kind':'caller','level':10,'x':-.25,'y':2}]
                recorded = Simulation(config, placements, apparatus, upgrades)
                fast = Simulation(config, placements, apparatus, upgrades, record_replay=False)
                a,b = recorded.run(),fast.run()
                self.assertEqual((a.turns,a.eaten,a.plants_remaining,a.victory,a.metrics),
                                 (b.turns,b.eaten,b.plants_remaining,b.victory,b.metrics))
                self.assertEqual(recorded.rng.getstate(), fast.rng.getstate())
                self.assertEqual([asdict(p) for p in recorded.plants], [asdict(p) for p in fast.plants])
                self.assertEqual([(u.x,u.y,u.facing,u.fullness,u.status) for u in recorded.units],
                                 [(u.x,u.y,u.facing,u.fullness,u.status) for u in fast.units])
                self.assertEqual([(x['id'],x['total'],x.get('metrics')) for x in a.animal_stats],
                                 [(x['id'],x['total'],x.get('metrics')) for x in b.animal_stats])
                self.assertEqual(b.frames, [])
                self.assertEqual(fast.effects, [])
                self.assertTrue(all(not unit['series'] and not unit['events'] for unit in b.animal_stats))

    def test_downtime_conservation_and_crop_damage_accounting(self):
        sim = Simulation(BattleConfig(rows=3,cols=3,locusts=80,spawn_per_turn=5,seed=2),
                         [{'kind':'chicken','row':2,'lane':0}], [], record_replay=False)
        result = sim.run()
        for animal in result.animal_stats:
            metrics = animal['metrics']
            self.assertEqual(sum(metrics['turns'].values()), result.turns)
            self.assertGreater(metrics['turns']['waiting'], 0)
            self.assertEqual(metrics['attack_kills'], animal['total'])
        self.assertEqual(result.metrics['leaf_health_initial'], 3*3*24*3)
        self.assertEqual(result.metrics['leaf_damage']+result.metrics['leaf_health_remaining'],
                         result.metrics['leaf_health_initial'])
        self.assertEqual(result.metrics['stalks_lost'], result.total_plants-result.plants_remaining)
        self.assertTrue(result.metrics['pressure_samples'])


if __name__ == '__main__':
    unittest.main()
