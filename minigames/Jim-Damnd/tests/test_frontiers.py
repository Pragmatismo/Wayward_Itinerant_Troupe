"""Exercise the physical stage boundaries, authored upper castles and conquest rewards."""

from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.campaign import RANKS, Record, Treasury, VALLEYS
from ramraid.common import ASSETS, ROOT, read_json
from ramraid.equipment import Loadout
from ramraid.game import Controls, Race
from ramraid.riders import Shot
from test_campaign import Driver

EXPEDITION = {
    "briar": Loadout("wedge", "thick", "runners", "slinger"),
    "iron": Loadout("fist", "ironbound", "hauliers", "bow", "slinger"),
    "ember": Loadout("maul", "heartwood", "vanguard", "bow", "firebow", "trebuchet"),
    "blackthorn": Loadout("maul", "heartwood", "vanguard", "bow", "firebow", "trebuchet"),
}


class FrontierTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalog = read_json(ASSETS / "catalog.json")
        cls.kits = read_json(ASSETS / "prefabs.json")
        cls.atlas = read_json(ASSETS / "sprites/index.json")

    def scene(self, key, empty=False, legacy=False):
        data = read_json(ROOT / "maps" / (key + ".json"))
        if empty:
            data["placements"] = []
        if legacy:
            for stage in data["campaign"]["stages"]:
                stage.pop("barrier", None)
        return Race(data, self.catalog, self.kits, self.atlas, EXPEDITION.get(key))

    def test_all_twenty_four_boundaries_are_solid_from_bank_to_bank(self):
        for key in VALLEYS:
            with self.subTest(valley=key):
                r = self.scene(key)
                self.assertEqual(len(r.world.barriers), 4)
                width = r.data["width"]
                for stage, row in zip(r.valley.stages, r.world.barriers):
                    last = row[0].x - row[0].spec["footprint"][0] / 2
                    self.assertLessEqual(last, 0)
                    for panel in row:
                        w = panel.spec["footprint"][0]
                        self.assertTrue(panel.alive and panel.spec["solid"] and panel.hp > 0)
                        self.assertAlmostEqual(panel.x - w / 2, last)
                        self.assertEqual(panel.y, stage["target"][1])
                        self.assertIn(panel, r.world.query(panel.x, panel.y, panel.x, panel.y))
                        self.assertIn("d0", self.atlas[panel.key]["frames"])
                        self.assertGreaterEqual(len(self.atlas[panel.key]["fragments"]), 2)
                        last = panel.x + w / 2
                    self.assertGreaterEqual(last, width)

    def test_real_impacts_let_the_ram_advance_at_both_banks_and_the_centre(self):
        for key in VALLEYS:
            for approach in ("west", "road", "east"):
                with self.subTest(valley=key, approach=approach):
                    r = self.scene(key, empty=True)
                    center, y = r.valley.stage["target"]
                    x = {"west": 1.6, "road": center, "east": r.data["width"] - 1.6}[approach]
                    r.ram.x, r.ram.y, r.ram.vy = x, y - (12 if approach == "road" else 4.5), 14
                    row = r.world.barriers[0]
                    self.assertFalse(r.valley.cross((x, y - 1), (x, y + 1)))
                    first_hit = False
                    for _ in range(450):
                        r.step(Controls(1))
                        if r.ram.y < y and any(not p.alive for p in row):
                            first_hit = True
                            self.assertEqual(r.valley.cleared, 0)
                        if r.valley.cleared:
                            break
                    self.assertTrue(first_hit)
                    self.assertEqual(r.valley.cleared, 1)
                    self.assertEqual(r.events.count("checkpoint"), 1)
                    self.assertGreaterEqual(r.ram.y, y)
                    self.assertTrue(any(p.alive for p in row))
                    self.assertTrue(any(not p.alive and abs(p.x - x) < 5 for p in row))
                    self.assertGreater(r.remaining, r.valley.stage["seconds"])

    def test_rider_opening_is_local_directional_ordered_and_single_use(self):
        r = self.scene("crown", empty=True)
        row = r.world.barriers[0]
        gate = row[4]
        x, y = gate.x, gate.y
        # An actual longbow shot fired some distance below the row.
        r.riders.land(r, Shot("bow", x, y - 12, 4, x, y, 0.55, 0.4, gate))
        self.assertFalse(gate.alive)
        self.assertEqual(r.valley.cleared, 0)
        adjacent = row[5]
        self.assertTrue(adjacent.alive)
        self.assertFalse(r.valley.cross((adjacent.x, y - 1), (adjacent.x, y + 1)))
        self.assertFalse(r.valley.cross((x, y + 1), (x, y - 1)))
        seam = (x + adjacent.x) / 2
        self.assertFalse(r.valley.cross((seam, y - 1), (seam, y + 1)))
        self.assertTrue(r.valley.cross((x - 3, y - 1), (x + 3, y + 1)))
        self.assertFalse(r.valley.cross((x - 2, y - 1), (x + 9, y + 1)))
        x2, y2 = r.valley.stages[1]["target"]
        self.assertFalse(r.valley.cross((x2, y2 - 1), (x2, y2 + 1)))
        r.ram.x, r.ram.y, r.ram.vy = x, y - 6, 9
        for _ in range(160):
            r.step(Controls(1))
        self.assertEqual(r.valley.cleared, 1)
        r.ram.x, r.ram.y = x, y + 0.15
        r.update_valley((x, y - 0.15))
        self.assertEqual(r.valley.cleared, 1)
        self.assertEqual(r.events.count("checkpoint"), 1)

    def test_upper_valleys_reach_their_thrones_through_all_four_boundaries(self):
        for key in EXPEDITION:
            with self.subTest(valley=key):
                r = self.scene(key)
                driver = Driver(r)
                cleared = []
                for _ in range(160 * 120):
                    old = r.valley.cleared
                    r.step(driver.controls(r.ram))
                    if r.valley.cleared != old:
                        cleared.append(r.valley.cleared)
                        if old < 4:
                            self.assertTrue(any(not p.alive for p in r.world.barriers[old]))
                    if r.status != "running":
                        break
                self.assertEqual(cleared, [1, 2, 3, 4, 5])
                self.assertEqual(r.status, "finished")
                self.assertFalse(r.throne.alive)
                self.assertEqual(r.throne.key, key + "_throne")
                self.assertGreater(r.valley.health, 0)
                self.assertGreater(r.remaining, 0)

    def test_tougher_modular_castles_and_independent_gatehouse_collapse(self):
        walls = []
        thrones = []
        sizes = []
        for key in EXPEDITION:
            r = self.scene(key)
            parts = self.kits[key + "_keep"]["members"]
            sizes.append(len(parts))
            walls.append(self.catalog[key + "_wall"]["strength_kj"])
            thrones.append(r.throne.hp)
            doors = [
                p
                for p in r.world.pieces
                if p.key == key + "_gate"
                and p.owner >= 0
                and r.data["placements"][p.owner]["piece"] == key + "_keep"
            ]
            self.assertGreaterEqual(len(doors), 2)
            first, other = doors[:2]
            cap = first.dependants[0]
            self.assertEqual(cap.key, key + "_arch")
            self.assertTrue(all(p.alive for p in other.dependants))
            r.demolish(first)
            self.assertFalse(cap.alive)
            self.assertTrue(other.alive and all(p.alive for p in other.dependants))
            self.assertTrue(r.throne.alive)
            self.assertGreaterEqual(len([s for s in r.shards if s.key == first.key]), 4)
            self.assertTrue(1.6 < r.throne.y < r.data["length"] - 1.6)
            for part in {p["piece"] for p in parts}:
                for pose in self.catalog[part]["poses"]:
                    self.assertTrue((ASSETS / pose["path"]).is_file())
        for ordered in (walls, thrones, sizes):
            self.assertTrue(all(a < b for a, b in zip(ordered, ordered[1:])))

    def test_editor_roof_bays_recognize_both_eaves_of_a_regional_hall(self):
        for key in EXPEDITION:
            data = read_json(ROOT / "maps" / (key + ".json"))
            data["placements"] = [
                dict(piece=key + "_roof", x=18, y=26, z=3.1),
                dict(piece=key + "_gate", x=18, y=22),
                dict(piece=key + "_window", x=18, y=30),
                dict(piece=key + "_wall", x=22, y=22),
            ]
            r = Race(data, self.catalog, self.kits, self.atlas)
            roof, door, back, neighbour = r.world.pieces[:4]
            self.assertIn(roof, door.dependants)
            self.assertIn(roof, back.dependants)
            self.assertNotIn(roof, neighbour.dependants)
            r.demolish(door)
            self.assertTrue(back.alive and neighbour.alive)
            self.assertFalse(roof.alive)

    def test_old_layouts_get_boundaries_and_old_saves_count_six_distinct_honours(self):
        old = self.scene("harebell", empty=True, legacy=True)
        self.assertEqual(len(old.world.barriers), 4)
        self.assertEqual(old.world.barriers[0][0].y, 143)
        with tempfile.TemporaryDirectory() as d:
            t = Treasury(Path(d) / "campaign.sqlite3")
            for n, key in enumerate(VALLEYS, 1):
                t.save(key, key, Record(25, 5, True, 730))
                self.assertEqual(t.outfit().rank, n)
            t.save("replay", "blackthorn", Record(12, 5, True, 750))
            self.assertEqual(t.outfit().gold, 162)
            self.assertEqual(RANKS[t.outfit().rank], "Duke")
            records = Treasury(t.path).read()
            trophies = {
                self.scene(key).valley.rules["trophy"] for key in records if records[key].won
            }
            self.assertEqual(len(trophies), 6)


if __name__ == "__main__":
    unittest.main()
