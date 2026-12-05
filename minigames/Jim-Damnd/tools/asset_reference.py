"""Render the kit reference from the shipped sprite atlases."""

from collections import OrderedDict
from functools import lru_cache
import math, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.common import ASSETS, ROOT, read_json, project

catalog = read_json(ASSETS / "catalog.json")
kits = read_json(ASSETS / "prefabs.json")
index = read_json(ASSETS / "sprites" / "index.json")


@lru_cache(maxsize=64)
def atlas(k):
    return Image.open(ASSETS / "sprites" / f"{k}.png").convert("RGBA")


def sprite(k, angle=0):
    q = int(math.floor(angle / 360 * catalog[k]["angles"] + 0.5)) % catalog[k]["angles"]
    x, y, w, h, dx, dy = index[k]["frames"][f"i0.{q}"]
    return atlas(k).crop((x, y, x + w, y + h)), dx, dy


def assembled(key, breached=False):
    items = []
    for m in kits[key]["members"]:
        if breached and (m.get("id") in ("front1", "back1", "roof1") or m["piece"] == "vent"):
            continue
        obj = m["piece"]
        img, dx, dy = sprite(obj, m.get("r", 0))
        x, y = project(m["x"], m["y"], m.get("z", 0))
        depth = project(m["x"], m["y"])[1] + (120 if catalog[obj].get("roof") else 0)
        items.append((depth, img, int(x + dx), int(y + dy)))
    lo = min(it[2] for it in items)
    top = min(it[3] for it in items)
    surf = Image.new(
        "RGBA",
        (
            max(x + img.width for _, img, x, y in items) - lo,
            max(y + img.height for _, img, x, y in items) - top,
        ),
    )
    for _, img, x, y in sorted(items, key=lambda it: it[0]):
        surf.alpha_composite(img, (x - lo, y - top))
    return surf


def font(size, serif=False):
    return ImageFont.truetype(str(ASSETS / "fonts" / ("serif.ttf" if serif else "mono.ttf")), size)


def main():
    w = 1440
    pad = 48
    cols = 6
    cell = (w - 2 * pad) // cols
    groups = OrderedDict(
        [
            ("Ram and crew", ["ram", "farmer", "guard", "soldier", "archer", "sheep", "cow"]),
            (
                "Timber, plaster and roof bays",
                [k for k, v in catalog.items() if v["group"] in ("Building kit", "Roof kit")],
            ),
            (
                "Field boundaries and crops",
                [k for k, v in catalog.items() if v["group"] in ("Boundaries", "Crops", "Orchard")],
            ),
            (
                "Stores, interiors and spoils",
                [k for k, v in catalog.items() if v["group"] in ("Stores", "Interiors", "Loot")],
            ),
        ]
    )
    bg = (237, 232, 212)
    ink = (40, 50, 43)
    green = (90, 110, 72)
    gold = (224, 178, 92)
    h = 455 + sum(56 + math.ceil(len(arr) / cols) * 167 for arr in groups.values()) + 40
    paper = Image.new("RGB", (w, h), bg)
    d = ImageDraw.Draw(paper)
    d.rectangle((0, 0, w, 157), fill=ink)
    d.text((pad, 22), "JIM DAMND’S BATTERING RAM 2", font=font(16), fill=gold)
    d.text((pad, 52), "The outskirts voxel kit", font=font(47, True), fill=bg)
    d.text(
        (pad, 120),
        "50 model families   /   10 cm voxels   /   4 m building bays",
        font=font(17),
        fill=bg,
    )

    def place(sprite, cx, y, limit_w, limit_h, grow=2.0):
        k = min(grow, limit_w / sprite.width, limit_h / sprite.height)
        img = sprite.resize(
            (max(1, round(sprite.width * k)), max(1, round(sprite.height * k))),
            Image.Resampling.LANCZOS,
        )
        paper.paste(img, (round(cx - img.width / 2), round(y + (limit_h - img.height) / 2)), img)

    for i, (key, name, breach) in enumerate(
        [
            ("barn", "Threshing barn", False),
            ("barn", "Central bay breached", True),
            ("house", "Farmhouse", False),
            ("granary", "Tithe granary", False),
        ]
    ):
        cx = pad + (i + 0.5) * (w - 2 * pad) / 4
        place(assembled(key, breach), cx, 175, 295, 183)
        d.text((cx, 380), name, font=font(18, True), fill=ink, anchor="mt")
    y = 430
    for group, keys in groups.items():
        d.line((pad, y, w - pad, y), fill=(163, 166, 143), width=2)
        d.text((pad, y + 10), group, font=font(24, True), fill=ink)
        y += 56
        for i, k in enumerate(keys):
            spec = catalog[k]
            cx = pad + (i % cols + 0.5) * cell
            sy = y + (i // cols) * 167
            d.rounded_rectangle(
                (cx - cell / 2 + 3, sy, cx + cell / 2 - 3, sy + 155), radius=6, fill=(226, 224, 203)
            )
            angle = 112 if k == "ram" else 160 if spec.get("behavior") else 0
            image = sprite(k, angle)[0]
            place(image, cx, sy + 4, cell - 32, 94, grow=2.5)
            title = spec["name"].replace(" / ", " · ")
            if len(title) > 26:
                title = title.replace("Threshing ", "").replace("Crofter’s ", "")
            d.text(
                (cx, sy + 108),
                title,
                font=font(12 if len(title) > 22 else 14),
                fill=ink,
                anchor="mt",
            )
            text = (
                f'{spec["strength_kj"]:g} kJ   {spec["points"]} pts'
                if spec["strength_kj"]
                else ("1,080 kg" if k == "ram" else "Pickup")
            )
            d.text((cx, sy + 132), text, font=font(12), fill=green, anchor="mt")
        y += math.ceil(len(keys) / cols) * 167
    paper.save(ROOT / "ASSET-REFERENCE.png", optimize=True)


if __name__ == "__main__":
    main()
