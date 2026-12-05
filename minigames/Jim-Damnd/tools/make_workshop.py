"""Build the interchangeable voxel fittings, a close-up bench view and the work surface."""

import argparse
import json
import math
import tempfile
import numpy as np
from PIL import Image, ImageDraw
from make_models import ASSETS, Brush, model, person, ram, wheel, catalog
from voxel import BASE, load_vox
import bake_sprites as bake
from ramraid.common import read_json, write_json, AZIMUTH
from ramraid.equipment import PARTS, ITEMS


def chassis(phase):
    b = Brush()
    for side in [-1, 1]:
        for y in [-16, 14]:
            wheel(b, side * 11, y, 7, phase)
            b.box(-13, y - 1, 6, 13, y + 1, 8, "darkwood")
            b.box(-22, y - 1, 11, 22, y + 1, 12, "cut")
            b.box(side * 20 - 1, y - 1, 11, side * 20 + 1, y + 1, 13, "hide")
        x = side * 7
        b.box(x - 1, -22, 7, x + 1, 22, 10, "beam")
        for y in [-20, -7, 7, 19]:
            b.box(x - 1, y, 8, x + 1, y + 1, 11, "iron")
    for x in range(-7, 8):
        b.box(x, -22, 10, x, 21, 11, "plank", (x // 3) % 3)
    b.box(-5, -24, 7, 5, -23, 13, "burgundy")
    for x in range(-5, 6):
        b.dot(x, -25, 8 + abs(x) // 2, "saffron")
    return b


def shaft(key):
    radius, wood, band, bindings = {
        "oak": (5.7, "oak", "iron", [-21, -6, 19]),
        "ash": (5, "rye", "copper", [-21, -13, 5, 19]),
        "thick": (7.25, "darkwood", "iron", [-21, -9, 7, 20]),
        "ironbound": (7.6, "cedar", "steel", [-22, -15, -7, 1, 9, 18]),
        "heartwood": (6.7, "redwood", "brass", [-22, -12, 0, 11, 20]),
    }[key]
    b = Brush()
    for y in range(-25, 25):
        end = abs(y) > 22
        for x in range(-9, 10):
            for z in range(-9, 10):
                binding = any(0 <= y - ring <= 1 for ring in bindings)
                rad = radius + (0.7 if binding else 0) - (0.55 if end else 0)
                if x * x + z * z <= rad * rad:
                    mat = band if binding else wood
                    if key == "heartwood" and abs(x) == 4 and z > 0 and (y + abs(x)) % 10 < 4:
                        mat = "gold"
                    b.dot(x, y, z + 15, mat, (x // 2 + z // 3) % 3)
    # Stitched side strips and three short saddles give the rear passengers a footing.
    for y in (-18, -7, 3):
        b.box(-5, y - 2, 20, 5, y + 1, 21, "hide" if key != "heartwood" else "burgundy")
        for x in [-6, 6]:
            b.dot(x, y, 19, "brass")
    b.box(-5, 11, 20, 5, 15, 21, "burgundy")
    return b


def head(key):
    b = Brush()
    if key == "bronze":
        all_vox = ram(with_crew=False)
        b.vox = {
            (x, y - 24, z - 15): col for (x, y, z), col in all_vox.vox.items() if y >= 23 and z >= 8
        }
        return b
    b.box(-5, -3, -4, 5, 0, 4, "iron")
    b.box(-6, -1, -5, 6, 1, 5, "brass" if key in ("fist", "maul") else "steel")
    if key == "wedge":
        for y in range(1, 12):
            width = max(1, 7 - y * 0.49)
            b.box(-width, y, -4, width, y, 4, "steel", y % 3)
            b.box(-width, y, 4, width, y, 4, "silver")
        b.box(-2, 0, 5, 2, 4, 5, "copper")
    elif key == "falcon":
        b.ell(0, 3, 2, 6, 5, 5, "silver")
        for s in [-1, 1]:
            b.line((s * 3, -1, 3), (s * 8, -4, 7), 1.4, "petrol")
            b.dot(s * 5, 5, 4, "aqua")
        b.line((0, 5, 3), (0, 11, 1), 2.5, "brass")
        b.line((0, 11, 1), (0, 10, -2), 1.35, "gold")
    elif key == "fist":
        b.box(-5, 0, -4, 5, 4, 4, "auburn")
        b.box(-6, 3, -4, 6, 8, 4, "copper")
        for i, x in enumerate([-5, -2, 1, 4]):
            y = 8 + int(i in (1, 2))
            b.box(x, y - 2, -2, x + 2, y + 1, 5, "gold" if i % 2 == 0 else "brass")
            b.box(x, y + 1, 0, x + 2, y + 2, 3, "saffron")
            b.dot(x, y - 2, 5, "copper")
        b.line((-6, 3, -1), (-8, 7, 1), 2, "brass")
        b.line((-8, 7, 1), (-5, 8, 2), 1.7, "gold")
    else:
        for y, rx, rz in [(1, 7, 5), (3, 9, 6), (6, 10, 7), (8, 9, 6)]:
            b.box(-rx, y, -rz, rx, y + 1, rz, "bluestone" if y != 6 else "brass")
        for x in [-7, -3, 1, 5]:
            b.box(x, 9, -4, x + 2, 11, 4, "silver")
        b.box(-2, 4, 7, 2, 7, 8, "ruby")
    return b


def bearer(key, phase):
    b = person("porter", phase)
    if key == "hands":
        return b
    cloth = {
        "runners": "sage",
        "porters": "auburn",
        "hauliers": "petrol",
        "guard": "bluestone",
        "vanguard": "indigo",
    }[key]
    recolour = {BASE["linen"] + i: BASE[cloth] + i for i in range(3)}
    b.vox = {pt: recolour.get(c, c) for pt, c in b.vox.items()}
    if key in ("runners", "hauliers"):
        b.box(-3, -2, 17, 3, 2, 18, "teal" if key == "hauliers" else "hide")
        b.line((-3, -2, 13), (2, -3, 8), 0.95, "cut")
        b.box(-3, 0, 1, -1, 2, 2, "hide")
        if key == "hauliers":
            b.box(-3, -2, 10, 3, -2, 11, "brass")
    else:
        metal = "silver" if key == "vanguard" else "iron" if key == "guard" else "hide"
        b.ell(0, 0, 18.2, 3.35, 3, 2.7, metal)
        b.box(-3, -2, 17, 3, 2, 17, "brass" if key == "vanguard" else "darkwood")
        for x in (-3, 3):
            b.ell(x, 0, 12, 2.3, 2.7, 2.2, metal)
        for x in (-2, 0, 2):
            for z in (9, 11, 13):
                b.dot(x, -3, z, "brass" if key == "porters" else "silver")
        if key == "vanguard":
            b.line((0, -1, 20), (0, -4, 23), 1.3, "ruby")
            b.dot(0, -4, 21, "saffron")
    return b


def rider(key, action):
    b = Brush()
    if key == "trebuchet":
        # A toy-sized siege piece with an operator in the rear saddle.
        driver = person("porter", 0)
        b.add(driver, 5, -1, 0)
        b.box(-7, -6, 0, 7, 5, 2, "redwood")
        for x in [-4, 2]:
            b.line((x, -5, 2), (x, 0, 12), 1.3, "honey")
            b.line((x, 4, 2), (x, 0, 12), 1.3, "oak")
        b.box(-6, -1, 11, 4, 1, 13, "iron")
        tip = (-1, -6, 19) if not action else (-1, 4, 21)
        low = (-1, 5, 7) if not action else (-1, -4, 7)
        b.line(low, tip, 1.4, "cut")
        b.ell(*low, 3.1, 2.7, 3.7, "bluestone")
        b.line(tip, (-1, tip[1] - 2, tip[2] - 4), 0.85, "rye")
        b.ell(-1, tip[1] - 2, tip[2] - 5, 2.2, 2.1, 1.7, "hide")
        return b
    p = person("archer" if key != "slinger" else "farmer", 0)
    b.add(p)
    if key == "slinger":
        b.box(-3, -2, 9, -1, -2, 12, "hide")
        b.line((3, 2, 13), (5, 2 if action else -2, 18), 1, "skin")
        b.line((5, 2 if action else -2, 18), (7, 4 if action else -4, 21), 0.9, "rye")
        b.ell(7, 4 if action else -4, 21, 1.2, 1.4, 1.25, "flint")
    else:
        b.box(0, -3, 8, 3, -2, 14, "hide")
        for x in [0, 2, 3]:
            b.line((x, -3, 13), (x - 1, -3, 19), 0.83, "cream" if key == "bow" else "ember")
        b.line((-3, 5, 9), (-4, 8 if action else 6, 14), 0.98, "cut")
        b.line((-4, 8 if action else 6, 14), (-3, 5, 20), 0.98, "cut")
        if key == "firebow":
            b.box(-3, -2, 17, 2, 0, 19, "auburn")
            b.box(-2, -3, 16, 2, -3, 17, "saffron")
            b.ell(-4, 7, 14, 1.25, 1.3, 2.2, "ember")
    return b


def register():
    def part(key, poses, angles):
        model(
            "rig_" + key,
            ITEMS[key]["name"] if key in ITEMS else key,
            poses[0],
            [1, 1],
            0,
            0,
            "wood",
            "Player",
            angles=angles,
            parts=0,
            solid=False,
            animated=poses[1:],
        )

    part("frame", [chassis(p) for p in range(4)], 64)
    part("jim", [person("jim")], 32)
    for row in PARTS["head"]:
        part(row["id"], [head(row["id"])], 64)
    for row in PARTS["shaft"]:
        part(row["id"], [shaft(row["id"])], 64)
    for row in PARTS["bearers"]:
        part(row["id"], [bearer(row["id"], p) for p in range(4)], 16)
    for row in PARTS["riders"][1:]:
        part(row["id"], [rider(row["id"], p) for p in (0, 1)], 32)
    combined = read_json(ASSETS / "catalog.json")
    combined.update(catalog)
    write_json(ASSETS / "catalog.json", combined)


def work_surface(out):
    rng = np.random.default_rng(97)
    h, w = 720, 1152
    y, x = np.mgrid[:h, :w]
    # Hand-rubbed planks around a blue-grey draughting cloth, all painted at screen resolution.
    knots = np.sin(x / 64 + 0.8 * np.sin(y / 71)) + np.sin(x / 31 + y / 55)
    grain = np.sin(y * 0.91 + 0.25 * knots + 1.3 * np.sin(x / 85)) + 0.55 * np.sin(
        y * 2.71 + x / 53
    )
    tone = grain * 3 + (np.floor(y / 59) % 3) * 3 + rng.normal(0, 2, (h, w)) - ((y % 59) < 2) * 18
    border = np.stack([70 + tone, 46 + tone * 0.78, 36 + tone * 0.62], axis=-1)
    vign = np.minimum(1.0, ((x - 576) / 800) ** 2 + ((y - 340) / 740) ** 2)
    weave = (
        rng.normal(0, 1.4, (h, w)) + 0.8 * (y % 2) + 0.55 * (x % 2) + 2.3 * np.sin(x / 145 + y / 99)
    )
    cloth = np.stack(
        [43 + weave - 11 * vign, 64 + weave - 14 * vign, 65 + weave - 12 * vign], axis=-1
    )
    inset = (x >= 26) & (x < w - 26) & (y >= 22) & (y < h - 24)
    im = Image.fromarray(np.uint8(np.clip(np.where(inset[..., None], cloth, border), 0, 255)))
    d = ImageDraw.Draw(im)
    for n, col in [
        (21, (37, 31, 28)),
        (23, (143, 114, 72)),
        (25, (80, 74, 57)),
        (31, (85, 98, 86)),
    ]:
        d.rectangle((n, n, w - n - 1, h - n - 1), outline=col, width=1)
    for px in [20, w - 21]:
        for py in [20, h - 21]:
            d.ellipse((px - 4, py - 4, px + 4, py + 4), fill=(148, 119, 74), outline=(65, 50, 39))
            d.line((px - 2, py + 1, px + 2, py - 1), fill=(80, 66, 46))
    # Etched measuring marks sit around the actual model on the bench.
    for cx, cy in [(569, 368)]:
        for rad in [165, 170]:
            d.arc((cx - rad, cy - rad, cx + rad, cy + rad), 201, 339, fill=(76, 94, 88))
            d.arc((cx - rad, cy - rad, cx + rad, cy + rad), 22, 158, fill=(76, 94, 88))
        for y0 in range(127, 561, 13):
            size = 11 if (y0 - 127) % 65 == 0 else 5
            d.line((382, y0, 382 + size, y0), fill=(98, 111, 94))
    im.save(out / "bench.jpg", quality=95)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--bake-only",
        action="store_true",
        help="Use the existing editable .vox files for both camera views",
    )
    if parser.parse_args().bake_only:
        fittings = {
            key: spec
            for key, spec in read_json(ASSETS / "catalog.json").items()
            if key.startswith("rig_")
        }
    else:
        register()
        fittings = catalog
    out = ASSETS / "workshop"
    out.mkdir(exist_ok=True)
    work_surface(out)
    index = read_json(ASSETS / "sprites/index.json")
    large = {}
    with tempfile.TemporaryDirectory() as tmp:
        fn = bake.renderer(tmp)
        for key, spec in fittings.items():
            index[key] = bake.bake_one(fn, key, spec)
        # The fitting view is a separate high-resolution render of exactly the driving pieces.
        bake.PPV = 26 / 10 * 2.62
        bake.ELEVATION = math.radians(60)
        bake.EL, bake.EZ = math.sin(bake.ELEVATION), math.cos(bake.ELEVATION)
        for key, spec in fittings.items():
            pose = spec["poses"][0]
            a, pal = load_vox(ASSETS / pose["path"])
            large[key] = bake.lit(fn, a, np.array(pose["origin"]), pal, math.radians(6) - AZIMUTH)
    (ASSETS / "sprites/index.json").write_text(json.dumps(index, separators=(",", ":")))
    write_json(out / "closeups.json", bake.pack(large, out / "closeups.png"))
    print(len(large), "interchangeable voxel components baked.")
