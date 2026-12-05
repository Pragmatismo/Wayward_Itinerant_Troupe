"""Game-scale rider volleys. Shots resolve at the ground point chosen at release."""

from dataclasses import dataclass
import math
from .common import turn
from .equipment import BERTHS, ITEMS

DEFENDERS = {"guard", "soldier", "archer"}
PEOPLE = DEFENDERS | {"farmer"}

# An arcade fire archer keeps the longbow's draw and projectile speed.
FIELD_WEAPONS = {**ITEMS, "firebow": {**ITEMS["firebow"], "reload": ITEMS["bow"]["reload"],
                                      "flight": ITEMS["bow"]["flight"]}}


@dataclass
class Shot:
    kind: str
    x: float
    y: float
    z: float
    tx: float
    ty: float
    tz: float
    duration: float
    target: object
    age: float = 0.0
    explosive: bool = False

    def at(self, t):
        arc = {"slinger": 1.8, "bow": 0.75, "firebow": 1.0, "trebuchet": 6.6}[self.kind]
        return (
            self.x + (self.tx - self.x) * t,
            self.y + (self.ty - self.y) * t,
            self.z + (self.tz - self.z) * t + 4 * arc * t * (1 - t),
        )


@dataclass
class Embers:
    ticks: int = 3
    next_tick: float = 0.55


def edge_distance(p, x, y):
    lx, ly = turn(x - p.x, y - p.y, -p.a)
    w, h = p.spec["footprint"]
    return math.hypot(max(0, abs(lx) - w / 2), max(0, abs(ly) - h / 2))


def targetable(p):
    if not p.alive:
        return False
    role = p.spec.get("behavior")
    if role:
        return role in DEFENDERS
    return (
        p.spec["solid"]
        and p.spec["strength_kj"] >= 1
        and p.spec["group"] not in ("Crops", "Livestock")
    )


class Riders:
    def __init__(self, fittings):
        self.fittings = fittings
        self.ready = [0.25, 0.48, 0.70]
        self.action = [0.0, 0.0, 0.0]
        self.aim = [0.0, 0.0, 0.0]
        self.shots = []
        self.fires = {}

    def target(self, race, reach):
        r = race.ram
        foes = []
        obstacles = []
        for p in race.world.query(r.x - reach, r.y - reach, r.x + reach, r.y + reach):
            if not targetable(p):
                continue
            if p is race.throne and (not race.valley.in_keep or p.hp <= 1):
                continue
            dx, dy = p.x - r.x, p.y - r.y
            dist = math.hypot(dx, dy)
            if dist > reach or dist < 1.4:
                continue
            if p.spec.get("behavior") in DEFENDERS:
                foes.append((dist, p.uid, p))
            else:
                across, ahead = turn(dx, dy, -r.angle)
                width = max(p.spec["footprint"]) / 2
                if ahead > 1.8 and abs(across) < 2.5 + width:
                    obstacles.append((ahead + abs(across) * 0.85, p.uid, p))
        choices = foes or obstacles
        return min(choices)[2] if choices else None

    def release(self, race, slot, kind, p):
        r = race.ram
        lx, ly, lz = BERTHS[slot]
        dx, dy = turn(lx, ly, r.angle)
        x, y = r.x + dx, r.y + dy
        spec = (FIELD_WEAPONS if race.arcade else ITEMS)[kind]
        dist = math.hypot(p.x - x, p.y - y)
        time = spec["flight"] * (0.55 + 0.65 * dist / spec["reach"])
        tx, ty = p.x + p.move_vx * time * 0.80, p.y + p.move_vy * time * 0.80
        self.shots.append(
            Shot(
                kind, x, y, lz + 1.4, tx, ty, p.z + (0.9 if "behavior" in p.spec else 0.55), time, p
            )
        )
        self.shots[-1].explosive = bool(race.boosts.get("blast", 0) and kind in ("bow", "firebow"))
        self.action[slot] = 0.36 if kind != "trebuchet" else 0.64
        self.aim[slot] = math.atan2(tx - x, ty - y)
        race.events.append(
            {"slinger": "sling", "bow": "bowshot", "firebow": "firebow", "trebuchet": "lob"}[kind]
        )

    def hit(self, race, p, damage, shot):
        if not targetable(p):
            return
        if p is race.throne:
            if not race.valley.in_keep:
                return
            damage = min(damage, max(0, p.hp - 1))  # Jim finishes the throne with the ram.
        if damage <= 0:
            return
        if damage >= p.hp:
            dx, dy = shot.tx - shot.x, shot.ty - shot.y
            mag = max(0.01, math.hypot(dx, dy))
            race.demolish(
                p,
                launch=(4.0 if shot.kind != "trebuchet" else 6.6, dx / mag, dy / mag),
                source=(shot.tx, shot.ty),
            )
        else:
            p.hp -= damage
            race.chip(p, source=(shot.tx, shot.ty))
            if (
                shot.kind == "firebow"
                and p.spec["material"] in ("wood", "straw", "leaf")
                and "behavior" not in p.spec
            ):
                self.fires[p] = Embers()

    def land(self, race, s):
        spec = ITEMS[s.kind]
        splash = 5.6 if s.explosive else spec.get("splash", 0)
        damage = 58 if s.explosive else spec["damage"]
        radius = max(0.9, splash)
        options = []
        for p in race.world.query(s.tx - radius, s.ty - radius, s.tx + radius, s.ty + radius):
            if not targetable(p) or abs(p.z - s.tz) > 3.4:
                continue
            distance = edge_distance(p, s.tx, s.ty)
            if distance <= radius:
                options.append((distance, p is not s.target, p.uid, p))
        for distance, _, __, p in sorted(options):
            self.hit(
                race,
                p,
                damage * (1 - 0.55 * distance / radius) if splash else damage,
                s,
            )
            if not splash:
                break
        race.puff(s.tx, s.ty, "ember" if s.explosive or s.kind == "firebow" else "dust", 18 if s.explosive else 9 if splash else 2)
        if splash:
            race.events.append("rockfall")

    def step(self, race, dt):
        for slot, kind in enumerate(self.fittings):
            if kind == "empty":
                continue
            self.action[slot] = max(0.0, self.action[slot] - dt)
            self.ready[slot] -= dt * (3.75 if race.boosts.get("rapid", 0) else 1)
            if self.ready[slot] > 0:
                continue
            spec = (FIELD_WEAPONS if race.arcade else ITEMS)[kind]
            p = self.target(race, spec["reach"])
            if p is None:
                self.ready[slot] = 0.18
            else:
                self.release(race, slot, kind, p)
                self.ready[slot] = spec["reload"]
        flying = []
        for s in self.shots:
            s.age += dt
            if s.age >= s.duration:
                self.land(race, s)
            else:
                flying.append(s)
        self.shots = flying
        for p, fire in list(self.fires.items()):
            if not p.alive:
                del self.fires[p]
                continue
            fire.next_tick -= dt
            if fire.next_tick > 0:
                continue
            fire.ticks -= 1
            fire.next_tick = 0.55
            damage = ITEMS["firebow"]["burn"] / 3
            if p is race.throne:
                damage = min(damage, max(0.0, p.hp - 1))
            if damage >= p.hp:
                race.demolish(p, source=(p.x, p.y))
            else:
                p.hp -= damage
                race.chip(p, source=(p.x, p.y))
            if not p.alive or not fire.ticks:
                del self.fires[p]
