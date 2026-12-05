"""Bake terrain-blended working yards/floors that travel with each building stamp."""

from pathlib import Path
import sys, math
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.common import (
    ASSETS,
    read_json,
    write_json,
    project,
    unproject,
    turn,
    CA,
    SA,
    EL,
    PIXELS,
)
from bake_ground import noise


def stamp(family, w, h, a):
    corners = [
        project(*turn(x, y, a)) for x in [-w / 2 - 4, w / 2 + 4] for y in [-h / 2 - 6, h / 2 + 4]
    ]
    left = math.floor(min(x for x, y in corners))
    top = math.floor(min(y for x, y in corners))
    width = math.ceil(max(x for x, y in corners)) - left
    height = math.ceil(max(y for x, y in corners)) - top
    py, px = np.mgrid[:height, :width]
    sx = (px + left + 0.5) / PIXELS
    sy = (py + top + 0.5) / (PIXELS * EL)
    wx = sx * CA + sy * SA
    wy = sx * SA - sy * CA
    x = wx * math.cos(a) - wy * math.sin(a)
    y = wx * math.sin(a) + wy * math.cos(a)
    n = noise(x, y, 1.3)
    fine = noise(x, y, 8)
    fuzz = noise(x, y, 3.5)
    dx = np.maximum(abs(x) - w / 2, 0)
    dy = np.maximum(abs(y) - h / 2, 0)
    strip = np.hypot(dx, dy)
    edge = np.clip(1.3 - strip * 0.69 + n * 0.33 + fuzz * 0.15, 0, 1)
    door = 0 if family == "barn" else 2
    apron = np.exp(-(((x - door - 0.25 * np.sin(y)) / 2.8) ** 2 + ((y + h / 2 + 1.4) / 2.75) ** 2))
    dirt = np.maximum(edge, apron) * np.clip(0.76 + fine * 0.32 + n * 0.12, 0, 1)
    color = np.array([154, 131, 86]) + (n * 9 + fine * 13 + fuzz * 3)[..., None]
    # Hay around the threshing floor, little pale pebbles around the cottages.
    specks = noise(x * 1.3 + y * 0.7, y * 2.1 - x * 0.2, 10) > 0.69
    color += specks[..., None] * np.array([33, 36, 14])
    interior = (abs(x) < w / 2) & (abs(y) < h / 2)
    if family == "house":
        course = np.floor(y / 0.35)
        joint = (np.mod(x + course * 0.42, 0.9) < 0.055) | (np.mod(y, 0.35) < 0.035)
        floor = np.array([151, 139, 116]) + (n * 6 + fine * 5 - joint * 25)[..., None]
    else:
        board = np.floor(x / 0.36)
        seam = (np.mod(x, 0.36) < 0.027) | (np.mod(y + board * 0.79, 2.45) < 0.033)
        grain = noise(x * 5, y * 0.45, 4)
        floor = (
            np.array([146, 109, 70])
            + (grain * 8 + fine * 3 + (board % 4) * 2 - seam * 23)[..., None]
        )
    color = np.where(interior[..., None], floor, color)
    opacity = np.where(interior, 255, np.clip(dirt * 224, 0, 255))
    return Image.fromarray(np.dstack((np.clip(color, 0, 255), opacity)).astype("uint8")), left, top


if __name__ == "__main__":
    out = ASSETS / "yards"
    out.mkdir(exist_ok=True)
    index = {}
    kits = read_json(ASSETS / "prefabs.json")
    for key in ["barn", "house", "granary"]:
        for q in range(4):
            im, x, y = stamp(key, *kits[key]["floor"], q * math.pi / 2)
            name = f"{key}_{q}"
            im.save(out / (name + ".png"))
            index[name] = [x, y]
    write_json(out / "index.json", index)
