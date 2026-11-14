"""Turn-preserving replay storage, interpolation and streaming JSON export."""
from __future__ import annotations

from collections import OrderedDict
from collections.abc import Sequence
from dataclasses import asdict, fields
import json
import math
from pathlib import Path
import threading
import zlib


class PackedFrames(Sequence):
    """Keep every turn of large battles without retaining millions of dicts."""
    def __init__(self):
        self._data = []
        self._cache = OrderedDict()
        self._lock = threading.RLock()

    def append(self, frame):
        self._data.append(zlib.compress(json.dumps(frame, separators=(",", ":")).encode(), level=1))

    def __len__(self):
        return len(self._data)

    def __getitem__(self, index):
        if isinstance(index, slice):
            return [self[i] for i in range(*index.indices(len(self)))]
        if index < 0:
            index += len(self)
        if not 0 <= index < len(self):
            raise IndexError(index)
        with self._lock:
            if index not in self._cache:
                self._cache[index] = json.loads(zlib.decompress(self._data[index]))
                if len(self._cache) > 3:
                    self._cache.popitem(last=False)
            self._cache.move_to_end(index)
            return self._cache[index]


def along_path(points, fraction):
    if not points:
        return 0., 0.
    lengths = [math.dist(a, b) for a, b in zip(points, points[1:])]
    remaining = max(0., min(1., fraction)) * sum(lengths)
    for start, end, length in zip(points, points[1:], lengths):
        if remaining <= length and length > 1e-9:
            ratio = remaining / length
            return start[0] + (end[0] - start[0]) * ratio, start[1] + (end[1] - start[1]) * ratio
        remaining -= length
    return tuple(points[-1])


def interpolate_frame(previous, current, fraction=1., tail=0.):
    """Create a display frame without altering either authoritative turn."""
    fraction = max(0., min(1., fraction))
    result = dict(current)
    result["render_time"] = current["turn"] - 1 + fraction + tail
    previous_units = {u["id"]: u for u in previous.get("units", [])}
    units = []
    for unit in current.get("units", []):
        item = dict(unit)
        before = previous_units.get(unit["id"], unit)
        path = unit.get("path") or [(before["x"], before["y"]), (unit["x"], unit["y"])]
        # Dashes finish early in their turn, while their trail continues fading.
        amount = min(1., fraction / .85) if unit.get("rapid") else fraction
        item["x"], item["y"] = along_path(path, amount)
        for key in ("thirst_ratio", "fullness_ratio", "charge1", "charge2"):
            item[key] = before.get(key, 0) + (unit.get(key, 0) - before.get(key, 0)) * fraction
        if fraction < 1 and before.get("status") == "waiting" and unit.get("status") == "waiting":
            item["status"] = "waiting"
        units.append(item)
    result["units"] = units
    old_locusts = {l["id"]: l for l in previous.get("locusts", [])}
    locusts = []
    for locust in current.get("locusts", []):
        item = dict(locust)
        before = old_locusts.get(locust["id"], locust)
        item["x"] = before["x"] + (locust["x"] - before["x"]) * fraction
        item["y"] = before["y"] + (locust["y"] - before["y"]) * fraction
        # During movement, use its real interpolated position, not a leaf badge.
        if fraction < 1:
            item["leaf"] = None
        locusts.append(item)
    result["locusts"] = locusts
    old_items = previous.get("apparatus", [])
    result["apparatus"] = [dict(item, x=old_items[i]["x"] + (item["x"] - old_items[i]["x"]) * fraction,
                                y=old_items[i]["y"] + (item["y"] - old_items[i]["y"]) * fraction)
                           if i < len(old_items) else dict(item) for i, item in enumerate(current.get("apparatus", []))]
    return result


def result_summary(result):
    summary = {field.name: getattr(result, field.name) for field in fields(result) if field.name != "frames"}
    summary.update(saved_percent=result.saved_percent, medal=result.medal, score=result.score)
    return summary


def write_replay(path, config, result):
    """Stream turn data so exporting a large replay does not unpack it all."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8") as stream:
        stream.write('{"config":')
        json.dump(asdict(config), stream)
        stream.write(',"result":')
        summary = json.dumps(result_summary(result))
        stream.write(summary[:-1] + ',"frames":[')
        for index, frame in enumerate(result.frames):
            if index:
                stream.write(",")
            json.dump(frame, stream, separators=(",", ":"))
        stream.write("]}}")
