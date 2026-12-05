"""Expand layouts, resolve local support links and maintain a world-space spatial index."""

from collections import defaultdict
from dataclasses import dataclass, field
import math
from .common import ASSETS, read_json, turn
from .terrain import Terrain
from .campaign import barrier_layout


@dataclass(eq=False)
class Piece:
    key: str
    spec: dict
    x: float
    y: float
    a: float
    z: float
    owner: int
    uid: int
    hp: float = 0.0
    alive: bool = True
    chipped: bool = False
    hit_at: float = -10.0
    cooldown: float = 0.0
    attack_phase: str = ""
    attack_left: float = 0.0
    hazard_ready: float = 0.0
    stride: float = 0.0
    home: tuple = ()
    flee: float = 0.0
    move_vx: float = 0.0
    move_vy: float = 0.0
    dependants: list = field(default_factory=list)
    cells: tuple = ()

    def __post_init__(self):
        self.hp = self.spec["strength_kj"]
        self.home = (self.x, self.y)
        self.cooldown = 1.1 + self.uid % 9 * 0.17


class World:
    def __init__(self, data, catalog=None, kits=None):
        self.data = data
        self.catalog = catalog or read_json(ASSETS / "catalog.json")
        self.kits = kits or read_json(ASSETS / "prefabs.json")
        self.terrain = Terrain(data)
        self.grid = defaultdict(set)
        self.pieces = []
        self.actors = []
        self.floors = []
        for index, item in enumerate(data["placements"]):
            self.place(item, index)
        self.link_loose_roof_bays()
        self.barriers = []
        for i, stage in enumerate(data.get("campaign", {}).get("stages", [])[:-1]):
            row = []
            for key, x, y in barrier_layout(stage, data["width"], i):
                p = Piece(key, self.catalog[key], x, y, 0.0, 0.0, -1, len(self.pieces))
                self.pieces.append(p)
                self.index(p)
                row.append(p)
            self.barriers.append(row)

    def link_loose_roof_bays(self):
        """A roof stamped separately in the editor also finds walls on its eaves."""
        for roof in self.pieces:
            placement = self.data["placements"][roof.owner]
            if placement["piece"] in self.kits:
                continue
            mount = roof.spec.get("mount")
            if mount:
                dx, dy = turn(0, mount["offset"], roof.a)
                x, y = roof.x + dx, roof.y + dy
                for base in self.query(x - 1.5, y - 1.5, x + 1.5, y + 1.5):
                    if base.key == mount["base"] and math.hypot(base.x - x, base.y - y) < 1.1:
                        base.dependants.append(roof)
                continue
            if not roof.key.endswith(("_gable", "_roof")):
                continue
            family = roof.key.split("_")[0] + "_"
            span = 2 if roof.key.endswith("_gable") else 4
            for sy in [-span, span]:
                dx, dy = turn(0, sy, roof.a)
                x, y = roof.x + dx, roof.y + dy
                for wall in self.query(x - 0.7, y - 0.7, x + 0.7, y + 0.7):
                    if (
                        wall.key.startswith(family)
                        and (
                            wall.spec["group"] == "Building kit"
                            or wall.key in roof.spec.get("eave_supports", ())
                        )
                        and math.hypot(wall.x - x, wall.y - y) < 0.8
                    ):
                        wall.dependants.append(roof)

    def place(self, item, index):
        angle = math.radians(item.get("r", 0))
        x = item["x"]
        y = item["y"]
        key = item["piece"]
        kit = self.kits.get(key)
        parts = kit["members"] if kit else [dict(piece=key, x=0, y=0, z=item.get("z", 0))]
        if kit and "floor" in kit:
            self.floors.append((x, y, angle, *kit["floor"], index))
        names = {}
        links = []
        for member in parts:
            dx, dy = turn(member["x"], member["y"], angle)
            key = member["piece"]
            p = Piece(
                key,
                self.catalog[key],
                x + dx,
                y + dy,
                angle + math.radians(member.get("r", 0)),
                member.get("z", 0),
                index,
                len(self.pieces),
            )
            self.pieces.append(p)
            self.index(p)
            if "behavior" in p.spec:
                self.actors.append(p)
            if "id" in member:
                names[member["id"]] = p
            if "supports" in member:
                links.append((p, member["supports"]))
        for roof, ids in links:
            for name in ids:
                names[name].dependants.append(roof)

    def index(self, p):
        # Include the canopy in visibility queries. Broad phase stays conservative.
        reach = max(max(p.spec["footprint"]) * 0.76, 2.5 if p.key == "apple_tree" else 1.0)
        cells = tuple(
            (i, j)
            for i in range(math.floor((p.x - reach) / 8), math.floor((p.x + reach) / 8) + 1)
            for j in range(math.floor((p.y - reach) / 8), math.floor((p.y + reach) / 8) + 1)
        )
        if cells != p.cells:
            for c in p.cells:
                self.grid[c].discard(p)
            for c in cells:
                self.grid[c].add(p)
            p.cells = cells

    def remove(self, p):
        p.alive = False
        for c in p.cells:
            self.grid[c].discard(p)
        p.cells = ()

    def query(self, x0, y0, x1, y1):
        found = set()
        for i in range(math.floor(x0 / 8), math.floor(x1 / 8) + 1):
            for j in range(math.floor(y0 / 8), math.floor(y1 / 8) + 1):
                found.update(self.grid.get((i, j), ()))
        return found

    def free_for_actor(self, x, y):
        for p in self.grid.get((math.floor(x / 8), math.floor(y / 8)), ()):
            if (
                not p.spec["solid"]
                or p.z > 2.6
                or "behavior" in p.spec
                or p.spec["group"] == "Crops"
            ):
                continue
            dx, dy = turn(x - p.x, y - p.y, -p.a)
            w, d = p.spec["footprint"]
            if abs(dx) < w * 0.5 + 0.21 and abs(dy) < d * 0.5 + 0.21:
                return False
        return True
