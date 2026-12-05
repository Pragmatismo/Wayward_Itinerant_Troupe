"""Voxel originals for the barley uplands and the river marches.
All geometry uses the same 10 cm grid as the original Outskirts kit.
"""

import math
import random
from make_models import ASSETS, Brush, model, catalog, ram, person, sack, wheel, barrel, crate
from voxel import BASE
from ramraid.common import read_json, write_json

TAU = math.tau


def ring(b, radius, axis_y, cz, width, mat, thickness=2, center_x=0):
    """A vertical hoop in the X/Z plane."""
    for x in range(-radius, radius + 1):
        for z in range(-radius, radius + 1):
            if (radius - thickness) ** 2 <= x * x + z * z <= radius**2:
                b.box(center_x + x, axis_y, cz + z, center_x + x, axis_y + width - 1, cz + z, mat)


def round_course(b, radius, z, height, mat, rim=False):
    """Masonry drum with staggered voussoirs around its circumference."""
    for y in range(-radius, radius + 1):
        for x in range(-radius, radius + 1):
            if x * x + y * y > radius * radius:
                continue
            angle = math.atan2(y, x) / TAU + 1
            block = int(angle * 12 + z // 4 * 0.5)
            b.box(x, y, z, x, y, z + height - 1, mat, (block * 11 + z // 4) % 3 if not rim else 2)


def posts(b, halfwidth, halfdepth, z, mat="beam"):
    for x in (-halfwidth, halfwidth):
        for y in (-halfdepth, halfdepth):
            b.box(x - 1, y - 1, 0, x + 1, y + 1, z, mat)


def emblem(b, ford, y, z, scale=1):
    """The sheaf or white heron woven in the two households' colours."""
    segs = (
        [
            ((-4, 1), (2, 3)),
            ((2, 3), (0, 6)),
            ((0, 6), (3, 9)),
            ((3, 9), (6, 8)),
            ((0, 2), (-1, -3)),
        ]
        if ford
        else [
            ((0, -3), (0, 7)),
            ((0, 1), (-4, 6)),
            ((0, 3), (4, 8)),
            ((0, 0), (3, 3)),
            ((0, 4), (-3, 8)),
        ]
    )
    for (x1, z1), (x2, z2) in segs:
        b.line(
            (x1 * scale, y, z + z1 * scale),
            (x2 * scale, y, z + z2 * scale),
            max(0.8, scale * 0.86),
            "cream" if ford else "saffron",
        )
    if ford:
        b.dot(4 * scale, y, z + 8 * scale, "gold")


def stripe_awning(b, width, depth, z, hue):
    for x in range(-width, width + 1):
        mat = hue if (x + width) // 5 % 2 == 0 else "linen"
        for y in range(-depth, depth + 1):
            top = z + round((y + depth) * 0.29)
            b.box(x, y, top, x, y, top + 1, mat)
        tip = z - 3 - ((x + width) % 5 in (1, 2, 3))
        b.box(x, -depth, tip, x, -depth, z, mat)
    for x in [-width + 1, width - 1]:
        b.box(x, -depth + 1, 0, x + 1, -depth + 2, z, "beam")
        b.box(x, depth - 1, 0, x + 1, depth, z + depth * 0.58, "beam")


def harvest_assets():
    group = "Harvest & tithe"
    b = Brush()
    for x, y, r in [(-6, -2, 4), (5, 3, 5), (7, -5, 3), (-3, 5, 3)]:
        for i in range(7):
            a = i * TAU / 7
            b.ell(
                x + math.cos(a) * r * 0.43,
                y + math.sin(a) * r * 0.43,
                r * 0.61,
                r * 0.65,
                r * 0.62,
                r * 0.78,
                "marigold",
                i % 3,
            )
        b.line((x, y, r * 1.3), (x + 1, y + 1, r * 1.8), 1, "bark")
        b.line((x, y, 1), (x + 3, y + 5, 1), 0.9, "leaf")
    model("pumpkins", "Crown pumpkins", b, [2, 1.8], 0.45, 7, "leaf", group, parts=4)
    b = Brush()
    rng = random.Random(81)
    for _ in range(32):
        x, y = rng.randrange(-10, 11), rng.randrange(-9, 10)
        h = rng.randrange(5, 11)
        b.line((x, y, 0), (x + 1, y, h), 0.75, "leaf")
        b.ell(x + 1, y, h, 1.65, 1.45, 1, "orchid" if x % 3 else "blue")
        b.dot(x + 1, y, h + 1, "saffron")
    model("flax", "Flowering flax", b, [2, 1.8], 0.25, 4, "leaf", group, parts=3)
    b = Brush()
    for x, y in [(-5, -2), (4, -3), (1, 4)]:
        for j in range(13):
            a = j * TAU / 13
            for lo, hi, z0, z1 in [(5, 1.7, 0, 9), (1.7, 2.7, 9, 16)]:
                b.line(
                    (x + math.cos(a) * lo, y + math.sin(a) * lo, z0),
                    (x + math.cos(a) * hi, y + math.sin(a) * hi, z1),
                    1.05,
                    "straw" if j % 3 else "rye",
                )
        b.ell(x, y, 8, 3, 3, 1.4, "oak")
    model("stooks", "Barley stooks", b, [1.7, 1.6], 1.0, 14, "straw", group, drop={"grain": 1})
    b = Brush()
    b.box(-1, -1, 0, 1, 1, 23, "beam")
    b.box(-9, -1, 15, 9, 1, 16, "cut")
    b.ell(0, 0, 13, 4, 2.6, 5.5, "petrol")
    for s in [-1, 1]:
        b.line((s * 3, 0, 15), (s * 8, 0, 14), 1.7, "petrol")
        b.ell(s * 9, 0, 14, 2.1, 1.5, 1.6, "straw")
    b.ell(0, 0, 20, 3.2, 3, 3.4, "linen")
    b.ell(0, 0, 23, 5, 4, 1.1, "rye")
    b.ell(0, 0, 24, 3, 2.5, 2, "thatch")
    b.dot(-1, -3, 21, "char")
    b.dot(1, -3, 21, "char")
    b.box(0, -3, 17, 3, -2, 17, "ruby")
    model("scarecrow", "Patchcoat scarecrow", b, [0.55, 0.6], 0.65, 12, "straw", group, parts=4)
    b = Brush()
    for x in [-14, 14]:
        b.box(x - 1, -1, 0, x + 1, 1, 22, "beam")
    for z in [7, 14, 19]:
        b.box(-15, 0, z, 15, 1, z, "oak")
    for x in range(-11, 12, 5):
        b.line((x, 0, 0), (x + 1, 0, 17), 1.5, "bark")
        for side in [-1, 1]:
            b.ell(x + side * 3, -1, 10 + side * 3, 4, 3, 3, "moss")
            b.ell(x + side * 3, -4, 9 + side * 3, 1.9, 1.4, 2.1, "saffron")
    model("pear_frame", "Espalier pears", b, [3.15, 0.7], 2.3, 24, "leaf", group, drop={"apple": 2})
    b = Brush()
    posts(b, 8, 7, 7)
    b.box(-11, -9, 6, 11, 9, 8, "honey")
    for a in range(20):
        t = a * TAU / 20
        x = round(7 * math.cos(t))
        y = round(7 * math.sin(t))
        b.box(x - 1, y - 1, 9, x + 1, y + 1, 17, "oak", a % 3)
        for z in [10, 16]:
            b.dot(x * 1.14, y * 1.14, z, "iron")
    b.ell(0, 0, 16, 6.9, 6.9, 1.4, "apple")
    b.box(-10, 0, 7, -8, 2, 27, "beam")
    b.box(8, 0, 7, 10, 2, 27, "beam")
    b.box(-11, -1, 25, 11, 2, 27, "cut")
    b.box(-1, 0, 17, 1, 1, 31, "iron")
    b.box(-7, 0, 30, 7, 1, 31, "honey")
    b.box(-1, -13, 7, 1, -8, 8, "copper")
    model(
        "cider_press",
        "Screw cider press",
        b,
        [2.3, 2],
        3.8,
        34,
        "wood",
        group,
        drop={"ale": 2},
        parts=8,
    )
    b = Brush()
    stripe_awning(b, 14, 8, 21, "burgundy")
    b.box(-13, -7, 8, 13, 6, 10, "honey")
    for x in [-10, 1, 9]:
        b.add(sack(), x, 0, 11)
    model(
        "tithe_stall",
        "Tithe weigh-house stall",
        b,
        [2.8, 1.8],
        3.2,
        45,
        "wood",
        group,
        drop={"coin": 2, "grain": 1},
        parts=8,
    )
    b = Brush()
    b.box(-8, -5, 0, 8, 5, 2, "beam")
    b.box(-1, -1, 2, 1, 1, 18, "brass")
    b.box(-9, 0, 17, 9, 1, 18, "honey")
    for x in [-8, 8]:
        for s in [-1, 1]:
            b.line((x, 0, 17), (x + s * 3, -1, 10), 0.8, "iron")
        b.ell(x, -1, 9, 4, 3.5, 1, "brass")
    b.ell(-8, -1, 11, 2, 2, 2, "iron")
    model(
        "balance", "Tithe scales", b, [1.8, 1.1], 1.5, 36, "wood", group, drop={"coin": 2}, parts=5
    )
    b = Brush()
    for y in range(-12, 13):
        for z in range(14):
            rad = 7 if 3 < z < 11 else 6
            if abs(y) > 10:
                continue
            b.box(-rad, y, z, rad, y, z, "honey", (y // 3) % 3)
    for y in [-8, 8]:
        b.box(-8, y, 0, 8, y + 1, 13, "iron")
    b.box(-7, -11, 8, 7, -10, 10, "burgundy")
    b.box(-2, -12, 7, 2, -11, 11, "gold")
    model(
        "pay_chest",
        "Bailiff’s strongbox",
        b,
        [1.8, 2.2],
        4.4,
        64,
        "wood",
        group,
        drop={"coin": 8},
        parts=7,
    )
    b = Brush()
    for z in range(0, 29, 3):
        round_course(b, 10, z, 3, "plank")
    for z in [3, 14, 26]:
        round_course(b, 11, z, 1, "iron", True)
    for z in range(12):
        round_course(b, max(1, 13 - z), 29 + z, 1, "clay")
    b.box(-3, -11, 2, 3, -10, 10, "beam")
    b.box(-2, -12, 9, 2, -11, 10, "brass")
    model(
        "barley_bin",
        "Conical barley bin",
        b,
        [2.4, 2.4],
        9.5,
        50,
        "wood",
        group,
        drop={"grain": 3},
        parts=9,
    )
    b = Brush()
    posts(b, 9, 6, 13)
    b.box(-12, -7, 7, 12, 7, 10, "plank")
    b.ell(0, 0, 13, 9, 6, 6, "rye")
    for y in [-6, 6]:
        ring(b, 6, y, 14, 1, "honey", 2)
    b.box(-13, -8, 13, 13, -7, 15, "oak")
    b.box(11, -8, 11, 13, -5, 16, "iron")
    b.box(12, -10, 10, 14, -8, 11, "cut")
    model(
        "winnower",
        "Hand-cranked winnower",
        b,
        [2.8, 1.7],
        3.5,
        28,
        "wood",
        group,
        drop={"grain": 1},
    )
    b = Brush()
    for x, y, z in [(-6, -3, 3), (1, -3, 3), (7, -2, 3), (-3, -2, 8), (4, -1, 8), (1, 0, 12)]:
        for j in range(-8, 9):
            b.ell(
                x,
                y + j,
                z,
                3.2,
                1,
                3.1,
                "bark" if j not in (-8, 8) else "cut",
                j % 3 if abs(j) == 8 else 1,
            )
    model("cordwood", "Split cordwood", b, [2, 2.2], 4, 23, "wood", group, parts=7)
    b = Brush()
    for x in [-6, 6]:
        b.box(x, -7, 0, x + 1, 7, 3, "beam")
    for j in range(-7, 8, 3):
        b.box(-8, j, 4, 8, j + 1, 5, "honey")
    b.add(crate("fruit"), -2, 1, 6)
    b.box(5, -2, 6, 8, 3, 14, "rye")
    b.line((-7, 6, 4), (-5, 18, 4), 1.1, "oak")
    b.line((7, 6, 4), (5, 18, 4), 1.1, "oak")
    model("hand_sledge", "Harvest sledge", b, [1.8, 2.6], 1.7, 23, "wood", group, drop={"apple": 2})


def river_assets():
    g = "River & mill"
    rng = random.Random(630)
    b = Brush()
    for i in range(19):
        x = rng.randint(-8, 8)
        y = rng.randint(-6, 7)
        h = rng.randint(8, 17)
        b.line((x, y, 0), (x + 1, y, h), 0.75, "moss")
        b.ell(x + 1, y, h - 2, 1.1, 1.1, 2.8, "rye" if i % 3 else "bark")
        b.line((x, y, 2), (x - 2, y + 1, h * 0.65), 0.8, "grass")
    model("bullrush", "Bulrush bed", b, [1.9, 1.5], 0.25, 3, "leaf", g, parts=3)
    b = Brush()
    for x, y in [(-5, 0), (3, 4), (6, -4), (-3, -5)]:
        b.ell(x, y, 0, 3.4, 3.1, 0.6, "jade")
        b.ell(x, y, 1, 2, 1.8, 1, "flower")
        b.dot(x, y, 2, "straw")
    model("lilies", "Water lilies", b, [1.7, 1.6], 0.1, 2, "leaf", g, parts=3)
    b = Brush()
    b.line((0, 0, 0), (-1, 1, 20), 2.7, "bark")
    for j in range(9):
        a = TAU * j / 9
        x = math.cos(a) * 12
        y = math.sin(a) * 10
        z = 22 + rng.randint(-2, 3)
        b.line((-1, 1, 15), (x, y, z), 1.7, "bark")
        b.ell(x * 0.7, y * 0.7, z + 2, 7.2, 6.4, 4.8, "moss", j % 3)
        for k in range(5):
            xx = x + rng.randint(-4, 4)
            yy = y + rng.randint(-4, 4)
            length = rng.randrange(6, 15)
            b.line((xx, yy, z + 1), (xx + 1, yy + 2, z - length), 1.45, "sage" if k % 2 else "leaf")
    model("pollard", "Pollarded willow", b, [1.1, 1.1], 12, 48, "leaf", g, parts=9)
    b = Brush()
    for y in range(-17, 18):
        w = max(1, round(6.8 * (1 - (abs(y) / 18) ** 1.8)))
        b.box(-max(0, w - 2), y, 0, max(0, w - 2), y, 1, "char")
        for s in [-1, 1]:
            b.box(s * w, y, 2, s * w, y, 5 + (abs(y) > 13) * 2, "oak", (y // 4) % 3)
            b.dot(s * w, y, 6 + (abs(y) > 13) * 2, "cut")
        b.box(-w + 1, y, 1, w - 1, y, 2, "plank")
    for y in [-8, 3]:
        b.box(-5, y, 4, 5, y + 1, 5, "honey")
    b.line((-5, -7, 6), (7, 9, 7), 0.9, "cut")
    model("skiff", "Tarred ferry skiff", b, [1.55, 3.55], 3, 30, "wood", g, parts=6)
    b = Brush()
    for x in [-9, 9]:
        b.box(x, -1, 0, x + 1, 1, 18, "beam")
    b.box(-10, -1, 17, 10, 1, 18, "oak")
    for x in range(-7, 8, 2):
        h = 11 + round(2 * math.cos(x * 0.4))
        b.line((x, 0, 16), (x, 0, 16 - h), 0.6, "linen")
        for z in range(7, 16, 3):
            b.line((x, 0, z), (x + 2, 0, z - 1), 0.63, "rye")
    model("net_frame", "Drying seine net", b, [2.1, 0.5], 1.2, 17, "cloth", g, parts=5)
    b = Brush()
    posts(b, 9, 3, 15)
    b.box(-11, -1, 15, 11, 1, 16, "honey")
    for i, x in enumerate([-7, -2, 4, 8]):
        b.line((x, 0, 15), (x, 0, 12), 0.7, "rye")
        b.ell(x, -1, 9, 1.9, 1.3, 4, "silver" if i % 2 else "blue")
        b.box(x - 1, -1, 5, x + 1, 0, 6, "steel")
    model("fish_rack", "Silver bream rack", b, [2.3, 0.9], 1.4, 18, "wood", g, drop={"grain": 1})
    b = Brush()
    for y in range(-8, 9):
        rad = 2.5 if y < -5 else 4.4
        for i in range(12):
            a = TAU * i / 12 + 0.08 * y
            b.dot(rad * math.cos(a), y, 5 + rad * math.sin(a), "rye" if i % 2 else "honey")
        if y in [-8, -3, 5, 8]:
            ring(b, round(rad), y, 5, 1, "oak", 1)
    model("eel_pot", "Woven eel trap", b, [1, 1.8], 0.7, 13, "straw", g, parts=4)
    b = Brush()
    b.box(-3, -3, 0, 3, 3, 13, "bark")
    b.ell(0, 0, 14, 4, 4, 1.3, "cut")
    for z in [4, 6, 8]:
        round_course(b, 4, z, 1, "linen")
    b.line((2, -1, 6), (8, -5, 1), 0.9, "rye")
    model("mooring", "Rope bollard", b, [0.8, 0.8], 2.1, 15, "wood", g, parts=4)
    b = Brush()
    for x in [-10, 10]:
        b.box(x - 2, -4, 0, x + 2, 4, 22, "beam")
    for z in range(3, 18, 3):
        b.box(-8, -2, z, 8, 1, z + 2, "oak", z % 3)
    b.box(-14, -3, 22, 14, 1, 24, "cut")
    b.box(-1, -1, 16, 1, 1, 29, "iron")
    ring(b, 5, -5, 27, 2, "iron", 1)
    b.box(-5, -5, 27, 5, -5, 27, "brass")
    model("sluice", "Screw sluice gate", b, [2.7, 1.0], 8, 55, "wood", g, parts=8)
    b = Brush()
    for z in range(7):
        for x in range(-8, 9):
            for y in range(-8, 9):
                if 4 < x * x + y * y < 73:
                    b.dot(x, y, z, "chalk" if z in (0, 6) else "flint", ((x + y) // 3) % 3)
    for i in range(8):
        a = TAU * i / 8
        b.line(
            (3 * math.cos(a), 3 * math.sin(a), 6),
            (7 * math.cos(a + 0.24), 7 * math.sin(a + 0.24), 6),
            0.75,
            "stone",
        )
    model("millstones", "Dressed millstone", b, [1.8, 1.8], 11, 39, "stone", g)

    def rotor(phase):
        b = Brush()
        radius = 17
        for y in [-4, 4]:
            ring(b, radius, y, 19, 2, "oak", 2)
        for j in range(12):
            a = (j + phase / 4) * TAU / 12
            x = round(radius * math.cos(a))
            z = round(radius * math.sin(a))
            b.line((0, 0, 19), (x, 0, 19 + z), 1.1, "honey")
            b.box(x - 1, -6, z + 18, x + 1, 6, z + 20, "cut", j % 3)
        b.box(-2, -10, 17, 2, 8, 21, "iron")
        return b

    model(
        "wheel_mill",
        "Overshot waterwheel",
        rotor(0),
        [3.6, 1.5],
        9,
        65,
        "wood",
        g,
        parts=8,
        animated=[rotor(i) for i in [1, 2, 3]],
    )
    catalog["wheel_mill"]["cycle_hz"] = 5
    b = Brush()
    b.box(-12, -6, 3, 12, 5, 4, "plank")
    for x in [-10, 10]:
        b.box(x, -7, 0, x + 1, 6, 2, "beam")
    for x in [-10, -4, 3, 9]:
        b.box(x, -6, 4, x + 1, 5, 5, "oak")
    for x in [-12, 11]:
        b.box(x, 4, 0, x + 1, 5, 11, "darkwood")
    model("jetty", "Landing stage", b, [2.6, 1.4], 2.7, 20, "wood", g)
    b = Brush()
    stripe_awning(b, 13, 7, 19, "petrol")
    b.box(-11, -5, 8, 11, 4, 10, "plank")
    for x in [-7, 0, 7]:
        b.ell(x, 0, 11, 3, 1.4, 1.6, "silver")
        b.dot(x - 2, -1, 12, "coal")
        b.box(x + 2, 0, 11, x + 4, 1, 12, "blue")
    model("fish_stall", "Fishwives’ awning", b, [2.7, 1.65], 2.8, 32, "wood", g, drop={"coin": 2})
    b = Brush()
    posts(b, 8, 5, 10)
    b.box(-10, -6, 8, 10, 6, 10, "cut")
    for x in [-5, 5]:
        b.add(barrel(), x, 0, 11)
    b.box(-9, -6, 15, 9, -5, 16, "petrol")
    model("dye_vats", "Woad dyer’s tubs", b, [2.2, 1.4], 3.1, 27, "wood", g, drop={})
    b = Brush()
    b.box(-11, -3, 0, 11, 2, 2, "darkwood")
    for x in [-9, 8]:
        b.box(x, -1, 2, x + 1, 1, 13, "honey")
    b.line((-10, 0, 13), (10, 0, 13), 1, "cut")
    for x in [-6, -3, 0, 3, 6]:
        b.line((x, 0, 12), (x, 2, 3), 1.0, "rye")
    model("hemp_rack", "Ferry ropewalk", b, [2.2, 0.7], 1.8, 19, "wood", g)


def palisade(gate=False):
    b = Brush()
    if gate:
        for x in range(-18, 19, 4):
            b.box(x, -1, 1, x + 2, 2, 19, "oak", x % 3)
            b.box(x + 1, 0, 20, x + 1, 1, 22, "cut")
        for z in [4, 14]:
            b.box(-20, -3, z, 19, -2, z + 2, "iron")
        b.line((-17, -2, 3), (15, -2, 17), 1.2, "cut")
    else:
        for i, x in enumerate(range(-19, 20, 5)):
            h = [23, 25, 24, 27][i % 4]
            b.box(x - 1, -2, 0, x + 2, 2, h - 4, "beam" if i % 3 == 0 else "oak", i % 3)
            b.box(x, -1, h - 3, x + 2, 1, h - 1, "cut")
            b.dot(x + 1, 0, h, "cut")
        for z in [5, 16]:
            b.box(-20, 2, z, 19, 4, z + 1, "darkwood")
    return b


def masonry(ford, slit=False):
    b = Brush()
    stone = "bluestone" if ford else "sandstone"
    h = 31

    def opening(x, z):
        return slit and abs(x) < (2 if z >= 19 else 1) and 13 <= z <= 22

    for x in range(-20, 20):
        for z in range(h):
            if opening(x, z):
                continue
            row = z // 4
            j = (x + 20 + 5 * (row % 2)) // 9
            mat = "mortar" if z % 4 == 0 or (x + 20 + 5 * (row % 2)) % 9 == 0 else stone
            b.box(x, -3, z, x, 3, z, mat, (j * 5 + row * 7) % 3)
    b.box(-20, -4, h, 19, 4, h + 1, "flint" if ford else "chalk")
    for x in [-20, -10, 0, 10]:
        b.box(x, -3, h + 2, x + 5, 3, h + 6, stone, 1)
        b.box(x, -4, h + 7, x + 5, 3, h + 7, "slate" if ford else "chalk")
    if slit:
        b.box(-3, -4, 12, 3, -3, 12, "flint")
        b.box(-3, -4, 23, 3, -3, 24, "chalk")
    return b


def tower(ford):
    b = Brush()
    r = 16 if not ford else 15
    for z in range(43):
        radius = r + 2 if z < 4 or z in [18, 19, 40, 41, 42] else r
        for x in range(-radius, radius + 1):
            for y in range(-radius, radius + 1):
                dist = (x * x + y * y) ** 0.5
                if ford:
                    dist = max(abs(x), abs(y), (0.72 * abs(x) + 0.72 * abs(y)) * 0.91)
                if dist > radius or (dist < radius - 3 and z not in (0, 20, 42)):
                    continue
                if 24 < z < 34 and ((abs(x) < 2 and y < 0) or (abs(y) < 2 and x > 0)):
                    continue
                block = (math.atan2(y, x) / TAU + 1) * 14 + (z // 4 % 2) * 0.5
                mat = (
                    "mortar"
                    if z % 4 == 0 or block % 1 < 0.08
                    else ("bluestone" if ford else "sandstone")
                )
                if z in (18, 19, 40, 41, 42):
                    mat = "slate" if ford else "chalk"
                b.dot(x, y, z, mat, (int(block) * 5 + z // 4) % 3)
    return b


def tower_cap(ford):
    b = Brush()
    if ford:
        for z in range(18):
            r = max(2, 18 - round(z * 0.93))
            for x in range(-r, r + 1):
                for y in range(-r, r + 1):
                    if abs(x) + abs(y) <= r * 1.62 and (
                        max(abs(x), abs(y), round((abs(x) + abs(y)) / 1.62)) >= r - 3 or z == 0
                    ):
                        b.dot(x, y, z, "petrol" if z % 4 else "slate", ((x + y) // 5 + z // 4) % 3)
        b.box(-1, -1, 18, 1, 1, 24, "brass")
        b.ell(0, 0, 25, 2, 2, 1.5, "cream")
    else:
        for i in range(10):
            a = i * TAU / 10
            x, y = round(15 * math.cos(a)), round(15 * math.sin(a))
            b.box(x - 2, y - 2, 0, x + 2, y + 2, 5, "sandstone")
            b.box(x - 3, y - 2, 6, x + 2, y + 2, 6, "chalk")
        for z in range(13):
            round_course(b, max(1, 11 - z + 1), z, 1, "auburn" if z % 4 else "clay")
        b.box(-1, -1, 12, 1, 1, 19, "brass")
        for x in range(10):
            b.box(x, 0, 16 + x // 6, x, 0, 19, "burgundy")
    return b


def main_gate(ford):
    b = Brush()
    if ford:
        for x in range(-18, 20, 4):
            b.box(x, -1, 2, x + 1, 1, 30, "iron")
            b.dot(x, 0, 1, "steel")
        for z in [5, 15, 25, 30]:
            b.box(-19, -2, z, 19, 1, z + 1, "steel" if z == 25 else "iron")
        for x in [-16, -3, 13]:
            b.dot(x, -3, 15, "brass")
    else:
        for x in range(-19, 20):
            h = 27 + round(4 * (1 - abs(x) / 20))
            b.box(x, -2, 0, x, 2, h, "oak" if x % 4 else "beam", (x // 4) % 3)
        for x in [-18, 1]:
            for z in [5, 17, 25]:
                b.box(x, -4, z, x + 16, -3, z + 1, "iron")
                for j in [1, 7, 14]:
                    b.dot(x + j, -5, z, "brass")
        b.box(-2, -5, 12, 2, -3, 15, "brass")
    return b


def gate_arch(ford):
    b = Brush()
    stone = "bluestone" if ford else "sandstone"
    b.box(-21, -5, 5, 20, 4, 9, stone)
    b.box(-21, -6, 9, 20, 5, 10, "chalk")
    for x in range(-21, 21):
        drop = int(5 * (abs(x) / 21) ** 2)
        b.box(x, -5, 5 - drop, x, 4, 5, stone, ((x + 21) // 5) % 3)
    for x in [-20, -10, 0, 10]:
        b.box(x, -4, 10, x + 5, 4, 15, stone)
    b.box(-4, -6, 2, 4, -5, 10, "petrol" if ford else "burgundy")
    emblem(b, ford, -7, 5, 0.55)
    return b


def fieldworks():
    g = "Field defences"
    model("stakewall", "Pointed oak palisade", palisade(), [4, 0.65], 10, 42, "wood", g, parts=8)
    model("stakegate", "Iron-strapped wicket", palisade(True), [4, 0.5], 5.8, 37, "wood", g)
    b = Brush()
    for x in [-11, 0, 11]:
        b.line((x, -6, 0), (x, 6, 14), 1.8, "oak")
        b.line((x, 6, 0), (x, -6, 14), 1.7, "honey")
        b.dot(x, -7, 15, "cut")
    b.box(-15, -1, 6, 15, 1, 8, "beam")
    model("roadblock", "Crossed timber barrier", b, [3.2, 1.5], 6.2, 35, "wood", g, parts=7)
    b = Brush()
    posts(b, 9, 9, 26)
    for x in [-9, 9]:
        b.line((x, -9, 2), (x, 9, 25), 1.1, "honey")
        b.line((x, 9, 2), (x, -9, 25), 1.1, "honey")
    for x in range(-11, 12, 4):
        b.box(x, -11, 25, x + 3, 11, 27, "plank", x % 3)
    for x in [-10, 10]:
        b.box(x, -10, 27, x, 10, 30, "oak")
    model("lookout", "Timber lookout frame", b, [2.2, 2.2], 12, 60, "wood", g, parts=9)
    b = Brush()
    posts(b, 10, 9, 12)
    for y in range(-12, 13):
        z = 13 + round((12 - abs(y)) * 0.6)
        b.box(-13, y, z, 13, y, z + 2, "thatch", (y // 3) % 3)
    model(
        "lookout_roof",
        "Lookout weather hood",
        b,
        [2.6, 2.4],
        1.8,
        9,
        "straw",
        g,
        parts=5,
        solid=False,
        roof=True,
    )
    b = Brush()
    b.box(-12, -4, 0, 12, 4, 3, "beam")
    b.box(-11, -1, 3, 11, 1, 21, "oak")
    for x in range(-12, 13, 4):
        b.box(x, -2, 4, x + 2, 1, 22, "plank", (x // 4) % 3)
    b.box(-13, -3, 5, 13, 2, 7, "iron")
    b.box(-13, -3, 18, 13, 2, 20, "iron")
    emblem(b, True, -3, 10, 0.75)
    model("pavise", "Heron pavise", b, [2.7, 0.9], 7.8, 31, "wood", g)
    b = Brush()
    for s in [-1, 1]:
        b.box(s * 7 - 1, -1, 0, s * 7 + 1, 1, 25, "beam")
    b.box(-9, -2, 24, 9, 2, 26, "oak")
    for z, r in [(13, 5), (14, 4), (15, 3), (16, 3), (17, 2), (18, 1)]:
        round_course(b, r, z, 1, "brass")
    b.box(0, 0, 19, 0, 0, 24, "iron")
    b.dot(0, 0, 12, "iron")
    model("watch_bell", "Watch bell", b, [1.9, 0.7], 2.8, 20, "wood", g)
    for ford, prefix in [(False, "tithe"), (True, "ford")]:
        group = "Tithe keep" if not ford else "Heron keep"
        for slit in [False, True]:
            k = prefix + ("_slit" if slit else "_curtain")
            model(
                k,
                ("Riverstone" if ford else "Limestone")
                + (" arrow loop" if slit else " curtain bay"),
                masonry(ford, slit),
                [4, 0.84],
                21 if slit else 27,
                85,
                "stone",
                group,
                parts=9,
            )
        model(
            prefix + "_tower",
            ("Octagonal river tower" if ford else "Round tithe tower"),
            tower(ford),
            [3.3, 3.3],
            34,
            120,
            "stone",
            group,
            parts=9,
        )
        model(
            prefix + "_turret",
            ("Heron copper spire" if ford else "Baron’s crenellated cap"),
            tower_cap(ford),
            [3.4, 3.4],
            3,
            20,
            "tile",
            group,
            parts=6,
            solid=False,
            roof=True,
        )
        model(
            prefix + "_gate",
            ("Sluice portcullis" if ford else "Copperbound great doors"),
            main_gate(ford),
            [4, 0.55],
            16 if ford else 13,
            85,
            "metal" if ford else "wood",
            group,
            parts=8,
        )
        model(
            prefix + "_arch",
            ("Heron gate parapet" if ford else "Sheaf gate parapet"),
            gate_arch(ford),
            [4.2, 1.1],
            4,
            18,
            "stone",
            group,
            parts=7,
            solid=False,
            roof=True,
        )
        b = Brush()
        b.box(-2, -2, 0, 2, 2, 34, "oak")
        b.box(-9, -1, 31, 9, 1, 32, "brass")
        b.ell(0, 0, 35, 2, 2, 2, "gold")
        for x in range(-8, 9):
            z0 = 14 + abs(x) // 3
            b.box(x, -2, z0, x, -2, 30, "petrol" if ford else "burgundy")
            b.dot(x, -3, z0, "brass")
        emblem(b, ford, -3, 21)
        model(
            prefix + "_standard",
            ("Heron standard" if ford else "Golden sheaf standard"),
            b,
            [0.55, 0.55],
            1.9,
            14,
            "wood",
            group,
            parts=4,
        )
    b = Brush()
    for z in range(21):
        round_course(b, 4 if z < 3 or z > 17 else 2, z, 1, "iron" if z > 2 else "stone")
    for z in range(4):
        round_course(b, 4 + z, 20 + z, 1, "copper")
    for x, y, h in [(-3, 0, 7), (2, 2, 5), (1, -2, 9)]:
        for z in range(h):
            b.ell(
                x + z * 0.18,
                y,
                24 + z,
                max(1, 2.6 - z * 0.25),
                max(1, 2.4 - z * 0.22),
                1.2,
                "saffron" if z < 3 else "ember",
            )
    model("brazier", "Brazen fire cup", b, [1.1, 1.1], 3.4, 20, "metal", "Great hall", parts=5)
    b = Brush()
    for x in [-11, 11]:
        b.box(x, -6, 0, x + 2, 5, 7, "beam")
        b.line((x, -5, 2), (x, 4, 9), 1.2, "honey")
    b.box(-15, -7, 8, 15, 6, 10, "oak")
    b.box(-5, -7, 11, 4, 6, 11, "ruby")
    for x, y in [(-10, 1), (8, -3), (11, 3)]:
        b.ell(x, y, 11, 2.7, 2.2, 1.0, "cream")
        b.dot(x, y, 12, "grain")
    model(
        "feast_table",
        "High table and trenchers",
        b,
        [3.1, 1.4],
        3.7,
        25,
        "wood",
        "Great hall",
        drop={"grain": 2},
    )
    b = Brush()
    for x in [-5, 5]:
        b.box(x, -1, 0, x, 1, 16, "brass")
    b.box(-5, -1, 5, 5, 1, 6, "brass")
    b.box(-1, -1, 0, 1, 1, 23, "brass")
    for x, z in [(-5, 16), (0, 23), (5, 16)]:
        b.box(x, -1, z, x + 1, 0, z + 4, "cream")
        b.dot(x, 0, z + 5, "ember")
    model(
        "candle_tree", "Hall candelabrum", b, [1.25, 0.55], 1.4, 15, "metal", "Great hall", parts=4
    )


def regal_assets():
    for ford, prefix in [(False, "tithe"), (True, "ford")]:
        hue = "petrol" if ford else "burgundy"
        trim = "silver" if ford else "gold"
        group = "Heron keep" if ford else "Tithe keep"
        b = Brush()
        for x in [-7, 6]:
            for y in [-5, 5]:
                b.box(x - 1, y - 1, 0, x + 1, y + 1, 12, "darkwood")
                b.box(x - 1, y - 2, 0, x + 2, y + 2, 1, trim)
        b.box(-8, -6, 9, 8, 6, 11, "honey")
        b.box(-7, -6, 12, 7, 5, 14, hue)
        for x in [-8, 8]:
            b.box(x - 1, -5, 13, x + 1, -3, 18, "brass")
            b.box(x - 1, -7, 18, x + 1, 6, 20, trim)
            b.box(x - 1, 4, 10, x + 1, 7, 33, trim)
        for x in range(-7, 8):
            h = 29 + round(5 * (1 - abs(x) / 7))
            b.box(x, 5, 14, x, 7, h, "oak")
            b.box(x, 4, 16, x, 4, h - 2, hue)
            b.dot(x, 4, h, trim)
        emblem(b, ford, 3, 23, 0.9)
        if ford:
            for s in [-1, 1]:
                b.line((s * 8, 6, 28), (s * 11, 6, 37), 1.35, "silver")
                b.line((s * 11, 6, 37), (s * 6, 7, 34), 1.2, "chalk")
            b.ell(0, 6, 35, 3.5, 2, 1.5, "cream")
            b.line((1, 6, 35), (3, 6, 39), 1.1, "cream")
            b.box(3, 5, 39, 6, 6, 39, "brass")
        else:
            for x, z in [(-8, 34), (8, 34), (0, 35)]:
                b.ell(x, 5, z, 2.4, 2.3, 2.7, "gold")
                b.dot(x, 6, z + 3, "green")
        model(
            prefix + "_throne",
            "Throne of the Reed Heron" if ford else "Golden Sheaf throne",
            b,
            [2, 1.6],
            18 if ford else 16,
            400,
            "wood",
            group,
            parts=9,
        )
        b = Brush()
        for x in range(-14, 15):
            for y in range(-19, 20):
                edge = abs(x) > 11 or abs(y) > 16
                mat = trim if edge and (x + y) % 4 < 2 else "cream" if edge else hue
                b.dot(x, y, 0, mat)
        for y in [-13, 0, 13]:
            for x in range(-5, 6):
                b.dot(x, y + abs(x) // 2, 1, trim)
        model(
            prefix + "_runner",
            "Heron runner" if ford else "Sheaf runner",
            b,
            [2.9, 3.9],
            0,
            0,
            "cloth",
            group,
            solid=False,
            parts=0,
        )
        catalog[prefix + "_runner"]["ground_decor"] = True
    b = Brush()
    for x in [-5, 5]:
        b.box(x - 1, -3, 0, x + 1, 3, 4, "oak")
    b.box(-7, -4, 5, 7, 4, 6, "honey")
    b.box(-6, -3, 7, 6, 3, 9, "burgundy")
    b.ell(0, 0, 11, 4.6, 3.7, 3.6, "gold")
    model(
        "royal_plate",
        "Tribute plate",
        b,
        [1.5, 1],
        1.9,
        46,
        "wood",
        "Great hall",
        drop={"coin": 4},
        parts=5,
    )


def boon_models():
    # Objects are physical scale models on low plinths. Their contrasting shapes
    # also recur in the HUD so that hue alone never has to identify a pickup.
    for key, name, hue in [
        ("haste", "Winged Boot", "aqua"),
        ("might", "Bull’s Horn", "saffron"),
        ("ward", "Queen’s Aegis", "orchid"),
    ]:
        b = Brush()
        round_course(b, 7, 0, 2, "bluestone")
        round_course(b, 6, 2, 1, hue)
        if key == "haste":
            b.box(-3, -2, 5, 2, 2, 10, "honey")
            b.box(0, -2, 9, 3, 2, 14, "cream")
            b.ell(-3, 0, 6, 4.6, 3, 2.0, "honey")
            for i in range(3):
                b.line((1, -2, 10 + i), (5 + i, -2, 11 + i * 2), 1.15, "aqua")
        elif key == "might":
            for s in [-1, 1]:
                b.line((0, 0, 7), (s * 5, 0, 10), 2.2, "brass")
                b.line((s * 5, 0, 10), (s * 6, 0, 16), 1.55, "saffron")
            b.ell(0, 0, 9, 3.5, 3, 3.5, "copper")
        else:
            for z in range(5, 17):
                w = min(5, 1 + (z - 5) // 2)
                b.box(-w, -1, z, w, 1, z, "silver")
                if w > 1:
                    b.box(-w + 1, -2, z, w - 1, -2, z, hue)
            b.box(-1, -3, 8, 0, -2, 15, "white")
        model("boon_" + key, name, b, [1.6, 1.6], 0, 0, "metal", "Boons", solid=False, parts=0)
        catalog["boon_" + key]["boon"] = key


def costumes():
    # Reuse the articulated body and keep the different jobs readable at race scale.
    for key, title, base, role in [
        ("bailiff", "Tithe bailiff", "guard", "guard"),
        ("reeve", "Sheaf longbowman", "archer", "archer"),
        ("reed_archer", "Marsh bowman", "archer", "archer"),
        ("ferryman", "Ferryman", "farmer", "farmer"),
        ("river_ward", "River ward", "soldier", "soldier"),
        ("jim_foot", "Jim on foot", "jim", None),
        ("bearer_foot", "Oak bearer", "porter", None),
    ]:
        poses = []
        for phase in [0, 1, 3]:
            b = person(base, phase)
            dyes = {
                "bailiff": {"teal": "burgundy"},
                "reeve": {"burgundy": "rye", "moss": "ruby"},
                "reed_archer": {"burgundy": "petrol", "moss": "sage"},
                "ferryman": {"sage": "blue", "rye": "slate"},
                "river_ward": {"indigo": "petrol", "burgundy": "aqua"},
            }.get(key, {})
            shades = {BASE[x] + i: BASE[y] + i for x, y in dyes.items() for i in range(3)}
            b.vox = {p: shades.get(ink, ink) for p, ink in b.vox.items()}
            if key == "bailiff":
                b.box(-3, -3, 9, 2, -3, 15, "ruby")
                b.box(-1, -4, 10, 0, -3, 14, "gold")
                b.ell(-4, 0, 10, 1.7, 3, 3.8, "honey")
            if key == "ferryman":
                b.line((4, -1, 0), (4, 2, 22), 0.96, "oak")
                b.box(3, -1, 1, 5, 0, 5, "cut")
            if key == "reed_archer":
                b.line((-2, 0, 20), (-4, -1, 23), 0.9, "cream")
            if key == "reeve":
                b.box(-2, -3, 13, 2, -2, 15, "gold")
            if key == "river_ward":
                b.box(-6, 0, 8, -6, 1, 13, "cream")
            poses.append(b)
        model(
            key,
            title,
            poses[0],
            [0.75, 0.65],
            2.2 if role else 0,
            35 if role in ("archer", "soldier", "guard") else 8 if role else 0,
            "cloth",
            "Valley folk" if role else "Player",
            behavior=role,
            angles=8,
            parts=0,
            solid=bool(role),
            animated=poses[1:],
        )
    model(
        "ram_hull",
        "Bare oak carriage",
        ram(with_crew=False),
        [2.8, 5.9],
        12,
        0,
        "wood",
        "Player",
        parts=10,
        solid=False,
    )
    b = Brush()
    for x in [-7, 7]:
        b.box(x, -20, 2, x + 2, -2, 4, "beam")
        b.line((x, -2, 3), (x + 1, 6, 1), 1.5, "cut")
    b.box(-7, -14, 4, 7, -8, 5, "plank")
    b.box(-11, -15, 2, 11, -14, 4, "iron")
    b.add(crate(), 0, 3, 0)
    model(
        "ram_wreck",
        "Broken carriage bed",
        b,
        [2.6, 3.5],
        0,
        0,
        "wood",
        "Player",
        parts=0,
        solid=False,
    )


def landmarks():
    g = "Harvest & tithe"
    b = Brush()
    for z in range(37):
        radius = 14 - round(z * 0.11)
        for x in range(-radius, radius + 1):
            for y in range(-radius, radius + 1):
                r = math.hypot(x, y)
                if radius - 2 < r <= radius or (z in (0, 36) and r <= radius):
                    mat = "beam" if z in [4, 16, 33] or (x % 11 == 0 and z > 3) else "plaster"
                    if abs(x) < 3 and y < 0 and z < 10:
                        mat = "oak"
                    b.dot(x, y, z, mat, (int(r) + z // 7) % 3 if mat == "oak" else 1)
    for z in range(12):
        round_course(b, max(1, 13 - z), 37 + z, 1, "clay" if z % 4 else "auburn")
    b.box(-2, -16, 25, 2, -9, 29, "iron")
    model(
        "windmill_body",
        "Barley post mill",
        b,
        [2.9, 2.9],
        16,
        75,
        "wood",
        g,
        drop={"grain": 3},
        parts=9,
    )

    def sails(phase):
        b = Brush()
        for j in range(4):
            a = (j + phase / 4) * TAU / 4 + 0.15

            def point(rad, wide):
                return (
                    math.cos(a) * rad - math.sin(a) * wide,
                    0,
                    math.sin(a) * rad + math.cos(a) * wide,
                )

            b.line(point(0, 0), point(21, 0), 1.05, "beam")
            for along in range(7, 21):
                for across in range(1, 6):
                    x, _, z = point(along, across)
                    b.dot(x, -1, z, "oak" if along % 4 == 0 or across == 5 else "linen")
        b.ell(0, -1, 0, 2.5, 2, 2.5, "copper")
        return b

    model(
        "windmill_sails",
        "Linen mill sails",
        sails(0),
        [4, 0.4],
        2,
        12,
        "wood",
        g,
        parts=5,
        animated=[sails(i) for i in (1, 2, 3)],
        solid=False,
    )
    catalog["windmill_sails"]["cycle_hz"] = 4
    fish = "River & mill"
    b = Brush()
    posts(b, 12, 8, 13)
    for y in range(-11, 12):
        z = 15 + round((11 - abs(y)) * 0.52)
        for x in range(-15, 16):
            b.box(x, y, z, x, y, z + 1, "rye" if x % 4 else "thatch", (x // 3) % 3)
    b.line((-15, 0, 22), (15, 0, 22), 1.3, "oak")
    model("boat_shelter", "Reed boat shelter", b, [2.8, 1.9], 3.3, 21, "straw", fish, parts=7)

    def bird(pig, phase):
        b = Brush()
        stride = [0, 1, -1][phase]
        if pig:
            b.ell(0, 0, 6, 4.5, 6.4, 3.8, "pink")
            b.ell(0, 6, 6, 3.6, 3.3, 3, "pink")
            b.ell(0, 9, 5, 2.3, 1.5, 1.4, "hide")
            for s in [-1, 1]:
                b.line((s * 2, 5, 8), (s * 3, 4, 11), 1.28, "hide")
                b.dot(s * 2, 8, 7, "coal")
                for t in [-1, 1]:
                    b.line((s * 3, t * 4, 4), (s * 3, t * 4 + s * t * stride, 1), 1.1, "hide")
            b.line((0, -5, 7), (2, -8, 9), 0.75, "pink")
        else:
            for s in [-1, 1]:
                b.line((s, 0, 4), (s, s * stride, 1), 0.9, "marigold")
                b.dot(s, 1 + s * stride, 0, "marigold")
            b.ell(0, -1, 5, 2.7, 4.1, 2.3, "wool")
            b.ell(0, 2, 7.7, 1.3, 1.3, 3.2, "white")
            b.ell(0, 2.5, 10, 1.6, 1.7, 1.4, "white")
            b.box(-1, 4, 9, 1, 5, 10, "marigold")
            b.dot(-1, 3, 11, "char")
            b.dot(1, 3, 11, "char")
        return b

    for pig, key, title in [
        (True, "pig", "Spotted orchard pig"),
        (False, "goose", "White mill goose"),
    ]:
        model(
            key,
            title,
            bird(pig, 0),
            [0.9, 1.5] if pig else [0.52, 0.8],
            1,
            0,
            "cloth",
            "Livestock",
            behavior="sheep",
            angles=8,
            parts=0,
            animated=[bird(pig, 1), bird(pig, 2)],
        )


def mill_building():
    group = "River & mill"
    b = Brush()
    for z in range(34):
        for x in range(-20, 20):
            if 13 <= z <= 24 and abs(x) < 5:
                continue
            if z < 8:
                mat = "mortar" if z % 4 == 0 or (x + 20 + 4 * (z // 4)) % 8 == 0 else "bluestone"
            else:
                crossbar = abs(abs(x) - abs(z - 19) * 0.94) < 1.4
                mat = (
                    "darkwood"
                    if x % 19 < 2 or z in (8, 9, 25, 26, 32, 33) or crossbar
                    else "plaster"
                )
            b.box(x, -2, z, x, 2, z, mat, (x // 8 + z // 4) % 3 if mat == "bluestone" else 1)
    b.box(-5, -4, 13, 5, -2, 15, "oak")
    b.box(-4, -4, 23, 4, -2, 25, "oak")
    b.box(-2, -12, 17, 2, 6, 21, "iron")
    model("mill_axle_wall", "Mill axle wall", b, [4, 0.65], 13, 59, "wood", group, parts=8)
    b = Brush()
    for y in range(-43, 44):
        height = 2 + round((43 - abs(y)) * 0.49)
        for x in range(-22, 23):
            mat = "copper" if abs(y) < 2 else "slate" if abs(y) % 6 == 0 else "bluestone"
            shade = (x // 5 + (abs(y) // 6) % 2) % 3
            b.box(x, y, height, x, y, height + 2, mat, shade)
        b.box(-22, y, height - 1, -21, y, height, "beam")
        b.box(21, y, height - 1, 22, y, height, "beam")
    model(
        "mill_roof",
        "River slate roof bay",
        b,
        [4.4, 8.6],
        2.8,
        25,
        "tile",
        group,
        solid=False,
        roof=True,
        parts=9,
    )
    b = Brush()
    for x in [-12, 10]:
        for y in [-4, 3]:
            b.box(x, y, 0, x + 2, y + 1, 18, "beam")
    for x in range(-15, 16):
        z = 19 - (x + 15) // 8
        b.box(x, -5, z, x, 5, z + 1, "plank")
        b.box(x, -5, z + 1, x, -4, z + 5, "oak")
        b.box(x, 4, z + 1, x, 5, z + 5, "oak")
        b.box(x, -3, z + 2, x, 3, z + 2, "aqua" if x % 7 == 0 else "petrol")
    model("mill_chute", "Timber headrace", b, [3.1, 1.1], 4.3, 26, "wood", group, parts=6)


def honours():
    for key, title in [("golden_apple", "Golden Apple"), ("silver_horseshoe", "Silver Horseshoe")]:
        b = Brush()
        b.box(-8, -5, 0, 8, 5, 2, "darkwood")
        b.box(-7, -4, 3, 7, 4, 4, "brass")
        if key == "golden_apple":
            b.ell(-2, 0, 10, 5.3, 5.5, 6, "gold")
            b.ell(2, 0, 10, 5.3, 5.5, 6, "saffron")
            b.line((0, 0, 14), (1, 0, 18), 1.1, "honey")
            b.line((1, 0, 16), (5, 0, 19), 1.5, "green")
        else:
            for deg in range(145, 396):
                a = math.radians(deg)
                b.ell(6 * math.cos(a), 0, 13 + 7 * math.sin(a), 1.9, 1.5, 1.8, "silver")
            for x, z in [(-6, 12), (6, 12), (-4, 8), (4, 8)]:
                b.dot(x, -1, z, "iron")
        model(key, title, b, [1.6, 1], 0, 0, "metal", "Honours", parts=0, solid=False)


def register():
    harvest_assets()
    river_assets()
    fieldworks()
    regal_assets()
    boon_models()
    costumes()
    landmarks()
    mill_building()
    honours()


if __name__ == "__main__":
    register()
    mounts = {
        "tithe_turret": ("tithe_tower", 4.4, 0),
        "ford_turret": ("ford_tower", 4.4, 0),
        "tithe_arch": ("tithe_gate", 2.95, 0),
        "ford_arch": ("ford_gate", 2.95, 0),
        "lookout_roof": ("lookout", 2.75, 0),
        "windmill_sails": ("windmill_body", 2.8, 1.5),
        "wheel_mill": ("mill_axle_wall", 0, 0.95),
    }
    for key, (base, height, offset) in mounts.items():
        catalog[key]["mount"] = {"base": base, "height": height, "offset": offset}
    catalog["mill_roof"]["placement_z"] = 3.25
    combined = read_json(ASSETS / "catalog.json")
    combined.update(catalog)
    write_json(ASSETS / "catalog.json", combined)
    print(" ".join(catalog))
