"""Exercise the authored courses using tyre forces and real collisions at 120 Hz."""

import math
import tempfile
import unittest
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.common import ASSETS, ROOT, read_json
from ramraid.campaign import Treasury, Record
from ramraid.game import Controls, Race, STEP
from ramraid.physics import Ram


class Driver:
    """Follow the cart road and its gate-to-throne approach using the normal driving controls."""

    def __init__(self, race):
        points = race.data["roads"][0]["points"]
        key = race.valley.rules["id"]
        if key not in ("crown", "harebell"):
            goal_y = race.valley.stages[-1]["target"][1]
            self.route = [p for p in points if 11 < p[1] <= goal_y + 4]
            self.i = 0
            return
        ford = key == "harebell"
        self.route = [p for p in points if 11 < p[1] < (615 if ford else 656)]
        self.route += (
            [[56, 615], [56, 630], [50, 640], [46, 648], [46, 656]] if ford else [[53, 660]]
        )
        self.i = 0

    def controls(self, r):
        while self.i < len(self.route) - 1 and (
            math.dist((r.x, r.y), self.route[self.i]) < 4.8 or r.y > self.route[self.i][1] + 4
        ):
            self.i += 1
        x, y = self.route[self.i]
        error = (math.atan2(x - r.x, y - r.y) - r.angle + math.pi) % math.tau - math.pi
        return Controls(
            1 if abs(error) < 0.76 or r.speed < 3.1 else -1, max(-1, min(1, error * 2.7))
        )


class CampaignTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalog = read_json(ASSETS / "catalog.json")
        cls.kits = read_json(ASSETS / "prefabs.json")
        cls.atlas = read_json(ASSETS / "sprites/index.json")

    def create(self, key="crown", no_boons=False, placements=None):
        data = read_json(ROOT / "maps" / f"{key}.json")
        if no_boons:
            data["placements"] = [
                p for p in data["placements"] if not p["piece"].startswith("boon_")
            ]
        if placements is not None:
            data["placements"] = placements
        return Race(data, self.catalog, self.kits, self.atlas)

    def test_campaign_regrades_backtracked_destruction_and_counts_final_miss(self):
        race = self.create()
        valley = race.valley
        valley.rated = True
        valley.cleared = 4
        first, second = (valley.thresholds(i)[0] for i in range(2))
        race.award(first, 0)
        race.award(second, 1)
        self.assertEqual(race.campaign_medals(), (1, 1, -1, -1, 0))
        # The throne can fall while an earlier zone still needs points.
        race.demolish(race.throne)
        race.update_valley((race.ram.x, race.ram.y))
        self.assertEqual(race.status, "running")
        race.award(valley.thresholds(2)[2], 2)
        race.award(valley.thresholds(3)[3], 3)
        race.update_valley((race.ram.x, race.ram.y))
        self.assertEqual(race.status, "finished")
        self.assertEqual(race.campaign_medals()[2:4], (3, 4))

        race = self.create()
        race.valley.rated = True
        race.valley.cleared = 4
        race.award(first, 0)
        race.award(second, 1)
        race.demolish(race.throne)
        race.valley.points[4] = 0
        race.update_valley((race.ram.x, race.ram.y))
        self.assertEqual(race.status, "quota")

    def test_settlement_preserves_old_ticks_taxes_once_and_keeps_best_medals(self):
        from ramraid.campaign import Treasury, Record
        import tempfile
        with tempfile.TemporaryDirectory() as directory:
            ledger = Treasury(Path(directory) / "campaign.sqlite3")
            ledger.save("old", "crown", Record(100, 2, False, 500))
            replay = Record(101, 2, False, 700, (2, 1, -1, 0, 0))
            self.assertEqual(ledger.save("replay", "crown", replay), (75, 25))
            self.assertEqual(ledger.save("replay", "crown", replay), (75, 25))
            self.assertEqual(ledger.read()["crown"].medals, (2, 1, -1, 0, 0))
            new = Record(101, 1, False, 400, (-1, -1, 4, 0, 0))
            self.assertEqual(ledger.save("new", "crown", new), (25, 75))
            record = ledger.read()["crown"]
            self.assertEqual((record.gold, record.best, record.stages, record.medals),
                             (200, 700, 3, (2, 1, 4, 0, 0)))

    def test_stock_ram_clears_both_valleys_with_and_without_boons(self):
        for key in ["crown", "harebell"]:
            for no_boons in [False, True]:
                with self.subTest(key=key, no_boons=no_boons):
                    r = self.create(key, no_boons)
                    driver = Driver(r)
                    checkpoints = []
                    used = set()
                    for _ in range(140 * 120):
                        old = r.valley.cleared
                        r.step(driver.controls(r.ram))
                        used.update(k for k, t in r.boosts.items() if t > 0)
                        if old != r.valley.cleared:
                            checkpoints.append(r.valley.cleared)
                        if r.status != "running":
                            break
                    self.assertEqual(r.status, "finished", (r.ram.x, r.ram.y, r.valley.cleared))
                    self.assertEqual(checkpoints, [1, 2, 3, 4, 5])
                    self.assertFalse(r.throne.alive)
                    self.assertEqual(r.ram.mass, 1080)
                    self.assertGreater(r.valley.health, 0)
                    self.assertGreater(r.remaining, 0)
                    self.assertGreater(r.gold, 0)
                    self.assertEqual(bool(used), not no_boons)

    def test_wrong_gate_and_early_throne(self):
        r = self.create()
        v = r.valley
        x, y = v.stage["target"]
        self.assertFalse(v.cross((x + 12, y - 1), (x + 12, y + 1)))
        self.assertFalse(v.cross((x, y + 1), (x, y - 1)))
        self.assertFalse(v.cross((54, 266), (54, 268)))
        r.demolish(r.throne)
        self.assertTrue(r.throne.alive)
        self.assertFalse(v.cross((x, y - 1), (x, y + 1)))
        panel = min(v.barriers[0], key=lambda part: abs(part.x - x))
        r.demolish(panel)
        self.assertTrue(v.cross((x, y - 1), (x, y + 1)))
        r.ram.x, r.ram.y = r.data["finish"][:2]
        r.step(Controls())
        self.assertEqual(r.status, "running")
        self.assertEqual(v.cleared, 0)

    def test_both_failure_conditions_break_carriage_and_send_everyone_home(self):
        for reason in ("timeout", "wrecked"):
            r = self.create()
            if reason == "timeout":
                r.remaining = STEP + 1e-9
            else:
                r.hurt(102)
            r.step(Controls())
            self.assertEqual(r.status, reason)
            if reason == "timeout":
                self.assertEqual(r.remaining, 0)
            runners = [p for p in r.runoffs if p.key in ("bearer_foot", "jim_foot")]
            self.assertEqual(sorted(p.key for p in runners), ["bearer_foot"] * 4 + ["jim_foot"])
            self.assertTrue(all(p.vy < 0 for p in runners))
            self.assertGreaterEqual(len([s for s in r.shards if s.key == "ram_hull"]), 7)
            old_y = [p.y for p in runners]
            for _ in range(120):
                r.advance_aftermath(STEP)
            self.assertTrue(all(p.y < y - 3 for y, p in zip(old_y, runners)))
            self.assertLess(r.aftermath, 3.2)
            for _ in range(280):
                done = r.advance_aftermath(STEP)
            self.assertTrue(done)

    def test_boons_collect_refresh_and_expire(self):
        placements = [dict(piece="boon_" + k, x=48, y=10) for k in ("haste", "might", "ward")]
        r = self.create(placements=placements)
        r.step(Controls())
        self.assertTrue(all(v >= 7 for v in r.boosts.values()))
        r.hurt(10)
        self.assertAlmostEqual(r.valley.health, 96.8)
        for _ in range(1000):
            r.step(Controls())
        self.assertEqual(list(r.boosts.values()), [0, 0, 0])
        r.hurt(10)
        self.assertAlmostEqual(r.valley.health, 86.8)
        self.assertTrue(all(not p.alive for p in r.world.pieces if "boon" in p.spec))
        twice = self.create(placements=[dict(piece="boon_ward", x=48, y=y) for y in (10, 30)])
        twice.step(Controls())
        for _ in range(360):
            twice.step(Controls())
        self.assertTrue(4 < twice.boosts["ward"] < 6)
        twice.ram.y = 30
        twice.step(Controls())
        self.assertEqual(twice.boosts["ward"], 8)
        boosted = self.create(placements=[])
        standard = self.create(placements=[])
        boosted.boosts["haste"] = 7
        for _ in range(360):
            boosted.step(Controls(1))
            standard.step(Controls(1))
        self.assertGreater(boosted.ram.speed, standard.ram.speed * 1.22)

        def gate(might):
            q = self.create(placements=[dict(piece="tithe_gate", x=48, y=25)])
            q.ram.y = 21.42
            q.ram.vy = 4.5
            q.boosts["might"] = 8 if might else 0
            q.collisions()
            return q.world.pieces[0]

        self.assertTrue(gate(False).alive)
        self.assertFalse(gate(True).alive)

    def test_wheel_lock_yaw_slip_and_mirror(self):
        def roll(ctl, velocity=11):
            r = Ram(0, 0)
            r.vy = velocity
            for _ in range(90):
                r.step(ctl, "road", STEP)
            return r, (r.angle + math.pi) % math.tau - math.pi

        l, la = roll(Controls(left_lock=True))
        r, ra = roll(Controls(right_lock=True))
        _, normal = roll(Controls(steer=1))
        self.assertAlmostEqual(la, -ra)
        self.assertAlmostEqual(l.x, -r.x)
        self.assertGreater(ra, normal * 1.5)
        self.assertGreater(ra - math.atan2(r.vx, r.vy), math.radians(18))
        self.assertGreater(r.vy, 4)
        self.assertEqual(roll(Controls(left_lock=True), 0)[1], 0)
        self.assertGreater(roll(Controls(left_lock=True), -5)[1], 0)
        both, heading = roll(Controls(left_lock=True, right_lock=True))
        self.assertAlmostEqual(heading, 0)
        self.assertLess(both.speed, r.speed)

    def test_persistence_retries_replays_and_two_writers(self):
        with tempfile.TemporaryDirectory() as d:
            path = Path(d) / "campaign.sqlite3"
            a, b = Treasury(path), Treasury(path)
            a.save("first", "crown", Record(36, 2, False, 370))
            b.save("second", "crown", Record(24, 5, True, 1400))
            a.save("first", "crown", Record(36, 2, False, 370))
            a.save("first", "crown", Record(4, 1, False, 10))
            b.save("third", "harebell", Record(12, 1, False, 90))
            records = Treasury(path).read()
            self.assertEqual(records["crown"], Record(60, 5, True, 1400))
            self.assertEqual(sum(rec.gold for rec in records.values()), 72)

    def test_keep_and_watch_fractures_are_local(self):
        r = self.create()
        base = next(p for p in r.world.pieces if p.key == "lookout" and p.dependants)
        cap, archer = sorted(base.dependants, key=lambda p: 0 if p.key == "lookout_roof" else 1)
        r.demolish(base)
        self.assertFalse(cap.alive)
        self.assertFalse(archer.alive)
        gate = next(p for p in r.world.pieces if p.key == "tithe_gate" and p.dependants)
        tower = next(
            p
            for p in r.world.query(gate.x - 6, gate.y - 3, gate.x + 6, gate.y + 3)
            if p.key == "tithe_tower"
        )
        r.demolish(gate)
        self.assertFalse(gate.dependants[0].alive)
        self.assertTrue(tower.alive)
        self.assertTrue(r.throne.alive)
        self.assertGreater(len([s for s in r.shards if s.key == "tithe_gate"]), 4)


if __name__ == "__main__":
    unittest.main()
