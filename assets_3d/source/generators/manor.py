"""A country house and the stone that goes with it: the house in blocks to stand side by side, an
orangery that can be walked through, terrace walls with balustrades, steps, statues, urns, a big
fountain, a temple, a bridge and the gates.

Fronts face +Z and the ground is y=0, with a footing below. The terrace is 1.2 m up: its wall stands on
the low side with y=0 at the bottom, and the steps go over a slope four metres long.
"""
import math
import random
from kit_recipe import asset,part,parts,place,turned,stem,walling
from harbour_houses import onto,shade,pitched

STONE,PALE,DEEP,LEAD,GLASS,WHITE,GOLD,IRON='c4b592','d6c9a9','a99a79','7f878c','33454f','f1ecdf','c9a14a','2b3033'
ASHLAR,BRICK,SLATE='Coastal limestone','Running-bond brick','Harbour · Old slates'
MOSS,WATER='8d9468','5fa3b0'
UP=1.2

def box(x,y,z,w,h,d,c,yaw=0):part(x,y,z,w,h,d,c,'box',yaw)
def drum(x,y,z,w,h,c,d=None):part(x,y,z,w,h,d or w,c,'round')
def ball(x,y,z,w,h,d,c):part(x,y-h/2,z,w,h,d,c,'ball')
def loft(rows,x=0,y=0,z=0,c=STONE,n=22,rough=.85,**k):parts.append(['loft',c,x,y,z,1,1,1,0,rough,0,0,dict(rows=[[*r[:5],r[5] if len(r)>5 else c] for r in rows],n=n,exact=True,**k)])
def turn(rows,x=0,y=0,z=0,c=STONE,n=20):loft([[a,0,0,b,b,*r] for a,b,*r in rows],x,y,z,c,n)

# ------------------------------------------------------------------ the house
def sash(x,y,z,w=1.05,h=2.0,yaw=0,cap='flat'):
    f=len(parts)
    box(0,-.03,0,w+.30,h+.10,.07,PALE);box(0,0,.012,w,h,.07,GLASS);parts[-1].append(.14)
    for i in (-1,1):box(i*w/6,0,.030,.030,h,.06,WHITE)
    for j in range(1,4):box(0,h*j/4-.015,.030,w,.05 if j==2 else .028,.07,WHITE)
    box(0,-.13,.08,w+.42,.10,.26,PALE)
    if cap=='flat':box(0,h+.07,.05,w+.40,.12,.18,PALE);box(0,h+.19,.09,w+.52,.05,.28,PALE)
    elif cap=='point':
        box(0,h+.07,.05,w+.40,.10,.18,PALE)
        walling(0,h+.17,.08,w+.56,.30,.24,ASHLAR,shape='gable')
    onto(f,(x,y,z),yaw)

def column(x,y,z,h,r=.30,c=PALE,flutes=True):
    box(x,y,z,r*2.7,.14,r*2.7,c);turn([[.14,r*1.28],[.22,r*1.32],[.28,r*1.12],[.32,r*1.02],[h*.35,r],[h-.42,r*.86],[h-.40,r*.98],[h-.36,r*.86],[h-.28,r*.90],[h-.18,r*1.24],[h-.14,r*1.24]],x,y,z,c)
    box(x,y+h-.14,z,r*2.7,.14,r*2.7,c)

def baluster(x,y,z,h=.62,c=PALE):turn([[0,.075],[.05,.075],[.06,.045],[.12,.050],[.22,.082],[.32,.060],[.44,.036],[h-.09,.042],[h-.06,.070],[h,.070]],x,y,z,c,8)

def balustrade(long,x=0,y=0,z=0,yaw=0,ends=True,gap=.27):
    """A rail on little stone legs, 0.95 m high."""
    f=len(parts);box(0,0,0,long,.16,.30,PALE)
    n=max(1,round((long-(.5 if ends else 0))/gap))
    for i in range(n):baluster((i+.5-n/2)*(long-(.5 if ends else 0))/n,.16,0)
    box(0,.78,0,long,.10,.26,PALE);box(0,.88,0,long+.04,.07,.34,STONE)
    if ends:
        for s in (-1,1):box(s*(long/2-.14),.16,0,.28,.64,.30,PALE)
    onto(f,(x,y,z),yaw)

def stack(x,y,z,n=4,h=1.5):
    walling(x,y,z,.42*n+.2,h,.70,ASHLAR);box(x,y+h,z,.42*n+.36,.12,.86,PALE)
    for i in range(n):drum(x+(i-(n-1)/2)*.42,y+h+.12,z,.25,.42,'b9643f')

def shell(w,d,h,floors,finish=ASHLAR,quoins=True,rail=True,openings=lambda i:None):
    walling(0,-.6,0,w+.16,1.05,d+.16,ASHLAR);box(0,.45,0,w+.24,.10,d+.24,PALE)
    walling(0,.45,0,w,h-.45,d,finish)
    for i in range(1,floors):box(0,h*i/floors-.10,0,w+.18,.20,d+.18,PALE)
    if quoins:
        for a in (-1,1):
            for b in (-1,1):
                for j in range(int((h-.6)/.42)):s=.62 if j%2 else .42;box(a*(w/2-s/2+.03),.56+j*.42,b*(d/2-.30+.03),s,.38,.60 if not j%2 else .40,PALE)
    box(0,h-.28,0,w+.30,.12,d+.30,PALE);box(0,h-.16,0,w+.56,.10,d+.56,PALE);box(0,h-.06,0,w+.70,.08,d+.70,STONE)
    # A flat roof with a rail round it, for the view.
    box(0,h,0,w-.1,.05,d-.1,LEAD)
    for i in range(round(w/.8)):box((i+.5-round(w/.8)/2)*.8,h+.05,0,.05,.05,d-.6,shade(LEAD,.86))
    if rail:
        n=max(2,round(w/3.2))
        for q in (-1,1):
            for i in range(n):balustrade(w/n,(i+.5-n/2)*w/n,h+.02,q*(d/2-.12),0)
            balustrade(d-.5,q*(w/2-.12),h+.02,0,90)

def bell(x,top,z,k,c=GOLD):
    """k across, hanging from top. Anything with a part marked bell can be rung."""
    d=shade(c,.8);loft([[0,0,0,.50*k,.50*k,d],[.06*k,0,0,.49*k,.49*k],[.18*k,0,0,.39*k,.39*k],[.60*k,0,0,.29*k,.29*k],[.80*k,0,0,.22*k,.22*k],[.92*k,0,0,.07*k,.07*k,d],[1.02*k,0,0,.05*k,.05*k,d]],x,top-1.02*k,z,c,20,.35,word='bell')
    ball(x,top-1.02*k,z,.17*k,.20*k,.17*k,IRON);parts[-1].extend([.6,0,0,'bell'])

def urn(x,y,z,k=1.,fill=None,c=PALE):
    box(x,y,z,.40*k,.10*k,.40*k,c);turn([[.10,.13],[.14,.16],[.20,.07],[.30,.075],[.36,.17],[.48,.27],[.60,.29],[.72,.24],[.78,.26],[.82,.33],[.86,.34],[.87,.29],[.80,.24]] if k==1 else [[a*k,b*k] for a,b in ((.10,.13),(.14,.16),(.20,.07),(.30,.075),(.36,.17),(.48,.27),(.60,.29),(.72,.24),(.78,.26),(.82,.33),(.86,.34),(.87,.29),(.80,.24))],x,y,z,c)
    if fill is None:return
    rng=random.Random(5);ball(x,y+.84*k,z,.52*k,.20*k,.52*k,'5b4636')
    if fill=='ball':ball(x,y+1.16*k,z,.74*k,.70*k,.74*k,'376037');parts[-1].extend([.92,0,0,'clipped']);return
    for i in range(26):
        a=i*2.4;r=.33*math.sqrt((i+.5)/26)*k;part(x+r*1.15*math.cos(a),y+(.84+.24*(1-r/.36/k)+rng.uniform(0,.08))*k,z+r*1.15*math.sin(a),.17*k,.13*k,.17*k,rng.choice(('4c7d45','5f9150','3f6e3d')),'crown')
        if i%2:part(x+r*1.25*math.cos(a+.3),y+(.95+.24*(1-r/.36/k)+rng.uniform(0,.08))*k,z+r*1.25*math.sin(a+.3),.10*k,.09*k,.10*k,rng.choice(fill),'crown')

def house(v,s):
    if v=='The middle, with a portico':
        w,d,h=14.,9.,8.2;shell(w,d,h,2)
        for i in (-2,2):sash(i*2.55,1.15,d/2,1.15,2.25,cap='point')
        for i in range(-2,3):sash(i*2.55,5.0,d/2,1.10,1.95,cap='flat')
        for i in (-1,1):sash(i*2.0,1.15,d/2,.95,2.25)
        # The door, twice as high as anybody.
        for q in (-1,1):box(q*.55,.55,d/2+.02,1.06,2.95,.10,'2f4a3f');[box(q*.55,.75+k*.92,d/2+.075,.72,.72,.03,'3b5a4d') for k in range(3)];ball(q*.14,1.85,d/2+.11,.08,.08,.08,GOLD)
        box(0,3.50,d/2+.02,2.5,.16,.22,PALE)
        # Four columns and a triangle on top.
        p=d/2+2.1
        for q in (-3.15,-1.05,1.05,3.15):column(q,.55,p-.35,6.6,.36)
        for q in (-3.15,3.15):box(q,.55,d/2+.06,.62,6.6,.16,PALE)
        box(0,.40,d/2+1.10,7.7,.15,2.2,STONE);box(0,-.6,d/2+1.10,7.5,1.0,2.1,DEEP)
        for i in range(3):box(0,-.45+.13*(2-i),p+.10+.32*i,7.7,.60,.36,shade(STONE,.98-.03*i))
        box(0,7.15,d/2+1.05,7.5,.42,2.3,PALE);box(0,7.57,d/2+1.08,7.9,.14,2.5,STONE)
        k=len(parts);walling(0,0,0,7.9,1.5,2.4,ASHLAR,shape='gable');onto(k,(0,7.71,d/2+1.06),0)
        for q in (-1,1):
            k=len(parts);box(0,-.05,0,4.22,.14,2.6,PALE);place(k,(q*1.98,8.46,d/2+1.08),turned(0,0,-q*20.8))
        # Arms. Two monkeys, rampant. The family has never explained it.
        ball(0,8.22,d/2+2.27,.62,.74,.10,'8f2f35');ball(0,8.22,d/2+2.30,.34,.44,.08,GOLD)
        for q in (-1,1):ball(q*.62,8.12,d/2+2.27,.24,.46,.12,PALE);ball(q*.58,8.44,d/2+2.28,.20,.20,.13,PALE);stem((q*.72,7.98,d/2+2.27),(q*1.04,8.16,d/2+2.27),.04,PALE)
        # A little round tower, with a flag.
        drum(0,h+.05,-1.,3.2,1.0,PALE);box(0,h+.05,-1.,2.6,.4,2.6,STONE)
        for i in range(8):a=i*math.tau/8;column(1.25*math.cos(a),h+1.05,-1.+1.25*math.sin(a),1.5,.11)
        drum(0,h+2.55,-1.,3.1,.16,PALE);turn([[0,1.42],[.30,1.36],[.70,1.12],[1.0,.72],[1.14,.30],[1.18,.16],[1.5,.13],[1.55,.02]],0,h+2.71,-1.,'6f9a8c')
        stem((0,h+4.2,-1),(0,h+6.4,-1),.03,WHITE);ball(0,h+6.42,-1,.11,.11,.11,GOLD);box(.52,h+5.72,-1,1.0,.60,.02,'8f2f35');box(.52,h+5.97,-1,1.0,.12,.026,GOLD)
        for q in (-1,1):stack(q*5.2,h+.05,-1.6,4,1.7);urn(q*(w/2-.12),h+.98,d/2-.12);urn(q*4.4,h+.98,d/2-.12)
        # Round the back.
        for i in range(-2,3):sash(i*2.55,1.15,-d/2,1.05,2.0,180);sash(i*2.55,5.0,-d/2,1.05,1.95,180)
        return
    if v=='Stables, with a clock':
        w,d,h=11.,6.,4.4;walling(0,-.6,0,w,h+.6,d,BRICK);box(0,h-.12,0,w+.2,.14,d+.2,PALE);pitched(w,d,h,30,.25,SLATE,BRICK)
        for x in (-3.8,3.8):
            box(x,0,d/2+.02,2.3,2.9,.10,'2f4a3f');box(x,2.9,d/2+.03,2.7,.22,.16,PALE)
            for q in (-1,1):box(x+q*1.24,0,d/2+.02,.20,2.9,.16,PALE);stem((x+q*1.0,.2,d/2+.085),(x+q*.15,2.6,d/2+.085),.035,'3b5a4d')
        for x in (-1.5,1.5):sash(x,1.1,d/2,.85,1.45)
        H0=h;h+=1.15;walling(0,H0,0,2.0,h+2.1-H0,2.0,BRICK);box(0,h+2.1,0,2.3,.14,2.3,PALE)
        parts.append(['round',WHITE,0,h+1.5,1.01,1.1,.12,1.1,0,.8,0,90]);h+=.4;stem((0,h+1.10,1.10),(0,h+1.44,1.10),.022,IRON);stem((0,h+1.10,1.10),(.22,h+1.00,1.10),.022,IRON);h-=.4
        for i in range(4):a=math.radians(45+90*i);stem((.62*math.cos(a)*1.2,h+2.24,.62*math.sin(a)*1.2),(.62*math.cos(a)*1.2,h+3.6,.62*math.sin(a)*1.2),.05,WHITE)
        box(0,h+3.42,0,1.5,.10,.10,WHITE);bell(0,h+3.42,0,.62)
        part(0,h+3.55,0,2.1,1.1,2.1,'6f9a8c','cone');stem((0,h+4.55,0),(0,h+5.35,0),.02,IRON);box(.12,h+5.17,0,.5,.12,.02,GOLD)
        return
    w,d,h=9.,8.,7.2;shell(w,d,h,2)
    n=3
    for i in range(n):
        x=(i-1)*2.7
        if v=='Wing with a bay' and i==1:continue
        sash(x,1.05,d/2,1.10,2.1,cap='point');sash(x,4.45,d/2,1.05,1.75)
    if v=='Wing with a bay':
        # Three sides of an octagon, with a balcony on the top of it.
        walling(0,-.6,d/2+.55,2.4,4.6,1.1,ASHLAR)
        for q in (-1,1):k=len(parts);walling(0,-.6,-.45,1.5,4.6,.9,ASHLAR);onto(k,(q*1.42,0,d/2+.72),q*52)
        sash(0,1.05,d/2+1.10,1.15,2.2);[sash(q*1.42+q*math.sin(math.radians(52))*.02,1.05,d/2+.72+.02,.80,2.2,q*52) for q in (-1,1)]
        box(0,3.92,d/2+.62,3.9,.14,1.7,PALE);balustrade(3.0,0,4.05,d/2+1.32);[balustrade(1.0,q*1.72,4.05,d/2+.74,90) for q in (-1,1)]
        for q in (-1,1):box(q*.36,4.10,d/2+.02,.66,2.15,.08,WHITE);box(q*.36,4.22,d/2+.04,.50,1.9,.07,GLASS)
        box(0,6.28,d/2+.05,1.9,.14,.22,PALE)
    for q in (-1,1):stack(q*2.6,h+.05,-1.8,3,1.5)
    for q in (-1,1):urn(q*(w/2-.12),h+.98,d/2-.12)
    for q in (-1,1):
        for z in (-1.8,1.8):sash(q*w/2,1.05,z,1.0,2.0,q*90);sash(q*w/2,4.45,z,1.0,1.7,q*90)
    for i in range(n):sash((i-1)*2.7,1.05,-d/2,1.0,2.0,180);sash((i-1)*2.7,4.45,-d/2,1.0,1.7,180)

# ------------------------------------------------------------------ to walk through
OW,OD,OH=12.,6.,4.
def orangery(v,s):
    """Tall arches with glass in, open in the middle and at both ends. Oranges have been known."""
    box(0,-.4,0,OW+.2,.42,OD+.2,STONE)
    for x in range(round(OW)):
        for z in range(round(OD)):
            if (x+z)%2:box(x-OW/2+.5,.0205,z-OD/2+.5,.98,.004,.98,'9c9a90')
    posts=[(-6+i*2.4,q*OD/2) for i in range(6) for q in (-1,1)]+[(q*OW/2,z) for q in (-1,1) for z in (-1.1,1.1)]
    for x,z in posts:
        box(x,.02,z,.44,OH-.02,.44,PALE);box(x,.02,z,.56,.36,.56,STONE);box(x,OH-.62,z,.54,.14,.54,STONE)
    def pane(x,z,w,yaw,way=False):
        f=len(parts)
        for i in range(9):a=math.pi*i/8;box((w/2+.02)*math.cos(a),2.55+(w/2)*math.sin(a)*.62-.06,0,.36,.20,.30,PALE)
        box(0,3.12,0,w,.30,.26,PALE)
        if not way:
            box(0,.02,0,w,.42,.26,PALE);box(0,.44,0,w-.02,2.55,.03,'9cbfc1')
            for i in (-1,0,1):box(i*w/4,.44,0,.035,2.6,.06,WHITE)
            for j in range(3):box(0,1.05+j*.68,0,w,.035,.06,WHITE)
        onto(f,(x,0,z),yaw)
    for i in range(5):
        x=-4.8+i*2.4;pane(x,OD/2,1.96,0,i==2);pane(x,-OD/2,1.96,0)
    for q in (-1,1):
        pane(q*OW/2,0,1.76,90,True)
        for z in (-2.05,2.05):pane(q*OW/2,z,1.46,90)
    box(0,OH-.48,OD/2,OW+.5,.36,.50,PALE);box(0,OH-.48,-OD/2,OW+.5,.36,.50,PALE)
    for q in (-1,1):box(q*OW/2,OH-.48,0,.50,.36,OD-.4,PALE)
    box(0,OH-.12,0,OW+.8,.12,OD+.8,PALE);box(0,OH,0,OW,.05,OD,LEAD)
    for q in (-1,1):balustrade(OW-.2,0,OH+.02,q*(OD/2-.05),0,gap=.34);balustrade(OD-.6,q*(OW/2-.05),OH+.02,0,90,gap=.34)
    # A glass lid along the middle, which rings when it is run on.
    box(0,OH+.05,0,6.4,.42,2.2,WHITE)
    for q in (-1,1):k=len(parts);box(0,0,0,6.3,.05,1.28,'9cbfc1');place(k,(0,OH+.80,q*.55),turned(q*30))
    box(0,OH+1.06,0,6.5,.09,.16,WHITE)
    for i in range(6):
        for q in (-1,1):k=len(parts);box(0,.02,0,.06,.06,1.30,WHITE);place(k,((i-2.5)*1.24,OH+.80,q*.55),turned(q*30))

TW=1.9
def temple(v,s):
    """Round, open and quite useless. Somebody proposed in it once."""
    for i in range(3):drum(0,-.4,0,5.4-.7*i,.40+.16*(i+1),shade(STONE,1-.03*(2-i)))
    for i in range(8):a=math.tau*(i+.5)/8;column(TW*math.cos(a),.48,TW*math.sin(a),2.9,.17)
    drum(0,3.38,0,4.5,.30,PALE);drum(0,3.68,0,4.8,.10,STONE)
    turn([[0,2.15],[.14,2.15],[.20,2.02],[.62,1.86],[1.05,1.50],[1.40,.98],[1.60,.42],[1.66,.18],[1.84,.12],[1.90,.16],[2.0,.13],[2.08,.02]],0,3.78,0,'6f9a8c' if v=='Copper roof' else PALE,28)
    ball(0,5.98,0,.26,.26,.26,GOLD)

def bridge(v,s):
    """Six metres of flat stone deck at ground level, with a rail to walk along on both sides."""
    box(0,-.30,0,6.0,.34,2.6,STONE)
    for q in (-1,1):
        balustrade(5.2,0,.04,q*1.18,0)
        for e in (-1,1):box(e*2.80,-.9,q*1.18,.46,2.0,.46,PALE);box(e*2.80,1.10,q*1.18,.56,.09,.56,STONE);ball(e*2.80,1.34,q*1.18,.34,.34,.34,PALE)
        for x in (-1.5,1.5):
            for i in range(7):a=math.pi*(i+.5)/7;k=len(parts);box(0,-.12,0,.50,.26,.16,PALE);place(k,(x+1.05*math.cos(a),-1.35+1.0*math.sin(a),q*1.27),turned(0,0,math.degrees(a)-90))
        box(0,-1.9,q*1.10,.7,1.62,.30,DEEP)

# ------------------------------------------------------------------ the terrace
def terrace(v,s):
    # A strip of paving behind, over the edge of the ground.
    if v=='Pier with an urn' or v=='Pier with a ball':
        box(0,UP-.45,-.52,.70,.45,.58,STONE)
        walling(0,-.5,0,.70,UP+.5,.70,ASHLAR);box(0,UP,0,.80,.10,.80,PALE);box(0,UP+.10,0,.56,.90,.56,PALE);box(0,UP+1.0,0,.70,.08,.70,STONE)
        if 'ball' in v:drum(0,UP+1.08,0,.20,.08,PALE);ball(0,UP+1.36,0,.44,.44,.44,PALE)
        else:urn(0,UP+1.08,0,.92,('dd5470','f3ece0'))
        return
    if v.startswith('Balustrade'):return balustrade({'Balustrade · 4 m':4.,'Balustrade · 2 m':2.}[v])
    long={'Four metres':4.,'Two metres':2.,'One metre':1.}[v]
    walling(0,-.5,0,long,UP+.5,.50,ASHLAR);box(0,-.05,.06,long,.30,.52,DEEP);box(0,UP-.05,.03,long,.10,.62,PALE);box(0,UP-.45,-.52,long,.45,.58,STONE);balustrade(long,0,UP+.05,0,ends=long>1)

def grand_steps(v,s):
    """Over a slope of the ground, going up towards -Z from z=0 at the bottom."""
    wide={'Grand':5.,'Side':2.4}[v];n=8;t=.5
    for i in range(n):box(0,(i+1)*UP/n-.55,-(i+.5)*t,wide,.55,t+.03,shade(STONE,.95+.05*((i*7)%4)/3));box(0,(i+1)*UP/n-.045,-(i+.0)*t-.02,wide+.02,.05,.07,PALE)
    for q in (-1,1):
        x=q*(wide/2+.24);a=math.degrees(math.atan2(UP,n*t))
        f=len(parts);walling(0,-.95,0,.46,1.25,n*t/math.cos(math.radians(a))+.1,ASHLAR);box(0,.30,0,.56,.10,n*t/math.cos(math.radians(a))+.1,PALE);place(f,(x,UP/2+.10,-n*t/2),turned(a))
        box(x,-.5,.16,.66,1.45,.66,PALE);box(x,.95,.16,.76,.08,.76,STONE)
        if v=='Grand':
            # A lion each side. One of them has a cold.
            lion(x,1.03,.16,.62)
        else:ball(x,1.24,.16,.40,.40,.40,PALE)

def lion(x,y,z,k=1.,yaw=0,c=PALE):
    f=len(parts);d=shade(c,.90)
    box(0,0,0,.62,.10,1.10,d);loft([[.10,0,-.18,.24,.40],[.30,0,-.16,.25,.38],[.46,0,-.08,.21,.30],[.62,0,.08,.17,.22],[.84,0,.16,.14,.16],[.86,0,.16,.01,.01]],0,0,0,c)
    ball(0,.88,.16,.52,.60,.36,d);ball(0,.93,.32,.31,.36,.30,c);ball(0,.835,.45,.19,.15,.20,c);ball(0,.885,.545,.085,.05,.05,'8d816a');ball(0,.765,.42,.11,.10,.10,d)
    for ring,r,z0,big in ((13,.265,.26,.17),(15,.345,.13,.19),(11,.27,-.02,.22)):
        for i in range(ring):a=math.tau*i/ring;ball(r*.94*math.sin(a),.90+r*math.cos(a)-(.06 if math.cos(a)<0 else 0),z0,big*.80,big*1.05,big*.80,d if i%2 else shade(c,.95))
    for q in (-1,1):
        stem((q*.15,.56,.30),(q*.15,.14,.40),.075,c);ball(q*.15,.15,.44,.17,.12,.24,c);ball(q*.24,.24,-.22,.20,.32,.44,c);ball(q*.24,.14,.04,.16,.10,.26,c);ball(q*.155,1.10,.33,.09,.09,.06,c);ball(q*.075,.965,.475,.04,.045,.04,'8d816a')
    stem((0,.20,-.54),(.24,.16,-.50),.035,c);ball(.28,.18,-.44,.10,.09,.13,d)
    if k!=1:
        for r in parts[f:]:
            r[2]*=k;r[3]*=k;r[4]*=k
            if r[0]=='loft':r[12]=dict(r[12],rows=[[*[q*k for q in w[:5]],w[5]] for w in r[12]['rows']])
            else:r[5]*=k;r[6]*=k;r[7]*=k
    onto(f,(x,y,z),yaw)

def urns(v,s):
    """On a block, so it can stand on the grass."""
    box(0,0,0,.72,.12,.72,STONE);box(0,.12,0,.56,.62,.56,PALE);box(0,.74,0,.68,.08,.68,STONE)
    urn(0,.82,0,1.,dict(Geraniums=('dd5470','c93a4a','f3ece0'),Lavender=('9b86cf','b7a5e0'),Clipped='ball',Empty=None)[v])

def statue(v,s):
    c=PALE;d=shade(PALE,.88);box(0,0,0,1.02,.16,1.02,STONE);box(0,.16,0,.80,.86,.80,PALE);box(0,1.02,0,.94,.10,.94,STONE);y=1.12
    if v=='Nobody':
        # Stolen in 1911. The place is still kept for him.
        return box(0,.52,.405,.46,.20,.012,GOLD)
    if v=='Lion':return lion(0,y,0,1.)
    if v=='Horse’s head':
        loft([[0,0,0,.20,.26],[.10,0,-.02,.17,.24],[.45,0,.02,.13,.22],[.80,0,.10,.11,.19],[1.0,0,.16,.10,.18],[1.12,0,.20,.07,.12],[1.14,0,.20,.01,.01]],0,y,0,c)
        k=len(parts);loft([[0,0,0,.10,.15],[.22,0,0,.085,.12],[.48,0,0,.06,.08],[.56,0,0,.055,.07],[.60,0,0,.02,.03]],0,0,0,c);place(k,(0,y+1.0,.22),turned(112))
        for q in (-1,1):stem((q*.06,y+1.08,.12),(q*.075,y+1.26,.08),.032,c);ball(q*.085,y+.98,.36,.05,.05,.05,d)
        for i in range(8):ball(0,y+1.08-.12*i,.02-.035*i,.07,.17,.12,d)
        return
    # In a sheet, as they always were.
    girl=v!='Gentleman with a scroll';tall=1.72
    fold=dict(wave=[.045,9])
    loft([[0,0,0,.27,.24,d],[.02,0,0,.29,.26],[.40,0,0,.235,.205],[.82,0,-.01,.205,.17],[.98,0,0,.165,.125]],0,y,0,c,26,**fold)
    loft([[.96,0,0,.168,.128],[1.12,0,.01,.18,.14],[1.26,0,.015,.185,.135],[1.36,0,0,.15,.10],[1.41,0,0,.062,.058],[1.50,0,.005,.055,.054],[1.51,0,0,.01,.01]],0,y,0,c)
    ball(0,y+1.60,.015,.185,.235,.205,c);ball(0,y+1.635,-.02,.215,.215,.215,d);ball(0,y+1.585,.115,.03,.05,.03,c)
    if girl:ball(0,y+1.66,-.12,.13,.12,.12,d)
    else:ball(0,y+1.51,.085,.13,.12,.09,d)
    for i in range(9):t=i/8;ball(.17-.33*t,y+1.30-.42*t+.04*math.sin(t*3),.085+.055*math.sin(math.pi*t),.12,.13,.085,d)
    def arm(q,elbow,hand):stem((q*.175,y+1.32,0),elbow,.050,c);stem(elbow,hand,.040,c);ball(*hand,.085,.10,.085,c)
    if v=='Lady with a jug':
        arm(1,(.36,y+1.10,.12),(.27,y+1.34,.24));arm(-1,(-.34,y+1.08,.02),(-.16,y+.98,.17));turn([[0,.05],[.04,.09],[.16,.13],[.26,.10],[.32,.05],[.38,.075],[.36,.05]],.27,y+1.40,.20,d,16)
    elif v=='Lady looking for something':
        # Her clothes, at a guess.
        arm(1,(.33,y+1.46,.14),(.12,y+1.70,.20));arm(-1,(-.33,y+1.06,.0),(-.38,y+.84,.12))
    else:
        arm(1,(.34,y+1.10,.10),(.25,y+1.20,.34));arm(-1,(-.34,y+1.08,.0),(-.27,y+.90,.16));k=len(parts);drum(0,-.17,0,.07,.34,d);place(k,(.25,y+1.22,.37),turned(0,0,70))

def fountain(v,s):
    """Three basins and four fish with their mouths open. 6 m across."""
    n=24;R=2.85
    for i in range(n):a=math.tau*i/n;box(R*math.cos(a),-.3,R*math.sin(a),.42,.80,.77,PALE,-math.degrees(a));box(R*math.cos(a),.50,R*math.sin(a),.54,.09,.80,STONE,-math.degrees(a))
    drum(0,-.3,0,5.5,.42,DEEP)
    if s=='Running':drum(0,.12,0,5.45,.20,WATER)
    turn([[0,.72],[.24,.72],[.30,.56],[.62,.40],[.80,.36],[.92,.50],[1.10,1.05],[1.26,1.28],[1.32,1.30],[1.32,1.20],[1.20,1.0]],0,.10,0,PALE,28)
    turn([[0,.22],[.10,.26],[.40,.16],[.62,.17],[.74,.30],[.86,.62],[.94,.70],[.94,.62],[.88,.5]],0,1.22,0,PALE,24)
    if s=='Running':drum(0,1.32,0,2.3,.05,WATER);drum(0,2.08,0,1.2,.04,WATER)
    turn([[0,.12],[.12,.15],[.34,.08],[.40,.12]],0,2.06,0,PALE,16);ball(0,2.62,0,.32,.36,.32,PALE);stem((0,2.76,0),(0,2.96,0),.05,PALE)
    for i in range(4):
        a=math.tau*(i+.5)/4;c,q=math.cos(a),math.sin(a)
        for j in range(7):t=j/6;r=.92+.62*t;ball(r*c,.62+.36*math.sin(t*3.0)-.10*t,r*q,.40-.05*abs(j-3),.38-.05*abs(j-3),.40-.05*abs(j-3),PALE)
        ball(1.66*c,.62,1.66*q,.20,.12,.20,DEEP);stem((.90*c,.66,.90*q),(.76*c,1.02,.76*q),.07,PALE)
        if s=='Running':
            for j in range(9):t=(j+.5)/9;ball((1.68+.80*t)*c,.66+.40*t-1.0*t*t,(1.68+.80*t)*q,.05,.05,.05,'cfe6ea')
    if s=='Running':
        for i in range(18):
            a=math.tau*i/18
            for j in range(6):t=(j+.5)/6;ball(.70*math.cos(a)+(.18*t)*math.cos(a),2.14-.74*t*t,.70*math.sin(a)+.18*t*math.sin(a),.035,.12,.035,'cfe6ea');ball((1.30+.22*t)*math.cos(a+.17),1.40-1.06*t*t,(1.30+.22*t)*math.sin(a+.17),.040,.15,.040,'cfe6ea')
        for j in range(8):ball(.03*math.sin(j*2),2.98+.09*j,.03*math.cos(j*2),.10-.008*j,.12,.10-.008*j,'dcecee')

def sundial(v,s):
    for i in range(2):drum(0,0,0,1.2-.36*i,.10+.10*i,STONE)
    turn([[0,.20],[.10,.21],[.16,.13],[.42,.10],[.66,.13],[.72,.21],[.76,.21]],0,.20,0,PALE,8);drum(0,.96,0,.52,.03,'8c7a4a')
    for i in range(12):a=math.tau*i/12;box(.21*math.sin(a),.99,.21*math.cos(a),.012,.004,.05,'3a3324',math.degrees(a))
    k=len(parts);part(0,0,0,.012,.18,.24,'a68f4f','box');place(k,(0,.99,-.02),turned(-28))

def gates(v,s):
    """Open unless somebody important has already arrived."""
    for q in (-1,1):
        x=q*2.55;walling(x,-.4,0,.86,3.3,.86,ASHLAR);box(x,2.9,0,1.06,.14,1.06,PALE);box(x,3.04,0,.72,.10,.72,STONE);lion(x,3.14,0,.66)
        f=len(parts)
        for i in range(9):
            h=2.05+.55*(i/8)**1.6;box(.10+i*.245,.10,0,.035,h,.035,IRON);part(.10+i*.245,.10+h,0,.07,.16,.05,GOLD,'cone')
        for y in (.14,1.05,2.0):box(1.08,y,0,2.05,.05,.045,IRON)
        for i in range(4):part(.35+i*.49,1.32,0,.36,.36,.025,IRON,'ball');part(.35+i*.49,1.37,0,.26,.26,.03,GOLD,'ball')
        onto(f,(-2.10 if q<0 else 2.10,0,0),(0 if q<0 else 180) if s=='Shut' else (-82 if q<0 else 262))

if __name__=='__main__':
    T='outdoor country house stately garden stone ';H='architecture/manor';G='landscaping/stonework'
    asset('manor_house','Country house',H,T+'mansion hall front portico wing balustrade roof',house,variants=('The middle, with a portico','Wing','Wing with a bay','Stables, with a clock'),climb='rough')
    posts=[[-6+i*2.4,q*OD/2,.5,.5,3.] for i in range(6) for q in (-1,1)]+[[q*OW/2,z,.5,.5,3.] for q in (-1,1) for z in (-1.1,1.1)]
    glass=[[-4.8+i*2.4,-OD/2,2.,.3,3.] for i in range(5)]+[[-4.8+i*2.4,OD/2,2.,.3,3.] for i in (0,1,3,4)]+[[q*OW/2,z,.3,1.6,3.] for q in (-1,1) for z in (-2.05,2.05)]
    asset('orangery','Orangery',H,T+'glass conservatory arches hall party',orangery,climb='rough',walk_boxes=posts+glass,shelter=[[0,0,12.0,6.0,3.9]])
    asset('garden_temple','Garden temple',H,T+'folly rotunda dome columns',temple,variants=('Copper roof','All stone'),climb='rough',walk_boxes=[[TW*math.cos(math.tau*(i+.5)/8),TW*math.sin(math.tau*(i+.5)/8),.4,.4,3.] for i in range(8)],shelter=[[0,0,4.4,2.6,3.6],[0,0,2.6,4.4,3.6]])
    asset('stone_bridge','Garden bridge',G,T+'bridge water lake balustrade',bridge,climb='rough',walk_boxes=[[0,q*1.18,6.,.4,1.] for q in (-1,1)])
    asset('garden_terrace','Terrace with a balustrade',G,T+'balustrade retaining wall terrace urn',terrace,variants=('Four metres','Two metres','One metre','Pier with an urn','Pier with a ball','Balustrade · 4 m','Balustrade · 2 m'),climb='rough')
    asset('grand_steps','Garden steps',G,T+'steps stairs terrace lion',grand_steps,variants=('Grand','Side'),climb='rough',walk_boxes=[[-2.74,-2.,.5,4.6,1.2],[2.74,-2.,.5,4.6,1.2]])
    asset('garden_urn','Stone urn',G,T+'urn planter flowers pedestal',urns,variants=('Geraniums','Lavender','Clipped','Empty'),climb='rough')
    asset('garden_statue','Garden statue',G,T+'statue sculpture plinth pedestal marble',statue,variants=('Lady with a jug','Lady looking for something','Gentleman with a scroll','Horse’s head','Lion','Nobody'),climb='rough')
    asset('grand_fountain','Grand fountain',G,T+'fountain water basin dolphin',fountain,states=('Running','Off'),climb='rough')
    asset('sundial','Sundial',G,T+'sundial clock pedestal',sundial,climb='rough')
    asset('estate_gates','Gates with lions',G,T+'gate entrance drive iron lion',gates,states=('Open','Shut'),climb='rough',walk_boxes=[[-2.55,0,.9,.9,3.],[2.55,0,.9,.9,3.]])
