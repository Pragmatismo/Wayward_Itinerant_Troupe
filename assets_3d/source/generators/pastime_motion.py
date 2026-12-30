"""Things people do with an afternoon, on the spot and mostly standing up: getting changed under
a towel, looking for shells, smelling flowers, press-ups, a tall story at the bar.

Each clip is somebody facing +Z with their feet at the origin, X to their own left. P() is a
pose from where the hands and feet go. The chains in behaviours/pastimes play them with an Act
step. Run after pastime_props.py. Scenes with furniture or two people are in pastime_scenes.py.
"""
import json
import math
from pose_kit import FORE,HIP,ROOT,SHOULDER,UPPER,WIDE,back,matrix,minus,mul,plus,pose,tracks

SLOT=[0,0,0,0]
OUT=ROOT/'animations/default/prop'
REST={'L':(4,4,-14),'R':(4,4,-14)}


REACHED={}
PALM=.115                                         # from the wrist to the middle of the fingers
def touch(side,tip,hip,spine,twist,tilt,chest,elbow):
    """Arm angles that put the fingers on something, such as a brow or a chin. elbow is how far
    out to the side it is held, in degrees."""
    s=1 if side=='L' else -1
    q=minus(back(matrix(spine+chest,twist,tilt),minus(tip,hip)),[WIDE*s,SHOULDER,0])
    key=(side,elbow,*[round(v,4) for v in q])
    if key in REACHED:return REACHED[key]
    def off(a):
        u,r,f,w=a
        m=matrix(u,0,(r+12)*s);n=[mul(m,c) for c in ([1,0,0],[0,1,0],[0,0,1])];e=mul(m,[0,-UPPER,0])
        v=mul(matrix(f,-w*s),[0,-(FORE+PALM),0]);end=plus(e,mul(m,v))
        return sum((x-y)**2 for x,y in zip(end,q))*9e3+(r-elbow)**2*.012+(w-35)**2*.002+(f+100)**2*.0006
    best=min((off(a),a) for u in (-150,-110,-70,-30,10) for f in (-140,-90,-45) for w in (0,40,75) for a in ((u,elbow,f,w),))
    cost,a=best;step=16
    while step>.2:
        moved=False
        for i in range(4):
            for d in (step,-step):
                b=list(a);b[i]+=d
                if not (-185<=b[0]<=70 and -20<=b[1]<=125 and -152<=b[2]<=0 and -40<=b[3]<=100):continue
                c=off(b)
                if c<cost:cost,a,moved=c,tuple(b),True
        if not moved:step/=2
    REACHED[key]=tuple(round(v,2) for v in a)
    return REACHED[key]


def P(hands=None,arms=None,spine=0,twist=0,tilt=0,head=(0,0,0),crouch=0,sway=0,fwd=0,yaw=0,feet=None,toes=None,up=0,chest=0,tips=None,elbow=42,**k):
    """hands (the wrists) and feet are places, and tips are where the fingers touch,
    all before turning by yaw. Anything left out hangs or stands where it normally would."""
    f={'L':(.095,up,0),'R':(-.095,up,0)};f.update(feet or {});hip=[sway,HIP-.012-crouch+up,fwd]
    if tips:
        arms=dict(arms or {})
        for side,q in tips.items():arms[side]=touch(side,q[:3],hip,spine,twist,tilt,chest,q[3] if len(q)>3 else elbow)
    out=pose(hip,0,feet=f,hands=hands,arms=arms,spine=spine,twist=twist,tilt=tilt,head=head,toes=toes,chest=chest,**k)
    if yaw:
        r=out['root'];out['root']=[r[0],yaw,r[2],*mul(matrix(0,yaw),r[3:])]
    return out
STAND=P()


def first(asset,variant=None,state=None):
    kit=json.loads(next(ROOT.glob('library/**/%s.kit'%asset)).read_text())
    v=variant or list(kit['variants'])[0]
    return v,state or list(kit['variants'][v])[0]
def prop(asset,keys,R=None,L=None,variant=None,state=None,**k):
    v,s=first(asset,variant,state)
    return {'asset':asset,'variant':v,'state':s,'grip_R':R or [0,0,0,0,0,0],'grip_L':L or R or [0,0,0,0,0,0],'keys':keys,**k}
def right(f,*o):return [f,'hand_R',*o,*[0]*(6-len(o)),0,0]
def left(f,*o):return [f,'hand_L',*o,*[0]*(6-len(o)),0,0]
def at(f,x,y,z,rx=0,ry=0,rz=0,r=0,l=0):return [f,'stage',x,y,z,rx,ry,rz,r,l]
def gone(f):return at(f,0,-9,0)

DONE=[]
def clip(key,name,frames,keys,props=None,**extra):
    keys=[(0,STAND)]+keys+[(frames-1,STAND)] if keys[0][0] else keys
    d={'format':'wayward-motion-1','rig':'wayward_adult_v1','name':name,'fps':24,'frames':frames,'loop':False,'tracks':tracks(SLOT,keys),**extra}
    for q in props or []:q['keys']=[[*k[:5],*[(a+180)%360-180 if abs(a)>180 else a for a in k[5:8]],*k[8:]] for k in q['keys']]
    if props:d['props']=props
    (OUT/(key+'.caj')).write_text(json.dumps(d)+'\n');DONE.append(key)

HIPS={'L':(.21,1.0,-.02),'R':(-.21,1.0,-.02)}      # hands on hips
def wave(f0,f1,step,a,b):
    """Back and forth between two poses."""
    return [(f,(a,b)[i%2]) for i,f in enumerate(range(f0,f1+1,step))]


# ------------------------------------------------------------------ getting changed
def changing():
    hold=(-.02,1.27,.17)                          # one hand never lets go of it
    clip('change_under_towel','Get changed under a towel',200,[
        (12,P({'L':(.46,1.20,.22),'R':(-.46,1.20,.22)},head=(10,0,0))),
        (28,P({'L':(-.10,1.24,.20),'R':(.12,1.30,.18)},spine=6,head=(16,0,0))),
        (44,P({'L':(-.04,1.24,.18),'R':hold},spine=5,head=(12,14,0))),
        (56,P({'L':(.20,.86,.04),'R':hold},spine=12,tilt=-6,sway=.03,crouch=.03,head=(16,20,0))),
        (68,P({'L':(.15,.64,.10),'R':hold},spine=24,tilt=-10,sway=-.04,crouch=.07,head=(10,0,0))),
        (78,P({'L':(.10,.46,.22),'R':hold},spine=38,sway=.05,crouch=.10,feet={'R':(-.06,.24,.12)},head=(-4,0,0))),
        (85,P({'L':(.06,.44,.24),'R':hold},spine=36,sway=.06,crouch=.04,up=.05,feet={'R':(-.05,.36,.12)},head=(-8,0,0))),
        (92,P({'L':(.06,.46,.24),'R':hold},spine=38,sway=.05,crouch=.10,feet={'L':(.12,0,.05),'R':(-.05,.32,.12)},head=(-6,0,0))),
        (102,P({'L':(.12,.60,.18),'R':hold},spine=26,sway=.0,crouch=.06,head=(0,-26,0))),
        (112,P({'L':(.14,.46,.20),'R':hold},spine=36,sway=-.05,crouch=.10,feet={'L':(.08,.28,.12)},head=(-6,0,0))),
        (119,P({'L':(.13,.44,.22),'R':hold},spine=34,sway=-.06,crouch=.04,up=.05,feet={'L':(.07,.38,.12)},head=(-8,0,0))),
        (128,P({'L':(.16,.80,.10),'R':hold},spine=16,sway=.03,crouch=.03,tilt=8,head=(6,24,0))),
        (138,P({'L':(.18,.98,.06),'R':hold},spine=6,sway=-.03,tilt=-7,head=(6,-20,0))),
        (150,P({'L':(-.02,1.22,.20),'R':hold},spine=2,head=(4,0,0))),
        (158,P({'L':(.52,1.28,.14),'R':(-.52,1.28,.14)},spine=-6,head=(-8,0,0))),
        (172,P({'L':(.50,1.24,.14),'R':(-.50,1.24,.14)},spine=-5,head=(-6,12,0))),
        (186,P(HIPS,spine=-2,head=(0,-8,0)))],personal_space={'radius':.45})
    clip('change_clothes','Get changed',112,[
        (12,P({'L':(-.10,.98,.13),'R':(.10,.96,.15)},spine=14,head=(24,0,0))),
        (26,P({'L':(.05,1.42,.20),'R':(-.05,1.42,.20)},spine=4,head=(20,0,0))),
        (38,P({'L':(.12,1.90,.02),'R':(-.12,1.90,.02)},spine=-4,tilt=6,head=(14,0,0))),
        (48,P({'L':(.10,1.94,.00),'R':(-.16,1.88,.02)},spine=-2,tilt=-7,sway=.02,head=(18,0,0))),
        (58,P({'L':(.16,1.90,.04),'R':(-.10,1.94,.02)},spine=-2,tilt=7,sway=-.02,head=(18,0,0))),
        (70,P({'L':(.12,1.40,.20),'R':(-.12,1.40,.20)},spine=4,head=(8,0,0))),
        (82,P({'L':(.13,1.00,.14),'R':(-.13,1.00,.14)},spine=8,head=(26,0,0))),
        (94,P({'L':(.20,.96,.0),'R':(-.20,.96,.0)},spine=0,twist=10,head=(14,20,0)))])


# ------------------------------------------------------------------ anywhere
def anywhere():
    clip('stretch_yawn','Have a good stretch',112,[
        (16,P({'L':(.30,1.60,.10)},tips={'R':(-.01,1.52,.14)},spine=-4,head=(-6,0,0))),
        (34,P({'L':(.26,1.94,-.04)},tips={'R':(-.01,1.53,.11)},spine=-12,tilt=8,head=(-14,0,6),up=.02,toes={'L':14,'R':14})),
        (54,P({'L':(.32,1.92,-.08)},tips={'R':(-.02,1.54,.10)},spine=-14,tilt=-8,head=(-16,0,-6),up=.03,toes={'L':18,'R':18})),
        (70,P({'L':(.44,1.62,.0),'R':(-.44,1.62,.0)},spine=-8,head=(-10,0,0))),
        (90,P(arms={'L':(10,10,-10),'R':(10,10,-10)},spine=6,head=(10,0,0)))])
    clip('check_watch','Look at the time',76,[
        (14,P({'L':(-.02,1.20,.26)},head=(24,10,0),spine=3)),
        (34,P({'L':(-.02,1.21,.26),'R':(-.05,1.13,.24)},head=(26,10,0),spine=4)),
        (50,P({'L':(-.02,1.20,.26)},head=(4,-22,0)))])
    clip('mop_brow','Wipe your brow',80,[
        (14,P(tips={'R':(-.075,1.67,.085,62)},head=(4,0,0),spine=-3)),
        (28,P(tips={'R':(.045,1.675,.10,62)},head=(2,10,4),spine=-4)),
        (40,P({'R':(-.34,1.36,.24)},head=(6,-6,0))),
        (48,P({'R':(-.40,1.12,.24)},head=(10,0,0),spine=4)),
        (60,P(HIPS,spine=6,head=(8,0,0),crouch=.01))])
    look=lambda y:P({'L':(.21,1.0,-.02)},tips={'R':(-.03-y*.0012,1.70,.125,58)},head=(-2,y,0),twist=y*.25,spine=-3)
    clip('admire_view','Take in the view',150,[(18,look(0)),(48,look(-34)),(84,look(30)),(110,look(4)),(126,P(HIPS,spine=-6,head=(-6,0,0)))])
    clip('deep_breath','Breathe it all in',132,[
        (20,P({'L':(.30,1.10,.20),'R':(-.30,1.10,.20)},head=(4,0,0))),
        (48,P({'L':(.52,1.46,.06),'R':(-.52,1.46,.06)},spine=-10,chest=-6,head=(-16,0,0),up=.02,toes={'L':14,'R':14})),
        (66,P({'L':(.52,1.48,.04),'R':(-.52,1.48,.04)},spine=-11,chest=-6,head=(-18,0,0),up=.03,toes={'L':18,'R':18})),
        (100,P({'L':(.26,1.00,.16),'R':(-.26,1.00,.16)},spine=5,head=(8,0,0),crouch=.01))])
    clip('loosen_up','Loosen the shoulders',116,[
        (12,P(tips={'L':(.19,1.47,.09,30),'R':(-.19,1.47,.09,30)},head=(0,0,8))),
        (26,P(tips={'L':(.21,1.48,.06,92),'R':(-.21,1.48,.06,92)},spine=-6,head=(-8,0,-8))),
        (40,P(tips={'L':(.19,1.47,.09,30),'R':(-.19,1.47,.09,30)},spine=4,head=(10,0,0))),
        (54,P(tips={'L':(.21,1.48,.06,92),'R':(-.21,1.48,.06,92)},spine=-6,head=(0,24,0))),
        (72,P({'L':(-.24,1.40,.30)},tips={'R':(.0,1.38,.30)},twist=-14,head=(0,-20,0))),
        (92,P({'R':(.24,1.40,.30)},tips={'L':(.0,1.38,.30)},twist=14,head=(0,20,0)))])
    clip('point_out','Point something out',96,[
        (12,P({'R':(-.20,1.20,.30)},head=(0,-8,0))),
        (24,P({'R':(-.24,1.46,.54)},twist=6,head=(-2,-14,0),spine=2)),
        (44,P({'R':(-.24,1.48,.54),'L':(.30,1.12,.24)},twist=6,head=(0,28,0))),
        (62,P({'R':(-.26,1.46,.53)},twist=8,head=(-4,-16,0),spine=4)),
        (76,P({'R':(-.24,1.12,.26)},head=(4,0,0)))])


# ------------------------------------------------------------------ the beach
def beach():
    lotion=dict(R=[0,.075,0,0,0,0])
    rub=lambda s,y,x=.24:P({('R' if s>0 else 'L'):(x*s,y,.10),('L' if s>0 else 'R'):(.30*s,1.06,.24)},twist=8*s,head=(16,24*s,0),spine=4)
    clip('lotion_arms','Rub in the sun lotion',176,[
        (14,P({'R':(-.02,1.28,.26),'L':(.08,1.12,.28)},head=(26,0,0),spine=5)),
        (24,P({'R':(.02,1.24,.27),'L':(.08,1.12,.28)},head=(28,0,0),spine=6)),
        (40,rub(1,1.30)),(52,rub(1,1.12,.27)),(64,rub(1,1.34)),(76,rub(1,1.10,.27)),
        (92,P({'R':(-.08,1.12,.28),'L':(.02,1.24,.27)},head=(28,0,0),spine=6)),
        (108,rub(-1,1.30)),(120,rub(-1,1.12,.27)),(132,rub(-1,1.34)),(144,rub(-1,1.10,.27)),
        (160,P(tips={'R':(-.05,1.40,.11),'L':(.05,1.40,.11)},head=(-10,0,0),spine=-3))],
        [prop('sun_lotion',[right(0,0,0,0,0,0,0),right(12,0,0,0,150,0,0),right(28,0,0,0,150,0,0),right(33,0,0,0,20,0,0),left(36),left(82),right(86),right(175)],**lotion)])
    down=lambda z=.36:P({'R':(-.10,.12,z+.05),'L':(.12,.58,.16)},spine=52,crouch=.34,fwd=-.06,feet={'L':(.11,0,.10),'R':(-.11,0,-.10)},head=(-14,0,0))
    clip('pick_up_shell','Pick up a shell and listen to it',176,[
        (14,P(head=(34,0,0),spine=8)),(34,down()),(42,down()),
        (62,P({'R':(-.02,1.26,.27),'L':(.10,1.18,.26)},head=(28,0,0),spine=4)),
        (84,P({'R':(.0,1.28,.27),'L':(.08,1.20,.27)},head=(30,6,6),spine=5)),
        (102,P(tips={'R':(-.125,1.56,.03,64)},head=(0,10,-12),tilt=4)),
        (138,P({'L':(.24,1.20,.24)},tips={'R':(-.125,1.565,.03,64)},head=(-2,14,-14),tilt=5)),
        (156,P({'R':(-.20,1.02,.12)},head=(16,-10,0)))],
        [prop('seashell',[at(0,-.10,.0,.43),at(38,-.10,.0,.43),right(39),right(157),gone(158)],R=[0,.012,0,0,0,0])])
    clip('skim_a_stone','Skim a stone',132,[
        (12,P(head=(34,0,0),spine=8)),(28,down(.32)),(36,down(.32)),
        (52,P({'R':(-.20,1.16,.26)},head=(10,0,0))),
        (64,P({'R':(-.54,1.06,-.18),'L':(.30,1.20,.36)},twist=-38,spine=10,tilt=12,crouch=.08,feet={'L':(.13,0,.28),'R':(-.13,0,-.14)},head=(0,34,0))),
        (71,P({'R':(-.42,.92,.36),'L':(.34,1.0,-.10)},twist=14,spine=18,tilt=14,crouch=.12,fwd=.10,feet={'L':(.13,0,.30),'R':(-.13,0,-.14)},head=(-6,-10,0))),
        (78,P({'R':(.24,1.14,.36),'L':(.36,1.0,-.20)},twist=34,spine=16,crouch=.08,fwd=.14,feet={'L':(.13,0,.30),'R':(-.13,.03,-.12)},head=(-6,-30,0))),
        (98,P(tips={'R':(-.03,1.70,.125,58)},head=(-2,0,0),feet={'L':(.11,0,.12),'R':(-.11,0,-.04)})),
        (116,P(HIPS,head=(0,0,0)))],
        [prop('seashell',[at(0,-.10,0,.39),at(32,-.10,0,.39),right(33),right(70),at(71,-.42,.90,.50,8),at(78,-.36,.45,2.4),at(83,-.32,.02,3.6),at(88,-.28,.30,4.6),at(93,-.24,.02,5.6),at(97,-.20,.18,6.3),at(101,-.17,.02,7.0),at(104,-.15,.08,7.5),at(107,-.13,.01,7.9),gone(108)],variant='Flat pebble',R=[0,.007,0,0,0,0])])
    clip('dip_a_toe','Dip a toe in',104,[
        (16,P({'L':(.34,1.12,.12),'R':(-.34,1.12,.12)},sway=.07,spine=2,feet={'R':(-.10,.10,.16)},head=(26,0,0))),
        (32,P({'L':(.42,1.16,.10),'R':(-.42,1.16,.10)},sway=.08,spine=-2,feet={'R':(-.10,.015,.42)},toes={'R':40},head=(28,0,0))),
        (40,P({'L':(.34,1.40,.14),'R':(-.34,1.40,.14)},sway=.08,spine=-10,feet={'R':(-.10,.20,.30)},head=(4,0,0))),
        (52,P({'L':(-.12,1.24,.20),'R':(.12,1.26,.18)},spine=8,crouch=.04,head=(12,0,0))),
        (60,P({'L':(-.14,1.24,.20),'R':(.14,1.26,.18)},spine=9,crouch=.05,sway=.012,head=(12,8,0))),
        (68,P({'L':(-.12,1.24,.20),'R':(.12,1.26,.18)},spine=8,crouch=.04,sway=-.012,head=(12,-8,0))),
        (84,P(arms=REST,head=(6,0,0)))])
    clip('hop_a_wave','Jump over a wave',84,[
        (12,P({'L':(.30,1.0,.24),'R':(-.30,1.0,.24)},crouch=.14,spine=16,head=(10,0,0))),
        (20,P({'L':(.42,1.62,.12),'R':(-.42,1.62,.12)},up=.24,crouch=.10,spine=2,feet={'L':(.13,.30,-.06),'R':(-.13,.30,-.06)},toes={'L':30,'R':30},head=(4,0,0))),
        (28,P({'L':(.40,1.24,.20),'R':(-.40,1.24,.20)},crouch=.12,spine=12,head=(8,0,0))),
        (42,P({'L':(.30,1.0,.24),'R':(-.30,1.0,.24)},crouch=.14,spine=16,head=(10,0,0))),
        (50,P({'L':(.44,1.66,.10),'R':(-.44,1.66,.10)},up=.28,crouch=.10,spine=0,feet={'L':(.13,.34,-.06),'R':(-.13,.34,-.06)},toes={'L':30,'R':30},head=(0,0,0))),
        (58,P({'L':(.40,1.20,.20),'R':(-.40,1.20,.20)},crouch=.14,spine=12,head=(8,0,0))),
        (70,P(HIPS,spine=2))])
    clip('shake_out_sand','Get the sand out',120,[
        (16,P({'L':(.36,1.10,.10),'R':(-.12,.70,.20)},sway=.07,spine=26,feet={'R':(-.04,.40,.18)},head=(14,-10,0))),
        *[(24+i*7,P({'L':(.38+.03*(i%2),1.12,.10),'R':(-.08,.62,.24)},sway=.07+.01*(i%2),spine=28,feet={'R':(-.04+.05*(i%2),.42,.20)},toes={'R':-20+30*(i%2)},head=(18,-10,0))) for i in range(5)],
        (64,P(arms=REST,spine=6,head=(18,0,0))),
        (76,P({'R':(-.36,1.10,.10),'L':(.12,.70,.20)},sway=-.07,spine=26,feet={'L':(.04,.40,.18)},head=(14,10,0))),
        *[(83+i*7,P({'R':(-.38-.03*(i%2),1.12,.10),'L':(.08,.62,.24)},sway=-.07-.01*(i%2),spine=28,feet={'L':(.04-.05*(i%2),.42,.20)},toes={'L':-20+30*(i%2)},head=(18,10,0))) for i in range(3)]])
    a=P({'R':(-.36,1.86,.06),'L':(.06,1.40,.24)},spine=-3,tilt=4,up=.02,toes={'L':14,'R':14},head=(-6,0,0));b=P({'R':(-.10,1.92,.08),'L':(.06,1.40,.24)},spine=-3,tilt=-4,up=.02,toes={'L':14,'R':14},head=(-6,0,0))
    clip('wave_out_to_sea','Wave to somebody out there',104,[(14,a)]+wave(24,74,10,b,a)+[(88,P(tips={'R':(-.03,1.70,.125,58)},head=(-2,0,0)))])
    # An ice cream does not last. It follows the mouth, so it fits any height.
    G=[0,.055,0,0,0,0]
    def treat(asset,tall,frames,bites,G,name,key,extra=(),**k):
        """bites: (frame, side to side) of each mouthful. In between it is held in front of the chest."""
        rest=lambda f:[f,'mouth',-.13,-.33-tall*.6,.13,0,0,0,1,0];keys=[(12,P(head=(12,0,0)))];rows=[rest(0),rest(12)]
        for f,x in bites:
            near=lambda g,dz,ry:[g,'mouth',x,-tall+.02,.045+dz,-16,0,ry,1,0]
            rows+=[rest(f-14),near(f,0,x*300),near(f+8,.012,-x*300),near(f+16,0,x*300),rest(f+32)]
            keys+=[(f-14,P(head=(10,0,0))),(f,P(head=(8,0,x*200),spine=4)),(f+8,P(head=(-6,0,-x*200),spine=3)),(f+16,P(head=(6,0,0),spine=4)),(f+32,P(head=(0,(-1)**len(keys)*18,0)))]
        clip(key,name,frames,keys+list(extra),[prop(asset,rows+[rest(frames-1)],R=G,**k)])
    treat('ice_cream',.175,236,((34,.0),(92,-.02),(150,.02)),G,'Eat an ice cream','lick_ice_cream',[(200,P(head=(20,-4,0),spine=6)),(216,P(head=(4,14,0)))],variant='Strawberry')
    global TREAT;TREAT=treat
    clip('towel_off','Rub yourself dry',150,[
        (16,P({'L':(.10,1.72,.04),'R':(-.10,1.72,.04)},spine=10,head=(22,0,0))),
        *[(24+i*6,P({'L':(.14,1.76-.03*(i%2),.02),'R':(-.14,1.73+.03*(i%2),.02)},spine=12,head=(24,0,(-1)**i*7))) for i in range(7)],
        (76,P({'L':(.30,1.52,-.10),'R':(-.30,1.10,-.16)},spine=4,twist=8,head=(4,0,0))),
        (86,P({'L':(.30,1.36,-.14),'R':(-.30,1.24,-.14)},spine=4,twist=-8,head=(4,0,0))),
        (96,P({'L':(.30,1.52,-.10),'R':(-.30,1.10,-.16)},spine=4,twist=8,head=(4,0,0))),
        (112,P({'L':(.12,.62,.16),'R':(-.08,.50,.18)},spine=46,crouch=.10,head=(-8,0,0))),
        (122,P({'L':(.12,.42,.18),'R':(-.08,.66,.16)},spine=48,crouch=.12,head=(-8,0,0))),
        (136,P({'L':(.12,1.44,.12),'R':(-.12,1.44,.12)},spine=0,head=(0,0,0)))],
        [prop('towel',[at(0,0,0,0)],variant='Beach',cloth=[[0,'hands',0,0,0,0,0,0,.5,1,.2,.2],[14,'head',0,0,0,0,0,0,.6,1,.3,.4],[66,'head',0,0,0,0,0,0,.6,1,.3,.4],[76,'back',0,.8,0,0,0,0,.7,1,.1,.1],[98,'back',0,.8,0,0,0,0,.7,1,.1,.1],[112,'hands',0,0,0,0,0,0,.4,1,.5,.5],[124,'hands',0,0,0,0,0,0,.4,1,.5,.5],[136,'neck',0,0,0,0,0,0,.6,1,.2,.1],[149,'neck',0,0,0,0,0,0,.6,1,.2,.1]])])


# ------------------------------------------------------------------ flowers
def garden():
    back={'L':(.06,1.0,-.18),'R':(-.06,1.0,-.18)}
    sniff=lambda d=0:P(back,spine=54,crouch=.10,fwd=-.10,feet={'L':(.10,0,.06),'R':(-.10,0,-.04)},head=(-26+d,0,0))
    clip('smell_the_flowers','Smell the flowers',138,[
        (16,P(back,head=(20,0,0),spine=6)),(36,sniff()),(48,sniff(-6)),(60,sniff(2)),(72,sniff(-7)),
        (94,P(back,spine=-8,head=(-14,0,0),up=.01)),(118,P({'R':(-.02,1.30,.18),'L':(.02,1.26,.18)},head=(-8,10,8),spine=-3))])
    shoot=lambda h=0,**k:P({'R':(-.070,1.585+h,.165),'L':(.070,1.560+h,.170)},head=(0,0,0),**k)
    cam=dict(R=[-.062,.036,-.010,0,0,0],L=[.062,.012,.0,0,0,0])
    clip('take_a_photo','Take a photograph',150,[
        (14,P({'R':(-.08,1.20,.26),'L':(.08,1.18,.26)},head=(24,0,0),spine=3)),
        (32,shoot(spine=2)),(46,shoot(spine=4,tilt=6,crouch=.02)),(62,shoot(spine=2,sway=-.03)),(70,shoot(spine=3,sway=-.03)),(74,shoot(-.01,spine=3,sway=-.03)),(80,shoot(spine=3,sway=-.03)),
        (100,P({'R':(-.08,1.24,.26),'L':(.08,1.22,.26)},head=(26,0,0),spine=4)),(126,P({'R':(-.08,1.14,.24),'L':(.08,1.12,.24)},head=(-4,0,0)))],
        [prop('snap_camera',[at(0,0,.95,.20,0,0,0,1,1),at(14,0,1.20,.27,20,0,0,1,1),at(32,0,1.552,.182,0,0,0,1,1),at(46,-.01,1.53,.20,0,0,-7,1,1),at(62,-.03,1.552,.182,0,0,0,1,1),at(80,-.03,1.552,.182,0,0,0,1,1),at(100,0,1.22,.27,24,0,0,1,1),at(126,0,1.12,.25,10,0,0,1,1),at(149,0,.95,.20,0,0,0,1,1)],**cam)])
    low=lambda h=0,**k:P({'R':(-.07,1.02+h,.36),'L':(.07,1.0+h,.36)},crouch=.42,fwd=-.10,spine=22,feet={'L':(.13,0,.14),'R':(-.12,.05,-.16)},toes={'R':46},head=(-10,0,0),**k)
    clip('photograph_a_flower','Get down for a close-up',168,[
        (16,P({'R':(-.08,1.20,.26),'L':(.08,1.18,.26)},head=(26,0,0),spine=4)),(44,low()),(62,low(.0,sway=-.04)),(82,low(-.02,sway=.02)),(100,low(.01)),(106,low(.0)),(114,low(.01)),
        (138,P({'R':(-.08,1.24,.26),'L':(.08,1.22,.26)},head=(26,0,0),spine=4))],
        [prop('snap_camera',[at(0,0,.95,.20,0,0,0,1,1),at(16,0,1.20,.27,20,0,0,1,1),at(44,0,.985,.335,14,0,0,1,1),at(62,-.04,.985,.335,14,0,0,1,1),at(82,.02,.965,.335,16,0,0,1,1),at(114,0,.985,.335,14,0,0,1,1),at(138,0,1.22,.27,24,0,0,1,1),at(167,0,.95,.20,0,0,0,1,1)],**cam)])
    # It comes from nowhere, thinks about it, and sits down.
    perch=(-.12,1.34,.42);still=lambda y=0,**k:P({'R':perch,'L':(.18,1.06,.18)},head=(8,y,0),spine=2,**k)
    path=[(0,1.4,1.7,1.6),(14,1.0,1.5,1.5),(28,.5,1.8,1.2),(44,.1,1.5,1.0),(58,-.35,1.75,.9),(74,-.05,1.60,.75),(90,-.22,1.46,.62),(104,-.12,1.40,.475),(110,-.12,1.372,.47)]
    fly=[[f,'stage',x,y,z,0,150+f*2.2 if f<104 else 200,0,0,0] for f,x,y,z in path]+[at(214,-.12,1.372,.47,0,200),at(222,-.2,1.6,.6,0,150),at(236,-.8,2.1,1.0,0,90),at(252,-1.8,2.6,1.6,0,60),gone(253)]
    flap=lambda s:[[f,*(k[1:] if (i%2==0)==(s=='Open') else ['stage',0,-9,0,0,0,0,0,0])] for i,(f,k) in enumerate(steps)]
    def between(f):
        for a,b in zip(fly,fly[1:]):
            if a[0]<=f<=b[0]:
                t=(f-a[0])/max(1,b[0]-a[0]);return [f,'stage',*[round(a[2+i]+(b[2+i]-a[2+i])*t,4) for i in range(6)],0,0]
        return fly[-1]
    times=list(range(0,108,4))+list(range(108,212,17))+list(range(214,252,4));steps=[(f,between(f)) for f in times]
    def side(open_):
        rows=[]
        for i,(f,k) in enumerate(steps):
            show=(i%2==0)==open_
            rows.append([f,*(k[1:] if show else ['stage',0,-9,0,0,0,0,0,0])])
            n=steps[i+1][0] if i+1<len(steps) else 252
            if n-1>f:
                end=between(n-1);rows.append([n-1,*(end[1:] if show else ['stage',0,-9,0,0,0,0,0,0])])
        return rows+[gone(252)]
    clip('butterfly_on_a_finger','Let a butterfly land',256,[
        (14,P(head=(-6,34,0))),(34,P({'R':(-.14,1.20,.30)},head=(-10,12,0))),(58,P({'R':(-.14,1.30,.38)},head=(-4,-18,0))),(80,still(4)),(108,still(6)),(140,still(5,crouch=.02)),(170,still(8,tilt=2)),(208,still(4)),
        (222,P({'R':perch,'L':(.18,1.06,.18)},head=(-10,-10,0))),(238,P({'R':(-.20,1.20,.30)},head=(-20,-36,0)))],
        [prop('butterfly',side(True),state='Open'),prop('butterfly',side(False),state='Closed')])
    draw=lambda x,y,h=0:P({'L':(.13,1.10,.24),'R':(-.05+x,1.165+y,.30)},head=(26+h,2,0),spine=5)
    peep=P({'L':(.13,1.10,.24),'R':(-.05,1.165,.30)},head=(-2,-8,0),spine=1)
    scrib=[(f,draw(.022*math.sin(f*1.7),.012*math.cos(f*1.1))) for f in range(34,92,5)]+[(104,peep),(124,peep)]+[(f,draw(.024*math.sin(f*1.3),.012*math.cos(f*.9))) for f in range(140,204,5)]+[(216,peep),(230,P({'L':(.13,1.10,.24),'R':(-.12,1.42,.40)},head=(-2,-8,0)))]+[(f,draw(.02*math.sin(f*1.5),.012*math.cos(f*1.2),2)) for f in range(246,276,5)]
    clip('sketch','Do a little drawing',312,[(18,draw(0,0))]+scrib+[(294,P({'L':(.16,1.24,.34),'R':(-.12,1.0,.16)},head=(8,10,8),spine=-3))],
        [prop('sketchbook',[at(0,.02,1.02,.22,-34,0,0,0,1),at(18,.02,1.085,.285,-38,0,0,0,1),at(276,.02,1.085,.285,-38,0,0,0,1),at(294,.04,1.24,.38,-62,0,0,0,1),at(311,.02,1.02,.22,-34,0,0,0,1)],L=[.135,.004,.03,90,0,0]),
         prop('pencil',[right(0,0,0,0,28,0,24),right(311,0,0,0,28,0,24)],R=[0,.045,0,0,0,0])])
    clip('pick_a_posy','Help yourself to a flower or two',150,[
        (14,P(head=(0,44,0),twist=8)),(28,P(head=(0,-44,0),twist=-8)),
        (48,P({'R':(-.10,.42,.44),'L':(.14,.70,.10)},spine=46,crouch=.24,head=(-6,0,0),feet={'L':(.11,0,.10),'R':(-.11,0,-.08)})),
        (56,P({'R':(-.10,.52,.38),'L':(.14,.72,.10)},spine=44,crouch=.22,head=(-4,0,0),feet={'L':(.11,0,.10),'R':(-.11,0,-.08)})),
        (66,P({'R':(.06,.40,.44),'L':(.14,.70,.10)},spine=46,crouch=.24,head=(-6,0,0),feet={'L':(.11,0,.10),'R':(-.11,0,-.08)})),
        (90,P({'R':(-.04,1.34,.20)},head=(14,0,0),spine=2)),(108,P({'R':(-.04,1.36,.18)},head=(6,-34,0))),(128,P({'R':(-.14,1.12,.24)},head=(-6,20,0)))],
        [prop('posy',[gone(0),gone(55),right(56),right(149)],R=[0,.05,0,0,0,0])])


# ------------------------------------------------------------------ exercise
def exercise():
    CORE=dict(spine=4)
    out=P({'L':(.50,1.86,.0),'R':(-.50,1.86,.0)},up=.10,feet={'L':(.34,.10,0),'R':(-.34,.10,0)},toes={'L':24,'R':24},**CORE)
    wide=P({'L':(.40,1.90,.0),'R':(-.40,1.90,.0)},crouch=.07,feet={'L':(.36,0,0),'R':(-.36,0,0)},**CORE)
    shut=P(arms={'L':(4,6,-10),'R':(4,6,-10)},crouch=.06,spine=6)
    hop=P({'L':(.56,1.36,.0),'R':(-.56,1.36,.0)},up=.12,feet={'L':(.20,.12,0),'R':(-.20,.12,0)},toes={'L':28,'R':28})
    keys=[]
    for i in range(6):keys+=[(6+i*20,shut),(11+i*20,hop),(16+i*20,wide),(21+i*20,hop)]
    clip('star_jumps','Star jumps',150,keys+[(130,shut),(140,P(HIPS,spine=6,head=(6,0,0)))])
    lowq=P({'L':(.14,1.12,.48),'R':(-.14,1.12,.48)},crouch=.36,fwd=-.18,spine=34,feet={'L':(.17,0,.02),'R':(-.17,0,.02)},head=(-22,0,0))
    top=P({'L':(.14,1.36,.46),'R':(-.14,1.36,.46)},feet={'L':(.17,0,.02),'R':(-.17,0,.02)},spine=3)
    clip('squats','Squats',170,[(12,top)]+[(f,(lowq,top)[i%2]) for i,f in enumerate(range(28,157,16))])
    def lunge(s):
        f={'L':(.11,0,.46),'R':(-.11,.06,-.38)} if s>0 else {'R':(-.11,0,.46),'L':(.11,.06,-.38)}
        return P(HIPS,crouch=.34,fwd=.04,spine=2,feet=f,toes={('R' if s>0 else 'L'):52})
    tall=P(HIPS,spine=1)
    clip('lunges','Lunges',160,[(10,tall),(28,lunge(1)),(40,lunge(1)),(56,tall),(74,lunge(-1)),(86,lunge(-1)),(102,tall),(118,lunge(1)),(130,lunge(1)),(146,tall)])
    down=lambda t=0:P({'L':(.12,.18+t,.16),'R':(-.12,.18+t,.16)},spine=78,crouch=.04,fwd=-.16,head=(10,0,0),lean=22)
    high=P({'L':(.16,1.96,.0),'R':(-.16,1.96,.0)},spine=-8,head=(-10,0,0))
    clip('touch_your_toes','Touch your toes',150,[(18,high),(44,down()),(52,down(.08)),(60,down(-.02)),(68,down(.08)),(76,down()),(98,high),(120,down()),(128,down(.06))])
    def run(s,b):
        f={'L':(.09,.34,.12) if s>0 else (.09,0,0),'R':(-.09,0,0) if s>0 else (-.09,.34,.12)}
        return P(arms={'L':(28,6,-84) if s>0 else (-44,6,-92),'R':(-44,6,-92) if s>0 else (28,6,-84)},up=b,spine=5,feet=f,twist=6*s,toes={('L' if s>0 else 'R'):24})
    keys=[]
    for i in range(18):keys.append((6+i*7,run((-1)**i,.03)))
    clip('jog_on_the_spot','Jog on the spot',144,keys)
    guard={'L':(.10,1.40,.26),'R':(-.12,1.36,.20)}
    def punch(s,h=1.42):
        q=dict(guard);q['L' if s>0 else 'R']=(.02*s,h,.64)
        return P(q,twist=-26*s,spine=6,crouch=.05,fwd=.04,feet={'L':(.13,0,.18),'R':(-.13,0,-.14)},head=(4,0,0))
    ready=lambda b=0:P(guard,twist=8,spine=6,crouch=.05-b,up=0,sway=b,feet={'L':(.13,0,.18),'R':(-.13,0,-.14)},head=(6,0,0))
    clip('shadow_box','Shadow boxing',160,[(10,ready()),(18,punch(1)),(24,ready()),(30,punch(1)),(36,punch(-1)),(44,ready(.03)),(52,ready(-.03)),(60,punch(1)),(66,punch(-1)),(74,ready()),
        (84,P(guard,crouch=.20,spine=16,tilt=10,sway=.08,feet={'L':(.13,0,.18),'R':(-.13,0,-.14)})),(94,P(guard,crouch=.20,spine=16,tilt=-10,sway=-.08,feet={'L':(.13,0,.18),'R':(-.13,0,-.14)})),
        (102,punch(-1,1.56)),(110,ready()),(120,P({'L':(.30,1.94,.04),'R':(-.30,1.94,.04)},spine=-8,head=(-10,0,0))),(144,P({'L':(.26,1.96,.04),'R':(-.26,1.96,.04)},spine=-8,head=(-10,16,0)))])
    def windmill(a):
        q=math.radians(a);return P({'L':(.32,1.44+.52*math.cos(q),.52*math.sin(q)),'R':(-.32,1.44-.52*math.cos(q),-.52*math.sin(q))},twist=12*math.sin(q),spine=2)
    clip('windmill_arms','Windmill the arms',136,[(12+i*6,windmill(180+i*45)) for i in range(18)])
    # Skipping. The rope is one stiff bow turning about the hands.
    hand={'L':(.34,.98,.10),'R':(-.34,.98,.10)};keys=[];spin=[at(0,0,.98,.10,180)]
    for i in range(9):
        f=10+i*13;keys+=[(f,P(hand,crouch=.05,spine=3)),(f+4,P(hand,up=.09,crouch=.02,spine=2,toes={'L':32,'R':32})),(f+8,P(hand,up=.03,crouch=.03,spine=2,toes={'L':20,'R':20}))]
        spin+=[at(f+4+k*3.25,0,.98,.10,-90*k) for k in range(4)]
    rows=[];turn=0
    for i in range(9):
        f=10+i*13
        for k in range(4):rows.append([round(f+4+k*3.25),'stage',0,.98,.10,(-90*k+180)%360-180,0,0,0,0])
    hold=lambda s:[[0,'hand_'+s,0,0,0,0,0,(-80 if s=='R' else 80),0,0]]
    clip('skip_rope','Skip',146,keys+[(134,P(HIPS,spine=5))],
        [prop('rope_loop',[at(0,0,.98,.10,170)]+rows+[at(132,0,.98,.10,150),gone(133)]),prop('rope_handle',hold('R')),prop('rope_handle',hold('L'))])
    floor=lambda p,y,**k:pose([0,y,0],0,pitch=p,legs={'L':(0,1,3,-62),'R':(0,1,3,-62)},**k)
    hands={'L':(.25,.03,.50),'R':(-.25,.03,.50)}
    up_=floor(68,.42,hands=hands,head=(-16,0,0));dn=floor(80,.24,hands=hands,head=(-20,0,0))
    kneel=P({'L':(.22,.05,.42),'R':(-.22,.05,.42)},spine=62,crouch=.50,fwd=-.16,feet={'L':(.10,.04,-.14),'R':(-.10,.04,-.14)},toes={'L':50,'R':50},head=(-20,0,0))
    clip('press_ups','Press-ups',190,[(22,kneel),(38,up_)]+[(f,(dn,up_)[i%2]) for i,f in enumerate(range(50,147,12))]+[(156,up_),(170,kneel)],personal_space={'length':.6,'radius':.6})
    prop_=floor(77,.30,hands={'L':(.17,.05,.62),'R':(-.17,.05,.62)},head=(-10,0,0))
    shake=lambda i:floor(77,.30+.006*(i%2),hands={'L':(.17,.05,.62),'R':(-.17,.05,.62)},head=(-10,0,(-1)**i*3))
    clip('plank','Hold the plank',190,[(22,kneel),(40,prop_),(90,prop_)]+[(96+i*6,shake(i)) for i in range(10)]+[(160,floor(84,.12,hands={'L':(.30,.05,.52),'R':(-.30,.05,.52)},head=(8,0,0))),(176,kneel)],personal_space={'length':.6,'radius':.6})
    sit=pose([0,.13,0],0,pitch=-6,feet={'L':(.10,0,.62),'R':(-.10,0,.62)},hands={'L':(.18,.72,.20),'R':(-.18,.72,.20)},spine=26,head=(8,0,0))
    lie=pose([0,.11,0],0,pitch=-84,feet={'L':(.10,0,.60),'R':(-.10,0,.60)},hands={'L':(.20,.18,-.66),'R':(-.20,.18,-.66)},spine=0,head=(16,0,0))
    crunch=pose([0,.12,0],0,pitch=-26,feet={'L':(.10,0,.60),'R':(-.10,0,.60)},hands={'L':(.20,.80,-.02),'R':(-.20,.80,-.02)},spine=40,head=(16,0,0))
    getdown=P({'L':(.26,.20,-.12),'R':(-.26,.20,-.12)},crouch=.58,fwd=-.18,spine=34,feet={'L':(.12,0,.24),'R':(-.12,0,.24)},head=(-6,0,0))
    clip('sit_ups','Sit-ups',210,[(22,getdown),(38,sit),(56,lie)]+[(f,(crunch,lie)[i%2]) for i,f in enumerate(range(70,161,13))]+[(176,sit),(192,getdown)],personal_space={'length':.8,'radius':.6})
    fl=lambda s:P(arms={'L':(-8,84,-112,-62),'R':(-8,84,-112,-62)},spine=-4,twist=10*s,tilt=5*s,crouch=.03,head=(0,26*s,0),feet={'L':(.16,0,.04),'R':(-.16,0,-.04)})
    clip('flex_muscles','Show off the muscles',150,[(14,fl(1)),(34,fl(1)),(50,fl(-1)),(68,fl(-1)),(86,P({'L':(-.02,.98,.26),'R':(.04,1.02,.24)},spine=16,crouch=.05,head=(-6,0,0),feet={'L':(.16,0,.06),'R':(-.16,0,-.06)})),(108,P({'L':(-.02,.98,.26),'R':(.04,1.02,.24)},spine=18,crouch=.06,head=(-8,18,0),feet={'L':(.16,0,.06),'R':(-.16,0,-.06)})),(130,P(HIPS,spine=-5,head=(-4,0,0)))])


# ------------------------------------------------------------------ the bar and the arcade
def evening():
    clip('toss_a_peanut','Catch a peanut in your mouth',150,[
        (14,P({'R':(-.10,1.18,.28)},head=(20,0,0))),(24,P({'R':(-.12,1.06,.30)},head=(10,0,0),crouch=.02)),(30,P({'R':(-.10,1.40,.32)},head=(-24,0,0))),
        (40,P({'R':(-.20,1.12,.24)},head=(-38,0,0),spine=-8)),(48,P({'R':(-.22,1.10,.22)},head=(-32,0,0),spine=-9,fwd=-.03)),(53,P({'R':(-.22,1.10,.22)},head=(-26,0,0),spine=-6)),
        (64,P({'R':(-.20,1.08,.22)},head=(4,0,0))),(74,P({'R':(-.20,1.08,.22)},head=(8,0,0))),(84,P({'R':(-.20,1.08,.22)},head=(2,0,0))),
        (98,P({'L':(.44,1.36,.20),'R':(-.44,1.36,.20)},spine=-4,head=(-4,16,0))),(122,P({'L':(.40,1.32,.22),'R':(-.40,1.32,.22)},spine=-3,head=(0,-18,0)))],
        [prop('peanut',[right(0),right(29),at(30,-.09,1.50,.36),at(35,-.06,1.86,.32),at(41,-.03,2.02,.26),at(47,-.01,1.86,.17),at(51,0,1.62,.11),gone(52)],R=[0,-.02,0,0,0,0])])
    big=P({'L':(.56,1.30,.22),'R':(-.56,1.30,.22)},spine=-2,head=(-2,0,0))
    clip('tall_story','Tell a tall story',230,[
        (12,P({'R':(-.14,1.22,.34)},head=(0,20,0),spine=3)),(24,P({'R':(-.18,1.30,.40),'L':(.16,1.10,.24)},head=(2,-14,0),spine=5)),
        (40,P({'L':(.20,1.16,.34),'R':(-.20,1.16,.34)},head=(4,0,0),spine=4)),(54,P({'L':(.34,1.20,.32),'R':(-.34,1.20,.32)},head=(2,18,0))),(68,P({'L':(.46,1.24,.28),'R':(-.46,1.24,.28)},head=(0,-18,0))),(82,big),(100,big),
        (116,P({'L':(.10,1.30,.30),'R':(-.10,1.44,.34)},spine=10,crouch=.06,head=(-4,0,0),tilt=4)),(126,P({'L':(.12,1.10,.22),'R':(-.16,1.26,.10)},spine=-10,fwd=-.04,head=(-10,0,0),tilt=6)),
        (136,P({'L':(.10,1.30,.30),'R':(-.10,1.46,.34)},spine=12,crouch=.06,head=(-4,0,0),tilt=-4)),(146,P({'L':(.12,1.10,.22),'R':(-.16,1.26,.10)},spine=-12,fwd=-.05,head=(-12,0,0),tilt=-4)),
        (162,P({'L':(.44,1.52,.14),'R':(-.44,1.52,.14)},spine=-6,head=(-8,0,0))),(184,P({'L':(.36,1.18,.26),'R':(-.36,1.18,.26)},head=(4,22,0),spine=0)),(206,P({'L':(.30,1.16,.26),'R':(-.30,1.16,.26)},head=(2,-20,6)))])
    ha=lambda i:P({'L':(.06,1.12,.18),'R':(-.12,1.02,.16)},spine=14+6*(i%2),crouch=.03+.02*(i%2),head=(6-8*(i%2),0,4))
    clip('belly_laugh','Laugh till it hurts',132,[(10,P({'L':(.20,1.16,.18),'R':(-.20,1.16,.18)},spine=-10,head=(-22,0,0))),(18,P({'L':(.16,1.14,.18),'R':(-.18,1.14,.18)},spine=-7,head=(-16,0,0))),(26,P({'L':(.16,1.14,.18),'R':(-.18,1.14,.18)},spine=-11,head=(-24,0,0)))]+[(38+i*6,ha(i)) for i in range(8)]+
        [(92,P({'L':(.12,.62,.16),'R':(-.12,.62,.16)},spine=42,crouch=.08,head=(2,0,0))),(100,P({'L':(.12,.62,.16),'R':(-.12,.74,.16)},spine=40,crouch=.07,head=(-4,0,0))),(108,P({'L':(.12,.62,.16),'R':(-.12,.60,.16)},spine=42,crouch=.08,head=(2,0,0))),(120,P(tips={'R':(-.03,1.585,.11,55)},head=(4,0,0)))])
    clip('smarten_up','Smarten yourself up',146,[
        (14,P(tips={'L':(.05,1.42,.10),'R':(-.05,1.42,.10)},head=(8,0,0),chest=-3)),(26,P(tips={'L':(.08,1.38,.11),'R':(-.08,1.38,.11)},head=(4,8,0),chest=-5)),(38,P({'L':(.14,1.06,.14),'R':(-.14,1.06,.14)},head=(22,0,0))),
        (56,P({'L':(.20,1.02,.04)},tips={'R':(-.05,1.70,.06,66)},head=(4,14,0))),(68,P({'L':(.20,1.02,.04)},tips={'R':(-.08,1.62,-.09,72)},head=(0,18,-4))),(82,P({'L':(.20,1.02,.04)},tips={'R':(-.05,1.70,.05,66)},head=(4,12,0))),(94,P({'L':(.20,1.02,.04)},tips={'R':(-.08,1.62,-.09,72)},head=(0,18,-4))),
        (108,P(tips={'R':(-.05,1.50,.115)},head=(-14,0,0))),(116,P(tips={'R':(.05,1.50,.115)},head=(-14,-8,0))),(130,P(HIPS,spine=-5,head=(-4,-10,0)))])
    def sway(i):
        s=(-1)**i;return P(arms={'L':(-24,10,-70),'R':(-24,10,-70)},sway=.04*s,tilt=5*s,twist=6*s,crouch=.02,feet={('R' if s>0 else 'L'):(-.10*s,.045,.05)},toes={('R' if s>0 else 'L'):-14},head=(4,0,-5*s))
    clip('tap_along','Tap along to the music',176,[(10+i*12,sway(i)) for i in range(13)])
    clip('crack_knuckles','Crack your knuckles',92,[(14,P({'L':(.04,1.24,.26),'R':(-.04,1.24,.26)},head=(16,0,0))),(26,P({'L':(.05,1.30,.50),'R':(-.05,1.30,.50)},head=(8,0,0),spine=2)),(32,P({'L':(.06,1.32,.53),'R':(-.06,1.32,.53)},head=(4,0,0),spine=1)),(46,P(head=(0,0,24),arms=REST)),(58,P(head=(0,0,-24),arms=REST)),(74,P({'L':(.24,1.10,.24),'R':(-.24,1.10,.24)},spine=4,crouch=.02,head=(4,0,0)))])
    clip('fist_pump','Get in!',86,[(10,P({'R':(-.20,1.30,.20),'L':(.24,1.06,.18)},crouch=.08,spine=12,head=(8,0,0))),(18,P({'R':(-.20,1.92,.06),'L':(.26,1.06,.16)},up=.08,spine=-8,head=(-14,0,0),toes={'L':26,'R':26})),(26,P({'R':(-.16,1.34,.24),'L':(.26,1.04,.16)},crouch=.08,spine=12,head=(6,0,0))),(34,P({'R':(-.20,1.24,.22),'L':(.20,1.24,.22)},crouch=.04,spine=8,head=(2,0,0))),(42,P({'R':(-.20,1.10,.18),'L':(.20,1.10,.18)},crouch=.08,spine=12,head=(4,0,0))),(54,P({'R':(-.20,1.24,.22),'L':(.20,1.24,.22)},spine=-2,head=(-8,0,0))),(70,P(HIPS,spine=-4))])
    clip('sulk','Take it badly',132,[(14,P(tips={'L':(.09,1.64,.04,70),'R':(-.09,1.64,.04,70)},spine=8,head=(14,0,0))),(34,P(tips={'L':(.09,1.58,.12,70),'R':(-.09,1.58,.12,70)},spine=16,crouch=.04,head=(18,0,0))),(52,P(arms={'L':(6,2,-4),'R':(6,2,-4)},spine=18,head=(26,0,0))),
        (64,P(arms={'L':(6,6,-10),'R':(6,6,-10)},spine=12,sway=.06,feet={'R':(-.10,.06,-.20)},toes={'R':30},head=(26,0,0))),(70,P(arms={'L':(6,6,-10),'R':(-6,6,-10)},spine=10,sway=.06,feet={'R':(-.10,.06,.30)},toes={'R':-10},head=(24,0,0))),
        (88,P(tips={'L':(-.17,1.20,.15,24),'R':(.17,1.25,.17,24)},spine=4,head=(8,-26,0))),(114,P(tips={'L':(-.17,1.20,.15,24),'R':(.17,1.25,.17,24)},spine=5,head=(12,-34,0)))])
    tip=lambda i:P({'L':(.08,1.14,.28),'R':(-.03+.012*(i%2),1.25,.29)},head=(28,0,0),spine=5)
    clip('count_your_coins','Count your change',140,[(14,tip(0))]+[(24+i*8,tip(i)) for i in range(9)]+[(102,P({'L':(.08,1.14,.28),'R':(-.10,1.20,.28)},head=(-14,0,8))),(122,P({'L':(.14,1.08,.24)},head=(6,0,0)))],
        [prop('coin_cup',[left(0),left(139)],L=[0,.045,0,0,0,0]),prop('arcade_coin',[gone(0),gone(22),right(23),right(100),gone(101)])])
    clip('blow_on_your_hands','Blow on your hands for luck',84,[(14,P({'L':(.05,1.46,.20),'R':(-.05,1.46,.20)},head=(8,0,0),spine=3)),(26,P({'L':(.05,1.47,.19),'R':(-.05,1.47,.19)},head=(4,0,0),spine=1)),(38,P({'L':(.05,1.24,.28),'R':(-.05,1.24,.28)},head=(10,0,0)))]+[(44+i*5,P({'L':(.05,1.24+.02*(i%2),.28+.03*(i%2)),'R':(-.05,1.24-.02*(i%2),.31-.03*(i%2))},head=(8,0,0),crouch=.02)) for i in range(5)])


# ------------------------------------------------------------------ games
def games():
    # The racket's face is up when its handle points back at them.
    flat=lambda y:P({'R':(-.16,y,.26),'L':(.30,1.16,.12)},head=(18 if y<1.1 else 8,0,0),crouch=.04,spine=4)
    keys=[];ball=[];n=7
    for i in range(n):
        f=16+i*16;keys+=[(f,flat(1.07)),(f+3,flat(1.13)),(f+9,flat(1.05))];ball+=[at(f,-.14,1.105,.60),at(f+4,-.13,1.42,.60),at(f+8,-.13,1.56,.61),at(f+12,-.14,1.42,.60)]
    f=16+n*16
    clip('keep_the_ball_up','Keep the ball up',154,keys+[(f,flat(1.07)),(f+8,P({'R':(-.20,1.0,.20),'L':(-.02,1.20,.40)},head=(14,0,0)))],
        [prop('tennis_racket',[at(0,-.17,.98,.44,0,180,0,1,0),at(16,-.15,1.07,.50,0,180,0,1,0)]+[at(16+i*16+k,-.15,1.07+d,.50,-2 if d else 0,180,0,1,0) for i in range(n) for k,d in ((3,.05),(9,-.01))]+[at(f+2,-.15,1.07,.50,0,180,0,1,0),at(153,-.17,.98,.44,0,180,0,1,0)],R=[0,.012,.24,90,0,0]),
         prop('tennis_ball',[left(0)]+[left(8),at(12,-.13,1.40,.55)]+ball+[at(f,-.14,1.105,.60),at(f+4,-.09,1.38,.52),left(f+8),left(153)],L=[0,-.02,0,0,0,0])])
    clip('twirl_the_racket','Twirl the racket',92,[(12,P({'R':(-.10,1.20,.34),'L':(.12,1.10,.30)},head=(14,0,0),crouch=.05,spine=8,feet={'L':(.17,0,0),'R':(-.17,0,0)})),(30,P({'R':(-.10,1.18,.34),'L':(.14,1.06,.30)},sway=.05,head=(4,0,0),crouch=.07,spine=8,feet={'L':(.17,0,0),'R':(-.17,0,0)})),(48,P({'R':(-.10,1.18,.34),'L':(.14,1.06,.30)},sway=-.05,head=(4,0,0),crouch=.07,spine=8,feet={'L':(.17,0,0),'R':(-.17,0,0)})),(66,P({'R':(-.10,1.18,.34),'L':(.14,1.06,.30)},sway=.05,head=(4,0,0),crouch=.07,spine=8,feet={'L':(.17,0,0),'R':(-.17,0,0)})),(80,P({'R':(-.16,1.06,.26)}))],
        [prop('tennis_racket',[at(0,-.17,.98,.40,30,180,0,1,0),at(12,-.09,1.26,.46,-40,180,0,1,0),at(20,-.09,1.26,.46,-40,180,120,1,0),at(28,-.09,1.26,.46,-40,180,240,1,0),at(36,-.09,1.26,.46,-40,180,359,1,0),at(37,-.09,1.26,.46,-40,180,0,1,0),at(66,-.09,1.26,.46,-40,180,0,1,0),at(91,-.17,.98,.40,30,180,0,1,0)],R=[0,.012,.24,90,0,0])])
    putter=dict(R=[0,.86,0,180,0,0],L=[0,.76,0,180,0,0])
    crouch=P({'R':(-.02,.78,.34),'L':(.12,.60,.10)},crouch=.46,fwd=-.10,spine=18,feet={'L':(.13,0,.14),'R':(-.12,.05,-.16)},toes={'R':46},head=(-6,0,0))
    clip('line_up_a_putt','Line up a putt',156,[(14,P({'R':(-.06,1.02,.30)},head=(16,0,0))),(40,crouch),(62,crouch),(82,P({'R':(-.02,.80,.36),'L':(.12,.60,.10)},crouch=.46,fwd=-.10,spine=16,tilt=6,feet={'L':(.13,0,.14),'R':(-.12,.05,-.16)},toes={'R':46},head=(-6,0,-12))),(104,crouch),(132,P({'R':(-.06,1.02,.30)},head=(12,0,0),spine=4))],
        [prop('golf_putter',[at(0,-.16,.0,.30,0,0,0,1,0),at(14,-.06,.10,.34,0,0,0,1,0),at(40,-.01,.0,.40,0,0,0,1,0),at(62,0,.0,.40,0,0,0,1,0),at(82,.02,.0,.42,0,0,4,1,0),at(104,-.01,.0,.40,0,0,0,1,0),at(132,-.06,.10,.34,0,0,0,1,0),at(155,-.16,.0,.30,0,0,0,1,0)],R=[0,.80,0,0,0,0])])
    lean=P({'R':(-.20,.96,.22),'L':(.21,1.0,-.02)},sway=-.05,tilt=6,feet={'L':(.02,.03,.10)},toes={'L':30},head=(0,-20,0),spine=2)
    clip('lean_on_your_putter','Lean on your putter',132,[(18,lean),(60,P({'R':(-.20,.96,.22),'L':(.21,1.0,-.02)},sway=-.05,tilt=6,feet={'L':(.02,.03,.10)},toes={'L':30},head=(-4,24,0),spine=1)),(104,lean)],
        [prop('golf_putter',[at(0,-.20,.0,.24,0,0,0,1,0),at(18,-.20,.0,.26,0,0,3,1,0),at(131,-.20,.0,.24,0,0,0,1,0)],R=[0,.93,0,90,0,0])])
    jot=lambda i:P({'L':(.08,1.18,.28),'R':(-.03+.014*(i%2),1.26-.004*i,.29)},head=(28,0,0),spine=5)
    clip('fill_in_the_score','Fill in the score card',150,[(14,jot(0))]+[(22+i*6,jot(i)) for i in range(6)]+[(66,P({'L':(.08,1.18,.28)},tips={'R':(-.03,1.49,.14)},head=(-6,16,8))),(84,P({'L':(.08,1.18,.28)},tips={'R':(-.03,1.49,.14)},head=(-10,-14,-6)))]+[(98+i*6,jot(i)) for i in range(4)]+[(132,P({'L':(.12,1.12,.24)},head=(2,0,0)))],
        [prop('hand_card',[at(0,.07,.98,.24,-30,0,0,0,1),at(14,.03,1.19,.33,-34,180,0,0,1),at(120,.03,1.19,.33,-34,180,0,0,1),at(149,.07,.98,.24,-30,180,0,0,1)],state='Filled in',L=[-.045,.03,0,0,180,0]),
         prop('pencil',[right(0,0,0,0,30,0,20),right(149,0,0,0,30,0,20)],R=[0,.045,0,0,0,0])])
    clip('head_in_hands','So close',116,[(12,P(tips={'L':(.09,1.68,-.01,74),'R':(-.09,1.68,-.01,74)},spine=-8,head=(-14,0,0))),(30,P(tips={'L':(.09,1.68,.0,74),'R':(-.09,1.68,.0,74)},spine=-6,head=(-12,0,0),twist=10)),(54,P(tips={'L':(.08,1.06,.36,60),'R':(-.08,1.06,.36,60)},crouch=.46,fwd=-.10,spine=40,feet={'L':(.13,0,.12),'R':(-.13,0,.02)},head=(14,0,0))),(84,P(tips={'L':(.08,1.04,.38,60),'R':(-.08,1.04,.38,60)},crouch=.46,fwd=-.10,spine=42,feet={'L':(.13,0,.12),'R':(-.13,0,.02)},head=(18,0,0)))])
    aim=lambda z,**k:P({'R':(-.16,1.52,z),'L':(.24,1.10,.20)},twist=-10,head=(0,8,0),feet={'L':(.11,0,.18),'R':(-.11,0,-.12)},**k)
    clip('practise_the_throw','Practise the throw',108,[(12,aim(.16)),(22,aim(.02,spine=-3)),(28,aim(.50,spine=5)),(40,aim(.14)),(50,aim(.0,spine=-4)),(56,aim(.52,spine=6)),(70,aim(.12)),(80,P({'R':(-.10,1.46,.20)},head=(0,0,6)))])
    TREAT('candyfloss',.22,220,((34,.0),(92,-.03),(150,.03)),[0,.07,0,0,0,0],'Eat candyfloss','eat_candyfloss')
    clip('win_a_teddy','Win a teddy',140,[(12,P({'L':(.16,1.30,.36),'R':(-.16,1.30,.36)},head=(0,0,0),spine=2)),(26,P({'L':(.13,1.44,.34),'R':(-.13,1.44,.34)},spine=-4,head=(-10,0,0))),(40,P({'L':(.13,1.80,.18),'R':(-.13,1.80,.18)},spine=-10,head=(-22,0,0),up=.03,toes={'L':18,'R':18})),(54,P({'L':(.13,1.80,.18),'R':(-.13,1.80,.18)},spine=-10,twist=16,head=(-22,0,0))),(66,P({'L':(.13,1.80,.18),'R':(-.13,1.80,.18)},spine=-10,twist=-16,head=(-22,0,0))),(88,P({'L':(-.06,1.24,.22),'R':(.06,1.32,.22)},spine=4,head=(14,0,10))),(110,P({'L':(-.06,1.24,.22),'R':(.06,1.32,.22)},spine=4,sway=.03,head=(14,0,-10)))],
        [prop('prize_teddy',[at(0,0,1.0,.30,0,180,0,1,1),at(12,0,1.16,.36,0,180,0,1,1),at(26,0,1.30,.34,0,180,0,1,1),at(40,0,1.66,.18,-10,180,0,1,1),at(54,.10,1.66,.18,-10,190,0,1,1),at(66,-.10,1.66,.18,-10,170,0,1,1),at(88,0,1.14,.23,0,0,0,1,1),at(110,.02,1.14,.23,0,0,0,1,1),at(139,0,1.0,.28,0,0,0,1,1)],R=[-.11,.13,0,0,0,-90],L=[.11,.13,0,0,0,90])])


# ------------------------------------------------------------------ dinner and shopping
def dinner():
    clip('pat_your_stomach','Pat a full stomach',118,[(14,P(tips={'L':(.04,1.10,.15),'R':(-.04,1.06,.15)},spine=-7,head=(-4,0,0)))]+[(22+i*7,P(tips={'L':(.04,1.10,.19-.05*(i%2)),'R':(-.04,1.06,.14+.05*(i%2))},spine=-7,head=(10,0,0))) for i in range(6)]+[(74,P(tips={'L':(.03,1.08,.14),'R':(-.01,1.50,.12)},spine=2,head=(8,0,0),chest=4)),(84,P(tips={'L':(.03,1.08,.14),'R':(-.01,1.50,.12)},spine=0,head=(2,0,0))),(100,P(tips={'L':(.03,1.10,.14)},spine=-6,head=(-6,12,0)))])
    read=lambda y,p=22:P({'L':(.14,1.20,.30),'R':(-.14,1.20,.30)},head=(p,y,0),spine=3)
    clip('read_the_menu','Study the menu',176,[(16,read(0)),(40,read(9)),(62,read(-9,26)),(84,read(6,28)),(104,P({'L':(.14,1.22,.30)},tips={'R':(-.02,1.475,.125)},head=(6,-14,6),spine=0)),(128,read(-6,26)),(150,P({'L':(.14,1.14,.28),'R':(-.14,1.14,.28)},head=(-4,0,0)))],
        [prop('hand_card',[at(0,0,1.0,.24,-20,180,0,0,1),at(16,0,1.12,.34,-26,180,0,1,1),at(94,0,1.12,.34,-26,180,0,1,1),at(104,.02,1.12,.34,-26,180,0,0,1),at(124,0,1.12,.34,-26,180,0,1,1),at(150,0,1.06,.32,-20,180,0,1,1),at(175,0,1.0,.24,-20,180,0,0,1)],variant='Menu',R=[.115,.05,0,0,180,0],L=[-.115,.05,0,0,180,0])])
    clip('weigh_it_up','Weigh it up',124,[(14,P({'L':(.26,1.16,.32),'R':(-.26,1.16,.32)},head=(16,0,0))),(30,P({'L':(.26,1.26,.32),'R':(-.26,1.06,.32)},head=(14,22,0),tilt=-3)),(46,P({'L':(.26,1.06,.32),'R':(-.26,1.26,.32)},head=(14,-22,0),tilt=3)),(62,P({'L':(.26,1.24,.32),'R':(-.26,1.08,.32)},head=(14,22,0),tilt=-3)),(80,P(tips={'R':(-.02,1.475,.125),'L':(-.10,1.20,.19,24)},head=(4,0,8))),(104,P(tips={'R':(-.02,1.475,.125),'L':(-.10,1.20,.19,24)},head=(0,-12,-4)))])
    clip('peer_in','Have a closer look',112,[(18,P({'L':(.10,.92,-.14),'R':(-.10,.92,-.14)},spine=30,fwd=-.06,head=(-6,0,0))),(38,P({'L':(.10,.92,-.14),'R':(-.10,.92,-.14)},spine=34,fwd=-.07,head=(-8,20,8))),(58,P({'L':(.10,.92,-.14),'R':(-.10,.92,-.14)},spine=34,fwd=-.07,head=(-8,-20,-8))),(76,P({'R':(-.14,1.18,.46),'L':(.10,.92,-.14)},spine=26,fwd=-.05,head=(-4,0,0))),(94,P(tips={'R':(-.02,1.475,.125)},head=(4,0,6)))])
    clip('test_the_water','Test the water',112,[(20,P({'R':(-.12,.34,.40),'L':(.14,.62,.14)},spine=48,crouch=.36,fwd=-.10,feet={'L':(.12,0,.12),'R':(-.12,0,-.06)},head=(-4,0,0))),(30,P({'R':(-.02,.32,.44),'L':(.14,.62,.14)},spine=48,crouch=.36,fwd=-.10,feet={'L':(.12,0,.12),'R':(-.12,0,-.06)},head=(-2,0,0))),(40,P({'R':(-.18,.32,.42),'L':(.14,.62,.14)},spine=48,crouch=.36,fwd=-.10,feet={'L':(.12,0,.12),'R':(-.12,0,-.06)},head=(-2,0,0))),(50,P({'R':(-.04,.33,.44),'L':(.14,.62,.14)},spine=48,crouch=.36,fwd=-.10,feet={'L':(.12,0,.12),'R':(-.12,0,-.06)},head=(-2,0,0))),(74,P({'R':(-.18,1.12,.28)},head=(14,0,0))),(80,P({'R':(-.22,1.16,.24)},head=(10,0,0))),(86,P({'R':(-.18,1.12,.28)},head=(10,0,0))),(98,P(HIPS,head=(0,0,6)))])

def windows():
    """Both sides of it at once. The game swings the window as the hands go out, .55 seconds in."""
    on=P({'L':(.10,1.20,.40),'R':(-.10,1.20,.40)},head=(4,0,0),spine=5);out=P({'L':(.40,1.24,.50),'R':(-.40,1.24,.50)},spine=16,fwd=.05,head=(-4,0,0))
    clip('open_window','Open a window',64,[(10,on),(13,on),(24,out),(34,P({'L':(.40,1.22,.44),'R':(-.40,1.22,.44)},spine=8,chest=-6,head=(-10,0,0))),(48,P(HIPS,spine=-6,chest=-4,head=(-8,0,0)))])
    clip('shut_window','Shut a window',56,[(10,out),(13,out),(25,on),(31,P({'L':(.06,1.12,.38),'R':(-.06,1.18,.38)},head=(12,0,0),spine=6)),(40,P({'L':(.06,1.12,.38),'R':(-.06,1.10,.38)},head=(12,0,0),spine=6))])

def road():
    """Out of the way of something on wheels. The game moves them sideways during the leap."""
    floor=lambda p,y,hands,**k:pose([0,y,0],0,pitch=p,legs={'L':(0,3,k.pop('kl',8),-50),'R':(0,3,k.pop('kr',18),-50)},hands=hands,**k)
    out={'L':(.24,.05,.92),'R':(-.24,.05,.92)};under={'L':(.27,.04,.50),'R':(-.27,.04,.50)}
    kneel=P({'L':(.22,.05,.42),'R':(-.22,.05,.42)},spine=62,crouch=.50,fwd=-.16,feet={'L':(.10,.04,-.14),'R':(-.10,.04,-.14)},toes={'L':50,'R':50},head=(-20,0,0))
    fist=lambda i:P({'R':(-.26,1.62+.10*(i%2),.30),'L':(.21,1.0,-.02)},spine=4,head=(-4,-40,0),twist=-18,feet={'L':(.13,0,.03),'R':(-.12,0,-.04)})
    dust=lambda i:P({'L':(.13,.80-.10*(i%2),.16),'R':(-.13,.70+.10*(i%2),.16)},spine=26,head=(12,0,0))
    clip('dive_aside','Dive out of the way',150,[
        (4,P({'L':(.22,1.0,-.20),'R':(-.22,1.0,-.20)},crouch=.20,spine=26,head=(-10,0,0))),
        (9,floor(52,.66,{'L':(.22,1.02,.70),'R':(-.22,1.02,.70)},head=(-20,0,0))),
        (14,floor(78,.44,{'L':(.24,.30,.92),'R':(-.24,.30,.92)},head=(-18,0,0),kl=20,kr=40)),
        (19,floor(88,.17,out,head=(-10,30,0),kl=24,kr=50)),(26,floor(89,.15,out,head=(4,50,0))),(48,floor(89,.15,out,head=(4,50,0))),
        (58,floor(80,.24,under,head=(-14,0,0))),(70,kneel),(84,P({'L':(.18,.70,.16),'R':(-.18,.70,.16)},crouch=.20,spine=28,head=(0,-20,0)))]
        +[(94+i*5,fist(i)) for i in range(5)]+[(124+i*6,dust(i)) for i in range(3)],personal_space={'length':.8,'radius':.5})

if __name__=='__main__':
    windows();road();changing();anywhere();beach();garden();exercise();evening();games();dinner()
    print(len(DONE),'clips')
