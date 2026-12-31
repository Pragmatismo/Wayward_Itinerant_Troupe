"""An old fishing port, everything but the houses: the quay, the boats, the market and what is lying
about. The ground is y=0. Boats float with their waterline at y=0.

Two words at the end of a part's row matter to anything small that climbs. `canvas` is stretched
tight enough to bounce on, `line` is a rope or a wire to run along, and `loose` gives way.
"""
import base64
import io
import math
import random
import zlib
from PIL import Image, ImageDraw
from kit_recipe import asset, part, parts, stem, walling, place, turned
from harbour_houses import (CREAM,DARK,IRON,GLASS,WOOD,GREY,STONE,BRASS,FOOT,WASH,RUBBLE,GRANITE,PANTILE,SLATE,TARRED,PAINT,STRIPES,
                            onto,shade,window,door,lantern,pitched,canvas,loose)
from seaside import font, pegged, WASH as GARMENTS, WASHING
import garment_art as art

GRANITE_='95938d'
ROPE,NET,LEAD,RUST='cdb98d','4d7f77','6c7678','8a4b30'


def bar(x,y,z,w,h,d,c,yaw=0):part(x,y,z,w,h,d,c,'box',yaw)
def line(a,b,r=.014,c=ROPE):stem(a,b,r,c);parts[-1].extend([0,'line'])
def lying(x,y,z,long,thick,c,yaw=0,shape='round'):
    """A round thing on its side along X, y the middle of it."""
    parts.append([shape,c,x,y,z,thick,long,thick,yaw,.8,90])
def encoded(im,colours=64):
    out=io.BytesIO();(im.quantize(colours) if im.mode=='RGB' else im).save(out,'PNG',optimize=True);return base64.b64encode(out.getvalue()).decode()


# ------------------------------------------------------------------ the quay
DEEP=3.0
def tyre(x,y,z):
    parts.append(['round','25282a',x,y,z,.62,.20,.62,0,.95,0,90]);parts.append(['round','55534f',x,y,z+.012,.30,.20,.30,0,.95,0,90])
    line((x,y+.28,z-.02),(x,.08,z-.22),.014)


def quay(v,s):
    """The drop to the water, for the edge of a level bit of ground. The sea is on the +Z side."""
    long={'Four metres':4.,'Two metres':2.,'One metre':1.,'Steps to the water':4.,'With tyres':4.}[v]
    walling(0,-DEEP,-.02,long,DEEP,.96,GRANITE)
    n=round(long)
    for i in range(n):part((i-(n-1)/2)*1.0,-.16,0,.985,.22,1.04,shade('a9a69d',.93+.05*(i%3)))
    if v in ('Four metres','With tyres'):
        for x in (-1.2,1.2):
            part(x,-.62,.47,.16,.16,.06,RUST);parts.append(['round',RUST,x,-.74,.53,.24,.03,.24,0,.8,0,80])
    if v=='With tyres':
        for x in (-1.3,0,1.3):tyre(x,-.62,.60)
    if v=='Steps to the water':
        for i in range(10):
            y=-.02-i*.17;part(-1.75+i*.36,y-1.9+i*.17,.98,.38,1.9-i*.17,.95,shade('9a978e',.96-.045*i if i>4 else 1.))
        for i in range(3):part(-1.9+i*1.5,.0-i*.72,1.40,.05,.62,.05,IRON)
        line((-1.9,.60,1.40),(-.4,-.12,1.40),.016);line((-.4,-.12,1.40),(1.1,-.84,1.40),.016)


def terrace(v,s):
    """Holds one level up above another. The ground at the foot of it is y=0."""
    long,high=dict([('3 m high · four metres',(4.,3.)),('3 m high · two metres',(2.,3.)),('3 m high · one metre',(1.,3.)),('1.5 m high · four metres',(4.,1.5)),('1.5 m high · two metres',(2.,1.5))])[v]
    walling(0,-FOOT,0,long,FOOT+high-.04,1.0,RUBBLE)
    for i in range(round(long)):part(i-(long-1)/2,high-.06,0,.985,.12,1.08,shade(STONE,.93+.05*(i%3)))
    walling(0,high+.06,.34,long,.42,.24,RUBBLE);part(0,high+.48,.34,long,.07,.32,STONE)


def pole(v,s):
    """Something to tie the other end of a rope to."""
    part(0,0,0,.42,.30,.42,GRANITE_,'padded');part(0,.2,0,.15,5.0,.15,'b98d55','round');part(0,4.72,0,.90,.08,.08,'b98d55');part(0,5.2,0,.24,.07,.24,'c8483c','round')
    for i in range(7):
        for q in (-1,1):part(q*.13,1.0+i*.5+(.25 if q>0 else 0),0,.18,.03,.03,IRON)


def corner(v,s):
    walling(0,-DEEP,0,1.0,DEEP,1.0,GRANITE);part(0,-.16,0,1.04,.22,1.04,'a9a69d')
    if v=='With a bollard':post(0,.06,0)


def post(x,y,z):
    part(x,y,z,.38,.07,.38,IRON,'round');part(x,y+.05,z,.22,.42,.22,IRON,'round');part(x,y+.44,z,.34,.13,.34,IRON,'round');part(x,y+.50,z,.30,.14,.30,IRON,'ball')


def bollard(v,s):
    post(0,0,0)
    if v=='With a rope':
        for i in range(3):parts.append(['round',ROPE,0,.15+i*.055,0,.31,.05,.31,0,.95])


def lift(v,s):
    """A hand crane. The jib is level, so it can be walked along by anybody with the feet for it."""
    c={'Green':'3f6b57','Red':'9a4038'}[v]
    walling(0,-.02,0,1.7,.50,1.7,GRANITE);part(0,.48,0,1.8,.08,1.8,STONE)
    part(0,.56,0,1.05,.16,1.05,IRON,'round');part(0,.6,0,.34,3.55,.34,c,'padded')
    for i in range(6):part(0,1.0+i*.52,.19,.40,.05,.10,IRON)
    top=4.15
    part(0,top-.18,1.55,.19,.18,5.5,c);part(0,top-.06,-1.0,.62,.42,.72,IRON)
    for q in (-1,1):stem((q*.13,1.9,.12),(q*.09,top-.16,2.3),.045,c);stem((q*.12,top+.9,0),(q*.09,top,3.9),.018,IRON)
    part(0,top,0,.24,.95,.24,c)
    # The winch.
    part(0,1.05,-.30,.52,.44,.30,c);lying(0,1.32,-.46,.62,.26,'70706a')
    for q in (-1,1):parts.append(['round',IRON,q*.36,1.32,-.46,.52,.04,.52,0,.8,90]);stem((q*.40,1.32,-.46),(q*.40,1.55,-.36),.018,WOOD)
    end=4.05;hook=3.0 if s=='Hook up' else 1.35
    parts.append(['round',IRON,0,top-.24,end,.24,.07,.24,0,.7,90])
    for q in (-.03,.03):line((q,top-.30,end),(q,hook+.95,end),.011,'4a4d4c')
    part(0,hook+.78,end,.12,.18,.09,IRON,'padded')
    # A tray on four ropes. It holds a monkey nicely.
    for a in (-.42,.42):
        for b in (-.42,.42):line((0,hook+.80,end),(a,hook+.10,end+b),.010)
    for i in range(5):part((i-2)*.21,hook+.03,end,.19,.05,1.05,shade(WOOD,1.05-.06*(i%2)))
    for b in (-.38,.38):part(0,hook-.03,end+b,1.05,.07,.09,shade(WOOD,.8))


def beacon(v,s):
    c={'Red bands':'b8402f','Green bands':'3a7a58'}[v]
    walling(0,-FOOT,0,2.5,FOOT+.45,2.5,GRANITE);part(0,.45,0,2.6,.10,2.6,STONE)
    for i in range(5):
        w=1.62-i*.12;parts.append(['round',c if i%2 else 'efe8da',0,.55+i*.86+.43,0,w,.86,w,0,.8])
    y=.55+5*.86;part(0,y,0,1.95,.12,1.95,STONE,'round')
    for i in range(12):
        a=math.tau*i/12;part(.90*math.cos(a),y+.12,.90*math.sin(a),.03,.62,.03,IRON)
    for i in range(12):
        a=math.tau*(i+.5)/12;part(.875*math.cos(a),y+.72,.875*math.sin(a),.045,.04,.48,IRON,'box',-math.degrees(a))
    part(0,y+.12,0,.84,.18,.84,'efe8da','round');part(0,y+.30,0,.52,.62,.52,'fff0b8','bulb')
    for i in range(6):
        a=math.tau*i/6;part(.36*math.cos(a),y+.30,.36*math.sin(a),.035,.66,.035,IRON)
    part(0,y+.94,0,1.06,.07,1.06,c,'round');part(0,y+1.0,0,1.0,.42,1.0,c,'cone');part(0,y+1.36,0,.13,.13,.13,BRASS,'ball')
    door(0,.55,.76,'blue',.62,1.5,step=False)


# ------------------------------------------------------------------ boats
BOATS={'Second Wife':('2f6f9f',CREAM,'c8483c'),'Cod Almighty':('b8402f',CREAM,'2f6f9f'),'Reasonable Excuse':('3a7a58','f0e2b8','d9a53c'),'Prudence':('e9e2d0','2f7f83','c8483c')}
def names():
    im=Image.new('RGB',(512,96*len(BOATS)));d=ImageDraw.Draw(im)
    for i,(n,c) in enumerate(BOATS.items()):
        d.rectangle((0,i*96,512,i*96+95),fill='#'+c[0]);size=70
        while font(size).getlength(n)>470:size-=2
        d.text((256,i*96+46),n,font=font(size),fill='#fff3da' if n!='Prudence' else '#2f6f73',anchor='mm')
    return im


def hull(long,beam,high,c,trim,deck,draft=.75,inside=.30,at=(0,0,0),roll=0):
    """Long is along Z with the bow at +Z. high is the rail above the water and inside the deck."""
    l=long/2;b=beam/2;skin=shade(deck,.8)
    rows=[[-draft,0,-.05*l,b*.16,l*.72,DARK],[-draft*.55,0,0,b*.58,l*.86,RUST],[-.12,0,.02*l,b*.84,l*.94,RUST],[.02,0,.025*l,b*.87,l*.95,RUST],[.025,0,.025*l,b*.87,l*.952,'efe8da'],
          [.10,0,.027*l,b*.89,l*.957,'efe8da'],[.105,0,.028*l,b*.895,l*.958,c],[high*.72,0,.036*l,b*.975,l*.988,c],[high*.725,0,.036*l,b*1.0,l*1.0,trim],[high*.82,0,.037*l,b*1.0,l*1.0,trim],
          [high*.825,0,.038*l,b*.982,l*.992,c],[high,0,.04*l,b*.99,l*1.0,c],[high+.005,0,.04*l,b*1.03,l*1.012,deck],[high+.06,0,.04*l,b*1.03,l*1.012,deck],[high+.065,0,.04*l,b*.90,l*.955,deck],
          [high-.02,0,.04*l,b*.89,l*.95,skin],[inside+.01,0,.03*l,b*.82,l*.90,skin],[inside,0,.03*l,b*.81,l*.895,deck],[inside-.002,0,.03*l,.001,.001,deck]]
    parts.append(['loft',c,*at,1,1,1,0,.55,roll,0,dict(rows=rows,corner=3.6,bow=1,n=44,exact=True)])


def fishing(v,s):
    c,trim,stripe=BOATS[v];long,beam,high,deck=8.6,2.9,1.02,.42;wood='a07a4a'
    hull(long,beam,high,c,trim,wood,.95,deck)
    for i in range(-7,8):loose(i*.155,deck,-.3,.010,.006,5.2,shade(wood,.72))
    # A deck forward, with a hatch in it.
    for i in range(6):part(0,high-.02,1.95+i*.30,2.35-.02*i*i*2.6,.06,.302,shade(wood,1.03-.05*(i%2)))
    part(0,high+.03,2.35,.78,.18,.70,trim,'padded')
    # The rails, for hands.
    for q in (-1,1):
        part(q*beam*.492,high+.02,-.95,.17,.07,4.4,wood)
        for z in (-2.75,-1.55,.55):parts.append(['round','25282a',q*(beam/2+.09),high*.40,z,.60,.20,.60,0,.95,90]);line((q*(beam/2+.05),high*.62,z),(q*beam*.49,high+.05,z),.013)
    first=len(parts)
    for q in (-1,1):
        a=len(parts);k=list(BOATS).index(v)
        part(0,0,0,1.24,.23,.002,'ffffff','print');parts[-1].extend([.8,0,0,'atlas',[0,k/4,1,1/4]])
        place(a,(q*(beam*.5-.012),high*.42,-.50),turned(0,90*q))
    # The wheelhouse, aft.
    z=-2.35;base=deck
    for q in (-1,1):
        part(q*.80,base,z,.10,1.12,1.75,CREAM);part(q*.80,base+1.12,z,.04,.62,1.62,GLASS);parts[-1].append(.16)
        for zz in (-.80,0,.80):part(q*.80,base+1.10,z+zz,.10,.68,.11,CREAM)
    for zz in (-.82,.82):
        part(0,base,z+zz,1.62,1.12 if zz>0 else 1.75,.10,CREAM);
        if zz>0:
            part(0,base+1.12,z+zz,1.56,.62,.04,GLASS);parts[-1].append(.16)
            for x in (-.76,0,.76):part(x,base+1.10,z+zz,.10,.68,.10,CREAM)
    part(0,base+.05,z-.885,.66,1.55,.04,stripe);part(0,base+1.76,z+.06,1.98,.11,2.20,trim,'padded')
    for q in (-1,1):part(q*.91,base+1.87,z+.02,.045,.045,1.9,BRASS);
    for q in (-1,1):
        for zz in (-.85,0,.85):part(q*.91,base+1.80,z+zz,.03,.08,.03,BRASS)
    stem((.55,base+1.85,z-.6),(.55,base+2.75,z-.66),.09,DARK);part(.55,base+2.70,z-.66,.22,.06,.22,DARK,'round')
    parts.append(['round','d9d2c0',-.42,base+2.02,z+.45,.34,.12,.34,0,.6])
    # Life ring.
    for i in range(10):
        a=math.tau*i/10;part(-.875-.0,0,0,.06,.14,.17,'d9643f' if i%5 else CREAM);parts[-1][3]=base+.72+.22*math.sin(a);parts[-1][4]=z+.22*math.cos(a);parts[-1].extend([.8,0,-math.degrees(a)])
    # The mast, with a yard across it and a boom going aft.
    mz=.85;top=6.4
    part(0,deck,mz,.30,.40,.30,wood,'padded');part(0,deck,mz,.17,top-deck,.17,'b98d55','round')
    part(0,4.25,mz,2.1,.09,.09,'b98d55');part(0,5.45,mz,1.15,.07,.07,'b98d55')
    part(0,2.78,mz-1.48,.13,.12,2.9,'b98d55');part(0,2.80,mz,.20,.10,.20,IRON,'round')
    line((0,4.2,mz-.05),(0,2.92,mz-2.75),.012)
    # A long pole each side for the nets, swung out over the water.
    for q in (-1,1):
        part(q*1.75,3.00,mz+.24,2.75,.075,.075,'b98d55');line((q*.09,4.2,mz+.08),(q*2.95,3.06,mz+.24),.011)
        # Ratlines. The way up.
        for k in (-.24,.24):line((q*beam*.49,high+.06,mz+k*1.5),(q*.42,4.28,mz+k*.32),.014)
        a=(q*beam*.49,high+.06,mz);b=(q*.42,4.28,mz);k=len(parts)
        part(0,0,0,.02,math.dist(a,b),.11,shade(ROPE,.9));place(k,((a[0]+b[0])/2,(a[1]+b[1])/2,mz),turned(0,0,math.degrees(math.atan2(a[0]-b[0],b[1]-a[1]))));parts[k][3]=round((a[1]+b[1])/2,4)
        for i in range(8):
            t=(i+.7)/8.4;x=q*(beam*.49+(.42-beam*.49)*t);y=high+.06+(4.22-high)*t;w=.72+(.154-.72)*t
            part(x,y,mz,.03,.03,w,ROPE)
    for z1,y1 in ((4.35,high+.12),(-1.35,base+1.90)):line((0,6.2,mz),(0,y1,z1),.012)
    # From the mast to the wheelhouse, level enough to run along.
    line((0,3.35,mz-.05),(0,3.05,z-.30),.017);part(0,base+1.85,z-.30,.07,.95,.07,IRON)
    part(0,top,mz,.10,.14,.10,'c8483c','bulb');loose(.0,4.40,mz+.13,.15,.18,.13,'ffe9b0',shape='bulb')
    # Winch, boxes and a heap of net.
    lying(0,deck+.30,-.55,.95,.30,LEAD);
    for q in (-1,1):part(q*.52,deck,-.55,.07,.55,.36,IRON)
    fishbox(.62,deck,.05,'3f7fa0',8,True);fishbox(.62,deck+.24,.05,'d9a53c',-4,False)
    heap(-.62,deck,.0,.62,NET)


ROWING={'Blue':('2f6f9f','c9a063'),'Red':('b8402f','c9a063'),'Green':('4f8a63','b98d55'),'White':('e9e2d0','2f7f83')}
def rowing(v,s):
    c,trim=ROWING[v];long,beam=3.5,1.35;up=s=='Upside down on trestles'
    first=len(parts)
    hull(long,beam,.36,c,CREAM,trim,.26,-.02)
    for z in (-.85,.05,.85):part(0,.20,z,beam*.86,.045,.24,shade(trim,.92))
    for q in (-1,1):part(q*beam*.49,.41,-.1,.09,.06,1.5,shade(trim,.9))
    if s=='Afloat':
        for q in (-1,1):
            stem((q*.22,.29,-1.2),(q*.34,.33,1.05),.022,'d8b67c');part(q*.35,.31,1.25,.12,.03,.42,'d8b67c')
    if up:
        place(first,(0,.98,0),turned(0,0,180))
        parts[first][3]=.98
        for z in (-.95,.95):
            part(0,.52,z,1.5,.09,.10,WOOD)
            for q in (-1,1):
                for k in (-1,1):stem((q*.62,.54,z),(q*.70,0,z+k*.20),.028,WOOD)


# ------------------------------------------------------------------ what is lying about
def fish(x,y,z,yaw=0,c='9fb0b5',size=.30):
    first=len(parts);part(0,-.03,0,size*.75,.06,.10,c,'ball');part(size*.40,-.03,0,.09,.05,.10,shade(c,.85),'padded');onto(first,(x,y+.03,z),yaw)


def fishbox(x,y,z,c,yaw=0,full=True,ice=True):
    first=len(parts);w,h,d=.72,.22,.44
    part(0,0,0,w,.03,d,shade(c,.8))
    for q in (-1,1):part(0,0,q*(d/2-.015),w,h,.03,c);part(q*(w/2-.015),0,0,.03,h,d-.06,c)
    if full:
        part(0,.03,0,w-.08,.11,d-.08,'e8f0f0','padded')
        r=random.Random(int((x*91+z*37+y*11)*100))
        for i in range(5):fish((i-2)*.03+r.uniform(-.06,.06),.14,(i-2)*.075,r.uniform(-16,16)+180*(i%2),r.choice(('9fb0b5','8fa3b0','c98d7a')))
    onto(first,(x,y,z),yaw)


def boxes(v,s):
    if v=='A stack':
        for i,c in enumerate(('3f7fa0','d9a53c','3f7fa0','9fb8b0')):fishbox(.02*(i%2),i*.225,0,c,(-1)**i*3*i,i==3)
        fishbox(.80,0,.05,'d9a53c',12,True)
    elif v=='A long row':
        for i in range(5):fishbox((i-2)*.78,0,0,('3f7fa0','9fb8b0','d9a53c')[i%3],(-1)**i*3,i!=3)
        for i in (0,1):fishbox((i-1.3)*.80,.225,0,('d9a53c','3f7fa0')[i],4-i*9,True)
    else:
        fishbox(0,0,0,'3f7fa0',0,False);first=len(parts);fishbox(0,0,0,'d9a53c',0,False);place(first,(.62,.24,.05),turned(0,20,78))


def heap(x,y,z,r,c,floats=True):
    """A net somebody means to mend."""
    q=random.Random(int(r*1000)+ord(c[0]))
    part(x,y,z,r*1.7,r*.34,r*1.4,shade(c,.7),'padded',12);part(x+r*.1,y+r*.26,z,r*1.0,r*.26,r*.85,shade(c,.75),'padded',30)
    for i in range(26):
        a=i*2.4;k=(.10+.88*(i/26)**.6)*r
        h=r*(.62-.42*(k/r));part(x+k*math.cos(a),y+h*.35-.02,z+k*math.sin(a)*.85,r*.62,h*.95,r*.52,shade(c,q.uniform(.80,1.22)),'crown',q.uniform(0,90))
    if floats:
        for i in range(8):
            a=math.tau*i/8+.3;part(x+r*.80*math.cos(a),y+r*.30,z+r*.70*math.sin(a),.11,.09,.09,'d9643f','ball')


def nets(v,s):
    if v=='In a heap':heap(0,0,0,.85,NET)
    else:heap(0,0,0,.70,'8d5a3c');heap(.95,0,.25,.5,NET)


def rack_art():
    im=Image.new('RGBA',(512,256),(60,104,98,0));d=ImageDraw.Draw(im)
    for i in range(-256,512,16):
        d.line((i,0,i+256,256),fill=(66,112,105,255),width=3);d.line((i+256,0,i,256),fill=(82,128,118,255),width=3)
    return encoded(im)
def rack(v,s):
    """Nets hung up to dry. Something that climbs would call it a ladder."""
    w,h=3.6,2.05
    for q in (-1,0,1):part(q*w/2,0,0,.09,h+.16,.09,WOOD);part(q*w/2,0,0,.13,.06,.62,shade(WOOD,.8))
    part(0,h+.06,0,w+.30,.08,.085,shade(WOOD,1.1))
    for q in (-1,1):part(q*w/4,.22,.05*q,w/2-.05,h-.16,.001,'ffffff','net')
    for i in range(10):part(-w/2+(i+.5)*w/10,.15,.05,.12,.10,.10,'d9643f','ball')


def keg(x,y,z,c='9a6a3c',turn=None,r=.31,h=.86):
    first=len(parts)
    rows=[[0,0,0,r*.80,r*.80,c],[h*.18,0,0,r*.94,r*.94,c],[h*.5,0,0,r,r,c],[h*.82,0,0,r*.94,r*.94,c],[h,0,0,r*.80,r*.80,c]]
    parts.append(['loft',c,0,0,0,1,1,1,0,.8,0,0,dict(rows=rows,n=20,exact=True)])
    for t in (.07,.27,.73,.93):parts.append(['round',IRON,0,h*t,0,(r*.82+r*.18*(1-abs(t-.5)*2)**.6)*2.03,.045,(r*.82+r*.18*(1-abs(t-.5)*2)**.6)*2.03,0,.7])
    part(0,h-.035,0,r*1.56,.05,r*1.56,shade(c,.82),'round')
    if turn:
        place(first,(0,-h/2,0));place(first,(x,y,z),turn)
    else:place(first,(x,y,z))
def barrel(v,s):
    if v=='Standing':keg(0,0,0)
    elif v=='On its side':
        keg(0,.32,0,turn=turned(0,0,90))
        for q in (-1,1):part(.25,0,q*.27,.09,.10,.16,WOOD)
    elif v=='Stacked':
        for x in (-.63,0,.63):keg(x,.31,0,turn=turned(90))
        for x in (-.315,.315):keg(x,.85,0,'8a5c34',turned(90))
        for q in (-1,1):part(q*1.0,0,0,.12,.16,.6,WOOD)
    else:
        for x,z in ((-.36,0),(.36,.06),(0,-.58)):keg(x,0,z,('9a6a3c','8a5c34')[z<0])
        for i in range(6):fish(-.36+.15*math.cos(i),.84,.12*math.sin(i),i*61)


def pot(x,y,z,yaw=0,c='a67c4a'):
    first=len(parts);w,r=.74,.24
    part(0,0,0,w,.035,r*2,shade(c,.8))
    for i in range(7):
        a=math.pi*(i+.5)/7;part(0,0,0,w,.022,.055,c);parts[-1][3]=r*math.sin(a)*1.45;parts[-1][4]=r*math.cos(a);parts[-1].extend([.85,0,-math.degrees(a)+90])
    for x0 in (-w/2+.03,0,w/2-.03):
        for i in range(5):
            a=math.pi*(i+.5)/5;part(x0,0,0,.03,.03,.17,shade(c,.72));parts[-1][3]=r*.93*math.sin(a)*1.45;parts[-1][4]=r*.93*math.cos(a);parts[-1].extend([.85,0,-math.degrees(a)+90])
    part(0,.03,0,w-.10,.25,r*1.5,'2f4a48','crown')
    onto(first,(x,y,z),yaw)
def pots(v,s):
    if v=='One':pot(0,0,0)
    elif v=='Two':pot(0,0,0,4);pot(.1,0,.62,-14,'8d6a42')
    else:
        for i in range(3):pot((i-1)*.80,0,0,2*i-2,('a67c4a','8d6a42')[i%2])
        for i in range(2):pot((i-.5)*.80,.36,.02,3-5*i,('8d6a42','a67c4a')[i])
        pot(0,.72,0,6)


BUOYS=('d9643f','e9e2d0','d9a53c','2f6f9f')
def buoys(v,s):
    for i,(x,y,z,r) in enumerate(((0,0,0,.27),(.50,0,.10,.23),(.18,0,.50,.21),(.24,.36,.16,.20))):
        part(x,y,z,r*2,r*2,r*2,BUOYS[i],'ball');part(x,y+r*1.9,z,.07,.12,.07,DARK,'round')
    line((.0,.55,0),(-.55,.02,.3),.014)


def coil(v,s):
    for i in range(5):parts.append(['round',shade(ROPE,.92+.05*(i%3)),0,.035+i*.062,0,.66-.012*i,.06,.66-.012*i,0,.95])
    parts.append(['round','4a4335',0,.33,0,.34,.02,.34,0,.95]);line((.30,.03,.1),(.95,.02,.38),.03)


def anchor(v,s):
    first=len(parts)
    part(0,0,0,.10,1.55,.10,IRON);part(0,1.28,0,.95,.085,.085,IRON);part(0,1.5,0,.22,.22,.05,IRON,'padded')
    for q in (-1,1):
        stem((0,.04,0),(q*.46,.20,0),.05,IRON);stem((q*.46,.20,0),(q*.62,.52,0),.045,IRON);part(q*.62,.46,0,.20,.17,.06,IRON,'padded')
    place(first,(0,.10,-.1),turned(-14,0,0));walling(0,0,0,1.1,.16,.55,GRANITE)


# ------------------------------------------------------------------ the market
GOODS={'Fish':'Sea stripe','Fruit':'Red stripe','Vegetables':'Green stripe','Bread and cheese':'Yellow stripe','Pots and pans':'Sailcloth','Flowers':'Sea stripe'}
WIDE,HALF=2.5,.62
def goods(v,y):
    r=random.Random(zlib.crc32(v.encode()))
    if v=='Fish':
        part(0,y,.02,WIDE-.16,.05,1.02,'e8f0f0','padded')
        for i in range(17):fish(-1.02+.128*i,y+.05,r.uniform(-.28,.34),r.uniform(60,120),r.choice(('9fb0b5','8fa3b0','c98d7a','7f95a5')),r.uniform(.26,.42))
        for x in (-.6,.55):part(x,y+.05,.36,.15,.07,.10,'d9643f','ball')
    elif v in ('Fruit','Vegetables','Flowers'):
        sets={'Fruit':('e08a2e','c8402f','e6c545','7fa843','8a4a7a'),'Vegetables':('4f8a3c','c8402f','e07a2e','8a4a7a','d9cfa8'),'Flowers':('d2478c','f0cf4a','e8e0f0','c8402f','8a6ac0')}[v]
        for i,c in enumerate(sets):
            x=(i-2)*.48
            for z,up in ((.28,0),(-.20,.10)):
                part(x,y+up,z,.44,.14,.42,shade(WOOD,1.1+.05*(i%2)))
                if v=='Flowers':
                    part(x,y+up+.10,z,.38,.24,.34,'4f8a3c','crown')
                    for k in range(4):part(x+r.uniform(-.13,.13),y+up+.25,z+r.uniform(-.11,.11),.14,.12,.14,sets[(i+(z<0))%5],'crown')
                else:
                    for k in range(6):
                        d=.145 if v=='Fruit' else .15;part(x+(k%3-1)*.125,y+up+.10,z+(k//3-.5)*.17,d,d*(.9 if v=='Fruit' else .75),d,sets[(i+(z<0)*2)%5],'ball')
    elif v=='Bread and cheese':
        for i in range(5):part(-1.02+i*.20,y,.10+.04*(i%2),.13,.10,.62,'c98d48','padded',r.uniform(-8,8))
        for i in range(3):part(.10,y+.105*i,-.05,.34-.02*i,.10,.34-.02*i,'e6c060','round')
        for x,z,c in ((.52,.18,'c8402f'),(.86,.16,'e8dfc4'),(.70,-.24,'d9a53c')):part(x,y,z,.27,.16,.27,c,'round')
        for x in (.95,.55):part(x,y,.42,.30,.02,.18,WOOD)
    else:
        for i in range(5):
            x=-.98+i*.49;c=('b9643f','cf8a5a','2f6f9f','a3aba8','b8703c')[i];part(x,y,.16,.30,.24,.30,c,'round');part(x,y+.22,.16,.36,.05,.36,shade(c,.85),'round')
            part(x+.1,y,-.28,.26,.34,.26,('e9e2d0','b9643f','3a7a58','cba667','e9e2d0')[i],'round')


def stall(v,s):
    """You can go under it, over it, or by way of the roof."""
    a,b=STRIPES[GOODS[v]];X,Z=WIDE/2-.05,HALF
    front_,back_=2.24,2.58
    for x in (-X,X):
        part(x,0,Z,.07,front_-.02,.07,WOOD);part(x,0,-Z,.07,back_+.02,.07,WOOD)
        part(x,.30,0,.05,.07,2*Z,shade(WOOD,.85))
    part(0,back_-.05,-Z,WIDE+.12,.075,.075,WOOD);part(0,front_-.06,Z,WIDE+.12,.07,.07,WOOD)
    y=.86
    part(0,y-.06,.02,WIDE-.02,.06,1.14,shade(WOOD,1.12));part(0,y-.16,Z-.04,WIDE-.02,.10,.05,shade(WOOD,.85))
    if s=='Open':
        n=10;long=math.hypot(1.72,.44);p=math.degrees(math.atan2(.44,1.72))
        for i in range(n):
            x=(i-(n-1)/2)*(WIDE+.24)/n;w=(WIDE+.24)/n;c=a if i%2 else b
            canvas(x,(back_+front_)/2-.005,.13,w+.001,.024,long,c,p)
            loose(x,front_-.27,.995,w+.001,.16,.014,c);loose(x,back_-.09,-.735,w+.001,.13,.014,c)
        # Cloth down the front, not quite to the ground.
        for i in range(5):loose((i-2)*.49,.24,Z+.01,.485,.52,.012,shade(a,.95+.05*(i%2)))
        goods(v,y)
        # Something underneath, with room to get by.
        for x,c in ((-.82,'3f7fa0'),(.86,WOOD)):part(x,0,-.12,.46,.34,.40,c,'padded')
    else:
        lying(0,back_+.05,-Z+.05,WIDE+.1,.20,a);part(0,y,.02,WIDE-.3,.24,.92,'5d7069','padded')
        for x in (-.5,.6):part(x,y+.0,.02,.03,.255,.95,ROPE)


def hall(v,s):
    """The covered market. Open all round, with beams across the inside and a gap to the sky."""
    W,D,H=10.0,7.4,3.5;paint=PAINT['green'] if v=='Green ironwork' else '7a5534'
    xs=[-W/2+.25+i*(W-.5)/4 for i in range(5)]
    for x in xs:
        for q in (-1,1):
            z=q*(D/2-.25)
            part(x,0,z,.42,.46,.42,STONE);part(x,.46,z,.20,H-.46,.20,paint);part(x,H-.30,z,.34,.14,.34,paint)
            for k in (-1,1):
                if abs(x+k*.6)<W/2:stem((x,H-.75,z),(x+k*.55,H-.08,z),.035,paint)
        part(x,H-.12,0,.16,.16,D-.3,paint);stem((x,H,-.0),(x,H+1.35,0),.05,paint)
        for q in (-1,1):stem((x,H+.02,q*1.6),(x,H+1.0,q*.55),.035,paint)
    for q in (-1,1):part(0,H-.12,q*(D/2-.25),W+.2,.20,.18,paint)
    for z in (-1.45,1.45):part(0,H+.05,z,W-.3,.14,.13,paint)
    # The roof, in two halves with a raised piece along the middle.
    a=math.radians(24);over=.55;inner=.80;run=D/2+over-inner;long=run/math.cos(a);top=H+.10+(D/2-inner)*math.tan(a)
    for q in (0,180):
        first=len(parts);walling(0,-.06,0,W+1.0,.12,long,PANTILE if v!='Green ironwork' else SLATE,pitch=24)
        onto(first,(0,top-math.sin(a)*long/2,(1 if q==0 else -1)*(inner+run/2)),q)
        part(0,H+.10-over*math.tan(a)-.12,(1 if q==0 else -1)*(D/2+over),W+1.0,.12,.12,'57504a')
    for x in [-W/2+.5+i*(W-1)/6 for i in range(7)]:
        for q in (-1,1):part(x,top-.06,q*inner,.10,.62,.10,paint)
    for q in (-1,1):part(0,top-.08,q*inner,W+.4,.10,.14,paint);part(0,top+.52,q*inner,W+.4,.08,.12,paint)
    pitched(W+.3,2*inner+.1,top+.60,24,.25,PANTILE if v!='Green ironwork' else SLATE,None)
    for q in (-1,1):
        first=len(parts);n=9
        for i in range(n):
            u=(i-(n-1)/2)*D/n*.90;h=max(.05,(D/2-abs(u))*math.tan(a)*.80-.06)
            part(u,0,0,D/n*.86,h,.05,shade(paint,1.15+.08*(i%2)))
        onto(first,(q*(W/2+.02),H+.08,0),90)
    for x in (xs[1],xs[3]):
        stem((x,H-.12,1.9),(x,H-.45,1.9),.012,IRON);part(x,H-.72,1.9,.34,.12,.34,IRON,'cone');part(x,H-.78,1.9,.18,.14,.18,'ffe3a0','bulb')


# ------------------------------------------------------------------ between one house and another
LONG=(3,4,5,6,8)
KINDS=('Washing','Sheets and towels','Bunting','Lanterns','Bare')
UP=4.70
def flex(l):return .05*l
def across(v,s):
    """A rope across a street. It sags a bit in the middle."""
    kind,l=v.split(' · ');l=float(l.split()[0]);n=max(4,round(l/.75));dip=flex(l)
    y=lambda x:UP-dip*(1-(2*x/l)**2)
    xs=[-l/2+i*l/n for i in range(n+1)]
    for a,b in zip(xs,xs[1:]):line((a,y(a),0),(b,y(b),0),.017,ROPE if kind!='Lanterns' else '3a3d3c')
    for q in (-1,1):part(q*(l/2-.02),UP-.06,0,.05,.13,.13,IRON);part(q*(l/2-.10),UP-.05,0,.10,.10,.05,IRON,'padded')
    r=random.Random(zlib.crc32(v.encode()))
    if kind=='Washing':
        k=max(2,int(l/.85));names=[WASHING[i%4] for i in range(k)]
        for i,nm in enumerate(names):
            x=-l/2+l*(i+.75)/(k+.5);w,_=art.size(nm);parts.append(pegged(nm,GARMENTS[1][nm],x,y(x)-.002,.006))
            for q in (-.3,.3):loose(x+q*min(w,.5),y(x)-.04,0,.014,.06,.022,'d9a15f')
    elif kind=='Sheets and towels':
        x=-l/2+.55
        while x<l/2-.5:
            w=r.choice((.55,.62,1.15));w=min(w,l/2-.3-x);h=r.choice((.75,.95,1.15));c=r.choice(('efe8dc','dfe6e6','e9b9a8','a9c6cc','f0e2b8'))
            if w>.3:loose(x+w/2,y(x+w/2)-h,0,w,h,.014,c);loose(x+w/2,y(x+w/2)-h+.06,0,w+.001,.05,.016,shade(c,.86))
            x+=w+r.uniform(.12,.5)
    elif kind=='Bunting':
        k=int(l/.30)
        for i in range(k):
            x=-l/2+l*(i+.5)/k;c=('c8483c','efe5cf','2f7f98','e0ae3f','3f7f5a')[i%5]
            loose(x,y(x)-.25,0,.21,.24,.012,c,0,180,0,'gable');parts[-1][0]='cone'
    elif kind=='Lanterns':
        k=max(3,int(l/.8))
        for i in range(k):
            x=-l/2+l*(i+.5)/k;loose(x,y(x)-.30,0,.21,.24,.21,('ffcf7a','ff9f6a','ffe7a8')[i%3],shape='bulb')


def plank(v,s):
    l={'Three metres':3.,'Four metres':4.}[v]
    for z in (-.12,.12):part(0,0,z,l,.05,.225,shade('b08a58',1.05 if z>0 else .95))
    for x in (-l*.4,0,l*.4):part(x,-.035,0,.12,.035,.48,shade(WOOD,.9))


def aerial(v,s):
    part(0,0,0,.05,2.2,.05,'8f979a');
    part(0,1.75,0,1.15,.035,.035,'8f979a')
    for i in range(6):part(-.50+i*.2,1.765,0,.02,.02,.62-.06*i,'8f979a')
    if v=='Two':part(.0,2.15,0,.03,.03,.75,'8f979a');part(-.35,0,.3,.04,1.4,.04,'8f979a');part(-.35,1.35,.3,.03,.03,.7,'8f979a')


def tank(v,s):
    """Hot water, on a good day."""
    for x in (-.62,.62):
        for z in (-.30,.42):part(x,0,z,.05,.62 if z<0 else .16,.05,'8f979a')
    first=len(parts);part(0,-.03,0,1.5,.06,1.15,'1f2c3a');parts[-1][3]=0;
    for i in range(5):part((i-2)*.29,.031,0,.02,.012,1.1,'5a6a78')
    place(first,(0,.40,.08),turned(28));lying(0,.92,-.44,1.45,.46,'d9d5cb')
    for q in (-1,1):part(q*.55,.0,-.44,.05,.72,.36,'8f979a')


def lamp(v,s):
    if v=='On a wall':lantern(0,2.75,0,.60);return
    part(0,0,0,.34,.24,.34,IRON,'round');part(0,.2,0,.12,2.75,.12,IRON,'round');part(0,2.55,0,.62,.05,.05,IRON)
    part(0,2.95,0,.26,.05,.26,IRON);part(0,3.0,0,.20,.34,.20,'ffe3a0','bulb');part(0,3.34,0,.34,.18,.34,IRON,'cone')


def cart(v,s):
    y=.56
    part(0,y,0,.86,.06,1.45,WOOD)
    for q in (-1,1):
        part(q*.42,y+.06,0,.04,.22,1.45,shade(WOOD,1.12));part(q*.34,y-.02,-1.05,.05,.05,.85,shade(WOOD,.85))
        parts.append(['round',shade(WOOD,.75),q*.50,.36,.18,.72,.06,.72,0,.8,90]);parts.append(['round',IRON,q*.535,.36,.18,.14,.05,.14,0,.8,90])
        for i in range(4):part(q*.50,.02,.18,.066,.68,.05,CREAM);parts[-1].extend([.8,0,45*i])
        part(q*.34,0,-.58,.05,y,.05,shade(WOOD,.85))
    part(0,y+.06,.71,.86,.22,.04,shade(WOOD,1.12));part(0,.33,.18,1.0,.05,.05,IRON);part(0,y-.02,-1.46,.74,.05,.05,shade(WOOD,.85))
    if v=='Fish':fishbox(0,y+.06,.36,'3f7fa0',90);fishbox(0,y+.06,-.32,'d9a53c',86)
    elif v=='Fruit':
        for i in range(24):part(-.27+(i%4)*.18,y+.05,-.52+(i//4)*.21,.17,.16,.17,('e08a2e','e6c545')[(i//8)%2],'ball')
        for i in range(10):part(-.18+(i%3)*.18,y+.18,-.36+(i//3)*.24,.17,.16,.17,('e08a2e','c8402f')[i%2],'ball')


# ------------------------------------------------------------------ the church, and a shed
def tower(v,s):
    W=3.2;body=RUBBLE if v=='Stone' else WASH['white']
    walling(0,-FOOT,0,W+.3,FOOT+.5,W+.3,RUBBLE);y=.5
    for i in range(3):
        w=W-i*.12;walling(0,y,0,w,2.75,w,body)
        for x in (-1,1):
            for z in (-1,1):walling(x*(w/2-.17),y,z*(w/2-.17),.42,2.75,.42,GRANITE)
        # A ledge wide enough to get your breath back on.
        part(0,y+2.75,0,w+.56,.16,w+.56,STONE);y+=2.91
        if i<2:
            for a in (0,90,180,270):
                if i==0 and a==0:continue
                t=math.radians(a);window(math.sin(t)*w/2,y-2.0,math.cos(t)*w/2,.42,1.0,'brown',a,open_=False)
    door(0,.02,W/2+.10,'brown',1.0,2.1)
    # The clock, which is right twice a day.
    for a in (0,90,-90):
        first=len(parts)
        parts.append(['round','efe8da',0,0,0,1.35,.08,1.35,0,.7,0,90]);parts.append(['round',IRON,0,0,-.012,1.52,.08,1.52,0,.7,0,90])
        for i in range(12):
            t=math.tau*i/12;part(.55*math.sin(t),-.05+.55*math.cos(t),.045,.045,.10,.02,IRON);parts[-1].extend([.7,-math.degrees(t),0])
        stem((0,0,.055),(.24,.22,.055),.022,IRON);stem((0,0,.06),(-.12,.50,.06),.016,IRON)
        onto(first,(math.sin(math.radians(a))*1.475,7.75,math.cos(math.radians(a))*1.475),a)
    # Where the bell is. Open on four sides.
    w=W-.36
    for x in (-1,1):
        for z in (-1,1):walling(x*(w/2-.22),y,z*(w/2-.22),.44,2.35,.44,body if v!='Stone' else GRANITE)
    for q in (-1,1):
        part(0,y+.62,q*(w/2-.10),w-.8,.07,.10,STONE);part(q*(w/2-.10),y+.62,0,.10,.07,w-.8,STONE)
        for i in range(4):part((i-1.5)*.42,y,q*(w/2-.10),.09,.62,.09,STONE);part(q*(w/2-.10),y,(i-1.5)*.42,.09,.62,.09,STONE)
    part(0,y+2.05,0,w-.5,.16,.16,WOOD)
    rows=[[0,0,0,.46,.46,'a9823c'],[.05,0,0,.45,.45,'c49a48'],[.14,0,0,.37,.37,'c49a48'],[.50,0,0,.27,.27,'c49a48'],[.70,0,0,.21,.21,'c49a48'],[.80,0,0,.06,.06,'a9823c']]
    parts.append(['loft','c49a48',0,y+1.18,0,1,1,1,0,.35,0,0,dict(rows=rows,n=24,exact=True,word='bell')]);part(0,y+1.06,0,.13,.16,.13,IRON,'ball');parts[-1].extend([.6,0,0,'bell']);stem((0,y+1.2,0),(0,y+1.8,0),.02,IRON)
    y+=2.35;part(0,y,0,w+.46,.17,w+.46,STONE);y+=.17
    for i in range(5):walling(0,y+i*.36,0,(w+.12)*(1-i/5.4),.37,(w+.12)*(1-i/5.4),PANTILE if v!='Stone' else SLATE)
    part(0,y+1.75,0,.10,.75,.10,IRON);part(0,y+2.05,0,.55,.05,.05,BRASS);part(.24,y+2.0,0,.20,.15,.03,BRASS,'padded')


def chapel(v,s):
    W,D,H=6.4,9.0,4.4;body=WASH['white'] if v!='Stone' else RUBBLE
    walling(0,-FOOT,0,W+.2,FOOT+.4,D+.2,RUBBLE);walling(0,0,0,W,H,D,body);part(0,H-.06,0,W+.24,.14,D+.24,STONE)
    first=len(parts);top=pitched(D,W,H+.08,38,.30,PANTILE if v!='Stone' else SLATE,body);onto(first,(0,0,0),90)
    for q in (-1,1):
        for i in range(4):
            z=-D/2+.9+i*(D-1.8)/3;walling(q*(W/2+.30),-FOOT,z,.62,FOOT+2.4,.52,GRANITE);part(q*(W/2+.30),2.4,z,.70,.12,.60,STONE)
        for i in range(3):
            z=-D/2+2.1+i*(D-4.2)/2;first=len(parts);part(0,1.5,0,.80,1.7,.06,STONE);part(0,1.6,.012,.60,1.5,.06,('39618f','8a4a7a','b98a3d')[i]);parts.append(['round',STONE,0,3.2,0,.80,.06,.80,0,.8,0,90]);parts.append(['round','39618f',0,3.15,.015,.60,.06,.60,0,.4,0,90]);onto(first,(q*W/2,0,z),90*q)
    door(0,.06,D/2,'brown',1.6,2.7)
    parts.append(['round',STONE,0,4.05,D/2,1.5,.12,1.5,0,.8,0,90]);parts.append(['round','39618f',0,4.05,D/2+.02,1.2,.12,1.2,0,.4,0,90])
    for i in range(3):part(0,3.45,D/2+.075,.05,1.2,.03,STONE);parts[-1].extend([.8,60*i,0])


def shed(v,s):
    """Where boats go when they are poorly. The big doors are at the front and there are beams inside."""
    W,D,H=5.4,7.2,3.0;b=TARRED if v=='Tarred' else 'Timber · Sea blue planks';p={'Tarred':'red','Blue':'yellow'}[v]
    walling(0,-FOOT,0,W+.1,FOOT+.02,D+.1,RUBBLE)
    for q in (-1,1):walling(q*(W/2-.06),.02,0,.12,H,D,b)
    walling(0,.02,-D/2+.06,W-.24,H,.12,b)
    for q in (-1,1):walling(q*(W/2-.52),.02,D/2-.06,.80,H,.12,b)
    walling(0,2.62,D/2-.06,W-1.8,.40,.12,b)
    first=len(parts);pitched(D,W,H+.02,36,.30,SLATE if v=='Tarred' else PANTILE,b);onto(first,(0,0,0),90)
    for i in range(4):part(0,H-.16,-D/2+.9+i*(D-1.8)/3,W-.2,.16,.15,WOOD)
    for x in (-.9,.9):part(x,H,0,.13,.12,D-.3,shade(WOOD,1.1))
    c=PAINT[p]
    for q in (-1,1):
        first=len(parts);part(-q*.92,0,0,1.82,2.55,.07,c)
        for y in (.35,1.95):part(-q*.92,y,.04,1.70,.16,.05,shade(c,.8))
        onto(first,(q*1.84,.04,D/2+.02),q*(104 if s=='Open' else 0))
    part(0,2.68,D/2+.06,1.9,.24,.05,c)


if __name__=='__main__':
    T='outdoor harbour port fishing sea '
    Q,E,B,F='architecture/quay','equipment/harbour','vehicles/boats','landscaping/features'
    four={v:[[0,0,w,1.0,.5]] for v,w in (('Four metres',4),('Two metres',2),('One metre',1),('With tyres',4))};four['Steps to the water']=[[-1.0,0,2.,1.,.5],[1.0,0,2.,1.,.5]]
    asset('quay_wall','Quay wall',Q,T+'quay dock wall edge water granite',quay,variants=('Four metres','With tyres','Two metres','One metre','Steps to the water'),climb='rough',walk_boxes=four)
    asset('quay_corner','Quay corner',Q,T+'quay dock wall corner water granite',corner,variants=('Plain','With a bollard'),climb='rough',walk_boxes=[[0,0,1,1,.5]])
    asset('terrace_wall','Terrace wall',Q,'outdoor village retaining wall terrace hill stone rubble',terrace,variants=('3 m high · four metres','3 m high · two metres','3 m high · one metre','1.5 m high · four metres','1.5 m high · two metres'),climb='rough')
    asset('line_pole','Pole for a line','landscaping/features','outdoor harbour village square pole mast post washing line bunting',pole,climb='easy')
    asset('bollard','Bollard',Q,T+'quay mooring post rope',bollard,variants=('Plain','With a rope'),climb='rough')
    asset('quay_crane','Quay crane',Q,T+'crane hoist jib hook lift winch swing',lift,variants=('Green','Red'),states=('Hook up','Hook down'),climb='rough',walk_boxes=[[0,0,1.8,1.8,3.]])
    asset('harbour_light','Harbour light',Q,T+'lighthouse beacon light tower',beacon,variants=('Red bands','Green bands'),climb='rough')
    asset('fishing_boat','Fishing boat',B,T+'boat trawler mast rigging afloat',fishing,variants=tuple(BOATS),texture=encoded(names()),climb='easy')
    asset('rowing_boat','Rowing boat',B,T+'boat dinghy oars afloat',rowing,variants=tuple(ROWING),states=('Afloat','Upside down on trestles'),climb='easy')
    asset('fish_boxes','Fish boxes',E,T+'crate box fish ice market food',boxes,variants=('A stack','A long row','Empty'),climb='rough')
    asset('fishing_net','Fishing net',E,T+'net heap floats',nets,variants=('In a heap','Two heaps'),climb='rough')
    asset('net_rack','Nets hung up to dry',E,T+'net rack dry climb',rack,texture=rack_art(),climb='easy',walk_boxes=[[0,0,3.8,.2,2.2]])
    asset('barrel','Barrel',E,'outdoor harbour keg cask barrel wood herring',barrel,variants=('Standing','On its side','Stacked','Full of herring'),climb='rough')
    asset('lobster_pots','Lobster pots',E,T+'lobster crab pot trap creel',pots,variants=('One','Two','A pile'),climb='easy')
    asset('buoys','Buoys',E,T+'buoy float marker',buoys,climb='rough')
    asset('rope_coil','Coil of rope',E,T+'rope coil',coil,climb='easy')
    asset('old_anchor','Old anchor',E,T+'anchor iron',anchor,climb='rough')
    asset('hand_cart','Hand cart',E,'outdoor harbour market cart barrow wheels fish fruit',cart,variants=('Fish','Fruit','Empty'),climb='rough')
    M='equipment/retail'
    asset('market_stall','Market stall',M,'outdoor market stall shop awning food fish fruit vegetables bread cheese pots flowers bounce',stall,variants=tuple(GOODS),states=('Open','Packed up'),climb='rough',
          walk_boxes=[[0,.02,WIDE,1.2,.95]]+[[x*1.2,z*.62,.08,.08,2.0] for x in (-1,1) for z in (-1,1)])
    asset('market_hall','Covered market','architecture/houses','outdoor market hall roof shelter beams iron',hall,variants=('Green ironwork','Timber'),climb='rough',
          walk_boxes=[[-4.75+i*2.375,q*3.45,.42,.42,3.] for i in range(5) for q in (-1,1)])
    asset('street_line','Line across a street',F,'outdoor harbour village street washing line laundry bunting lantern rope flags party',across,
          variants=tuple('%s · %d m'%(k,l) for k in KINDS for l in LONG),texture={'Washing · %d m'%l+'|Default':art.encode(GARMENTS[0],96) for l in LONG},climb='rough')
    asset('roof_plank','Plank between roofs',F,'outdoor plank board bridge gangway roof scaffold',plank,variants=('Three metres','Four metres'),climb='rough')
    asset('tv_aerial','Television aerial',F,'outdoor roof aerial antenna television',aerial,variants=('One','Two'),climb='rough')
    asset('water_tank','Solar water tank',F,'outdoor roof water tank solar panel hot',tank,climb='rough')
    asset('harbour_lamp','Street lamp',F,'outdoor harbour village street lamp lantern light',lamp,variants=('On a post','On a wall'),climb='rough')
    asset('bell_tower','Bell tower','architecture/houses','outdoor village church tower bell clock belfry',tower,variants=('White','Stone'),climb='rough')
    asset('chapel','Chapel','architecture/houses','outdoor village church chapel',chapel,variants=('White','Stone'),climb='rough')
    walls=[[-2.64,0,.12,7.2,3.],[2.64,0,.12,7.2,3.],[0,-3.54,5.2,.12,3.],[-2.18,3.54,.8,.12,3.],[2.18,3.54,.8,.12,3.]]
    asset('boat_shed','Boat shed','architecture/houses',T+'shed boathouse timber doors beams',shed,variants=('Tarred','Blue'),states=('Open','Shut'),climb='rough',walk_boxes=walls)
