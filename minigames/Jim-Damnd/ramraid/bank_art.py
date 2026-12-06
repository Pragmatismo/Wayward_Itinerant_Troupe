"""Small reusable strips of turf and scree for the valley shoulders."""

from functools import lru_cache
import math
import random
import pygame as pg
from .common import ASSETS, project
from .physics import bank_height
from .arcade_map import SPAN

STRIP = 16


@lru_cache(maxsize=1)
def grain():
    return pg.image.load(str(ASSETS / "arcade" / "ground-grain.png")).convert()


@lru_cache(maxsize=80)
def strip(side, width, grass, stone, variant):
    rng = random.Random(8301 + variant + 31 * side)

    def pos(depth, y):
        return project(side * depth, y, bank_height(min(width, max(0, depth))))

    corners = [pos(d, y) for d in (-0.6, width + 1.5) for y in (0, STRIP)]
    left, top = (math.floor(min(p[i] for p in corners)) - 2 for i in (0, 1))
    w, h = (math.ceil(max(p[i] for p in corners)) - offset + 3
            for i, offset in enumerate((left, top)))
    image = pg.Surface((w, h), pg.SRCALPHA)

    def xy(d, y):
        u, v = pos(d, y)
        return round(u - left), round(v - top)

    def ink(t, shade):
        return tuple(round(min(255, max(0, (a + (b - a) * t + shade) * 1.14))) for a, b in zip(grass, stone))

    # The foot feathers into turf. Broken rock faces become prominent near the lip.
    fractions = (0, .17, .36, .58, .78, 1, 1 + 1.4 / width)
    rows = []
    for j in range(9):
        seam = j in (0, 8)
        rows.append([xy(t * width + (0 if seam else rng.uniform(-.37, .37)),
                        j * 2 + (0 if seam else rng.uniform(-.45, .45))) for t in fractions])
    for lower, upper in zip(rows, rows[1:]):
        for i, t in enumerate(fractions[:-1]):
            shade = (6 if side < 0 else -8) * t + rng.uniform(-4, 4)
            tint = min(1, t ** 1.4)
            pg.draw.polygon(image, ink(tint, shade), (lower[i], upper[i], upper[i+1]))
            pg.draw.polygon(image, ink(tint, shade + rng.uniform(-4, 3)),
                            (lower[i], upper[i+1], lower[i+1]))
    for _ in range(320):
        d, y = rng.uniform(.1, width), rng.uniform(.16, STRIP - .16)
        t = d / width
        x, v = xy(d, y)
        if t > .5 and rng.random() < t * .55:
            size = rng.choice((2, 3, 4, 6))
            pg.draw.polygon(image, ink(t, -21), [(x-size, v), (x, v-size//2-1), (x+size, v), (x, v+2)])
            pg.draw.line(image, ink(t, 17), (x-size, v), (x, v-size//2-1))
        else:
            pg.draw.line(image, ink(t**1.4, rng.choice((-12, 9))), (x, v), (x+2, v-2))
    texture = grain()
    tw, th = texture.get_size()
    for y in range(-((variant * 39) % th), h, th):
        for x in range(0, w, tw):
            image.blit(texture, (x, y), special_flags=pg.BLEND_RGB_MULT)
    return image, left, top


def draw(target, race, off, x0, y0, x1, y1):
    width = race.ram.bank_width
    for side, foot in ((-1, width), (1, race.data["width"] - width)):
        if (side < 0 and x0 > foot + 1) or (side > 0 and x1 < foot - 1):
            continue
        for j in range(math.floor(y0 / STRIP), math.ceil(y1 / STRIP)):
            y = j * STRIP
            if race.arcade:
                zone = race.world.zones.get(y // SPAN)
                if not zone:
                    continue
                data = zone.data
            else:
                data = race.data
                if y >= data["length"] or y + STRIP <= 0:
                    continue
            grass = tuple(data.get("grass", (120, 143, 84)))
            rock = tuple(data.get("soil_tint", (154, 139, 109)))
            patch, dx, dy = strip(side, width, grass, rock, j % 4)
            u, v = project(foot, y)
            target.blit(patch, (round(u + off[0]) + dx, round(v + off[1]) + dy))
