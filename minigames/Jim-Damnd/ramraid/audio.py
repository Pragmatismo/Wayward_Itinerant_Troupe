import logging
import random

import pygame as pg
from .common import ASSETS


MIXER_RATE = 48_000
MUSIC_CATEGORIES = {"normal": "Normal", "odd": "Odd", "swears": "Music with swear words"}
MUSIC_FORMATS = {".ogg", ".oga", ".opus", ".mp3", ".flac", ".wav"}


class Soundtrack:
    """Stream a shuffled pass through the selected music folders."""

    def __init__(self, folder):
        self.library = {}
        for path in folder.rglob("*"):
            if path.suffix.lower() in MUSIC_FORMATS and path.is_file():
                top = path.relative_to(folder).parts[0].lower()
                self.library[path] = top if top in MUSIC_CATEGORIES else "normal"
        self.allowed = set()
        self.remaining = []
        self.current = None
        self.volume = 0.0

    def configure(self, categories, volume):
        allowed = {track for track, category in self.library.items() if categories[category]}
        if allowed != self.allowed:
            # Keep the unplayed part of this pass when the player edits a filter.
            self.remaining = [track for track in self.remaining if track in allowed]
            self.remaining.extend(sorted(allowed - self.allowed))
            random.shuffle(self.remaining)
            self.allowed = allowed

        was_audible = self.volume > 0
        self.volume = volume
        if not pg.mixer.get_init():
            return
        if self.current is not None and self.current not in allowed:
            pg.mixer.music.stop()
            pg.mixer.music.unload()
            self.current = None
        pg.mixer.music.set_volume(volume)
        if self.current is not None and was_audible != (volume > 0):
            if volume > 0:
                pg.mixer.music.unpause()
            else:
                pg.mixer.music.pause()
        self.update()

    def update(self):
        if self.volume <= 0 or not self.allowed or not pg.mixer.get_init():
            return
        if self.current is not None and pg.mixer.music.get_busy():
            return
        while self.allowed:
            if not self.remaining:
                self.remaining = sorted(self.allowed)
                random.shuffle(self.remaining)
            if len(self.remaining) > 1 and self.remaining[-1] == self.current:
                self.remaining[0], self.remaining[-1] = self.remaining[-1], self.remaining[0]
            track = self.remaining.pop()
            try:
                pg.mixer.music.load(str(track))
                pg.mixer.music.set_volume(self.volume)
                pg.mixer.music.play()
            except (pg.error, OSError) as error:
                logging.getLogger(__name__).warning("Skipping music file %s: %s", track, error)
                self.allowed.remove(track)
                del self.library[track]
            else:
                self.current = track
                return
        self.current = None


class Audio:
    def __init__(self):
        self.clips = {}
        self.muted = False
        self.foot_at = 0
        self.last = {}
        self.music = Soundtrack(ASSETS / "music")
        try:
            if not pg.mixer.get_init():
                pg.mixer.init(frequency=MIXER_RATE, channels=2, buffer=512)
            pg.mixer.set_num_channels(16)
            pg.mixer.set_reserved(2)  # Keep the two driving cues audible during a collapse.
            for p in (ASSETS / "audio").glob("*.wav"):
                self.clips[p.stem] = pg.mixer.Sound(str(p))
        except pg.error:
            self.clips.clear()

    def configure(self, prefs, session_mute=False):
        self.muted = prefs.muted or session_mute
        if self.muted and pg.mixer.get_init():
            pg.mixer.stop()
        music_volume = 0.0 if self.muted else prefs.master * prefs.music / 10_000
        self.music.configure(prefs.music_categories, music_volume)
        for key, clip in self.clips.items():
            base = 0.10 if key == "foot" else 0.28 if key in ("arrow", "leaf", "straw") else 0.43
            mix = prefs.crew if key in ("foot", "hazzar", "for_the_queen", "scatter") else prefs.effects
            clip.set_volume(base * (prefs.master / 100) * (mix / 100))

    def race(self, r):
        now = pg.time.get_ticks() / 1000
        if not self.muted:
            for key in dict.fromkeys(r.events):
                if key in self.clips and now - self.last.get(key, -10) > (
                    0.20 if key in ("food", "coin") else 0.085
                ):
                    if key in ("for_the_queen", "hazzar"):
                        pg.mixer.Channel(int(key == "hazzar")).play(self.clips[key])
                    else:
                        self.clips[key].play()
                    self.last[key] = now
            speed = r.ram.speed
            if speed > 1 and now >= self.foot_at and r.status == "running" and "foot" in self.clips:
                self.clips["foot"].play()
                self.foot_at = now + 0.16 + 0.85 / (speed + 0.4)
        r.events.clear()
