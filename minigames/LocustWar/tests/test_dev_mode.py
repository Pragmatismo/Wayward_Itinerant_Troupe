"""The balance lab runs real, reproducible trials without touching progression."""
import math
import os
from pathlib import Path
import sys
import tempfile
import time
import tkinter as tk
from tkinter import font as tkfont
import unittest
from unittest.mock import patch

from minigames.LocustWar.balance import BalanceSettings, CREATURE_KINDS, PREDATOR_KINDS
from minigames.LocustWar.catalog import APPARATUS
from minigames.LocustWar.dev_mode import ENTITY_NAMES, METRIC_NAMES, run_trial
from minigames.LocustWar.progression import Profile
from minigames.LocustWar.ui import GameApp


def descendants(widget):
    yield widget
    for child in widget.winfo_children():
        yield from descendants(child)


class TrialTests(unittest.TestCase):
    def test_seeded_trial_reproduces_every_turn_with_every_predator(self):
        settings = BalanceSettings({"random.chicken.speed": 20,
                                    "random.locust.speed": 45})
        first = run_trial(settings, seed=63, locusts=24, tier=1, apparatus_level=3)
        second = run_trial(settings, seed=63, locusts=24, tier=1, apparatus_level=3)
        self.assertEqual(first.frames, second.frames)
        self.assertEqual((first.turns, first.eaten, first.plants_remaining),
                         (second.turns, second.eaten, second.plants_remaining))
        self.assertEqual([unit["kind"] for unit in first.frames[0]["units"]], list(PREDATOR_KINDS))
        self.assertEqual(first.balance_snapshot, settings.to_dict())

    def test_trial_uses_edited_speed_in_actual_movement_and_keeps_snapshot(self):
        settings = BalanceSettings({"creature.chicken.speed": 3})
        slow = run_trial(settings, seed=17, locusts=12)
        original_snapshot = slow.balance_snapshot.copy()
        settings.set("creature.chicken.speed", 9)
        fast = run_trial(settings, seed=17, locusts=12)
        def first_step(result):
            chicken = next(unit for unit in result.frames[5]["units"] if unit["kind"] == "chicken")
            return sum(math.dist(a, b) for a, b in zip(chicken["path"], chicken["path"][1:]))
        self.assertAlmostEqual(first_step(fast), first_step(slow) * 3)
        self.assertEqual(slow.balance_snapshot, original_snapshot)
        self.assertEqual(fast.balance_snapshot["creature.chicken.speed"], 9)

    def test_trial_has_no_reward_or_profile_write_side_effect(self):
        with tempfile.TemporaryDirectory() as directory:
            profile = Profile(Path(directory) / "profile.json")
            self.assertTrue(profile.save())
            before = profile.save_path.read_bytes()
            with patch.object(Profile, "award", side_effect=AssertionError("Trial awarded progression")), \
                    patch.object(Profile, "save", side_effect=AssertionError("Trial wrote progression")):
                result = run_trial(BalanceSettings(), seed=17, locusts=12)
            self.assertGreater(result.turns, 0)
            self.assertEqual(profile.save_path.read_bytes(), before)
            self.assertEqual((profile.manure, profile.campaign_level, profile.rewarded_runs), (100, 1, []))
            self.assertEqual(list(Path(directory).iterdir()), [profile.save_path])


@unittest.skipIf(sys.platform.startswith("linux") and not os.environ.get("DISPLAY"),
                 "requires a desktop DISPLAY")
class DevModeDesktopTests(unittest.TestCase):
    def test_settings_lab_edit_apply_reopen_trial_and_scrolled_diagrams(self):
        with tempfile.TemporaryDirectory() as directory:
            root = tk.Tk()
            app = GameApp(root, profile_path=Path(directory) / "profile.json")
            callback_errors = []
            root.report_callback_exception = lambda _kind, error, _tb: callback_errors.append(error)

            def update():
                root.update()
                if callback_errors:
                    raise AssertionError(str(callback_errors[0]))

            def wait_for(predicate, timeout=30):
                deadline = time.monotonic() + timeout
                while not predicate():
                    update()
                    if time.monotonic() >= deadline:
                        self.fail("Balance lab trial did not finish")
                    time.sleep(.005)
                update()

            try:
                update()
                self.assertTrue(app.profile.save())
                profile_before = app.profile.save_path.read_bytes()
                progression_before = (app.profile.manure, app.profile.campaign_level,
                                      app.profile.rewarded_runs[:])
                app._settings()
                update()
                settings_window = next(child for child in root.winfo_children()
                                       if isinstance(child, tk.Toplevel) and child.title() == "Field settings")
                dev_buttons = [widget for widget in descendants(settings_window)
                               if isinstance(widget, tk.Button) and widget.cget("text") == "Dev mode · Balance lab"]
                self.assertEqual(len(dev_buttons), 1)
                dev_buttons[0].invoke()
                update()
                lab = app.dev_window
                self.assertTrue(lab.winfo_exists())
                self.assertFalse(settings_window.winfo_exists())
                self.assertEqual((lab.board.rows, lab.board.cols), (app.rows, app.cols))
                self.assertEqual(tkfont.nametofont(lab.widgets['creature.chicken.speed'].cget('font')).cget('size'), 14)
                lab._change_text_size(2)
                self.assertEqual(lab.ui_font.cget('size'), 16)
                self.assertEqual(lab.board.font_size, 16)
                lab._change_text_size(-2)
                key = "creature.chicken.speed"
                default_speed = app.balance_settings.get(key)
                lab.editor_vars[key].set("9")
                self.assertEqual(lab.draft.get(key), 9)
                self.assertEqual(app.balance_settings.get(key), default_speed)
                self.assertFalse(app.balance_path.exists())
                self.assertTrue(lab.apply_to_game())
                self.assertEqual(app.balance_settings.get(key), 9)
                self.assertEqual(BalanceSettings.load(app.balance_path).get(key), 9)
                self.assertEqual(app.balance_path, Path(directory) / "profile.balance.json")
                self.assertEqual(app.profile.save_path.read_bytes(), profile_before)

                lab.close()
                app._open_dev_mode()
                update()
                lab = app.dev_window
                self.assertEqual(lab.draft.get(key), 9)
                with patch("minigames.LocustWar.dev_mode.messagebox.showerror") as showerror:
                    for invalid in ("nan", "not a number", "-1"):
                        lab.editor_vars[key].set(invalid)
                        self.assertFalse(lab.apply_to_game())
                        self.assertEqual(app.balance_settings.get(key), 9)
                        self.assertEqual(BalanceSettings.load(app.balance_path).get(key), 9)
                    self.assertEqual(showerror.call_count, 3)
                lab.editor_vars[key].set("9")
                self.assertFalse(lab.invalid)

                # Draw all metric modes. Each draw includes every creature and
                # apparatus, even when that behavior is unused by one species.
                expected_cards = set(CREATURE_KINDS) | set(APPARATUS)
                for metric, name in METRIC_NAMES.items():
                    with self.subTest(metric=metric):
                        lab.stat_var.set(name)
                        lab._metric_changed()
                        lab._draw()
                        self.assertEqual(set(lab.board.cards), expected_cards)
                        self.assertGreater(len(lab.board_canvas.find_all()), len(expected_cards))
                update()
                lab.stat_var.set(METRIC_NAMES["speed"])
                lab._metric_changed()
                lab._draw()
                update()
                # Zoom in, then select actual pieces after panning the field.
                original_spacing = lab.board.scale
                lab._zoom_by(3)
                self.assertGreater(lab.board.scale, original_spacing)
                update()
                for kind in ENTITY_NAMES:
                    with self.subTest(selected=kind):
                        left, top, right, bottom = lab.board.cards[kind]
                        cx, cy = (left + right) / 2, (top + bottom) / 2
                        _, _, world_width, world_height = map(float, lab.board_canvas.cget("scrollregion").split())
                        lab.board_canvas.xview_moveto(max(0, (cx - lab.board_canvas.winfo_width() / 2) / world_width))
                        lab.board_canvas.yview_moveto(max(0, (cy - lab.board_canvas.winfo_height() / 2) / world_height))
                        update()
                        x, y = cx - lab.board_canvas.canvasx(0), cy - lab.board_canvas.canvasy(0)
                        self.assertEqual(lab.board.hit_test(x, y), kind)
                        lab.board_canvas.event_generate("<Button-1>", x=round(x), y=round(y))
                        update()
                        self.assertEqual(lab._kind(), kind)
                update()
                self.assertGreater(lab.board_canvas.canvasy(0), 0)
                lab._fit_field()
                update()
                self.assertIsNone(lab.board.zoom)
                self.assertAlmostEqual(lab.board.scale, original_spacing)

                lab.trial_seed_var.set("17")
                lab.trial_locusts_var.set("12")
                lab.start_trial()
                wait_for(lambda: not lab.trial_running)
                self.assertIsNotNone(lab.last_trial)
                self.assertEqual(lab.last_trial.balance_snapshot[key], 9)
                self.assertIn("eaten", lab.trial_text.get("1.0", "end"))
                self.assertEqual((app.profile.manure, app.profile.campaign_level,
                                  app.profile.rewarded_runs), progression_before)
                self.assertEqual(app.profile.save_path.read_bytes(), profile_before)
                self.assertEqual(callback_errors, [])
            finally:
                if app.dev_window and app.dev_window.winfo_exists():
                    app.dev_window.close()
                for callback in root.tk.call("after", "info"):
                    root.after_cancel(callback)
                app._close()


if __name__ == "__main__":
    unittest.main()
