"""Author the four upper valleys, their industrial villages and modular royal seats."""

import random
from make_course import obj, repeat
from make_valleys import kit
from ramraid.common import ASSETS, ROOT, read_json, write_json

# Geometry is in world metres. Each ring is (centre X, half-width, front, back, entry X).
HIGHLANDS = {
    "briar": {
        "name": "Briar March",
        "power": "Stout",
        "keep": "Hartwood Lodge",
        "medal": "bronze_antler",
        "description": "Charcoal burners and honey crofters work the hazel rides below the antlered towers of Hartwood Lodge.",
        "width": 104,
        "cx": 52,
        "base": 634,
        "breaks": [140, 281, 425, 565],
        "stages": [
            "Hazel Commons",
            "The Honey Ride",
            "Sawyers’ Hundred",
            "The Deer Pale",
            "Hartwood Lodge",
        ],
        "tips": [
            "Cut a track through the hazel crofts.",
            "Pass the hives and reach the timber boundary.",
            "Raid the sawyers’ yards.",
            "Breach the deer pale below the lodge.",
            "Follow the green runner to the Antler Throne.",
        ],
        "names": ["The coppice hurdle", "Beekeepers’ fence", "Sawyers’ stockade", "The deer pale"],
        "times": [24, 23, 22, 23, 24],
        "route": [
            49,
            50,
            37,
            31,
            43,
            55,
            67,
            63,
            45,
            35,
            40,
            57,
            68,
            60,
            44,
            32,
            39,
            58,
            68,
            62,
            45,
            39,
            48,
        ],
        "rings": [(0, 18, 0, 52, 0), (4, 10, 28, 48, 4)],
        "throne": [4, 41],
        "grass": [99, 133, 84],
        "road": [174, 151, 111],
        "soil": [106, 92, 66],
        "outside": [61, 90, 65],
        "mottle": [126, 148, 92],
        "stone": [145, 136, 106],
        "water": [(224, 0.06)],
        "parts": ["briar_anemones", "briar_coppice", "briar_sawbuck", "briar_hives", "briar_hoops"],
        "defences": [
            ("wattle", "gate", "hedge"),
            ("stakewall", "gate", "fence"),
            ("briar_wall", "stakegate", "briar_window"),
            ("briar_wall", "briar_gate", "briar_window"),
        ],
    },
    "iron": {
        "name": "Iron Hollow",
        "power": "Strong",
        "keep": "Ironfast Foundry",
        "medal": "iron_cog",
        "description": "Ore trams wind between the blue-slate pits and riveters’ yards on the climb to Ironfast Foundry.",
        "width": 108,
        "cx": 56,
        "base": 674,
        "breaks": [146, 302, 454, 601],
        "stages": [
            "Slate Pastures",
            "The Tramway",
            "Riveters’ Row",
            "The Chain Ward",
            "Ironfast Foundry",
        ],
        "tips": [
            "Find a line through the slate pasture.",
            "Follow the loaded ore carts.",
            "Cut through the riveters’ yards.",
            "Carry speed into the clamped wall.",
            "Turn through the three foundry wards and strike the Iron Throne.",
        ],
        "names": ["Pasture rails", "The pit enclosure", "Riveters’ barrier", "The chain wall"],
        "times": [25, 24, 23, 24, 27],
        "route": [
            52,
            56,
            65,
            73,
            61,
            43,
            32,
            35,
            51,
            68,
            71,
            57,
            39,
            32,
            42,
            57,
            65,
            56,
            36,
            30,
            44,
            59,
            53,
        ],
        "rings": [(0, 22, 0, 76, -8), (4, 14, 24, 68, 4), (0, 6, 46, 62, 0)],
        "throne": [0, 56],
        "grass": [110, 129, 116],
        "road": [162, 158, 143],
        "soil": [113, 103, 87],
        "outside": [76, 91, 88],
        "mottle": [135, 143, 139],
        "stone": [132, 138, 140],
        "water": [(245, -0.045), (510, 0.067)],
        "parts": ["iron_seam", "iron_lamp", "iron_headframe", "iron_orecart", "iron_anvil"],
        "defences": [
            ("stakewall", "gate", "fence"),
            ("stone", "stakegate", "stakewall"),
            ("iron_window", "tithe_gate", "stone"),
            ("iron_wall", "iron_gate", "iron_window"),
        ],
    },
    "ember": {
        "name": "Ember Vale",
        "power": "Fierce",
        "keep": "Cinder Crown",
        "medal": "ember_brand",
        "description": "Sunflowers and red clay give way to towers of fired brick, where the potters’ prince holds court under a copper dome.",
        "width": 112,
        "cx": 54,
        "base": 709,
        "breaks": [153, 319, 480, 630],
        "stages": [
            "Sunflax Terraces",
            "The Potters’ Road",
            "Glazewright Market",
            "The Furnace Ward",
            "Cinder Crown",
        ],
        "tips": [
            "Take the terraced flower grounds.",
            "Raid the pottery yards.",
            "Follow the kilns to the merchants’ wall.",
            "Find a bronze gate in the fired-brick curtain.",
            "Break the barbican and thread the kiln courts to the throne.",
        ],
        "names": [
            "The terrace fence",
            "Potters’ enclosure",
            "Glazewright wall",
            "The furnace curtain",
        ],
        "times": [25, 24, 24, 24, 30],
        "route": [
            49,
            48,
            33,
            30,
            49,
            71,
            78,
            58,
            45,
            35,
            44,
            62,
            75,
            67,
            45,
            34,
            40,
            52,
            68,
            76,
            61,
            45,
            49,
        ],
        "rings": [(8, 10, 0, 16, 8), (0, 26, 20, 92, 8), (-4, 18, 40, 84, -4), (0, 10, 62, 80, 0)],
        "throne": [0, 73],
        "grass": [153, 144, 89],
        "road": [198, 142, 98],
        "soil": [153, 101, 72],
        "outside": [113, 111, 74],
        "mottle": [169, 149, 104],
        "stone": [170, 126, 105],
        "water": [(365, 0.075)],
        "parts": ["ember_sunflax", "ember_tiles", "ember_kiln", "ember_jars", "ember_bellows"],
        "defences": [
            ("stakewall", "stakegate", "fence"),
            ("stone", "tithe_gate", "stakewall"),
            ("ember_window", "ford_gate", "stone"),
            ("ember_wall", "ember_gate", "ember_window"),
        ],
    },
    "blackthorn": {
        "name": "Blackthorn Pass",
        "power": "Mighty",
        "keep": "Winterthorn Citadel",
        "medal": "sable_rose",
        "description": "White waystones mark the pilgrim road across the frosted moor to Winterthorn’s four rings of grey stone.",
        "width": 116,
        "cx": 58,
        "base": 753,
        "breaks": [164, 332, 504, 671],
        "stages": [
            "Frostflower Moor",
            "The Passing Bells",
            "Pilgrims’ Watch",
            "The Violet March",
            "Winterthorn Citadel",
        ],
        "tips": [
            "Break the boundary on the white moor.",
            "Charge between the bell shrines.",
            "Loot the watch on the pilgrims’ road.",
            "Strike the buttressed curtain with a run-up.",
            "Break through the four circuits and reach the Sable Rose throne.",
        ],
        "names": ["The drove wall", "Bellward stockade", "Pilgrims’ wall", "The violet curtain"],
        "times": [26, 25, 24, 25, 32],
        "route": [
            58,
            60,
            72,
            82,
            66,
            47,
            33,
            41,
            61,
            74,
            64,
            46,
            30,
            40,
            62,
            78,
            73,
            54,
            37,
            33,
            47,
            63,
            60,
        ],
        "rings": [(0, 30, 0, 100, -8), (0, 22, 24, 92, 4), (0, 14, 48, 88, -4), (4, 6, 68, 84, 4)],
        "throne": [4, 78],
        "grass": [153, 157, 153],
        "road": [169, 163, 156],
        "soil": [126, 118, 123],
        "outside": [102, 108, 113],
        "mottle": [196, 202, 197],
        "stone": [130, 129, 145],
        "water": [(218, -0.03), (552, 0.05)],
        "parts": [
            "blackthorn_heather",
            "blackthorn_sloe",
            "blackthorn_bell",
            "blackthorn_relic",
            "blackthorn_markers",
        ],
        "defences": [
            ("stone", "stakegate", "stakewall"),
            ("ford_curtain", "ford_gate", "stone"),
            ("blackthorn_window", "iron_gate", "ford_curtain"),
            ("blackthorn_wall", "blackthorn_gate", "blackthorn_window"),
        ],
    },
}

GROUP_NAMES = {
    "briar": (
        "Wood anemone clearing",
        "Hazel coppice",
        "Sawyers’ camp",
        "Honey croft",
        "Hoopwright’s stall",
        "Keeper’s longhouse",
        "Deer watch",
    ),
    "iron": (
        "Hematite cut",
        "Tram junction",
        "Winding pit",
        "Ore exchange",
        "Riveters’ yard",
        "Pithead office",
        "Chain watch",
    ),
    "ember": (
        "Sunflax terrace",
        "Drying court",
        "Kiln pottery",
        "Oil merchants",
        "Bellows yard",
        "Glazewright’s hall",
        "Furnace watch",
    ),
    "blackthorn": (
        "Heather bank",
        "Sloe thicket",
        "Passing bell shrine",
        "Pilgrims’ treasury",
        "Carvers’ close",
        "Cloister hall",
        "Rose watch",
    ),
}


def workshop_building(house):
    parts = []
    for x in (-4, 0, 4):
        for side in (-1, 1):
            part = "gate" if x == 0 and side < 0 else "window" if x else "wall"
            parts.append(
                obj(house + "_" + part, x, side * 4, 180 if side > 0 else 0, id=f"wall{x}_{side}")
            )
        parts.append(obj(house + "_roof", x, 0, z=3.1, supports=[f"wall{x}_-1", f"wall{x}_1"]))
    for x in (-6, 6):
        for y in (-2, 2):
            parts.append(obj(house + "_wall", x, y, 90))
    parts += [obj("bench", 3, -1.4), obj("pay_chest", -3, 1.2), obj(house + "_standard", 4.9, -5.3)]
    return parts


def make_keep(house, data):
    parts = []
    tower_count = 0
    arch_height = {"briar": 4.0, "iron": 4.5, "ember": 4.9, "blackthorn": 5.5}[house]

    def place(part, x, y, r=0, **extra):
        parts.append(obj(house + "_" + part, x, y, r, **extra))

    def tower(x, y, manned=False):
        nonlocal tower_count
        tower_count += 1
        root = f"tower{tower_count}"
        place("tower", x, y, id=root)
        if manned:
            place("bow", x, y, z=arch_height, supports=[root])
        else:
            place("cap", x, y, z=arch_height, supports=[root])

    rings = data["rings"]
    for index, (cx, half, front, back, gate_x) in enumerate(rings):
        for side in (-1, 1):
            sx = cx + side * half
            for y in range(front + 2, back, 4):
                place("window" if ((y - front - 2) // 4) % 3 == 1 else "wall", sx, y, 90 * side)
            for y in (front, back):
                tower(sx, y, manned=(index == 0 and y == front and side < 0))
        for y in (front, back):
            for x in range(cx - half + 2, cx + half, 4):
                if y == front and x == gate_x:
                    ident = f"entry{index}"
                    place("gate", x, y, id=ident)
                    place("arch", x, y, z=3, supports=[ident])
                elif house == "ember" and index == 0 and y == back and abs(x - gate_x) < 3:
                    continue  # The little barbican opens into the kiln court behind it.
                else:
                    place(
                        "window" if ((x - cx + half) // 4) % 3 == 1 else "wall",
                        x,
                        y,
                        180 if y == back else 0,
                    )
        if half >= 14:
            for side in (-1, 1):
                tower(
                    gate_x + side * 4.8,
                    front - 1.2,
                    manned=house == "blackthorn" and index == 1 and side > 0,
                )
        place("standard", gate_x - 3.2, front + 3.4)
        if index == 0 or half >= 10:
            place("standard", gate_x + 3.2, front + 3.4)
    tx, ty = data["throne"]
    place("throne", tx, ty)
    for side in (-1, 1):
        place("standard", tx + side * 3, ty + 2.2)
        parts.append(
            obj("candle_tree" if house == "blackthorn" else "brazier", tx + side * 3.6, ty - 3)
        )
    # Material culture carries into the wards. The inner processional route stays open.
    if house == "briar":
        for x in (-12, 12):
            parts += [obj("briar_hives", x, 13), obj("briar_coppice", x, 21)]
        parts += [obj("feast_table", -10, 32, 90), obj("briar_sawbuck", 13, 7)]
    elif house == "iron":
        for x in (-16, 16):
            parts += [
                obj("iron_headframe", x, 15),
                obj("iron_anvil", x, 33),
                obj("iron_orecart", x, 45),
            ]
        parts += [obj("iron_lamp", 9, 37), obj("iron_orecart", -10, 53)]
    elif house == "ember":
        for x in (-18, 18):
            for y in (30, 51, 72):
                parts.append(obj("ember_kiln", x, y))
            parts += [obj("ember_tiles", x + 2, 39), obj("ember_jars", x - 2, 64)]
        parts += [obj("ember_bellows", -11, 55), obj("royal_plate", 7, 69)]
    else:
        for y in (13, 34, 57):
            for x in (-17, 17):
                parts.append(obj("blackthorn_bell", x, y))
        for x in (-10, 11):
            parts += [
                obj("blackthorn_relic", x, 61),
                obj("blackthorn_markers", x, 17),
                obj("blackthorn_sloe", x, 11),
            ]
        parts += [obj("royal_plate", 7, 73), obj("candle_tree", 1, 75)]
    return_y = rings[0][2] + 2
    for y in range(return_y, ty + 2, 4):
        x = round(road_at(court_path(data), y), 1)
        place("runner", x, y)
    return kit(data["keep"], parts)


def court_path(data):
    points = []
    for _, _, front, _, gate in data["rings"]:
        points.extend([(gate, front - 5), (gate, front + 3)])
    tx, ty = data["throne"]
    points.extend([(tx, ty - 4), (tx, ty), (tx, ty + 4)])
    return points


def build_kits(house, data):
    nature, raw, works, loot, station = data["parts"]
    group = GROUP_NAMES[house]
    beds = repeat(nature, 3, 2, 2.6, 2.8)
    if house == "iron":
        beds = [obj(nature, x, y) for x, y in [(-3, 2), (2, 1), (1, -3)]]
    collections = [
        ("beds", beds),
        ("grove", [obj(raw, -3, -2), obj(raw, 2, 2, 90), obj(raw, 3, -4), obj(nature, -4, 3)]),
        (
            "works",
            [
                obj(works, 0, 1),
                obj(station, 3.7, -3, 90),
                obj(raw, -4, 3),
                obj("cordwood", -4, -2),
                obj("barrel", 1, -3),
            ],
        ),
        (
            "stores",
            [
                obj(loot, -2, 1),
                obj(loot, 2, 1, 90),
                obj("pay_chest", 0, -2.4),
                obj("sacks", 3, -2),
                obj(house + "_standard", -4, 1.4),
            ],
        ),
        (
            "market",
            [
                obj(station, 2.5, 1),
                obj(works, -3, 2),
                obj("balance", 2, -2),
                obj(loot, -2, -1.7),
                obj("chest", -4, -2),
            ],
        ),
        ("hall", workshop_building(house)),
        (
            "watch",
            [
                obj(house + "_tower", 0, 0, id="base"),
                obj(
                    house + "_bow",
                    0,
                    0,
                    z={"briar": 4, "iron": 4.5, "ember": 4.9, "blackthorn": 5.5}[house],
                    supports=["base"],
                ),
                obj(house + "_standard", 2.8, -1.8),
                obj("pavise", -3, -3, 90),
                obj(house + "_warden", 2, 2),
            ],
        ),
    ]
    result = {
        house + "_" + key: kit(name, values) for (key, values), name in zip(collections, group)
    }
    result[house + "_keep"] = make_keep(house, data)
    return result


def road_at(path, y):
    for (x1, y1), (x2, y2) in zip(path, path[1:]):
        if y1 <= y <= y2:
            return x1 + (x2 - x1) * (y - y1) / (y2 - y1)
    return path[0][0] if y < path[0][1] else path[-1][0]


def make_valley(house, rank):
    d = HIGHLANDS[house]
    width, cx, base = d["width"], d["cx"], d["base"]
    first = d["route"][0]
    rng = random.Random(1801 + rank * 631)
    main = [(first, -8), (first, 10)]
    ys = [round(31 + i * (base - 80) / (len(d["route"]) - 1)) for i in range(len(d["route"]))]
    main.extend(zip(d["route"], ys))
    inner = court_path(d)
    main.append((cx + inner[0][0], base - 23))
    main.extend((cx + x, base + y) for x, y in inner)
    tx, ty = d["throne"]
    goal = [cx + tx, base + ty]
    length = base + max(ring[3] for ring in d["rings"]) + 20
    main.append((goal[0], length + 3))

    def at(y):
        return road_at(main, y)

    roads = [dict(points=main, width=8.6, kind="road")]
    items = []
    fields = []
    patches = []

    def add(k, x, y, r=0):
        items.append(obj(k, x, y, r))

    def lane(k, y, off=0, r=0):
        add(k, at(y) + off, y, r)

    def scene(key, y, off, r=0):
        x = max(8, min(width - 8, at(y) + off))
        add(house + "_" + key, x, y, r)
        if key in ("beds", "stores", "works", "market", "hall"):
            if key == "beds":
                fields.append(dict(x=round(x, 1), y=round(y, 1), w=11, h=9, r=r))
            else:
                patches.append(
                    dict(
                        x=round(x, 1),
                        y=round(y, 1),
                        w=13 if key == "hall" else 11,
                        h=10,
                        tint=d["stone"],
                    )
                )

    # Each stage gives the main road a fast sweeping line plus two slower, better stocked branch runs.
    stops = [10, *d["breaks"], base - 17]
    stages = []
    for i, (start, finish) in enumerate(zip(stops, stops[1:])):
        dy = finish - start
        if i < 4:
            anchor = round(at(finish), 2)
            wall, gate, alternate = d["defences"][i]
            rules = dict(
                name=d["stages"][i],
                tip=d["tips"][i],
                seconds=d["times"][i],
                target=[anchor, finish],
                barrier=dict(
                    name=d["names"][i],
                    wall=wall,
                    gate=gate,
                    alternate=alternate,
                    gates=[anchor - 28, anchor, anchor + 28],
                ),
            )
            stages.append(rules)
        for branch, sign in enumerate((1, -1)):
            if i == 4 and branch:
                continue
            ya = start + dy * (0.11 if not branch else 0.37)
            yb = start + dy * (0.77 if not branch else 0.94)
            mid = (ya + yb) / 2
            bx = round(max(10, min(width - 10, at(mid) + sign * (24 + rank))), 1)
            roads.append(
                dict(
                    kind="cart",
                    width=4.9,
                    points=[
                        [round(at(ya), 1), round(ya, 1)],
                        [bx, round(mid - 6, 1)],
                        [bx, round(mid + 7, 1)],
                        [round(at(yb), 1), round(yb, 1)],
                    ],
                )
            )
            add("pay_chest", bx, mid)
            add("crate", bx - 1.7, mid + 2.4)
        sets = [
            ("beds", "grove", "stores", "beds", "grove", "market", "beds", "works"),
            ("works", "grove", "stores", "works", "market", "hall", "beds", "works"),
            ("market", "stores", "hall", "watch", "works", "market", "stores", "watch"),
            ("watch", "hall", "market", "watch", "stores", "hall", "watch", "works"),
            ("watch", "stores", "hall", "market", "watch", "grove", "stores", "watch"),
        ][i]
        for j, k in enumerate(sets):
            y = round(start + (j + 0.85) * dy / (len(sets) + 0.8))
            # Changing sides and stand-off distances reveal a succession of distinct encounters.
            side = (-1) ** (j + i + rank)
            scene(
                k,
                y,
                side * (9.5 if k in ("beds", "market", "stores") else 12.5),
                90 if j == 2 else 0,
            )
        for j in range(1, 8):
            y = start + j * dy / 8
            for side in (-1, 1):
                if i == 4 and y > base - 28:
                    continue
                scene(
                    rng.choice(
                        ("grove", "beds", "beds", "works", "stores")
                        if i < 3
                        else ("grove", "beds", "works", "watch")
                    ),
                    round(y + rng.uniform(-3, 3)),
                    side * rng.uniform(29, 43),
                    rng.choice((0, 90, 180, 270)),
                )
        stop = round(start + 0.41 * dy)
        lane(("fence", "gate", "stakegate", house + "_gate", "stakegate")[i], stop)
        if i < 4:
            lane("pay_chest", start + dy * 0.20, 0.4)
            lane("boon_" + ("haste", "might", "ward", "might")[i], start + dy * 0.52, 0.45)
            lane("boon_" + ("ward", "haste", "might", "ward")[i], finish - 14, 0.65)
        else:
            lane("boon_ward", start + dy * 0.44, 0.3)
            lane("boon_might", base - 8, 0.7)
        for j in range(1, (2 if i < 2 else 4) + min(1, rank // 2)):
            y = round(start + dy * (j + 0.2) / (4 if i < 2 else 6))
            lane(house + ("_bow" if i > 0 and j % 2 else "_warden"), y, (-1) ** j * (6.5 + j * 0.7))
        for y, side in [(start + dy * 0.26, -1), (start + dy * 0.81, 1)]:
            lane("barrel" if i % 2 else "crate", y, side * 2.8)
    stages.append(dict(name=d["keep"], tip=d["tips"][-1], seconds=d["times"][-1], target=goal))
    add(house + "_keep", cx, base)
    for n, (cc, half, front, back, gx) in enumerate(d["rings"]):
        patches.append(
            dict(
                x=cx + cc,
                y=base + (front + back) / 2,
                w=2 * half + 2,
                h=back - front + 2,
                tint=[min(255, c + 3 * n) for c in d["stone"]],
            )
        )
        add(house + "_warden", cx + gx + 4.4, base + front + 5)
        if n == 0 or n == 2:
            add(house + "_bow", cx + gx - 6.2, base + front + 9)
    streams = []
    for y, slope in d["water"]:
        bx = round(at(y), 1)
        other = 20 if bx > width / 2 else width - 19
        streams.append(
            dict(
                base=y - slope * bx,
                slope=slope,
                wave=2.4,
                phase=bx,
                bridges=[bx, other],
                ford=width / 2,
            )
        )
        for x in (bx, other):
            for side in (-1, 1):
                add("fence", x + side * 3.8, y - slope * bx + slope * x, 90)
    return dict(
        name=d["name"],
        width=width,
        length=length,
        seconds=d["times"][0],
        spawn=[first, 10],
        finish=[*goal, 4],
        roads=roads,
        fields=fields,
        ground_patches=patches,
        streams=streams,
        grass=d["grass"],
        road_tint=d["road"],
        soil_tint=d["soil"],
        border_tint=d["outside"],
        mottle=d["mottle"],
        terrain=house,
        placements=items,
        districts=[
            [0 if i == 0 else d["breaks"][i - 1], stage["name"]] for i, stage in enumerate(stages)
        ],
        campaign=dict(
            id=house,
            stages=stages,
            throne=house + "_throne",
            reward=read_json(ASSETS / "heraldry.json")[d["medal"]]["name"],
            trophy=d["medal"],
            power=d["power"],
            description=d["description"],
            house=house,
        ),
    )


if __name__ == "__main__":
    prefabs = read_json(ASSETS / "prefabs.json")
    for i, (house, data) in enumerate(HIGHLANDS.items()):
        prefabs.update(build_kits(house, data))
        course = make_valley(house, i)
        write_json(ROOT / "maps" / (house + ".json"), course)
        print(house, len(course["placements"]), "stamps", flush=True)
    write_json(ASSETS / "prefabs.json", prefabs)
