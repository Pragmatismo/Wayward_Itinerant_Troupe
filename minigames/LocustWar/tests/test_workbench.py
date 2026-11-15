"""Studies preserve settings and prove victories with an affordable campaign prefix."""
import copy
import json
from pathlib import Path
import tempfile
import threading
import unittest
from unittest.mock import patch

from minigames.LocustWar.balance import BalanceSettings
from minigames.LocustWar.catalog import UNITS
from minigames.LocustWar.progression import Profile
from minigames.LocustWar.workbench import (
    DEFAULT_FORMATIONS, EconomyState, WorkbenchCancelled, audit_economy,
    build_formation, proposed_campaign_config, propose_candidates, render_markdown,
    run_suite, upgrade_report_proofs, verify_solution, write_reports,
)


class WorkbenchTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.settings = BalanceSettings()
        cls.report = run_suite(cls.settings, levels=(1,2,3), seeds=(3,), heldout_seeds=(),
                               paths=('balanced',), formations=('mixed','chicken'), max_turns=250)

    def test_formations_are_affordable_legal_and_never_substitute_locked_species(self):
        for rows in (3,6,10):
            for budget in (45,100,240,900):
                config = dict(rows=rows, budget=budget)
                self.assertIsNone(build_formation('dragon', config, ['guinea','chicken']))
                for name in DEFAULT_FORMATIONS:
                    formation = build_formation(name, config, list(UNITS))
                    placements = formation['placements']
                    self.assertLessEqual(formation['spent'], budget)
                    self.assertEqual(formation['spent'], sum(UNITS[p['kind']]['cost'] for p in placements))
                    self.assertEqual(len(placements),len({(p['row'],p['lane']) for p in placements}))
                    self.assertTrue(all(p['row'] in (0,1,2) and 0<=p['lane']<rows-1 for p in placements))
                    if name in UNITS:
                        self.assertTrue(all(p['kind']==name for p in placements))

    def test_first_clear_receipts_and_live_prices_fund_the_profile(self):
        solution = self.report['verified_solutions'][-1]
        self.assertEqual(solution['level'],3)
        self.assertTrue(audit_economy(solution['economy_before']))
        self.assertEqual(len(solution['campaign_prefix']),2)
        self.assertTrue(verify_solution(solution,self.settings,self.report))

    def test_shared_economy_matches_real_profile_across_purchase_paths(self):
        for path in ('balanced', 'specialist', 'unlock_rush'):
            with self.subTest(path=path), tempfile.TemporaryDirectory() as directory:
                profile = Profile(Path(directory)/'profile.json')
                economy = EconomyState()
                for level in range(1, 13):
                    economy.spend(path, level)
                    for entry in economy.ledger:
                        if entry.get('before_level') != level:
                            continue
                        if entry['action'] == 'unlock':
                            self.assertTrue(profile.unlock(entry['kind']))
                        else:
                            self.assertTrue(profile.upgrade_unit(entry['kind'],entry['channel']))
                    self.assertEqual(profile.manure, economy.manure)
                    self.assertEqual(profile.training, economy.training)
                    self.assertEqual(profile.effective_upgrades(), economy.upgrades)
                    self.assertEqual(profile.unlocked, economy.unlocked)
                    result = dict(id=f'field-{level}', victory=True, eaten=100+level,
                                  plants_remaining=36, total_plants=36, config=dict(locusts=100+level))
                    self.assertEqual(profile.award(result,'campaign',level,result['id']),
                                     economy.first_clear(level,result))

    def test_verification_rejects_free_upgrades_missing_prefix_and_forged_budget(self):
        original = self.report['verified_solutions'][-1]
        solution = copy.deepcopy(original)
        solution['upgrades']['dragon']['speed'] = 3
        with self.assertRaises(ValueError): verify_solution(solution,self.settings,self.report)
        solution = copy.deepcopy(original)
        solution['campaign_prefix'] = []
        with self.assertRaises(ValueError): verify_solution(solution,self.settings,self.report)
        solution = copy.deepcopy(original)
        solution['budget'] += 500
        with self.assertRaises(ValueError): verify_solution(solution,self.settings,self.report)

    def test_verification_rejects_invented_income_and_duplicate_rewards(self):
        snapshot = copy.deepcopy(self.report['verified_solutions'][-1]['economy_before'])
        reward = next(e for e in snapshot['ledger'] if e['action']=='first_clear_reward')
        reward['earned'] += 1000
        with self.assertRaises(ValueError): audit_economy(snapshot)
        snapshot = copy.deepcopy(self.report['verified_solutions'][-1]['economy_before'])
        reward = next(e for e in snapshot['ledger'] if e['action']=='first_clear_reward')
        snapshot['ledger'].append(copy.deepcopy(reward))
        with self.assertRaises(ValueError): audit_economy(snapshot)

    def test_failed_campaign_stops_without_inventing_future_resources(self):
        report = run_suite(self.settings,levels=(1,4),seeds=(3,),heldout_seeds=(),
                           paths=('balanced',),formations=('chicken',),max_turns=1)
        self.assertEqual({run['level'] for run in report['runs']},{1})
        self.assertEqual(report['campaigns'][0]['blocked_level'],1)
        self.assertEqual(report['campaigns'][0]['passed_levels'],0)
        self.assertEqual(report['verified_solutions'],[])
        self.assertEqual(report['coverage'][-1]['reached'],0)
        self.assertEqual(report['coverage'][-1]['cleared'],0)

    def test_metrics_capture_crop_damage_downtime_and_value_per_point(self):
        run = self.report['runs'][0]
        self.assertIn('leaf_damage',run['metrics'])
        self.assertIn('max_alive',run['metrics'])
        for kind,data in run['species'].items():
            self.assertAlmostEqual(data['kills_per_point'],data['eaten']/(UNITS[kind]['cost']*data['count']))
            self.assertGreaterEqual(data['downtime_percent'],0)
            self.assertLessEqual(data['downtime_percent'],100)
            self.assertIn('fetching_water',data['turns'])
        self.assertAlmostEqual(run['kills_per_point'],run['eaten']/run['spent'])

    def test_batches_are_seeded_reproducible_paired_and_do_not_write_profiles(self):
        before = self.settings.to_dict()
        with patch.object(Profile,'save',side_effect=AssertionError('Study wrote a profile')):
            first = run_suite(self.settings, {'same':self.settings}, levels=(1,),seeds=(3,),heldout_seeds=(71,),
                               paths=('balanced',),formations=('chicken',),max_turns=250)
            second = run_suite(self.settings, {'same':self.settings}, levels=(1,),seeds=(3,),heldout_seeds=(71,),
                                paths=('balanced',),formations=('chicken',),max_turns=250)
        self.assertEqual(first,second)
        self.assertEqual(before,self.settings.to_dict())
        self.assertGreater(first['performance']['cache_hits'],0)
        baseline = [r for r in first['runs'] if r['variant']=='baseline']
        candidate = [r for r in first['runs'] if r['variant']=='same']
        self.assertEqual([r['field_seed'] for r in baseline],[r['field_seed'] for r in candidate])
        self.assertEqual(first['protocol']['placed_apparatus'],[])
        self.assertTrue(all(not s['apparatus'] for s in first['verified_solutions']))

    def test_source_and_existing_reports_are_never_overwritten(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory)/'current.balance.json'
            self.settings.save(source)
            before = source.read_bytes()
            report = copy.deepcopy(self.report)
            paths = write_reports(report,Path(directory)/'study')
            self.assertEqual(source.read_bytes(),before)
            self.assertTrue(Path(paths['csv']).exists())
            loaded = json.loads(Path(paths['report']).read_text())
            self.assertEqual(loaded['schema_version'],3)
            self.assertIn('Initial-cohort',render_markdown(report))
            with self.assertRaises(FileExistsError): write_reports(report,Path(directory)/'study')
            self.assertEqual(source.read_bytes(),before)

    def test_old_running_studies_can_gain_independent_prefix_proofs(self):
        report = copy.deepcopy(self.report)
        for solution in report['verified_solutions']:
            solution.pop('campaign_prefix',None)
            solution.pop('curve',None)
            for entry in solution['economy_before']['ledger']:
                entry.pop('receipt',None)
                entry.pop('locusts',None)
        upgrade_report_proofs(report)
        solution = report['verified_solutions'][-1]
        self.assertTrue(verify_solution(solution,self.settings,report))

    def test_disjoint_seeds_cancellation_and_candidate_isolation(self):
        with self.assertRaises(ValueError): run_suite(self.settings,seeds=(3,),heldout_seeds=(3,))
        event = threading.Event()
        event.set()
        with self.assertRaises(WorkbenchCancelled):
            run_suite(self.settings,levels=(1,),seeds=(3,),heldout_seeds=(),cancel=event)
        before = self.settings.to_dict()
        candidates = propose_candidates(self.settings)
        self.assertEqual(candidates['proposed_curve']['curve'],'proposed')
        self.assertEqual(candidates['proposed_curve']['settings'].to_dict(),before)
        self.assertLess(candidates['smoother_upgrades'].get('upgrade.machine'),self.settings.get('upgrade.machine'))
        self.assertEqual(self.settings.to_dict(),before)
        self.assertGreater(proposed_campaign_config(12)['locusts'],proposed_campaign_config(1)['locusts'])


if __name__ == '__main__':
    unittest.main()
