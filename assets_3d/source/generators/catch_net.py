"""A big net on a pole, and everything somebody does with it when there is a monkey about.

The clips are written the wrong way round from most: net() says where the net goes, and the hands
follow because both grips are keyed. Everybody faces +Z and stays on the spot. Whatever plays them
does the running. Run after pastime_motion.py, which has the pose helpers.
"""
import json
import math
from kit_recipe import asset,part,place,stem,parts,turned
from pastime_motion import HIPS,P,ROOT,STAND,at,clip,prop
from pose_kit import pose

LONG,ROUND=1.30,.27                               # the pole, and the hoop on the end of it
RING=LONG+ROUND                                   # the middle of the hoop
HOLD,BUTT=.50,.10                                 # where the right and left hands go
WOOD,METAL,CORD,TAPE='b98a55','a3aba8','efe6cf','a8473a'


# ------------------------------------------------------------------ the net
def bag(rows,colour=CORD,thick=.0035,around=10):
    """rows of (middle, how wide, how deep) from the hoop to the toe, with cords between them."""
    def point(row,i):
        (x,y,z),w,d,(ux,uy,uz),(vx,vy,vz)=row;a=i*math.tau/around
        return tuple(m+u*w*math.cos(a)+v*d*math.sin(a) for m,u,v in zip((x,y,z),(ux,uy,uz),(vx,vy,vz)))
    for j,row in enumerate(rows):
        for i in range(around):
            if j:stem(point(row,i),point(row,i+1),thick,colour)
            # Slanted both ways, so it looks knotted.
            if j+1<len(rows):
                stem(point(row,i),point(rows[j+1],i+.5),thick,colour);stem(point(row,i+1),point(rows[j+1],i+.5),thick,colour)

def ringed(at_,w,d,lean):
    """One hoop of the bag. lean turns it from facing along Z to facing down, in degrees."""
    a=math.radians(lean);return (at_,w,d,(1,0,0),(0,math.cos(a),math.sin(a)))

def net(v,s):
    part(0,0,0,.034,LONG,.034,WOOD,'round')
    part(0,0,0,.040,.05,.040,METAL,'round')
    for y in (.06,.42):part(0,y,0,.039,.17,.039,TAPE,'round')
    part(0,LONG-.10,0,.044,.13,.044,METAL,'round')
    n=28
    for i in range(n):
        a,b=i*math.tau/n,(i+1.12)*math.tau/n
        stem((ROUND*math.sin(a),RING-ROUND*math.cos(a),0),(ROUND*math.sin(b),RING-ROUND*math.cos(b),0),.010,METAL)
    if s=='No bag':return
    if s=='Flying':rows=[ringed((0,RING,-z),ROUND*w,ROUND*w,0) for z,w in ((0,1),(.12,.99),(.25,.93),(.38,.78),(.49,.52),(.56,.16))]
    elif s=='Full':rows=[ringed((0,RING-y,-z),ROUND*w,ROUND*d,l) for y,z,w,d,l in ((0,0,1,1,0),(.10,.10,1.02,.95,35),(.22,.17,1.06,.98,65),(.36,.19,1.02,.98,85),(.48,.19,.78,.76,90),(.56,.19,.30,.30,90))]
    else:rows=[ringed((0,RING-y,-z),ROUND*w,ROUND*d,l) for y,z,w,d,l in ((0,0,1,1,0),(.10,.08,.96,.80,35),(.24,.12,.84,.50,70),(.39,.13,.66,.34,88),(.52,.13,.42,.22,90),(.60,.13,.12,.08,90))]
    bag(rows)


def broom(v,s):
    """As long as the net, and held the same way, for people who only want it gone."""
    part(0,0,0,.032,LONG,.032,WOOD,'round');part(0,.02,0,.038,.05,.038,TAPE,'round')
    part(0,LONG-.02,0,.44,.075,.075,'8a5a33','padded')
    for i in range(12):
        for k in (-1,0,1):
            x=(i-5.5)*.036;f=len(parts);part(0,0,0,.030,.27+.02*((i+k)%2),.024,('c9a04e','b98d3e','d8b261')[(i+k)%3],'padded');place(f,(x,LONG+.05,k*.020),turned(k*5,0,-x*42))
    part(0,LONG+.10,0,.45,.020,.085,TAPE,'padded')


# ------------------------------------------------------------------ where it goes
def unit(v):
    n=math.sqrt(sum(q*q for q in v));return [q/n for q in v]
def cross(a,b):return [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
def dot(a,b):return sum(p*q for p,q in zip(a,b))

def frame(pole,mouth):
    """Columns of the turn that points the pole and opens the hoop that way."""
    y=unit(pole);z=[m-dot(mouth,y)*q for m,q in zip(mouth,y)];z=unit(z);x=cross(y,z)
    return x,y,z
def degrees(x,y,z):
    """The same turn as pitch, yaw and roll, applied roll first as in the motion files."""
    p=math.asin(max(-1,min(1,-z[1])))
    if abs(z[1])<.9999:return [math.degrees(v) for v in (p,math.atan2(z[0],z[2]),math.atan2(x[1],y[1]))]
    return [math.degrees(p),math.degrees(math.atan2(-x[2],x[0])),0]
def forward(pole):
    """Which way the hoop opens on its way over the top and down."""
    return (0,-pole[2],math.hypot(pole[0],pole[1])) if pole[1]>=0 or pole[2]>.3 else (0,-pole[2],pole[1])
def across(pole):
    """And on its way round from right to left."""
    return (pole[2],0,-pole[0])

def swing(rows,state='Flying'):
    """rows of (frame, right hand, pole, mouth, right weight, left weight). Turned a little at a
    time, so that it goes round in an arc however far it is between two of them."""
    out=[];grips={'R':[0,0],'L':[0,0]}
    def add(f,h,pole,mouth,r,l):
        x,y,z=frame(pole,mouth);o=[q-HOLD*n for q,n in zip(h,y)]
        for side,where,sx,w in (('R',HOLD,-.19,r),('L',BUTT,.19,l)):
            if not w:continue
            # The wrist follows on from the arm, more or less.
            reach=[p+where*n-s for p,n,s in zip(o,y,(sx,1.36,.02))]
            a=math.atan2(dot(reach,x),dot(reach,z));grips[side][0]+=math.sin(a);grips[side][1]+=math.cos(a)
        out.append(at(f,*[round(q,4) for q in o],*[round(q,2) for q in degrees(x,y,z)],r=r,l=l))
    for i,a in enumerate(rows):
        a=list(a)+[1,1][len(a)-4:]
        add(*a)
        if i+1==len(rows):break
        b=list(rows[i+1])+[1,1][len(rows[i+1])-4:]
        for f in range(a[0]+2,b[0]-1,2):
            t=(f-a[0])/(b[0]-a[0]);mix=lambda p,q:[u+(v-u)*t for u,v in zip(p,q)]
            add(f,mix(a[1],b[1]),mix(unit(a[2]),unit(b[2])),mix(unit(a[3]),unit(b[3])),a[4]+(b[4]-a[4])*t,a[5]+(b[5]-a[5])*t)
    turn=lambda side:round(math.degrees(math.atan2(*grips[side])),1)
    return prop('catch_net',out,R=[0,HOLD,0,0,turn('R'),0],L=[0,BUTT,0,0,turn('L'),0],variant='Default',state=state)
def over(f,h,pole,r=1,l=1):return (f,h,pole,forward(pole),r,l)
def round_(f,h,pole,r=1,l=1):return (f,h,pole,across(pole),r,l)

# How it is held while they are after something: up behind the right shoulder.
COCKED=((-.17,1.36,.17),(-.10,.72,-.62))
def ready(f):return over(f,*COCKED)
WIDE={'L':(.15,0,.20),'R':(-.15,0,-.18)}
def poised(**k):
    a=dict(crouch=.09,spine=8,head=(-6,0,0),feet=WIDE);a.update(k);return P(**a)


# ------------------------------------------------------------------ what they do with it
def grab():
    """Good grief. A monkey. Luckily they always have one of these about them."""
    fling=P({'L':(.46,1.52,.16),'R':(-.46,1.52,.16)},up=.10,spine=-10,head=(-14,0,0),feet={'L':(.16,.12,.03),'R':(-.16,.12,.03)},toes={'L':24,'R':24})
    land=P({'L':(.42,1.30,.24),'R':(-.42,1.30,.24)},crouch=.12,spine=8,head=(-4,0,0),feet={'L':(.15,0,.03),'R':(-.15,0,.03)})
    feel=P({'L':(.36,1.18,.24),'R':(-.20,1.16,-.17)},crouch=.05,spine=6,twist=-16,head=(-6,14,0),feet={'L':(.13,0,.08),'R':(-.13,0,-.06)})
    clip('net_grab','Whip out a net',38,[(0,STAND),(4,fling),(9,land),(14,feel),(18,feel),(22,poised(spine=-6,crouch=.02)),(28,poised(crouch=.13,spine=12)),(37,poised())],
        [swing([(0,(0,-9,0),(0,1,0),(0,0,1),0,0),(17,(0,-9,0),(0,1,0),(0,0,1),0,0),
                (18,(-.20,1.17,-.16),(.10,.94,-.20),(0,0,1),1,0),(22,(-.24,1.66,.06),(.10,.95,-.30),(0,0,1),1,0),
                (28,(-.18,1.20,.36),(-.06,.62,.78),(0,-.78,.62),1,1),(37,*COCKED,forward(COCKED[1]),1,1)],'Flying')])

def going(key,name,base,hold,sway,**body):
    """Legs from an ordinary walk or run, with a net on top."""
    d=json.loads((ROOT/'animations/default/basic'/(base+'.caj')).read_text())
    n=d['frames'];tracks={j:r for j,r in d['tracks'].items() if j in ('root','hips') or j[:4] in ('thig','shin','foot','toe_')}
    top=P(**body)
    for j in ('spine','chest','head'):tracks[j]=[[0,*top[j]]]
    (hx,hy,hz),pole=hold;rows=[]
    for k in range(5):
        f=round(k*n/4);a=k*math.pi/2
        if f<n:rows.append(over(f,(hx+sway*math.sin(a),hy+sway*.8*math.cos(2*a),hz),(pole[0]+sway*math.sin(a)*1.6,pole[1],pole[2]+sway*.8*math.cos(2*a))))
    out={**d,'name':name,'loop':True,'tracks':tracks,'props':[swing(rows)]}
    (ROOT/'animations/default/prop'/(key+'.caj')).write_text(json.dumps(out)+'\n')

def about():
    going('net_run','Run with a net','run',COCKED,.030,spine=14,head=(-12,0,0))
    going('net_walk','Walk with a net','walk',((-.20,1.18,.14),(.05,.66,-.70)),.010,spine=4,head=(0,0,0))
    clip('net_ready','Ready with a net',48,[(0,poised()),(12,poised(sway=.05,crouch=.13,head=(-4,8,0))),(24,poised(crouch=.10)),(36,poised(sway=-.05,crouch=.13,head=(-4,-8,0))),(47,poised())],
        [swing([ready(0),over(12,(-.12,1.33,.18),(-.02,.76,-.56)),ready(24),over(36,(-.22,1.33,.18),(-.20,.72,-.60)),ready(47)])],loop=True)

def swings():
    # Straight down on top of it.
    down=P(crouch=.34,spine=46,fwd=-.02,head=(-18,0,0),feet={'L':(.15,0,.34),'R':(-.15,0,-.28)},toes={'R':30})
    clip('net_slam','Bring a net down on something',46,[(0,poised()),(7,poised(spine=-10,crouch=.12,head=(-2,0,0),fwd=-.05)),(11,poised(spine=-12,crouch=.14,head=(0,0,0),fwd=-.06)),
        (14,P(spine=14,crouch=.12,head=(-6,0,0),feet=WIDE)),(17,down),(27,down),(38,poised(spine=16)),(45,poised())],
        [swing([ready(0),over(7,(-.13,1.47,.02),(-.04,.50,-.86)),over(11,(-.12,1.46,.00),(-.03,.42,-.90)),over(14,(-.08,1.38,.36),(0,.86,.50)),
                over(16,(-.03,.80,.66),(0,.02,1)),over(17,(-.02,.45,.68),(0,-.35,.94)),over(27,(-.02,.45,.68),(0,-.35,.94)),over(37,(-.12,1.10,.40),(-.06,.70,.70)),ready(45)])],hits=[15,26])
    # Round from the right at the height of a table.
    wound=dict(twist=-38,spine=6,crouch=.14,head=(-4,26,0));through=dict(twist=34,spine=12,crouch=.16,head=(-4,-22,0))
    clip('net_swipe','Swipe a net across',40,[(0,poised()),(7,poised(**wound)),(10,poised(**wound)),(13,poised(crouch=.16,spine=14)),(16,poised(**through)),(22,poised(**through)),(39,poised())],
        [swing([ready(0),round_(7,(-.44,1.06,.02),(-.86,.10,-.44)),round_(10,(-.44,1.02,.04),(-.88,.06,-.40)),round_(12,(-.28,.96,.46),(-.52,-.06,.84)),round_(13,(-.06,.94,.56),(-.02,-.08,1)),
                round_(15,(.14,.96,.50),(.62,-.04,.78)),round_(17,(.22,1.02,.36),(.94,.06,.30)),round_(22,(.22,1.06,.34),(.94,.16,.22)),over(32,(-.10,1.30,.34),(.10,.92,.10)),ready(39)])],hits=[11,18])
    # Along the ground and up. This is the one that gets monkeys.
    wound=dict(twist=-32,spine=26,crouch=.30,head=(-14,22,0));through=dict(twist=26,spine=16,crouch=.18,head=(-10,-16,0))
    clip('net_scoop','Scoop along the ground with a net',44,[(0,poised()),(7,poised(**wound)),(10,poised(**wound)),(13,poised(crouch=.34,spine=36,head=(-20,0,0))),(17,poised(**through)),(24,poised(**through)),(43,poised())],
        [swing([ready(0),round_(7,(-.42,.72,.06),(-.84,-.34,-.24)),round_(10,(-.42,.66,.10),(-.86,-.36,-.10)),round_(12,(-.26,.56,.50),(-.56,-.25,.79)),round_(13,(-.06,.55,.60),(-.04,-.25,.97)),
                round_(15,(.12,.60,.56),(.56,-.27,.78)),(17,(.16,.92,.48),(.66,.26,.70),(.35,.85,-.4),1,1),(24,(.14,1.02,.44),(.52,.44,.72),(.2,.9,-.45),1,1),over(34,(-.12,1.28,.34),(.0,.92,.20)),ready(43)])],hits=[11,20])
    # It is right by their feet. Pole nearly upright, and round it goes like a mop.
    mop=dict(crouch=.10,spine=22,head=(26,0,0),feet=WIDE)
    clip('net_feet','Mop round your feet with a net',32,[(0,poised()),(4,poised(twist=-16,**mop)),(9,poised(**mop)),(13,poised(twist=16,**mop)),(18,poised(twist=16,**mop)),(31,poised())],
        [swing([ready(0),round_(4,(-.34,1.27,.33),(-.34,-.90,.24)),round_(6,(-.24,1.26,.42),(-.20,-.92,.30)),round_(9,(-.06,1.26,.46),(.02,-.95,.24)),round_(12,(.08,1.26,.42),(.26,-.92,.26)),
                (15,(.12,1.26,.42),(.36,-.72,.56),(.55,.75,.30),1,1),(19,(.12,1.26,.40),(.42,.10,.90),(.2,.9,-.35),1,1),over(25,(-.08,1.32,.32),(.0,.90,.30)),ready(31)])],hits=[3,16])
    # On tiptoe, or a bit more than that.
    leap=P(up=.16,spine=-6,head=(-26,0,0),feet={'L':(.12,.20,.02),'R':(-.12,.17,-.16)},toes={'L':30,'R':38})
    clip('net_high','Snatch at something overhead',42,[(0,poised()),(8,poised(crouch=.28,spine=20,head=(-34,0,0))),(12,leap),(16,leap),(20,poised(crouch=.20,spine=12,head=(-20,0,0))),(41,poised())],
        [swing([ready(0),over(8,(-.16,1.10,.10),(-.04,.52,-.84)),over(11,(-.12,1.72,.20),(-.02,.92,.10)),over(14,(-.06,1.70,.42),(0,.62,.78)),over(17,(-.04,1.36,.54),(0,.24,.97)),over(22,(-.06,1.06,.50),(0,.36,.93)),over(32,(-.14,1.26,.32),(-.04,.95,.20)),ready(41)])],hits=[10,18])
    # Everything they have got. The game slides them forward from frame 8 to 24.
    floor=lambda p,y,**k:pose([0,y,0],0,pitch=p,legs={'L':(0,3,k.pop('kl',8),-50),'R':(0,3,k.pop('kr',18),-50)},**k)
    flat=lambda **k:floor(88,.16,**k)
    kneel=P({'L':(.22,.05,.42)},spine=62,crouch=.50,fwd=-.16,feet={'L':(.10,.04,-.14),'R':(-.10,.04,-.14)},toes={'L':50,'R':50},head=(-20,0,0))
    clip('net_dive','Dive with a net',104,[(0,poised()),(7,poised(crouch=.32,spine=30,head=(-24,0,0))),(11,floor(50,.72,head=(-34,0,0))),(16,floor(74,.46,head=(-34,0,0),kl=26,kr=44)),(20,flat(head=(-24,0,0),kl=34,kr=60)),
        (26,flat(head=(-6,0,0))),(38,flat(head=(8,0,0))),(46,flat(head=(-30,0,0))),(58,flat(head=(-26,10,0))),(70,floor(78,.26,hands={'L':(.27,.04,.50)},head=(-16,0,0))),(80,kneel),(92,poised(crouch=.24,spine=30,head=(4,0,0))),(103,poised())],
        [swing([ready(0),over(7,(-.16,1.02,.10),(-.04,.60,-.76)),over(11,(-.10,1.24,.62),(0,.42,.90)),over(16,(-.06,.72,.84),(0,-.05,1)),over(20,(-.04,.20,.88),(0,-.10,1)),over(68,(-.04,.16,.86),(0,-.07,1)),
                over(71,(-.14,.16,.62),(0,.02,1),1,0),over(80,(-.24,.30,.44),(0,.30,.95),1,0),over(92,(-.18,1.00,.36),(-.05,.72,.68)),ready(103)])],hits=[12,30],personal_space={'length':1.,'radius':.5})

def afterwards():
    # Got it! Haven't they?
    peer=dict(spine=10,head=(16,36,0),crouch=.04,feet={'L':(.12,0,.06),'R':(-.12,0,-.04)})
    side=(-.46,1.20,.36);lie=(.97,.10,.10);tome=(-.1,.34,-.94)
    pat=lambda i:P({'L':(.44+.05*(i%2),1.22-.06*(i%2),.26)},**peer)
    clip('net_empty','Find nothing in the net',84,[(0,poised()),(10,P({'L':(.34,1.16,.30)},**peer)),(18,pat(0)),(23,pat(1)),(28,pat(0)),(33,pat(1)),(40,P({'L':(.40,1.24,.34)},spine=-4,head=(-10,0,0))),
        (48,P({'L':(.46,1.16,.26)},spine=4,head=(4,-26,0),twist=-8)),(58,P({'L':(.46,1.16,.26)},spine=4,head=(4,26,0),twist=8)),(70,poised(crouch=.05)),(83,poised())],
        [swing([ready(0),(10,side,lie,tome,1,0),(38,side,lie,tome,1,0),(46,(-.42,1.26,.36),lie,(0,-1,.1),1,0),(49,(-.42,1.18,.36),lie,(0,-1,.1),1,0),(52,(-.42,1.27,.36),lie,(0,-1,.1),1,0),(55,(-.42,1.19,.36),lie,(0,-1,.1),1,0),
                (60,(-.36,1.24,.34),(.7,.6,.2),(0,-.3,.9),1,0),(70,(-.18,1.30,.24),(0,.95,-.1),(0,.1,1),1,1),ready(83)],'Default')])
    # Holding it like a pikestaff, with a fist to spare.
    staff=lambda i:P({'L':(.26,1.50+.12*(i%2),.34-.05*(i%2))},spine=6,crouch=.02+.03*(i%2),head=(-6,8*(-1)**i,0),feet={'L':(.14,0,.12),'R':(-.13,0,-.06)})
    clip('net_shake','Shake a fist and a net',86,[(0,poised())]+[(10+i*7,staff(i)) for i in range(8)]+[(68,P(HIPS_L,spine=-4,head=(-6,0,0))),(85,poised())],
        [swing([ready(0),(10,(-.32,1.08,.26),(-.04,1,.02),(0,0,1),1,0),(17,(-.32,1.16,.26),(-.04,1,.02),(0,0,1),1,0),(24,(-.32,1.08,.26),(-.04,1,.02),(0,0,1),1,0),(31,(-.32,1.16,.26),(-.04,1,.02),(0,0,1),1,0),
                (38,(-.32,1.08,.26),(-.04,1,.02),(0,0,1),1,0),(45,(-.32,1.16,.26),(-.04,1,.02),(0,0,1),1,0),(52,(-.32,1.08,.26),(-.04,1,.02),(0,0,1),1,0),(70,(-.32,1.06,.24),(-.04,1,.02),(0,0,1),1,0),ready(85)],'Default')])
    # Come down from there.
    jab=lambda i:P(up=.07*(i%2),crouch=.08*(1-i%2),spine=-4,head=(-34,0,0),feet={'L':(.14,.05*(i%2),.12),'R':(-.13,.04*(i%2),-.10)},toes={'L':20*(i%2),'R':24*(i%2)})
    clip('net_poke','Poke at something out of reach',64,[(0,poised(head=(-26,0,0)))]+[(9+i*6,jab(i)) for i in range(7)]+[(54,P(crouch=.02,spine=0,head=(-30,0,0),feet=WIDE)),(63,poised(head=(-26,0,0)))],
        [swing([ready(0)]+[over(9+i*6,(-.12,1.30+.30*(i%2),.30),(0,.90,.42)) for i in range(7)]+[over(54,(-.16,1.14,.28),(-.02,.97,.16)),ready(63)],'Default')])
    # It was here a moment ago.
    shade=lambda y,**k:P(tips={'L':(.03,1.70,.125,58)},head=(-2,y,0),twist=y*.3,spine=2,**k)
    under=dict(crouch=.42,spine=40,fwd=-.10,feet={'L':(.13,0,.22),'R':(-.13,0,-.18)},toes={'R':34})
    over_=((-.21,1.16,.16),(.05,.62,-.74))
    clip('net_search','Look about with a net',116,[(0,poised()),(12,shade(38)),(28,shade(44)),(42,shade(-40)),(58,shade(-46)),(70,P({'L':(.20,.62,.30)},head=(-20,22,0),**under)),(80,P({'L':(.20,.62,.30)},head=(-18,-24,0),**under)),(90,P({'L':(.20,.62,.30)},head=(-18,0,0),**under)),
        (103,P(arms={'L':(-10,34,-84,0)},spine=-3,head=(2,0,10),up=.0)),(115,poised())],
        [swing([ready(0),over(12,*over_,1,0),over(58,*over_,1,0),over(70,(-.36,.80,.18),(-.10,.92,-.30),1,0),over(90,(-.36,.80,.18),(-.10,.92,-.30),1,0),over(103,*over_,1,0),ready(115)],'Default')])
    # And that is that.
    dust=lambda i:P({'L':(.05,1.18+.06*(i%2),.32),'R':(-.05,1.18+.06*(1-i%2),.32)},spine=4,head=(10,0,0))
    clip('net_away','Put a net away',54,[(0,poised()),(8,P({'L':(.30,1.10,.20)},twist=-14,spine=4,head=(0,10,0))),(14,P({'L':(.30,1.08,.20),'R':(-.20,1.14,-.17)},twist=-14,spine=6,head=(0,12,0)))]+[(22+i*5,dust(i)) for i in range(5)]+[(53,STAND)],
        [swing([ready(0),(8,(-.24,1.56,.02),(.08,.96,-.24),(0,0,1),1,0),(14,(-.20,1.15,-.16),(.10,.94,-.20),(0,0,1),1,0),(16,(-.20,.95,-.16),(.10,.94,-.20),(0,0,1),1,0),(17,(0,-9,0),(0,1,0),(0,0,1),0,0)],'Default')])

def got_it():
    """Straight after any of the swings. The hoop turns over so nothing can climb out, and up it goes."""
    low=P(crouch=.30,spine=40,head=(-14,0,0),feet={'L':(.15,0,.30),'R':(-.15,0,-.24)},toes={'R':26})
    proud=lambda i:P(crouch=.03+.02*(i%2),spine=-8,sway=.02*(-1)**i,head=(-10,6*(-1)**i,0),feet={'L':(.17,0,.10),'R':(-.17,0,-.06)})
    up=((-.10,1.22,.40),(.02,.60,.80),(0,.80,-.60))
    sway=lambda f,i:(f,(-.10+.02*(-1)**i,1.22+.03*(i%2),.40),(.02+.05*(-1)**i,.60,.80),(0,.80,-.60),1,1)
    clip('net_got','Got something in the net',132,[(0,low),(8,low),(16,P(crouch=.16,spine=18,head=(-6,0,0),feet={'L':(.16,0,.20),'R':(-.16,0,-.14)}))]+[(28+i*10,proud(i)) for i in range(10)]+[(131,proud(0))],
        [swing([(0,(-.02,.50,.66),(0,-.30,.95),(0,-1,-.3),1,1),(5,(-.02,.62,.64),(0,-.12,.99),(1,-.1,0),1,1),(10,(-.04,.78,.58),(0,.12,.99),(.2,1,0),1,1),(18,(-.08,1.02,.48),(0,.40,.90),(0,.90,-.40),1,1)]
               +[sway(28+i*10,i) for i in range(10)]+[sway(131,0)],'Full')])

HIPS_L={'L':(.21,1.0,-.02)}

if __name__=='__main__':
    asset('catch_net','Catching net','props/tools','net monkey animal catch pole hoop butterfly fishing trap',net,states=('Default','Flying','Full','No bag'),grip=[0,HOLD,0,0,0,0])
    asset('broom','Stiff broom','props/tools','broom brush sweep stall market shop tool',broom,grip=[0,HOLD,0,0,0,0])
    grab();about();swings();afterwards();got_it()
