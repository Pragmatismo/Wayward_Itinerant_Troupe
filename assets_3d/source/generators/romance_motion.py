"""Two people who are fond of each other: standing, on any two seats side by side, and on towels.

Three interactions come out of this. activity_romance is for standing. activity_cuddle holds
the upper bodies of two people sitting together; runtime/romance/seats.gd lays them over
whichever bench or sofa they are really on. activity_towels is two beach towels.
Everybody is dressed for it and nothing here is more than a cuddle and a kiss.
"""
import json
import math
from pose_kit import HIP,ROOT,edge,matrix,mirror,mul,node,pair,pair_edge,pose,stand,tracks,write

FORMAT='wayward-interaction-1'
MID=.47


def wrap(p,left=70,right=70):
    """Turn the hands in, so arms go round somebody and not past them."""
    if left:p['hand_L']=[0,0,-left]
    if right:p['hand_R']=[0,0,right]
    return p


# ------------------------------------------------------------------ standing
class Pair:
    """Both halves of a pose at once, facing each other across the middle."""
    slots=([0,0,0,0],[0,0,.94,180])
    def __init__(self,gap,turn=0):
        self.gap,self.turn=gap,turn
    def at(self,side,x,y,z):
        """x to their own left, z in front of them, from the middle of the floor."""
        s=1 if side=='a' else -1
        v=mul(matrix(0,self.turn),[x*s,y,z*s])
        return [v[0],v[1],MID+v[2]]
    def one(self,side,x=0,drop=.012,step=(0,0),hands=None,yaw=0,lift=(0,0),forward=0,**k):
        """hands are given from the middle too, in this person's own left and forward."""
        g=-self.gap/2
        turn=self.turn+(0 if side=='a' else 180)
        feet={'L':self.at(side,x+.095,lift[0],g+step[0]),'R':self.at(side,x-.095,lift[1],g+step[1])}
        h={n:self.at(side,*p) for n,p in (hands or {}).items() if p}
        return pose(self.at(side,x,HIP-drop,g+forward),turn+yaw,feet=feet,hands=h or None,**k)


def finish(d):
    for a in d['actions'].values():
        if 'repeat_seconds' in a:a.setdefault('loop_start',0);a.setdefault('loop_end',a['frames']-1)
    return d


def standing():
    S=Pair.slots
    start=(stand(0,0,0),stand(0,.94,180))
    def holding(gap=.60,sway=0,ha=(4,0,0),hb=(-4,0,0),y=.98):
        p=Pair(gap)
        n={'L':(.19,y,-.045),'R':(-.19,y,-.045)}
        return p.one('a',x=sway,hands=n,head=ha,spine=2),p.one('b',x=-sway,hands=n,head=hb,spine=1)
    def embrace(gap=.33,turn=0,sway=0,step=((0,0),(0,0)),lift=((0,0),(0,0)),rest=1.,ha=None,hb=None,deep=0.):
        """A has both arms round B's waist, B's arms are round A's shoulders. rest lays B's head down."""
        p=Pair(gap,turn);b=gap/2
        a=p.one('a',x=.03+sway,step=step[0],lift=lift[0],hands={'L':(.155,1.06+.04*deep,b+.045),'R':(-.215,1.14+.04*deep,b+.045)},spine=5+3*deep,head=ha or (10,-14*rest,-9*rest))
        c=p.one('b',x=.03-sway,step=step[1],lift=lift[1],hands={'L':(.13,1.38,b+.03),'R':(-.16,1.36,b+.03)},spine=5+4*deep,head=hb or (12*rest,-18*rest,-22*rest))
        return wrap(a),wrap(c,62,62)
    def kissing(gap=.36,turn=0,deep=0.,sway=0,near=1.):
        return embrace(gap,turn,sway,rest=0,deep=deep,ha=(9*near+2*deep,0,14*near),hb=(-6*near,0,15*near))
    def beside(gap=.47,ha=(2,-4,4),hb=(3,10,-20),ta=0,tb=0,arms=True,sway=0,tilt=5,point=0):
        """Both looking along +X. A's right arm is round B, and B leans in."""
        za,zb=MID-gap/2+sway,MID+gap/2+sway
        right={'R':(-.150,1.06,zb+.035)} if arms else {}
        left={'L':(-.150,1.00,za-.02)} if arms else {}
        a=pose([0,HIP-.012,za],90,feet={'L':(0,0,za-.095),'R':(0,0,za+.095)},hands=right or None,head=ha,twist=ta,spine=1)
        b=pose([0,HIP-.016,zb],90,feet={'L':(0,0,zb-.095),'R':(0,0,zb+.095)},hands=left or None,head=hb,twist=tb,tilt=-tilt,spine=1)
        if point:
            a['upper_arm_L']=[-78*point,0,14*point];a['forearm_L']=[-8,0,0]
        if arms:wrap(a,0,75);wrap(b,75,0)
        return a,b
    hold,close,view=holding(),embrace(),beside()
    breathe=[(0,*embrace()),(48,*embrace(sway=.012)),(95,*embrace())]
    gaze=[(0,*holding()),(40,*holding(sway=.012,ha=(5,0,4),hb=(-3,0,5))),(80,*holding(sway=-.012,ha=(4,0,-3),hb=(-4,0,2))),(119,*holding())]
    look=[(0,*beside()),(60,*beside(ha=(-1,-10,5),hb=(1,3,-21),sway=.010)),(119,*beside())]
    nodes={'standing':pair(S,[(0,*start)],frames=80),'holding':pair(S,gaze,frames=120),'embrace':pair(S,breathe,frames=96),'beside':pair(S,look,frames=120)}
    A={}
    # --- Quick things, for busy places.
    def hug(x,gap,k=1.):
        p=Pair(gap);b=gap/2
        return (wrap(p.one('a',x=x,hands={'L':(.15,1.08,b+.04),'R':(-.24,1.22,b+.04)},spine=6*k,head=(8,-10,-8))),
                wrap(p.one('b',x=x,hands={'L':(.15,1.10,b+.04),'R':(-.24,1.26,b+.04)},spine=6*k,head=(6,-10,-8))))
    def cheek(gap=.40):
        p=Pair(gap);b=gap/2
        return (p.one('a',x=.02,hands={'L':(.17,1.10,b-.04),'R':(-.18,1.22,b-.02)},spine=8,head=(4,14,-6)),
                p.one('b',x=.02,hands={'L':(.17,1.02,b-.05),'R':(-.17,1.06,b-.06)},spine=3,head=(0,34,6)))
    half=Pair(.62)
    def reach_out(k=1):
        return (half.one('a',step=(.10,0),hands={'L':(.20,1.05,.04),'R':(-.20,1.15,.04)},spine=6,head=(4,0,4)),half.one('b',step=(0,.10),hands={'L':(.20,1.05,.02),'R':(-.20,1.12,.02)},spine=4,head=(0,0,3)))
    A['squeeze']=pair_edge(S,'A hug and a kiss on the cheek','standing','standing',98,[(14,*reach_out()),(28,*hug(.05,.34)),(40,*hug(.05,.31,1.4)),(54,*hug(.05,.34)),(64,*cheek()),(72,*cheek(.39)),(80,*reach_out())],start,meet='cheek',kiss=[[56,0],[64,1],[72,1],[78,0]])
    A['comfort']=pair_edge(S,'A long hug','standing','standing',150,[(16,*reach_out()),(32,*hug(.05,.33)),(56,*hug(.05,.31,1.5)),(80,*hug(.055,.31,1.6)),(104,*hug(.05,.32,1.3)),(122,*hug(.05,.35)),(136,*reach_out())],start)
    near=lambda k:(Pair(.44).one('a',hands={'L':(.18,1.00,-.04),'R':(-.18,1.00,-.04)},spine=9*k,head=(6*k,0,13)),Pair(.44).one('b',hands={'L':(.18,1.00,-.04),'R':(-.18,1.00,-.04)},spine=9*k,head=(-7*k,0,14)))
    A['take_hands']=pair_edge(S,'Hold hands','standing','holding',44,[(14,Pair(.78).one('a',step=(0,.10),hands={'L':(.20,.98,-.06),'R':(-.20,.98,-.06)},head=(5,0,0)),Pair(.78).one('b',step=(.10,0),hands={'L':(.20,.96,-.09),'R':(-.20,.96,-.09)},head=(0,0,0))),(30,*holding(.62))],start)
    A['let_go']=pair_edge(S,'Let go','holding','standing',44,[(16,*holding(.70,ha=(2,0,2),hb=(-2,0,2))),(30,stand(0,.05,0),stand(0,.89,180))],hold)
    A['peck']=pair_edge(S,'A quick kiss','holding','holding',62,[(14,*holding(.52)),(24,*near(1)),(33,*near(1.05)),(44,*holding(.54))],hold,meet='lips',kiss=[[16,0],[24,1],[33,1],[40,0]])
    A['draw_close']=pair_edge(S,'Come here','holding','embrace',54,[(16,*holding(.50)),(34,*embrace(.40,rest=.3))],hold)
    A['part']=pair_edge(S,'Ease apart','embrace','holding',54,[(18,*embrace(.40,rest=.3)),(36,*holding(.52))],close)
    # --- Proper kisses. The middle repeats for as long as they like and stops cleanly.
    A['kiss']=pair_edge(S,'Kiss','embrace','embrace',169,[(18,*kissing(.42,near=.7)),(32,*kissing(.36)),(56,*kissing(.34,deep=1.,sway=.012)),(84,*kissing(.355,deep=.4,sway=-.010)),(108,*kissing(.34,deep=1.,sway=-.004)),(132,*kissing(.36)),(148,*kissing(.42,near=.6))],close,
        loop_start=32,loop_end=132,repeat_seconds=[3,9],meet='lips',kiss=[[20,0],[31,1],[133,1],[142,0]])
    A['foreheads']=pair_edge(S,'Heads together','embrace','embrace',145,[(22,*embrace(.42,rest=0,ha=(14,0,0),hb=(10,0,0))),(60,*embrace(.41,rest=0,ha=(15,0,2),hb=(10,0,2),sway=.012)),(100,*embrace(.42,rest=0,ha=(14,0,0),hb=(11,0,0),sway=-.010)),(124,*embrace(.40,rest=.3))],close)
    # --- Slow dancing. Twelve small steps bring them all the way round.
    dance=[];n=12;beat=18
    for i in range(1,n*2):
        f=i*beat//2;t=i/(n*2)*360;s=math.sin(i*math.pi/2)*.022
        up=(.028,0) if i%4==1 else (0,.028) if i%4==3 else (0,0)
        dance.append((f,*embrace(.35,t,s,lift=(up,up[::-1]),rest=.8)))
    A['slow_dance']=pair_edge(S,'Slow dance','embrace','embrace',n*beat+1,dance,close,repeat_seconds=[14,40])
    # --- One hand up, and round she goes. Or he does.
    twirl=[]
    for f,t in ((12,0),(20,40),(28,110),(36,185),(44,260),(52,325),(60,360),(68,360)):
        p=Pair(.66);lift=min(1,f/20) if f<60 else .4
        hand=(.06*lift+.17*(1-lift),1.02+.80*lift,.13*lift)
        a=p.one('a',hands={'L':(hand[0],hand[1],hand[2]-.05),'R':(-.24,1.0,-.12) if f>60 else None} if f<=60 else {'L':(.19,1.2,-.05),'R':(-.19,1.0,-.10)},head=(-3,0,0),lift=(0,.0))
        q=Pair(.66)
        b=q.one('b',yaw=t,head=(2,0,0),hands={'R':(-.06*lift-.17*(1-lift),1.0+.80*lift,-.10*lift)} if f<=60 else {'R':(-.19,1.18,-.05),'L':(.19,1.0,-.10)},arms={'L':(-12,16,-34)} if f<=60 else None)
        # Small steps on the spot.
        foot=lambda s,up:[q.at('b',*(v:=mul(matrix(0,t),[s*.09,0,0]))[:1],up,v[2]-.33)][0]
        c=pose(q.at('b',0,HIP-.02,-.33),180+t,feet={'L':foot(1,.03 if (f//8)%2 else 0),'R':foot(-1,0 if (f//8)%2 else .03)},head=(2,0,0),
               hands={'R':q.at('b',-.06*lift-.17*(1-lift),1.0+.80*lift,-.10*lift),'L':None} if f<=60 else {'R':q.at('b',-.19,1.18,-.05),'L':q.at('b',.19,1.0,-.10)},arms={'L':(-12,16,-34)} if f<=60 else None)
        twirl.append((f,a,c))
    A['twirl']=pair_edge(S,'Twirl','holding','holding',82,twirl,hold)
    # --- Side by side, looking at something lovely.
    A['stand_beside']=pair_edge(S,'Look at the view','standing','beside',56,[(18,stand(0,.02,40),stand(0,.90,140)),(32,*beside(.72,ha=(0,8,0),hb=(0,-8,-4),arms=False,tilt=0)),(42,*beside(.54,tilt=2,hb=(2,6,-8)))],start)
    A['step_away']=pair_edge(S,'Step away','beside','standing',56,[(14,*beside(.56,tilt=2,hb=(2,6,-8))),(26,*beside(.72,ha=(0,8,0),hb=(0,-8,-4),arms=False,tilt=0)),(40,stand(0,.02,40),stand(0,.90,140))],view)
    A['point_out']=pair_edge(S,'Look over there','beside','beside',109,[(20,*beside(ha=(-2,-8,2),hb=(0,6,-16),point=1)),(58,*beside(ha=(-3,-14,2),hb=(-1,0,-14),point=1.04)),(84,*beside(ha=(0,30,4),hb=(0,-22,-8)))],view)
    turned=lambda k,n:beside(.44,ha=(4*k,52*k,8*k),hb=(-6*k,-52*k,16),ta=-26*k,tb=26*k,tilt=3+n)
    turned2=lambda k,n:beside(.44,ha=(4*k,-50*k,9*k),hb=(-5*k,52*k,10*k),ta=-24*k,tb=24*k,tilt=2+n)
    A['beside_kiss']=pair_edge(S,'Turn and kiss','beside','beside',121,[(22,*turned2(.8,0)),(34,*turned2(1,0)),(62,*turned2(1.03,1)),(86,*turned2(1,0)),(102,*turned2(.6,1))],view,loop_start=34,loop_end=86,repeat_seconds=[2,6],meet='lips',kiss=[[24,0],[34,1],[86,1],[95,0]])
    return {'format':FORMAT,'asset':'activity_romance','roles':['guest','partner'],'slots':{'here':{'guest':S[0],'partner':S[1]}},'occupancy':'exclusive','start':'standing','story':True,'variants':{},
        'personal_space':{'radius':.42},'nodes':nodes,'actions':A}


# ------------------------------------------------------------------ on two seats
def cuddle():
    """Seats .42 m apart, both facing +Z, the guest on the right with an arm to spare.
    The runtime brings two real seats that close and keeps the legs they already have."""
    X=.21;HY=.56
    S=([-X,0,0,0],[X,0,0,0])
    def sit(s,**k):
        h=k.pop('hands',None) or {'L':(s*X+.10,.69,.27),'R':(s*X-.10,.69,.27)}
        return pose([s*X,HY,0],0,feet={'L':(s*X+.095,0,.42),'R':(s*X-.095,0,.42)},hands=h,**k)
    def seated():return sit(-1),sit(1)
    def held(ha=(6,12,0),hb=(6,-10,0),y=.71):
        return (sit(-1,hands={'L':(-.015,y,.25),'R':(-X-.10,.69,.27)},head=ha),sit(1,hands={'R':(.015,y+.02,.25),'L':(X+.10,.69,.27)},head=hb))
    def cosy(ha=(6,10,-6),hb=(8,-8,24),b=0.,ta=0,tb=0,tilt=9,lap=(-.07,.76,.22),spine=0,round_=(8,80,-66)):
        """An arm along the shoulders, a head on the shoulder and a hand each in the lap."""
        a=sit(-1,hands={'R':(lap[0]-.03,lap[1]-.02,lap[2])},arms={'L':round_},head=ha,spine=b+spine,twist=ta);a['hand_L']=[-18,0,-30]
        c=sit(1,hands={'R':(lap[0]+.02,lap[1]+.02,lap[2]+.01),'L':(X-.02,.72,.24)},head=hb,spine=b+spine,twist=tb,tilt=tilt)
        return a,c
    S0,H0,C0=seated(),held(),cosy()
    kiss=lambda k,d=0:cosy(ha=(5*k,46*k,-9*k),hb=(-8*k,-46*k,16),ta=20*k,tb=-22*k,tilt=6,spine=2*d,lap=(-.03,.80,.24),round_=(6,78,-66-34*k))
    nodes={'seated':pair(S,[(0,*S0)],frames=84),
           'hands':pair(S,[(0,*H0),(40,*held((3,-6,0),(5,4,0))),(80,*held((7,22,2),(5,-20,-2)))],frames=120),
           'cuddle':pair(S,[(0,*C0),(48,*cosy(ha=(4,2,-5),b=1)),(96,*cosy(ha=(8,16,-9),b=.4))],frames=144)}
    A={}
    A['hold_hands']=pair_edge(S,'Hold hands','seated','hands',34,[(16,*held((10,20,0),(10,-18,0),.74))],S0)
    A['let_go']=pair_edge(S,'Let go','hands','seated',30,[(14,*held((2,8,0),(2,-6,0),.72))],H0)
    A['snuggle']=pair_edge(S,'Snuggle up','hands','cuddle',58,[(16,sit(-1,hands={'R':(-X-.06,.70,.26)},arms={'L':(-48,52,-50)},head=(2,24,0)),held((6,12,0),(4,-22,0))[1]),(34,sit(-1,hands={'R':(-X-.02,.72,.25)},arms={'L':(-14,92,-34)},head=(4,20,-4)),cosy(hb=(4,-18,12),tilt=4)[1])],H0)
    A['ease_off']=pair_edge(S,'Sit up','cuddle','hands',54,[(18,sit(-1,hands={'R':(-X-.02,.72,.25)},arms={'L':(-14,92,-34)},head=(4,16,-2)),cosy(hb=(2,-14,8),tilt=3)[1]),(36,sit(-1,hands={'R':(-X-.06,.70,.26)},arms={'L':(-44,48,-54)},head=(4,16,0)),held((6,12,0),(4,-16,0))[1])],C0)
    A['nestle']=pair_edge(S,'Stay close','cuddle','cuddle',193,[(40,*cosy(ha=(9,22,-12),b=1,hb=(10,-10,26))),(96,*cosy(ha=(10,24,-14),b=0,hb=(10,-6,27),tilt=10)),(150,*cosy(ha=(0,-14,-2),b=1,hb=(4,4,22)))],C0,repeat_seconds=[10,40])
    A['crown_kiss']=pair_edge(S,'Kiss the top of their head','cuddle','cuddle',84,[(24,*cosy(ha=(18,40,-16),hb=(14,-8,26),ta=8)),(40,*cosy(ha=(21,42,-19),hb=(14,-8,26),ta=10)),(58,*cosy(ha=(9,22,-8),hb=(8,-14,22)))],C0)
    A['kiss']=pair_edge(S,'Kiss','cuddle','cuddle',157,[(20,*kiss(.75)),(32,*kiss(1)),(58,*kiss(1.03,1.4)),(84,*kiss(1,.3)),(108,*kiss(1.03,1.2)),(124,*kiss(1)),(140,*kiss(.6))],C0,loop_start=32,loop_end=124,repeat_seconds=[2,8],meet='lips',kiss=[[22,0],[32,1],[124,1],[133,0]])
    peck=lambda k:(sit(-1,hands={'L':(-.015,.72,.25),'R':(-X-.10,.69,.27)},head=(3*k,46*k,-9*k),twist=24*k,tilt=-8*k),sit(1,hands={'R':(.015,.74,.25),'L':(X+.10,.69,.27)},head=(-5*k,-46*k,10*k),twist=-24*k,tilt=8*k))
    A['peck']=pair_edge(S,'A quick kiss','hands','hands',58,[(14,*peck(.7)),(23,*peck(1)),(31,*peck(1)),(42,*peck(.4))],H0,meet='lips',kiss=[[15,0],[23,1],[31,1],[38,0]])
    A['hand_kiss']=pair_edge(S,'Kiss their hand','hands','hands',90,[(24,sit(-1,hands={'L':(-.12,.925,.27),'R':(-X-.08,.72,.27)},head=(14,14,0),spine=4),sit(1,hands={'R':(-.085,.935,.29),'L':(X+.10,.69,.27)},head=(4,-30,4))),(44,sit(-1,hands={'L':(-.125,.945,.255),'R':(-X-.08,.72,.27)},head=(17,14,0),spine=5),sit(1,hands={'R':(-.09,.955,.275),'L':(X+.10,.69,.27)},head=(5,-32,4))),(66,*held((8,24,0),(4,-26,0),.80))],H0)
    # Something out of the bag. One breaks it out, the other has half.
    def share(asset,variant,label):
        off,bite=(.34,.62,.10),None
        a=lambda h,**k:sit(-1,hands={'R':h,'L':(-.10,.70,.27)},**k)
        b=lambda h,**k:sit(1,hands={'R':h,'L':(X+.10,.69,.27)},**k)
        rest=(X-.10,.69,.27)
        keys=[(18,a((-X-.30,.55,.02),head=(16,-26,0),tilt=8),b(rest,head=(6,-18,0))),
              (36,a((-X-.02,.92,.34),head=(12,0,0)),b(rest,head=(8,-24,0))),
              (52,a((-X-.02,.92,.34),head=(8,22,0)),b((.09,.92,.34),head=(8,-26,0))),
              (64,a((.02,.98,.36),head=(4,28,0),twist=8),b((.06,.97,.36),head=(8,-24,0),twist=-8)),
              (76,a((-X-.02,.92,.34),head=(4,26,0)),b((.10,.98,.32),head=(8,-8,0))),
              (94,a((-X+.02,.985,.235),head=(8,0,0),spine=4),b((X+.02,.985,.235),head=(8,0,0),spine=4)),
              (110,a((-X+.02,.975,.235),head=(9,6,0),spine=4),b((X+.02,.975,.235),head=(9,-4,0),spine=4)),
              (128,a((-X-.02,.90,.33),head=(4,26,0)),b((.12,.90,.32),head=(4,-26,0))),
              (150,a((-X+.02,.98,.235),head=(8,2,0),spine=4),b((X+.02,.98,.235),head=(8,-2,0),spine=4)),
              (170,a((-X-.08,.74,.29),head=(6,20,0)),b(rest,head=(4,-22,0)))]
        return pair_edge(S,label,'seated','seated',186,keys,S0,props={'guest':hand_prop(asset,variant,[18,172]),'partner':hand_prop(asset,variant,[66,164])})
    A['share_snack']=share('snack','Crisps','Share a snack')
    A['share_drink']=share('drink_can','','Share a drink')
    # What goes with a rug and a bottle. laid says that it takes a seat with this under together.
    flute=dict(grip_R=[0,.075,0,0,0,26],grip_L=[0,.075,0,0,0,0]);glass=lambda keys:[{'asset':'champagne_flute','variant':'Default','state':'Full',**flute,'keys':[[0,'stage',0,-9,0,0,0,0,0,0]]+keys}]
    def fizz(s,h,**k):return sit(s,hands={'R':h,'L':(s*X+.10,.69,.27)},**k)
    gone_=lambda f:[f,'stage',0,-9,0,0,0,0,0,0]
    low=[(.0,.66,.52),(X+.04,.66,.52)]
    K=[(20,fizz(-1,low[0],spine=16,head=(16,0,0)),fizz(1,low[1],spine=16,head=(16,0,0))),(40,fizz(-1,(-X-.02,.90,.34),head=(4,26,0)),fizz(1,(X-.06,.90,.34),head=(4,-28,0))),
       (56,fizz(-1,(-.045,1.0,.36),head=(0,30,4),twist=8),fizz(1,(.055,1.0,.36),head=(0,-30,4),twist=-8)),(64,fizz(-1,(-.030,1.0,.36),head=(0,30,4),twist=8),fizz(1,(.040,1.0,.36),head=(0,-30,4),twist=-8)),(74,fizz(-1,(-.06,.98,.36),head=(-2,32,-3),twist=6),fizz(1,(.08,.98,.36),head=(-2,-32,-3),twist=-6)),
       (96,fizz(-1,(-X+.02,.95,.26),head=(-8,6,0),spine=-2),fizz(1,(X+.02,.95,.26),head=(-8,-6,0),spine=-2)),(118,fizz(-1,(-X+.02,.96,.25),head=(-12,4,0),spine=-3),fizz(1,(X+.02,.96,.25),head=(-12,-4,0),spine=-3)),(140,fizz(-1,(-X-.02,.86,.34),head=(2,24,6)),fizz(1,(X-.06,.86,.34),head=(2,-26,8))),(164,fizz(-1,low[0],spine=14,head=(14,10,0)),fizz(1,low[1],spine=14,head=(14,-10,0)))]
    # In the hand all the way, because nobody knows how high off the ground this seat is.
    inhand=lambda f:[f,'hand_R',0,0,0,0,0,0,0,0]
    hold=lambda s:glass([gone_(19),inhand(20),inhand(82),[92,'mouth',-.01,-.112,.205,-48,0,0,1,0],[120,'mouth',-.01,-.100,.212,-58,0,0,1,0],inhand(132),inhand(163),gone_(164)])
    A['chink']=pair_edge(S,'To us','seated','seated',184,K,S0,props={'guest':hold(-1),'partner':hold(1)},laid=True)
    # One of them feeds the other a strawberry. It takes longer than it needs to.
    feed=lambda h,**k:sit(-1,hands={'L':(-.015,.71,.25),'R':h},**k);eat=lambda **k:sit(1,hands={'R':(.015,.73,.25),'L':(X+.10,.69,.27)},**k)
    A['feed']=pair_edge(S,'Have this one','hands','hands',196,[(20,feed((-.14,.66,.52),spine=18,head=(18,8,0)),eat(head=(10,-20,0))),(44,feed((-.06,.96,.40),head=(4,28,4),twist=8),eat(head=(2,-28,0))),(70,feed((.13,1.02,.34),head=(2,40,6),twist=18),eat(head=(-4,-24,4))),(82,feed((.15,1.02,.30),head=(2,42,6),twist=20),eat(head=(-3,-20,2),spine=4)),
        (94,feed((.06,.98,.36),head=(0,42,8),twist=14),eat(head=(2,-24,8))),(108,feed((-.10,.86,.36),head=(0,38,9),twist=6),eat(head=(6,-30,10))),(124,feed((-.10,.84,.34),head=(0,36,4),twist=4),eat(head=(1,-32,4))),(140,feed((.10,1.0,.34),head=(2,40,2),twist=18),eat(head=(0,-30,-4))),(156,feed((.10,1.0,.34),head=(4,40,8),twist=18),eat(head=(3,-30,8))),(176,feed((-X-.10,.70,.27),head=(6,20,0)),eat(head=(5,-16,0)))],H0,
        props={'guest':[{'asset':'strawberry','variant':'Default','state':'Default','grip_R':[0,-.02,-.07,0,0,0],'grip_L':[0,0,0,0,0,0],'keys':[gone_(0),gone_(19),inhand(20),inhand(83),gone_(84)]}]},laid=True)
    return {'format':FORMAT,'asset':'activity_cuddle','roles':['guest','partner'],'slots':{'here':{'guest':S[0],'partner':S[1]}},'occupancy':'exclusive','start':'seated','story':True,'variants':{},'nodes':nodes,'actions':A}


def hand_prop(asset,variant,span):
    """Held in the right hand between two frames and out of sight otherwise."""
    kit=json.loads(next(ROOT.glob('library/props/**/%s.kit'%asset)).read_text())
    variant=variant if variant in kit['variants'] else list(kit['variants'])[0]
    away=[0,-9,0,0,0,0,0,0]
    here=[0,0,0,0,0,0,0,0]
    a,b=span
    return [{'asset':asset,'variant':variant,'state':list(kit['variants'][variant])[0],'grip_R':[0,.05,0,0,0,0],'grip_L':[0,.05,0,0,0,0],
             'keys':[[0,'hand_R',*away],[a-1,'hand_R',*away],[a,'hand_R',*here],[b,'hand_R',*here],[b+1,'hand_R',*away]]}]


# ------------------------------------------------------------------ on two towels
def towels():
    X=.43
    S=([-X,0,0,0],[X,0,0,0])
    sun=json.loads((ROOT/'animations/default/object/activity_sunbathe.caj').read_text())
    both=lambda kind,k:{'roles':{r:json.loads(json.dumps(sun[kind][k]['roles']['guest'])) for r in ('guest','partner')},'props':{r:json.loads(json.dumps(sun[kind][k]['props']['guest'])) for r in ('guest','partner')}}
    laid=both('nodes','resting')['props']
    for k in laid.values():pass
    rest=sun['nodes']['resting']['roles']['guest']
    down=json.loads(json.dumps(sun['nodes']['face_down']['roles']['guest']))
    # Arms down by their sides, out of the way of whoever is kneeling there.
    for q,n in (('L',1),('R',-1)):down['upper_arm_'+q]=[[0,2,0,9*n]];down['forearm_'+q]=[[0,-7,0,0]]
    space={'personal_space':{'step_over':True,'length':2.25,'placement':.42}}
    def sat(s,lean=-24,head=(12,0,0),hands=None,twist=0,tilt=0,hip=1.26,**k):
        """Sitting up on the towel with their legs out, facing their feet."""
        x=s*X
        h=hands or {'L':(x+.24,.05,hip-.30),'R':(x-.24,.05,hip-.30)}
        return pose([x,.115,hip],0,lean=lean,legs={'L':(-92-lean,3,18,12),'R':(-92-lean+4,2,8,12)},hands=h,head=head,twist=twist,tilt=tilt,**k)
    def up(ha=(10,8,0),hb=(10,-8,0),ta=0,tb=0,la=-24,lb=-24):return sat(-1,la,ha,twist=ta),sat(1,lb,hb,twist=tb)
    U0=up()
    N={'standing':{**{'frames':80},'roles':{r:sun['nodes']['standing']['roles']['guest'] for r in ('guest','partner')}},
       'resting':({'frames':120,**both('nodes','resting'),**space}),
       'sitting':({**pair(S,[(0,*U0),(60,*up((8,-6,0),(8,6,0)))],frames=120),'props':json.loads(json.dumps(laid)),**space})}
    # One lies on their front, the other kneels alongside, on the inside.
    def over(side,hands,bend=30,head=(16,0,0),z=1.20,twist=0):
        """Kneeling between the towels, facing the one at `side`."""
        s=side
        x=s*X-s*.44
        return pose([x,.27,z],90*s,lean=bend*.55,spine=bend*.45,legs={'L':(-64-bend*.55,9,138,40),'R':(-64-bend*.55,9,138,40)},hands=hands,head=head,twist=twist)
    def rub(side,f,bottle=False):
        """Both palms working round the shoulders and down the back. The head is at low z."""
        t=2*math.pi*f/72;x=side*X
        travel=.88+.14*math.sin(t*.5)
        flip=1 if side>0 else -1
        a=(x+.09*math.sin(t),.225,travel-.10+.05*math.cos(t))
        b=(x-.09*math.sin(t),.225,travel+.13+.05*math.cos(t))
        # Facing +X their left hand is nearer the head.
        near,far=(a,b)
        return {'L':near,'R':far} if side>0 else {'R':near,'L':far}
    def prone_pair(side,keys):
        """keys: [(frame, kneeling pose)]. The other one just enjoys it."""
        me=0 if side>0 else 1
        k=tracks(S[me],keys)
        roles={'guest':k,'partner':json.loads(json.dumps(down))} if side>0 else {'guest':json.loads(json.dumps(down)),'partner':k}
        return roles
    A={}
    A['lay_towels']=({'label':'Lay out two towels','from':'standing','to':'resting','frames':sun['actions']['recline']['frames'],**both('actions','recline')})
    A['pack']=({'label':'Pack up the towels','from':'resting','to':'standing','frames':sun['actions']['pack']['frames'],**both('actions','pack')})
    def lying(p):
        """The resting pose, as poses, so arms can be changed."""
        return {j:list(r[0][1:]) for j,r in p.items()}
    def edge2(label,a,b,frames,keys,start,**extra):
        out=pair_edge(S,label,a,b,frames,keys,start,**extra);out['props']=json.loads(json.dumps(laid));return (out)
    half=lambda lean,h:(sat(-1,lean,(h,4,0),hands={'L':(-X+.26,.04,.92),'R':(-X-.26,.04,.92)}),sat(1,lean,(h,-4,0),hands={'L':(X+.26,.04,.92),'R':(X-.26,.04,.92)}))
    # Up and down again, propped on the elbows part of the way.
    A['sit_up']=edge2('Sit up','resting','sitting',52,[(18,*half(-58,20)),(36,*half(-34,14))],U0)
    A['lie_back']=edge2('Lie back','sitting','resting',56,[(18,*half(-36,12)),(38,*half(-62,16))],U0)
    A['take_in']=edge2('Look at the view','sitting','sitting',145,[(36,*up((2,-14,0),(4,-8,0))),(78,*up((4,30,2),(6,-26,-2),6,-4)),(112,*up((2,4,0),(3,6,0)))],U0,repeat_seconds=[8,24])
    kiss=lambda k:(sat(-1,-20,(2*k,52*k,-6*k),twist=26*k,tilt=-26*k,roll=-13*k,hands={'L':(-.05,.05,1.04),'R':(-X-.20,.05,1.02)}),sat(1,-20,(-4*k,-52*k,8*k),twist=-26*k,tilt=26*k,roll=13*k,hands={'R':(.05,.05,.92),'L':(X+.20,.05,1.02)}))
    A['kiss']=edge2('Lean over and kiss','sitting','sitting',121,[(22,*kiss(.75)),(34,*kiss(1)),(62,*kiss(1.03)),(86,*kiss(1)),(104,*kiss(.5))],U0,loop_start=34,loop_end=86,repeat_seconds=[2,6],meet='lips',kiss=[[23,0],[34,1],[86,1],[95,0]])
    for side,suffix in ((1,''),(-1,'_other')):
        who='partner' if side>0 else 'guest'
        ready=over(side,rub(side,0))
        name='lying_back'+suffix
        roll=tracks(S[1 if side>0 else 0],[(0,U0[1 if side>0 else 0])])
        N[name]=({'frames':96,'roles':prone_pair(side,[(0,ready)]),'props':json.loads(json.dumps(laid)),**space})
        me=0 if side>0 else 1
        U=U0[me]
        # The one having it done rolls on to their front through their side.
        flat=side*X
        t={}
        for q,rows in rest.items():t[q]=[[22,*rows[0][1:]]]
        t['root']=[[22,0,0,0,0,0,0]]
        # Rolling along the line of the body. Yaw and roll stay put while the pitch goes over.
        y=-90*side
        t['hips']=[[22,-90,0,0,0,-.781,1.26],[23,-89.9,y,-y,0,-.781,1.26],[34,-30,y,-y,0,-.76,1.26],[44,30,y,-y,0,-.755,1.26],[56,89.9,y,-y,0,-.78,1.26],[57,90,180,0,0,-.78,1.26]]
        for q,n in (('L',1),('R',-1)):
            t['upper_arm_'+q]+=[[36,-34,0,16*n],[46,-30,0,20*n],[57,2,0,9*n]];t['forearm_'+q]+=[[36,-60,0,0],[46,-50,0,0],[57,-7,0,0]]
            t['thigh_'+q]+=[[38,-16-n*8,0,2*n]];t['shin_'+q]+=[[38,30+n*8,0,0]];t['foot_'+q]+=[[57,36,0,0]]
        t['head']=[[22,8,0,0],[36,-4,0,0],[57,*down['head'][0][1:]]]
        up_=[(16,pose([side*X-side*.86,.17,1.24],45*side,lean=-10,legs={'L':(-96,8,60,20),'R':(-86,8,60,20)},hands=None,head=(8,0,0))),
             (36,over(side,None,8,(8,0,0))),(52,over(side,rub(side,0),24))]
        k=tracks(S[me],[(0,U)]+up_);k={j:[r for r in rows if r[0]>0] for j,rows in k.items()}
        A['roll_over'+suffix]=({'label':'Turn over','from':'sitting','to':name,'frames':70,'roles':{'guest':k,'partner':t} if side>0 else {'guest':t,'partner':k},'props':json.loads(json.dumps(laid))})
        back=lambda rows,n:{j:[[n-r[0],*r[1:]] for r in reversed(v) if 0<r[0]<n] for j,v in rows.items()}
        A['roll_back'+suffix]=({'label':'Sit up again','from':name,'to':'sitting','frames':71,'roles':{'guest':back(k,70),'partner':back(t,70)} if side>0 else {'guest':back(t,70),'partner':back(k,70)},'props':json.loads(json.dumps(laid))})
        work=[(f,over(side,rub(side,f),30+3*math.sin(f/72*math.pi),(18,0,0))) for f in range(9,144,9)]
        r=prone_pair(side,[(0,ready)]+work)
        r['guest' if side>0 else 'partner']={j:[x for x in v if x[0]>0] for j,v in r['guest' if side>0 else 'partner'].items()}
        r[who]={'head':[[70,-6,70,0]],'chest':[[36,-4,0,0],[108,-1,0,0]]}
        A['back_rub'+suffix]=({'label':'Rub their back','from':name,'to':name,'frames':145,'roles':r,'props':json.loads(json.dumps(laid)),'repeat_seconds':[14,36]})
        # A squirt of lotion into the palm first, warmed between the hands.
        pour=(side*X-side*.30,.52,1.12)
        hand=lambda dz,dy=0:(side*X-side*.24,.44+dy,1.12+dz)
        R,L=('R','L')
        lot=[(18,over(side,{L:hand(-.06),R:hand(.10,.16)},18,(24,0,0))),(34,over(side,{L:hand(-.03),R:hand(0,.17)},18,(26,0,0))),(48,over(side,{L:hand(-.03),R:hand(0,.15)},18,(26,0,0))),
             (62,over(side,{L:hand(-.05),R:hand(.05)},20,(22,0,0))),(72,over(side,{L:hand(-.01),R:hand(.09)},20,(22,0,0))),(82,over(side,{L:hand(-.05),R:hand(.05)},20,(22,0,0)))]
        lot+=[(96+f,over(side,rub(side,f),30,(18,0,0))) for f in range(0,73,9)]
        r=prone_pair(side,[(0,ready)]+lot)
        kneeler='guest' if side>0 else 'partner'
        r[kneeler]={j:[x for x in v if x[0]>0] for j,v in r[kneeler].items()}
        r[who]={'head':[[90,-10,66,0],[100,-4,72,0]],'shin_L':[[88,9,0,0],[98,40,0,0],[116,12,0,0]]}
        a=({'label':'Help with the sun lotion','from':name,'to':name,'frames':178,'roles':r,'props':json.loads(json.dumps(laid)),'loop_start':96,'loop_end':168,'repeat_seconds':[10,24]})
        bottle=hand_prop('sun_lotion','',[12,58])[0]
        for row in bottle['keys']:
            if row[3]>-1:row[5]=150
        a['props'][kneeler].append(bottle)
        A['lotion'+suffix]=a
    # The bag is on the outside of the towel.
    def share(asset,variant,label):
        a=lambda h,**k:sat(-1,-14,hands={'R':h,'L':(-X+.24,.05,.98)},**k)
        b=lambda h,**k:sat(1,-14,hands={'R':h,'L':(X+.24,.05,.98)},**k)
        keys=[(20,a((-X-.34,.12,1.10),head=(18,-30,0)),b((X-.24,.05,.98),head=(8,-24,0))),
              (42,a((-X-.04,.40,1.58),head=(16,8,0)),b((X-.24,.05,.98),head=(10,-28,0))),
              (62,a((-.05,.42,1.56),head=(8,34,0),twist=12),b((-.01,.42,1.56),head=(8,-32,0),twist=-12)),
              (78,a((-X-.02,.41,1.54),head=(8,20,0)),b((X-.10,.42,1.53),head=(8,-10,0))),
              (98,a((-X+.03,.545,1.415),head=(10,0,0),spine=5),b((X+.03,.545,1.415),head=(10,0,0),spine=5)),
              (114,a((-X+.03,.535,1.415),head=(10,6,0),spine=5),b((X+.03,.535,1.415),head=(10,-6,0),spine=5)),
              (136,a((-X-.02,.41,1.54),head=(6,28,0)),b((X-.04,.41,1.54),head=(6,-28,0))),
              (158,a((-X+.03,.54,1.415),head=(10,0,0),spine=5),b((X+.03,.54,1.415),head=(10,0,0),spine=5)),
              (178,a((-X-.16,.30,1.30),head=(8,16,0)),b((X-.16,.30,1.30),head=(8,-16,0)))]
        out=edge2(label,'sitting','sitting',198,keys,U0)
        out['props']['guest'].append(hand_prop(asset,variant,[22,180])[0]);out['props']['partner'].append(hand_prop(asset,variant,[64,176])[0])
        return out
    A['share_snack']=share('snack','Crisps','Share a snack')
    A['share_drink']=share('drink_can','','Share a drink')
    return {'format':FORMAT,'asset':'activity_towels','roles':['guest','partner'],'slots':{'here':{'guest':S[0],'partner':S[1]}},'occupancy':'exclusive','start':'standing','story':True,'variants':{},
        'personal_space':{'length':2.25,'placement':.42},'nodes':N,'actions':A}


if __name__=='__main__':
    for make in (standing,cuddle,towels):
        d=finish(make());write('animations/default/object/%s.caj'%d['asset'],d)
