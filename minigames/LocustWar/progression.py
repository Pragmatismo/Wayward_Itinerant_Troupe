"""Persistent campaign, unlocks, and the manure upgrade economy.

This module has no GUI dependency. Pass a temporary ``save_path`` for tests or
headless tools; the desktop application uses the platform's user-data folder.
"""

from __future__ import annotations

import copy
import json
import os
from pathlib import Path
import shutil
import sys
import tempfile
import time
from typing import Any

from .catalog import APPARATUS, UNITS, UPGRADE_CHANNELS


CORE_CHANNELS = ("speed", "appetite", "awareness")
CORE_MULTIPLIERS = (1.0, *UPGRADE_CHANNELS["speed"]["multipliers"])
CORE_PRICES = (35, 75, 150)
MACHINE_PRICE = 450


def _fresh_training() -> dict:
    return dict(speed=0, appetite=0, awareness=0, machine=False)


def default_save_path() -> Path:
    """Return a platform-appropriate path without creating directories."""
    if sys.platform == "win32":
        base = Path(os.environ.get("LOCALAPPDATA", Path.home() / "AppData" / "Local"))
    elif sys.platform == "darwin":
        base = Path.home() / "Library" / "Application Support"
    else:
        base = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share"))
    return base / "locust-war" / "profile.json"


def _int(value: Any, default: int, minimum: int = 0, maximum: int = 10**12) -> int:
    """Saved numeric values must be integers, never bools or numeric strings."""
    if isinstance(value, bool) or not isinstance(value, int):
        return default
    return max(minimum, min(maximum, value))


def _fresh_upgrades(kind: str) -> dict:
    return {
        "speed": 0, "appetite": 0, "awareness": 0, "machine": False,
        "specials": [0] * len(UNITS[kind]["specials"]), "poop": 0, "drink": 0,
    }


def campaign_config(level: int) -> dict[str, int]:
    """Measured opening chapter, followed by a bounded endurance progression.

    The first twelve fields use the pressure curve from the balancing study.
    Later fields extrapolate it within engine limits; they are not verified
    first-clear solutions. Staggered arrival pressure keeps increasing after
    swarm size and deployment funds have reached their caps.
    """
    level = max(1, int(level))
    stage = level - 1
    return {
        "rows": min(10, 6 + stage // 8),
        "cols": min(10, 6 + stage // 8),
        "locusts": min(10_000, 100 + 28 * stage + 2 * stage * stage),
        "spawn_per_turn": ((3, 3, 3, 4, 4, 5, 8, 10, 12, 14, 16, 18)[stage]
                           if stage < 12 else min(60, 18 + (stage - 10) // 3)),
        "budget": min(1400, 240 + 10 * stage),
    }


class Profile:
    """A small versioned JSON profile with atomic, rollback-safe purchases.

    ``last_error`` is human-readable if a read or write fails. A malformed save
    is copied next to the original as ``profile.json.corrupt-<timestamp>`` before
    defaults are used. New profiles are not written until needed. Version-one
    saves are backed up and migrated to shared training on load.
    """

    def __init__(self, save_path: str | Path | None = None):
        self.save_path = Path(save_path) if save_path is not None else default_save_path()
        self.last_error: str | None = None
        self._migration_content: bytes | None = None
        self.migration_backup: Path | None = None
        self.manure = 100
        self.campaign_level = 1
        self.unlocked = ["guinea", "chicken"]
        self.upgrades = {kind: _fresh_upgrades(kind) for kind in UNITS}
        self.training = _fresh_training()
        self.apparatus_levels = {kind: 1 for kind in APPARATUS}
        self.rewarded_runs: list[str] = []
        self._load()

    def _state(self) -> dict:
        return copy.deepcopy({
            "version": 2,
            "manure": self.manure,
            "campaign_level": self.campaign_level,
            "unlocked": self.unlocked,
            "training": self.training,
            "upgrades": self.effective_upgrades(),
            "apparatus_levels": self.apparatus_levels,
            "rewarded_runs": self.rewarded_runs,
        })

    def _restore(self, state: dict) -> None:
        for key in ("manure", "campaign_level", "unlocked", "training", "upgrades", "apparatus_levels", "rewarded_runs"):
            setattr(self, key, copy.deepcopy(state[key]))
        self._sync_training()

    def _sync_training(self) -> None:
        # Mirrors keep older in-process consumers compatible. The authoritative
        # core state is training, never a species' mirrored dictionary.
        for upgrade in self.upgrades.values():
            upgrade.update(self.training)

    def effective_upgrades(self) -> dict:
        """Independent battle snapshot, including training for future unlocks."""
        upgrades = copy.deepcopy(self.upgrades)
        for upgrade in upgrades.values():
            upgrade.update(self.training)
        return upgrades

    def _load(self) -> None:
        try:
            content = self.save_path.read_bytes()
        except FileNotFoundError:
            return
        except OSError as exc:
            self.last_error = f"Could not read the profile: {exc}"
            return
        try:
            data = json.loads(content.decode("utf-8"))
            if not isinstance(data, dict):
                raise ValueError("the profile must be a JSON object")
        except (ValueError, UnicodeError) as exc:
            self.last_error = f"The saved profile was damaged; a fresh profile is being used: {exc}"
            try:
                backup = self.save_path.with_name(self.save_path.name + f".corrupt-{time.time_ns()}")
                shutil.copy2(self.save_path, backup)
            except OSError as backup_error:
                self.last_error += f". Could not preserve a backup: {backup_error}"
            return
        self.manure = _int(data.get("manure"), 100)
        self.campaign_level = _int(data.get("campaign_level"), 1, 1, 1_000_000)
        unlocked = data.get("unlocked", [])
        if isinstance(unlocked, list):
            self.unlocked += [kind for kind in UNITS if kind in unlocked and kind not in self.unlocked]
        upgrades = data.get("upgrades", {})
        if isinstance(upgrades, dict):
            for kind, current in self.upgrades.items():
                raw = upgrades.get(kind, {})
                if not isinstance(raw, dict):
                    continue
                for channel in CORE_CHANNELS:
                    current[channel] = _int(raw.get(channel), 0, 0, 3)
                for channel in ("poop", "drink"):
                    current[channel] = _int(raw.get(channel), 0, 0, 2)
                specials = raw.get("specials", [])
                if isinstance(specials, list):
                    current["specials"] = [
                        _int(specials[i], 0, 0, 3) if i < len(specials) else 0
                        for i in range(len(current["specials"]))
                    ]
                current["machine"] = raw.get("machine") is True and all(current[c] == 3 for c in CORE_CHANNELS)
        apparatus = data.get("apparatus_levels", {})
        if isinstance(apparatus, dict):
            for kind in APPARATUS:
                self.apparatus_levels[kind] = _int(apparatus.get(kind), 1, 1, APPARATUS[kind]["max_level"])
        runs = data.get("rewarded_runs", [])
        if isinstance(runs, list):
            self.rewarded_runs = list(dict.fromkeys(run for run in runs if isinstance(run, str) and 0 < len(run) <= 128))
        if _int(data.get("version"), 1) >= 2:
            raw = data.get("training", {})
            if isinstance(raw, dict):
                for channel in CORE_CHANNELS:
                    self.training[channel] = _int(raw.get(channel), 0, 0, 3)
                self.training["machine"] = raw.get("machine") is True and all(self.training[c] == 3 for c in CORE_CHANNELS)
        else:
            # Highest purchased tiers become flock tiers. Refund all duplicate
            # expenditure at the original prices, including duplicate capstones.
            spent = sum(sum(CORE_PRICES[:u[c]]) for u in self.upgrades.values() for c in CORE_CHANNELS)
            spent += MACHINE_PRICE * sum(u["machine"] for u in self.upgrades.values())
            self.training = {c: max(u[c] for u in self.upgrades.values()) for c in CORE_CHANNELS}
            self.training["machine"] = any(u["machine"] for u in self.upgrades.values())
            shared_cost = sum(sum(CORE_PRICES[:self.training[c]]) for c in CORE_CHANNELS)
            shared_cost += MACHINE_PRICE * self.training["machine"]
            self.manure += spent - shared_cost
            self._migration_content = content
            self.migration_backup = self.save_path.with_name(self.save_path.name + f".pre-shared-training-{time.time_ns()}")
        self._sync_training()
        if self._migration_content is not None:
            self.save()

    def _preserve_migration(self) -> None:
        if self._migration_content is None:
            return
        if self.migration_backup.exists():
            if self.migration_backup.read_bytes() != self._migration_content:
                raise OSError("The migration backup does not match the original profile.")
            return
        with self.migration_backup.open("xb") as handle:
            handle.write(self._migration_content)
            handle.flush()
            os.fsync(handle.fileno())

    def save(self) -> bool:
        """Write a complete profile beside a temp file, then replace atomically."""
        temporary: str | None = None
        try:
            self.save_path.parent.mkdir(parents=True, exist_ok=True)
            self._preserve_migration()
            with tempfile.NamedTemporaryFile(
                mode="w", encoding="utf-8", prefix=".profile-", suffix=".tmp",
                dir=self.save_path.parent, delete=False,
            ) as handle:
                temporary = handle.name
                json.dump(self._state(), handle, indent=2, ensure_ascii=False)
                handle.write("\n")
                handle.flush()
                os.fsync(handle.fileno())
            os.replace(temporary, self.save_path)
            self._migration_content = None
            self.last_error = None
            return True
        except OSError as exc:
            self.last_error = f"Could not save progress: {exc}"
            if temporary:
                try:
                    Path(temporary).unlink(missing_ok=True)
                except OSError:
                    pass
            return False

    def _finish_purchase(self, previous: dict) -> bool:
        if self.save():
            return True
        self._restore(previous)
        return False

    def unlock_cost(self, kind: str) -> int | None:
        if kind not in UNITS or kind in self.unlocked:
            return None
        return int(UNITS[kind]["unlock_cost"])

    def unlock(self, kind: str) -> bool:
        cost = self.unlock_cost(kind)
        if cost is None or self.manure < cost:
            return False
        previous = self._state()
        self.manure -= cost
        self.unlocked.append(kind)
        return self._finish_purchase(previous)

    def upgrade_cost(self, kind: str, channel: str) -> int | None:
        if kind not in self.unlocked or kind not in UNITS:
            return None
        upgrade = self.upgrades[kind]
        if channel in CORE_CHANNELS:
            level = getattr(self, "training", upgrade)[channel]
            return CORE_PRICES[level] if level < 3 else None
        if channel in ("poop", "drink"):
            level = upgrade[channel]
            return (40, 90)[level] if level < 2 else None
        if channel == "machine":
            core = getattr(self, "training", upgrade)
            return MACHINE_PRICE if not core["machine"] and all(core[c] == 3 for c in CORE_CHANNELS) else None
        if channel.startswith("special_"):
            try:
                index = int(channel.removeprefix("special_"))
            except ValueError:
                return None
            if 0 <= index < len(upgrade["specials"]):
                level = upgrade["specials"][index]
                return (65, 125, 220)[level] if level < 3 else None
        return None

    def upgrade_unit(self, kind: str, channel: str) -> bool:
        if kind not in self.unlocked or kind not in UNITS:
            return False
        if channel in (*CORE_CHANNELS, "machine"):
            return self.upgrade_training(channel)
        cost = self.upgrade_cost(kind, channel)
        if cost is None or self.manure < cost:
            return False
        previous = self._state()
        self.manure -= cost
        if channel == "machine":
            self.upgrades[kind][channel] = True
        elif channel.startswith("special_"):
            self.upgrades[kind]["specials"][int(channel.removeprefix("special_"))] += 1
        else:
            self.upgrades[kind][channel] += 1
        return self._finish_purchase(previous)

    def training_cost(self, channel: str) -> int | None:
        if channel in CORE_CHANNELS:
            level = self.training[channel]
            return CORE_PRICES[level] if level < 3 else None
        if channel == "machine":
            return MACHINE_PRICE if not self.training["machine"] and all(self.training[c] == 3 for c in CORE_CHANNELS) else None
        return None

    def upgrade_training(self, channel: str) -> bool:
        cost = self.training_cost(channel)
        if cost is None or self.manure < cost:
            return False
        previous = self._state()
        self.manure -= cost
        if channel == "machine":
            self.training[channel] = True
        else:
            self.training[channel] += 1
        self._sync_training()
        return self._finish_purchase(previous)

    def reset(self, balance_path: str | Path | None = None) -> bool:
        """Reset progress and optionally balance defaults as one rollback-safe action.

        Prepare both files before replacing either. If a replacement fails,
        restore each replaced file from its original bytes. No live in-memory
        state changes until all writes succeed.
        """
        fresh = dict(version=2, manure=100, campaign_level=1, unlocked=["guinea", "chicken"],
                     training=_fresh_training(), upgrades={k: _fresh_upgrades(k) for k in UNITS},
                     apparatus_levels={k: 1 for k in APPARATUS}, rewarded_runs=[])
        payloads = {self.save_path: json.dumps(fresh, indent=2).encode() + b"\n"}
        if balance_path is not None:
            from .balance import BalanceSettings
            payloads[Path(balance_path)] = json.dumps(BalanceSettings().to_dict(), indent=2, sort_keys=True).encode() + b"\n"
        staged, backups, replaced = {}, {}, []
        def stage(path, content):
            with tempfile.NamedTemporaryFile("wb", dir=path.parent, prefix=".new-game-", suffix=".tmp", delete=False) as handle:
                temporary = Path(handle.name)
                staged_files.append(temporary)
                handle.write(content)
                handle.flush()
                os.fsync(handle.fileno())
            return temporary
        staged_files = []
        try:
            self.save_path.parent.mkdir(parents=True, exist_ok=True)
            self._preserve_migration()
            for path, content in payloads.items():
                path.parent.mkdir(parents=True, exist_ok=True)
                backups[path] = stage(path, path.read_bytes()) if path.exists() else None
                staged[path] = stage(path, content)
            for path, temporary in staged.items():
                os.replace(temporary, path)
                replaced.append(path)
        except OSError as exc:
            errors = []
            for path in reversed(replaced):
                try:
                    if backups[path] is None:
                        path.unlink(missing_ok=True)
                    else:
                        os.replace(backups[path], path)
                except OSError as rollback_error:
                    errors.append(str(rollback_error))
            self.last_error = f"Could not start a new game: {exc}"
            if errors:
                # Keep recovery copies if the filesystem also rejects rollback.
                self.last_error += "; could not restore all files: " + "; ".join(errors)
                self.last_error += ". Recovery files: " + ", ".join(str(p) for p in backups.values() if p and p.exists())
                staged_files = [p for p in staged_files if p not in backups.values()]
            return False
        finally:
            for temporary in staged_files:
                temporary.unlink(missing_ok=True)
        self._restore(fresh)
        self._migration_content = None
        self.last_error = None
        return True

    def apparatus_cost(self, kind: str) -> int | None:
        if kind not in APPARATUS:
            return None
        current = self.apparatus_levels[kind]
        return 50 * current if current < APPARATUS[kind]["max_level"] else None

    def upgrade_apparatus(self, kind: str) -> bool:
        cost = self.apparatus_cost(kind)
        if cost is None or self.manure < cost:
            return False
        previous = self._state()
        self.manure -= cost
        self.apparatus_levels[kind] += 1
        return self._finish_purchase(previous)

    def award(self, result: Any, mode: str, level: int, run_id: str) -> int:
        """Reward a completed battle once, including after application restarts.

        Every eaten locust earns one manure. A victory adds two per surviving
        plant. Sandbox battles earn the same currency, but never unlock campaign
        stages. Replay and scrubbing must reuse the original ``run_id``.
        """
        if mode not in ("campaign", "sandbox"):
            raise ValueError("mode must be 'campaign' or 'sandbox'")
        if not isinstance(run_id, str) or not 0 < len(run_id) <= 128:
            raise ValueError("run_id must be a nonempty string of at most 128 characters")
        if run_id in self.rewarded_runs:
            return 0
        get = result.get if isinstance(result, dict) else lambda key, default=None: getattr(result, key, default)
        eaten = _int(get("eaten", 0), 0)
        plants = _int(get("plants_remaining", 0), 0)
        total = _int(get("total_plants", max(1, plants)), max(1, plants), 1)
        victory = get("victory", False) is True and plants * 100 >= total * 40
        earned = eaten + (plants * 2 if victory else 0)
        previous = self._state()
        self.manure += earned
        self.rewarded_runs.append(run_id)
        if mode == "campaign" and victory and level == self.campaign_level:
            self.campaign_level += 1
        if not self._finish_purchase(previous):
            return 0
        return earned
