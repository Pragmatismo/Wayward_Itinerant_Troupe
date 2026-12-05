"""The crown's equipment rolls, the six physical fittings and derived driving properties."""

from dataclasses import dataclass, field, replace
import math
from .common import ASSETS, read_json

PARTS = read_json(ASSETS / "equipment.json")
ITEMS = {row["id"]: row for choices in PARTS.values() for row in choices}
SLOTS = ("head", "shaft", "bearers", "rider1", "rider2", "rider3")
RANKS = ("Squire", "Knight", "Banneret", "Baron", "Viscount", "Earl", "Duke")
# Mounting positions on the ram in model metres, from Jim towards the rear axle.
BERTHS = ((0, 0.33, 2.04), (0, -0.73, 2.04), (0, -1.81, 2.04))
CHASSIS_KG = 488  # Includes Jim, axles and wheels.


def category(slot):
    if slot not in SLOTS:
        raise ValueError("Unknown fitting")
    return "riders" if slot.startswith("rider") else slot


@dataclass(frozen=True)
class Loadout:
    head: str = "bronze"
    shaft: str = "oak"
    bearers: str = "hands"
    rider1: str = "empty"
    rider2: str = "empty"
    rider3: str = "empty"

    @property
    def riders(self):
        return (self.rider1, self.rider2, self.rider3)

    def fit(self, slot, item):
        choices = PARTS[category(slot)]
        if not any(row["id"] == item for row in choices):
            raise ValueError("This piece does not fit here")
        if item == "trebuchet" and slot != "rider3":
            raise ValueError("The trebuchet fits the rear berth")
        return replace(self, **{slot: item})


@dataclass(frozen=True)
class RigStats:
    mass: int
    hull: int
    armour: int
    impact: int
    drive: float
    cadence_limit: float

    @property
    def road_speed(self):
        # Normal driving equilibrium of the driving model on level road, in km/h.
        rolling = 0.024 * self.mass * 9.81
        drag = self.drive / self.cadence_limit
        return (math.sqrt(drag * drag + 12 * (self.drive - rolling)) - drag) / 6 * 3.6

    @property
    def acceleration(self):
        return self.drive / self.mass - 0.024 * 9.81


def stats(fit):
    h, s, b = ITEMS[fit.head], ITEMS[fit.shaft], ITEMS[fit.bearers]
    mass = CHASSIS_KG + h["kg"] + s["kg"] + b["kg"] + sum(ITEMS[k]["kg"] for k in fit.riders)
    return RigStats(
        mass,
        s["hull"],
        b["armour"],
        h["impact"],
        4500 * b["pull"],
        15.8 * b["pace"] * (1080 / mass) ** 0.46,
    )


@dataclass
class Outfit:
    gold: int = 0
    rank: int = 0
    stock: dict = field(default_factory=dict)
    loadout: Loadout = field(default_factory=Loadout)

    def price_to_fit(self, slot, item):
        self.loadout.fit(slot, item)
        price = ITEMS[item]["price"]
        in_use_elsewhere = sum(getattr(self.loadout, k) == item for k in SLOTS if k != slot)
        return price if price and self.stock.get(item, 0) <= in_use_elsewhere else 0

    def restriction(self, slot, item):
        try:
            price = self.price_to_fit(slot, item)
        except ValueError as error:
            return str(error)
        need = ITEMS[item]["rank"]
        if self.rank < need:
            return RANKS[need] + " rank required"
        if price > self.gold:
            return f"Need {price-self.gold:,} more gold"
        return ""
