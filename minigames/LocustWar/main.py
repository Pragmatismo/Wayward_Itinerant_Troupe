"""Launch the desktop game, or calculate a reproducible battle without a display."""
from __future__ import annotations

import argparse
import dataclasses
import json
from pathlib import Path
import sys

if __package__ in (None, ""):
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
    from minigames.LocustWar.simulation import BattleConfig, Simulation
else:
    from .simulation import BattleConfig, Simulation


def main():
    parser = argparse.ArgumentParser(description="Locust War — the little ecosystem with a big appetite")
    parser.add_argument("--headless", action="store_true", help="calculate a demo battle without opening a window")
    parser.add_argument("--rows", type=int, default=6)
    parser.add_argument("--cols", type=int, default=6)
    parser.add_argument("--locusts", type=int, default=120)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--export", type=Path, help="write the headless replay as JSON")
    parser.add_argument("--profile", type=Path, help="use a separate progression save file")
    args = parser.parse_args()
    if not 3 <= args.rows <= 10 or not 3 <= args.cols <= 10:
        parser.error("rows and columns must be between 3 and 10")
    if not 1 <= args.locusts <= 2000:
        parser.error("locusts must be between 1 and 2000")
    if args.headless:
        cfg = BattleConfig(rows=args.rows, cols=args.cols, locusts=args.locusts, seed=args.seed)
        placements = [{"kind": "chicken", "row": i % 3, "lane": i % args.rows} for i in range(5)]
        placements.append({"kind": "guinea", "row": 0, "lane": args.rows // 2})
        result = Simulation(cfg, placements, [{"kind": "water", "x": .2, "y": args.rows / 2, "level": 1}], {}).run()
        data = dataclasses.asdict(result) if dataclasses.is_dataclass(result) else vars(result)
        if args.export:
            args.export.parent.mkdir(parents=True, exist_ok=True)
            args.export.write_text(json.dumps({"config": dataclasses.asdict(cfg), "result": data}), encoding="utf-8")
        print(json.dumps({key: value for key, value in data.items() if key != "frames"}, indent=2))
        return
    try:
        import tkinter as tk
        from minigames.LocustWar.ui import GameApp
        root = tk.Tk()
        GameApp(root, profile_path=args.profile)
        root.mainloop()
    except ImportError as exc:
        parser.exit(1, f"Missing desktop dependency: {exc}. Install requirements.txt and your system's python3-tk package.\n")
    except tk.TclError as exc:
        parser.exit(1, f"Cannot open the desktop: {exc}. Start in a desktop session or use --headless.\n")


if __name__ == "__main__":
    main()
