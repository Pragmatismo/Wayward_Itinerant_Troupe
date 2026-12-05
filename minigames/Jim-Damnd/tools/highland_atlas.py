"""Illustrate the four fortresses with the same voxel frames, models and footprints as the game."""

from functools import lru_cache
from PIL import Image, ImageDraw, ImageFont
from asset_reference import ASSETS, ROOT, catalog, index, kits, project, sprite
from campaign_atlas import fit, fragments, frame
from make_highlands import HIGHLANDS

PAPER = "#eee8d7"
PANEL = "#f7f1df"
INK = "#273733"
BRASS = "#dfb979"
MUTED = "#536557"
TINTS = {"briar": "#36533d", "iron": "#334b5b", "ember": "#834938", "blackthorn": "#504354"}
CAPTIONS = {
    "briar": ("Two timber courts", "Woven hurdles give way to the deer pale and an antler throne."),
    "iron": (
        "Three foundry wards",
        "Offset winch gates divide the ore yard, works and royal seat.",
    ),
    "ember": (
        "Barbican and three courts",
        "The entrance projects beyond a fortress of fired clay and copper.",
    ),
    "blackthorn": (
        "Four concentric wards",
        "Staggered portcullises lead past bell towers to the Sable Rose.",
    ),
}


@lru_cache(maxsize=32)
def typeface(name, size):
    return ImageFont.truetype(str(ASSETS / "fonts" / (name + ".ttf")), size)


def paste_fit(page, art, box, cap=2.8):
    x, y, w, h = box
    art = fit(art, w, h, cap)
    page.paste(art, (round(x + (w - art.width) / 2), round(y + (h - art.height) / 2)), art)


def castle(house, data):
    layers = []
    polygons = []
    for n, (cx, half, front, back, _) in enumerate(data["rings"]):
        poly = [
            project(a, b)
            for a, b in (
                (cx - half - 1, front - 1),
                (cx + half + 1, front - 1),
                (cx + half + 1, back + 1),
                (cx - half - 1, back + 1),
            )
        ]
        colour = tuple(min(255, v + 10 + 5 * n) for v in data["stone"])
        polygons.append((poly, colour))
    for i, member in enumerate(kits[house + "_keep"]["members"]):
        key = member["piece"]
        rotation = member.get("r", 0)
        art, left, top = sprite(key, rotation)
        x, y = project(member["x"], member["y"], member.get("z", 0))
        front = project(member["x"], member["y"])[1]
        if catalog[key].get("ground_decor"):
            front = -10000
        elif catalog[key].get("roof"):
            front += 14
        layers.append((front, i, art, round(x + left), round(y + top)))
    left = min(
        min(px for poly, _ in polygons for px, _ in poly), min(x for _, _, _, x, y in layers)
    )
    top = min(min(py for poly, _ in polygons for _, py in poly), min(y for _, _, _, x, y in layers))
    left = int(left) - 3
    top = int(top) - 3
    right = max(
        max(px for poly, _ in polygons for px, _ in poly),
        max(x + a.width for _, _, a, x, y in layers),
    )
    bottom = max(
        max(py for poly, _ in polygons for _, py in poly),
        max(y + a.height for _, _, a, x, y in layers),
    )
    out = Image.new("RGBA", (round(right - left) + 4, round(bottom - top) + 4))
    draw = ImageDraw.Draw(out)
    for poly, color in polygons:
        draw.polygon(
            [(x - left, y - top) for x, y in poly],
            fill=color,
            outline=tuple(max(0, c - 20) for c in color),
            width=3,
        )
    for _, _, art, x, y in sorted(layers, key=lambda layer: layer[:2]):
        out.alpha_composite(art, (x - left, y - top))
    return out


def lines(draw, text, width, face):
    cur = ""
    for w in text.split():
        trial = (cur + " " + w).strip()
        if cur and draw.textlength(trial, font=face) > width:
            yield cur
            cur = w
        else:
            cur = trial
    if cur:
        yield cur


def sheet():
    margin, gap, cw, ch = 48, 28, 1080, 1116
    width = margin * 2 + cw * 2 + gap
    ystart = 160
    height = ystart + ch * 2 + gap + 66
    page = Image.new("RGB", (width, height), PAPER)
    draw = ImageDraw.Draw(page)
    draw.rectangle((0, 0, width, 132), fill=INK)
    draw.text((margin, 19), "JIM DAMND’S BATTERING RAM 2", font=typeface("mono", 18), fill=BRASS)
    draw.text(
        (margin, 45), "Strongholds of the upper valleys", font=typeface("serif", 52), fill=PANEL
    )
    draw.text(
        (width - margin, 74),
        "72 voxel models   /   32 assemblies",
        font=typeface("mono", 19),
        fill=BRASS,
        anchor="rm",
    )
    for idx, (house, data) in enumerate(HIGHLANDS.items()):
        x = margin + idx % 2 * (cw + gap)
        y = ystart + idx // 2 * (ch + gap)
        tint = TINTS[house]
        draw.rectangle((x, y, x + cw, y + ch), fill=PANEL, outline="#c6beaa", width=2)
        draw.rectangle((x, y, x + cw, y + 74), fill=tint)
        draw.text((x + 23, y + 15), data["name"], font=typeface("serif", 34), fill=PANEL)
        draw.text(
            (x + cw - 24, y + 37),
            data["power"].upper(),
            font=typeface("mono", 19),
            fill="#f5dfac",
            anchor="rm",
        )
        pale = tuple(round(0.75 * c + 0.25 * p) for c, p in zip((234, 230, 207), data["grass"]))
        draw.rectangle((x + 18, y + 90, x + 557, y + 515), fill=pale)
        paste_fit(page, castle(house, data), (x + 25, y + 97, 525, 410))
        tx = x + 586
        draw.text((tx, y + 99), data["keep"], font=typeface("serif", 30), fill=INK)
        draw.text((tx, y + 147), CAPTIONS[house][0], font=typeface("book", 24), fill=tint)
        for i, line in enumerate(lines(draw, CAPTIONS[house][1], cw - 614, typeface("book", 22))):
            draw.text((tx, y + 186 + i * 29), line, font=typeface("book", 22), fill=INK)
        draw.line((tx, y + 270, x + cw - 22, y + 270), fill="#bcb8a2", width=2)
        gate = house + "_gate"
        draw.text((tx, y + 290), catalog[gate]["name"], font=typeface("serif", 22), fill=INK)
        arts = (sprite(gate)[0], frame(gate, "d0")[0], fragments(gate))
        for j, (label, art) in enumerate(zip(("Intact", "Chipped", "Broken"), arts)):
            bx = tx + j * 151
            paste_fit(page, art, (bx, y + 337, 141, 108))
            draw.text((bx + 70, y + 455), label, font=typeface("mono", 15), fill=MUTED, anchor="mt")
        draw.text(
            (tx, y + 486),
            f'{catalog[gate]["strength_kj"]:g} kJ   ·   {len(index[gate]["fragments"])} fragments',
            font=typeface("mono", 16),
            fill=tint,
        )
        prefix = house + "_"
        keys = (
            [
                prefix + s
                for s in (
                    "wall",
                    "window",
                    "gate",
                    "tower",
                    "cap",
                    "arch",
                    "roof",
                    "throne",
                    "runner",
                    "standard",
                    "warden",
                    "bow",
                )
            ]
            + data["parts"]
            + [data["medal"]]
        )
        for i, key in enumerate(keys):
            spec = catalog[key]
            col = i % 6
            row = i // 6
            unit = (cw - 36) / 6
            bx = x + 18 + col * unit
            by = y + 535 + row * 189
            cx = bx + unit / 2
            if row == 0:
                draw.line((bx, by, bx + unit, by), fill="#bcb8a2", width=2)
            draw.line((bx + 5, by + 183, bx + unit - 5, by + 183), fill="#dbd5c0")
            art = sprite(key, 180 if "behavior" in spec else 0)[0]
            paste_fit(page, art, (bx + 7, by + 5, unit - 14, 108), 3.3)
            size = 18
            title = list(lines(draw, spec["name"], unit - 9, typeface("book", size)))
            while len(title) > 2 and size > 12:
                size -= 1
                title = list(lines(draw, spec["name"], unit - 9, typeface("book", size)))
            for n, line in enumerate(title):
                draw.text(
                    (cx, by + 116 + n * 19),
                    line,
                    font=typeface("book", size),
                    fill=INK,
                    anchor="mt",
                )
            sub = (
                f'{spec["strength_kj"]:g} kJ'
                if spec["strength_kj"]
                else "Honour" if key == data["medal"] else "Floor textile"
            )
            draw.text((cx, by + 161), sub, font=typeface("mono", 14), fill=tint, anchor="mt")
    draw.text(
        (margin, height - 41),
        "10 cm voxels   ·   4 m wall bays   ·   Strength values in game kJ",
        font=typeface("mono", 17),
        fill=MUTED,
    )
    draw.text(
        (width - margin, height - 41),
        "Jim Damnd’s campaign atlas",
        font=typeface("book", 18),
        fill=MUTED,
        anchor="rt",
    )
    page.save(ROOT / "HIGHLAND-ATLAS.png", optimize=True)


if __name__ == "__main__":
    sheet()
