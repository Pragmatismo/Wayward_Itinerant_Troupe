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
        self.rated = False
        self.points = [0] * len(self.stages)
        self.exits = [stage["target"][1] for stage in self.stages[:-1]]

    def zone(self, y):
        return sum(y > edge for edge in self.exits)

    def thresholds(self, zone):
        difficulty = VALLEYS.index(self.rules["id"]) if self.rules["id"] in VALLEYS else 0
        base = 160 + difficulty * 45 + zone * 60
        return tuple(base * multiple for multiple in (1, 2, 4, 7))

    def grade(self, zone):
        return sum(self.points[zone] >= target for target in self.thresholds(zone))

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
    medals: tuple = ()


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
        db.execute("CREATE TABLE IF NOT EXISTS stage_medals (valley TEXT, stage INTEGER, grade INTEGER, PRIMARY KEY(valley,stage))")
        db.execute("CREATE TABLE IF NOT EXISTS settlements (token TEXT PRIMARY KEY, rate INTEGER, net INTEGER)")
        db.execute("CREATE TABLE IF NOT EXISTS audiences (panel INTEGER PRIMARY KEY, seen INTEGER DEFAULT 0)")
        return db

    def reset(self):
        with closing(self.connect()) as db, db:
            db.execute("BEGIN IMMEDIATE")
            for table in ("attempts", "armoury_stock", "ram_fittings", "stage_medals", "settlements", "audiences"):
                db.execute("DELETE FROM " + table)

    def next_audience(self):
        with closing(self.connect()) as db, db:
            db.execute("INSERT OR IGNORE INTO audiences(panel) VALUES (0)")
            row = db.execute("SELECT min(panel) FROM audiences WHERE seen=0").fetchone()
            return row[0]

    def dismiss(self, panel):
        with closing(self.connect()) as db, db:
            db.execute("UPDATE audiences SET seen=1 WHERE panel=?", (panel,))

    def save(self, token, valley, record):
        with closing(self.connect()) as db, db:
            db.execute("BEGIN IMMEDIATE")
            gold = record.gold
            receipt = None
            if record.medals:
                receipt = db.execute("SELECT rate,net FROM settlements WHERE token=?", (token,)).fetchone()
                if receipt:
                    return receipt
                stages, won = db.execute("SELECT coalesce(max(stages),0),coalesce(max(won),0) FROM attempts WHERE valley=?", (valley,)).fetchone()
                best = dict(db.execute("SELECT stage,grade FROM stage_medals WHERE valley=?", (valley,)))
                if not best:
                    best = {i: 1 for i in range(stages)}
                new_stage = any(grade != 0 and best.get(i, 0) == 0 for i, grade in enumerate(record.medals))
                rate = 90 if won else 25 if new_stage or record.won else 75
                gold = record.gold * (100-rate) // 100
                receipt = rate, gold
                db.execute("INSERT INTO settlements VALUES (?,?,?)", (token,rate,gold))
                for i,g in enumerate(record.medals):
                    prior = best.get(i, 0)
                    best[i] = max(prior, g) if prior > 0 or g > 0 else min(prior, g)
                    db.execute("INSERT OR REPLACE INTO stage_medals VALUES (?,?,?)", (valley,i,best[i]))
                if record.won and not won and valley in VALLEYS:
                    conquests = {row[0] for row in db.execute("SELECT DISTINCT valley FROM attempts WHERE won")}
                    count = len(conquests.intersection(VALLEYS))
                    db.execute("INSERT OR IGNORE INTO audiences(panel) VALUES (?)", (count+1,))
            db.execute(
                """INSERT INTO attempts VALUES (?, ?, ?, ?, ?, ?)
                ON CONFLICT(token) DO UPDATE SET gold=max(attempts.gold,excluded.gold),
                stages=max(attempts.stages,excluded.stages), won=max(attempts.won,excluded.won),
                score=max(attempts.score,excluded.score)""",
                (token, valley, gold, record.stages, int(record.won), record.best),
            )

            return receipt

    def read(self):
        with closing(self.connect()) as db:
            records = {
                k: Record(gold, stages, bool(won), best)
                for k, gold, stages, won, best in db.execute(
                    """SELECT valley, sum(gold), max(stages), max(won), max(score)
                FROM attempts GROUP BY valley"""
                )
            }

            for key, record in records.items():
                best = dict(db.execute("SELECT stage,grade FROM stage_medals WHERE valley=?", (key,)))
                if best:
                    record.medals = tuple(best.get(i,0) for i in range(5))
                    record.stages = sum(g != 0 for g in record.medals)
            return records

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
