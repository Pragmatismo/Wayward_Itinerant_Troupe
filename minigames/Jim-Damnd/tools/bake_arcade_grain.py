"""Bake one seamless neutral grain tile for the procedural terrain painter."""
from pathlib import Path
import numpy as np
from PIL import Image

rng = np.random.default_rng(1621)
size = 320
y, x = np.mgrid[:size,:size]
def smooth(cells):
    vals = rng.uniform(-1, 1, (cells, cells))
    u, v = x * cells / size, y * cells / size
    i, j = u.astype(int), v.astype(int)
    a, b = u - i, v - j
    a = a * a * (3 - 2 * a)
    b = b * b * (3 - 2 * b)
    return ((1 - b) * ((1 - a) * vals[j, i] + a * vals[j, (i + 1) % cells]) +
            b * ((1 - a) * vals[(j + 1) % cells, i] + a * vals[(j + 1) % cells, (i + 1) % cells]))
tone = 219 + 15 * smooth(5) + 12 * smooth(17) + 8 * smooth(54) + rng.normal(0, 3, (size, size))
for _ in range(1150):
    j, i = rng.integers(0, size, 2)
    tone[j, i] -= 13
    tone[(j - 1) % size, (i - 1) % size] -= 8
    tone[(j - 1) % size, i] += 10
im = Image.fromarray(np.uint8(np.clip(tone, 0, 255)))
im.save(Path(__file__).resolve().parents[1] / "assets/arcade/ground-grain.png")
