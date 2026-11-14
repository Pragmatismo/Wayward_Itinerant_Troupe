"""Offline pixels, random seeks, bounded buffers and clock-based playback."""
from pathlib import Path
import tempfile
import threading
import time
import unittest
from unittest.mock import patch

from PIL import Image

from minigames.LocustWar.render_cache import (
    Camera, FrameArchive, FrameReader, PlaybackClock, RenderCancelled, Stamp, bake_replay,
)
from minigames.LocustWar.replay import PackedFrames


def scene(turn):
    return dict(turn=turn, eaten=turn, spawned=3,
        plants=[dict(id=p, x=p%3+.5, y=p//3+.5, stalk=True,
                     leaves=[max(0, 3-turn)]*24) for p in range(9)],
        units=[dict(id=0, kind='duck', x=turn*.2, y=1, status='active', row=0,
                    path=[[max(0, turn-1)*.2, 1], [turn*.2, 1]])],
        locusts=[dict(id=i, x=2.5-i*.1, y=1.5, leaf=None) for i in range(turn, 3)],
        apparatus=[dict(kind='water', x=-.25, y=1, level=4)],
        effects=[dict(kind='skill', x=1, y=1, shape='semicircle', radius=.7, special='Bill Sweep',
                      born=1, duration=4, facing=[1, 0]),
                 dict(kind='water_jet', x=-.25, y=1, tx=1, ty=1, born=1, duration=3)])


def archive(count=24):
    result = FrameArchive(Camera(32, 24), 6)
    for i in range(count):
        result.append(Image.new('RGB', (32,24), (i*7%255, 30, 40)), Stamp(i, 1, 0, i, i, 0, i))
    result.finish()
    return result


def wait_for(predicate, timeout=3):
    deadline = time.monotonic()+timeout
    while not predicate():
        if time.monotonic() > deadline:
            raise AssertionError('background frame decoding did not finish')
        time.sleep(.002)


class RenderCacheTests(unittest.TestCase):
    def test_every_intermediate_and_final_fade_frame_is_finished_without_tk(self):
        frames = PackedFrames()
        for turn in range(3): frames.append(scene(turn))
        progress = []
        with patch('PIL.ImageTk.PhotoImage', side_effect=AssertionError('Tk used in a render worker')):
            movie = bake_replay(frames, 3, 3, 2, Camera(400,300), lambda done,total: progress.append((done,total)))
        try:
            self.assertEqual(len(movie), 1+(2+7)*3)
            self.assertEqual([s.fraction for s in movie.stamps[1:4]], [1/3, 2/3, 1])
            self.assertEqual(movie.stamps[-1].tail, 7)
            self.assertEqual(progress[-1], (len(movie),len(movie)))
            self.assertNotEqual(movie.decode(0),movie.decode(6))
            self.assertTrue(movie.decode(5).startswith(b'P6\n400 300\n255\n'))
        finally:
            directory = movie.path.parent
            movie.close()
        self.assertFalse(directory.exists())

    def test_random_seek_reads_the_requested_image_without_decoding_prior_images(self):
        movie = archive()
        try:
            packet = movie.decode(19)
            rgb = packet.split(b'\n',3)[3]
            self.assertLessEqual(abs(rgb[0]-19*7), 3)
            self.assertEqual(movie.stamps[19].turn,19)
            self.assertNotEqual(movie.decode(2), packet)
        finally: movie.close()

    def test_cancellation_removes_a_partly_rendered_movie(self):
        event = threading.Event()
        with tempfile.TemporaryDirectory() as directory:
            original = tempfile.TemporaryDirectory
            def temporary(*args, **kwargs):
                kwargs['dir'] = directory
                return original(*args, **kwargs)
            with patch('minigames.LocustWar.render_cache.tempfile.TemporaryDirectory', side_effect=temporary):
                with self.assertRaises(RenderCancelled):
                    bake_replay([scene(0),scene(1),scene(2)],3,3,2,Camera(320,250),
                                lambda done,total: event.set(), event)
            self.assertEqual(list(Path(directory).iterdir()), [])

    def test_decoder_prioritizes_new_seeks_and_keeps_a_bounded_buffer(self):
        movie = archive(80)
        reader = FrameReader(movie, memory_bytes=32*24*3*4)
        try:
            reader.request(0)
            reader.request(70)
            reader.request(12, 4)
            wait_for(lambda: reader.get(12) is not None)
            self.assertEqual(reader.get(12), movie.decode(12))
            self.assertLessEqual(len(reader.cache), reader.capacity)
            self.assertIsNone(reader.error)
        finally:
            reader.close()
            self.assertFalse(reader.thread.is_alive())
            movie.close()

    def test_zero_intermediates_still_has_one_complete_picture_per_turn(self):
        movie = bake_replay([scene(0),scene(1),scene(2)],3,3,0,Camera(320,250))
        try:
            self.assertEqual(len(movie), 1+2+7)
            self.assertEqual(movie.frame_seconds, .18)
        finally: movie.close()


class PlaybackClockTests(unittest.TestCase):
    def setUp(self):
        self.time = 100.
        self.movie = archive(200)
        self.clock = PlaybackClock(self.movie, lambda: self.time)

    def tearDown(self): self.movie.close()

    def test_slow_callbacks_do_not_accumulate_rendering_delay(self):
        self.clock.play()
        for delay in (.04,.12,.08,.2):
            self.time += delay
            self.clock.position()
        self.assertAlmostEqual(self.clock.position(), .44/self.movie.frame_seconds)

    def test_speed_changes_preserve_position_then_advance_at_the_new_rate(self):
        self.clock.play()
        self.time += .3
        before = self.clock.position()
        self.clock.set_speed(4)
        self.assertAlmostEqual(self.clock.position(), before)
        self.time += .3
        self.assertAlmostEqual(self.clock.position()-before, 1.2/self.movie.frame_seconds)
        self.clock.pause()
        position = self.clock.position()
        self.time += 10
        self.assertEqual(self.clock.position(), position)

    def test_seek_and_restart_keep_current_speed_and_clamp_at_the_end(self):
        self.clock.set_speed(8)
        self.clock.play()
        self.clock.seek(60)
        self.assertEqual(self.clock.position(),60)
        self.time += .03
        self.assertAlmostEqual(self.clock.position(),68)
        self.clock.seek(0)
        self.assertEqual(self.clock.speed,8)
        self.time += 30
        self.assertEqual(self.clock.position(),len(self.movie)-1)


if __name__ == '__main__': unittest.main()
