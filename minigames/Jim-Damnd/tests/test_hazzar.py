"""Regression coverage for impulse direction, the boost reserve and the live driving overlay."""

import math
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.common import ASSETS, ROOT, WIDTH, HEIGHT, read_json
from ramraid.game import Arrow, Controls, Pickup, Race, STEP
from ramraid.physics import HAZZAR_COST, Ram

try:
    import play
    import pygame as pg
    from ramraid.app import App
    from ramraid.render import font, glyph, hud_text
    from ramraid import hud_art
except (ImportError, SystemExit):
    pg = None


class CrewHandlingTests(unittest.TestCase):
    def skid(self, **moves):
        ram = Ram(0, 0)
        ram.vx, ram.vy = 12, 2
        for _ in range(60):
            ram.step(Controls(**moves), "road", STEP)
        return ram

    def test_opposite_recoveries_and_plant_priority(self):
        lift = self.skid(lift=True)
        plant = self.skid(plant=True)
        both = self.skid(lift=True, plant=True)
        self.assertGreater(lift.angle, math.radians(55))
        self.assertGreater(lift.speed, 11)
        self.assertLess(abs(plant.vx), 3.5)
        self.assertGreater(plant.vy, 9)
        self.assertLess(plant.speed, lift.speed)
        self.assertEqual((both.vx, both.vy, both.angle), (plant.vx, plant.vy, plant.angle))

    def test_lift_releases_and_preserves_straight_reverse(self):
        ram = Ram(0, 0)
        ram.vy = -3
        for _ in range(20):
            ram.step(Controls(lift=True), "road", STEP)
        self.assertAlmostEqual(math.sin(ram.angle), 0)
        ram.vx, ram.vy = 10, 4
        for _ in range(5):
            ram.step(Controls(lift=True), "road", STEP)
        angle = ram.angle
        ram.step(Controls(), "road", STEP)
        self.assertTrue(0 < angle < .2)
        self.assertLess(abs(ram.angle - angle), .002)


class ValleyBankTests(unittest.TestCase):
    def carve(self, vx, vy, *, push=0, side=1, lock=0):
        ram = Ram(50 + 38 * side, 50)
        ram.course_width, ram.bank_width = 100, 12
        ram.vx, ram.vy = vx * side, vy
        ram.angle = math.atan2(ram.vx, vy)
        highest = 0
        for tick in range(360):
            ctl = Controls(push, left_lock=lock < 0 and tick > 36,
                           right_lock=lock > 0 and tick > 36)
            ram.step(ctl, "meadow", STEP)
            depth = ram.bank_width - min(ram.x, ram.course_width - ram.x)
            highest = max(highest, depth)
            self.assertLess(depth, ram.bank_width - 1.6)
            if tick and depth <= 0:
                return ram, highest
        self.fail("Ram stayed on the bank")

    def test_shallow_carve_conserves_speed_and_crew_pumps_the_descent(self):
        entry = math.hypot(4, 12)
        coast, shallow = self.carve(4, 12)
        pumped, _ = self.carve(4, 12, push=1)
        self.assertGreater(coast.vy, 11)
        self.assertLess(coast.vx, 0)
        self.assertTrue(.95 * entry < coast.speed < entry)
        self.assertTrue(entry < pumped.speed < 1.17 * entry)
        reflected, steep = self.carve(12, 0)
        self.assertGreater(steep, 2 * shallow)
        self.assertLess(reflected.vx, -10)
        self.assertLess(math.sin(reflected.angle), 0)
        mirror, _ = self.carve(4, 12, side=-1)
        self.assertAlmostEqual(coast.vx, -mirror.vx, places=7)
        self.assertAlmostEqual(coast.vy, mirror.vy, places=7)

    def test_lock_choice_controls_the_pivot_without_cancelling_rollback(self):
        left, _ = self.carve(10, 5, push=1, lock=-1)
        right, _ = self.carve(10, 5, push=1, lock=1)
        difference = (right.angle - left.angle + math.pi) % math.tau - math.pi
        self.assertGreater(difference, math.radians(60))
        for ram in (left, right):
            self.assertLess(ram.vx, -8)
            self.assertGreater(ram.vy, 4)


class ShoutTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.course = read_json(ROOT / "maps/crown.json")
        cls.catalog = read_json(ASSETS / "catalog.json")
        cls.kits = read_json(ASSETS / "prefabs.json")
        cls.atlas = read_json(ASSETS / "sprites/index.json")

    def scene(self):
        return Race(dict(self.course, placements=[]), self.catalog, self.kits, self.atlas)

    def test_forward_and_reverse_add_momentum_along_the_current_heading(self):
        for reverse in (False, True):
            with self.subTest(reverse=reverse):
                r = Ram(48, 80)
                r.angle = 0.73
                r.vx, r.vy, r.yaw = -8, 4, 0.2
                side_x, side_y = math.cos(r.angle), -math.sin(r.angle)
                lateral = r.vx * side_x + r.vy * side_y
                before = r.forward_speed
                self.assertTrue(r.surge(reverse=reverse))
                self.assertAlmostEqual(r.vx * side_x + r.vy * side_y, lateral)
                self.assertAlmostEqual(r.yaw, 0.2)
                delta = (r.forward_speed - before) * (-1 if reverse else 1)
                self.assertGreater(delta, 6.5)
                self.assertEqual(r.stamina, 100 - HAZZAR_COST)
        light, heavy = Ram(0, 0), Ram(0, 0, mass=1800)
        for vehicle in (light, heavy):
            vehicle.surge()
        self.assertAlmostEqual(light.mass * light.vy, heavy.mass * heavy.vy)
        self.assertLess(heavy.vy, light.vy)

    def test_locked_wheels_apply_the_impulse_to_the_free_side(self):
        for reverse in (True, False):
            straight, left, right = [Ram(0, 0) for _ in range(3)]
            for r in (straight, left, right):
                r.vx = 6
            straight.surge(reverse)
            left.surge(reverse, left_lock=True)
            right.surge(reverse, right_lock=True)
            self.assertAlmostEqual(left.vy, straight.vy / 2)
            self.assertAlmostEqual(right.vy, left.vy)
            self.assertEqual((left.vx, right.vx), (6, 6))
            self.assertAlmostEqual(left.yaw, -right.yaw)
            self.assertGreater(-left.yaw if not reverse else left.yaw, 1.25)
        stopped = Ram(0, 0)
        self.assertFalse(stopped.surge(left_lock=True, right_lock=True))
        self.assertEqual((stopped.stamina, stopped.speed, stopped.yaw), (100, 0, 0))

    def test_empty_and_partial_charges_and_normal_handling(self):
        r = self.scene()
        for i in range(4):
            self.assertTrue(r.shout())
            self.assertEqual(r.ram.stamina, 100 - (i + 1) * HAZZAR_COST)
        velocity = (r.ram.vx, r.ram.vy, r.ram.yaw)
        self.assertFalse(r.shout())
        self.assertEqual((r.ram.vx, r.ram.vy, r.ram.yaw), velocity)
        self.assertEqual(r.events.count("hazzar"), 4)
        full = Ram(0, 0)
        empty = Ram(0, 0)
        empty.stamina = 0
        for ctl in (Controls(1, 0.4), Controls(1, left_lock=True), Controls(), Controls(-1, 0.2)):
            for _ in range(120):
                full.step(ctl, "road", STEP)
                empty.step(ctl, "road", STEP)
            self.assertEqual(
                (full.x, full.y, full.yaw, full.speed), (empty.x, empty.y, empty.yaw, empty.speed)
            )
        light = Ram(0, 0)
        light.stamina = 6
        normal = Ram(0, 0)
        light.surge()
        normal.surge()
        self.assertAlmostEqual(light.vy, normal.vy * 6 / HAZZAR_COST)
        self.assertEqual(light.stamina, 0)

    def test_only_shouts_spend_charge_and_loot_refills_it(self):
        r = self.scene()
        r.ram.stamina = 15
        for ctl in (Controls(1), Controls(), Controls(-1), Controls(steer=1, right_lock=True)):
            for _ in range(120):
                r.step(ctl)
        self.assertEqual(r.ram.stamina, 15)
        r.arrows.append(Arrow(r.ram.x, r.ram.y + 2, r.ram.x, r.ram.y, 0.99, 1))
        r.effects(0.02)
        self.assertLess(r.valley.health, 100)
        self.assertEqual(r.ram.stamina, 15)
        for kind, gain in (("apple", 6), ("ale", 12), ("grain", 8), ("coin", 0)):
            before = r.ram.stamina
            r.loot.append(Pickup(kind, r.ram.x, r.ram.y, 0, 0, 0.2))
            r.effects(STEP)
            self.assertEqual(r.ram.stamina, before + gain)
        r.ram.stamina = 99
        r.loot.append(Pickup("apple", r.ram.x, r.ram.y, 0, 0, 0.2))
        r.effects(STEP)
        self.assertEqual(r.ram.stamina, 100)
        r.status = "timeout"
        self.assertFalse(r.shout())
        self.assertEqual(r.ram.stamina, 100)


@unittest.skipIf(pg is None, "Pygame CE is needed for driving input and rendering")
class DrivingDisplayTests(unittest.TestCase):
    def setUp(self):
        self.profile = tempfile.TemporaryDirectory()
        self.addCleanup(self.profile.cleanup)
        env = patch.dict(
            os.environ,
            {
                "SDL_VIDEODRIVER": "dummy",
                "SDL_AUDIODRIVER": "dummy",
                "RAMRAID_DATA": self.profile.name,
            },
        )
        env.start()
        self.addCleanup(env.stop)
        self.app = App(read_json(ROOT / "maps/outskirts.json"), mute=True)

    def tearDown(self):
        hud_text.cache_clear()
        glyph.cache_clear()
        font.cache_clear()
        pg.quit()

    def key(self, key, down=True, repeat=False):
        self.app.handle(
            pg.event.Event(pg.KEYDOWN if down else pg.KEYUP, key=key, mod=0, repeat=repeat)
        )

    def test_crew_key_taps_and_held_keys_reach_the_physics_tick(self):
        app = self.app
        self.key(pg.K_RETURN)
        self.key(pg.K_RETURN, False)
        self.addCleanup(app.race.world.close)
        for key, action in ((pg.K_LSHIFT, "lift"), (pg.K_RSHIFT, "lift"),
                            (pg.K_LCTRL, "plant"), (pg.K_RCTRL, "plant")):
            with patch.object(app.race, "step", wraps=app.race.step) as step:
                self.key(key)
                self.key(key, False)
                app.advance(2 * STEP)
                self.assertTrue(getattr(step.call_args_list[0].args[0], action))
                self.assertFalse(getattr(step.call_args_list[1].args[0], action))
                self.key(key)
                app.advance(2 * STEP)
                self.assertTrue(getattr(step.call_args.args[0], action))
                self.key(key, False)

    def test_throw_keys_hud_pause_and_legacy_bindings(self):
        from ramraid.arcade_map import Token
        from ramraid.settings import Preferences
        from ramraid.storage import write_atomic
        app = self.app
        self.key(pg.K_RETURN)
        r = app.race
        self.addCleanup(r.world.close)
        self.key(pg.K_RETURN, False)
        blank = pg.Surface((WIDTH, HEIGHT), pg.SRCALPHA)
        slot = pg.Rect(WIDTH//2-100, HEIGHT-50, 200, 50)
        app.art.hud(blank, r)
        self.assertFalse(blank.subsurface(slot).get_bounding_rect())
        for key, kind in ((pg.K_b, "rock"), (pg.K_RETURN, "bomb"), (pg.K_b, "rocket")):
            r.arcade.collect(r, Token(kind, r.ram.x, r.ram.y))
            app.art.hud(blank, r)
            self.assertTrue(blank.subsurface(slot).get_bounding_rect())
            self.key(key)
            self.key(key, repeat=True)
            self.key(key, False)
            self.assertEqual(app.mode, "race")
            self.assertIsNone(r.held_item)
            self.assertEqual(r.throws[-1].kind, kind)
            app.draw()
        self.assertEqual(len(r.throws), 3)
        self.key(pg.K_p)
        self.assertEqual(app.mode, "pause")
        self.key(pg.K_RETURN)
        self.assertEqual(app.mode, "race")
        old = {k: v.copy() for k, v in app.prefs.keys.items() if k not in ("throw", "lift", "plant")}
        old["lock_left"][1] = pg.K_LSHIFT
        old["boost"][0] = pg.K_b
        write_atomic(app.prefs.path, {"keys": old})
        migrated = Preferences(app.prefs.path)
        self.assertEqual(migrated.keys["boost"], [pg.K_b, None])
        self.assertEqual(migrated.keys["lift"], [pg.K_RSHIFT, None])
        self.assertEqual(migrated.keys["lock_left"], old["lock_left"])
        self.assertEqual(migrated.keys["throw"], [pg.K_RETURN, None])
        migrated.save()
        self.assertEqual(Preferences(app.prefs.path).keys, migrated.keys)

    def test_default_window_scales_up_and_fits_the_desktop(self):
        from ramraid.app import default_window_size
        self.assertEqual(default_window_size((3840, 2160)), (WIDTH * 2, HEIGHT * 2))
        for w, h in ((800, 600), (1366, 768), (1920, 1080)):
            x, y = default_window_size((w, h))
            self.assertLess(x, w)
            self.assertLess(y, h)
            self.assertAlmostEqual(x / y, WIDTH / HEIGHT, places=2)
        self.assertGreater(default_window_size((1920, 1080))[0], WIDTH)
        self.assertEqual(self.app.window.get_size(), default_window_size(pg.display.get_desktop_sizes()[0]))

    def test_keyboard_edges_locks_reverse_and_arcade_editor_shortcuts(self):
        app = self.app
        self.key(pg.K_SPACE)  # Space starts Timed Arcade from the title.
        r = app.race
        self.key(pg.K_SPACE, repeat=True)
        self.assertEqual(r.ram.stamina, 100)
        self.key(pg.K_SPACE, False)
        self.key(pg.K_e)
        self.assertEqual(app.mode, "race")
        self.key(pg.K_SPACE)
        self.key(pg.K_SPACE, repeat=True)
        self.key(pg.K_SPACE, False)  # Whole tap fits between display frames.
        self.assertEqual(r.ram.stamina, 75)
        self.assertGreater(r.ram.yaw, 1.25)
        self.assertGreater(r.ram.vy, 3)
        app.advance(STEP / 3)
        app.advance(STEP * 6)
        self.assertEqual(r.locked, (False, True))
        self.assertEqual(r.ram.stamina, 75)
        self.key(pg.K_e, False)
        self.key(pg.K_r)
        app.advance(STEP)
        self.assertEqual(r.locked, (False, False))
        self.key(pg.K_q)
        app.advance(STEP)
        self.assertEqual(r.locked, (True, False))
        self.key(pg.K_q, False)
        self.key(pg.K_DOWN)
        before = r.ram.forward_speed
        self.key(pg.K_SPACE)
        self.assertLess(r.ram.forward_speed, before - 6.5)
        self.assertEqual(r.ram.stamina, 50)
        self.key(pg.K_SPACE, False)
        self.key(pg.K_ESCAPE)
        self.key(pg.K_SPACE)
        self.assertEqual(r.ram.stamina, 50)
        self.key(pg.K_SPACE, False)
        self.key(pg.K_ESCAPE)
        app.handle(pg.event.Event(pg.WINDOWFOCUSLOST))
        self.assertFalse(app.held_keys)
        self.key(pg.K_ESCAPE)
        self.key(pg.K_F2)
        self.assertEqual(app.mode, "settings")
        app.draw()
        self.assertEqual(app.settings.tab, 5)
        from ramraid.handling import GROUPS
        app.settings.set_value(app, GROUPS["Drive"][0], 2.5)
        before = r.time
        app.advance(.1)
        self.assertEqual(r.time, before)
        self.key(pg.K_ESCAPE)
        self.assertEqual(app.mode, "race")
        self.assertIs(app.race, r)
        self.assertEqual(r.ram.handling["drive"], 2.5)
        app.advance(STEP)
        self.assertTrue(app.custom_run)

    def test_handling_numeric_entry_survives_restart_and_test_drive_is_isolated(self):
        from ramraid.handling import DEFAULTS, GROUPS
        from ramraid.settings import Preferences
        from ramraid.riders import DEFENDERS
        app = self.app
        self.key(pg.K_F2)
        app.draw()
        f = app.settings
        self.assertEqual(app.prefs.handling, DEFAULTS)
        # Two page controls, then minus, editable number, plus per row.
        f.controls[3]()
        for char in "1.72":
            f.key(app, ord(char), char)
        f.key(app, pg.K_RETURN)
        self.assertEqual(Preferences(app.prefs.path).handling["drive"], 1.72)
        for i in range(len(GROUPS)):
            f.group = i
            app.draw()
        app.handling_test()
        race = app.race
        self.assertFalse(any(p.alive and p.spec.get("behavior") in DEFENDERS for p in race.world.actors))
        start = race.remaining
        for _ in range(120):
            app.advance(STEP, Controls(push=1))
        self.assertEqual(race.remaining, start)
        self.assertIsNone(app.run_token)
        app.draw()
        app.back()
        self.assertEqual((app.mode, f.tab), ("settings", 5))

    def test_gold_flash_fades_even_when_the_last_shout_empties_the_bar(self):
        app = self.app
        app.start_arcade("destruction", 13)
        r = app.race
        self.addCleanup(r.world.close)
        r.ram.stamina = 1
        self.assertTrue(r.shout())
        self.assertEqual(r.ram.stamina, 0)
        dst = pg.Surface((WIDTH, HEIGHT))
        samples = []
        for age in (0, .25, .5, .75):
            r.time = age
            app.art.hud(dst, r)
            samples.append(dst.get_at((WIDTH-49, HEIGHT-34)))
        self.assertGreater(samples[0].r, samples[1].r)
        self.assertGreater(samples[1].r, samples[2].r)
        self.assertEqual(samples[2], samples[3])

    def test_health_bands_and_critical_pulse(self):
        for val, tint in (
            (1, hud_art.GREEN),
            (0.501, hud_art.GREEN),
            (0.50, hud_art.AMBER),
            (0.251, hud_art.AMBER),
            (0.25, hud_art.RED),
            (0.05, hud_art.RED),
        ):
            self.assertEqual(hud_art.health_style(val, 0), (tint, None))
        bright, hi = hud_art.health_style(0.049, 0)
        dim, lo = hud_art.health_style(0.049, 1 / 3.2)
        self.assertGreater(hi, lo)
        self.assertNotEqual(bright, dim)
        cap = hud_text("Health", 17)
        box = pg.Rect(12, 12, 220, 29)
        canvas = self.app.canvas
        hud_art.gauge(canvas, box, 0.01, bright, cap, alarm=hi)
        bright_pixel = canvas.get_at((32, 26))
        hud_art.gauge(canvas, box, 0.01, dim, cap, alarm=lo)
        self.assertNotEqual(canvas.get_at((32, 26)), bright_pixel)

    def test_throne_fireworks_leave_the_driving_line_clear_and_fittings_fade(self):
        from ramraid import defence_art
        from ramraid.arcade import NOTICE_TIME
        from ramraid.arcade_map import Token
        self.app.start_arcade("destruction", 81)
        race = self.app.race
        self.addCleanup(race.world.close)
        surface = pg.Surface((WIDTH, HEIGHT), pg.SRCALPHA)
        defence_art.salute(surface, 163, 1.15)
        for x in (0, 3 * WIDTH // 4):
            self.assertTrue(surface.subsurface((x, 0, WIDTH // 4, HEIGHT)).get_bounding_rect())
        self.assertFalse(surface.subsurface((WIDTH // 4, 0, WIDTH // 2, HEIGHT)).get_bounding_rect())
        surface.fill((0, 0, 0, 0))
        defence_art.salute(surface, 163, 4)
        self.assertFalse(surface.get_bounding_rect())
        race.arcade.collect(race, Token("shaft", 0, 0))
        for scale in (1.0, 1.3):
            def message(now):
                surface.fill((0, 0, 0, 0))
                top = defence_art.reward_text(surface, race.arcade, now, scale, hud_text)
                return surface.get_bounding_rect(), top, pg.mask.from_surface(surface, 180).count()
            rect, top, opaque = message(race.time)
            self.assertGreaterEqual(top, HEIGHT - 125)
            self.assertGreaterEqual(rect.top, top)
            self.assertTrue(245 < rect.left < rect.right < WIDTH - 245)
            self.assertGreater(opaque, 400)
            self.assertLess(message(race.time + NOTICE_TIME - .15)[2], opaque)
        race.time += NOTICE_TIME
        race.arcade.rewards_tick(race)
        self.assertFalse(message(race.time)[0])

    def test_new_stage_name_appears_only_after_a_breach_then_fades(self):
        app = self.app
        app.open_campaign()
        app.inspect_valley("crown")
        app.launch_valley()
        r = app.race
        dst = pg.Surface((WIDTH, HEIGHT))
        back = (72, 83, 93)
        rect = pg.Rect(WIDTH // 2 - 250, HEIGHT - 78, 500, 77)

        def image():
            dst.fill(back)
            app.art.hud(dst, r)
            return pg.image.tobytes(dst.subsurface(rect), "RGB")

        baseline = image()
        for point in (
            (19, 16),
            (WIDTH // 2 - 62, 17),
            (WIDTH - 200, 28),
            (WIDTH - 60, HEIGHT - 115),
        ):
            self.assertEqual(dst.get_at(point)[:3], back)
        r.valley.cleared = 1
        r.valley.stage_at = 2
        r.time = 2
        first = image()
        self.assertNotEqual(first, baseline)
        r.time = 5
        self.assertEqual(image(), first)
        r.time = 5.6
        fading = image()
        self.assertNotIn(fading, (first, baseline))
        r.time = 6.21
        self.assertEqual(image(), baseline)
        r.boosts["might"] = 5
        image()
        self.assertNotEqual(dst.get_at((WIDTH - 230, 100))[:3], back)


if __name__ == "__main__":
    unittest.main()
