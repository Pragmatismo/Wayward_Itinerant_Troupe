"""Endless-run streaming, field fittings, treasure and arcade power rules."""
from concurrent.futures import ThreadPoolExecutor
from threading import Event
from collections import deque
from dataclasses import replace
import math
from .arcade_map import WIDTH, SPAN, FITTINGS, Token, dice, plan, seam
from .world import World
from .riders import DEFENDERS
from .throwing import THROWS
from .equipment import CHASSIS_KG, ITEMS, PARTS, Loadout, stats

POWERS = {
    "haste": ("Wild Gallop", 7.0, (96, 235, 222)),
    "might": ("Giant’s Grip", 10.0, (255, 185, 83)),
    "ward": ("Unbreakable", 8.0, (184, 166, 255)),
    "breach": ("Wallbreaker", 6.0, (255, 103, 85)),
    "blast": ("Blast Arrows", 11.0, (255, 156, 86)),
    "rapid": ("Arrow Storm", 10.0, (125, 221, 251)),
}
ORDERS = {slot: [p["id"] for p in PARTS[slot]] for slot in ("head", "shaft", "bearers")}
WEAPONS = [p["id"] for p in PARTS["riders"]]
CREW_ORDER = (("rider1", "slinger"), ("rider1", "bow"), ("rider2", "bow"), ("rider1", "firebow"),
              ("rider2", "firebow"), ("rider3", "trebuchet"))
AHEAD = 3
STRIDE = 65536


STOCK = stats(Loadout())
NOTICE_TIME = 3.15
PART_NAMES = {"head": "Head", "shaft": "Shaft", "bearers": "Bearers", "riders": "Riders"}


def arcade_stats(fit, head_stars=0, shaft_stars=0):
    """Field fittings are cumulative. The workshop still offers specialist trade-offs."""
    def tiers(slot):
        choices = ORDERS[slot]
        return [ITEMS[k] for k in choices[:choices.index(getattr(fit, slot))+1]]

    crews = tiers("bearers")
    mass = CHASSIS_KG + sum(max(p["kg"] for p in tiers(s)) for s in ORDERS)
    mass += sum(ITEMS[k]["kg"] for k in fit.riders)
    physical = stats(fit)
    return replace(physical, mass=mass, hull=physical.hull + 12*shaft_stars,
                   impact=physical.impact + 3*head_stars,
                   armour=max(c["armour"] for c in crews),
                   drive=STOCK.drive * (mass / STOCK.mass) * max(c["pull"] for c in crews),
                   cadence_limit=STOCK.cadence_limit * max(c["pace"] for c in crews))


def next_fitting(fit, kind):
    if kind == "riders":
        return next(((berth, item) for berth, item in CREW_ORDER
                     if WEAPONS.index(getattr(fit, berth)) < WEAPONS.index(item)), None)
    choices = ORDERS[kind]
    i = choices.index(getattr(fit, kind)) + 1
    return (kind, choices[i]) if i < len(choices) else None


def make_zone(seed, n, catalog, kits, grain=None):
    data = plan(seed, n)
    world = World(data, catalog, kits)
    world.number = n
    # Compounds expand into real wall and trap footprints. Give ground troops
    # caught by a neighbouring stamp an open spot beside their original post.
    for guard in world.actors:
        if guard.z > .1 or guard.spec["behavior"] not in DEFENDERS:
            continue
        if world.free_for_actor(guard.x, guard.y):
            continue
        def nearby_posts():
            for radius in (1.25, 2.5, 3.75, 5, 7):
                for direction in range(12):
                    angle = (direction + guard.uid) * math.tau / 12
                    yield guard.x + radius*math.cos(angle), guard.y + radius*math.sin(angle)
        for x, y in nearby_posts():
            if (1 < x < WIDTH-1 and n*SPAN+1 < y < (n+1)*SPAN-1 and world.free_for_actor(x, y)):
                guard.x, guard.y = guard.home = (x, y)
                world.index(guard)
                break
    # Double wall strength every ten late zones, then grow linearly to keep
    # very deep districts playable. A gate is always a softer point of entry.
    decades = max(0, (n - 19) / 10)
    late_strength = 2 ** min(4, decades) + 4 * max(0, decades - 4)
    for p in world.pieces:
        p.uid += n * STRIDE
        if (p.spec["group"].endswith("keep") or p.spec["group"] == "Field defences"
                or "cover_height" in p.spec):
            p.hp *= 1 + .12 * math.log2(1 + n)
            p.hp *= min(3, late_strength) if p.key.endswith("_gate") else late_strength
    world.initial_hp = tuple(p.hp for p in world.pieces)
    owners = {p.owner: p for p in world.pieces if p.key == "pay_chest"}
    world.secrets = {owners[o].uid: k for o, k in data["hidden"]}
    fence = set(data["fence_ids"])
    world.boundary = [p for p in world.pieces if p.owner in fence]
    owners = {p.owner for p in world.pieces if p.key.endswith("_throne")}
    world.castle_walls = {owner: [] for owner in owners}
    for p in world.pieces:
        if p.owner in owners and p.key.endswith(("_wall", "_window", "_curtain", "_slit")):
            world.castle_walls[p.owner].append(p)
    world.tokens = list(data["tokens"])
    world.floors = [(*f[:-1], data["placements"][f[-1]]["piece"]) for f in world.floors]
    world.paint = None
    if grain is not None:
        from .arcade_ground import bake
        world.paint = bake(data, grain, seed)
    return world


class Stream:
    """Live spatial index. Workers publish complete zones, never mutate live simulation state."""
    def __init__(self, seed, catalog, kits, grain=None, warm_art=None):
        self.seed, self.catalog, self.kits, self.grain = seed, catalog, kits, grain
        self.terrain = self
        self.zones = {0: make_zone(seed, 0, catalog, kits, grain)}
        self.pending = {}
        self.actors = []
        self.floors = []
        self.low = 0
        self.high = 0
        self.cancelled = Event()
        self.warm_art = warm_art
        self.closed = False
        self.position = 0
        self.archive = {}
        self.return_floor = 0
        self.pool = ThreadPoolExecutor(max_workers=1, thread_name_prefix="valley-builder")
        self.refresh()
        self.request(0)

    def refresh(self):
        self.actors = [p for z in self.zones.values() for p in z.actors]
        self.floors = [f for z in self.zones.values() for f in z.floors]
        self.low = min(self.zones) * SPAN
        self.high = (max(self.zones) + 1) * SPAN

    def build(self, n):
        zone = make_zone(self.seed, n, self.catalog, self.kits, self.grain)
        if self.warm_art:
            self.warm_art(zone, self.cancelled)
        return zone

    def request(self, n):
        for i in range(max(self.return_floor, n - 1), n + AHEAD + 1):
            if i not in self.zones and i not in self.pending:
                self.pending[i] = self.pool.submit(self.build, i)

    def retire(self, i):
        z = self.zones.pop(i)
        if i < self.return_floor:
            return
        # Store just the changes. Rebuild geometry and ground art from the seed on return.
        damage = [(j, p.hp if p.alive else None, p.chipped)
                  for j, p in enumerate(z.pieces) if not p.alive or p.hp != z.initial_hp[j]]
        self.archive[i] = damage, z.tokens, z.secrets

    def restore(self, z):
        saved = self.archive.pop(z.number, None)
        if saved is None:
            return
        damage, z.tokens, z.secrets = saved
        for j, hp, chipped in damage:
            p = z.pieces[j]
            if hp is None:
                z.remove(p)
            else:
                p.hp, p.chipped = hp, chipped

    def poll(self, n, return_floor=None):
        if self.closed:
            return
        floor = max(0, n - 1) if return_floor is None else return_floor
        if floor > self.return_floor:
            for i in tuple(self.archive):
                if i < floor:
                    del self.archive[i]
        self.return_floor = floor
        low, high = max(floor, n - 1), n + AHEAD
        changed = False
        if self.pending:
            for i in tuple(self.pending):
                future = self.pending[i]
                if not future.done():
                    break
                zone = future.result()
                del self.pending[i]
                if low <= i <= high:
                    self.restore(zone)
                    self.zones[i] = zone
                    changed = True
        self.position = n
        for i in tuple(self.zones):
            if i < low or i > high:
                self.retire(i)
                changed = True
        self.request(n)
        if changed:
            self.refresh()

    def close(self):
        if not self.closed:
            self.closed = True
            self.cancelled.set()
            self.pool.shutdown(wait=False, cancel_futures=True)
            self.pending.clear()

    def nearby(self, y0, y1):
        for i in range(max(0, math.floor((y0 - 12) / SPAN)), math.floor((y1 + 12) / SPAN) + 1):
            z = self.zones.get(i)
            if z is not None:
                yield z

    def query(self, x0, y0, x1, y1):
        found = set()
        for z in self.nearby(y0, y1):
            found.update(z.query(x0, y0, x1, y1))
        return found

    def remove(self, p):
        self.zones[p.uid // STRIDE].remove(p)

    def index(self, p):
        self.zones[p.uid // STRIDE].index(p)

    def free_for_actor(self, x, y):
        return all(z.free_for_actor(x, y) for z in self.nearby(y, y))

    def surface(self, x, y):
        z = self.zones.get(max(0, int(y // SPAN)))
        if z:
            for cx, cy, rx, ry in z.data["tar"]:
                if ((x-cx)/rx)**2 + ((y-cy)/ry)**2 <= 1:
                    return "tar"
            return z.terrain.surface(x, y)
        return "meadow"


class Arcade:
    def __init__(self, mode, seed, catalog, kits, grain=None, warm_art=None):
        if mode not in ("timed", "destruction"):
            raise ValueError("Unknown arcade mode")
        self.mode, self.seed = mode, seed
        self.world = Stream(seed, catalog, kits, grain, warm_art)
        self.data = dict(width=WIDTH, length=SPAN, spawn=[seam(seed, 0), 6], seconds=30.0 if mode == "timed" else 0.0)
        self.health = 100.0
        self.cleared = 0
        self.current = 0
        self.earned = {}
        self.missed = set()
        self.stashed_loot = {}
        self.live_range = (0, 0)
        self.stage_at = -10.0
        self.stage_name = self.world.zones[0].data["name"]
        self.coin_points = 75
        self.mastery = {"head": 0, "shaft": 0}
        self.notices = deque()
        self.notice_at = 0.0
        self.salute_at = -20.0
        self.salute_seed = 0
        self.falling_walls = deque()

    @staticmethod
    def quota(n):
        return 450 + min(3000, n * 100)

    def remaining_points(self, n):
        if n < self.cleared and n not in self.missed:
            return 0
        return max(0, self.quota(n) - self.earned.get(n, 0))

    def credit(self, n, points):
        if self.remaining_points(n) == 0:
            return
        self.earned[n] = min(self.quota(n), self.earned.get(n, 0) + points)
        if n in self.missed and self.earned[n] == self.quota(n):
            self.missed.remove(n)
            del self.earned[n]

    def value(self, p):
        if p.key.endswith("_throne"):
            return 2400 + 125 * min(24, p.uid // STRIDE)
        value = p.spec["points"]
        if (p.spec["group"].endswith("keep") or p.spec["group"] == "Field defences"
                or "cover_height" in p.spec):
            return max(70, value * 2)
        if p.key == "pay_chest":
            return 160
        return value

    def uncover(self, race, p):
        z = self.world.zones[p.uid // STRIDE]
        kind = z.secrets.pop(p.uid, None)
        if kind:
            z.tokens.append(Token(kind, p.x, p.y))
            race.puff(p.x, p.y, "metal", 8)

    def refit(self, race, kind, fitting=None):
        label = PART_NAMES[kind]
        if fitting:
            slot, item = fitting
            race.loadout = race.loadout.fit(slot, item)
            name = ITEMS[item]["name"]
        else:
            self.mastery[kind] += 1
            name = f"{ITEMS[getattr(race.loadout, kind)]['name']} +{self.mastery[kind]}"
        old = race.rig
        rig = arcade_stats(race.loadout, self.mastery["head"], self.mastery["shaft"])
        race.rig = rig
        r = race.ram
        r.inertia *= rig.mass / r.mass
        r.mass, r.drive_force, r.cadence_limit = rig.mass, rig.drive, rig.cadence_limit
        r.reverse_assist = rig.drive / STOCK.drive
        if self.health > 0:
            self.health = min(rig.hull, self.health + rig.hull - old.hull)
        self.arm(race)
        if not self.notices:
            self.notice_at = race.time
        self.notices.append((label + " Improved!", name.upper()))
        return name

    def throne_broken(self, race, throne):
        zone = self.world.zones[throne.uid // STRIDE]
        rng = dice(self.seed, throne.uid, "royal spoils")
        eligible = [(kind, next_fitting(race.loadout, kind)) for kind in FITTINGS]
        eligible = [(kind, fitting) for kind, fitting in eligible if fitting is not None]
        kind, fitting = rng.choice(eligible) if eligible else (rng.choice(("head", "shaft")), None)
        self.refit(race, kind, fitting)
        race.ram.stamina = 100.0
        self.salute_at, self.salute_seed = race.time, rng.randrange(1 << 30)
        race.events.append("royal_salute")

        # Only bays belonging to this keep's assembly can be chosen. Prioritise a
        # couple near the dais so the first collapses are visible from the ram.
        bays = [p for p in zone.castle_walls.get(throne.owner, ()) if p.alive]
        bays.sort(key=lambda p: (math.hypot(p.x-throne.x, p.y-throne.y), p.uid))
        if not bays:
            return
        close = rng.sample(bays[:10], min(3, len(bays[:10])))
        rest = [p for p in bays if p not in close]
        chosen = close + rng.sample(rest, min(rng.randint(2,5), len(rest)))
        race.demolish(chosen[0], collapse=True, source=(throne.x, throne.y))
        for i, p in enumerate(chosen[1:], 1):
            self.falling_walls.append((race.time+.16*i, zone.number, p, (throne.x, throne.y)))

    def rewards_tick(self, race):
        if self.notices and race.time - self.notice_at >= NOTICE_TIME:
            self.notices.popleft()
            self.notice_at = race.time
        while self.falling_walls and self.falling_walls[0][0] <= race.time:
            _, zone_id, wall, origin = self.falling_walls.popleft()
            if zone_id in self.world.zones and wall.alive:
                race.demolish(wall, collapse=True, source=origin)

    def collect(self, race, t):
        from .game import Note
        kind = t.kind
        if kind in THROWS:
            old = race.held_item
            if old and THROWS[old].rank >= THROWS[kind].rank:
                return False
            race.held_item = kind
            race.events.append("boon")
            if old:
                t.kind = old  # Leave the weaker item on the ground at the swap.
            return old is None
        zone = max(0, int(t.y // SPAN))
        if kind in POWERS:
            name, duration, _ = POWERS[kind]
            race.boosts[kind] = duration
            if kind in ("blast", "rapid"):
                race.riders.ready[0] = min(.10, race.riders.ready[0])
            if kind == "haste":
                race.ram.vx += 4 * math.sin(race.ram.angle)
                race.ram.vy += 4 * math.cos(race.ram.angle)
            self.arm(race)
        elif kind == "treasure":
            race.award(225, zone)
            name = "+250"
        elif kind == "repair":
            self.health = min(race.rig.hull, self.health + race.rig.hull * .25)
            name = "Field repairs"
        else:
            fitting = next_fitting(race.loadout, kind)
            if fitting:
                self.refit(race, kind, fitting)
                race.award(25, zone)
                race.events.append("boon")
                return True
            race.award(300, zone)
            name = "Spare fittings  +300"
        race.award(25, zone)
        race.notes.append(Note(name.upper(), t.x, t.y, 1.45, "loot"))
        race.events.append("coin" if kind == "treasure" else "boon")
        return True

    def arm(self, race):
        fit = race.loadout
        # A power always has an archer to fire it, even on a completely bare carriage.
        if (race.boosts["rapid"] or race.boosts["blast"]) and not any(k in ("bow", "firebow") for k in fit.riders):
            berth = next((i for i, item in enumerate(fit.riders, 1) if item == "empty"), None)
            if berth is not None:
                fit = fit.fit("rider"+str(berth), "bow")
        race.display_fit = fit
        race.riders.fittings = fit.riders

    def advance(self, race, start):
        self.rewards_tick(race)
        if self.health <= 0:
            race.status = "wrecked"
            race.break_ram()
            return
        r = race.ram
        for z in self.world.nearby(r.y - 3, r.y + 3):
            for t in tuple(z.tokens):
                if abs(t.y - r.y) < 3.15 and math.hypot(t.x - r.x, t.y - r.y) < 3.15:
                    if self.collect(race, t):
                        z.tokens.remove(t)
        if self.mode == "timed" and race.remaining <= 1e-7:
            race.status = "timeout"
            race.break_ram()
            return
        z = self.world.zones.get(self.cleared)
        gate_y = (self.cleared + 1) * SPAN - 4
        if z and start[1] < gate_y <= r.y:
            x = start[0] + (r.x - start[0]) * (gate_y - start[1]) / (r.y - start[1])
            bays = [p for p in z.boundary if abs(p.x - x) <= p.spec["footprint"][0] / 2 + 1e-6]
            if bays and all(not p.alive for p in bays):
                if self.remaining_points(self.cleared):
                    self.missed.add(self.cleared)
                else:
                    self.earned.pop(self.cleared, None)
                self.cleared += 1
                if len(self.missed) >= 3:
                    race.status = "quota"
                    race.break_ram()
                    return
                self.stage_at = race.time
                self.stage_name = self.world.zones[self.cleared].data["name"] if self.cleared in self.world.zones else ""
                if self.mode == "timed":
                    race.remaining = min(44, race.remaining + max(15, 23 - min(8, self.cleared // 2)))
                race.events.append("checkpoint")
        self.current = min(self.cleared, max(0, int((r.y + 4) // SPAN)))
        floor = min(self.missed, default=max(0, self.cleared - 1))
        floor = min(floor, max(0, self.cleared - 1))
        # Let the ram drive back out of a newly cleared old zone.
        floor = max(self.world.return_floor, min(floor, self.current))
        if self.world.position != self.current or self.world.pending or floor != self.world.return_floor:
            self.world.poll(self.current, floor)
        if self.current in self.world.zones:
            self.stage_name = self.world.zones[self.current].data["name"]
        race.data["length"] = self.world.high
        bounds = (self.world.low, self.world.high)
        if self.live_range != bounds:
            self.live_range = bounds
            race.ruins[:] = [v for v in race.ruins if bounds[0] <= v[1] < bounds[1]]
            loose = []
            for v in race.loot:
                n = v.zone if v.zone is not None else int(v.y // SPAN)
                if n in self.world.zones:
                    loose.append(v)
                elif n >= floor:
                    self.stashed_loot.setdefault(n, []).append(v)
            for n in tuple(self.stashed_loot):
                if n in self.world.zones:
                    loose.extend(self.stashed_loot.pop(n))
                elif n < floor:
                    del self.stashed_loot[n]
            race.loot = loose
