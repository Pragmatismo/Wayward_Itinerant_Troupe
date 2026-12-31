"""Both sides of a market stall. Customers look along it, pick something up, haggle with
themselves and pay. Whoever has the stall stands behind it, sorts it out, counts the takings and
shouts about it. Sizes match harbour.py and seaside.py. shop_motion.py has the parts.

Object metres: customers at +Z, the stallholder at -Z.
"""
import copy
import json
import math
import shop_motion as sm
from pose_kit import HIP,ROOT,edge,node,pose,stand,write
from shop_motion import FORMAT,HERE,HOLD,START,act,key,loop,me,thing,gone,browse

up=(0,180,0)


def paying(top,front,put,kinds=('small','bottle','fold')):
    """The customer's half of it, over a counter as high as this and as deep as this."""
    was=(sm.TOP,sm.FRONT,sm.PUT,sm.BAGGED,sm.NEAR,sm.write);out={}
    sm.TOP,sm.FRONT,sm.PUT,sm.BAGGED,sm.NEAR=top,front,(-.02,top,put),(-.20,top,put-.12),(-.20,top,put+.10)
    sm.write=lambda path,d:out.update(d['actions'])
    sm.paying()
    sm.TOP,sm.FRONT,sm.PUT,sm.BAGGED,sm.NEAR,sm.write=was
    return {k:v for k,v in out.items() if k[4:] in kinds}


def customers(asset,front,wide,goods,high,top,put,look=None,only=None):
    """goods: {variant: (kind, where on the counter in front of them, (asset, variant, state))}."""
    z=front
    slots={'left':{'guest':[wide,0,z,180]},'right':{'guest':[-wide,0,z,180]},'front':{'guest':[0,0,z,180]}}
    first=list(goods)[0]
    def own(v):
        kind,p,what=goods[v]
        return {**({} if kind=='fold' else {'inspect':sm.inspect(kind,p,up,what)}),'take':sm.take(kind,p,up,what) if kind!='fold' else sm.off_the_rail(what,.60),**({'hold_up':sm.hold_up((what[0],what[1],'Discarded'))} if kind=='fold' else {})}
    states={s for v in sm.kit(asset)['variants'].values() for s in v}
    def shut(actions):
        for a in actions.values():
            a['excluded_states']=sorted((set(a.get('excluded_states',[]))|{'Packed up'})&states)
            if not a['excluded_states']:del a['excluded_states']
        return actions
    d=dict(format=FORMAT,asset=asset,roles=['guest'],slots=slots,occupancy='single',start='standing',
        variants={v:{'actions':shut(own(v))} for v in goods if v!=first},nodes={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(2,3,0),spine=1))],96)},
        actions=shut({'browse':look or browse(high,z-.10),**own(first),**paying(top,z,put)}))
    write('animations/default/object/%s.caj'%asset,d)


def selling(asset,z,top,reach,side=1.62):
    """Round the end of the stall and in behind it. reach is how far over the counter goods are handed."""
    slot=[side*.62,0,z-.34,0]
    def at(R=None,L=None,x=0,back=0,down=0,yaw=0,**k):
        h={s:p for s,p in (('R',R),('L',L)) if p}
        return pose([x,HIP-.012-down,z+back],yaw,feet={'L':(.10,0,z+.01),'R':(-.10,0,z-.02)},hands=h or None,**k)
    edge_=z+.30                                     # the near edge of the counter
    rest_l,rest_r=(.24,top+.01,edge_),(-.24,top+.01,edge_)
    start=stand(slot[0],slot[2],0)
    on=[(12,stand(slot[0]*.6,slot[2]+.10,-40,head=(4,10,0))),(24,stand(slot[0]*.15,z-.04,-14,head=(4,4,0))),(34,at(spine=2,head=(3,0,0)))]
    rest=at(rest_r,rest_l,spine=6,head=(2,0,0))
    base=[(0,rest),(32,at(rest_r,rest_l,spine=7,head=(2,18,2),x=.02)),(66,at(rest_r,rest_l,spine=6,head=(3,-16,-2),x=-.02))]
    def do(label,frames,keys,**extra):return edge(slot,label,'seated','seated',frames,keys,start=rest,**extra)
    def idle(label,frames,keys,a,b,**extra):return do(label,frames,keys,loop_start=a,loop_end=b,staff_idle=True,**extra)

    def serve():
        """Frame for frame with the customer."""
        P=lambda x,y,zz:(x,y,zz)
        k=[(16,at(rest_r,rest_l,spine=5,head=(-3,0,0))),(30,at(P(-.10,top+.08,reach-.24),rest_l,spine=14,head=(8,0,0))),(41,at(P(-.05,top+.08,reach-.04),rest_l,spine=26,back=.08,head=(-2,0,0))),(54,at(P(.03,top+.09,reach-.30),rest_l,spine=12,head=(10,0,0))),
           # Weighed in the hand, which is close enough.
           (62,at(P(.17,top+.20,reach-.36),(.24,top+.10,reach-.36),spine=6,head=(12,6,0))),(72,at(P(.15,top+.24,reach-.36),(.24,top+.12,reach-.36),spine=5,head=(10,8,0))),(80,at(P(.03,top+.10,reach-.30),spine=8,head=(9,10,0))),
           (94,at(P(-.20,top-.22,reach-.46),(.22,top+.06,edge_),spine=18,down=.05,head=(14,-6,0))),(101,at(P(-.17,top+.32,reach-.20),(.16,top+.12,reach-.28),spine=13,head=(8,-6,0))),
           (108,at(P(.03,top+.10,reach-.28),(-.02,top+.32,reach-.22),spine=11,head=(12,0,0))),(116,at(P(-.19,top+.46,reach-.20),(-.05,top+.32,reach-.22),spine=10,head=(4,-6,0))),(127,at(P(-.19,top+.30,reach-.18),(-.05,top+.30,reach-.20),spine=13,head=(14,-6,0))),
           (134,at(P(-.21,top+.22,reach-.12),(-.08,top+.22,reach-.12),spine=18,back=.04,head=(4,-4,0))),(142,at(P(-.21,top+.22,reach+.02),(-.08,top+.22,reach+.02),spine=28,back=.09,head=(-6,-2,0))),
           (156,at(rest_r,rest_l,spine=6,head=(-3,-4,3))),(168,at((-.14,1.40,z+.28),rest_l,spine=2,head=(-2,-4,-4))),(174,at((-.22,1.43,z+.28),rest_l,spine=2,head=(-3,-6,-4))),(180,at((-.14,1.40,z+.28),rest_l,spine=2,head=(-2,-6,-3)))]
        return do('Serve somebody',192,k)

    row=top+.13;far=z+.52
    sort=idle('Make it look nice',193,[(16,at((-.30,row,far),rest_l,spine=14,head=(14,-14,0),x=-.05)),(28,at((-.34,row,far),(-.14,row,far),spine=17,head=(16,-16,0),x=-.05)),(44,at((-.26,row+.05,far),(-.10,row,far),spine=17,head=(17,-14,3),x=-.04)),
        (60,at((-.10,row,far),(.08,row,far),spine=16,head=(17,0,0))),(76,at((-.06,row+.05,far),(.12,row+.02,far),spine=16,head=(17,3,-3))),(94,at((.08,row,far),(.32,row,far),spine=17,head=(16,14,0),x=.05)),(110,at((.12,row+.04,far),(.34,row,far),spine=17,head=(17,16,3),x=.05)),
        (132,at((-.22,top+.02,z+.24),(.22,top+.02,z+.24),spine=-3,head=(8,0,4),back=-.05)),(160,at((-.34,row,far),(-.14,row,far),spine=17,head=(16,-16,0),x=-.05)),(178,at(rest_r,(.10,top+.10,edge_),spine=9,head=(8,-6,0)))],28,160)
    lean=idle('Lean on the counter',193,[(14,at((-.12,top+.02,z+.34),(.18,top+.06,z+.34),spine=18,back=-.02,head=(4,0,0))),(28,at((-.14,top+.03,z+.38),(.16,top+.03,z+.38),spine=26,back=-.05,down=.03,head=(-8,10,-5))),(66,at((-.14,top+.03,z+.38),(.16,top+.03,z+.38),spine=26,back=-.05,down=.03,head=(-8,24,-5),x=.03)),
        (108,at((-.14,top+.03,z+.38),(.16,top+.03,z+.38),spine=27,back=-.05,down=.03,head=(-6,-18,5),x=-.03)),(160,at((-.14,top+.03,z+.38),(.16,top+.03,z+.38),spine=26,back=-.05,down=.03,head=(-8,10,-5))),(178,at(rest_r,rest_l,spine=13,head=(0,0,0)))],28,160)
    # Coins from one palm to the other, and a disappointed look at the total.
    palm=(.04,1.12,z+.30)
    count=idle('Count the takings',169,[(16,at((-.10,1.02,z+.24),(.14,1.0,z+.20),spine=4,head=(14,0,0))),(26,at((-.04,1.15,z+.29),palm,spine=4,head=(20,4,0)))]+[(26+i*13,at((-.04+.02*(i%2),1.15+(.05 if i%2 else 0),z+.29-(.03 if i%2 else 0)),palm,spine=4,head=(20,4+(i%2)*2,0))) for i in range(1,8)]+
        [(130,at((-.04,1.15,z+.29),palm,spine=4,head=(20,4,0))),(146,at((-.18,1.0,z+.18),(.12,1.04,z+.24),spine=0,head=(-6,0,8)))],26,130)
    # Hands round the mouth, then one flung out at the fish.
    mouth=lambda s:(s*.10,1.55,z+.16)
    cry=idle('Shout about it',145,[(12,at((-.18,1.2,z+.24),(.18,1.2,z+.24),spine=-2,head=(-4,0,0))),(22,at(mouth(-1),mouth(1),spine=-6,head=(-12,16,0),x=.02)),(42,at(mouth(-1),mouth(1),spine=-9,head=(-17,20,0),x=.02)),(54,at((-.34,1.18,z+.42),(.18,1.10,z+.26),spine=2,head=(-2,-10,0))),
        (66,at((-.44,1.12,z+.46),(.20,1.06,z+.26),spine=4,twist=-10,head=(2,-20,3))),(80,at((-.18,1.2,z+.24),(.18,1.2,z+.24),spine=-2,head=(-6,-14,0))),(92,at(mouth(-1),mouth(1),spine=-8,head=(-15,-22,0),x=-.02)),(108,at(mouth(-1),mouth(1),spine=-6,head=(-12,16,0),x=.02)),(126,at(rest_r,rest_l,spine=3,head=(0,6,0)))],22,108)
    watch=idle('Mind the stall',193,[(16,at((-.22,1.02,z+.04),(.22,1.02,z+.04),spine=-2,head=(0,8,0))),(28,at((-.22,1.02,z+.04),(.22,1.02,z+.04),spine=-3,head=(-2,26,2),x=.03)),(74,at((-.22,1.02,z+.04),(.22,1.02,z+.04),spine=-3,head=(-3,-6,0))),(116,at((-.22,1.02,z+.04),(.22,1.02,z+.04),spine=-3,head=(-2,-30,-2),x=-.03)),
        (160,at((-.22,1.02,z+.04),(.22,1.02,z+.04),spine=-3,head=(-2,26,2),x=.03)),(178,at((-.23,1.0,z+.16),(.23,1.0,z+.16),spine=2,head=(0,8,0)))],28,160)
    # Bags, because somebody has to make them into bags.
    stretch=idle('Have a stretch',121,[(14,at((-.20,1.3,z+.22),(.20,1.3,z+.22),spine=-4,head=(-8,0,0))),(28,at((-.18,2.02,z+.02),(.18,2.02,z+.02),spine=-9,head=(-16,0,0))),(52,at((-.12,2.04,z+.02),(.24,1.98,z+.02),spine=-9,head=(-12,0,9),x=.04)),(76,at((-.24,1.98,z+.02),(.12,2.04,z+.02),spine=-9,head=(-12,0,-9),x=-.04)),
        (94,at((-.18,2.02,z+.02),(.18,2.02,z+.02),spine=-9,head=(-16,0,0))),(108,at((-.24,1.1,z+.18),(.24,1.1,z+.18),spine=2,head=(4,0,0)))],28,94)
    off=[(10,on[2][1]),(22,on[1][1]),(34,on[0][1])]
    d=dict(format=FORMAT,asset=asset,roles=['guest'],slots={'back':{'guest':slot}},occupancy='single',start='standing',upright=True,variants={},
        nodes={'standing':node(slot,start),'seated':node(slot,base,96)},
        actions={'sit':edge(slot,'Take their place','standing','seated',46,on,start=start),'stand':edge(slot,'Step out','seated','standing',46,off,start=rest),
                 'serve':serve(),'polish':sort,'lean':lean,'notes':count,'call':cry,'watch':watch,'stretch':stretch})
    write('animations/stall_service/object/%s.caj'%asset,d)


if __name__=='__main__':
    (ROOT/'animations/stall_service/object').mkdir(parents=True,exist_ok=True)
    TOP,FRONT=.86,1.10
    # From where they stand, the front row is .75 ahead and the counter this high.
    p=lambda y:(-.06,y,.74)
    customers('market_stall',FRONT,.86,{
        'Fish':('small',p(.92),('fish_parcel','Mackerel','Default')),'Fruit':('small',p(1.00),('orange','Default','Default')),'Vegetables':('small',p(1.00),('vegetable','Tomatoes','Default')),
        'Bread and cheese':('small',p(.90),('cheese','Wedge','Default')),'Pots and pans':('small',p(1.04),('pottery','Jug','Default')),'Flowers':('small',p(1.02),('posy','Default','Default'))},1.02,TOP+.18,.36)
    selling('market_stall',-.86,TOP,.16)
    clothes=json.loads((ROOT/'animations/default/object/clothes_stall.caj').read_text())
    rail=clothes['actions']['browse']
    customers('clothes_stall',.98,.92,{'Coral stripe':('fold',None,('garment','Hawaiian shirt','Folded')),'Sea stripe':('fold',None,('garment','Striped T-shirt','Folded'))},1.3,1.10,.30,look=rail)
    selling('clothes_stall',-.92,1.02,.14)
