"""Editable, validated balance data shared by the simulator and its dev tools.

Distances use plant spacings and probabilities use fractions from zero to one.
Previews never draw randomness: their bounds describe rolls made by the engine
when an action takes place. A battle keeps a cloned snapshot of these settings.
"""
from __future__ import annotations

from dataclasses import dataclass
import json
import math
import os
from pathlib import Path
import tempfile

from .catalog import APPARATUS, RESERVES, SINGLE_TARGET, STAT_NAMES, UNITS, UPGRADE_CHANNELS


PREDATOR_KINDS = tuple(UNITS) + tuple(RESERVES)
CREATURE_KINDS = PREDATOR_KINDS + ("locust",)
METRICS = STAT_NAMES + ("thirst_per_turn", "attack_area", "poop", "drink", "feeding_turns", "wander_speed",
                        "special_0", "special_1", "special_2")


@dataclass(frozen=True)
class Parameter:
    key: str
    name: str
    group: str
    default: float
    minimum: float
    maximum: float
    step: float
    description: str = ""


PARAMS: dict[str, Parameter] = {}


def _add(key, default, minimum=0, maximum=100, step=.05, *, name=None,
         group=None, description=""):
    PARAMS[key] = Parameter(key, name or key.rsplit(".", 1)[-1].replace("_", " ").title(),
                            group or key.rsplit(".", 1)[0], float(default),
                            float(minimum), float(maximum), float(step), description)


def _creature_name(kind):
    return UNITS[kind]["name"] if kind in UNITS else RESERVES[kind]["name"] if kind in RESERVES else "Locust"


for _kind in PREDATOR_KINDS:
    _base = RESERVES.get(_kind, {}).get("base", _kind)
    _group = f"Creatures / {_creature_name(_kind)}"
    for _metric in STAT_NAMES:
        _default = UNITS[_base]["stats"][_metric] * RESERVES.get(_kind, {}).get(_metric, 1)
        _add(f"creature.{_kind}.{_metric}", _default, .01, 100, .1, group=_group,
             description="Base stat modifier, before upgrades and the common conversion constant.")
    for _metric, _default, _max, _step in (("thirst_per_turn", 2.5, 100, .1),
            ("attack_area", {"duck": 1.2, "meerkat": 1.15, "dragon": 1.4}.get(_kind, 1), 20, .05), ("poop_turns", 3, 30, 1),
            ("poop_pause", 1, 30, 1), ("drink_turns", 3, 30, 1)):
        _add(f"creature.{_kind}.{_metric}", _default,
             1 if _metric in ("poop_turns", "poop_pause") else .01 if _metric in ("attack_area", "drink_turns") else 0,
             _max, _step, group=_group,
             description="Attack area multiplies attack radius; drink turns scale apparatus drink duration."
             if _metric in ("attack_area", "drink_turns") else "Turns or per-turn amount before upgrades and random variation.")
    _add(f"creature.{_kind}.attack_angle", 90, 45, 90, 5, group=_group,
         name="Attack cone aperture", description="Full forward cone aperture in degrees, shared by attacks and damaging specials; support effects remain radial.")
    _random_metrics = list(STAT_NAMES) + ["thirst_per_turn", "attack_area", "poop", "drink"]
    _random_metrics += [f"special_{i}" for i in range(len(UNITS[_kind]["specials"]))] if _kind in UNITS else []
    for _metric in _random_metrics:
        _add(f"random.{_kind}.{_metric}", 60 if _metric == "thirst_per_turn" else 0, 0, 100, 1,
             group=f"Random variation / {_creature_name(_kind)}", name=_metric.replace("_", " ").title() + " ± %",
             description="Each action rolls uniformly between this percentage below and above the nominal value.")

for _metric, _default, _max, _step in (("speed", .08, 5, .005), ("range", .07, 5, .005),
        ("vision", 32, 100, .5), ("intelligence", 10, 10, .1), ("consumption", 1, 20, .1),
        ("feeding_turns", 1, 30, 1), ("wander_speed", .08, 5, .005)):
    _add(f"creature.locust.{_metric}", _default, .01 if _metric in ("vision", "feeding_turns") else 0,
         _max, _step, group="Creatures / Locust",
         description="Locust values are direct world values; intelligence 10 evaluates every visible plant.")
for _metric in ("speed", "range", "vision", "intelligence", "consumption", "wander_speed"):
    _add(f"random.locust.{_metric}", 31.25 if _metric == "speed" else 0, 0, 100, 1,
         group="Random variation / Locust", name=_metric.title() + " ± %",
         description="Uniform percentage variation, rolled when the locust acts.")

for _metric, _default in (("speed", .055), ("range", .075), ("vision", .4),
                         ("capacity", 3), ("thirst", 37.5)):
    _add(f"base.{_metric}", _default, .001, 100, .005 if _default < 1 else .1,
         group="Common stat conversions", description="Converts the creature's raw modifier into gameplay units.")
for _channel, _definition in UPGRADE_CHANNELS.items():
    for _tier, _default in enumerate(_definition["multipliers"], 1):
        _add(f"upgrade.{_channel}.{_tier}", _default, .01, 20, .05,
             name=f"{_channel.title()} tier {_tier}", group="Upgrade multipliers",
             description="Absolute multiplier of the base stat, rather than a multiplier of the previous tier.")
_add("upgrade.machine", 1.25, .01, 20, .05, group="Upgrade multipliers", name="Eating Machine",
     description="Multiplies all seven stats after all three upgrade branches reach tier three.")
for _row, _turn in enumerate((1, 5, 10)):
    _add(f"release.{_row}", _turn, 1, 500, 1, name=f"Deployment row {_row + 1}", group="Release timing")

_BEHAVIORS = {
    "bake_bonus": (.12, 0, 5, .01), "sentry_vision": (3, .01, 20, .1),
    "vision_rear_allowance": (.16, 0, 10, .01), "target_sample_base": (.15, 0, 1, .01),
    "target_intelligence_factor": (.1, 0, 1, .01), "density_radius": (.22, 0, 10, .01),
    "density_consumption_factor": (.035, 0, 1, .005), "water_choice_base": (.3, 0, 1, .01),
    "water_choice_intelligence": (.075, 0, 1, .005), "water_choice_max": (.98, 0, 1, .01),
    "water_arrival": (.16, .01, 5, .01), "poop_retreat_scatter": (.6, 0, 5, .05),
    "attack_contact": (.04, 0, 2, .005), "global_samples": (16, 1, 1000, 1),
    "global_density": (.7, .01, 20, .05), "search_arrival": (.22, .01, 5, .01),
    "search_margin": (.12, .01, .9, .01), "search_turn_interval": (7, 1, 100, 1),
    "catapult_contact": (.12, 0, 5, .01), "catapult_cooldown": (8, 0, 100, 1),
    "reserve_limit": (60, 0, 1000, 1), "flypast_quantity": (4, 0, 1000, 1),
    "flypast_width": (.18, .01, 10, .01), "blitz_width": (.28, .01, 10, .01),
    "blitz_diagonal_width": (.18, .01, 1, .01), "flypast_effect_turns": (3, 1, 30, 1),
}
for _name, _definition in _BEHAVIORS.items():
    _add(f"behavior.{_name}", *_definition, group="Shared behavior")

# Fields intentionally mirror each ability's calculation in the simulator.
_SPECIALS = {
    ("guinea", 0): dict(distance_base=2, distance_per_tier=1, radius_base=.18, radius_per_tier=.07, capacity_multiplier=1),
    ("guinea", 1): dict(radius_base=1, radius_per_tier=.5, speed_multiplier=1.5, quantity_base=1, quantity_per_tier=1),
    ("guinea", 2): dict(radius_base=1, radius_per_tier=.25, stun_base=1, stun_per_tier=1),
    ("chicken", 0): dict(trigger_range=2, radius_multiplier=1.5, quantity_base=2, quantity_per_tier=2),
    ("chicken", 1): dict(radius_multiplier=1.7, chain_base=3, chain_per_tier=3, continue_chance=.95, decay_base=.65, decay_per_tier=.06),
    ("chicken", 2): dict(radius_base=1, radius_per_tier=.3),
    ("duck", 0): dict(radius_multiplier=1.8, speed_multiplier=1, quantity_base=1, quantity_per_tier=1),
    ("duck", 1): dict(trigger_base=.14, trigger_per_tier=.06, distance_base=4, distance_per_tier=1, quantity_base=1, quantity_per_tier=1),
    ("starling", 0): dict(radius_base=2.5, radius_per_tier=.2, chain_base=3, chain_per_tier=3, continue_chance=.95, decay_base=.65, decay_per_tier=.06),
    ("starling", 1): dict(flock_base=3, flock_per_tier=3),
    ("meerkat", 0): dict(duration_base=3, duration_per_tier=2),
    ("meerkat", 1): dict(radius_base=1.5, radius_per_tier=.4, speed_multiplier=2, quantity_base=1, quantity_per_tier=.5),
    ("dragon", 0): dict(distance_base=2, distance_per_tier=1, radius_multiplier=1.5, quantity_base=1, quantity_per_tier=.5),
    ("dragon", 1): dict(radius_multiplier=3, quantity_base=1, quantity_per_tier=.3),
    ("dragon", 2): dict(max_turns=3, duration_base=12, duration_per_tier=4),
}
for (_kind, _index), _fields in _SPECIALS.items():
    _group = f"Specials / {_creature_name(_kind)} / {UNITS[_kind]['specials'][_index]}"
    for _name, _default in dict(charge_base=.035, charge_per_tier=.012, **_fields).items():
        _probability = _name in ("charge_base", "charge_per_tier", "continue_chance", "decay_base", "decay_per_tier", "trigger_base", "trigger_per_tier")
        _integer = _name.startswith(("chain_", "flock_", "duration_", "stun_")) or _name == "max_turns"
        _add(f"specials.{_kind}.{_index}.{_name}", _default, 0, 1 if _probability else 100,
             1 if _integer else .005 if _probability else .05, group=_group)

for _level in range(1, 6):
    for _name, _default in dict(drink_turns=(3, 2, 1, 1, 1)[_level - 1],
                              range_fraction=1 / 3 if _level >= 4 else 0,
                              speed=.2 if _level == 5 else 0).items():
        _add(f"water.{_level}.{_name}", _default, 1 if _name == "drink_turns" else 0,
             30 if _name == "drink_turns" else 5, 1 if _name == "drink_turns" else .01,
             group=f"Apparatus / {APPARATUS['water']['level_names'][_level - 1]}")
    for _name, _default in dict(distance_fraction=(.25, .5, .5, .75, 1)[_level - 1],
            angle_error=.55 if _level == 3 else .28 if _level >= 4 else .16,
            distance_random_min=.85, distance_random_max=1.12, aimed=int(_level >= 3)).items():
        _add(f"catapult.{_level}.{_name}", _default, 0, 1 if _name == "aimed" else math.pi if _name == "angle_error" else 5,
             1 if _name == "aimed" else .01,
             group=f"Apparatus / {APPARATUS['catapult']['level_names'][_level - 1]}")
for _level in range(1, 11):
    for _name, _default in dict(chance=.026 if _level % 2 else .055,
            flock=(1, 3, 6, 10, 18)[(_level - 1) // 2], reserve_chance=.00065 * _level,
            blitz=int(_level >= 9)).items():
        _add(f"caller.{_level}.{_name}", _default, 0, 1000 if _name == "flock" else 1,
             1 if _name in ("flock", "blitz") else .001,
             group=f"Apparatus / {APPARATUS['caller']['level_names'][_level - 1]}")


def roll(value, pct, rng):
    """Roll a value by ±pct percent using a battle's private random generator."""
    if not pct:
        return value
    spread = abs(value) * pct / 100
    return rng.uniform(value - spread, value + spread)


class BalanceSettings:
    """A complete numeric settings snapshot; construction accepts partial overrides."""

    def __init__(self, values=None):
        self.values = {key: param.default for key, param in PARAMS.items()}
        if values is not None:
            if not isinstance(values, dict):
                raise ValueError("Balance settings must be a JSON object of parameter values.")
            for key, value in values.items():
                self.set(key, value)

    def get(self, key, default=None):
        return self.values.get(key, default)

    def set(self, key, value):
        if key not in PARAMS:
            raise ValueError(f"Unknown balance parameter: {key}")
        if isinstance(value, bool) or not isinstance(value, (int, float)):
            raise ValueError(f"{key} must be a finite number.")
        try:
            number = float(value)
        except (OverflowError, ValueError) as exc:
            raise ValueError(f"{key} must be a finite number.") from exc
        param = PARAMS[key]
        if not math.isfinite(number) or not param.minimum <= number <= param.maximum:
            raise ValueError(f"{param.name} must be between {param.minimum:g} and {param.maximum:g}.")
        self.values[key] = number

    def clone(self):
        return type(self)(self.to_dict())

    def to_dict(self):
        return dict(self.values)

    def save(self, path):
        """Atomically replace a plain JSON settings file, preserving an older file on failure."""
        destination = Path(path)
        destination.parent.mkdir(parents=True, exist_ok=True)
        # Validate direct .values edits as well as edits made through .set().
        payload = type(self)(self.values).to_dict()
        temporary = None
        try:
            with tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=destination.parent,
                                             prefix=destination.name + ".", suffix=".tmp", delete=False) as stream:
                temporary = Path(stream.name)
                json.dump(payload, stream, indent=2, sort_keys=True, allow_nan=False)
                stream.write("\n")
                stream.flush()
                os.fsync(stream.fileno())
            os.replace(temporary, destination)
        finally:
            if temporary is not None:
                temporary.unlink(missing_ok=True)

    @classmethod
    def load(cls, path):
        def pairs(items):
            result = {}
            for key, value in items:
                if key in result:
                    raise ValueError(f"Duplicate balance parameter: {key}")
                result[key] = value
            return result
        try:
            with Path(path).open(encoding="utf-8") as stream:
                values = json.load(stream, object_pairs_hook=pairs,
                                   parse_constant=lambda value: (_ for _ in ()).throw(ValueError(f"Invalid number: {value}")))
        except (OSError, UnicodeError, json.JSONDecodeError) as exc:
            raise ValueError(f"Could not load balance settings: {exc}") from exc
        if not isinstance(values, dict):
            raise ValueError("Balance settings must be a JSON object of parameter values.")
        return cls(values)

    def raw_stats(self, kind, upgrades=None):
        """Return the seven raw predator modifiers, with the shared upgrade rules."""
        if kind == "locust":
            return {name: self.get(f"creature.locust.{name}", 0) for name in STAT_NAMES}
        if kind not in PREDATOR_KINDS:
            raise ValueError(f"Unknown creature: {kind}")
        upgrades = upgrades or {}
        stats = {name: self.get(f"creature.{kind}.{name}") for name in STAT_NAMES}
        for channel, definition in UPGRADE_CHANNELS.items():
            level = max(0, min(3, int(upgrades.get(channel, 0))))
            if level:
                for name in definition["stats"]:
                    stats[name] *= self.get(f"upgrade.{channel}.{level}")
        if upgrades.get("machine") and all(upgrades.get(channel, 0) >= 3 for channel in UPGRADE_CHANNELS):
            stats = {name: value * self.get("upgrade.machine") for name, value in stats.items()}
        return stats

    def convert_stat(self, metric, value):
        """Convert a raw predator modifier using the engine's rounding rules."""
        value *= self.get(f"base.{metric}", 1)
        if metric == "capacity":
            return max(1, round(value))
        if metric == "consumption":
            return max(0, round(value))
        return value

    @staticmethod
    def basic_quantity(kind, quantity):
        """The ordinary-attack limit; special abilities use their own quantities."""
        return min(1, quantity) if kind in SINGLE_TARGET else quantity

    def stat_value(self, kind, metric, upgrades=None):
        """Nominal gameplay value; this accessor never consumes a random roll."""
        if kind == "locust":
            key = f"creature.locust.{metric}"
            if key not in PARAMS:
                raise ValueError(f"Locusts do not have the {metric} behavior.")
            if metric == "consumption":
                return self.convert_stat(metric, self.get(key))
            if metric == "feeding_turns":
                return max(1, round(self.get(key)))
            return self.get(key)
        if metric in STAT_NAMES:
            return self.convert_stat(metric, self.raw_stats(kind, upgrades)[metric])
        if metric == "attack_area":
            return self.stat_value(kind, "range", upgrades) * self.get(f"creature.{kind}.attack_area")
        if metric == "poop":
            return max(1, self.get(f"creature.{kind}.poop_turns") - int((upgrades or {}).get("poop", 0)))
        if metric == "drink":
            return self.drink_duration(kind, 1, int((upgrades or {}).get("drink", 0)))
        key = f"creature.{kind}.{metric}"
        if key not in PARAMS:
            raise ValueError(f"Unknown creature metric: {metric}")
        return self.get(key)

    def drink_duration(self, kind, level=1, upgrade=0):
        return max(1, round(self.get(f"water.{int(level)}.drink_turns") *
                            self.get(f"creature.{kind}.drink_turns") / 3 - upgrade))

    @staticmethod
    def tier_upgrades(tier=0):
        tier = max(0, min(4, int(tier)))
        return {**{name: min(tier, 3) for name in UPGRADE_CHANNELS}, "machine": tier == 4}

    def _bounds(self, kind, metric, value):
        pct = self.get(f"random.{kind}.{metric}", 0)
        return value * (1 - pct / 100), value * (1 + pct / 100)

    def preview(self, kind, metric, tier=0):
        """Describe a stat or ability and its roll bounds without changing a battle.

        Tiers 0..3 apply the three upgrade branches at that level. Tier 4 adds
        Eating Machine. Ability previews use special level 1 at tier 0/1 and
        level 2/3 at tier 2/3/4, alongside the corresponding stat upgrades.
        """
        if kind not in CREATURE_KINDS:
            raise ValueError(f"Unknown creature: {kind}")
        upgrades = self.tier_upgrades(tier)
        if metric in ("poop", "drink"):
            upgrades[metric] = min(max(0, int(tier)), 2)
        if metric.startswith("special_"):
            try:
                index = int(metric.split("_")[-1])
            except ValueError as exc:
                raise ValueError(f"Unknown special: {metric}") from exc
            result = self.special_preview(kind, index, max(1, min(3, int(tier))), upgrades)
        else:
            value = self.stat_value(kind, metric, upgrades)
            if metric == "consumption":
                value = self.basic_quantity(kind, value)
            unit = {"speed": "spacings / turn", "range": "spacings", "vision": "spacings",
                    "intelligence": "modifier", "consumption": "locusts / attack", "capacity": "locusts",
                    "thirst": "thirst points", "thirst_per_turn": "thirst / turn", "attack_area": "spacings",
                    "poop": "turns", "drink": "turns", "feeding_turns": "turns",
                    "wander_speed": "spacings / turn"}.get(metric, "")
            labels = {"thirst": "Thirst resistance", "attack_area": "Attack radius", "poop": "Poop retreat",
                      "drink": "Drink duration"}
            result = dict(value=value, unit=unit, label=labels.get(metric, metric.replace("_", " ").title()))
            if metric in ("range", "vision", "attack_area"):
                result.update(radius=value, shape="circle")
            elif metric in ("speed", "wander_speed"):
                result.update(distance=value, shape="line")
            elif metric in ("consumption", "capacity"):
                result["quantity"] = value
                if metric == "consumption" and kind != "locust":
                    result["radius"] = self.stat_value(kind, "attack_area", upgrades)
            elif metric in ("poop", "drink", "feeding_turns"):
                result["duration"] = value
        if kind != "locust" and metric in ("range", "attack_area", "consumption"):
            angle = self.get(f"creature.{kind}.attack_angle")
            result.update(shape="cone", angle=angle, attack_angle=angle)
        if metric in ("consumption", "capacity"):
            # The simulator rolls the raw modifier before rounding the number
            # of insects, so bounds must not be taken from an already rounded
            # nominal value.
            unrounded = self.raw_stats(kind, upgrades)[metric] * self.get(f"base.{metric}", 1)
            result["roll_value"] = unrounded
            low, high = self._bounds(kind, metric, unrounded)
            minimum = 0 if metric == "consumption" else 1
            result["low"], result["high"] = max(minimum, round(low)), max(minimum, round(high))
        elif kind != "locust" and metric == "attack_area":
            range_low, range_high = self._bounds(kind, "range", result["value"])
            result["low"], _ = self._bounds(kind, "attack_area", range_low)
            _, result["high"] = self._bounds(kind, "attack_area", range_high)
        else:
            result["low"], result["high"] = self._bounds(kind, metric, result.get("roll_value", result["value"]))
        if metric in ("consumption", "capacity", "poop", "drink", "feeding_turns"):
            result["integer"] = True
            result["minimum"] = 0 if metric == "consumption" else 1
        if result.get("integer"):
            minimum = result.get("minimum", 0)
            result["low"] = max(minimum, round(result["low"]))
            result["high"] = max(minimum, round(result["high"]))
        if metric == "consumption" and kind in SINGLE_TARGET:
            result["low"] = self.basic_quantity(kind, result["low"])
            result["high"] = self.basic_quantity(kind, result["high"])
            result["maximum"] = 1
            result["label"] = "Ordinary attack (one target; specials have separate limits)"
        result.update(kind=kind, metric=metric, tier=int(tier))
        result.setdefault("roll_value", result["value"])
        result["random_percent"] = self.get(f"random.{kind}.{metric}", 0)
        return result

    def special_value(self, kind, index, field, tier=None):
        """Read one ability field or its base-plus-tier progression formula."""
        prefix = f"specials.{kind}.{index}."
        if tier is None:
            key = prefix + field
            if key not in PARAMS:
                raise ValueError(f"Unknown special parameter: {key}")
            return self.get(key)
        return (self.special_value(kind, index, field + "_base") +
                tier * self.special_value(kind, index, field + "_per_tier"))

    def special_preview(self, kind, index, tier=1, upgrades=None):
        if (kind, index) not in _SPECIALS:
            raise ValueError(f"No special {index} for {kind}.")
        tier = max(1, min(3, int(tier)))
        get = lambda field: self.special_value(kind, index, field)
        scale = lambda field: self.special_value(kind, index, field, tier)
        speed = self.stat_value(kind, "speed", upgrades)
        radius = self.stat_value(kind, "attack_area", upgrades)
        consumption = self.raw_stats(kind, upgrades)["consumption"]
        result = dict(label=UNITS[kind]["specials"][index], shape="circle", radius=radius,
                      charge=get("charge_base") + tier * get("charge_per_tier"))
        if (kind, index) == ("guinea", 0):
            result.update(shape="corridor", distance=speed * scale("distance"), radius=scale("radius"),
                          quantity=round(self.stat_value(kind, "capacity", upgrades) * get("capacity_multiplier")))
        elif (kind, index) in (("guinea", 1), ("meerkat", 1)):
            result.update(radius=scale("radius"), distance=speed * get("speed_multiplier"),
                          quantity=max(0, round(consumption * scale("quantity"))))
        elif (kind, index) == ("guinea", 2):
            result.update(radius=scale("radius"), duration=round(scale("stun")))
        elif (kind, index) == ("chicken", 0):
            result.update(radius=radius * get("radius_multiplier"), trigger_radius=radius * get("trigger_range"),
                          quantity=round(scale("quantity")))
        elif (kind, index) in (("chicken", 1), ("starling", 0)):
            reach = radius * (get("radius_multiplier") if kind == "chicken" else scale("radius"))
            result.update(shape="corridor", radius=reach, distance=reach,
                          quantity=round(scale("chain")), probability=get("continue_chance"), decay=scale("decay"))
        elif (kind, index) == ("chicken", 2):
            result.update(radius=scale("radius"))
        elif (kind, index) == ("duck", 0):
            result.update(shape="semicircle", radius=radius * get("radius_multiplier"),
                          distance=speed * get("speed_multiplier"), quantity=max(0, round(consumption * scale("quantity"))))
        elif (kind, index) == ("duck", 1):
            result.update(shape="corridor", distance=speed * scale("distance"),
                          quantity=max(0, round(consumption * scale("quantity"))), probability=min(1, scale("trigger")))
        elif (kind, index) == ("starling", 1):
            result.update(shape="corridor", radius=self.get("behavior.flypast_width"),
                          flock=round(scale("flock")), quantity=round(scale("flock")) * round(self.get("behavior.flypast_quantity")),
                          value=round(scale("flock")), roll_value=scale("flock"), unit="birds", integer=True, minimum=0,
                          random_geometry=False)
        elif (kind, index) == ("meerkat", 0):
            result.update(shape="vision", radius=self.stat_value(kind, "vision", upgrades) * self.get("behavior.sentry_vision"),
                          duration=round(scale("duration")), value=round(scale("duration")), roll_value=scale("duration"),
                          unit="turns", integer=True, minimum=0, random_geometry=False)
        elif (kind, index) == ("dragon", 0):
            result.update(shape="corridor", distance=speed * scale("distance"), radius=radius * get("radius_multiplier"),
                          quantity=max(0, round(consumption * scale("quantity"))))
        elif (kind, index) == ("dragon", 1):
            result.update(radius=radius * get("radius_multiplier"), quantity=max(0, round(consumption * scale("quantity"))))
        elif (kind, index) == ("dragon", 2):
            result.update(shape="buff", duration=round(scale("duration")), bake_turns=round(get("max_turns")),
                          multiplier=1 + round(get("max_turns")) * self.get("behavior.bake_bonus"),
                          roll_value=scale("duration"), integer=True, minimum=0, random_geometry=False)
        result.setdefault("value", result.get("distance", result.get("radius", result.get("duration", 0))))
        if (kind, index) == ("dragon", 2):
            result["value"] = result["duration"]
        result.setdefault("unit", "turns" if (kind, index) == ("dragon", 2) else "spacings")
        angle = self.get(f"creature.{kind}.attack_angle")
        if (kind, index) in (("guinea",0), ("chicken",1), ("duck",1), ("starling",0), ("dragon",0)):
            result.update(shape="swept_cone", angle=angle, attack_angle=angle)
        elif (kind, index) in (("guinea",2), ("chicken",0), ("chicken",2), ("duck",0), ("dragon",1)):
            result.update(shape="cone", angle=angle, attack_angle=angle)
        return result

    def apparatus_preview(self, kind, level=1):
        if kind not in APPARATUS:
            raise ValueError(f"Unknown apparatus: {kind}")
        level = max(1, min(APPARATUS[kind]["max_level"], int(level)))
        get = lambda field: self.get(f"{kind}.{level}.{field}")
        result = dict(kind=kind, level=level, label=APPARATUS[kind]["level_names"][level - 1])
        if kind == "water":
            result.update(value=get("drink_turns"), duration=get("drink_turns"), radius_fraction=get("range_fraction"),
                          speed=get("speed"), unit="turns")
        elif kind == "catapult":
            distance = get("distance_fraction")
            result.update(value=distance, distance_fraction=distance,
                          low=distance * min(get("distance_random_min"), get("distance_random_max")),
                          high=distance * max(get("distance_random_min"), get("distance_random_max")),
                          angle_error=get("angle_error"), aimed=get("aimed") >= .5, unit="field widths")
        else:
            result.update(value=get("chance"), probability=get("chance"), quantity=round(get("flock")),
                          reserve_probability=get("reserve_chance"), blitz=get("blitz") >= .5,
                          radius=self.get("behavior.blitz_width" if get("blitz") >= .5 else "behavior.flypast_width"),
                          unit="chance / turn")
        result.setdefault("low", result["value"])
        result.setdefault("high", result["value"])
        return result
