"""A river with people in it: what floats, what hangs over it, and what sticks up out of it.

floats and vine in a kit are read by runtime/water. Anything that floats is made with the surface of the
water at nought, and goes at that height on the map. Seats face +Z. A vine or a rope has its top at nought and
hangs below it. Trees lean over +Z, and every bough is level and thin enough to run along.
"""
import json
import math
import random
from PIL import Image,ImageDraw
from kit_recipe import asset,part,parts,place,root,stem,turned
from harbour_houses import shade
from signs import plain,script
from mall import Sheet,ball,box,centred,drum,fitted,picture,tilted

BARK,DARK,PALE,ROPE,STEEL='6b573f','4c3c2b','b39468','d2bd8c','b9c4c6'
GREENS=('3f6b35','4c7b3d','5a8a45','6b9a4f','7ca75a')
def kind(c='loose',since=0):
    """The last few parts are made of that."""
    for row in parts[since:]:
        while len(row)<12:row.append([.9,0,0][len(row)-9] if len(row)<12 else 0)
        row[12:13]=[c]
def crown(x,y,z,w,h,c,yaw=0):part(x,y-h/2,z,w,h,w,c,'crown',yaw)
def arc(pts,r,c,r1=None):
    n=len(pts)-1
    for i,(a,b) in enumerate(zip(pts,pts[1:])):stem(a,b,r+((r1 if r1 is not None else r)-r)*i/max(1,n-1),c)

# ------------------------------------------------------------------ to lie on
def torus(R,r,y,colours,n=28,wide=1):
    for i in range(n):
        a,b=[math.tau*(i+q)/n for q in (-.22,1.22)];stem((R*math.cos(a),y,R*math.sin(a)),(R*math.cos(b),y,R*math.sin(b)),r,colours[(i//wide)%len(colours)])
def rubber_ring(v,s):
    R,r,y=.385,.135,.055
    if v=='Red stripes':torus(R,r,y,('d8392f','fbf7ec'),28,2)
    elif v=='Doughnut':
        torus(R,r,y,('d9a25a',));torus(R,r*.90,y+.030,('f08fb4',));rng=random.Random(3)
        for i in range(44):a=i*2.4;q=R+rng.uniform(-.075,.075);f=len(parts);box(0,0,0,.040,.008,.012,('fbf7ec','ffd23c','5fc3d8','e2483d','8fcf5a')[i%5]);place(f,(q*math.cos(a),y+.030+math.sqrt(max(0,(r*.9)**2-(q-R)**2))-.002,q*math.sin(a)),turned(0,rng.uniform(0,180),0))
    elif v=='Watermelon':
        torus(R,r,y,('3f8f4a','6fb85a'),28,1);torus(R-.030,r*.86,y+.026,('ee5a5f',))
        for i in range(18):a=i*math.tau/18;ball((R-.045+.03*(i%2))*math.cos(a),y+.026+r*.86,(R-.045+.03*(i%2))*math.sin(a),.030,.010,.018,'2c2320')
    else:
        torus(R,r,y,('ffd23c',));x=0;z=R+.03
        arc([(0,y+.05,z),(0,y+.22,z+.07),(0,y+.34,z+.04)],.085,'ffd23c',.07);ball(0,y+.42,z+.05,.24,.23,.25,'ffd23c');ball(0,y+.40,z+.19,.13,.045,.13,'f08a2c')
        for q in (-1,1):ball(q*.070,y+.465,z+.135,.045,.055,.03,'1f2328');ball(q*.075,y+.478,z+.150,.014,.016,.01,'ffffff');ball(q*.45,y+.10,-.06,.10,.15,.34,'f5bd24')
    f=len(parts);drum(0,0,0,.022,.030,'f4f0e4');place(f,(R+r*.86,y+.05,0),turned(0,0,-60))
def inner_tube(v,s):
    torus(.53,.185,.07,('2b2c30','303238'),32,1);R=.53
    for i in range(16):a=i*math.tau/16;stem((R*math.cos(a)+.0,.07,R*math.sin(a)),(R*math.cos(a+.001),.0701,R*math.sin(a+.001)),.1875,'26272b')
    f=len(parts);drum(0,0,0,.020,.10,'c9a24a');place(f,(R-.15,.10,.0),turned(0,0,50));box(.0,.257,.53,.26,.004,.07,'f4f0e4',0);box(.53,.257,.05,.07,.004,.16,'d8392f',0)
def air_bed(v,s):
    """Five tubes and a pillow. It was blown up by mouth, and somebody had to sit down."""
    if v=='Ice lolly':
        for i in range(6):x=-.30+i*.12;stem((x,.075,-.62),(x,.075,.95),.085,'ee5a7c');
        for i in range(6):x=-.30+i*.12;stem((x,.076,-.95),(x,.076,-.55),.085,'f9d65c' if i%2 else 'ffe07a')
        for i in range(6):x=-.30+i*.12;ball(x,.078,-.56,.15,.16,.20,'ee5a7c')
        stem((0,.06,.9),(0,.06,1.28),.075,'e2c28c');ball(0,.06,1.28,.15,.15,.14,'e2c28c')
    elif v=='Slice of pizza':
        n=9
        for i in range(n):
            x=(i-(n-1)/2)*.115;long=1.85*(1-abs(x)/.56)+.12;stem((x,.075,-.80),(x,.075,-.80+long),.084,'f4c34c')
        stem((-.60,.10,-.86),(.60,.10,-.86),.13,'d18f45');[ball(q*.60,.10,-.86,.26,.26,.26,'d18f45') for q in (-1,1)]
        for x,z in ((-.24,-.52),(.22,-.56),(.0,-.18),(-.13,.16),(.17,.0),(.02,.52)):drum(x,.152,z,.17,.012,'c8402f');drum(x,.160,z,.13,.006,'d9553f')
        for i,(x,z) in enumerate(((-.05,-.5),(.30,-.28),(-.26,-.15),(.05,.2),(-.03,.72))):f=len(parts);drum(0,0,0,.06,.010,'2f4a2c');drum(0,.006,0,.026,.008,'f4c34c');place(f,(x,.158,z),turned())
    else:
        a,b={'Blue stripes':('3f8fd0','f4f7f2'),'Orange stripes':('f0822c','fbf3dc')}[v]
        for i in range(5):x=-.29+i*.145;stem((x,.075,-.92),(x,.075,.95),.088,(a,b)[i%2]);ball(x,.075,-.92,.176,.17,.12,(a,b)[i%2]);ball(x,.075,.95,.176,.17,.12,(a,b)[i%2])
        for i in range(5):x=-.29+i*.145;stem((x,.16,-.93),(x,.16,-.68),.070,(a,b)[i%2])
    f=len(parts);drum(0,0,0,.022,.034,'f4f0e4');place(f,(.345,.10,.55),turned(0,0,-70))
def island_raft(v,s):
    """For two, if they are on speaking terms. There is a place for a drink each and one for the ice."""
    a,b={'Aqua':('3fb6c4','f6fbf8'),'Coral':('f0705c','fdf3e4')}[v]
    torus(.98,.20,.10,(a,b),36,3);drum(0,-.06,0,1.90,.10,shade(b,.96));drum(0,.041,0,1.80,.004,b)
    for i in range(12):t=i*math.tau/12;stem((0,.042,0),(.86*math.cos(t),.042,.86*math.sin(t)),.006,shade(a,1.1))
    # The back of it.
    pts=[(1.0*math.cos(t),.30,1.0*math.sin(t)) for t in [math.radians(210+120*i/10) for i in range(11)]]
    for k,(y,r) in enumerate(((.27,.17),(.46,.14))):
        for i,(p,q) in enumerate(zip(pts,pts[1:])):m=1+.05*k;stem((p[0]*m,y,p[2]*m),(q[0]*m,y,q[2]*m),r,(a,b)[(k+1)%2] if k!=1 else a)
        for e in (pts[0],pts[-1]):ball(e[0]*(1+.05*k),y,e[2]*(1+.05*k),r*2,r*2,r*2,(a,b)[(k+1)%2] if k!=1 else a)
    stem((0,.14,-.55),(0,.14,.50),.11,a);ball(0,.14,.50,.22,.22,.22,a)
    for z,c in ((.10,'f2a53a'),(-.28,'e2483d')):drum(0,.235,z,.13,.03,shade(a,.8));drum(0,.25,z,.075,.12,'eaf6f4');drum(0,.255,z,.066,.09,c);stem((.01,.28,z),(.035,.45,z+.02),.006,'f4f0e4')
    for q in (-1,1):f=len(parts);part(0,0,0,.38,.12,.22,b,'padded');place(f,(q*.43,.20,-.70),turned(-50,q*-14,0))
def log_raft(v,s):
    """Nine logs, a good deal of string, and every confidence. It goes up and down on its rope and nowhere else."""
    rng=random.Random(5)
    for i in range(9):x=-1.12+i*.28;k=rng.uniform(.135,.155);q=rng.uniform(-.10,.10);c=shade('8a6a48',rng.uniform(.90,1.10));stem((x,.09,-1.25+q),(x,.09,1.25+q),k,c);[stem((x,.09,(1.25*e+q)),(x,.09,1.25*e+q+e*.006),k*.86,'d8b98a') for e in (-1,1)]
    for z in (-.85,.85):
        stem((-1.28,.255,z),(1.28,.255,z),.045,DARK)
        for i in range(8):x=-.98+i*.28;f=len(parts);box(0,0,0,.030,.014,.16,ROPE);place(f,(x,.30,z),turned(0,(-1)**i*28,0))
    stem((-1.02,.2,-1.0),(-1.02,1.95,-1.0),.032,'8a6a48');arc([(-1.02,1.88,-1.0),(-.80,1.84,-.97),(-.56,1.86,-1.02),(-.38,1.80,-1.0)],.002,ROPE)
    c={'Skull and crossbones':'23252b','Somebody’s pants':'f4f0e4'}[v]
    if v.startswith('Skull'):
        for i in range(8):box(-.98+.085*i,1.50+.012*math.sin(i*1.1),-1.0+.022*math.sin(i*1.3),.088,.38,.010,c)
        ball(-.66,1.72,-.985,.13,.12,.03,'f4f0e4');box(-.66,1.62,-.985,.07,.05,.03,'f4f0e4');[ball(-.66+q*.030,1.72,-.967,.032,.034,.01,c) for q in (-1,1)];[stem((-.66-.13,1.60-q*.05,-.985),(-.66+.13,1.60+q*.05,-.985),.010,'f4f0e4') for q in (-1,1)]
    else:
        box(-.70,1.62,-1.0,.44,.16,.02,c);box(-.70,1.755,-1.0,.45,.035,.03,'3f6fb0');[box(-.70+q*.12,1.50,-1.0,.19,.14,.02,c) for q in (-1,1)]
        for i in range(9):ball(-.88+.045*i,1.66+.05*((i*2)%3-1),-.987,.026,.026,.01,'e2483d')
def swim_platform(v,s):
    """Sixteen feet of council decking, chained to the bottom. In the summer there is a queue."""
    for q in (-1,1):
        for z in (-.8,.8):stem((q*.95,-.10,z-.5),(q*.95,-.10,z+.5),.20,'3f6f8f')
    box(0,.06,0,2.5,.09,2.5,shade(PALE,.8))
    for i in range(13):box(-1.2+i*.2,.15,0,.185,.035,2.56,shade('c9ad7c',(.95,1.05,.90,1.02)[i%4]))
    for x,z in ((-1.18,-1.18),(1.18,-1.18),(-1.18,1.18),(1.18,1.18)):drum(x,.15,z,.11,.22,'f4f0e4');drum(x,.36,z,.13,.03,'d8392f')
    for q in (-.23,.23):arc([(q,-.75,1.36),(q,.45,1.36),(q,.72,1.26),(q,.72,1.0),(q,.18,.94)],.022,STEEL)
    for y in (-.6,-.32,-.04):stem((-.23,y,1.36),(.23,y,1.36),.020,STEEL)
def diving_stick(v,s):
    """Stands up on the bottom and is smug about it. Lies at nought when it is dropped."""
    c={'Red':'e2483d','Yellow':'ffd23c','Blue':'3f8fd0'}[v];drum(0,0,0,.040,.035,'2b2c30');drum(0,.030,0,.028,.19,c);ball(0,.225,0,.046,.05,.046,c);[drum(0,y,0,.032,.018,'f4f0e4') for y in (.08,.14)]
def noodle(v,s):
    c={'Pink':'f0609a','Green':'7fd04a'}[v];pts=[(-.75+.15*i,.045+.02*math.sin(i*.9),.09*math.sin(i*.55)) for i in range(11)];arc(pts,.036,c)

# ------------------------------------------------------------------ to hang from
def vine(v,s):
    """Strong enough for anything under two stone."""
    long=float(v.split()[0]);n=int(long*5);rng=random.Random(int(long*7));p=[(0,0,0)]
    for i in range(1,n+1):t=i/n;p.append((.055*math.sin(i*1.05),-long*t,.055*math.cos(i*.83)*min(1,i/3)))
    arc(p,.024,'5f6b34',.017);arc([(x+.030*math.sin(i*1.9),y,z+.030*math.cos(i*1.9)) for i,(x,y,z) in enumerate(p)],.010,'7a6a3c')
    for i in range(int(long*7)):
        t=(i+.6)/(long*7);x,y,z=p[min(n,int(t*n))];a=i*2.4;f=len(parts);part(0,0,0,.075,.16,.018,GREENS[1+i%4],'leaf');place(f,(x+.02*math.cos(a),y,z+.02*math.sin(a)),turned(0,math.degrees(-a)+90,0) if False else turned(118+rng.uniform(-18,18),math.degrees(a),0))
    arc([p[-1],(.03,-long-.10,.05),(-.03,-long-.16,.09)],.014,'5f6b34');kind()
def rope_swing(v,s):
    """Tied on by somebody’s cousin. Nobody has asked which one."""
    long=float(v.split()[0]);n=int(long*6)
    for i in range(4):drum(0,-.05-.035*i,0,.085,.030,shade(ROPE,(.9,1)[i%2]))
    for i in range(n):y0,y1=-long*i/n,-long*(i+1)/n;stem((.006*math.cos(i*2),y0,.006*math.sin(i*2)),(.006*math.cos(i*2+2),y1,.006*math.sin(i*2+2)),.019,ROPE if i%2 else shade(ROPE,.88))
    for y in (-long+.55,-long+.05):ball(0,y,0,.085,.075,.085,shade(ROPE,.94))
    stem((-.26,-long+.30,0),(.26,-long+.30,0),.024,PALE)
    for i in range(7):a=i*.9;stem((0,-long+.03,0),(.05*math.cos(a),-long-.14,.05*math.sin(a)),.006,ROPE)
    kind()
def liana(v,s):
    """From one side to the other, or most of it. A monkey would call it a road."""
    long=float(v.split()[0]);stem((-long/2,0,0),(long/2,0,0),.030,'6f6238');kind('line');f=len(parts);rng=random.Random(2);n=int(long*4)
    pts=[(-long/2+long*i/n,.030*math.sin(i*1.9),.036*math.cos(i*1.9)) for i in range(n+1)];arc(pts,.013,'5f6b34')
    for i in range(int(long*6)):x=-long/2+(i+.5)/6;g=len(parts);part(0,0,0,.08,.17,.02,GREENS[1+i%4],'leaf');place(g,(x,-.02,.02),turned(150+rng.uniform(-25,25),rng.uniform(0,360),0))
    for i in range(int(long*1.3)):
        x=-long/2+.4+i/1.3;d=rng.uniform(.25,.75);arc([(x,0,0),(x+.05,-d*.5,.03),(x,-d,0)],.008,'6b7a3a');[ball(x+.03*math.sin(j),-d*(j+1)/4,.03*math.cos(j),.055,.045,.055,('f2f0e0','e7b0d0')[i%2]) for j in range(4)]
    kind('loose',f)

# ------------------------------------------------------------------ trees with somewhere to go
def bough(a,b,r=.085,c=BARK,twigs=5,seed=1,leaves=True,y=0):
    """Level, so it can be run along. What grows on it grows from underneath and off the end."""
    rng=random.Random(seed);stem(a,b,r,c);d=[q-p for p,q in zip(a,b)];long=math.hypot(*d)
    for i in range(twigs):
        t=.35+.62*(i+.5)/twigs;p=[a[k]+d[k]*t for k in range(3)];s=(-1)**i;side=(d[2]/long*s,-d[0]/long*s);out=rng.uniform(.45,.8);e=(p[0]+side[0]*out,p[1]-rng.uniform(.18,.36),p[2]+side[1]*out);stem((p[0],p[1]-r*.5,p[2]),e,.024,c)
        if leaves:crown(e[0],e[1]-.06,e[2],rng.uniform(.55,.85),.42,GREENS[rng.randrange(5)],rng.uniform(0,90))
    e=[b[k]+d[k]/long*.45 for k in range(3)]
    if leaves:
        crown(e[0],e[1]-.10,e[2],1.0,.62,GREENS[2],20);crown(e[0]+.3,e[1]-.36,e[2]-.2,.8,.5,GREENS[1],50)
def roots(r,c,n=9,seed=1):
    rng=random.Random(seed)
    for i in range(n):a=i*math.tau/n+rng.uniform(-.2,.2);o=r*rng.uniform(1.9,2.7);m=(r*1.35*math.cos(a),.10,r*1.35*math.sin(a));stem((r*.55*math.cos(a),.85,r*.55*math.sin(a)),m,r*.30,c);stem(m,(o*math.cos(a),-.35,o*math.sin(a)),r*.20,c)
def river_tree(v,s):
    """On the bank, with most of itself over the water. +Z is the wet side."""
    if v=='Plane':
        c='9a9078';rng=random.Random(4);roots(.50,c,9,2)
        stem((0,-.3,0),(.05,2.6,.10),.50,c);stem((.05,2.5,.10),(0,5.0,.20),.42,c);stem((0,4.9,.20),(.1,7.4,.1),.28,c)
        for i in range(26):a=i*2.4;y=.5+i*.17;k=len(parts);ball(0,0,0,.30,.34,.05,('c9c2a6','7f7a62','b5ab8c')[i%3]);place(k,(.05+(.50-.02*y)*math.cos(a)*.985,y,.10+(.50-.02*y)*math.sin(a)*.985),turned(0,90-math.degrees(a),0))
        # High for hanging things from, and low for running along.
        bough((.0,4.70,.3),(.15,4.70,6.3),.095,c,5,1);bough((.1,3.05,.3),(2.5,3.05,4.6),.09,c,4,2);bough((0,3.75,.3),(-2.6,3.75,3.9),.09,c,4,3);bough((-.2,4.2,0),(-3.1,4.2,-1.2),.10,c,3,5);bough((.2,4.3,0),(3.2,4.3,-.9),.10,c,3,6)
        for x,y,z in ((.0,6.1,2.0),(1.6,5.9,1.4),(-1.7,6.0,1.3),(.0,6.9,.1),(1.5,6.3,-1.0),(-1.5,6.3,-1.0),(0,6.2,-1.9),(2.5,5.7,.1),(-2.6,5.7,.0),(.9,7.6,.7),(-.9,7.5,-.3),(.1,5.95,3.6),(1.2,5.8,2.9),(-1.2,5.8,2.9),(.3,6.9,2.2),(1.7,6.9,.9),(-1.6,6.9,.9),(.2,7.9,.2),(.2,5.7,4.9),(2.6,5.6,1.8),(-2.6,5.6,1.8),(.8,6.9,-1.3)):crown(x,y,z,rng.uniform(2.1,2.6),rng.uniform(1.3,1.7),GREENS[rng.randrange(5)],rng.uniform(0,90));stem((0,4.9,.2),(x*.9,y-.3,z*.9),.055,c)
        return
    if v=='Willow':
        c='7a6a50';rng=random.Random(9);roots(.46,c,8,6);stem((0,-.3,0),(0,1.7,.15),.48,c);stem((0,1.6,.15),(0,4.5,.9),.34,c)
        bough((0,3.4,.6),(0,3.4,5.1),.095,c,0,1,False);bough((-.1,2.5,.35),(-2.4,2.5,2.6),.09,c,0,2,False);bough((.1,2.9,.4),(2.5,2.9,2.4),.09,c,0,3,False)
        for i in range(24):a=i*2.4;r=2.6*math.sqrt((i+.5)/24);crown(r*math.cos(a),5.15-.62*r*r/5+rng.uniform(-.15,.3),.9+r*math.sin(a),rng.uniform(1.7,2.2),1.35,('8fae5a','7fa04e','9dbb68')[i%3],rng.uniform(0,90))
        # Nearly to the water, with gaps to see out of.
        f=len(parts)
        for i in range(130):
            a=i*2.39996;r=2.05+1.0*((i*7)%10)/10
            if (math.degrees(a)%72)<14:continue
            x,z=r*math.cos(a),.9+r*math.sin(a);top=4.7-.10*((i*3)%5);d=(3.5 if z>1. else 2.4)*(.62+.38*((i*13)%11)/10);g=('9dbb68','86a552','adc878')[i%3]
            stem((x*.93,top,.9+(z-.9)*.93),(x*1.06,top-d*.45,.9+(z-.9)*1.06),.016,g);stem((x*1.06,top-d*.45,.9+(z-.9)*1.06),(x*1.07,top-d,.9+(z-.9)*1.07),.009,g)
            for j in range(4):k=len(parts);part(0,0,0,.14,.62,.06,g,'leaf');place(k,(x*1.06+.03*(-1)**j,top-d*(.30+.18*j),.9+(z-.9)*1.06),turned((-1)**j*9,i*37,180+(-1)**j*8))
        kind('loose',f);return
    # It fell half over in the year of the flood, and thought no more about it.
    c=BARK;rng=random.Random(7);roots(.42,c,7,4);pts=[(0,-.2,0),(.05,1.1,1.3),(.0,1.75,2.9),(.0,2.05,4.6)];arc(pts,.38,c,.24);[ball(*p,.76-.13*i,.76-.13*i,.76-.13*i,c) for i,p in enumerate(pts[1:])]
    bough((0,2.05,4.5),(.1,2.05,7.9),.095,c,4,4);stem((0,1.9,3.6),(0,4.6,4.2),.15,c);stem((.02,1.3,1.8),(.2,4.9,1.4),.17,c)
    bough((.1,3.9,4.1),(2.9,3.9,5.2),.085,c,4,8);bough((-.1,3.3,3.9),(-2.7,3.3,4.6),.085,c,4,9);bough((.2,4.5,1.5),(.2,4.5,6.3),.09,c,4,10)
    for x,y,z in ((.1,5.6,1.3),(1.3,5.3,2.0),(-1.2,5.4,1.9),(.0,5.9,3.1),(1.4,5.5,3.8),(-1.4,5.3,3.9),(.1,5.5,4.9),(.2,5.2,.1),(.1,6.3,2.2),(2.1,5.2,3.0),(-2.0,5.2,3.0),(.9,5.5,5.1),(-.8,5.9,4.3),(.8,5.9,.9)):crown(x,y,z,rng.uniform(1.8,2.3),rng.uniform(1.2,1.5),GREENS[rng.randrange(4)],rng.uniform(0,90));stem((.1,4.4,2.2),(x*.9,y-.3,z),.05,c)
def fallen_trunk(v,s):
    """Along Z. What is left of the last one, with a flat enough top, and something living in the end of it."""
    long=float(v.split()[0]);rng=random.Random(int(long));c='7a6248';r=.34
    stem((0,.05,-long/2),(0,.05,long/2),r,c)
    for i in range(int(long*3)):a=rng.uniform(.5,math.tau-.5)+math.pi/2;z=rng.uniform(-.48,.48)*long;stem((r*.99*math.cos(a),.05+r*.99*math.sin(a),z),(r*.99*math.cos(a),.05+r*.99*math.sin(a),z+rng.uniform(.4,.9)),.024,shade(c,rng.choice((.86,1.1))))
    for e in (-1,1):stem((0,.05,e*long/2),(0,.05,e*(long/2+.012)),r*.88,'c9a877');stem((0,.05,e*long/2),(0,.05,e*(long/2+.016)),r*.5,DARK if e>0 else 'b8945f')
    for i,(t,a,l) in enumerate(((-.28,62,1.1),(.05,122,1.5),(.27,55,.8))):a=math.radians(a);z=t*long;x,y=l*math.cos(a),.05+l*math.sin(a);stem((0,.1,z),(x,y,z+.15),.055,c);stem((x,y,z+.15),(x+.25*math.cos(a),y+.35,z+.3),.026,c)
    for i in range(9):a=i*2.4;ball(.26*math.cos(a),.05+r*.90+.0*i,-long*.42+i*long*.09,.34,.06,.42,('6f9a4a','5c8a3e','84a85a')[i%3])
    for i in range(3):ball(-r-.05,.10+.10*i,long*.12+.22*i,.20,.05,.22,('d9a05a','e6bc7c','c98a44')[i])
def river_rock(v,s):
    """Been there longer than anybody, and had the corners taken off."""
    if v=='Flat':
        for i,(x,y,z,w,h,d,c) in enumerate(((0,-.35,0,1.7,1.0,1.35,'9a978c'),(.5,-.40,.25,1.2,.9,1.1,'8c8a80'),(-.5,-.42,-.2,1.25,.9,1.0,'a5a296'))):ball(x,y,z,w,h,d,c)
        drum(0,-.3,0,1.16,.43,'a19e93',.94);ball(.05,.11,.0,1.34,.12,1.10,'a8a59a');ball(-.1,.135,.05,.9,.04,.7,'aeaba0');ball(.3,.125,-.2,.5,.05,.35,'7f9a5c')
    elif v=='Big':
        for x,y,z,w,h,d,c in ((0,.05,0,2.1,2.0,1.7,'96938a'),(.8,-.2,.35,1.3,1.5,1.2,'87857b'),(-.75,-.15,-.25,1.4,1.5,1.3,'a29f94'),(.1,.60,-.1,1.25,1.1,1.1,'a09d92')):ball(x,y,z,w,h,d,c)
        drum(.1,.55,-.1,.70,.52,'a09d92',.64);ball(.1,1.06,-.1,.86,.16,.80,'aaa79b');ball(-.3,.92,.25,.6,.12,.4,'7f9a5c');ball(.55,.34,.55,.5,.10,.36,'6f8a50')
    else:
        rng=random.Random(6)
        for i in range(5):x=(-2.6+1.3*i);z=.18*(-1)**i;k=rng.uniform(.52,.68);drum(x,-1.0,z,k,1.16,('9a978c','8f8c82','a5a296')[i%3],k*.86);ball(x,.02,z,k*1.22,.34,k*1.08,('8c8a80','9a978c')[i%2]);i%2 and ball(x+.1,.165,z,.24,.03,.18,'7f9a5c')
def punt(v,s):
    """Upside down since the last time. Long, dry, dark, and open at one end, +Z."""
    c={'Green':'4d7a5c','Blue':'4a7ea6'}[v];L,W=4.0,1.25
    for q in (-1,1):
        for z in (-1.35,1.25):stem((q*.62,0,z-.22),(q*.10,.47,z),.035,PALE);stem((q*.62,0,z+.22),(q*.10,.47,z),.035,PALE)
    for z in (-1.35,1.25):stem((-.66,.44,z),(.66,.44,z),.040,PALE)
    n=7
    for i in range(n):x=-W/2+.09+i*(W-.18)/(n-1);box(x,.90,0,.175,.045,L-.5,shade(c,(1.,.94,1.05)[i%3]))
    for q in (-1,1):f=len(parts);box(0,0,0,.045,.46,L-.3,c);place(f,(q*(W/2+.03),.48,0),turned(0,0,q*-5));box(q*(W/2+.06),.47,0,.08,.05,L-.2,shade(c,.7))
    f=len(parts);box(0,0,0,W+.02,.045,.62,c);place(f,(0,.70,-L/2+.02),turned(-32,0,0));box(0,.50,-L/2+.06,W,.24,.05,c)
    for z in (-1.1,0,1.1):box(0,.945,z,W+.04,.02,.07,shade(c,.72))
    stem((-.20,.975,-1.9),(-.16,.975,2.0),.022,PALE);stem((.28,.975,-1.2),(.24,.975,1.2),.020,PALE);ball(.24,.985,1.4,.16,.04,.42,PALE)
    for i in range(16):a=i*2.4;ball(.42*math.sqrt(i/16)*math.cos(a),.02,.2+1.3*math.sqrt(i/16)*math.sin(a),.30,.05,.34,('c9a75c','b8934a','d9bc78')[i%3])

# ------------------------------------------------------------------ and the rules
BOARD=Sheet(512,720)
RULES=['No diving','No bombing','No petting, heavy','or otherwise','No lilos beyond','the bend','What you do with','the rope is','your own affair']
def rules():
    im=Image.new('RGB',(512,720),'#f3ead2');d=ImageDraw.Draw(im);d.rectangle((10,10,501,709),outline='#2f5a4a',width=7);d.rectangle((22,22,489,118),fill='#2f5a4a')
    centred(d,256,70,'BATHERS',fitted(d,'BATHERS',plain,400,64),'#f3ead2')
    for i,t in enumerate(RULES):centred(d,256,166+i*50,t,fitted(d,t,script if i>5 else plain,440,40),'#a8322a' if i<6 else '#2f5a4a')
    centred(d,256,668,'By order. Mostly.',fitted(d,'By order. Mostly.',script,400,40),'#55503f');BOARD.add('rules',im)
def notice(v,s):
    for q in (-1,1):drum(q*.42,-.2,0,.075,1.95,OAK);part(q*.42,1.75,0,.095,.07,.095,OAK,'cone')
    box(0,.66,0,.80,1.10,.035,'2f5a4a');picture(0,.68,.0195,.75,1.055,BOARD.at['rules']);f=len(parts);box(0,0,0,1.05,.035,.16,OAK);place(f,(0,1.79,0),turned(8,0,0))
OAK='7a5a3a'

def extra(key,folder,**k):
    f=root/folder/(key+'.kit');d=json.loads(f.read_text());d.update(k);f.write_text(json.dumps(d,separators=(',',':'),ensure_ascii=True)+'\n')
if __name__=='__main__':
    rules();T='outdoor river water swimming ';W='equipment/river';L='landscaping/riverside'
    bed=dict(how='bed',wide=1.5,seats=[[0,0,0,0]],solid=[[0,.05,0,.74,.22,1.9]],bounce=1,heavy=1.1,catches=.8)
    for key,title,tags,make,var,fl in (
        ('rubber_ring','Rubber ring','float inflatable ring pool toy',rubber_ring,('Red stripes','Doughnut','Watermelon','Duck'),dict(how='ring',wide=1.05,seats=[[0,0,0,0]],solid=[[.50,.14,.10]],bounce=1,heavy=1)),
        ('inner_tube','Lorry inner tube','float inflatable ring tyre tractor',inner_tube,('Default',),dict(how='ring',wide=1.45,seats=[[0,-.02,0,0]],solid=[[.70,.18,.14]],bounce=1.25,heavy=1.5)),
        ('air_bed','Air bed','float inflatable lilo lounger sunbathe',air_bed,('Blue stripes','Orange stripes','Ice lolly','Slice of pizza'),bed),
        ('island_raft','Raft for two','float inflatable island lounger couple romantic drinks',island_raft,('Aqua','Coral'),dict(how='raft',wide=2.4,seats=[[-.43,-.10,.0,4],[.43,-.10,.0,-4]],solid=[[1.14,.16,.20],[0,.38,-1.0,1.6,.46,.3]],bounce=1.1,heavy=2.6,stiff=30,catches=.7)),
        ('log_raft','Raft made of logs','float raft pirate flag logs',log_raft,('Skull and crossbones','Somebody’s pants'),dict(how='bed',wide=2.9,seats=[[.45,.10,0,0]],solid=[[0,.10,0,2.6,.30,2.6],[-1.02,1.1,-1.0,.07,1.7,.07]],bounce=0,heavy=6,stiff=22,moored=True)),
        ('swim_platform','Swimming platform','float platform pontoon deck ladder',swim_platform,('Default',),dict(how='bed',wide=2.8,seats=[[-.62,.045,0,0],[.62,.045,0,8]],solid=[[0,.09,0,2.5,.19,2.56]]+[[x,.28,z,.11,.20,.11] for x in (-1.18,1.18) for z in (-1.18,1.18)],bounce=0,heavy=9,stiff=18,moored=True))):
        asset(key,title,W,T+tags,make,variants=var,climb='rough',walk_boxes=[]);extra(key,W,floats=fl)
    asset('diving_stick','Diving stick','props/beach',T+'pool toy dive stick',diving_stick,variants=('Red','Yellow','Blue'))
    H=('3 m','4 m','5 m','2.5 m');asset('hanging_vine','Hanging vine',L,T+'vine creeper jungle hang swing',vine,variants=H);extra('hanging_vine',L,vine={h:float(h.split()[0]) for h in H})
    H=('3 m','2.6 m','3.6 m');asset('rope_swing','Rope swing',L,T+'rope swing tree jump',rope_swing,variants=H);extra('rope_swing',L,vine={h:float(h.split()[0]) for h in H},people=True)
    asset('liana','Creeper from tree to tree',L,T+'vine creeper jungle rope line bridge',liana,variants=('6 m','8 m','10 m'),climb='easy')
    asset('river_tree','Big tree over the water',L,T+'tree plane willow bough branch trunk shade',river_tree,variants=('Plane','Willow','Leaning'),climb='easy',walk_boxes={'Plane':[[.03,.05,1.3,1.3,3.]],'Willow':[[0,.1,1.2,1.2,2.4]],'Leaning':[[0,0,1.1,1.1,1.],[0,1.5,.8,2.4,1.9]]})
    asset('fallen_trunk','Fallen trunk',L,T+'tree log trunk bridge dead',fallen_trunk,variants=('4 m','6 m','9 m'),climb='easy')
    asset('river_rock','Rocks in the water',L,T+'rock stone boulder stepping stones',river_rock,variants=('Flat','Big','Stepping stones'),climb='easy')
    asset('upturned_punt','Punt, upside down',L,T+'boat punt trestle paint hide',punt,variants=('Green','Blue'),climb='rough',walk_boxes=[[0,0,1.4,4.,1.]])
    asset('bathers_notice','Notice to bathers',L,T+'sign notice rules board',notice,texture=BOARD.code(True),climb='rough')
