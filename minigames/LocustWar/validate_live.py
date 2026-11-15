"""Recheck the reviewed campaign witnesses through live combat and real saves.

Run ``python -m minigames.LocustWar.validate_live --output work/live-check.json``.
Only temporary profiles are opened. No player preset or progress is read.
"""
from __future__ import annotations

import argparse
import gzip
import hashlib
import json
from pathlib import Path
import tempfile

from .balance import BalanceSettings
from .balance_system import training_queue
from .progression import Profile, campaign_config
from .simulation import BattleConfig, Simulation
from .workbench import LIVE_RULESET

HERE = Path(__file__).resolve().parent


def validate(progress=print):
    archive = HERE / "balance_reports" / "role_system" / "report.json.gz"
    with gzip.open(archive, "rt", encoding="utf-8") as stream:
        report = json.load(stream)
    settings = BalanceSettings()
    if settings.to_dict() != report["settings"]:
        raise ValueError("Live defaults differ from the reviewed preset. Run a new workbench study before claiming these results.")
    checks = []
    campaigns = [c for c in report["campaigns"] if c["variant"] == "shared_training_role_caps"]
    with tempfile.TemporaryDirectory(prefix="locust-live-verification-") as directory:
        for i, campaign in enumerate(campaigns):
            path = Path(directory) / f"profile-{i}.json"
            profile = Profile(path)
            queue = training_queue(campaign["path"])
            index = 0
            for step in campaign["steps"]:
                purchases = []
                while index < len(queue):
                    action, key, target = queue[index]
                    cost = profile.unlock_cost(key) if action == "unlock" else profile.training_cost(key)
                    if cost is None or cost > profile.manure:
                        break
                    success = profile.unlock(key) if action == "unlock" else profile.upgrade_training(key)
                    if not success:
                        raise AssertionError(profile.last_error or "An affordable purchase failed.")
                    purchases.append(dict(action=action, key=key, target=target, cost=cost))
                    index += 1
                level = step["level"]
                cfg = campaign_config(level)
                assert profile.campaign_level == level
                assert profile.manure == step["money_before"]
                assert profile.unlocked == step["unlocked"]
                assert profile.effective_upgrades() == step["upgrades"]
                assert cfg["budget"] == step["budget"]
                assert all(step["config"][k] == cfg[k] for k in ("rows", "cols", "locusts", "spawn_per_turn"))
                # Start from disk as the desktop does, rather than trusting only
                # the in-memory shared-training mirrors.
                if path.exists():
                    profile = Profile(path)
                before = profile._state()
                result = Simulation(BattleConfig(**step["config"]), step["placements"], [],
                                    profile.effective_upgrades(), balance=settings, record_replay=False).run()
                actual = {k: getattr(result, k) for k in step["expected"]}
                assert actual == step["expected"], (campaign["seed"], campaign["path"], level, actual)
                assert result.victory
                earned = profile.award(result, "campaign", level, f"verification-{i}-{level}")
                assert earned == result.eaten + 2*result.plants_remaining
                assert Profile(path)._state() == profile._state()
                checks.append(dict(split=campaign["split"], seed=campaign["seed"], path=campaign["path"],
                    level=level, config=step["config"], budget=cfg["budget"], apparatus=[],
                    placements=step["placements"], profile_before=before, purchases=purchases,
                    expected=actual, saved_percent=result.saved_percent,
                    earned=earned, balance_after=profile.manure, verified=True))
            if progress:
                progress(f"{campaign['split']} seed {campaign['seed']} / {campaign['path']}: {len(campaign['steps'])} live fields verified", flush=True)
    sources = ("simulation.py", "balance.py", "catalog.py", "progression.py", "validate_live.py", "navigation.py")
    return dict(ruleset=LIVE_RULESET, all_verified=True, campaigns=len(campaigns), fields=len(checks),
        protocol="Reviewed affordable witnesses; no apparatus; actual Profile purchases, disk reloads and first-clear rewards. No formation search or tuning.",
        limits="Eight fields, two purchase priorities, training seed 31 and validation seeds 701/709. No species mastery purchased; not a new full-roster dominance study.",
        archived_report_sha256=hashlib.sha256(archive.read_bytes()).hexdigest(),
        source_sha256={name: hashlib.sha256((HERE / name).read_bytes()).hexdigest() for name in sources},
        settings=settings.to_dict(), checks=checks)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    if args.output.exists():
        parser.error("Choose a new output path; existing results are preserved.")
    result = validate()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with args.output.open("x", encoding="utf-8") as stream:
        json.dump(result, stream, indent=2)
        stream.write("\n")
    print(f"Verified {result['fields']} fields across {result['campaigns']} live campaign traces.")


if __name__ == "__main__":
    main()
