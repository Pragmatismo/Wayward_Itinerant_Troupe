"""The study window runs the real batch engine without applying its proposals."""
import os
from pathlib import Path
import sys
import tempfile
import time
import tkinter as tk
import unittest
from unittest.mock import patch

from minigames.LocustWar.balance import BalanceSettings
from minigames.LocustWar.ui import GameApp


@unittest.skipIf(sys.platform.startswith('linux') and not os.environ.get('DISPLAY'), 'requires a desktop DISPLAY')
class WorkbenchDesktopTest(unittest.TestCase):
    def test_real_study_writes_reports_and_preserves_preset_and_profile(self):
        from minigames.LocustWar.workbench import run_suite
        with tempfile.TemporaryDirectory() as directory:
            directory = Path(directory)
            preset_path = directory/'profile.balance.json'
            BalanceSettings().save(preset_path)
            original_bytes = preset_path.read_bytes()
            root = tk.Tk()
            app = GameApp(root, profile_path=directory/'profile.json')
            errors = []
            root.report_callback_exception = lambda _kind, error, _tb: errors.append(error)

            def limited_study(baseline, **kw):
                return run_suite(baseline, levels=(1,), seeds=(11,), heldout_seeds=(10001,),
                                 paths=('balanced',), formations=('mixed', 'chicken', 'guinea'),
                                 progress=kw['progress'], cancel=kw['cancel'])
            try:
                app._open_dev_mode()
                lab = app.dev_window
                lab.editor_vars['creature.chicken.speed'].set('6')
                lab.open_study()
                study = lab.study_window
                self.assertEqual(study.baseline.get('creature.chicken.speed'), 6)
                lab.draft.set('creature.chicken.speed', 7)
                self.assertEqual(study.baseline.get('creature.chicken.speed'), 6)
                study.output_var.set(str(directory/'studies'))
                study.level_var.set('1')
                study.seeds_var.set('1')
                study.compare_var.set(False)
                with patch('minigames.LocustWar.workbench.run_suite', side_effect=limited_study):
                    study.run()
                    deadline = time.monotonic()+45
                    while study.running:
                        root.update()
                        if errors:
                            raise AssertionError(str(errors[0]))
                        if time.monotonic() > deadline:
                            self.fail('Study did not finish')
                        time.sleep(.005)
                self.assertIsNotNone(study.report, study.output_text.get('1.0', 'end'))
                self.assertTrue(study.output_paths)
                self.assertIn('Study complete', study.status_var.get())
                self.assertTrue(list((directory/'studies').rglob('*.json')))
                self.assertEqual(preset_path.read_bytes(), original_bytes)
                self.assertEqual(app.balance_settings.get('creature.chicken.speed'), 5)
                self.assertEqual(app.profile.manure, 100)
                self.assertEqual(app.profile.campaign_level, 1)
                self.assertFalse(app.profile.save_path.exists())
                study.close()
                self.assertIs(lab.grab_current(), lab)
            finally:
                if app.dev_window and app.dev_window.winfo_exists():
                    app.dev_window.close()
                for job in root.tk.call('after', 'info'):
                    root.after_cancel(job)
                app._close()


if __name__ == '__main__':
    unittest.main()
