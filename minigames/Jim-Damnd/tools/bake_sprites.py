"""Bake the editable .vox files into fast, lit, direction-specific atlas sprites."""

import argparse
import ctypes
import json
import math
import subprocess
import sys
import tempfile
import zlib
from itertools import product
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ramraid.common import ASSETS, AZIMUTH, ELEVATION, PIXELS, VOXELS, EL, EZ, read_json
from voxel import load_vox

PPV = PIXELS / VOXELS
U8 = np.ctypeslib.ndpointer(np.uint8, flags="C_CONTIGUOUS")
I32 = np.ctypeslib.ndpointer(np.int32, flags="C_CONTIGUOUS")


def renderer(tmp):
    file = Path(tmp) / "voxrender.so"
    subprocess.run(
        [
            "c++",
            "-std=c++17",
            "-O3",
            "-shared",
            "-fPIC",
            str(Path(__file__).with_name("raycast.cpp")),
            "-o",
            str(file),
        ],
        check=True,
    )
    lib = ctypes.CDLL(str(file))
    fn = lib.bake
    fn.argtypes = [
        U8,
        *[ctypes.c_int] * 3,
        I32,
        U8,
        *[ctypes.c_int] * 4,
        *[ctypes.c_double] * 4,
        U8,
    ]
    fn.restype = None
    return fn


def screen(pts, angle):
    a = AZIMUTH + angle
    x, y, z = pts.T
    return np.stack(
        [
            (x * math.cos(a) + y * math.sin(a)) * PPV,
            ((x * math.sin(a) - y * math.cos(a)) * EL - z * EZ) * PPV,
        ],
        axis=1,
    )


def lit(fn, a, origin, pal, angle):
    corners = np.array(list(product(*[(0, n) for n in a.shape]))) + origin
    bounds = screen(corners, angle)
    left, top = np.floor(bounds.min(axis=0)).astype(int) - 1
    w, h = np.ceil(bounds.max(axis=0)).astype(int) - [left, top] + 1
    pixels = np.zeros((h, w, 4), dtype=np.uint8)
    fn(
        a,
        *a.shape,
        np.ascontiguousarray(origin, dtype=np.int32),
        pal,
        w,
        h,
        left,
        top,
        PPV,
        AZIMUTH + angle,
        ELEVATION,
        angle,
        pixels,
    )
    im = Image.fromarray(pixels)
    crop = im.getbbox()
    return im.crop(crop), int(left + crop[0]), int(top + crop[1])


def shadow(a, origin, angle):
    pts = np.argwhere(a).astype(float) + np.array(origin) + 0.5
    # Opposite the world-space sun, transformed back into this model's axes.
    c, s = math.cos(angle), math.sin(angle)
    pts[:, 0] += pts[:, 2] * (0.56 * c - 0.36 * s) / 0.747
    pts[:, 1] += pts[:, 2] * (0.56 * s + 0.36 * c) / 0.747
    pts[:, 2] = 0
    pts = screen(pts, angle).astype(int)
    left, top = pts.min(axis=0) - 4
    w, h = pts.max(axis=0) - [left, top] + 5
    buf = np.zeros((h, w), dtype="uint8")
    buf[pts[:, 1] - top, pts[:, 0] - left] = 81
    alpha = (
        Image.fromarray(buf).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(0.95))
    )
    im = Image.new("RGBA", (w, h), (38, 34, 42))
    im.putalpha(alpha)
    return im, int(left), int(top)


def split_model(a, n, seed):
    pts = np.argwhere(a)
    rng = np.random.default_rng(seed)
    chosen = [pts[rng.integers(len(pts))]]
    distance = np.full(len(pts), np.inf)
    for _ in range(1, n):
        distance = np.minimum(distance, ((pts - chosen[-1]) ** 2).sum(axis=1))
        chosen.append(pts[np.argmax(distance * rng.uniform(0.85, 1.15, len(pts)))])
    ids = np.argmin(np.sum((pts[:, None, :] - np.array(chosen)[None, :, :]) ** 2, axis=2), axis=1)
    # First regions belong to the same broad side of the asset, leaving a readable bite.
    order = np.argsort([p[0] * 0.8 + p[2] * -0.65 for p in chosen])
    return [pts[ids == i] for i in order if np.any(ids == i)]


def fresh_cuts(whole, subvolume, palette, mat):
    # Newly exposed fracture surfaces pick a lighter pigment from the model's own palette.
    severed = np.zeros(whole.shape, dtype=bool)
    missing = (whole != 0) & (subvolume == 0)
    for axis in range(3):
        left = [slice(None)] * 3
        right = list(left)
        left[axis] = slice(0, -1)
        right[axis] = slice(1, None)
        severed[tuple(left)] |= missing[tuple(right)]
        severed[tuple(right)] |= missing[tuple(left)]
    face = severed & (subvolume != 0)
    out = subvolume.copy()
    target = np.array(
        {
            "wood": (210, 168, 115),
            "stone": (190, 183, 164),
            "straw": (230, 202, 133),
            "leaf": (146, 163, 88),
            "tile": (213, 158, 125),
        }.get(mat, (178, 165, 138))
    )
    colors = palette.astype(float)
    candidates = np.flatnonzero(colors.any(axis=1))
    for source in np.unique(subvolume[face]):
        fresh = colors[source] * 0.52 + target * 0.48
        index = candidates[np.argmin(((colors[candidates] - fresh) ** 2).sum(axis=1))]
        out[face & (subvolume == source)] = index
    return out


def tip(fragment, axis, angle):
    """Rotate a fracture about its centre and lower its new base onto the ground."""
    c, s = math.cos(angle), math.sin(angle)
    mat = (
        np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
        if axis == 0
        else np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
    )
    center = (np.array(fragment.shape) - 1) * 0.5
    ends = (np.array(list(product(*[(0, n - 1) for n in fragment.shape]))) - center) @ mat.T
    low = np.floor(ends.min(axis=0))
    high = np.ceil(ends.max(axis=0))
    shape = (high - low + 1).astype(int)
    dst = np.zeros(shape, dtype="uint8")
    grid = np.indices(shape).reshape(3, -1).T
    src = np.rint((grid + low) @ mat + center).astype(int)
    valid = np.all((src >= 0) & (src < fragment.shape), axis=1)
    dst[tuple(grid[valid].T)] = fragment[tuple(src[valid].T)]
    return dst, -np.array([shape[0] // 2, shape[1] // 2, 0])


def pack(frames, path):
    entries = []
    x = y = row = 0
    indices = {}
    for key, (im, dx, dy) in frames.items():
        if x + im.width > 1024:
            y += row + 1
            x = 0
            row = 0
        entries.append((im, x, y))
        indices[key] = [x, y, im.width, im.height, dx, dy]
        x += im.width + 1
        row = max(row, im.height)
    w = max(x + im.width for im, x, y in entries)
    atlas = Image.new("RGBA", (w, y + row))
    for im, x, y in entries:
        atlas.paste(im, (x, y))
    atlas.save(path, compress_level=6)
    return indices


def bake_one(fn, key, info):
    frames = {}
    offsets = []
    chip_points = None
    count = info["angles"]
    for pose, record in enumerate(info["poses"]):
        a, pal = load_vox(ASSETS / record["path"])
        origin = np.array(record["origin"])
        for i in range(count):
            angle = i * math.tau / count
            frames[f"i{pose}.{i}"] = lit(fn, a, origin, pal, angle)
            if pose == 0:
                frames[f"s{i}"] = shadow(a, origin, angle)
        if pose and chip_points is not None:
            # Poses have independently cropped volumes. Register the missing
            # piece to the pivot so a chipped rotor keeps turning on its base.
            local = chip_points - origin
            within = ((local >= 0) & (local < a.shape)).all(axis=1)
            chipped = a.copy()
            chipped[tuple(local[within].T)] = 0
            chipped = fresh_cuts(a, chipped, pal, info["material"])
            for i in range(count):
                frames[f"d{pose}.{i}"] = lit(fn, chipped, origin, pal, i * math.tau / count)
        if pose or not info["fractures"]:
            continue
        pieces = split_model(a, info["fractures"], zlib.crc32(key.encode()))
        chipped = a.copy()
        missing = max(1, len(pieces) // 4)
        if info.get("hazard") == "blade":
            chip_points = np.concatenate(pieces[:missing]) + origin
        for n, pts in enumerate(pieces):
            if n < missing:
                chipped[tuple(pts.T)] = 0
            lo = pts.min(axis=0)
            shape = pts.max(axis=0) - lo + 1
            raw = np.zeros_like(a)
            raw[tuple(pts.T)] = a[tuple(pts.T)]
            cut = fresh_cuts(a, raw, pal, info["material"])
            frag = np.ascontiguousarray(cut[tuple(slice(l, l + n) for l, n in zip(lo, shape))])
            center = np.array([shape[0] // 2, shape[1] // 2, 0])
            offsets.append(((lo + origin + center) / VOXELS).round(3).tolist())
            axis = 0 if shape[1] < shape[0] else 1
            sign = 1 if n % 2 == 0 else -1
            rest = math.pi / 2 if min(shape[:2]) < shape[2] else math.pi
            for letter, pitch in [("f", 0), ("t", sign * math.pi * 0.25), ("r", sign * rest)]:
                v, o = (frag, -center) if pitch == 0 else tip(frag, axis, pitch)
                for k in range(4):
                    frames[f"{letter}{n}.{k}"] = lit(fn, v, o, pal, k * math.pi / 2)
        chipped = fresh_cuts(a, chipped, pal, info["material"])
        for k in range(count):
            frames[f"d{k}"] = lit(fn, chipped, origin, pal, k * math.tau / count)
    return dict(frames=pack(frames, ASSETS / "sprites" / f"{key}.png"), fragments=offsets)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("models", nargs="*", help="Only rebake named catalog IDs")
    args = parser.parse_args()
    catalog = read_json(ASSETS / "catalog.json")
    path = ASSETS / "sprites" / "index.json"
    meta = read_json(path) if args.models and path.exists() else {}
    with tempfile.TemporaryDirectory() as tmp:
        fn = renderer(tmp)
        for key in args.models or catalog:
            meta[key] = bake_one(fn, key, catalog[key])
    path.write_text(json.dumps(meta, separators=(",", ":")))
    print(f"{len(meta)} sprite atlases ready.")
