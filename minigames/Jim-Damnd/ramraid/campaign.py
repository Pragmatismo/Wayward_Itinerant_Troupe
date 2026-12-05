"""Campaign rules shared by the driving simulation, level select and records."""

from dataclasses import dataclass
from contextlib import closing
import math
import sqlite3
from .equipment import ITEMS, SLOTS, RANKS, Loadout, Outfit

BOONS = {
    "haste": ("Winged Boot", 7.0, (106, 223, 217)),
    "might": ("Bull’s Horn", 8.0, (253, 181, 68)),
    "ward": ("Queen’s Aegis", 8.0, (207, 161, 238)),
}


# Difficulty order on the summit and in the Queen's cabinet.
VALLEYS = ("crown", "harebell", "briar", "iron", "ember", "blackthorn")

# Older custom campaign layouts can also assemble a full boundary from the original kit.
FARM_BARRIERS = (
    ("fence", "gate"),
    ("stakewall", "gate"),
    ("stone", "stakegate"),
    ("tithe_curtain", "tithe_gate"),
)


def barrier_layout(stage, width, number):
    """Lay contiguous four-metre bays outwards from the cart-road crossing."""
    x, y = stage["target"]
    default_wall, default_gate = FARM_BARRIERS[min(number, len(FARM_BARRIERS) - 1)]
    spec = stage.get("barrier", {})
    wall, gate = spec.get("wall", default_wall), spec.get("gate", default_gate)
    gates = {round((gx - x) / 4) for gx in spec.get("gates", [x, x - 28, x + 28])}
    first = math.floor((2 - x) / 4)
    last = math.ceil((width - 2 - x) / 4)
    for bay in range(first, last + 1):
        piece = spec.get("alternate", wall) if bay % 4 == 2 else wall
        if abs(bay) == 1:
            piece = spec.get("gate_wing", piece)
        if bay in gates:
            piece = gate
        yield piece, x + 4 * bay, y


class Valley:
    def __init__(self, rules, barriers):
        self.rules = rules
        self.stages = rules["stages"]
        self.barriers = barriers
        self.cleared = 0
        self.stage_at = 0.0
        self.health = 100.0

    @property
    def stage(self):
        return self.stages[min(self.cleared, len(self.stages) - 1)]

    @property
    def in_keep(self):
        return self.cleared >= len(self.stages) - 1

    def cross(self, start, end):
        if self.in_keep:
            return False
        _, gy = self.stage["target"]
        x, y = start
        nx, ny = end
        if not y < gy <= ny:
            return False
        crossing_x = x + (nx - x) * (gy - y) / (ny - y)
        seam = [
            p
            for p in self.barriers[self.cleared]
            if abs(crossing_x - p.x) <= p.spec["footprint"][0] / 2 + 1e-7
        ]
        return bool(seam) and all(not p.alive for p in seam)


@dataclass
class Record:
    gold: int = 0
    stages: int = 0
    won: bool = False
    best: int = 0


class Treasury:
    """One row per attempt. Saving the same snapshot twice never awards gold twice."""

    def __init__(self, path):
        self.path = path

    def connect(self):
        self.path.parent.mkdir(parents=True, exist_ok=True)
        db = sqlite3.connect(self.path, timeout=1.5)
        db.execute("""CREATE TABLE IF NOT EXISTS attempts (
            token TEXT PRIMARY KEY, valley TEXT NOT NULL, gold INTEGER NOT NULL,
            stages INTEGER NOT NULL, won INTEGER NOT NULL, score INTEGER NOT NULL)""")
        db.execute("""CREATE TABLE IF NOT EXISTS armoury_stock (
            item TEXT PRIMARY KEY, quantity INTEGER NOT NULL, spent INTEGER NOT NULL)""")
        db.execute(
            "CREATE TABLE IF NOT EXISTS ram_fittings (slot TEXT PRIMARY KEY, item TEXT NOT NULL)"
        )
        return db

    def reset(self):
        with closing(self.connect()) as db, db:
            db.execute("BEGIN IMMEDIATE")
            for table in ("attempts", "armoury_stock", "ram_fittings"):
                db.execute("DELETE FROM " + table)

    def save(self, token, valley, record):
        with closing(self.connect()) as db, db:
            db.execute(
                """INSERT INTO attempts VALUES (?, ?, ?, ?, ?, ?)
                ON CONFLICT(token) DO UPDATE SET gold=max(attempts.gold,excluded.gold),
                stages=max(attempts.stages,excluded.stages), won=max(attempts.won,excluded.won),
                score=max(attempts.score,excluded.score)""",
                (token, valley, record.gold, record.stages, int(record.won), record.best),
            )

    def read(self):
        with closing(self.connect()) as db:
            return {
                k: Record(gold, stages, bool(won), best)
                for k, gold, stages, won, best in db.execute(
                    """SELECT valley, sum(gold), max(stages), max(won), max(score)
                FROM attempts GROUP BY valley"""
                )
            }

    @staticmethod
    def _outfit(db):
        gross, conquests = db.execute(
            "SELECT coalesce(sum(gold),0), count(DISTINCT CASE WHEN won THEN valley END) FROM attempts"
        ).fetchone()
        rows = list(db.execute("SELECT item,quantity,spent FROM armoury_stock"))
        stock = {item: n for item, n, spent in rows}
        fit = Loadout()
        for slot, item in db.execute("SELECT slot,item FROM ram_fittings"):
            if slot in SLOTS and item in ITEMS:
                fit = fit.fit(slot, item)
        return Outfit(
            gross - sum(spent for _, _, spent in rows), min(len(RANKS) - 1, conquests), stock, fit
        )

    def outfit(self):
        with closing(self.connect()) as db, db:
            db.execute("BEGIN")
            return self._outfit(db)

    def equip(self, slot, item):
        """Check rank, unassigned copies and spendable gold under the same write lock."""
        with closing(self.connect()) as db, db:
            db.execute("BEGIN IMMEDIATE")
            outfit = self._outfit(db)
            cost = outfit.price_to_fit(slot, item)
            restriction = outfit.restriction(slot, item)
            if restriction:
                raise ValueError(restriction)
            if cost:
                db.execute(
                    """INSERT INTO armoury_stock VALUES (?,1,?)
                    ON CONFLICT(item) DO UPDATE SET quantity=quantity+1, spent=spent+excluded.spent""",
                    (item, cost),
                )
            db.execute(
                """INSERT INTO ram_fittings VALUES (?,?) ON CONFLICT(slot) DO UPDATE SET item=excluded.item""",
                (slot, item),
            )
            return self._outfit(db)
