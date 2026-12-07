"""Fixed-angle orthographic world renderer and arcade instruments."""

from collections import OrderedDict
from functools import lru_cache
import math, random
from queue import SimpleQueue, Empty
from threading import Lock
import pygame as pg
from .common import (
    ASSETS,
    WIDTH,
    HEIGHT,
    EL,
    EZ,
    PIXELS,
    CA,
    SA,
    project,
    unproject,
    turn,
    read_json,
)
from .terrain import river
from .campaign import BOONS
from . import hud_art, defence_art
from . import arcade_ground, bank_art
from .physics import bank_height
from .arcade_icons import badge, THROW_COLORS
from .rig_art import RigArt

INK = (31, 34, 39)
PAPER = (244, 231, 195)
GOLD = (242, 195, 98)
MUTED = (189, 186, 159)
GREEN = (158, 205, 126)
BLUE = (128, 197, 194)
PINK = (229, 139, 128)
MATERIAL = {
    "wood": (133, 89, 56),
    "metal": (137, 147, 148),
    "ember": (246, 140, 71),
    "tile": (165, 99, 73),
    "stone": (150, 147, 134),
    "leaf": (93, 126, 68),
    "straw": (198, 168, 91),
    "dust": (195, 174, 129),
    "water": (169, 205, 200),
    "cloth": (144, 132, 99),
}


@lru_cache(maxsize=64)
def font(size, style="mono"):
    return pg.font.Font(str(ASSETS / "fonts" / (style + ".ttf")), size)


@lru_cache(maxsize=640)
def glyph(message, size, color=PAPER, style="mono"):
    return font(size, style).render(message, True, color)


def label(dst, message, pos, size=14, color=PAPER, style="mono", align="left", shadow=False):
    surf = glyph(str(message), size, tuple(color), style)
    x, y = pos
    if align == "center":
        x -= surf.get_width() / 2
    if align == "right":
        x -= surf.get_width()
    if shadow:
        dst.blit(glyph(str(message), size, (38, 36, 32), style), (int(x + 1), int(y + 2)))
    dst.blit(surf, (int(x), int(y)))


def panel(dst, rect, accent=None):
    pg.draw.rect(dst, (32, 34, 38), rect, border_radius=4)
    pg.draw.rect(dst, (97, 91, 73), rect, 1, border_radius=4)
    if accent:
        pg.draw.rect(dst, accent, (rect[0], rect[1] + 4, 3, rect[3] - 8))


def button(dst, rect, text, selected=True):
    color = GOLD if selected else (90, 91, 78)
    pg.draw.rect(dst, color, rect, border_radius=3)
    label(
        dst, text, (rect.centerx, rect.centery - 9), 15, INK if selected else PAPER, align="center"
    )


@lru_cache(maxsize=56)
def hud_text(message, size, style="serif", color=PAPER, radius=2):
    return hud_art.outline(glyph(message, size, color, style), radius, 1)


class Sprites:
    def __init__(self):
        self.meta = read_json(ASSETS / "sprites" / "index.json")
        self.images = {}
        self.frames = {}
        self.prepared = SimpleQueue()
        self.claimed = set()
        self.claim_lock = Lock()

    def warm(self, zone, cancelled):
        """Decode future scenery off the display thread onto private software surfaces."""
        keys = dict.fromkeys(p.key for p in zone.pieces)
        for kind in ("slinger", "bow", "firebow", "trebuchet", "wedge", "ash", "runners"):
            keys["rig_" + kind] = None
        for key in keys:
            if cancelled.is_set():
                return
            with self.claim_lock:
                if key in self.images or key in self.claimed:
                    continue
                self.claimed.add(key)
            try:
                image = pg.image.load(str(ASSETS / "sprites" / f"{key}.png"))
                self.prepared.put((key, image))
            except (pg.error, OSError):
                with self.claim_lock:
                    self.claimed.discard(key)

    def publish(self):
        while True:
            try:
                key, image = self.prepared.get_nowait()
            except Empty:
                return
            self.images.setdefault(key, image)

    def get(self, key, frame):
        k = (key, frame)
        if k not in self.frames:
            if key not in self.images:
                self.images[key] = pg.image.load(
                    str(ASSETS / "sprites" / f"{key}.png")
                ).convert_alpha()
            x, y, w, h, dx, dy = self.meta[key]["frames"][frame]
            self.frames[k] = (self.images[key].subsurface((x, y, w, h)), dx, dy)
        return self.frames[k]

    @lru_cache(maxsize=1024)
    def translucent(self, key, frame, alpha):
        surf, dx, dy = self.get(key, frame)
        surf = surf.copy()
        surf.set_alpha(alpha)
        return surf, dx, dy

    @lru_cache(maxsize=256)
    def bank_panel(self, key, frame, slope):
        # Slide vertical slices so the rails climb with the bank and the
        # posts stay upright. Adjacent wall bays then meet on the hillside.
        source, dx, dy = self.get(key, frame)
        width, height = source.get_size()
        top = min(0, round((width - 1) * slope))
        panel = pg.Surface((width, height + abs(round((width - 1) * slope))), pg.SRCALPHA)
        for col in range(width):
            panel.blit(source, (col, round(col * slope) - top), (col, 0, 1, height))
        return panel, dx, dy + top + round(dx * slope)

    def blit(self, dst, key, frame, x, y, alpha=255, slope=0):
        surf, dx, dy = self.get(key, frame) if alpha == 255 else self.translucent(key, frame, alpha)
        if slope:
            surf, dx, dy = self.bank_panel(key, frame, slope)
            if alpha != 255:
                surf = surf.copy()
                surf.set_alpha(alpha)
        dst.blit(surf, (round(x) + dx, round(y) + dy))

    @staticmethod
    def direction(a, n):
        return int(math.floor(a * n / math.tau + 0.5)) % n


class Camera:
    def __init__(self, x, y):
        self.x = x
        self.y = y
        self.shake = 0.0

    def follow(self, ram, dt):
        t = 1 - math.exp(-dt * 5.2)
        self.x += (ram.x + ram.vx * 0.21 - self.x) * t
        self.y += (ram.y + ram.vy * 0.26 - self.y) * t
        self.shake = max(0, self.shake - dt * 8)

    def offsets(self, size, clock=0):
        u, v = project(self.x, self.y)
        return (
            size[0] * 0.5 - u + math.sin(clock * 101) * self.shake,
            size[1] * 0.64 - v + math.sin(clock * 83) * self.shake * 0.7,
        )


class Renderer:
    def __init__(self, sprites):
        self.sp = sprites
        self.rig_art = RigArt(sprites)
        self.tiles = OrderedDict()
        self.map_cache = {}
        self.arcade_buffer = None
        self.text_scale = 1.0
        self.yards = {}
        self.yard_info = read_json(ASSETS / "yards" / "index.json")
        self.cover = pg.image.load(str(ASSETS / "cover.jpg")).convert()
        self.cover = pg.transform.smoothscale(
            self.cover, (WIDTH, round(WIDTH * self.cover.get_height() / self.cover.get_width()))
        )

    @lru_cache(maxsize=180)
    def dust_sprite(self, kind, radius, opacity):
        surf = pg.Surface((radius * 2 + 4, radius * 2 + 4), pg.SRCALPHA)
        c = (*MATERIAL.get(kind, MATERIAL["dust"]), opacity)
        r = radius
        pg.draw.polygon(
            surf,
            c,
            [
                (1, r),
                (r // 2, 3),
                (r + 2, 1),
                (2 * r - 1, r // 2),
                (2 * r + 1, r + 2),
                (r + 2, 2 * r),
                (3, 2 * r - 3),
            ],
        )
        return surf

    @lru_cache(maxsize=140)
    def rubble(self, mat, seed):
        rng = random.Random(seed)
        surf = pg.Surface((76, 39), pg.SRCALPHA)
        c = MATERIAL.get(mat, MATERIAL["dust"])
        for _ in range(12):
            x, y = rng.randrange(5, 65), rng.randrange(2, 32)
            w = rng.randint(2, 8 if mat == "wood" else 5)
            h = rng.randint(1, 3)
            pg.draw.polygon(
                surf,
                (*[int(ch * 0.76) for ch in c], 185),
                [(x, y), (x + w, y - 1), (x + w + 1, y + h), (x + 1, y + h + 1)],
            )
            pg.draw.line(surf, (*c, 215), (x, y), (x + w, y - 1))
        return surf

    def ground(self, target, data, off):
        ox, oy = map(round, off)
        w, h = target.get_size()
        target.fill((79, 106, 69))
        for i in range(math.floor(-ox / 512), math.floor((w - ox) / 512) + 1):
            for j in range(math.floor(-oy / 512), math.floor((h - oy) / 512) + 1):
                k = (data["terrain"], i, j)
                if k not in self.tiles:
                    path = ASSETS / "terrain" / k[0] / f"{i}_{j}.jpg"
                    self.tiles[k] = (
                        pg.transform.scale(pg.image.load(str(path)).convert(), (512, 512))
                        if path.is_file()
                        else None
                    )
                    if len(self.tiles) > 50:
                        self.tiles.popitem(last=False)
                self.tiles.move_to_end(k)
                if self.tiles[k]:
                    target.blit(self.tiles[k], (i * 512 + ox, j * 512 + oy))

    def world(self, target, race, cam, editor=False):
        sp = self.sp
        r = race.ram
        W, H = target.get_size()
        off = cam.offsets((W, H), race.time)
        if race.arcade:
            self.sp.publish()
            self.arcade_buffer = arcade_ground.draw(target, race.world, off, self.arcade_buffer)
        else:
            self.ground(target, race.data, off)

        shoulder = 0 if editor else r.bank_width
        course_width = race.data["width"]

        def xy(x, y, z=0):
            if shoulder and (x < shoulder or x > course_width - shoulder):
                depth = min(shoulder, shoulder - min(x, course_width - x))
                z += bank_height(depth)
            u, v = project(x, y, z)
            return u + off[0], v + off[1]

        corners = [
            unproject(u - off[0], v - off[1]) for u in (-100, W + 100) for v in (-80, H + 145)
        ]
        x0, y0 = map(min, zip(*corners))
        x1, y1 = map(max, zip(*corners))
        if shoulder:
            bank_art.draw(target, race, off, x0, y0, x1, y1)
        visible = race.world.query(x0, y0, x1, y1)
        for x, y, a, w, h, owner in race.world.floors:
            if not x0 - 9 < x < x1 + 9 or not y0 - 9 < y < y1 + 9:
                continue
            key = owner if race.arcade else race.data["placements"][owner]["piece"]
            name = f"{key}_{sp.direction(a,4)}"
            if name in self.yard_info:
                if name not in self.yards:
                    self.yards[name] = pg.image.load(
                        str(ASSETS / "yards" / f"{name}.png")
                    ).convert_alpha()
                px, py = xy(x, y)
                dx, dy = self.yard_info[name]
                target.blit(self.yards[name], (round(px) + dx, round(py) + dy))
            else:
                pts = []
                for lx, ly in [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]:
                    dx, dy = turn(lx, ly, a)
                    pts.append(xy(x + dx, y + dy))
                pg.draw.polygon(target, (123, 98, 70), pts)
        if race.valley:
            valley = race.valley
            if race.throne and race.throne.alive and valley.in_keep:
                a, b = xy(race.throne.x, race.throne.y)
                pg.draw.ellipse(target, GOLD, (a - 41, b - 16, 82, 32), 2)
        elif not race.arcade:
            fx, fy, fw = race.data["finish"]
            if y0 - 2 < fy < y1 + 2:
                for row in range(2):
                    for col in range(round(fw / 0.65)):
                        x = fx - fw / 2 + col * 0.65
                        y = fy + row * 0.6
                        pg.draw.polygon(
                            target,
                            PAPER if (row + col) % 2 else INK,
                            [xy(x, y), xy(x + 0.65, y), xy(x + 0.65, y + 0.6), xy(x, y + 0.6)],
                        )
        for start, end, hard, surface in race.tracks:
            if x0 < end[0][0] < x1 and y0 < end[0][1] < y1:
                for a, b, locked in zip(start, end, hard):
                    color = (
                        (143, 181, 178)
                        if surface == "ford"
                        else (94, 73, 55) if locked else (106, 117, 71)
                    )
                    pg.draw.line(target, color, xy(*a), xy(*b), 4 if locked else 2)
        for x, y, mat, seed in race.ruins:
            if x0 < x < x1 and y0 < y < y1:
                px, py = xy(x, y)
                target.blit(self.rubble(mat, seed % 18), (px - 38, py - 19))
        queue = []
        if race.arcade:
            for zone in race.world.nearby(y0, y1):
                for token in zone.tokens:
                    if not (x0 < token.x < x1 and y0 < token.y < y1):
                        continue
                    x, y = xy(token.x, token.y)
                    if token.kind == "treasure":
                        queue.append((y + .2, -10, "@treasure", 0, x, y, 255))
                        continue
                    bob = math.sin(race.time * 4 + token.y * .22)
                    color = race.powers[token.kind][2] if token.kind in race.powers else THROW_COLORS.get(token.kind, GOLD)
                    pg.draw.ellipse(target, (92, 78, 61), (x - 19, y - 7, 38, 14), 3)
                    pg.draw.ellipse(target, color, (x - 18, y - 8, 36, 14), 2)
                    queue.append((y + .3, -9, "@pickup", token.kind, x, y - 8 + bob * 3, 255))
        slopes = {}
        for p in visible:
            n = p.spec["angles"]
            d = sp.direction(p.a, n)
            x, y = xy(p.x, p.y, p.z)
            if x < -160 or x > W + 160 or y < -120 or y > H + 160:
                continue
            if p.spec.get("ground_decor"):
                sp.blit(target, p.key, f"i0.{d}", x, y)
                continue
            if "boon" in p.spec:
                tint = BOONS[p.spec["boon"]][2]
                pulse = (1 + math.sin(race.time * 4.4)) * 0.5
                radius = 22 + round(4 * pulse)
                pg.draw.ellipse(
                    target, tint, (x - radius, y - radius * 0.42, 2 * radius, radius * 0.84), 2
                )
                y -= 3 + 4 * pulse
            if p.spec.get("hazard") or p.attack_phase:
                defence_art.ground_warning(target, p, xy)
            slope = 0
            depth = shoulder - min(p.x, course_width - p.x)
            width, length = p.spec["footprint"]
            if (shoulder and depth > 0 and width >= 3 and length < 2.5
                    and abs(math.sin(p.a)) < .03):
                side = -1 if p.x < shoulder else 1
                grade = bank_height(min(depth + .5, shoulder)) - bank_height(max(0, min(depth - .5, shoulder)))
                slope = round(-side * grade * EZ / CA * 32) / 32
                slopes[p.uid] = slope
            roof = p.spec.get("roof", False)
            if not roof:
                sp.blit(target, p.key, f"s{d}", x, y, slope=slope)
            pose = 0
            if "behavior" in p.spec:
                pose = [0, 1, 0, 2][int(p.stride * 4) % 4]
                if p.attack_phase and len(p.spec["poses"]) >= 4:
                    pose = 3
            if p.spec.get("cycle_hz"):
                pose = int(race.time * p.spec["cycle_hz"]) % len(p.spec["poses"])
            frame = f"i{pose}.{d}"
            if p.chipped and p.spec["fractures"]:
                frame = f"d{pose}.{d}" if pose and p.spec.get("hazard") == "blade" else f"d{d}"
            depth = xy(p.x, p.y)[1]
            alpha = 255
            if roof:
                a = p.a
                w, h = p.spec["footprint"]
                extent = (
                    abs(math.sin(a + math.atan2(SA, CA))) * w
                    + abs(math.cos(a + math.atan2(SA, CA))) * h
                ) / 2
                depth += extent * PIXELS * EL + 3
                # Test the sightline towards the camera at eave height. Adjacent
                # intact bays stay legible beside a breached central bay.
                lx, ly = turn(r.x + SA * 1.7 - p.x, r.y - CA * 1.7 - p.y, -p.a)
                if not editor and abs(lx) < w * 0.5 + 0.65 and abs(ly) < h * 0.5 + 0.7:
                    alpha = 50
            elif (
                p.spec.get("occludes_ram")
                or p.key.startswith(
                    ("barn_", "house_", "granary_", "tithe_", "ford_", "stakewall", "lookout")
                )
            ) and not editor:
                px, py = xy(r.x, r.y)
                if abs(px - x) < 54 and 3 < y - py < 80:
                    alpha = 130
            queue.append((depth, p.uid, p.key, frame, x, y, alpha))
        if not editor:
            wreck = race.status == "wrecked" or ((race.valley or race.arcade) and race.status == "timeout")
            key = "ram_wreck" if wreck else "ram"
            d = sp.direction(r.angle, race.world.catalog[key]["angles"])
            x, y = xy(r.x, r.y)
            frame = 0 if wreck else int(r.stride * 4) % 4
            sp.blit(target, key, f"s{d}", x, y)
            if not wreck:
                for i, (kind, sec) in enumerate(race.boosts.items()):
                    if sec > 0:
                        tint = race.powers[kind][2]
                        pg.draw.arc(
                            target,
                            tint,
                            (x - 43 - i * 3, y - 23 - i * 2, 86 + i * 6, 47 + i * 4),
                            0.15,
                            2.98,
                            2,
                        )
            if wreck:
                queue.append((y + 0.5, 999999, key, f"i{frame}.{d}", x, y, 255))
            else:
                action = sum(1 << i for i, v in enumerate(race.riders.action) if v > 0)
                aim = tuple(
                    sp.direction(a, 32) if action & (1 << i) else 0
                    for i, a in enumerate(race.riders.aim)
                )
                queue.append((y + 0.5, 999999, "@rig", (d, frame, action, aim), x, y, 255))
        for i, runner in enumerate(race.runoffs):
            rise = max(0, 0.48 * math.sin(min(math.pi, runner.age * 8)))
            x, y = xy(runner.x, runner.y, rise)
            n = race.world.catalog[runner.key]["angles"]
            d = sp.direction(runner.a, n)
            frame = [0, 1, 0, 2][int(runner.age * 9) % 4]
            ground = xy(runner.x, runner.y)[1]
            sp.blit(target, runner.key, f"s{d}", x, ground)
            opacity = (
                255
                if runner.age < runner.lifetime - 0.40
                else max(32, round(255 * (runner.lifetime - runner.age) / 0.4))
            )
            queue.append((ground, 190000 + i, runner.key, f"i{frame}.{d}", x, y, min(255, opacity)))
        for i, actor in enumerate(race.airborne):
            x, y = xy(actor.x, actor.y, max(0, actor.z))
            gx, gy = xy(actor.x, actor.y)
            if -60 < gx < W + 60 and -60 < gy < H + 60:
                pg.draw.ellipse(target, (74, 78, 62), (gx - 8, gy - 3, 16, 6))
            if -70 < x < W + 70 and -90 < y < H + 90:
                d = sp.direction(actor.a, race.world.catalog[actor.key]["angles"])
                queue.append(
                    (
                        gy + 2,
                        185000 + i,
                        "@tumble",
                        (actor.key, d, round(actor.rotation / 15) * 15),
                        x,
                        y,
                        255,
                    )
                )
        for p in race.riders.fires:
            if p.alive and x0 < p.x < x1 and y0 < p.y < y1:
                px, py = xy(p.x, p.y, p.z + 1.25)
                height = 9 + round(3 * math.sin(race.time * 19 + p.uid))
                queue.append((xy(p.x, p.y)[1] + 1, p.uid, "@flame", height, px, py, 255))
        for i, s in enumerate(race.shards):
            if not (x0 < s.x < x1 and y0 < s.y < y1):
                continue
            x, y = xy(s.x, s.y, s.z)
            ground = xy(s.x, s.y)[1]
            if s.z > 0.3:
                pg.draw.ellipse(target, (91, 89, 65), (x - 5, ground - 2, 10, 4))
            pose = "r" if s.resting or s.age > 0.42 else "t" if s.age > 0.14 else "f"
            queue.append(
                (
                    ground + 1,
                    200000 + i,
                    s.key,
                    f"{pose}{s.part}.{sp.direction(s.angle,4)}",
                    x,
                    y,
                    255 if s.ttl > 1.25 else max(25, int(s.ttl * 6) * 32),
                )
            )
        for i, v in enumerate(race.loot):
            x, y = xy(v.x, v.y, 0.22 + 0.18 * math.sin(v.age * 5 + i))
            queue.append((xy(v.x, v.y)[1] + 2, 300000 + i, "loot_" + v.kind, "i0.0", x, y, 255))
            if v.kind == "coin" and int(v.age * 4 + i) % 5 == 0:
                pg.draw.line(target, PAPER, (x + 5, y - 8), (x + 5, y - 14))
                pg.draw.line(target, PAPER, (x + 2, y - 11), (x + 8, y - 11))
        for _, uid, key, frame, x, y, alpha in sorted(queue):
            if key == "@treasure":
                for du, dv in ((-7, 0), (7, 1), (0, -4), (2, -9)):
                    sp.blit(target, "loot_coin", "i0.0", x + du, y + dv)
                if int(race.time * 5 + x) % 6 == 0:
                    pg.draw.line(target, PAPER, (x + 4, y - 14), (x + 4, y - 22), 2)
                    pg.draw.line(target, PAPER, (x, y - 18), (x + 8, y - 18))
            elif key == "@pickup":
                img = badge(frame)
                target.blit(img, img.get_rect(midbottom=(round(x), round(y))))
            elif key == "@rig":
                im, dx, dy = self.rig_art.field(race.display_fit, *frame)
                target.blit(im, (round(x + dx), round(y + dy)))
            elif key == "@flame":
                pg.draw.polygon(
                    target,
                    (233, 106, 42),
                    [
                        (x - 5, y + 3),
                        (x - 2, y - frame),
                        (x, y - 2),
                        (x + 4, y - frame - 3),
                        (x + 5, y + 2),
                    ],
                )
                pg.draw.polygon(
                    target, (255, 197, 89), [(x - 2, y + 2), (x, y - frame // 2), (x + 3, y + 2)]
                )
            elif key == "@tumble":
                im, dx, dy = self.tumbling(*frame)
                target.blit(im, im.get_rect(center=(round(x + dx), round(y + dy))))
            else:
                sp.blit(target, key, frame, x, y, alpha, slopes.get(uid, 0))
        for p in race.dust:
            f = 1 - p.life / p.start
            rad = max(2, round((1 + f * 1.8) * p.size * PIXELS * 0.7))
            img = self.dust_sprite(p.color, rad, max(10, int(5 * (1 - f)) * 16))
            x, y = xy(p.x, p.y, p.z)
            target.blit(img, (x - rad, y - rad))
        for a in race.arrows:
            defence_art.missile(target, a, xy)
        for shot in race.throws:
            x, y = xy(shot.tx, shot.ty, shot.height)
            tail = xy(shot.tx - shot.dx, shot.ty - shot.dy, shot.height)
            if shot.kind == "rocket":
                pg.draw.line(target, (214, 99, 55), tail, (x, y), 6)
                pg.draw.line(target, (255, 219, 126), tail, (x, y), 3)
                nose = xy(shot.tx + .5 * shot.dx, shot.ty + .5 * shot.dy, shot.height)
                pg.draw.line(target, (76, 49, 63), (x, y), nose, 7)
                pg.draw.line(target, (255, 163, 135), (x, y), nose, 4)
            else:
                bomb = shot.kind == "bomb"
                pg.draw.circle(target, (53, 56, 65), (x, y), 7 if bomb else 5)
                pg.draw.circle(target, (134, 153, 159), (x - 1, y - 1), 4 if bomb else 3)
                if bomb:
                    pg.draw.line(target, GOLD, (x + 2, y - 4), (x + 5, y - 9), 2)
        for shot in race.riders.shots:
            f = shot.age / shot.duration
            px, py = xy(*shot.at(f))
            tail = xy(*shot.at(max(0.0, f - 0.095)))
            if shot.explosive:
                pg.draw.circle(target, (176, 65, 40), (round(px), round(py)), 6)
                pg.draw.circle(target, (255, 211, 105), (round(px), round(py)), 3)
            if shot.kind in ("bow", "firebow"):
                pg.draw.line(target, (61, 44, 37), tail, (px, py), 4)
                pg.draw.line(
                    target,
                    (249, 217, 135) if shot.kind == "firebow" else (189, 232, 218),
                    tail,
                    (px, py),
                    2,
                )
                if shot.kind == "firebow":
                    pg.draw.circle(target, (235, 104, 50), (px, py), 5)
                    pg.draw.circle(target, (255, 221, 133), (px, py), 2)
            else:
                size = 7 if shot.kind == "trebuchet" else 3
                play_x, play_y = xy(*shot.at(f)[:2])
                pg.draw.ellipse(
                    target, (86, 84, 66), (play_x - size, play_y - size / 3, 2 * size, size * 0.7)
                )
                pg.draw.line(target, (182, 166, 135), tail, (px, py), size // 2 + 1)
                pg.draw.circle(target, (58, 65, 68), (px, py), size)
                pg.draw.circle(target, (145, 155, 151), (px - 1, py - 1), max(1, size - 3))
        for note in race.notes:
            x, y = xy(note.x, note.y, 2.1 + (1.2 - note.life) * 1.9)
            label(
                target,
                note.text,
                (x, y),
                13,
                GOLD if note.color == "score" else PINK if note.color == "hit" else PAPER,
                align="center",
                shadow=True,
            )
        return xy

    @lru_cache(maxsize=256)
    def tumbling(self, key, d, rotation):
        im, x, y = self.sp.get(key, f"i1.{d}")
        return pg.transform.rotate(im, rotation), x + im.get_width() / 2, y + im.get_height() / 2

    def minimap(self, dst, race, rect, camera=None):
        data = race.data
        pygame_rect = pg.Rect(rect)
        key = (race.world, pygame_rect.size)
        w, h = pygame_rect.size
        if key not in self.map_cache:
            if len(self.map_cache) > 5:
                self.map_cache.clear()
            surf = pg.Surface((w, h))
            surf.fill((41, 51, 45))

            def mp(x, y):
                return (
                    round(5 + x / data["width"] * (w - 10)),
                    round(h - 5 - y / data["length"] * (h - 10)),
                )

            for f in data["fields"]:
                x, y = mp(f["x"], f["y"])
                pg.draw.rect(surf, (78, 79, 52), (x - 2, y - 2, 5, 4))
            for stream in race.world.terrain.streams:
                pg.draw.lines(
                    surf,
                    (77, 118, 126),
                    False,
                    [mp(i, river(i, stream)) for i in range(0, int(data["width"]) + 1, 4)],
                    2,
                )
            for road in data["roads"]:
                pg.draw.lines(
                    surf,
                    (145, 135, 94) if road["kind"] == "road" else (88, 94, 72),
                    False,
                    [mp(*p) for p in road["points"]],
                    2 if road["kind"] == "road" else 1,
                )
            for p in data["placements"]:
                if p["piece"] in ("barn", "house", "granary"):
                    x, y = mp(p["x"], p["y"])
                    pg.draw.rect(surf, (179, 136, 98), (x - 1, y - 1, 3, 2))
            x, y = mp(*data["finish"][:2])
            pg.draw.line(surf, GOLD, (x - 4, y), (x + 4, y), 2)
            pg.draw.rect(surf, (118, 110, 84), surf.get_rect(), 1)
            self.map_cache[key] = surf
        dst.blit(self.map_cache[key], rect)
        x0, y0 = pygame_rect.topleft

        def loc(x, y):
            return (
                x0 + 5 + x / data["width"] * (w - 10),
                y0 + h - 5 - y / data["length"] * (h - 10),
            )

        if race.valley:
            for n, stage in enumerate(race.valley.stages):
                tx, ty = loc(*stage["target"])
                tint = (
                    GOLD
                    if n == race.valley.cleared
                    else GREEN if n < race.valley.cleared else MUTED
                )
                if n < len(race.world.barriers):
                    # Keep real holes visible on the map, including ones opened by the riders.
                    for bay in race.world.barriers[n]:
                        if bay.alive:
                            left, _ = loc(max(0, bay.x - 2), bay.y)
                            right, _ = loc(min(data["width"], bay.x + 2), bay.y)
                            pg.draw.line(
                                dst, tint, (round(left), round(ty)), (round(right), round(ty)), 2
                            )
                else:
                    pg.draw.circle(dst, tint, (tx, ty), 3)
        r = race.ram
        px, py = loc(r.x, r.y)
        a = r.angle
        points = [
            (px + math.sin(a + t) * sz, py - math.cos(a + t) * sz)
            for t, sz in [(0, 6), (2.48, 4), (-2.48, 4)]
        ]
        pg.draw.polygon(dst, GOLD, points)
        if camera:
            x, y = loc(camera.x, camera.y)
            pg.draw.rect(dst, BLUE, (x - 9, y - 6, 18, 12), 1)

    def hud(self, dst, race):
        if race.arcade:
            defence_art.salute(dst, race.arcade.salute_seed, race.time+race.aftermath-race.arcade.salute_at)
        def scaled(surface):
            return surface if self.text_scale == 1 else pg.transform.scale_by(surface, self.text_scale)
        score = scaled(hud_art.number(f"{race.score:06d}", 4, hud_art.SCORE_INK))
        dst.blit(score, (20, 15))
        row_y = max(62, score.get_height() + 21)
        if not race.arcade:
            hud_art.coin(dst, 22, row_y + 3)
            dst.blit(scaled(hud_art.number(str(race.gold), 2, hud_art.SCORE_INK)), (44, row_y))
        if race.handling_practice:
            speed = hud_text(f"{race.ram.speed * 3.6:.1f} km/h", 25, "book", GOLD, 3)
            dst.blit(speed, speed.get_rect(midtop=(WIDTH // 2, 15)))
        elif not race.arcade or race.arcade.mode == "timed":
            mins, seconds = divmod(max(0, math.ceil(race.remaining)), 60)
            hurry = race.remaining < (6 if race.valley else 15)
            clock = scaled(hud_art.number(
                f"{mins}:{seconds:02d}", 4, hud_art.HURRY_INK if hurry else hud_art.TIME_INK
            ))
            dst.blit(clock, clock.get_rect(midtop=(WIDTH // 2, 15)))
        if race.arcade or (race.valley and race.valley.rated):
            streak = hud_text(f"×{race.multiplier}", round(34 * self.text_scale), "book", GOLD, 3)
            dst.blit(streak, streak.get_rect(topright=(WIDTH - 20, 12)))
        progress = race.valley or race.arcade
        health = race.health / race.rig.hull
        tint, alarm = hud_art.health_style(health, race.time + race.aftermath)
        health_bar = pg.Rect(20, HEIGHT - 47, 220, 29)
        hud_art.gauge(dst, health_bar, health, tint, hud_text("Health", round(17 * self.text_scale)), alarm=alarm)
        charge_bar = health_bar.copy()
        charge_bar.right = WIDTH - 20
        hud_art.gauge(
            dst,
            charge_bar,
            race.ram.stamina / 100,
            hud_art.CHARGE,
            hud_text("Hazzar", round(17 * self.text_scale)),
            quarters=True,
            flash=max(0, min(1, (race.trap_safe_until - race.time - race.aftermath) / race.ram.handling["guard"])),
        )

        notice_top = None
        item_top = HEIGHT - 10
        if race.arcade and race.held_item and race.status == "running":
            icon = badge(race.held_item)
            name = hud_text(race.held_item.upper(), round(20 * self.text_scale), "book",
                            THROW_COLORS[race.held_item])
            x = (WIDTH - icon.get_width() - 5 - name.get_width()) // 2
            dst.blit(icon, (x, HEIGHT - 49))
            dst.blit(name, name.get_rect(midleft=(x + icon.get_width() + 5, HEIGHT - 28)))
            item_top = HEIGHT - 54
        if race.arcade:
            notice_top = defence_art.reward_text(
                dst, race.arcade, race.time + race.aftermath, self.text_scale, hud_text, item_top
            )
        if progress and race.status == "running" and progress.cleared:
            age = race.time - progress.stage_at
            if age < 4.2:
                name = hud_text(race.district, round(28 * self.text_scale), "serif", (255, 234, 166), 3)
                if age > 3:
                    name = name.copy()
                    name.set_alpha(round(255 * (4.2 - age) / 1.2))
                bottom = notice_top - 4 if notice_top is not None else min(HEIGHT - 18, item_top - 4)
                dst.blit(name, name.get_rect(midbottom=(WIDTH // 2, bottom)))
        self.boon_displays(dst, race)

    def boon_displays(self, dst, race):
        slot = 0
        for key, (name, duration, tint) in race.powers.items():
            if race.boosts[key] <= 0:
                continue
            px, py = WIDTH - 239, 91 + slot * 36
            panel(dst, (px, py, 221, 31), tint)
            label(dst, name, (px + 9, py + 5), 14, tint)
            label(dst, f"{race.boosts[key]:.1f}s", (px + 212, py + 5), 13, PAPER, align="right")
            pg.draw.line(
                dst,
                tint,
                (px + 8, py + 27),
                (px + 8 + int(204 * race.boosts[key] / duration), py + 27),
                2,
            )
            slot += 1
