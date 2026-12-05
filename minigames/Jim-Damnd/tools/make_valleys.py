"""Build the two continuous campaign valleys and their reusable workshop assemblies."""

import random
from make_course import obj, repeat
from ramraid.common import ROOT, ASSETS, read_json, write_json
from ramraid.terrain import river

ROUTES = {
    "crown": [
        (48, -7),
        (48, 11),
        (42, 32),
        (37, 50),
        (46, 68),
        (60, 92),
        (63, 113),
        (61, 135),
        (53, 154),
        (38, 175),
        (33, 190),
        (37, 210),
        (55, 231),
        (58, 249),
        (54, 267),
        (43, 284),
        (35, 306),
        (40, 328),
        (56, 349),
        (61, 366),
        (55, 386),
        (48, 401),
        (55, 420),
        (67, 440),
        (70, 458),
        (60, 476),
        (45, 497),
        (43, 519),
        (50, 535),
        (63, 552),
        (66, 570),
        (58, 590),
        (53, 607),
        (53, 628),
        (53, 645),
        (53, 658),
        (53, 678),
    ],
    "harebell": [
        (55, -7),
        (55, 10),
        (60, 27),
        (60, 44),
        (47, 64),
        (35, 83),
        (40, 104),
        (48, 119),
        (48, 143),
        (59, 159),
        (67, 177),
        (70, 200),
        (60, 217),
        (42, 233),
        (34, 251),
        (37, 278),
        (48, 299),
        (58, 317),
        (55, 335),
        (40, 349),
        (32, 369),
        (39, 388),
        (49, 406),
        (59, 426),
        (61, 445),
        (53, 464),
        (36, 478),
        (30, 498),
        (34, 520),
        (43, 544),
        (59, 562),
        (68, 579),
        (65, 600),
        (56, 615),
        (56, 629),
        (55, 638),
        (49, 645),
        (46, 656),
        (46, 678),
    ],
}
STAGES = {
    "crown": [
        ("Stookfield Common", "Thread the hay wagons or cut the crofters’ fences.", 23, 61, 135),
        (
            "Cider Tithe",
            "Clip the press yards for apples and the tithe stalls for gold.",
            20,
            54,
            267,
        ),
        (
            "Bailiff’s Hundred",
            "Break the timber toll. The granary yard pays for a detour.",
            18,
            48,
            401,
        ),
        (
            "The Inner Levy",
            "Watch the bow towers. Aim for the doors between the stone bays.",
            19,
            50,
            535,
        ),
        (
            "Golden Sheaf Keep",
            "Breach the south gate and take the golden throne in the great hall.",
            17,
            53,
            656,
        ),
    ],
    "harebell": [
        ("Willow Pastures", "Cut through flax and goose pens along the willow bank.", 24, 48, 143),
        (
            "Millrace Crossing",
            "Take the plank bridge or splash through the shallows by the mill.",
            20,
            37,
            278,
        ),
        (
            "The Ferry Market",
            "Raid the fish stalls. The ferrymen keep their receipts by the quay.",
            19,
            49,
            406,
        ),
        (
            "Sluice Ward",
            "Find the gap in the river works before the crossfire catches you.",
            20,
            43,
            544,
        ),
        (
            "Heron Hall",
            "Break the eastern doors, then swing left onto the heron’s blue carpet.",
            20,
            46,
            656,
        ),
    ],
}


def kit(name, rows, floor=None):
    k = dict(name=name, members=[m if isinstance(m, dict) else obj(*m) for m in rows])
    if floor:
        k["floor"] = floor
    return k


def castle(ford):
    prefix = "ford" if ford else "tithe"
    parts = []

    def stone(which, x, y, a=0, **extra):
        parts.append(obj(prefix + "_" + which, x, y, a, **extra))

    def tower(x, y):
        ident = f"t{x}_{y}"
        stone("tower", x, y, id=ident)
        stone("turret", x, y, z=4.4, supports=[ident])

    door = 6 if ford else 0
    # A narrow bay on either side of the Ford's offset gate completes its curtain.
    half_width = 20 if ford else 18
    for side in (-1, 1):
        for y in range(-16, 17, 4):
            stone("slit" if y % 8 else "curtain", side * half_width, y, side * 90)
    for y in [-18, 18]:
        offsets = range(-half_width + 2, half_width, 4)
        for x in offsets:
            if y == -18 and x == door:
                stone("gate", x, y, id="door")
                stone("arch", x, y, z=2.95, supports=["door"])
            else:
                stone("curtain" if x % 8 == 0 else "slit", x, y, 180 if y > 0 else 0)
    for x in [-half_width, half_width]:
        for y in [-18, 18]:
            tower(x, y)
    for x in [door - 4.1, door + 4.1]:
        tower(x, -18.1)
    hall = -4 if ford else 0
    # A player can breach any bay. Only the throne ends the run.
    for side in [-1, 1]:
        for y in [3, 7, 11, 15]:
            stone("slit" if y == 7 else "curtain", hall + side * 10, y, side * 90)
    for x in [-8, -4, 0, 4, 8]:
        stone("curtain", hall + x, 17)
    mouth = 5 if ford else 1
    for x in ([-8, 8] if ford else [-8, -4, 4, 8]):
        stone("slit", hall + x, mouth)
    if ford:
        parts.append(obj("stakegate", hall, mouth, id="hallgate"))
    else:
        stone("gate", hall, mouth, id="hallgate")
    stone("arch", hall, mouth, z=2.95, supports=["hallgate"])
    if ford:
        for y in [-15, -11.2, -7.4]:
            stone("runner", door, y)
        for x in [3.3, -0.5, -3.9]:
            stone("runner", x, -7.4, 90)
        for y in [-4.3, -0.5, 3.3, 7.1, 10.9]:
            stone("runner", hall, y)
    else:
        for y in [-15.4, -11.6, -7.8, -4, -0.2, 3.6, 7.4, 11.2]:
            stone("runner", hall, y)
    stone("throne", hall, 12)
    for s in [-1, 1]:
        stone("standard", hall + s * 3.8, 13.8)
        stone("standard", door + s * 6, -15)
        for y in [3.5, 10.8]:
            parts.append(obj("brazier", hall + s * 4.9, y))
        parts += [
            obj("feast_table", s * 12, -4, 90),
            obj("candle_tree", hall + s * 5.7, 14),
            obj("royal_plate", s * 12, 0),
        ]
    return kit("Heron Hall" if ford else "Golden Sheaf Keep", parts)


def build_kits():
    kits = {}

    def put(key, name, rows):
        kits[key] = kit(name, rows)

    put(
        "pumpkin_patch",
        "Pumpkin patch",
        repeat("pumpkins", 3, 3, 2.5, 2.6) + [obj("scarecrow", 3.5, 3.8)],
    )
    put("flax_meadow", "Flax beds", repeat("flax", 4, 3, 2.1, 2.3))
    put(
        "stook_yard",
        "Cut barley field",
        repeat("stooks", 3, 3, 2.8, 3.5) + [obj("hand_sledge", 4, -3)],
    )
    put(
        "perry_plot",
        "Espalier pears",
        repeat("pear_frame", 3, 2, 3.6, 4.5) + [obj("crate", 3.7, 0)],
    )
    put(
        "press_yard",
        "Cider press yard",
        [
            ("cider_press", 0, 0),
            ("barrel", 2, 1),
            ("barrel", 3.4, 0.5),
            ("apple_cart", -3, 2),
            ("crate", 1, -2),
        ],
    )
    put(
        "tithe_exchange",
        "Tithe exchange",
        [
            ("tithe_stall", -2, 0),
            ("balance", 1.7, -1),
            ("pay_chest", 2, 1.5),
            ("sacks", -2, 2),
            ("bailiff", 3, 2.8),
        ],
    )
    put(
        "barley_yard",
        "Barley threshers",
        [
            ("winnower", -2, 1),
            ("barley_bin", 1, -0.5),
            ("stooks", -3, -2),
            ("sacks", 3, 1.5),
            ("farmer", 1.2, 3.5),
        ],
    )
    put(
        "post_mill",
        "Barley post mill",
        [
            obj("windmill_body", 0, 0, id="body"),
            obj("windmill_sails", 0, -1.5, z=2.8, supports=["body"]),
            ("barley_bin", 3, 1),
            ("hand_sledge", -3, 0),
        ],
    )
    put(
        "pig_fold",
        "Orchard pig fold",
        [obj("wattle", x, y) for x in [-2, 2] for y in [-4, 4]]
        + [obj("fence", x, y, 90) for x in [-4, 4] for y in [-2, 2]]
        + [("pig", -1.5, 1), ("pig", 1.2, -1, 90), ("trough", -2, -2, 90)],
    )
    put(
        "reed_bank",
        "Reed bed and lilies",
        [
            ("bullrush", -2, 0),
            ("bullrush", 0.5, 0.6),
            ("lilies", 2.6, 1.6),
            ("lilies", -1, 2.5),
            ("mooring", 2, -1.5),
        ],
    )
    put(
        "goose_bank",
        "Willow goose pasture",
        [
            ("pollard", -3, 2),
            ("goose", 0.8, 0.4),
            ("goose", 2, 1.8, 90),
            ("goose", -1, -1, 270),
            ("trough", 3, -2),
        ],
    )
    put(
        "boat_yard",
        "Ferryman’s landing",
        [
            ("jetty", 0, 0),
            ("skiff", 2.7, 0, 180),
            ("mooring", -1.7, -2),
            ("boat_shelter", -4, -1),
            ("eel_pot", -2.2, 2.6),
            ("ferryman", -1, -3),
        ],
    )
    put(
        "drying_yard",
        "Fish drying yard",
        [
            ("fish_rack", -2, 0),
            ("net_frame", 1, 1),
            ("eel_pot", 2.6, -1.4),
            ("hemp_rack", -2.7, -3),
            ("reed_archer", 4, 3),
        ],
    )
    put(
        "fish_quay",
        "Ferry fish market",
        [
            ("fish_stall", -2, 0),
            ("fish_stall", 2, 1),
            ("balance", 0, -1.8),
            ("pay_chest", 2.7, 2.8),
            ("ferryman", -2, -2.6),
        ],
    )
    put(
        "fullery",
        "Dyer’s fullery",
        [
            ("dye_vats", -1, 0),
            ("hemp_rack", 2.1, 2.5),
            ("net_frame", -3, 2.6),
            ("barrel", 1.6, -2),
            ("cordwood", -3, -2),
        ],
    )
    wheelhouse = [
        obj("mill_axle_wall", 0, 0.95, id="wheelwall"),
        obj("wheel_mill", 0, 0, supports=["wheelwall"]),
        obj("house_doors", 0, 8.95, 180, id="back"),
        obj("mill_roof", 0, 4.95, z=3.25, supports=["wheelwall", "back"]),
    ]
    for side in [-1, 1]:
        for bay, y in enumerate([2.95, 6.95]):
            wheelhouse.append(
                obj(
                    "house_window" if bay == 0 else "house_wall",
                    side * 2,
                    y,
                    90 * side,
                    id=f"s{side}_{bay}",
                )
            )
        wheelhouse.append(
            obj(
                "house_gable",
                side * 2,
                4.95,
                90 * side,
                z=3.25,
                supports=[f"s{side}_0", f"s{side}_1"],
            )
        )
    put(
        "water_mill",
        "Mill wheelhouse",
        wheelhouse
        + [
            ("millstones", 3, -0.5),
            ("sluice", -3, 1.4),
            ("mill_chute", -2.9, -0.3),
            ("barley_bin", 2.9, 3),
            ("winnower", 5, 2.6),
            ("sacks", 0.5, 4),
        ],
    )
    for prefix, archer in [("tithe", "reeve"), ("ford", "reed_archer")]:
        put(
            prefix + "_watch",
            "Sheaf bow tower" if prefix == "tithe" else "Heron bow tower",
            [
                obj("lookout", 0, 0, id="deck"),
                obj(archer, 0, 0, z=2.9, supports=["deck"]),
                obj("lookout_roof", 0, 0, z=2.75, supports=["deck"]),
                ("watch_bell", 2.3, -1.5),
            ],
        )
        put(
            prefix + "_post",
            "Sheaf toll post" if prefix == "tithe" else "Heron toll post",
            [
                ("stakewall", -4, 0),
                ("stakegate", 0, 0),
                ("stakewall", 4, 0),
                (prefix + "_standard", -6, 1),
                ("pavise", 6.8, 1.1),
                ("pay_chest", -4.7, 2.9),
                ("bailiff" if prefix == "tithe" else "river_ward", 3, 3),
            ],
        )
        kits[prefix + "_keep"] = castle(prefix == "ford")
    return kits


def build_valley(land):
    ford = land == "harebell"
    route = ROUTES[land]
    stages = STAGES[land]
    prefix = "ford" if ford else "tithe"
    rng = random.Random(1007 if ford else 3219)
    items = []
    fields = []
    patches = []
    roads = [dict(points=route, width=8.4, kind="road")]

    def add(k, x, y, r=0):
        items.append(obj(k, x, y, r))

    def at(y):
        for (x1, y1), (x2, y2) in zip(route, route[1:]):
            if y1 <= y <= y2:
                return x1 + (x2 - x1) * (y - y1) / (y2 - y1)
        return route[-1][0]

    def lane(k, y, offset=0, r=0):
        add(k, at(y) + offset, y, r)

    def strip(k, y, start, count):
        for i in range(count):
            lane(k, y, start + 4 * i)

    def plot(k, x, y):
        add(k, x, y)
        fields.append(dict(x=x, y=y, w=12, h=12, r=0))

    def yard(y, off, w, h, tint=(142, 129, 109)):
        patches.append(dict(x=at(y) + off, y=y, w=w, h=h, tint=tint))

    # Each branch has two junctions and its own field or trading yard to raid.
    for y0, y1, side in [
        (24, 91, 1),
        (82, 128, -1),
        (155, 239, -1),
        (206, 262, 1),
        (288, 360, 1),
        (355, 397, -1),
        (419, 485, -1),
        (470, 530, 1),
        (556, 610, -1),
    ]:
        m = (y0 + y1) / 2
        pts = [
            [round(at(y0), 1), y0],
            [round(min(91, max(11, at(m - 9) + side * 16)), 1), m - 9],
            [round(min(91, max(11, at(m + 8) + side * 22)), 1), m + 8],
            [round(at(y1), 1), y1],
        ]
        roads.append(dict(points=pts, width=4.5, kind="cart"))
    water = (
        [
            dict(base=173, slope=0.055, wave=2.8, phase=28, bridges=[68, 21], ford=45),
            dict(base=449, slope=0.11, wave=3, phase=12, bridges=[58, 87], ford=35),
        ]
        if ford
        else [dict(base=237, slope=0.09, wave=2.4, phase=20, bridges=[58, 25], ford=77)]
    )
    # Player sees the stage's landmarks from the main road and finds a different reward off it.
    districts = (
        [
            [
                (19, "goose_bank", -9),
                (22, "flax_meadow", 9),
                (36, "house", -13),
                (48, "pen", 12),
                (59, "goose_bank", -6),
                (69, "hand_sledge", 3),
                (83, "barn", -13),
                (97, "reed_bank", 9),
                (111, "goose_bank", 13),
                (126, "boat_yard", -10),
            ],
            [
                (153, "reed_bank", -8),
                (167, "water_mill", 10),
                (177, "boat_yard", 10),
                (189, "fullery", -10),
                (202, "house", 11),
                (216, "water_mill", -13),
                (229, "stook_yard", 7),
                (245, "barley_yard", -9),
                (258, "granary", 12),
                (268, "hand_sledge", -4),
            ],
            [
                (289, "drying_yard", -8),
                (302, "boat_yard", 9),
                (315, "fish_quay", -8),
                (326, "fullery", 9),
                (337, "fish_quay", 10),
                (349, "reed_bank", -10),
                (365, "boat_yard", 9),
                (378, "drying_yard", -9),
                (393, "house", 11),
            ],
            [
                (417, "fullery", -10),
                (432, "ford_watch", 11),
                (442, "sluice", -6),
                (451, "water_mill", 9),
                (466, "ford_watch", -9),
                (481, "drying_yard", 8),
                (496, "ford_post", -12),
                (509, "ford_watch", 8),
                (525, "dye_vats", -5),
            ],
            [
                (553, "ford_watch", -10),
                (565, "house", 12),
                (579, "ford_post", 11),
                (592, "boat_yard", -13),
                (602, "ford_watch", 9),
                (614, "pavise", -5),
            ],
        ]
        if ford
        else [
            [
                (17, "perry_plot", 9),
                (22, "stook_yard", -9),
                (34, "house", -13),
                (46, "barn", 12),
                (54, "pumpkin_patch", -9),
                (67, "pig_fold", 11),
                (80, "barley_yard", -7),
                (94, "post_mill", 9),
                (108, "stook_yard", -10),
                (121, "granary", 13),
            ],
            [
                (148, "press_yard", -8),
                (162, "perry_plot", 8),
                (174, "tithe_exchange", -8),
                (188, "orchard", 11),
                (199, "press_yard", -9),
                (212, "pig_fold", 10),
                (226, "house", -13),
                (248, "tithe_exchange", 8),
                (258, "barley_yard", -10),
            ],
            [
                (278, "post_mill", -9),
                (292, "barley_yard", 8),
                (306, "tithe_exchange", -9),
                (318, "granary", 10),
                (334, "tithe_watch", -10),
                (347, "barn", 13),
                (365, "tithe_post", -12),
                (380, "barley_yard", 10),
                (390, "granary", -11),
            ],
            [
                (410, "tithe_watch", -11),
                (425, "tithe_exchange", 9),
                (440, "tithe_watch", 10),
                (454, "granary", -13),
                (468, "tithe_post", 12),
                (486, "tithe_watch", -9),
                (500, "pay_chest", 6),
                (516, "tithe_watch", 10),
            ],
            [
                (548, "tithe_watch", -10),
                (560, "barn", 13),
                (575, "tithe_exchange", -9),
                (587, "tithe_watch", 11),
                (599, "granary", -13),
                (613, "pavise", 6),
            ],
        ]
    )
    for stage in districts:
        for y, k, off in stage:
            lane(k, y, off)
    # Wide margins can be driven as freely as the road; farm compounds, meadows and orchards fill them.
    for y in range(24, 615, 22):
        for side in (-1, 1):
            x = round(min(93, max(9, at(y) + side * rng.uniform(26, 34))), 1)
            landuse = (
                ["flax_meadow", "goose_bank", "kitchenbed", "perry_plot", "reed_bank", "stook_yard"]
                if ford
                else [
                    "wheatbed",
                    "pumpkin_patch",
                    "orchard",
                    "perry_plot",
                    "stook_yard",
                    "kitchenbed",
                ]
            )
            k = rng.choice(landuse)
            if k in ("goose_bank", "reed_bank", "orchard", "perry_plot"):
                add(k, x, y)
            else:
                plot(k, x, y)
    for y in range(20, 620, 13):
        x = at(y) + rng.choice([-1, 1]) * rng.uniform(5.3, 9)
        for j in range(4):
            add(
                "foxglove" if (j + int(ford)) % 3 else "daisies",
                x + rng.uniform(-1.6, 1.6),
                y + rng.uniform(-1.5, 1.5),
            )
    for stream in water:
        for x in range(7, 99, 11):
            if all(abs(x - b) > 6 for b in [*stream["bridges"], stream["ford"]]):
                add("reed_bank" if ford else "pollard", x, river(x, stream) - 3.5)
        for bx in stream["bridges"]:
            for side in [-1, 1]:
                for d in [-2, 2]:
                    add("fence", bx + side * 3.85, river(bx, stream) + d, 90)
    # Intentional graduated contact on the carriage line. Flanking sections are alternatives.
    for y, k in [
        (32, "wattle" if ford else "fence"),
        (68, "sacks" if ford else "crate"),
        (96, "chest"),
        (157, "gate"),
        (207, "barrel"),
        (246, "pay_chest"),
        (301, "stakegate"),
        (349, "roadblock"),
        (378, "pay_chest"),
        (425, "stakegate"),
        (502 if ford else 478, prefix + "_gate"),
        (511, "pavise"),
        (563, "stakegate"),
        (597, prefix + "_gate"),
    ]:
        # Keep the collection chest clear of the south bridge rail on the tithe road.
        lane(k, y, -5 if not ford and y == 246 else 0)
        if k in ("wattle", "fence", "gate", "stakegate", prefix + "_gate"):
            side = "fence" if y < 270 else "stakewall" if y < 460 else prefix + "_curtain"
            for off in [-8, -4, 4, 8]:
                lane("wattle" if ford and y == 502 and off == -4 else side, y, off)
    for y in [44, 94, 140, 188, 227, 282, 333, 371, 418, 454, 492, 527, 553, 586]:
        lane(
            (
                "ferryman"
                if ford and y < 300
                else "farmer" if y < 270 else "river_ward" if ford else "bailiff"
            ),
            y,
            4 if y % 3 else -5,
        )
    for i, y in enumerate([259, 325, 361, 435, 471, 503, 555, 589, 613, 636, 650]):
        if y < 625:
            lane("reed_archer" if ford else "reeve", y, (-1) ** i * (7 if y > 400 else 8.8))
    for y, offset, boon in [
        (46, -1, "haste"),
        (117, 3, "ward"),
        (168, -1, "haste"),
        (232, 1, "might"),
        (291, 1, "might"),
        (360, -2, "haste"),
        (414, -1, "ward"),
        (469, 1, "might"),
        (508, 1, "haste"),
        (552, 2, "ward"),
        (606, 0, "might"),
    ]:
        lane("boon_" + boon, y, offset)
    if ford:
        for y in [24, 105, 191, 283, 515]:
            lane("pay_chest", y, 6.0 if y == 191 else 1.2)
    for y, off in [(40, 5), (119, -5), (185, -4), (317, 5), (436, -6), (520, 5), (579, -4)]:
        lane("pay_chest", y, off)
    for y in [308, 355, 429, 502 if ford else 478, 512, 599]:
        yard(y, 0, 25, 7)
    cx, cy = (50, 644) if ford else (53, 644)
    add(prefix + "_keep", cx, cy)
    patches.append(
        dict(
            x=cx,
            y=cy,
            w=41.5 if ford else 37.5,
            h=38.5,
            tint=[117, 129, 128] if ford else [159, 142, 116],
        )
    )
    for s in [-1, 1]:
        add("reed_archer" if ford else "reeve", cx + s * 10, cy - 8)
        add("river_ward" if ford else "bailiff", cx + s * 5, cy + 5)
    cs = [dict(name=n, tip=t, seconds=sec, target=[x, y]) for n, t, sec, x, y in stages]
    defences = [
        ("wattle" if ford else "fence", "gate", "fence"),
        ("stakewall", "gate", "wattle" if ford else "fence"),
        ("stone", "stakegate", "stakewall"),
        (prefix + "_curtain", prefix + "_gate", prefix + "_slit"),
    ]
    for stage, (wall, gate, alternate), wing in zip(
        cs, defences, ("fence", "fence", "stakegate", "stakegate")
    ):
        x = stage["target"][0]
        stage["barrier"] = dict(
            wall=wall, gate=gate, alternate=alternate, gate_wing=wing, gates=[x - 28, x, x + 28]
        )
    camp = dict(
        id=land,
        stages=cs,
        throne=prefix + "_throne",
        reward="Silver Horseshoe" if ford else "Golden Apple",
        trophy="silver_horseshoe" if ford else "golden_apple",
        power="Modest" if ford else "Weak",
        description=(
            "Harebell’s fertile pastures give way to millstreams and the old ferry road beneath Heron Hall."
            if ford
            else "Beyond the barley fields and cider presses, the Queen’s tithe waits behind the gates of Golden Sheaf Keep."
        ),
        house=prefix,
    )
    data = dict(
        name="Harebell Ford" if ford else "The Crown Tithe",
        width=102,
        length=680,
        seconds=cs[0]["seconds"],
        spawn=[55 if ford else 48, 10],
        finish=[*cs[-1]["target"], 4],
        districts=[[0, cs[0]["name"]]],
        roads=roads,
        fields=fields,
        ground_patches=patches,
        streams=water,
        grass=[103, 139, 94] if ford else [133, 149, 80],
        road_tint=[171, 158, 128] if ford else [198, 167, 111],
        placements=items,
        terrain=land,
        campaign=camp,
    )
    return data


if __name__ == "__main__":
    kits = read_json(ASSETS / "prefabs.json")
    kits.update(build_kits())
    write_json(ASSETS / "prefabs.json", kits)
    for key in ROUTES:
        data = build_valley(key)
        write_json(ROOT / "maps" / f"{key}.json", data)
        print(key, len(data["placements"]))
