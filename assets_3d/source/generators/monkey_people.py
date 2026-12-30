"""What people do when a monkey turns up, climbs them, or leaves with their glasses.

Everybody faces +Z and stays on the spot. Clips with hits reach the ground between those frames,
and release is when they let go. Run after pastime_motion.py, which has the pose helpers.
"""
import json
from pastime_motion import HIPS,P,ROOT,STAND,clip

BAND={'L':(.15,0,.02),'R':(-.15,0,.02)}

def legs():
    """Something has gone between their legs."""
    wide={'L':(.36,.05,0),'R':(-.36,.05,0)};on={'L':(.36,0,0),'R':(-.36,0,0)}
    clip('monkey_between','Let something through your legs',52,[(3,P({'L':(.50,1.40,.10),'R':(-.50,1.40,.10)},feet=wide,up=.05,crouch=.05,head=(18,0,0),toes={'L':16,'R':16})),
        (7,P({'L':(.42,1.22,.26),'R':(-.42,1.22,.26)},feet=on,crouch=.14,spine=30,head=(26,0,0))),(14,P({'L':(.40,1.10,.24),'R':(-.40,1.10,.24)},feet=on,crouch=.16,spine=38,head=(34,0,0))),
        (22,P({'L':(.30,.62,.16),'R':(-.30,.62,.16)},feet=on,crouch=.12,spine=78,fwd=-.10,head=(40,0,0))),(32,P({'L':(.30,.60,.14),'R':(-.30,.60,.14)},feet=on,crouch=.12,spine=80,fwd=-.10,head=(44,10,0))),
        (42,P({'L':(.30,1.0,.14),'R':(-.30,1.0,.14)},feet=BAND,crouch=.04,spine=12,twist=20,head=(4,40,0)))])

def climbed():
    def flail(i):
        k=i%4;s=(-1)**i
        return P({'L':(.30-.16*(k==1),1.62+.18*(k in (0,1)),-.02+.16*(k>1)),'R':(-.30+.16*(k==3),1.62+.18*(k in (2,3)),-.02+.16*(k<2))},spine=-6+14*(k%2),twist=24*s,tilt=8*s,sway=.05*s,crouch=.05+.05*(k%2),
            head=(14*(k%2)-4,-20*s,8*s),feet={'L':(.14,.10*(k==0),.05),'R':(-.14,.10*(k==2),-.03)})
    clip('monkey_on_me','Have a monkey on you',48,[(i*6,flail(i)) for i in range(8)]+[(47,flail(0))],loop=True)
    clip('monkey_gone','Look for what was on your head',74,[(6,P({'L':(.46,1.36,.30),'R':(-.46,1.20,-.10)},spine=22,crouch=.10,feet={'L':(.13,0,.24),'R':(-.13,0,-.12)},head=(-6,0,0))),(14,P({'L':(.44,1.20,-.12),'R':(-.44,1.40,.28)},spine=8,crouch=.06,feet={'L':(.13,0,.20),'R':(-.13,0,.02)})),
        (26,P(tips={'L':(.06,1.80,.02,64),'R':(-.06,1.80,.02,64)},head=(4,0,0),spine=2)),(38,P(tips={'L':(.03,1.80,-.04,64),'R':(-.08,1.78,.0,64)},head=(6,30,0))),(50,P(tips={'L':(.08,1.79,.0,64),'R':(-.03,1.80,-.04,64)},head=(6,-34,0),twist=-10)),(62,P({'L':(.24,1.0,.10),'R':(-.24,1.0,.10)},head=(0,20,0)))])
    ride=lambda i:P({'L':(.13,1.58+.02*(i%2),.12),'R':(-.13,1.58+.02*(i%2),.12)},spine=-3,sway=.025*(-1)**i,tilt=3*(-1)**i,head=(-8,8*(-1)**i,0),crouch=.01+.015*(i%2))
    clip('monkey_welcome','Give a monkey a ride',96,[(i*12,ride(i)) for i in range(8)]+[(95,ride(0))],loop=True)

def unseated():
    """The pause while it sinks in, and then up go the hands."""
    stiff=lambda i,up=0:P({'L':(.36+.012*(-1)**i,1.33,.20),'R':(-.36-.012*(-1)**i,1.33,.20)},spine=4,crouch=.06,head=(16,3*(-1)**i,2*(-1)**i),feet={'L':(.13,0,.05),'R':(-.13,0,-.03)},up=up,sway=.006*(-1)**i)
    clip('monkey_shock','Realise there is a monkey on you',60,[(3,P({'L':(.42,1.46,.10),'R':(-.42,1.46,.10)},spine=-4,up=.03,head=(-4,0,0),toes={'L':18,'R':18},feet={'L':(.12,.03,.03),'R':(-.12,.03,.0)}))]+[(8+i*4,stiff(i)) for i in range(13)])
    feet={'L':(.13,0,.10),'R':(-.13,0,-.10)}
    up=[(5,P({'L':(.26,1.66,.10),'R':(-.26,1.66,.10)},crouch=.07,spine=6,head=(18,0,0),feet=feet)),(9,P({'L':(.15,1.80,-.13),'R':(-.15,1.80,-.13)},crouch=.05,spine=8,head=(24,0,0),feet=feet)),
        (12,P({'L':(.14,1.82,-.13),'R':(-.14,1.82,-.13)},crouch=.09,spine=10,head=(26,0,0),feet=feet)),(17,P({'L':(.14,2.0,.06),'R':(-.14,2.0,.06)},spine=-6,head=(6,0,0),feet=feet))]
    # Off it comes, over the top, and out in front to be looked at.
    away=P({'L':(.105,1.24,.50),'R':(-.105,1.24,.50)},spine=-12,chest=-3,head=(4,0,0),crouch=.01)
    clip('monkey_unseat','Lift a monkey off your head',36,[(0,stiff(0))]+up+[(23,P({'L':(.13,1.62,.44),'R':(-.13,1.62,.44)},spine=2,head=(4,0,0),feet=feet)),(30,away),(35,away)],hits=[9,14])
    # Or over the top and off you go. Firm, and no harm done.
    clip('monkey_off','Throw a monkey off your head',46,[(0,stiff(0))]+up+[(20,P({'L':(.14,1.78,.42),'R':(-.14,1.78,.42)},spine=10,fwd=.03,head=(0,0,0),feet={'L':(.13,0,.26),'R':(-.13,0,-.14)},toes={'R':24})),
        (24,P({'L':(.16,1.38,.54),'R':(-.16,1.38,.54)},spine=22,fwd=.05,crouch=.06,head=(-10,0,0),feet={'L':(.13,0,.30),'R':(-.13,0,-.16)},toes={'R':30})),(32,P({'L':(.20,1.26,.48),'R':(-.20,1.26,.48)},spine=16,fwd=.04,crouch=.05,head=(-8,0,0),feet={'L':(.13,0,.30),'R':(-.13,0,-.14)}))],hits=[9,14],release=21)

def startled():
    stiff=lambda y=0:P({'L':(.30,1.36,.20),'R':(-.30,1.36,.20)},spine=-6,up=.03,toes={'L':20,'R':20},head=(-6,y,0),feet={'L':(.07,.03,0),'R':(-.07,.03,0)})
    clip('monkey_freeze','Stand very still indeed',170,[(5,stiff()),(40,stiff(4)),(70,stiff(-5)),(110,stiff(3)),(140,stiff()),(154,P({'L':(.14,1.12,.20),'R':(-.14,1.12,.20)},spine=10,crouch=.03,head=(12,0,0)))])
    cry=lambda i:P(tips={'L':(.10,1.56,.09,58),'R':(-.10,1.56,.09,58)},spine=6-8*(i%2),up=.05*(i%2),crouch=.05*(1-i%2),head=(-10,0,5*(-1)**i),feet={'L':(.07,.05*(i%2),.02),'R':(-.07,.05*(i%2),-.02)},toes={'L':22*(i%2),'R':22*(i%2)})
    clip('monkey_scream','Scream',78,[(3,P({'L':(.34,1.44,.24),'R':(-.34,1.44,.24)},spine=-12,head=(-14,0,0),up=.04))]+[(9+i*6,cry(i)) for i in range(9)]+[(66,P({'L':(.10,1.20,.22),'R':(-.10,1.20,.22)},spine=12,crouch=.05,head=(6,0,0)))])
    coo=lambda i:P(tips={'L':(.09,1.55,.085,50),'R':(.02,1.52,.105,30)},spine=16,tilt=9*(-1)**i,sway=.04*(-1)**i,crouch=.05,head=(8,0,14*(-1)**i),feet={'R':(-.06,.03,-.10)},toes={'R':30})
    clip('monkey_aww','Go soppy over something',118,[(12+i*15,coo(i)) for i in range(6)]+[(104,P({'L':(.10,1.10,.24),'R':(-.10,1.10,.24)},spine=10,head=(6,0,0)))])
    fold=lambda i:P({'L':(.30,1.02,.02),'R':(-.05+.07*(-1)**i,1.38,.42)},spine=10,head=(10,0,4*(-1)**i),feet={'L':(.12,0,.08),'R':(-.12,0,-.04)})
    clip('monkey_tell_off','Tell something off',84,[(10+i*6,fold(i)) for i in range(10)]+[(72,P(HIPS,head=(6,0,0),spine=2))])

def catching():
    low=dict(crouch=.44,spine=58,fwd=.02,head=(-26,0,0),feet={'L':(.17,0,.34),'R':(-.17,0,-.26)},toes={'R':34})
    clip('monkey_lunge','Make a grab for something small',50,[(6,P({'L':(.36,1.10,.10),'R':(-.36,1.10,.10)},crouch=.16,spine=20,head=(-8,0,0),feet=BAND)),(10,P({'L':(.20,.20,.86),'R':(-.20,.20,.86)},**low)),(14,P({'L':(.07,.16,.88),'R':(-.07,.16,.88)},**low)),(22,P({'L':(.07,.18,.84),'R':(-.07,.18,.84)},**low)),
        (32,P({'L':(.12,.70,.42),'R':(-.12,.70,.42)},crouch=.16,spine=30,head=(16,0,0),feet=BAND)),(41,P({'L':(.14,1.12,.30),'R':(-.14,1.12,.30)},crouch=.03,spine=8,head=(24,0,0),feet=BAND))],hits=[8,20])
    clip('monkey_reach_up','Reach for something above you',44,[(6,P({'L':(.22,1.30,.24),'R':(-.22,1.30,.24)},crouch=.14,head=(-20,0,0))),(11,P({'L':(.12,1.98,.28),'R':(-.12,1.98,.28)},up=.10,spine=-4,head=(-28,0,0),feet={'L':(.10,.13,0),'R':(-.10,.13,-.04)},toes={'L':30,'R':30})),(18,P({'L':(.09,1.94,.32),'R':(-.09,1.94,.32)},up=.06,head=(-26,0,0),feet={'L':(.10,.06,0),'R':(-.10,.06,-.04)},toes={'L':26,'R':26})),(28,P({'L':(.12,1.30,.32),'R':(-.12,1.30,.32)},crouch=.08,head=(4,0,0)))],hits=[8,20])
    # Across a table, a sofa or whatever else is in the way.
    lean=dict(spine=50,fwd=.10,crouch=.02,head=(-30,0,0),feet={'L':(.12,0,.12),'R':(-.12,.03,-.20)},toes={'R':40})
    clip('monkey_reach_over','Make a grab across a table',46,[(5,P({'L':(.32,1.24,.10),'R':(-.32,1.24,.10)},crouch=.08,spine=10,head=(-4,0,0),feet=BAND)),(9,P({'L':(.18,.98,.86),'R':(-.18,.98,.86)},**lean)),(13,P({'L':(.07,.94,.88),'R':(-.07,.94,.88)},**lean)),(22,P({'L':(.07,.98,.82),'R':(-.07,.98,.82)},**lean)),
        (31,P({'L':(.14,1.16,.40),'R':(-.14,1.16,.40)},spine=16,head=(12,0,0),feet=BAND))],hits=[7,20])
    # Out in front, as far away as it will go.
    away=lambda i,s=0:P({'L':(.105,1.24+.02*(i%2),.50),'R':(-.105,1.24+.02*((i+1)%2),.50)},spine=-12,chest=-3,twist=3*(-1)**i,head=(4,s,7*(-1)**i),crouch=.01)
    clip('monkey_hold','Hold a monkey at arm\'s length',40,[(i*5,away(i,14*(-1)**(i//2))) for i in range(8)]+[(39,away(0,14))],loop=True)
    walk=json.loads((ROOT/'animations/default/basic/walk.caj').read_text());top=away(0)
    walk['tracks']={j:r for j,r in walk['tracks'].items() if j in ('root','hips') or j[:4] in ('thig','shin','foot','toe_')}
    for j,v in top.items():
        if j not in walk['tracks'] and j!='root':walk['tracks'][j]=[[0,*v[:3]]]
    walk.update(name='Carry a monkey at arm\'s length',loop=True);(ROOT/'animations/default/prop/monkey_carry.caj').write_text(json.dumps(walk)+'\n')
    # Gently. It is only small.
    clip('monkey_toss','See something off through a window',56,[(0,away(0)),(8,P({'L':(.12,1.02,.22),'R':(-.12,1.02,.22)},crouch=.12,spine=18,fwd=-.04,head=(-6,0,0),feet={'L':(.12,0,.18),'R':(-.12,0,-.12)})),(12,P({'L':(.12,.98,.16),'R':(-.12,.98,.16)},crouch=.14,spine=18,fwd=-.05,head=(-6,0,0),feet={'L':(.12,0,.18),'R':(-.12,0,-.12)})),
        (18,P({'L':(.13,1.46,.52),'R':(-.13,1.46,.52)},spine=6,fwd=.05,head=(-4,0,0),feet={'L':(.12,0,.18),'R':(-.12,.02,-.14)},toes={'R':30})),(26,P({'L':(.18,1.50,.46),'R':(-.18,1.50,.46)},spine=4,fwd=.04,head=(-2,0,0),feet={'L':(.12,0,.18),'R':(-.12,0,-.12)})),
        (38,P({'R':(-.26,1.66,.30),'L':(.24,1.0,.06)},head=(0,0,6),feet=BAND)),(44,P({'R':(-.34,1.66,.28),'L':(.24,1.0,.06)},head=(0,0,-4),feet=BAND))],release=18)
    pat=lambda i:P({'L':(.17,.94+.05*(i%2),.12),'R':(-.17,.94+.05*((i+1)%2),.12)},spine=10,head=(24,14*(-1)**i,0))
    clip('monkey_where','Pat your pockets',104,[(8,P(tips={'L':(.05,1.66,.10,60),'R':(-.05,1.66,.10,60)},head=(6,0,0))),(18,P(tips={'L':(.05,1.80,.0,64),'R':(-.05,1.80,.0,64)},head=(8,0,0)))]+[(28+i*6,pat(i)) for i in range(6)]+[(70,P({'L':(.40,1.10,.24),'R':(-.40,1.10,.24)},spine=-2,head=(0,34,0))),(86,P({'L':(.40,1.10,.24),'R':(-.40,1.10,.24)},spine=-2,head=(0,-34,0)))])

def hat_back():
    """Catch it, have a look inside, and on it goes: taking one off, the other way round."""
    off=json.loads((ROOT/'animations/default/prop/take_off_hat.caj').read_text());last=58
    back=lambda rows:sorted([last-r[0],*r[1:]] for r in rows if r[0]<=last)
    tracks={j:back(r) for j,r in off['tracks'].items()}
    for j,r in tracks.items():
        if r[0][0]:r.insert(0,[0,*r[0][1:]])
    hat=dict(off['props'][0],keys=back(off['props'][0]['keys']),as_held=True,own_grip=True)
    if hat['keys'][0][0]:hat['keys'].insert(0,[0,*hat['keys'][0][1:]])
    new=dict(off,name='Put your hat back on',frames=last+1,tracks=tracks,props=[hat],on=last-1);new.pop('after',None)
    (ROOT/'animations/default/prop/put_on_hat.caj').write_text(json.dumps(new)+'\n')

if __name__=='__main__':
    hat_back()
    legs();climbed();unseated();startled();catching()
