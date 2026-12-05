"""Author the four mountain houses on the same 10 cm voxel grid as the farm kit."""

import math
from make_models import ASSETS, Brush, model, person, catalog
from make_campaign_models import ring
from voxel import BASE
from ramraid.common import read_json, write_json

DEVICES = read_json(ASSETS / "heraldry.json")
# Wall, trim, roof, livery, woven device, medal, wall/gate/throne work and tower height.
HOUSES = {
    "briar": ("oak", "honey", "leafdark", "green", "rye", "bronze_antler", 30, 15, 22, 40),
    "iron": ("flint", "steel", "bluestone", "indigo", "silver", "iron_cog", 42, 20, 28, 45),
    "ember": ("clay", "sandstone", "petrol", "auburn", "gold", "ember_brand", 55, 25, 34, 49),
    "blackthorn": ("slate", "chalk", "velvet", "velvet", "silver", "sable_rose", 73, 31, 42, 55),
}
HOUSE_NAMES = {
    "briar": "Hartwood",
    "iron": "Ironfast",
    "ember": "Cinder Crown",
    "blackthorn": "Winterthorn",
}
TITLES = {
    "briar": (
        "Rootbound curtain",
        "Lattice window",
        "Stag gate",
        "Coppice watchtower",
        "Leaf-shingled crown",
        "Forester",
        "Yew bowman",
    ),
    "iron": (
        "Clamped slate wall",
        "Riveted firing slit",
        "Winch gate",
        "Foundry blockhouse",
        "Twin exhausts",
        "Iron warden",
        "Lamplight bowman",
    ),
    "ember": (
        "Fired-clay curtain",
        "Glazed arch window",
        "Copper furnace doors",
        "Kiln bastion",
        "Patinated cupola",
        "Kiln reeve",
        "Cinder bowman",
    ),
    "blackthorn": (
        "Buttressed grey curtain",
        "Rose lancet bay",
        "Thorn portcullis",
        "Octagonal bell tower",
        "Four-pinnacle spire",
        "Thorn knight",
        "Violet bowman",
    ),
}


def device(brush, house, cx, face_y, cz, material=None):
    _, _, _, _, ink, trophy, *_ = HOUSES[house]
    for row, mask in enumerate(DEVICES[trophy]["pattern"]):
        for col, bit in enumerate(mask):
            if bit == "1":
                brush.dot(cx + col - 4, face_y, cz + 4 - row, material or ink)


def wall(house, window):
    stone, trim, roof, cloth, ink, _, _, _, _, _ = HOUSES[house]
    b = Brush()
    if house == "briar":
        for x in range(-20, 20):
            h = 24 + (3 - abs((x + 20) % 6 - 3))
            if window and abs(x) < 5:
                h = 9
            b.box(x, -2, 0, x, 2, h, "darkwood" if (x + 20) % 6 == 0 else "oak", (x // 6) % 3)
        for x in (-18, 16):
            b.box(x, -4, 0, x + 3, 4, 31, "bark")
            b.line((x, 0, 24), (x - 2, 1, 36), 1.4, "bark")
            b.line((x, 0, 26), (x + 4, 1, 33), 1.3, "bark")
            b.ell(x + 2, 0, 32, 4, 3, 2.6, "moss")
        for z in (6, 18):
            b.box(-20, -4, z, 19, -3, z + 1, "honey")
        for i in range(3):
            x = -18 + i * 13
            b.line((x, -4, 4), (x + 12, -4, 24), 1.25, "bark")
            b.ell(x + 4, -4, 11, 3.5, 2.2, 2, "leaflight")
            b.ell(x + 8, -4, 18, 4, 2.2, 2.5, "leaf")
            b.dot(x + 6, -6, 17, "ruby")
        if window:
            for x in (-6, 5):
                b.box(x, -3, 9, x + 1, 3, 24, "cut")
            b.line((-6, 0, 23), (0, 0, 29), 1.6, "cut")
            b.line((0, 0, 29), (6, 0, 23), 1.6, "cut")
        return b
    h = {"iron": 30, "ember": 33, "blackthorn": 36}[house]
    for z in range(h):
        row = z // (3 if house == "ember" else 4)
        for x in range(-20, 20):
            fx = abs(x)
            if window:
                arch = 11 < z < 25 and fx < (7 if z <= 18 else max(1, 7 - (z - 18)))
                slit = 13 < z < 24 and fx < 2
                if (house == "iron" and slit) or (house != "iron" and arch):
                    continue
            course = 3 if house == "ember" else 4
            length = 7 if house == "ember" else 10
            lx = (x + 20 + (row % 2) * (length // 2)) % length
            mat = "mortar" if lx == 0 or z % course == 0 else stone
            b.box(x, -3, z, x, 3, z, mat, ((x + 20) // length + row) % 3)
    for x in (-19, 15):
        b.box(x, -5, 0, x + 3, 5, 6, trim)
        if house == "iron":
            b.box(x, -5, 4, x + 2, -3, h + 1, "iron")
            for z in range(6, h, 7):
                b.dot(x + 1, -6, z, "silver")
        elif house == "blackthorn":
            for z in range(h - 4):
                d = 7 - z // 7
                b.box(x, -d, z, x + 3, 4, z, "flint" if z % 6 == 0 else "chalk")
            b.line((x + 1, 0, h - 6), (x + 1, 0, h + 8), 1.35, "chalk")
    b.box(-20, -4, h, 19, 4, h + 1, trim)
    if house == "ember":
        for x in range(-20, 20, 4):
            b.box(x, -4, h - 5, x + 2, -4, h - 3, "petrol" if x % 8 else "saffron")
    for x in range(-20, 19, 10):
        b.box(x, -3, h + 2, x + 5, 3, h + 6, stone)
        b.box(x, -4, h + 7, x + 5, 4, h + 7, roof)
    if window and house == "blackthorn":
        b.line((0, -2, 11), (0, -2, 22), 0.9, "chalk")
        for side in (-1, 1):
            b.line((0, -2, 19), (side * 4, -2, 22), 1, "chalk")
        b.dot(0, -2, 23, "orchid")
    return b


def gate(house):
    stone, trim, roof, livery, ink, *_ = HOUSES[house]
    b = Brush()
    if house == "blackthorn":
        for x in range(-18, 19, 4):
            b.box(x, -2, 1, x + 1, 2, 33, "iron")
            b.dot(x, -1, 0, "silver")
            b.line((x, -2, 23), (x + 2, -2, 27), 0.9, "iron")
        for z in (8, 17, 27, 33):
            b.box(-20, -2, z, 19, 2, z + 1, "steel")
        for s in (-1, 1):
            b.line((0, -3, 22), (s * 15, -3, 31), 1.2, "slate")
    else:
        for x in range(-19, 20):
            top = (
                28 + (3 - abs((x + 19) % 6 - 3))
                if house == "briar"
                else 30 + round(3 * (1 - (abs(x) / 20) ** 2))
            )
            mat = (
                ("honey" if x % 5 else "darkwood")
                if house == "briar"
                else (stone if x % 5 else "iron")
            )
            b.box(x, -2, 0, x, 2, top, mat, (x // 5) % 3)
        for side in (-1, 1):
            for z in (5, 17, 26):
                lo, hi = sorted((side * 2, side * 18))
                b.box(lo, -4, z, hi, -3, z + 1, "copper" if house == "ember" else "iron")
                for x in (lo + 2, hi - 2):
                    b.dot(x, -5, z, "silver" if house == "iron" else "brass")
        if house == "briar":
            for s in (-1, 1):
                b.line((s * 18, -4, 6), (s * 2, -4, 24), 1.1, "cut")
        if house == "iron":
            ring(b, 5, -6, 16, 1, "steel", 1)
            b.box(-1, -5, 11, 1, -4, 21, "iron")
    b.box(-5, -5, 17, 5, -4, 27, livery)
    device(b, house, 0, -6, 22)
    return b


def tower(house):
    stone, trim, roof, livery, ink, trophy, wh, gh, th, h = HOUSES[house]
    b = Brush()
    if house == "briar":
        for x in (-12, 10):
            for y in (-12, 10):
                b.box(x, y, 0, x + 3, y + 3, h, "bark")
                b.box(x - 1, y - 1, 0, x + 4, y + 4, 3, "stone")
        for z in (8, 22, h - 2):
            b.box(-14, -14, z, 14, 14, z + 1, "beam")
        for s in (-1, 1):
            b.line((-12, s * 12, 4), (12, s * 12, 22), 1.4, "honey")
            b.line((s * 12, -12, 4), (s * 12, 12, 22), 1.4, "cut")
        for z in range(24, h):
            for x in range(-14, 15):
                if not (abs(x) < 6 and 28 < z < 36):
                    b.box(x, -12, z, x, -10, z, "plaster" if x % 8 else "beam")
                b.box(x, 10, z, x, 12, z, "oak", (x // 5) % 3)
                if abs(x) > 5 or z < 29:
                    b.box(-12, x, z, -10, x, z, "oak")
                if abs(x) > 5 or z < 29:
                    b.box(10, x, z, 12, x, z, "oak")
        b.box(-16, -16, h - 2, 16, 16, h - 1, "honey")
        return b
    for z in range(h):
        brim = z < 4 or z in (h - 3, h - 2, 16, 17)
        radius = (16 if house == "iron" else 15) + (2 if brim else 0)
        for x in range(-radius, radius + 1):
            for y in range(-radius, radius + 1):
                if house == "iron":
                    dist = max(abs(x), abs(y))
                elif house == "ember":
                    dist = math.hypot(x, y)
                else:
                    dist = max(abs(x), abs(y), (abs(x) + abs(y)) * 0.71)
                if dist > radius or (dist < radius - 3 and z not in (0, h - 1, 16)):
                    continue
                if 24 < z < h - 7 and ((abs(x) < 2 and y < 0) or (abs(y) < 2 and x > 0)):
                    continue
                a = math.atan2(y, x) / math.tau + 1
                cell = a * (20 if house == "ember" else 16) + (z // 4 % 2) * 0.5
                mat = trim if brim else ("mortar" if z % 4 == 0 or cell % 1 < 0.095 else stone)
                b.dot(x, y, z, mat, (int(cell) + z // 4) % 3)
    if house == "iron":
        for s in (-1, 1):
            for x in (-14, 12):
                b.box(x, s * 16, 3, x + 2, s * 16, h - 3, "iron")
                for z in range(7, h, 8):
                    b.dot(x + 1, s * 17, z, "brass")
    elif house == "ember":
        for x in (-7, 0, 7):
            b.box(x - 1, -15, 6, x + 1, -14, 14, "char")
            b.box(x, -16, 7, x, -15, 11, "ember")
    else:
        for sx in (-1, 1):
            for sy in (-1, 1):
                for z in range(0, h - 4, 4):
                    d = 15 - min(4, z // 12)
                    b.box(
                        sx * d - 2,
                        sy * d - 2,
                        z,
                        sx * d + 2,
                        sy * d + 2,
                        z + 3,
                        "chalk" if z % 12 else "flint",
                    )
    return b


def pinnacle(b, x, y, z, rad, h, mat):
    for k in range(h):
        r = max(0, round(rad * (1 - k / h)))
        b.box(x - r, y - r, z + k, x + r, y + r, z + k, mat, ((k // 3) % 3))
    b.dot(x, y, z + h, "silver")


def crown(house):
    _, trim, roof, cloth, ink, *_ = HOUSES[house]
    b = Brush()
    if house == "iron":
        b.box(-17, -17, 0, 17, 17, 2, "iron")
        for x in [-13, -3, 7]:
            b.box(x, -16, 2, x + 5, -13, 7, "flint")
        for x, y, h in [(-6, 4, 19), (6, 1, 12)]:
            for z in range(3, h):
                r = 4 if z in (5, h - 1) else 3
                for a in range(16):
                    t = a * math.tau / 16
                    b.dot(
                        x + r * math.cos(t),
                        y + r * math.sin(t),
                        z,
                        "brass" if z in (5, h - 1) else "iron",
                    )
    elif house == "ember":
        for z in range(28):
            r = max(2, round(16 * math.sin((1 - z / 29) * math.pi * 0.55) ** 1.22))
            for x in range(-r, r + 1):
                for y in range(-r, r + 1):
                    d = math.hypot(x, y)
                    if r - 2.2 <= d <= r or (z == 0 and d <= r):
                        a = math.atan2(y, x) / math.tau + 1
                        b.dot(
                            x,
                            y,
                            z,
                            "copper" if (a * 12) % 1 < 0.15 or z in (1, 2, 24) else "petrol",
                            int(a * 12) % 3,
                        )
        b.ell(0, 0, 29, 3, 3, 3, "gold")
        b.box(0, 0, 30, 0, 0, 36, "brass")
    elif house == "blackthorn":
        for z in range(31):
            r = max(1, round(13 * (1 - z / 32)))
            for x in range(-r, r + 1):
                for y in range(-r, r + 1):
                    d = max(abs(x), abs(y), (abs(x) + abs(y)) * 0.70)
                    if r - 2.4 <= d <= r or (z == 0 and d <= r):
                        b.dot(x, y, z, "slate" if z % 5 == 0 else "velvet", ((x - y) // 4) % 3)
        for x in (-11, 11):
            for y in (-11, 11):
                pinnacle(b, x, y, 0, 4, 17, "flint")
        b.box(-1, 0, 30, 1, 0, 37, "silver")
        b.ell(0, 0, 38, 1.7, 1.7, 2.5, "orchid")
    else:
        for z in range(20):
            r = max(1, 18 - z)
            for x in range(-r, r + 1):
                for y in range(-r, r + 1):
                    if max(abs(x), abs(y)) >= r - 2 or z == 0:
                        b.dot(x, y, z, "moss" if z % 4 == 0 else "leafdark", ((x + y) // 5) % 3)
        for s in (-1, 1):
            b.line((0, 0, 20), (s * 6, 1, 26), 1, "brass")
            b.line((s * 6, 1, 26), (s * 6, 1, 31), 1, "rye")
            b.line((s * 4, 1, 24), (s * 3, 1, 29), 0.9, "rye")
    return b


def arch(house):
    stone, trim, roof, cloth, ink, *_ = HOUSES[house]
    b = Brush()
    for x in range(-20, 20):
        base = round(4 * (1 - (abs(x) / 20) ** 2))
        b.box(x, -4, base, x, 4, 9, stone, (x // 6) % 3)
    b.box(-20, -5, 9, 19, 5, 10, trim)
    if house == "briar":
        for x in range(-20, 20, 6):
            b.ell(x, 0, 12, 4, 4, 3, "leaf")
    elif house == "blackthorn":
        for x in (-16, -8, 8, 16):
            pinnacle(b, x, 0, 10, 2, 9, "chalk")
    elif house == "ember":
        for x in range(-18, 20, 5):
            b.ell(x, 0, 12, 2.4, 3, 3, "petrol")
    else:
        for x in [-16, -5, 6, 16]:
            b.box(x - 2, -3, 10, x + 2, 3, 14, "steel")
    b.box(-6, -5, 1, 6, -4, 11, cloth)
    device(b, house, 0, -6, 6)
    return b


def seat(house):
    stone, trim, roof, cloth, ink, *_ = HOUSES[house]
    b = Brush()
    b.box(-11, -9, 0, 11, 10, 2, stone)
    b.box(-9, -8, 3, 9, 8, 5, trim)
    for x in (-7, 6):
        for y in (-6, 5):
            b.box(x, y, 5, x + 2, y + 2, 12, stone)
    b.box(-8, -6, 11, 8, 6, 13, trim)
    b.box(-6, -6, 13, 6, 4, 14, cloth)
    b.box(-7, 5, 13, 7, 7, 31, trim)
    b.box(-5, 3, 16, 5, 4, 30, cloth)
    device(b, house, 0, 2, 24)
    for s in (-1, 1):
        b.box(s * 8 - 1, -5, 12, s * 8 + 1, 4, 18, stone)
        b.ell(s * 8, -5, 19, 2, 2, 2, ink)
        if house == "briar":
            b.line((s * 6, 6, 27), (s * 11, 6, 34), 1.3, "bark")
            b.line((s * 9, 6, 32), (s * 8, 6, 37), 1, "rye")
        elif house == "iron":
            b.box(s * 6 - 2, 5, 30, s * 6 + 2, 7, 34, "steel")
        elif house == "ember":
            b.ell(s * 6, 6, 34, 2, 2, 4, "copper")
        else:
            pinnacle(b, s * 7, 5, 28, 2, 12, "chalk")
    if house == "blackthorn":
        pinnacle(b, 0, 6, 31, 3, 12, "velvet")
    return b


def furnishings(house):
    stone, trim, roof, cloth, ink, trophy, *_ = HOUSES[house]
    b = Brush()
    for x in range(-14, 15):
        for y in range(-19, 20):
            b.dot(
                x,
                y,
                0,
                ink if abs(x) in (11, 13) or (abs(x) in (6, 8) and (y + 19) % 9 == 0) else cloth,
            )
    for row, mask in enumerate(DEVICES[trophy]["pattern"]):
        for col, v in enumerate(mask):
            if v == "1":
                b.dot(col - 4, 4 - row, 1, ink)
    g = HOUSE_NAMES[house] + " keep"
    model(
        house + "_runner",
        "Woven " + HOUSE_NAMES[house] + " runner",
        b,
        [2.9, 3.9],
        0,
        0,
        "cloth",
        g,
        parts=0,
        solid=False,
    )
    catalog[house + "_runner"]["ground_decor"] = True
    b = Brush()
    b.box(-4, -4, 0, 4, 4, 3, stone)
    b.box(-1, -1, 4, 1, 1, 34, "beam")
    b.box(-8, -1, 29, 8, 1, 30, trim)
    for x in range(-7, 8):
        end = 13 + abs(x) // 3
        b.box(x, 0, end, x, 1, 28, cloth)
        b.dot(x, 0, end, ink)
    device(b, house, 0, -1, 22)
    b.ell(0, 0, 35, 2, 2, 2, ink)
    model(
        house + "_standard",
        HOUSE_NAMES[house] + " standard",
        b,
        [0.85, 0.8],
        2,
        22,
        "wood",
        g,
        parts=5,
    )
    b = Brush()
    for x in range(-7, 8):
        for z in range(-7, 8):
            if x * x + z * z <= 52:
                b.box(x, -1, z + 9, x, 1, z + 9, trim if x * x + z * z >= 34 else "brass")
    device(b, house, 0, -2, 9, cloth)
    b.box(-4, 0, 16, 4, 1, 22, cloth)
    model(
        trophy, DEVICES[trophy]["name"], b, [1.6, 1], 0, 0, "metal", "Honours", parts=0, solid=False
    )


def roof_bay(house):
    stone, trim, roof, cloth, ink, *_ = HOUSES[house]
    b = Brush()
    for y in range(-41, 42):
        z = round((40 - abs(y)) * 0.45)
        for x in range(-20, 20):
            mat = trim if abs(y) < 2 else roof
            if house == "iron" and x % 9 == 0:
                mat = "steel"
            if house == "ember" and y % 5 == 0:
                mat = "copper"
            b.box(
                x, y, z, x, y, z + 1, mat, ((x + 20 + (abs(y) // 5 % 2) * 4) // 6 + abs(y) // 5) % 3
            )
    return b


def troops(house):
    _, trim, roof, cloth, ink, *_ = HOUSES[house]
    for role, suffix, title in [
        ("soldier", "warden", TITLES[house][5]),
        ("archer", "bow", TITLES[house][6]),
    ]:
        poses = []
        for phase in (0, 1, 3):
            b = person(role, phase)
            dyes = {"indigo": cloth, "burgundy": cloth, "moss": roof, "teal": cloth}
            palette = {BASE[src] + i: BASE[dst] + i for src, dst in dyes.items() for i in range(3)}
            b.vox = {p: palette.get(col, col) for p, col in b.vox.items()}
            if house == "briar":
                b.box(-3, -2, 17, 3, 1, 19, "green")
                b.line((2, 0, 19), (4, -1, 23), 1, "rye")
            elif house == "iron":
                b.ell(0, 0, 18, 3.4, 3, 2.4, "iron")
                b.ell(0, 3, 19, 1.5, 1.3, 1.5, "saffron")
                b.box(-4, -2, 10, -2, 1, 13, "steel")
            elif house == "ember":
                b.box(-3, -2, 17, 3, 2, 19, "copper")
                b.line((0, 0, 19), (0, -3, 23), 1.2, "ember")
            else:
                b.ell(0, 0, 18, 3.1, 3, 2.5, "slate")
                b.line((0, -1, 20), (0, -3, 25), 1, "velvet")
                b.box(-3, -3, 10, 3, -2, 13, "chalk")
                b.dot(0, -4, 12, "velvet")
            poses.append(b)
        rank = list(HOUSES).index(house)
        key = house + "_" + suffix
        model(
            key,
            title,
            poses[0],
            [0.78, 0.68],
            2.6 + 0.64 * rank,
            39 + rank * 7,
            "cloth",
            HOUSE_NAMES[house] + " folk",
            behavior=role,
            angles=8,
            parts=0,
            animated=poses[1:],
        )
        if role == "archer":
            catalog[key].update(bow_reach=16.5 + rank, bow_reload=2.56 - 0.15 * rank)


def fortifications():
    for house, (
        stone,
        trim,
        roof,
        cloth,
        ink,
        trophy,
        wall_hp,
        gate_hp,
        throne_hp,
        h,
    ) in HOUSES.items():
        titles = TITLES[house]
        g = HOUSE_NAMES[house] + " keep"
        mat = "wood" if house == "briar" else "stone"
        specs = [
            ("wall", titles[0], wall(house, False), [4, 0.90], wall_hp, mat, 9),
            ("window", titles[1], wall(house, True), [4, 0.90], round(wall_hp * 0.78), mat, 8),
            (
                "gate",
                titles[2],
                gate(house),
                [4, 0.57],
                gate_hp,
                "wood" if house == "briar" else "metal",
                8,
            ),
            ("tower", titles[3], tower(house), [3.3, 3.3], round(wall_hp * 1.6), mat, 12),
            (
                "throne",
                DEVICES[trophy]["name"].removeprefix("The ") + " throne",
                seat(house),
                [2.2, 1.9],
                throne_hp,
                mat,
                10,
            ),
        ]
        for suffix, title, b, foot, hp, material, chunks in specs:
            key = house + "_" + suffix
            model(
                key,
                title,
                b,
                foot,
                hp,
                (460 + 3 * hp if suffix == "throne" else 45 + hp * 2),
                material,
                g,
                parts=chunks,
            )
            if suffix in ("wall", "window", "gate", "tower"):
                catalog[key]["occludes_ram"] = True
        for suffix, title, b, height, base, foot in [
            ("cap", titles[4], crown(house), h / 10, "tower", [3.6, 3.6]),
            ("arch", HOUSE_NAMES[house] + " gate lintel", arch(house), 3.0, "gate", [4.1, 1.1]),
        ]:
            key = house + "_" + suffix
            model(
                key,
                title,
                b,
                foot,
                6,
                32,
                "tile" if suffix == "cap" else mat,
                g,
                parts=7,
                solid=False,
                roof=True,
            )
            catalog[key]["mount"] = {"base": house + "_" + base, "height": height, "offset": 0}
        model(
            house + "_roof",
            HOUSE_NAMES[house] + " roof bay",
            roof_bay(house),
            [4, 8.2],
            7,
            29,
            "tile" if house != "briar" else "wood",
            g,
            parts=8,
            roof=True,
            solid=False,
        )
        catalog[house + "_roof"]["placement_z"] = 3.1
        catalog[house + "_roof"]["eave_supports"] = [
            house + "_" + kind for kind in ("wall", "window", "gate")
        ]
        furnishings(house)
        troops(house)


def wayside(key, title, b, foot, work, material, drops=None):
    house = key.split("_")[0]
    model(
        key,
        title,
        b,
        foot,
        work,
        8 + round(work * 3),
        material,
        HOUSE_NAMES[house] + " country",
        parts=max(4, min(10, round(work / 3) + 4)),
        drop=drops,
    )


def briar_country():
    b = Brush()
    b.ell(0, 0, 3, 6, 6, 5, "bark")
    for x, y, h in [(-11, 3, 25), (-5, -5, 31), (4, 4, 29), (10, -4, 22), (0, 8, 24)]:
        b.line((0, 0, 3), (x, y, h), 2.2, "bark")
        b.line((x * 0.65, y * 0.65, h * 0.65), (x + 5, y - 4, h - 2), 1.2, "cut")
        b.ell(x, y, h, 7, 6, 5, "leaf")
        b.ell(x - 2, y - 1, h + 2, 5, 4, 3.7, "moss")
        b.ell(x + 4, y - 4, h - 3, 3.5, 3.5, 3, "leaflight")
    wayside("briar_coppice", "Coppiced hazel", b, [1.7, 1.7], 9, "leaf")
    b = Brush()
    for x in (-9, 8):
        b.line((x, -7, 0), (x, 5, 14), 1.4, "oak")
        b.line((x, 7, 0), (x, -5, 14), 1.4, "oak")
    b.box(-13, -1, 7, 13, 1, 9, "beam")
    for x in range(-17, 18):
        for y in range(-4, 5):
            for z in range(-4, 5):
                if y * y + z * z <= 16:
                    b.dot(x, y, z + 13, "cut" if abs(x) == 17 else "bark", (z // 2) % 3)
    b.line((-3, -7, 15), (4, 6, 24), 1, "steel")
    b.line((0, 1, 23), (4, 5, 26), 1.4, "honey")
    wayside("briar_sawbuck", "Cross-legged sawbuck", b, [3.5, 1.5], 5.8, "wood")
    b = Brush()
    for x in (-8, 6):
        for y in (-5, 5):
            b.box(x, y, 0, x + 2, y + 2, 5, "beam")
    b.box(-14, -8, 5, 14, 8, 6, "honey")
    for x in (-7, 7):
        for z in range(12):
            rad = max(2, 6 - z // 3)
            b.ell(x, 0, 7 + z, rad, rad, 1.3, "rye" if z % 3 == 0 else "straw")
        b.box(x - 1, -6, 8, x + 1, -6, 10, "char")
        b.dot(x, -6, 11, "gold")
    wayside("briar_hives", "Heather honey skeps", b, [3, 1.8], 3.4, "straw", {"grain": 2})
    b = Brush()
    for i in range(5):
        x = -11 + i * 5
        b.line((x, -6, 0), (x + 1, 3, 15), 1, "honey")
        b.line((x + 1, 3, 15), (x + 6, 4, 18), 1, "cut")
        b.line((x + 6, 4, 18), (x + 10, -3, 1), 1, "bark")
    b.box(-14, -3, 4, 16, -2, 5, "oak")
    b.box(-14, 0, 10, 16, 1, 11, "oak")
    wayside("briar_hoops", "Bent hazel hoops", b, [3.1, 1.3], 2.1, "wood")
    b = Brush()
    for i in range(12):
        t = i * math.tau / 12
        x = round(math.cos(t) * 8)
        y = round(math.sin(t) * 7)
        b.line((x, y, 0), (x + 1, y, 5 + i % 3), 0.8, "grass")
        b.ell(x + 1, y, 6 + i % 3, 1.8, 1.8, 1, "orchid" if i % 2 else "white")
        b.dot(x + 1, y, 7 + i % 3, "saffron")
    b.ell(0, 0, 2, 3.2, 3.2, 2.7, "bark")
    b.ell(0, 0, 4, 2.8, 2.8, 1, "cut")
    wayside("briar_anemones", "Wood anemones", b, [1.7, 1.5], 0.45, "leaf")


def iron_country():
    b = Brush()
    for x in (-12, 11):
        b.line((x, -11, 0), (x, 3, 39), 1.9, "beam")
        b.line((x, 14, 0), (x, 3, 39), 1.9, "darkwood")
        b.line((x, -7, 9), (x, 9, 23), 1.3, "honey")
        b.line((x, 11, 9), (x, -3, 24), 1.3, "oak")
    for z in (10, 26, 36):
        b.box(-13, 2, z, 13, 4, z + 2, "oak")
    for x in range(-11, 12, 2):
        b.box(x, -6, 29, x + 1, 9, 30, "plank", x % 3)
    ring(b, 8, -2, 38, 3, "iron", 2)
    for a in range(0, 180, 30):
        dx = round(math.cos(math.radians(a)) * 7)
        dz = round(math.sin(math.radians(a)) * 7)
        b.line((-dx, -2, 38 - dz), (dx, -2, 38 + dz), 0.9, "steel")
    b.line((7, 0, 38), (7, 0, 8), 0.85, "iron")
    b.ell(7, 0, 7, 4.7, 4.5, 4, "flint")
    wayside("iron_headframe", "Winding headframe", b, [2.9, 3.0], 23, "wood", {"coin": 2})
    b = Brush()
    for y in (-7, 7):
        for x in (-7, 7):
            b.ell(x, y, 4, 2, 3.1, 3.2, "iron")
            b.dot(x * 1.2, y, 4, "brass")
    b.box(-7, -10, 6, 7, 10, 8, "iron")
    for z in range(8, 16):
        w = 7 + (z - 8) // 3
        b.box(-w, -12, z, w, -11, z, "steel")
        b.box(-w, 11, z, w, 12, z, "steel")
        for s in (-1, 1):
            b.box(s * w, -11, z, s * w, 11, z, "flint")
    for x, y in [(-4, -6), (3, 2), (-5, 6), (2, -6)]:
        b.ell(x, y, 15, 4.4, 4.5, 3.7, "coal")
        b.dot(x - 2, y - 1, 18, "copper")
    wayside("iron_orecart", "Ore tram", b, [2, 2.6], 9, "metal", {"coin": 3})
    b = Brush()
    b.ell(0, 0, 4, 7, 7, 5, "bark")
    b.ell(0, 0, 8, 7, 7, 1, "cut")
    b.box(-6, -4, 9, 6, 4, 10, "iron")
    b.box(-3, -3, 10, 4, 3, 13, "iron")
    b.box(-9, -4, 14, 7, 4, 17, "steel")
    for x in range(8, 15):
        b.box(x, -(15 - x) // 2, 15, x, (15 - x) // 2, 17, "steel")
    b.line((-7, -5, 9), (2, -5, 12), 1, "oak")
    b.box(1, -6, 11, 4, -4, 14, "flint")
    wayside("iron_anvil", "Riveter’s anvil", b, [2.4, 1.5], 12, "metal")
    b = Brush()
    for x, y, z, r in [(-7, 0, 3, 6), (5, 2, 4, 7), (0, -5, 7, 5), (-1, 3, 10, 4)]:
        b.ell(x, y, z, r, r * 0.74, r * 0.81, "flint")
        b.line((x - r * 0.7, y - r * 0.62, z), (x + r * 0.48, y - r * 0.45, z + 2), 1, "copper")
    wayside("iron_seam", "Hematite outcrop", b, [2.8, 1.8], 13, "stone", {"coin": 2})
    b = Brush()
    for x in (-6, 6):
        b.box(x, -9, 0, x + 1, 9, 2, "iron")
    for y in (-9, -3, 4, 10):
        b.box(-9, y, 0, 9, y + 2, 1, "beam")
    b.box(-1, 3, 1, 1, 4, 20, "iron")
    b.box(-3, 2, 17, 3, 5, 21, "saffron")
    b.box(-4, 1, 22, 4, 6, 23, "steel")
    wayside("iron_lamp", "Tramway signal lamp", b, [1.9, 2.1], 4, "metal")


def ember_country():
    b = Brush()
    for z in range(41):
        r = 11 if z < 12 else max(4, 14 - (z - 12) // 2)
        if z > 26:
            r = 5 if z % 6 == 0 else 4
        for x in range(-r, r + 1):
            for y in range(-r, r + 1):
                d = math.hypot(x, y)
                if not r - 2.5 <= d <= r:
                    continue
                if y < 0 and abs(x) < 4 and z < 10 - abs(x) // 2:
                    continue
                b.dot(
                    x,
                    y,
                    z,
                    "auburn" if z % 4 == 0 else "clay",
                    int((math.atan2(y, x) + 4) * 2 + z // 4) % 3,
                )
    b.ell(0, -6, 2, 5, 4, 1.5, "ember")
    b.ell(0, -7, 3, 3, 2, 1, "saffron")
    wayside("ember_kiln", "Bottle kiln", b, [2.7, 2.7], 20, "stone")
    b = Brush()
    for x, y, h in [(-7, -3, 16), (3, 4, 19), (8, -5, 11)]:
        for z in range(h):
            r = 2 if z > h * 0.72 else max(2, round(4.5 * math.sin((z + 3) / (h + 4) * math.pi)))
            b.ell(x, y, z, r, r, 1, "petrol" if z in (h // 3, h // 3 + 1) else "tile")
        for side in (-1, 1):
            b.line((x + side * 2, y, h - 2), (x + side * 5, y, h * 0.60), 0.9, "clay")
        b.dot(x, y, h, "char")
    wayside("ember_jars", "Glazed oil jars", b, [2.7, 2], 2.8, "tile", {"ale": 2})
    b = Brush()
    for x in (-11, 10):
        for y in (-5, 5):
            b.box(x, y, 0, x + 1, y + 1, 20, "beam")
    for z in (4, 11, 18):
        b.box(-13, -6, z, 13, 7, z + 1, "oak")
        for x in range(-11, 12, 5):
            b.box(x, -4, z + 2, x + 3, 5, z + 3, "petrol" if (x + z) % 3 else "clay")
    wayside("ember_tiles", "Enamel drying rack", b, [2.8, 1.5], 4.2, "tile")
    b = Brush()
    b.box(-9, -5, 0, 11, 5, 2, "oak")
    for x in range(-11, 12):
        k = max(2, 7 - abs(x) // 2)
        for z in range(4, 11):
            w = k + (z % 3 == 1)
            b.box(x, -w, z, x, w, z, "hide" if z % 3 else "darkwood")
    b.box(-9, -6, 3, 8, 6, 4, "cut")
    b.box(-9, -6, 11, 8, 6, 12, "cut")
    b.box(-16, -2, 10, -8, 2, 12, "beam")
    b.line((9, 0, 7), (17, 0, 7), 1.5, "copper")
    wayside("ember_bellows", "Kiln bellows", b, [3.3, 1.7], 5.5, "wood")
    b = Brush()
    for x, y, h in [(-6, 2, 12), (0, -4, 16), (6, 4, 10), (3, 7, 14)]:
        b.line((x, y, 0), (x - 1, y, h), 0.9, "leaf")
        b.ell(x + 2, y, h / 2, 3, 1.6, 1.5, "moss")
        b.ell(x - 1, y, h, 3.6, 2, 3.6, "saffron")
        b.ell(x - 1, y - 2, h, 1.9, 1, 2.2, "umber")
    wayside("ember_sunflax", "Dyer’s sunflowers", b, [1.9, 1.7], 0.6, "leaf", {"grain": 1})


def blackthorn_country():
    b = Brush()
    for x in (-10, 9):
        b.box(x, -4, 0, x + 2, 4, 24, "slate")
        b.line((x, -7, 1), (x, 0, 19), 1.3, "chalk")
    b.box(-12, -2, 24, 12, 2, 27, "darkwood")
    for z, rad in [(22, 3), (20, 4), (18, 4), (16, 5), (14, 6), (12, 8)]:
        b.ell(0, 0, z, rad, rad * 0.8, 1.8, "brass")
    b.ell(0, 0, 10, 1.6, 1.5, 2, "iron")
    b.line((7, 0, 23), (7, -3, 3), 0.8, "rye")
    wayside("blackthorn_bell", "Wayside passing bell", b, [2.6, 1.5], 13, "stone")
    b = Brush()
    b.box(-8, -6, 0, 8, 6, 2, "flint")
    b.box(-6, -4, 3, 6, 4, 12, "chalk")
    b.box(-8, -5, 13, 8, 5, 14, "slate")
    b.box(-6, -3, 15, 6, 3, 22, "velvet")
    for z in range(6):
        b.box(-7, -(5 - z), 23 + z, 7, 5 - z, 23 + z, "silver" if z % 3 == 0 else "slate")
    b.box(-1, -4, 16, 1, -3, 21, "orchid")
    wayside("blackthorn_relic", "Silver reliquary", b, [1.8, 1.4], 10, "stone", {"coin": 4})
    b = Brush()
    for x, y, h in [(-6, 2, 17), (6, -4, 11)]:
        b.box(x - 4, y - 2, 1, x + 4, y + 2, h - 4, "flint")
        b.ell(x, y, h - 4, 4.5, 2.5, 4, "slate")
        b.line((x - 2, y - 3, 6), (x + 2, y - 3, 6), 0.8, "chalk")
        b.ell(x, y - 3, h - 4, 2, 1, 2, "orchid")
        b.dot(x, y - 4, h - 4, "char")
    wayside("blackthorn_markers", "Carved waystones", b, [2.3, 1.4], 12, "stone")
    b = Brush()
    b.line((0, 0, 0), (1, 0, 16), 3, "char")
    for x, y, h in [(-12, 3, 26), (8, 4, 30), (-5, -3, 34), (12, -5, 24)]:
        b.line((0, 0, 10), (x, y, h), 1.65, "bark")
        b.line((x * 0.68, y * 0.68, h * 0.75), (x + 5, y - 3, h - 2), 1.2, "char")
        b.line((x, y, h), (x - 2, y + 2, h + 6), 1, "bark")
        b.ell(x + 1, y, h - 1, 3, 2, 1.1, "chalk")
        b.ell(x - 1, y + 1, h + 1, 1.5, 1.3, 1.5, "ruby")
    wayside("blackthorn_sloe", "Frosted sloe tree", b, [1.5, 1.5], 11, "wood")
    b = Brush()
    for i in range(21):
        t = i * 2.4
        r = 2 + math.sqrt(i) * 1.7
        x = r * math.cos(t)
        y = r * math.sin(t) * 0.68
        b.line((x, y, 0), (x + 1, y, 4 + i % 5), 1, "sage")
        b.ell(x + 1, y, 5 + i % 5, 1.7, 1.5, 2, "orchid" if i % 4 else "white")
    wayside("blackthorn_heather", "Winter heather", b, [2.3, 1.6], 0.6, "leaf")


def build_models():
    fortifications()
    briar_country()
    iron_country()
    ember_country()
    blackthorn_country()
    existing = read_json(ASSETS / "catalog.json")
    existing.update(catalog)
    write_json(ASSETS / "catalog.json", existing)
    return list(catalog)


if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--bake", action="store_true", help="Also rebuild this set's sprite and fracture atlases"
    )
    args = parser.parse_args()
    keys = build_models()
    print(f"{len(keys)} highland models authored.", flush=True)
    if args.bake:
        import subprocess, sys
        from pathlib import Path

        subprocess.run(
            [sys.executable, str(Path(__file__).with_name("bake_sprites.py")), *keys], check=True
        )
