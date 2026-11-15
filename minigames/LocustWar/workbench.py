"""Apparatus-free, deterministic balance experiments. This module never applies settings.

Run ``python -m minigames.LocustWar.workbench --help``. Campaign traces earn only
actual first-clear rewards and stop when none of the tested formations can pass.
No progression profile is loaded, saved or awarded by this tool.
"""
from __future__ import annotations

import argparse
from collections import Counter, defaultdict
import copy
import csv
from dataclasses import asdict, dataclass, field
import hashlib
import io
import json
from pathlib import Path
import re
from statistics import mean

from .balance import BalanceSettings, PARAMS
from .catalog import UNITS
from .progression import CORE_CHANNELS, Profile, campaign_config
from .simulation import BattleConfig, Simulation

DEFAULT_PATHS = ('balanced', 'specialist', 'unlock_rush')
DEFAULT_FORMATIONS = ('mixed', 'chicken', 'guinea', 'duck', 'starling', 'meerkat', 'dragon', 'staggered')
LIVE_RULESET = 'shared-training-forward-cones-single-target-group-limit-v2'


class WorkbenchCancelled(Exception):
    """Raised cooperatively between trials or during a simulation."""


def _hash(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True, separators=(',', ':'), allow_nan=False).encode()).hexdigest()


def _cancelled(cancel):
    if cancel and (cancel.is_set() if hasattr(cancel, 'is_set') else cancel()):
        raise WorkbenchCancelled('The balance study was cancelled; no gameplay settings were changed.')


def proposed_campaign_config(level):
    """A review-only gentler curve; no runtime campaign function is replaced."""
    stage = max(1, int(level)) - 1
    return {'rows': min(10, 6 + stage // 8), 'cols': min(10, 6 + stage // 8),
            'locusts': min(10000, 100 + 28*stage + 2*stage*stage),
            'spawn_per_turn': min(40, 3 + stage // 3), 'budget': min(1400, 240 + 24*stage)}


def propose_candidates(baseline):
    """Starting hypotheses, not recommendations until the study validates them."""
    smoother = baseline.clone()
    for channel in CORE_CHANNELS:
        for tier, multiplier in enumerate((1.15, 1.32, 1.55), 1):
            smoother.set(f'upgrade.{channel}.{tier}', multiplier)
    smoother.set('upgrade.machine', 1.15)
    roles = smoother.clone()
    changes = {
        'guinea': {'speed': 3.5, 'range': 4, 'consumption': 2, 'capacity': 6, 'attack_area': 1.1},
        'chicken': {'range': 5, 'capacity': 4, 'attack_area': 1},
        'duck': {'range': 5.2, 'consumption': 3, 'capacity': 5.5, 'attack_area': 1.25},
        'starling': {'speed': 8.5, 'range': 3.2, 'consumption': 1, 'vision': 7.5},
        'meerkat': {'range': 4.5, 'consumption': 4, 'capacity': 6.5, 'vision': 6},
        'dragon': {'speed': 2.5, 'range': 4.8, 'consumption': 7, 'capacity': 9, 'attack_area': 1.6},
    }
    for kind, values in changes.items():
        for metric, value in values.items():
            roles.set(f'creature.{kind}.{metric}', value)
    for kind, angle in (('guinea', 75), ('chicken', 60), ('duck', 90), ('starling', 45), ('meerkat', 75), ('dragon', 90)):
        key = f'creature.{kind}.attack_angle'
        if key in PARAMS:
            roles.set(key, angle)
    return {'smoother_upgrades': smoother, 'distinct_roles': roles,
            'proposed_curve': {'settings': baseline.clone(), 'curve': 'proposed'},
            'roles_and_curve': {'settings': roles.clone(), 'curve': 'proposed'}}


def _fresh_upgrades():
    return {kind: {'speed': 0, 'appetite': 0, 'awareness': 0, 'machine': False,
                   'specials': [0]*len(data['specials']), 'poop': 0, 'drink': 0}
            for kind, data in UNITS.items()}


def purchase_queue(path):
    if path not in DEFAULT_PATHS:
        raise ValueError(f'Unknown upgrade path: {path}')
    actions = []
    def grow(kind, channel, target=1): actions.append(('upgrade', kind, channel, target))
    def unlock(kind): actions.append(('unlock', kind, '', 1))
    if path == 'specialist':
        for tier in (1, 2, 3):
            for channel in CORE_CHANNELS: grow('chicken', channel, tier)
        grow('chicken', 'machine')
        for tier in (1, 2, 3):
            for index in range(3): grow('chicken', f'special_{index}', tier)
        for tier in (1, 2):
            grow('chicken', 'poop', tier)
            grow('chicken', 'drink', tier)
        for kind in ('duck', 'starling', 'meerkat', 'dragon'): unlock(kind)
    elif path == 'unlock_rush':
        for kind in ('duck', 'starling', 'meerkat', 'dragon'): unlock(kind)
    else:
        grow('chicken', 'speed')
        grow('guinea', 'appetite')
        grow('chicken', 'awareness')
        unlock('duck')
        for channel in CORE_CHANNELS: grow('duck', channel)
        unlock('starling')
        grow('starling', 'speed')
        grow('starling', 'awareness')
        unlock('meerkat')
        unlock('dragon')
    for tier in (1, 2, 3):
        for kind in UNITS:
            for channel in CORE_CHANNELS: grow(kind, channel, tier)
    for kind in UNITS:
        for index in range(len(UNITS[kind]['specials'])): grow(kind, f'special_{index}')
        grow(kind, 'drink')
        grow(kind, 'poop')
    return actions


@dataclass
class EconomyState:
    """In-memory spending ledger, using the live game's unlock/upgrade prices."""
    manure: int = 100
    unlocked: list = field(default_factory=lambda: ['guinea', 'chicken'])
    upgrades: dict = field(default_factory=_fresh_upgrades)
    training: dict = field(default_factory=lambda: dict(speed=0, appetite=0, awareness=0, machine=False))
    ledger: list = field(default_factory=list)
    purchase_index: int = 0

    def snapshot(self):
        return copy.deepcopy({'manure': self.manure, 'unlocked': self.unlocked,
                              'training': self.training, 'upgrades': self.upgrades, 'ledger': self.ledger})

    def apply_upgrade(self, kind, channel):
        if channel in (*CORE_CHANNELS, 'machine'):
            self.training[channel] = True if channel == 'machine' else self.training[channel]+1
            for upgrades in self.upgrades.values():
                upgrades.update(self.training)
        elif channel.startswith('special_'):
            self.upgrades[kind]['specials'][int(channel[-1])] += 1
        else:
            self.upgrades[kind][channel] += 1

    def spend(self, path, before_level):
        actions = purchase_queue(path)
        while self.purchase_index < len(actions):
            action, kind, channel, target = actions[self.purchase_index]
            if action == 'unlock':
                if kind in self.unlocked:
                    self.purchase_index += 1
                    continue
                cost = Profile.unlock_cost(self, kind)
                previous = 0
            else:
                data = self.upgrades[kind]
                previous = data['specials'][int(channel[-1])] if channel.startswith('special_') else data[channel]
                if previous >= target:
                    self.purchase_index += 1
                    continue
                cost = Profile.upgrade_cost(self, kind, channel)
            if cost is None or cost > self.manure:
                break
            self.manure -= cost
            if action == 'unlock':
                self.unlocked.append(kind)
            else:
                self.apply_upgrade(kind, channel)
            self.ledger.append({'before_level': before_level, 'action': action, 'kind': kind,
                                'channel': channel, 'from': previous, 'to': target,
                                'cost': cost, 'balance_after': self.manure})
            self.purchase_index += 1

    def first_clear(self, level, run):
        if not run['victory']:
            raise ValueError('Only verified first clears may finance later fields.')
        earned = run['eaten'] + 2*run['plants_remaining']
        self.manure += earned
        self.ledger.append({'after_level': level, 'action': 'first_clear_reward', 'run_id': run['id'],
                            'earned': earned, 'balance_after': self.manure,
                            'receipt': {key: run[key] for key in ('victory','eaten','plants_remaining','total_plants')},
                            'locusts': run['config']['locusts']})
        return earned


def build_formation(name, field_config, unlocked):
    """Return a legal, budgeted staging formation, or None for a locked species."""
    if name not in DEFAULT_FORMATIONS:
        raise ValueError(f'Unknown formation: {name}')
    available = [kind for kind in UNITS if kind in unlocked]
    if name in UNITS and name not in available:
        return None
    order = [name] if name in UNITS else available
    lanes, budget = field_config['rows']-1, field_config['budget']
    roster, spent = [], 0
    while len(roster) < lanes*3:
        kind = order[len(roster) % len(order)]
        if spent + UNITS[kind]['cost'] > budget:
            if name in UNITS:
                break
            affordable = [k for k in order if UNITS[k]['cost'] <= budget-spent]
            if not affordable:
                break
            kind = min(affordable, key=lambda k: UNITS[k]['cost'])
        roster.append(kind)
        spent += UNITS[kind]['cost']
    placements = []
    for index, kind in enumerate(roster):
        row, lane = (index % 3, index // 3) if name == 'staggered' else (index // lanes, index % lanes)
        placements.append({'kind': kind, 'row': row, 'lane': lane})
    return {'name': name, 'placements': placements, 'spent': spent,
            'unspent': budget-spent, 'composition': dict(Counter(roster))}


def _curve_config(curve, level):
    if curve == 'current': return campaign_config(level)
    if curve == 'proposed': return proposed_campaign_config(level)
    if isinstance(curve, dict):
        value = curve.get(level, curve.get(str(level)))
        if value is None: raise ValueError(f'Custom curve has no field {level}.')
        result = dict(value)
        required = ('rows', 'cols', 'locusts', 'spawn_per_turn', 'budget')
        if any(key not in result or isinstance(result[key], bool) or not isinstance(result[key], int) for key in required):
            raise ValueError('Every custom field requires integer dimensions, locust count, spawn rate and budget.')
        if result['budget'] < 0: raise ValueError('Deployment budget must be nonnegative.')
        return {key: result[key] for key in required}
    raise ValueError(f'Unknown curve: {curve}')


def _run_metrics(result, formation):
    species = {}
    for animal in result.animal_stats:
        kind = animal['kind']
        current = species.setdefault(kind, {'count': 0, 'eaten': 0, 'deployment_points': 0,
                                            'turns': {}, 'attacks': 0, 'successful_attacks': 0,
                                            'attack_kills': 0, 'distance': 0., 'drinks': 0, 'poops': 0,
                                            'special_uses': 0})
        current['count'] += 1
        current['eaten'] += animal['total']
        current['deployment_points'] += UNITS[kind]['cost']
        metrics = animal.get('metrics', {})
        for status, turns in metrics.get('turns', {}).items():
            current['turns'][status] = current['turns'].get(status, 0) + turns
        for key in ('attacks', 'successful_attacks', 'attack_kills', 'distance', 'drinks', 'poops', 'special_uses'):
            value = metrics.get(key, 0)
            current[key] += sum(value.values()) if isinstance(value, dict) else value
    for data in species.values():
        data['kills_per_point'] = data['eaten']/max(1, data['deployment_points'])
        active_turns = sum(n for status,n in data['turns'].items() if status != 'waiting')
        downtime = sum(n for status,n in data['turns'].items()
                       if status in ('searching', 'fetching_water', 'drinking', 'retreating', 'pooping'))
        data['downtime_percent'] = 100*downtime/max(1, active_turns)
    return {'victory': result.victory, 'turns': result.turns, 'eaten': result.eaten,
            'plants_remaining': result.plants_remaining, 'total_plants': result.total_plants,
            'saved_percent': result.saved_percent, 'medal': result.medal, 'reason': result.reason,
            'kills_per_point': result.eaten/max(1, formation['spent']),
            'metrics': copy.deepcopy(getattr(result, 'metrics', {})), 'species': species}


def _rank(run):
    return (run['victory'], run['saved_percent'], run['metrics'].get('leaf_health_saved_percent', 0),
            run['eaten'], -run['turns'])


def _summarize(report):
    groups = defaultdict(list)
    fields = defaultdict(list)
    for run in report['runs']:
        groups[(run['variant'], run['path'], run['split'], run['level'])].append(run)
        fields[(run['variant'], run['path'], run['split'], run['master_seed'], run['level'])].append(run)
    summaries = []
    for (variant, path, split, level), runs in sorted(groups.items()):
        summaries.append({'variant': variant, 'path': path, 'split': split, 'level': level,
                          'trials': len(runs), 'win_rate': mean(r['victory'] for r in runs),
                          'mean_saved_percent': mean(r['saved_percent'] for r in runs),
                          'mean_turns': mean(r['turns'] for r in runs),
                          'mean_leaf_saved_percent': mean(r['metrics'].get('leaf_health_saved_percent', 0) for r in runs),
                          'mean_kills_per_point': mean(r['kills_per_point'] for r in runs)})
    report['summaries'] = summaries
    coverage = []
    cohorts = defaultdict(list)
    for campaign in report['campaigns']:
        cohorts[(campaign['variant'],campaign['path'],campaign['split'])].append(campaign)
    for (variant,path,split), campaigns in sorted(cohorts.items()):
        for level in report['protocol']['simulated_levels']:
            reached = sum(any(step['level'] == level for step in campaign['steps']) for campaign in campaigns)
            cleared = sum(campaign['passed_levels'] >= level for campaign in campaigns)
            coverage.append({'variant':variant, 'path':path, 'split':split, 'level':level,
                             'initial_campaigns':len(campaigns), 'reached':reached, 'cleared':cleared,
                             'initial_cohort_clear_rate':cleared/len(campaigns)})
    report['coverage'] = coverage
    dominance = defaultdict(lambda: {'credit': Counter(), 'fields': 0})
    best_fields = {}
    for (variant,path,split,seed,level), runs in fields.items():
        best = max(runs, key=_rank)
        best_fields[(variant,path,split,seed,level)] = best
        if best['victory']:
            winners = [run for run in runs if _rank(run) == _rank(best)]
            entry = dominance[(variant, split)]
            entry['fields'] += 1
            for winner in winners:
                entry['credit'][winner['formation']] += 1/len(winners)
    report['dominance'] = []
    for (variant, split), data in sorted(dominance.items()):
        formation, credit = data['credit'].most_common(1)[0]
        share = credit/data['fields']
        report['dominance'].append({'variant': variant, 'split': split, 'formation': formation,
                                    'best_field_share': share, 'fields': data['fields'],
                                    'suspected_dominant': share >= .55 and data['fields'] >= 6,
                                    'note': 'Best-score frequency among the tested affordable formations; ties share credit. Not a proof of global optimality.'})
    spikes = []
    for variant in report['variants']:
        for path in report['protocol']['paths']:
            for split in ('training', 'heldout'):
                for level in report['protocol']['simulated_levels'][1:]:
                    pairs = [(best_fields[(variant,path,split,seed,level-1)], run)
                             for (v,p,s,seed,l), run in best_fields.items()
                             if (v,p,s,l) == (variant,path,split,level) and (variant,path,split,seed,level-1) in best_fields]
                    if not pairs: continue
                    drop = mean(a['saved_percent']-b['saved_percent'] for a,b in pairs)
                    win_drop = mean(a['victory']-b['victory'] for a,b in pairs)
                    if drop >= 15 or win_drop >= .25:
                        spikes.append({'variant': variant, 'path': path, 'split': split, 'level': level,
                                       'paired_fields': len(pairs), 'saved_percentage_point_drop': drop,
                                       'pass_rate_drop': win_drop, 'signal_only': len(pairs) < 5})
    report['difficulty_spikes'] = spikes
    report['recommendations'] = [
        'Review held-out campaign reach, crop damage and formation diversity before choosing a proposal.',
        'No apparatus was placed. The two natural water sources and personal drinking/poop upgrades remain active.',
        'Campaign paths stop at the first unsolved field. Later-level averages therefore describe surviving paths, not every initial player.',
        'Formation-trial win rates are not player win probabilities. Campaign progression uses an oracle that tries every listed formation before selecting a clear.',
        'Levels and upgrade paths sharing a master seed are correlated. Trial counts are not independent statistical sample sizes, and pooled dominance can reflect unlock availability.',
        'Verified solutions prove passability for their recorded seed and affordable profile only. Untested seeds and profiles are not guaranteed.',
        'Candidate stats and progression curves are separate review artifacts. This study never applies them to gameplay.',
    ]


def run_suite(baseline, candidates=None, levels=tuple(range(1, 13)), seeds=(11, 23, 37),
              heldout_seeds=(101, 103, 107), paths=DEFAULT_PATHS, formations=DEFAULT_FORMATIONS,
              curve='current', candidate_curve=None, max_turns=1800, progress=None, cancel=None):
    """Compare paired seeds with sequential first-clear economies and no apparatus.

    ``candidates`` maps a name to settings or ``{'settings': settings, 'curve':
    'current'/'proposed'/custom_level_dict}``. Progress callbacks receive text.
    Cancellation accepts a threading.Event or a no-argument predicate.
    """
    baseline = baseline.clone()
    levels = tuple(levels)
    if any(isinstance(level,bool) or not isinstance(level,int) for level in levels):
        raise ValueError('Campaign levels must be integers.')
    requested = sorted(set(levels))
    if not requested or min(requested) < 1 or max(requested) > 100:
        raise ValueError('Choose campaign levels between 1 and 100.')
    if isinstance(max_turns,bool) or not isinstance(max_turns,int) or max_turns < 1:
        raise ValueError('Maximum turns must be a positive integer.')
    seeds, heldout_seeds, paths, formations = tuple(seeds), tuple(heldout_seeds), tuple(paths), tuple(formations)
    if not seeds: raise ValueError('At least one training seed is required.')
    if any(isinstance(seed,bool) or not isinstance(seed,int) or not 0<=seed<=999999999 for seed in seeds+heldout_seeds):
        raise ValueError('Seeds must be integers from 0 to 999,999,999.')
    if len(set(seeds)) != len(seeds) or len(set(heldout_seeds)) != len(heldout_seeds) or set(seeds) & set(heldout_seeds):
        raise ValueError('Training and held-out seeds must be unique and disjoint.')
    if not paths or any(path not in DEFAULT_PATHS for path in paths): raise ValueError('Unknown or empty upgrade paths.')
    if not formations or any(name not in DEFAULT_FORMATIONS for name in formations): raise ValueError('Unknown or empty formations.')
    if len(set(paths)) != len(paths) or len(set(formations)) != len(formations):
        raise ValueError('Upgrade paths and formations must be unique.')
    variants = {'baseline': {'settings': baseline, 'curve': curve}}
    for name, value in (candidates or {}).items():
        if not name or name == 'baseline': raise ValueError('Candidate names must be nonempty and cannot be baseline.')
        variants[name] = {'settings': value.clone() if isinstance(value, BalanceSettings) else value['settings'].clone(),
                          'curve': candidate_curve if candidate_curve is not None else curve} if isinstance(value, BalanceSettings) else {
                          'settings': value['settings'].clone(), 'curve': value.get('curve', candidate_curve if candidate_curve is not None else curve)}
    simulated_levels = list(range(1, max(requested)+1))
    report = {'schema_version': 1, 'protocol': {'requested_levels': requested, 'simulated_levels': simulated_levels,
              'training_seeds': list(seeds), 'heldout_seeds': list(heldout_seeds), 'paths': list(paths),
              'formations': list(formations), 'max_turns': max_turns, 'placed_apparatus': [], 'natural_water': True,
              'income_policy': 'Initial 100 manure plus one actual first-clear reward per passed level; no retries, farming or sandbox income.',
              'selection_policy': 'Try the listed legal formations; advance with best victory/crop/leaf-health/clear-time rank.',
              'heldout_policy': 'Settings are frozen before held-out seeds, but formations are searched on each held-out field. This is held-out field discovery, not frozen-policy generalization.'},
              'variants': {}, 'runs': [], 'campaigns': [], 'verified_solutions': [], 'performance': {'simulations': 0, 'cache_hits': 0}}
    for name, variant in variants.items():
        fields = {level: _curve_config(variant['curve'], level) for level in simulated_levels}
        report['variants'][name] = {'settings': variant['settings'].to_dict(), 'settings_hash': _hash(variant['settings'].to_dict()),
                                    'curve': variant['curve'], 'fields': fields}
    cache = {}
    for name, variant in variants.items():
        for split, split_seeds in (('training', seeds), ('heldout', heldout_seeds)):
            for path in paths:
                for master_seed in split_seeds:
                    _cancelled(cancel)
                    economy = EconomyState()
                    campaign = {'variant': name, 'path': path, 'split': split, 'master_seed': master_seed,
                                'passed_levels': 0, 'blocked_level': None, 'steps': []}
                    report['campaigns'].append(campaign)
                    for level in simulated_levels:
                        _cancelled(cancel)
                        economy.spend(path, level)
                        profile = economy.snapshot()
                        field_config = report['variants'][name]['fields'][level]
                        field_seed = (int(master_seed)*1009 + level*9176) % 1000000000
                        config = BattleConfig(**{key: field_config[key] for key in ('rows','cols','locusts','spawn_per_turn')},
                                              seed=field_seed, max_turns=max_turns)
                        trials = []
                        for formation_name in formations:
                            _cancelled(cancel)
                            formation = build_formation(formation_name, field_config, economy.unlocked)
                            if formation is None or not formation['placements']: continue
                            signature = _hash([report['variants'][name]['settings_hash'], asdict(config),
                                               formation['placements'], economy.upgrades])
                            if signature in cache:
                                result = copy.deepcopy(cache[signature])
                                report['performance']['cache_hits'] += 1
                            else:
                                if progress:
                                    progress(f"{name} · {split} seed {master_seed} · {path} · field {level} · {formation_name}")
                                def tick(turn, spawned, alive):
                                    _cancelled(cancel)
                                    if progress and turn % 100 == 0:
                                        progress(f"{name} · field {level} · {formation_name} · turn {turn}, {alive} locusts alive")
                                battle = Simulation(config, formation['placements'], [], economy.upgrades,
                                                    balance=variant['settings'], record_replay=False)
                                outcome = battle.run(tick)
                                result = _run_metrics(outcome, formation)
                                cache[signature] = copy.deepcopy(result)
                                report['performance']['simulations'] += 1
                            run = dict(result, id=f"run-{len(report['runs'])+1}", variant=name, path=path, split=split,
                                       master_seed=master_seed, field_seed=field_seed, level=level,
                                       config=asdict(config), budget=field_config['budget'], formation=formation_name,
                                       spent=formation['spent'], unspent=formation['unspent'], composition=formation['composition'])
                            report['runs'].append(run)
                            trials.append((run, formation))
                        if progress:
                            progress(f"{name} · {split} seed {master_seed} · {path} · field {level}/{max(requested)} · {len(report['runs'])} trials")
                        if not trials:
                            campaign['blocked_level'] = level
                            campaign['steps'].append({'level': level, 'profile_before': profile, 'passed': False,
                                                      'reason': 'No affordable tested formation.'})
                            break
                        trials.sort(key=lambda item: _rank(item[0]), reverse=True)
                        best, best_formation = trials[0]
                        step = {'level': level, 'profile_before': profile, 'best_run_id': best['id'],
                                'passed': best['victory'], 'saved_percent': best['saved_percent'], 'reward': 0}
                        campaign['steps'].append(step)
                        if not best['victory']:
                            campaign['blocked_level'] = level
                            break
                        seen = set()
                        for run, formation in trials:
                            if not run['victory']: continue
                            identity = _hash(formation['placements'])
                            if identity in seen: continue
                            seen.add(identity)
                            report['verified_solutions'].append({'run_id': run['id'], 'variant': name, 'path': path,
                                'split': split, 'master_seed': master_seed, 'level': level,
                                'config': asdict(config), 'budget': field_config['budget'], 'spent': formation['spent'],
                                'formation': formation['name'], 'placements': formation['placements'], 'apparatus': [],
                                'upgrades': copy.deepcopy(economy.upgrades), 'unlocked': economy.unlocked[:],
                                'economy_before': copy.deepcopy(profile), 'settings_hash': report['variants'][name]['settings_hash'],
                                'expected': {k: run[k] for k in ('victory','turns','eaten','plants_remaining','saved_percent')}})
                            if len(seen) >= 2: break
                        step['reward'] = economy.first_clear(level, best)
                        step['profile_after'] = economy.snapshot()
                        campaign['passed_levels'] = level
    upgrade_report_proofs(report)
    _summarize(report)
    return report


def upgrade_report_proofs(report):
    """Enrich an earlier in-memory study without re-running its numerical work.

    Old reports already retain best-run IDs, configurations and exact witnesses;
    those facts reconstruct flat prefixes and reward receipts unambiguously.
    The function updates and returns its report argument for final serialization.
    """
    runs = {run['id']:run for run in report['runs']}
    witnesses = {solution['run_id']:solution for solution in report['verified_solutions']}
    by_context = defaultdict(list)
    for solution in report['verified_solutions']:
        by_context[(solution['variant'],solution['path'],solution['split'],solution['master_seed'],solution['level'])].append(solution)
    def receipts(snapshot):
        if snapshot is None: return
        for entry in snapshot['ledger']:
            if entry['action'] == 'first_clear_reward':
                run = runs[entry['run_id']]
                entry['receipt'] = {key:run[key] for key in ('victory','eaten','plants_remaining','total_plants')}
                entry['locusts'] = run['config']['locusts']
    for campaign in report['campaigns']:
        prefix = []
        context = (campaign['variant'],campaign['path'],campaign['split'],campaign['master_seed'])
        for step in campaign['steps']:
            receipts(step.get('profile_before'))
            receipts(step.get('profile_after'))
            for solution in by_context[context+(step['level'],)]:
                receipts(solution['economy_before'])
                solution['campaign_prefix'] = copy.deepcopy(prefix)
                solution['curve'] = copy.deepcopy(report['variants'][campaign['variant']]['curve'])
            if step['passed']:
                witness = witnesses[step['best_run_id']]
                prefix.append(copy.deepcopy({key:witness[key] for key in
                    ('run_id','level','config','budget','spent','placements','apparatus','upgrades','unlocked','settings_hash','expected')}))
    shared = all('training' in s['economy_before'] for s in report['verified_solutions'])
    # Adding receipts to an archived study must not relabel its old economy.
    shared = shared and all('training' in step['profile_before'] for c in report['campaigns'] for step in c['steps'])
    report['schema_version'] = 3 if shared else 2
    if shared:
        report['protocol']['ruleset'] = LIVE_RULESET
    report['protocol']['heldout_policy'] = ('Settings are frozen before held-out seeds, but formations are searched on each held-out field. '
                                           'This is held-out field discovery, not frozen-policy generalization.')
    return report


def audit_economy(snapshot, runs_by_id=None):
    """Recompute unlock and upgrade affordability using the recorded receipts."""
    if 'training' not in snapshot:
        raise ValueError('This report predates shared flock training. Verify it at its archived source revision.')
    state = EconomyState()
    rewards = set()
    for entry in snapshot['ledger']:
        action = entry['action']
        if action == 'first_clear_reward':
            level, receipt = entry['after_level'], entry['receipt']
            if level in rewards or level != len(rewards)+1:
                raise ValueError('First-clear receipts must be unique consecutive levels.')
            rewards.add(level)
            if (not receipt['victory'] or receipt['eaten'] != entry['locusts'] or
                    receipt['plants_remaining']*100 < receipt['total_plants']*40):
                raise ValueError('A progression receipt must describe a cleared, passing field.')
            if runs_by_id is not None:
                run = runs_by_id.get(entry['run_id'])
                if run is None or run['level'] != level or any(run[key] != value for key,value in receipt.items()):
                    raise ValueError('A first-clear receipt does not match its recorded battle.')
            earned = receipt['eaten']+receipt['plants_remaining']*2
            if entry['earned'] != earned:
                raise ValueError('Progression income does not match the reward formula.')
            state.manure += earned
        else:
            if entry['before_level'] != len(rewards)+1:
                raise ValueError('A purchase has no preceding campaign funding path.')
            kind, channel = entry['kind'], entry['channel']
            if action == 'unlock':
                cost = Profile.unlock_cost(state,kind)
                previous = 0
            elif action == 'upgrade':
                cost = Profile.upgrade_cost(state,kind,channel)
                data = state.upgrades[kind]
                previous = data['specials'][int(channel[-1])] if channel.startswith('special_') else data[channel]
            else:
                raise ValueError('Unknown progression ledger action.')
            if cost is None or entry['cost'] != cost or state.manure < cost or entry['from'] != previous or entry['to'] != previous+1:
                raise ValueError('A purchase is unaffordable or does not match live upgrade prices.')
            state.manure -= cost
            if action == 'unlock': state.unlocked.append(kind)
            else: state.apply_upgrade(kind, channel)
        if entry['balance_after'] != state.manure:
            raise ValueError('A ledger balance is inconsistent.')
    if (state.manure != snapshot['manure'] or state.unlocked != snapshot['unlocked'] or
            state.training != snapshot['training'] or state.upgrades != snapshot['upgrades']):
        raise ValueError('The final profile is not funded by its purchase and reward ledger.')
    return True


def verify_solution(solution, settings, report=None, cache=None):
    """Re-run an exact retained witness and check both legality and outcome."""
    if report and report['protocol'].get('ruleset') != LIVE_RULESET:
        raise ValueError('The report uses earlier combat/economy rules. Verify it at its archived source revision.')
    if solution.get('apparatus'):
        raise ValueError('This study excludes placed apparatus.')
    if _hash(settings.to_dict()) != solution['settings_hash']:
        raise ValueError('The solution requires its recorded balance snapshot.')
    audit_economy(solution['economy_before'], {run['id']: run for run in report['runs']} if report else None)
    if solution['upgrades'] != solution['economy_before']['upgrades'] or solution['unlocked'] != solution['economy_before']['unlocked']:
        raise ValueError('The solution uses upgrades absent from its affordable profile.')
    cache = {} if cache is None else cache
    economy = EconomyState()
    prefix = solution.get('campaign_prefix', [])
    if [field['level'] for field in prefix] != list(range(1,solution['level'])):
        raise ValueError('The solution is missing its preceding first-clear witnesses.')
    for witness in prefix+[solution]:
        level = witness['level']
        expected_field = _curve_config(solution['curve'],level)
        if witness['budget'] != expected_field['budget'] or any(witness['config'][key] != expected_field[key] for key in ('rows','cols','locusts','spawn_per_turn')):
            raise ValueError('A witness does not match the recorded campaign curve.')
        expected_seed = (int(solution['master_seed'])*1009+level*9176)%1000000000
        if witness['config']['seed'] != expected_seed:
            raise ValueError('A witness has the wrong paired field seed.')
        economy.spend(solution['path'], level)
        if economy.upgrades != witness['upgrades'] or economy.unlocked != witness['unlocked']:
            raise ValueError('A witness has upgrades not financed by the preceding first clears.')
        placements = witness['placements']
        slots = [(p['row'],p['lane']) for p in placements]
        if len(slots) != len(set(slots)): raise ValueError('Deployment slots overlap.')
        config = BattleConfig(**witness['config'])
        if witness.get('apparatus') or witness['settings_hash'] != solution['settings_hash']:
            raise ValueError('A witness requires different settings or placed apparatus.')
        if any(p['kind'] not in witness['unlocked'] or p['row'] not in (0,1,2) or not 0 <= p['lane'] < config.rows-1 for p in placements):
            raise ValueError('The formation uses unavailable units or slots.')
        spent = sum(UNITS[p['kind']]['cost'] for p in placements)
        if spent > witness['budget'] or spent != witness['spent']: raise ValueError('Formation exceeds its deployment budget.')
        if witness is solution and economy.snapshot() != solution['economy_before']:
            raise ValueError('The recorded economy is not the result of this verified campaign path.')
        signature = _hash([solution['settings_hash'], witness['config'], placements, witness['upgrades']])
        if signature not in cache:
            result = Simulation(config, placements, [], witness['upgrades'], balance=settings, record_replay=False).run()
            cache[signature] = {key:getattr(result,key) for key in ('victory','turns','eaten','plants_remaining','saved_percent','total_plants')}
        outcome = cache[signature]
        actual = {key:outcome[key] for key in witness['expected']}
        if actual != witness['expected'] or not outcome['victory']:
            return False
        economy.first_clear(level, dict(outcome, id=witness['run_id'], config=witness['config']))
    return True


def render_markdown(report):
    lines = ['# Locust War balance study', '',
             'Review only: no settings or campaign progression were applied. Placed apparatus is excluded; natural water remains.', '',
             f"Trials: {len(report['runs'])}; actual fast simulations: {report['performance']['simulations']}; cache hits: {report['performance']['cache_hits']}.",
             f"Turn cap: {report['protocol']['max_turns']}. A timeout is an uncleared swarm, not a proof that the field is impossible.", '',
             '## Sequential campaign reach', '', '| Variant | Split | Upgrade path | Campaigns | Mean fields passed | Blocked campaigns |',
             '| --- | --- | --- | ---: | ---: | ---: |']
    groups = defaultdict(list)
    for campaign in report['campaigns']:
        groups[(campaign['variant'],campaign['split'],campaign['path'])].append(campaign)
    for (variant,split,path), campaigns in sorted(groups.items()):
        lines.append(f"| {variant} | {split} | {path} | {len(campaigns)} | {mean(c['passed_levels'] for c in campaigns):.2f} | {sum(c['blocked_level'] is not None for c in campaigns)} |")
    lines += ['', '## Suspected dominant formations', '']
    for item in report['dominance']:
        signal = 'suspected dominance' if item['suspected_dominant'] else 'no dominance flag'
        lines.append(f"- {item['variant']} / {item['split']}: {item['formation']} led {100*item['best_field_share']:.1f}% of {item['fields']} solved fields ({signal}).")
    if not report['dominance']: lines.append('No fields were solved by the tested formations.')
    lines += ['', 'Ties split credit. These are tested-strategy results, not proof of global optimality. Shared master seeds make levels and upgrade paths correlated.', '',
              'Formation-trial win rates are the fraction of tested deployments that pass, not player win probabilities. The campaign policy tries every listed formation before choosing a winner.', '',
              '## Initial-cohort field coverage', '', '| Variant | Split | Path | Field | Reached / initial | Cleared / initial |',
              '| --- | --- | --- | ---: | ---: | ---: |']
    for item in report.get('coverage', []):
        lines.append(f"| {item['variant']} | {item['split']} | {item['path']} | {item['level']} | {item['reached']} / {item['initial_campaigns']} | {item['cleared']} / {item['initial_campaigns']} |")
    lines += ['', '## Difficulty spike signals', '']
    for item in report['difficulty_spikes']:
        lines.append(f"- {item['variant']} / {item['path']} / {item['split']}, field {item['level']}: crop saved fell {item['saved_percentage_point_drop']:.1f} percentage points; pass rate fell {100*item['pass_rate_drop']:.1f} points ({item['paired_fields']} paired seeds).")
    if not report['difficulty_spikes']: lines.append('No spikes met the configured 15-point crop or 25-point pass-rate drop thresholds.')
    lines += ['', '## Predator effectiveness', '', '| Variant | Species | Eaten | Deployment points | Kills / point | Downtime |',
              '| --- | --- | ---: | ---: | ---: | ---: |']
    species = defaultdict(lambda: {'eaten':0, 'points':0, 'downtime':[]})
    for run in report['runs']:
        for kind,data in run['species'].items():
            entry = species[(run['variant'],kind)]
            entry['eaten'] += data['eaten']
            entry['points'] += data['deployment_points']
            entry['downtime'].append(data['downtime_percent'])
    for (variant,kind), data in sorted(species.items()):
        lines.append(f"| {variant} | {UNITS[kind]['name']} | {data['eaten']} | {data['points']} | {data['eaten']/max(1,data['points']):.3f} | {mean(data['downtime']):.1f}% |")
    lines += ['', 'Downtime includes searching, fetching water, drinking, retreating and pooping. Per-battle status counts, attacks, crop damage and pressure samples are in report.json; pooled kills/point is descriptive, not a causal species ranking.', '',
              '## Verified solutions', '', f"Retained {len(report['verified_solutions'])} exact affordable witnesses. Each contains configuration, seed, deployment, upgrades, unlocks, prior spending/reward ledger and its expected result. At most two distinct formations are retained per solved field/profile.", '',
              'Held-out numerical settings stay fixed, but formations are searched on held-out fields too. This tests discovery on new fields, not a frozen player policy.', '',
              '## Limits and next decisions', '']
    lines.extend(f'- {text}' for text in report['recommendations'])
    return '\n'.join(lines)+'\n'


def write_reports(report, outputdir):
    """Write new artifacts only; never replace a preset, profile or prior report."""
    upgrade_report_proofs(report)
    _summarize(report)
    output = Path(outputdir)
    paths = {'report': output/'report.json', 'markdown': output/'report.md',
             'csv': output/'runs.csv', 'solutions': output/'verified_solutions.json'}
    for index, name in enumerate(report['variants']):
        slug = re.sub(r'[^A-Za-z0-9_-]+', '_', name).strip('_') or 'variant'
        paths[f'snapshot:{name}'] = output/f'{index:02d}_{slug}.snapshot.json'
    if any(path.exists() for path in paths.values()):
        raise FileExistsError('Choose a new output directory; existing reports and snapshots are never overwritten.')
    output.mkdir(parents=True, exist_ok=True)
    payloads = {'report': json.dumps(report, indent=2, sort_keys=True, allow_nan=False)+'\n',
                'markdown': render_markdown(report),
                'solutions': json.dumps(report['verified_solutions'], indent=2, sort_keys=True, allow_nan=False)+'\n'}
    stream = io.StringIO()
    columns = ('id','variant','path','split','master_seed','field_seed','level','formation','budget','spent','victory','turns','eaten','saved_percent','kills_per_point','leaf_health_saved_percent','max_alive','reason')
    writer = csv.DictWriter(stream, fieldnames=columns)
    writer.writeheader()
    for run in report['runs']:
        writer.writerow({key: run.get(key,run['metrics'].get(key,'')) for key in columns})
    payloads['csv'] = stream.getvalue()
    for name, data in report['variants'].items():
        payloads[f'snapshot:{name}'] = json.dumps(data['settings'], indent=2, sort_keys=True, allow_nan=False)+'\n'
    for key, path in paths.items():
        with path.open('x', encoding='utf-8', newline='') as destination:
            destination.write(payloads[key])
    return {key: str(path) for key,path in paths.items()}


def _numbers(text):
    result = []
    for part in text.split(','):
        if '-' in part:
            low,high = map(int,part.split('-',1))
            result.extend(range(low,high+1))
        else: result.append(int(part))
    return tuple(result)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--balance', type=Path, help='explicit baseline preset; omitted uses shipped defaults')
    parser.add_argument('--candidate', action='append', default=[], metavar='NAME=PATH')
    parser.add_argument('--propose', action='store_true', help='include two numerical starting hypotheses')
    parser.add_argument('--candidate-curve', choices=('current','proposed'))
    parser.add_argument('--levels', default='1-8')
    parser.add_argument('--seeds', default='11,23,37')
    parser.add_argument('--heldout-seeds', default='101,103,107')
    parser.add_argument('--paths', default=','.join(DEFAULT_PATHS))
    parser.add_argument('--formations', default=','.join(DEFAULT_FORMATIONS))
    parser.add_argument('--max-turns', type=int, default=1800)
    parser.add_argument('--output', type=Path, help='new artifact directory; existing files are never overwritten')
    parser.add_argument('--verify-report', type=Path, help='re-run every retained solution from an existing report without changing any files')
    args = parser.parse_args(argv)
    if args.verify_report:
        report = json.loads(args.verify_report.read_text(encoding='utf-8'))
        failed, cache = [], {}
        try:
            for solution in report['verified_solutions']:
                settings = BalanceSettings(report['variants'][solution['variant']]['settings'])
                if not verify_solution(solution, settings, report, cache): failed.append(solution['run_id'])
        except (ValueError, KeyError) as exc:
            parser.error(f'Invalid solution proof: {exc}')
        result = {'verified': len(report['verified_solutions'])-len(failed), 'failed': failed}
        print(json.dumps(result, indent=2))
        if failed:
            parser.exit(1, 'One or more retained solutions did not reproduce.\n')
        return result
    if not args.output:
        parser.error('--output is required when running a new study.')
    source = args.balance.read_bytes() if args.balance else None
    baseline = BalanceSettings.load(args.balance) if args.balance else BalanceSettings()
    candidates = propose_candidates(baseline) if args.propose else {}
    try:
        for definition in args.candidate:
            name, path = definition.split('=',1)
            candidates[name] = BalanceSettings.load(path)
        report = run_suite(baseline, candidates, levels=_numbers(args.levels), seeds=_numbers(args.seeds),
                           heldout_seeds=_numbers(args.heldout_seeds) if args.heldout_seeds else (),
                           paths=args.paths.split(','), formations=args.formations.split(','),
                           candidate_curve=args.candidate_curve, max_turns=args.max_turns, progress=print)
        report['baseline_source'] = {'kind': 'preset' if args.balance else 'shipped_defaults',
                                      'sha256': hashlib.sha256(source).hexdigest() if source is not None else _hash(baseline.to_dict())}
        if args.balance and args.balance.read_bytes() != source:
            raise RuntimeError('The source preset changed during the study; results were not written.')
        paths = write_reports(report, args.output)
        if args.balance and args.balance.read_bytes() != source:
            raise RuntimeError('The source preset changed during report writing.')
    except (ValueError, OSError, RuntimeError) as exc:
        parser.error(str(exc))
    print(json.dumps(paths, indent=2))
    return report


if __name__ == '__main__':
    main()
