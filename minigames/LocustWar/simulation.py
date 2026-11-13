"""Seeded, turn-based Locust War simulation, independent of the GUI.

The GUI runs ``Simulation.run`` in a worker thread, then plays its immutable
snapshots. No UI objects or global random state are used here. Distances are in
plant spacings. A leaf is reserved for one full turn before its bite resolves.
"""
from __future__ import annotations

from dataclasses import dataclass, field
import copy
import math
import random
from typing import Callable

from .catalog import UNITS, RESERVES


@dataclass(frozen=True)
class BattleConfig:
    rows: int = 6
    cols: int = 6
    locusts: int = 120
    seed: int = 1
    spawn_per_turn: int = 3
    max_turns: int = 1800

    def __post_init__(self):
        if not 2 <= self.rows <= 16 or not 2 <= self.cols <= 16:
            raise ValueError("The field must have between 2 and 16 rows and columns.")
        if not 1 <= self.locusts <= 10000:
            raise ValueError("Choose between 1 and 10,000 locusts.")
        if self.spawn_per_turn < 1 or self.max_turns < 1:
            raise ValueError("Spawn rate and maximum turns must be positive.")


@dataclass
class BattleResult:
    frames: list[dict]
    turns: int
    eaten: int
    plants_remaining: int
    total_plants: int
    victory: bool
    reason: str
    seed: int = 1

    @property
    def score(self):
        return self.plants_remaining * 1000 + max(0, 3000 - self.turns)


@dataclass
class Plant:
    id: int
    x: float
    y: float
    leaves: list[int] = field(default_factory=lambda: [3] * 24)
    stalk: bool = True


@dataclass
class Locust:
    id: int
    x: float
    y: float
    leaf: tuple[int, int] | None = None
    stun: int = 0
    interrupted: bool = False


@dataclass
class Predator:
    id: int
    kind: str
    x: float
    y: float
    release: int
    stats: dict
    upgrades: dict
    status: str = "waiting"
    thirst: float = 0
    fullness: int = 0
    timer: int = 0
    facing: tuple[float, float] = (1.0, 0.0)
    charges: list[float] = field(default_factory=lambda: [0.0, 0.0, 0.0])
    search_target: tuple[float, float] | None = None
    water_target: dict | None = None
    sentry: int = 0
    bake: int = 0
    buff: int = 0
    launch_cooldown: int = 0


def _dist(a, b):
    return math.hypot(a.x - b.x, a.y - b.y)


def _point_dist(x, y, a):
    return math.hypot(x - a.x, y - a.y)


def _clamp(value, lo, hi):
    return max(lo, min(hi, value))


class Simulation:
    """One battle. Placements use zero-based release row and plant lane."""

    def __init__(self, config: BattleConfig, placements: list[dict],
                 apparatus: list[dict], upgrades: dict | None = None):
        self.config = config
        self.rng = random.Random(config.seed)
        self.upgrades = copy.deepcopy(upgrades or {})
        self.turn = self.spawned = self.eaten = 0
        self.plants = [Plant(r * config.cols + c, c + .5, r + .5)
                       for r in range(config.rows) for c in range(config.cols)]
        self.locusts: dict[int, Locust] = {}
        self.units: list[Predator] = []
        self.effects: list[dict] = []
        self.frames: list[dict] = []
        self.apparatus = []
        for item in apparatus:
            kind = item.get("kind")
            if kind not in ("water", "catapult", "caller"):
                raise ValueError(f"Unknown apparatus: {kind}")
            self.apparatus.append({"kind": kind,
                                   "x": _clamp(float(item["x"]), -.15, config.cols),
                                   "y": _clamp(float(item["y"]), .05, config.rows - .05),
                                   "level": int(_clamp(item.get("level", 1), 1, 10 if kind == "caller" else 5))})
        self.natural_water = [{"kind": "water", "x": -.18,
                               "y": y, "level": 1, "natural": True}
                              for y in (.45, config.rows - .45)]
        for placement in placements:
            kind = placement["kind"]
            if kind not in UNITS:
                raise ValueError(f"Unknown predator: {kind}")
            row = int(_clamp(placement.get("row", 0), 0, 2))
            lane = _clamp(float(placement.get("lane", 0)), 0, config.rows - 1)
            self._add_unit(kind, -.22 - row * .22, lane + .5, (1, 5, 10)[row])
        # Bound replay memory for large sandbox battles. Every snapshot records
        # its true turn, so adaptive sampling never changes simulation results.
        self.frame_stride = max(1, math.ceil(config.max_turns / 1000),
                                math.ceil(config.locusts / 800))
        self._occupancy: dict[tuple[int, int], int] = {}

    def _add_unit(self, kind, x, y, release):
        base_kind = RESERVES.get(kind, {}).get("base", kind)
        upgrade = dict(self.upgrades.get(base_kind, {})) if kind in UNITS else {}
        stats = dict(UNITS[base_kind]["stats"])
        multipliers = (1.0, 1.25, 1.5, 2.0)
        for channel, names in (("speed", ("speed", "range")),
                               ("appetite", ("consumption", "capacity")),
                               ("awareness", ("intelligence", "vision"))):
            multiplier = multipliers[int(_clamp(upgrade.get(channel, 0), 0, 3))]
            for name in names:
                stats[name] *= multiplier
        # A persisted machine flag cannot bypass its three completed branches.
        if upgrade.get("machine") and all(upgrade.get(k, 0) >= 3 for k in ("speed", "appetite", "awareness")):
            stats = {k: v * 3 for k, v in stats.items()}
        for key, factor in RESERVES.get(kind, {}).items():
            if key in stats:
                stats[key] *= factor
        self.units.append(Predator(len(self.units), kind, x, y, release, stats, upgrade))
        return self.units[-1]

    def run(self, progress_callback: Callable | None = None) -> BattleResult:
        self._snapshot()
        if not self.units:
            return self._result(False, "No defenders were deployed.")
        for turn in range(1, self.config.max_turns + 1):
            self.turn = turn
            self._step()
            if turn % self.frame_stride == 0:
                self._snapshot()
            if progress_callback and turn % 10 == 0:
                progress_callback(turn, self.spawned, len(self.locusts))
            if self.spawned == self.config.locusts and not self.locusts:
                victory = any(p.stalk for p in self.plants)
                return self._result(victory, "Every locust eaten; the crop is safe." if victory
                                    else "The swarm was cleared, but the crop was lost.")
        return self._result(False, "The turn limit was reached with locusts still at large.")

    def _result(self, victory, reason):
        if not self.frames or self.frames[-1]["turn"] != self.turn:
            self._snapshot()
        return BattleResult(self.frames, self.turn, self.eaten,
                            sum(p.stalk for p in self.plants), len(self.plants),
                            victory, reason, self.config.seed)

    def _step(self):
        for effect in self.effects:
            effect["ttl"] -= 1
        self.effects = [e for e in self.effects if e["ttl"] > 0]
        count = min(self.config.spawn_per_turn, self.config.locusts - self.spawned)
        for _ in range(count):
            locust = Locust(self.spawned, self.config.cols + .15,
                            self.rng.uniform(.1, self.config.rows - .1))
            self.locusts[locust.id] = locust
            self.spawned += 1
        self._apparatus_turn()
        for unit in self.units:
            if self.turn >= unit.release:
                self._predator_turn(unit)
        # Predators may remove occupants before their bites resolve.
        self._occupancy = {locust.leaf: locust.id for locust in self.locusts.values() if locust.leaf is not None}
        for locust in list(self.locusts.values()):
            self._locust_turn(locust)

    def _effect(self, kind, x, y, ttl=4, **extra):
        self.effects.append({"kind": kind, "x": x, "y": y, "ttl": ttl, **extra})

    def _move(self, unit, tx, ty, distance):
        dx, dy = tx - unit.x, ty - unit.y
        length = math.hypot(dx, dy)
        if length > .0001:
            scale = min(1, distance / length)
            unit.x += dx * scale
            unit.y += dy * scale
            unit.facing = (dx / length, dy / length)
        unit.x = _clamp(unit.x, -.8, self.config.cols + .15)
        unit.y = _clamp(unit.y, .05, self.config.rows - .05)

    @staticmethod
    def _stat(unit, name):
        """Basking temporarily boosts every stat, once per accumulated sun turn."""
        return unit.stats[name] * (1 + .12 * unit.bake if unit.buff else 1)

    def _speed(self, unit):
        return self._stat(unit, "speed") * .055

    def _vision(self, unit):
        return self._stat(unit, "vision") * .4 * (3 if unit.sentry else 1)

    def _range(self, unit):
        return self._stat(unit, "range") * .075

    def _capacity(self, unit):
        return max(1, round(self._stat(unit, "capacity") * 3))

    def _max_thirst(self, unit):
        return self._stat(unit, "thirst") * 37.5

    def _visible(self, unit, shared=True):
        vision = self._vision(unit)
        fx, fy = unit.facing
        visible = [l for l in self.locusts.values()
                   if _dist(unit, l) <= vision
                   and ((l.x - unit.x) * fx + (l.y - unit.y) * fy >= -.16)]
        if unit.kind == "meerkat" and shared:
            # True communal sight, rather than a radius bonus or omniscience.
            found = {l.id: l for l in visible}
            for friend in self.units:
                if friend.kind == "meerkat" and friend.status != "waiting" and friend.id != unit.id:
                    found.update({l.id: l for l in self._visible(friend, shared=False)})
            visible = list(found.values())
        return visible

    def _target(self, unit, visible):
        if not visible:
            return None
        intelligence = self._stat(unit, "intelligence")
        # Clever animals assess more of what is visible. Low intelligence can
        # overlook an optimal target, but never sees outside its vision.
        sample_size = max(1, math.ceil(len(visible) * min(1, .15 + intelligence * .1)))
        choices = self.rng.sample(visible, min(sample_size, len(visible)))
        if unit.kind in ("guinea", "chicken", "starling", "robin", "lark", "bat"):
            return min(choices, key=lambda l: _dist(unit, l))
        radius = .22 + self._stat(unit, "consumption") * .035
        return max(choices, key=lambda a: (sum(_dist(a, b) <= radius for b in visible), -_dist(unit, a)))

    def _predator_turn(self, unit):
        if unit.status == "waiting":
            unit.status = "active"
        unit.thirst += self.rng.randint(1, 4)
        unit.sentry = max(0, unit.sentry - 1)
        unit.buff = max(0, unit.buff - 1)
        unit.launch_cooldown = max(0, unit.launch_cooldown - 1)
        specials = list(unit.upgrades.get("specials", []))
        for i in range(3):
            tier = specials[i] if i < len(specials) else 0
            if tier:
                unit.charges[i] = min(1, unit.charges[i] + .035 + .012 * tier)
        if unit.status == "retreating":
            self._move(unit, unit.x - 1, unit.y + self.rng.uniform(-.6, .6), self._speed(unit))
            unit.timer -= 1
            if unit.timer <= 0:
                unit.status = "pooping"
            return
        if unit.status == "pooping":
            unit.fullness = 0
            unit.status = "active"
            self._effect("poop", unit.x, unit.y, 6)
            return
        if unit.status == "drinking":
            self._effect("water", unit.x, unit.y, 2)
            unit.timer -= 1
            if unit.timer <= 0:
                unit.thirst = 0
                unit.status = "active"
                unit.water_target = None
            return
        if unit.status == "fetching water":
            self._fetch_water(unit)
            return
        if unit.fullness >= self._capacity(unit):
            unit.status = "retreating"
            unit.timer = max(1, 3 - int(unit.upgrades.get("poop", 0)))
            # This is the first of the up-to-three retreat turns.
            self._move(unit, unit.x - 1, unit.y + self.rng.uniform(-.6, .6), self._speed(unit))
            unit.timer -= 1
            if unit.timer <= 0:
                unit.status = "pooping"
            return
        if unit.thirst > self._max_thirst(unit):
            unit.status = "fetching water"
            unit.water_target = self._choose_water(unit)
            self._fetch_water(unit)
            return
        visible = self._visible(unit)
        target = self._target(unit, visible)
        if self._special_turn(unit, visible, target, specials):
            return
        if target is not None:
            unit.bake = 0 if not unit.buff else unit.bake
            self._move(unit, target.x, target.y, self._speed(unit))
            self._attack(unit, target)
        else:
            self._search(unit)

    def _choose_water(self, unit):
        waters = self.natural_water + [a for a in self.apparatus if a["kind"] == "water"]
        ordered = sorted(waters, key=lambda a: math.hypot(a["x"] - unit.x, a["y"] - unit.y))
        # Better intelligence raises the probability of the exact nearest bowl.
        if self.rng.random() < min(.98, .3 + self._stat(unit, "intelligence") * .075):
            return ordered[0]
        return self.rng.choice(ordered[:min(3, len(ordered))])

    def _fetch_water(self, unit):
        source = unit.water_target or self._choose_water(unit)
        unit.water_target = source
        distance = math.hypot(source["x"] - unit.x, source["y"] - unit.y)
        level = source["level"]
        remote = level >= 4 and distance <= self.config.cols / 3
        if remote or distance <= .16:
            unit.status = "drinking"
            unit.timer = max(1, (3 if level == 1 else 2 if level == 2 else 1)
                             - int(unit.upgrades.get("drink", 0)))
            if remote:
                self._effect("water", source["x"], source["y"], 2, tx=unit.x, ty=unit.y)
            return
        self._move(unit, source["x"], source["y"], self._speed(unit))
        if math.hypot(source["x"] - unit.x, source["y"] - unit.y) <= .16:
            unit.status = "drinking"
            unit.timer = max(1, (3 if level == 1 else 2 if level == 2 else 1)
                             - int(unit.upgrades.get("drink", 0)))

    def _attack(self, unit, target=None, multiplier=1, radius=None, quantity=None, forward=False):
        radius = self._range(unit) if radius is None else radius
        available = [l for l in self.locusts.values() if _dist(unit, l) <= radius]
        if forward:
            fx, fy = unit.facing
            available = [l for l in available if (l.x-unit.x)*fx+(l.y-unit.y)*fy >= 0]
        if target is not None:
            available.sort(key=lambda l: _dist(l, target))
        else:
            available.sort(key=lambda l: _dist(unit, l))
        count = max(1, round(self._stat(unit, "consumption") * multiplier)) if quantity is None else quantity
        count = min(count, self._capacity(unit) - unit.fullness)
        for locust in available[:max(0, count)]:
            self.locusts.pop(locust.id, None)
            self.eaten += 1
            unit.fullness += 1
        return min(max(0, count), len(available))

    def _chain_attack(self, unit, tier, radius):
        chance = .95
        for _ in range(3 + tier * 3):
            options = [l for l in self.locusts.values() if _dist(unit, l) <= radius]
            if not options or unit.fullness >= self._capacity(unit):
                break
            target = min(options, key=lambda l: _dist(unit, l))
            self._move(unit, target.x, target.y, radius)
            self._attack(unit, target, radius=radius, quantity=1)
            if self.rng.random() > chance:
                break
            chance *= .65 + .06 * tier

    def _special_turn(self, unit, visible, target, tiers):
        ready = [i for i in range(min(3, len(tiers))) if tiers[i] and unit.charges[i] >= 1]
        for index in ready:
            tier = int(_clamp(tiers[index], 1, 3))
            used = False
            if unit.kind == "guinea":
                if index == 0 and target:
                    startx, starty = unit.x, unit.y
                    self._move(unit, target.x, target.y, self._speed(unit) * (2 + tier))
                    # Targets close to the actual travelled segment get pecked.
                    dx, dy = unit.x-startx, unit.y-starty
                    length2 = dx*dx+dy*dy
                    for locust in sorted(list(self.locusts.values()), key=lambda l: _dist(unit,l)):
                        t = _clamp(((locust.x-startx)*dx+(locust.y-starty)*dy)/max(.0001,length2),0,1)
                        if math.hypot(locust.x-startx-t*dx,locust.y-starty-t*dy) <= .18 + tier*.07:
                            self._attack(unit, locust, quantity=1, radius=_dist(unit,locust)+.01)
                            if unit.fullness >= self._capacity(unit):
                                break
                    used = True
                elif index == 1 and target:
                    for friend in self.units:
                        if friend.kind == "guinea" and friend.status == "active" and _dist(friend,unit) <= 1+tier*.5:
                            self._move(friend,target.x,target.y,self._speed(friend)*1.5)
                            self._attack(friend,target,multiplier=1+tier)
                    used = True
                elif index == 2 and visible:
                    for locust in visible:
                        if _dist(unit,locust) <= 1+tier*.25:
                            locust.stun=max(locust.stun,1+tier)
                    used=True
            elif unit.kind == "chicken":
                if index == 0 and target and _dist(unit,target) <= self._range(unit)*2:
                    self._attack(unit,target,quantity=2+tier*2,radius=self._range(unit)*1.5)
                    used=True
                elif index == 1 and target:
                    self._chain_attack(unit,tier,self._range(unit)*1.7)
                    used=True
                elif index == 2 and visible:
                    for locust in visible:
                        if _dist(unit,locust) <= 1+tier*.3:
                            locust.interrupted=True
                    used=True
            elif unit.kind == "duck":
                if index == 0 and target:
                    self._move(unit,target.x,target.y,self._speed(unit))
                    self._attack(unit,target,multiplier=1+tier,radius=self._range(unit)*1.8,forward=True)
                    used=True
                elif index == 1 and not visible and self.locusts and self.rng.random() < .14+.06*tier:
                    target=self._densest_global(unit)
                    self._move(unit,target.x,target.y,self._speed(unit)*(4+tier))
                    self._attack(unit,target,multiplier=1+tier)
                    used=True
            elif unit.kind == "starling":
                if index == 0 and target:
                    self._chain_attack(unit,tier,self._range(unit)*(2.5+tier*.2))
                    used=True
                elif index == 1 and self.locusts:
                    self._flypast(3+tier*3,kind="murmuration")
                    used=True
            elif unit.kind == "meerkat":
                if index == 0 and not visible:
                    unit.sentry=3+tier*2
                    used=True
                elif index == 1 and target:
                    for friend in self.units:
                        if friend.kind == "meerkat" and friend.status == "active" and _dist(friend,unit) <= 1.5+tier*.4:
                            self._move(friend,target.x,target.y,self._speed(friend)*2)
                            self._attack(friend,target,multiplier=1+tier*.5)
                    used=True
            elif unit.kind == "dragon":
                if index == 0 and target:
                    self._move(unit,target.x,target.y,self._speed(unit)*(2+tier))
                    self._attack(unit,target,multiplier=1+tier*.5,radius=self._range(unit)*1.5)
                    used=True
                elif index == 1 and target:
                    self._attack(unit,target,multiplier=1+tier*.3,radius=self._range(unit)*3)
                    used=True
                elif index == 2 and not visible and unit.bake < 3:
                    unit.bake+=1
                    unit.buff=12+tier*4
                    # Bake one turn per charge, at most three consecutive turns.
                    if unit.bake < 3:
                        return True
                    used=True
            if used:
                unit.charges[index]=0
                self._effect("special",unit.x,unit.y,4,special=UNITS[unit.kind]["specials"][index])
                return True
        return False

    def _densest_global(self, unit):
        living=list(self.locusts.values())
        choices=self.rng.sample(living,min(16,len(living)))
        return max(choices,key=lambda a: sum(_dist(a,b)<.7 for b in living))

    def _search(self, unit):
        # A catapult is only considered while no prey is visible and it lies
        # within one movement turn, as specified; it is not a global waypoint.
        if not unit.launch_cooldown:
            catapults=[a for a in self.apparatus if a["kind"]=="catapult"
                       and math.hypot(unit.x-a["x"],unit.y-a["y"]) <= self._speed(unit)+.12]
            if catapults:
                catapult=min(catapults,key=lambda a: math.hypot(unit.x-a["x"],unit.y-a["y"]))
                self._launch(unit,catapult)
                return
        if unit.search_target is None or math.hypot(unit.x-unit.search_target[0],unit.y-unit.search_target[1]) < .22:
            # Sweep alternates across the board so hidden stragglers are found.
            towards_right = unit.x < self.config.cols / 2
            unit.search_target = (self.config.cols-.12 if towards_right else .12,
                                  self.rng.uniform(.12,self.config.rows-.12))
        self._move(unit,*unit.search_target,self._speed(unit))
        if self.turn % 7 == unit.id % 7:
            angle=self.rng.uniform(-math.pi,math.pi)
            unit.facing=(math.cos(angle),math.sin(angle))

    def _launch(self, unit, catapult):
        level=catapult["level"]
        fraction=(.25,.5,.5,.75,1)[level-1]
        distance=self.config.cols*fraction*self.rng.uniform(.85,1.12)
        sx,sy=unit.x,unit.y
        if level >= 3 and self.locusts:
            target=self._densest_global(unit)
            # Firing always favours the right; swivel narrows angular error.
            angle=math.atan2(target.y-unit.y,max(.12,target.x-unit.x))
            angle+=self.rng.uniform(-.55 if level==3 else -.28,.55 if level==3 else .28)
        else:
            angle=self.rng.uniform(-.16,.16)
        self._move(unit,unit.x+math.cos(angle)*distance,unit.y+math.sin(angle)*distance,distance)
        unit.launch_cooldown=8
        unit.search_target=None
        self._effect("launch",sx,sy,5,tx=unit.x,ty=unit.y)

    def _apparatus_turn(self):
        for apparatus in self.apparatus:
            level=apparatus["level"]
            if apparatus["kind"]=="water" and level==5:
                thirsty=[u for u in self.units if u.status=="fetching water"]
                if thirsty:
                    target=min(thirsty,key=lambda u: math.hypot(u.x-apparatus["x"],u.y-apparatus["y"]))
                    distance=math.hypot(target.x-apparatus["x"],target.y-apparatus["y"])
                    if distance>.15:
                        step=min(.2,distance)
                        apparatus["x"]+=(target.x-apparatus["x"])*step/distance
                        apparatus["y"]+=(target.y-apparatus["y"])*step/distance
                    # A nearby robot supersedes an old, far-away bowl target.
                    if distance <= self.config.cols/3:
                        target.water_target=apparatus
            elif apparatus["kind"]=="caller" and self.locusts:
                chance=.026 if level%2 else .055
                if self.rng.random()<chance:
                    flock=(1,3,6,10,18)[(level-1)//2]
                    self._flypast(flock,blitz=level>=9)
                    self._effect("call",apparatus["x"],apparatus["y"],5)
                if len(self.units)<60 and self.rng.random()<.00065*level:
                    kind=self.rng.choice(("robin","lark","bat"))
                    unit=self._add_unit(kind,self.rng.uniform(.1,self.config.cols-.1),.05,self.turn)
                    unit.status="active"
                    self._effect("reinforcement",unit.x,unit.y,6,unit=kind)

    def _flypast(self, flock, blitz=False, kind="sweep"):
        if not self.locusts:
            return
        # Each starling sweeps one north-to-south strip; a blitz adds diagonal
        # directions. Flypasts leave, unlike the special lasting reserves.
        for i in range(flock):
            x=self.rng.uniform(0,self.config.cols)
            living=list(self.locusts.values())
            candidates=[l for l in living if abs(l.x-x)<(.28 if blitz else .18)]
            if blitz and i%2:
                candidates=[l for l in living if abs((l.x/self.config.cols)-(l.y/self.config.rows))<.18]
            for locust in candidates[:4]:
                self.locusts.pop(locust.id,None)
                self.eaten+=1
            self._effect(kind,x,.03,5,tx=x,ty=self.config.rows,flock=flock)

    @staticmethod
    def _leaf_position(plant, index):
        if index==24:
            return plant.x,plant.y
        ring=index//8
        angle=math.radians(index%8*45+ring*22.5)
        radius=(.13,.23,.34)[ring]
        return plant.x+math.cos(angle)*radius,plant.y+math.sin(angle)*radius

    def _locust_turn(self, locust):
        old_leaf=locust.leaf
        if locust.stun>0:
            locust.stun-=1
            locust.interrupted=False
            return
        # Reserve -> wait a full turn -> bite, then move off that leaf. A second
        # locust may reserve it only after it has actually been vacated.
        if old_leaf is not None:
            plant=self.plants[old_leaf[0]]
            index=old_leaf[1]
            if not locust.interrupted:
                if index==24:
                    plant.stalk=False
                elif plant.leaves[index]>0:
                    plant.leaves[index]-=1
            self._occupancy.pop(old_leaf,None)
            locust.leaf=None
        locust.interrupted=False
        living=[p for p in self.plants if p.stalk]
        if not living:
            # The last insects remain alive and wandering until predators find
            # them. Losing all plants never fabricates locust kills.
            angle=self.rng.uniform(-math.pi,math.pi)
            locust.x=_clamp(locust.x+math.cos(angle)*.08,.02,self.config.cols-.02)
            locust.y=_clamp(locust.y+math.sin(angle)*.08,.02,self.config.rows-.02)
            return
        nearest=min(living,key=lambda p: _dist(p,locust))
        candidate_indices=[i for i,health in enumerate(nearest.leaves) if health>0]
        if not candidate_indices:
            candidate_indices=[24]
        free=[i for i in candidate_indices if (nearest.id,i) not in self._occupancy
              and (nearest.id,i)!=old_leaf]
        if not free:
            # Busy plant: seek the nearest other plant with an available leaf.
            other=[]
            for p in living:
                indices=[i for i,h in enumerate(p.leaves) if h>0] or [24]
                slots=[i for i in indices if (p.id,i) not in self._occupancy and (p.id,i)!=old_leaf]
                if slots:
                    other.append((p,slots))
            if not other:
                return
            nearest,free=min(other,key=lambda pair: _dist(pair[0],locust))
        index=min(free,key=lambda i: math.hypot(self._leaf_position(nearest,i)[0]-locust.x,
                                               self._leaf_position(nearest,i)[1]-locust.y))
        tx,ty=self._leaf_position(nearest,index)
        dx,dy=tx-locust.x,ty-locust.y
        distance=math.hypot(dx,dy)
        movement=self.rng.uniform(.055,.105)
        if distance <= movement+.07:
            locust.x,locust.y=tx,ty
            locust.leaf=(nearest.id,index)
            self._occupancy[locust.leaf]=locust.id
        else:
            locust.x+=dx*movement/distance
            locust.y+=dy*movement/distance

    def _snapshot(self):
        self.frames.append({
            "turn":self.turn,"eaten":self.eaten,"spawned":self.spawned,
            "units":[{"id":u.id,"kind":u.kind,"x":round(u.x,4),"y":round(u.y,4),
                      "status":u.status,"row":(1,5,10).index(u.release) if u.release in (1,5,10) else 0,"thirst_ratio":round(min(1,u.thirst/self._max_thirst(u)),3),
                      "fullness_ratio":round(min(1,u.fullness/self._capacity(u)),3),
                      "charge1":round(u.charges[0],3),"charge2":round(u.charges[1],3),
                      "charge3":round(u.charges[2],3),"charges":[round(c,3) for c in u.charges],
                      "facing":list(u.facing)} for u in self.units],
            "locusts":[{"id":l.id,"x":round(l.x,4),"y":round(l.y,4),
                        "leaf":list(l.leaf) if l.leaf is not None else None,
                        "stun":l.stun} for l in self.locusts.values()],
            "plants":[{"id":p.id,"x":p.x,"y":p.y,"leaves":p.leaves[:],"stalk":p.stalk} for p in self.plants],
            "effects":[dict(e) for e in self.effects],
            "apparatus":[dict(a) for a in self.apparatus],
        })
