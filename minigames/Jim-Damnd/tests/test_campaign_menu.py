"""A complete menu, driving, retreat and reopen sequence through Pygame."""

import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
try:
    import play
    import pygame as pg
    from ramraid.app import App
    from ramraid.render import font, glyph
    from ramraid import workshop as armory
except (ImportError, SystemExit):
    pg = None

from ramraid.common import ROOT, read_json
from ramraid.game import STEP, Controls
from ramraid.campaign import Record
from test_campaign import Driver


@unittest.skipIf(pg is None, "Install pygame-ce to exercise its menu")
class CampaignMenuTests(unittest.TestCase):
    def tearDown(self):
        # The next test starts a fresh SDL font subsystem.
        glyph.cache_clear()
        font.cache_clear()
        pg.quit()

    @staticmethod
    def swipe(app, key):
        app.handle(pg.event.Event(pg.KEYDOWN, key=key, mod=0))
        app.handle(pg.event.Event(pg.KEYUP, key=key, mod=0))

    @staticmethod
    def point(app, logical):
        rect = app.display_rect()
        return (
            rect.x + int(logical[0] * rect.width / 1152),
            rect.y + int(logical[1] * rect.height / 720),
        )

    def click(self, app, logical):
        app.draw()
        app.handle(pg.event.Event(pg.MOUSEBUTTONDOWN, button=1, pos=self.point(app, logical)))

    def test_bench_purchase_berths_medal_hover_and_live_campaign_loadout(self):
        with tempfile.TemporaryDirectory() as d, patch.dict(
            os.environ, {"RAMRAID_DATA": d, "SDL_VIDEODRIVER": "dummy", "SDL_AUDIODRIVER": "dummy"}
        ):
            app = App(read_json(ROOT / "maps/outskirts.json"), window=(940, 520), mute=True)
            self.swipe(app, pg.K_v)
            self.assertEqual(app.mode, "audience")
            self.swipe(app, pg.K_RETURN)
            self.click(app, (575, 83))
            self.assertEqual(app.mode, "keep")
            with patch.object(armory, "medal", wraps=armory.medal) as icons:
                app.draw()
                self.assertFalse(icons.called)
                self.swipe(app, pg.K_c)
                app.draw()
                self.assertFalse(icons.called)
            self.swipe(app, pg.K_ESCAPE)
            self.click(app, (575, 168))
            self.assertEqual((app.mode, app.bench.part), ("fitting", "head"))
            self.swipe(app, pg.K_DOWN)
            self.swipe(app, pg.K_RETURN)
            self.assertEqual(app.outfit.gold, 0)
            self.assertEqual(app.outfit.loadout.head, "bronze")
            self.assertIn("more gold", app.flash_msg)
            app.treasury.save("return", "crown", Record(420, 5, True, 5780))
            app.open_campaign()
            self.swipe(app, pg.K_h)
            self.swipe(app, pg.K_1)
            self.click(app, (735, 223))  # preview Iron Wedge
            before = app.outfit
            app.draw()
            self.assertEqual(before, app.outfit)
            self.click(app, (800, 597))
            self.assertEqual(app.outfit.gold, 372)
            self.assertEqual(app.outfit.loadout.head, "wedge")
            self.click(app, (800, 597))
            self.assertEqual(app.outfit.gold, 372)
            self.swipe(app, pg.K_ESCAPE)
            self.click(app, (163, 385))
            self.assertEqual(app.bench.slot(), "rider2")
            self.click(app, (748, 353))
            self.click(app, (800, 597))
            self.assertEqual(app.outfit.loadout.riders, ("empty", "firebow", "empty"))
            self.swipe(app, pg.K_1)
            self.click(app, (745, 399))
            app.draw()
            self.assertEqual(app.bench.berth, 0)
            self.click(app, (800, 597))
            self.assertEqual(app.bench.berth, 2)
            self.swipe(app, pg.K_RETURN)
            self.assertIn("Banneret", app.flash_msg)
            self.assertEqual(app.outfit.gold, 186)
            self.swipe(app, pg.K_ESCAPE)
            self.swipe(app, pg.K_c)
            with patch.object(armory, "medal", wraps=armory.medal) as icons:
                app.draw()
                self.assertEqual(icons.call_count, 1)
            point = self.point(app, (342, 231))
            app.handle(pg.event.Event(pg.MOUSEMOTION, pos=point))
            app.draw()
            self.assertEqual(app.bench.hover, "crown")
            self.click(app, (342, 231))
            app.handle(pg.event.Event(pg.MOUSEMOTION, pos=(0, 0)))
            app.draw()
            self.assertIsNone(app.bench.hover)
            self.assertEqual(app.bench.pinned, "crown")
            self.swipe(app, pg.K_ESCAPE)
            self.swipe(app, pg.K_ESCAPE)
            self.assertEqual(app.mode, "campaign")
            self.click(app, (1052, 389))
            app.draw()
            self.assertEqual(app.mode, "briefing")
            self.click(app, (393, 565))
            self.assertEqual(app.race.loadout, app.outfit.loadout)
            self.assertEqual(app.race.riders.fittings, ("empty", "firebow", "empty"))
            self.assertEqual(app.race.rig.impact, 21)
            self.swipe(app, pg.K_F9)
            self.assertEqual(app.race.loadout, app.outfit.loadout)
            self.swipe(app, pg.K_ESCAPE)
            self.swipe(app, pg.K_t)
            self.swipe(app, pg.K_ESCAPE)
            self.assertEqual(app.mode, "title")
            self.swipe(app, pg.K_RETURN)
            app.draw()
            self.assertEqual((app.race.ram.mass, app.race.riders.fittings), (1080, ("empty",) * 3))

    def test_all_six_gatehouses_launch_from_the_summit_and_fill_their_medal_hooks(self):
        from ramraid.campaign import VALLEYS
        from ramraid.valley_ui import GATES

        with tempfile.TemporaryDirectory() as d, patch.dict(
            os.environ, {"RAMRAID_DATA": d, "SDL_VIDEODRIVER": "dummy", "SDL_AUDIODRIVER": "dummy"}
        ):
            app = App(read_json(ROOT / "maps/outskirts.json"), window=(900, 600), mute=True)
            self.swipe(app, pg.K_v)
            self.assertEqual(app.mode, "audience")
            self.swipe(app, pg.K_RETURN)
            visited = []
            for _ in range(len(VALLEYS) + 1):
                visited.append(app.summit.selected)
                self.swipe(app, pg.K_RIGHT)
            self.assertEqual(visited, [*VALLEYS, "home"])
            for key, (_, x, y) in GATES.items():
                app.open_campaign()
                self.click(app, (round(x * 1152 / 1000), round(y * 720 / 563)))
                self.assertEqual((app.mode, app.summit.selected), ("briefing", key))
                app.draw()
                self.swipe(app, pg.K_RETURN)
                self.assertEqual(app.race.valley.rules["id"], key)
                self.assertEqual(len(app.race.world.barriers), 4)
                app.draw()
                app.treasury.save("honour-" + key, key, Record(20, 5, True, 1200))
            app.open_campaign()
            self.swipe(app, pg.K_h)
            self.swipe(app, pg.K_c)
            with patch.object(armory, "medal", wraps=armory.medal) as icons:
                app.draw()
                drawn = [call.args[2] for call in icons.call_args_list]
            self.assertEqual(len(set(drawn)), 6)
            self.assertEqual(app.outfit.rank, 6)
            for key in VALLEYS:
                self.assertEqual(app.bench.medal_focus, key)
                self.swipe(app, pg.K_RIGHT)

    def test_audiences_follow_distinct_conquests_and_unlock_enemies(self):
        from ramraid.campaign import VALLEYS

        with tempfile.TemporaryDirectory() as d, patch.dict(
            os.environ, {"RAMRAID_DATA": d, "SDL_VIDEODRIVER": "dummy", "SDL_AUDIODRIVER": "dummy"}
        ):
            app = App(read_json(ROOT / "maps/outskirts.json"), window=(900, 600), mute=True)
            self.click(app, (423, 566))
            self.assertIn("unlock", app.flash_msg)
            self.swipe(app, pg.K_v)
            self.assertEqual((app.mode, app.audience), ("audience", 0))
            self.click(app, (820, 540))
            # Win out of difficulty order and replay the first castle immediately.
            order = [VALLEYS[2], VALLEYS[2], VALLEYS[0], VALLEYS[1], *VALLEYS[3:]]
            visited = set()
            for key in order:
                already_won = key in visited
                visited.add(key)
                app.inspect_valley(key)
                self.swipe(app, pg.K_RETURN)
                r = app.race
                v = r.valley
                for i, grade in enumerate((1, 2, 3, 4, 1)):
                    r.award(v.thresholds(i)[grade - 1], i, destruction=True)
                v.cleared = 4
                r.demolish(r.throne)
                r.update_valley((r.ram.x, r.ram.y))
                self.assertEqual(r.status, "finished")
                r.gold = 100
                app.end()
                app.draw()
                self.assertEqual(app.receipt, (90, 10) if already_won else (25, 75))
                self.swipe(app, pg.K_RETURN)
                if not already_won:
                    self.assertEqual((app.mode, app.audience), ("audience", len(visited)))
                    self.click(app, (820, 540))
                self.assertEqual(app.mode, "campaign")
                self.assertEqual(app.records[key].medals[:4], (1, 2, 3, 4))
                self.assertEqual(app.enemies_unlocked, len(visited) == 6)
            app.to_title()
            self.click(app, (423, 566))
            self.assertIn("coming soon", app.flash_msg)
            reopened = App(app.original, window=(900, 600), mute=True)
            self.assertTrue(reopened.enemies_unlocked)
            reopened.open_campaign()
            self.assertEqual(reopened.mode, "campaign")
            reopened.settings.reset(reopened)
            reopened.settings.reset(reopened)
            self.assertFalse(reopened.enemies_unlocked)
            reopened.open_campaign()
            self.assertEqual((reopened.mode, reopened.audience), ("audience", 0))

    def test_gold_survives_real_pickup_retreat_replay_and_quit(self):
        click, swipe = self.click, self.swipe
        with tempfile.TemporaryDirectory() as d, patch.dict(
            os.environ, {"RAMRAID_DATA": d, "SDL_VIDEODRIVER": "dummy", "SDL_AUDIODRIVER": "dummy"}
        ):
            data = read_json(ROOT / "maps/outskirts.json")
            app = App(data, window=(900, 600), mute=True)
            click(app, (178, 566))  # Queen’s Revenge on the painted title.
            self.assertEqual(app.mode, "audience")
            self.click(app, (820, 540))
            self.assertEqual(app.mode, "campaign")
            click(app, (1052, 390))
            self.assertEqual(app.mode, "briefing")
            click(app, (393, 565))
            self.assertEqual(app.mode, "race")
            r = app.race
            driver = Driver(r)
            while r.time < 4.9:
                app.advance(STEP, driver.controls(r.ram))
            earned = r.gold
            self.assertGreater(earned, 0)
            for key in [pg.K_q, pg.K_e]:
                swipe(app, key)
            self.assertIs(app.race, r)
            swipe(app, pg.K_ESCAPE)
            before = r.remaining
            app.advance(1 / 10, Controls(1))
            self.assertEqual(r.remaining, before)
            swipe(app, pg.K_ESCAPE)
            r.remaining = STEP / 2
            app.advance(STEP, Controls())
            self.assertEqual(app.mode, "aftermath")
            self.assertEqual(r.status, "timeout")
            for _ in range(82):
                app.advance(0.04)
            self.assertEqual(app.mode, "results")
            swipe(app, pg.K_RETURN)
            self.assertEqual(app.records["harebell"].gold, earned // 4)
            swipe(app, pg.K_h)
            self.assertEqual(app.mode, "keep")
            app.draw()
            swipe(app, pg.K_ESCAPE)
            app.inspect_valley("harebell")
            swipe(app, pg.K_RETURN)
            self.assertEqual(app.race.gold, 0)
            self.assertEqual(app.race.valley.cleared, 0)
            app.handle(pg.event.Event(pg.QUIT))
            reopened = App(data, window=(900, 600), mute=True)
            reopened.open_campaign()
            self.assertEqual(reopened.records["harebell"].gold, earned // 4)
            self.assertFalse(reopened.records["harebell"].won)


if __name__ == "__main__":
    unittest.main()
