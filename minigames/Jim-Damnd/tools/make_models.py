"""Author the Outskirts kit. Each brush works in 10 cm voxels; +Y is forward."""

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.common import ASSETS, write_json, read_json
from voxel import Brush, save_vox

catalog = {}
(ASSETS / "vox" / "poses").mkdir(parents=True, exist_ok=True)


def model(
    key,
    name,
    brush,
    foot,
    strength,
    score,
    material,
    group,
    *,
    drop=None,
    behavior=None,
    angles=4,
    parts=6,
    roof=False,
    animated=None,
    solid=True,
):
    origin = save_vox(ASSETS / "vox" / f"{key}.vox", brush)
    poses = [{"path": f"vox/{key}.vox", "origin": origin}]
    for i, frame in enumerate(animated or [], 1):
        path = f"vox/poses/{key}_{i}.vox"
        poses.append({"path": path, "origin": save_vox(ASSETS / path, frame)})
    catalog[key] = dict(
        name=name,
        footprint=foot,
        strength_kj=strength,
        points=score,
        material=material,
        group=group,
        angles=angles,
        fractures=parts,
        solid=solid,
        poses=poses,
    )
    if drop:
        catalog[key]["drops"] = drop
    if behavior:
        catalog[key]["behavior"] = behavior
    if roof:
        catalog[key]["roof"] = True


def board(b, x, y, z, w, h, mat="oak", tone=1):
    b.box(x, y, z, x + w - 1, y + 1, z + h - 1, mat, tone)
    if w > 5:
        b.box(x + 1, y - 1, z + 1, x + w // 2, y - 1, z + 1, mat, 0)


def fence(style):
    b = Brush()
    if style == "stone":
        for row in range(4):
            for i in range(-3, 4):
                x0 = max(-20, i * 9 + (row % 2) * 4)
                x1 = min(19, i * 9 + (row % 2) * 4 + 7)
                if x1 < x0:
                    continue
                b.box(
                    x0,
                    -3 - (i % 2),
                    row * 3,
                    x1,
                    2,
                    row * 3 + 2,
                    ["flint", "stone", "chalk"][(i + row * 2) % 3],
                    (i + row) % 3,
                )
        return b
    for x in [-18, 17]:
        b.box(x - 1, -2, 0, x + 2, 1, 13, "beam")
        b.box(x, -1, 14, x + 1, 0, 15, "cut")
    if style == "wattle":
        for x in range(-16, 16, 5):
            b.box(x, 0, 1, x + 1, 1, 11, "oak")
        for z in range(2, 11, 2):
            for x in range(-18, 20):
                y = -1 if ((x // 5 + z // 2) % 2) else 1
                b.box(x, y, z, x, y, z + 1, "honey", (x // 8 + z) % 3)
    else:
        for z in (4, 10):
            board(b, -20, -3, z, 40, 2, "honey" if style == "gate" else "oak")
            for x in [-18, 18]:
                b.dot(x, -4, z, "iron")
        if style == "gate":
            b.line((-16, -2, 3), (16, -2, 11), 1.1, "beam")
            for x in [-10, 0, 10]:
                b.box(x, -1, 4, x + 1, 0, 11, "oak")
    return b


def wall(kind, feature):
    b = Brush()
    for row in range(2):
        for x in range(-24 + (row % 2) * 4, 20, 8):
            b.box(
                max(x, -20),
                -2,
                row * 2,
                min(x + 6, 19),
                2,
                row * 2 + 1,
                "stone",
                (x // 8 + row) % 3,
            )
    if feature == "doors":
        for x in range(-18, 18, 3):
            b.box(x, -1, 3, x + 2, 1, 28, "oak" if x < 0 else "plank", (x // 3) % 3)
        for side in [-1, 1]:
            for z in [8, 24]:
                b.box(-17 if side < 0 else 2, -3, z, -2 if side < 0 else 17, -2, z + 1, "iron")
            b.line((side * 16, -2, 7), (side * 3, -2, 24), 1.1, "honey")
            b.box(side * 3, -4, 14, side * 3, -3, 16, "steel")
    else:
        for x in range(-19, 19):
            window = feature == "window" and -7 <= x <= 7
            mat = {"barn": "cedar", "house": "plaster", "granary": "oak"}[kind]
            for z0, z1 in ([(4, 12), (25, 29)] if window else [(4, 29)]):
                b.box(x, -1, z0, x, 1, z1, mat, (x // 4 + 7) % 3 if kind != "house" else 1)
                if kind != "house" and x % 4 == 0:
                    b.box(x, -2, z0, x, -2, z1, mat, 0)
        if feature == "window":
            b.box(-8, -3, 12, 8, 1, 13, "cut")
            b.box(-8, -2, 24, 8, 1, 25, "beam")
            b.box(-1, 0, 13, 0, 1, 24, "oak")
            for x in [-14, 9]:
                b.box(x, -3, 14, x + 4, -2, 23, "green")
                b.box(x, -4, 19, x + 4, -3, 20, "sage")
        if kind == "house":
            for sign in [-1, 1]:
                b.line(
                    (sign * 17, -2, 5),
                    (sign * 9, -2, 13 if feature == "window" else 24),
                    1.25,
                    "beam",
                )
        if kind == "granary":
            for z in (8, 22):
                board(b, -19, -2, z, 38, 2, "darkwood")
    for x in [-20, 17]:
        b.box(x, -3, 0, x + 2, 2, 32, "beam")
        b.dot(x + 1, -4, 26, "iron")
    b.box(-20, -3, 30, 19, 3, 32, "darkwood")
    return b


def roof(kind):
    # Each piece covers one four-metre bay, spanning both eaves.
    b = Brush()
    for y in range(-42, 43):
        z = round((42 - abs(y)) * 0.47)
        b.box(-20, y, z, 19, y, z + 1, "beam")
    for side in [-1, 1]:
        for course in range(8):
            d = course * 5.5
            for k in range(-4, 5):
                x0 = max(-21, k * 7 + (course % 2) * 3)
                x1 = min(20, k * 7 + 6 + (course % 2) * 3)
                if x1 < x0:
                    continue
                tone = (course * 3 + k * 7 + abs(k * course)) % 3
                mat = {
                    "barn": ["rye", "thatch", "thatch"],
                    "house": ["clay", "tile", "clay"],
                    "granary": ["slate", "flint", "slate"],
                }[kind][(abs(k + course * 2)) % 3]
                for dd in range(round(d), min(44, round(d) + 6)):
                    y = side * dd
                    z = round((42 - dd) * 0.47) + 2
                    b.box(x0, y, z, x1, y, z + 1 + (tone == 2), mat, tone)
                    if kind == "barn" and dd % 5 != 0:
                        for x in range(x0 + 1, x1, 3):
                            b.dot(x, y, z + 2, "straw" if tone == 2 else "thatch", tone)
    for y in [-42, 41]:
        b.box(-21, y, 0, 20, y + 1, 2, "honey" if kind == "barn" else "beam")
    b.box(
        -21,
        -2,
        21,
        20,
        2,
        23,
        "rye" if kind == "barn" else "copper" if kind == "house" else "slate",
    )
    if kind == "barn":
        for x in [-13, 12]:
            for y in range(-42, 43):
                z = round((42 - abs(y)) * 0.47) + 5
                b.dot(x, y, z, "oak")
    return b


def gable(kind):
    b = Brush()
    for y in range(-39, 40):
        top = round((40 - abs(y)) * 0.47)
        b.box(
            -1,
            y,
            0,
            1,
            y,
            top,
            "cedar" if kind == "barn" else "plaster" if kind == "house" else "oak",
            (y // 4) % 3,
        )
    for x in [-2, 2]:
        b.line((x, -39, 0), (x, 0, 18), 1.3, "beam")
        b.line((x, 0, 18), (x, 39, 0), 1.3, "beam")
        b.box(x, -1, 0, x, 1, 18, "beam")
    return b


def barrel():
    b = Brush()
    for z in range(12):
        rad = 4 if z < 2 or z > 9 else 5
        for x in range(-rad, rad + 1):
            for y in range(-rad, rad + 1):
                if x * x + y * y <= rad * rad + 1:
                    mat = "iron" if z in (2, 9) else "oak"
                    b.dot(x, y, z, mat, ((x + 2 * y) // 3) % 3)
    b.box(-3, -1, 12, 3, 0, 12, "cut")
    return b


def apple():
    b = Brush()
    b.ell(0, 0, 2, 2.6, 2.3, 2.5, "apple")
    b.dot(0, 0, 5, "beam")
    b.dot(1, 0, 5, "leaf")
    b.dot(-1, -1, 3, "tile", 2)
    return b


def crate(contents=""):
    b = Brush()
    for x in [-5, 5]:
        for y in [-4, 4]:
            b.box(x, y, 0, x + 1, y + 1, 7, "beam")
    for z in [1, 4, 6]:
        for y in [-5, 4]:
            b.box(-5, y, z, 6, y, z + 1, "honey", (z // 3) % 3)
        for x in [-5, 6]:
            b.box(x, -4, z, x, 4, z + 1, "oak", (z // 2) % 3)
    b.box(-5, -4, 1, 5, 4, 2, "plank")
    if contents:
        for x, y, z in [(-3, -2, 5), (2, -2, 6), (0, 2, 5), (3, 2, 6)]:
            b.add(apple(), x, y, z)
    return b


def sack():
    b = Brush()
    b.ell(0, 0, 4, 4.8, 4, 5.5, "linen")
    b.box(-2, -2, 8, 2, 2, 9, "oak")
    b.box(-2, -1, 10, 2, 1, 11, "linen")
    b.line((-3, -2, 2), (-2, -3, 6), 0.8, "rye")
    return b


def hay():
    b = Brush()
    for x in range(-10, 11):
        b.box(x, -7, 0, x, 7, 9 + (x % 3 == 0), "straw", (x // 2) % 3)
    for x in [-6, 6]:
        b.box(x, -8, 0, x, 8, 10, "rye")
    return b


def hedge():
    b = Brush()
    rng = random.Random(18)
    for x in range(-17, 19, 6):
        b.box(x, 0, 0, x + 1, 1, 8, "bark")
        b.ell(x, 0, 8, 7, 5, 6, "leafdark")
    for _ in range(43):
        x = rng.randrange(-19, 20)
        y = rng.randrange(-4, 5)
        z = rng.randrange(6, 13)
        b.ell(x, y, z, 3.6, 3.2, 3.4, rng.choice(["leaf", "moss", "leafdark", "leaflight"]))
    return b


def tree():
    b = Brush()
    rng = random.Random(764)
    b.box(-2, -2, 0, 3, 2, 18, "bark")
    b.box(-4, -4, 0, 4, 3, 2, "bark")
    for pos in [(-12, 0, 22), (10, 4, 26), (2, -9, 24), (0, 9, 24)]:
        b.line((0, 0, 11), pos, 2.1, "bark")
    for x, y, z, r in [
        (-9, 0, 23, 10),
        (8, 3, 24, 11),
        (0, -6, 25, 11),
        (0, 6, 29, 9),
        (-4, 0, 32, 8),
    ]:
        b.ell(x, y, z, r, r * 0.82, r * 0.81, "leafdark")
        for _ in range(12):
            az = rng.random() * math.tau
            h = rng.uniform(-0.6, 0.88)
            dx = int(x + math.cos(az) * r * 0.77)
            dy = int(y + math.sin(az) * r * 0.65)
            b.ell(dx, dy, z + h * r, 5, 4.6, 4.5, rng.choice(["leaf", "moss", "leaf", "leaflight"]))
    for x, y, z in [
        (-11, -7, 21),
        (3, -13, 24),
        (9, -8, 27),
        (15, 2, 21),
        (-15, 1, 27),
        (-4, -7, 34),
        (4, 10, 29),
        (13, 6, 30),
    ]:
        b.ell(x, y, z, 2, 1.8, 2.2, "apple")
        b.dot(x - 1, y - 1, z + 1, "tile", 2)
    return b


def crop(cabbage=False):
    b = Brush()
    rng = random.Random(13)
    if cabbage:
        for x in [-6, 5]:
            for y in [-6, 5]:
                b.ell(x, y, 2, 4, 4, 3.2, "leaf")
                for dx, dy in [(-2, -1), (2, -1), (0, 2)]:
                    b.ell(x + dx, y + dy, 3, 2.7, 2.4, 2.8, "sage")
                b.ell(x, y, 4.5, 2, 2, 2, "leaflight")
    else:
        for i in range(30):
            x = rng.randrange(-10, 11)
            y = rng.randrange(-10, 11)
            h = rng.randrange(4, 9)
            b.line((x, y, 0), (x + 1, y, h), 0.7, "grass")
            b.line((x + 1, y, h), (x + 2, y, h + 3), 1.1, rng.choice(["straw", "grain", "rye"]))
    return b


def props():
    for key, name, hp in [
        ("fence", "Split-rail fence", 1.8),
        ("wattle", "Woven hurdle", 1.1),
        ("gate", "Field gate", 2.3),
        ("stone", "Drystone wall", 24),
    ]:
        model(
            key,
            name,
            fence(key),
            [4, 0.65 if key == "stone" else 0.34],
            hp,
            90 if key == "stone" else 18,
            "stone" if key == "stone" else "wood",
            "Boundaries",
            parts=8,
        )
    model(
        "hedge", "Fruit hedge", hedge(), [4, 1.0], 2.6, 20, "leaf", "Boundaries", drop={"apple": 1}
    )
    for kind, title, front in [
        ("barn", "Threshing barn", "Timber"),
        ("house", "Crofter’s house", "Plaster"),
        ("granary", "Granary", "Weatherboard"),
    ]:
        for feature, detail, hp in [
            ("wall", "wall", 10),
            ("window", "window bay", 7),
            ("doors", "double doors", 4),
        ]:
            model(
                kind + "_" + feature,
                front + " " + detail,
                wall(kind, feature),
                [4, 0.45],
                hp * (1.3 if kind == "house" else 1),
                55,
                "wood",
                "Building kit",
                parts=8,
            )
        model(
            kind + "_roof",
            title + " / roof bay",
            roof(kind),
            [4, 8.4],
            8,
            15,
            "straw" if kind == "barn" else "tile",
            "Roof kit",
            parts=8,
            roof=True,
            solid=False,
        )
        model(
            kind + "_gable",
            title + " / gable",
            gable(kind),
            [0.4, 8],
            4,
            10,
            "wood",
            "Roof kit",
            parts=5,
            roof=True,
            solid=False,
        )
    model(
        "apple_tree",
        "Apple tree",
        tree(),
        [0.9, 0.85],
        15,
        48,
        "leaf",
        "Orchard",
        drop={"apple": 4},
        parts=9,
    )
    model("wheat", "Ripe wheat", crop(), [2, 2], 0.28, 4, "straw", "Crops", parts=3)
    model("cabbage", "Cabbage patch", crop(True), [1.8, 1.8], 0.3, 4, "leaf", "Crops", parts=4)
    model("hay", "Bound hay bale", hay(), [2.1, 1.6], 1.6, 20, "straw", "Stores")
    model(
        "barrel",
        "Small beer cask",
        barrel(),
        [1.1, 1.1],
        1.5,
        22,
        "wood",
        "Stores",
        drop={"ale": 1},
    )
    model(
        "crate",
        "Orchard apple crate",
        crate("fruit"),
        [1.3, 1.1],
        0.9,
        16,
        "wood",
        "Stores",
        drop={"apple": 3},
    )
    s = Brush()
    for x, y, z in [(-4, 0, 0), (4, 1, 0), (0, 3, 5)]:
        s.add(sack(), x, y, z)
    model(
        "sacks", "Tied grain sacks", s, [1.8, 1.25], 1.2, 18, "straw", "Stores", drop={"grain": 2}
    )
    chest = Brush()
    chest.box(-6, -4, 1, 6, 4, 7, "darkwood")
    chest.ell(0, 0, 7, 7, 4.3, 3.5, "oak")
    for x in [-4, 4]:
        chest.box(x, -5, 1, x + 1, 4, 9, "brass")
    chest.box(-1, -5, 5, 1, -4, 7, "gold")
    model("chest", "Toll chest", chest, [1.45, 1], 2.2, 65, "wood", "Stores", drop={"coin": 5})
    bench = Brush()
    for x in [-8, 7]:
        for y in [-3, 2]:
            bench.box(x, y, 0, x + 1, y + 1, 6, "beam")
    bench.box(-10, -5, 7, 9, 5, 8, "oak")
    bench.add(sack(), 3, 0, 9)
    model(
        "bench", "Farm workbench", bench, [2, 1.15], 2.5, 22, "wood", "Interiors", drop={"grain": 1}
    )
    bed = Brush()
    for x in [-4, 4]:
        for y in [-8, 8]:
            bed.box(x, y, 0, x + 1, y + 1, 6, "beam")
    bed.box(-5, -9, 4, 5, 9, 6, "oak")
    bed.box(-4, -8, 7, 4, 7, 8, "straw")
    bed.box(-4, -8, 9, 4, 2, 9, "sage")
    bed.box(-4, 4, 9, 4, 7, 10, "linen")
    model("bed", "Straw pallet", bed, [1.1, 1.9], 1.8, 16, "wood", "Interiors")
    chimney = Brush()
    for z in range(27):
        for x in range(-3, 4):
            for y in range(-3, 4):
                chimney.dot(
                    x, y, z, "flint" if z % 4 == 0 else "stone", ((x + (z // 4 % 2) * 3) // 4) % 3
                )
    chimney.box(-4, -4, 25, 4, 4, 27, "chalk")
    chimney.box(-2, -2, 28, 2, 2, 28, "char")
    model(
        "chimney", "Fieldstone chimney", chimney, [0.8, 0.8], 18, 48, "stone", "Interiors", parts=6
    )
    b = Brush()
    b.box(-1, -1, 0, 1, 1, 38, "beam")
    b.box(0, -1, 35, 15, 0, 36, "honey")
    for x in range(1, 16):
        for z in range(24 + (x % 6 // 3) * 2, 35):
            b.dot(x, round(math.sin(x * 0.35)), z, "burgundy" if z not in (30, 31) else "brass")
    b.ell(0, 0, 39, 2, 2, 2, "gold")
    model("banner", "Pennon standard", b, [0.4, 0.4], 2, 12, "wood", "Boundaries", parts=4)


def person(job, phase=0):
    b = Brush()
    coat = {
        "farmer": "sage",
        "guard": "teal",
        "soldier": "indigo",
        "archer": "burgundy",
        "porter": "linen",
        "jim": "burgundy",
    }[job]
    swing = [0, 2, 0, -2][phase]
    for side in [-1, 1]:
        x = side * 2
        step = side * swing
        b.line((x, 0, 8), (x, step, 2 + int(step < 0)), 1.3, "umber")
        b.box(x - 1, step - 1, 1 + int(step < 0), x + 1, step + 1, 2 + int(step < 0), "darkwood")
        b.dot(x, step + 2, int(step < 0), "darkwood")
    wide = 3.8 if job == "jim" else 3.0
    b.ell(0, 0, 10, wide, 2.5, 4.3, coat)
    b.box(-3, -2, 7, 3, 2, 8, "burgundy" if job == "porter" else "darkwood")
    b.dot(0, 2, 8, "brass")
    b.box(-2, -1, 14, 2, 2, 17, "skin")
    b.box(-2, -2, 16, 2, 0, 18, "hair")
    b.dot(0, 3, 15, "skin")
    b.dot(-1, 2, 16, "char")
    b.dot(1, 2, 16, "char")
    for side in [-1, 1]:
        s = side
        hand = (s * 4, 2 - s * swing, 9)
        if job == "porter":
            hand = (s * 3, 3, 13)
        if job == "jim" and side == 1:
            hand = (5, 5, 18)
        if job == "archer":
            hand = (s * 3, 4, 13)
        b.line((s * 2, 0, 12), hand, 1.35, coat)
        b.ell(*hand, 1.35, 1.3, 1.3, "skin")
    if job in ("jim", "farmer"):
        color = "green" if job == "jim" else "rye"
        b.ell(0, 0, 18, 4.5, 3.4, 1, color)
        b.ell(0, 0, 19, 2.8, 2.6, 2, color)
        if job == "jim":
            b.box(-2, -2, 19, 2, 0, 19, "brass")
            b.line((-2, 0, 20), (-5, -3, 23), 1.1, "straw")
            b.line((-5, -3, 23), (-7, -6, 23), 1.1, "cream")
            b.box(-2, 2, 14, 2, 2, 14, "hair")
            b.dot(1, -2, 12, "gold")
    elif job in ("guard", "soldier"):
        b.ell(0, 0, 18, 3.1, 3.1, 2.8, "steel")
        b.box(-3, -2, 17, 3, 2, 17, "iron")
        if job == "soldier":
            b.box(-1, -2, 20, 1, 1, 21, "burgundy")
            b.ell(-4, 0, 10, 1.4, 3.6, 4.0, "indigo")
            b.ell(-5, 0, 10, 1, 1.2, 1.2, "brass")
        b.line((4, 2, 2), (4, 2, 22), 0.85, "oak")
        b.line((4, 2, 22), (4, 2, 25), 0.9, "steel")
    elif job == "archer":
        b.ell(0, -1, 18, 3.1, 2.7, 3, "moss")
        b.box(-2, -3, 14, 2, -1, 16, "moss")
        b.line((-3, 5, 8), (-3, 7, 13), 0.85, "honey")
        b.line((-3, 7, 13), (-3, 5, 19), 0.85, "honey")
        b.line((2, -2, 8), (-2, -3, 15), 1.3, "oak")
    elif job == "porter":
        b.box(-2, -2, 17, 2, 1, 18, "burgundy")
    return b


def animal(cow, phase=0):
    b = Brush()
    w = 4 if cow else 3
    length = 6 if cow else 4
    for x in [-w, w]:
        for y in [-length, length]:
            step = (1 if x * y > 0 else -1) * [0, 1, 0, -1][phase]
            b.line((x, y, 6), (x, y + step, 1), 1.2, "hide" if cow else "umber")
            b.dot(x, y + step, 0, "coal")
    b.ell(0, 0, 9 if cow else 7, w + 2, length + 2, 4.2, "wool")
    if cow:
        b.ell(-3, -3, 10, 3.5, 4.3, 3.2, "coal")
        b.ell(3, 2, 10, 3.2, 2.8, 3.6, "coal")
    else:
        for x, y in [(-2, -3), (2, 1), (-2, 2), (2, -3)]:
            b.ell(x, y, 9, 3, 3, 2.5, "white")
    b.ell(0, length + 2, 10, w, 3, 3.3, "hide" if cow else "char")
    b.box(-2, length + 4, 8, 2, length + 5, 9, "pink" if cow else "umber")
    for s in [-1, 1]:
        b.box(s * w - 1, length + 1, 11, s * w + 1, length + 2, 12, "hide" if cow else "umber")
        b.dot(s * (w - 1), length + 4, 11, "coal")
        if cow:
            b.line((s * 3, length, 12), (s * 5, length - 1, 15), 0.9, "cream")
    return b


def wheel(b, cx, cy, cz, phase):
    for y in range(-7, 8):
        for z in range(-7, 8):
            rr = math.hypot(y, z)
            if 5.4 <= rr < 7.5:
                b.box(cx - 1, cy + y, cz + z, cx + 1, cy + y, cz + z, "iron" if rr > 6.5 else "oak")
    for i in range(8):
        a = (i + phase * 0.25) * math.tau / 8
        b.line((cx, cy, cz), (cx, cy + 5.9 * math.sin(a), cz + 5.9 * math.cos(a)), 0.95, "honey")
    b.box(cx - 2, cy - 2, cz - 2, cx + 2, cy + 2, cz + 2, "steel")
    b.dot(cx + (-3 if cx < 0 else 3), cy, cz, "brass")


def ram(phase=0, with_crew=True):
    b = Brush()
    for x in [-7, 7]:
        b.box(x - 1, -22, 7, x + 1, 22, 10, "beam")
    for y in [-16, 14]:
        b.box(-13, y - 1, 6, 13, y + 1, 8, "darkwood")
        for x in [-11, 11]:
            wheel(b, x, y, 7, phase)
        b.box(-22, y - 1, 11, 22, y + 1, 12, "cut")
    for x in range(-5, 6):
        b.box(x, -22, 10, x, 20, 11, "plank", (x // 2) % 3)
    for y in range(-25, 29):
        r = 5.8 if -21 < y < 23 else 5.3
        for x in range(-6, 7):
            for z in range(-6, 7):
                if x * x + z * z <= r * r:
                    mat = "iron" if y in (-21, -20, -6, -5, 19, 20) else "oak"
                    b.dot(x, y, 15 + z, mat, (x + z // 3) % 3)
    for z in [14, 16]:
        b.box(-3, -26, z, 3, -25, z, "cut")
    b.ell(0, 27, 16, 5.9, 5, 5.4, "brass")
    b.ell(0, 31, 14, 3.6, 3.5, 3, "copper")
    for s in [-1, 1]:
        for i in range(27):
            t = i / 26 * math.pi * 1.7
            rad = 4.5 - i / 26 * 2.3
            b.ell(
                s * (5.1 + i / 26),
                26 + math.sin(t) * rad,
                16 + math.cos(t) * rad,
                1.6,
                1.6,
                1.6,
                "honey" if i % 6 < 3 else "brass",
            )
        b.dot(s * 4, 30, 17, "coal")
    if with_crew:
        for y in [-15, 14]:
            for s in [-1, 1]:
                p = person("porter", (phase + (s > 0) + (y > 0) * 2) % 4)
                b.add(p, s * 17, y - 1)
        b.add(person("jim"), 0, 10, 16)
    # Dyed cloth tied to the rear of the ram, with a chevron woven into it.
    b.box(-4, -25, 7, 4, -24, 13, "burgundy")
    for x in range(-4, 5):
        b.dot(x, -26, 9 + abs(x) // 2, "brass")
    return b


def yard_details():
    b = Brush()
    for x in [-8, 8]:
        wheel(b, x, 0, 7, 1)
    b.box(-10, -1, 6, 10, 1, 8, "darkwood")
    for x in range(-6, 7, 3):
        b.box(x, -10, 9, x + 2, 9, 10, "cut", x % 3)
    for side in [-1, 1]:
        for y in [-9, 1, 8]:
            b.box(side * 7, y, 9, side * 7, y + 1, 16, "beam")
        for z in [11, 14]:
            b.box(side * 7, -10, z, side * 7, 10, z + 1, "honey")
        b.box(side * 4, 6, 7, side * 4 + 1, 21, 8, "oak")
    for x in [-4, 0, 4]:
        for y in [-6, -1, 4]:
            b.add(apple(), x, y, 11 + (x + y) % 2)
    model(
        "apple_cart",
        "Two-wheel apple dray",
        b,
        [1.9, 3.2],
        3,
        37,
        "wood",
        "Stores",
        drop={"apple": 5},
        parts=8,
    )
    b = Brush()
    for x, y in [(-4, -3), (4, -3), (0, 1)]:
        for z in range(1, 9):
            rad = 3.2 if z < 7 else 2.7
            b.ell(x, y, z, rad, rad, 0.85, "straw" if z % 3 else "rye")
        b.dot(x, y - 3, 3, "char")
    model(
        "skeps",
        "Woven bee skeps",
        b,
        [1.5, 1.1],
        0.8,
        14,
        "straw",
        "Stores",
        drop={"grain": 1},
        parts=4,
    )
    b = Brush()
    for x in [-7, 7]:
        for y in [-3, 3]:
            b.box(x, y, 0, x + 1, y + 1, 4, "beam")
    b.box(-9, -4, 4, 9, 4, 5, "darkwood")
    for y in [-4, 4]:
        b.box(-9, y, 5, 9, y, 8, "honey")
    for x in [-9, 9]:
        b.box(x, -4, 5, x, 4, 8, "plank")
    b.box(-8, -3, 6, 8, 3, 6, "water")
    model("trough", "Oak water trough", b, [2, 1.0], 2, 16, "wood", "Interiors")
    b = Brush()
    b.box(-1, -1, 0, 1, 1, 22, "beam")
    for direction, z, mat in [(1, 18, "honey"), (-1, 13, "oak")]:
        for x in range(-4, 10):
            end = 2 if x < 7 else 9 - x
            b.box(direction * x, -2, z - end, direction * x, -1, z + end, mat)
        b.dot(0, -3, z, "iron")
    model("sign", "Carved road fingers", b, [0.35, 0.35], 1.4, 10, "wood", "Boundaries", parts=4)
    for k, petal in [("foxglove", "flower"), ("daisies", "white")]:
        b = Brush()
        for x, y, h in [(-4, 0, 5), (-2, 3, 8), (2, -2, 6), (4, 2, 4), (0, 0, 7)]:
            b.line((x, y, 0), (x + 1, y, h), 0.7, "leaf")
            b.ell(x - 1, y, 2, 2, 1, 1.4, "moss")
            if k == "foxglove":
                for z in range(h - 3, h + 1, 2):
                    b.ell(x + 1 + z % 2, y, z, 1.3, 1.1, 1.2, petal)
            else:
                b.ell(x + 1, y, h, 1.6, 1.5, 1.0, petal)
                b.dot(x + 1, y, h + 1, "grain")
        model(
            k,
            "Foxgloves" if k == "foxglove" else "Meadow daisies",
            b,
            [0.8, 0.65],
            0.06,
            0,
            "leaf",
            "Orchard",
            parts=3,
        )
    b = Brush()
    for y in range(-6, 7):
        z = 5 + (6 - abs(y)) // 2
        b.box(-5, y, z, 5, y, z + 1, "darkwood")
    for x in [-4, 3]:
        for y in [-4, 3]:
            b.box(x, y, 0, x + 1, y + 1, 5, "beam")
    for y in [-4, 4]:
        for z in [1, 3]:
            b.box(-3, y, z, 3, y, z, "oak")
    model(
        "vent",
        "Barn roof lantern",
        b,
        [1.2, 1.4],
        2,
        5,
        "wood",
        "Roof kit",
        roof=True,
        solid=False,
        parts=4,
    )


def actors():
    for key, name, hp, points in [
        ("farmer", "Crofter", 0.9, 8),
        ("guard", "Rural watchman", 2.1, 28),
        ("soldier", "Foot soldier", 3, 42),
        ("archer", "Border archer", 1.6, 36),
    ]:
        model(
            key,
            name,
            person(key),
            [0.7, 0.6],
            hp,
            points,
            "cloth",
            "People",
            behavior=key,
            angles=8,
            parts=0,
            animated=[person(key, 1), person(key, 3)],
        )
    for key, name, cow in [("sheep", "Woolly ewe", False), ("cow", "Piebald cow", True)]:
        model(
            key,
            name,
            animal(cow),
            [1.05 if cow else 0.78, 1.8 if cow else 1.2],
            1.5,
            0,
            "cloth",
            "Livestock",
            behavior=key,
            angles=8,
            parts=0,
            animated=[animal(cow, 1), animal(cow, 3)],
        )
    model(
        "ram",
        "Oak ram and four bearers",
        ram(),
        [2.8, 5.9],
        0,
        0,
        "wood",
        "Player",
        angles=64,
        parts=0,
        animated=[ram(1), ram(2), ram(3)],
        solid=False,
    )
    for key, name, b in [
        ("apple", "Orchard apples", apple()),
        ("grain", "Grain ration", sack()),
        ("ale", "Crew beer", barrel()),
    ]:
        model(
            "loot_" + key,
            name,
            b,
            [0.5, 0.5],
            0,
            0,
            "cloth",
            "Loot",
            angles=1,
            parts=0,
            solid=False,
        )
    gold = Brush()
    for x, y, z in [(-2, 0, 0), (1, 1, 0), (0, 0, 2)]:
        gold.ell(x, y, z + 1, 2.6, 2.6, 1.0, "gold")
        gold.dot(x - 1, y - 1, z + 2, "cream")
    model(
        "loot_coin",
        "Toll coins",
        gold,
        [0.5, 0.5],
        0,
        0,
        "metal",
        "Loot",
        angles=1,
        parts=0,
        solid=False,
    )


if __name__ == "__main__":
    props()
    yard_details()
    actors()
    path = ASSETS / "catalog.json"
    combined = read_json(path) if path.exists() else {}
    combined.update(catalog)
    write_json(path, combined)
    print(f"{len(catalog)} model families written.")
