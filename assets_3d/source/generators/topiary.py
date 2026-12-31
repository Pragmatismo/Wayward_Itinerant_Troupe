"""A formal garden's clipped things: topiary, animals cut out of yew, box knots, and an archway and
finials to go with the hedges that the map editor draws.

`clipped` at the end of a part's row gives it the leaves of a hedge. Those hedges are 0.68 m thick and
usually 2.2 m high, which is what the archway fits. The animals stand on a clipped block and face +Z.
"""
import math
import random
import zlib
from kit_recipe import asset,part,parts,stem

YEW=('376037','3d6a3d','457545','4f8250');BOX=('5b8f45','64994b','70a454','7fb15f');EARTH='5d4534'
THICK,HIGH=.68,2.20

def leafy():parts[-1].extend([.92,0,0,'clipped'])
def ball(x,y,z,w,h,d,c):part(x,y-h/2,z,w,h,d,c,'ball')
def sprig(x,y,z,c,yaw,s=1.):part(x,y-.03,z,.12*s,.06*s,.085*s,c,'crown',yaw)

def block(w,h,d,rng,greens,x=0,y=0,z=0,stray=9):
    """A clipped block. Its top is flat enough to run along. stray is how many leaves a square metre stick out."""
    part(x,y,z,w,h,d,greens[0]);leafy()
    for n,at in ((w*h*2,lambda:(rng.uniform(-.48,.48)*w,rng.uniform(.1,.98)*h,rng.choice((-.5,.5))*d)),(d*h*2,lambda:(rng.choice((-.5,.5))*w,rng.uniform(.1,.98)*h,rng.uniform(-.48,.48)*d)),(w*d,lambda:(rng.uniform(-.48,.48)*w,h,rng.uniform(-.48,.48)*d))):
        for i in range(max(2,round(n*stray))):a,b,c=at();sprig(x+a,y+b,z+c,rng.choice(greens[1:]),rng.uniform(0,180))

def lump(x,y,z,w,h,d,rng,greens,n=None):
    """One rounded piece of an animal, with a few leaves sticking out."""
    ball(x,y,z,w,h,d,greens[0]);leafy()
    r=(w+h+d)/6;n=n if n is not None else max(3,min(16,round(r*r*46)))
    for i in range(n):
        b=1-2*(i+.5)/n;a=i*2.39996+rng.uniform(-.4,.4);k=math.sqrt(1-b*b);sprig(x+w*.49*k*math.cos(a),y+h*.49*b,z+d*.49*k*math.sin(a),rng.choice(greens[1:]),rng.uniform(0,180),.8)

def limb(a,b,r0,r1,rng,greens,n=4):
    """Smooth from one end to the other."""
    n=max(n,round(math.dist(a,b)/max(.03,min(r0,r1))/.9))
    for i in range(n):
        t=i/(n-1);r=2*(r0+(r1-r0)*t);p=[a[k]+(b[k]-a[k])*t for k in range(3)];lump(*p,r*1.04,r*1.10,r*1.04,rng,greens,1 if r>.16 else 0)

def bits(v,s):
    rng=random.Random(zlib.crc32(v.encode()))
    if v=='Ball for a corner':return lump(0,HIGH+.36,0,.84,.84,.84,rng,YEW)
    if v=='Urn shape for a corner':
        for y,r in ((.10,.62),(.30,.34),(.55,.60),(.72,.72)):lump(0,HIGH+y,0,r,.34,r,rng,YEW)
        return
    # An archway to stand in a gap 1.6 m wide, between the ends of two hedges.
    block(1.7,.52,THICK,rng,YEW,y=HIGH-.02)
    for i in range(9):a=math.pi*i/8;lump(.86*math.cos(a),HIGH-.02+.86*math.sin(a),0,.34,.34,THICK*.92,rng,YEW,2)

def eyes(x,y,z,s=.06):
    for q in (-1,1):ball(q*x,y,z,s,s,s,'1f2a20')

def animal(v,s):
    rng=random.Random(zlib.crc32(v.encode()));G=YEW if v not in ('Rabbit','Corgi','Swan') else BOX
    L=lambda x,y,z,w,h,d,n=None:lump(x,y,z,w,h,d,rng,G,n)
    M=lambda a,b,r0,r1,n=4:limb(a,b,r0,r1,rng,G,n)
    b=.62;wide,deep={'Elephant':(1.35,2.1),'Giraffe':(1.05,1.75),'Peacock':(1.2,1.6),'Swan':(1.1,1.7),'Corgi':(1.0,1.7),'Teapot':(1.5,1.2),'Dragon':(1.2,2.6)}.get(v,(1.1,1.2))
    block(wide,b,deep,rng,YEW)
    if v=='Elephant':
        for x in (-.32,.32):
            for z in (-.52,.42):M((x,b+.06,z),(x,b+.72,z),.19,.22,3)
        L(0,b+1.12,-.08,1.16,1.08,1.60);L(0,b+1.45,.86,.80,.84,.74)
        for q in (-1,1):L(q*.58,b+1.45,.70,.22,.80,.62);part(q*.20,b+1.02,1.20,.055,.055,.36,'efe6d0','round');parts[-1].extend([.6,0,72])
        M((0,b+1.30,1.20),(0,b+.62,1.36),.17,.12);M((0,b+.55,1.40),(0,b+.66,1.62),.11,.09,3);M((0,b+1.2,-.86),(0,b+.7,-.98),.06,.05);eyes(.33,b+1.56,1.12,.07)
    elif v=='Rabbit':
        L(0,b+.50,-.12,.84,.98,.92);L(0,b+1.18,.18,.62,.60,.64)
        for q in (-1,1):M((q*.15,b+1.45,.08),(q*.24,b+2.15,-.06),.12,.09,5);L(q*.30,b+.14,.30,.26,.24,.52);L(q*.20,b+.60,.36,.20,.36,.22)
        L(0,b+.32,-.62,.32,.32,.30);ball(0,b+1.18,.52,.09,.07,.06,'c98a86');eyes(.20,b+1.28,.44)
    elif v=='Swan':
        L(0,b+.38,-.10,.86,.72,1.30);M((0,b+.55,.46),(0,b+1.25,.66),.17,.13);M((0,b+1.25,.66),(0,b+1.68,.52),.13,.12,4);L(0,b+1.72,.66,.28,.27,.38)
        for q in (-1,1):M((q*.38,b+.55,.22),(q*.26,b+.86,-.74),.18,.10,5)
        M((0,b+.52,-.66),(0,b+.86,-.92),.16,.08,3);part(0,b+1.64,.86,.09,.08,.22,'e08a3a','padded');eyes(.12,b+1.77,.76,.045)
    elif v=='Bear':
        L(0,b+.62,0,.96,1.16,.86);L(0,b+1.46,.06,.66,.62,.64);L(0,b+1.38,.36,.30,.25,.28)
        for q in (-1,1):L(q*.26,b+1.76,.02,.24,.24,.16);M((q*.42,b+.92,.12),(q*.60,b+1.28,.40),.15,.13);L(q*.30,b+.16,.30,.32,.32,.50)
        ball(0,b+1.42,.50,.09,.07,.06,'1f2a20');eyes(.16,b+1.56,.34)
    elif v=='Giraffe':
        for x in (-.20,.20):
            for z in (-.45,.42):M((x,b+.05,z),(x,b+1.0,z),.10,.12,5)
        L(0,b+1.25,-.04,.62,.66,1.26);M((0,b+1.40,.48),(0,b+2.95,.86),.23,.13,8);L(0,b+3.10,1.02,.30,.30,.54);eyes(.14,b+3.16,1.08,.05)
        for q in (-1,1):M((q*.08,b+3.24,.86),(q*.09,b+3.46,.82),.035,.045,2);L(q*.19,b+3.18,.84,.16,.09,.10,5)
        M((0,b+1.3,-.62),(0,b+.75,-.74),.05,.06)
    elif v=='Peacock':
        L(0,b+.55,.16,.52,.56,.80);M((0,b+.75,.48),(0,b+1.30,.62),.14,.10);L(0,b+1.38,.66,.24,.23,.28);part(0,b+1.34,.80,.05,.05,.12,'d9b25a','cone')
        for i in range(3):stem((0,b+1.46,.64),((i-1)*.07,b+1.68,.60),.010,EARTH);ball((i-1)*.07,b+1.69,.60,.06,.06,.06,'e0c050')
        for q in (-1,1):M((q*.10,b+.05,.14),(q*.10,b+.34,.14),.06,.06,2)
        for i in range(9):
            a=math.radians(-72+18*i);M((.10*math.sin(a),b+.55,-.30),(1.05*math.sin(a),b+.50+1.10*math.cos(a),-.46),.10,.15,5);ball(1.05*math.sin(a),b+.50+1.10*math.cos(a),-.30,.17,.17,.06,'d8a93c')
        eyes(.10,b+1.42,.72,.04)
    elif v=='Corgi':
        L(0,b+.52,-.06,.58,.56,1.20);L(0,b+.62,.44,.60,.62,.44)
        for x in (-.20,.20):
            for z in (-.44,.40):M((x,b+.05,z),(x,b+.24,z),.10,.12,2)
        L(0,b+1.05,.60,.52,.48,.46);L(0,b+.96,.86,.24,.20,.34)
        for q in (-1,1):M((q*.17,b+1.22,.54),(q*.25,b+1.55,.50),.12,.05,4)
        L(0,b+.66,-.68,.24,.24,.22);ball(0,b+1.00,1.05,.09,.07,.06,'1f2a20');eyes(.14,b+1.12,.79)
    elif v=='Monkey':
        # Nobody remembers ordering this one.
        L(0,b+.52,0,.60,.86,.52);L(0,b+1.22,.08,.56,.54,.52);L(0,b+1.14,.32,.32,.24,.16)
        for q in (-1,1):L(q*.32,b+1.26,.04,.20,.24,.10);M((q*.26,b+.24,.12),(q*.42,b+.14,.50),.13,.10);M((q*.28,b+.78,.04),(q*.52,b+1.40,.10),.10,.09,4);M((q*.52,b+1.40,.10),(q*.30,b+1.66,.12),.09,.08,3)
        M((0,b+.20,-.26),(.20,b+.30,-.62),.08,.07);M((.20,b+.30,-.62),(.16,b+1.10,-.74),.07,.06,5);eyes(.12,b+1.28,.32,.06)
    elif v=='Teapot':
        L(0,b+.55,0,1.06,.96,1.06);L(0,b+1.08,0,.60,.22,.60);L(0,b+1.28,0,.20,.20,.20,8);M((.46,b+.45,0),(.86,b+.92,0),.14,.08,5)
        for i in range(7):a=math.radians(-80+i*160/6);L(-.46-.36*math.cos(a),b+.58+.34*math.sin(a),0,.19,.19,.19,7)
    elif v=='Dragon':
        for i in range(12):
            t=i/11;L(.26*math.sin(t*8),b+.34+.30*abs(math.sin(t*7.6)),-1.15+t*1.9,.30+.34*math.sin(math.pi*min(1,t*1.1)),.40+.34*math.sin(math.pi*min(1,t*1.1)),.42)
        M((.2,b+.6,.72),(0,b+1.55,.98),.22,.17,5);L(0,b+1.68,1.16,.40,.36,.62)
        for q in (-1,1):M((q*.16,b+1.82,1.0),(q*.26,b+2.12,.82),.07,.04,3);M((q*.24,b+.95,-.1),(q*.80,b+1.70,-.35),.12,.07,5);L(q*.60,b+1.30,-.32,.50,.62,.10,12)
        eyes(.17,b+1.78,1.30,.06)

def shape(v,s):
    rng=random.Random(zlib.crc32(v.encode()));G=BOX if v in ('Lollipop','Three balls') else YEW
    if v=='Spiral':
        stem((0,0,0),(0,2.5,0),.05,EARTH)
        for i in range(34):
            t=i/33;r=.46*(1-t*.86);a=t*math.tau*3.6;lump(r*.62*math.cos(a),.20+2.35*t,r*.62*math.sin(a),r*1.05,.30,r*1.05,rng,G,6)
        return lump(0,2.66,0,.20,.30,.20,rng,G,0)
    if v=='Lollipop':stem((0,0,0),(0,1.3,0),.055,EARTH);return lump(0,1.72,0,1.05,1.0,1.05,rng,G,30)
    if v=='Three balls':
        stem((0,0,0),(0,2.1,0),.055,EARTH)
        for y,r in ((.46,.88),(1.25,.66),(1.88,.46)):lump(0,y,0,r,r,r,rng,G)
        return
    if v=='Pyramid':
        for i in range(8):k=1.10*(1-i/8.6);block(k,.31,k,rng,G,y=i*.29)
        return lump(0,2.40,0,.22,.34,.22,rng,G,0)
    # A chess piece each: a pawn, a rook, a queen.
    block(.92,.34,.92,rng,G)
    for i in range(6):lump(0,.44+i*.20,0,.66-.045*i,.36,.66-.045*i,rng,G,9)
    if v=='Chess pawn':return lump(0,1.76,0,.58,.58,.58,rng,G,16)
    if v=='Chess rook':
        block(.66,.30,.66,rng,G,y=1.50)
        for x in (-.22,.22):
            for z in (-.22,.22):block(.20,.20,.20,rng,G,x,1.78,z)
        return
    lump(0,1.70,0,.50,.46,.50,rng,G);lump(0,2.0,0,.62,.20,.62,rng,G,12)
    for i in range(7):a=i*math.tau/7;lump(.24*math.cos(a),2.14,.24*math.sin(a),.15,.26,.15,rng,G,0)
    lump(0,2.20,0,.20,.22,.20,rng,G,0)

def knot(v,s):
    """A quarter of a parterre, 5 m square: box edging in a pattern, roses in the gaps. Its corner towards +X +Z is cut for a round bed in the middle."""
    rng=random.Random(zlib.crc32(v.encode()));H,T=.42,.32
    bloom={'Red and white':('b3263a','f4eee6'),'Pinks':('e58aa6','f6c9d4'),'Yellow and cream':('efc94c','f7ecc8')}[v]
    part(0,0,0,4.96,.05,4.96,'6d5442')
    def run(x0,z0,x1,z1):
        long=math.hypot(x1-x0,z1-z0);n=max(1,round(long/.34));yaw=math.degrees(math.atan2(-(z1-z0),x1-x0))
        part((x0+x1)/2,.04,(z0+z1)/2,long+T,H-.04,T,BOX[0],'box',yaw);leafy()
        for i in range(n):t=rng.random();sprig(x0+(x1-x0)*t,H,z0+(z1-z0)*t,rng.choice(BOX),rng.uniform(0,90))
    e=2.30;c=.55
    run(-e,-e,e,-e);run(-e,-e,-e,e);run(-e,e,c,e);run(e,-e,e,c);run(c,e,c+.15,c+.75);run(e,c,c+.75,c+.15);run(c+.15,c+.75,c+.75,c+.15)
    q=1.15;m=-.55
    for a,b in (((m,m-q),(m+q,m)),((m+q,m),(m,m+q)),((m,m+q),(m-q,m)),((m-q,m),(m,m-q))):run(*a,*b)
    def bush(x,z,c):
        ball(x,.24,z,.48,.44,.48,'3f6b3c');leafy()
        for i in range(5):a=i*1.257+rng.random();ball(x+.15*math.cos(a),.42+rng.uniform(-.05,.05),z+.15*math.sin(a),.13,.12,.13,c)
    for x,z in ((m,m),(m+.45,m),(m-.45,m),(m,m+.45),(m,m-.45)):bush(x,z,bloom[0])
    for x,z in ((-1.75,-1.75),(-1.15,-1.80),(-1.80,-1.15),(1.75,-1.75),(1.15,-1.80),(1.80,-1.10),(-1.75,1.75),(-1.80,1.15),(-1.10,1.80),(.55,-1.8),(-1.8,.55),(1.78,-.35),(-.35,1.78),(1.0,.2),(.2,1.0)):bush(x,z,bloom[1])

if __name__=='__main__':
    T='outdoor garden formal hedge clipped yew country house ';L='landscaping/topiary'
    asset('hedge_top','Hedge archway and finials',L,T+'maze arch entrance finial climb',bits,variants=('Archway','Ball for a corner','Urn shape for a corner'),climb='easy')
    asset('topiary_animal','Topiary animal',L,T+'topiary animal sculpture climb maze',animal,variants=('Elephant','Rabbit','Swan','Bear','Giraffe','Peacock','Corgi','Monkey','Teapot','Dragon'),climb='easy')
    asset('topiary_shape','Topiary',L,T+'topiary shape sculpture climb',shape,variants=('Spiral','Lollipop','Three balls','Pyramid','Chess pawn','Chess rook','Chess queen'),climb='easy')
    asset('box_knot','Knot garden, a quarter',L,T+'parterre box roses flowers bed',knot,variants=('Red and white','Pinks','Yellow and cream'),climb='easy')
