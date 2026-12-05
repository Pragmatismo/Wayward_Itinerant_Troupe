"""An integer-grid modelling brush and a single-model MagicaVoxel v150 reader/writer."""

from math import ceil, floor, sqrt
from pathlib import Path
import struct
import numpy as np

# Each pigment has three close tones. Materials, grain and masonry courses
# are placed by the model, independently of the screen-space lighting.
PIGMENTS = {
    "bark": "674432",
    "oak": "a16b3d",
    "honey": "c18b4b",
    "cut": "d3a766",
    "darkwood": "684534",
    "beam": "815539",
    "cedar": "a6593c",
    "redwood": "9d4535",
    "plank": "ab7854",
    "cream": "e5cf9f",
    "plaster": "d9c6a0",
    "lime": "b8b49a",
    "stone": "96948b",
    "flint": "777c80",
    "chalk": "b7b2a0",
    "mortar": "666a69",
    "iron": "4b535a",
    "steel": "84939a",
    "brass": "c48c3f",
    "gold": "e7b745",
    "thatch": "c7a15a",
    "straw": "e0bc6c",
    "rye": "ae8647",
    "clay": "b95940",
    "tile": "ca7350",
    "slate": "64727b",
    "char": "463c38",
    "soil": "846342",
    "leaf": "5b853f",
    "moss": "739648",
    "leafdark": "43683c",
    "leaflight": "93ad51",
    "grass": "8d9c48",
    "apple": "ca4936",
    "ruby": "973944",
    "burgundy": "893e50",
    "linen": "deca9a",
    "skin": "d0a17c",
    "skin2": "ad7857",
    "hair": "594236",
    "green": "397356",
    "sage": "7f9870",
    "indigo": "4c5d72",
    "teal": "527c7b",
    "wool": "e1d9bf",
    "coal": "424349",
    "hide": "af7852",
    "pink": "d39986",
    "flower": "d795b1",
    "blue": "68849e",
    "water": "497d88",
    "glass": "486877",
    "white": "f1e1bf",
    "copper": "bd7541",
    "umber": "654f3e",
    "grain": "dab264",
    "marigold": "e69838",
    "saffron": "f1cb69",
    "petrol": "296a74",
    "aqua": "83d0cd",
    "orchid": "ab8dbe",
    "velvet": "60415d",
    "jade": "508d71",
    "ember": "f09257",
    "auburn": "985233",
    "silver": "b3c2c6",
    "bluestone": "758794",
    "sandstone": "ba9e79",

}
COLORS = [(0, 0, 0)]
BASE = {}
for key, rgb in PIGMENTS.items():
    BASE[key] = len(COLORS)
    v = tuple(bytes.fromhex(rgb))
    COLORS.extend([tuple(max(0, min(255, round(c * k))) for c in v) for k in (0.94, 1, 1.055)])
PALETTE = (COLORS + [(0, 0, 0)] * 256)[:256]


def ink(material, tone=1):
    return BASE[material] + max(0, min(2, int(tone)))


class Brush:
    def __init__(self):
        self.vox = {}

    def dot(self, x, y, z, mat, tone=1):
        self.vox[round(x), round(y), round(z)] = ink(mat, tone) if isinstance(mat, str) else mat

    def box(self, x0, y0, z0, x1, y1, z1, mat, tone=1):
        color = ink(mat, tone) if isinstance(mat, str) else mat
        for x in range(round(x0), round(x1) + 1):
            for y in range(round(y0), round(y1) + 1):
                for z in range(round(z0), round(z1) + 1):
                    self.vox[x, y, z] = color

    def ell(self, cx, cy, cz, rx, ry, rz, mat, tone=1):
        color = ink(mat, tone) if isinstance(mat, str) else mat
        for x in range(ceil(cx - rx), floor(cx + rx) + 1):
            for y in range(ceil(cy - ry), floor(cy + ry) + 1):
                k = 1 - ((x - cx) / rx) ** 2 - ((y - cy) / ry) ** 2
                if k < 0:
                    continue
                dz = rz * sqrt(k)
                for z in range(ceil(cz - dz), floor(cz + dz) + 1):
                    self.vox[x, y, z] = color

    def line(self, a, b, r, mat, tone=1):
        steps = max(abs(b[i] - a[i]) for i in range(3))
        n = max(1, ceil(steps * 1.3))
        for i in range(n + 1):
            p = [a[j] + (b[j] - a[j]) * i / n for j in range(3)]
            self.ell(*p, *([r] * 3), mat, tone)

    def add(self, other, x=0, y=0, z=0, rot=0):
        for (a, b, c), color in other.vox.items():
            if rot == 1:
                a, b = b, -a
            elif rot == 2:
                a, b = -a, -b
            elif rot == 3:
                a, b = -b, a
            self.vox[a + x, b + y, c + z] = color

    def array(self):
        points = np.array(list(self.vox), dtype=int)
        low = points.min(axis=0)
        shape = points.max(axis=0) - low + 1
        a = np.zeros(shape, dtype=np.uint8)
        a[tuple((points - low).T)] = list(self.vox.values())
        return a, low.tolist()


def chunk(tag, data, children=b""):
    return tag + struct.pack("<II", len(data), len(children)) + data + children


def save_vox(path, brush):
    a, origin = brush.array()
    p = np.argwhere(a).astype(np.uint8)
    entries = np.column_stack((p, a[tuple(p.T)])).astype(np.uint8).tobytes()
    rgba = b"".join(bytes((*col, 255)) for col in PALETTE[1:]) + b"\0" * 4
    payload = (
        chunk(b"SIZE", struct.pack("<3i", *a.shape))
        + chunk(b"XYZI", struct.pack("<I", len(p)) + entries)
        + chunk(b"RGBA", rgba)
    )
    Path(path).write_bytes(b"VOX " + struct.pack("<I", 150) + chunk(b"MAIN", b"", payload))
    return origin


def load_vox(path):
    data = Path(path).read_bytes()
    if data[:4] != b"VOX ":
        raise ValueError(f"Invalid VOX file: {path}")
    pos = 8
    pal = np.array(PALETTE, dtype=np.uint8)
    a = None
    while pos + 12 <= len(data):
        tag, ln, _ = struct.unpack_from("<4sII", data, pos)
        pos += 12
        if tag == b"SIZE":
            shape = struct.unpack_from("<III", data, pos)
        if tag == b"XYZI":
            if a is not None:
                raise ValueError("Export a single-model .vox file for each piece")
            count = struct.unpack_from("<I", data, pos)[0]
            cells = np.frombuffer(data, dtype=np.uint8, count=count * 4, offset=pos + 4).reshape(
                -1, 4
            )
            a = np.zeros(shape, dtype=np.uint8)
            a[tuple(cells[:, :3].T)] = cells[:, 3]
        if tag == b"RGBA":
            pal[1:] = np.frombuffer(data, dtype=np.uint8, count=1024, offset=pos).reshape(-1, 4)[
                :255, :3
            ]
        pos += ln
    if a is None:
        raise ValueError(f"Missing voxels: {path}")
    return a, pal
