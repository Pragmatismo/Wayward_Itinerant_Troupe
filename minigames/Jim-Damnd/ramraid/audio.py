from .common import ASSETS
import pygame as pg


class Audio:
    def __init__(self):
        self.clips = {}
        self.muted = False
        self.foot_at = 0
        self.last = {}
        try:
            if not pg.mixer.get_init():
                pg.mixer.init(frequency=22050, channels=2, buffer=512)
            pg.mixer.set_num_channels(14)
            for p in (ASSETS / "audio").glob("*.wav"):
                self.clips[p.stem] = pg.mixer.Sound(str(p))
        except pg.error:
            self.clips.clear()

    def configure(self, prefs):
        self.muted = prefs.muted
        if self.muted and pg.mixer.get_init():
            pg.mixer.stop()
        for key, clip in self.clips.items():
            base = 0.10 if key == "foot" else 0.28 if key in ("arrow", "leaf", "straw") else 0.43
            mix = prefs.crew if key in ("foot", "hazzar", "scatter") else prefs.effects
            clip.set_volume(base * (prefs.master / 100) * (mix / 100))

    def race(self, r):
        now = pg.time.get_ticks() / 1000
        if not self.muted:
            for key in dict.fromkeys(r.events):
                if key in self.clips and now - self.last.get(key, -10) > (
                    0.20 if key in ("food", "coin") else 0.085
                ):
                    self.clips[key].play()
                    self.last[key] = now
            speed = r.ram.speed
            if speed > 1 and now >= self.foot_at and r.status == "running" and "foot" in self.clips:
                self.clips["foot"].play()
                self.foot_at = now + 0.16 + 0.85 / (speed + 0.4)
        r.events.clear()
