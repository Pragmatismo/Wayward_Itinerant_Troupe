"""An old fishing port, the houses: whole houses, upstairs floors and roofs to put on real walls,
balconies, awnings, creepers, drainpipes, arches and steps. The front faces +Z and the ground is y=0.
Each has a rubble footing below that, so it can stand on a slope.

Things that hang on a wall are made at the height they hang, with the wall at z=0. Put one against
a house at an elevation of nought and it is right for the first floor.
"""
import math
import random
import zlib
from kit_recipe import asset, part, parts, stem, walling, place, turned

CREAM,DARK,IRON,GLASS='efe5cf','3a3733','2b3033','31454f'
WOOD,GREY,STONE,BRASS='8a6238','9c9385','c3b79f','cba667'
UP=2.8                 # floor to floor
FOOT=.6                # how far the footing goes down
WASH={k:'Harbour · '+v+' limewash' for k,v in dict(ochre='Ochre',rose='Rose',sky='Sky',mint='Mint',white='White',red='Brick red').items()}
RUBBLE,GRANITE,PANTILE,SLATE,TARRED='Harbour · Rubble stone','Harbour · Granite blocks','Harbour · Pantiles','Harbour · Old slates','Harbour · Tarred boards'
PAINT=dict(green='3f6b57',blue='3b6c8c',red='9a4038',teal='2f7f83',brown='6d4a30',grey='7d8b8c',yellow='d9a53c')


def onto(first,at,yaw=0):place(first,at,turned(0,yaw))


# ------------------------------------------------------------------ what a front is made of
# Each of these is drawn facing +Z against a wall at z=0.
def window(x,y,z,w=.80,h=1.20,paint='green',yaw=0,open_=True,lean=random.Random(1)):
    first=len(parts)
    part(0,0,0,w+.14,h+.10,.05,CREAM)
    part(0,.05,.004,w,h,.05,GLASS);parts[-1].append(.18)
    part(0,.05,.018,.045,h,.05,CREAM);part(0,.05+h*.56,.018,w,.045,.05,CREAM)
    part(0,-.07,.06,w+.30,.075,.20,STONE)
    c=PAINT[paint]
    for s in (-1,1):
        a=len(parts)
        part(s*w/4 if not open_ else 0,0,0,w/2+.02,h+.06,.035,c)
        for k in (0,1):part(s*w/4 if not open_ else 0,.09+k*(h/2),.012,w/2-.10,h/2-.12,.030,shade(c,.82))
        if open_:onto(a,(s*(w*.75+.10),.02,.050+lean.uniform(0,.05)),s*lean.uniform(3,13))
        else:onto(a,(0,.02,.058))
    onto(first,(x,y,z),yaw)


def shade(c,k):return '%02x%02x%02x'%tuple(max(0,min(255,int(int(c[i:i+2],16)*k))) for i in (0,2,4))


def door(x,y,z,paint='blue',w=.95,h=2.05,yaw=0,step=True):
    first=len(parts)
    for s in (-1,1):part(s*(w/2+.09),0,.02,.18,h+.05,.12,STONE)
    part(0,h+.05,.03,w+.50,.20,.15,STONE)
    part(0,0,.02,w,h+.05,.06,PAINT[paint])
    for i in range(4):part((i-1.5)*w/4,.06,.028,w/4-.03,h-.10,.06,shade(PAINT[paint],1.10))
    part(0,h-.42,.036,w*.62,.26,.06,GLASS);parts[-1].append(.2)
    part(w*.34,1.0,.075,.045,.045,.05,BRASS,'ball')
    if step:part(0,-.10,.22,w+.34,.22,.42,STONE)
    onto(first,(x,y,z),yaw)


def shop(x,y,z,w=2.3,paint='red',yaw=0):
    first=len(parts);c=PAINT[paint]
    part(0,0,.03,w+.16,.62,.14,c);part(0,.62,.05,w+.26,.06,.22,CREAM)
    part(0,.68,.0,w,1.38,.06,GLASS);parts[-1].append(.16)
    for i in range(4):part((i-1.5)*w/3*.98,.68,.02,.055,1.38,.08,c)
    part(0,1.66,.02,w,.05,.08,c)
    part(0,2.06,.06,w+.30,.34,.20,c);part(0,2.40,.08,w+.42,.07,.28,CREAM)
    onto(first,(x,y,z),yaw)


def lantern(x,y,z,reach=.42,yaw=0):
    """On an arm out from the wall."""
    first=len(parts)
    part(0,y-.16,.02,.09,.36,.04,IRON);part(0,y+.05,reach/2,.03,.03,reach,IRON)
    stem((0,y-.12,.03),(0,y+.05,reach*.6),.012,IRON)
    part(0,y-.32,reach,.19,.03,.19,IRON);part(0,y-.29,reach,.13,.24,.13,'ffe3a0','bulb')
    part(0,y-.06,reach,.25,.10,.25,IRON,'cone')
    onto(first,(x,0,z),yaw)


def railing(w,d,y,h=.92,c=IRON,gap=.21):
    """Round three sides of a slab that is against the wall."""
    n=max(2,round(w/gap));m=max(2,round(d/gap))
    for i in range(n+1):part(-w/2+i*w/n,y,d,.022,h,.022,c)
    for s in (-1,1):
        for j in range(m):part(s*w/2,y,j*d/m+.02,.022,h,.022,c)
        part(s*w/2,y+h,d/2,.05,.04,d,c)
    part(0,y+h,d,w+.05,.04,.055,c);part(0,y+.10,d,w,.025,.03,c)


def balcony(x,y,z,w=1.9,d=.85,paint='green',kind='iron',yaw=0,pots=True):
    first=len(parts)
    slab,rail=(STONE,IRON) if kind=='iron' else (WOOD,shade(WOOD,.8))
    part(0,-.12,d/2,w+.10,.12,d+.06,slab)
    for s in (-1,1):
        part(s*(w/2-.22),-.44,.16,.12,.34,.30,slab);part(s*(w/2-.22),-.26,.40,.12,.16,.50,slab)
    if kind=='iron':railing(w,d,0)
    else:
        for s in (-1,1):
            part(s*w/2,0,d,.09,1.0,.09,rail);part(s*w/2,.86,d/2,.07,.07,d,rail)
            for k in range(3):part(s*w/2,0,.12+k*.26,.10,.86,.03,WOOD)
        part(0,.86,d,w,.07,.09,rail)
        for i in range(9):part((i-4)*w/9.4,.02,d,w/12,.84,.03,WOOD)
    if pots:
        for s in (-.62,.55):
            part(s*w/2,0,d-.17,.24,.21,.24,'b9643f','cone');parts[-1][0]='round'
            part(s*w/2,.18,d-.17,.36,.30,.34,'4d7d45','crown');part(s*w/2+.05,.30,d-.12,.20,.16,.20,'dc5470','crown')
    onto(first,(x,y,z),yaw)


# ------------------------------------------------------------------ roofs
def pitched(w,d,y,pitch=25,over=.32,finish=PANTILE,wall=None,z=0,thick=.11):
    """The ridge runs along X. Two slopes, a rounded ridge, a gutter each side and the ends filled in."""
    a=math.radians(pitch);half=d/2+over;rise=d/2*math.tan(a);long=half/math.cos(a)
    for s in (0,180):
        first=len(parts)
        walling(0,-thick/2,0,w+over*1.3,thick,long,finish,pitch=pitch)
        # Its middle is halfway down the slope.
        onto(first,(0,y+rise-math.sin(a)*long/2+thick*.5,z+(1 if s==0 else -1)*math.cos(a)*long/2),s)
    k=len(parts);part(0,0,0,.19,w+over*1.3+.04,.19,shade('c0663f' if finish==PANTILE else '6b7681',.86),'round');parts[-1].extend([.84,90,0]);parts[-1][3]=y+rise+thick*.72;parts[-1][4]=z
    eave=y-math.tan(a)*over
    for s in (-1,1):part(0,eave-.10,z+s*(half-.02),w+over*1.2,.10,.11,'57504a')
    if wall:
        for s in (-1,1):
            first=len(parts);walling(0,0,0,d,rise,.16,wall,shape='gable');onto(first,(s*(w/2-.08),y,z),90)
    return y+rise


def terrace(w,d,y,wall,hut=True,cap=STONE,high=.62):
    part(0,y,0,w+.10,.12,d+.10,'b79a78')
    for s in (-1,1):
        walling(0,y+.12,s*(d/2-.07),w,high,.15,wall);part(0,y+.12+high,s*(d/2-.07),w+.08,.05,.19,cap)
        walling(s*(w/2-.07),y+.12,0,.15,high,d-.28,wall);part(s*(w/2-.07),y+.12+high,0,.19,.05,d-.22,cap)
    if hut:
        first=len(parts)
        walling(0,0,0,1.5,2.05,1.7,wall);part(0,2.05,0,1.74,.10,1.96,cap)
        door(0,0,.85,'brown',.78,1.80,step=False)
        onto(first,(-w/2+.95,y+.12,-d/2+1.05),0)


def chimney(x,y,z,h=1.1,lean=0,pots=2):
    first=len(parts)
    walling(0,0,0,.34+.24*pots/2,h,.46,'Running-bond brick');part(0,h,0,.46+.24*pots/2,.09,.56,STONE)
    for i in range(pots):part((i-(pots-1)/2)*.27,h+.09,0,.19,.30,.19,'b9643f','round')
    place(first,(x,y,z),turned(0,0,lean))


# ------------------------------------------------------------------ the houses
def body(w,d,floors,wall,rng,jetty=0.,ledge=CREAM,base=0.,ground=None):
    """A stack of slightly different boxes with a ledge between them. Returns where each front is."""
    fronts=[];y=base
    for i in range(floors):
        out=jetty if i else 0
        dw=rng.uniform(-.05,.05) if i else 0;x=rng.uniform(-.05,.05) if i else 0
        walling(x,y,out/2,w+dw,UP,d+out,ground if ground and i==0 and base==0 else wall)
        fronts.append((x,d/2+out,w+dw))
        if i<floors-1:
            part(0,y+UP-.13,jetty/2,w+.34,.13,d+jetty+.34,ledge)
            if jetty and i==0:
                for k in range(5):part((k-2)*w/5.4,y+UP-.33,d/2+jetty/2-.02,.14,.20,jetty+.22,'5a4330')
        y+=UP
    return fronts,y


def front(fronts,z_side,spots,rng,paint,base=0.,first_floor=1):
    """Windows on the floors above, spaced out across the front (1) or the back (-1)."""
    for i,(x,z,w) in enumerate(fronts):
        if i<first_floor:continue
        for k in range(spots):
            at=(k-(spots-1)/2)*w/spots
            y=base+i*UP+.86+rng.uniform(-.05,.05)
            window(x*z_side+at,y,0,paint=paint,open_=rng.random()<.78,lean=rng)


def house(v,s):
    o=HOUSES[v];rng=random.Random(zlib.crc32(v.encode()))
    w,d,n=o['size'];wall=WASH.get(o['wall'],o['wall']);paint=o['paint'];jetty=o.get('jetty',0.)
    base=o.get('base',0.)
    if base==0.:walling(0,-FOOT,0,w+.12,FOOT+.38,d+.12,RUBBLE)
    fronts,y=body(w,d,n,wall,rng,jetty,o.get('ledge',CREAM),base,o.get('ground'))
    deep=d+jetty;mid=jetty/2
    skip=o.get('balcony',{})
    # The front.
    for i,(x,z,wide) in enumerate(fronts):
        if i==0 and base==0.:continue
        spots=o.get('windows',2);yy=base+i*UP
        for k in range(spots):
            at=x+(k-(spots-1)/2)*wide/spots
            if i==skip.get('floor',-1) and (spots%2 and k==spots//2 or spots%2==0):
                if k==spots//2:
                    door(x,yy,z,paint,.92,2.02,step=False)
                    balcony(x,yy,z,skip.get('wide',1.9),.85,paint,skip.get('kind','iron'))
                    if spots%2==0 and wide>4.6:
                        for q in (-1,1):window(x+q*(wide/2-.72),yy+.86,z,.62,1.15,paint,open_=False,lean=rng)
                continue
            window(at,yy+.86+rng.uniform(-.04,.04),z,paint=paint,open_=rng.random()<.8,lean=rng)
    if base==0.:
        g=o.get('street','door');zf=d/2
        if g=='door':
            door(-w*.20,.06,zf,paint);window(w*.24,.95,zf,.74,1.05,paint,lean=rng)
        elif g=='shop':
            shop(-w*.5+1.55,0,zf,2.2,paint);door(w*.5-.85,.06,zf,o.get('door',paint))
        elif g=='wide':
            shop(-w*.24,0,zf,w*.40,paint);door(w*.09,.06,zf,o.get('door',paint));window(w*.33,.95,zf,.74,1.05,paint,lean=rng)
    # The back and the sides, plainer.
    for i,(x,z,wide) in enumerate(fronts):
        yy=base+i*UP
        for k in range(2):
            if rng.random()<.72:window(x+(k-.5)*wide*.5,yy+.92,-d/2,.62,1.0,paint,180,open_=False,lean=rng)
        for q in (-1,1):
            if i and rng.random()<.7:window(x+q*wide/2,yy+.95,rng.uniform(-.8,.8),.58,.95,paint,90*q,open_=rng.random()<.5,lean=rng)
    if base==0.:door(w*.22,.02,-d/2,'brown',.82,1.95,180,step=False)
    # The top.
    part(0,y-.06,mid,w+.34,.14,deep+.34,o.get('ledge',CREAM))
    kind=o.get('roof','pitched')
    if kind=='flat':
        first=len(parts);terrace(w+.10,deep+.10,y+.08,wall);onto(first,(0,0,mid))
    elif kind=='gable':
        first=len(parts);top=pitched(deep,w,y+.08,o.get('pitch',32),.30,o.get('tiles',PANTILE),wall);onto(first,(0,0,mid),90)
        # A beam out over the street, for getting furniture and fish up to the loft.
        window(0,y+.26,mid+deep/2+.0,.62,.80,paint,open_=False,lean=rng)
        part(0,y+1.32,mid+deep/2+.45,.13,.15,1.2,'5a4330');part(0,y+1.02,mid+deep/2+.92,.05,.30,.05,IRON);part(0,y+.90,mid+deep/2+.92,.17,.17,.06,IRON,'padded')
        chimney(w*.22,y+.55,mid-deep*.28,1.35,rng.uniform(-3,3),1)
    else:
        first=len(parts);top=pitched(w,deep,y+.08,o.get('pitch',25),.32,o.get('tiles',PANTILE),wall);onto(first,(0,0,mid))
        q=rng.choice((-1,1))
        chimney(q*(w/2-.55),y+.45,mid-.75,1.55,rng.uniform(-3,3),rng.choice((1,2)))
    if base==0.:lantern({'door':.03*w,'shop':.65,'wide':1.25}[o.get('street','door')],2.40,d/2)


HOUSES={
    'Tall and narrow · ochre':dict(size=(4.0,5.0,3),wall='ochre',paint='green',balcony=dict(floor=1,wide=1.7)),
    'Tall and narrow · sky':dict(size=(4.0,5.0,3),wall='sky',paint='brown',balcony=dict(floor=2,wide=1.7,kind='timber')),
    'Shop with a balcony · rose':dict(size=(5.6,5.4,2),wall='rose',paint='teal',street='shop',balcony=dict(floor=1,wide=2.6)),
    'Shop with a balcony · white':dict(size=(5.6,5.4,2),wall='white',paint='blue',street='shop',balcony=dict(floor=1,wide=2.6,kind='timber')),
    'Net loft · mint':dict(size=(4.6,6.0,2),wall='mint',paint='red',roof='gable',windows=2),
    'Net loft · brick red':dict(size=(4.6,6.0,3),wall='red',paint='grey',roof='gable',windows=2,tiles=SLATE),
    'Roof terrace · white':dict(size=(6.0,5.6,2),wall='white',paint='teal',roof='flat',windows=3,balcony=dict(floor=1,wide=1.9)),
    'Roof terrace · ochre':dict(size=(6.0,5.6,3),wall='ochre',paint='blue',roof='flat',windows=3,balcony=dict(floor=2,wide=1.9),street='wide'),
    'Leaning over the street · white':dict(size=(4.4,5.0,2),wall='white',paint='brown',jetty=.55,pitch=30,ledge='5a4330',ground=RUBBLE),
    'Leaning over the street · rose':dict(size=(4.4,5.0,3),wall='rose',paint='green',jetty=.45,pitch=28,ledge='5a4330',ground=RUBBLE),
    "Fisherman's cottage · stone":dict(size=(5.4,4.6,1),wall=RUBBLE,paint='blue',pitch=34,tiles=SLATE),
    "Fisherman's cottage · white":dict(size=(5.4,4.6,1),wall='white',paint='yellow',pitch=32),
}
# The floors above a room with real walls. y=0 is the top of those walls.
UPSTAIRS={
    '6 x 6 m · rose':dict(size=(6.2,6.2,1),wall='rose',paint='green',windows=3,balcony=dict(floor=0,wide=2.0),base=.12),
    '8 x 6 m · ochre':dict(size=(8.2,6.2,1),wall='ochre',paint='teal',windows=3,balcony=dict(floor=0,wide=2.4),base=.12),
    '5 x 4 m · just a roof, white':dict(size=(5.2,4.2,0),wall='white',paint='blue',base=.12,pitch=24),
    '8 x 6 m · roof terrace':dict(size=(8.2,6.2,1),wall='white',paint='blue',windows=3,roof='flat',base=.12),
}


def upstairs(v,s):
    o=UPSTAIRS[v];HOUSES[v]=o
    part(0,0,0,o['size'][0]+.16,.13,o['size'][1]+.16,CREAM)
    house(v,s);del HOUSES[v]


# ------------------------------------------------------------------ on the front of a house
STRIPES={'Red stripe':('c8483c',CREAM),'Sea stripe':('2f7f98',CREAM),'Green stripe':('3f7f5a',CREAM),'Sailcloth':('d8c49a','cdb788'),'Yellow stripe':('dfa837',CREAM)}
def canvas(x,y,z,w,t,d,c,pitch=0,yaw=0):
    """Stretched tight enough to bounce on."""
    part(x,y,z,w,t,d,c,'box',yaw);parts[-1].extend([.92,0,pitch,'canvas'])
def loose(x,y,z,w,h,d,c,yaw=0,roll=0,pitch=0,shape='box'):
    """Hung up, and gives way."""
    part(x,y,z,w,h,d,c,shape,yaw);parts[-1].extend([.92,roll,pitch,'loose'])


AWNINGS={'%s · %s'%(n,c):(w,c) for n,w in (('Two metres',2.),('Three metres',3.)) for c in STRIPES}
REACH=1.35
def awning(v,s):
    w,c=AWNINGS[v];a,b=STRIPES[c];n=round(w/.25);top,low=2.92,2.50
    part(0,top-.02,.06,w+.06,.12,.12,'5a4330')
    if s=='Rolled up':
        part(0,top-.16,.16,.17,w,.17,a,'round');parts[-1].extend([.9,90,0]);parts[-1][3]=top-.10
        return
    pitch=math.degrees(math.atan2(top-low,REACH));long=math.hypot(REACH,top-low)
    for i in range(n):
        x=-w/2+w*(i+.5)/n;col=a if i%2==0 else b
        canvas(x,(top+low)/2-.012,REACH/2+.06,w/n+.001,.024,long,col,pitch)
        loose(x,low-.19,REACH+.075,w/n+.001,.18,.014,col)
    loose(0,low-.045,REACH+.05,w+.04,.045,.045,IRON)
    for q in (-1,1):stem((q*(w/2-.03),top-.75,.05),(q*(w/2-.03),low-.03,REACH+.04),.014,IRON)


def hanging_balcony(v,s):
    kind,w,paint=dict([('Iron',('iron',1.9,'green')),('Iron · wide',('iron',3.0,'green')),('Timber',('timber',1.9,'green')),('Timber · wide',('timber',3.0,'green'))])[v]
    door(0,UP,0,'teal' if kind=='iron' else 'brown',.92,2.02,step=False);balcony(0,UP,0,w,.90,paint,kind)


def drainpipe(v,s):
    h={'Two floors':5.55,'Three floors':8.35}[v]
    part(0,.12,.14,.15,h-.12,.13,'5d6b66');part(0,.02,.20,.15,.14,.26,'5d6b66')
    for i in range(int(h/1.4)+1):part(0,.45+i*1.4,.10,.24,.07,.20,'4a5652')
    part(0,h,.13,.34,.24,.26,'5d6b66')


VINES={'Bougainvillea':('d2478c','e06aa6'),'Jasmine':('f3eedd','e9e2c6'),'Ivy':('4b7a3c','5d8f48')}
def creeper(v,s):
    """Trellis with something growing up it. A ladder, to some."""
    h=5.6 if v.endswith('tall') else 3.0;w=1.3;a,b=VINES[v.split(' · ')[0]];rng=random.Random(len(v)*7+ord(v[0]))
    part(0,.10,.17,w-.35,h-.20,.03,'5c5136')
    for i in range(5):part((i-2)*w/5.4,.05,.195,.03,h-.05,.03,'7b6540')
    for i in range(int(h/.42)):part(0,.22+i*.42,.21,w,.03,.03,'7b6540')
    part(0,0,.24,.95,.34,.32,'b9643f','padded');part(0,.30,.24,.85,.05,.24,'4b3a2a','padded')
    for x in (-.18,.12):stem((x,.3,.24),(x*2.4,h*.55,.23),.024,'6a5236')
    n=int(h*7)
    for i in range(n):
        y=.35+(h-.35)*(i+.5)/n;x=rng.uniform(-w/2,w/2)*(.72+.35*y/h);r=rng.uniform(.26,.46)
        part(x,y-r/2,.22+rng.uniform(0,.07),r*1.15,r,.24,rng.choice(('3f6d38','4b7d40','35602f')),'crown',rng.uniform(0,90))
        if v[:3]!='Ivy' and i%2:part(x+rng.uniform(-.12,.12),y-.02,.31+rng.uniform(0,.05),r*.55,r*.42,.14,rng.choice((a,b)),'crown',rng.uniform(0,90))


# ------------------------------------------------------------------ between houses, and up the hill
def arch(v,s):
    """Over an alley, with a way across the top. The gap underneath is 2.5 m wide."""
    gap,deep,high=2.5,1.7,3.05;wall=GRANITE if v=='Stone' else WASH['ochre' if 'ochre' in v else 'white']
    for q in (-1,1):walling(q*(gap/2+.22),-FOOT,0,.44,FOOT+high-gap/2+.25,deep,RUBBLE)
    r=gap/2;spring=high-r;n=9
    for i in range(n):
        a=math.pi*(i+.5)/n
        part(math.cos(a)*(r+.17),0,0,.36,2*(r+.35)*math.tan(math.pi/n/2)+.02,deep+.10,shade(STONE,.92+.10*(i%2)))
        parts[-1][3]=spring+math.sin(a)*(r+.17);parts[-1].extend([.84,math.degrees(a),0])
    for q in (-1,1):
        walling(q*(gap/2+.02),spring+r*.62,0,.84,r*.38+.42,deep-.06,wall)
    walling(0,high+.30,0,gap+.88,.30,deep-.06,wall)
    top=high+.60;part(0,top,0,gap+.98,.10,deep+.14,STONE)
    if v=='Stone':
        for q in (-1,1):walling(0,top+.10,q*(deep/2-.03),gap+.88,.55,.15,wall);part(0,top+.65,q*(deep/2-.03),gap+.92,.05,.18,STONE)
    else:
        walling(0,top+.10,0,gap+.80,2.3,deep-.02,wall)
        for q in (0,180):window(0,top+.85,(deep/2-.01)*(1 if q==0 else -1),.8,1.05,'green',q,open_=q==0)
        pitched(gap+.80,deep-.02,top+2.42,28,.28,PANTILE,wall)


def steps(v,s):
    """Up onto a terrace, over a slope of the ground. Goes up towards -Z, from z=0 at the bottom."""
    rise,wide=dict([('Up 1.5 m',(1.5,3.0)),('Up 3 m',(3.0,3.0)),('Up 3 m · narrow',(3.0,1.8))])[v]
    n=round(rise/.15);tread=.34;k=n*tread
    for i in range(n):
        y=(i+.5)*rise/n
        part(0,y-.55,-(i+.5)*tread,wide,.55,tread+.02,shade(STONE,.86+.05*((i*7)%4)/3))
    a=math.degrees(math.atan2(rise,k));long=math.hypot(rise,k)
    for q in (-1,1):
        first=len(parts);walling(0,-.55,0,.26,1.1,long,RUBBLE);place(first,(q*(wide/2+.10),rise/2+.02,-k/2),turned(a))
        walling(q*(wide/2+.10),0,.10,.38,1.05,.38,RUBBLE);part(q*(wide/2+.10),1.05,.10,.46,.08,.46,STONE)
        walling(q*(wide/2+.10),rise-.4,-k-.05,.38,1.45,.38,RUBBLE);part(q*(wide/2+.10),rise+1.05,-k-.05,.46,.08,.46,STONE)


TREAD=.34
if __name__=='__main__':
    T='outdoor harbour port town village street building '
    H='architecture/houses'
    asset('harbour_house','Harbour house',H,T+'house home cottage shop balcony roof terrace crooked',house,variants=tuple(HOUSES),climb='rough')
    asset('harbour_upstairs','Upstairs floor with roof',H,T+'house storey floor roof balcony cafe tavern upper',upstairs,variants=tuple(UPSTAIRS),climb='rough')
    asset('house_balcony','Balcony',H,T+'balcony door railing iron timber',hanging_balcony,variants=('Iron','Iron · wide','Timber','Timber · wide'),climb='rough')
    asset('house_awning','Shop awning',H,T+'awning canopy shade shop cafe canvas stripe bounce',awning,variants=tuple(AWNINGS),states=('Out','Rolled up'),climb='rough')
    asset('drainpipe','Drainpipe',H,T+'drain pipe gutter climb',drainpipe,variants=('Two floors','Three floors'),climb='easy')
    asset('wall_creeper','Creeper on a trellis',H,T+'garden climbing plant flowers bougainvillea jasmine ivy trellis climb',creeper,variants=tuple(n+t for n in VINES for t in (' · short',' · tall')),climb='easy')
    asset('street_arch','Arch over an alley',H,T+'arch bridge alley passage stone',arch,variants=('Stone','With a room · ochre','With a room · white'),climb='rough',walk_boxes=[[q*1.47,0,.44,1.7,2.2] for q in (-1,1)])
    W={}
    for n,rise,wide in (('Up 1.5 m',1.5,3.0),('Up 3 m',3.0,3.0),('Up 3 m · narrow',3.0,1.8)):
        k=round(rise/.15)*TREAD;W[n]=[[q*(wide/2+.10),-k/2,.30,k+.4,rise+.5] for q in (-1,1)]
    asset('stone_steps','Stone steps','architecture/stairs',T+'steps stairs stone hill terrace slope',steps,variants=tuple(W),climb='rough',walk_boxes=W)
