"""A farm: a house, a big barn, loose boxes with a horse in each, a milking parlour, a stack of hay
under a tin roof, fences, a tractor, and everything in a kitchen garden.

Loose boxes and milking stalls say what lives in them with keeps, like the cages in pet_shop.py.
Anything with leap in it is a fence that a sheepdog goes over. Run on its own."""
import math
import random
from kit_recipe import asset,part,parts,place,stem,turned,walling
from harbour_houses import (BRASS,CREAM,DARK,GLASS,GRANITE,IRON,PANTILE,PAINT,RUBBLE,SLATE,STONE,TARRED,chimney,door,onto,pitched,shade,window)
from mall import Sheet,ball,box,bulb,centred,drum,extra,picture,tilted,titan
from roof_garden import bushy,crown
from signs import plain,script
from PIL import Image,ImageDraw

STRAW,STRAW2,STEEL,OAK,PALE,RUST='d9b25a','ecd08a','9aa5a6','7a5a3a','b39468','96573c'
RED,BLUE,GREEN='b23a2e','2f6ea0','4d7d3c'
LEAF=('4b7d40','5d8f48','3f6d38');SOIL='5d4331'
SIGN=Sheet(1024,512)
def lying(x,y,z,long,thick,c,yaw=0,shape='round'):
    k=len(parts);part(0,-long/2,0,thick,long,thick,c,shape);tilted(k,(0,0,0),90);onto(k,(x,y,z),yaw)
def beam(a,b,t,c):stem(a,b,t/2,c);parts[-1][0]='box'
def bale(x,y,z,w=1.0,h=.44,d=.50,yaw=0,c=STRAW):
    k=len(parts);part(0,0,0,w,h,d,c,'padded');parts[-1].append(.95)
    for q in (-.25,.25):box(q*w,-.003,0,.014,h+.006,d+.006,'8a4a30')
    for i in range(5):a=(i*37%5-2)*w/6;box(a,h*(.2+.12*(i%5)),d/2,.12,.010,.006,STRAW2);box(-a,h*(.25+.1*(i%4)),-d/2,.12,.010,.006,'c79d48')
    onto(k,(x,y,z),yaw)
def heap(x,y,z,w,h,d,c=STRAW,n=9,seed=1,bouncy=True):
    """Loose, and very good to land in."""
    rng=random.Random(seed)
    for i in range(n):
        a=i*2.4;r=.34*math.sqrt(i/n);s=rng.uniform(.5,.75);part(x+r*w*math.cos(a),y-h*.15,z+r*d*math.sin(a),w*s,h*rng.uniform(.75,1.1)*(1-.5*i/n)+.1,d*s,shade(c,rng.uniform(.92,1.06)),'ball',rng.uniform(0,90))
        if bouncy:parts[-1].extend([.95,0,0,'canvas'])
def halved(x,z,w,h,c,up=0.,yaw=0,open_=0,hinge=1):
    """Half a stable door, with a Z on the back of it."""
    k=len(parts);n=round(w/.16)
    for i in range(n):box(hinge*(i+.5)*w/n,0,0,w/n-.006,h,.045,shade(c,.94+.06*(i%2)))
    for y in (.10,h-.20):box(hinge*w/2,y,.030,w-.04,.11,.03,shade(c,.78))
    beam((hinge*.06,.15,.032),(hinge*(w-.06),h-.16,.032),.07,shade(c,.78));box(hinge*(w-.08),h*.5,.05,.07,.05,.05,IRON)
    onto(k,(x,up,z),yaw+open_*hinge)

# ------------------------------------------------------------------ where they live
def house(v,s):
    """Low, wide and older than anybody who lives in it. The front is +Z."""
    w,d,h=10.4,5.6,4.5;wall='Harbour · White limewash' if v=='Whitewashed' else RUBBLE;tiles=SLATE if v=='Whitewashed' else PANTILE;paint='green' if v=='Whitewashed' else 'blue'
    walling(0,-.6,0,w+.14,1.0,d+.14,RUBBLE);walling(0,0,0,w,h,d,wall)
    top=pitched(w,d,h,38,.38,tiles,wall);zf=d/2
    for q in (-1,1):chimney(q*(w/2-.55),top-.55,0,1.3,0,2 if q<0 else 3)
    door(0,.06,zf,paint,1.0,2.05)
    for x in (-3.9,-1.9,1.9,3.9):
        window(x,.85,zf,1.0,1.15,paint,open_=x!=1.9);window(x,2.75,zf,.90,1.05,paint,open_=x not in(-1.9,))
    window(0,2.75,zf,.70,1.0,paint)
    for x in (-3.2,0,3.2):window(x,.95,-zf,.8,1.0,paint,180,open_=False);window(x,2.8,-zf,.8,1.0,paint,180,open_=False)
    for q in (-1,1):window(q*w/2,2.85,.7,.72,1.0,paint,90*q,open_=False);window(q*w/2,.95,-.8,.72,1.0,paint,90*q,open_=False)
    # A porch with two seats and room for a great many boots.
    for q in (-1,1):
        box(q*1.05,0,zf+1.35,.14,2.2,.14,OAK);box(q*.92,.42,zf+.72,.34,.06,1.2,PALE);box(q*.92,0,zf+.28,.30,.42,.08,OAK);box(q*.92,0,zf+1.16,.30,.42,.08,OAK);beam((q*1.05,1.75,zf+1.35),(q*.66,2.18,zf+1.35),.09,OAK)
    k=len(parts);pitched(1.5,2.5,0,40,.14,tiles,None);onto(k,(0,2.2,zf+.66),90)
    box(0,-.10,zf+.9,2.5,.16,1.7,STONE)
    for i,(x,z,c) in enumerate(((-1.45,.35,'3f6b57'),(-1.25,.42,'3f6b57'),(1.5,.45,RED))):drum(x,0,zf+z,.13,.34,c);part(x,0,zf+z+.08,.13,.10,.24,c,'padded')
    # Roses, up to the windows and then some.
    rng=random.Random(8)
    for i in range(46):
        t=(i+.5)/46;x=-4.95+.5*math.sin(t*9)+rng.uniform(-.25,.35);y=t*3.9;crown(x,y,zf+.10,.46,.44,.26,LEAF[i%3],rng.uniform(0,90))
        if i%2:crown(x+rng.uniform(-.2,.2),y+.16,zf+.25,.16,.15,.12,('e58aa6','f4c6cf','d9587a')[i%3])
    for i in range(8):x=-3.0+i*.17;stem((x,0,zf+.06),(x-1.2+.1*i,2.6,zf+.06),.018,OAK)
    box(4.9,0,zf+.44,.62,.22,.62,'9c9385');drum(4.9,.22,zf+.44,.66,.92,'5b7d8a');[drum(4.9,y,zf+.44,.69,.05,'46626d') for y in (.34,.66,.98)];drum(4.9,1.13,zf+.44,.58,.02,'7fb0c4');stem((w/2-.18,0,zf+.08),(w/2-.18,h,zf+.08),.045,STEEL)

def barn(v,s):
    """Right through from front to back, with a loft at one end and beams across. +Z is the yard."""
    W,D,H=12.4,8.4,3.9;wall=TARRED if v=='Tarred' else 'Timber · Cedar planks';tiles=PANTILE if v=='Tarred' else SLATE;t=.16;gap=3.6;zf=D/2
    def run(x,z,w,d):walling(x,-.5,z,w,1.15,d,RUBBLE);walling(x,.65,z,w-(.04 if w>d else 0),H-.65,d-(.04 if d>w else 0),wall)
    for q in (-1,1):
        for z in (-zf,zf):run(q*(gap/2+(W-gap)/4),z,(W-gap)/2,t)
        run(q*W/2,0,t,D)
    a=math.radians(40);over=.45;half=D/2+over;long=half/math.cos(a);rise=D/2*math.tan(a)
    for q in (0,180):
        k=len(parts);walling(0,-.07,0,W+.9,.13,long,tiles,pitch=40);onto(k,(0,H+rise-math.sin(a)*long/2+.06,(1 if q==0 else -1)*math.cos(a)*long/2),q)
    lying(0,H+rise+.08,0,W+.95,.22,shade('c0663f' if v=='Tarred' else '6b7681',.86),90)
    for q in (-1,1):
        # The ends, in boards, with a hatch in one that the owls use.
        n=14
        for i in range(n):
            u=(i-(n-1)/2)*D/n;hh=max(.05,(D/2-abs(u))*math.tan(a)-.05)
            if q>0 and abs(u)<.5:
                box(q*W/2,H,u,.08,.85,D/n-.004,shade('5b4a3c',.95+.07*(i%2)));box(q*W/2,H+1.85,u,.08,hh-1.85,D/n-.004,shade('5b4a3c',.95+.07*(i%2)))
            else:box(q*W/2,H,u,.08,hh,D/n-.004,shade('5b4a3c' if v=='Tarred' else '8c6a48',.95+.07*(i%2)))
    # Posts, and beams from one side to the other that anybody could go along.
    for x in (-gap/2-.35,gap/2+.35,-4.6,4.6):
        for q in (-1,1):box(x,0,q*(zf-.24),.22,H,.22,OAK);beam((x,H-.9,q*(zf-.30)),(x,H-.10,q*(zf-1.2)),.13,OAK)
        box(x,H-.12,0,.18,.18,D-.3,OAK)
        for q in (-1,1):beam((x,H+.02,q*1.9),(x,H+1.5,q*1.6),.12,OAK)
        box(x,H+1.5,0,.14,.14,3.6,OAK)
    for z in (-1.7,1.7):box(0,H+.06,z,W-.3,.13,.13,OAK)
    for x in (-gap/2,gap/2):
        for q in (-1,1):box(x,0,q*zf,.18,3.35,.24,OAK)
    for q in (-1,1):box(0,3.28,q*zf,gap+.3,.18,.24,OAK);walling(0,3.45,q*zf,gap,H-3.45,t-.04,wall)
    # Doors, folded right back against the wall. The hinges gave up some time ago.
    for q in (-1,1):
        for z in (-1,1):
            k=len(parts)
            for i in range(7):box(q*(i+.5)*.25,.08,0,.244,3.1,.05,shade('8b3a2e' if v=='Tarred' else '4f6f5a',.94+.06*(i%2)))
            for y in (.5,2.7):box(q*.87,y,.04*z,1.7,.14,.04,shade('8b3a2e' if v=='Tarred' else '4f6f5a',.8))
            beam((q*.1,.65,.04*z),(q*1.65,2.75,.04*z),.10,shade('8b3a2e' if v=='Tarred' else '4f6f5a',.8));onto(k,(q*(gap/2+.06),0,z*(zf+.13)),0)
    # The loft: hay, and a ladder to it.
    lx=-W/2+2.35;ly=2.55
    box(lx-.05,ly,0,4.3,.10,D-.34,PALE);[box(lx-.05,ly-.16,z,4.3,.16,.12,OAK) for z in (-2.6,0,2.6)]
    for i in range(14):box(lx-.05,ly+.10,-D/2+.35+i*.59,4.28,.006,.02,shade(PALE,.7))
    for x,z,yaw in ((-5.4,-3.2,0),(-4.3,-3.3,4),(-5.4,-2.6,-3),(-5.5,2.9,90),(-5.5,1.8,88),(-4.9,2.4,90)):bale(x,ly+.10,z,yaw=yaw)
    bale(-5.3,ly+.54,-2.95,yaw=8);heap(-4.8,ly+.10,-.2,2.2,.9,2.4,n=12,seed=3)
    lad=-W/2+4.55
    for q in (-1,1):stem((lad+.45,0,1.2+q*.24),(lad,ly+.75,1.2+q*.24),.032,PALE)
    for i in range(9):y=.32+i*.33;x=lad+.45*(1-y/(ly+.75));stem((x,y,.96),(x,y,1.44),.020,PALE)
    # And underneath, at the other end, what fell off it.
    heap(4.7,0,-2.6,2.5,1.15,2.2,n=12,seed=6)
    for x,z,yaw,y in ((3.2,-3.5,0,0),(5.6,.5,90,0),(5.6,1.7,90,0),(5.6,1.1,90,.44),(4.9,.9,88,0),(5.55,2.9,90,0)):bale(x,y,z,yaw=yaw)
    for i,x in enumerate((2.5,3.0,3.5,4.0)):stem((x,.05,3.75),(x+.05,1.45,3.98),.018,PALE);box(x+.05,0,3.72,.26 if i%2 else .05,.22,.03,STEEL)
    box(3.3,1.5,zf-.16,1.9,.12,.06,OAK);lying(-2.4,1.9,zf-.18,.05,.62,IRON);lying(-2.4,1.9,zf-.17,.055,.46,OAK)
    stem((0,H-.1,0),(0,H-.9,0),.014,IRON);part(0,H-1.12,0,.42,.20,.42,IRON,'cone');bulb(0,H-1.12,0,.16)
    # A rope from the middle of the roof, for no reason that anybody can now remember.
    for q in (0,):box(0,H+1.5,0,.14,.14,.14,OAK)

COATS=('Bay','Chestnut','Grey','Piebald','Palomino')
def loose_box(v,s):
    """One horse wide. Put them side by side. +Z is the way out."""
    W,D,H=3.3,3.5,2.6;wall='Running-bond brick';c=PAINT['green'];zf=D/2;dw=1.5
    walling(0,-.4,-zf,W,H+.4,.14,wall)
    for q in (-1,1):walling(q*(W/2-.05),-.4,0,.10,H+.4,D,wall);walling(q*(dw/2+(W-dw)/4),-.4,zf,(W-dw)/2,H+.4,.14,wall);box(q*(dw/2+.03),0,zf,.09,H-.28,.18,CREAM)
    walling(0,H-.30,zf,dw+.1,.30,.14,wall);box(0,H-.38,zf,dw+.15,.10,.18,CREAM)
    box(0,-.02,0,W-.2,.05,D-.1,'c9a865')
    heap(.0,.02,-.9,2.4,.20,1.2,n=8,seed=COATS.index(v) if v in COATS else 9,bouncy=False)
    # For luck. It wants a shoe on it, and nobody but a horse can reach.
    box(0,2.345,zf+.078,.30,.235,.022,CREAM)
    # The roof leans out over the door.
    k=len(parts);walling(0,0,0,W+.02,.11,D+1.45,SLATE);tilted(k,(0,H+.50,.42),11);box(0,H+.02,zf+.98,W,.12,.10,'57504a')
    for q in (-1,1):beam((q*(W/2-.05),H-.55,zf+.06),(q*(W/2-.05),H+.05,zf+.80),.08,OAK)
    for z in (-zf+.07,):walling(0,H,z,W,.72,.14,wall)
    for q in (-1,1):walling(q*(W/2-.05),H,-.55,.10,.40,2.3,wall)
    shut=s=='Shut'
    halved(-dw/2+.02,zf+.02,dw-.04,1.18,c,.05,0,0 if shut else 100,1);halved(-dw/2+.02,zf+.05,dw-.04,1.0,c,1.28,0,168,1)
    k=len(parts);picture(0,0,0,.62,.20,SIGN.at[v if v in COATS else 'Empty']);tilted(k,(1.18,1.72,zf+.075))
    stem((1.20,1.10,zf+.07),(1.20,1.10,zf+.22),.018,IRON);[stem((1.20+.11*math.cos(a*.9),1.10-.22+.20*math.sin(a*.9),zf+.18),(1.20+.11*math.cos((a+1)*.9),1.10-.22+.20*math.sin((a+1)*.9),zf+.18),.014,(RED,BLUE,'d9a53c',GREEN,'6a4a8a')[COATS.index(v)] if v in COATS else IRON) for a in range(7)]
    drum(-1.25,0,zf+.34,.38,.36,STEEL);drum(-1.25,.33,zf+.34,.33,.02,'7fb0c4')

MILK=('Black and white','Brown and white','Jersey','Chocolate')
def parlour(v,s):
    """A place for one cow, and a stool beside it. They stand in a row. The cow looks at -Z, and out is +Z."""
    W,D,H=2.6,3.4,2.55;zb=-D/2
    box(0,-.02,0,W,.05,D,'a9a39a');box(0,.03,zb+.25,W,.52,.07,'9c9385');box(0,.03,zb+.72,W,.38,.07,'9c9385');box(0,.34,zb+.48,W-.1,.03,.42,'7fa656');[crown(-1.0+i*.25,.33,zb+.48,.30,.14,.34,LEAF[i%3],i*33) for i in range(9)]
    walling(0,-.3,zb,W,H+.3,.12,'Harbour · White limewash')
    for q in (-1,1):
        box(q*W/2,0,D/2-.1,.13,H+.15,.13,OAK);box(q*W/2,0,zb+.1,.13,H+.5,.13,OAK);box(q*W/2,H+.02,.1,.12,.14,D+.5,OAK)
        stem((q*W/2,1.05,-D/2+.1),(q*W/2,1.05,.55),.028,STEEL);stem((q*W/2,.55,-D/2+.1),(q*W/2,.55,.55),.028,STEEL);stem((q*W/2,0,.55),(q*W/2,1.05,.55),.028,STEEL)
    k=len(parts);walling(0,0,0,W+.02,.10,D+1.1,PANTILE);tilted(k,(0,H+.42,.15),7)
    # A chain across the back, which is all there is between her and the yard.
    y=.95
    if s=='Shut':
        for i in range(12):
            t=(i+.5)/12;x=-W/2+t*W;k=len(parts);box(x,y-.34*math.sin(math.pi*t),D/2-.1,.16,.05,.03,STEEL)
            a,b=-W/2+i*W/12,-W/2+(i+1)*W/12;parts.pop();stem((a,y-.30*math.sin(math.pi*i/12),D/2-.1),(b,y-.30*math.sin(math.pi*(i+1)/12),D/2-.1),.016,STEEL)
    else:
        for i in range(8):stem((W/2-.02+.01*(i%2),y-i*.11,D/2-.1),(W/2-.02-.01*(i%2),y-(i+1)*.11,D/2-.1),.016,STEEL)
    k=len(parts);picture(0,0,0,.70,.22,SIGN.at['m'+str(MILK.index(v))]);tilted(k,(0,2.02,zb+.07))
    if s=='Shut':
        drum(.55,.02,.80,.30,.36,PALE);drum(.55,.37,.80,.34,.045,shade(PALE,1.1));[stem((.55+.11*math.cos(t),.02,.80+.11*math.sin(t)),(.55+.06*math.cos(t),.36,.80+.06*math.sin(t)),.016,OAK) for t in (.5,2.6,4.7)]
def orchard(v,s):
    c={'Apples':('c83a2e','d9a53c'),'Pears':('a9b04a','c4b85a'),'Plums':('6a3a6a','8a4a7a')}[v];rng=random.Random(len(v)*7)
    stem((0,0,0),(.10,1.35,.05),.13,'6a5236');stem((.10,1.3,.05),(-.05,2.3,0),.085,'6a5236');drum(0,0,0,.44,.10,'6a5236')
    for i in range(6):a=i*1.05+.3;y=1.25+.16*(i%4);r=1.15+.15*(i%3);stem((.08,y,.05),(r*math.cos(a),y+.75+.1*(i%2),r*math.sin(a)),.045,'6a5236')
    for i in range(30):
        a=i*2.4;t=(i+.5)/30;r=1.55*math.sqrt(t)*(1 if i%5 else .6);y=1.75+1.15*(1-t)+rng.uniform(-.1,.25);q=rng.uniform(.72,1.0);crown(r*math.cos(a),y,r*math.sin(a),q,q*.72,q,LEAF[i%3],rng.uniform(0,90))
    for i in range(26):a=i*2.4+1;r=.5+1.2*math.sqrt(((i*7)%26+.5)/26);y=1.86+.03*((i*5)%7)+.35*(1-r/1.7);ball(r*math.cos(a),y,r*math.sin(a),.11,.11,.11,c[i%2]);stem((r*math.cos(a),y+.04,r*math.sin(a)),(r*math.cos(a)*.97,y+.3,r*math.sin(a)*.97),.008,'6a5236')
    for i in range(6):a=i*1.9;ball((.5+.17*i)*math.cos(a),.05,(.5+.17*i)*math.sin(a),.10,.10,.10,c[i%2])
def field_tree(v,s):
    """The sort that stands in the middle of a field because nobody could face digging it up."""
    bark,leaf_,h,r,n,seed={'Oak':('6a5a44',('4b7a38','5c8c42','3e6a34'),3.0,2.5,46,3),'Ash':('7d776a',('6c9a4c','7fab58','5b8a44'),3.9,2.0,38,5),'Silver birch':('e6e2d6',('86ad58','9bbd66','769e50'),4.3,1.25,30,8)}[v]
    rng=random.Random(seed);t=.34 if v=='Oak' else .22 if v=='Ash' else .12
    stem((0,-.1,0),(.05,h*.5,.03),t,bark);stem((.05,h*.5,.03),(0,h*1.05,0),t*.72,bark)
    if v=='Silver birch':[drum(.02+.03*y/h,y,.02,t*2+.012,.05+.03*(i%2),'4a4540') for i,y in enumerate((.5,.95,1.3,1.9,2.4,2.9))]
    else:
        for i in range(5):a=i*1.26+.4;stem((math.cos(a)*t*1.9,0,math.sin(a)*t*1.9),(0,.55,0),t*.42,bark)
    for i in range(7):
        a=i*.9+.3;y=h*(.55+.07*(i%4));q=r*(.62+.1*(i%3));stem((.04,y,.02),(q*math.cos(a),y+q*(.55 if v=='Oak' else .9),q*math.sin(a)),t*.34,bark)
    for i in range(n):
        a=i*2.4;u=(i+.5)/n;ring_=math.sqrt(1-(2*u-1)**2)*(1. if i%4 else .6);y=h*.78+u*r*(1.35 if v=='Oak' else 2.1);c=rng.uniform(.78,1.12)*(r*.62 if v!='Silver birch' else .78);crown(r*ring_*math.cos(a),y,r*ring_*math.sin(a),c,c*.74,c,leaf_[i%3],rng.uniform(0,90))
def picker(v,s):
    """Three legs, pointed at the top, and never quite straight."""
    for q in (-1,1):stem((q*.42,0,.5),(q*.10,2.5,-.05),.030,PALE)
    stem((0,0,-.95),(0,2.45,-.08),.026,PALE)
    for i in range(8):t=(i+.8)/8.6;w=.42*(1-t)+.10*t;stem((-w,2.5*t,.5-.55*t),(w,2.5*t,.5-.55*t),.018,PALE)
    box(0,2.46,-.06,.30,.05,.18,PALE)

# ------------------------------------------------------------------ hay
def dutch(v,s):
    """A tin roof on legs over last summer. The bales go up like stairs."""
    W,D,H=8.,5.6,5.2
    for x in (-W/2,0,W/2):
        for z in (-D/2,D/2):box(x,0,z,.16,H,.16,STEEL if v=='Green' else RUST);beam((x,H-.8,z),(x,H-.05,z*.66),.08,STEEL if v=='Green' else RUST)
        box(x,H-.02,0,.12,.14,D+.2,STEEL if v=='Green' else RUST)
    for q in (-1,1):box(0,H-.02,q*D/2,W+.3,.14,.12,STEEL if v=='Green' else RUST)
    n=14;c=GREEN if v=='Green' else '9a4a34'
    for i in range(n):
        a0,a1=[math.radians(-58+116*(i+j)/n) for j in (0,1)];R=(D/2+.35)/math.sin(math.radians(58));m=(a0+a1)/2;k=len(parts)
        box(0,-.02,0,W+.8,.05,R*math.radians(116/n)+.03,shade(c,.92+.08*(i%2)) if not (v!='Green' and i in (4,9)) else RUST);tilted(k,(0,H-R*math.cos(math.radians(58))+R*math.cos(m),R*math.sin(m)),math.degrees(m))
    L,T,B=1.0,.44,.5
    for row in range(7):
        y=row*T
        for i in range(7):
            x=-W/2+.75+i*(L+.06)+(.0 if row%2 else .05)
            # Up from the right, and along.
            most=(7,7,6,6,5,5,4)[i] if v=='Green' else (6,6,6,5,4,2,1)[i]
            if row>=most:continue
            for j in range(4 if row<4 else 3):
                z=-D/2+.62+j*(B+.55)+(.28 if row>=4 else 0)
                bale(x,y,z,L+.03,T-.004,1.03,((row*5+i*3+j*7)%5-2)*.6,shade(STRAW,.94+.03*((i+j+row)%4)))
    heap(W/2-.9,0,D/2-.6,1.7,.8,1.5,n=9,seed=4);heap(-W/2+1.2,0,D/2+.7,1.9,.7,1.3,n=9,seed=5)
    stem((W/2-.3,0,-D/2+.5),(W/2-.95,1.6,-D/2+.55),.018,PALE)
def rolled(v,s):
    if v=='Round':
        k=len(parts);drum(0,-.6,0,1.35,1.2,STRAW)
        for i in range(5):drum(0,-.601-.001*i,0,1.2-.24*i,1.202+.002*i,(shade(STRAW,.86),STRAW2)[i%2])
        for y in (-.35,0,.35):drum(0,y,0,1.365,.02,'c8d0d2')
        tilted(k,(0,.655,0),90)
    elif v=='Loose heap':heap(0,0,0,2.4,1.2,2.2,n=14,seed=2)
    elif v=='Cart load':
        for r in range(3):
            for i in range(3-r):
                for j in (0,1):bale((i-(2-r)/2)*1.03,r*.44,(j-.5)*.52,yaw=(r+i+j)%3-1)
    else:
        for r in range(4):
            for i in range(2):bale((i-.5)*1.03,r*.44,0,yaw=(r*5+i*3)%5-2)
        bale(.1,1.76,0,yaw=12)

# ------------------------------------------------------------------ keeping things in
LONG={'Three metres':3.,'One and a half metres':1.5}
def rails(v,s):
    w=LONG[v];c='8d8476'
    for x in ([-w/2,0,w/2] if w>2 else [-w/2,w/2]):box(x,-.3,0,.12,1.48,.10,shade(c,.92))
    for i,y in enumerate((.32,.68,1.04)):box(0,y,.055,w,.11,.045,shade(c,(1.05,.98,1.1)[i]))
def gate(v,s):
    """Five bars. Somebody always leaves it open."""
    w=3.;c='8d8476' if v=='Weathered' else 'f1ede2'
    for q in (-1,1):box(q*w/2,-.3,0,.18,1.75,.18,shade('8d8476',.9));box(q*w/2,1.45,0,.22,.05,.22,shade('8d8476',1.05))
    k=len(parts)
    for i,y in enumerate((.18,.38,.60,.84,1.10)):box(w/2-.12,y,0,w-.26,.075,.04,c)
    for x in (.05,w/2-.12,w-.28):box(x,.12,.0,.09,1.10 if x>.1 else 1.3,.055,c)
    beam((.08,.20,.035),(w*.5,1.12,.035),.07,c);beam((w*.5,1.12,.035),(w-.3,.20,.035),.07,c);box(w-.24,.98,.03,.10,.04,.08,IRON)
    onto(k,(-w/2+.1,0,0),0 if s=='Shut' else -82)
def walls(v,s):
    """Stones on top of stones, and nothing else. Anything can run along the top of it."""
    w=LONG.get(v,1.5);rng=random.Random(int(w*10)+len(v));y=-.1
    walling(0,-.2,0,w,1.05,.44,RUBBLE)
    for i in range(round(w/.19)):box(-w/2+(i+.5)*.19*w/(round(w/.19)*.19),.84,0,.15,rng.uniform(.14,.21),.50,shade('a39c8e',rng.uniform(.86,1.1)),rng.uniform(-5,5))
    for i in range(round(w*3)):crown(rng.uniform(-w/2,w/2),rng.uniform(.1,.8),rng.choice((-.22,.22)),.16,.10,.06,rng.choice(('7f8f5a','8f9a6a')))
    if v=='An end':
        for i in range(5):box(w/2-.08,i*.20,0,.34,.19,.56,shade('a39c8e',.9+.06*(i%3)))
def stile(v,s):
    for q in (-1,1):box(q*.62,-.3,0,.12,1.75 if q<0 else 1.45,.12,'7f7668')
    for y in (.45,.95):box(0,y,0,1.2,.11,.05,'8d8476')
    for y,z in ((.28,.28),(.56,.02)):box(0,y,z,.34,.05,.95,PALE);[box(0,0,z+q*.38,.12,y,.10,'7f7668') for q in (-1,1)]
    k=len(parts);picture(0,0,0,.44,.16,SIGN.at['path']);box(0,-.005,-.012,.48,.18,.02,OAK);tilted(k,(-.60,1.26,.08),0)
def jump(v,s):
    """For horses. Nobody has told the horses."""
    for q in (-1,1):
        box(q*1.55,0,0,.10,1.35,.10,CREAM);box(q*1.55,0,0,.12,.07,.80,CREAM);box(q*1.85,.0,0,.06,1.0,.06,CREAM);[box(q*1.70,y,0,.34,.08,.04,CREAM) for y in (.3,.6,.9)]
    def pole(y,c,a=0.):
        k=len(parts)
        for i in range(8):lying(-1.4+i*.4,0,0,.4,.10,(c,'f4efe4')[i%2],90)
        tilted(k,(0,y,.02),0,0,a)
    if v=='Poles':pole(.95,RED);pole(.62,RED);pole(.05,RED);pole(.34,RED,8)
    elif v=='Barrels':pole(.86,BLUE);[lying(-1.05+i*.70,.30,0,.66,.58,(BLUE,'d9a53c')[i%2],90) for i in range(4)]
    else:
        for r in range(4):
            for i in range(5):box(-1.2+i*.6+(.15 if r%2 else -.15),r*.20,0,.58,.19,.22,(shade(RED,.95+.05*((i+r)%3))))
        box(0,.80,0,3.0,.08,.28,'f4efe4')

# ------------------------------------------------------------------ machinery and water
def wheel(x,y,z,r,w,c,ribs=14):
    k=len(parts);drum(0,-w/2,0,r*2,w,'2b2c30');drum(0,-w/2-.005,0,r*1.25,w+.01,c);drum(0,-w/2-.02,0,r*.36,w+.04,shade(c,.8))
    for i in range(ribs):
        a=i*math.tau/ribs
        for q in (-1,1):m=len(parts);box(0,q*w*.25-.03,0,.05,.05,w*.62,'222328');tilted(m,(0,0,0),90 if False else 0);parts[m][2:5]=[r*math.cos(a),q*w*.24,r*math.sin(a)];parts[m][5:8]=[.06,w*.46,.07];parts[m][8]=-math.degrees(a)
    tilted(k,(x,y,z),0,0,90)
def tractor(v,s):
    """Forty years old, and starts first time if you hit it there. It faces +Z."""
    c={'Red':RED,'Blue':BLUE,'Grey':'8e9a9c'}[v];rim={'Red':'e2b23a','Blue':'d9673a','Grey':'b23a2e'}[v]
    for q in (-1,1):
        wheel(q*.74,.68,-.62,.68,.34,rim,16);wheel(q*.66,.38,1.02,.38,.18,rim,10)
        # Mudguards, and the best seat on the farm.
        for i in range(6):
            a=math.radians(20+i*24);k=len(parts);box(0,0,0,.40,.035,.36,c);tilted(k,(q*.74,.68+.78*math.sin(a),-.62-.78*math.cos(a)),90-math.degrees(a) if False else math.degrees(a)-90)
        stem((q*.12,.38,1.02),(q*.62,.38,1.02),.04,DARK);bulb(q*.26,.98,1.30,.13);drum(q*.26,.90,1.24,.15,.15,DARK)
        box(q*.34,.52,-.05,.30,.04,.5,DARK)
    box(0,.50,.30,.34,.34,1.7,DARK);part(0,.72,.62,.48,.50,1.28,c,'padded');box(0,.74,1.27,.40,.44,.04,DARK);[box(0,.80+i*.07,1.295,.34,.025,.01,STEEL) for i in range(6)]
    box(0,1.215,.62,.05,.02,1.1,shade(c,.8));box(0,.62,-.62,1.2,.16,.20,DARK)
    stem((.17,1.1,.55),(.17,1.95,.55),.032,DARK);k=len(parts);drum(0,0,0,.09,.015,DARK);tilted(k,(.17,1.97,.54),-35);drum(.17,1.35,.55,.11,.3,STEEL)
    box(0,.98,-.02,.5,.22,.14,c);k=len(parts);[stem((.21*math.cos(i*math.tau/14),0,.21*math.sin(i*math.tau/14)),(.21*math.cos((i+1)*math.tau/14),0,.21*math.sin((i+1)*math.tau/14)),.014,DARK) for i in range(14)];[stem((0,-.03,0),(.2*math.cos(a),0,.2*math.sin(a)),.010,STEEL) for a in (.5,2.6,4.7)];tilted(k,(0,1.42,-.18),58-90+10);stem((0,1.1,.02),(0,1.40,-.17),.018,DARK)
    stem((0,.7,-.72),(0,.95,-.74),.05,STEEL);part(0,.94,-.76,.46,.07,.40,STEEL,'padded');k=len(parts);part(0,0,0,.44,.26,.05,STEEL,'padded');tilted(k,(0,1.0,-.97),-14)
    box(0,.42,-1.05,.10,.06,.34,DARK);stem((-.10,.9,.02),(-.10,1.2,.06),.010,BRASS);ball(-.10,1.2,.06,.04,.04,.04,DARK)
def trailer(v,s):
    c='7a5a3a'
    for q in (-1,1):wheel(q*.92,.40,-.35,.40,.20,'d9a53c',10)
    box(0,.62,0,1.9,.10,3.3,c);[box(0,.52,z,1.7,.10,.12,DARK) for z in (-1.2,0,1.2)];[box(-.95+(i+.5)*.19,.722,0,.012,.004,3.28,shade(c,.7)) for i in range(10)]
    for z in (-1.62,1.62):box(0,.72,z,1.9,.10,.06,c);[box(q*.9,.72,z,.08,1.0,.08,c) for q in (-1,1)];box(0,1.35,z,1.9,.08,.05,c);box(0,1.05,z,1.9,.08,.05,c)
    stem((0,.55,1.6),(0,.45,2.5),.05,DARK);stem((0,0,2.25),(0,.48,2.25),.035,STEEL)
    if v=='With hay':
        for r in range(3):
            for i in range(3 if r<2 else 2):
                for q in (-1,1):bale(q*.48,.73+r*.44,(i-(1 if r<2 else .5))*1.02,1.0,.436,.88,90+((i+r)%3-1)*2)
def water(v,s):
    if v=='Trough':
        for q in (-1,1):box(q*.95,0,0,.10,.50,.62,'8f9a9b');box(0,0,q*.28,1.9,.50,.06,'8f9a9b')
        box(0,.04,0,1.9,.05,.56,'7b8687');part(0,.40,0,1.84,.02,.52,'5f9bb0');parts[-1].append(.1)
        stem((-.8,0,-.42),(-.8,.9,-.42),.022,STEEL);stem((-.8,.88,-.42),(-.8,.84,-.18),.020,STEEL);drum(-.8,.92,-.42,.09,.02,RED)
    elif v=='Hay rack':
        for q in (-1,1):box(q*.9,0,0,.09,1.15,.09,OAK);box(q*.9,0,0,.09,.07,.8,OAK)
        for i in range(11):
            for q in (-1,1):stem((-.85+i*.17,.55,q*.04),(-.85+i*.17,1.2,q*.38),.014,STEEL)
        for q in (-1,1):stem((-.9,1.2,q*.38),(.9,1.2,q*.38),.020,STEEL)
        heap(0,.72,0,1.7,.55,.62,n=8,seed=7)
    else:
        # Milk churns, waiting for the lorry.
        for x,z in ((-.42,0),(.02,.12),(.44,-.06)) if v=='Churns' else ((0,0),):
            drum(x,.0,z,.36,.52,'b9c4c6');part(x,.52,z,.36,.14,.36,'b9c4c6','cone');drum(x,.58,z,.20,.14,'b9c4c6');drum(x,.70,z,.27,.05,'d2dadb');[stem((x+q*.11,.52,z),(x+q*.20,.60,z),.012,STEEL) for q in (-1,1)];drum(x,.16,z,.37,.03,'98a5a8')
def pump(v,s):
    """It goes round when it feels like it. All the way up, and you can see the sea from there."""
    h=8.4
    for a in (45,135,225,315):
        x,z=math.cos(math.radians(a)),math.sin(math.radians(a));stem((x*1.25,0,z*1.25),(x*.16,h,z*.16),.045,STEEL);box(x*1.25,0,z*1.25,.30,.08,.30,STONE)
    for i in range(7):
        y=.9+i*1.1;r=1.25-(1.09)*y/h
        for a in (45,135,225,315):
            p=[(math.cos(math.radians(b))*r,y,math.sin(math.radians(b))*r) for b in (a,a+90)];stem(p[0],p[1],.024,STEEL)
            if i<6:y2=y+1.1;r2=1.25-1.09*y2/h;stem(p[0],(math.cos(math.radians(a+90))*r2,y2,math.sin(math.radians(a+90))*r2),.014,STEEL)
    for i in range(20):y=.35+i*.36;r=(1.25-1.09*y/h)*.70;stem((-.16,y,r),(.16,y,r),.014,STEEL)
    box(0,h-1.3,0,1.15,.05,1.15,PALE);drum(0,h,0,.22,.34,RED)
    k=len(parts)
    for i in range(16):
        a=i*math.tau/16;m=len(parts);box(0,.45,0,.26,.95,.012,('dfe5e4','c8d0d2')[i%2]);tilted(m,(0,0,0),0,22);tilted(m,(0,0,0),0,0,math.degrees(a))
    for r in (.62,1.28):[stem((r*math.cos(i*math.tau/24),r*math.sin(i*math.tau/24),.02),(r*math.cos((i+1)*math.tau/24),r*math.sin((i+1)*math.tau/24),.02),.012,STEEL) for i in range(24)]
    drum(0,-.06,0,.18,.12,RED);tilted(k,(0,h+.22,.42),0)
    stem((0,h+.22,.42),(0,h+.22,-1.3),.028,STEEL);box(0,h-.12,-1.65,.03,.70,.80,RED);k=len(parts);picture(0,0,0,.66,.30,SIGN.at['pump']);onto(k,(.022,h+.08,-1.66),90);k=len(parts);picture(0,0,0,.66,.30,SIGN.at['pump']);onto(k,(-.022,h+.08,-1.66),-90)
    stem((0,0,0),(0,h,0),.02,STEEL);lying(.55,.55,0,.5,.05,STEEL,90);drum(0,0,0,.5,.45,STONE)
def kennel(v,s):
    w,d,h=.86,1.05,.72;c={'Black and white':BLUE,'Tricolour':GREEN,'Red and white':RED,'Blue merle':'7d6a9a'}[v]
    box(0,0,0,w,.08,d,OAK)
    for q in (-1,1):box(q*(w/2-.02),.08,0,.04,h-.08,d,c)
    box(0,.08,-d/2+.02,w,h+.18,.04,c)
    for q in (-1,1):box(q*(w/2-.13),.08,d/2-.02,.26,h-.08,.04,c)
    box(0,h-.12,d/2-.02,w,.24,.04,c)
    for q in (-1,1):k=len(parts);box(0,0,0,.66,.045,d+.22,'6b7681');tilted(k,(q*.255,h+.17,0),0,0,-q*33)
    part(0,.08,0,w-.14,.07,d-.2,'b9a27a','padded')
    k=len(parts);picture(0,0,0,.40,.13,SIGN.at['k'+str(list(KEN).index(v))]);tilted(k,(0,h-.01,d/2+.004))
    drum(.62,0,.45,.24,.08,STEEL);drum(.62,.06,.45,.20,.02,'7fb0c4')
KEN={'Black and white':'Moss','Tricolour':'Fly','Red and white':'Ben','Blue merle':'Nell'}
def standpipe(v,s):
    """An outside tap with too much behind it. The hose is drawn by whatever turns it on, so it is only here while it is off."""
    box(0,0,0,.13,.98,.13,OAK);box(0,.98,0,.17,.04,.17,shade(OAK,.8));box(0,0,.26,.52,.06,.52,'9a9a92');box(0,.045,.26,.34,.03,.34,'4a4f50')
    stem((0,.0,.085),(0,.76,.085),.018,STEEL);stem((0,.76,.085),(0,.76,.20),.020,BRASS);stem((0,.76,.20),(0,.67,.215),.017,BRASS)
    stem((0,.76,.13),(0,.84,.13),.012,BRASS)
    n=10
    for i in range(n):a,b=i*math.tau/n,(i+1)*math.tau/n;stem((.055*math.cos(a),.845,.13+.055*math.sin(a)),(.055*math.cos(b),.845,.13+.055*math.sin(b)),.010,RED)
    for i in range(3):a=i*math.tau/3;stem((0,.845,.13),(.05*math.cos(a),.845,.13+.05*math.sin(a)),.007,RED)
    stem((.065,.60,0),(.16,.60,0),.016,IRON);stem((.16,.60,0),(.16,.66,0),.014,IRON)
    drum(-.34,0,.10,.30,.30,STEEL);drum(-.34,.27,.10,.25,.02,'7fb0c4')
    if s=='Off':
        for k in range(4):
            r=.17+.012*(k%2);m=14;x=.085+.022*k
            for i in range(m):a,b=i*math.tau/m,(i+1)*math.tau/m;stem((x,.47+r*math.cos(a),r*.9*math.sin(a)),(x,.47+r*math.cos(b),r*.9*math.sin(b)),.013,'4f7f55')
        stem((0,.67,.215),(.05,.50,.20),.013,'4f7f55');stem((.05,.50,.20),(.085,.40,.14),.013,'4f7f55')
    else:stem((0,.67,.215),(0,.08,.20),.014,'4f7f55')
def scarecrow(v,s):
    c={'Tweed':'7d6a4c','Blazer':'2f3f6a','Cardigan':'a8485a'}[v]
    stem((0,0,0),(0,1.75,0),.035,OAK);stem((-.78,1.30,0),(.78,1.30,0),.028,OAK)
    part(0,.82,0,.44,.58,.26,c,'padded')
    for q in (-1,1):
        lying(q*.44,1.30,0,.56,.17,c,90);[stem((q*.72,1.30,0),(q*(.84+.03*(i%2)),1.24+.04*i,-.05+.03*i),.008,STRAW2) for i in range(4)]
        part(q*.11,.18,0,.17,.68,.18,'5a5f6a','padded');[stem((q*.11,.20,0),(q*(.08+.02*i),.06,.02*(i-1)),.008,STRAW2) for i in range(4)]
        ball(q*.06,1.64,.135,.035,.035,.02,DARK)
    part(0,1.42,0,.28,.32,.27,'d9c49a','padded');box(0,1.515,.137,.12,.012,.006,DARK);part(0,1.56,.15,.05,.06,.05,'c9733a','cone');part(0,1.36,0,.30,.08,.24,(RED,'d9a53c',BLUE)[('Tweed','Blazer','Cardigan').index(v)],'padded')
    [stem((math.cos(a)*.13,1.44,math.sin(a)*.12),(math.cos(a)*.20,1.33,math.sin(a)*.18),.007,STRAW2) for a in range(0,7)];[box(0,.92+i*.13,.132,.035,.035,.01,BRASS) for i in range(3)]
    if s=='With a hat':drum(0,1.70,0,.50,.025,STRAW);drum(0,1.72,0,.27,.14,STRAW);drum(0,1.73,0,.28,.035,RED)

# ------------------------------------------------------------------ things in rows
def rows(v,s):
    """A bed one metre by three, earthed up."""
    W,D=1.1,3.;rng=random.Random(len(v));box(0,-.12,0,W,.20,D,SOIL)
    for q in (-1,1):k=len(parts);part(0,0,0,.44,.14,D-.1,shade(SOIL,1.12),'padded');place(k,(q*.27,.06,0),turned())
    def each(n,f):
        for q in (-1,1):
            for i in range(n):f(q*.27,-D/2+(i+.5)*D/n,i+(q>0)*n)
    if v=='Cabbages':
        def one(x,z,i):
            c=('6f9a5a','8a6a8a')[(i//3)%4==3];ball(x,.26,z,.30,.27,.30,shade(c,1.15));[crown(x+.15*math.cos(a),.12,z+.15*math.sin(a),.28,.12,.26,shade(c,.92+.06*(j%3)),j*50) for j,a in enumerate((0,1.05,2.1,3.14,4.2,5.2))]
        each(6,one)
    elif v=='Lettuces':each(8,lambda x,z,i:[crown(x+.07*math.cos(a),.14,z+.07*math.sin(a),.20,.16,.20,('9ac25a','b04a4a','a8cc6a')[(i+j)%3 if i%4==0 else (i%2)*2],j*40) for j,a in enumerate((0,1.6,3.1,4.7))])
    elif v=='Carrots':
        def one(x,z,i):
            part(x,.13,z,.05,.05,.05,'e07a2e','round');[stem((x,.16,z),(x+.10*math.cos(a+i),.16+.24,z+.10*math.sin(a+i)),.006,'5d8f48') for a in (0,1.3,2.6,3.9,5.2)];crown(x,.30,z,.20,.14,.20,'6b9a4f',i*40)
        each(12,one)
    elif v=='Marrows':
        for i in range(12):crown(rng.uniform(-.4,.4),.10,rng.uniform(-1.4,1.4),.44,.20,.44,LEAF[i%3],i*40)
        for x,z,a,c in ((-.3,-1.0,20,GREEN),(.28,-.35,70,'7fa04a'),(-.22,.45,10,GREEN),(.3,1.05,100,'e07a2e'),(.0,0,40,'e0a02e')):lying(x,.25,z,.46,.20,c,a,'ball')
    elif v=='Runner beans':
        for z in [-1.35+i*.45 for i in range(7)]:
            for q in (-1,1):stem((q*.42,0,z),(-q*.06,2.1,z),.014,PALE)
            for i in range(9):t=i/8.5;q=(-1)**i;crown(q*(.42-.44*t)+.02,.1+1.75*t,z+rng.uniform(-.06,.06),.30,.26,.28,LEAF[i%3],i*40);ball(q*(.42-.44*t),.35+1.6*t,z+.10,.05,.05,.05,'d9402e') if i%2 else None
        lying(0,2.02,0,2.95,.032,PALE)
    elif v=='Raspberries':
        for z in (-1.45,0,1.45):box(0,0,z,.07,1.45,.07,OAK)
        for y in (.6,1.0,1.38):stem((0,y,-1.45),(0,y,1.45),.006,STEEL);parts[-1].extend([0,'line'])
        for i in range(26):z=-1.4+i*.112;y=.25+.95*((i*7)%26)/26;crown(rng.uniform(-.12,.12),y,z,.36,.32,.34,LEAF[i%3],i*40);ball(rng.choice((-.2,.2)),y+.10,z,.045,.05,.045,'c4304a')
    else:
        for i in range(16):crown(rng.uniform(-.38,.38),.10,-1.4+i*.187,.34,.18,.34,'5d8f48',i*40);ball(rng.uniform(-.42,.42),.14,-1.4+i*.187,.055,.065,.055,'d8303a');crown(rng.uniform(-.4,.4),.24,-1.4+i*.187,.07,.05,.07,WHITE)
WHITE='f6f3ea'
def heap_(v,s):
    for q in (-1,1):box(q*.62,0,0,.05,.9,1.2,PALE);box(0,0,q*.60,1.24,.9 if q<0 else .5,.05,PALE)
    for i in range(14):a=i*2.4;crown(.36*math.sqrt(i/14)*math.cos(a),.35+.25*(1-i/14),.36*math.sqrt(i/14)*math.sin(a),.44,.30,.42,(SOIL,'6b7a3a','8a5a3a','7a6a3a')[i%4],i*30)
    stem((.3,.4,.1),(.5,1.5,.3),.018,PALE);box(.5,1.49,.3,.16,.035,.05,PALE)
def hive(v,s):
    for q in (-1,1):box(q*.19,0,0,.06,.22,.40,OAK)
    c={'White':WHITE,'Duck egg':'a9c8c0','Primrose':'eed98a'}[v]
    for i in range(4):box(0,.22+i*.17,0,.52-.0*i,.155,.52,c);box(0,.36+i*.17,0,.56,.02,.56,shade(c,.9))
    k=len(parts);pitched(.58,.58,0,24,.06,SLATE,None);onto(k,(0,.92,0));box(0,.20,.32,.34,.03,.16,OAK);box(0,.235,.262,.24,.03,.01,DARK)
    for i in range(6):ball(.16*math.sin(i*2.1),.34+.09*i,.34+.05*math.cos(i*3),.022,.018,.03,'d9a52e')

def art():
    def board(key,w,h,lines,back='#f4ead0',ink='#3a2a20',edge='#3a2a20',f=script):
        im=Image.new('RGB',(w,h),back);d=ImageDraw.Draw(im);d.rectangle((3,3,w-4,h-4),outline=edge,width=3)
        for i,(t,size) in enumerate(lines):centred(d,w/2,h*(i+.5)/len(lines)+(2 if len(lines)>1 else 0),t,(titan if size<0 else f)(abs(size)),ink)
        SIGN.add(key,im)
    for k,n in zip(COATS,('Duke','Treacle','The Vicar','Patch','Nutmeg')):board(k,248,80,[(n,44)])
    board('Empty',248,80,[('To let',44)])
    for i,n in enumerate(('Buttercup','Ermintrude','Lady Jane','Pudding')):board('m%d'%i,280,88,[(n,46)],'#2f4f45','#f4ead0','#f4ead0')
    board('path',220,80,[('To the picnic',30),('Mind the cow',26)]);board('pump',330,150,[('GUSTY',-54),('Pump Co. 1931',30)],'#b23a2e','#f4ead0','#f4ead0',plain)
    for i,n in enumerate(KEN.values()):board('k%d'%i,200,65,[(n,40)])

if __name__=='__main__':
    art();T='outdoor farm country ';A='architecture/farm';E='equipment/farm';L=SIGN.code(True)
    asset('farmhouse','Farmhouse',A,T+'house cottage porch roses',house,variants=('Whitewashed','Stone'),climb='rough',walk_boxes=[[0,0,10.4,5.6,4.5],[-1.05,4.15,.14,.14,2.2],[1.05,4.15,.14,.14,2.2]])
    asset('farm_barn','Barn with a loft',A,T+'barn hay loft ladder beams',barn,variants=('Tarred','Cedar'),climb='rough',walk_boxes=[[q*4.,z*4.2,4.4,.2,3.9] for q in (-1,1) for z in (-1,1)]+[[q*6.2,0,.2,8.4,3.9] for q in (-1,1)]+[[4.6,-2.6,2.6,2.4,1.1],[5.6,1.6,.7,3.6,.9],[-1.35,1.2,.5,.6,3.]],shelter=[[0,0,12.4,8.4,3.9]])
    asset('loose_box','Loose box',A,T+'stable horse door',loose_box,variants=COATS+('Empty',),states=('Shut','Open'),climb='rough',texture=L)
    asset('milking_stall','Milking stall',E,T+'cow dairy parlour milk stool',parlour,variants=MILK,states=('Shut','Open'),climb='rough',texture=L)
    asset('hay_barn','Hay barn',A,T+'hay straw bales dutch barn tin roof',dutch,variants=('Green','Rusty'),climb='easy',walk_boxes=[[-1.,-.2,6.4,5.2,2.5]]+[[x*4.,z*2.8,.2,.2,5.] for x in (-1,0,1) for z in (-1,1)],shelter=[[0,0,8.,5.6,5.]])
    asset('hay',"Hay",E,T+'hay straw bale round stack heap bounce',rolled,variants=('Round','Loose heap','Stack','Cart load'),climb='easy')
    asset('field_fence','Post and rail fence',E,T+'fence paddock field rail',rails,variants=tuple(LONG),climb='rough');asset('field_gate','Five-bar gate',E,T+'gate fence field',gate,variants=('Weathered','White'),states=('Shut','Open'),climb='rough',walk_boxes=[[q*1.5,0,.2,.2,1.5] for q in (-1,1)])
    asset('dry_stone_wall','Dry stone wall',E,T+'wall stone field',walls,variants=tuple(LONG)+('An end',),climb='rough');asset('stile','Stile',E,T+'stile fence footpath',stile,climb='rough',texture=L)
    asset('horse_jump','Jump for a horse',E,T+'jump horse poles paddock',jump,variants=('Poles','Barrels','Wall'),climb='rough')
    asset('tractor','Tractor','vehicles/farm',T+'tractor vintage',tractor,variants=('Red','Blue','Grey'),climb='rough');asset('farm_trailer','Trailer','vehicles/farm',T+'trailer hay cart',trailer,variants=('With hay','Empty'),climb='rough')
    asset('farm_trough','Trough, rack and churns',E,T+'water trough hay rack milk churn',water,variants=('Trough','Hay rack','Churns','One churn'),climb='rough');asset('wind_pump','Wind pump',A,T+'windmill pump tower climb',pump,climb='easy',texture=L)
    asset('dog_kennel','Dog kennel','furniture/beds',T+'dog sheepdog kennel collie',kennel,variants=tuple(KEN),climb='rough',texture=L,home=dict(species='collie',up=.16))
    asset('yard_tap','Outside tap',E,T+'tap hose water standpipe yard',standpipe,states=('Off','On'),climb='rough')
    asset('scarecrow','Scarecrow',E,T+'scarecrow straw hat',scarecrow,variants=('Tweed','Blazer','Cardigan'),states=('With a hat','Without'),climb='rough')
    G='landscaping/kitchen_garden';asset('vegetable_rows','Vegetables in a row',G,T+'kitchen garden vegetable bed cabbage carrot lettuce bean',rows,variants=('Cabbages','Lettuces','Carrots','Runner beans','Marrows','Raspberries','Strawberries'),climb='rough')
    asset('compost_heap','Compost heap',G,T+'garden compost',heap_,climb='rough');asset('beehive','Beehive',G,T+'bee hive honey',hive,variants=('White','Duck egg','Primrose'),climb='rough')
    asset('field_tree','Tree in a field','landscaping/trees',T+'tree oak ash birch field hedgerow',field_tree,variants=('Oak','Ash','Silver birch'),walk_boxes=[[0,0,.8,.8,3.]])
    asset('fruit_tree','Fruit tree','landscaping/trees',T+'orchard apple pear plum tree',orchard,variants=('Apples','Pears','Plums'),walk_boxes=[[0,0,.4,.4,2.]]);asset('picking_ladder','Picking ladder',G,T+'orchard ladder',picker,climb='easy')
    for k in ('field_fence','dry_stone_wall'):extra(k,E,leap=1.1)
    # What happens to anybody in front of it is up to whoever reads this.
    extra('yard_tap',E,squirts=dict(tap=[0,.85,.13],**{'from':1.5,'up':.72,'far':5.2,'wide':34,'for':8}))
    extra('loose_box',A,keeps={v:dict(species='horse',coats=[v],spots=[[0,.03,.97,0]],states=['Shut','Open'],latch=[.7,.9,1.8],out=[0,4.3],does=['stand','look_out','nosey','nosey','munch','doze','snort','shake']) for v in COATS})
    extra('milking_stall',E,keeps={v:dict(species='cow',coats=[v],spots=[[-.15,.03,.35,180]],states=['Shut','Open'],latch=[1.2,1.,1.6],out=[0,3.7],does=['stand','chew','eat','chew','look_out']) for v in MILK})
