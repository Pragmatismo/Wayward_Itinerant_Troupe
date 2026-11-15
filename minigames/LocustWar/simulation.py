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
from .balance import BalanceSettings, roll
from .navigation import FLYING, PADDING, GroundNavigator, segment_distance
from .replay import PackedFrames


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
    animal_stats: list[dict] = field(default_factory=list)
    balance_snapshot: dict = field(default_factory=dict)
    metrics: dict = field(default_factory=dict)

    @property
    def saved_percent(self):
        return 100 * self.plants_remaining / max(1, self.total_plants)

    @property
    def medal(self):
        for threshold, name in ((80, "gold"), (60, "silver"), (40, "bronze")):
            if self.plants_remaining * 100 >= self.total_plants * threshold:
                return name
        return None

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
    feeding: int = 0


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
    motion: list = field(default_factory=list)
    rapid: bool = False
    airborne: bool = False
    route: list = field(default_factory=list)
    route_key: tuple | None = None
    rolls: dict = field(default_factory=dict)
    release_row: int = 0
    activity: str = "waiting"
    group_turn: int = -1


def _dist(a, b):
    return math.hypot(a.x - b.x, a.y - b.y)


def _point_dist(x, y, a):
    return math.hypot(x - a.x, y - a.y)


def _clamp(value, lo, hi):
    return max(lo, min(hi, value))


def in_cone(point, origin, facing, angle, radius=None):
    """Closed forward sector; angle is the full aperture in degrees."""
    dx, dy = point[0]-origin[0], point[1]-origin[1]
    distance = math.hypot(dx, dy)
    if radius is not None and distance > radius + 1e-9:
        return False
    if distance < 1e-9:
        return True
    length = math.hypot(*facing) or 1.
    return (dx*facing[0]+dy*facing[1]) / (distance*length) >= math.cos(math.radians(angle)/2)-1e-9


def swept_cone_contains(point, start, end, angle, radius, facing=(1., 0.)):
    """Union of forward sectors whose apex travels along a segment."""
    dx, dy = end[0]-start[0], end[1]-start[1]
    length = math.hypot(dx, dy)
    if length < 1e-9:
        return in_cone(point, start, facing, angle, radius)
    ux, uy = dx/length, dy/length
    px, py = point[0]-start[0], point[1]-start[1]
    axial, lateral = px*ux+py*uy, abs(px*uy-py*ux)
    if lateral > radius+1e-9:
        return False
    cone_min = lateral/max(1e-9, math.tan(math.radians(angle)/2))
    cone_max = math.sqrt(max(0., radius*radius-lateral*lateral))
    return max(axial-length, cone_min) <= min(axial, cone_max)+1e-9


class Simulation:
    """One battle. Placements use zero-based release row and plant lane."""

    def __init__(self, config: BattleConfig, placements: list[dict],
                 apparatus: list[dict], upgrades: dict | None = None,
                 balance: BalanceSettings | None = None, record_replay: bool = True):
        self.config = config
        self.record_replay = bool(record_replay)
        # A battle owns its balance snapshot. Editing the developer panel while
        # a worker is simulating cannot change a partially rendered replay.
        self.balance = balance.clone() if balance is not None else BalanceSettings()
        self.rng = random.Random(config.seed)
        self.upgrades = copy.deepcopy(upgrades or {})
        self.turn = self.spawned = self.eaten = 0
        self.plants = [Plant(r * config.cols + c, c + .5, r + .5)
                       for r in range(config.rows) for c in range(config.cols)]
        self.locusts: dict[int, Locust] = {}
        self.units: list[Predator] = []
        self.effects: list[dict] = []
        self.frames: list[dict] = []
        if config.locusts > 800 and self.record_replay:
            self.frames = PackedFrames()
        self.statistics = {}
        self._effect_id = 0
        self.metrics = {"max_alive": 0, "locust_turns": 0, "pressure_samples": [],
                        "leaf_health_initial": config.rows*config.cols*72}
        self.navigator = GroundNavigator(config.rows, config.cols)
        self.apparatus = []
        for item in apparatus:
            kind = item.get("kind")
            if kind not in ("water", "catapult", "caller"):
                raise ValueError(f"Unknown apparatus: {kind}")
            self.apparatus.append({"kind": kind,
                                   "x": _clamp(float(item["x"]), -PADDING, config.cols + PADDING),
                                   "y": _clamp(float(item["y"]), .05, config.rows - .05),
                                   "level": int(_clamp(item.get("level", 1), 1, 10 if kind == "caller" else 5))})
        self.natural_water = [{"kind": "water", "x": -PADDING / 2,
                               "y": y, "level": 1, "natural": True}
                              for y in (.45, config.rows - .45)]
        for placement in placements:
            kind = placement["kind"]
            if kind not in UNITS:
                raise ValueError(f"Unknown predator: {kind}")
            row = int(_clamp(placement.get("row", 0), 0, 2))
            lane = _clamp(int(placement.get("lane", 0)), 0, config.rows - 2)
            unit = self._add_unit(kind, -PADDING - .22 - row * .3, lane + 1.,
                                  round(self.balance.get(f"release.{row}")))
            unit.release_row = row
        # Every turn is retained; large battles compress snapshots independently.
        self.frame_stride = 1
        self._occupancy: dict[tuple[int, int], int] = {}

    def _add_unit(self, kind, x, y, release):
        base_kind = RESERVES.get(kind, {}).get("base", kind)
        upgrade = dict(self.upgrades.get(base_kind, {})) if kind in UNITS else {}
        stats = self.balance.raw_stats(kind, upgrade)
        self.units.append(Predator(len(self.units), kind, x, y, release, stats, upgrade))
        self.statistics[self.units[-1].id] = {"id": self.units[-1].id, "kind": kind,
            "name": f'{UNITS[base_kind]["name"] if kind in UNITS else RESERVES[kind]["name"]} #{self.units[-1].id + 1}',
            "total": 0, "series": [[max(0, self.turn-1), 0]] if self.record_replay else [], "events": [],
            "metrics": {"turns": {name: 0 for name in ("waiting", "hunting", "searching", "fetching_water", "drinking", "retreating", "pooping", "special")},
                        "attacks": 0, "attack_kills": 0, "successful_attacks": 0, "distance": 0.,
                        "drinks": 0, "poops": 0, "special_uses": 0}}
        self.units[-1].motion = [(x, y)]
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
                victory = sum(p.stalk for p in self.plants) * 100 >= len(self.plants) * 40
                return self._result(victory, "Every locust eaten; the crop is safe." if victory
                                    else "The swarm was cleared, but less than 40% of the field was saved. Retry this field.")
        return self._result(False, "The turn limit was reached with locusts still at large.")

    def _result(self, victory, reason):
        if self.record_replay and (not self.frames or self.frames[-1]["turn"] != self.turn):
            self._snapshot()
        leaf_health = sum(sum(p.leaves) for p in self.plants)
        self.metrics.update(leaf_health_remaining=leaf_health,
                            leaf_damage=self.metrics["leaf_health_initial"]-leaf_health,
                            leaf_health_saved_percent=100*leaf_health/self.metrics["leaf_health_initial"],
                            stalks_lost=sum(not p.stalk for p in self.plants))
        if not self.metrics['pressure_samples'] or self.metrics['pressure_samples'][-1][0] != self.turn:
            self.metrics['pressure_samples'].append([self.turn, len(self.locusts), sum(p.stalk for p in self.plants), leaf_health])
        return BattleResult(self.frames, self.turn, self.eaten,
                            sum(p.stalk for p in self.plants), len(self.plants),
                            victory, reason, self.config.seed, copy.deepcopy(list(self.statistics.values())),
                            self.balance.to_dict(), copy.deepcopy(self.metrics))

    def _step(self):
        self.navigator.update(self.plants)
        for unit in self.units:
            unit.motion = [(unit.x, unit.y)]
            unit.rapid = False
            unit.airborne = unit.kind in FLYING
            unit.rolls.clear()
        for effect in self.effects:
            effect["ttl"] -= 1
        self.effects = [e for e in self.effects if e["ttl"] > 0]
        count = min(self.config.spawn_per_turn, self.config.locusts - self.spawned)
        for _ in range(count):
            locust = Locust(self.spawned, self.config.cols + PADDING,
                            self.rng.uniform(.1, self.config.rows - .1))
            self.locusts[locust.id] = locust
            self.spawned += 1
        self.metrics["max_alive"] = max(self.metrics["max_alive"], len(self.locusts))
        self.metrics["locust_turns"] += len(self.locusts)
        self._apparatus_turn()
        for unit in self.units:
            if self.turn >= unit.release:
                self._predator_turn(unit, reset_rolls=False)
            else:
                unit.activity = "waiting"
            self.statistics[unit.id]["metrics"]["turns"][unit.activity] += 1
        # Predators may remove occupants before their bites resolve.
        self._occupancy = {locust.leaf: locust.id for locust in self.locusts.values() if locust.leaf is not None}
        for locust in list(self.locusts.values()):
            self._locust_turn(locust)
        if self.turn % 10 == 0 or (self.spawned == self.config.locusts and not self.locusts):
            self.metrics["pressure_samples"].append([self.turn, len(self.locusts), sum(p.stalk for p in self.plants), sum(sum(p.leaves) for p in self.plants)])
        for record in self.statistics.values() if self.record_replay else ():
            if record["series"][-1][0] == self.turn:
                record["series"][-1][1] = record["total"]
            else:
                record["series"].append([self.turn, record["total"]])

    def _effect(self, kind, x, y, ttl=4, **extra):
        if not self.record_replay:
            return
        self.effects.append({"id": self._effect_id, "kind": kind, "x": x, "y": y,
                             "ttl": ttl, "duration": ttl, "born": self.turn, **extra})
        self._effect_id += 1

    def _move(self, unit, tx, ty, distance, airborne=False, record_motion=False):
        start = unit.x, unit.y
        capture = self.record_replay or record_motion
        if not unit.motion or math.dist(unit.motion[-1], start) > 1e-6:
            unit.motion = [start]
        target = (_clamp(tx, -1.5, self.config.cols + PADDING), _clamp(ty, .025, self.config.rows - .025))
        if airborne or unit.kind in FLYING:
            unit.airborne = True
            if unit.kind not in FLYING:
                target = self.navigator.project(target, start)
            route = [target]
        else:
            # Tests and old saves can begin inside a core. Escape to its edge
            # before applying ordinary obstacle routing; new deployment cannot.
            projected = self.navigator.project(start, (start[0] - 1, start[1]))
            if math.dist(projected, start) > 1e-6:
                unit.x, unit.y = projected
                unit.motion = [projected]
                start = projected
            key = (round(target[0] * 8), round(target[1] * 8), self.navigator.version)
            if unit.route_key != key or not unit.route:
                unit.route = self.navigator.route(start, target)
                unit.route_key = key
            route = unit.route
        while route and distance > 1e-8:
            point = route[0]
            dx, dy = point[0] - unit.x, point[1] - unit.y
            length = math.hypot(dx, dy)
            if length < 1e-8:
                route.pop(0)
                continue
            step = min(distance, length)
            self.statistics[unit.id]["metrics"]["distance"] += step
            unit.x += dx / length * step
            unit.y += dy / length * step
            unit.facing = dx / length, dy / length
            if capture:
                unit.motion.append((unit.x, unit.y))
            distance -= step
            if step >= length - 1e-8:
                route.pop(0)
            else:
                break
        if not capture:
            unit.motion = [(unit.x, unit.y)]

    def _event(self, unit, kind):
        record = self.statistics[unit.id]
        if kind in ("drink", "poop"):
            record["metrics"][kind+"s"] += 1
        if self.record_replay:
            record["events"].append({"turn": self.turn, "kind": kind, "eaten": record["total"]})

    def _eat(self, locust, unit=None, fills=True):
        if self.locusts.pop(locust.id, None) is None:
            return
        if unit is not None:
            record = self.statistics[unit.id]
            if fills:
                unit.fullness += 1
        else:
            record = self.statistics.setdefault("flypast", {"id": "flypast", "kind": "starling",
                "name": "Caller flypasts", "total": 0,
                "series": [[0, 0], [max(0, self.turn-1), 0]] if self.record_replay else [], "events": []})
        record["total"] += 1
        if unit is not None:
            record["metrics"]["attack_kills"] += 1
        self.eaten += 1
        if not self.record_replay:
            return
        distance = sum(math.dist(a, b) for a, b in zip(unit.motion, unit.motion[1:])) if unit else 0
        self._effect("eaten", locust.x, locust.y, 7, locust_id=locust.id,
                     unit_id=unit.id if unit else "flypast", path_distance=distance, eat_at=.55)

    def _stat(self, unit, name):
        """Basking temporarily boosts every stat, once per accumulated sun turn."""
        return unit.stats[name] * (1 + self.balance.get("behavior.bake_bonus") * unit.bake if unit.buff else 1)

    def _speed(self, unit):
        return self.balance.convert_stat("speed", self._stat(unit, "speed"))

    def _vision(self, unit):
        return self.balance.convert_stat("vision", self._stat(unit, "vision")) * (self.balance.get("behavior.sentry_vision") if unit.sentry else 1)

    def _range(self, unit):
        return self.balance.convert_stat("range", self._stat(unit, "range"))

    def _capacity(self, unit):
        return self.balance.convert_stat("capacity", self._stat(unit, "capacity"))

    def _max_thirst(self, unit):
        return self.balance.convert_stat("thirst", self._stat(unit, "thirst"))

    def _roll(self, kind, metric, value):
        return roll(value, self.balance.get(f"random.{kind}.{metric}", 0), self.rng)

    def _turn_value(self, unit, metric, value):
        """Roll a behavior once per creature turn, never during a UI query.

        Movement, sensing and state thresholds stay consistent for the whole
        turn even when a special asks for them several times. Attack reach and
        quantity are separately rolled at the start of each attack.
        """
        if metric not in unit.rolls:
            unit.rolls[metric] = self._roll(unit.kind, metric, value)
        return unit.rolls[metric]

    def _movement_speed(self, unit):
        return self._turn_value(unit, "speed", self._speed(unit))

    def _effective_capacity(self, unit):
        unrounded = self._stat(unit, "capacity") * self.balance.get("base.capacity")
        return max(1, round(self._turn_value(unit, "capacity", unrounded)))

    def _attack_radius(self, unit):
        reach = self._roll(unit.kind, "range", self._range(unit))
        area = self._roll(unit.kind, "attack_area", self.balance.get(f"creature.{unit.kind}.attack_area"))
        return reach * area

    def _attack_quantity(self, unit, multiplier=1):
        return max(0, round(self._roll(unit.kind, "consumption", self._stat(unit, "consumption") * multiplier)))

    def _poop_duration(self, unit):
        base = self.balance.get(f"creature.{unit.kind}.poop_turns") - int(unit.upgrades.get("poop", 0))
        return max(1, round(self._roll(unit.kind, "poop", max(1, base))))

    def _enter_pooping(self, unit):
        unit.status = "pooping"
        unit.timer = max(1, round(self.balance.get(f"creature.{unit.kind}.poop_pause")))

    def _special_value(self, kind, index, name):
        return self.balance.special_value(kind, index, name)

    def _special_tier_value(self, kind, index, name, tier):
        return self.balance.special_value(kind, index, name, tier)

    def _visible(self, unit, shared=True):
        vision = self._turn_value(unit, "vision", self._vision(unit))
        fx, fy = unit.facing
        visible = [l for l in self.locusts.values()
                   if _dist(unit, l) <= vision
                   and ((l.x - unit.x) * fx + (l.y - unit.y) * fy >= -self.balance.get("behavior.vision_rear_allowance"))]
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
        intelligence = self._turn_value(unit, "intelligence", self._stat(unit, "intelligence"))
        # Clever animals assess more of what is visible. Low intelligence can
        # overlook an optimal target, but never sees outside its vision.
        sample_size = max(1, math.ceil(len(visible) * min(1, self.balance.get("behavior.target_sample_base") + intelligence * self.balance.get("behavior.target_intelligence_factor"))))
        choices = self.rng.sample(visible, min(sample_size, len(visible)))
        if unit.kind in ("guinea", "chicken", "starling", "robin", "lark", "bat"):
            return min(choices, key=lambda l: _dist(unit, l))
        radius = (self.balance.get("behavior.density_radius") + self._stat(unit, "consumption") * self.balance.get("behavior.density_consumption_factor")) * self.balance.get(f"creature.{unit.kind}.attack_area")
        return max(choices, key=lambda a: (sum(_dist(a, b) <= radius for b in visible), -_dist(unit, a)))

    def _predator_turn(self, unit, reset_rolls=True):
        unit.activity = "hunting"
        if reset_rolls:
            unit.rolls.clear()
        if unit.status == "waiting":
            unit.status = "active"
        unit.thirst += self._roll(unit.kind, "thirst_per_turn", self.balance.get(f"creature.{unit.kind}.thirst_per_turn"))
        unit.sentry = max(0, unit.sentry - 1)
        unit.buff = max(0, unit.buff - 1)
        unit.launch_cooldown = max(0, unit.launch_cooldown - 1)
        specials = list(unit.upgrades.get("specials", []))
        for i in range(3):
            tier = specials[i] if i < len(specials) else 0
            if tier and unit.kind in UNITS and i < len(UNITS[unit.kind]["specials"]):
                unit.charges[i] = min(1, unit.charges[i] + self._special_value(unit.kind, i, "charge_base") + self._special_value(unit.kind, i, "charge_per_tier") * tier)
        if unit.status == "retreating":
            unit.activity = "retreating"
            scatter = self.balance.get("behavior.poop_retreat_scatter")
            self._move(unit, unit.x - 1, unit.y + self.rng.uniform(-scatter, scatter), self._movement_speed(unit))
            unit.timer -= 1
            if unit.timer <= 0:
                self._enter_pooping(unit)
            return
        if unit.status == "pooping":
            unit.activity = "pooping"
            unit.timer -= 1
            if unit.timer <= 0:
                unit.fullness = 0
                unit.status = "active"
                self._effect("poop", unit.x, unit.y, 6)
                self._event(unit, "poop")
            return
        if unit.status == "drinking":
            unit.activity = "drinking"
            self._effect("water", unit.x, unit.y, 2)
            unit.timer -= 1
            if unit.timer <= 0:
                unit.thirst = 0
                unit.status = "active"
                unit.water_target = None
            return
        if unit.status == "fetching water":
            unit.activity = "fetching_water"
            self._fetch_water(unit)
            return
        if unit.fullness >= self._effective_capacity(unit):
            unit.activity = "retreating"
            unit.status = "retreating"
            unit.timer = self._poop_duration(unit)
            # This is the first of the up-to-three retreat turns.
            scatter = self.balance.get("behavior.poop_retreat_scatter")
            self._move(unit, unit.x - 1, unit.y + self.rng.uniform(-scatter, scatter), self._movement_speed(unit))
            unit.timer -= 1
            if unit.timer <= 0:
                self._enter_pooping(unit)
            return
        if unit.thirst > self._turn_value(unit, "thirst", self._max_thirst(unit)):
            unit.activity = "fetching_water"
            unit.status = "fetching water"
            unit.water_target = self._choose_water(unit)
            self._fetch_water(unit)
            return
        visible = self._visible(unit)
        target = self._target(unit, visible)
        if self._special_turn(unit, visible, target, specials):
            unit.activity = "special"
            return
        if target is not None:
            unit.bake = 0 if not unit.buff else unit.bake
            self._move(unit, target.x, target.y, self._movement_speed(unit))
            self._attack(unit, target)
        else:
            unit.activity = "searching"
            self._search(unit)

    def _choose_water(self, unit):
        waters = self.natural_water + [a for a in self.apparatus if a["kind"] == "water"]
        ordered = sorted(waters, key=lambda a: math.hypot(a["x"] - unit.x, a["y"] - unit.y))
        # Better intelligence raises the probability of the exact nearest bowl.
        intelligence = self._turn_value(unit, "intelligence", self._stat(unit, "intelligence"))
        if self.rng.random() < min(self.balance.get("behavior.water_choice_max"), self.balance.get("behavior.water_choice_base") + intelligence * self.balance.get("behavior.water_choice_intelligence")):
            return ordered[0]
        return self.rng.choice(ordered[:min(3, len(ordered))])

    def _fetch_water(self, unit):
        source = unit.water_target or self._choose_water(unit)
        unit.water_target = source
        distance = math.hypot(source["x"] - unit.x, source["y"] - unit.y)
        level = source["level"]
        reach = self.config.cols * self.balance.get(f"water.{level}.range_fraction")
        arrival = self.balance.get("behavior.water_arrival")
        remote = reach > 0 and distance <= reach
        if remote or distance <= arrival:
            self._begin_drink(unit, level)
            if remote:
                self._effect("water_jet", source["x"], source["y"], 3,
                             tx=unit.x, ty=unit.y, unit_id=unit.id)
            return
        self._move(unit, source["x"], source["y"], self._movement_speed(unit))
        if math.hypot(source["x"] - unit.x, source["y"] - unit.y) <= arrival:
            self._begin_drink(unit, level)

    def _begin_drink(self, unit, level):
        unit.status = "drinking"
        # Creature duration is its natural three-turn bowl pace; apparatus
        # scales that pace, then personal drinking upgrades remove turns.
        duration = self.balance.drink_duration(unit.kind, level, int(unit.upgrades.get("drink", 0)))
        unit.timer = max(1, round(self._roll(unit.kind, "drink", duration)))
        self._event(unit, "drink")

    def _attack(self, unit, target=None, multiplier=1, radius=None, quantity=None, forward=False):
        ordinary = radius is None and quantity is None and multiplier == 1 and not forward
        radius = self._attack_radius(unit) if radius is None else radius
        # Small contact allowance lets a beak reach the stalk from the core edge.
        angle = self.balance.get(f"creature.{unit.kind}.attack_angle")
        available = [l for l in self.locusts.values()
                     if in_cone((l.x,l.y), (unit.x,unit.y), unit.facing, angle,
                                radius+self.balance.get("behavior.attack_contact"))]
        if target is not None:
            available.sort(key=lambda l: _dist(l, target))
        else:
            available.sort(key=lambda l: _dist(unit, l))
        count = self._attack_quantity(unit, multiplier) if quantity is None else max(0, round(quantity))
        if ordinary:
            count = self.balance.basic_quantity(unit.kind, count)
        count = min(count, self._effective_capacity(unit) - unit.fullness)
        for locust in available[:max(0, count)]:
            self._eat(locust, unit)
        killed = min(max(0, count), len(available))
        self._record_attack(unit, killed)
        return killed

    def _record_attack(self, unit, killed):
        metrics = self.statistics[unit.id]["metrics"]
        metrics["attacks"] += 1
        metrics["successful_attacks"] += bool(killed)

    def _chain_attack(self, unit, tier, radius, index=None, factor=1):
        if index is None:
            index = 1 if unit.kind == "chicken" else 0
        chance = self._special_value(unit.kind, index, "continue_chance")
        length = round(self._special_tier_value(unit.kind, index, "chain", tier) * factor)
        decay = self._special_tier_value(unit.kind, index, "decay", tier)
        for _ in range(max(0, length)):
            angle = self.balance.get(f"creature.{unit.kind}.attack_angle")
            options = [l for l in self.locusts.values()
                       if in_cone((l.x,l.y), (unit.x,unit.y), unit.facing, angle, radius)]
            if not options or unit.fullness >= self._effective_capacity(unit):
                break
            target = min(options, key=lambda l: _dist(unit, l))
            self._move(unit, target.x, target.y, radius)
            self._attack(unit, target, radius=radius, quantity=1)
            if self.rng.random() >= min(1, chance):
                break
            chance *= decay

    def _swept_attack(self, unit, path, radius, quantity):
        if not path:
            return
        segments = list(zip(path, path[1:])) or [(path[0], path[0])]
        angle = self.balance.get(f"creature.{unit.kind}.attack_angle")
        prey = [locust for locust in self.locusts.values()
                if any(swept_cone_contains((locust.x, locust.y), a, b, angle, radius, unit.facing) for a, b in segments)]
        def arrival(locust):
            closest, travelled = (float("inf"), 0.), 0.
            for a, b in segments:
                dx, dy = b[0]-a[0], b[1]-a[1]
                length = math.hypot(dx, dy)
                t = _clamp(((locust.x-a[0])*dx+(locust.y-a[1])*dy)/max(1e-9, length*length), 0, 1)
                distance = math.hypot(locust.x-a[0]-t*dx, locust.y-a[1]-t*dy)
                if distance < closest[0]:
                    closest = distance, travelled+t*length
                travelled += length
            return closest[1]
        prey.sort(key=arrival)
        prefix = max(0., sum(math.dist(a, b) for a, b in zip(unit.motion, unit.motion[1:]))
                     - sum(math.dist(a, b) for a, b in segments))
        selected = prey[:max(0, min(round(quantity), self._effective_capacity(unit)-unit.fullness))]
        self._record_attack(unit, len(selected))
        for locust in selected:
            self._eat(locust, unit)
            if self.record_replay:
                self.effects[-1]["path_distance"] = prefix+arrival(locust)

    def _special_turn(self, unit, visible, target, tiers):
        if unit.kind not in UNITS:
            return False
        ready = [i for i in range(min(len(UNITS[unit.kind]["specials"]), len(tiers)))
                 if tiers[i] and unit.charges[i] >= 1]
        for index in ready:
            tier = int(_clamp(tiers[index], 1, 3))
            used = False
            origin = unit.x, unit.y
            motion_start = max(0, len(unit.motion) - 1)
            # One power roll is shared by every part of this activation; asking
            # the preview for the same numbers never consumes the battle RNG.
            factor = None
            attack_radius_value = None
            def attack_radius():
                nonlocal attack_radius_value
                if attack_radius_value is None:
                    attack_radius_value = self._attack_radius(unit)
                return attack_radius_value
            def power():
                nonlocal factor
                if factor is None:
                    factor = self._roll(unit.kind, f"special_{index}", 1.)
                return factor
            def value(name):
                return self._special_value(unit.kind, index, name)
            def tier_value(name):
                return self._special_tier_value(unit.kind, index, name, tier)
            if unit.kind == "guinea":
                if index == 0 and target:
                    self._move(unit, target.x, target.y, self._movement_speed(unit) * tier_value("distance") * power(), record_motion=True)
                    path = unit.motion[motion_start:]
                    self._swept_attack(unit, path, tier_value("radius") * power(),
                                       self._effective_capacity(unit) * value("capacity_multiplier") * power())
                    used = True
                elif index == 1 and target:
                    radius = tier_value("radius") * power()
                    for friend in self.units:
                        if friend.kind == "guinea" and friend.status == "active" and friend.group_turn != self.turn and _dist(friend, unit) <= radius:
                            friend.group_turn = self.turn
                            used = True
                            self._move(friend, target.x, target.y, self._movement_speed(friend) * value("speed_multiplier") * power())
                            self._attack(friend, target, multiplier=tier_value("quantity") * power())
                            if friend.id != unit.id:
                                self._skill_effect(friend, 1, tier, origin, friend.motion[:], power())
                elif index == 2 and visible:
                    radius = tier_value("radius") * power()
                    duration = max(0, round(tier_value("stun") * power()))
                    for locust in visible:
                        if in_cone((locust.x,locust.y), (unit.x,unit.y), unit.facing,
                                   self.balance.get(f"creature.{unit.kind}.attack_angle"), radius):
                            locust.stun = max(locust.stun, duration)
                    used = True
            elif unit.kind == "chicken":
                if index == 0 and target and _dist(unit, target) <= self._range(unit) * self.balance.get(f"creature.{unit.kind}.attack_area") * value("trigger_range"):
                    self._attack(unit, target, quantity=round(tier_value("quantity") * power()),
                                 radius=attack_radius() * value("radius_multiplier") * power())
                    used = True
                elif index == 1 and target:
                    self._chain_attack(unit, tier, attack_radius() * value("radius_multiplier") * power(), index, power())
                    used = True
                elif index == 2 and visible:
                    radius = tier_value("radius") * power()
                    for locust in visible:
                        if in_cone((locust.x,locust.y), (unit.x,unit.y), unit.facing,
                                   self.balance.get(f"creature.{unit.kind}.attack_angle"), radius):
                            locust.interrupted = True
                    used = True
            elif unit.kind == "duck":
                if index == 0 and target:
                    self._move(unit, target.x, target.y, self._movement_speed(unit) * value("speed_multiplier") * power())
                    self._attack(unit, target, multiplier=tier_value("quantity") * power(),
                                 radius=attack_radius() * value("radius_multiplier") * power(), forward=True)
                    used = True
                elif index == 1 and not visible and self.locusts and self.rng.random() < tier_value("trigger") * power():
                    target = self._densest_global(unit)
                    self._move(unit, target.x, target.y, self._movement_speed(unit) * tier_value("distance") * power(), airborne=True)
                    self._attack(unit, target, multiplier=tier_value("quantity") * power(), radius=attack_radius())
                    used = True
            elif unit.kind == "starling":
                if index == 0 and target:
                    self._chain_attack(unit, tier, attack_radius() * tier_value("radius") * power(), index, power())
                    used = True
                elif index == 1 and self.locusts:
                    self._flypast(max(0, round(tier_value("flock") * power())), kind="murmuration", owner=unit)
                    used = True
            elif unit.kind == "meerkat":
                if index == 0 and not visible:
                    unit.sentry = max(0, round(tier_value("duration") * power()))
                    used = True
                elif index == 1 and target:
                    radius = tier_value("radius") * power()
                    for friend in self.units:
                        if friend.kind == "meerkat" and friend.status == "active" and friend.group_turn != self.turn and _dist(friend, unit) <= radius:
                            friend.group_turn = self.turn
                            used = True
                            self._move(friend, target.x, target.y, self._movement_speed(friend) * value("speed_multiplier") * power())
                            self._attack(friend, target, multiplier=tier_value("quantity") * power())
                            if friend.id != unit.id:
                                self._skill_effect(friend, 1, tier, origin, friend.motion[:], power())
            elif unit.kind == "dragon":
                if index == 0 and target:
                    self._move(unit, target.x, target.y, self._movement_speed(unit) * tier_value("distance") * power(), record_motion=True)
                    self._swept_attack(unit, unit.motion[motion_start:],
                                       attack_radius() * value("radius_multiplier") * power(),
                                       self._attack_quantity(unit, tier_value("quantity") * power()))
                    used = True
                elif index == 1 and target:
                    self._attack(unit, target, multiplier=tier_value("quantity") * power(),
                                 radius=attack_radius() * value("radius_multiplier") * power())
                    used = True
                elif index == 2 and not visible and unit.bake < round(value("max_turns")):
                    unit.bake += 1
                    unit.buff = max(0, round(tier_value("duration") * power()))
                    if unit.bake < round(value("max_turns")):
                        self._skill_effect(unit, index, tier, origin, unit.motion[motion_start:], power(), attack_radius_value)
                        return True
                    used = True
            if used:
                self.statistics[unit.id]["metrics"]["special_uses"] += 1
                unit.charges[index] = 0
                self._skill_effect(unit, index, tier, origin, unit.motion[motion_start:], power(), attack_radius_value)
                return True
        return False

    def _skill_effect(self, unit, index, tier, origin, path, factor=1, attack_radius=None):
        if not self.record_replay:
            return
        name = UNITS[unit.kind]["specials"][index]
        if name == "Murmuration":
            # The actual flypast routes already emit their own exact footprint.
            return
        shape = "circle"
        radius = (self._range(unit) * self.balance.get(f"creature.{unit.kind}.attack_area")
                  if attack_radius is None else attack_radius)
        def value(field):
            return self._special_value(unit.kind, index, field)
        def tier_value(field):
            return self._special_tier_value(unit.kind, index, field, tier)
        if name in ("Scratch Storm", "Bill Sweep", "Tongue Snap", "Dash"):
            radius *= value("radius_multiplier")
        elif name in ("Screech", "Wing Flurry", "Flock Call", "Mob", "Running Peck"):
            radius = tier_value("radius")
        elif name == "Sentry Stance":
            radius = self._vision(unit)
        elif name == "Peck Combo":
            radius *= value("radius_multiplier")
        elif name == "Dive Frenzy":
            radius *= tier_value("radius")
        elif name == "Murmuration":
            radius = self.balance.get("behavior.flypast_width")
            shape = "corridor"
        if name not in ("Murmuration", "Sentry Stance"):
            radius *= factor
        if name in ("Running Peck", "Dash", "Flying Dash", "Peck Combo", "Dive Frenzy"):
            shape = "swept_cone"
            unit.rapid = True
        elif name in ("Scratch Storm", "Bill Sweep", "Tongue Snap", "Screech", "Wing Flurry"):
            shape = "cone"
        center = origin if name in ("Flock Call", "Mob") else (unit.x, unit.y)
        self._effect("skill", *center, 4, unit_id=unit.id, special=name, shape=shape,
                     radius=radius, path=[list(p) for p in path], facing=list(unit.facing),
                     rapid=unit.rapid, species=unit.kind,
                     attack_angle=self.balance.get(f"creature.{unit.kind}.attack_angle"))

    def _densest_global(self, unit):
        living=list(self.locusts.values())
        choices=self.rng.sample(living,min(max(1, round(self.balance.get("behavior.global_samples"))),len(living)))
        return max(choices,key=lambda a: sum(_dist(a,b)<self.balance.get("behavior.global_density") for b in living))

    def _search(self, unit):
        # A catapult is only considered while no prey is visible and it lies
        # within one movement turn, as specified; it is not a global waypoint.
        if not unit.launch_cooldown:
            catapults=[a for a in self.apparatus if a["kind"]=="catapult"
                       and math.hypot(unit.x-a["x"],unit.y-a["y"]) <= self._movement_speed(unit)+self.balance.get("behavior.catapult_contact")]
            if catapults:
                catapult=min(catapults,key=lambda a: math.hypot(unit.x-a["x"],unit.y-a["y"]))
                self._launch(unit,catapult)
                return
        if unit.search_target is None or math.hypot(unit.x-unit.search_target[0],unit.y-unit.search_target[1]) < self.balance.get("behavior.search_arrival"):
            # Sweep alternates across the board so hidden stragglers are found.
            towards_right = unit.x < self.config.cols / 2
            margin = min(self.balance.get("behavior.search_margin"), self.config.rows / 2, self.config.cols / 2)
            unit.search_target = (self.config.cols-margin if towards_right else margin,
                                  self.rng.uniform(margin,self.config.rows-margin))
        self._move(unit,*unit.search_target,self._movement_speed(unit))
        interval = max(1, round(self.balance.get("behavior.search_turn_interval")))
        if self.turn % interval == unit.id % interval:
            angle=self.rng.uniform(-math.pi,math.pi)
            unit.facing=(math.cos(angle),math.sin(angle))

    def _launch(self, unit, catapult):
        level=catapult["level"]
        fraction=self.balance.get(f"catapult.{level}.distance_fraction")
        jitter = sorted((self.balance.get(f"catapult.{level}.distance_random_min"),
                         self.balance.get(f"catapult.{level}.distance_random_max")))
        distance=self.config.cols*fraction*self.rng.uniform(*jitter)
        sx,sy=unit.x,unit.y
        error = self.balance.get(f"catapult.{level}.angle_error")
        if self.balance.get(f"catapult.{level}.aimed") >= .5 and self.locusts:
            target=self._densest_global(unit)
            # Firing always favours the right; swivel narrows angular error.
            angle=math.atan2(target.y-unit.y,max(self.balance.get("behavior.catapult_contact"),target.x-unit.x,1e-6))
            angle+=self.rng.uniform(-error,error)
        else:
            angle=self.rng.uniform(-error,error)
        self._move(unit,unit.x+math.cos(angle)*distance,unit.y+math.sin(angle)*distance,distance,airborne=True)
        unit.launch_cooldown=max(0, round(self.balance.get("behavior.catapult_cooldown")))
        unit.search_target=None
        unit.rapid = True
        self._effect("launch",sx,sy,4,tx=unit.x,ty=unit.y, path=[list(p) for p in unit.motion],
                     unit_id=unit.id, species=unit.kind, radius=.12, special="Catapult launch", rapid=True, shape="corridor")

    def _apparatus_turn(self):
        for apparatus in self.apparatus:
            level=apparatus["level"]
            if apparatus["kind"]=="water" and self.balance.get(f"water.{level}.speed") > 0:
                thirsty=[u for u in self.units if u.status=="fetching water"]
                if thirsty:
                    target=min(thirsty,key=lambda u: math.hypot(u.x-apparatus["x"],u.y-apparatus["y"]))
                    distance=math.hypot(target.x-apparatus["x"],target.y-apparatus["y"])
                    if distance>self.balance.get("behavior.water_arrival"):
                        step=min(self.balance.get(f"water.{level}.speed"),distance)
                        apparatus["x"]+=(target.x-apparatus["x"])*step/distance
                        apparatus["y"]+=(target.y-apparatus["y"])*step/distance
                    # A nearby robot supersedes an old, far-away bowl target.
                    if distance <= self.config.cols * self.balance.get(f"water.{level}.range_fraction"):
                        target.water_target=apparatus
            elif apparatus["kind"]=="caller" and self.locusts:
                chance=self.balance.get(f"caller.{level}.chance")
                if self.rng.random()<chance:
                    flock=max(0, round(self.balance.get(f"caller.{level}.flock")))
                    self._flypast(flock,blitz=self.balance.get(f"caller.{level}.blitz") >= .5)
                    self._effect("call",apparatus["x"],apparatus["y"],5)
                if len(self.units)<round(self.balance.get("behavior.reserve_limit")) and self.rng.random()<self.balance.get(f"caller.{level}.reserve_chance"):
                    kind=self.rng.choice(("robin","lark","bat"))
                    unit=self._add_unit(kind,self.rng.uniform(.1,self.config.cols-.1),.05,self.turn)
                    unit.status="active"
                    self._effect("reinforcement",unit.x,unit.y,6,unit=kind)

    def _flypast(self, flock, blitz=False, kind="sweep", owner=None):
        if not self.locusts:
            return
        # Each starling sweeps one north-to-south strip; a blitz adds diagonal
        # directions. Flypasts leave, unlike the special lasting reserves.
        for i in range(flock):
            x=self.rng.uniform(0,self.config.cols)
            living=list(self.locusts.values())
            width = self.balance.get("behavior.blitz_width" if blitz else "behavior.flypast_width")
            candidates=[l for l in living if abs(l.x-x)<width]
            if blitz and i%2:
                candidates=[l for l in living if abs((l.x/self.config.cols)-(l.y/self.config.rows))<self.balance.get("behavior.blitz_diagonal_width")]
            endx = self.config.cols if blitz and i % 2 else x
            startx = 0 if blitz and i % 2 else x
            radius = (self.balance.get("behavior.blitz_diagonal_width")*self.config.cols*self.config.rows/math.hypot(self.config.cols,self.config.rows)
                      if blitz and i%2 else width)
            angle = self.balance.get("creature.starling.attack_angle")
            candidates = [l for l in candidates if swept_cone_contains((l.x,l.y), (startx,.03), (endx,self.config.rows), angle, radius)]
            selected = candidates[:max(0, round(self.balance.get("behavior.flypast_quantity")))]
            if owner is not None:
                self._record_attack(owner, len(selected))
            for locust in selected:
                self._eat(locust, owner, fills=False)
                if self.record_replay:
                    self.effects[-1]["eat_at"] = .85*_clamp(locust.y/self.config.rows, 0, 1)
            self._effect(kind,startx,.03,max(1, round(self.balance.get("behavior.flypast_effect_turns"))),tx=endx,ty=self.config.rows,flock=flock,
                         path=[[startx, .03], [endx, self.config.rows]], radius=radius,
                         attack_angle=angle, facing=[(endx-startx)/math.hypot(endx-startx,self.config.rows-.03),
                                                     (self.config.rows-.03)/math.hypot(endx-startx,self.config.rows-.03)],
                         special="Murmuration" if kind == "murmuration" else "Caller flypast", shape="swept_cone", label=i == 0)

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
            if locust.feeding > 1:
                locust.feeding -= 1
                locust.interrupted = False
                return
            plant=self.plants[old_leaf[0]]
            index=old_leaf[1]
            if not locust.interrupted:
                bites = max(0, round(self._roll("locust", "consumption", self.balance.get("creature.locust.consumption"))))
                if index==24 and bites:
                    plant.stalk=False
                elif index < 24 and plant.leaves[index]>0:
                    plant.leaves[index]=max(0, plant.leaves[index]-bites)
            self._occupancy.pop(old_leaf,None)
            locust.leaf=None
            locust.feeding=0
        locust.interrupted=False
        vision = self._roll("locust", "vision", self.balance.get("creature.locust.vision"))
        living=[p for p in self.plants if p.stalk and _dist(p,locust) <= vision]
        if not living:
            # The last insects remain alive and wandering until predators find
            # them. Losing all plants never fabricates locust kills.
            angle=self.rng.uniform(-math.pi,math.pi)
            speed=self._roll("locust", "wander_speed", self.balance.get("creature.locust.wander_speed"))
            locust.x=_clamp(locust.x+math.cos(angle)*speed,.02,self.config.cols+PADDING)
            locust.y=_clamp(locust.y+math.sin(angle)*speed,.02,self.config.rows-.02)
            return
        intelligence = self._roll("locust", "intelligence", self.balance.get("creature.locust.intelligence"))
        size=max(1, math.ceil(len(living)*min(1, intelligence/10)))
        choices=living if size>=len(living) else self.rng.sample(living, size)
        nearest=min(choices,key=lambda p: _dist(p,locust))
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
        movement=self._roll("locust", "speed", self.balance.get("creature.locust.speed"))
        reach=self._roll("locust", "range", self.balance.get("creature.locust.range"))
        if distance <= movement+reach:
            locust.x,locust.y=tx,ty
            locust.leaf=(nearest.id,index)
            locust.feeding=max(1, round(self.balance.get("creature.locust.feeding_turns")))
            self._occupancy[locust.leaf]=locust.id
        else:
            locust.x+=dx*movement/distance
            locust.y+=dy*movement/distance

    def _snapshot(self):
        if not self.record_replay:
            return
        for effect in self.effects:
            if effect["kind"] == "eaten" and effect["born"] == self.turn and isinstance(effect.get("unit_id"), int):
                unit = self.units[effect["unit_id"]]
                distance = sum(math.dist(a, b) for a, b in zip(unit.motion, unit.motion[1:]))
                if unit.rapid and distance:
                    effect["eat_at"] = min(.85, .85 * effect["path_distance"] / distance)
        self.frames.append({
            "turn":self.turn,"eaten":self.eaten,"spawned":self.spawned,
            "units":[{"id":u.id,"kind":u.kind,"x":round(u.x,4),"y":round(u.y,4),
                      "status":u.status,"row":u.release_row,"thirst_ratio":round(min(1,u.thirst/self._max_thirst(u)),3),
                      "fullness_ratio":round(min(1,u.fullness/self._capacity(u)),3),
                      "charge1":round(u.charges[0],3),"charge2":round(u.charges[1],3),
                      "charge3":round(u.charges[2],3),"charges":[round(c,3) for c in u.charges],
                      "facing":list(u.facing), "path":[list(p) for p in u.motion], "rapid":u.rapid, "airborne":u.airborne,
                      "eaten":self.statistics[u.id]["total"]} for u in self.units],
            "locusts":[{"id":l.id,"x":round(l.x,4),"y":round(l.y,4),
                        "leaf":list(l.leaf) if l.leaf is not None else None,
                        "stun":l.stun} for l in self.locusts.values()],
            "plants":[{"id":p.id,"x":p.x,"y":p.y,"leaves":p.leaves[:],"stalk":p.stalk} for p in self.plants],
            "effects":[dict(e) for e in self.effects],
            "apparatus":[dict(a) for a in self.apparatus],
        })
