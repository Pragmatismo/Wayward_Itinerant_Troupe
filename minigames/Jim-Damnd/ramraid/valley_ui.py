"""Draw live stone plaques into the painted summit map and its campaign briefing."""

import math
import pygame as pg
from .common import ASSETS, WIDTH, HEIGHT
from .campaign import Record, RANKS
from .equipment import stats
from .render import label, font, GOLD, PAPER, MUTED, GREEN
from .workshop import wrap, DEVICES

BRASS = (181, 140, 73)
# Each centre is anchored to a gatehouse in the original 1000 x 563 composition.
GATES = {
    "crown": ("The Crown Tithe", 112, 302),
    "harebell": ("Harebell Ford", 916, 305),
    "ember": ("Ember Vale", 92, 413),
    "briar": ("Briar March", 921, 404),
    "blackthorn": ("Blackthorn Pass", 270, 480),
    "iron": ("Iron Hollow", 866, 489),
}


def plaque(dst, rect, active=False):
    x, y, w, h = rect
    dark = (38, 31, 32)
    edge = GOLD if active else BRASS
    points = [
        (x + 6, y),
        (x + w - 7, y),
        (x + w, y + 6),
        (x + w, y + h - 7),
        (x + w - 7, y + h),
        (x + 6, y + h),
        (x, y + h - 6),
        (x, y + 6),
    ]
    pg.draw.polygon(dst, (29, 25, 28), [(a + 2, b + 3) for a, b in points])
    pg.draw.polygon(dst, dark, points)
    pg.draw.polygon(dst, edge, points, 2)
    pg.draw.line(dst, (94, 74, 56), (x + 7, y + 4), (x + w - 8, y + 4))
    pg.draw.line(dst, (77, 61, 52), (x + 7, y + h - 4), (x + w - 8, y + h - 4))
    for a in [x + 5, x + w - 5]:
        pg.draw.circle(dst, edge, (a, y + h // 2), 2)


def pennants(dst, rect, color=(144, 68, 60)):
    colors = (tuple(round(v * 0.58) for v in color), color)
    for x in [rect.left - 2, rect.right + 2]:
        y = rect.top + 7
        pts = [(x - 5, y), (x + 5, y), (x + 5, y + 28), (x, y + 36), (x - 5, y + 28)]
        pg.draw.polygon(dst, colors[0], pts)
        pg.draw.polygon(dst, BRASS, pts, 1)
        pg.draw.line(dst, colors[1], (x - 3, y + 2), (x - 3, y + 25), 2)
        pg.draw.lines(dst, GOLD, False, [(x - 2, y + 12), (x, y + 16), (x + 3, y + 10)], 1)
        pg.draw.line(dst, GOLD, (x - 6, y), (x + 6, y), 2)


def checks(dst, cx, y, grades, size=13):
    if isinstance(grades, int):
        grades = [int(i < grades) for i in range(5)]
    x = cx - (size * 5 + 16) // 2
    metals = ((187, 112, 65), (195, 209, 217), (251, 197, 66))
    for i, grade in enumerate(grades):
        rect = pg.Rect(x + i * (size + 4), y, size, size)
        if grade < 0:
            r = rect.inflate(-2, -2)
            pg.draw.line(dst, (225,91,76), r.topleft, r.bottomright, 2)
            pg.draw.line(dst, (225,91,76), r.topright, r.bottomleft, 2)
        elif not grade:
            pg.draw.rect(dst, (45, 45, 40), rect)
            pg.draw.rect(dst, (148, 132, 101), rect, 1)
        elif grade == 4:
            for petals, radius, ink in ((12, .48, (147,44,31)), (11,.38,(235,91,32)), (9,.26,(255,155,42))):
                ring = []
                for j in range(2 * petals):
                    a = j * math.pi / petals + radius
                    r = size * radius * (.64 if j % 2 else 1)
                    ring.append((rect.centerx + r*math.cos(a), rect.centery + r*math.sin(a)))
                pg.draw.polygon(dst, ink, ring)
            pg.draw.circle(dst, (255,188,66), rect.center, max(1,size//8))
        else:
            pg.draw.polygon(dst, (126,49,54), (rect.bottomleft, rect.midtop, rect.bottomright))
            pg.draw.circle(dst, metals[grade-1], rect.center, size//2-1)
            pg.draw.circle(dst, (97,74,54), rect.center, max(2,size//3), 1)
            pg.draw.circle(dst, (255,232,180), (rect.centerx-1,rect.centery-2), 1)


def honour_icon(dst, assets, key, x, y, earned=True):
    img = assets.get(key, "i0.0")[0]
    img = pg.transform.smoothscale_by(img, min(34 / img.get_width(), 26 / img.get_height()))
    if not earned:
        img.set_alpha(95)
    dst.blit(img, img.get_rect(center=(round(x), round(y))))


class SummitMap:
    def __init__(self, courses):
        self.courses = courses
        self.painting = pg.transform.smoothscale(
            pg.image.load(str(ASSETS / "valleys.jpg")).convert(), (WIDTH, HEIGHT)
        )
        self.selected = "crown"

    def ribbon(self, key):
        if key == "crown":
            return (144, 68, 60)
        if key == "harebell":
            return (57, 106, 112)
        return DEVICES[self.courses[key]["campaign"]["trophy"]]["ribbon"]

    def draw(self, app):
        dst = app.canvas
        dst.blit(self.painting, (0, 0))
        sx, sy = WIDTH / 1000, HEIGHT / 563
        for key, (name, gx, gy) in GATES.items():
            x, y = round(gx * sx), round(gy * sy)
            c = self.courses[key]["campaign"]
            rec = app.records.get(key, Record())
            rect = pg.Rect(0, 0, 167, 67)
            rect.center = (x, y)
            pennants(dst, rect, self.ribbon(key))
            plaque(dst, rect, active=self.selected == key and app.mode == "campaign")
            label(dst, name, (x, rect.y + 5), 16, PAPER, "serif", "center")
            label(
                dst, f'{c["power"]} · Best {rec.best:,}', (x, rect.y + 27), 12, GOLD, align="center"
            )
            checks(dst, x, rect.y + 46, rec.medals or rec.stages)
            if rec.won:
                pg.draw.circle(dst, GOLD, (rect.right - 18, rect.y + 50), 5)
                pg.draw.circle(dst, (111, 79, 38), (rect.right - 18, rect.y + 50), 3, 1)
            hit = rect.inflate(8, 37).move(0, -12)
            app.buttons.append((hit, lambda key=key: app.inspect_valley(key)))
        rect = pg.Rect(0, 0, 216, 65)
        rect.center = (round(501 * sx), round(65 * sy))
        pennants(dst, rect)
        plaque(dst, rect, active=self.selected == "home" and app.mode == "campaign")
        rank = RANKS[app.outfit.rank]
        rig = stats(app.outfit.loadout)
        label(dst, rank + " Jim Damnd", (rect.centerx, rect.y + 5), 17, PAPER, "serif", "center")
        label(
            dst,
            f"GOLD   {app.outfit.gold:,}",
            (rect.centerx, rect.y + 28),
            13,
            GOLD,
            align="center",
        )
        label(
            dst,
            f"{rig.road_speed:.0f} km/h   ·   {rig.hull} HP",
            (rect.centerx, rect.y + 47),
            11,
            (220, 209, 185),
            align="center",
        )
        app.buttons.append((rect.inflate(14, 43), lambda: app.inspect_valley("home")))
        # Discrete corner controls leave the illustrated valleys open.
        for rect, text, action in [
            (pg.Rect(14, 14, 88, 27), "Esc  Title", app.back),
            (pg.Rect(109, 14, 125, 27), "H  Workshop", lambda: app.inspect_valley("home")),
            (
                pg.Rect(WIDTH - 219, 14, 205, 27),
                "← →  Choose    Enter  Inspect",
                lambda: app.inspect_valley(self.selected),
            ),
        ]:
            pg.draw.rect(dst, (43, 37, 44), rect, border_radius=3)
            label(dst, text, (rect.centerx, rect.y + 6), 11, PAPER, align="center")
            app.buttons.append((rect, action))

    def sheet(self, app):
        self.draw(app)
        dst = app.canvas
        shade = pg.Surface(dst.get_size(), pg.SRCALPHA)
        shade.fill((17, 20, 27, 161))
        dst.blit(shade, (0, 0))
        app.buttons.clear()
        box = pg.Rect(227, 192, 698, 403)
        plaque(dst, box, True)
        data = self.courses[self.selected]
        rules = data["campaign"]
        rec = app.records.get(self.selected, Record())
        x, y = box.x + 41, box.y + 31
        title = data["name"]
        accent = tuple(round(c * 0.5 + 127) for c in self.ribbon(self.selected))
        label(dst, title, (x, y), 38, PAPER, "serif")
        power_x = x + font(38, "serif").size(title)[0] + 20
        label(dst, rules["power"], (power_x, y + 18), 18, accent, "serif")
        wrap(dst, rules["description"], (x + 1, y + 74), box.w - 82, 20, PAPER, "book")
        pg.draw.line(dst, (112, 93, 68), (x, y + 157), (box.right - 41, y + 157))
        label(dst, "Best score", (x, y + 181), 15, MUTED)
        label(dst, f"{rec.best:,}", (x, y + 209), 30, GOLD, "serif")
        check_x = box.right - 200
        label(dst, "Stages", (check_x, y + 181), 15, MUTED)
        checks(dst, check_x + 68, y + 216, rec.medals or rec.stages, 24)
        app.click_button((x, 534, 278, 43), "Enter   Ride out", app.launch_valley)
        app.click_button((box.right - 215, 534, 175, 43), "Esc   Back", app.back, False)
