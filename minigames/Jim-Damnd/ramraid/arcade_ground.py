"""Rasterise one strip on a worker-owned software surface, at campaign ground resolution."""
import math
import pygame as pg
from .common import project
from .terrain import curve, river
from .arcade_map import WIDTH, SPAN, COUNTRY, dice, theme_at

KEY = (255, 0, 252)
SCALE = 2


def shift(color, change=0):
    return tuple(max(0, min(255, round(v * 1.145 + change))) for v in color)


def bake(data, grain, seed):
    n = data["number"]
    base = n * SPAN
    y_min = 0 if n else -46
    y_max = SPAN + .18
    lo_x, hi_x = -38, WIDTH + 38
    corners = [project(x, y) for x in (lo_x, hi_x) for y in (y_min, y_max)]
    left, top = (math.floor(min(v[i] for v in corners) / SCALE) - 2 for i in (0, 1))
    size = tuple(math.ceil(max(v[i] for v in corners) / SCALE) - a + 3 for i, a in enumerate((left, top)))
    s = pg.Surface(size, depth=32)
    def xy(x, y):
        u, v = project(x, y - base)
        return (round(u / SCALE - left), round(v / SCALE - top))
    def poly(col, coords):
        pg.draw.polygon(s, col, [xy(x, y) for x, y in coords])
    def rect(col, x, y, w, h):
        poly(col, [(x - w / 2, y - h / 2), (x + w / 2, y - h / 2), (x + w / 2, y + h / 2), (x - w / 2, y + h / 2)])
    def band(col, a, b):
        poly(col, [(lo_x - 40, a), (hi_x + 40, a), (hi_x + 40, b), (lo_x - 40, b)])
    def stroke(col, p, thickness=1):
        if len(p) > 1:
            pg.draw.lines(s, col, False, [xy(x, y) for x, y in p], thickness)
    rng = dice(seed, n, "pasture")
    grass, soil, road = map(shift, (data["grass"], data["soil_tint"], data["road_tint"]))
    s.fill(grass)
    if n:
        prev = shift(COUNTRY[theme_at(seed, n - 1)].grass)
        for j in range(12):
            t = j / 12
            band(tuple(round(a + (b - a) * t) for a, b in zip(prev, grass)), base + j * .58, base + (j + 1) * .58 + .12)
    for side in (0, WIDTH):
        x = side + (-20 if side == 0 else 20)
        rect(shift(data["grass"], -27), x, base + SPAN * .45, 40, SPAN + 115)
    for f in data["fields"]:
        x, y, w, h = f["x"], f["y"], f["w"], f["h"]
        rect(soil, x, y, w, h)
        for j in range(int(w / .68)):
            xx = x - w / 2 + .42 + j * .68
            stroke(shift(data["soil_tint"], rng.randrange(-17, -6)), [(xx, y - h / 2), (xx, y + h / 2)], 2)
            stroke(shift(data["soil_tint"], 9), [(xx + .13, y - h / 2), (xx + .13, y + h / 2)])
    tracks = []
    for path in data["roads"]:
        points = curve(path["points"])
        edges = [[], []]
        shoulders = [[], []]
        ruts = [[], []]
        for i, (x, y) in enumerate(points):
            a, b = points[max(0, i - 1)], points[min(len(points) - 1, i + 1)]
            d = max(.01, math.dist(a, b))
            nx, ny = (b[1] - a[1]) / d, (a[0] - b[0]) / d
            for j, sgn in enumerate((-1, 1)):
                w = path["width"] * .5 + rng.uniform(-.20, .20)
                edges[j].append((x + sgn * nx * w, y + sgn * ny * w))
                shoulder = w + rng.uniform(.20, .75)
                shoulders[j].append((x + sgn * nx * shoulder, y + sgn * ny * shoulder))
                w = 1.12 + rng.uniform(-.07, .07)
                ruts[j].append((x + sgn * nx * w, y + sgn * ny * w))
        outline = edges[0] + edges[1][::-1]
        tracks.append((outline, ruts, points, path["width"]))
        poly(tuple((g + 2 * r) // 3 for g, r in zip(grass, road)), shoulders[0] + shoulders[1][::-1])
    for outline, ruts, _, _ in tracks:
        poly(road, outline)
    for outline, ruts, points, width in tracks:
        for line in ruts:
            stroke(shift(data["road_tint"], -12), line, 2)
        for (x, y), (xx, yy) in zip(points, points[1:]):
            length = max(.01, math.hypot(xx - x, yy - y))
            nx, ny = (yy - y) / length, (x - xx) / length
            for _ in range(9):
                f = rng.random()
                lateral = rng.uniform(-width * .62, width * .62)
                pos = xy(x + f * (xx - x) + lateral * nx, y + f * (yy - y) + lateral * ny)
                color = shift(data["road_tint"], rng.choice((-18, -12, 8, 12)))
                pg.draw.line(s, color, pos, (pos[0] + rng.randint(0, 2), pos[1]))
    for p in data["ground_patches"]:
        x, y, w, h = p["x"], p["y"], p["w"], p["h"]
        rect(shift(p["tint"]), x, y, w, h)
        for j in range(math.ceil(h / 1.02)):
            yy = y - h / 2 + j * 1.02
            stroke(shift(p["tint"], -13), [(x - w / 2, yy), (x + w / 2, yy)])
            for k in range(int(w / 1.65)):
                xx = x - w / 2 + (k + .5 * (j % 2)) * 1.65
                stroke(shift(p["tint"], -12), [(xx, yy), (xx, min(yy + 1, y + h / 2))])
    for stream in data["streams"]:
        banks = [(x, river(x, stream)) for x in range(lo_x, hi_x + 2, 2)]
        for half, color in [(4.5, (159, 147, 108)), (3.85, (110, 158, 155)), (2.8, (84, 144, 150))]:
            poly(shift(color), [(x, y - half) for x, y in banks] + [(x, y + half) for x, y in reversed(banks)])
        ford = stream["ford"]
        rect(shift((145, 155, 129)), ford, river(ford, stream), 8.5, 7.8)
        for x in stream["bridges"]:
            y = river(x, stream)
            rect(shift((147, 112, 79)), x, y, 7.8, 11)
            for j in range(28):
                yy = y - 5.45 + j * .4
                stroke(shift((118, 89, 61)), [(x - 3.9, yy), (x + 3.9, yy)])
    for x, y, rx, ry in data.get("tar", ()):
        # Mud lip, pitch, oily reflections and broken bubbles, painted once on the worker.
        def pool(cx, cy, w, h):
            return [(cx + w * math.cos(i * math.tau / 24), cy + h * math.sin(i * math.tau / 24))
                    for i in range(24)]
        phase = rng.random() * math.tau
        shore = []
        for i in range(36):
            a = i * math.tau / 36
            rad = 1 + .06 * math.sin(3*a+phase) + .04 * math.sin(5*a-phase)
            shore.append((rx * rad * math.cos(a), ry * rad * math.sin(a)))
        for factor, ink in ((1.09, (99, 77, 56)), (1.03, (133, 101, 60)),
                            (1, (42, 34, 46)), (.91, (32, 30, 41))):
            poly(ink, [(x + dx * factor, y + dy * factor) for dx, dy in shore])
        for j in range(4):
            sheen = pool(x + .15 * rx, y, rx * (.7 - .1*j), ry * (.73 - .085*j))
            stroke((58 + j*3, 47 + j*2, 62 + j*3), sheen[12:21], 2)
        for j in range(11):
            angle = rng.random() * math.tau
            d = rng.uniform(.15, .78)
            cx, cy = x + rx * d * math.cos(angle), y + ry * d * math.sin(angle)
            bubble = pool(cx, cy, rng.uniform(.17, .52), .14)
            stroke((95, 75, 92), bubble[2:12], 2)
            stroke((167, 124, 95), bubble[6:10])
    u, v = project(0, base)
    gx = round(u / SCALE) + left
    gy = round(v / SCALE) + top
    tw, th = grain.get_size()
    for j in range(-(gy % th), size[1], th):
        for i in range(-(gx % tw), size[0], tw):
            s.blit(grain, (i, j), special_flags=pg.BLEND_RGB_MULT)
    # Paint the outside of the diagonal join transparent after all the brushwork.
    band(KEY, base + y_min - 500, base + y_min - .08)
    band(KEY, base + y_max, base + y_max + 500)
    s.set_colorkey(KEY)
    return s, (left, top)


def draw(target, stream, off, scratch):
    w, h = target.get_size()
    size = ((w + 1) // 2 + 1, (h + 1) // 2 + 1)
    if scratch is None or scratch.get_size() != size:
        scratch = pg.Surface(size, depth=32)
    scratch.fill((82, 104, 67))
    for n, zone in stream.zones.items():
        if zone.paint is None:
            continue
        s, (left, top) = zone.paint
        u, v = project(0, n * SPAN)
        pos = (round((off[0] + u) / 2) + left, round((off[1] + v) / 2) + top)
        if scratch.get_rect().colliderect(pg.Rect(pos, s.get_size())):
            scratch.blit(s, pos)
    pg.transform.scale(scratch.subsurface((0, 0, size[0] - 1, size[1] - 1)), target.get_size(), target)
    return scratch
