"""The summit fitting bench and its medal cabinet. All prices and previews use live game rules."""

from functools import lru_cache
import sqlite3
import pygame as pg
from .common import ASSETS, read_json
from .equipment import ITEMS, PARTS, RANKS, stats
from .render import label, font

PARCHMENT = (247, 231, 194)
CREAM = (225, 214, 187)
BRASS = (218, 179, 107)
RIM = (142, 114, 74)
MUTED = (184, 185, 164)
TEAL = (129, 202, 194)
BLUEBLACK = (31, 47, 49)
OXBLOOD = (78, 39, 43)
DEVICES = read_json(ASSETS / "heraldry.json")
CATEGORIES = ("head", "shaft", "bearers", "riders")
NAMES = {"head": "Head", "shaft": "Shaft", "bearers": "Bearers", "riders": "Riders"}
PART_RECTS = {
    "head": (808, 94, 291, 130),
    "shaft": (420, 545, 322, 103),
    "bearers": (810, 298, 289, 153),
    "riders": (47, 288, 292, 178),
}
BERTH_NAMES = ("Fore", "Middle", "Rear")
CABINET = pg.Rect(47, 489, 292, 153)


@lru_cache(maxsize=55)
def metalplate(w, h, base, accent):
    surf = pg.Surface((w, h), pg.SRCALPHA)
    cut = 8
    pts = [
        (cut, 0),
        (w - cut - 1, 0),
        (w - 1, cut),
        (w - 1, h - cut - 1),
        (w - cut - 1, h - 1),
        (cut, h - 1),
        (0, h - cut - 1),
        (0, cut),
    ]
    pg.draw.polygon(surf, base, pts)
    for j in range(4, h - 4):
        light = round(7 * (1 - j / h) ** 2)
        color = tuple(min(255, n + light) for n in base)
        pg.draw.line(
            surf,
            color,
            (max(3, cut - j, cut - (h - 1 - j)), j),
            (w - 1 - max(3, cut - j, cut - (h - 1 - j)), j),
        )
    pg.draw.polygon(surf, accent, pts, 2)
    pg.draw.line(surf, tuple(min(255, k + 16) for k in base), (9, 4), (w - 10, 4))
    pg.draw.line(surf, (31, 33, 31), (10, h - 5), (w - 11, h - 5))
    for x in (7, w - 8):
        for y in (8, h - 9):
            pg.draw.circle(surf, (51, 45, 37), (x, y), 2)
            pg.draw.circle(surf, accent, (x, y - 1), 1)
    return surf


def plate(dst, r, base=BLUEBLACK, accent=RIM):
    rect = pg.Rect(r)
    dst.blit(metalplate(rect.w, rect.h, base, accent), rect)
    return rect


@lru_cache(maxsize=8)
def recess(w, h):
    panel = pg.Surface((w, h))
    panel.fill((28, 33, 32))
    for y in range(1, h - 1):
        lift = round(7 * (1 - y / h))
        pg.draw.line(panel, (27 + lift, 36 + lift, 34 + lift), (1, y), (w - 2, y))
    pg.draw.rect(panel, (96, 73, 53), (0, 0, w, h), 1, border_radius=3)
    pg.draw.line(panel, (17, 22, 22), (2, 2), (w - 3, 2), 2)
    pg.draw.line(panel, (21, 27, 26), (2, 3), (2, h - 4), 2)
    pg.draw.line(panel, (78, 69, 52), (w - 3, 3), (w - 3, h - 3))
    return panel


def coin(dst, x, y, r=8):
    pg.draw.circle(dst, (79, 53, 32), (x, y + 1), r + 1)
    pg.draw.circle(dst, (223, 169, 73), (x, y), r)
    pg.draw.circle(dst, (250, 217, 136), (x, y), max(2, r - 2), 1)
    pg.draw.line(dst, (133, 83, 39), (x - 1, y - r // 2), (x - 1, y + r // 2), 2)


def keycap(dst, x, y, letter):
    r = pg.Rect(x, y, 21, 19)
    pg.draw.rect(dst, (54, 54, 47), r, border_radius=3)
    pg.draw.rect(dst, (129, 121, 92), r, 1, border_radius=3)
    label(dst, letter, (r.centerx, y + 1), 12, CREAM, align="center")


def control(app, r, text, fn, active=True, primary=False):
    dst = app.canvas
    r = pg.Rect(r)
    if not active:
        fill, edge, ink = (60, 59, 52), (97, 94, 79), MUTED
    elif primary:
        fill, edge, ink = (218, 182, 114), BRASS, (38, 40, 35)
    else:
        fill, edge, ink = (56, 77, 73), (123, 130, 109), PARCHMENT
    pg.draw.rect(dst, fill, r, border_radius=4)
    pg.draw.rect(dst, edge, r, 1, border_radius=4)
    label(dst, text, (r.centerx, r.centery - 9), 15, ink, align="center")
    if active:
        app.buttons.append((r, fn))
    return r


def measure(dst, text, x, y, size=15, color=CREAM, style="mono", width=999):
    while size > 9 and font(size, style).size(text)[0] > width:
        size -= 1
    label(dst, text, (x, y), size, color, style)


def wrap(dst, text, position, width, size=15, color=CREAM, style="book"):
    x, y = position
    line = ""
    for word in text.split():
        expanded = (line + " " + word).strip()
        if line and font(size, style).size(expanded)[0] > width:
            label(dst, line, (x, y), size, color, style)
            y += font(size, style).get_linesize() + 2
            line = word
        else:
            line = expanded
    if line:
        label(dst, line, (x, y), size, color, style)


def medal(dst, slot, key, tint):
    """Hang the conquered house’s device on its own ribbon."""
    device = DEVICES.get(key)
    if device:
        tint = device["ribbon"]
    r = pg.Rect(slot)
    u = min(r.w / 68, r.h / 94)
    x, y = r.centerx, r.y + round(10 * u)

    def pt(a, b):
        return (round(x + a * u), round(y + b * u))

    def poly(color, arr):
        pg.draw.polygon(dst, color, [pt(a, b) for a, b in arr])

    poly((35, 31, 31), [(-14, 1), (14, 1), (13, 34), (0, 46), (-13, 34)])
    poly(tint, [(-12, 2), (12, 2), (10, 32), (0, 42), (-10, 32)])
    for sx in [-7, 7]:
        pg.draw.line(dst, BRASS, pt(sx, 2), pt(sx * 0.76, 32), max(1, round(2 * u)))
    pg.draw.line(dst, (209, 183, 127), pt(-14, 0), pt(14, 0), max(2, round(4 * u)))
    pg.draw.circle(dst, (137, 110, 66), pt(0, 41), max(2, round(5 * u)), max(1, round(2 * u)))
    face = BRASS if key == "golden_apple" else (188, 202, 202)
    if device:
        face = device["face"]
    pg.draw.circle(dst, (31, 32, 30), pt(1, 61), max(3, round(20 * u)))
    pg.draw.circle(dst, face, pt(0, 59), max(3, round(19 * u)))
    pg.draw.circle(dst, (108, 91, 68), pt(0, 59), max(2, round(16 * u)), max(1, round(2 * u)))
    if device:
        for row, line in enumerate(device["pattern"]):
            for col, bit in enumerate(line):
                if bit == "1":
                    left, top = pt(-10.8 + 2.4 * col, 48.2 + 2.4 * row)
                    right, bottom = pt(-8.4 + 2.4 * col, 50.6 + 2.4 * row)
                    pg.draw.rect(
                        dst, device["ink"], (left, top, max(1, right - left), max(1, bottom - top))
                    )
    elif key == "golden_apple":
        for s in [-1, 1]:
            pg.draw.ellipse(
                dst,
                (149, 84, 49),
                pg.Rect(*pt(-7 + s * 3, 52), max(3, round(14 * u)), max(4, round(17 * u))),
            )
        poly((73, 104, 69), [(0, 52), (3, 46), (10, 46), (6, 51)])
        pg.draw.line(dst, (90, 69, 48), pt(0, 53), pt(-1, 48), max(1, round(2 * u)))
    else:
        path = [(-9, 51), (-10, 58), (-7, 66), (0, 69), (7, 66), (10, 58), (9, 51)]
        pg.draw.lines(dst, (67, 88, 90), False, [pt(a, b) for a, b in path], max(2, round(5 * u)))
        for a, b in [(-8, 57), (-5, 64), (5, 64), (8, 57)]:
            pg.draw.circle(dst, face, pt(a, b), max(1, round(1.2 * u)))


class RamWorkshop:
    def __init__(self):
        self.bench = pg.image.load(str(ASSETS / "workshop/bench.jpg")).convert()
        self.part = "head"
        self.berth = 0
        self.index = 0
        self.focus = 0
        self.pinned = None
        self.hover = None
        self.medal_focus = None

    def open(self):
        self.pinned = self.hover = self.medal_focus = None
        self.focus = 0

    def slot(self):
        return "rider" + str(self.berth + 1) if self.part == "riders" else self.part

    def choose(self, app, part, berth=None):
        self.part = part
        if berth is not None:
            self.berth = berth
        self.index = next(
            i
            for i, row in enumerate(PARTS[part])
            if row["id"] == getattr(app.outfit.loadout, self.slot())
        )
        self.pinned = None
        app.mode = "fitting"
        self.focus = CATEGORIES.index(part)

    def choose_item(self, index):
        self.index = index % len(PARTS[self.part])

    def change_berth(self, app, i):
        self.choose(app, "riders", i % 3)

    def commit(self, app):
        slot = self.slot()
        key = PARTS[self.part][self.index]["id"]
        if key == "trebuchet" and slot != "rider3":
            self.berth = 2
            return
        if key == getattr(app.outfit.loadout, slot):
            return
        try:
            app.outfit = app.treasury.equip(slot, key)
        except (ValueError, sqlite3.Error, OSError) as e:
            app.sync_outfit()
            app.toast(str(e) if isinstance(e, ValueError) else "Could not save this fitting.")
            return
        app.toast("Berth cleared" if key == "empty" else ITEMS[key]["name"] + " fitted")
        app.play_chime("coin")

    def cabinet(self, app):
        self.pinned = None
        self.hover = None
        self.medal_focus = next(
            (k for k in app.valleys if k in app.records and app.records[k].won), None
        )
        app.mode = "cabinet"

    def key(self, app, k, mods=0):
        if app.mode == "keep":
            if k in (pg.K_1, pg.K_2, pg.K_3, pg.K_4):
                self.choose(app, CATEGORIES[k - pg.K_1])
            elif k == pg.K_c:
                self.cabinet(app)
            elif k in (pg.K_TAB, pg.K_RIGHT, pg.K_DOWN, pg.K_LEFT, pg.K_UP):
                self.focus = (
                    self.focus + (-1 if k in (pg.K_LEFT, pg.K_UP) or mods & pg.KMOD_SHIFT else 1)
                ) % 5
            elif k in (pg.K_SPACE, pg.K_RETURN):
                if self.focus == 4:
                    self.cabinet(app)
                else:
                    self.choose(app, CATEGORIES[self.focus])
        elif app.mode == "fitting":
            if k in (pg.K_UP, pg.K_DOWN):
                self.choose_item(self.index + (1 if k == pg.K_DOWN else -1))
            elif self.part == "riders" and k in (pg.K_1, pg.K_2, pg.K_3):
                self.change_berth(app, k - pg.K_1)
            elif self.part == "riders" and k in (pg.K_LEFT, pg.K_RIGHT, pg.K_TAB):
                self.change_berth(
                    app, self.berth + (-1 if k == pg.K_LEFT or mods & pg.KMOD_SHIFT else 1)
                )
            elif k in (pg.K_SPACE, pg.K_RETURN):
                self.commit(app)
        elif app.mode == "cabinet":
            keys = [k for k in app.valleys if k in app.records and app.records[k].won]
            if keys and k in (pg.K_LEFT, pg.K_RIGHT, pg.K_TAB):
                old = keys.index(self.medal_focus) if self.medal_focus in keys else -1
                self.medal_focus = keys[(old + (-1 if k == pg.K_LEFT else 1)) % len(keys)]
                self.pinned = self.medal_focus
            elif k in (pg.K_RETURN, pg.K_SPACE) and self.medal_focus:
                self.pinned = self.medal_focus

    def bind_card(self, app, rect, part):
        app.buttons.append((rect, lambda: self.choose(app, part)))

    def title_plate(self, app):
        d = app.canvas
        o = app.outfit
        rig = stats(o.loadout)
        plate(d, (47, 46, 316, 217), OXBLOOD, BRASS)
        label(d, "Battering Ram", (65, 58), 34, PARCHMENT, "serif")
        label(d, "Workshop", (65, 99), 34, PARCHMENT, "serif")
        pg.draw.line(d, (151, 104, 79), (65, 149), (344, 149))
        label(d, RANKS[o.rank] + " Jim Damnd", (65, 159), 14, CREAM)
        coin(d, 72, 198)
        label(d, f"{o.gold:,} gold", (87, 187), 19, BRASS)
        label(d, f"{rig.road_speed:.0f} km/h   ·   Defence {rig.hull} HP", (65, 227), 14, CREAM)

    def overview(self, app):
        d = app.canvas
        d.blit(self.bench, (0, 0))
        fit = app.outfit.loadout
        rig = stats(fit)
        for path in [
            [(625, 153), (716, 125), (805, 125)],
            [(702, 366), (760, 366), (806, 345)],
            [(531, 376), (379, 376), (339, 350)],
            [(599, 495), (599, 539)],
        ]:
            pg.draw.lines(d, (162, 151, 112), False, path, 1)
            pg.draw.circle(d, (204, 172, 111), path[0], 3, 1)
        app.art.rig_art.on_bench(d, fit, (570, 399))
        self.title_plate(app)
        focus = next(
            (
                i
                for i, part in enumerate(CATEGORIES)
                if pg.Rect(PART_RECTS[part]).collidepoint(app.pointer)
            ),
            self.focus,
        )
        if CABINET.collidepoint(app.pointer):
            focus = 4
        for i, part in enumerate(CATEGORIES):
            r = pg.Rect(PART_RECTS[part])
            plate(d, r, BLUEBLACK, BRASS if focus == i else RIM)
            x, y = r.x + 16, r.y + 11
            keycap(d, x, y + 2, str(i + 1))
            label(d, NAMES[part], (x + 31, y), 17, BRASS, "serif")
            if part == "riders":
                for j, kind in enumerate(fit.riders):
                    row = pg.Rect(x, y + 33 + j * 35, r.w - 32, 32)
                    pg.draw.line(d, (69, 84, 79), (row.left, row.top), (row.right, row.top))
                    label(d, ["I", "II", "III"][j], (x, row.y + 6), 13, TEAL)
                    label(
                        d,
                        ITEMS[kind]["name"],
                        (x + 42, row.y + 5),
                        15,
                        PARCHMENT if kind != "empty" else MUTED,
                        "serif",
                    )
                    app.buttons.append((row, lambda j=j: self.choose(app, "riders", j)))
            else:
                row = ITEMS[getattr(fit, part)]
                title = ("4 × " if part == "bearers" else "") + row["name"]
                measure(d, title, x, y + 32, 22, PARCHMENT, "serif", r.w - 32)
                if part == "head":
                    lines = [f'{row["kg"]} kg   ·   Impact {row["impact"]}']
                elif part == "shaft":
                    lines = [f'{row["kg"]} kg   ·   Hull {row["hull"]} HP']
                else:
                    lines = [
                        f'Team {row["kg"]} kg   ·   Armour {row["armour"]}%',
                        f'Pace {row["pace"]*100:.0f}%   ·   Pull {row["pull"]*100:.0f}%',
                    ]
                for j, detail in enumerate(lines):
                    label(d, detail, (x, y + 65 + j * 23), 13, CREAM)
            self.bind_card(app, r, part)
        # The diagram doubles as four large, direct fitting targets.
        for rect, part in [
            ((500, 130, 145, 72), "head"),
            ((615, 248, 105, 216), "bearers"),
            ((424, 248, 85, 216), "bearers"),
            ((536, 287, 81, 182), "riders"),
            ((509, 468, 123, 68), "shaft"),
        ]:
            self.bind_card(app, pg.Rect(rect), part)
        self.cabinet_strip(app, focus == 4)
        r = plate(d, (810, 492, 289, 150), BLUEBLACK, RIM)
        label(d, "Handling", (r.x + 16, r.y + 12), 19, BRASS, "serif")
        for j, (name, value) in enumerate(
            [
                ("Mass", f"{rig.mass:,} kg"),
                ("Acceleration", f"{rig.acceleration:.2f} m/s²"),
                ("Arrow armour", f"{rig.armour}%"),
            ]
        ):
            label(d, name, (r.x + 17, r.y + 50 + j * 27), 13, MUTED)
            label(d, value, (r.right - 17, r.y + 50 + j * 27), 14, PARCHMENT, align="right")
        control(app, (47, 656, 179, 32), "Esc   Valleys", app.back)
        label(d, "1–4  Choose fitting", (1099, 664), 12, CREAM, align="right")
        show = self.hover or self.pinned
        if show:
            self.medal_note(app, show, pg.Rect(47, 389, 353, 90))

    def cabinet_strip(self, app, focused):
        d = app.canvas
        plate(d, CABINET, (58, 44, 38), BRASS if focused else RIM)
        measure(d, "Honours from the Queen", 61, 500, 18, PARCHMENT, "serif", 236)
        keycap(d, 304, 503, "C")
        self.shelves(app, pg.Rect(63, 533, 259, 90), False)
        app.buttons.append((CABINET, lambda: self.cabinet(app)))

    def shelves(self, app, rect, large):
        d = app.canvas
        cols = 3 if large else 6
        rows = 2 if large else 1
        self.hover = None
        gap = 8 if large else 3
        w = (rect.w - (cols - 1) * gap) // cols
        h = (rect.h - (rows - 1) * gap) // rows
        keys = list(app.valleys)
        dst_rect = rect.inflate(12 if large else 6, 12 if large else 6)
        pg.draw.rect(d, (52, 35, 29), dst_rect, border_radius=2)
        pg.draw.rect(d, (145, 102, 69), dst_rect, 2 if large else 1, border_radius=2)
        if large:
            for y in (rect.y + h + 2, rect.bottom + 2):
                pg.draw.line(d, (166, 124, 84), (rect.x - 3, y), (rect.right + 3, y), 2)
            for side in (rect.x - 14, rect.right + 7):
                for hinge_y in (rect.y + 22, rect.bottom - 39):
                    pg.draw.rect(d, (154, 119, 76), (side, hinge_y, 7, 16), border_radius=2)
                    pg.draw.line(d, (87, 67, 45), (side + 3, hinge_y + 3), (side + 3, hinge_y + 13))
        for i in range(6):
            r = pg.Rect(rect.x + (i % cols) * (w + gap), rect.y + (i // cols) * (h + gap), w, h)
            d.blit(recess(r.w, r.h), r)
            pg.draw.line(d, (135, 103, 69), (r.x + 2, r.bottom - 2), (r.right - 3, r.bottom - 2), 2)
            hook_y = r.y + (12 if large else 15)
            pg.draw.circle(d, (119, 105, 78), (r.centerx, hook_y), 3 if large else 2)
            if i >= len(keys):
                continue
            k = keys[i]
            if k not in app.records or not app.records[k].won:
                continue
            active = r.collidepoint(app.pointer)
            if active:
                self.hover = k
            if large and (active or k == self.medal_focus):
                pg.draw.rect(d, BRASS, r, 2, border_radius=3)
            slot = (
                pg.Rect(0, 0, min(r.w, 106), min(r.h - 8, 113))
                if large
                else pg.Rect(0, 0, r.w - 4, 60)
            )
            slot.midtop = (r.centerx, hook_y - 4)
            medal(
                d,
                slot,
                app.valleys[k]["campaign"]["trophy"],
                (143, 62, 65) if k == "crown" else (58, 121, 125),
            )
            app.buttons.append((r, lambda k=k: self.select_medal(k)))

    def select_medal(self, k):
        self.medal_focus = self.pinned = k

    def medal_note(self, app, k, r):
        data = app.valleys[k]
        c = data["campaign"]
        d = app.canvas
        plate(d, r, (48, 39, 37), BRASS)
        label(d, c["reward"], (r.x + 15, r.y + 8), 19, BRASS, "serif")
        wrap(
            d,
            f'Awarded for breaking the throne at {c["stages"][-1]["name"]}.',
            (r.x + 15, r.y + 36),
            r.w - 30,
            15,
            PARCHMENT,
            "book",
        )

    def cabinet_view(self, app):
        d = app.canvas
        d.blit(self.bench, (0, 0))
        r = pg.Rect(187, 66, 778, 571)
        plate(d, r, (67, 47, 40), BRASS)
        label(d, "Honours from the Queen", (r.centerx, 93), 37, PARCHMENT, "serif", "center")
        self.shelves(app, pg.Rect(238, 170, 676, 277), True)
        key = self.hover or self.pinned or self.medal_focus
        if key:
            self.medal_note(app, key, pg.Rect(238, 463, 676, 84))
        else:
            label(d, "No honours awarded yet.", (r.centerx, 494), 19, MUTED, "serif", "center")
        control(app, (238, 568, 228, 38), "Esc   Workbench", app.back)
        if any(rec.won for rec in app.records.values()):
            label(d, "← →  Select medal", (912, 580), 12, CREAM, align="right")

    def fitter(self, app):
        dst = app.canvas
        dst.blit(self.bench, (0, 0))
        o = app.outfit
        fit = o.loadout
        row = PARTS[self.part][self.index]
        item = row["id"]
        slot = self.slot()
        rear_only = item == "trebuchet" and slot != "rider3"
        preview_slot = "rider3" if rear_only else slot
        preview = fit.fit(preview_slot, item)
        a, b = stats(fit), stats(preview)
        plate(dst, (47, 45, 433, 94), OXBLOOD, BRASS)
        label(dst, "Fitting preview", (64, 57), 24, PARCHMENT, "serif")
        measure(dst, row["name"], 64, 95, 19, BRASS, "serif", 398)
        app.art.rig_art.on_bench(dst, preview, (261, 383), 0.83)
        r = plate(dst, (47, 520, 433, 130), BLUEBLACK, RIM)
        label(dst, "Fitted  →  Preview", (r.x + 15, r.y + 9), 15, BRASS, "serif")
        fields = [
            ("Mass", f"{a.mass} → {b.mass} kg"),
            ("Hull", f"{a.hull} → {b.hull} HP"),
            ("Speed", f"{a.road_speed:.0f} → {b.road_speed:.0f} km/h"),
            ("Impact", f"{a.impact} → {b.impact}"),
            ("Accel.", f"{a.acceleration:.1f} → {b.acceleration:.1f} m/s²"),
            ("Armour", f"{a.armour} → {b.armour}%"),
        ]
        for j, (name, v) in enumerate(fields):
            x = r.x + 15 + (j % 2) * 220
            y = r.y + 39 + (j // 2) * 25
            label(dst, name, (x, y), 12, MUTED)
            label(dst, v, (x + 54, y), 12, CREAM)
        r = plate(dst, (509, 45, 597, 605), BLUEBLACK, BRASS)
        x, y = r.x + 21, r.y + 16
        label(
            dst,
            {
                "head": "Ram heads",
                "shaft": "Ram shafts",
                "bearers": "Bearer crews",
                "riders": "Rider berths",
            }[self.part],
            (x, y),
            29,
            PARCHMENT,
            "serif",
        )
        coin(dst, r.right - 151, y + 19)
        label(dst, f"{o.gold:,} gold", (r.right - 23, y + 8), 16, BRASS, align="right")
        label(dst, RANKS[o.rank] + " Jim Damnd", (x, y + 48), 13, MUTED)
        list_y = 155
        if self.part == "riders":
            for j, name in enumerate(BERTH_NAMES):
                tab = pg.Rect(x + 185 * j, 143, 178, 34)
                control(
                    app,
                    tab,
                    f"{j+1}  {name}",
                    lambda j=j: self.change_berth(app, j),
                    primary=j == self.berth,
                )
            list_y = 192
        for i, option in enumerate(PARTS[self.part]):
            key = option["id"]
            rect = pg.Rect(x, list_y + i * 47, 554, 43)
            chosen = i == self.index
            fill = (67, 85, 78) if chosen else (40, 60, 60)
            pg.draw.rect(dst, fill, rect, border_radius=2)
            if chosen:
                pg.draw.rect(dst, BRASS, rect, 1, border_radius=2)
            if key != "empty":
                icon = app.art.rig_art.thumbnail(key, 46, 34)
                dst.blit(icon, icon.get_rect(center=(rect.x + 27, rect.centery)))
            else:
                label(dst, "—", (rect.x + 20, rect.y + 8), 16, MUTED)
            measure(dst, option["name"], rect.x + 59, rect.y + 9, 17, PARCHMENT, "serif", 238)
            if key == getattr(fit, slot):
                status = "Fitted"
            elif option["rank"] > o.rank:
                status = RANKS[option["rank"]] + f' · {option["price"]} G'
            elif key == "trebuchet" and slot != "rider3":
                status = "Rear berth"
            elif o.price_to_fit(slot, key) == 0:
                status = "Available" if key != "empty" else "Free"
            else:
                status = f'{option["price"]} G'
            label(
                dst,
                status,
                (rect.right - 12, rect.y + 14),
                12,
                BRASS if chosen else MUTED,
                align="right",
            )
            app.buttons.append((rect, lambda i=i: self.choose_item(i)))
        pg.draw.line(dst, (107, 117, 95), (x, 458), (r.right - 21, 458))
        if self.part == "head":
            specific = [f'{row["kg"]} kg', f'Impact {row["impact"]}', "Nose strikes"]
            detail = "A heavier head carries more momentum into a hit."
        elif self.part == "shaft":
            specific = [f'{row["kg"]} kg', f'Hull {row["hull"]} HP']
            detail = "A stronger beam withstands more damage."
        elif self.part == "bearers":
            specific = [
                f'4 bearers · {row["kg"]} kg',
                f'Armour {row["armour"]}%',
                f'Pace {row["pace"] * 100:.0f}%',
            ]
            detail = "Armour protects the bearers from incoming arrows."
        elif item == "empty":
            specific = ["Unoccupied berth", "0 kg"]
            detail = "Clearing the berth returns its crew to the keep."
        else:
            specific = [
                f'{row["kg"]} kg',
                f'{row["damage"]:g} damage',
                f'{1 / row["reload"]:.2g} shots/s',
                f'{row["reach"]} m reach',
            ]
            detail = "Hire one rider for each occupied berth."
            if "burn" in row:
                detail = f'Burns timber for {row["burn"]:g} more damage.'
            elif "splash" in row:
                detail = f'Boulders hit within {row["splash"]:g} m of their landing point.'
        label(dst, "   ·   ".join(specific), (x, 475), 13, PARCHMENT)
        wrap(dst, detail, (x, 506), 550, 16, MUTED, "book")
        fitted = item == getattr(fit, slot)
        restriction = o.restriction(preview_slot, item)
        cost = o.price_to_fit(preview_slot, item)
        if rear_only:
            action = "Select rear berth"
        elif fitted:
            action = "Fitted"
        elif restriction:
            action = restriction
        elif cost:
            action = f"Buy & fit   ·   {cost} gold"
        else:
            action = "Clear berth" if item == "empty" else "Fit from stores"
        control(
            app,
            (x, 572, 554, 48),
            action,
            lambda: self.commit(app),
            rear_only or (not fitted and not restriction),
            True,
        )
        control(app, (47, 658, 205, 31), "Esc   Workbench", app.back)
        label(dst, "↑ ↓  Browse     Enter  Fit", (1102, 666), 12, CREAM, align="right")
