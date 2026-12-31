"""What makes a harbour look lived in: somewhere to get fried fish, signs over the doors, notices,
a fisherman in bronze, a cannon nobody has fired for years, and what the gulls have done to the chimney.

The ground is y=0 and the front is +Z. The words at the end of a part's row are explained in harbour.py.
"""
import io
import base64
import json
import math
import random
from PIL import Image, ImageDraw
from kit_recipe import asset, part, parts, place, root, stem, thumbnail, turned, walling
from harbour_houses import CREAM,DARK,IRON,WOOD,GREY,STONE,BRASS,STRIPES,PAINT,SLATE,onto,shade,canvas,loose,pitched
from harbour import ROPE,RUST,LEAD,GRANITE,bar,line,lying,fish,encoded
from signs import plain,script

TEAL,RED,NAVY,GOLD,BRONZE,CHALK='2f7f86','c8483c','22335f','d9ac3f','5f7a63','f2ecdc'
def ball(x,y,z,w,h,d,c,yaw=0):part(x,y-h/2,z,w,h,d,c,'ball',yaw)
def pad(x,y,z,w,h,d,c,yaw=0):part(x,y,z,w,h,d,c,'padded',yaw)
def disc(x,y,z,d,h,c):part(x,y,z,d,h,d,c,'round')
def board(x,y,z,w,h,yaw=0):part(x,y,z,w,h,.002,'ffffff','print',yaw)


# ------------------------------------------------------------------ fried fish
W,TOP=2.6,1.0
def fryer_art():
    im=Image.new('RGB',(1100,300),'#1f3a5c');d=ImageDraw.Draw(im)
    d.rounded_rectangle((12,12,1087,287),20,outline='#f2ecdc',width=6)
    d.text((380,104),'The Golden Plaice',font=script(78),fill='#f7d27a',anchor='mm')
    d.text((380,222),'FRIED FISH  ·  WHILE IT LASTS',font=plain(38),fill='#f2ecdc',anchor='mm')
    d.line((752,46,752,254),fill='#f2ecdc',width=4)
    for i,t in enumerate(('FISH','CHIPS','SARDINES','NO REFUNDS')):d.text((782,66+i*56),t,font=plain(34),fill='#f2ecdc',anchor='lm')
    return im
def fillet(x,y,z,yaw=0,c='d99a3e'):
    first=len(parts);pad(0,0,0,.21,.045,.085,c);pad(.09,.004,0,.09,.034,.062,shade(c,1.08));pad(-.06,.010,.01,.10,.040,.060,shade(c,1.05));onto(first,(x,y,z),yaw)
def chips(x,y,z,n,spread=.08,seed=3):
    r=random.Random(seed)
    for i in range(n):pad(x+r.uniform(-spread,spread),y+.010*(i%4),z+r.uniform(-spread,spread)*.8,.075,.013,.013,('f5c044','efb133','ffd163')[i%3],r.uniform(0,180))
def fryer(v,s):
    a,b={'Blue stripe':('2f5d8a',CREAM),'Red stripe':(RED,CREAM)}[v]
    bar(0,0,0,W,.09,.62,DARK);bar(0,.09,-.05,W-.06,.84,.52,shade(a,.9))
    for i in range(13):bar((i-6)*W/13,.10,.225,W/13-.01,.80,.03,a if i%2 else b)
    pad(0,.93,-.02,W+.08,.06,.74,'cfd4d6');bar(0,.40,-.32,W-.12,.025,.12,WOOD)
    for x in (-W/2+.05,W/2-.05):
        for z,h in ((.26,2.16),(-.30,2.42)):stem((x,TOP-.05,z),(x,h,z),.024,CREAM)
    n=13;long=1.36
    for i in range(n):
        x=-W/2-.10+(W+.20)*(i+.5)/n;c=a if i%2==0 else b
        canvas(x,2.27,.10,(W+.20)/n+.001,.024,long,c,14);loose(x,1.98,.76,(W+.20)/n+.001,.16,.014,c)
    bar(0,1.52,-.02,1.62,.44,.03,'8a6a45');board(0,1.525,-.003,1.58,.43)
    for x in (-.7,.7):stem((x,1.95,-.02),(x,2.28,-.08),.008,IRON)
    # Two fryers with the fat in, and baskets.
    for x in (-.95,-.45):
        pad(x,TOP-.01,-.05,.44,.16,.46,'b9c0c3');bar(x,TOP+.145,-.05,.34,.012,.36,'c9962f')
        bar(x,TOP+.15,-.02,.22,.05,.24,'8f989c');chips(x,TOP+.17,-.02,16,.09,int(x*10)+20);stem((x,TOP+.20,.10),(x+.02,TOP+.34,.34),.009,IRON);pad(x+.02,TOP+.33,.33,.03,.03,.10,DARK)
        lying(x,TOP+.06,.185,.10,.035,RED)
    # What is ready, behind glass, under a lamp.
    pad(.34,TOP-.01,.04,.92,.05,.46,'cfd4d6')
    for i in range(4):fillet(.02+i*.17,TOP+.04,.08+.03*(i%2),70+i*9)
    chips(.60,TOP+.04,-.06,26,.15,9)
    for x in (-.10,.78):stem((x,TOP,.26),(x,TOP+.27,.26),.008,BRASS)
    bar(.34,TOP+.27,.14,.92,.010,.28,'9cbfc1');bar(.34,TOP+.03,.268,.90,.235,.008,'9cbfc1')
    # Newspaper to wrap it in, salt, vinegar and a jar of eggs.
    for i in range(6):pad(1.02,TOP+.03+i*.012,-.04,.32,.012,.24,('e6dcc2','ded3b6')[i%2],i*3-8)
    for i in range(5):bar(1.02,TOP+.102,-.12+i*.04,.25,.002,.006,'6b655a',-3)
    for x,c in ((.98,'5a3a22'),(1.08,'f4f1e6'),(1.18,'c8483c')):disc(x,TOP+.03,.20,.05,.12,c);disc(x,TOP+.15,.20,.03,.03,DARK)
    disc(-.18,TOP+.03,.12,.13,.17,'cfe0d6');disc(-.18,TOP+.20,.12,.10,.025,RED)
    for i in range(5):ball(-.18+.03*math.cos(i*2.5),TOP+.06+.025*i,.12+.03*math.sin(i*2.5),.045,.05,.045,'f4efe0')


# ------------------------------------------------------------------ over the door
SIGNS={'Fish':(NAVY,CREAM),'Anchor':('2f5a4a',GOLD),'Loaf':('8a3b2a','e9b765'),'Boot':('5a3a22',GOLD),'Ship':(TEAL,CREAM),'Mermaid':('23305a','8fd0b4'),'Barrel':('3f6b4a','c9955a'),'Key':('4a3a5c',GOLD)}
def sign(v,s):
    """Cut out of iron, for people who could not read, and for people on holiday, who do not."""
    c,m=SIGNS[v];y=2.74
    bar(0,y-.10,.02,.08,.40,.04,IRON);bar(0,y+.13,.48,.035,.035,.94,IRON)
    stem((0,y-.05,.03),(0,y+.13,.46),.012,IRON);ball(0,y+.165,.95,.07,.07,.07,GOLD)
    for z in (.26,.74):stem((0,y+.13,z),(0,y+.02,z),.008,IRON)
    f=len(parts)
    pad(0,-.60,0,.66,.60,.045,c);pad(0,-.575,0,.60,.55,.052,shade(c,1.18))
    for q in (1,-1):
        g=len(parts)
        if v=='Fish':
            ball(-.05,-.29,0,.38,.19,.024,m);ball(-.13,-.27,.014,.03,.03,.012,DARK)
            for k in (-1,1):f2=len(parts);pad(.045,-.035,0,.12,.07,.018,m);place(f2,(.13,-.29,0),turned(0,0,k*38))
            for i in range(3):bar(-.02+.05*i,-.33,.011,.010,.08,.004,shade(m,.7))
        elif v=='Anchor':
            bar(0,-.50,0,.035,.34,.02,m);bar(0,-.23,0,.18,.03,.02,m);disc(0,-.16,0,.001,.001,m);ball(0,-.135,0,.08,.08,.02,m)
            pts=[(.17*math.sin(t),-.33-.17*math.cos(t)) for t in [math.radians(-75+i*25) for i in range(7)]]
            for a,b in zip(pts,pts[1:]):stem((a[0],a[1],0),(b[0],b[1],0),.017,m)
        elif v=='Loaf':
            pad(0,-.44,0,.40,.20,.03,m);pad(0,-.33,0,.36,.13,.03,shade(m,1.1))
            for i in range(4):bar(-.12+.08*i,-.32,.014,.012,.10,.006,shade(m,.72),0)
        elif v=='Boot':pad(-.04,-.40,0,.14,.30,.025,m);pad(.05,-.52,0,.30,.13,.025,m);bar(-.06,-.545,0,.12,.03,.026,shade(m,.7))
        elif v=='Ship':
            pad(0,-.51,0,.42,.10,.025,'8a5a33');bar(0,-.42,0,.014,.36,.02,'5a3a22')
            for i,(w,h) in enumerate(((.30,.13),(.24,.10),(.15,.07))):pad(.01,-.39+.13*i-.008*i*i,.002,w,h,.022,m)
        elif v=='Mermaid':
            for i in range(7):ball(.02+.055*math.sin(i*.75),-.25-.045*i,0,.105-.011*i,.075,.02,m)
            for k in (-1,1):pad(.045+k*.055,-.585,0,.10,.045,.018,m,0)
            ball(0,-.175,0,.075,.085,.022,'e8b48c');pad(-.035,-.25,-.002,.07,.14,.018,'c8743c')
        elif v=='Barrel':
            pad(0,-.51,0,.27,.40,.03,m)
            for yy in (-.46,-.33,-.19):bar(0,yy,.002,.29,.025,.03,IRON)
        else:
            for i in range(12):a,b=i*math.tau/12,(i+1)*math.tau/12;stem((.075*math.cos(a),-.20+.075*math.sin(a),0),(.075*math.cos(b),-.20+.075*math.sin(b),0),.017,m)
            bar(0,-.54,0,.035,.27,.02,m);bar(.05,-.53,0,.08,.035,.02,m);bar(.045,-.46,0,.07,.03,.02,m)
        place(g,(0,0,.030*q),turned(0,0 if q>0 else 180))
    place(f,(0,y+.02,.50),turned(0,90))


# ------------------------------------------------------------------ paper
POSTERS=[('REGATTA','Saturday, if it blows','#2f7f98','#f6ead0'),("CAPTAIN'S BALL",'Dress: more','#22335f','#f0c65a'),('LOST','One parrot. Knows my name.','#f3e6c4','#8a2f2a'),('TIDES','In. Out. In.','#f6f1e2','#22335f'),
         ('FOUND','One leg. Wooden. Apply within.','#e0ae3f','#3a2414'),('CHOIR','Men wanted. Any.','#8a3b2a','#f6ead0')]
def notices():
    im=Image.new('RGB',(900,560),'#9a7446');d=ImageDraw.Draw(im);r=random.Random(4)
    for _ in range(900):x,y=r.randrange(900),r.randrange(560);d.point((x,y),fill=r.choice(('#86633a','#ad8452')))
    for i,(a,b,c,k) in enumerate(POSTERS):
        w,h=(250,330) if i%2==0 else (235,300);pic=Image.new('RGBA',(w,h),c);q=ImageDraw.Draw(pic);q.rectangle((8,8,w-9,h-9),outline=k,width=3)
        size=46
        while plain(size).getlength(a)>w-34:size-=2
        q.text((w/2,54),a,font=plain(size),fill=k,anchor='mm')
        words=b.split();lines=['']
        for t in words:
            if plain(24).getlength(lines[-1]+' '+t)>w-40:lines.append(t)
            else:lines[-1]=(lines[-1]+' '+t).strip()
        for j,t in enumerate(lines):q.text((w/2,h-26-28*(len(lines)-1-j)),t,font=plain(24),fill=k,anchor='mm')
        cx,cy=w/2,h*.50
        if i==0:q.polygon([(cx-8,cy-62),(cx-8,cy+34),(cx-66,cy+34)],fill=k);q.polygon([(cx+4,cy-48),(cx+4,cy+34),(cx+52,cy+34)],fill='#e0ae3f');q.polygon([(cx-76,cy+42),(cx+70,cy+42),(cx+44,cy+66),(cx-52,cy+66)],fill='#8a3b2a')
        elif i==1:q.pieslice((cx-70,cy-50,cx+70,cy+70),180,360,fill=k);q.rectangle((cx-78,cy+8,cx+78,cy+26),fill='#c8483c');q.ellipse((cx-16,cy-22,cx+16,cy+10),fill='#22335f')
        elif i==2:q.ellipse((cx-34,cy-52,cx+30,cy+52),fill='#3f8f5a');q.ellipse((cx-26,cy-72,cx+18,cy-26),fill='#c8483c');q.polygon([(cx+14,cy-56),(cx+36,cy-44),(cx+12,cy-36)],fill='#e0ae3f');q.polygon([(cx-10,cy+40),(cx+6,cy+90),(cx-24,cy+86)],fill='#2f7f98')
        elif i==3:
            for j in range(3):q.line([(x,int(cy-30+j*34+12*math.sin(x/16+j))) for x in range(26,w-26,4)],fill='#2f7f98',width=7)
        elif i==4:q.polygon([(cx-22,cy-60),(cx+22,cy-60),(cx+9,cy+44),(cx-9,cy+44)],fill='#7a4a26');q.ellipse((cx-14,cy+36,cx+14,cy+56),fill='#2a2a2e')
        else:
            for j in range(3):q.ellipse((cx-70+j*50,cy-34,cx-30+j*50,cy+10),fill=k);q.ellipse((cx-60+j*50,cy-16,cx-40+j*50,cy+4),fill='#8a3b2a');q.rectangle((cx-74+j*50,cy+12,cx-26+j*50,cy+56),fill=k)
        pic=pic.rotate(r.uniform(-5,5),expand=True,resample=Image.BICUBIC);x,y=28+(i%3)*288,(6 if i<3 else 268)+r.randrange(-4,8)
        im.paste(pic,(x,min(y,560-pic.height)),pic);d=ImageDraw.Draw(im);d.ellipse((x+pic.width/2-7,min(y,560-pic.height)+12,x+pic.width/2+7,min(y,560-pic.height)+26),fill='#c8483c')
    return im
def noticeboard(v,s):
    for q in (-1,1):bar(q*.86,0,0,.10,2.05,.10,'6b4a30');bar(q*.86,0,0,.22,.10,.34,'5a3d27')
    bar(0,.78,0,1.80,1.12,.07,'5a3d27');board(0,.815,.037,1.70,1.05)
    pitched(1.95,.42,2.02,28,.10,SLATE,None,thick=.05)
def chalk():
    im=Image.new('RGB',(420,620),'#2b3532');d=ImageDraw.Draw(im)
    d.text((210,72),'Today',font=script(76),fill='#f2ecdc',anchor='mm')
    for i,(a,b) in enumerate((('Fish','4'),('Other fish','5'),('Soup (fish)','3'),('Not fish','9'))):
        d.text((40,186+i*78),a,font=plain(38),fill='#f2ecdc',anchor='lm');d.text((380,186+i*78),b,font=plain(38),fill='#f7d27a',anchor='rm')
    d.text((210,540),'Ask about the fish',font=script(38),fill='#8fd0cb',anchor='mm');d.line((60,580,360,574),fill='#c9d2cc',width=3)
    return im
def cafe_board(v,s):
    for q in (1,-1):
        f=len(parts);bar(0,0,0,.62,.98,.035,'8a5a33');bar(0,.10,.012*1,.54,.82,.014,'2b3532')
        if q==1:board(0,.105,.0205,.53,.80)
        place(f,(0,0,.20*q),turned(-12 if q==1 else 12,0) if q==1 else [[-1,0,0],[0,math.cos(math.radians(12)),math.sin(math.radians(12))],[0,math.sin(math.radians(12)),-math.cos(math.radians(12))]])


# ------------------------------------------------------------------ on the quay
def ring(v,s):
    """On its post, for next time."""
    bar(0,0,0,.11,1.85,.11,CREAM);bar(0,0,0,.30,.08,.30,GREY);bar(0,1.72,.0,.62,.12,.09,RED);n=24
    for i in range(n):
        a,b=i*math.tau/n,(i+1)*math.tau/n
        stem((.27*math.cos(a),1.30+.27*math.sin(a),.12),(.27*math.cos(b),1.30+.27*math.sin(b),.12),.060,RED if (i//3)%2 else 'f4f1e6')
    for i in range(10):a,b=i*math.tau/10,(i+1)*math.tau/10;line((.345*math.cos(a),1.30+.345*math.sin(a),.12),(.345*math.cos(b),1.30+.345*math.sin(b),.12),.008)
    for i in range(3):lying(0,.72+.05*i,.08,.24,.05,ROPE)

def drying(v,s):
    """Split, salted, and pegged out in the sun. Every cat for a mile knows about it."""
    for q in (-1,1):
        stem((q*1.15,0,.30),(q*1.10,1.72,0),.028,'8d7a5c');stem((q*1.15,0,-.30),(q*1.10,1.72,0),.028,'8d7a5c')
    for y,z in ((1.68,0),(1.18,.095),(1.18,-.095)):line((-1.12,y,z),(1.12,y,z),.012)
    r=random.Random(5)
    for y,z,n in ((1.68,0,8),(1.18,.095,7),(1.18,-.095,7)):
        for i in range(n):
            x=-.95+1.9*(i+.5)/n;k=r.uniform(.85,1.1);c=r.choice(('b9a27c','a9b0ac','c2a888'))
            w=r.uniform(-14,14);loose(x,y-.40*k,z,.125*k,.34*k,.030,c,w,shape='ball');loose(x,y-.085,z,.10*k,.08,.018,shade(c,.86),w,180,shape='cone');loose(x,y-.33*k,z+.012,.035,.20*k,.022,shade(c,1.12),w,shape='ball')
    if v=='Octopus':
        for i in range(3):
            x=(i-1)*.72
            loose(x,1.40,.03,.17,.26,.13,'9a5a5c',shape='ball')
            for k in range(7):t=(k-3)*.055;loose(x+t*1.2,1.02+.05*(k%2),.03+.02*((k*3)%3-1),.030,.42,.030,('9a5a5c','a96a68')[k%2],0,(k-3)*-5)

def statue(v,s):
    """The Unknown Fisherman. Nobody will say how big the fish was."""
    walling(0,0,0,1.35,.30,1.35,GRANITE);walling(0,.30,0,1.0,.95,1.0,GRANITE);bar(0,1.25,0,1.14,.10,1.14,STONE)
    pad(0,.62,.505,.56,.30,.02,'b98f4a');bar(0,.80,.517,.40,.022,.006,'6b4f24');bar(0,.73,.517,.30,.018,.006,'6b4f24')
    c=BRONZE;y=1.35
    def loft(x,z,rows):parts.append(['loft',c,x,y,z,1,1,1,0,.45,0,0,dict(rows=[[*r[:5],r[5] if len(r)>5 else c] for r in rows],n=22,exact=True)])
    dark=shade(c,.86)
    for q in (-1,1):
        loft(q*.13,.02+.05*(q>0),[[0,0,.05,.085,.17,dark],[.05,0,.05,.085,.17,dark],[.12,0,.0,.082,.105,dark],[.13,0,0,.092,.10],[.40,0,0,.098,.105],[.72,0,-.02,.115,.13],[.73,0,-.02,.01,.01]])
    loft(0,0,[[.46,0,0,.285,.215,dark],[.47,0,0,.300,.225],[.75,0,0,.255,.190],[1.02,0,0,.265,.185],[1.22,0,0,.285,.175],[1.33,0,0,.22,.145],[1.38,0,0,.115,.105],[1.47,0,0,.105,.10],[1.48,0,0,.01,.01]])
    for i in range(4):ball(0,y+.60+.19*i,.215-.012*i,.04,.04,.03,dark)
    loft(0,.02,[[1.38,0,0,.06,.06],[1.42,0,.01,.115,.125],[1.52,0,0,.135,.150],[1.63,0,0,.130,.145],[1.70,0,0,.07,.08],[1.72,0,0,.01,.01]])
    ball(0,y+1.42,.12,.21,.17,.13,shade(c,.9));ball(0,y+1.535,.175,.045,.06,.06,c)
    for q in (-1,1):ball(q*.055,y+1.565,.150,.03,.025,.02,dark)
    loft(0,-.01,[[1.575,0,-.03,.14,.15,dark],[1.555,0,-.06,.235,.285,dark],[1.575,0,-.06,.235,.285,dark],[1.60,0,-.02,.145,.16,dark],[1.70,0,-.01,.125,.135,dark],[1.755,0,-.01,.07,.08,dark],[1.765,0,-.01,.01,.01,dark]])
    # Arms wide, to show you.
    for q in (-1,1):
        stem((q*.23,y+1.26,0),(q*.52,y+1.02,.14),.085,c);stem((q*.52,y+1.02,.14),(q*.80,y+1.16,.34),.070,c);pad(q*.83,y+1.12,.38,.07,.17,.15,c)
    if v=='With a gull':
        ball(.02,y+1.83,.0,.14,.13,.27,'f4f4f0');ball(.02,y+1.93,.13,.10,.10,.11,'f4f4f0');part(.02,y+1.885,.20,.025,.025,.09,'e8a13a','padded')
        for q in (-1,1):pad(.02+q*.06,y+1.79,-.05,.035,.09,.28,'9aa4ab')
        for i in range(4):ball(-.02+.05*i,y+1.70-.06*i,.10+.02*i,.05,.07,.03,'f4f4f0')

def cannon(v,s):
    """Last fired at a customs boat. Missed."""
    first=len(parts);rows=[[0,0,0,.05,.05,IRON],[.05,0,0,.17,.17,IRON],[.12,0,0,.19,.19,IRON],[.22,0,0,.175,.175,IRON],[.24,0,0,.19,.19,IRON],[.28,0,0,.17,.17,IRON],[1.0,0,0,.135,.135,IRON],[1.02,0,0,.15,.15,IRON],[1.07,0,0,.13,.13,IRON],[1.48,0,0,.115,.115,IRON],[1.52,0,0,.15,.15,IRON],[1.60,0,0,.14,.14,IRON],[1.602,0,0,.075,.075,'121416'],[1.45,0,0,.07,.07,'121416']]
    parts.append(['loft',IRON,0,0,0,1,1,1,0,.5,0,0,dict(rows=rows,n=22,exact=True)]);ball(0,-.03,0,.12,.12,.12,IRON);place(first,(0,.62,-.62),turned(82))
    for q in (-1,1):
        bar(q*.24,.18,-.10,.10,.34,1.15,'6b4a30');bar(q*.24,.50,.12,.10,.14,.55,'6b4a30')
        for z,r in ((.32,.21),(-.50,.17)):parts.append(['round','5a3d27',q*.34,r-.045,z,2*r,.09,2*r,0,.8,0,90]);parts.append(['round',IRON,q*.392,r-.01,z,.09,.03,.09,0,.6,0,90])
    bar(0,.30,-.30,.42,.09,.12,'6b4a30');bar(0,.30,.30,.42,.09,.12,'6b4a30')
    for i in range(3):ball((i-1)*.19,.095,.95,.19,.19,.19,IRON)
    ball(-.095,.255,.95,.19,.19,.19,IRON);ball(.095,.255,.95,.19,.19,.19,IRON);ball(0,.415,.95,.19,.19,.19,IRON)

def bucket(v,s):
    c={'Crabs':'d9a53c','Bait':'3f7fa0'}[v];rows=[[0,0,0,.10,.10,c],[.24,0,0,.145,.145,c],[.25,0,0,.155,.155,c],[.265,0,0,.150,.150,c],[.262,0,0,.130,.130,shade(c,.7)],[.18,0,0,.12,.12,'3f5a62'],[.181,0,0,.001,.001,'3f5a62']]
    parts.append(['loft',c,0,0,0,1,1,1,0,.6,0,0,dict(rows=rows,n=22,exact=True)])
    pts=[(.15*math.cos(t),.25-.12*math.sin(t),.15*0+.10*math.sin(t)) for t in [math.pi*i/8 for i in range(9)]]
    for a,b in zip(pts,pts[1:]):stem(a,b,.005,IRON)
    if v=='Crabs':
        for x,y,z,yaw in ((-.03,.22,.02,20),(.05,.235,-.04,140),(.26,.03,.16,200)):
            f=len(parts);ball(0,0,0,.10,.045,.075,'c9442e')
            for q in (-1,1):
                ball(q*.065,.012,.045,.045,.03,.035,'d9583a')
                for k in range(3):stem((q*.04,0,-.01-.018*k),(q*.085,-.018,-.02-.024*k),.005,'b03a26')
                ball(q*.018,.028,.030,.010,.018,.010,'20303a')
            onto(f,(x,y,z),yaw)
    else:
        for i in range(5):fish(.03*math.cos(i*2),.20+.01*i,.03*math.sin(i*2),i*70,('9fb0b5','8fa3b0')[i%2],.17)
    disc(.30,0,-.14,.16,.05,WOOD);line((.30,.05,-.14),(.12,.24,-.05),.004)

def tins(v,s):
    """Olive oil, then geraniums."""
    r=random.Random(3)
    spots=[(-.36,0,.0),(0,0,.05),(.36,0,-.02)] if v=='Three' else [(0,0,0)] if v=='One' else [(-.80,0,0),(-.42,0,.04),(0,0,0),(.40,0,.05),(.78,0,-.02)]
    for i,(x,y,z) in enumerate(spots):
        c=('c9a23c','3f7f5a','c8483c','2f6f9f','c9a23c')[i%5];h=(.34,.28,.38,.30,.34)[i%5]
        pad(x,0,z,.24,h,.24,c);bar(x,h*.35,z+.122,.15,h*.38,.004,CREAM);ball(x,h*.55,z+.126,.06,.09,.004,'5f7a35');bar(x,h-.01,z,.21,.012,.21,'4a3524')
        for k in range(7):a=k*2.4;ball(x+.09*math.cos(a),h+.09+.05*(k%3),z+.09*math.sin(a),.17,.13,.16,('4d7d45','5d8f4f','3f6b38')[k%3])
        for k in range(8):a=k*2.4+1;ball(x+.12*math.cos(a),h+.17+.045*(k%3),z+.12*math.sin(a),.07,.055,.07,('dc4a5c','e86a4a','f3e8dc','e89ab0')[(i+k//5)%4])

def vane(v,s):
    """Which way it is blowing, and which way it blew."""
    stem((0,0,0),(0,1.30,0),.022,IRON);disc(0,0,0,.24,.06,IRON);ball(0,.62,0,.10,.10,.10,GOLD)
    for i in range(4):a=i*math.pi/2;stem((0,.74,0),(.36*math.cos(a),.74,.36*math.sin(a)),.012,IRON);pad(.40*math.cos(a),.68,.40*math.sin(a),.09,.12,.02,GOLD,0 if i%2 else 90)
    f=len(parts)
    if v=='Ship':
        pad(0,0,0,.62,.10,.03,GOLD);pad(.30,.05,0,.18,.05,.026,GOLD);bar(0,.08,0,.018,.44,.02,GOLD)
        for i,(w,h) in enumerate(((.34,.14),(.27,.11),(.17,.08))):pad(.01,.12+.145*i-.01*i*i,0,w,h,.024,shade(GOLD,1.08))
    else:
        pad(-.02,.04,0,.52,.16,.03,GOLD);pad(.30,.02,0,.14,.20,.026,GOLD);ball(-.18,.14,0,.03,.03,.036,DARK)
    place(f,(0,1.28,0),turned(0,24))

def nest(v,s):
    """Sticks, rope, half a flip-flop. This is where they come from."""
    y=0.
    if v=='On a chimney':
        walling(0,0,0,.62,1.25,.52,'Running-bond brick');bar(0,1.25,0,.74,.09,.64,STONE);y=1.34
        part(.18,y,.14,.17,.26,.17,'b9643f','round')
    r=random.Random(8);cx=-.06 if y else 0
    for i in range(46):
        a=i*2.399;q=.24+.05*r.random();t=a+1.35+r.uniform(-.3,.3);h=y+.02+.16*(i/46);k=r.uniform(.12,.20)
        p=(cx+q*math.cos(a),h,q*math.sin(a));stem((p[0]-k*math.cos(t),h-.01,p[2]-k*math.sin(t)),(p[0]+k*math.cos(t),h+r.uniform(-.01,.03),p[2]+k*math.sin(t)),.009,r.choice(('8d7a5c','6f5a3e','a08a62','7a6a52')))
    disc(cx,y+.01,0,.44,.07,'8a7450')
    for x,z in ((-.05,.02),(.05,.04),(.0,-.06)):ball(cx+x,y+.11,z,.075,.085,.095,'c9c2a0')
    line((cx+.2,y+.12,.12),(cx+.33,y-.20,.20),.010);pad(cx-.20,y+.12,.12,.07,.02,.16,'e86a4a',40)
    for i in range(3):ball(cx+.18-.05*i,y+.03-.15*i,.27 if y else .30,.06,.12 if y else .02,.03,'f1f0ea')

def post(v,s):
    """Three old piles and a rope. It comes with a pelican."""
    for i,(x,z,h,t) in enumerate(((0,0,1.35,0),(.27,.12,1.05,4),(-.18,.24,.92,-5))):
        f=len(parts);part(0,-2.2,0,.26-.02*i,2.2+h,.26-.02*i,('6b5642','5d4a38','76604a')[i],'round');part(0,h,0,.27-.02*i,.05,.27-.02*i,'8d7a62','round');part(0,-1.4,0,.275-.02*i,1.25,.275-.02*i,'3f4a3a','round');place(f,(x,0,z),turned(t,0,-t))
    for k in range(4):
        n=12;y=.55+.045*k
        for i in range(n):a,b=i*math.tau/n,(i+1)*math.tau/n;line((.04+.30*math.cos(a),y,.10+.27*math.sin(a)),(.04+.30*math.cos(b),y,.10+.27*math.sin(b)),.022)
    disc(0,1.395,0,.17,.012,'f1f0ea');ball(.10,1.30,.09,.05,.16,.03,'f1f0ea')

def scales(v,s):
    """Honest, within reason."""
    stem((0,0,0),(0,2.05,0),.035,IRON);bar(0,0,0,.50,.06,.50,IRON);stem((0,2.02,0),(.55,2.02,0),.025,IRON);stem((0,1.70,0),(.35,2.02,0),.016,IRON)
    stem((.50,2.02,0),(.50,1.86,0),.010,IRON);parts.append(['round','f4f1e6',.50,1.62,-.03,.30,.06,.30,0,.6,90]);parts.append(['round',RED,.50,1.62,-.035,.33,.04,.33,0,.6,90])
    for i in range(8):a=i*math.tau/8;part(.50+.115*math.sin(a),1.615+.115*math.cos(a),.034,.012,.012,.004,DARK)
    stem((.50,1.62,.036),(.56,1.70,.036),.005,RED)
    for i in range(3):a=i*math.tau/3;stem((.50,1.46,0),(.50+.22*math.cos(a),1.12,.22*math.sin(a)),.005,IRON)
    disc(.50,1.09,0,.48,.035,'c9ced1')
    for i in range(3):fish(.44+.05*i,1.125+.02*i,-.05+.05*i,20+i*40,('9fb0b5','c98d7a','8fa3b0')[i],.26)


# --- On a plate -------------------------------------------------------------
PLATES=('Fried fish in paper','Grilled sardines')
def plate_of(v):
    y=.022
    if v=='Fried fish in paper':
        for i in range(2):pad(0,y+.004*i,0,.25,.004,.20,('e6dcc2','ded3b6')[i],12+30*i)
        fillet(-.01,y+.010,-.03,18);chips(.02,y+.010,.055,14,.055,5);pad(-.085,y+.01,.05,.045,.030,.025,'f2d94a',30)
    else:
        for i in range(4):f=len(parts);ball(0,.014,0,.150,.026,.034,('7f8f92','8c9a9a')[i%2]);ball(0,.020,0,.11,.018,.020,'a9824a');pad(.085,.006,0,.04,.008,.036,'6c7b80');place(f,(0,y+.004,-.062+.036*i),turned(0,8*(-1)**i))
        pad(.085,y+.01,.03,.045,.030,.025,'f2d94a',50)
        for i in range(5):part(-.07+.03*i,y+.045,-.03+.02*(i%3),.02,.008,.02,'4f9a45','crown')


def walking_lantern(v,s):
    """For an evening walk with everybody else's. Held by the bottom of the stick."""
    stem((0,-.12,0),(0,.92,0),.011,'c9a96a')
    for i in range(4):part(0,.08+i*.21,0,.030,.012,.030,'a88746','round')
    y=.98
    if v=='Moon':
        part(0,y-.14,0,.30,.28,.30,'ffe9b0','bulb')
        for k in (-.12,.12):part(0,y+k-.012,0,.17,.026,.17,'8a6a3c','round')
        for k in (-.06,0,.06):part(0,y+k,0,.302-abs(k)*.35,.004,.302-abs(k)*.35,'d9b56a','round')
    elif v=='Fish':
        part(0,y-.10,0,.13,.20,.40,'ff9d5c','bulb');part(0,y-.085,-.235,.030,.17,.13,'ffcf7a','bulb');part(0,y+.075,.01,.022,.08,.18,'ffcf7a','bulb')
        for q in (-1,1):part(q*.056,y+.015,.115,.030,.036,.036,'fff6e0','ball');part(q*.068,y+.022,.120,.014,.020,.020,'25282a','ball')
    else:
        part(0,y-.095,0,.19,.19,.12,'fff0b8','bulb')
        for i in range(5):
            a=math.radians(90+72*i);first=len(parts);part(0,-.02,0,.105,.17,.075,'ffd35c','cone');place(first,(.075*math.cos(a),y+.075*math.sin(a),0),turned(0,0,72*i))

if __name__=='__main__':
    H='outdoor harbour port fishing sea ';E='equipment/harbour';F='architecture/harbour'
    asset('fish_fryer','Fish fryer','equipment/retail','outdoor harbour beach food counter fish chips fried snack hut stall kitchen',fryer,variants=('Blue stripe','Red stripe'),texture=encoded(fryer_art()),walk_boxes=[[0,0,W,.70,1.05]],climb='rough')
    asset('hanging_sign','Sign over a door',F,H+'sign shop tavern hanging iron',sign,variants=tuple(SIGNS),climb='rough')
    asset('notice_board','Notice board',E,H+'sign board posters notices paper',noticeboard,texture=encoded(notices(),128),climb='rough')
    asset('cafe_board','Board with the menu on it','equipment/retail','outdoor cafe restaurant menu chalk board sign street',cafe_board,texture=encoded(chalk(),32))
    asset('life_ring','Life ring on a post',E,H+'lifebelt safety ring rescue',ring,climb='rough')
    asset('fish_line','Fish hung up to dry',E,H+'fish drying rack line food climb',drying,variants=('Fish','Octopus'),climb='easy',walk_boxes=[[0,0,2.4,.7,1.7]])
    asset('fisherman_statue','The Unknown Fisherman','decor/artwork','outdoor harbour statue bronze monument climb square',statue,variants=('With a gull','Without'),climb='rough',walk_boxes=[[0,0,1.36,1.36,2.6]])
    asset('ship_cannon','Old cannon',E,H+'cannon gun ship iron history',cannon,climb='rough')
    asset('bait_bucket','Bucket of something',E,H+'bucket crab bait fish',bucket,variants=('Crabs','Bait'))
    asset('oil_tins','Geraniums in oil tins','decor/plants','outdoor flowers geraniums plant pots tins village',tins,variants=('One','Three','A row'))
    asset('weather_vane','Weather vane',F,'outdoor roof weather vane wind iron ship fish',vane,variants=('Ship','Fish'),climb='rough')
    asset('gull_nest','Gulls\' nest',F,'outdoor roof nest gull seagull bird chimney sticks',nest,variants=('On a chimney','On a ledge'),climb='rough',home=dict(species='gull'))
    asset('mooring_post','Mooring post, taken',E,H+'post pile mooring pelican bird animal',post,variants=('White','Dalmatian','Brown'),climb='rough',home=dict(species='pelican'))
    asset('fish_scales','Fish scales',E,'outdoor harbour market weighing scales fish hanging',scales,climb='rough')
    path=root/'props/food/plated_meal.kit';kit=json.loads(path.read_text())
    crockery=json.loads((root/'props/dining/dining_plate.kit').read_text())['variants']['Default']['Default']
    for v in PLATES:
        parts.clear();parts.extend(json.loads(json.dumps(crockery)));plate_of(v)
        kit['variants'][v]={'Default':parts.copy()};kit['icons'][v]=thumbnail(parts)
    path.write_text(json.dumps(kit,separators=(',',':'))+'\n')
    asset('walking_lantern','Lantern on a stick','props/personal','evening walk festival harbour light lantern procession outdoor',walking_lantern,variants=('Moon','Fish','Star'),grip=[0,.1,0,0,0,0])
