"""Native Tk smoke test; skipped on machines without a graphical display."""
from dataclasses import replace
import os
from pathlib import Path
import sys
import tempfile
import time
from unittest.mock import patch
import tkinter as tk
import unittest
from uuid import uuid4

from minigames.LocustWar.catalog import UNITS, APPARATUS
from minigames.LocustWar.balance import BalanceSettings
from minigames.LocustWar.progression import Profile
from minigames.LocustWar.simulation import BattleConfig, Simulation
from minigames.LocustWar.ui import GameApp


def descendants(widget):
    result = [widget]
    for child in widget.winfo_children():
        result.extend(descendants(child))
    return result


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
            errors = []
            root.report_callback_exception = lambda kind, error, tb: errors.append(error)
            def wait_for(predicate, timeout=90):
                deadline = time.monotonic()+timeout
                while not predicate():
                    root.update()
                    if errors:
                        raise AssertionError(str(errors[0]))
                    if time.monotonic() >= deadline:
                        self.fail(f"Desktop replay preparation did not finish: {app.state}")
                    time.sleep(.005)
            try:
                root.update()
                self.assertEqual(app.render_scale, 2.0)
                self.assertEqual(app.predator_icon_size, 86)
                self.assertEqual(app.apparatus_icon_size, 54)
                for label in (app.note, app.map_info, app.stage_info):
                    self.assertFalse(label.winfo_manager())
                self.assertGreaterEqual(app.canvas.winfo_rooty()+app.canvas.winfo_height(),
                                        root.winfo_rooty()+root.winfo_height()-25)
                self.assertLess(app.settings_button.winfo_rootx(), app.canvas.winfo_rootx())
                self.assertGreater(app.settings_button.winfo_rooty(),
                                   root.winfo_rooty()+root.winfo_height()-120)
                labels = [widget.cget('text') for widget in descendants(app.library_content)
                          if isinstance(widget, tk.Label)]
                self.assertIn('Predators', labels)
                self.assertTrue(all(data['role'] not in labels for data in UNITS.values()))
                self.assertTrue(all('Lv ' not in label for label in labels))
                self.assertTrue(app.fund_canvas.winfo_manager())
                app.profile.unlocked = list(UNITS)
                app.profile.training.update(speed=1, appetite=1, awareness=1)
                for kind, data in UNITS.items():
                    app.profile.upgrades[kind]['specials'] = [3]*len(data['specials'])
                app.profile._sync_training()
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
                self.assertEqual(app.state, 'rendering')
                wait_for(lambda: app.state == 'replay' and app.movie is not None)
                app._cancel_tick()
                app.playing = False
                app.clock.pause()
                root.update()
                self.assertEqual(len(app.canvas.find_all()), 1)
                with patch.object(app.renderer, 'draw', side_effect=AssertionError('Live rendering during playback')):
                    app._seek(5)
                    app._seek(10)
                    app._seek(3)
                    wait_for(lambda: app.last_uploaded == 3*app.movie.steps)
                    app._draw()
                    root.update()
                self.assertEqual(len(app.canvas.find_all()), 1)
                cached = app.movie
                generation = app.render_generation
                for speed in (2,4,8,.5,1):
                    app._cycle_speed()
                    self.assertEqual(app.speed, speed)
                    self.assertEqual(app.clock.speed, speed)
                    self.assertIs(app.movie, cached)
                    self.assertEqual(app.render_generation, generation)
                cell = app.renderer.layout['cell']
                movie_directory = app.movie.path.parent
                position = app.clock.position()
                photo = app.movie_photo
                with patch('minigames.LocustWar.ui.bake_replay', side_effect=AssertionError('Rerasterized a cached board')):
                    app._zoom(1.25)
                    root.update()
                    self.assertGreater(app.renderer.layout['cell'], cell)
                    wait_for(lambda: app.reader.get(round(app.clock.position())) is not None
                             and app.last_uploaded == round(app.clock.position())
                             and app.movie_photo is not photo)
                    root.update()
                    self.assertIs(app.movie, cached)
                    self.assertEqual(app.render_generation, generation)
                    self.assertAlmostEqual(app.clock.position(), position, delta=.01)
                    self.assertTrue(movie_directory.exists())
                    self.assertIsNot(app.movie_photo, photo)
                    self.assertEqual(app.reader.view.camera, app._camera())
                    app._seek(4)
                    position = 4*cached.steps
                    wait_for(lambda: app.last_uploaded == position)
                    app._scroll('y', 'scroll', 1, 'units')
                    photo = app.movie_photo
                    app._fit_view()
                    wait_for(lambda: app.reader.get(round(app.clock.position())) is not None
                             and app.last_uploaded == round(app.clock.position())
                             and app.movie_photo is not photo)
                    root.update()
                    self.assertIsNone(app.renderer.zoom)
                    self.assertIs(app.movie, cached)
                    self.assertEqual(app.render_generation, generation)
                    self.assertAlmostEqual(app.clock.position(), position, delta=.01)
                    camera = app._camera()
                    photo = app.movie_photo
                    root.geometry('1160x780')
                    root.update()
                    self.assertNotEqual(app._camera(), camera)
                    wait_for(lambda: app.reader.get(round(app.clock.position())) is not None
                             and app.last_uploaded == round(app.clock.position())
                             and app.movie_photo is not photo)
                    root.update()
                    self.assertIs(app.movie, cached)
                    self.assertEqual(app.render_generation, generation)
                    self.assertAlmostEqual(app.clock.position(), position, delta=.01)
                    self.assertEqual(app.reader.view.camera, app._camera())
                icon_name = str(app.assets.photo('chicken', 86))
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
                movie_directory = app.movie.path.parent
                app.play_button.invoke()  # Footer retry must close an open report as well.
                root.update()
                self.assertFalse(app.report_window.winfo_exists())
                self.assertEqual(app.state, 'planning')
                self.assertFalse(movie_directory.exists())
                self.assertIsNone(app.movie)
                self.assertEqual((app.seed, app.placements), before)
                self.assertEqual(app.intermediate_frames, 5)
                old_pending = app.pending_result
                app.run_id, app.state = 'next-battle', 'calculating'
                app._show_cutscene()
                app.events.put(('result', ('cancelled-battle', result)))
                app.events.put(('error', ('cancelled-battle', 'obsolete failure')))
                app._poll()
                self.assertEqual(app.state, 'calculating')
                self.assertIs(app.pending_result, old_pending)
                app._cancel_preparation()
                self.assertIsNone(app.run_id)
                self.assertEqual(app.state, 'planning')
                app._settings()
                root.update()
                dialogs = [child for child in root.winfo_children() if isinstance(child, tk.Toplevel)
                           and child.winfo_exists() and child.title() == 'Field settings']
                self.assertEqual(len(dialogs), 1)
                field_labels = [child.cget('text') for child in dialogs[0].winfo_children()
                                if isinstance(child, tk.Label)]
                self.assertTrue(any('Intermediate frames' in label for label in field_labels))
                self.assertTrue(any('Replay resolution' in label for label in field_labels))
                self.assertEqual(errors, [])
            finally:
                for callback in root.tk.call('after', 'info'):
                    root.after_cancel(callback)
                app._close()

    def test_shared_grove_and_start_new_game_from_settings(self):
        with tempfile.TemporaryDirectory() as directory:
            root = tk.Tk()
            app = GameApp(root, profile_path=Path(directory)/'profile.json')
            try:
                root.update()
                app._open_lab()
                root.update()
                self.assertEqual(app.lab_kind, 'training')
                app._purchase('training', 'training', 'speed')
                self.assertEqual(app.profile.manure, 65)
                self.assertTrue(all(u['speed'] == 1 for u in app.profile.effective_upgrades().values()))
                self.assertEqual(app.profile.training_cost('speed'), 75)
                app.profile.manure = 1000
                app._purchase('unlock', 'duck')
                app._lab_select('duck')
                root.update()
                labels = [w.cget('text') for w in descendants(app.lab_body) if isinstance(w, tk.Label)]
                self.assertTrue(any('SPECIES MASTERY' in label for label in labels))
                self.assertFalse(any(label.startswith('Speed   ') for label in labels))
                self.assertEqual(app.profile.upgrades['duck']['speed'], 1)
                app._purchase('unit', 'duck', 'special_0')
                app._apply_balance(BalanceSettings({'creature.chicken.speed': 12}))
                app.profile.campaign_level = 7
                app.profile.rewarded_runs = ['previous-win']
                app.profile.save()
                app.mode = 'sandbox'
                app.rows, app.cols, app.locust_count = 9, 8, 1000
                app.intermediate_frames, app.render_scale, app.speed = 1, .5, 8
                app.placements = [dict(kind='duck', row=0, lane=0)]
                app.apparatus = [dict(kind='water', level=4, x=-.25, y=1)]
                app._zoom(1.25)
                app.state = 'replay'
                app.run_id = 'old-battle'
                app.pending_result = object()
                app._refresh()
                self.assertEqual(app.settings_button.cget('state'), 'normal')
                app.settings_button.invoke()
                root.update()
                settings = app.settings_window
                reset = next(b for b in buttons(settings) if b.cget('text') == 'Start new game')
                before = app.profile._state()
                with patch('minigames.LocustWar.ui.messagebox.askyesno', return_value=False):
                    reset.invoke()
                self.assertEqual(app.profile._state(), before)
                self.assertTrue(settings.winfo_exists())
                with patch.object(app.profile, 'reset', return_value=False), \
                        patch('minigames.LocustWar.ui.messagebox.askyesno', return_value=True), \
                        patch('minigames.LocustWar.ui.messagebox.showerror') as error:
                    reset.invoke()
                self.assertEqual(error.call_count, 1)
                self.assertEqual(app.profile._state(), before)
                self.assertEqual(app.state, 'replay')
                with patch('minigames.LocustWar.ui.messagebox.askyesno', return_value=True):
                    reset.invoke()
                root.update()
                self.assertFalse(settings.winfo_exists())
                self.assertEqual(app.state, 'planning')
                self.assertEqual((app.mode, app.level, app.rows, app.cols, app.locust_count), ('campaign',1,6,6,100))
                self.assertEqual((app.intermediate_frames, app.render_scale, app.speed), (5,2.,1.))
                self.assertEqual(app.placements, [])
                self.assertEqual(app.apparatus, [])
                self.assertIsNone(app.run_id)
                self.assertIsNone(app.pending_result)
                self.assertIsNone(app.renderer.zoom)
                fresh = Profile(Path(directory)/'fresh.json')
                self.assertEqual(Profile(app.profile.save_path)._state(), fresh._state())
                self.assertEqual(BalanceSettings.load(app.balance_path).to_dict(), BalanceSettings().to_dict())
                # A queued result from the old game must never restore a reward.
                app.events.put(('result', ('old-battle', object())))
                app._poll()
                self.assertEqual(app.profile._state(), fresh._state())
            finally:
                for callback in root.tk.call('after', 'info'):
                    root.after_cancel(callback)
                app._close()


if __name__ == '__main__':
    unittest.main()
