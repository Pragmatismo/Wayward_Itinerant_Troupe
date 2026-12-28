"""The kitchen and the dining room at work: chopping, mixing, frying, roasting, plating up,
carrying it out, dishing up, wiping tables. Also taking a plate, for everybody else.

Written in the place of whoever is doing it: X is to their left, Y is up and Z is ahead of
them, in metres from where they stand. Sizes match kitchen.py, dining.py and cooking.py.
animations/kitchen_service is for the cook, animations/waiting for the waiter, and the ones
in animations/default are for anybody.
"""
import json
import math
from pose_kit import HIP,ROOT,edge,node,pose,stand,write
from shop_motion import FORMAT,HERE,START,act,loop,me,read
from sharing_motion import GRIP,HELD,flip

BENCH,BUFFET=.90,.815
BX,BY,BZ=HELD['plated_meal']                      # a plate held level at one side


def plate(keys,variant='Paella',asset='plated_meal'):
    return dict(asset=asset,variant=variant,state='Default',grip_R=GRIP['plated_meal'],grip_L=flip(GRIP['plated_meal']),keys=keys)
def prop(asset,keys,grip,variant='Default',state='Default',left=None):
    return dict(asset=asset,variant=variant,state=state,grip_R=grip,grip_L=left or flip(grip),keys=keys)
def at(f,x,y,z,right=1,left=0,turn=(0,0,0)):
    return [f,'stage',round(x,4),round(y,4),round(z,4),*[(n+180)%360-180 for n in turn],right,left]
def gone(f):return [f,'stage',0,-9,0,0,0,0,0,0]
KNIFE=[.020,.034,.070,75,180,0]                    # fists round a handle that points at them
PAN=[.018,.068,.300,75,180,0]
SPOON=[0,0,.065,0,0,0]
CLOTH=[-.035,.025,0,75,0,0]
TWO=[.19,.03,.0,72,180,0]                          # one hand each end of something wide
HIP_L=(.24,1.03,.02);HIP_R=(-.24,1.03,.02)


def doc(asset,slots,actions,style,**extra):
    d=dict(format=FORMAT,asset=asset,roles=['guest'],slots={k:{'guest':v} for k,v in slots.items()},occupancy='single',start='standing',variants={},
        nodes={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(2,3,0),spine=1))],96)},actions=actions)
    d.update(extra)
    (ROOT/('animations/%s/object'%style)).mkdir(parents=True,exist_ok=True)
    write('animations/%s/object/%s.caj'%(style,asset),d)
def wipes(y,z,wide=.30,label='Wipe down'):
    """Figures of eight with a cloth. The other hand leans on the edge."""
    path=[(16,-.05,-.10),(30,wide*.8,-.05),(44,-wide,.02),(58,wide*.7,.08),(72,-wide*.9,.12),(86,wide*.5,.02),(100,-.05,-.10)]
    keys=[(f,me(L=(.26,y+.05,z-.24),spine=22,head=(14,x*-40,0),z=.05,x=x*.10)) for f,x,_ in path]
    p=prop('service_cloth',[at(0,-.16,y+.10,z-.22,0),at(10,-.10,y+.02,z-.12)]+[at(f,x,y+.002,z+d) for f,x,d in path]+[at(112,-.12,y+.06,z-.16),at(120,-.16,y+.10,z-.22,0)],CLOTH,'Cleaning cloth')
    return loop(label,keys,16,100,121,[5,9],props=[p])
def twirl(cx,cy,cz,n,start,step=6,r=.050):
    """A spoon going round in a pan or a bowl."""
    out=[]
    for i in range(n+1):
        a=2*math.pi*i/8
        out.append(at(start+i*step,cx+r*math.cos(a),cy+.188+.008*math.sin(a),cz+r*math.sin(a),1,0,(-65,11*math.cos(a),-17-9*math.sin(a))))
    return out


# --- Prep bench --------------------------------------------------------------
Z=.66                                              # where they stand, from the middle of the bench
SPOT=.15;BACK=Z+.10                                # plates wait along the back, one each side of them
BOARD=(0,BENCH,.49)
SLOTS={'left':[.30,0,Z,180],'right':[-.30,0,Z,180]}
LONG={'Long':{'slots':{'left':{'guest':[.60,0,Z,180]},'middle':{'guest':[0,0,Z,180]},'right':{'guest':[-.60,0,Z,180]}}}}
def fetch_plate(y,z,label,side=1,**extra):
    """One plate, wherever it is, to where it is carried."""
    x=SPOT*side
    p=[at(0,x,y,z,0),at(14,x,y,z,0),at(22,x,y,z),at(28,x*.8,y+.05,z-.06),at(44,-BX*.7,BY+.10,BZ+.08),at(58,-BX,BY,BZ),at(66,-BX,BY,BZ)]
    keys=[(12,me(spine=12,head=(12,x*-30,0),z=.05)),(22,me(spine=26 if z>.6 else 14,head=(10,x*-40,0),z=.09 if z>.6 else .05)),(44,me(spine=5,head=(8,0,0))),(58,me(head=(3,0,0)))]
    return act(label,67,keys,[plate(p)],gives=['plated_meal'],asks=True,**extra)
def fetch_two(y,z):
    a=[at(0,-SPOT,y,z,0),at(14,-SPOT,y,z,0),at(22,-SPOT,y,z),at(28,-SPOT,y+.05,z-.06),at(44,-BX,BY+.09,BZ+.07),at(58,-BX,BY,BZ),at(66,-BX,BY,BZ)]
    b=[at(0,SPOT,y,z,0,0),at(18,SPOT,y,z,0,0),at(26,SPOT,y,z,0,1),at(32,SPOT,y+.05,z-.06,0,1),at(48,BX,BY+.09,BZ+.07,0,1),at(60,BX,BY,BZ,0,1),at(66,BX,BY,BZ,0,1)]
    keys=[(12,me(spine=14,head=(12,0,0),z=.05)),(24,me(spine=26,head=(10,0,0),z=.09)),(44,me(spine=5,head=(9,0,0))),(58,me(head=(3,0,0)))]
    return act('Take two plates',67,keys,[plate(a),plate(b)],gives=['plated_meal'],asks=True)

def chop():
    x,y,z=BOARD;low=(0,.22,.56)
    def board(state,a,b):
        k=[]
        if a==0:k+=[at(0,*low,0,0,(0,180,0)),at(14,*low,0,0,(0,180,0)),at(20,*low,1,1,(0,180,0)),at(32,0,.80,.30,1,1,(0,180,0)),at(42,x,y+.03,z,1,1,(0,180,0)),at(46,x,y,z,1,1,(0,180,0)),at(50,x,y,z,0,0,(0,180,0)),at(b-1,x,y,z,0,0,(0,180,0)),gone(b)]
        else:k+=[gone(0),gone(a-1),at(a,x,y,z,0,0,(0,180,0)),at(158,x,y,z,0,0,(0,180,0)),at(164,x,y,z,1,1,(0,180,0)),at(176,0,.80,.30,1,1,(0,180,0)),at(190,*low,1,1,(0,180,0)),at(196,*low,0,0,(0,180,0)),at(209,*low,0,0,(0,180,0))]
        return prop('chopping_board',k,[.20,.012,.0,72,180,0],state=state)
    # Rock, rock, rock, along the carrots.
    knife=[gone(0),gone(48),at(49,-.19,y+.004,z,0,0,(0,180,0)),at(54,-.19,y+.004,z,1,0,(0,180,0))]
    keys=[(12,me(spine=26,down=.20,z=-.08,head=(10,0,0))),(20,me(spine=44,down=.30,z=-.12,head=(4,0,0))),(34,me(spine=12,head=(12,0,0))),(46,me(spine=12,head=(16,0,0),z=.02)),(54,me(L=(.10,y+.085,z-.10),spine=12,head=(17,0,0),z=.02))]
    f=60;n=16
    for i in range(n):
        px=-.055+.145*((i%8)/7)
        knife+=[at(f+i*6,px,y+.052,z-.01,1,0,(-13,180,0)),at(f+i*6+3,px+.006,y+.026,z-.005,1,0,(3,180,0))]
        if i%2==0:keys.append((f+i*6,me(L=(px+.075,y+.080,z-.095),spine=12+(i%4),head=(17+(i%3),-px*60,0),z=.02)))
    end=f+n*6
    knife+=[at(end,-.055,y+.052,z-.01,1,0,(-13,180,0)),at(end+4,-.19,y+.004,z,1,0,(0,180,0)),gone(end+5)]
    knife=[k for i,k in enumerate(knife) if i==0 or k[0]>knife[i-1][0]]
    keys+=[(end,me(L=(.020,y+.080,z-.095),spine=12,head=(17,3,0),z=.02)),(164,me(spine=12,head=(16,0,0),z=.02)),(176,me(spine=16,head=(12,0,0))),(190,me(spine=44,down=.30,z=-.12,head=(4,0,0))),(200,me(spine=14,down=.08,head=(8,0,0)))]
    return loop('Chop vegetables',keys,60,end,210,[9,16],props=[board('Whole',0,108),board('Chopped',108,210),prop('chefs_knife',knife,KNIFE)])

def mix():
    x,y,z=(.02,BENCH,.47)
    bowl=[at(0,x,y,z,0,0),at(12,x,y,z,0,0),at(18,x,y,z,0,1),at(150,x,y,z,0,1),at(158,x,y,z,0,0),at(168,x,y,z,0,0)]
    spoon=[at(0,-.20,y+.012,z,0,0,(0,0,90)),at(10,-.20,y+.012,z,1,0,(0,0,90)),at(18,-.10,y+.26,z-.08,1,0,(-46,0,0))]+twirl(x,y+.02,z,16,24,r=.062)
    spoon+=[at(136,x-.05,y+.24,z-.06,1,0,(-50,0,0)),at(150,-.20,y+.03,z,1,0,(0,0,90)),at(156,-.20,y+.012,z,0,0,(0,0,90)),at(168,-.20,y+.012,z,0,0,(0,0,90))]
    keys=[(12,me(spine=9,head=(14,0,0)))]+[(24+i*12,me(spine=11+2*(i%2),head=(16,3*(-1)**i,0),x=.010*(-1)**i,z=.02)) for i in range(9)]+[(140,me(spine=8,head=(14,0,0))),(156,me(spine=5,head=(6,0,0)))]
    return loop('Mix it up',keys,24,120,169,[7,13],props=[prop('mixing_bowl',bowl,[-.132,.105,0,70,0,0],'Batter'),prop('dining_spoon',spoon,SPOON,left=SPOON)])

def plate_up():
    x,y,z=(.03,BENCH,.47);low=(.16,.22,.52);far=(SPOT,BENCH,BACK)
    empty=[at(0,*low,0,0),at(12,*low,0,0),at(18,*low,0,1),at(30,.14,.86,.30,0,1),at(38,x,y+.03,z,0,1),at(42,x,y,z,0,1),at(46,x,y,z,0,0),at(66,x,y,z,0,0),gone(67)]
    full=[gone(0),gone(66),at(67,x,y,z,0,0),at(88,x,y,z,0,0),at(94,x,y,z,1,1),at(106,(x+far[0])/2,y+.02,(z+far[2])/2,1,1),at(114,*far,1,1),at(120,*far,0,0),at(135,*far,0,0)]
    pan=[at(0,-.24,y,z+.10,0,0,(0,180,0)),at(34,-.24,y,z+.10,0,0,(0,180,0)),at(42,-.24,y,z+.10,1,0,(0,180,0)),at(50,-.17,y+.17,z+.05,1,0,(0,180,0)),at(58,-.10,y+.17,z+.04,1,0,(0,180,48)),at(66,-.08,y+.17,z+.03,1,0,(0,180,62)),at(72,-.10,y+.18,z+.04,1,0,(0,180,40)),at(82,-.24,y+.03,z+.10,1,0,(0,180,0)),at(86,-.24,y,z+.10,1,0,(0,180,0)),at(90,-.24,y,z+.10,0,0,(0,180,0)),at(135,-.24,y,z+.10,0,0,(0,180,0))]
    keys=[(10,me(spine=26,down=.18,z=-.07,head=(10,0,0))),(18,me(spine=42,down=.29,z=-.12,head=(4,0,0))),(32,me(spine=12,head=(12,0,0))),(44,me(L=(.20,y+.06,z-.16),spine=11,head=(16,8,0))),(58,me(L=(.17,y+.06,z-.13),spine=13,head=(18,0,0))),(68,me(L=(.17,y+.06,z-.13),spine=13,head=(18,0,4))),
          (84,me(spine=10,head=(14,6,0))),(94,me(spine=14,head=(14,0,0),z=.03)),(112,me(spine=27,head=(10,-6,0),z=.09)),(124,me(spine=6,head=(10,-4,0))),(130,me(spine=2,head=(8,-6,3)))]
    return act('Plate it up',136,keys,[plate(empty,'Default','dining_plate'),plate(full),prop('frying_pan',pan,PAN,'Vegetables')])

def check_plates():
    return loop('Check the plates',[(12,me(spine=4,head=(10,8,0))),(24,me(R=HIP_R,L=HIP_L,spine=6,head=(16,14,0))),(48,me(R=HIP_R,L=HIP_L,spine=7,head=(17,-14,0),x=-.02)),(66,me(R=(-.10,1.0,.60),L=HIP_L,spine=22,head=(14,-8,0),z=.07,x=-.02)),(84,me(R=(-.02,1.0,.62),L=HIP_L,spine=23,head=(14,0,0),z=.07)),(104,me(R=HIP_R,L=HIP_L,spine=-2,head=(8,0,5))),(124,me(R=HIP_R,L=HIP_L,spine=6,head=(16,14,0))),(134,me(spine=2,head=(6,4,0)))],24,124,145,[6,11])

def benches():
    doc('prep_bench',SLOTS,{'collect':fetch_plate(BENCH,BACK,'Take a plate'),'collect_two':fetch_two(BENCH,BACK)},'default',story=True,variants=LONG)
    doc('prep_bench',SLOTS,{'chop':chop(),'mix':mix(),'plate_up':plate_up(),'check':check_plates(),'wipe':wipes(BENCH,.50),'collect':fetch_plate(BENCH,BACK,'Take a plate'),'collect_two':fetch_two(BENCH,BACK)},'kitchen_service',variants=LONG)


# --- The cooker --------------------------------------------------------------
def cooker():
    z=.72;hob=.935;front=z-.186;right=(-.215,hob,front);left=(.215,hob,front)
    # Shake, shake, and a flick of the wrist for anybody watching.
    x,y,d=right;t=(0,180,0)
    pan=[at(0,x,y,d,0,0,t),at(14,x,y,d,0,0,t),at(20,x,y,d,1,0,t)]
    beat=[]
    for i in range(8):
        beat+=[(24+i*7,x,y+.012,d+(.035 if i%2 else -.030),(2 if i%2 else -3))]
    beat+=[(82,x,y+.05,d-.05,-8),(87,x,y+.10,d+.05,14),(91,x,y+.15,d+.02,-22),(97,x,y+.09,d-.02,-4),(104,x,y+.012,d,0),(112,x,y+.012,d+.03,2),(120,x,y+.012,d-.030,-3)]
    pan+=[at(f,a,b,c,1,0,(p,180,0)) for f,a,b,c,p in beat]+[at(132,x,y,d,1,0,t),at(138,x,y,d,0,0,t),at(152,x,y,d,0,0,t)]
    fk=[(12,me(spine=6,head=(12,-8,0))),(24,me(L=HIP_L,spine=8,head=(17,-10,0),z=.02)),(48,me(L=HIP_L,spine=9,head=(17,-12,0),x=-.01,z=.02)),(74,me(L=HIP_L,spine=8,head=(16,-8,0),z=.02)),(84,me(L=HIP_L,spine=5,head=(12,-8,0),down=.03)),(92,me(L=HIP_L,spine=1,head=(2,-8,0))),(104,me(L=HIP_L,spine=8,head=(16,-10,0),z=.02)),(120,me(L=HIP_L,spine=8,head=(17,-10,0),z=.02)),(136,me(spine=6,head=(12,-6,0)))]
    fry=loop('Fry',fk,24,120,153,[8,15],props=[prop('frying_pan',pan,PAN,'Vegetables')])
    # Stir, taste, consider, salt.
    px,py,pz=left
    pot=[at(0,px,py,pz,0,0)]
    spoon=[at(0,px-.02,py+.20,pz-.06,0,0,(-56,0,-20)),at(12,px-.02,py+.20,pz-.06,1,0,(-56,0,-20))]+twirl(px-.0,py,pz,10,24,r=.050)
    spoon+=[at(90,px-.08,py+.36,pz-.18,1,0,(-30,0,0)),at(102,-.06,1.40,.30,1,0,(4,12,0)),at(112,-.06,1.40,.29,1,0,(4,12,0)),at(126,px-.06,py+.34,pz-.16,1,0,(-40,0,-10))]+twirl(px,py,pz,8,138,r=.050)
    spoon+=[at(200,px-.02,py+.20,pz-.06,1,0,(-56,0,-20)),at(208,px-.02,py+.20,pz-.06,0,0,(-56,0,-20)),at(216,px-.02,py+.20,pz-.06,0,0,(-56,0,-20))]
    sk=[(12,me(spine=6,head=(12,10,0))),(24,me(L=HIP_L,spine=9,head=(18,14,0),z=.02)),(54,me(L=HIP_L,spine=10,head=(18,14,0),z=.02,x=.01)),(84,me(L=HIP_L,spine=8,head=(15,12,0),z=.02)),(102,me(L=(.05,1.32,.24),spine=2,head=(2,2,0))),(114,me(L=(.05,1.30,.24),spine=0,head=(-6,0,6))),(126,me(L=(px+.02,py+.38,pz-.12),spine=7,head=(14,12,0),z=.02)),(138,me(L=(px+.02,py+.36,pz-.10),spine=9,head=(18,14,0),z=.02)),(144,me(L=(px+.03,py+.38,pz-.10),spine=9,head=(18,14,0),z=.02)),(160,me(L=HIP_L,spine=9,head=(18,14,0),z=.02)),(186,me(L=HIP_L,spine=9,head=(18,14,0),z=.02)),(204,me(spine=5,head=(10,8,0)))]
    simmer=loop('Stir and taste',sk,24,186,217,[10,18],props=[prop('stockpot',pot,[-.15,.1,0,70,0,0]),prop('dining_spoon',spoon,SPOON,left=SPOON)])
    # The oven. Tray on the hob, door down, tray in, door up, and a turn of the dial.
    hz,hy=z-.496,.612;pivot=(z-.402,.172)
    def grip(a):
        """The door handle when the door has come down by a degrees."""
        r=math.radians(a);dy,dz=hy-pivot[1],-(hz-pivot[0]);
        return (0,pivot[1]+dy*math.cos(r)-dz*math.sin(r),pivot[0]-(dy*math.sin(r)+dz*math.cos(r)))
    def hand(a,x=-.10):
        g=grip(a);return (x,g[1]+.06*math.sin(math.radians(a))+.02,g[2]-.085*math.cos(math.radians(a)))
    top=(0,hob,z-.15);inside=(0,.32,z-.20)
    tr=(0,180,0);B=-.40                            # they step back to let the door down
    def door(frames):return {'door':[[f,0,0,0,a,0,0] for f,a in frames]}
    def back(step=B,R=None,L=None,down=0,z=0,**k):
        h={s:p for s,p in (('R',R),('L',L)) if p}
        return pose([0,HIP-.012-down,step+z],0,feet={'L':(.095,0,step),'R':(-.095,0,step)},hands=h or None,**k)
    arm=(.10,.98,B+.32)                            # the tray along one forearm
    def opening(f,**k):
        return [(f,back(R=hand(0),spine=26,down=.06,head=(12,0,0),z=.10,**k)),(f+10,back(R=hand(42),spine=27,down=.16,head=(12,0,0),z=.02,**k)),(f+20,back(R=hand(84),spine=38,down=.30,head=(8,0,0),z=-.04,**k))]
    def shutting(f,**k):
        return [(f,back(R=hand(84),spine=38,down=.30,head=(8,0,0),z=-.04,**k)),(f+10,back(R=hand(42),spine=27,down=.16,head=(12,0,0),z=.02,**k)),(f+20,back(R=hand(0),spine=26,down=.06,head=(12,0,0),z=.10,**k))]
    put=[at(0,*top,0,0,tr),at(10,*top,0,0,tr),at(16,*top,1,1,tr),at(24,0,1.0,.42,1,1,tr),at(34,0,.99,B+.36,1,1,tr),at(40,*arm,0,1,tr),at(66,*arm,0,1,tr),at(74,0,.80,B+.40,1,1,tr),at(84,0,.42,z-.42,1,1,tr),at(94,*inside,1,1,tr),at(100,*inside,0,0,tr),at(134,*inside,0,0,tr),gone(135),gone(180)]
    pk=[(12,me(spine=18,head=(14,0,0),z=.02)),(24,me(spine=8,head=(12,0,0))),(34,back(spine=2,head=(10,0,0)))]+opening(42)+[(74,back(spine=24,down=.16,head=(10,0,0)))]+[(94,back(spine=60,down=.36,head=(-10,0,0),z=.20)),(104,back(spine=48,down=.32,head=(0,0,0),z=.10))]+shutting(114)+[(146,me(spine=8,head=(14,0,0),z=-.10)),(156,me(R=(-.02,.80,z-.55),spine=10,head=(18,0,0))),(166,me(R=(-.02,.81,z-.54),spine=10,head=(18,0,5))),(174,me(spine=2,head=(8,0,0)))]
    roast=act('Put it in the oven',181,pk,[prop('roasting_tray',put,TWO,'Roast',left=[-.12,-.012,.0,70,180,0])],parts=door([(0,0),(42,0),(52,42),(62,86),(114,86),(124,42),(134,0),(180,0)]))
    out_=[gone(0),gone(24),at(25,*inside,0,0,tr),at(44,*inside,0,0,tr),at(52,*inside,1,1,tr),at(62,0,.42,z-.42,1,1,tr),at(74,0,.84,B+.38,1,1,tr),at(82,*arm,0,1,tr),at(110,*arm,0,1,tr),at(118,0,1.0,B+.42,1,1,tr),at(130,0,hob+.05,.42,1,1,tr),at(138,*top,1,1,tr),at(144,*top,0,0,tr),at(164,*top,0,0,tr)]
    uk=opening(16)+[(52,back(spine=60,down=.36,head=(-10,0,0),z=.20)),(62,back(spine=48,down=.30,head=(0,0,0),z=.10)),(76,back(spine=10,down=.06,head=(10,0,0)))]+shutting(86)+[(118,back(spine=4,head=(10,0,0))),(130,me(spine=8,head=(12,0,0),z=-.05)),(140,me(spine=18,head=(14,0,0),z=.02)),(154,me(spine=6,head=(14,0,0)))]
    unload=act('Take it out of the oven',165,uk,[prop('roasting_tray',out_,TWO,'Roast',left=[-.12,-.012,.0,70,180,0])],parts=door([(0,0),(16,0),(26,42),(36,86),(86,86),(96,42),(106,0),(164,0)]))
    doc('four_hob_range',{'front':[0,0,z,180]},{'fry':fry,'simmer':simmer,'roast':roast,'unload':unload},'kitchen_service')


# --- Stores and washing up ---------------------------------------------------
def stores():
    z=.72;shelf=(0,1.01,z-.06);t=(0,180,0);hold=(0,.98,.34)
    keys=[gone(0),gone(23),at(24,*shelf,1,1,t),at(32,0,1.04,z-.20,1,1,t),at(44,0,1.06,.40,1,1,t),at(56,*hold,1,1,t),at(66,*hold,1,1,t)]
    body=[(12,me(R=(-.18,1.10,.44),L=(.18,1.10,.44),spine=10,head=(8,8,0),z=.03)),(24,me(spine=22,head=(10,0,0),z=.08)),(44,me(spine=6,head=(14,0,0))),(58,me(spine=0,head=(8,0,0)))]
    doc('kitchen_rack',{'front':[0,0,z,180]},{'fetch':act('Get something from the shelves',67,body,[prop('groceries',keys,TWO,'Vegetables')],gives=['groceries'],asks=True)},'kitchen_service')
    for prefix,base in (('carry_','walk'),('hold_','idle')):
        d=read('default/basic/%s.caj'%base);d['name']=('Walk' if base=='walk' else 'Wait')+' with a crate of groceries'
        d['props']=[prop('groceries',[at(0,*hold,1,1,t)],TWO,'Vegetables')]
        (ROOT/('animations/default/prop/%sgroceries.caj'%prefix)).write_text(json.dumps(d)+'\n')
def washer():
    z=.92;hx,hy,hz=.0,1.105,z-.471;up=.42
    def g(l,**k):return me(R=(-.22,hy+l-.02,hz-.08),L=(.22,hy+l-.02,hz-.08),**k)
    keys=[(12,g(0,spine=6,head=(10,0,0))),(18,g(0,spine=7,head=(10,0,0))),(36,g(up,spine=-2,head=(-8,0,0))),(48,me(R=(-.12,1.10,.52),L=(.12,1.10,.52),spine=18,head=(12,0,0),z=.05)),(62,me(R=(-.18,1.12,.58),L=(.06,1.10,.56),spine=21,head=(12,8,0),z=.06)),(76,me(R=(-.05,1.10,.58),L=(.18,1.12,.56),spine=21,head=(12,-8,0),z=.06)),
          (90,g(up,spine=-2,head=(-8,0,0))),(108,g(0,spine=9,head=(12,0,0))),(120,me(R=(-.14,.82,z-.52),L=HIP_L,spine=12,head=(18,-8,0))),(130,me(R=(-.14,.82,z-.51),L=HIP_L,spine=12,head=(18,-8,0))),(146,me(R=HIP_R,L=HIP_L,spine=0,head=(4,0,4)))]
    doc('hood_dishwasher',{'front':[0,0,z,180]},{'load':act('Run the dishwasher',169,keys,parts={'hood':[[0,0,0,0,0,0,0],[18,0,0,0,0,0,0],[36,0,up,0,0,0,0],[90,0,up,0,0,0,0],[108,0,0,0,0,0,0],[168,0,0,0,0,0,0]]})},'default',story=True)


# --- Buffet and bain-marie ---------------------------------------------------
def buffet():
    z=.80;d=z-.28;y=BUFFET
    a=[at(0,-BX,BY,BZ),at(12,-BX,BY,BZ),at(26,-SPOT,y+.06,d-.02),at(32,-SPOT,y,d),at(38,-SPOT,y,d,0),at(95,-SPOT,y,d,0)]
    b=[at(0,BX,BY,BZ,0,1),at(24,BX,BY,BZ,0,1),at(38,SPOT,y+.06,d-.02,0,1),at(44,SPOT,y,d,0,1),at(50,SPOT,y,d,0,0),at(95,SPOT,y,d,0,0)]
    keys=[(12,me(spine=4,head=(8,-8,0))),(30,me(spine=15,head=(12,-10,0),z=.03)),(44,me(spine=15,head=(12,10,0),z=.03)),(58,me(R=(-.24,y+.08,d-.12),L=(.24,y+.08,d-.12),spine=15,head=(13,0,0),z=.03)),(70,me(R=(-.18,y+.08,d-.10),L=(.18,y+.08,d-.10),spine=15,head=(13,0,0),z=.03)),(84,me(spine=0,head=(6,0,3)))]
    out=act('Put the plates out',96,keys,[plate(a),plate(b)],consumes=['plated_meal'],asks=True)
    tidy=loop('Straighten the buffet',[(12,me(spine=6,head=(10,0,0))),(24,me(R=(-.22,y+.08,d-.10),L=(.20,y+.08,d-.10),spine=15,head=(14,8,0),z=.03)),(44,me(R=(-.12,y+.08,d-.06),L=(.26,y+.08,d-.08),spine=16,head=(14,14,0),z=.03,x=.03)),(66,me(R=(-.28,y+.08,d-.08),L=(.10,y+.08,d-.06),spine=16,head=(14,-14,0),z=.03,x=-.03)),(90,me(R=HIP_R,L=HIP_L,spine=-2,head=(6,0,4))),(112,me(R=(-.22,y+.08,d-.10),L=(.20,y+.08,d-.10),spine=15,head=(14,8,0),z=.03)),(122,me(spine=4,head=(6,0,0)))],24,112,133,[5,9])
    doc('buffet_table',{'front':[0,0,z,180]},{'put_out':out,'straighten':tidy},'waiting')
    # Everybody else takes one. Added to what is already there to help yourself to.
    path='animations/default/object/buffet_table.caj';have=json.loads((ROOT/path).read_text())
    depth=have['slots']['front']['guest'][2]
    have['actions']['take_plate']=fetch_plate(y,depth-.28,'Take a plate of food')
    write(path,have)
def bain():
    z=.80;top=.95;pan=lambda x,d=.0:(x,top-.02,z+.02-d)
    # A clean plate from below, a spoon of this and a spoon of that, and over it goes.
    low=(.20,.30,.50);h=(.16,1.06,.30);over=(.06,1.12,.66)
    empty=[at(0,*low,0,0),at(10,*low,0,0),at(16,*low,0,1),at(30,*h,0,1),at(52,*h,0,1),gone(53)]
    full=[gone(0),gone(52),at(53,*h,0,1),at(84,*h,0,1),at(98,.06,1.18,.52,0,1),at(110,*over,0,1),at(119,*over,0,1)]
    sp=lambda f,x,y,d,p=-60:at(f,x,y,d,1,0,(p,0,0))
    spoon=[at(0,-.22,top+.02,z-.40,0,0,(0,90,0)),at(20,-.22,top+.02,z-.40,0,0,(0,90,0)),at(26,-.22,top+.02,z-.40,1,0,(0,90,0)),sp(36,-.20,1.12,z-.12),sp(41,-.17,1.12,z-.08),sp(50,.10,1.20,.36,-24),sp(56,.10,1.18,.36,-50),sp(66,.02,1.12,z-.12),sp(71,.05,1.12,z-.08),sp(80,.14,1.20,.36,-24),sp(86,.12,1.18,.36,-50),at(98,-.22,top+.03,z-.40,1,0,(0,90,0)),at(103,-.22,top+.02,z-.40,0,0,(0,90,0)),at(119,-.22,top+.02,z-.40,0,0,(0,90,0))]
    keys=[(10,me(spine=20,down=.12,head=(12,8,0))),(18,me(spine=34,down=.24,z=-.08,head=(8,8,0))),(32,me(spine=6,head=(12,0,0))),(40,me(spine=15,head=(16,-6,0),z=.03)),(52,me(spine=6,head=(16,6,0))),(70,me(spine=15,head=(16,2,0),z=.03)),(84,me(spine=6,head=(16,8,0))),(98,me(spine=12,head=(2,0,0),z=.03)),(112,me(spine=22,head=(-10,0,0),z=.08))]
    dish=act('Dish up',120,keys,[plate(empty,'Default','dining_plate'),plate(full),prop('dining_spoon',spoon,SPOON,left=SPOON)],asks=True)
    def tip(side,t0):
        x=BX*side;r=int(side<0);l=1-r
        k=[at(0,x,BY,BZ,r,l),at(t0,x,BY,BZ,r,l),at(t0+12,x*1.1,1.12,z-.18,r,l),at(t0+20,x*1.1,1.13,z-.10,r,l,(48,0,0)),at(t0+27,x*1.1,1.13,z-.09,r,l,(66,0,0))]
        e=[gone(0),gone(t0+26),at(t0+27,x*1.1,1.13,z-.09,r,l,(66,0,0)),at(t0+36,x*1.1,1.10,z-.22,r,l),at(96,x*.8,.80,.34,r,l),at(110,x*.7,.34,.50,r,l),at(116,x*.7,.30,.52,0,0),at(131,x*.7,.30,.52,0,0)]
        return [plate(k+[gone(t0+28)]),plate(e,'Default','dining_plate')]
    keys=[(12,me(spine=5,head=(10,-8,0))),(34,me(spine=14,head=(14,-10,0),z=.03)),(44,me(spine=8,head=(14,0,0))),(62,me(spine=14,head=(14,10,0),z=.03)),(78,me(spine=6,head=(12,0,0))),(96,me(spine=20,down=.10,head=(12,0,0))),(110,me(spine=38,down=.26,z=-.10,head=(8,0,0))),(122,me(spine=8,head=(8,0,0)))]
    fill=act('Top up the bain-marie',132,keys,tip(-1,12)+tip(1,42),consumes=['plated_meal'],asks=True)
    behind=dict(arms={'L':(22,-6,-22,-34),'R':(22,-6,-22,-34)})
    wait=loop('Stand by to serve',[(12,me(spine=0,head=(2,0,0))),(24,me(**behind,spine=-2,head=(0,16,0))),(60,me(**behind,spine=-2,head=(-2,-18,0),x=.015)),(92,me(**behind,spine=-1,head=(10,0,0))),(120,me(**behind,spine=-2,head=(0,16,0))),(134,me(spine=0,head=(2,4,0)))],24,120,145,[8,16])
    stir=[at(0,-.10,1.16,z-.24,0,0,(-50,0,0)),at(12,-.10,1.16,z-.24,1,0,(-50,0,0))]+twirl(-.06,top-.01,z-.12,12,24,r=.040)+[at(108,-.10,1.16,z-.24,1,0,(-50,0,0)),at(114,-.10,1.16,z-.24,0,0,(-50,0,0)),at(120,-.10,1.16,z-.24,0,0,(-50,0,0))]
    poke=act('Give it a stir',121,[(12,me(spine=8,head=(14,0,0))),(24,me(L=HIP_L,spine=24,head=(12,0,0),z=.13)),(60,me(L=HIP_L,spine=25,head=(12,-6,0),z=.13)),(96,me(L=HIP_L,spine=24,head=(12,4,0),z=.13)),(110,me(spine=5,head=(8,0,0)))],[prop('dining_spoon',stir,SPOON,left=SPOON)])
    doc('bain_marie',{'front':[0,0,z,180]},{'dish_up':dish,'top_up':fill,'attend':wait,'stir':poke},'waiting')


def tables():
    """From whichever sides the chairs are not on."""
    y=.77;s=wipes(y,.50,.24,'Wipe the table')
    doc('restaurant_table_2',{'front':[0,0,.78,180],'back':[0,0,-.78,0]},{'wipe':s},'waiting')
    doc('restaurant_table_4',{'left':[1.10,0,0,-90],'right':[-1.10,0,0,90]},{'wipe':s},'waiting')


if __name__=='__main__':
    benches();cooker();stores();washer();buffet();bain();tables()
