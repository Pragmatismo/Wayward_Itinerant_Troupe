"""Reproduce the published apparatus-free study without applying any settings."""
from __future__ import annotations

import argparse
import csv
from dataclasses import asdict
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3]))
from minigames.LocustWar.balance import BalanceSettings
from minigames.LocustWar.catalog import UNITS
from minigames.LocustWar.simulation import BattleConfig, Simulation
from minigames.LocustWar.workbench import run_suite, write_reports


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--experiment', required=True, choices=('validation', 'factorial', 'role-probe'))
    parser.add_argument('--output', required=True, type=Path, help='new output directory')
    args = parser.parse_args()
    baseline = BalanceSettings.load(HERE/'baseline.json')
    candidate = BalanceSettings.load(HERE/'candidate.json')
    curve = json.loads((HERE/'proposed_curve.json').read_text())
    if args.experiment == 'role-probe':
        protocol = json.loads((HERE/'role_probe_protocol.json').read_text())
        if args.output.exists():
            parser.error('Choose a new output directory.')
        rows = []
        for name, values in protocol['settings'].items():
            settings = BalanceSettings(values)
            for scenario, field in protocol['scenarios'].items():
                for kind, unit in UNITS.items():
                    count = min(15, protocol['budget']//unit['cost'])
                    placements = [{'kind': kind, 'row': i//5,
                                   'lane': round((i%5)*4/max(1, min(5,count)-1))} for i in range(count)]
                    for seed in protocol['seeds']:
                        config = BattleConfig(**field, seed=seed)
                        result = Simulation(config, placements, [], balance=settings, record_replay=False).run()
                        rows.append({'variant': name, 'scenario': scenario, 'kind': kind,
                                     'seed': seed, 'victory': result.victory, 'saved_percent': result.saved_percent,
                                     'turns': result.turns, 'eaten': result.eaten, 'config': asdict(config),
                                     'animal_stats': result.animal_stats, 'metrics': result.metrics})
                    print(name, scenario, kind, len(rows), flush=True)
        args.output.mkdir(parents=True)
        (args.output/'report.json').write_text(json.dumps({'protocol': protocol, 'runs': rows}, indent=2)+'\n')
        return
    common = dict(seeds=(11,), heldout_seeds=(809,829), paths=('balanced','specialist','unlock_rush'),
                  formations=('chicken','mixed','guinea','staggered'), progress=print)
    if args.experiment == 'validation':
        report = run_suite(candidate, levels=range(1,13), curve=curve, **common)
    else:
        original_curve = json.loads((HERE/'baseline_curve.json').read_text())
        variants = {'curve_only': {'settings': baseline, 'curve': curve},
                    'stats_only': {'settings': candidate, 'curve': original_curve},
                    'stats_and_curve': {'settings': candidate, 'curve': curve}}
        report = run_suite(baseline, variants, levels=range(1,5), curve=original_curve, **common)
    print(json.dumps(write_reports(report, args.output), indent=2))


if __name__ == '__main__':
    main()
