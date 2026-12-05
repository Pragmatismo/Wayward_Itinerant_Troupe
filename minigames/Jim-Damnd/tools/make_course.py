"""Author reusable farm assemblies and the hand-laid Crown Tithe course."""

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.common import ASSETS, ROOT, write_json, read_json


def obj(key, x, y, r=0, **extra):
    return dict(piece=key, x=round(x, 2), y=round(y, 2), r=r, **extra)


def building(kind, bays):
    members = []
    half = 2 * bays
    for i in range(bays):
        x = -half + 2 + 4 * i
        front = "doors" if i == bays // 2 else "window" if kind == "house" else "wall"
        back = "window" if (i % 2 == 0 and kind != "barn") else "wall"
        members += [
            obj(f"{kind}_{front}", x, -4, id=f"front{i}"),
            obj(f"{kind}_{back}", x, 4, 180, id=f"back{i}"),
        ]
        members.append(
            obj(f"{kind}_roof", x, 0, z=3.25, id=f"roof{i}", supports=[f"front{i}", f"back{i}"])
        )
    for side in [-1, 1]:
        ids = []
        for i, y in enumerate([-2, 2]):
            local = f"side{side}_{i}"
            ids.append(local)
            feature = "window" if i == 0 else "wall"
            members.append(
                obj(f"{kind}_{feature}", side * half, y, 90 if side == -1 else 270, id=local)
            )
        members.append(obj(f"{kind}_gable", side * half, 0, z=3.25, supports=ids))
    if kind == "barn":
        members.append(obj("vent", 0, 0, z=5.51, supports=[f"roof{bays//2}"]))
    if kind == "house":
        members.append(obj("chimney", -2.7, 1.3, z=3.35, supports=["roof0"]))
    decor = {
        "barn": [("hay", -3, -0.8), ("sacks", 0.3, 0.8), ("bench", 3, 1.5)],
        "house": [
            ("bed", -2, 1.3),
            ("bench", 1.4, 1.8),
            ("chest", -2.2, -1.8),
            ("chimney", -2.7, 2.5),
        ],
        "granary": [
            ("sacks", -2, 1.4),
            ("chest", 1, 1.4),
            ("sacks", -1.5, -1),
            ("barrel", 2.3, -1.4),
        ],
    }
    members += [obj(*row) for row in decor[kind]]
    return dict(
        name={"barn": "Threshing barn", "house": "Farmhouse", "granary": "Tithe granary"}[kind],
        floor=[half * 2, 8],
        members=members,
    )


def repeat(key, nx, ny, dx, dy, r=0):
    return [
        obj(key, (i - (nx - 1) / 2) * dx, (j - (ny - 1) / 2) * dy, r)
        for i in range(nx)
        for j in range(ny)
    ]


def main():
    rng = random.Random(415)
    kits = {k: building(k, n) for k, n in [("barn", 3), ("house", 2), ("granary", 2)]}
    kits["orchard"] = dict(name="Orchard / six trees", members=repeat("apple_tree", 3, 2, 5.8, 5.2))
    kits["wheatbed"] = dict(name="Wheat / five furrows", members=repeat("wheat", 5, 5, 2.3, 2.4))
    kits["kitchenbed"] = dict(name="Kitchen garden", members=repeat("cabbage", 4, 4, 2.15, 2.2))
    pen = repeat("fence", 3, 1, 4, 0)
    for item in pen:
        item["y"] = -6
    for x in [-4, 0, 4]:
        pen.append(obj("fence", x, 6))
    for x in [-6, 6]:
        for y in [-4, 0, 4]:
            pen.append(obj("gate" if x == 6 and y == 0 else "wattle", x, y, 90))
    pen += [obj("sheep", -2, 0), obj("sheep", 1.4, 1.6, 90), obj("sheep", 0, -3)]
    kits["pen"] = dict(name="Sheepfold", members=pen)
    kits["hayrick"] = dict(
        name="Hay and grain stack",
        members=[
            obj("hay", -1, -0.6),
            obj("hay", 1.1, -0.6),
            obj("hay", 0.2, 1),
            obj("sacks", 2.6, 0.5),
        ],
    )
    kits["checkpoint"] = dict(
        name="Toll party",
        members=[
            obj("banner", -5, 0),
            obj("banner", 5, 0),
            obj("wattle", -7, 0),
            obj("stone", 7, 0),
            obj("archer", 6, 2.6),
            obj("guard", -4, 2),
            obj("chest", 7.2, 2.8),
        ],
    )
    path = ASSETS / "prefabs.json"
    combined = read_json(path) if path.exists() else {}
    combined.update(kits)
    write_json(path, combined)
    things = []

    def add(key, x, y, r=0):
        things.append(obj(key, x, y, r))

    def line(key, x, y, n, r=0):
        ang = math.radians(r)
        for i in range(n):
            add(key, x + 4 * i * math.cos(ang), y - 4 * i * math.sin(ang), r)

    def plot(key, x, y, r=0):
        add(key, x, y, r)
        fields.append(
            dict(
                x=x,
                y=y,
                w=12 if key == "wheatbed" else 9.4,
                h=12 if key == "wheatbed" else 9.4,
                r=r,
            )
        )

    fields = []
    road = [
        (
            [
                [49, -7],
                [49, 11],
                [44, 27],
                [33, 39],
                [31, 54],
                [45, 69],
                [58, 81],
                [64, 98],
                [52, 117],
                [37, 130],
                [29, 145],
                [30, 157],
                [43, 173],
                [55, 185],
                [66, 203],
                [68, 222],
                [60, 237],
                [46, 248],
                [43, 263],
                [54, 277],
                [66, 292],
                [75, 303],
                [76, 319],
                [65, 333],
                [57, 344],
                [59, 365],
                [61, 380],
            ],
            7.6,
            "road",
        ),
        ([[43, 25], [52, 36], [62, 45], [75, 57], [79, 74], [69, 91], [64, 98]], 4.1, "cart"),
        ([[32, 46], [20, 58], [18, 76], [27, 88], [31, 100], [27, 119], [37, 131]], 3.6, "cart"),
        (
            [[58, 84], [77, 94], [84, 109], [86, 130], [83, 150], [80, 167], [66, 180], [55, 185]],
            4.1,
            "cart",
        ),
        (
            [[40, 171], [27, 182], [24, 202], [33, 217], [42, 225], [53, 235], [60, 237]],
            4.5,
            "cart",
        ),
        (
            [[66, 201], [77, 195], [90, 204], [90, 225], [78, 238], [66, 253], [54, 277]],
            3.6,
            "cart",
        ),
        (
            [[43, 265], [27, 279], [22, 297], [28, 309], [41, 317], [53, 331], [57, 344]],
            4.6,
            "cart",
        ),
        ([[75, 306], [88, 317], [86, 337], [73, 349], [60, 355]], 3.4, "cart"),
    ]
    # First farm: a straight breach through the threshing floor rejoins the main curve.
    add("barn", 48, 49)
    add("house", 22, 36, 90)
    add("granary", 80, 53, 90)
    add("orchard", 65, 19)
    add("orchard", 71, 32)
    add("orchard", 21, 66)
    line("fence", 56, 6, 5)
    line("fence", 55, 12, 4, 270)
    line("hedge", 27, 18, 4, 90)
    line("fence", 27, 25, 3)
    for x, y in [(42, 35), (53, 38), (58, 31), (77, 57), (19, 32), (67, 14)]:
        add("crate", x, y)
    add("farmer", 40, 35)
    add("farmer", 72, 36)
    add("hayrick", 53, 56)
    add("pen", 17, 89)
    add("cow", 74, 85)
    add("cow", 77, 87, 90)
    line("fence", 9, 104, 5)
    line("gate", 29, 104, 1)
    line("fence", 33, 104, 2)
    for x, y in [(42, 86), (44, 100), (68, 113), (70, 127), (13, 120)]:
        plot("wheatbed", x, y)
    add("house", 87, 95)
    add("barn", 24, 118, 90)
    add("farmer", 28, 113)
    add("barrel", 34, 110)
    add("chest", 30, 121)
    add("sacks", 43, 78)
    add("archer", 59, 124)
    line("wattle", 53, 110, 4, 270)
    add("gate", 53, 106, 270)
    add("banner", 34, 139)
    add("banner", 24, 139)
    # Ford and second settlement. Both bridges and the shoal are traversable.
    add("house", 67, 161, 180)
    add("pen", 15, 164)
    add("granary", 85, 173)
    add("apple_tree", 36, 161)
    add("crate", 37, 161)
    add("barrel", 73, 163)
    add("guard", 42, 168)
    add("farmer", 83, 178)
    add("checkpoint", 55, 185)
    for x, y in [(47, 200), (47, 213), (14, 200), (82, 213), (82, 226)]:
        plot("wheatbed", x, y)
    for x, y in [(33, 188), (23, 227), (81, 191)]:
        plot("kitchenbed", x, y, 90)
    add("barn", 56, 220, 90)
    add("granary", 35, 209)
    add("house", 20, 183)
    add("hayrick", 61, 214)
    add("chest", 39, 205)
    add("sacks", 62, 228)
    add("farmer", 51, 219)
    line("stone", 19, 217, 4)
    line("hedge", 52, 191, 4, 270)
    line("gate", 52, 207, 1, 270)
    add("soldier", 70, 211)
    add("archer", 73, 225)
    add("guard", 41, 218)
    add("orchard", 29, 249)
    add("orchard", 84, 251)
    add("pen", 69, 262)
    add("house", 54, 252, 90)
    add("barrel", 47, 247)
    add("guard", 56, 255)
    # North toll: cash-rich yards behind stronger walls. Gaps follow the cart track.
    add("granary", 47, 286)
    add("granary", 60, 300, 90)
    add("barn", 33, 302)
    add("house", 82, 288, 90)
    add("wattle", 68, 278)
    add("checkpoint", 65, 290)
    for x, y in [(13, 279), (82, 272), (15, 317), (90, 304)]:
        plot("wheatbed", x, y)
    line("stone", 30, 280, 6)
    line("gate", 54, 280, 1)
    line("wattle", 58, 280, 2)
    line("stone", 49, 311, 4)
    line("fence", 65, 311, 2)
    for x, y in [(49, 291), (55, 305), (41, 286), (78, 290), (36, 308)]:
        add("chest", x, y)
    for x, y in [(58, 282), (49, 298), (67, 313), (42, 315)]:
        add("soldier", x, y)
    for x, y in [(48, 283), (71, 306), (53, 324)]:
        add("archer", x, y)
    add("house", 47, 335)
    add("barn", 79, 340)
    add("granary", 34, 345)
    add("hayrick", 70, 335)
    add("checkpoint", 61, 349)
    add("guard", 57, 354)
    for x in [49, 69]:
        add("banner", x, 362)
    line("stone", 31, 348, 4)
    line("stone", 76, 353, 4)
    # Landmarks well off the road give the edges an inhabited silhouette.
    for x, y in [
        (5, 18),
        (8, 48),
        (90, 25),
        (97, 73),
        (6, 130),
        (92, 135),
        (8, 186),
        (95, 198),
        (7, 242),
        (94, 268),
        (8, 290),
        (94, 325),
        (22, 356),
        (87, 357),
    ]:
        add("orchard", x, y, rng.choice([0, 90, 180, 270]))
    for x, y, r in [(54, 30, 270), (27, 65, 90), (61, 152, 180), (39, 228, 0), (71, 331, 90)]:
        add("apple_cart", x, y, r)
    for x, y in [(24, 41), (63, 22), (18, 58), (83, 99), (69, 167), (26, 185), (44, 334)]:
        add("skeps", x, y)
    for x, y in [(20, 82), (70, 83), (19, 159), (71, 256)]:
        add("trough", x, y)
    for x, y, r in [
        (49, 25, 0),
        (34, 61, 0),
        (58, 95, 180),
        (33, 133, 0),
        (55, 179, 180),
        (66, 237, 0),
        (49, 275, 0),
        (60, 341, 180),
    ]:
        add("sign", x, y, r)
    for x, y in [
        (32, 24),
        (56, 33),
        (23, 36),
        (41, 52),
        (65, 17),
        (68, 35),
        (77, 59),
        (21, 73),
        (39, 93),
        (48, 125),
        (24, 137),
        (41, 157),
        (65, 161),
        (25, 187),
        (48, 191),
        (71, 214),
        (34, 227),
        (50, 252),
        (60, 272),
        (29, 279),
        (75, 297),
        (50, 318),
        (66, 343),
    ]:
        for j in range(6):
            add(
                "foxglove" if j % 3 else "daisies",
                x + rng.uniform(-2.4, 2.4),
                y + rng.uniform(-1.5, 1.5),
                rng.randrange(4) * 90,
            )
    for x in [29, 83]:
        cy = 143 + 0.1 * x + 4 * math.sin((x - 20) * 0.065)
        for side in [-1, 1]:
            for d in [-2, 2]:
                add("fence", x + side * 3.8, cy + d, 90)
    data = dict(
        name="The Crown Tithe",
        width=102,
        length=372,
        seconds=80,
        spawn=[48, 10],
        finish=[59, 362, 20],
        districts=[
            [0, "CROFTER’S ORCHARD"],
            [108, "HAREBELL FORD"],
            [180, "TITHE FARM"],
            [271, "NORTH TOLL"],
        ],
        roads=[dict(points=pts, width=w, kind=k) for pts, w, k in road],
        fields=fields,
        water=dict(bridges=[29, 83], ford=54),
        placements=things,
        terrain="outskirts",
    )
    write_json(ROOT / "maps" / "outskirts.json", data)
    print(f"{len(things)} placements; {len(kits)} reusable assemblies.")


if __name__ == "__main__":
    main()
