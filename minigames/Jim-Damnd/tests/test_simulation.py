"""Regression checks for the first course, vehicle grip and destructible bay geometry."""

import math
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.common import ROOT, ASSETS, read_json
from ramraid.game import Race, Controls, STEP
from ramraid.physics import Ram


class RaidTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.course = read_json(ROOT / "maps" / "outskirts.json")
        cls.catalog = read_json(ASSETS / "catalog.json")
        cls.kits = read_json(ASSETS / "prefabs.json")
        cls.atlas = read_json(ASSETS / "sprites" / "index.json")

    def race(self, course=None):
        return Race(course or self.course, self.catalog, self.kits, self.atlas)

    def test_barn_breach_is_local_and_traversable(self):
        r = self.race()
        for _ in range(840):
            r.step(Controls(1))
        bay = [p for p in r.world.pieces if p.key == "barn_roof" and p.y == 49]
        self.assertEqual({p.x: p.alive for p in bay}, {44: True, 48: False, 52: True})
        for y in (45, 53):
            wall = next(
                p
                for p in r.world.pieces
                if p.x == 48 and p.y == y and p.spec["group"] == "Building kit"
            )
            self.assertFalse(wall.alive)
            self.assertNotIn(wall, r.world.query(47, y - 1, 49, y + 1))
        self.assertGreater(r.ram.y, 57)
        self.assertGreater(r.food, 0)
        self.assertTrue(any(s.key == "barn_roof" for s in r.shards))

    def test_mass_and_normal_speed_determine_outcome(self):
        def impact(mass, speed):
            data = dict(self.course, placements=[dict(piece="stone", x=48, y=20, r=0)])
            r = self.race(data)
            r.ram = Ram(48, 16.4, mass)
            r.ram.vy = speed
            r.collisions()
            return r

        slow = impact(1080, 4)
        fast = impact(1080, 9)
        light = impact(420, 9)
        self.assertTrue(slow.world.pieces[0].alive)
        self.assertLess(slow.world.pieces[0].hp, 24)
        self.assertFalse(fast.world.pieces[0].alive)
        self.assertTrue(light.world.pieces[0].alive)
        self.assertGreater(fast.ram.vy, 0)
        self.assertLess(fast.ram.vy, 9)
        # A fast lateral scrape carries almost no normal energy into this wall.
        scrape = self.race(dict(self.course, placements=[dict(piece="stone", x=48, y=20, r=0)]))
        scrape.ram = Ram(48, 16.4)
        scrape.ram.vx = 10
        scrape.ram.vy = 0.6
        scrape.collisions()
        self.assertTrue(scrape.world.pieces[0].alive)

    def test_skid_brake_changes_rear_grip(self):
        slips = []
        for skid in (False, True):
            ram = Ram(0, 0)
            ram.vy = 11
            for _ in range(96):
                ram.step(Controls(1, 1, skid), "road", STEP)
            rear_lateral = (
                ram.vx * math.cos(ram.angle) - ram.vy * math.sin(ram.angle) - 1.55 * ram.yaw
            )
            slips.append(math.degrees(math.atan2(abs(rear_lateral), abs(ram.forward_speed))))
        self.assertGreater(slips[1], slips[0] + 8)

    def test_single_bays_link_after_map_reload(self):
        data = dict(
            self.course,
            placements=[
                dict(piece="barn_wall", x=48, y=40),
                dict(piece="barn_roof", x=48, y=44, z=3.25),
            ],
        )
        race = self.race(data)
        wall, roof = race.world.pieces
        self.assertIn(roof, wall.dependants)
        race.demolish(wall)
        self.assertFalse(roof.alive)

    def test_finish_from_start_and_timeout(self):
        r = self.race()
        route = [
            (48, 62),
            (57, 80),
            (63, 97),
            (51, 117),
            (38, 130),
            (29, 142),
            (29, 157),
            (44, 174),
            (56, 185),
            (65, 204),
            (66, 221),
            (61, 236),
            (47, 249),
            (44, 262),
            (54, 277),
            (66, 292),
            (76, 306),
            (75, 319),
            (63, 335),
            (59, 348),
            (59, 367),
        ]
        index = 0
        for _ in range(120 * r.data["seconds"]):
            dx = route[index][0] - r.ram.x
            dy = route[index][1] - r.ram.y
            if math.hypot(dx, dy) < 4 and index < len(route) - 1:
                index += 1
            error = (math.atan2(dx, dy) - r.ram.angle + math.pi) % math.tau - math.pi
            throttle = 1 if abs(error) < 0.7 or r.ram.speed < 3 else -1
            r.step(Controls(throttle, max(-1, min(1, error * 2.7))))
            if r.status != "running":
                break
        self.assertEqual(r.status, "finished")
        self.assertGreater(r.time_bonus, 0)
        r = self.race(dict(self.course, seconds=1))
        for _ in range(130):
            r.step(Controls())
        self.assertEqual(r.status, "timeout")

    def test_looted_gold_is_collected_only_once(self):
        c = dict(self.course, placements=[dict(piece="chest", x=48, y=25)])
        r = self.race(c)
        for _ in range(520):
            r.step(Controls(1))
        self.assertEqual(r.gold, 20)
        self.assertEqual(r.broken, 1)


if __name__ == "__main__":
    unittest.main()
