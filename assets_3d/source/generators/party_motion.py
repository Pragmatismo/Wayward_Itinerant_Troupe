"""How to behave at a garden party: tea, champagne, croquet, bowing, being deaf on purpose and getting
lost in a hedge. Then the people who are being paid for it: trays, fiddles, shears, hoses and polish.

Needs the kits from party_props.py, garden_party.py, topiary.py and manor.py. Clips for one person are
in animations/default/prop, scenes for two and what guests do at things in animations/default/object,
and what staff do in animations/<style>_service.
"""
import json
import math
from pose_kit import HIP,ROOT,edge,matrix,minus,mul,node,plus,pose,stand,write
from pastime_motion import HIPS,P,at,clip,gone,left,prop,right,wave
from pastime_scenes import Scene
from shop_motion import FORMAT,HERE,START,act,loop,me

BEHIND={'L':(.06,.98,-.17),'R':(-.06,1.0,-.17)}
def euler(m):
    """Rows back to the pitch, yaw and roll that turned() and the game mean."""
    return [math.degrees(v) for v in (math.asin(max(-1,min(1,-m[1][2]))),math.atan2(m[0][2],m[2][2]),math.atan2(m[1][0],m[1][1]))]
def spun(pitch,yaw,roll,turn):
    """Tilted that way and then turned about its own long axis."""
    a=matrix(pitch,yaw,roll);b=matrix(0,turn,0);return [round(v,2) for v in euler([[sum(a[i][k]*b[k][j] for k in range(3)) for j in range(3)] for i in range(3)])]


# ------------------------------------------------------------------ one person
def manners():
    skirt={'L':(.36,.80,.10),'R':(-.36,.80,.10)}
    clip('curtsey','Curtsey',92,[(12,P(skirt,head=(4,0,0))),(30,P(skirt,crouch=.17,fwd=-.03,feet={'L':(.10,0,.07),'R':(.03,.03,-.24)},toes={'R':38},spine=8,head=(18,0,0))),(44,P(skirt,crouch=.18,fwd=-.03,feet={'L':(.10,0,.07),'R':(.03,.03,-.24)},toes={'R':38},spine=9,head=(20,0,3))),(64,P(skirt,head=(-4,0,0),spine=-2)),(78,P({'L':(.05,1.16,.17),'R':(-.05,1.16,.17)},head=(0,8,4)))])
    clip('bow_low','Bow',86,[(12,P({'R':(.02,1.08,.19),'L':(.08,.98,-.18)},head=(2,0,0))),(30,P({'R':(.02,.86,.40),'L':(.10,1.02,-.06)},spine=44,fwd=-.09,head=(10,0,0))),(44,P({'R':(.02,.85,.41),'L':(.10,1.02,-.06)},spine=46,fwd=-.09,head=(12,0,0))),(62,P({'R':(.02,1.08,.19),'L':(.08,.98,-.18)},spine=-3,head=(-6,0,0)))])
    clip('raise_your_hat','Touch your hat',70,[(12,P(tips={'R':(-.095,1.745,.12,60)},head=(2,0,0))),(24,P(tips={'R':(-.095,1.715,.15,60)},spine=9,head=(14,8,0))),(34,P(tips={'R':(-.095,1.715,.15,60)},spine=9,head=(14,8,0))),(46,P({'R':(-.34,1.44,.24)},spine=-1,head=(-4,4,0)))])
    clip('mind_your_hat','Hold on to your hat',110,[(10,P(tips={'R':(-.10,1.78,.06,64),'L':(.13,1.75,.02,60)},head=(-6,0,4),spine=-4))]+[(18+i*9,P(tips={'R':(-.10,1.78,.06,64),'L':(.13,1.75,.02,60)},head=(-8+6*(i%2),8*(-1)**i,5*(-1)**i),spine=-7+4*(i%2),tilt=5*(-1)**i,sway=.03*(-1)**i,crouch=.03)) for i in range(8)]+[(98,P(tips={'R':(-.10,1.80,.06,64)},head=(2,0,0)))])
    clip('polite_applause','Applaud politely',98,[(12,P({'L':(.05,1.20,.24),'R':(-.12,1.27,.24)},head=(0,0,4)))]+[(18+i*6,P({'L':(.045,1.20,.24),'R':(-.045-.055*(i%2),1.235+.03*(i%2),.25)},head=(1,-8,4))) for i in range(11)]+[(88,P({'L':(.05,1.16,.22),'R':(-.05,1.16,.22)},head=(2,10,0)))])
    clip('look_down_your_nose','Look down your nose',104,[(14,P(HIPS,spine=-5,head=(-14,0,0))),(34,P(HIPS,spine=-7,head=(-20,-4,0))),(48,P(HIPS,spine=-7,head=(-18,0,6))),(56,P(HIPS,spine=-7,head=(-18,0,-4))),(70,P({'R':(-.02,1.30,.20),'L':(.21,1.0,-.02)},spine=-6,head=(-16,34,0),twist=8)),(90,P({'R':(-.02,1.26,.20)},spine=-4,head=(-10,38,0),twist=10))])
    clip('doze_standing','Rest your eyes',216,[(24,P(BEHIND,head=(14,0,0),spine=3))]+[(44,P(BEHIND,head=(26,0,8),spine=6,sway=.02)),(76,P(BEHIND,head=(32,0,12),spine=9,tilt=4,sway=.05)),(104,P(BEHIND,head=(34,0,-8),spine=10,tilt=-3,sway=-.03)),(136,P(BEHIND,head=(36,0,12),spine=13,tilt=7,sway=.07,fwd=.03)),(144,P({'L':(.30,1.05,.20),'R':(-.30,1.05,.20)},head=(-16,0,0),spine=-7,crouch=.04)),(154,P({'L':(.24,1.02,.10),'R':(-.24,1.02,.10)},head=(-4,34,0),spine=-3)),(172,P(BEHIND,head=(-4,-32,0),spine=-3)),(196,P(BEHIND,head=(-6,0,0),spine=-4))])
    # A chain that size has to be shown to people from several sides.
    lapel=lambda k=0:P(tips={'L':(.10,1.30,.17,58),'R':(-.10,1.30,.17,58)},spine=-9-k,head=(-8,0,0),up=.0)
    clip('admire_your_own_chain','Be important',150,[(16,lapel()),(30,lapel(3)),(42,P(tips={'L':(.10,1.30,.17,58),'R':(-.10,1.30,.17,58)},spine=-10,twist=20,head=(-8,18,0))),(66,P(tips={'L':(.10,1.30,.17,58),'R':(-.10,1.30,.17,58)},spine=-10,twist=-20,head=(-8,-18,0))),(84,lapel()),(96,P(tips={'R':(-.02,1.22,.20,40),'L':(.03,1.20,.20,40)},spine=2,head=(24,0,0))),(112,P(tips={'R':(-.02,1.23,.20,40),'L':(.05,1.20,.20,40)},spine=2,head=(26,0,6))),(130,lapel(2))])
    clip('which_way','Is it this way?',156,[(14,P(HIPS,head=(0,40,0))),(28,P(HIPS,head=(0,-40,0))),(42,P({'R':(-.50,1.36,.30),'L':(.21,1.0,-.02)},twist=-18,head=(0,-34,0))),(56,P({'R':(-.50,1.36,.30),'L':(.21,1.0,-.02)},twist=-18,head=(4,24,0))),(72,P({'L':(.50,1.36,.30),'R':(-.21,1.0,-.02)},twist=18,head=(0,34,0))),(86,P({'L':(.50,1.36,.30),'R':(-.21,1.0,-.02)},twist=18,head=(4,-24,0))),(104,P(tips={'R':(-.05,1.80,.05,64)},head=(14,0,8))),(112,P(tips={'R':(-.02,1.81,.05,64)},head=(14,0,8))),(120,P(tips={'R':(-.06,1.80,.05,64)},head=(14,0,8))),(138,P({'L':(.34,1.06,.24),'R':(-.34,1.06,.24)},head=(-6,0,-6),spine=-3))])
    cup_=dict(L=(.060,1.60,.150,50),R=(-.060,1.60,.150,50))
    up=lambda h:P({'L':(.24,1.50,.20),'R':(-.24,1.50,.20)},up=h,head=(-6,0,0),toes={'L':24 if h<.05 else 40,'R':24 if h<.05 else 40})
    clip('call_over_the_hedge','Call over the hedge',150,[(12,P(tips=cup_,spine=-2,head=(-6,0,0))),(26,P(tips=cup_,spine=-3,head=(-8,0,0),twist=12,crouch=.02)),(40,P(tips=cup_,spine=-2,head=(-6,0,0),twist=-12))]+[r for i in range(3) for r in ((54+i*20,P({'L':(.22,1.05,.08),'R':(-.22,1.05,.08)},crouch=.15,spine=12,head=(-14,0,0))),(61+i*20,up(.17)),(66+i*20,up(.02)))]+[(132,P(HIPS,head=(10,0,0),spine=8))])
    clip('take_a_bow_to_yourself','Practise your speech',150,[(14,P({'R':(-.10,1.20,.28),'L':(.08,1.02,-.16)},head=(18,0,0),spine=3)),(40,P({'R':(-.36,1.36,.34),'L':(.08,1.02,-.16)},head=(-8,-14,0),spine=-4)),(58,P({'R':(-.04,1.28,.22),'L':(.08,1.02,-.16)},head=(-4,0,0),spine=-2)),(76,P({'R':(-.34,1.60,.24),'L':(.30,1.30,.28)},head=(-14,0,0),spine=-7)),(92,P({'R':(-.34,1.60,.24),'L':(.30,1.30,.28)},head=(-14,10,0),spine=-7)),(112,P({'R':(-.10,1.20,.28),'L':(.08,1.02,-.16)},head=(24,0,0),spine=6)),(130,P({'R':(-.03,1.44,.18),'L':(.08,1.02,-.16)},head=(10,0,5),spine=3))])

def holding():
    # Everything that is drunk goes to the lips with a little finger out, which cannot be seen from here.
    low=lambda f,x=-.15,y=-.42,z=.19:[f,'mouth',x,y,z,0,0,0,1,0]
    arm=lambda **k:P({'R':(-.15,1.18,.24),'L':(.06,.99,-.16)},**k)
    clip('sip_champagne','Sip champagne',150,[(14,arm()),(34,arm(head=(-5,0,0),spine=-2)),(58,arm(head=(-9,0,0),spine=-4)),(74,arm(head=(-2,18,4))),(96,arm(head=(-2,-20,-4))),(118,arm(head=(-9,0,0),spine=-4)),(134,arm(head=(2,0,0)))],
        [prop('champagne_flute',[low(0),low(14),[34,'mouth',-.01,-.112,.205,-48,0,0,1,0],[58,'mouth',-.01,-.100,.212,-58,0,0,1,0],low(74),low(100),[116,'mouth',-.01,-.100,.212,-58,0,0,1,0],[122,'mouth',-.01,-.100,.212,-58,0,0,1,0],low(136),low(149)],R=[0,.075,0,0,0,0])])
    saucer=dict(R=[.060,.045,0,0,0,40],L=[-.050,.008,0,0,0,-60])
    rest=lambda f:[f,'mouth',0,-.40,.24,0,0,0,1,1];sip=lambda f,k=0:[f,'mouth',0,-.040,.112,-22-k,0,0,1,1]
    two=lambda **k:P({'R':(-.12,1.20,.25),'L':(.10,1.18,.25)},**k)
    clip('sip_tea','Drink your tea',176,[(14,two(head=(8,0,0))),(40,two(head=(2,0,0))),(60,two(head=(-5,0,0),spine=-2)),(80,two(head=(2,16,3))),(104,two(head=(2,-18,-3))),(128,two(head=(-6,0,0),spine=-3)),(150,two(head=(8,0,0)))],
        [prop('teacup',[rest(0),rest(14),sip(38),sip(58,14),rest(78),rest(106),sip(124),sip(138,14),rest(156),rest(175)],**saucer)])
    # Over one shoulder, going one way and then the other.
    hold=lambda **k:P({'R':(-.20,1.16,.17),'L':(.21,1.0,-.02)},**k)
    turn=[(0,0),(16,20),(40,95),(64,-20),(88,-110),(112,10),(136,100),(160,-10),(184,-70),(199,0)]
    keys=[]
    for (f,a),(g,b) in zip(turn,turn[1:]):
        for k in range(f,g,6):u=(k-f)/(g-f);u=u*u*(3-2*u);keys.append(at(k,-.20,1.17,.17,*spun(-34,0,8,a+(b-a)*u),1,0))
    keys.append(at(199,-.20,1.17,.17,*spun(-34,0,8,0),1,0))
    clip('twirl_a_parasol','Twirl your parasol',200,[(16,hold(sway=.03,head=(0,10,4))),(40,hold(sway=.05,tilt=3,head=(-3,24,6))),(88,hold(sway=-.04,tilt=-3,head=(-3,-20,-6))),(136,hold(sway=.05,tilt=3,head=(-4,20,6))),(180,hold(head=(0,0,0)))],[prop('lace_parasol',keys,R=[0,0,0,0,0,0],state='Open')])
    face=lambda i,**k:P({'R':(-.06+.02*(i%2),1.36,.27),'L':(.21,1.0,-.02)},head=(-6,6*math.sin(i*.6),3),spine=-2,**k)
    clip('fan_yourself','Fan yourself',150,[(12,face(0))]+[(18+i*6,face(i)) for i in range(19)]+[(138,P({'R':(-.16,1.10,.22)}))],
        [prop('lace_fan',[at(0,-.16,1.0,.18,20,0,0,1,0),at(12,-.07,1.37,.27,-8,0,8,1,0)]+[at(18+i*6,-.06+.02*(i%2),1.37,.27,-22 if i%2 else 14,20*(-1)**i,10,1,0) for i in range(19)]+[at(138,-.16,1.08,.22,20,0,0,1,0),at(149,-.16,1.0,.18,20,0,0,1,0)],R=[0,0,0,0,0,0])])
    # It is a very good trumpet. He heard you the first time.
    ear=lambda f,k=0:[f,'mouth',-.092,.045,-.085+k,*spun(92,-22,0,180),1,0]
    lean=lambda **k:P({'R':(-.22,1.60,.12),'L':(.21,1.0,-.02)},**k)
    clip('listen_through_a_trumpet','Eh?',170,[(18,lean(head=(2,20,-6))),(34,lean(spine=14,head=(-4,24,-10),fwd=.0)),(60,lean(spine=17,head=(-4,26,-12))),(76,lean(spine=16,head=(-2,20,-8))),(88,lean(spine=16,head=(-6,28,-12))),(112,P({'R':(-.22,1.24,.22),'L':(.21,1.0,-.02)},spine=-6,head=(-8,0,0))),(120,P({'R':(-.22,1.24,.22),'L':(.21,1.0,-.02)},spine=-6,head=(-8,14,0))),(128,P({'R':(-.22,1.24,.22),'L':(.21,1.0,-.02)},spine=-6,head=(-8,-14,0))),(136,P({'R':(-.22,1.24,.22),'L':(.21,1.0,-.02)},spine=-6,head=(-8,12,0))),(154,P({'R':(-.20,1.06,.20)}))],
        [prop('ear_trumpet',[at(0,-.24,.94,.10,0,0,0,1,0),at(10,-.24,1.30,.20,20,0,0,1,0),ear(20),ear(60,.004),ear(94),at(110,-.22,1.18,.24,10,0,0,1,0),at(154,-.22,1.02,.18,0,0,0,1,0),at(169,-.24,.94,.10,0,0,0,1,0)],R=[0,.09,.01,0,0,0])])
    # Everything goes in the book. Names will be changed, and not enough.
    jot=lambda i,y=0,**k:P({'L':(.10,1.10,.26),'R':(-.05,1.16,.28)},head=(22-26*(1 if y else 0),y,0),spine=4,**k)
    look=[(18,jot(0)),(40,jot(1,34)),(54,jot(1,34)),(66,jot(0)),(96,jot(0)),(110,jot(1,-36)),(122,jot(1,-36)),(134,jot(0)),(160,P({'L':(.04,1.14,.17),'R':(-.04,1.16,.18)},head=(-6,0,0),spine=-3)),(174,P({'L':(.04,1.14,.17),'R':(-.04,1.16,.18)},head=(-8,16,6),spine=-3))]
    book=[at(0,.10,.92,.16,-20,0,0,0,1),at(18,.03,1.13,.30,-52,0,0,0,1),at(146,.03,1.13,.30,-52,0,0,0,1),at(158,.0,1.14,.21,-86,0,0,0,1),at(178,.0,1.14,.21,-86,0,0,0,1),at(191,.10,.92,.16,-20,0,0,0,1)]
    def scribble(f):return at(f,-.015+.014*math.sin(f*1.7),1.165+.010*math.cos(f*1.1),.302,24,0,30,1,0)
    pencil=[at(0,-.14,.92,.16,24,0,20,1,0),at(16,-.02,1.165,.305,24,0,30,1,0)]+[scribble(f) for f in range(20,39,3)]+[at(42,-.05,1.20,.28,24,0,30,1,0),at(62,-.05,1.20,.28,24,0,30,1,0)]+[scribble(f) for f in range(66,107,3)]+[at(112,-.05,1.20,.28,24,0,30,1,0),at(126,-.05,1.20,.28,24,0,30,1,0)]+[scribble(f) for f in range(132,146,3)]+[at(158,-.08,1.18,.22,24,0,60,1,0),at(178,-.08,1.18,.22,24,0,60,1,0),at(191,-.14,.92,.16,24,0,20,1,0)]
    clip('take_notes','Make a note of that',192,look,[prop('puzzle_book',book,L=[.07,.003,.04,90,0,0]),prop('pencil',pencil,R=[0,.045,0,0,0,0])])
    peer=lambda **k:P({'R':(-.10,1.30,.30),'L':(.10,1.02,-.16)},spine=30,fwd=-.06,**k)
    clip('disapprove_of_a_rose','Find fault with it',164,[(16,P(BEHIND,spine=8,head=(12,0,0))),(36,peer(head=(-6,0,0))),(52,peer(head=(-6,16,8))),(68,peer(head=(-6,-16,-8))),(86,P({'R':(-.03,1.42,.19),'L':(.10,1.02,-.16)},spine=-4,head=(-6,0,5))),(98,P({'R':(-.03,1.42,.19),'L':(.10,1.02,-.16)},spine=-4,head=(-6,16,0))),(106,P({'R':(-.03,1.42,.19),'L':(.10,1.02,-.16)},spine=-4,head=(-6,-16,0))),(114,P({'R':(-.03,1.42,.19),'L':(.10,1.02,-.16)},spine=-4,head=(-6,14,0))),(134,P({'R':(-.30,1.10,.22),'L':(.30,1.10,.22)},spine=-3,head=(-4,0,-6)))])

def trays():
    """Offering one, being offered one, and walking about with one."""
    T=dict(R=[-.02,-.012,-.02,68,0,0],L=[.02,-.012,-.02,68,0,0]);Z=[0,0,0]
    high=lambda f:at(f,-.27,1.36,.17,*Z,1,0);out=lambda f,y=1.10:at(f,-.02,y,.46,*Z,1,1)
    back={'L':(.09,1.0,-.17)}
    give=lambda **k:P({'R':(-.16,1.06,.36),'L':(.16,1.06,.36)},**k)
    clip('offer_tray','Offer the tray round',128,[(12,P({**back,'R':(-.27,1.30,.15)},head=(2,0,0))),(30,give(spine=16,head=(4,0,0),fwd=-.04)),(56,give(spine=20,head=(6,0,0),fwd=-.05)),(84,give(spine=17,head=(0,0,3),fwd=-.04)),(106,P({**back,'R':(-.27,1.30,.15)},head=(6,0,0)))],[prop('silver_tray',[high(0),high(12),out(30),out(56,1.07),out(84),high(106),high(127)],variant='Champagne',**T)])
    low=lambda f:[f,'mouth',-.15,-.42,.19,0,0,0,1,0]
    clip('take_a_glass','Help yourself',150,[(16,P(head=(12,0,0))),(34,P({'R':(-.06,1.18,.44)},spine=8,head=(16,0,0))),(56,P({'R':(-.15,1.18,.24)},head=(2,0,0))),(72,P({'R':(-.15,1.18,.24)},head=(6,0,3))),(96,P({'R':(-.15,1.18,.24)},head=(-6,0,0),spine=-3)),(118,P({'R':(-.15,1.18,.24)},head=(2,10,0)))],
        [prop('champagne_flute',[gone(0),gone(35),at(36,-.04,1.11,.46,0,0,0,1,0),low(56),low(72),[92,'mouth',-.01,-.112,.205,-50,0,0,1,0],[104,'mouth',-.01,-.100,.212,-58,0,0,1,0],low(122),low(149)],R=[0,.075,0,0,0,0])])
    clip('take_a_nibble','Just the one',146,[(16,P(head=(12,0,0))),(34,P({'R':(-.06,1.14,.46)},spine=9,head=(18,0,0))),(54,P(tips={'R':(-.01,1.585,.125,40)},head=(2,0,0)))]+[(62+i*7,P(tips={'R':(-.05,1.44,.19,40)},head=(2+4*(i%2),0,0))) for i in range(6)]+[(114,P(tips={'R':(-.01,1.585,.125,40)},head=(-2,0,4))),(130,P({'L':(.05,1.14,.2),'R':(-.05,1.14,.2)},head=(4,0,0)))])
    def carry(name,title,props,arms):
        for prefix,base in (('carry_','walk'),('hold_','idle')):
            d=json.loads((ROOT/('animations/default/basic/%s.caj'%base)).read_text());n=d['frames'];d['name']={'carry_':'Walk with ','hold_':'Wait with '}[prefix]+title
            still=pose([0,HIP,0],hands=arms) if arms else {}
            for j in still:
                if any(j=='%s_%s'%(b,s) for s in arms for b in ('upper_arm','forearm','hand')):d['tracks'][j]=[[0,*[round(v,2) for v in still[j][:3]]]]
            d['props']=props(prefix,n)
            (ROOT/('animations/default/prop/%s%s.caj'%(prefix,name))).write_text(json.dumps(d)+'\n')
    bob=lambda prefix,n,f:.008*math.sin(4*math.pi*f/n) if prefix=='carry_' else 0.
    keyed=lambda make:lambda prefix,n:make(prefix,n,range(0,n,3) if prefix=='carry_' else (0,))
    carry('silver_tray','a silver tray',keyed(lambda p,n,fs:[prop('silver_tray',[at(f,-.27,1.36+bob(p,n,f),.17,*Z,1,0) for f in fs],variant='Champagne',**T)]),{'L':(.09,1.0,-.17)})
    carry('lace_parasol','a parasol',keyed(lambda p,n,fs:[prop('lace_parasol',[at(f,-.19,1.15+bob(p,n,f),.17,-30,0,8+3*math.cos(2*math.pi*f/n),1,0) for f in fs],R=[0,0,0,0,0,0],state='Open')]),None)
    carry('champagne_flute','a glass of champagne',keyed(lambda p,n,fs:[prop('champagne_flute',[at(f,-.17,1.14+bob(p,n,f),.25,*Z,1,0) for f in fs],R=[0,.075,0,0,0,0])]),None)
    carry('teacup','a cup of tea',keyed(lambda p,n,fs:[prop('teacup',[at(f,.02,1.15+bob(p,n,f),.27,*Z,1,1) for f in fs],R=[.060,.045,0,0,0,40],L=[-.050,.008,0,0,0,-60])]),None)
    carry('party_cake','a cake',keyed(lambda p,n,fs:[prop('party_cake',[at(f,0,1.02+bob(p,n,f),.36,2*math.cos(4*math.pi*f/n) if p=='carry_' else 0,0,2.5*math.sin(2*math.pi*f/n) if p=='carry_' else 0,1,1) for f in fs],R=[-.12,.088,-.02,60,0,0],L=[.12,.088,-.02,60,0,0])]),None)
    carry('croquet_mallet','a mallet over one shoulder',keyed(lambda p,n,fs:[prop('croquet_mallet',[at(f,-.20,1.12+bob(p,n,f),.22,-142,0,6,1,0) for f in fs],R=[0,0,0,0,0,0])]),None)


# ------------------------------------------------------------------ two people
def together():
    G=1.0;S='standing'
    s=Scene('activity_garden_manners','Being introduced',{S:(P(),P())},slots=[0,0,G,180],space={'radius':.45})
    skirt={'L':(.36,.80,.10),'R':(-.36,.80,.10)};dip=lambda:P(skirt,crouch=.16,fwd=-.03,feet={'L':(.10,0,.07),'R':(.03,.03,-.24)},toes={'R':38},spine=8,head=(16,0,0))
    bow=lambda k=34:P({'R':(.02,.92,.34),'L':(.10,1.02,-.08)},spine=k,fwd=-.14,head=(6,0,0))
    s.act('how_do_you_do','How do you do',S,S,140,[(14,(P(skirt),P({'R':(.02,1.08,.19),'L':(.08,.98,-.18)}))),(36,(dip(),bow())),(50,(dip(),bow(36))),(72,(P(skirt,head=(-3,0,0)),P({'R':(.02,1.08,.19),'L':(.08,.98,-.18)},spine=-3,head=(-3,0,0)))),(92,(P({'L':(.05,1.16,.17),'R':(-.05,1.16,.17)},head=(0,0,5)),P(BEHIND,spine=-4,head=(-2,0,-4)))),(120,(P({'L':(.05,1.16,.17),'R':(-.05,1.16,.17)},head=(4,0,-4)),P(BEHIND,spine=-2,head=(6,0,3))))])
    lean=lambda q,z:P({'L':(.17,1.36,.44),'R':(-.17,1.36,.44)},spine=9,fwd=.17,sway=.07*q,head=(-2,16*q,8*q),feet={'L':(.10,0,.13 if q>0 else .04),'R':(-.10,0,.04 if q>0 else .13)})
    s.act('air_kiss','Mwah. Mwah.',S,S,112,[(16,(P({'L':(.26,1.30,.34),'R':(-.26,1.30,.34)},head=(-4,0,6)),P({'L':(.26,1.30,.34),'R':(-.26,1.30,.34)},head=(-4,0,-6)))),(34,(lean(1,0),lean(1,0))),(44,(lean(1,0),lean(1,0))),(58,(lean(-1,0),lean(-1,0))),(68,(lean(-1,0),lean(-1,0))),(90,(P({'L':(.20,1.24,.26),'R':(-.20,1.24,.26)},spine=-4,head=(-6,0,4)),P({'L':(.20,1.24,.26),'R':(-.20,1.24,.26)},spine=-4,head=(-6,0,-4))))])
    # Behind a hand, and only what everybody already knows.
    say=lambda y=0:P(tips={'R':(-.075,1.61,.165,70)},spine=14,fwd=.10,sway=.10,head=(-2,18+y,4));hear=lambda:P({'L':(.05,1.14,.20),'R':(-.05,1.14,.20)},spine=8,fwd=.06,sway=.04,head=(6,30,-8))
    gasp=lambda:P(tips={'R':(-.02,1.58,.135,44),'L':(.03,1.34,.17,40)},spine=-9,head=(-14,0,0));well=lambda:P(HIPS,spine=-3,head=(4,0,8))
    s.act('scandal','Repeat something shocking',S,S,190,[(16,(P(head=(0,60,0)),P(head=(0,-20,0)))),(30,(P(head=(0,-60,0)),P(head=(0,10,0)))),(48,(say(),hear())),(66,(say(6),hear())),(84,(say(-4),hear())),(96,(P({'R':(-.14,1.30,.24)},head=(-2,0,4)),gasp())),(124,(well(),gasp())),(142,(P(HIPS,spine=-3,head=(12,0,8)),P({'L':(.06,1.16,.18),'R':(-.06,1.2,.18)},spine=12,head=(4,0,4)))),(154,(P(HIPS,spine=-3,head=(-2,0,8)),P({'L':(.06,1.16,.18),'R':(-.06,1.2,.18)},spine=16,head=(-2,0,4)))),(170,(well(),P(head=(6,0,-4))))])
    brim=lambda **k:P(tips={'R':(-.10,1.78,.08,62),'L':(.10,1.78,.08,62)},**k);up_=lambda i:P({'R':(-.05,1.34,.22),'L':(.21,1.0,-.02)},head=(-16,6*(-1)**i,5*(-1)**i),spine=-5)
    s.act('compare_hats','Compare hats',S,S,210,[(16,(brim(head=(4,0,0)),up_(0))),(34,(brim(head=(4,34,0),twist=10),up_(1))),(56,(brim(head=(4,-34,0),twist=-10),up_(0))),(76,(P({'L':(.26,1.24,.28),'R':(-.26,1.24,.28)},head=(-4,0,4)),up_(1))),(98,(up_(0),brim(head=(4,0,0)))),(116,(up_(1),brim(head=(4,34,0),twist=10))),(138,(up_(0),brim(head=(4,-34,0),twist=-10))),(158,(P(HIPS,head=(-8,0,0),spine=-4),P(HIPS,head=(-8,0,0),spine=-4))),(176,(P(HIPS,head=(-10,40,0),spine=-5),P(HIPS,head=(-10,40,0),spine=-5)))])
    flute=dict(R=[0,.075,0,0,0,0]);lo=lambda f:[f,'mouth',-.14,-.42,.20,0,0,0,1,0];mid=lambda f:[f,'mouth',.055,-.20,.375,0,0,10,1,0];sp=lambda f:[f,'mouth',-.01,-.100,.212,-56,0,0,1,0]
    arm=lambda **k:P({'R':(-.15,1.18,.24),'L':(.06,.99,-.16)},**k)
    s.act('chink','Your very good health',S,S,136,[(14,(arm(),arm())),(32,(arm(head=(-2,0,5)),arm(head=(-2,0,5)))),(42,(arm(head=(-2,0,5)),arm(head=(-2,0,5)))),(66,(arm(head=(-9,0,0),spine=-4),arm(head=(-9,0,0),spine=-4))),(84,(arm(head=(-9,0,0),spine=-4),arm(head=(-9,0,0),spine=-4))),(108,(arm(head=(2,0,4)),arm(head=(2,0,-4))))],
        {r:[prop('champagne_flute',[lo(0),lo(14),mid(32),mid(42),sp(64),sp(84),lo(108),lo(135)],**flute)] for r in ('guest','partner')})
    s.save()

    # Round and round. One hand held out, one at the waist, and three steps to a bar.
    G=.62;mid_=[0,0,G/2]
    s=Scene('activity_waltz','Waltzing',{S:(P(),P())},slots=[0,0,G,180],space={'radius':.95})
    def lead(i,part):
        """The one who goes forwards, then the one who does not. i is in steps, six to a turn's half."""
        rise=(0,.012,.030)[i%3];foot=i%2;step=.13 if i%3==0 else .05
        f={'L':(.10,rise*.4,step if foot==0 else -step*.5),'R':(-.10,rise*.4,step if foot==1 else -step*.5)}
        tilt=3*math.sin(math.pi*i/3)
        if part==0:p=P({'L':(.50,1.38,G/2),'R':(-.19,1.12,G-.10)},feet=f,crouch=.018-rise,spine=-3,tilt=tilt,head=(-4,-16,0),toes={'L':12,'R':12} if i%3==2 else None)
        else:p=P({'R':(-.50,1.38,G/2),'L':(.20,1.42,G-.14)},feet={'L':(.10,rise*.4,-step if foot==1 else step*.5),'R':(-.10,rise*.4,-step if foot==0 else step*.5)},crouch=.018-rise,spine=-5,tilt=-tilt,head=(-6,-22,0),toes={'L':12,'R':12} if i%3==2 else None)
        return p
    def swung(p,turn,own):
        """Everybody about the point between them, in each one's own axes."""
        r=p['root'];c=[0,0,G/2];m=matrix(0,turn);q=dict(p);q['root']=[r[0],r[1]+turn,r[2],*plus(c,mul(m,minus(r[3:],c)))];return q
    keys=[(18,(lead(0,0),lead(0,1)))];f=18
    for i in range(1,25):f+=8;keys.append((f,(swung(lead(i,0),-30*i,0),swung(lead(i,1),-30*i,1))))
    last=f;full=-720
    off=[(last+16,(swung(P({'L':(.30,1.20,.24)},spine=-3),full,0),swung(P({'R':(-.30,1.20,.24)},spine=-3),full,1))),(last+36,(swung(P({'R':(.02,.92,.34),'L':(.10,1.02,-.08)},spine=30,fwd=-.12,head=(6,0,0)),full,0),swung(P({'L':(.36,.80,.10),'R':(-.36,.80,.10)},crouch=.14,fwd=-.03,feet={'L':(.10,0,.07),'R':(.03,.03,-.24)},toes={'R':38},spine=8,head=(14,0,0)),full,1)))]
    s.act('waltz','Waltz',S,S,last+62,keys+off,loop_start=18,loop_end=last,repeat_seconds=[14,40])
    s.act('waltz_badly','Waltz on somebody’s foot',S,S,150,[(18,(lead(0,0),lead(0,1))),(26,(lead(1,0),lead(1,1))),(34,(lead(2,0),lead(2,1))),(42,(lead(3,0),lead(3,1))),(50,(P({'L':(.44,1.30,.26),'R':(-.30,1.20,.30)},spine=-5,head=(-8,0,0)),P({'L':(.10,.52,.22),'R':(-.12,.54,.24)},spine=26,crouch=.05,feet={'R':(-.08,.34,.16)},head=(-6,0,0)))),(66,(P(tips={'R':(-.02,1.58,.135,44)},head=(6,0,0)),P({'L':(.10,.52,.22),'R':(-.12,.54,.24)},spine=26,crouch=.05,up=.03,feet={'R':(-.08,.36,.16)},head=(-6,0,4)))),(82,(P({'L':(.28,1.16,.28),'R':(-.28,1.16,.28)},spine=6,head=(8,0,5)),P({'L':(.10,.52,.22),'R':(-.12,.54,.24)},spine=26,crouch=.05,feet={'R':(-.08,.34,.16)},head=(-6,0,-4)))),(108,(P({'L':(.28,1.16,.28),'R':(-.28,1.16,.28)},spine=8,head=(12,0,-5)),P(HIPS,head=(-4,0,0)))),(128,(P(head=(14,0,0)),P(HIPS,head=(-6,16,6))))])
    s.save()


# ------------------------------------------------------------------ croquet
def place(x,z,yaw,R=None,L=None,feet=None,**k):
    """Somebody standing at a place, with hands and feet given from where they are."""
    m=matrix(0,yaw);to=lambda q:plus([x,0,z],mul(m,list(q)))
    f={'L':(.095,0,0),'R':(-.095,0,0)};f.update(feet or {});h={s:to(q) for s,q in (('L',L),('R',R)) if q}
    down=k.pop('down',0);fwd=k.pop('fwd',0)
    return pose(to((0,HIP-.012-down,fwd)),yaw,feet={s:to(q) for s,q in f.items()},hands=h or None,**k)
def stroll(points,f0,step=9,**k):
    """Ordinary steps from one place to the next: [(x, z, yaw)]. Returns poses, and when they end."""
    out=[];f=f0
    for i,(x,z,yaw) in enumerate(points):
        a,b=('L','R') if i%2 else ('R','L');s={'L':.095,'R':-.095}
        out.append((f,place(x,z,yaw,feet={a:(s[a],0,.17),b:(s[b],.05,-.17)},toes={b:22},R=(-.24,.86,.10 if a=='L' else -.08),L=(.24,.86,-.08 if a=='L' else .10),**k)));f+=step
    return out,f

BLUE=dict(R=[0,-.03,0,0,0,0],L=[0,.09,0,0,0,0])
def croquet():
    """From behind the ball. It goes through, or it does not, and either way it has to be fetched."""
    far=1.70;feet={'L':(.19,0,-.02),'R':(-.19,0,-.02)}
    def addr(lean=26,head=(16,0,0),x=0):
        return pose([x,HIP-.05,-.12],0,feet=feet,hands={'R':(-.02,.86,.20),'L':(.02,.98,.18)},spine=lean,head=head)
    mall=lambda f,a,y=.86,z=.20:at(f,0,y,z,a,0,0,1,1)
    ball=lambda f,z,x=0,r=0:at(f,x,.047,z,r,0,0)
    away=lambda f:at(f,-.30,.80,.10,20,0,0,1,0)
    swing=[(14,me(head=(10,0,0),spine=6)),(26,addr(30)),(40,addr(28,(-6,0,0))),(54,addr(28,(22,0,0))),(64,addr(27,(20,0,0))),(74,addr(30,(22,0,0))),(80,addr(26,(14,0,0))),(90,addr(20,(-2,0,0)))]
    club=[away(0),away(10),mall(26,2),mall(40,0),mall(54,4),mall(64,26),mall(72,2),mall(80,-34),mall(92,-20)]
    start=[gone(0),gone(18),(ball(19,.34))]
    def fetch(f0,spot,joy):
        """Round the hoop, down, back again, and nobody says a word."""
        x,z=spot;out=[(-.06,.35,-14),(-.24,.95,-14),(-.36,1.55,4)]+([(-.28,z-.30,30)] if z>1.9 else [])
        there,f=stroll(out,f0);bx,bz,by=out[-1];face=math.degrees(math.atan2(x-bx,z-bz))
        pick=[(f+8,place(bx,bz,face,R=(-.08,.10,.34),L=(.16,.62,.22),spine=58,down=.16,fwd=-.10,head=(10,0,0),feet={'L':(.12,0,.14),'R':(-.12,0,-.10)})),(f+16,place(bx,bz,face,R=(-.08,.09,.36),L=(.16,.62,.22),spine=60,down=.18,fwd=-.10,head=(10,0,0),feet={'L':(.12,0,.14),'R':(-.12,0,-.10)})),(f+30,place(bx,bz,face+80,R=(-.12,1.02,.22),head=(6,0,0)))]
        home,g=stroll([(-.40,1.35,176),(-.30,.75,172),(-.10,.18,184)] if z<=1.9 else [(-.42,1.95,178),(-.40,1.35,176),(-.28,.75,172),(-.10,.18,184)],f+40)
        turn=[(g+4,place(0,0,240)),(g+14,place(0,0,310))]
        return there+pick+home+turn,f+16,g+30
    d=dict(format=FORMAT,asset='croquet_hoop',roles=['guest'],slots={'behind':{'guest':[0,0,far,180]},'other_side':{'guest':[0,0,-far,0]}},occupancy='exclusive',start='standing',variants={},nodes={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(4,8,0),spine=1))],96)},actions={})
    def shot(key,label,goes,spot,then,**extra):
        f0=then[-1][0]+10;body,got,end=fetch(f0,spot,None)
        rows=[*start,ball(77,.34),*goes]
        if rows[-1][0]<got:rows.append(ball(got,spot[1],spot[0],rows[-1][5]))
        rows+=[gone(got+1)]
        d['actions'][key]=act(label,end+1,swing+then+body,[prop('croquet_mallet',club+[at(106,-.24,.80,.10,14,0,0,1,0),at(107,-.24,.80,.10,14,0,0,1,0),gone(f0-2)],**BLUE),prop('croquet_ball',rows,R=[0,0,0,0,0,0])],**extra)
    roll=lambda f0,z0,z1,n=9,x=0:[ball(f0+i*6,z0+(z1-z0)*(1-(1-i/n)**2),x*(i/n)**2,(i*70)%180) for i in range(n+1)]
    shot('through','Through the hoop',roll(80,.40,2.75),(0,2.75),[(120,me(head=(-4,0,0),spine=-2)),(136,me(R=(-.34,1.62,.10),L=(.20,1.0,.02),head=(-10,0,0),spine=-5)),(148,me(R=(-.34,1.72,.10),L=(.20,1.0,.02),head=(-10,0,0),spine=-6)),(162,me(R=(-.05,1.16,.18),L=(.05,1.14,.18),head=(2,0,0)))])
    shot('hit_the_hoop','Hit the hoop',roll(80,.40,1.64,6)+[ball(122,1.52,.05,40),ball(130,1.46,.08,20)],(.08,1.46),[(120,me(R=(-.10,1.30,.24),L=(.10,1.30,.24),head=(10,0,0),spine=8)),(134,me(R=(-.07,1.66,.12),L=(.07,1.66,.12),head=(22,0,0),spine=10)),(156,me(R=(-.07,1.66,.12),L=(.07,1.66,.12),head=(26,10,0),spine=14)),(172,me(R=(-.24,.98,.02),L=(.24,.98,.02),head=(-10,0,0),spine=-4))])
    # A foot out, when nobody is looking. Everybody is always looking.
    shot('cheat','Nudge it with a foot',roll(80,.40,1.50,6)+[ball(196,1.50,0,20),ball(204,1.95,0,120),ball(214,2.30,0,60)],(0,2.30),[(118,me(R=(-.20,1.0,-.02),L=(.20,1.0,-.02),head=(8,0,0))),(132,me(R=(-.06,1.0,-.17),L=(.06,1.0,-.17),head=(0,60,0),spine=-3)),(150,me(R=(-.06,1.0,-.17),L=(.06,1.0,-.17),head=(0,-60,0),spine=-3)),(170,place(-.06,.70,0,R=(-.06,1.0,-.17),L=(.06,1.0,-.17),head=(-14,0,0),spine=-4)),(184,place(-.06,1.18,0,R=(-.06,1.0,-.17),L=(.06,1.0,-.17),head=(-16,20,0),spine=-5,feet={'R':(-.02,.06,-.20)})),(196,place(-.06,1.18,0,R=(-.06,1.0,-.17),L=(.06,1.0,-.17),head=(-16,20,0),spine=-6,feet={'R':(.02,.08,.32)})),(214,place(-.06,1.18,0,R=(-.06,1.0,-.17),L=(.06,1.0,-.17),head=(-14,-20,0),spine=-4)),(236,place(-.06,.90,0,R=(-.05,1.2,.20),L=(.05,1.2,.20),head=(-4,0,0)))])
    write('animations/default/object/croquet_hoop.caj',d)

    # Which mallet. It will not have been the mallet.
    z=.62;feel=[(14,me(head=(14,0,0),spine=8)),(26,me(R=(-.10,.92,.44),spine=16,head=(18,0,0),z=.03)),(40,me(R=(-.12,1.10,.32),L=(.10,.98,.32),spine=2,head=(8,0,0))),(58,me(R=(-.12,1.16,.32),L=(.10,1.0,.32),head=(-4,0,8),tilt=4)),(74,addr(20,(10,0,0))),(86,addr(22,(12,0,0))),(98,addr(20,(6,0,0))),(116,me(R=(-.12,1.12,.32),spine=2,head=(4,0,0))),(134,me(R=(-.10,.92,.44),spine=16,head=(18,0,0),z=.03))]
    mm=[at(0,-.09,.86,.50,8),at(24,-.09,.86,.50,8,0,0,1,0),at(40,-.10,1.12,.36,24,0,10,1,1),at(58,-.10,1.20,.36,-70,0,20,1,1),mall(74,2,.88,.24),mall(82,24,.88,.24),mall(92,-22,.88,.24),mall(100,0,.88,.24),at(118,-.10,1.10,.36,20,0,0,1,0),at(136,-.09,.86,.50,8,0,0,1,0),at(159,-.09,.86,.50,8)]
    write('animations/default/object/croquet_stand.caj',dict(format=FORMAT,asset='croquet_stand',roles=['guest'],slots={'front':{'guest':[0,0,z,180]}},occupancy='single',start='standing',variants={},nodes={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(10,8,0),spine=2))],96)},actions={'choose':act('Choose a mallet',160,feel,[prop('croquet_mallet',mm,variant='Red',**BLUE)])}))


# ------------------------------------------------------------------ things on the lawn
def tables():
    N={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(8,6,0),spine=2))],96)}
    sides=lambda w,z:{'left':{'guest':[w,0,z,180]},'right':{'guest':[-w,0,z,180]},'back_left':{'guest':[-w,0,-z,0]},'back_right':{'guest':[w,0,-z,0]}}
    take=[(12,me(spine=6,head=(16,0,0))),(24,me(R=(-.08,.92,.50),spine=20,head=(16,0,0),z=.05)),(32,me(R=(-.08,.90,.52),spine=21,head=(16,0,0),z=.05)),(46,me(R=(-.12,1.16,.28),spine=2,head=(8,0,0)))]
    chew=[(f,P(tips={'R':(-.05,1.42,.20,40)},head=(2+5*(i%2),4,0))) for i,f in enumerate(range(72,117,7))]
    bite=lambda f,**k:(f,P(tips={'R':(-.01,1.585,.128,40)},head=(2,0,0),**k))
    def eat(label,goods,extra=()):
        a,v,s,g=goods;hold=lambda f:[f,'mouth',-.10,-.36,.20,0,0,0,1,0];b=lambda f:[f,'mouth',0,-.018,.055,0,0,0,1,0]
        return act(label,150,take+[bite(60),bite(66)]+chew+[bite(124),(138,me(R=(-.05,1.14,.20),L=(.05,1.14,.20),head=(2,0,4)))],[prop(a,[gone(0),gone(31),at(32,-.04,.90,.60,0,0,0,1,0),hold(46),b(60),b(66),hold(80),hold(112),b(124),gone(128)],R=g,variant=v,state=s)],**dict(extra))
    tiny=[0,.01,0,0,0,0]
    # The urn has a knack to it, which is not explained to anybody.
    pour=[(14,me(spine=8,head=(12,0,0))),(30,me(R=(-.10,1.04,.44),L=(.06,.96,.42),spine=14,head=(16,0,0),z=.05)),(70,me(R=(-.10,1.00,.44),L=(.06,.96,.42),spine=14,head=(18,0,0),z=.05)),(88,me(R=(-.12,1.16,.25),L=(.10,1.14,.25),head=(8,0,0)))]
    cup=[gone(0),gone(17),at(18,.02,.80,.52,0,0,0,0,1),at(30,.02,.86,.50,0,0,0,0,1),at(70,.02,.86,.50,0,0,0,0,1),[90,'mouth',0,-.40,.24,0,0,0,1,1],[112,'mouth',0,-.040,.112,-22,0,0,1,1],[130,'mouth',0,-.040,.112,-34,0,0,1,1],[150,'mouth',0,-.40,.24,0,0,0,1,1],[168,'mouth',0,-.40,.24,0,0,0,1,1],at(184,.02,.82,.50,0,0,0,1,1),at(188,.02,.80,.52),gone(200)]
    tea=act('Have a cup of tea',205,pour+[(110,me(R=(-.12,1.2,.25),L=(.10,1.18,.25),head=(0,0,0))),(130,me(R=(-.12,1.2,.25),L=(.10,1.18,.25),head=(-6,0,0),spine=-2)),(152,me(R=(-.12,1.16,.25),L=(.10,1.14,.25),head=(4,14,3))),(182,me(R=(-.08,.94,.44),L=(.08,.92,.44),spine=16,head=(14,0,0),z=.04))],[prop('teacup',cup,R=[.060,.045,0,0,0,40],L=[-.050,.008,0,0,0,-60])],excluded_states=['Bare','Champagne','The cake'])
    fizz=lambda f:[f,'mouth',-.15,-.42,.19,0,0,0,1,0]
    champ=act('Take a glass from the tower',170,take+[(62,me(R=(-.15,1.18,.24),head=(-14,0,0),spine=-3)),(80,me(R=(-.15,1.18,.24),head=(-16,8,5),spine=-3)),(104,me(R=(-.15,1.18,.24),head=(-8,0,0),spine=-4)),(120,me(R=(-.15,1.18,.24),head=(-9,0,0),spine=-4)),(148,me(R=(-.08,.94,.48),spine=17,head=(14,0,0),z=.04))],[prop('champagne_flute',[gone(0),gone(31),at(32,-.04,.86,.56,0,0,0,1,0),fizz(48),fizz(84),[102,'mouth',-.01,-.112,.205,-50,0,0,1,0],[120,'mouth',-.01,-.100,.212,-58,0,0,1,0],fizz(134),at(149,-.04,.80,.56,0,0,0,1,0),at(152,-.04,.80,.56),gone(165)],R=[0,.075,0,0,0,0])],excluded_states=['Bare','Tea','Sandwiches','The cake'])
    linger=act('Pretend not to be hungry',150,[(16,me(head=(0,40,0),spine=-2)),(34,me(head=(0,-40,0),spine=-2)),(50,me(R=(-.08,.92,.46),spine=14,head=(4,-30,0),z=.03)),(60,me(R=(-.08,.92,.46),spine=14,head=(4,36,0),z=.03)),(74,me(R=(-.05,1.0,-.16),L=(.05,1.0,-.16),spine=-4,head=(-10,0,0))),(120,me(R=(-.05,1.0,-.16),L=(.05,1.0,-.16),spine=-4,head=(-8,20,0)))],excluded_states=['Bare'])
    cake=('doughnut','Vanilla','Default',tiny);sand=('croissant','Butter','Default',tiny)
    write('animations/default/object/long_tea_table.caj',dict(format=FORMAT,asset='long_tea_table',roles=['guest'],slots=sides(.62,.98),occupancy='single',start='standing',variants={},nodes=N,actions={
        'tea':tea,'cake':eat('Have some cake',cake,dict(excluded_states=['Bare','Champagne'])),'sandwich':eat('Just the one sandwich',sand,dict(excluded_states=['Bare','Champagne','The cake'])),'champagne':champ,'linger':linger}))
    # Admired from the front, one after the other, with a face on.
    down=lambda x,h=(8,0,0):me(R=(-.05+x,1.0,-.14),L=(.05+x,1.0,-.14),spine=22,head=h,x=x,z=-.02)
    adm=loop('Admire the entries',[(14,down(-.10))]+[(24,down(-.12,(8,8,4))),(52,down(-.02,(8,0,-3))),(80,down(.12,(8,-8,4))),(110,down(.02,(6,0,-3))),(140,down(-.12,(8,8,4)))]+[(158,me(spine=2,head=(2,0,0)))],24,140,176,[14,40])
    sniff=act('Smell one',120,[(16,me(spine=10,head=(14,0,0))),(34,me(R=(-.06,1.0,-.16),L=(.06,1.0,-.16),spine=40,head=(-14,0,0),z=-.05)),(50,me(R=(-.06,1.0,-.16),L=(.06,1.0,-.16),spine=42,head=(-20,0,0),z=-.05)),(62,me(R=(-.06,1.0,-.16),L=(.06,1.0,-.16),spine=40,head=(-14,0,0),z=-.05)),(84,me(R=(-.02,1.30,.18),spine=-6,head=(-14,0,0))),(104,me(R=(-.02,1.26,.18),spine=-3,head=(-6,0,5)))])
    tut=act('Read the card and disagree',140,[(16,me(spine=10,head=(16,0,0))),(34,me(R=(-.04,.94,.40),spine=26,head=(12,0,0))),(66,me(R=(-.04,.94,.40),spine=27,head=(14,6,0))),(78,me(R=(-.21,1.0,-.02),L=(.21,1.0,-.02),spine=-4,head=(-10,0,0)))]+[(88+i*8,me(R=(-.21,1.0,-.02),L=(.21,1.0,-.02),spine=-4,head=(-8,14*(-1)**i,0))) for i in range(4)]+[(126,me(head=(4,30,0)))])
    acts={'admire':adm,'sniff':sniff,'tut':tut}
    write('animations/default/object/show_table.caj',dict(format=FORMAT,asset='show_table',roles=['guest'],slots={'left':{'guest':[.70,0,.90,180]},'right':{'guest':[-.70,0,.90,180]},'middle':{'guest':[0,0,.90,180]}},occupancy='single',start='standing',variants={},nodes=N,actions=acts))

def speech():
    """Up on the box behind the lectern, one step up, and nobody can stop them now."""
    slot=[.95,0,-.45,-90];UP=.172;Z=-.34;start=stand(.95,-.45,-90)
    def on(R=(-.24,1.16,-.06),L=(.24,1.16,-.06),x=0,**k):return pose([x,UP+HIP-.012,Z],0,feet={'L':(.10,UP,Z+.01),'R':(-.10,UP,Z-.01)},hands={s:p for s,p in (('R',R),('L',L)) if p} or None,**k)
    up=[(12,pose([.80,.93,-.42],-86,feet={'L':(.86,0,-.52),'R':(.55,.22,-.34)},spine=10,head=(12,0,0))),(24,pose([.50,1.04,-.38],-80,feet={'L':(.42,.22,-.46),'R':(.50,UP,-.30)},spine=8,head=(8,0,0))),(36,pose([.18,UP+HIP-.02,-.36],-40,feet={'L':(.18,UP,-.44),'R':(.08,UP+.04,-.26)},spine=3)),(46,on(spine=2,head=(8,0,0)))]
    rest=on(spine=4,head=(4,0,0));K=[(0,rest),(40,on(spine=4,head=(0,22,0))),(80,on(spine=4,head=(0,-22,0)))]
    do=lambda label,n,keys,**k:edge(slot,label,'speaking','speaking',n,keys,start=rest,**k)
    say=lambda i,h=0,**k:on(R=(-.34,1.48+.10*(i%2),.06) if i%4<2 else (-.24,1.16,-.06),L=(.24,1.16,-.06) if i%4<2 else (.34,1.46+.10*(i%2),.06),spine=-2,head=(-5,h,0),**k)
    speak=do('Say a few words',262,[(14,on(spine=5,head=(14,0,0))),(24,say(0,10))]+[(24+i*13,say(i%16 if i<16 else 0,10+24*math.sin(i*math.pi/8) if i<16 else 10)) for i in range(1,17)]+[(246,on(spine=4,head=(12,0,0)))],loop_start=24,loop_end=232,repeat_seconds=[22,70])
    cough=do('Clear your throat',96,[(16,on(R=(-.03,1.0+UP+.56,-.16),spine=6,head=(10,0,0))),(24,on(R=(-.03,1.0+UP+.54,-.14),spine=14,head=(18,0,0))),(32,on(R=(-.03,1.0+UP+.56,-.16),spine=6,head=(8,0,0))),(42,on(R=(-.03,1.0+UP+.54,-.14),spine=14,head=(18,0,0))),(60,on(spine=-3,head=(-6,0,0))),(78,on(R=(.12,1.36,.02),spine=4,head=(10,0,0)))])
    pages=do('Lose your place',150,[(18,on(R=(-.08,1.20,-.03),L=(.10,1.20,-.03),spine=14,head=(24,0,0))),(36,on(R=(-.02,1.24,-.02),L=(.10,1.20,-.03),spine=14,head=(26,0,0))),(52,on(R=(-.12,1.20,-.03),L=(.04,1.24,-.03),spine=14,head=(26,8,0))),(70,on(R=(-.04,1.24,-.02),L=(.10,1.20,-.03),spine=15,head=(26,-8,0))),(92,on(R=(-.34,1.36,.0),L=(.34,1.36,.0),spine=-3,head=(-6,0,8))),(124,on(spine=2,head=(-2,0,0)))])
    proud=do('Wait for the applause',150,[(18,on(R=(-.38,1.40,-.06),L=(.38,1.40,-.06),spine=-6,head=(-12,0,0))),(60,on(R=(-.40,1.44,-.06),L=(.40,1.44,-.06),spine=-8,head=(-14,0,0))),(84,on(R=(-.40,1.44,-.06),L=(.40,1.44,-.06),spine=-6,head=(-6,30,0))),(108,on(R=(-.40,1.44,-.06),L=(.40,1.44,-.06),spine=-6,head=(-6,-30,0))),(130,on(R=(-.03,1.44,-.10),spine=3,head=(8,0,0)))])
    down=[(10,on(R=(.02,1.20,-.16),spine=26,head=(10,0,0))),(24,on(spine=0,head=(0,0,0))),(36,pose([.20,UP+HIP-.02,-.36],60,feet={'L':(.12,UP,-.24),'R':(.30,UP+.04,-.46)},spine=3)),(50,pose([.52,1.02,-.40],88,feet={'L':(.46,UP,-.30),'R':(.84,.05,-.48)},spine=6,head=(12,0,0))),(64,pose([.86,.94,-.45],100,feet={'L':(.98,.03,-.36),'R':(.86,0,-.55)},spine=3)),(76,stand(.95,-.45,190))]
    write('animations/default/object/speech_stand.caj',dict(format=FORMAT,asset='speech_stand',roles=['guest'],slots={'side':{'guest':slot}},occupancy='exclusive',start='standing',variants={},nodes={'standing':node(slot,start),'speaking':node(slot,K,110)},
        actions={'step_up':edge(slot,'Step up to say something','standing','speaking',58,up,start=start),'speak':speak,'throat':cough,'pages':pages,'applause':proud,'step_down':edge(slot,'Get down at last','speaking','standing',90,down,start=rest)}))


# ------------------------------------------------------------------ the quartet
def quartet():
    """Same chair, four instruments. The cello has its own stand to one side."""
    slot=[.52,0,.02,-90];SEAT=.555;start=stand(.52,.02,-90)
    def local(rows):
        """Props are measured from where somebody walked up, so what is written about the chair is turned to suit."""
        m=matrix(0,slot[3]);out=[]
        for r in rows:
            if r[1]!='stage' or r[3]<-5:out.append(r);continue
            q=[sum(m[k][i]*(r[2+k]-[slot[0],0,slot[2]][k]) for k in range(3)) for i in range(3)];a=matrix(*r[5:8])
            out.append([r[0],'stage',*[round(v,4) for v in q],*[round(v,2) for v in euler([[sum(m[k][i]*a[k][j] for k in range(3)) for j in range(3)] for i in range(3)])],*r[8:]])
        return out
    fix=lambda ps:[{**p,'keys':local(p['keys'])} for p in ps]
    legs={'L':(.15,0,.30),'R':(-.15,0,.30)};wide={'L':(.27,0,.26),'R':(-.27,0,.26)}
    def sat(R=None,L=None,feet=legs,**k):return pose([0,SEAT,-.12],0,feet=feet,hands={s:p for s,p in (('R',R),('L',L)) if p} or None,**k)
    lapR,lapL=(-.13,.66,.16),(.13,.66,.16)
    into=[(12,pose([.36,.93,.10],-60,feet={'L':(.36,0,.0),'R':(.22,.03,.26)},spine=4)),(24,pose([.06,.86,.06],-12,feet={'L':(.15,0,.30),'R':(-.10,.04,.30)},spine=14,head=(8,0,0))),(36,sat(lapR,lapL,spine=16,head=(4,0,0)))]
    def graph(cello,variant):
        feet=wide if cello else legs
        rest=sat(lapR,lapL,feet=feet if cello else legs,spine=3,head=(4,0,0))
        # The fiddle under the chin, scroll out to the left. Or the cello between the knees, scroll by the ear.
        if cello:
            body=(-.06,.03,.30);tilt=(-17,0,-11);inst=('cello','Default');bowv='Cello'
            under=lambda f,sway=0:at(f,body[0]+sway,body[1],body[2],*tilt)
            string=(-.02,.70,.355);left_=lambda y:(.115,y,.17)
            # The bow lies across, the hand out to the right.
            def bow(f,u,s=0):return at(f,-.16-.40*u,.66-.02*u,.375,0,0,-84,1,0)
            hold=lambda u,y,**k:sat((-.34-.36*u,.72,.34),left_(y),feet=wide,**k)
        else:
            inst=('violin',variant);bowv='Violin'
            # Its bottom at the left collarbone, pointing away and a little down, front up.
            m=spun(66,52,0,0);under=lambda f,sway=0:at(f,.045+sway,1.080,.050,*m)
            left_=lambda y:(.315,1.095+y,.275)
            def bow(f,u,s=0):return at(f,-.10-.26*u,1.110+.05*u,.275-.07*u,*spun(0,0,-78-6*u,0),1,0)
            hold=lambda u,y,**k:sat((-.26-.22*u,1.10,.27-.05*u),left_(y),**k)
        N=[(0,rest),(40,sat(lapR,lapL,feet=feet,spine=3,head=(2,20,0))),(80,sat(lapR,lapL,feet=feet,spine=3,head=(2,-16,0)))]
        ready=hold(.5,.02 if not cello else .98,spine=4,head=(10,20,6) if not cello else (10,0,0))
        fing=lambda i:[.02,.035,.01,.03][i%4] if not cello else [.98,.90,1.02,.94][i%4]
        def melody(n,strokes,lift=1.):
            """strokes: how far along the bow, one after the other, evenly."""
            keys=[(16,ready)];b=[bow(0,.9),bow(16,.5)];f=24
            for i,u in enumerate(strokes+strokes[:1]):
                sway=.022*math.sin(i*1.57);keys.append((f,hold(u,fing(i),spine=4+2*math.sin(i*.8),tilt=4*math.sin(i*1.57)*lift,head=((10,20,6) if not cello else (10+4*math.sin(i),8*math.sin(i*.8),0)))));b.append(bow(f,u))
                f+=n
            return keys,b,24,f-n
        def play(label,n,strokes,seconds,**k):
            keys,b,a,z=melody(n,strokes);end=z+30;keys.append((z+14,ready));b+=[bow(z+14,.5),bow(end,.9)]
            return {**edge(slot,label,'playing','playing',end+1,keys,start=hold(.9,fing(0),spine=3,head=(6,10,3))),'loop_start':a,'loop_end':z,'repeat_seconds':seconds,'staff_idle':True,'props':{'guest':props(end+1,b)},**k}
        def props(n,b):return fix([prop(inst[0],[under(0),under(n-1)],variant=inst[1],R=[0,.3,0,0,0,0]),prop('string_bow',b,variant=bowv,R=[0,0,0,0,0,0])])
        pick=hold(.9,fing(0),spine=3,head=(6,10,3))
        up=[(16,sat((-.30,.52,.30),(.30,.54,.26),feet=feet,spine=20,head=(14,0,0))),(34,sat((-.34,.86,.30),(.28,.90,.30),feet=feet,spine=8,head=(8,0,0)))]
        down_=[(14,sat((-.34,.86,.30),(.28,.90,.30),feet=feet,spine=8,head=(8,0,0))),(32,sat((-.30,.52,.30),(.30,.54,.26),feet=feet,spine=20,head=(14,0,0)))]
        vio=[gone(0),gone(17),*([at(18,.34,.30,.22,*spun(66,52,0,0))] if not cello else [at(18,-.02,.03,.52,-4,0,-8)]),under(46)]
        bw=[gone(0),gone(17),at(18,-.34,.44,.30,20,0,-20,1,0),bow(46,.9)]
        P1=[prop(inst[0],vio,variant=inst[1],R=[0,.3,0,0,0,0]),prop('string_bow',bw,variant=bowv,R=[0,0,0,0,0,0])]
        rv=lambda rows,n:[[n-r[0],*r[1:]] for r in reversed(rows)]
        P2=[prop(inst[0],[under(0),*([at(28,.34,.30,.22,*spun(66,52,0,0))] if not cello else [at(28,-.02,.03,.52,-4,0,-8)]),gone(29)],variant=inst[1],R=[0,.3,0,0,0,0]),prop('string_bow',[bow(0,.9),at(28,-.34,.44,.30,20,0,-20,1,0),gone(29)],variant=bowv,R=[0,0,0,0,0,0])]
        keep=node(slot,[(0,pick),(48,hold(.86,fing(0),spine=4,head=(8,-6,0)))],96);keep['props']={'guest':props(96,[bow(0,.9),bow(48,.86),bow(95,.9)])}
        sw=[.1,.9,.2,.8,.05,.95,.3,.7];quick=[.3,.6,.3,.6,.35,.65,.3,.6]
        turn=edge(slot,'Turn the page','playing','playing',74,[(18,hold(.9,fing(0),spine=10,head=(0,0,0))),(34,sat((-.40,.98,.36) if not cello else (-.32,1.02,.40),left_(fing(0)),feet=feet,spine=16,head=(-4,0,0))),(44,sat((-.30,1.02,.40) if not cello else (-.22,1.04,.42),left_(fing(0)),feet=feet,spine=15,head=(-4,0,0))),(58,hold(.9,fing(0),spine=6,head=(2,0,0)))],start=pick);turn['props']={'guest':props(74,[bow(0,.9),bow(20,.95),bow(56,.95),bow(73,.9)])}
        return {'nodes':{'standing':node(slot,start),'seated':node(slot,N,120),'playing':keep},'actions':{'sit':edge(slot,'Take a seat','standing','seated',48,into,start=start),'pick_up':{**edge(slot,'Pick it up','seated','playing',56,up,start=rest),'props':{'guest':fix(P1)}},
            'waltz':play('Play a waltz',14,sw,[30,80]),'lively':play('Play something quick',7,quick*2,[20,50]),'slow':play('Play something slow',26,sw[:4],[30,70]),'page':turn,'put_down':{**edge(slot,'Put it down','playing','seated',48,down_,start=pick),'props':{'guest':fix(P2)}},
            'stand':edge(slot,'Get up','seated','standing',48,[(47-f,p) for f,p in reversed(into)],start=rest)}}
    fid=graph(False,'Violin');vla=graph(False,'Viola');cel=graph(True,'')
    (ROOT/'animations/quartet_service/object').mkdir(parents=True,exist_ok=True)
    write('animations/quartet_service/object/quartet_seat.caj',dict(format=FORMAT,asset='quartet_seat',roles=['guest'],slots={'seat':{'guest':slot}},occupancy='exclusive',start='standing',variants={'Viola':vla,'Cello':cel},**fid))


# ------------------------------------------------------------------ the gardener
def garden():
    out=ROOT/'animations/garden_service/object';out.mkdir(parents=True,exist_ok=True)
    N={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(4,8,0),spine=1))],96)}
    def shears(top,name='Clip it'):
        """top: how high there is anything to clip."""
        lo,hi=max(.75,min(1.0,top*.55)),min(1.72,max(.85,top*.92));keys=[(14,me(R=(-.12,1.0,.28),L=(.12,1.0,.28),spine=4,head=(8,0,0)))];p=[];q=[]
        hold=lambda f,y,x,s:at(f,x,y,.34,86-20*(y-.75),0,0,1,1)
        path=[(0,.5),(.10,.7),(.16,1.),(.04,.85),(-.10,1.),(-.16,.6),(-.06,.2),(.06,.0)]
        path=path+path[:1];f=24;opened=[at(0,0,.98,.28,60,0,0,1,1),at(14,0,1.0,.30,60,0,0,1,1)];shut=[gone(0)]
        for i,(x,u) in enumerate(path):
            y=lo+(hi-lo)*u;keys.append((f,me(R=(x-.13,y,.32),L=(x+.13,y,.32),spine=12-8*u,head=(12-22*u,x*30,0),x=x*.4)))
            if i<len(path)-1:
                for k in range(3):g=f+k*6;opened+=[hold(g,y,x,0),gone(g+3)];shut+=[hold(g+3,y,x,0),gone(g+6)] if g+6>g+3 else []
            f+=18
        end=f-18;opened=sorted({r[0]:r for r in opened}.values());shut=sorted({r[0]:r for r in shut}.values())
        opened.append(hold(end,lo+(hi-lo)*.5,0,0));shut=[r for r in shut if r[0]<end]+[gone(end)]
        opened=sorted({r[0]:r for r in opened}.values());opened+=[at(end+24,0,.98,.28,60,0,0,1,1)]
        keys.append((end+12,me(R=(-.13,1.0,.28),L=(.13,1.0,.28),head=(-6,0,8),spine=-3)))
        G=dict(R=[-.075,-.20,0,90,0,0],L=[.075,-.20,0,90,0,0])
        # Kept strictly in step: one pair of shears is always there and the other never is.
        return loop(name,keys,24,end,end+30,[14,44],props=[prop('topiary_shears',opened,state='Open',**G),prop('topiary_shears',shut,state='Shut',**G)],staff_idle=True)
    back_=act('Stand back and look at it',150,[(16,me(z=-.05,spine=-3,head=(-6,0,0),R=(-.21,1.0,-.02),L=(.21,1.0,-.02))),(44,me(z=-.05,spine=-3,head=(-6,0,14),tilt=6,R=(-.21,1.0,-.02),L=(.21,1.0,-.02))),(74,me(z=-.05,spine=-3,head=(-6,0,-14),tilt=-6,R=(-.21,1.0,-.02),L=(.21,1.0,-.02))),(98,me(R=(-.03,1.42,.17),L=(.21,1.0,-.02),spine=-2,head=(-2,0,5))),(124,me(R=(-.30,1.20,.34),spine=6,head=(4,0,0)))],staff_idle=True)
    def water(y=.95):
        w=lambda x:me(R=(-.12+x,y+.26,.30),L=(.06+x,y+.04,.34),spine=10,head=(18,x*40,0),x=x*.5)
        can=lambda f,x,tip=0:at(f,-.03+x,y-.06,.30,tip,x*30,0,1,1)
        path=[0,.12,.20,.08,-.08,-.18,-.06];keys=[(14,w(0)),(24,w(0))];c=[at(0,-.28,.36,.10,0,0,0,1,0),at(14,-.06,y-.10,.24,0,0,0,1,1),can(24,0,34)]
        for i,x in enumerate(path[1:]+[0]):keys.append((42+18*i,w(x)));c.append(can(42+18*i,x,34+4*(i%2)))
        end=24+18*7;c+=[can(end+10,0,0),at(end+30,-.28,.36,.10,0,0,0,1,0)]
        return loop('Water it',keys,24,end,end+31,[12,36],props=[prop('garden_can',c,R=[0,.32,-.005,0,90,0],L=[0,.06,-.10,0,0,0])],staff_idle=True)
    def dead(y=.62):
        """Off with their heads, and into the other hand."""
        low=lambda R,h=(6,0,0),x=0:pose([x,.60,-.14],0,feet={'L':(.13,0,.10),'R':(-.12,.02,-.16)},toes={'R':30},hands={'R':R,'L':(.14,.56,.22)},spine=26,head=h)
        keys=[(16,me(down=.14,spine=22,head=(12,0,0)))];f=30
        for x in (-.10,.06,.16,.02,-.10):keys+=[(f,low((x,y,.44),(8,x*40,0),x*.2)),(f+8,low((x,y-.03,.46),(10,x*40,0),x*.2)),(f+18,low((.06,.62,.24),(12,10,0)))];f+=26
        return loop('Take off the dead ones',keys+[(f+8,me(down=.10,spine=16,head=(8,0,0)))],30,f-26,f+22,[14,40],staff_idle=True)
    def kit(asset):
        d=json.loads(next((ROOT/'library').glob('**/%s.kit'%asset)).read_text());lo=[9]*3;hi=[-9]*3
        for r in next(iter(next(iter(d['variants'].values())).values())):
            ends=[(r[2+k]-abs(r[5+k])/2,r[2+k]+abs(r[5+k])/2) for k in range(3)] if r[0]!='loft' else [(min(r[2]+q[1]-q[3] for q in r[12]['rows']),max(r[2]+q[1]+q[3] for q in r[12]['rows'])),(min(r[3]+q[0] for q in r[12]['rows']),max(r[3]+q[0] for q in r[12]['rows'])),(min(r[4]+q[2]-q[4] for q in r[12]['rows']),max(r[4]+q[2]+q[4] for q in r[12]['rows']))]
            for k,(a,b) in enumerate(ends):lo[k]=min(lo[k],a);hi[k]=max(hi[k],b)
        return lo,hi
    def round_it(lo,hi,out_):
        x,z=(lo[0]+hi[0])/2,(lo[2]+hi[2])/2
        return {'front':{'guest':[x,0,hi[2]+out_,180]},'back':{'guest':[x,0,lo[2]-out_,0]},'left':{'guest':[hi[0]+out_,0,z,-90]},'right':{'guest':[lo[0]-out_,0,z,90]}}
    jobs={'topiary_animal':('clip',.36),'topiary_shape':('clip',.46),'garden_urn':('water',.40),'clipped_bush':('clip',.40),'privacy_bush':('clip',.40),'flowering_shrub':('clip water',.36),'garden_roses':('dead water',.34),'butterfly_border':('dead water',.34),'geraniums':('dead water',.34),'flowerbed_square':('dead water',.34),'flowerbed_corner':('dead water',.34),'box_knot':('clip dead',.30)}
    for asset,(what,gap) in jobs.items():
        lo,hi=kit(asset);acts={}
        if 'clip' in what:acts['clip']=shears(hi[1])
        if 'dead' in what:acts['deadhead']=dead(max(.34,min(.70,hi[1]*.8)))
        if 'water' in what:acts['water']=water(max(.72,min(1.15,hi[1]*.75)))
        acts['admire']=back_
        write('animations/garden_service/object/%s.caj'%asset,dict(format=FORMAT,asset=asset,roles=['guest'],slots=round_it(lo,hi,gap),occupancy='single',start='standing',variants={},nodes=N,actions=acts))
    # The hose. It has a mind, and the mind is elsewhere.
    H=dict(R=[0,-.02,-.05,0,0,0],L=[0,-.10,-.20,0,0,0])
    noz=lambda f,x=0,p=-8:at(f,-.06+.02*x,1.04,.34,p,x*36,0,1,1);aim=lambda x=0,**k:me(R=(-.10+.05*x,1.0,.28),L=(.08+.05*x,.94,.16),spine=2,twist=x*22,head=(4,x*26,0),**k)
    keys=[(18,me(R=(-.10,.62,.36),spine=30,down=.06,head=(16,0,0))),(36,aim(0)),(44,aim(0))];p=[gone(0),gone(17),at(18,-.08,.56,.42,20,0,0,1,0),noz(36),noz(44)]
    for i,x in enumerate((.5,1,.5,-.3,-1,-.5,0)):keys.append((60+16*i,aim(x)));p.append(noz(60+16*i,x,-8-5*(i%2)))
    end=60+16*6
    hose=loop('Hose something down',keys+[(end+20,me(R=(-.10,.62,.36),spine=30,down=.06,head=(16,0,0)))],44,end,end+36,[14,40],props=[prop('hose_nozzle',p+[at(end+20,-.08,.56,.42,20,0,0,1,0),gone(end+21)],**H)],staff_idle=True)
    coil=act('Tidy the hose',150,[(18,me(R=(-.16,.74,.40),L=(.16,.74,.40),spine=26,down=.05,head=(14,0,0)))]+[(32+i*12,me(R=(-.16+.05*math.sin(i*1.6),.80+.12*math.cos(i*1.6),.42),L=(.16,.74,.40),spine=22,down=.04,head=(14,0,0))) for i in range(8)]+[(134,me(R=(-.21,1.0,-.02),L=(.21,1.0,-.02),spine=-5,head=(-6,0,0)))],staff_idle=True)
    write('animations/garden_service/object/hose_reel.caj',dict(format=FORMAT,asset='hose_reel',roles=['guest'],slots={'left':{'guest':[1.0,0,.10,-90]},'right':{'guest':[-1.0,0,.10,90]}},occupancy='single',start='standing',variants={},nodes=N,actions={'coil':coil,'admire':back_}))
    fork=loop('Turn it over',[(16,me(R=(-.12,.90,.36),L=(.12,.80,.40),spine=16,head=(14,0,0)))]+[r for i in range(3) for r in ((28+i*30,me(R=(-.12,.84,.44),L=(.10,.56,.56),spine=34,down=.06,head=(10,0,0))),(40+i*30,me(R=(-.20,.98,.26),L=(.12,.84,.44),spine=14,head=(14,0,0),twist=-10)))]+[(118,me(R=(-.12,.84,.44),L=(.10,.56,.56),spine=34,down=.06,head=(10,0,0))),(134,me(R=(-.03,1.62,.12),L=(.21,1.0,-.02),spine=-4,head=(0,0,0)))],28,118,152,[12,30],staff_idle=True)
    write('animations/garden_service/object/wheelbarrow.caj',dict(format=FORMAT,asset='wheelbarrow',roles=['guest'],slots={'left':{'guest':[.80,0,-.05,-90]},'right':{'guest':[-.80,0,-.05,90]}},occupancy='single',start='standing',variants={},nodes=N,actions={'fork':fork,'admire':back_}))
    # In the hand, wherever they are standing. fright.gd and the like can aim it.
    clip('hose_aim','Aim the hose',30,[(0,aim(0)),(15,aim(.12)),(29,aim(0))],[prop('hose_nozzle',[noz(0,0,-4),noz(15,.12,-6),noz(29,0,-4)],**H)],loop=True)
    # Nothing is coming out of it. Then something is.
    up=lambda f,y=1.44,p=-96:at(f,0,y,.36,p,0,0,1,1);look=lambda d=0,**k:me(R=(-.05,1.36+d,.36),L=(.06,1.26+d,.34),spine=8,head=(12,0,d*60),**k)
    clip('hose_peer','Look down the hose',84,[(0,look()),(20,look(.02)),(34,look(-.02)),(44,look(.03)),(50,look(-.03)),(56,look(.03)),(62,look(0)),(83,look())],[prop('hose_nozzle',[up(0),up(20,1.46),up(34,1.42),up(44,1.47,-90),up(50,1.41,-100),up(56,1.47,-90),up(62,1.44),up(83)],**H)],loop=True)
    clip('hose_face','Get it in the face',72,[(0,look()),(4,me(R=(-.10,1.30,.44),L=(.10,1.22,.42),spine=-16,head=(-22,0,0),z=-.05)),(22,me(R=(-.16,1.24,.46),L=(.12,1.18,.44),spine=-20,head=(-26,14,8),z=-.08)),(38,me(R=(-.14,1.20,.44),L=(.14,1.20,.42),spine=-18,head=(-24,-14,-8),z=-.08)),(56,me(R=(-.18,1.0,.30),L=(.16,1.0,.20),spine=4,head=(16,0,0))),(71,me(R=(-.18,1.0,.30),L=(.16,1.0,.20),spine=6,head=(20,0,0)))],[prop('hose_nozzle',[up(0),at(4,-.02,1.34,.44,-62,0,0,1,1),at(38,-.02,1.28,.46,-56,0,0,1,1),at(56,-.10,1.02,.36,-8,0,0,1,0),at(71,-.10,1.02,.36,-8,0,0,1,0)],**H)])


# ------------------------------------------------------------------ the rest of the staff
def service():
    N={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(4,6,0),spine=1))],96)}
    for s in ('party_service','chauffeur_service'):(ROOT/('animations/%s/object'%s)).mkdir(parents=True,exist_ok=True)
    sides=lambda w,z:{'left':{'guest':[w,0,z,180]},'right':{'guest':[-w,0,z,180]},'back_left':{'guest':[-w,0,-z,0]},'back_right':{'guest':[w,0,-z,0]}}
    straight=loop('Straighten everything',[(14,me(spine=8,head=(14,0,0)))]+[(26+i*14,me(R=(-.24+.10*(i%4),.90,.46-.05*(i%2)),L=(.24-.06*(i%3),.90,.46-.05*((i+1)%2)),spine=18,head=(17,10*math.sin(i),0),x=.04*math.sin(i))) for i in range(8)]+[(26+8*14,me(R=(-.24,.90,.46),L=(.24,.90,.41),spine=18,head=(17,0,0))),(156,me(R=(-.05,1.0,-.16),L=(.05,1.0,-.16),spine=-3,head=(4,0,0)))],26,138,172,[14,40],staff_idle=True)
    # Up to the light, and it was clean already.
    polish=loop('Polish a glass',[(16,me(R=(-.10,1.18,.28),L=(.08,1.16,.28),head=(10,0,0)))]+[(26+i*8,me(R=(-.08+.03*(i%2),1.20+.03*(i%2),.29),L=(.07,1.18,.28),head=(12,0,3))) for i in range(9)]+[(108,me(R=(-.06,1.50,.34),L=(.12,1.10,.24),head=(-6,0,8))),(130,me(R=(-.06,1.50,.34),L=(.12,1.10,.24),head=(-6,0,-6))),(146,me(R=(-.10,.96,.44),spine=14,head=(14,0,0)))],26,90,166,[8,26],
        props=[prop('champagne_flute',[gone(0),gone(9),at(10,.04,.90,.46,0,0,0,0,1),at(20,.03,1.12,.30,0,0,30,0,1),at(94,.03,1.12,.30,0,0,30,0,1),at(110,-.04,1.44,.34,0,0,0,1,0),at(130,-.04,1.44,.34,0,60,0,1,0),at(148,-.06,.80,.52,0,0,0,1,0),gone(152)],state='Empty',R=[0,.075,0,0,0,0],L=[0,.03,0,0,0,0])],staff_idle=True)
    fold=act('Smooth the cloth',120,[(16,me(R=(-.10,.86,.44),L=(.10,.86,.44),spine=22,head=(14,0,0))),(34,me(R=(-.40,.84,.42),L=(.40,.84,.42),spine=24,head=(14,0,0))),(50,me(R=(-.10,.86,.52),L=(.10,.86,.52),spine=26,head=(14,0,0))),(68,me(R=(-.40,.84,.50),L=(.40,.84,.50),spine=26,head=(14,0,0))),(90,me(R=(-.05,1.0,-.16),L=(.05,1.0,-.16),spine=-3,head=(8,0,0)))],staff_idle=True)
    write('animations/party_service/object/long_tea_table.caj',dict(format=FORMAT,asset='long_tea_table',roles=['guest'],slots=sides(.95,.98),occupancy='single',start='standing',variants={},nodes=N,actions={'straighten':straight,'polish':polish,'smooth':fold}))
    write('animations/party_service/object/round_tea_table.caj',dict(format=FORMAT,asset='round_tea_table',roles=['guest'],slots={'front':{'guest':[0,0,1.12,180]},'back':{'guest':[0,0,-1.12,0]},'left':{'guest':[1.12,0,0,-90]},'right':{'guest':[-1.12,0,0,90]}},occupancy='single',start='standing',variants={},nodes=N,actions={'straighten':straight,'smooth':fold}))
    # Somebody's car. Not his, whatever he lets people think.
    rub=lambda i,y=1.0:me(R=(-.10+.16*math.sin(i*1.57),y+.08*math.cos(i*1.57),.44),L=(.20,1.0,.02),spine=12,head=(14,0,0),x=.04*math.sin(i*.78))
    buff=loop('Give it a polish',[(16,rub(0))]+[(24+i*7,rub(i)) for i in range(13)]+[(126,me(R=(-.12,1.12,.34),spine=8,head=(6,0,0)))],24,108,144,[16,50],props=[prop('service_cloth',[at(0,-.24,.90,.10,0,0,0,1,0)]+[at(24+i*7,-.10+.16*math.sin(i*1.57),1.0+.08*math.cos(i*1.57),.50,80,0,0,1,0) for i in range(13)]+[at(143,-.24,.90,.10,0,0,0,1,0)],R=[0,0,0,0,0,0])],staff_idle=True)
    breathe=act('Breathe on it',110,[(16,me(spine=24,head=(4,0,0),z=-.03)),(28,me(spine=27,head=(-2,0,0),z=-.03)),(40,me(spine=26,head=(0,0,0),z=-.03))]+[(50+i*7,rub(i,1.06)) for i in range(5)]+[(94,me(spine=-2,head=(4,0,8)))],staff_idle=True)
    lean=loop('Lean on it',[(18,pose([-.05,HIP-.03,.10],150,feet={'L':(-.12,0,.0),'R':(.12,.0,-.06)},hands={'L':(-.12,1.16,-.08),'R':(.10,1.14,-.10)},spine=-5,head=(4,0,0))),(30,pose([-.05,HIP-.04,.14],180,feet={'L':(-.10,0,-.06),'R':(.04,0,-.10)},hands={'L':(-.12,1.16,-.08),'R':(.12,1.18,-.06)},spine=-7,head=(2,20,0))),(80,pose([-.05,HIP-.04,.14],180,feet={'L':(-.10,0,-.06),'R':(.04,0,-.10)},hands={'L':(-.12,1.16,-.08),'R':(.12,1.18,-.06)},spine=-7,head=(2,-24,0))),(130,pose([-.05,HIP-.04,.14],180,feet={'L':(-.10,0,-.06),'R':(.04,0,-.10)},hands={'L':(-.12,1.16,-.08),'R':(.12,1.18,-.06)},spine=-7,head=(2,20,0))),(150,pose([0,HIP-.02,.02],90,feet={'L':(.02,0,-.12),'R':(.0,0,.10)},spine=0))],30,130,172,[16,50],staff_idle=True)
    car={'a':{'guest':[1.32,0,.95,-90]},'b':{'guest':[-1.32,0,.95,90]},'c':{'guest':[1.32,0,-1.1,-90]},'d':{'guest':[-1.32,0,-1.1,90]}}
    write('animations/chauffeur_service/object/limousine.caj',dict(format=FORMAT,asset='limousine',roles=['guest'],slots=car,occupancy='single',start='standing',variants={},nodes=N,actions={'polish':buff,'breathe':breathe,'lean':lean}))


if __name__=='__main__':
    manners();holding();trays();together();croquet();tables();speech();quartet();garden();service()
