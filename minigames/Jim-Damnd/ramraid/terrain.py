"""Shared road/ground geometry for tyre grip and the terrain artwork."""

import math
from collections import defaultdict


def streams(data):
    if "streams" in data:
        return data["streams"]
    return [dict(base=143, slope=0.10, wave=4, phase=20, **data["water"])]


def river(x, stream=None):
    if stream is None:
        return 143 + 0.10 * x + 4 * math.sin((x - 20) * 0.065)
    return (
        stream["base"]
        + stream["slope"] * x
        + stream["wave"] * math.sin((x - stream["phase"]) * 0.065)
    )


def curve(points):
    out = []
    for n in range(len(points) - 1):
        p0, p1, p2, p3 = (
            points[max(n - 1, 0)],
            points[n],
            points[n + 1],
            points[min(n + 2, len(points) - 1)],
        )
        steps = max(2, round(math.dist(p1, p2) / 2))
        for j in range(steps):
            t = j / steps
            out.append(
                tuple(
                    0.5
                    * (
                        (2 * b)
                        + (-a + c) * t
                        + (2 * a - 5 * b + 4 * c - d) * t * t
                        + (-a + 3 * b - 3 * c + d) * t**3
                    )
                    for a, b, c, d in zip(p0, p1, p2, p3)
                )
            )
    return out + [tuple(points[-1])]


def segment_distance(x, y, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    t = max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / max(0.0001, dx * dx + dy * dy)))
    return math.hypot(x - ax - t * dx, y - ay - t * dy)


class Terrain:
    def __init__(self, data):
        self.data = data
        self.streams = streams(data)
        self.segments = []
        self.road_hash = defaultdict(list)
        for road in data["roads"]:
            pts = curve(road["points"])
            half = road["width"] / 2
            for a, b in zip(pts, pts[1:]):
                entry = (*a, *b, half, road["kind"])
                self.segments.append(entry)
                for ix in range(
                    math.floor((min(a[0], b[0]) - half - 1) / 10),
                    math.floor((max(a[0], b[0]) + half + 1) / 10) + 1,
                ):
                    for iy in range(
                        math.floor((min(a[1], b[1]) - half - 1) / 10),
                        math.floor((max(a[1], b[1]) + half + 1) / 10) + 1,
                    ):
                        self.road_hash[ix, iy].append(entry)

    def surface(self, x, y):
        for stream in self.streams:
            if abs(y - river(x, stream)) >= 4:
                continue
            if any(abs(x - b) < 3.8 for b in stream["bridges"]):
                return "bridge"
            if abs(x - stream["ford"]) < 4.3:
                return "gravel"
            return "ford"
        for p in self.data.get("ground_patches", []):
            if abs(x - p["x"]) <= p["w"] / 2 and abs(y - p["y"]) <= p["h"] / 2:
                return "paving"
        for ax, ay, bx, by, w, _ in self.road_hash.get(
            (math.floor(x / 10), math.floor(y / 10)), ()
        ):
            if segment_distance(x, y, ax, ay, bx, by) <= w:
                return "road"
        for f in self.data["fields"]:
            if abs(x - f["x"]) <= f["w"] / 2 and abs(y - f["y"]) <= f["h"] / 2:
                return "soil"
        return "meadow"
