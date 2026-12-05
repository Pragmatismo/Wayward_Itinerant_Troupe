"""Jim's hand-thrown arcade items. Each shot keeps the heading it had at release."""
from dataclasses import dataclass
from typing import NamedTuple
import math

from .defence import clipped_segment
from .riders import edge_distance, targetable


class ThrowSpec(NamedTuple):
    rank: int
    speed: float
    reach: float
    damage: float
    splash: float
    sound: str


THROWS = {
    "rock": ThrowSpec(1, 39, 30, 12, 0, "sling"),
    "bomb": ThrowSpec(2, 41, 34, 40, 4.5, "lob"),
    "rocket": ThrowSpec(3, 66, 54, 75, 6.5, "firebow"),
}


@dataclass
class Throw:
    kind: str
    x: float
    y: float
    dx: float
    dy: float
    distance: float = 0.0

    @property
    def tx(self):
        return self.x + self.dx * self.distance

    @property
    def ty(self):
        return self.y + self.dy * self.distance

    @property
    def height(self):
        f = self.distance / THROWS[self.kind].reach
        if self.kind == "rocket":
            return 2.45
        arc = 2.1 if self.kind == "bomb" else 1.1
        return .35 + 2.1 * (1-f) + 4 * arc * f * (1-f)

    def step(self, race, dt):
        spec = THROWS[self.kind]
        before = self.distance
        length = min(spec.speed * dt, spec.reach - before)
        x0, y0 = self.tx, self.ty
        x1, y1 = x0 + self.dx * length, y0 + self.dy * length
        first = None
        for p in race.world.query(min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)):
            if not targetable(p) or p.z > 2.6:
                continue
            w, h = p.spec["footprint"]
            span = clipped_segment(x0, y0, x1, y1, p.x, p.y, p.a, w + .25, h + .25)
            if span is not None and (first is None or (span[0], p.uid) < first[:2]):
                first = (span[0], p.uid, p)
        self.distance = before + length * (first[0] if first else 1)
        if first is None and self.distance < spec.reach - 1e-7:
            return True
        if first:
            race.riders.hit(race, first[2], spec.damage, self)
        x, y = self.tx, self.ty
        radius = spec.splash
        if radius:
            pieces = race.world.query(x - radius, y - radius, x + radius, y + radius)
            for p in sorted(pieces, key=lambda part: part.uid):
                if (first and p is first[2]) or not targetable(p) or p.z > 3.4:
                    continue
                dist = edge_distance(p, x, y)
                if dist <= radius:
                    race.riders.hit(race, p, spec.damage * (1 - .6 * dist / radius), self)
            race.puff(x, y, "ember", 18, speed=radius)
            race.events.append("rockfall")
        else:
            race.puff(x, y, "dust", 3)
        return False


def launch(ram, kind):
    dx, dy = math.sin(ram.angle), math.cos(ram.angle)
    return Throw(kind, ram.x + dx * 1.65, ram.y + dy * 1.65, dx, dy)
