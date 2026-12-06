"""Seeded valley construction. All coordinates are in the same metres as the driving model."""
from bisect import bisect_right
from dataclasses import dataclass
from typing import NamedTuple
import math
import random

from .campaign import barrier_layout
from .defence_sets import SETS
from .terrain import curve, segment_distance

WIDTH, SPAN = 112, 160
THEMES = ("crown", "harebell", "briar", "iron", "ember", "blackthorn")
class Country(NamedTuple):
    crops: str
    trades: str
    market: str
    store: str
    watch: str
    keep: str
    guard: str
    bow: str
    grass: tuple
    road: tuple
    soil: tuple


COUNTRY = {
    "crown": Country(
        'wheatbed orchard pumpkin_patch', 'press_yard post_mill stook_yard', 'tithe_exchange',
        'granary', 'tithe_watch', 'tithe', 'bailiff', 'archer',
        (133, 149, 80), (198, 167, 111), (123, 96, 57),
    ),
    "harebell": Country(
        'flax_meadow goose_bank barley_yard', 'boat_yard water_mill drying_yard', 'fish_quay',
        'granary', 'ford_watch', 'ford', 'river_ward', 'reed_archer',
        (103, 139, 94), (171, 158, 128), (118, 99, 69),
    ),
    "briar": Country(
        'briar_beds briar_grove perry_plot', 'briar_works briar_hall', 'briar_market',
        'briar_stores', 'briar_watch', 'briar', 'briar_warden', 'briar_bow',
        (103, 135, 85), (174, 151, 111), (106, 92, 66),
    ),
    "iron": Country(
        'iron_beds iron_grove barley_yard', 'iron_works iron_hall', 'iron_market',
        'iron_stores', 'iron_watch', 'iron', 'iron_warden', 'iron_bow',
        (113, 131, 117), (162, 158, 143), (113, 103, 87),
    ),
    "ember": Country(
        'ember_beds ember_grove flax_meadow', 'ember_works ember_hall', 'ember_market',
        'ember_stores', 'ember_watch', 'ember', 'ember_warden', 'ember_bow',
        (153, 144, 89), (198, 142, 98), (153, 101, 72),
    ),
    "blackthorn": Country(
        'blackthorn_beds blackthorn_grove perry_plot', 'blackthorn_works blackthorn_hall', 'blackthorn_market',
        'blackthorn_stores', 'blackthorn_watch', 'blackthorn', 'blackthorn_warden', 'blackthorn_bow',
        (160, 164, 160), (169, 163, 156), (126, 118, 123),
    ),
}
NAMES = {
    "crown": ("Sheaf", "Perry", "Barley"), "harebell": ("Heron", "Reed", "Willow"),
    "briar": ("Hartwood", "Beech", "Briar"), "iron": ("Iron", "Collier’s", "Anvil"),
    "ember": ("Cinder", "Ember", "Copper"), "blackthorn": ("Sable", "Rime", "Winterthorn"),
}
FORMS = ("Crofts", "Exchange", "Toll", "Citadel")
POWER_TYPES = ("haste", "might", "ward", "breach", "blast", "rapid")
FITTINGS = ("head", "shaft", "bearers", "riders")


def dice(seed, index, salt):
    return random.Random(f"{seed}/{index}/{salt}")


def seam(seed, index):
    return dice(seed, index, "pass").randint(43, 69)


def theme_at(seed, n):
    # A shuffled bag visits all six countries every circuit. Open on familiar farms.
    bag = list(THEMES)
    if n < 6:
        rest = bag[1:]
        dice(seed, 0, "countries").shuffle(rest)
        return (["crown"] + rest)[n]
    dice(seed, n // 6, "countries").shuffle(bag)
    return bag[n % 6]


@dataclass
class Token:
    kind: str
    x: float
    y: float


def plan(seed, n):
    rng = dice(seed, n, "village")
    theme = theme_at(seed, n)
    beds, works, market, store, watch, family, guard, bow, grass, road, soil = COUNTRY[theme]
    district = 3 if n % 4 == 3 else (0 if n == 0 else rng.choice((0, 1, 2, 1)))
    if n >= 20 and (n % 4 == 1 or (n >= 40 and n % 4 == 2)):
        district = 3
    fort = district == 3
    side = rng.choice((-1, 1))
    pocket = 34 if side < 0 else WIDTH - 34
    start, end = seam(seed, n), seam(seed, n + 1)
    mid = (WIDTH - pocket) if fort else 56 - side * rng.uniform(8, 18)
    offset = n * SPAN
    swing = rng.uniform(-4, 4) if fort else rng.uniform(-12, 12)
    early_bend, late_bend = rng.randint(26, 35), rng.randint(123, 134)
    road_points = [(start, 0), (start, 8), ((start + mid) / 2, early_bend),
                   (mid, 53), (mid + swing, rng.randint(72, 88)), (mid, 105),
                   ((mid + end) / 2, late_bend), (end, 148), (end, SPAN)]
    if fort:
        # The approach and the exit stay outside even Winterthorn's 60 m rear curtain.
        half_keep = {"briar": 18, "iron": 22, "ember": 26, "blackthorn": 30}.get(family, 20)
        safe = pocket - side * (half_keep + 9)
        road_points = [(start, 0), (start, 6), ((start + safe) / 2, 18), (safe, 30), (mid, 51),
                       (mid + swing, 79), (mid, 110), (safe, 133), ((safe + end) / 2, 144), (end, 153), (end, SPAN)]
    main = curve(road_points)
    ys = [y for _, y in main]

    def lane(y):
        i = max(0, min(len(main) - 2, bisect_right(ys, y) - 1))
        a, b = main[i:i + 2]
        return a[0] + (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1])

    roads, fields, patches, pieces, tokens, hidden, water = [], [], [], [], [], [], []
    reserved = []

    def place(key, x, y, facing=0):
        pieces.append(dict(piece=key, x=round(x, 3), y=round(offset + y, 3), r=facing))
        return len(pieces) - 1

    def track(points, w, kind):
        roads.append(dict(width=w, kind=kind, points=[(x, y + offset) for x, y in points]))

    def patch(x, y, w, h):
        patches.append(dict(x=x, y=offset + y, w=w, h=h, tint=(140, 132, 116)))

    def pickup(kind, x, y):
        tokens.append(Token(kind, x, offset + y))

    def room(x, y, w, h):
        # Reserve whole farm plots, castle baileys and laneside buildings before filling gaps.
        if x - w < 1 or x + w > WIDTH - 1 or y - h < 2 or y + h > SPAN - 8:
            return False
        if any(abs(lane(sy) - x) < w + 3.25 for sy in (y - h, y, y + h)):
            return False
        if any(abs(x - a) < w + c and abs(y - b) < h + d for a, b, c, d in reserved):
            return False
        reserved.append((x, y, w, h))
        return True

    track(([(start, -46)] if n == 0 else []) + road_points, 7.7, "road")
    branch_x = pocket if fort else max(14, min(WIDTH - 14, mid + side * rng.uniform(25, 32)))
    fork = rng.randint(21, 29)
    join = rng.randint(125, 136)
    branch = [(lane(fork), fork), ((lane(fork) + branch_x) / 2, fork + 12), (branch_x, 49),
              (branch_x, 94), ((lane(join) + branch_x) / 2, join - 15), (lane(join), join)]
    if fort:
        # These are the doorways in the six existing keep prefabs, from gatehouse to dais.
        passages = {
            "tithe": [(0, 52), (0, 71), (0, 82)], "ford": [(6, 52), (-2, 69), (-4, 82)],
            "briar": [(0, 30), (4, 58), (4, 71)], "iron": [(-8, 30), (4, 54), (0, 76), (0, 86)],
            "ember": [(8, 30), (8, 50), (-4, 70), (0, 92), (0, 103)],
            "blackthorn": [(-8, 30), (4, 54), (-4, 78), (4, 98), (4, 108)],
        }
        doors = [(pocket + dx, y) for dx, y in passages[family]]
        gx, gy = doors[0]
        fork = 8 if gy == 30 else 21
        back_exit = {"tithe": 92, "ford": 92, "briar": 85, "iron": 109, "ember": 125, "blackthorn": 133}[family]
        branch = [(lane(fork), fork), ((lane(fork) + gx) / 2, (fork + gy - 7) / 2),
                (gx, gy - 7), *doors, (pocket, back_exit),
                ((pocket + end) / 2, (back_exit + 150) / 2), (end, 150)]
        side_prize = (gx, gy - 7)
    else:
        side_prize = (branch_x, 57)
    track(branch, 5.6 if fort else 4.8, "byway")
    if district in (1, 2):
        track([(lane(69), 69), (mid - side * 13, 75), (mid - side * 25, 83), (lane(111), 111)], 3.6, "lane")

    place("sign", lane(fork) + side * 5.7, fork - 3)
    if fort:
        # All six campaign keeps have different footprints and interior floor plans.
        tall = family not in ("tithe", "ford")
        anchor = 30 if tall else 70
        depth = {"briar": 52, "iron": 76, "ember": 92, "blackthorn": 100}.get(family, 36)
        w = {"briar": 42, "iron": 50, "ember": 58, "blackthorn": 66}.get(family, 45)
        center_y = anchor + depth / 2 if tall else anchor
        reserved.append((pocket, center_y, w / 2 + 1, depth / 2 + 4))
        patch(pocket, center_y, w, depth + 3)
        place(family + "_keep", pocket, anchor)
        court = anchor + (depth * .70 if tall else 6)
        for j in range(min(4, 2 + n // 5)):
            place("pay_chest", pocket - 6 + j * 3.1, court)
            pickup("treasure", pocket - 5 + j * 3.1, court + 2.2)
        for j in range(2 + min(6, n // 3)):
            place(bow if j % 2 else guard, pocket + (-1) ** j * (4 + 2 * (j // 2)), center_y - 3 + j)
    elif district == 2 or (district == 1 and n >= 6):
        # Palisaded toll yard with a real opening and valuables behind the second gate.
        x, y = branch_x, 75
        reserved.append((x, y, 12, 15))
        patch(x, y, 20, 25)
        pal = "stakewall" if n < 5 else (family + "_curtain" if family in ("tithe", "ford") else family + "_wall")
        for dy in (-12, 12):
            for dx in (-8, -4, 0, 4, 8):
                place("stakegate" if dx == 0 else pal, x + dx, y + dy)
        for dx in (-10, 10):
            for dy in (-10, -6, -2, 2, 6, 10):
                place(pal, x + dx, y + dy, 90)
        place(market, x - 2, y - 3)
        for dx in (-4, 1, 5):
            place("pay_chest", x + dx, y + 5)
            pickup("treasure", x + dx, y + 7.2)
        place(theme+"_sentry_gallery" if n >= 3 else watch, x + 7, y + 7)
        place(SETS[theme].trap, x-6, y-7)
        place(SETS[theme].screen, x+5, y+1)
        place(bow, x - 6, y - 3.5)

    elif district == 1:
        x, y = branch_x, 75
        reserved.append((x, y, 13, 13))
        patch(x, y, 23, 23)
        place(market, x - 6, y - 5)
        place(rng.choice(works.split()), x + 6, y + 5)
        place("pay_chest", x + 3.8, y - 4)
        place("banner", x - 9, y - 11)
        place("banner", x + 9, y - 11)
        for dx in (-8, -4, 4, 8):
            place("wattle", x + dx, y + 12)
        place(guard, x - 3, y + 2)

    # A destructible coffer sits inside the storage building. Its contents do not exist
    # in the pickup list until that specific physical object has been broken.
    for y in (25, 112, 46, 130):
        x = lane(y) - side * 16
        if not room(x, y, 8, 6):
            continue
        building = ("barn" if n == 0 else rng.choice(("barn", "granary", store)))
        if building == store and store not in ("barn", "granary"):
            # Regional stores supply the stock. A modular timber shell encloses the depot.
            place("barn", x, y)
            regional_goods = {"briar": "briar_hoops", "iron": "iron_orecart",
                              "ember": "ember_jars", "blackthorn": "blackthorn_relic"}
            place(regional_goods[theme], x + 3.8, y + 1.8)
        else:
            place(building, x, y)
        host = place("pay_chest", x - 1.6, y + 0.4)
        hidden.append((host, rng.choice(FITTINGS)))
        track([(lane(y - 6), y - 6), (x, y - 4)], 3.3, "lane")
        break

    # Reserve the defenders' footprints before farms fill the verges. The main
    # road always has a ram-width safe line. Defended shortcuts can be riskier.
    defence = SETS[theme]
    patrol = dice(seed, n, "garrison")
    def verge(key, y, preferred_side, width, depth, setback):
        for dy in (0, -4, 5, -8, 9):
            sy = y + dy
            for flank in (preferred_side, -preferred_side):
                for extra in (0, 3, 6):
                    x = lane(sy) + flank*(setback+extra)
                    if min(segment_distance(x, sy, *a, *b) for a, b in zip(main, main[1:])
                           if min(a[1], b[1])-16 <= sy <= max(a[1], b[1])+16) < width+3.1:
                        continue
                    if room(x, sy, width, depth):
                        place(key, x, sy)
                        return

    sign = patrol.choice((-1, 1))
    verge(defence.trap, patrol.randrange(49, 69), sign, 2.7, 2.2, 8)
    if n >= 1:
        verge(theme+"_sentry_gallery", patrol.randrange(78, 96), -sign, 2.7, 2.6, 11)
    if n >= 2:
        verge(defence.trap, patrol.randrange(108, 124), -sign, 2.7, 2.2, 8)
    if n >= 5:
        verge(theme+"_road_picket", patrol.randrange(35, 47), -sign, 3.8, 2.3, 9)
    if n >= 8:
        verge(defence.trap, 145, sign, 2.7, 2.2, 8)

    tar = []
    if n >= 20:
        siege = dice(seed, n, "outer works")
        tier = 1 + (n - 20) // 10
        # Stagger the pools along opposite shoulders. The far wheel track stays open.
        for j, y in enumerate((38, 89, 118)[:min(3, tier)]):
            rx, ry = siege.uniform(3.7, 4.4), siege.uniform(2.6, 3.4)
            flank = side if j % 2 == 0 else -side
            x = lane(y) + flank * 3.9
            tar.append((x, offset + y, rx, ry))
            place("barrel", x + flank * (rx + 1), y + .8)
            reserved.append((x, y, rx, ry))
        # Small fortified gun yards watch the cart road between the castle detours.
        wall = family + ("_curtain" if family in ("tithe", "ford") else "_wall")
        built = 0
        for y in (62, 105, 31, 125, 45):
            if built >= min(3, tier):
                break
            for flank in (-side, side):
                x = lane(y) + flank * 17
                if not room(x, y, 8, 7):
                    continue
                patch(x, y, 14, 12)
                for dx in (-4, 4):
                    place(wall, x + dx, y - 5)
                    place(wall, x + dx, y + 5)
                place(wall, x, y + 5)
                for dx in (-6, 6):
                    for dy in (-2, 2):
                        place(wall, x + dx, y + dy, 90)
                place(theme + "_sentry_gallery", x + flank * 3, y + 1)
                place(defence.melee, x, y - 4)
                place("pay_chest", x - flank * 2, y + 2)
                place(defence.trap, x + flank * 4, y - 7)
                built += 1
                break

    # Each settlement has a purpose: plots grow into workshops and then a trading street.
    for row, base_y in enumerate((13, 34, 55, 78, 101, 122, 141)):
        y = base_y + rng.randint(-3, 3)
        for sign in (side, -side):
            first = lane(y) + sign * rng.uniform(10, 15)
            for band, x in enumerate((first, first + sign * rng.uniform(16, 23))):
                if not room(x, y, 8, 7):
                    continue
                if abs(x - branch_x) < 6 and 39 < y < 104:
                    reserved.pop()
                    continue
                if row in (0, 1) or band or (district == 0 and row % 2 == 0):
                    key = rng.choice(beds.split())
                    place(key, x, y, rng.choice((0, 180)))
                    fields.append(dict(x=x, y=offset + y, w=14, h=11, r=0))
                    for dx in (-4, 0, 4):
                        place("wattle" if n % 2 else "fence", x + dx, y - 6)
                else:
                    key = rng.choice(works.split() + [market, "house", store])
                    place(key, x, y, rng.choice((0, 180)))
                    if key in works.split() or key == market:
                        patch(x, y, 13, 10)
                    place(rng.choice(("barrel", "crate", "hay", "apple_cart")), x + sign * 6, y - 4)
                if row % 2 == 0 and not band:
                    place("farmer" if n < 2 else guard, x - sign * 5, y - 4)
    if theme == "harebell":
        water.append(dict(base=offset + 136, slope=0, wave=1.1, phase=7,
                          bridges=[lane(136)], ford=max(7, min(WIDTH - 7, lane(136) + side * 23))))
    for j in range(2 + min(23, n * 2) + min(20, max(0, n - 19) // 2)):
        y = rng.uniform(32, 141)
        x = max(4, min(WIDTH - 4, lane(y) + rng.choice((-1, 1)) * rng.uniform(4.5, 8)))
        ranged = j % max(2, 4-min(2,n//4)) == 1
        if ranged:
            unit = defence.ranged if (j == 1 or patrol.random() < .46) else bow
        else:
            unit = defence.melee if (j == 0 or patrol.random() < .48) else guard
        place(unit, x, y)
    for y in (43, 98, 132):
        place("apple_cart" if y != 98 else "barrel", lane(y) + rng.choice((-1, 1)) * 4.1, y)
    cap = "curtain" if family in ("tithe", "ford") else "wall"
    wall, gate = ("fence", "gate") if n == 0 else ("wattle", "gate") if n == 1 else (
        ("stakewall", "stakegate") if n < 5 else (family + "_" + cap, family + "_gate"))
    checkpoint = {"target": (end, offset + SPAN - 4),
                  "barrier": {"wall": wall, "gate": gate, "gates": [end, end - 28, end + 28]}}
    fence_ids = []
    for key, x, y in barrier_layout(checkpoint, WIDTH, n):
        fence_ids.append(place(key, x, y - offset))
    place("banner", end - 4.5, SPAN - 6)
    place("banner", end + 4.5, SPAN - 6)
    # Rotate offers independently of country. An ordinary run can reach every ability.
    prizes = list(POWER_TYPES)
    dice(seed, n // 3, "powers").shuffle(prizes)
    pickup("riders" if n == 0 else FITTINGS[(n - 1) % 4], lane(18), 18)
    pickup(prizes[(2 * n) % 6], lane(49), 49)
    pickup(prizes[(2 * n + 1) % 6], *side_prize)
    pickup(rng.choice(FITTINGS), lane(113) + side * 2, 113)
    pickup("repair", lane(138), 138)
    supplies = dice(seed, n, "throwing supplies")
    pickup("rock" if n == 0 else supplies.choice(("rock", "rock", "bomb")), lane(11), 11)
    y = supplies.randint(83, 94)
    pickup("rocket" if fort or n % 3 == 1 else "bomb", lane(y), y)
    return dict(width=WIDTH, length=(n + 1) * SPAN, placements=pieces, roads=roads, fields=fields,
                ground_patches=patches, streams=water, grass=grass, road_tint=road, soil_tint=soil,
                theme=theme, name=rng.choice(NAMES[theme]) + " " + FORMS[district], number=n,
                tar=tar, tokens=tokens, hidden=hidden, fence_ids=fence_ids, fort=fort, branch=branch_x)
