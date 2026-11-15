"""Review-only prototypes for role preservation and shared flock training.

Nothing here is used by the live game. Reports record the experimental rule
explicitly: a preset alone cannot reproduce a rule-changing experiment.
"""
from __future__ import annotations

import argparse
from collections import Counter, defaultdict
import copy
from dataclasses import asdict, dataclass, field
import hashlib
import gzip
import json
from pathlib import Path
from statistics import mean

from .balance import BalanceSettings
from .catalog import UNITS
from .simulation import BattleConfig, Simulation
from .workbench import _fresh_upgrades, build_formation

RULE_VERSION = 'shared-training-basic-target-roles-v1'
VARIANTS = ('species_training', 'shared_training', 'shared_training_role_caps')
FORMATIONS = tuple(UNITS) + ('mixed', 'staggered', 'frontline', 'interceptors', 'heavy')
SINGLE_TARGET = ('chicken', 'starling')
HERE = Path(__file__).resolve().parent


class CropLost(Exception):
    pass


class ResearchSimulation(Simulation):
    """Historical uncapped control; skip cleanup after irreversible crop loss.

    Live ordinary attacks now preserve roles. This explicit override keeps the
    original shared-versus-species experiment reproducible with its recorded
    numeric snapshot, rather than silently changing its control group.
    """
    def _attack(self, unit, target=None, multiplier=1, radius=None, quantity=None, forward=False):
        if unit.kind in SINGLE_TARGET and radius is None and quantity is None and multiplier == 1 and not forward:
            radius = self._attack_radius(unit)
        return super()._attack(unit, target, multiplier, radius, quantity, forward)

    def _step(self):
        super()._step()
        if sum(p.stalk for p in self.plants)*100 < len(self.plants)*40:
            raise CropLost

    def run(self, progress_callback=None):
        try:
            return super().run(progress_callback)
        except CropLost:
            result = self._result(False, 'Research stopped at irreversible crop loss.')
            result.metrics['truncated_at_crop_loss'] = True
            return result


class RoleSimulation(ResearchSimulation):
    """Experimental basic-attack role cap; charged specials keep their own rules."""
    def _attack(self, unit, target=None, multiplier=1, radius=None, quantity=None, forward=False):
        if unit.kind in SINGLE_TARGET and radius is None and quantity is None and multiplier == 1 and not forward:
            # Keep the same action-roll order as ordinary Simulation._attack.
            radius = self._attack_radius(unit)
            quantity = min(1, self._attack_quantity(unit))
        return super()._attack(unit, target, multiplier, radius, quantity, forward)


def training_queue(path):
    """Identical priorities for the species-only and shared-training controls."""
    if path not in ('training_first', 'exploration'):
        raise ValueError('Unknown purchase path')
    channels = ('speed', 'appetite', 'awareness')
    train = lambda tier: [('train', channel, tier) for channel in channels]
    if path == 'training_first':
        return train(1)+train(2)+[('unlock','duck',1)]+train(3)+[('unlock','starling',1),
            ('train','machine',1),('unlock','meerkat',1),('unlock','dragon',1)]
    return [('train','speed',1),('train','appetite',1),('unlock','duck',1),('train','awareness',1),
            ('unlock','starling',1)]+train(2)+[('unlock','meerkat',1)]+train(3)+[
            ('unlock','dragon',1),('train','machine',1)]


@dataclass
class TrainingState:
    shared: bool
    money: int = 100
    unlocked: list = field(default_factory=lambda: ['guinea','chicken'])
    levels: dict = field(default_factory=lambda: dict(speed=0, appetite=0, awareness=0, machine=False))
    ledger: list = field(default_factory=list)
    index: int = 0

    def upgrades(self):
        data = _fresh_upgrades()
        for kind in UNITS if self.shared else ('chicken',):
            data[kind].update(self.levels)
        return data

    def spend(self, path, level):
        actions = training_queue(path)
        while self.index < len(actions):
            action, key, target = actions[self.index]
            if action == 'unlock':
                cost = UNITS[key]['unlock_cost']
            elif key == 'machine':
                if not all(self.levels[channel] == 3 for channel in ('speed','appetite','awareness')):
                    raise ValueError('Capstone requires all branches')
                cost = 450
            else:
                if self.levels[key] != target-1:
                    raise ValueError('Skipped training tier')
                cost = (35,75,150)[target-1]
            if cost > self.money:
                break
            self.money -= cost
            if action == 'unlock':
                self.unlocked.append(key)
            else:
                self.levels[key] = bool(target) if key == 'machine' else target
            self.ledger.append(dict(level=level, action=action, key=key, target=target,
                                    cost=cost, balance=self.money))
            self.index += 1

    def reward(self, level, result):
        if not result.victory:
            raise ValueError('Defeats do not finance this research campaign')
        earned = result.eaten+2*result.plants_remaining
        self.money += earned
        self.ledger.append(dict(level=level, action='first_clear', earned=earned,
                                eaten=result.eaten, plants=result.plants_remaining, balance=self.money))


def formation(name, config, unlocked):
    if name not in ('frontline','interceptors','heavy'):
        return build_formation(name, config, unlocked)
    orders = {'frontline':('guinea','duck','chicken'), 'interceptors':('duck','starling'),
              'heavy':('dragon','meerkat','chicken')}
    order = [k for k in orders[name] if k in unlocked]
    if len(order) < 2:
        return None
    placements, spent = [], 0
    while len(placements) < 3*(config['rows']-1):
        affordable = [k for k in order if UNITS[k]['cost'] <= config['budget']-spent]
        if not affordable:
            break
        preferred = order[len(placements) % len(order)]
        kind = preferred if preferred in affordable else affordable[0]
        index = len(placements)
        placements.append(dict(kind=kind, row=index//(config['rows']-1), lane=index%(config['rows']-1)))
        spent += UNITS[kind]['cost']
    return dict(name=name, placements=placements, spent=spent, composition=dict(Counter(p['kind'] for p in placements)))


def ranking(row):
    return row['victory'], row['saved_percent'], row['leaf_saved_percent'], -row['turns']


def _progress(message):
    print(message, flush=True)


def run_campaigns(settings, curve, seeds=(31,), heldout=(701,709), levels=8, max_turns=600, progress=_progress, checkpoint=None):
    if not seeds or not heldout or not 1 <= levels <= 12 or max_turns < 1:
        raise ValueError('Choose training/held-out seeds, 1–12 fields and a positive turn cap')
    if len(set(seeds)) != len(seeds) or len(set(heldout)) != len(heldout):
        raise ValueError('Repeated seeds are not independent campaign traces')
    if set(seeds) & set(heldout):
        raise ValueError('Training and validation seeds must be disjoint')
    report = dict(rule_version=RULE_VERSION, settings=settings.to_dict(), curve=curve, runs=[], campaigns=[],
                  protocol=dict(training_seeds=list(seeds), heldout_seeds=list(heldout), levels=levels,
                                max_turns=max_turns, apparatus=[], natural_water=True,
                                basic_single_target=list(SINGLE_TARGET), formations=FORMATIONS,
                                failure_policy='Stop at irreversible <40% stalks; failed-run metrics are truncated, winning results are unchanged.',
                                note='Frozen prototype; revised matched queues, no specials purchased, no farming. '
                                     'A 600-turn failure is not proof of impossibility. Best-of-pool search is not player win probability.'))
    for variant in VARIANTS:
        for split, sample in (('training',seeds),('heldout',heldout)):
            for seed in sample:
                for path in ('training_first','exploration'):
                    state = TrainingState(shared=variant!='species_training')
                    campaign = dict(variant=variant, split=split, seed=seed, path=path, steps=[], passed=0)
                    report['campaigns'].append(campaign)
                    for level in range(1,levels+1):
                        state.spend(path,level)
                        cfg = curve[str(level)]
                        config = BattleConfig(**{k:cfg[k] for k in ('rows','cols','locusts','spawn_per_turn')},
                                              seed=seed*1009+level*9176,max_turns=max_turns)
                        upgrades = state.upgrades()
                        candidates = []
                        for name in FORMATIONS:
                            f = formation(name,cfg,state.unlocked)
                            if f is None or not f['placements']:
                                continue
                            engine = RoleSimulation if variant=='shared_training_role_caps' else ResearchSimulation
                            result = engine(config,f['placements'],[],upgrades,balance=settings,record_replay=False).run()
                            row = dict(id=len(report['runs']),variant=variant,split=split,seed=seed,path=path,level=level,
                                       formation=name,composition=dict(Counter(p['kind'] for p in f['placements'])),
                                       spent=f['spent'],victory=result.victory,saved_percent=result.saved_percent,
                                       leaf_saved_percent=result.metrics['leaf_health_saved_percent'],turns=result.turns,
                                       eaten=result.eaten,animal_stats=result.animal_stats)
                            row['truncated_at_crop_loss'] = result.metrics.get('truncated_at_crop_loss',False)
                            report['runs'].append(row)
                            candidates.append((row,f,result))
                        best, f, result = max(candidates,key=lambda x:ranking(x[0]))
                        campaign['steps'].append(dict(level=level,best_run=best['id'],saved_percent=best['saved_percent'],
                            passed=result.victory,config=asdict(config),placements=f['placements'],upgrades=copy.deepcopy(upgrades),
                            budget=cfg['budget'],ledger_before=copy.deepcopy(state.ledger),money_before=state.money,
                            unlocked=list(state.unlocked),expected=dict(victory=result.victory,turns=result.turns,
                                eaten=result.eaten,plants_remaining=result.plants_remaining)))
                        if progress:
                            progress(f"{variant} {split}:{seed} {path} L{level}: {best['formation']} "
                                     f"saved {best['saved_percent']:.1f}% {'PASS' if result.victory else 'BLOCKED'} ({len(report['runs'])} trials)")
                        if not result.victory:
                            break
                        campaign['passed'] = level
                        state.reward(level,result)
                    if checkpoint:
                        checkpoint(report)
    return report


def paired_assessment(report):
    """Compare winners on the same reached-and-solved field/profile cases."""
    eligible = {variant:set() for variant in VARIANTS}
    groups = defaultdict(list)
    for c in report['campaigns']:
        if c['split']=='heldout':
            for s in c['steps']:
                if len(s['unlocked'])>=3 and s['passed']:
                    eligible[c['variant']].add((c['seed'],c['path'],s['level']))
    for row in report['runs']:
        if row['split']=='heldout':
            groups[(row['variant'],row['seed'],row['path'],row['level'])].append(row)
    common = set.intersection(*eligible.values())
    result = dict(cases=len(common),variants={})
    for variant in VARIANTS:
        credit, competitive = Counter(), []
        for case in sorted(common):
            rows = groups[(variant,*case)]
            best = max(rows,key=ranking)
            tied = [row for row in rows if ranking(row)==ranking(best)]
            for row in tied:
                kind = next(iter(row['composition'])) if len(row['composition'])==1 else 'mixed'
                credit[kind] += 1/len(tied)
            competitive.append(len({tuple(sorted(row['composition'])) for row in rows
                                    if row['victory'] and row['saved_percent']>=best['saved_percent']-10}))
        result['variants'][variant] = dict(best_shares={kind:credit[kind]/max(1,len(common)) for kind in (*UNITS,'mixed')},
                                            competitive_species_sets_mean=mean(competitive) if competitive else 0)
    return result


def evaluate(report):
    """Release gates are design targets, not significance tests or fitted scores."""
    rows = report['runs']
    result = {}
    for variant in VARIANTS:
        campaigns = [c for c in report['campaigns'] if c['variant']==variant and c['split']=='heldout']
        if not campaigns:
            continue
        wins, chicken_credit, mixed_credit = 0, 0., 0.
        pure_credit = Counter()
        late_saved = [s['saved_percent'] for c in campaigns for s in c['steps']
                      if s['level']>=report['protocol']['levels']-2 and s['passed']]
        unlocked_counts = {(c['seed'],c['path'],s['level']):len(s['unlocked'])
                           for c in campaigns for s in c['steps']}
        by_scenario = defaultdict(list)
        for row in rows:
            if row['variant']==variant and row['split']=='heldout':
                by_scenario[(row['seed'],row['path'],row['level'])].append(row)
        competitive_sets = []
        for scenario, choices in by_scenario.items():
            if unlocked_counts[scenario] < 3:
                continue
            best = max(choices,key=ranking)
            competitive_sets.append(len({tuple(sorted(r['composition'])) for r in choices
                                         if r['victory'] and r['saved_percent']>=best['saved_percent']-10}))
            if not best['victory']:
                continue
            tied = [r for r in choices if ranking(r)==ranking(best)]
            wins += 1
            chicken_credit += sum(r['formation']=='chicken' for r in tied)/len(tied)
            mixed_credit += sum(len(r['composition'])>=2 for r in tied)/len(tied)
            for row in tied:
                if len(row['composition'])==1:
                    pure_credit[next(iter(row['composition']))] += 1/len(tied)
        chicken_share = chicken_credit/max(1,wins)
        mixed_share = mixed_credit/max(1,wins)
        complete = len(campaigns)==len(report['protocol']['heldout_seeds'])*2 and all(c['passed']==report['protocol']['levels'] for c in campaigns)
        result[variant] = dict(campaigns=len(campaigns),mean_fields_passed=mean(c['passed'] for c in campaigns),
            chicken_best_share=chicken_share,mixed_best_share=mixed_share,solved_field_cases=wins,
            monoculture_best_shares={kind:pure_credit[kind]/max(1,wins) for kind in UNITS},
            late_field_mean_saved=mean(late_saved) if late_saved else None,
            dominance_scope='Reached held-out fields with at least three species unlocked; ties split credit.',
            competitive_species_sets_mean=mean(competitive_sets) if competitive_sets else 0,
            gates=dict(all_tested_paths_complete=complete,chicken_best_share_at_most_40pct=bool(wins) and chicken_share<=.4,
                       mixed_best_share_at_least_40pct=bool(wins) and mixed_share>=.4,
                       no_other_monoculture_above_40pct=bool(wins) and max(pure_credit.values(),default=0)/wins<=.4,
                       late_field_mean_saved_55_to_85=bool(late_saved) and 55<=mean(late_saved)<=85,
                       mean_three_competitive_rosters=bool(competitive_sets) and mean(competitive_sets)>=3))
    paired = paired_assessment(report)
    for variant, data in result.items():
        data['paired_common_cases'] = paired['cases']
        data['paired_common'] = paired['variants'][variant]
        shares = data['paired_common']['best_shares']
        data['gates']['paired_mixed_best_at_least_40pct'] = bool(paired['cases']) and shares['mixed']>=.4
        data['gates']['paired_no_monoculture_above_40pct'] = bool(paired['cases']) and max(shares[k] for k in UNITS)<=.4
    return result


def verify_campaign(campaign, settings, curve):
    state = TrainingState(shared=campaign['variant']!='species_training')
    engine = RoleSimulation if campaign['variant']=='shared_training_role_caps' else ResearchSimulation
    passed = 0
    for expected_level, step in enumerate(campaign['steps'],1):
        level = step['level']
        if level != expected_level:
            return False
        state.spend(campaign['path'],level)
        if state.ledger!=step['ledger_before'] or state.money!=step['money_before'] or state.upgrades()!=step['upgrades'] or state.unlocked!=step['unlocked']:
            return False
        cfg = curve[str(level)]
        placements = step['placements']
        if (step['budget']!=cfg['budget'] or sum(UNITS[p['kind']]['cost'] for p in placements)>cfg['budget'] or
            any(p['kind'] not in state.unlocked for p in placements) or
            any(p['row'] not in (0,1,2) or not 0<=p['lane']<cfg['rows']-1 for p in placements) or
            len({(p['row'],p['lane']) for p in placements})!=len(placements)):
            return False
        config = BattleConfig(**step['config'])
        if config.seed != campaign['seed']*1009+level*9176:
            return False
        if any(getattr(config,k)!=cfg[k] for k in ('rows','cols','locusts','spawn_per_turn')):
            return False
        result = engine(config,placements,[],state.upgrades(),balance=settings,record_replay=False).run()
        if any(getattr(result,k)!=v for k,v in step['expected'].items()):
            return False
        if not result.victory:
            return step is campaign['steps'][-1] and campaign['passed']==passed
        passed = level
        state.reward(level,result)
    return campaign['passed']==passed


def source_hashes():
    return {name:hashlib.sha256((HERE/name).read_bytes()).hexdigest()
            for name in ('balance_system.py','simulation.py','balance.py','catalog.py','navigation.py','cone_geometry.py')}


def render_report(report):
    evaluation = evaluate(report)
    lines = ['# Shared training and attack-role prototype', '',
        'Research only: no live rules, profile, preset or campaign curve were changed.', '',
        f"Recorded {len(report['runs'])} formation trials across {len(report['campaigns'])} campaign traces. "
        f"Fields 1–{report['protocol']['levels']}; turn limit {report['protocol']['max_turns']}.", '',
        'All variants use identical revised purchase priorities, stat settings, deployment prices, seeds and field configurations. '
        'The species-training control applies core purchases to Chicken; shared training applies them to the whole flock, including future unlocks. '
        'The role-cap variant also limits Chicken and Starling to one target per ordinary attack, while named specials retain their explicit rules.', '',
        '## Held-out comparison', '',
        '| Rules | Mean fields passed | Chicken best | Mixed best | Leading monoculture | Competitive species sets | All tested paths complete |',
        '| --- | ---: | ---: | ---: | --- | ---: | --- |']
    for variant, result in evaluation.items():
        dominant = max(result['monoculture_best_shares'],key=result['monoculture_best_shares'].get)
        share = result['monoculture_best_shares'][dominant]
        lines.append(f"| {variant} | {result['mean_fields_passed']:.2f} | {100*result['chicken_best_share']:.1f}% | "
                     f"{100*result['mixed_best_share']:.1f}% | {dominant} {100*share:.1f}% | "
                     f"{result['competitive_species_sets_mean']:.2f} | {result['gates']['all_tested_paths_complete']} |")
    lines += ['', 'Dominance and competitive-roster measures use reached held-out fields with at least three species unlocked. '
        'Ties share credit. Competitive means passing within ten crop-preservation points of the best result. '
        'Different species sets count separately; different arrangements of the same species set do not.', '',
        '## Common-case cross-check', '',
        'Progression changes which fields are reached. The following comparison holds the solved field/profile cases constant across all three rulesets. '
        'It complements campaign reach; it does not count newly reachable fields as failures.', '',
        '| Rules | Common cases | Chicken best | Mixed best | Competitive species sets |', '| --- | ---: | ---: | ---: | ---: |']
    for variant,data in evaluation.items():
        paired=data['paired_common'];shares=paired['best_shares']
        lines.append(f"| {variant} | {data['paired_common_cases']} | {100*shares['chicken']:.1f}% | {100*shares['mixed']:.1f}% | {paired['competitive_species_sets_mean']:.2f} |")
    lines += ['', '## Campaign reach', '', '| Rules | Split | Seed | Purchase path | Fields passed |', '| --- | --- | ---: | --- | ---: |']
    for campaign in report['campaigns']:
        lines.append(f"| {campaign['variant']} | {campaign['split']} | {campaign['seed']} | {campaign['path']} | {campaign['passed']} |")
    lines += ['', '## Provisional release gates', '']
    for variant, result in evaluation.items():
        failed = [key for key,value in result['gates'].items() if not value]
        lines.append(f"- {variant}: "+('all pilot gates pass' if not failed else 'fails '+', '.join(failed)))
    lines += ['', '## Interpretation limits', '',
        '- This is an eight-field pilot, not proof of full campaign balance. Training and validation master seeds are separate, but fields and paths sharing a master seed are correlated.',
        '- Formation search selects the best tested option. The percentages describe this pool, not player first-attempt win probabilities or global optimality.',
        '- No specials are purchased in these matched purchase queues. Special-heavy species mastery must be tested separately.',
        '- Placed apparatus is excluded; two natural water sources remain.',
        '- Trials stop at irreversible crop loss or the configured turn limit. Failed-trial metrics are truncated; passing traces are full clears.',
        '- Passing the small pilot is insufficient for release: extend the chapter, test each species specialization, and add more independent validation seeds.', '']
    return '\n'.join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output',type=Path)
    parser.add_argument('--levels',type=int,default=8,choices=range(1,13))
    parser.add_argument('--max-turns',type=int,default=600)
    parser.add_argument('--verify',type=Path)
    args = parser.parse_args()
    base = HERE/'balance_reports'/'cone_study'
    settings = BalanceSettings.load(base/'candidate.json')
    curve = json.loads((base/'proposed_curve.json').read_text())
    if args.verify:
        report = json.loads(gzip.decompress(args.verify.read_bytes()).decode() if args.verify.suffix=='.gz' else args.verify.read_text())
        if report['rule_version']!=RULE_VERSION:
            raise ValueError('Unsupported rule version')
        if report.get('source_sha256')!=source_hashes():
            raise ValueError('Prototype sources differ from the recorded study; use its matching repository revision')
        settings = BalanceSettings(report['settings'])
        curve = report['curve']
        results = [verify_campaign(c,settings,curve) for c in report['campaigns']]
        print(f"Verified {sum(results)}/{len(results)} campaign traces")
        if not all(results): raise SystemExit(1)
        return
    if args.output is None: parser.error('--output is required for a new study')
    if args.output.exists(): parser.error('Choose a new output directory')
    args.output.mkdir(parents=True)
    def save_checkpoint(report):
        (args.output/'checkpoint.json').write_text(json.dumps(report,allow_nan=False)+'\n')
    report = run_campaigns(settings,curve,levels=args.levels,max_turns=args.max_turns,checkpoint=save_checkpoint)
    report['evaluation'] = evaluate(report)
    report['source_sha256'] = source_hashes()
    (args.output/'report.json').write_text(json.dumps(report,indent=2,allow_nan=False)+'\n')
    (args.output/'report.md').write_text(render_report(report))
    (args.output/'checkpoint.json').unlink(missing_ok=True)
    print(json.dumps(report['evaluation'],indent=2))


if __name__=='__main__':
    main()
