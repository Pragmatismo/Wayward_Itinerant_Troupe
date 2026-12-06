"""Arcade course assembly, rolling lifetime, pickups, combat, and player records."""
import math
import os
from pathlib import Path
import sqlite3
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.arcade import AHEAD, Arcade, POWERS, arcade_stats, make_zone
from ramraid.arcade_map import FITTINGS, SPAN, THEMES, WIDTH, Token, plan, seam
from ramraid.campaign import Treasury, Record
from ramraid.common import ASSETS, ROOT, read_json
from ramraid.equipment import Loadout, stats
from ramraid.game import Controls, Pickup, Race, STEP
from ramraid.scoreboard import Scoreboard


class ArcadeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.c = read_json(ASSETS / "catalog.json")
        cls.k = read_json(ASSETS / "prefabs.json")
        cls.atlas = read_json(ASSETS / "sprites/index.json")

    def race(self, mode="timed", seed=23):
        a = Arcade(mode, seed, self.c, self.k)
        self.addCleanup(a.world.close)
        return Race(a.data, self.c, self.k, self.atlas, arcade=a)

    def test_roadside_throwables_swap_only_upward_and_fire_once(self):
        r = self.race()
        z = r.world.zones[0]
        self.assertIsNone(r.held_item)
        self.assertFalse(r.throw())
        opening = next(t for t in z.tokens if t.kind == "rock")
        r.ram.x, r.ram.y = opening.x, opening.y
        r.arcade.advance(r, (r.ram.x, r.ram.y))
        self.assertEqual(r.held_item, "rock")
        self.assertNotIn(opening, z.tokens)
        # Pick up a better item and revisit the two discarded supplies after firing.
        bomb = Token("bomb", r.ram.x, r.ram.y)
        rocket = Token("rocket", r.ram.x, r.ram.y)
        z.tokens.extend((bomb, rocket))
        for _ in range(3):
            r.arcade.advance(r, (r.ram.x, r.ram.y))
        self.assertEqual((r.held_item, bomb.kind, rocket.kind), ("rocket", "rock", "bomb"))
        self.assertEqual(r.score, 0)
        self.assertTrue(r.throw())
        self.assertFalse(r.throw())
        self.assertEqual(r.throws[0].kind, "rocket")
        r.arcade.advance(r, (r.ram.x, r.ram.y))
        self.assertEqual(r.held_item, "bomb")
        self.assertTrue(any(t.kind == "rocket" for t in plan(23, 1)["tokens"]))

    def test_seeded_patterns_seams_full_gates_and_garrisons(self):
        self.assertEqual(plan(11, 3), plan(11, 3))
        self.assertNotEqual(plan(11, 3)["roads"], plan(12, 3)["roads"])
        for seed in (5, 211, 4097):
            themes = []
            powers = set()
            for n in range(30):
                d = plan(seed, n)
                pts = d["roads"][0]["points"]
                self.assertIn((seam(seed, n), n * SPAN), pts)
                self.assertEqual(pts[-1], (seam(seed, n + 1), (n + 1) * SPAN))
                self.assertTrue(all(0 < x < WIDTH for x, _ in pts))
                self.assertTrue(d["hidden"])
                self.assertEqual(d["placements"][d["hidden"][0][0]]["piece"], "pay_chest")
                row = [d["placements"][i] for i in d["fence_ids"]]
                self.assertLessEqual(row[0]["x"] - 2, 0.01)
                self.assertGreaterEqual(row[-1]["x"] + 2, WIDTH - .01)
                self.assertTrue(all(abs(b["x"] - a["x"] - 4) < 1e-5 for a, b in zip(row, row[1:])))
                self.assertEqual(len({p["y"] for p in row}), 1)
                self.assertTrue(all(p["piece"] in self.c or p["piece"] in self.k for p in d["placements"]))
                if d["fort"]:
                    keeps = [p for p in d["placements"] if p["piece"].endswith("_keep")]
                    self.assertEqual(len(keeps), 1)
                    self.assertTrue(any(m["piece"].endswith("_throne") for m in self.k[keeps[0]["piece"]]["members"]))
                themes.append(d["theme"])
                powers.update(t.kind for t in d["tokens"] if t.kind in POWERS)
            for i in range(0, 30, 6):
                self.assertEqual(set(themes[i:i + 6]), set(THEMES))
            self.assertEqual(powers, set(POWERS))
        early, deep = (make_zone(7, n, self.c, self.k) for n in (1, 49))
        self.assertGreater(len(deep.actors), len(early.actors))
        self.assertGreater(deep.boundary[0].hp, early.boundary[0].hp)

    def test_buffer_retires_whole_zones_and_keeps_unique_live_piece_ids(self):
        r = self.race()
        w = r.world
        for i in range(45):
            for future in tuple(w.pending.values()):
                future.result(timeout=5)  # QA may fast-forward; the simulation only polls.
            w.poll(i)
            self.assertLessEqual(len(w.zones), AHEAD + 2)
            self.assertLessEqual(len(w.pending), AHEAD)
            self.assertIn(i, w.zones)
            if i > 1:
                self.assertEqual(w.low, (i - 1) * SPAN)
            z = w.zones[i]
            wall = z.boundary[0]
            self.assertIn(wall, w.query(wall.x - 1, wall.y - 1, wall.x + 1, wall.y + 1))
            ids = [p.uid for live in w.zones.values() for p in live.pieces]
            self.assertEqual(len(ids), len(set(ids)))
        w.close()
        self.assertFalse(w.pending)

    def test_missed_quota_can_be_recovered_after_its_zone_streams_out(self):
        r = self.race()
        a, world = r.arcade, r.world

        def wait_for_builds():
            for future in tuple(world.pending.values()):
                future.result(timeout=5)
            a.advance(r, (r.ram.x, r.ram.y))

        def pass_gate(n):
            wait_for_builds()
            gate = next(p for p in world.zones[n].boundary if p.key.endswith("gate"))
            r.demolish(gate)
            r.ram.x, r.ram.y = gate.x, gate.y + 1
            a.advance(r, (gate.x, gate.y - 1))
            return gate.uid

        gate_id = pass_gate(0)
        remaining = a.remaining_points(0)
        self.assertGreater(remaining, 0)
        self.assertEqual(a.missed, {0})
        for n in (1, 2):
            r.award(a.quota(n) + 500, n)
            pass_gate(n)
        self.assertEqual(a.missed, {0})
        self.assertNotIn(0, world.zones)
        paid_time = r.remaining
        for n in (2, 1, 0):
            wait_for_builds()
            r.ram.y = n * SPAN + 50
            a.advance(r, (r.ram.x, r.ram.y + 1))
            wait_for_builds()
        self.assertEqual(a.current, 0)
        self.assertFalse(next(p for p in world.zones[0].boundary if p.uid == gate_id).alive)
        self.assertEqual(a.remaining_points(0), remaining)
        targets = [p for p in world.zones[0].pieces if p.alive and p.key == "fence"]
        for p in targets:
            r.demolish(p)
            if not a.missed:
                break
        self.assertEqual((a.missed, a.remaining_points(0), r.remaining), (set(), 0, paid_time))

    def test_three_distinct_misses_end_both_arcade_modes(self):
        for mode in ("timed", "destruction"):
            r = self.race(mode)
            a = r.arcade
            for future in tuple(r.world.pending.values()):
                future.result(timeout=5)
            r.world.poll(0)
            for n in range(3):
                gate = next(p for p in r.world.zones[n].boundary if p.key.endswith("gate"))
                r.world.remove(gate)
                r.ram.x, r.ram.y = gate.x, gate.y + 1
                a.advance(r, (gate.x, gate.y - 1))
                if n < 2:
                    a.advance(r, (gate.x, gate.y - 1))
                    self.assertEqual(a.missed, set(range(n+1)))
                    self.assertEqual(r.status, "running")
            self.assertEqual((a.missed, r.status), ({0, 1, 2}, "quota"))
            self.assertGreater(a.health, 0)

    def test_late_forts_tar_and_quota_ceiling(self):
        from ramraid.physics import Ram
        a = self.race().arcade
        self.assertFalse(plan(91, 19)["tar"])
        z = make_zone(91, 40, self.c, self.k)
        self.assertEqual(len(z.data["tar"]), 3)
        self.assertGreater(sum(plan(91, n)["fort"] for n in range(40, 44)), 1)
        a.world.zones[40] = z
        x, y, rx, ry = z.data["tar"][0]
        self.assertEqual(a.world.surface(x, y), "tar")
        ram = Ram(x, y - ry * .9)
        ram.vy = 18
        for _ in range(1200):
            surface = a.world.surface(ram.x, ram.y)
            ram.step(Controls(1), surface, STEP)
            if surface != "tar":
                break
            self.assertLessEqual(ram.speed, 1.851)
        self.assertGreater(ram.y, y + ry)
        self.assertNotEqual(surface, "tar")
        self.assertEqual(a.quota(100_000), 3450)

    def test_hidden_cache_fittings_and_velocity_survive_on_the_spot(self):
        r = self.race()
        z = r.world.zones[0]
        uid, kind = next(iter(z.secrets.items()))
        chest = next(p for p in z.pieces if p.uid == uid)
        r.ram.x, r.ram.y = chest.x, chest.y
        before = len(z.tokens)
        r.arcade.advance(r, (r.ram.x, r.ram.y))
        self.assertEqual(len(z.tokens), before)
        r.demolish(chest)
        self.assertEqual(len(z.tokens), before + 1)
        r.demolish(chest)
        self.assertEqual(len(z.tokens), before + 1)
        r.ram.vx, r.ram.vy, r.ram.yaw, r.ram.stamina = -4, 8, 1.2, 42
        r.arcade.advance(r, (chest.x, chest.y))
        self.assertNotEqual(r.loadout, Loadout())
        self.assertEqual(len(z.tokens), before)
        for kind in FITTINGS:
            for _ in range(8):
                r.arcade.collect(r, Token(kind, r.ram.x, r.ram.y))
        self.assertEqual((r.loadout.head, r.loadout.shaft, r.loadout.bearers), ("maul", "heartwood", "vanguard"))
        self.assertEqual(r.loadout.riders, ("firebow", "firebow", "trebuchet"))
        self.assertEqual(r.riders.fittings, r.loadout.riders)
        self.assertEqual(r.display_fit, r.loadout)
        self.assertEqual(r.ram.mass, arcade_stats(r.loadout).mass)
        self.assertEqual((r.ram.vx, r.ram.vy, r.ram.yaw, r.ram.stamina), (-4, 8, 1.2, 42))
        fresh = self.race()
        self.assertEqual(fresh.loadout, Loadout())

    def test_powers_change_damage_speed_and_arrow_volleys_then_expire(self):
        r = self.race("destruction")
        a = r.arcade
        z = r.world.zones[0]
        for kind in ("rapid", "blast", "ward", "haste", "might"):
            a.collect(r, Token(kind, r.ram.x, r.ram.y))
        self.assertEqual(r.riders.fittings[0], "bow")
        self.assertEqual(r.loadout.rider1, "empty")
        self.assertEqual(r.ram.vy, 4)
        r.hurt(1000)
        self.assertEqual(a.health, 100)
        targets = z.boundary[8:10]
        r.ram.x, r.ram.y = targets[0].x, targets[0].y - 8
        r.riders.release(r, 0, "bow", targets[0])
        shot = r.riders.shots.pop()
        self.assertTrue(shot.explosive)
        r.riders.land(r, shot)
        self.assertTrue(all(not p.alive for p in targets))
        r.riders.ready[0] = 1.0
        r.riders.step(r, .1)
        self.assertAlmostEqual(r.riders.ready[0], .625)
        a.collect(r, Token("breach", r.ram.x, r.ram.y))
        p = z.boundary[13]
        r.ram.x, r.ram.y = p.x, p.y
        r.ram.vx = r.ram.vy = 0
        r.collisions()
        self.assertFalse(p.alive)
        r.ram.x, r.ram.y = seam(a.seed, 0), 6
        for kind in POWERS:
            r.boosts[kind] = STEP / 2
        r.step(Controls())
        self.assertFalse(any(r.boosts.values()))
        self.assertEqual(r.riders.fittings, r.loadout.riders)
        r.hurt(10)
        self.assertEqual(a.health, 90)

    def test_timed_gates_pay_once_destruction_only_ends_on_health_and_gold_is_score(self):
        r = self.race()
        a = r.arcade
        p = min(r.world.zones[0].boundary, key=lambda p: abs(p.x - seam(a.seed, 1)))
        start = (p.x, p.y - 1)
        r.ram.x, r.ram.y = p.x, p.y + 1
        r.remaining = 5
        a.advance(r, start)
        self.assertEqual((a.cleared, r.remaining), (0, 5))
        r.demolish(p)
        a.advance(r, start)
        self.assertEqual(a.cleared, 1)
        paid = r.remaining
        self.assertGreater(paid, 5)
        a.advance(r, start)
        self.assertEqual(r.remaining, paid)
        r.remaining = 0
        r.step(Controls())
        self.assertEqual(r.status, "timeout")
        other = self.race("destruction")
        other.remaining = 0
        for _ in range(120):
            other.step(Controls())
        self.assertEqual(other.status, "running")
        other.loot.append(Pickup("coin", other.ram.x, other.ram.y, 0, 0, age=.2))
        points = other.score
        other.effects(.01)
        self.assertEqual((other.gold, other.score - points), (0, other.arcade.coin_points))
        other.hurt(120)
        other.step(Controls())
        self.assertEqual(other.status, "wrecked")

    def test_score_order_ties_outside_podium_persistence_and_separate_campaign_reset(self):
        with tempfile.TemporaryDirectory() as loc:
            path = Path(loc)
            board = Scoreboard(path / "arcade.sqlite3")
            self.assertEqual(board.record("A", "timed", 400, 1, 180), 1)
            self.assertEqual(board.record("A", "timed", 400, 1, 180), 1)
            self.assertEqual(board.record("B", "timed", 400, 1, 190), 2)
            self.assertEqual(board.record("C", "timed", 300, 0, 139), 3)
            self.assertEqual(board.record("D", "timed", 100, 0, 81), 4)
            self.assertEqual(board.record("E", "destruction", 1, 0, 6), 1)
            treasury = Treasury(path / "campaign.sqlite3")
            treasury.save("jim", "crown", Record(2000, 5, True, 5200))
            treasury.equip("head", "wedge")
            treasury.reset()
            self.assertEqual(treasury.read(), {})
            self.assertEqual(treasury.outfit().loadout, Loadout())
            self.assertEqual(treasury.outfit().gold, 0)
            later = Scoreboard(board.path)
            self.assertEqual([e.score for e in later.top("timed")], [400, 400, 300, 100])
            self.assertEqual([e.score for e in later.top("destruction")], [1])


try:
    import play
    import pygame as pg
    from ramraid.app import App
    from ramraid.render import font, glyph, hud_text
except (ImportError, SystemExit):
    pg = None


@unittest.skipIf(pg is None, "Pygame CE is required for the menu")
class ArcadeMenuTests(unittest.TestCase):
    def setUp(self):
        data = tempfile.TemporaryDirectory()
        self.addCleanup(data.cleanup)
        env = patch.dict(os.environ, {"RAMRAID_DATA": data.name, "SDL_VIDEODRIVER": "dummy",
                                      "SDL_AUDIODRIVER": "dummy"})
        env.start()
        self.addCleanup(env.stop)
        self.app = App(read_json(ROOT / "maps/outskirts.json"), window=(864, 540))

    def tearDown(self):
        self.app.dispose_arcade()
        hud_text.cache_clear()
        glyph.cache_clear()
        font.cache_clear()
        pg.quit()

    def click(self, x, y):
        a = self.app
        a.draw()
        rect = a.display_rect()
        pos = (rect.left + round(x * rect.w / 1152), rect.top + round(y * rect.h / 720))
        a.handle(pg.event.Event(pg.MOUSEBUTTONDOWN, button=1, pos=pos))

    def key(self, key, up=False):
        self.app.handle(pg.event.Event(pg.KEYUP if up else pg.KEYDOWN, key=key, mod=0))

    def test_sound_tab_music_controls_apply_live_and_persist(self):
        from ramraid.settings import Preferences

        app = self.app
        self.click(131, 664)
        self.assertEqual(app.prefs.music, 40)
        self.assertEqual(app.prefs.music_categories, {"normal": True, "odd": True, "swears": True})
        self.click(824, 440)  # Music down.
        self.click(824, 293)  # Master down.
        self.assertEqual((app.prefs.music, app.prefs.master), (30, 90))
        self.assertAlmostEqual(pg.mixer.music.get_volume(), .27, delta=1/128)
        for x in (220, 480, 740):
            self.click(x, 545)
        self.assertFalse(any(app.prefs.music_categories.values()))
        self.assertFalse(pg.mixer.music.get_busy())
        self.assertFalse(app.audio.muted)
        # Nine controls precede the first checkbox. Tab to Odd, then tick it.
        for _ in range(10):
            self.key(pg.K_TAB)
            self.key(pg.K_TAB, True)
        self.key(pg.K_SPACE)
        restored = Preferences(app.prefs.path)
        self.assertEqual(restored.music, 30)
        self.assertEqual(restored.music_categories, {"normal": False, "odd": True, "swears": False})

    def test_titles_both_scoreboards_retry_rebinding_and_reset(self):
        app = self.app
        self.click(131, 664)
        self.assertEqual(app.mode, "settings")
        self.click(383, 167)
        self.click(648, 521)  # Primary Hazzar binding.
        self.key(pg.K_x)
        self.key(pg.K_x, True)
        self.assertTrue(app.prefs.held("boost", {pg.K_x}))
        self.click(584, 168)
        self.click(551, 329)
        self.assertEqual(app.prefs.text_size, 115)
        self.key(pg.K_ESCAPE)
        self.key(pg.K_ESCAPE, True)
        self.click(265, 475)
        self.assertEqual(app.race.arcade.mode, "destruction")
        self.key(pg.K_x)
        self.assertEqual(app.race.ram.stamina, 75)
        app.race.score = 706
        app.race.arcade.health = 0
        app.advance(.02)
        self.assertEqual(app.mode, "aftermath")
        app.race.aftermath = 3.2
        app.advance(.02)
        app.draw()
        self.assertEqual((app.mode, app.arcade_rank), ("results", 1))
        self.click(684, 522)
        self.assertEqual((app.mode, app.settings.mode), ("settings", "destruction"))
        self.assertEqual([row.score for row in app.settings.rows], [706])
        self.click(241, 227)
        self.assertFalse(app.settings.rows)
        self.click(207, 633)
        self.click(105, 473)
        app.race.score = 325
        app.race.remaining = 0
        app.advance(.02)
        app.race.aftermath = 3.2
        app.advance(.02)
        self.assertEqual(app.arcade_rank, 1)
        self.click(470, 524)
        self.assertEqual(app.race.score, 0)
        self.assertEqual(len(app.board.top("timed")), 1)
        self.key(pg.K_ESCAPE)
        self.key(pg.K_t)
        self.assertEqual(app.mode, "title")
        app.treasury.save("old", "crown", Record(221, 5, True, 500))
        app.treasury.equip("head", "wedge")
        self.click(112, 667)
        self.click(909, 165)
        self.click(280, 409)
        self.key(pg.K_ESCAPE)
        self.assertEqual(app.treasury.outfit().loadout.head, "wedge")
        self.click(278, 409)
        self.click(280, 455)
        self.assertEqual(app.treasury.outfit().gold, 0)
        self.assertEqual(app.treasury.outfit().loadout, Loadout())
        from ramraid.settings import Preferences
        prefs = Preferences(app.prefs.path)
        self.assertEqual((prefs.keys["boost"][0], prefs.text_size), (pg.K_x, 115))
        self.assertEqual(app.board.top("destruction")[0].score, 706)

    def test_destruction_hud_omits_timer_and_board_ignores_abandoned_runs(self):
        a = self.app
        a.start_arcade("destruction", 911)
        canvas = pg.Surface((1152, 720))
        colour = (41, 58, 62)
        canvas.fill(colour)
        a.art.hud(canvas, a.race)
        rect = pg.Rect(464, 5, 226, 69)
        empty = pg.Surface(rect.size)
        empty.fill(colour)
        self.assertEqual(pg.image.tobytes(canvas.subsurface(rect), "RGB"), pg.image.tobytes(empty, "RGB"))
        a.to_title()
        self.assertFalse(a.board.top("destruction"))
        a.start_arcade("timed", 911)
        a.art.hud(canvas, a.race)
        self.assertNotEqual(pg.image.tobytes(canvas.subsurface(rect), "RGB"), pg.image.tobytes(empty, "RGB"))


if __name__ == "__main__":
    unittest.main()
