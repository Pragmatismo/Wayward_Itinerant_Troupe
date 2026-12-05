"""Coordinates are metres, north is +Y and positive headings turn clockwise."""

from math import cos, sin, radians
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
PIXELS = 26
VOXELS = 10
AZIMUTH = radians(12)
ELEVATION = radians(47)
CA, SA = cos(AZIMUTH), sin(AZIMUTH)
EL, EZ = sin(ELEVATION), cos(ELEVATION)
WIDTH, HEIGHT = 1152, 720


def project(x, y, z=0.0):
    return ((x * CA + y * SA) * PIXELS, (x * SA - y * CA) * PIXELS * EL - z * PIXELS * EZ)


def unproject(u, v):
    a, b = u / PIXELS, v / (PIXELS * EL)
    return (a * CA + b * SA, a * SA - b * CA)


def turn(x, y, angle):
    c, s = cos(angle), sin(angle)
    return (x * c + y * s, -x * s + y * c)


def read_json(path):
    return json.loads(Path(path).read_text(encoding="utf8"))


def write_json(path, data):
    Path(path).write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf8")


def placement_height(key, spec):
    if "mount" in spec:
        return spec["mount"]["height"]
    if "placement_z" in spec:
        return spec["placement_z"]
    return (5.51 if key == "vent" else 3.25) if spec.get("roof") else 0
