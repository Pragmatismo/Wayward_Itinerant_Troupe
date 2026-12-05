"""Completed runs only. Position and the two honour rolls share one ordering."""
from contextlib import closing
from dataclasses import dataclass
import sqlite3
from datetime import datetime, timezone


@dataclass(frozen=True)
class Entry:
    score: int
    zones: int
    metres: int
    date: str


class Scoreboard:
    def __init__(self, path):
        self.path = path

    def connect(self):
        self.path.parent.mkdir(parents=True, exist_ok=True)
        db = sqlite3.connect(self.path, timeout=1)
        db.execute("""CREATE TABLE IF NOT EXISTS runs (
            id INTEGER PRIMARY KEY, token TEXT NOT NULL UNIQUE, mode TEXT NOT NULL,
            score INTEGER NOT NULL, zones INTEGER NOT NULL, metres INTEGER NOT NULL,
            date TEXT NOT NULL)""")
        db.execute("CREATE INDEX IF NOT EXISTS podium ON runs(mode,score DESC,id)")
        return db

    def record(self, token, mode, score, zones, metres):
        with closing(self.connect()) as db, db:
            db.execute("""INSERT OR IGNORE INTO runs(token,mode,score,zones,metres,date)
                    VALUES (?,?,?,?,?,?)""", (token, mode, score, zones, metres, datetime.now(timezone.utc).date().isoformat()))
            return db.execute("""SELECT 1+count(*) FROM runs r JOIN runs me ON me.token=?
                  WHERE r.mode=me.mode AND (r.score>me.score OR (r.score=me.score AND r.id<me.id))""", (token,)).fetchone()[0]

    def top(self, mode, limit=8):
        with closing(self.connect()) as db:
            return [Entry(*row) for row in db.execute("""SELECT score,zones,metres,date FROM runs
                    WHERE mode=? ORDER BY score DESC,id LIMIT ?""", (mode, limit))]
