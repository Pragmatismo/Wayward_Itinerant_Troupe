"""Paint the course into ground tiles. Geometry is shared with the driving model."""

import argparse
import math
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.common import ASSETS, ROOT, CA, SA, EL, PIXELS, project, unproject, read_json
from ramraid.terrain import Terrain

TILE = 512
N = 256
rng = np.random.default_rng(911)
noisegrid = rng.uniform(-1, 1, (256, 256)).astype(np.float32)


def noise(x, y, f):
    xx = x * f
    yy = y * f
    i = np.floor(xx).astype("int32")
    j = np.floor(yy).astype("int32")
    a = xx - i
    b = yy - j
    a = a * a * (3 - 2 * a)
    b = b * b * (3 - 2 * b)
    return ((1 - a) * noisegrid[i % 256, j % 256] + a * noisegrid[(i + 1) % 256, j % 256]) * (
        1 - b
    ) + (
        (1 - a) * noisegrid[i % 256, (j + 1) % 256] + a * noisegrid[(i + 1) % 256, (j + 1) % 256]
    ) * b


def layer(im, color, mask):
    t = np.clip(mask, 0, 1)[..., None]
    return im * (1 - t) + color * t


def render_tile(tx, ty, terrain):
    course = terrain.data
    v, u = np.mgrid[0:N, 0:N].astype("float32")
    u = (u * 2 + tx * TILE + 1) / PIXELS
    v = (v * 2 + ty * TILE + 1) / (EL * PIXELS)
    x = u * CA + v * SA
    y = u * SA - v * CA
    xmin, xmax = x.min(), x.max()
    ymin, ymax = y.min(), y.max()
    broad = noise(x, y, 0.095)
    small = noise(x, y, 1.35)
    grain = noise(x, y, 8.3)
    shade = broad * 13 + noise(x, y, 0.34) * 8 + small * 4 + grain * 6
    edges = np.maximum.reduce([-x, x - course["width"], -y, y - course["length"]])
    im = np.array(course.get("grass", [119, 142, 78])) + shade[..., None] * np.array(
        [1.0, 0.93, 0.58]
    )
    if "mottle" in course:
        heath = np.clip((broad + 0.42 * noise(x, y, 0.20) - 0.10) * 1.1, 0, 0.85)
        im = layer(im, np.array(course["mottle"]) + shade[..., None] * 0.61, heath)
    im = layer(
        im,
        np.array(course.get("border_tint", [76, 105, 69])) + shade[..., None],
        np.clip((edges - 0.1) * 0.3, 0, 1),
    )
    soil_mask = np.zeros_like(x)
    for f in course["fields"]:
        fx, fy = f["x"], f["y"]
        if (
            fx + max(f["w"], f["h"]) / 2 + 1 < xmin
            or fx - max(f["w"], f["h"]) / 2 - 1 > xmax
            or fy + max(f["w"], f["h"]) / 2 + 1 < ymin
            or fy - max(f["w"], f["h"]) / 2 - 1 > ymax
        ):
            continue
        px, py = x - fx, y - fy
        if f["r"] % 180:
            px, py = py, -px
        mask = np.minimum(f["w"] / 2 - abs(px), f["h"] / 2 - abs(py))
        mask = np.clip(mask * 4 + small + 0.7, 0, 1)
        ridges = (
            np.cos(px * math.tau / 0.78) * 4 + np.maximum(0, np.sin(px * math.tau / 0.78)) ** 8 * 10
        )
        soil = (
            np.array(course.get("soil_tint", [123, 96, 57]))
            + (broad * 8 + small * 5 + grain * 7 + ridges)[..., None]
        )
        im = layer(im, soil, mask)
        soil_mask = np.maximum(soil_mask, mask)
    roadmask = np.zeros_like(x)
    best = np.full_like(x, 1000.0)
    norm = np.zeros_like(x)
    for ax, ay, bx, by, w, kind in terrain.segments:
        if (
            max(ax, bx) + w + 2 < xmin
            or min(ax, bx) - w - 2 > xmax
            or max(ay, by) + w + 2 < ymin
            or min(ay, by) - w - 2 > ymax
        ):
            continue
        dx, dy = bx - ax, by - ay
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / max(0.0001, dx * dx + dy * dy), 0, 1)
        dist = np.sqrt((x - ax - t * dx) ** 2 + (y - ay - t * dy) ** 2)
        rel = dist - w
        closer = rel < best
        best = np.minimum(best, rel)
        norm = np.where(closer, dist / float(w), norm)
    roadmask = np.clip(0.6 - best * 1.9 + small * 0.8 + broad * 0.9, 0, 1)
    rut = np.exp(-(((norm - 0.54 + small * 0.025) / 0.075) ** 2))
    dust = shade[..., None] * 0.76 - rut[..., None] * 10
    roadcolor = np.array(course.get("road_tint", [192, 164, 114])) + dust
    im = layer(im, roadcolor, roadmask)
    for patch in course.get("ground_patches", []):
        px, py = x - patch["x"], y - patch["y"]
        if patch["y"] + patch["h"] / 2 < ymin or patch["y"] - patch["h"] / 2 > ymax:
            continue
        edge = np.minimum(patch["w"] / 2 - abs(px), patch["h"] / 2 - abs(py))
        mask = np.clip(edge * 2.1 + small * 0.5, 0, 1)
        row = np.floor(py / 0.68)
        grout = ((px / 1.1 + row % 2 * 0.5) % 1 < 0.072) | (py / 0.68 % 1 < 0.12)
        cobble = (
            np.array(patch["tint"]) + (broad * 9 + grain * 7 + small * 5 - grout * 19)[..., None]
        )
        im = layer(im, cobble, mask)
        roadmask = np.maximum(roadmask, mask)
    nearest_bank = np.full_like(x, 1e5)
    for stream in terrain.streams:
        water = (
            stream["base"]
            + stream["slope"] * x
            + stream["wave"] * np.sin((x - stream["phase"]) * 0.065)
        )
        bank = np.abs(y - water)
        im = layer(
            im,
            np.array([158, 145, 103]) + (small * 10 + grain * 12)[..., None],
            np.clip((4.6 - bank) * 2 + small * 0.45, 0, 1),
        )
        wav = noise(x * 0.65, y * 2.6, 1.75) + np.sin(x * 2 + y * 11) * 0.16
        rivercolor = (
            np.array([74, 133, 139])
            + (small * 6 + wav * 5)[..., None]
            + np.exp(-(((bank - 2.7) / 0.9) ** 2))[..., None] * np.array([21, 18, 9])
        )
        rivercolor += ((wav > 0.72) * 13)[..., None]
        im = layer(im, rivercolor, np.clip((3.5 - bank) * 3 + small * 0.42, 0, 1))
        ford = stream["ford"]
        im = layer(
            im,
            np.array([153, 157, 128]) + ((small * 10 + grain * 19) + wav * 3)[..., None],
            np.clip((4.8 - abs(x - ford)) * 1.4, 0, 1) * np.clip(4.4 - bank, 0, 1) * 0.87,
        )
        for bx in stream["bridges"]:
            bridge = (abs(x - bx) < 3.9) & (bank < 5.5)
            planks = (np.floor((y + bx) * 3.3) % 4) * 4 + ((y + bx) * 3.3 % 1 < 0.13) * -30
            rivets = (abs(abs(x - bx) - 3.6) < 0.12) & (((y + bx) * 3.3) % 1 < 0.35)
            wood = (
                np.array([148, 111, 76])
                + (planks + noise(x * 1.6, y * 9, 1) * 6 + grain * 4 - rivets * 28)[..., None]
            )
            im = layer(im, wood, bridge)
        nearest_bank = np.minimum(nearest_bank, bank)
    bank = nearest_bank
    # Tufts, wayside flowers and loose gravel are painted at ground resolution.
    im = Image.fromarray(np.clip(im, 0, 255).astype("uint8"))
    pen = ImageDraw.Draw(im)
    rnd = np.random.default_rng((tx * 982451653 + ty * 23173 + 6622) % 2**32)
    coords = rnd.integers(3, N - 4, size=(1000, 2))
    for px, py in coords:
        if bank[py, px] < 4.6:
            continue
        c = im.getpixel((int(px), int(py)))
        if roadmask[py, px] > 0.48:
            if px % 5:
                continue
            color = tuple(max(0, q - 19) for q in c)
            pen.line([(px, py), (px + 1, py)], fill=color)
            pen.point((px, py - 1), fill=tuple(min(255, q + 19) for q in c))
        elif soil_mask[py, px] < 0.35:
            v = int(8 + rnd.integers(15))
            pen.line([(px, py), (px - 1, py - 1)], fill=tuple(max(0, q - v) for q in c))
            if px % 4 == 0:
                pen.line([(px, py - 1), (px + 1, py - 3)], fill=tuple(min(255, q + v) for q in c))
                if small[py, px] > 0.28 and py % 4 == 0:
                    pen.point((px + 1, py - 3), fill=(225, 204, 130) if px % 3 else (211, 192, 184))
    return im


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("course", nargs="?", default=ROOT / "maps" / "outskirts.json")
    data = read_json(ap.parse_args().course)
    terr = Terrain(data)
    out = ASSETS / "terrain" / data["terrain"]
    out.mkdir(exist_ok=True, parents=True)
    corners = np.array(
        [project(x, y) for x in [-25, data["width"] + 25] for y in [-30, data["length"] + 30]]
    )
    low = np.floor(corners.min(axis=0) / TILE).astype(int)
    high = np.floor(corners.max(axis=0) / TILE).astype(int)
    count = 0
    for ty in range(low[1], high[1] + 1):
        for tx in range(low[0], high[0] + 1):
            x, y = unproject((tx + 0.5) * TILE, (ty + 0.5) * TILE)
            if not (-45 < x < data["width"] + 45 and -45 < y < data["length"] + 45):
                continue
            render_tile(tx, ty, terr).save(out / f"{tx}_{ty}.jpg", quality=90, subsampling=0)
            count += 1
    print(f"{count} ground tiles baked.")


if __name__ == "__main__":
    main()
