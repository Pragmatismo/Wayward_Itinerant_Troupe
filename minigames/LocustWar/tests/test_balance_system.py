"""Historical controls remain reproducible after promoting the live role rules."""
import copy
import json
from pathlib import Path
import unittest

from minigames.LocustWar.balance import BalanceSettings
from minigames.LocustWar.balance_system import ResearchSimulation, RoleSimulation, TrainingState, evaluate, formation, run_campaigns, verify_campaign
from minigames.LocustWar.catalog import UNITS
from minigames.LocustWar.simulation import BattleConfig, Locust, Simulation


class BalanceSystemTests(unittest.TestCase):
    def attack(self, engine, explicit=False):
        settings = BalanceSettings()
        sim = engine(BattleConfig(rows=3,cols=3,locusts=6),[dict(kind='chicken',row=0,lane=0)],[],
                     {'chicken':dict(speed=3,appetite=3,awareness=3,machine=True)},
                     balance=settings,record_replay=False)
        unit = sim.units[0]
        unit.x, unit.y, unit.facing = 1,1,(1,0)
        sim.locusts = {i:Locust(i,1.05+i*.01,1) for i in range(6)}
        return sim._attack(unit,radius=1,quantity=4) if explicit else sim._attack(unit)

    def test_single_target_basic_role_survives_maximum_upgrades_but_specials_remain(self):
        self.assertGreater(self.attack(ResearchSimulation),1)
        self.assertEqual(self.attack(RoleSimulation),1)
        self.assertEqual(self.attack(RoleSimulation,explicit=True),4)
        self.assertEqual(self.attack(Simulation),1)
        self.assertEqual(self.attack(Simulation,explicit=True),4)

    def test_research_failure_stop_preserves_winning_results(self):
        config=BattleConfig(rows=3,cols=3,locusts=12,seed=31,max_turns=300)
        placements=[dict(kind='chicken',row=0,lane=i%2) for i in range(2)]
        first=Simulation(config,placements,[],record_replay=False).run()
        second=ResearchSimulation(config,placements,[],record_replay=False).run()
        self.assertTrue(first.victory)
        self.assertEqual((first.turns,first.eaten,first.plants_remaining,first.animal_stats),
                         (second.turns,second.eaten,second.plants_remaining,second.animal_stats))
        failed=ResearchSimulation(config,placements,[],record_replay=False)
        for plant in failed.plants[:6]:plant.stalk=False
        result=failed.run()
        self.assertFalse(result.victory)
        self.assertEqual(result.turns,1)
        self.assertTrue(result.metrics['truncated_at_crop_loss'])

    def test_shared_training_includes_later_unlocks_without_free_unlocks(self):
        shared, species = TrainingState(True), TrainingState(False)
        for state in (shared,species): state.spend('training_first',1)
        self.assertEqual(shared.money,30)
        self.assertEqual(shared.unlocked,['guinea','chicken'])
        self.assertEqual(shared.upgrades()['duck']['speed'],1)
        self.assertEqual(species.upgrades()['duck']['speed'],0)
        self.assertEqual(shared.upgrades()['chicken'],species.upgrades()['chicken'])
        self.assertEqual(sum(e['cost'] for e in shared.ledger),70)
        self.assertEqual(shared.money+sum(e['cost'] for e in shared.ledger),100)

    def test_mixed_formations_are_legal_and_cannot_deploy_locked_animals(self):
        cfg=dict(rows=6,budget=300)
        for name in ('frontline','interceptors','heavy'):
            f=formation(name,cfg,list(UNITS))
            self.assertLessEqual(f['spent'],300)
            self.assertEqual(len(f['placements']),len({(p['row'],p['lane']) for p in f['placements']}))
        self.assertIsNone(formation('interceptors',cfg,['guinea','chicken']))

    def test_replacing_chicken_with_another_dominant_monoculture_fails_the_gates(self):
        campaign=dict(variant='shared_training',split='heldout',seed=701,path='training_first',passed=4,
                      steps=[dict(level=4,unlocked=['chicken','guinea','starling'],saved_percent=90,passed=True)])
        rows=[]
        for name, composition, saved in [('starling',{'starling':4},90),('chicken',{'chicken':5},70),
                                         ('interceptors',{'duck':2,'starling':2},85)]:
            rows.append(dict(variant='shared_training',split='heldout',seed=701,path='training_first',level=4,
                             formation=name,composition=composition,victory=True,saved_percent=saved,leaf_saved_percent=70,turns=100))
        report=dict(protocol=dict(levels=4,heldout_seeds=[701]),campaigns=[campaign],runs=rows)
        result=evaluate(report)['shared_training']
        self.assertEqual(result['chicken_best_share'],0)
        self.assertFalse(result['gates']['no_other_monoculture_above_40pct'])
        self.assertFalse(result['gates']['all_tested_paths_complete'])

    def test_failed_paths_stop_and_trace_verification_rejects_invented_budget_or_training(self):
        curve={'1':dict(rows=3,cols=3,locusts=10,spawn_per_turn=1,budget=100),
               '2':dict(rows=3,cols=3,locusts=20,spawn_per_turn=2,budget=100)}
        settings=BalanceSettings()
        before=settings.to_dict()
        report=run_campaigns(settings,curve,seeds=(1,),heldout=(2,),levels=2,max_turns=1,progress=None)
        self.assertEqual(settings.to_dict(),before)
        for campaign in report['campaigns']:
            self.assertEqual(len(campaign['steps']),1)
            self.assertTrue(verify_campaign(campaign,settings,curve))
        changed=copy.deepcopy(report['campaigns'][0])
        changed['steps'][0]['upgrades']['chicken']['appetite']=3
        self.assertFalse(verify_campaign(changed,settings,curve))
        changed=copy.deepcopy(report['campaigns'][0])
        changed['steps'][0]['budget']=1000
        self.assertFalse(verify_campaign(changed,settings,curve))
        changed=copy.deepcopy(report['campaigns'][0])
        changed['passed']=2
        self.assertFalse(verify_campaign(changed,settings,curve))
        with self.assertRaises(ValueError):run_campaigns(settings,curve,seeds=(1,),heldout=(1,),progress=None)


if __name__=='__main__':unittest.main()
