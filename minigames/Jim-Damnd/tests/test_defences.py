"""Exercise damage sources, keep-local rewards and the six regional field kits."""
import unittest
from ramraid.arcade import Arcade, FITTINGS, NOTICE_TIME, ORDERS, WEAPONS, make_zone
from ramraid.arcade_map import Token, plan
from ramraid.common import ASSETS, ROOT, read_json
from ramraid.defence import CHARGES, MISSILES, release
from ramraid.defence_sets import SETS
from ramraid.equipment import Loadout, ITEMS
from ramraid.game import Race, Controls
from ramraid.riders import DEFENDERS, FIELD_WEAPONS
from ramraid.terrain import curve, segment_distance


class DefenceTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalog = read_json(ASSETS/"catalog.json")
        cls.kits = read_json(ASSETS/"prefabs.json")
        cls.atlas = read_json(ASSETS/"sprites/index.json")
        cls.course = read_json(ROOT/"maps/crown.json")

    def scene(self, *items, campaign=True, loadout=None):
        data = dict(self.course, spawn=(50,20), placements=[
            dict(piece=key,x=x,y=y) for key,x,y in items])
        if not campaign:
            data.pop("campaign")
        return Race(data,self.catalog,self.kits,self.atlas,loadout=loadout)

    def arcade(self, seed=23, mode="destruction"):
        a=Arcade(mode,seed,self.catalog,self.kits)
        self.addCleanup(a.world.close)
        return Race(a.data,self.catalog,self.kits,self.atlas,arcade=a)

    def fort(self,r):
        for f in tuple(r.world.pending.values()):
            f.result(timeout=5)
        r.world.poll(0)
        z=r.world.zones[3]
        return z,next(p for p in z.pieces if p.key.endswith("_throne"))

    @staticmethod
    def impact(r,p,speed):
        r.ram.x,r.ram.y=p.x,p.y-3.33
        r.ram.vx,r.ram.vy,r.ram.angle=0,speed,0
        r.collisions()

    def test_only_armed_hazards_hurt_on_contact_and_remote_destruction_is_safe(self):
        for campaign in (True,False):
            for key in ("barn_wall","stone","tithe_curtain","tithe_throne","boiler_mantlet","hayloft_rostrum","fence"):
                r=self.scene((key,50,25),campaign=campaign)
                p=r.world.pieces[0]
                self.impact(r,p,13)
                self.assertEqual(r.health,r.rig.hull,key)
                self.assertFalse(p.alive,key)
                self.assertLess(r.ram.speed,13,key)
        for key in ("harrow_spikes","iron_saw_carousel"):
            r=self.scene((key,50,25))
            p=r.world.pieces[0]
            self.impact(r,p,14)
            self.assertLess(r.health,100,key)
            self.assertFalse(p.alive)
            saved=r.health
            self.impact(r,p,14)
            self.assertEqual(r.health,saved)
            r=self.scene((key,50,25))
            r.demolish(r.world.pieces[0],source=(50,23))
            r.step(Controls())
            self.assertEqual(r.health,100)
        r=self.arcade()
        for p in r.world.zones[0].boundary:
            if p.key=="gate":
                self.impact(r,p,16)
                self.assertFalse(p.alive)
                self.assertEqual(r.health,100)
                break

    def test_charge_telegraphs_locks_aim_can_miss_and_respects_a_fence(self):
        for key,kind in (("sheaf_swordsman","sword"),("ford_spearman","spear"),("antler_pikeman","pike")):
            for dodge in (False,True):
                r=self.scene((key,50,26))
                actor=r.world.pieces[0]
                actor.cooldown=0
                r.move_actors(.066)
                self.assertEqual(actor.attack_phase,"windup")
                self.assertEqual(r.health,100)
                if dodge:
                    r.ram.x+=11
                for _ in range(22):
                    r.move_actors(.066)
                    r.effects(.066)
                self.assertEqual(r.health,100 if dodge else 100-CHARGES[kind].damage)
                self.assertFalse(actor.attack_phase)
            r=self.scene((key,50,26),("fence",50,23.5))
            r.world.pieces[0].cooldown=0
            for _ in range(23):
                r.move_actors(.066)
            self.assertEqual(r.health,100)
            # A passive body collision during the warning simply throws the guard aside.
            r=self.scene((key,50,25))
            r.world.pieces[0].cooldown=0
            r.move_actors(.066)
            self.impact(r,r.world.pieces[0],13)
            self.assertEqual(r.health,100)
            self.assertTrue(r.airborne)

    def test_projectile_types_cover_armour_and_platform_support(self):
        for key,kind in (("archer","arrow"),("tithe_arbalist","bolt"),("cinder_firearcher","fire")):
            for fit in (Loadout(),Loadout(bearers="guard")):
                r=self.scene((key,50,33),loadout=fit)
                release(r,r.world.pieces[0],13)
                a=r.arrows[0]
                self.assertEqual(a.kind,kind)
                r.effects(a.duration+.01)
                self.assertAlmostEqual(r.health,r.rig.hull-MISSILES[kind][3]*(1-r.rig.armour/100))
            r=self.scene((key,50,33),("tithe_curtain",50,22))
            release(r,r.world.pieces[0],13)
            self.assertTrue(r.arrows[0].cover)
            r.effects(2)
            self.assertEqual(r.health,100)
        r=self.scene(("ember_sentry_gallery",50,34))
        base,gunner=r.world.pieces[:2]
        self.assertIn(gunner,base.dependants)
        gunner.cooldown=0
        r.move_actors(.066)
        self.assertEqual(r.arrows[0].kind,"fire")
        r.arrows.clear()
        r.demolish(base)
        self.assertFalse(gunner.alive)
        r.move_actors(.066)
        self.assertFalse(r.arrows)
        self.assertEqual(r.health,100)
        r=self.arcade()
        p=next(p for p in r.world.zones[0].pieces if p.spec.get("hazard"))
        r.boosts["ward"]=3
        self.impact(r,p,18)
        self.assertEqual(r.health,100)

    def test_all_fitting_steps_only_improve_and_every_success_announces_the_actual_part(self):
        r=self.arcade()
        a=r.arcade
        r.ram.vx,r.ram.vy,r.ram.yaw,r.ram.stamina=-2,11,.9,47
        for _ in range(8):
            for kind in FITTINGS:
                old=r.rig
                prev=r.loadout
                a.collect(r,Token(kind,0,0))
                for stat in ("road_speed","acceleration","hull","armour","impact","mass","cadence_limit"):
                    self.assertGreaterEqual(getattr(r.rig,stat)+1e-8,getattr(old,stat),stat)
                for slot in ORDERS:
                    self.assertGreaterEqual(ORDERS[slot].index(getattr(r.loadout,slot)),ORDERS[slot].index(getattr(prev,slot)))
                for before,after in zip(prev.riders,r.loadout.riders):
                    self.assertGreaterEqual(WEAPONS.index(after),WEAPONS.index(before))
                    if before!="empty" and after!=before:
                        self.assertLessEqual(FIELD_WEAPONS[after]["reload"],FIELD_WEAPONS[before]["reload"])
                if prev!=r.loadout:
                    self.assertTrue(a.notices[-1][0].endswith("Improved!"))
                    self.assertIn(a.notices[-1][1],{ITEMS[v]["name"].upper() for v in vars(r.loadout).values()})
        self.assertEqual((r.ram.vx,r.ram.vy,r.ram.yaw,r.ram.stamina),(-2,11,.9,47))
        a.collect(r,Token("blast",0,0))
        self.assertEqual(r.riders.fittings,r.loadout.riders)
        while a.notices:
            r.time+=NOTICE_TIME+.01
            a.rewards_tick(r)
        self.assertEqual(a.mastery,{"head":0,"shaft":0})

    def test_real_throne_contact_rewards_once_and_only_breaks_its_own_castle(self):
        for mode in ("timed","destruction"):
            r=self.arcade(mode=mode)
            z,throne=self.fort(r)
            a=r.arcade
            before=r.loadout
            a.health=60
            r.ram.stamina=3
            foreign={p for cz in r.world.zones.values() for p in cz.pieces
                     if cz is not z or p.owner!=throne.owner}
            self.impact(r,throne,20)
            self.assertFalse(throne.alive)
            self.assertEqual(r.ram.stamina,100)
            self.assertNotEqual(before,r.loadout)
            self.assertEqual(len(a.notices),1)
            self.assertEqual(a.salute_at,r.time)
            r.demolish(throne)
            self.assertEqual(len(a.notices),1)
            r.time+=1.7
            a.rewards_tick(r)
            self.assertTrue(5<=sum(not p.alive for p in z.castle_walls[throne.owner])<=8)
            self.assertTrue(all(p.alive for p in foreign))
            self.assertEqual(r.status,"running")
            self.assertEqual(r.events.count("royal_salute"),1)
        r=self.arcade()
        z,throne=self.fort(r)
        for kind in FITTINGS:
            for _ in range(9):
                r.arcade.collect(r,Token(kind,0,0))
        fit,old=r.loadout,r.rig
        r.demolish(throne,source=(throne.x,throne.y-2))
        self.assertEqual(r.loadout,fit)
        self.assertGreater(r.rig.hull+r.rig.impact,old.hull+old.impact)
        self.assertTrue(r.arcade.notices[-1][1].endswith("+1"))

    def test_native_models_poses_fragments_and_authored_garrisons(self):
        for theme,ids in SETS.items():
            for key in ids:
                art, spec=self.atlas[key],self.catalog[key]
                for j,pose in enumerate(spec["poses"]):
                    self.assertEqual((ASSETS/pose["path"]).read_bytes()[:4],b"VOX ")
                    self.assertIn(f"i{j}.0",art["frames"])
                    if j and spec.get("hazard")=="blade":
                        self.assertIn(f"d{j}.0",art["frames"])
                if spec["solid"] and not spec.get("behavior"):
                    self.assertGreaterEqual(len(art["fragments"]),5)
                    self.assertIn("d0",art["frames"])
            keep={"crown":"tithe","harebell":"ford"}.get(theme,theme)+"_keep"
            inside={m["piece"] for m in self.kits[keep]["members"] if m.get("field_garrison")}
            self.assertTrue({ids.melee,ids.ranged,ids.trap,ids.platform}<=inside)
            self.assertIn(theme+"_road_picket",self.kits)
            self.assertIn(theme+"_sentry_gallery",self.kits)

    def test_road_keeps_a_clear_line_past_regional_traps(self):
        seen=set()
        tightest=100
        for seed in (4,21,309):
            for n in range(30):
                d=plan(seed,n)
                ids=SETS[d["theme"]]
                main=curve(d["roads"][0]["points"])
                pts=[(p["x"],p["y"]) for p in d["placements"] if p["piece"]==ids.trap]
                self.assertTrue(pts)
                for x,y in pts:
                    closest=min(segment_distance(x,y,*a,*b) for a,b in zip(main,main[1:]))
                    tightest=min(tightest,closest)
                seen.add(d["theme"])
        self.assertEqual(seen,set(SETS))
        self.assertGreater(tightest,4.35)

    def test_arcade_ground_defenders_spawn_clear_of_their_own_emplacements(self):
        for seed in (7, 21, 81):
            for n in range(12):
                zone = make_zone(seed, n, self.catalog, self.kits)
                for guard in zone.actors:
                    if guard.z == 0 and guard.spec["behavior"] in DEFENDERS:
                        self.assertTrue(zone.free_for_actor(*guard.home), (seed, n, guard.key))
