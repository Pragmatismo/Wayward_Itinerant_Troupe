"""Campaign fittings are persistent purchases with consequences in the fixed-step simulation."""

from concurrent.futures import ThreadPoolExecutor
from contextlib import closing
from pathlib import Path
import sqlite3
import sys
import tempfile
from threading import Barrier
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.campaign import Record, Treasury
from ramraid.common import ASSETS, ROOT, project, read_json
from ramraid.equipment import Loadout, stats
from ramraid.game import Arrow, Controls, Race, STEP
from ramraid.riders import Shot
from test_campaign import Driver


class LedgerTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.path = Path(directory.name) / "campaign.sqlite3"
        self.treasury = Treasury(self.path)

    def test_original_save_survives_purchases_and_snapshot_replays(self):
        with closing(sqlite3.connect(self.path)) as db, db:
            db.execute(
                "CREATE TABLE attempts(token TEXT PRIMARY KEY,valley TEXT,gold INTEGER,stages INTEGER,won INTEGER,score INTEGER)"
            )
            db.execute("INSERT INTO attempts VALUES ('v1','crown',190,2,0,567)")
        t = self.treasury
        self.assertEqual(t.outfit().loadout, Loadout())
        self.assertEqual(t.outfit().gold, 190)
        purchased = t.equip("head", "wedge")
        self.assertEqual(purchased.gold, 142)
        other = Treasury(self.path)
        self.assertEqual(other.outfit(), purchased)
        self.assertEqual(other.equip("head", "wedge"), purchased)
        t.equip("head", "bronze")
        self.assertEqual(t.equip("head", "wedge"), purchased)
        t.save("v1", "crown", Record(156, 1, False, 500))
        self.assertEqual(t.outfit(), purchased)
        self.assertEqual(t.read()["crown"], Record(190, 2, False, 567))
        t.save("v1", "crown", Record(194, 3, False, 607))
        self.assertEqual(other.outfit().gold, 146)

    def test_rank_gates_and_invalid_mount_preserve_the_entire_outfit(self):
        t = self.treasury
        t.save("old", "crown", Record(1000, 3, False, 70))
        before = t.outfit()
        for slot, item in [("bearers", "vanguard"), ("rider1", "trebuchet"), ("shaft", "fist")]:
            with self.assertRaises(ValueError):
                t.equip(slot, item)
            self.assertEqual(t.outfit(), before)
        t.save("old", "crown", Record(1000, 5, True, 200))
        t.save("replay", "crown", Record(0, 5, True, 180))
        self.assertEqual(t.outfit().rank, 1)
        t.equip("head", "fist")
        with self.assertRaisesRegex(ValueError, "Banneret"):
            t.equip("bearers", "vanguard")
        t.save("other", "harebell", Record(0, 5, True, 200))
        self.assertEqual(t.equip("bearers", "vanguard").rank, 2)
        t.equip("rider3", "trebuchet")
        with self.assertRaisesRegex(ValueError, "gold"):
            t.equip("shaft", "heartwood")
        self.assertEqual(t.outfit().gold, 55)

    def test_multiple_riders_can_be_hired_then_moved_for_free(self):
        t = self.treasury
        t.save("purse", "crown", Record(220))
        a = t.equip("rider1", "bow")
        self.assertEqual(a.gold, 128)
        self.assertEqual(t.equip("rider2", "bow").gold, 36)
        t.equip("rider1", "empty")
        a = t.equip("rider3", "bow")
        self.assertEqual(a.stock, {"bow": 2})
        self.assertEqual(a.gold, 36)
        self.assertEqual(a.loadout.riders, ("empty", "bow", "bow"))
        self.assertEqual(t.equip("rider1", "slinger").gold, 0)
        self.assertEqual(t.equip("rider1", "empty").gold, 0)

    def test_two_simultaneous_buyers_cannot_spend_one_purse_twice(self):
        self.treasury.save("coins", "crown", Record(48))
        barrier = Barrier(2)

        def buy(args):
            storage = Treasury(self.path)
            barrier.wait(timeout=5)
            try:
                return storage.equip(*args)
            except ValueError:
                return None

        with ThreadPoolExecutor(2) as executor:
            purchases = list(executor.map(buy, [("head", "wedge"), ("rider1", "slinger")]))
        self.assertEqual(sum(p is not None for p in purchases), 1)
        self.assertIn(self.treasury.outfit().gold, (0, 12))


class FitOnRoadTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalog = read_json(ASSETS / "catalog.json")
        cls.kits = read_json(ASSETS / "prefabs.json")
        cls.atlas = read_json(ASSETS / "sprites/index.json")

    def scene(self, fit=Loadout(), pieces=(), key="crown"):
        data = read_json(ROOT / "maps" / (key + ".json"))
        if pieces is not None:
            data["placements"] = [dict(piece=k, x=x, y=y) for k, x, y in pieces]
        return Race(data, self.catalog, self.kits, self.atlas, fit)

    def test_fitted_weights_pace_armour_and_head_change_driving(self):
        light = Loadout()
        heavy = light.fit("shaft", "thick")
        base = self.scene(light)
        loaded = self.scene(heavy)
        for r in (base, loaded):
            for _ in range(240):
                r.ram.step(Controls(1), "road", STEP)
        self.assertGreater(loaded.ram.mass, base.ram.mass)
        self.assertGreater(loaded.valley.health, base.valley.health)
        self.assertLess(loaded.ram.speed, base.ram.speed)
        self.assertLess(stats(heavy).road_speed, stats(light).road_speed)
        self.assertLess(stats(heavy).acceleration, stats(light).acceleration)
        for fit, breached in [(light, False), (heavy, True)]:
            r = self.scene(fit, [("tithe_gate", 48, 25)])
            r.ram.y = 21.42
            r.ram.vy = 4.8
            r.collisions()
            self.assertEqual(not r.world.pieces[0].alive, breached)
        porters = light.fit("bearers", "porters")
        fast = light.fit("bearers", "runners")
        elite = light.fit("bearers", "vanguard")
        self.assertGreater(stats(fast).road_speed, stats(porters).road_speed)
        self.assertGreater(stats(elite).road_speed, stats(porters).road_speed)
        self.assertGreater(stats(elite).armour, stats(porters).armour)

        def arrow_damage(fit):
            r = self.scene(fit)
            charge = r.ram.stamina
            r.arrows.append(Arrow(54, 20, r.ram.x, r.ram.y, 0.9, 1))
            r.effects(0.11)
            return r.rig.hull - r.valley.health, charge - r.ram.stamina

        a, b = arrow_damage(light), arrow_damage(porters)
        self.assertAlmostEqual(b[0], a[0] * 0.65)
        self.assertEqual((a[1], b[1]), (0, 0))
        # At equal speed a lighter, sharper head breaches a gate that stops the stock rig.
        for head, breaks in [("bronze", False), ("falcon", True)]:
            r = self.scene(light.fit("head", head), [("tithe_gate", 48, 25)])
            r.ram.y = 21.42
            r.ram.vy = 4.25
            r.collisions()
            self.assertEqual(not r.world.pieces[0].alive, breaks)

    def test_person_bounces_then_runs_or_exits_the_chase_permanently(self):
        for speed, ejected in [(3, False), (9, True)]:
            for kind in ["guard", "reed_archer"]:
                with self.subTest(speed=speed, kind=kind):
                    r = self.scene(pieces=[(kind, 48, 25)])
                    r.ram.y = 21.58
                    r.ram.vy = speed
                    r.collisions()
                    self.assertEqual(len(r.airborne), 1)
                    actor = r.airborne[0]
                    self.assertEqual(actor.ejected, ejected)
                    self.assertEqual(r.threats, 1)
                    self.assertFalse(r.world.query(45, 21, 51, 28))
                    bounced = ran = outside = False
                    points = r.score
                    for frame in range(600):
                        r.visuals(STEP)
                        bounced |= actor.bounced
                        ran |= any(p.key == kind for p in r.runoffs)
                        if actor in r.airborne:
                            u, v = project(
                                actor.x - 48, actor.y - (21.58 + frame * STEP * speed), actor.z
                            )
                            outside |= not (-610 < u < 610 and -500 < v < 310)
                    self.assertEqual(bounced, not ejected)
                    self.assertEqual(ran, not ejected)
                    self.assertEqual(outside, ejected)
                    self.assertEqual((r.airborne, r.runoffs), ([], []))
                    r.collisions()
                    self.assertEqual(r.score, points)

    def test_auto_aim_prioritises_nearest_defender_then_forward_structures(self):
        r = self.scene(
            Loadout(rider1="slinger", rider2="firebow", rider3="trebuchet"),
            [
                ("barn_wall", 48, 17),
                ("guard", 55, 13),
                ("archer", 47, 3),
                ("farmer", 48, 13),
                ("barn_wall", 48, 4),
                ("barn_wall", 59, 17),
            ],
        )
        riders = r.riders
        target = riders.target(r, 20)
        self.assertEqual(target.key, "archer")
        r.world.remove(target)
        target = riders.target(r, 20)
        self.assertEqual(target.key, "guard")
        r.world.remove(target)
        target = riders.target(r, 20)
        self.assertEqual(target, r.world.pieces[0])
        riders.ready = [0, 0, 0]
        riders.step(r, STEP)
        self.assertEqual([s.kind for s in riders.shots], ["slinger", "firebow", "trebuchet"])
        self.assertTrue(all(s.target is target for s in riders.shots))
        self.assertEqual(len(set(s.y for s in riders.shots)), 3)
        for _ in range(145):
            riders.step(r, STEP)
        self.assertFalse(target.alive)
        self.assertTrue(r.world.pieces[3].alive)  # civilian in the forward corridor

    def test_ranged_burn_splash_and_throne_finish(self):
        def shot(p, kind):
            return Shot(kind, p.x, p.y - 8, 4, p.x, p.y, 0.6, 0.4, p)

        r = self.scene(
            pieces=[("barn_wall", 48, 17), ("tithe_gate", 54, 26), ("tithe_gate", 56, 26)]
        )
        wall, gate, other = [p for p in r.world.pieces if p.owner >= 0]
        r.riders.land(r, shot(wall, "firebow"))
        self.assertTrue(wall.alive)
        self.assertIn(wall, r.riders.fires)
        for _ in range(210):
            r.riders.step(r, STEP)
        self.assertFalse(wall.alive)
        self.assertNotIn(wall, r.riders.fires)
        r.riders.land(r, shot(gate, "trebuchet"))
        self.assertFalse(gate.alive)
        self.assertFalse(other.alive)
        r = self.scene(pieces=None)
        t = r.throne
        s = shot(t, "trebuchet")
        r.riders.hit(r, t, 200, s)
        self.assertEqual(t.hp, t.spec["strength_kj"])
        r.valley.cleared = 4
        r.riders.hit(r, t, 200, s)
        self.assertTrue(t.alive)
        self.assertEqual(t.hp, 1)
        r.ram.x = t.x
        r.ram.y = t.y - 4.05
        r.ram.vy = 7
        for _ in range(25):
            r.step(Controls(1))
        self.assertFalse(t.alive)
        self.assertEqual(r.status, "finished")

    def test_mixed_crew_finishes_a_real_valley_and_all_riders_retreat_on_loss(self):
        fit = Loadout("fist", "thick", "vanguard", "bow", "firebow", "trebuchet")
        r = self.scene(fit, pieces=None, key="harebell")
        driver = Driver(r)
        weapons = set()
        for _ in range(130 * 120):
            r.step(driver.controls(r.ram))
            weapons.update(event for event in r.events if event in ("bowshot", "firebow", "lob"))
            r.events.clear()
            if r.status != "running":
                break
        self.assertEqual(weapons, {"bowshot", "firebow", "lob"})
        self.assertEqual(r.status, "finished")
        self.assertEqual(r.valley.cleared, 5)
        r = self.scene(fit)
        r.remaining = 0
        r.step(Controls())
        self.assertEqual(len(r.runoffs), 8)
        self.assertEqual(r.riders.shots, [])


if __name__ == "__main__":
    unittest.main()
