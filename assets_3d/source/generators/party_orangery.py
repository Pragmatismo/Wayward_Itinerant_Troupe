"""The inside of an orangery dressed for a ball, open on the side towards whoever is watching.

The floor is y=0 and lies flat over ground at that height, and the front is +Z. Arches with the night
in them go round the other three sides, and there is no roof to speak of, only the ribs of one. Two
chandeliers have been let down low enough to swing on. A part drawn as a bulb gives out light at the
monkeys' party.
"""
import json
import math
import random
from kit_recipe import asset,part,parts,place,root,stem,turned
from harbour_houses import onto,shade
from manor import box,drum,ball,turn,PALE,STONE,GOLD,WHITE,IRON

W,BACK,FRONT=11.,-3.7,3.6
LEAF=('3f6b35','4c7b3d','5a8a45','6b9a4f')

def bulb(x,y,z,k=1.,c='ffdf9a'):part(x,y,z,.045*k,.075*k,.045*k,c,'bulb')

def arch(x,z,w,yaw):
    """Glazing bars and no glass, so that what is outside can be seen."""
    f=len(parts);h=2.35
    for i in range(13):
        a=math.pi*i/12;k=len(parts);box(0,-.09,0,.34,.18,.30,PALE);place(k,((w/2+.07)*math.cos(a),h+(w/2+.07)*math.sin(a)*.72,0),turned(0,0,math.degrees(a)-90))
    box(0,0,0,w,.34,.24,PALE);box(0,.34,0,w+.06,.05,.30,STONE)
    for i in (-1,0,1):box(i*w/4,.39,0,.030,h-.39+(w/2)*.72*math.sqrt(1-(i/2)**2),.045,WHITE)
    for y in (1.02,1.66,2.30):box(0,y,0,w,.030,.045,WHITE)
    onto(f,(x,0,z),yaw)

def pillar(x,z):
    box(x,0,z,.50,.30,.50,STONE);box(x,.30,z,.38,2.55,.38,PALE);box(x,2.85,z,.48,.12,.48,STONE)
    # A candle on every one of them, on the side where the dancing is.
    q=(0,1) if z<BACK+.3 else (-1 if x>0 else 1,0)
    stem((x+q[0]*.19,1.62,z+q[1]*.19),(x+q[0]*.34,1.70,z+q[1]*.34),.014,GOLD);turn([[0,.02],[.03,.055],[.04,.05]],x+q[0]*.34,1.70,z+q[1]*.34,GOLD,10);drum(x+q[0]*.34,1.74,z+q[1]*.34,.035,.13,'fbf3e0');bulb(x+q[0]*.34,1.87,z+q[1]*.34,1.1)

def orange(x,z,seed=1):
    """A tree in a box. The oranges have been counted."""
    f=len(parts)
    box(0,.06,0,.52,.44,.52,WHITE);box(0,.20,0,.535,.035,.535,GOLD);box(0,.44,0,.58,.06,.58,WHITE)
    for a in (-1,1):
        for b in (-1,1):box(a*.25,0,b*.25,.07,.56,.07,WHITE);ball(a*.25,.60,b*.25,.085,.085,.085,GOLD)
    drum(0,.48,0,.46,.03,'4a3626');stem((0,.5,0),(.02,1.20,0),.035,'6b5138')
    for i in range(16):
        a=i*2.4;y=1-2*(i+.5)/16;r=math.sqrt(1-y*y);part(.27*r*math.cos(a),1.50+.27*y-.16,.27*r*math.sin(a),.36,.30,.36,LEAF[i%4],'crown')
    for i in range(15):
        a=i*2.4+1;y=1-2*(i+.5)/15;r=math.sqrt(1-y*y);ball(.43*r*math.cos(a),1.50+.40*y,.43*r*math.sin(a),.085,.085,.085,('ef8f2b','f29d3a','e87f22')[i%3])
    onto(f,(x,0,z),seed*37)

def chandelier(x,y,z,top,r=.46):
    """y is the rim, which is what gets swung on."""
    stem((x,y+.72,z),(x,top,z),.012,GOLD)
    for i in range(round((top-y-.8)/.14)):ball(x,y+.84+i*.14,z,.030,.045,.030,GOLD)
    turn([[0,.015],[.03,.06],[.10,.085],[.17,.05],[.28,.04],[.34,.075],[.42,.05],[.60,.03],[.74,.045],[.76,.01]],x,y-.10,z,GOLD,14)
    n=24
    for i in range(n):a,b=math.tau*i/n,math.tau*(i+1)/n;stem((x+r*math.cos(a),y,z+r*math.sin(a)),(x+r*math.cos(b),y,z+r*math.sin(b)),.019,GOLD)
    for i in range(8):
        a=math.tau*(i+.5)/8;c,s=math.cos(a),math.sin(a);stem((x+.05*c,y+.10,z+.05*s),(x+r*.55*c,y-.02,z+r*.55*s),.011,GOLD);stem((x+r*.55*c,y-.02,z+r*.55*s),(x+r*c,y,z+r*s),.011,GOLD)
        turn([[0,.012],[.02,.045],[.03,.04]],x+r*c,y+.02,z+r*s,GOLD,8);drum(x+r*c,y+.05,z+r*s,.030,.11,'fbf3e0');bulb(x+r*c,y+.16,z+r*s)
        for j in range(5):t=(j+.5)/5;ball(x+r*c*(1-t*.86),y+.02+.52*t-.17*math.sin(math.pi*t),z+r*s*(1-t*.86),.026,.036,.026,'dff0ee')
        ball(x+r*c,y-.06,z+r*s,.030,.055,.030,'dff0ee')

def garland(a,b,dip,n,c):
    """Leaves with flowers in, hung between two places."""
    rng=random.Random(round(a[0]*10)+n)
    for i in range(n):
        t=(i+.5)/n;x,z=a[0]+(b[0]-a[0])*t,a[2]+(b[2]-a[2])*t;y=a[1]+(b[1]-a[1])*t-dip*4*t*(1-t)
        part(x,y-.07,z,.17,.13,.14,LEAF[i%4],'crown')
        if i%2:ball(x+rng.uniform(-.03,.03),y-.02,z+.07,.085,.075,.075,c[i//2%len(c)])
        if i%5==2:bulb(x,y-.11,z+.08,.8,'ffe7b0')

def plinth(x,z,yaw,h=.66):
    f=len(parts);box(0,0,0,.62,.10,.62,STONE);box(0,.10,0,.48,h-.19,.48,PALE);box(0,h-.09,0,.58,.09,.58,STONE);box(0,h*.42,.245,.28,.12,.01,GOLD);onto(f,(x,0,z),yaw)

def hall(v,s):
    flower={'Roses':('e58aa6','f7e4e0','d9587a'),'Oranges':('ef8f2b','fbf3e0','f2c14e')}[v];mid=(BACK+FRONT)/2;deep=FRONT-BACK
    box(0,-.06,mid,W,.06,deep,STONE)
    n=.62
    for i in range(round(W/n)):
        for j in range(round(deep/n)):
            x,z=-W/2+(i+.5)*W/round(W/n),BACK+(j+.5)*deep/round(deep/n);box(x,0,z,W/round(W/n)-.006,.012,deep/round(deep/n)-.006,('e9e1cd','8e9a92')[(i+j)%2])
    box(0,-.02,FRONT,W,.05,.16,STONE)
    bays=5;gap=W/bays
    for i in range(bays+1):pillar(-W/2+i*gap,BACK)
    for i in range(bays):arch(-W/2+(i+.5)*gap,BACK,gap-.42,0)
    for q in (-1,1):
        for i in range(1,4):pillar(q*W/2,BACK+i*gap)
        for i in range(3):arch(q*W/2,BACK+(i+.5)*gap,gap-.42,90)
        box(q*W/2,2.97,BACK+1.5*gap,.50,.30,3*gap+.3,PALE);box(q*W/2,3.27,BACK+1.5*gap,.66,.09,3*gap+.5,STONE)
    box(0,2.97,BACK,W+.3,.30,.50,PALE);box(0,3.27,BACK,W+.6,.09,.66,STONE)
    # What is left of the roof, so that there is something to hang things off.
    for i in range(bays+1):
        x=-W/2+i*gap
        for q in range(8):a,b=math.pi*.5*q/8,math.pi*.5*(q+1)/8;stem((x,3.3+1.3*math.sin(a),BACK+3.2*(1-math.cos(a))),(x,3.3+1.3*math.sin(b),BACK+3.2*(1-math.cos(b))),.035,WHITE)
    for z,y in ((BACK+.55,4.0),(BACK+1.5,4.38),(BACK+3.2,4.6)):stem((-W/2,y,z),(W/2,y,z),.030,WHITE)
    for q in (-1,1):
        chandelier(q*3.13,1.575,-1.15,4.5)
        orange(q*2.55,-3.05,seed=3+q);orange(q*4.85,-.55,seed=6+q);plinth(q*4.35,-2.35,-q*24)
        garland((q*.55,2.92,BACK+.26),(q*2.75,2.92,BACK+.26),.16,15,flower);garland((q*2.75,2.92,BACK+.26),(q*4.95,2.92,BACK+.26),.16,15,flower)
    garland((-.55,2.92,BACK+.26),(.55,2.92,BACK+.26),.07,8,flower)

if __name__=='__main__':
    asset('party_orangery','Orangery dressed for a ball','decor/party','party evening orangery glass arches chandelier candle orange tree garland posh ballroom',hall,variants=('Roses','Oranges'),climb='rough')
    f=root/'decor/party/party_orangery.kit';d=json.loads(f.read_text())
    d['troupe']=dict(hang=[[-2.80,1.575,-.83],[-3.45,1.575,-.83],[2.80,1.575,-.83],[3.45,1.575,-.83]],seat=[[-4.35,.66,-2.35],[4.35,.66,-2.35]]);f.write_text(json.dumps(d,separators=(',',':'))+'\n')
