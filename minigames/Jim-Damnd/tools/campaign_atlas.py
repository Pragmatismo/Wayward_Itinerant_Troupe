"""Print the campaign models, strength values and fracture views from the shipped atlas."""

import math
from PIL import Image, ImageDraw
from asset_reference import catalog, index, atlas, assembled, sprite, font, ROOT, project

W = 1640
M = 52
PAPER = (237, 231, 208)
INK = (41, 45, 43)
GOLD = (230, 186, 107)
TEAL = (57, 99, 99)
MUTED = (99, 102, 88)
GROUPS = [
    ("Harvest and tithe", ["Harvest & tithe"]),
    ("The river and the mill", ["River & mill"]),
    ("Field defences", ["Field defences"]),
    ("Golden Sheaf Keep", ["Tithe keep"]),
    ("Heron Hall", ["Heron keep"]),
    ("Inside the great hall", ["Great hall"]),
    ("Valley folk and livestock", ["Valley folk", "Livestock"]),
    ("Roadside boons, the crew and royal honours", ["Boons", "Player", "Honours"]),
]


def fit(im, w, h, limit=2.75):
    f = min(w / im.width, h / im.height, limit)
    return im.resize(
        (max(1, round(im.width * f)), max(1, round(im.height * f))),
        Image.Resampling.NEAREST if f >= 1 else Image.Resampling.LANCZOS,
    )


def frame(k, name):
    x, y, w, h, dx, dy = index[k]["frames"][name]
    return atlas(k).crop((x, y, x + w, y + h)), dx, dy


def fragments(key):
    cells = []
    for j, (x, y, z) in enumerate(index[key]["fragments"]):
        u, v = project(x * 1.75, y * 1.65, z * 0.80 + (0.35 if j % 2 else 0))
        img, dx, dy = frame(key, f"t{j}.{j%4}")
        cells.append((v, img, round(u + dx), round(v + dy)))
    x0 = min(q[2] for q in cells)
    y0 = min(q[3] for q in cells)
    im = Image.new(
        "RGBA",
        (
            max(x + i.width for _, i, x, y in cells) - x0,
            max(y + i.height for _, i, x, y in cells) - y0,
        ),
    )
    for _, i, x, y in sorted(cells, key=lambda q: q[0]):
        im.alpha_composite(i, (x - x0, y - y0))
    return im


def main():
    groups = [
        (
            name,
            [
                k
                for k, s in catalog.items()
                if s["group"] in families and k not in ("ram", "sheep", "cow")
            ],
        )
        for name, families in GROUPS
    ]
    count = sum(len(keys) for _, keys in groups)
    col = 8
    cell = (W - 2 * M) // col
    heights = [64 + 139 * math.ceil(len(keys) / col) for _, keys in groups]
    H = 672 + sum(heights) + 64
    im = Image.new("RGB", (W, H), PAPER)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, W, 164), fill=INK)
    d.text((M, 18), "JIM DAMND’S BATTERING RAM 2", font=font(17), fill=GOLD)
    d.text((M, 43), "The valley campaign voxel kit", font=font(51, True), fill=PAPER)
    d.text(
        (M, 122),
        f"{count} new models   ·   22 new assemblies   ·   10 cm voxels   ·   impact strengths in game kJ",
        font=font(17),
        fill=(205, 206, 184),
    )
    for i, (key, title, detail) in enumerate(
        [
            ("tithe_keep", "Golden Sheaf Keep", "Limestone and oxblood   /   The Crown Tithe"),
            ("ford_keep", "Heron Hall", "Riverstone and copper   /   Harebell Ford"),
        ]
    ):
        x = M + i * (W - 2 * M) // 2
        d.text((x, 184), title, font=font(27, True), fill=INK)
        d.text((x, 224), detail, font=font(15), fill=TEAL)
        keep = fit(assembled(key), 684, 235, 1)
        im.paste(keep, (x + ((W - 2 * M) // 2 - keep.width) // 2, 253), keep)
    d.rectangle((M, 503, W - M, 650), fill=(54, 59, 55))
    d.text((M + 23, 525), "A gate comes apart", font=font(23, True), fill=PAPER)
    d.text((M + 23, 567), "Heron portcullis", font=font(16), fill=GOLD)
    d.text((M + 23, 593), "16 kJ   /   8 fragments", font=font(15), fill=(205, 206, 184))
    for i, (title, art) in enumerate(
        [
            ("Intact", sprite("ford_gate")[0]),
            ("Chipped", frame("ford_gate", "d0")[0]),
            ("Fractured", fragments("ford_gate")),
        ]
    ):
        x = 545 + i * 347
        art = fit(art, 206, 91)
        im.paste(art, (x - art.width // 2, 515 + (90 - art.height) // 2), art)
        d.text((x, 612), title, font=font(15), fill=PAPER, anchor="mt")
    y = 670
    counts = {"haste": "7 s · speed", "might": "8 s · impact", "ward": "8 s · guard"}
    for (name, keys), height in zip(groups, heights):
        d.text((M, y + 2), name, font=font(26, True), fill=INK)
        d.line((M, y + 41, W - M, y + 41), fill=(156, 153, 130), width=2)
        for j, key in enumerate(keys):
            s = catalog[key]
            cx = M + (j % col) * cell + cell // 2
            top = y + 53 + (j // col) * 139
            art = fit(sprite(key, 0)[0], cell - 25, 75)
            im.paste(art, (cx - art.width // 2, top + (77 - art.height) // 2), art)
            words = s["name"].split()
            lines = [""]
            for word in words:
                if len((lines[-1] + " " + word).strip()) > 20 and lines[-1]:
                    lines.append("")
                lines[-1] = (lines[-1] + " " + word).strip()
            for t, line in enumerate(lines):
                d.text((cx, top + 80 + 15 * t), line, font=font(14, True), fill=INK, anchor="mt")
            sub = counts.get(s.get("boon")) or (
                f"{s['strength_kj']:g} kJ"
                if s["strength_kj"]
                else (
                    "Floor textile"
                    if s.get("ground_decor")
                    else "Royal honour" if s["group"] == "Honours" else "Crew / carriage"
                )
            )
            d.text((cx, top + 114), sub, font=font(12), fill=TEAL, anchor="mt")
        y += height
    d.line((M, y + 4, W - M, y + 4), fill=(156, 153, 130))
    d.text(
        (M, y + 18),
        "Editable sources in assets/vox   ·   Layouts and support links in assets/prefabs.json",
        font=font(15),
        fill=MUTED,
    )
    im.save(ROOT / "CAMPAIGN-ATLAS.png", optimize=True)
    print(count, "models", im.size)


if __name__ == "__main__":
    main()
