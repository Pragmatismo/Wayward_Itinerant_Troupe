"""Behaviour of the streaming playlist when tracks end or the player changes a filter."""
import random
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

try:
    import play  # Select the bundled Pygame runtime on supported platforms.
    import pygame as pg
    from ramraid.audio import MUSIC_CATEGORIES, Soundtrack
except (ImportError, SystemExit):
    pg = None


@unittest.skipIf(pg is None, "Pygame CE is required for music")
class SoundtrackTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.normal = self.root / "March.OGG"
        self.odd = self.root / "odd" / "album" / "March.ogg"
        self.explicit = self.root / "swears" / "another march.mp3"
        for track in (self.normal, self.odd, self.explicit, self.root / "odd" / "cover.png"):
            track.parent.mkdir(parents=True, exist_ok=True)
            track.touch()
        self.playlist = Soundtrack(self.root)
        backend = patch.object(pg.mixer, "music", autospec=True)
        self.music = backend.start()
        self.addCleanup(backend.stop)
        ready = patch.object(pg.mixer, "get_init", return_value=(48_000, -16, 2))
        self.ready = ready.start()
        self.addCleanup(ready.stop)
        self.music.get_busy.return_value = True

    def select(self, *enabled, volume=.4):
        self.playlist.configure({key: key in enabled for key in MUSIC_CATEGORIES}, volume)

    def loaded(self):
        return [Path(call.args[0]) for call in self.music.load.call_args_list]

    def test_each_shuffle_plays_every_track_once_and_avoids_a_boundary_repeat(self):
        self.music.get_busy.return_value = False
        with patch("ramraid.audio.random.shuffle", side_effect=random.Random(81).shuffle):
            self.select("normal", "odd", "swears")
            for _ in range(14):
                self.playlist.update()
        heard = self.loaded()
        rounds = [tuple(heard[i:i+3]) for i in range(0, len(heard), 3)]
        self.assertEqual(len(rounds), 5)
        self.assertGreater(len(set(rounds)), 1)
        for group in rounds:
            self.assertEqual(set(group), {self.normal, self.odd, self.explicit})
        self.assertTrue(all(a != b for a, b in zip(heard, heard[1:])))

    def test_filters_apply_during_playback_and_can_silence_the_playlist(self):
        self.select("normal")
        self.select("normal", "odd")
        self.assertEqual(self.loaded(), [self.normal])
        self.select("odd")
        self.assertEqual(self.playlist.current, self.odd)
        self.select("swears")
        self.assertEqual(self.playlist.current, self.explicit)
        self.select()
        self.assertIsNone(self.playlist.current)
        self.music.stop.assert_called()
        self.music.unload.assert_called()
        for _ in range(3):
            self.playlist.update()
        self.assertEqual(self.loaded(), [self.normal, self.odd, self.explicit])
        self.select("normal")
        self.assertEqual(self.playlist.current, self.normal)

    def test_muting_pauses_and_live_volume_adjustment_preserves_the_track(self):
        self.select("normal", volume=0)
        self.music.play.assert_not_called()
        self.select("normal", volume=.5)
        self.select("normal", volume=.2)
        self.select("normal", volume=0)
        self.music.pause.assert_called_once()
        self.music.get_busy.return_value = False
        self.playlist.update()
        self.assertEqual(self.loaded(), [self.normal])
        self.music.get_busy.return_value = True
        self.select("normal", volume=.3)
        self.music.unpause.assert_called_once()
        self.music.set_volume.assert_called_with(.3)
        self.music.play.assert_called_once()

    def test_missing_mixer_empty_folder_and_unreadable_tracks(self):
        self.ready.return_value = None
        self.select("normal", "odd", "swears")
        self.playlist.update()
        self.assertEqual(self.music.mock_calls, [])
        self.ready.return_value = (48_000, -16, 2)
        self.music.load.side_effect = pg.error("Unsupported file")
        with self.assertLogs("ramraid.audio", level="WARNING") as log:
            self.select("normal", "odd", "swears")
            self.playlist.update()
            self.select("normal", "odd", "swears")
        self.assertEqual(len(log.records), 3)
        self.assertEqual(len(self.loaded()), 3)
        self.music.play.assert_not_called()
        self.playlist = Soundtrack(self.root / "missing-directory")
        self.select("normal")
        self.assertEqual(len(self.loaded()), 3)
