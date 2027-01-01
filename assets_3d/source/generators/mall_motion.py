"""How to spend a Saturday at a shopping centre: trying things on, choosing a film and not agreeing,
being sprayed, telephoning, sitting in the dark. Then security, the usherette, the chicken and the rest.

Needs the kits from mall.py, mall_props.py and pet_shop.py. Clips for one person are in
animations/default/prop. What guests do at things is in animations/default/object, and what staff do at
them in animations/shop_service and bar_service.
"""
import json
import math
from pose_kit import HIP,ROOT,edge,node,pose,stand,write
from pastime_motion import HIPS,P,at,clip,gone,left,prop,right
from pastime_scenes import H,QUIET,Scene,fixed,quiet,upper
from shop_motion import FORMAT,HERE,START,act,clothes,fixture,loop,me,try_on
from party_motion import BEHIND
from outdoor_motion import beach_kitchen

OBJ='animations/default/object/'
def read(n,style='default'):return json.loads((ROOT/('animations/%s/object/%s.caj'%(style,n))).read_text())
STANDING={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(3,5,0),spine=1))],96)}
def thing(asset,z,actions,slots=None,**extra):
    """People stand z metres in front of it, or at slots."""
    write(OBJ+asset+'.caj',dict(format=FORMAT,asset=asset,roles=['guest'],slots=slots or {'front':{'guest':[0,0,z,180]}},occupancy='single',start='standing',variants={},nodes=STANDING,actions=actions,**extra))


# ------------------------------------------------------------------ one person
def out_and_about():
    face=lambda i:P(tips={'R':(-.01,1.60,.135,40)},head=(2+4*(i%2),0,0));tub=lambda f:at(f,.13,1.08,.24,0,0,0,0,1)
    hold={'L':(.13,1.14,.20)}
    clip('eat_popcorn','Eat popcorn',190,[(14,P(hold,head=(8,0,0)))]+[r for i in range(5) for r in ((24+i*28,P({**hold,'R':(.04,1.24,.24)},head=(14,6,0))),(36+i*28,P(hold,tips={'R':(-.01,1.60,.14,44)},head=(-2,0,0))),(44+i*28,P({**hold,'R':(-.14,1.20,.24)},head=(2,10*(-1)**i,3*(-1)**i))))]+[(176,P(hold,head=(6,0,0)))],[prop('popcorn_tub',[at(0,.20,.90,.12,0,0,0,0,1),tub(12),tub(176),at(189,.20,.90,.12,0,0,0,0,1)],variant='Bucket',L=[.075,.075,0,0,0,-70])])
    # A wish, over the shoulder. It is not to be told to anybody.
    clip('toss_a_coin','Toss a coin in',150,[(16,P({'R':(-.05,1.22,.22),'L':(.05,1.20,.22)},head=(16,0,0))),(34,P({'R':(-.04,1.30,.17),'L':(.04,1.30,.17)},head=(6,0,0))),(54,P({'R':(-.04,1.32,.16),'L':(.04,1.32,.16)},head=(4,0,0))),(68,P({'R':(-.24,1.04,.10)},spine=6)),(76,P({'R':(-.18,1.60,.34)},spine=-4,head=(-8,0,0))),(90,P({'R':(-.16,1.44,.40)},head=(4,0,0),spine=5,fwd=.03)),(110,P({'R':(-.05,1.16,.18),'L':(.05,1.14,.18)},spine=10,head=(16,0,0),fwd=.03)),(130,P(HIPS,head=(-4,0,0)))],
        [prop('arcade_coin',[gone(0),right(14),right(74),at(80,-.16,1.86,.60,90),at(88,-.14,2.02,1.05,300),at(98,-.12,1.50,1.60,560),gone(104)],R=[0,-.10,.02,0,0,0])])
    clip('tap_the_glass','Tap on the glass',156,[(18,P(HIPS,spine=14,head=(4,0,0),fwd=.02)),(34,P({'L':(.16,.84,.20)},tips={'R':(-.05,1.34,.50,30)},spine=20,head=(-4,0,0),fwd=.03))]+[(42+i*7,P({'L':(.16,.84,.20)},tips={'R':(-.05,1.34,.53 if i%2 else .47,30)},spine=20,head=(-4,0,3*(-1)**i),fwd=.03)) for i in range(5)]+[(86,P({'L':(.16,.84,.20),'R':(-.16,.84,.20)},spine=26,head=(-10,0,8),fwd=.05)),(110,P({'L':(.16,.84,.20),'R':(-.16,.84,.20)},spine=26,head=(-10,0,-8),fwd=.05)),(122,P({'L':(.10,1.30,.26),'R':(-.10,1.30,.26)},spine=-8,head=(-6,0,0),fwd=-.05)),(140,P(HIPS,head=(0,20,0)))])
    chew=lambda f,k,y=0:P(HIPS,head=(k,y,0))
    clip('blow_a_bubble','Blow a bubble',150,[(10,chew(0,2)),(20,chew(0,-1)),(30,chew(0,2,14)),(40,chew(0,-1,14)),(52,chew(0,-6)),(80,chew(0,-10)),(96,chew(0,-10)),(100,P({'R':(-.14,1.44,.22),'L':(.14,1.44,.22)},head=(8,0,0),spine=-4)),(116,P(tips={'R':(-.03,1.61,.13,50)},head=(6,0,0))),(132,chew(0,2,-16))],
        [prop('bubblegum',[gone(0),gone(51)]+[[f,'mouth',0,-.012,.006+k*.050,0,0,0,0,0] for f,k in ((52,-.7),(66,0),(82,.7),(99,1))]+[gone(100)])])
    strip=lambda f,x=-.02,y=1.28,z=.30:at(f,x,y,z,-64,0,0,1,1)
    clip('look_at_your_photos','See how they came out',180,[(16,P({'R':(-.09,1.18,.27),'L':(.06,1.18,.27)},head=(14,0,0))),(40,P({'R':(-.09,1.20,.27),'L':(.06,1.20,.27)},head=(16,0,5))),(64,P({'R':(-.09,1.28,.24),'L':(.06,1.28,.24)},head=(10,0,-5),spine=-3)),(84,P({'R':(-.09,1.28,.24),'L':(.06,1.28,.24)},head=(8,0,0),spine=-5)),(104,P({'R':(-.09,1.06,.27)},tips={'L':(.05,1.68,.12,40)},head=(18,0,0))),(128,P({'R':(-.09,1.06,.27)},tips={'L':(.05,1.68,.12,40)},head=(20,0,6))),(150,P({'R':(-.14,1.10,.24),'L':(.10,1.10,.24)},head=(4,30,0)))],
        [prop('photo_strip',[at(0,-.16,.98,.18,-30,0,0,1,0),strip(16,y=1.24),strip(40,y=1.26),strip(64,y=1.34,z=.27),strip(84,y=1.34,z=.27),at(104,-.07,1.13,.29,-60,0,0,1,0),at(128,-.07,1.13,.29,-60,0,0,1,0),at(179,-.16,.98,.18,-30,0,0,1,0)],R=[-.016,.0,-.05,60,0,0],L=[.016,0,-.05,60,0,0])])
    bags={'L':(.27,.92,.04),'R':(-.27,.92,.04)}
    clip('feet_are_killing_you','Your feet are killing you',160,[(16,P(bags,head=(10,0,0),spine=8)),(34,P({'R':(-.22,1.00,.02)},feet={'L':(.10,.20,-.16)},toes={'L':60},head=(8,16,0),tilt=-4,sway=-.05)),(52,P({'R':(-.22,1.00,.02),'L':(.13,.62,-.14)},feet={'L':(.10,.34,-.20)},toes={'L':70},head=(22,26,0),tilt=6,sway=-.07,spine=12)),(72,P({'R':(-.22,1.00,.02),'L':(.13,.60,-.14)},feet={'L':(.10,.34,-.20)},toes={'L':64},head=(24,26,0),tilt=6,sway=-.07,spine=12)),(92,P(HIPS,head=(-10,0,0),spine=-8)),(112,P({'R':(-.05,1.02,-.16),'L':(.05,1.02,-.16)},spine=-12,head=(-16,0,0),fwd=.04)),(136,P(HIPS,head=(4,-10,0)))])
    bag=lambda y:{'L':(.20,y,.24),'R':(-.20,y,.24)}
    clip('show_what_you_bought','Show what you bought',150,[(14,P({'R':(-.26,.96,.10)},head=(10,-12,0))),(34,P({'R':(-.14,1.42,.34),'L':(.10,1.36,.34)},head=(-2,0,0),spine=-3)),(54,P({'R':(-.14,1.44,.36),'L':(.10,1.38,.36)},head=(-2,0,8),spine=-4,twist=10)),(74,P({'R':(-.14,1.44,.36),'L':(.10,1.38,.36)},head=(-2,0,-8),spine=-4,twist=-10)),(92,P({'R':(-.24,1.00,.12),'L':(.30,1.20,.26)},head=(-4,0,0))),(112,P({'R':(-.24,1.00,.12),'L':(.34,1.24,.26)},head=(4,0,6))),(130,P({'R':(-.25,.98,.06)}))],
        [prop('gift_bag',[at(0,-.26,.34,.05,0,90,0,1,0),at(14,-.26,.38,.12,0,90,0,1,0),at(34,-.12,.82,.38,0,90,0,1,0),at(54,-.12,.84,.40,0,100,0,1,0),at(74,-.12,.84,.40,0,80,0,1,0),at(92,-.24,.42,.13,0,90,0,1,0),at(149,-.26,.34,.05,0,90,0,1,0)],R=[0,.43,0,20,-90,0])])

def on_duty():
    belt=lambda **k:P(tips={'L':(.15,1.02,.13,44),'R':(-.15,1.02,.13,44)},**k)
    clip('thumbs_in_belt','Be security',170,[(16,belt(spine=-5,head=(-4,0,0))),(36,belt(spine=-6,head=(-6,34,0))),(56,belt(spine=-6,head=(-6,36,0))),(70,belt(spine=-6,head=(-6,-34,0),toes={'L':16,'R':16},up=.02)),(90,belt(spine=-6,head=(-6,-36,0))),(104,belt(spine=-7,head=(-8,0,0),up=.035,toes={'L':24,'R':24})),(116,belt(spine=-4,head=(-2,0,0))),(128,belt(spine=-7,head=(-8,0,0),up=.035,toes={'L':24,'R':24})),(142,belt(spine=-5,head=(-4,0,0)))])
    ear=lambda f:[f,'mouth',-.060,-.055,.090,8,0,-10,1,0]
    say=lambda y=0,x=0:P({'R':(-.11,1.47,.20),'L':(.21,1.0,-.02)},head=(4+x,y,-4))
    clip('radio_in','Report in',190,[(14,P({'R':(-.20,1.04,.14)},head=(14,-14,0))),(32,say()),(52,say(16,-3)),(70,say(-8)),(86,P({'R':(-.20,1.52,.16),'L':(.21,1.0,-.02)},head=(0,0,8))),(112,P({'R':(-.20,1.52,.16),'L':(.21,1.0,-.02)},head=(-2,-22,8))),(128,say(0,-4)),(146,say(6,2)),(168,P({'R':(-.20,1.04,.14)},head=(8,0,0)))],
        [prop('walkie_talkie',[at(0,-.20,.92,.12,0,180,0,1,0),at(14,-.20,.98,.16,0,180,0,1,0),ear(32),ear(72),[86,'mouth',-.115,-.03,.030,0,70,0,1,0],[112,'mouth',-.115,-.03,.030,0,70,0,1,0],ear(128),ear(148),at(168,-.20,.98,.16,0,180,0,1,0),at(189,-.20,.92,.12,0,180,0,1,0)],R=[0,.055,-.02,0,90,0])])
    beam=lambda f,y=0,x=0:at(f,-.16,1.30,.34,x,y,0,1,0)
    sweep=lambda y,x=0,**k:P({'R':(-.20,1.32,.22),'L':(.21,1.0,-.02)},head=(x+2,y*.8,0),twist=y*.35,**k)
    clip('torch_about','Shine a torch about',180,[(16,sweep(0)),(40,sweep(34,6)),(62,sweep(36,10,spine=5)),(84,sweep(-10,4)),(108,sweep(-36,8,spine=5)),(130,sweep(-34,-4)),(156,sweep(0))],
        [prop('big_torch',[at(0,-.24,.94,.10,40,0,0,1,0),beam(16),beam(40,34,8),beam(62,36,14),beam(84,-10,4),beam(108,-36,12),beam(130,-34,-6),beam(156),at(179,-.24,.94,.10,40,0,0,1,0)],state='On',R=[0,0,-.04,0,0,0])])
    clip('mind_your_knee','It is the knee',170,[(16,P({'R':(-.16,.72,.16),'L':(.20,.96,.02)},spine=22,head=(12,0,0),crouch=.04)),(34,P({'R':(-.12,.56,.17),'L':(.14,.58,.15)},spine=34,head=(6,0,0),crouch=.06,fwd=-.06)),(54,P({'R':(-.12,.56,.17),'L':(.14,.58,.15)},spine=34,head=(4,0,4),crouch=.03,fwd=-.06,feet={'R':(-.095,.0,.05)})),(74,P({'R':(-.12,.56,.17),'L':(.14,.58,.15)},spine=35,head=(4,0,-4),crouch=.08,fwd=-.06)),(96,P({'R':(-.05,1.02,-.16),'L':(.20,.98,.02)},spine=-8,head=(-10,0,0))),(116,P(HIPS,feet={'R':(-.095,.08,.20)},toes={'R':-10},head=(14,0,0))),(128,P(HIPS,feet={'R':(-.095,.10,.24)},toes={'R':10},head=(14,0,0))),(146,P(HIPS,head=(0,0,0)))])
    # Scent. You were only walking past.
    hold=lambda f,y=1.30,z=.34,x=-.10:at(f,x,y,z,0,0,0,1,0)
    aim=lambda y=1.36,z=.30,**k:P({'R':(-.13,y,z),'L':(.20,1.06,.10)},**k)
    clip('spray_somebody','Spray somebody',140,[(14,P({'R':(-.14,1.14,.20),'L':(.14,1.12,.20)},head=(0,0,6))),(30,aim(1.40,.40,head=(-2,0,6),spine=4,fwd=.04))]+[(36+i*8,aim(1.40+.012*(i%2),.42,head=(-2,0,6),spine=5,fwd=.05)) for i in range(5)]+[(84,P({'R':(-.14,1.20,.22),'L':(.30,1.30,.28)},head=(-4,0,8),spine=-3)),(104,P({'R':(-.14,1.20,.22),'L':(.34,1.26,.26)},head=(-2,14,-4))),(122,P({'R':(-.14,1.14,.20),'L':(.14,1.12,.20)}))],
        [prop('scent_bottle',[hold(0,1.00,.14,-.20),hold(14,1.12,.25),hold(30,1.40,.50)]+[hold(36+i*8,1.40+.012*(i%2),.52) for i in range(5)]+[hold(84,1.18,.27),hold(122,1.12,.25),hold(139,1.00,.14,-.20)],R=[.030,.04,-.01,0,0,10])])
    # The hands of an artist.
    snip=lambda i,y=0:P({'R':(-.16,1.36+.05*(i%2),.34),'L':(.14,1.34-.04*(i%2),.34)},head=(10,y,6*(-1)**i),spine=3,twist=y*.3)
    clip('snip_snip','Consider somebody’s hair',200,[(14,P(HIPS,head=(4,0,10),spine=-3)),(34,P({'L':(.21,1.0,-.02)},tips={'R':(-.03,1.60,.14,48)},head=(4,0,-10),spine=-4))]+[(50+i*9,snip(i,(-14,-14,0,0,14,14,14,0)[i])) for i in range(8)]+[(136,P({'R':(-.42,1.60,.14),'L':(.42,1.60,.14)},head=(-14,0,0),spine=-10)),(152,P({'R':(-.42,1.60,.14),'L':(.42,1.60,.14)},head=(-16,0,6),spine=-10)),(176,P(HIPS,head=(0,0,6)))],
        [prop('cutting_scissors',[gone(0),gone(40),right(41),right(128),gone(129)],R=[0,-.10,.03,0,0,0]),prop('tail_comb',[gone(0),gone(40),left(41),left(128),gone(129)],L=[0,-.10,.03,0,0,0])])
    # Somebody's son is in there.
    flap=lambda i:P({'L':(.34+.12*(i%2),1.16+.18*(i%2),-.02),'R':(-.34-.12*(i%2),1.16+.18*(i%2),-.02)},crouch=.05*((i+1)%2),head=(8-12*(i%2),0,0),spine=10)
    clip('chicken_flap','Be a chicken',170,[(12,flap(0))]+[(18+i*6,flap(i+1)) for i in range(9)]+[(78,P({'L':(.30,1.14,-.06),'R':(-.30,1.14,-.06)},spine=34,head=(-14,0,0),fwd=-.05)),(84,P({'L':(.30,1.14,-.06),'R':(-.30,1.14,-.06)},spine=42,head=(-4,0,0),fwd=-.05)),(90,P({'L':(.30,1.14,-.06),'R':(-.30,1.14,-.06)},spine=34,head=(-14,0,0),fwd=-.05)),(96,P({'L':(.30,1.14,-.06),'R':(-.30,1.14,-.06)},spine=42,head=(-4,0,0),fwd=-.05)),(112,P({'L':(.40,1.60,.05),'R':(-.40,1.60,.05)},head=(-8,0,0),spine=-5)),(124,P({'L':(.40,1.60,.05),'R':(-.40,1.60,.05)},feet={'L':(.22,.16,.02)},head=(-8,0,0),spine=-5,tilt=8)),(136,P({'L':(.40,1.60,.05),'R':(-.40,1.60,.05)},feet={'R':(-.22,.16,.02)},head=(-8,0,0),spine=-5,tilt=-8)),(152,P({'R':(-.30,1.50,.20)}))])
    paper=lambda f,z=.34,y=1.20:at(f,-.10,y,z,-60,0,0,1,0)
    clip('give_a_leaflet','Offer a leaflet',140,[(14,P({'R':(-.14,1.14,.24),'L':(.14,1.12,.22)},head=(6,0,0))),(32,P({'R':(-.12,1.20,.48),'L':(.20,1.04,.10)},spine=9,head=(-4,0,0),fwd=.03)),(52,P({'R':(-.12,1.24,.50),'L':(.20,1.04,.10)},spine=12,head=(-6,0,8),fwd=.04)),(70,P({'R':(-.12,1.22,.50),'L':(.20,1.04,.10)},spine=12,head=(-6,0,-8),fwd=.04)),(92,P({'R':(-.20,1.02,.10),'L':(.20,1.02,.10)},spine=12,head=(24,0,0))),(116,P({'R':(-.20,1.02,.10),'L':(.20,1.02,.10)},spine=8,head=(16,14,0)))],
        [prop('chicken_leaflet',[paper(0,.22,1.06),paper(14,.30,1.18),paper(32,.58,1.26),paper(70,.60,1.28),paper(92,.20,1.04),paper(139,.20,1.02)],R=[0,-.02,-.055,60,0,0])])
    # Level 2 will open. He has seen the drawings.
    clip('describe_level_two','Describe Level 2',200,[(18,P({'L':(.24,1.14,.22)},tips={'R':(-.20,1.20,.34,40)},head=(0,0,0))),(36,P({'L':(.21,1.0,-.02),'R':(-.30,1.82,.24)},head=(-26,-10,0),spine=-7)),(60,P({'L':(.21,1.0,-.02),'R':(-.46,1.78,.10)},head=(-24,-28,0),spine=-7,twist=-12)),(84,P({'L':(.46,1.66,.24),'R':(-.46,1.66,.24)},head=(-20,0,0),spine=-9)),(108,P({'L':(.56,1.50,.20),'R':(-.56,1.50,.20)},head=(-16,0,0),spine=-9)),(130,P({'L':(.05,1.24,.20),'R':(-.05,1.24,.20)},head=(-4,0,4))),(154,P({'L':(.05,1.20,.20),'R':(-.05,1.20,.20)},head=(18,0,0),spine=4)),(178,P({'R':(-.05,1.16,.18),'L':(.05,1.16,.18)},head=(4,0,0)))])
    feed=lambda f,y:at(f,-.14,y,.42,0,0,0,1,0)
    clip('feed_the_stock','Put some food in',150,[(16,P({'R':(-.15,1.06,.28),'L':(.16,1.0,.14)},head=(10,0,0))),(34,P({'R':(-.14,1.20,.48),'L':(.16,.98,.14)},spine=10,head=(10,0,0)))]+[(42+i*7,P({'R':(-.14,1.20+.03*(i%2),.50),'L':(.16,.98,.14)},spine=11,head=(10,0,3*(-1)**i))) for i in range(6)]+[(96,P({'R':(-.15,1.04,.28)},head=(4,0,8))),(120,P({'R':(-.20,.98,.14)},tips={'L':(.03,1.60,.14,46)},head=(4,0,-8)))],[prop('snack',[at(0,-.20,.90,.14,0,0,0,1,0),at(16,-.15,1.02,.34,0,0,0,1,0),at(34,-.14,1.22,.56,120,0,0,1,0)]+[at(42+i*7,-.14,1.22+.03*(i%2),.58,120+10*(i%2),0,0,1,0) for i in range(6)]+[at(96,-.15,1.0,.34,0,0,0,1,0),at(149,-.20,.90,.14,0,0,0,1,0)],R=[.03,.05,-.02,0,0,0])])
    def carry(name,title,props,arms):
        for prefix,base in (('carry_','walk'),('hold_','idle')):
            d=json.loads((ROOT/('animations/default/basic/%s.caj'%base)).read_text());n=d['frames'];d['name']={'carry_':'Walk with ','hold_':'Wait with '}[prefix]+title
            still=pose([0,HIP,0],hands=arms)
            for j in still:
                if any(j=='%s_%s'%(b,s) for s in arms for b in ('upper_arm','forearm','hand')):d['tracks'][j]=[[0,*[round(v,2) for v in still[j][:3]]]]
            fs=range(0,n,3) if prefix=='carry_' else (0,);d['props']=props([(f,.008*math.sin(4*math.pi*f/n) if prefix=='carry_' else 0) for f in fs])
            (ROOT/('animations/default/prop/%s%s.caj'%(prefix,name))).write_text(json.dumps(d)+'\n')
    ices=dict(R=[-.215,.02,.04,50,0,0],L=[.215,.02,.04,50,0,0])
    carry('usher_tray','a tray of ices',lambda fs:[prop('usher_tray',[at(f,0,1.00+b,.33,0,0,0,1,1) for f,b in fs],**ices)],{'L':(.215,1.02,.30),'R':(-.215,1.02,.30)})
    carry('popcorn_tub','popcorn',lambda fs:[prop('popcorn_tub',[at(f,.15,1.02+b,.27,0,0,0,0,1) for f,b in fs],variant='Bucket',L=[.075,.075,0,0,0,-70])],{'L':(.16,1.08,.21)})
    clip('offer_usher_tray','Ices',128,[(0,P({'L':(.215,1.02,.30),'R':(-.215,1.02,.30)})),(24,P({'L':(.215,1.04,.36),'R':(-.215,1.04,.36)},spine=6,head=(-2,0,4))),(60,P({'L':(.215,1.05,.37),'R':(-.215,1.05,.37)},spine=7,head=(-2,0,-4))),(96,P({'L':(.215,1.04,.36),'R':(-.215,1.04,.36)},spine=6,head=(8,0,0))),(127,P({'L':(.215,1.02,.30),'R':(-.215,1.02,.30)}))],[prop('usher_tray',[at(0,0,1.00,.33,0,0,0,1,1),at(24,0,1.02,.40,0,0,0,1,1),at(60,0,1.03,.41,0,0,0,1,1),at(96,0,1.02,.40,0,0,0,1,1),at(127,0,1.00,.33,0,0,0,1,1)],**ices)])


# ------------------------------------------------------------------ in the dark
def pictures():
    bench=read('court_bench');d={k:bench[k] for k in ('format','roles','occupancy','start','nodes','seat_entry') if k in bench};d.update(asset='cinema_seats',variants={})
    d['slots']={'seat_%d'%(i+1):{'guest':[round((i-1.5)*.58,3),0,.52,0]} for i in range(4)}
    a={k:bench['actions'][k] for k in ('sit','stand','nod_off')}
    lap={'L':(.16,.10,.34),'R':(-.16,.10,.34)};arm=lambda **k:{**lap,**k}
    gaze=lambda y=0,x=-6,z=0,c=-3,**t:H(x,y,z,c,**upper(arm(**t)))
    quiet('watch_film','Watch the film',240,[(20,gaze()),(70,gaze(4,-7,3)),(110,gaze(-3,-5,-4,-2)),(160,gaze(0,-8,4)),(216,gaze())],loop_start=20,loop_end=216,repeat_seconds=[30,110])
    quiet('laugh_film','Laugh before everybody else',150,[(14,gaze(0,-10,0,-8))]+[(22+i*7,gaze(0,-12+8*(i%2),4*(-1)**i,-10+10*(i%2),R=(-.05,.34,.16))) for i in range(12)]+[(118,gaze(30,0,0,0)),(132,gaze())])
    quiet('gasp_film','Look through your fingers',170,[(10,gaze(0,-14,0,-10,R=(-.10,.56,.18,40),L=(.10,.56,.18,40))),(26,gaze(0,8,0,8,R=(-.045,.66,.16,44),L=(.045,.66,.16,44))),(70,gaze(0,10,4,10,R=(-.045,.66,.16,44),L=(.045,.66,.16,44))),(96,gaze(0,2,-4,8,R=(-.075,.64,.16,44),L=(.075,.64,.16,44))),(120,gaze(0,10,0,10,R=(-.045,.66,.16,44),L=(.045,.66,.16,44))),(146,gaze(0,-4,0,0))])
    quiet('cry_film','Have something in your eye',190,[(18,gaze(0,0,8,2)),(40,gaze(0,8,10,6,R=(-.035,.67,.14,40)))]+[(52+i*9,gaze(0,10+3*(i%2),10,6+2*(i%2),R=(-.035+.03*(i%2),.67,.14,40))) for i in range(7)]+[(130,gaze(0,-10,0,-6)),(156,gaze(-40,4,0,0)),(174,gaze())])
    quiet('shush_film','Turn round and look at somebody',150,[(16,gaze(0,-4)),(34,H(-4,64,0,0,**upper(arm(L=(.30,.14,.10))))),(50,H(-4,70,0,0,**upper(arm(R=(.02,.585,.19,30),L=(.30,.14,.10))))),(86,H(-2,70,0,2,**upper(arm(R=(.02,.585,.19,30),L=(.30,.14,.10))))),(106,gaze(0,-6)),(124,gaze(0,-8,6))])
    tub=lambda f,r=0:fixed(f,.10,-.30,.22,0,0,0,r,1);dip=lambda i:[(24+i*26,gaze(0,2,0,2,L=(.17,.14,.20),R=(-.02,.28,.26))),(36+i*26,gaze(0,-8,2,-2,L=(.17,.14,.20),R=(-.015,.60,.15,40))),(44+i*26,gaze(0,-6,-2,-2,L=(.17,.14,.20),R=(-.10,.26,.26)))]
    quiet('popcorn_film','Eat popcorn in the quiet part',236,[(12,gaze(0,4,0,0,L=(.17,.14,.20)))]+[q for i in range(7) for q in dip(i)]+[(222,gaze())],[prop('popcorn_tub',[fixed(0,.20,-.42,.16,0,0,0,0,0),tub(12),tub(214),fixed(235,.20,-.42,.16,0,0,0,0,0)],variant='Bucket',L=[.075,.075,0,0,0,-70])],loop_start=24,loop_end=206,repeat_seconds=[16,50])
    for k in ('watch_film','laugh_film','gasp_film','cry_film','shush_film','popcorn_film'):a[k]=QUIET[k]
    d['actions']=a;write(OBJ+'cinema_seats.caj',d)
    # Everybody wants the one that has sold out.
    pay=[(14,me(R=(-.12,1.10,.34),head=(6,0,0),spine=5)),(34,me(R=(-.16,1.08,.46),spine=12,head=(4,0,0),z=.03)),(48,me(R=(-.16,1.07,.48),spine=13,head=(10,0,0),z=.03)),(66,me(R=(-.14,1.16,.28),spine=2,head=(14,0,0))),(90,me(R=(-.10,1.28,.28),L=(.06,1.22,.28),head=(12,0,4)))]
    thing('ticket_booth',1.05,{'buy':act('Buy a ticket',130,pay+[(112,me(R=(-.16,1.02,.14),head=(-4,20,0)))],[prop('film_ticket',[gone(0),gone(50),at(51,-.10,1.06,.58,0,0,0,1,0),at(66,-.08,1.24,.36,-50,0,0,1,0),at(90,-.05,1.34,.36,-60,0,0,1,1),at(112,-.16,1.0,.20,0,0,0,1,0),gone(122)],R=[-.03,0,-.05,60,0,0],L=[.03,0,-.05,60,0,0])]),
        'cannot_decide':loop('Not that one',[(16,me(head=(-14,18,0),spine=-3)),(46,me(R=(-.24,1.50,.36),head=(-14,20,0),spine=-3)),(70,me(L=(.05,1.24,.20),R=(-.02,1.42,.20),head=(-12,-16,6),spine=-2)),(104,me(L=(.05,1.24,.20),R=(-.02,1.42,.20),head=(-12,14,-6),spine=-2)),(128,me(head=(-14,18,0),spine=-3))],16,128,146,[6,14])})
    top=1.02;scoop=[(14,me(spine=8,head=(14,0,0))),(30,me(R=(-.16,1.14,.42),L=(.10,1.04,.40),spine=14,head=(16,0,0),z=.04)),(50,me(R=(-.10,1.22,.42),L=(.10,1.04,.40),spine=14,head=(16,0,0),z=.04)),(70,me(R=(-.16,1.14,.42),L=(.10,1.04,.40),spine=14,head=(16,0,0),z=.04)),(92,me(L=(.15,1.12,.24),head=(8,0,0),spine=2)),(106,me(L=(.15,1.12,.24),R=(.02,1.24,.25),head=(14,0,0)))]
    thing('popcorn_machine',.92,{'treat':act('Have a bucket of popcorn',146,scoop+[(120,P({'L':(.15,1.12,.24)},tips={'R':(-.01,1.60,.14,44)})),(134,me(L=(.15,1.12,.24),head=(2,0,0)))],[prop('popcorn_tub',[gone(0),gone(19),at(20,.06,.90,.50),at(74,.06,.94,.50,0,0,0,0,1),at(92,.13,1.06,.28,0,0,0,0,1),at(138,.13,1.06,.28,0,0,0,0,1),gone(144)],variant='Bucket',L=[.075,.075,0,0,0,-70])]),
        'cannot_decide':read('candyfloss_cart')['actions']['cannot_decide']})


# ------------------------------------------------------------------ the shops
def shops():
    up=(0,180,0);card=(90,180,0);S=lambda x,y,front,deep=.10:(x,y,round(.44+deep,3))
    tape=('video_tape','Ninja Accountant','Default')
    fixture('video_rack',2.3,.20,{'Wall':('small',S(-.06,1.22,.20),up,tape),'Island':('small',S(-.06,1.02,.20),up,tape)},high=1.25,bottom=.30)
    for style in ('default','shop_service'):
        d=read('video_rack',style)
        for group in [d['actions'],*[v['actions'] for v in d['variants'].values()]]:
            if 'inspect' in group:group['inspect']['label']='Read the back'
        write('animations/%s/object/video_rack.caj'%style,d)
    clothes('clothes_rail',1.50,{'Straight':('garment','Summer dress','Discarded'),'Round':('garment','Check shirt','Discarded')},.40)
    for style in ('default','shop_service'):
        d=read('clothes_rail',style)
        d['variants'].setdefault('Round',{})['slots']={'left':{'guest':[0,0,1.02,180]},'right':{'guest':[0,0,-1.02,0]}};write('animations/%s/object/clothes_rail.caj'%style,d)
    # Lovely on the hanger.
    inside=lambda f,**k:(f,pose([0,HIP-.012,.72],k.pop('yaw',0),feet={'L':(.095,0,.72),'R':(-.095,0,.72)},**k))
    turn=lambda f,yaw,**k:(f,stand(0,-.02,yaw,**k))
    in_out=[(12,pose([0,HIP-.02,.26],0,feet={'L':(.095,0,.42),'R':(-.095,.03,.06)},hands={'R':(-.12,1.32,.60)})),(24,pose([0,HIP-.02,.54],0,feet={'L':(.095,.03,.42),'R':(-.095,0,.70)})),inside(34),inside(46,yaw=100),inside(58,yaw=180,hands={'L':(.26,1.62,.72),'R':(-.26,1.62,.72)},spine=-4),inside(70,yaw=180,hands={'L':(.20,1.78,.72),'R':(-.20,1.78,.72)}),inside(84,yaw=180,spine=40),inside(98,yaw=180,spine=46,hands={'L':(-.16,.34,.60),'R':(.16,.34,.60)}),inside(112,yaw=180,spine=20),inside(126,yaw=180),
        (138,pose([0,HIP-.02,.44],180,feet={'L':(-.095,.03,.60),'R':(.095,0,.28)})),(150,stand(0,0,180)),turn(166,90),turn(182,0,head=(2,0,0)),turn(200,0,twist=26,head=(2,30,0)),turn(218,0,twist=-26,head=(2,-30,0)),turn(236,90),turn(250,180),turn(266,270),turn(282,360,head=(4,0,6))]
    fit=act('Try it on',300,in_out,state='Open',model_state='Shut',result='Open');lament=act('Oh dear',150,[(16,me(R=(-.24,1.04,.02),L=(.24,1.04,.02),head=(2,0,8))),(40,me(twist=20,head=(6,34,0))),(64,me(twist=-20,head=(6,-34,0))),(88,me(R=(-.10,1.10,.16),L=(.10,1.10,.16),head=(18,0,0),spine=4)),(112,me(R=(-.07,1.66,.12),L=(.07,1.66,.12),head=(20,0,0),spine=6)),(134,me(head=(4,0,0)))],state='Open')
    thing('fitting_room',1.06,{'try_it_on':fit,'not_sure':lament})
    # A little of that on the wrist. And that one. And now they all smell of each other.
    wrist={'L':(.02,1.26,.28)};b=lambda f,x,y,z,r=1:at(f,x,y,z,0,0,0,r,0)
    smell=act('Try the scent',210,[(14,me(R=(-.18,1.08,.42),spine=12,head=(14,-8,0),z=.03)),(26,me(R=(-.18,1.06,.44),spine=13,head=(14,-8,0),z=.03)),(46,me(R=(-.16,1.34,.22),L=(.02,1.24,.28),head=(12,0,0))),(54,me(R=(-.15,1.36,.22),L=(.02,1.24,.28),head=(12,0,0))),(62,me(R=(-.16,1.34,.22),L=(.02,1.24,.28),head=(12,0,0))),(80,me(R=(-.18,1.06,.44),spine=13,head=(12,-8,0),z=.03)),(98,P({'R':(-.10,1.10,.22)},tips={'L':(.02,1.64,.17,40)},head=(6,0,0))),(122,P({'R':(-.10,1.10,.22)},tips={'L':(.02,1.64,.17,40)},head=(-4,0,0),spine=-4)),(140,me(R=(-.24,1.50,.26),L=(.24,1.50,.26),head=(-12,20,0),spine=-8)),(156,me(R=(-.34,1.52,.24),L=(.18,1.50,.28),head=(-10,-20,0),spine=-8)),(180,me(R=(-.05,1.16,.18),L=(.05,1.16,.18),head=(2,0,0)))],
        [prop('scent_bottle',[b(0,-.15,.985,.55,0),b(25,-.15,.985,.55,0),b(28,-.15,1.0,.53),b(46,-.11,1.38,.27),b(62,-.11,1.38,.27),b(78,-.15,1.0,.53),b(84,-.15,.985,.55,0),b(209,-.15,.985,.55,0)],R=[.030,.04,-.01,0,0,10])],gives=[])
    ring=act('Try it on one finger',190,[(14,me(R=(-.10,1.06,.46),L=(.10,1.06,.44),spine=14,head=(18,0,0),z=.03)),(34,me(R=(-.02,1.14,.34),L=(.05,1.14,.34),spine=6,head=(18,0,0))),(54,me(R=(-.02,1.14,.34),L=(.05,1.14,.34),spine=6,head=(18,0,4))),(74,me(L=(.18,1.36,.46),R=(-.10,1.08,.20),head=(-2,12,8),spine=-4)),(100,me(L=(.22,1.42,.44),R=(-.10,1.08,.20),head=(-6,16,-8),spine=-5)),(122,me(R=(-.02,1.14,.34),L=(.05,1.14,.34),spine=6,head=(18,0,0)))]+[(130+i*7,me(R=(-.02-.03*(i%2),1.14,.34),L=(.05+.02*(i%2),1.14,.34),spine=8,head=(18,0,3*(-1)**i))) for i in range(4)]+[(166,me(R=(-.10,1.06,.46),L=(.10,1.04,.40),spine=14,head=(14,0,0),z=.03))])
    lips=act('Try that shade',170,[(14,me(R=(-.12,1.08,.44),spine=13,head=(16,0,0),z=.03)),(34,P(tips={'R':(.02,1.595,.14,46)},spine=14,head=(2,0,0),fwd=.02)),(46,P(tips={'R':(-.03,1.595,.14,46)},spine=14,head=(2,4,0),fwd=.02)),(58,P(tips={'R':(.02,1.595,.14,46)},spine=14,head=(2,-4,0),fwd=.02)),(74,me(R=(-.20,1.04,.20),spine=16,head=(0,0,8),z=.03)),(92,me(R=(-.20,1.04,.20),spine=16,head=(0,24,0),z=.03)),(110,me(R=(-.20,1.04,.20),spine=16,head=(0,-24,0),z=.03)),(132,me(R=(-.12,1.08,.44),spine=13,head=(14,0,0),z=.03)),(152,me(head=(2,0,0)))],[prop('lipstick',[gone(0),gone(17),at(18,-.08,1.05,.54,0,0,0,1,0),right(26),right(124),gone(136)],R=[0,-.11,.02,180,0,0])])
    peer=loop('Look at everything in the case',[(14,me(R=(-.16,1.0,.34),L=(.16,1.0,.34),spine=22,head=(8,0,0),z=-.02)),(40,me(R=(-.10,1.0,.36),L=(.20,1.0,.34),spine=24,head=(8,20,0),x=.05,z=-.02)),(70,me(R=(-.20,1.02,.40),L=(.14,1.0,.34),spine=24,head=(8,-20,0),x=-.05,z=-.02)),(100,me(R=(-.16,1.0,.34),L=(.16,1.0,.34),spine=22,head=(8,0,0),z=-.02))],14,100,120,[6,16])
    write(OBJ+'glass_counter.caj',dict(format=FORMAT,asset='glass_counter',roles=['guest'],slots={'left':{'guest':[.42,0,.82,180]},'right':{'guest':[-.42,0,.82,180]}},occupancy='single',start='standing',nodes=STANDING,actions={'browse':peer,'try_it':lips},variants={'Perfume':{'actions':{'try_it':smell}},'Rings and watches':{'actions':{'try_it':ring}}}))
    write(OBJ+'jewel_counter.caj',dict(format=FORMAT,asset='jewel_counter',roles=['guest'],slots={'left':{'guest':[.36,0,.84,180]},'right':{'guest':[-.36,0,.84,180]}},occupancy='single',start='standing',nodes=STANDING,actions={'browse':peer,'try_it':ring},variants={}))
    fixture('mall_cart',1.5,.42,{'Sunglasses':('shades',S(0,1.16,.42),up,('beach_shades','Red','Default'))},high=1.20)
    # The other carts have nothing on them that anybody would try on.
    for style in ('default','shop_service'):
        d=read('mall_cart',style)
        if style=='default':d['actions']['inspect']=try_on(S(0,1.16,.42))
        d['variants']={v:{'enabled':False} for v in ('Keys and heels','Watches')};write('animations/%s/object/mall_cart.caj'%style,d)


# ------------------------------------------------------------------ what stands about in the middle
def concourse():
    # Twenty pence. Nobody is under the impression that it is for them.
    def astride(k,**o):
        q=dict(hip=[.0,.90+.012*k,-.10+.03*k],pitch=5*k,feet={'L':(.34,.44,.06),'R':(-.34,.44,.06)},hands={'L':(.16,1.14,.26+.02*k),'R':(-.16,1.14,.26+.02*k)},spine=8);q.update(o);h=q.pop('hip');return pose(h,0,**q)
    slot=[.78,0,-.10,0];side=lambda f,**k:(f,stand(.78,-.10,0,**k))
    on=[(12,stand(.72,-.10,0,hands={'R':(.10,1.10,.0),'L':(.95,1.0,.0)})),(28,pose([.46,1.02,-.10],0,roll=14,feet={'L':(.66,.02,-.10),'R':(.10,.86,-.16)},hands={'L':(.20,1.12,.24),'R':(-.10,1.12,.24)},spine=12)),(40,pose([.14,1.0,-.10],0,roll=5,feet={'L':(.44,.50,-.06),'R':(-.30,.60,-.06)},hands={'L':(.16,1.14,.25),'R':(-.16,1.14,.25)},spine=10)),(52,astride(0,head=(4,0,0)))]
    n=10;rock=[(64+i*12,astride(math.sin(i*math.pi/2),head=(-4,18*math.sin(i*.9),4*math.cos(i*1.3)),**({'hands':{'L':(.16,1.14,.26),'R':(-.36,1.66,.10)}} if i in (5,6,7) else {}))) for i in range(n*2+1)]
    last=rock[-1][0];off=[(last+12,astride(0)),(last+24,on[2][1]),(last+36,on[1][1]),(last+48,on[0][1])]
    d=dict(format=FORMAT,asset='kiddie_ride',roles=['guest'],slots={'side':{'guest':slot}},occupancy='exclusive',start='standing',variants={},nodes={'standing':node(slot,[(0,stand(.78,-.10,0)),(48,stand(.78,-.10,0,head=(4,-20,0)))],96)},
        actions={'ride':{**edge(slot,'Have a go','standing','standing',last+61,on+rock+off,start=stand(.78,-.10,0)),'rocks':[64,last,48,5],'loop_start':64,'loop_end':64+48*((last-64)//48),'repeat_seconds':[10,24]}})
    write(OBJ+'kiddie_ride.caj',d)
    # Four faces, and the one that comes out is the one in between.
    slot=[-.34,0,1.00,180];S0=stand(-.34,1.00,180)
    sat=lambda f,**k:(f,pose([-.34,.60,-.02],90,feet={'L':(.02,0,-.12),'R':(.02,0,.10)},**k));L,R='L','R'
    keys=[(12,pose([-.34,HIP-.02,.72],180,feet={L:(-.43,0,.60),R:(-.25,.03,.84)},hands={R:(-.18,1.30,.42)})),(26,pose([-.34,HIP-.10,.34],160,feet={L:(-.40,.02,.24),R:(-.24,0,.42)},spine=18)),(42,pose([-.34,.80,.04],110,feet={L:(-.10,0,-.10),R:(-.10,0,.14)},spine=20)),sat(56,spine=4),
        sat(74,hands={L:(.00,1.06,-.10),R:(.00,1.06,.08)},spine=2,head=(-4,0,0)),sat(96,hands={L:(-.10,1.44,-.22),R:(-.10,1.44,.18)},head=(-4,0,20),spine=-4),sat(104,hands={L:(-.10,1.44,-.22),R:(-.10,1.44,.18)},head=(-4,0,20),spine=-4),sat(122,head=(14,40,0),spine=8),sat(132,head=(14,40,0),spine=8),sat(148,hands={L:(.02,1.18,-.05),R:(.02,1.18,.03)},head=(4,0,-14),spine=6),sat(158,hands={L:(.02,1.18,-.05),R:(.02,1.18,.03)},head=(4,0,-14),spine=6),sat(176,head=(-10,-30,0)),sat(190,spine=12),
        (204,pose([-.34,.80,.06],60,feet={L:(-.16,0,-.02),R:(-.26,0,.20)},spine=22)),(220,pose([-.34,HIP-.06,.40],0,feet={L:(-.25,0,.54),R:(-.43,.03,.28)},spine=14)),(234,pose([-.34,HIP-.02,.80],0,feet={L:(-.25,.03,.68),R:(-.43,0,.94)})),(248,stand(-.34,1.00,0)),(262,stand(-.34,1.00,90))]
    write(OBJ+'photo_booth.caj',dict(format=FORMAT,asset='photo_booth',roles=['guest'],slots={'front':{'guest':slot}},occupancy='exclusive',start='standing',variants={},nodes={'standing':node(slot,[(0,S0),(48,stand(-.34,1.00,180,head=(4,8,0)))],96)},actions={'four_for_a_pound':edge(slot,'Four for a pound','standing','standing',280,keys,start=S0)}))
    # He is not coming home for his tea.
    hear=lambda f:[f,'mouth',-.088,-.105,.035,4,0,-6,1,0]
    talk=lambda y=0,x=0,z=0,**k:P({'R':(-.15,1.52,.13),**k.pop('h',{'L':(.10,1.10,.24)})},head=(x,y,6+z),**k)
    dial=[(14,me(R=(-.10,1.30,.34),spine=6,head=(4,0,0))),(24,me(R=(-.10,1.32,.38),spine=7,head=(4,0,0))),(38,P({'R':(-.15,1.52,.13)},tips={'L':(.05,1.44,.44,30)},spine=6,head=(2,0,6)))]+[(44+i*7,P({'R':(-.15,1.52,.13)},tips={'L':(.03+.03*(i%3),1.44-.03*(i%2),.46 if i%2 else .43,30)},spine=6,head=(4,0,6))) for i in range(6)]
    hang=[(206,me(R=(-.10,1.34,.36),spine=7,head=(6,0,0))),(222,me(R=(-.10,1.20,.28),head=(6,0,0)))]
    cord=[at(0,-.085,1.24,.46,0,180,0,0,0),at(22,-.085,1.24,.46,0,180,0,0,0),at(25,-.085,1.26,.44,0,180,0,1,0),hear(40),hear(192),at(206,-.085,1.26,.44,0,180,0,1,0),at(209,-.085,1.24,.46,0,180,0,0,0),at(239,-.085,1.24,.46,0,180,0,0,0)]
    handset=lambda:[prop('phone_handset',[list(k) for k in cord],R=[.0,.10,-.02,0,90,0])]
    chat=[(100,talk(-20,2)),(116,talk(14,-4,0,h={'L':(.30,1.26,.22)},spine=-3)),(136,talk(-10,4)),(156,talk(24,-4,0,h={'L':(.32,1.20,.22)},spine=-3)),(176,talk(0,6)),(190,talk(0,2))]
    row=[(100,talk(0,-4,0,h={'L':(.34,1.44,.30)},spine=-6)),(110,talk(0,4,0,h={'L':(.20,1.16,.34)},spine=8)),(120,talk(0,-4,0,h={'L':(.34,1.44,.30)},spine=-6)),(130,talk(0,4,0,h={'L':(.20,1.16,.34)},spine=8)),(150,talk(0,-16,0,h={'L':(.21,1.0,-.02)},spine=-6)),(172,talk(0,20,0,h={'L':(.10,1.62,.16)},spine=6)),(190,talk(0,4))]
    thing('pay_phones',.78,{'ring_home':act('Ring home',240,dial+chat+hang,handset(),loop_start=100,loop_end=190,repeat_seconds=[12,40]),'argue':act('Ring somebody and have it out',240,dial+row+hang,handset())},slots={'left':{'guest':[.78,0,.78,180]},'middle':{'guest':[0,0,.78,180]},'right':{'guest':[-.78,0,.78,180]}})
    crank=[(14,me(down=.22,spine=20,z=-.06,R=(-.08,.80,.36),head=(6,0,0))),(24,me(down=.24,spine=22,z=-.06,R=(-.05,.76,.40),head=(6,0,0))),(32,me(down=.24,spine=22,z=-.06,R=(-.02,.70,.40),head=(6,0,0))),(42,me(down=.24,spine=22,z=-.06,R=(-.05,.76,.40),head=(6,0,0))),(54,me(down=.28,spine=24,z=-.07,R=(-.05,.62,.40),head=(10,0,0))),(70,me(R=(-.08,1.20,.24),L=(.06,1.18,.24),head=(16,0,0))),(88,P(tips={'R':(-.01,1.60,.14,44)},head=(-4,0,0))),(104,me(head=(4,8,0))),(112,me(head=(0,8,0))),(120,me(head=(4,8,0)))]
    thing('gum_machines',.62,{'turn':act('Turn the handle',134,crank)},slots={'left':{'guest':[.34,0,.62,180]},'right':{'guest':[-.34,0,.62,180]}})
    guide=loop('Find out where you are',[(16,me(head=(-4,0,0),spine=-2)),(36,me(R=(-.10,1.46,.52),spine=4,head=(-4,-10,0))),(56,me(R=(.06,1.34,.54),spine=5,head=(0,6,0))),(80,me(R=(.06,1.34,.54),L=(.34,1.30,.20),spine=3,head=(-2,60,0))),(104,me(R=(-.14,1.30,.24),head=(-4,0,8),spine=-4)),(126,me(head=(-4,0,0),spine=-2))],16,126,142,[6,18])
    thing('mall_directory',.95,{'look':guide})
    # A seat all the way round the tree, and a bench is a bench.
    bench=read('court_bench');d={k:bench[k] for k in ('format','roles','occupancy','start','nodes','seat_entry') if k in bench}
    def rings(r,n,off=0):return {'seat_%d'%(i+1):{'guest':[round(r*math.sin(math.radians(off+i*360/n)),3),0,round(r*math.cos(math.radians(off+i*360/n)),3),round(off+i*360/n,1)]} for i in range(n)}
    d.update(asset='mall_planter',slots=rings(1.66,6),variants={'The old fig':{'slots':rings(2.30,8,22.5)},'Ferns':{'slots':rings(1.38,4,45)}},actions={k:v for k,v in bench['actions'].items()});write(OBJ+'mall_planter.caj',d)

# ------------------------------------------------------------------ with somebody else
def together():
    S='standing';s=Scene('activity_shopping','Out at the shops',{S:(P(),P())},slots=[0,0,.95,180],space={'radius':.45})
    # Both of them know what the answer is. Only one of them is going to say it.
    turn_=lambda y:P({'L':(.30,1.00,.06),'R':(-.30,1.00,.06)},twist=y,head=(4,y*1.2,0));think=lambda z=6:P({'L':(.05,1.14,.20)},tips={'R':(-.03,1.555,.135,44)},head=(4,0,z),spine=-3)
    yes=lambda k:P({'L':(.21,1.0,-.02),'R':(-.16,1.30,.28)},head=(k,0,4),spine=-2)
    s.act('does_it_suit_me','Does it suit me?',S,S,200,[(16,(turn_(20),think())),(36,(turn_(-24),think(-6))),(56,(turn_(22),think())),(74,(P(HIPS,head=(-2,0,6)),think(-4))),(96,(P(HIPS,head=(-4,0,6)),P({'L':(.05,1.14,.20)},tips={'R':(-.03,1.555,.135,44)},head=(-16,0,0),spine=-5))),(112,(P(HIPS,head=(-4,0,-4)),P(HIPS,head=(4,30,0)))),(128,(P({'L':(.26,1.14,.24),'R':(-.26,1.14,.24)},head=(6,0,-4),spine=4),yes(8))),(138,(P({'L':(.26,1.14,.24),'R':(-.26,1.14,.24)},head=(6,0,-4),spine=4),yes(-4))),(148,(P(HIPS),yes(8))),(158,(P(HIPS,head=(8,0,0)),yes(-4))),(180,(P({'L':(.30,1.00,.06),'R':(-.30,1.00,.06)},head=(22,0,0)),P(head=(0,26,0))))])
    bag=lambda f,y,z,yaw=90:at(f,-.16,y,z,0,yaw,0,1,0);hold=lambda **k:P({'R':(-.18,1.30,.30),'L':(.10,1.26,.34)},**k);down=lambda **k:P({'R':(-.25,.98,.08)},**k)
    look=lambda **k:P({'R':(-.14,1.10,.26),'L':(.16,1.10,.26)},spine=14,fwd=.06,head=(18,0,0),**k)
    a=[bag(0,.36,.06),bag(20,.72,.34),bag(84,.72,.34),bag(104,.36,.06),bag(199,.36,.06)];c=[bag(0,.36,.06),bag(96,.36,.06),bag(116,.72,.34),bag(172,.72,.34),bag(190,.36,.06),bag(199,.36,.06)]
    s.act('compare_bags','Show what you got',S,S,200,[(20,(hold(head=(10,0,0)),down(head=(6,0,0)))),(40,(hold(head=(0,0,6)),look())),(60,(hold(head=(0,0,-6)),look())),(78,(hold(head=(-4,0,0)),down(tips={'L':(.02,1.58,.135,44)},head=(-10,0,0),spine=-5))),(100,(down(head=(4,0,4)),down(head=(12,0,0)))),(116,(down(head=(10,0,0)),hold(head=(10,0,0)))),(136,(look(),hold(head=(0,0,6)))),(154,(look(),hold(head=(0,0,-6)))),(170,(down(head=(-2,0,8),spine=-4),hold(head=(-4,0,0)))),(188,(down(head=(-2,18,0)),down(head=(6,0,0))))],
        {'guest':[prop('gift_bag',a,R=[0,.43,0,20,-90,0])],'partner':[prop('gift_bag',c,R=[0,.43,0,20,-90,0])]})
    # Whose turn it was to remember where the car is.
    where=lambda y,**k:P(head=(-4,y,0),twist=y*.3,**k)
    s.act('where_did_we_park','Where did we park?',S,S,210,[(16,(where(50),P(HIPS))),(40,(where(-50),P(HIPS,head=(0,10,4)))),(60,(P({'R':(-.34,1.44,.38),'L':(.21,1.0,-.02)},head=(-2,-30,0),twist=-10),where(40))),(84,(P({'R':(-.34,1.44,.38),'L':(.21,1.0,-.02)},head=(-2,-30,0),twist=-10),P({'L':(.34,1.44,.38),'R':(-.21,1.0,-.02)},head=(-2,-34,0),twist=10))),(104,(P({'L':(.26,1.16,.26),'R':(-.26,1.16,.26)},head=(4,0,6)),P({'L':(.34,1.44,.38),'R':(-.21,1.0,-.02)},head=(2,0,0)))),(124,(P({'L':(.26,1.16,.26),'R':(-.26,1.16,.26)},head=(4,0,-6)),P({'L':(.26,1.16,.26),'R':(-.26,1.16,.26)},head=(4,0,6)))),(144,(P(tips={'R':(-.03,1.70,.12,44)},head=(14,0,0)),P(HIPS,head=(4,0,-6)))),(168,(P({'L':(.05,1.16,.18),'R':(-.05,1.16,.18)},spine=6,head=(10,0,0)),P({'L':(.05,1.16,.18),'R':(-.05,1.16,.18)},spine=-8,head=(-12,0,0)))),(190,(P(head=(0,40,0)),P(head=(0,-40,0))))])
    s.save()

if __name__=='__main__':
    together()
    out_and_about();on_duty();pictures();shops();concourse();beach_kitchen('food_counter','Burger and chips')
    for style in ('default','bar_service'):
        d=read('food_counter',style);k=list(d['slots'])[0];d['slots'][k]['guest']=[.5,0,1.06,180] if style=='default' else [-.05,0,-.50,0];write('animations/%s/object/food_counter.caj'%style,d)
