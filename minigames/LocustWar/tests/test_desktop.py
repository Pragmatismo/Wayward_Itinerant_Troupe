"""Native Tk smoke test; skipped on machines without a graphical display."""
from dataclasses import replace
import os
from pathlib import Path
import sys
import tempfile
import tkinter as tk
import unittest
from uuid import uuid4

from minigames.LocustWar.catalog import UNITS
from minigames.LocustWar.simulation import BattleConfig, Simulation
from minigames.LocustWar.ui import GameApp


def buttons(widget):
    result = [widget] if isinstance(widget, tk.Button) else []
    for child in widget.winfo_children():
        result.extend(buttons(child))
    return result


@unittest.skipIf(sys.platform.startswith('linux') and not os.environ.get('DISPLAY'), 'requires a desktop DISPLAY')
class DesktopSmokeTest(unittest.TestCase):
    def test_render_zoom_interpolation_report_and_retry_flow(self):
        with tempfile.TemporaryDirectory() as directory:
            root = tk.Tk()
            app = GameApp(root, profile_path=Path(directory)/'profile.json')
            try:
                root.update()
                app.profile.unlocked = list(UNITS)
                app.profile.upgrades = {kind: {'speed': 1, 'appetite': 1, 'awareness': 1,
                    'specials': [3]*len(data['specials'])} for kind,data in UNITS.items()}
                app.mode = 'sandbox'
                app.rows, app.cols, app.locust_count, app.spawn_rate, app.budget, app.seed = 6, 6, 180, 4, 2500, 42
                app.placements = [{'kind': kind, 'row': i%3, 'lane': i%5} for i,kind in enumerate(UNITS)]
                app.apparatus = [{'kind': 'water', 'level': 5, 'x': -.25, 'y': 2}]
                config = BattleConfig(locusts=180, spawn_per_turn=4, seed=42)
                result = Simulation(config, app.placements, app.apparatus, app.profile.upgrades).run()
                self.assertTrue(result.victory)
                app.pending_result, app.battle_config = result, config
                app.battle_mode, app.battle_level, app.run_id = 'sandbox', 1, uuid4().hex
                app.state = 'calculating'
                app._ready()
                app._cancel_tick()
                app.playing = False
                root.update()
                app.renderer.zoom = 1.
                effect_frames = [i for i,frame in enumerate(app.frames) if frame['effects']]
                for i in effect_frames[::max(1, len(effect_frames)//8)]:
                    app.frame_index = i
                    for fraction in (1, 3, 6):
                        app.subframe = fraction
                        app._draw()
                    root.update_idletasks()
                cell = app.renderer.layout['cell']
                app._zoom(1.25)
                root.update()
                self.assertGreater(app.renderer.layout['cell'], cell)
                app._scroll('y', 'scroll', 1, 'units')
                app._fit_view()
                self.assertIsNone(app.renderer.zoom)
                icon_name = str(app.assets.photo('chicken', 43))
                for i in range(280):
                    app.assets.photo(f'qa-transient-{i}', 1)
                self.assertIn(icon_name, root.tk.call('image', 'names'))
                app._show_report()
                root.update()
                texts = [button.cget('text') for button in buttons(app.report_window)]
                self.assertIn('Retry', texts)
                self.assertTrue(any(text.startswith('Next field') for text in texts))
                self.assertTrue(app.report_window.chart.find_all())
                app.report_window.destroy()
                app.result = replace(result, plants_remaining=14, total_plants=36, victory=False,
                                     reason='Less than 40% of the field was saved.')
                app._refresh()
                self.assertEqual(app.play_button.cget('text'), 'Retry')
                app._show_report()
                root.update()
                retry = buttons(app.report_window)
                self.assertEqual([button.cget('text') for button in retry], ['Retry'])
                before = app.seed, [dict(p) for p in app.placements]
                app.play_button.invoke()  # Footer retry must close an open report as well.
                root.update()
                self.assertFalse(app.report_window.winfo_exists())
                self.assertEqual(app.state, 'planning')
                self.assertEqual((app.seed, app.placements), before)
                self.assertEqual(app.intermediate_frames, 5)
                app._settings()
                root.update()
                dialogs = [child for child in root.winfo_children() if isinstance(child, tk.Toplevel)
                           and child.winfo_exists() and child.title() == 'Field settings']
                self.assertEqual(len(dialogs), 1)
                self.assertTrue(any(isinstance(child, tk.Label) and 'Intermediate frames' in child.cget('text')
                                    for child in dialogs[0].winfo_children()))
            finally:
                for callback in root.tk.call('after', 'info'):
                    root.after_cancel(callback)
                app._close()


if __name__ == '__main__':
    unittest.main()
