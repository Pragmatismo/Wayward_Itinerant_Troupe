"""Compose one set of fitted voxel parts for either the chase camera or the workshop bench."""

from functools import lru_cache
import math
import pygame as pg
from .common import ASSETS, AZIMUTH, project, turn, read_json
from .equipment import BERTHS

BENCH_SCALE = 26 * 2.62
BENCH_ANGLE = math.radians(6)


class RigArt:
    def __init__(self, sprites):
        self.sprites = sprites
        self.directions = {
            k: sum(frame.startswith("s") for frame in meta["frames"])
            for k, meta in sprites.meta.items()
            if k.startswith("rig_")
        }
        self.closeup_sheet = None
        self.closeup_meta = read_json(ASSETS / "workshop/closeups.json")

    @lru_cache(maxsize=40)
    def closeup(self, key):
        if self.closeup_sheet is None:
            self.closeup_sheet = pg.image.load(
                str(ASSETS / "workshop/closeups.png")
            ).convert_alpha()
        x, y, w, h, dx, dy = self.closeup_meta[key]
        return self.closeup_sheet.subsurface((x, y, w, h)), dx, dy

    def assembly(self, fit, direction, phase, action, aim, bench):
        angle = direction * math.tau / 64
        if bench:
            c, s = math.cos(BENCH_ANGLE), math.sin(BENCH_ANGLE)

            def pos(x, y, z):
                return (
                    (x * c + y * s) * BENCH_SCALE,
                    ((x * s - y * c) * math.sin(math.pi / 3) - z * 0.5) * BENCH_SCALE,
                )

        else:

            def pos(x, y, z):
                return project(*turn(x, y, angle), z)

        pieces = []

        def place(part, x, y, z, layer, pose=0, facing=None):
            key = "rig_" + part
            if bench:
                img, dx, dy = self.closeup(key)
            else:
                count = self.directions[key]
                d = self.sprites.direction(angle if facing is None else facing, count)
                img, dx, dy = self.sprites.get(key, f"i{pose}.{d}")
            u, v = pos(x, y, z)
            pieces.append((layer, pos(x, y, 0)[1], img, round(u) + dx, round(v) + dy))

        view = BENCH_ANGLE if bench else AZIMUTH + angle
        place("frame", 0, 0, 0, 1, phase)
        place(fit.shaft, 0, 0, 0, 3)
        place(fit.head, 0, 2.4, 1.5, 4)
        for side in [-1, 1]:
            for row, y in enumerate([1.3, -1.6]):
                # The near bearers cover the sides of the beam when it turns broadside.
                far = side * math.sin(view) < -0.25
                place(
                    fit.bearers,
                    side * 1.7,
                    y,
                    0,
                    0 if far else 6,
                    (phase + int(side > 0) + 2 * row) % 4,
                )
        place("jim", 0, 1.33, 1.95, 5)
        for i, kind in enumerate(fit.riders):
            if kind != "empty":
                firing = bool(action & (1 << i))
                facing = aim[i] * math.tau / 32 if firing and not bench else None
                place(kind, *BERTHS[i], 5, int(firing), facing)
        pieces.sort(key=lambda c: (c[0], c[1]))
        left = min(x for _, __, im, x, y in pieces)
        top = min(y for _, __, im, x, y in pieces)
        width = max(x + im.get_width() for _, __, im, x, y in pieces) - left
        height = max(y + im.get_height() for _, __, im, x, y in pieces) - top
        surf = pg.Surface((width, height), pg.SRCALPHA)
        surf.blits([(im, (x - left, y - top)) for _, __, im, x, y in pieces])
        return surf, left, top

    @lru_cache(maxsize=180)
    def field(self, fit, direction, phase, action, aim):
        return self.assembly(fit, direction, phase, action, aim, False)

    @lru_cache(maxsize=28)
    def bench(self, fit):
        img, x, y = self.assembly(fit, 0, 0, 0, (), True)
        shade = pg.mask.from_surface(img).to_surface(
            setcolor=(10, 16, 18, 122), unsetcolor=(0, 0, 0, 0)
        )
        small = pg.transform.smoothscale_by(shade, 0.15)
        shade = pg.transform.smoothscale(small, shade.get_size())
        return img, x, y, shade

    def on_bench(self, dst, fit, origin, scale=1.0):
        img, dx, dy, shadow = self.bench(fit)
        if scale != 1.0:
            img = pg.transform.smoothscale_by(img, scale)
            shadow = pg.transform.smoothscale_by(shadow, scale)
        x = origin[0] + dx * scale
        y = origin[1] + dy * scale
        dst.blit(shadow, (round(x + 9 * scale), round(y + 12 * scale)))
        dst.blit(img, (round(x), round(y)))

    @lru_cache(maxsize=96)
    def thumbnail(self, key, w, h):
        img = self.closeup("rig_" + key)[0]
        scale = min(w / img.get_width(), h / img.get_height())
        return pg.transform.smoothscale_by(img, scale)
