"""Things in a shopping centre that nobody was meant to go up: cinema speakers and lamps on arms, poles
with pennants, balloons on a mobile, bars, ladders and a soft play. And a proper jeweller's counter.

The distances are for a monkey at a run. Poles in a row go 3.2 m apart. From the top of a speaker to a
lamp is 1.9 m across and 1.1 up, and from the lamp to the next speaker is 3.1 m. Run on its own."""
import math
import random
from PIL import Image,ImageDraw
from kit_recipe import asset,part,parts,place,stem,turned
from harbour_houses import loose,shade
from mall import Sheet,box,drum,ball,bulb,ring,picture,fitted,centred,titan,tilted,extra,BRASS,STEEL,DARK,WHITE,CREAM,PEACH,MINT,LILAC,CORAL,TEAL,LEAF,WOOD,GLASS
from signs import plain,script

def as_(kind,first):
    """What everything since then is made of. See guides/holds.md."""
    for row in parts[first:]:
        while len(row)<12:row.append(.76 if len(row)==9 else 0)
        row[12:]=[kind]
def rope(a,b,c='d9c39a',r=.016):k=len(parts);stem(a,b,r,c);as_('line',k)
def bar(a,b,t,c):
    """Square, so that it is something to hold. a and b are the ends."""
    dx,dy,dz=(q-p for p,q in zip(a,b));long=math.dist(a,b);k=len(parts);box(0,-t/2,0,long,t,t,c)
    place(k,tuple((p+q)/2 for p,q in zip(a,b)),turned(0,math.degrees(math.atan2(-dz,dx)),math.degrees(math.asin(dy/long))))

# ------------------------------------------------------------------ the pictures
def speaker(v,s):
    """On a wall, with its top at 1 m. Plenty of room up there."""
    w=1.2;box(0,0,.30,w,1.0,.54,'2a2326');box(0,0,.30,w+.02,.03,.56,WOOD);box(0,.97,.30,w+.04,.035,.58,WOOD)
    for q in (-1,1):box(q*(w/2-.005),.03,.30,.03,.94,.56,WOOD)
    box(0,.05,.575,w-.08,.90,.02,'15161a')
    for x,y,r in ((-.30,.36,.25),(.30,.36,.25),(0,.77,.10)):
        for a,c,z in ((r*2,'4a4347',.585),(r*1.66,'1d1c20',.592),(r*.6,'6a6165',.60)):k=len(parts);drum(0,0,0,a,.012,c);place(k,(x,y,z),turned(90))
    for q in (-1,1):
        for i in range(4):box(q*(.34),.70+i*.045,.588,.34,.018,.006,'4a4347')
    box(0,.925,.588,.18,.03,.004,BRASS);bulb(.50,.935,.592,.022,'ff6a4a')
    for q in (-1,1):box(q*.42,.18,.015,.09,.62,.03,DARK);box(q*.42,-.10,.14,.05,.12,.26,DARK)
def arm(v,s):
    """A lamp on the end of a pole. 0 is where the pole goes into the wall."""
    k=len(parts);drum(0,0,0,.20,.03,BRASS);drum(0,.03,0,.12,.05,BRASS);place(k,(0,0,0),turned(90))
    bar((0,0,.03),(0,0,1.16),.05,BRASS);ball(0,0,1.18,.09,.09,.09,BRASS)
    for q in (-1,1):stem((0,-.20,.02),(0,-.02,.24),.012,BRASS)
    stem((0,0,1.06),(0,-.12,1.06),.010,BRASS);part(0,-.28,1.06,.19,.17,.19,'f4d9a8','ball');drum(0,-.13,1.06,.10,.03,BRASS);bulb(0,-.19,1.06,.10,'ffb36a')

# ------------------------------------------------------------------ up in the middle
PENNANTS={'Coral':(CORAL,CREAM),'Teal':(TEAL,'ffd27a'),'Lilac':(LILAC,CORAL),'Peach':(PEACH,TEAL)}
def pole(v,s):
    """Out from the edge of something, 1.7 m. 0 is where it goes in."""
    a,b=PENNANTS[v];box(0,-.11,.02,.16,.22,.04,BRASS);bar((0,0,.03),(0,0,1.70),.052,BRASS);ball(0,0,1.73,.10,.10,.10,BRASS);stem((0,-.10,.03),(0,-.02,.30),.014,BRASS)
    for i in range(6):z=.58+i*.17;loose(0,-.10-.30-.05*i,z,.012,.36+.05*i,.165,(a,b)[i%2])
def mobile(v,s):
    """Hangs from the roof by a wire. 0 is the middle of its arms, and they are 4.4 m from tip to tip."""
    C=(('e2725f','fff0d8'),('3d8f93','ffd27a'),('5b3fa8','efc3a9'),('f2c94c','d85a8a'))
    rope((0,.06,0),(0,3.05,0),STEEL,.012);ball(0,.04,0,.22,.22,.22,BRASS)
    for i in range(4):
        a=math.radians(45+90*i);x,z=2.2*math.cos(a),2.2*math.sin(a);bar((.05*math.cos(a),0,.05*math.sin(a)),(x,0,z),.05,BRASS);rope((x*.55,0,z*.55),(0,.75,0),STEEL,.008)
        # A balloon below the end of each, with room in the basket for one.
        c,d=C[i];y=-1.20-.35*(i%2);rope((x,0,z),(x,y+1.0,z),STEEL,.010)
        part(x,y,z,1.05,1.05,1.05,c,'ball')
        for j in range(4):k=len(parts);part(0,0,0,1.07,1.07,.22,d,'ball');place(k,(x,y,z),turned(0,45*j))
        drum(x,y-.10,z,.34,.16,c)
        for q in range(4):b=math.radians(45+90*q);rope((x+.20*math.cos(b),y-.02,z+.20*math.sin(b)),(x+.27*math.cos(b),y-.72,z+.27*math.sin(b)),'8d7448',.007)
        box(x,y-1.02,z,.46,.03,.46,'8a5a3c')
        for q in (-1,1):box(x+q*.23,y-1.0,z,.035,.30,.50,'b98a52');box(x,y-1.0,z+q*.23,.50,.30,.035,'b98a52');box(x+q*.23,y-.71,z,.05,.03,.52,'8a5a3c');box(x,y-.71,z+q*.23,.52,.03,.05,'8a5a3c')
def line(v,s):
    """Flags on a rope, 11.1 m from one balcony to the other, which is z from -5.55 to 5.55. Tight enough to walk."""
    k=len(parts);box(0,-.04,0,.035,.035,11.1,'f0e4c8');as_('line',k)
    for i in range(26):loose(0,-.24,-5.2+i*.416,.010,.24,.25,(CORAL,CREAM,TEAL,'ffd27a',LILAC)[i%5])
    for q in (-1,1):ball(0,-.022,q*5.56,.09,.09,.09,BRASS)

# ------------------------------------------------------------------ in the shops
def trapeze(v,s):
    """Hung from a ceiling. 0 is the ceiling, and the bar is 1.15 m down."""
    c={'Chrome':STEEL,'Brass':BRASS,'Perch':'9a6b43'}[v];y=-1.15
    for q in (-1,1):
        drum(q*.9,-.03,0,.12,.03,c)
        if v=='Perch':rope((q*.9,-.03,0),(q*.9,y,0))
        else:stem((q*.9,-.03,0),(q*.9,y,0),.012,c)
    bar((-1.0,y,0),(1.0,y,0),.045,c)
    for q in (-1,1):ball(q*1.02,y,0,.08,.08,.08,c)
    if v=='Chrome':
        for x,g in ((-.62,'f2c94c'),(.55,'5b3fa8')):loose(x,y-.66,0,.38,.56,.05,g);loose(x,y-.11,0,.05,.10,.02,DARK)
def ladder(v,s):
    """Leans on shelves and runs along them on wheels, up to 2.45 m. The long one goes up through a ceiling."""
    k=len(parts);long=v=='Long';L=4.35 if long else 2.62;c='b9c2c3' if long else WOOD
    for q in (-1,1):box(q*.22,0,0,.05,L,.07,c)
    # A board behind the treads, for feet that would go through. It is also something to go up.
    box(0,.06,-.03,.42,L-.08,.014,shade(c,.9))
    f=len(parts)
    for i in range(round((L-.28)/.30)):stem((-.21,.28+i*.30,.012),(.21,.28+i*.30,.012),.022,shade(c,1.10))
    as_('loose',f)
    tilted(k,(0,.05,.62),-16)
    if long:return
    for q in (-1,1):k=len(parts);drum(0,0,0,.10,.03,DARK);place(k,(q*.25,.05,.62),turned(0,0,90))
    for q in (-1,1):box(q*.22,2.42,-.02,.04,.05,.22,BRASS)
def pergola(v,s):
    """For over tables. The plants are plastic and have been dusted."""
    for x in (-1.75,1.75):
        for z in (-1.45,1.45):box(x,0,z,.12,2.46,.12,CREAM);box(x,0,z,.20,.16,.20,CORAL);[part(x+.10*math.cos(i*2.1),.5+i*.30,z+.10*math.sin(i*2.1),.26,.26,.26,LEAF[i%4],'crown') for i in range(7)]
    for z in (-1.45,1.45):box(0,2.46,z,4.1,.13,.09,CREAM)
    for i in range(7):box(-1.80+i*.60,2.59,0,.06,.08,3.5,CREAM)
    rng=random.Random(3)
    for i in range(18):part(rng.uniform(-1.9,1.9),2.50,rng.choice((-1.45,1.45))+rng.uniform(-.1,.1),.34,.26,.30,LEAF[i%4],'crown')
    for i in range(8):part(rng.uniform(-1.8,1.8),2.36,rng.choice((-1.45,1.45)),.10,.16,.10,('7a3b6a','8c4a7c')[i%2],'crown')

# ------------------------------------------------------------------ Monkey Business, a soft play
RED,BLUE,YELLOW,GREEN='e05a48','3f7fb8','f5c242','6fb35a'
PLAY=Sheet(1024,520)
def play_art():
    im=Image.new('RGB',(1020,250),'#f5c242');d=ImageDraw.Draw(im);d.rounded_rectangle((12,12,1008,238),30,outline='#e05a48',width=10)
    centred(d,510,82,'SOCKS ON. SHOES OFF.',titan(70),'#2c4a6b');centred(d,510,152,'No bigger than the gibbon',script(54),'#e05a48');centred(d,510,206,'(he is round the back)',plain(30),'#2c4a6b');PLAY.add('rules',im)
    im=Image.new('RGB',(1020,250),'#fff6e2');d=ImageDraw.Draw(im);d.rectangle((0,0,1020,250),outline='#3f7fb8',width=14)
    centred(d,510,74,'CLOSED FOR A DEEP CLEAN',titan(62),'#3f7fb8');centred(d,510,146,'Again.',script(60),'#e05a48');centred(d,510,208,'We have found the shoe. Thank you.',plain(32),'#2c4a6b');PLAY.add('closed',im)
def post(x,z,h,c):drum(x,0,z,.13,h,c);ball(x,h+.02,z,.17,.17,.17,YELLOW)
def deck(x,y,z,w,d,c):part(x,y-.10,z,w,.10,d,c,'padded')
def soft(v,s):
    if v=='Tower':
        cs=(RED,BLUE,GREEN,YELLOW)
        for i,(x,z) in enumerate(((-1.1,-1.1),(1.1,-1.1),(-1.1,1.1),(1.1,1.1))):post(x,z,3.25,cs[i])
        deck(0,1.25,0,2.2,2.2,BLUE);deck(-.55,2.35,0,1.1,2.2,RED)
        for y,x0,x1 in ((1.75,-1.1,1.1),(2.9,-1.1,1.1)):
            bar((x0,y,-1.1),(x1,y,-1.1),.07,YELLOW)
            if y>2:bar((x0,y,1.1),(x1,y,1.1),.07,YELLOW)
        bar((-1.1,2.9,-1.1),(-1.1,2.9,1.1),.07,GREEN);bar((1.1,1.75,-1.1),(1.1,1.75,-.1),.07,GREEN)
        # A net up one side, and steps somebody thought were safe.
        for i in range(8):rope((-1.1,.15+i*.30,-1.1+.02),(-1.1,.15+i*.30,1.1))
        for i in range(8):rope((-1.1,.05,-1.0+i*.285),(-1.1,2.25,-1.0+i*.285))
        for i in range(3):part(.55,0,1.1+.95-.32*i,.9,.31*(i+1),.32,(GREEN,YELLOW,RED)[i],'padded')
        picture(0,2.02,1.19,1.7,.42,PLAY.at['rules']);box(0,2.0,1.17,1.76,.47,.03,WHITE)
    elif v=='Monkey bars':
        for i,(x,z) in enumerate(((-1.8,-.45),(1.8,-.45),(-1.8,.45),(1.8,.45))):post(x,z,2.42,(RED,BLUE,GREEN,YELLOW)[i])
        for z in (-.45,.45):bar((-1.8,2.32,z),(1.8,2.32,z),.08,BLUE)
        for i in range(8):bar((-1.58+i*.45,2.32,-.45),(-1.58+i*.45,2.32,.45),.055,(RED,YELLOW)[i%2])
    elif v=='Slide':
        k=len(parts);long=2.9;part(0,0,0,.84,.06,long,RED,'box');[part(q*.44,0,0,.09,.24,long,YELLOW,'padded') for q in (-1,1)];tilted(k,(0,.70,0),27)
        for q in (-1,1):box(q*.36,0,-1.18,.08,1.22,.08,BLUE)
        part(0,0,1.62,1.1,.14,.9,GREEN,'padded')
    elif v=='Ball pit':
        w=2.9
        for q in (-1,1):part(q*w/2,0,0,.24,.52,w+.24,(RED,BLUE)[q>0],'padded');part(0,0,q*w/2,w-.2,.52,.24,(YELLOW,GREEN)[q>0],'padded')
        k=len(parts);box(0,.14,0,w-.2,.04,w-.2,BLUE);as_('canvas',k);rng=random.Random(9)
        for i in range(210):
            k=len(parts);ball(rng.uniform(-1.28,1.28),.25+.10*rng.random(),rng.uniform(-1.28,1.28),.16,.16,.16,(RED,BLUE,YELLOW,GREEN,'fff6e2')[i%5]);as_('loose',k)
    elif v=='Trampoline':
        for i in range(4):
            a=math.radians(45+90*i);post(.95*math.cos(a),.95*math.sin(a),.44,(RED,BLUE,GREEN,YELLOW)[i])
        k=len(parts);box(0,.40,0,1.30,.03,1.30,DARK);as_('canvas',k)
        for q in (-1,1):part(q*.74,.36,0,.20,.10,1.64,YELLOW,'padded');part(0,.36,q*.74,1.30,.10,.20,RED,'padded')
    else:
        # A rope ladder's big brother, standing on its own.
        for q in (-1,1):post(q*1.15,0,2.7,(RED,BLUE)[q>0]);box(q*1.15,0,0,.30,.06,1.0,DARK)
        bar((-1.15,2.62,0),(1.15,2.62,0),.08,YELLOW)
        for i in range(8):rope((-1.1,.25+i*.30,0),(1.1,.25+i*.30,0))
        for i in range(8):rope((-1.0+i*.286,.06,0),(-1.0+i*.286,2.6,0))
def closed(v,s):
    for q in (-1,1):k=len(parts);box(0,0,0,.95,.86,.03,WHITE);picture(0,.30,.018,.90,.225 if False else .30,PLAY.at['closed']);tilted(k,(0,.0,q*.20),-13*q if q>0 else 13,0 if q>0 else 180)
    box(0,.82,0,.95,.05,.07,CORAL)

# ------------------------------------------------------------------ jewellery
GOLD,SILVER,NIGHT='e8c368','dfe6ea','1d1930'
GEMS=('d8323a','dff2ff','2f8a5a','3a5ac8','b04ac0','f2a23a')
def case(x,w,d,turn_=False):
    box(x,0,0,w,.50,d,WOOD);box(x,0,d/2+.006,w,.09,.014,BRASS);box(x,.44,d/2+.006,w,.05,.014,BRASS)
    n=max(1,round(w/.5))
    for i in range(n):box(x-w/2+(i+.5)*w/n,.13,d/2+.008,w/n-.10,.27,.012,shade(WOOD,.86));box(x-w/2+(i+.5)*w/n,.26,d/2+.02,.06,.018,.02,BRASS)
    box(x,.50,0,w-.02,.02,d-.02,NIGHT);box(x,.52,0,w-.02,.44,d-.03,GLASS);box(x,.96,0,w+.03,.045,d+.04,GLASS)
    box(x,.99,d/2+.01,w+.04,.03,.03,BRASS);box(x,.99,-d/2-.01,w+.04,.03,.03,BRASS);box(x,.49,d/2,w+.02,.025,.02,BRASS)
def bust(x,z,c,gem):
    """Somebody's neck and shoulders, in velvet, with the good one on."""
    k=len(parts);part(0,0,0,.15,.13,.08,c,'pillow');drum(0,.10,-.005,.055,.10,c)
    for i in range(9):a=math.radians(200+i*17.5);ball(.050*math.cos(a),.105+.052*math.sin(a),.045,.014,.014,.012,GOLD if i!=4 else gem)
    ball(0,.040,.050,.026,.032,.018,gem);place(k,(x,.52,z),turned(-8))
def rings(x,z,n,seed):
    box(x,.52,z,.07*n+.04,.022,.17,'f2eadb');rng=random.Random(seed)
    for i in range(n):
        for j in (0,1):
            X=x+(i-(n-1)/2)*.07;Z=z-.04+.08*j;drum(X,.542,Z,.032,.010,(GOLD,SILVER)[rng.randrange(2)]);ball(X,.560,Z,.020,.022,.020,GEMS[rng.randrange(6)])
def watch(x,z,c):
    k=len(parts);drum(0,0,0,.055,.014,GOLD);drum(0,.014,0,.045,.004,'fbf8ee');box(0,.016,.008,.003,.004,.018,DARK);box(.006,.016,0,.014,.004,.003,DARK)
    for q in (-1,1):box(0,-.002,q*.045,.026,.008,.05,c)
    place(k,(x,.60,z),turned(38));k=len(parts);part(0,0,0,.07,.07,.06,'f2eadb','pillow');place(k,(x,.52,z-.02),turned())
def jewel(v,s):
    if v=='Corner':
        box(0,0,0,.6,.50,.6,WOOD);box(0,0,0,.62,.09,.62,BRASS);box(0,.44,0,.615,.05,.615,BRASS);box(0,.50,0,.58,.02,.58,NIGHT);box(0,.52,0,.58,.44,.58,GLASS);box(0,.96,0,.64,.045,.64,GLASS)
        bust(.02,.02,'2b2540','dff2ff');return
    case(0,1.4,.60)
    for i in range(3):bust((i-1)*.46,-.12,('2b2540','7a2436','2b2540')[i],GEMS[(i*2+1)%6])
    rings(-.38,.13,5,3);rings(.36,.13,5,4);[watch(-.02+q*.055,.14,('7a3b2a',DARK)[q>0]) for q in (-1,1)]
    if v=='With a till':box(.36,1.005,-.08,.34,.12,.34,CREAM);k=len(parts);box(0,0,0,.30,.20,.04,CREAM);box(0,.05,.022,.22,.10,.004,DARK);tilted(k,(.36,1.12,-.16),-14);box(.36,1.125,.02,.24,.02,.12,CORAL)
    elif v=='Straight':
        k=len(parts);drum(0,0,0,.20,.02,BRASS);drum(0,.02,0,.02,.14,BRASS);k2=len(parts);drum(0,0,0,.24,.012,BRASS);drum(0,.012,0,.21,.004,'dfeaec');place(k2,(0,.26,0),turned(76));place(k,(-.45,1.005,0),turned(0,0))
def cabinet(v,s):
    """Against a wall: clocks that disagree, and the better watches."""
    w,h=2.0,2.2;box(0,0,.02,w,h,.04,NIGHT);box(0,0,.16,w,.56,.32,WOOD);box(0,.56,.16,w+.04,.03,.34,BRASS);box(0,h,.14,w+.06,.10,.32,WOOD)
    for q in (-1,1):box(q*w/2,.56,.15,.05,h-.5,.28,WOOD)
    for y in (1.05,1.55):box(0,y,.14,w-.05,.02,.22,GLASS)
    for r in range(3):
        y=(.60,1.08,1.58)[r]
        for i in range(5):
            x=(i-2)*.37
            if (r+i)%3==0:
                box(x,y,.13,.20,.06,.12,(WOOD,BRASS,'3f6f78')[i%3]);part(x,y+.06,.13,.19,.21,.10,(WOOD,BRASS,'3f6f78')[i%3],'padded');k=len(parts);drum(0,0,0,.14,.006,'fbf8ee');place(k,(x,y+.165,.183),turned(90));a=i*1.9+r
                for l,t in ((.05,.008),(.035,.010)):k=len(parts);box(0,0,0,t,l,.003,DARK);place(k,(x,y+.165,.190),turned(0,0,math.degrees(a)));a+=2.1
            elif (r+i)%3==1:k=len(parts);bust(0,0,('7a2436','2b2540')[i%2],GEMS[(i+r)%6]);place(k,(x,y-.52+.02,.13),turned())
            else:part(x,y,.13,.20,.07,.14,('7a2436','3a5ac8')[r%2],'padded');drum(x,y+.07,.13,.07,.012,GOLD);ball(x,y+.10,.13,.03,.035,.03,GEMS[(i*r+2)%6])
def dome(v,s):
    """The one in the window of every burglar's dreams. It is not, strictly, real."""
    box(0,0,0,.52,.10,.52,BRASS);box(0,.10,0,.44,.78,.44,NIGHT);box(0,.88,0,.54,.05,.54,BRASS);part(0,.93,0,.36,.09,.36,'7a2436','pillow')
    for i in range(18):
        a=math.radians(i*20);r=.105;x,z=r*math.cos(a),r*math.sin(a);stem((x,1.02,z),(r*math.cos(a+.35),1.02,r*math.sin(a+.35)),.006,GOLD);h=.03+.075*max(0,math.cos(a-math.pi/2))**2
        stem((x,1.02,z),(x,1.02+h,z),.004,GOLD);ball(x,1.03+h,z,.022,.026,.022,('dff2ff','d8323a')[i%2])
    for q in range(4):a=math.radians(45+90*q);stem((.25*math.cos(a),.93,.25*math.sin(a)),(.25*math.cos(a),1.42,.25*math.sin(a)),.010,BRASS)
    box(0,.93,0,.44,.49,.44,GLASS);box(0,1.42,0,.50,.03,.50,BRASS);k=len(parts);box(0,0,0,.30,.12,.006,BRASS);tilted(k,(0,.66,.235),-12)

if __name__=='__main__':
    play_art();T='indoor mall shop ';M='equipment/mall';C='equipment/cinema';J='equipment/shops'
    asset('wall_speaker','Cinema speaker for a wall',C,'indoor cinema theatre sound speaker wall climb',speaker,climb='rough')
    asset('lamp_arm','Lamp on a pole from the wall',C,'indoor cinema theatre lamp light pole wall swing',arm,climb='rough')
    asset('pennant_pole','Pole with a pennant',M,T+'flag pole pennant balcony swing',pole,variants=tuple(PENNANTS),climb='rough');extra('pennant_pole',M,overhead=True,roosts=[[0,.03,.9,1.2,0],[0,.03,1.4,-1.2,0]])
    asset('balloon_mobile','Balloons on a mobile',M,T+'balloon mobile hanging atrium sculpture swing',mobile,climb='easy');extra('balloon_mobile',M,overhead=True,roosts=[[round(r*math.cos(math.radians(a)),2),.03,round(r*math.sin(math.radians(a)),2),.8,.8] for a in (45,135,225,315) for r in (.8,1.6)])
    asset('flag_line','Rope of flags from balcony to balcony',M,T+'bunting flags rope tightrope',line,climb='easy');extra('flag_line',M,overhead=True,roosts=[[0,-.01,round(-4.5+i*.9,2),1.2,0] for i in range(11)])
    asset('ceiling_bar','Bar hung from the ceiling',J,T+'bar rail trapeze hanging swing ceiling perch',trapeze,variants=('Chrome','Brass','Perch'),climb='rough');extra('ceiling_bar',J,roosts=[[x,-1.12,0,0,1.2] for x in (-.7,-.35,0,.35,.7)],walk_boxes=[])
    asset('shelf_ladder','Ladder on wheels',J,T+'ladder library shelves climb',ladder,variants=('On wheels','Long'),climb='easy',walk_boxes=[[0,.45,.55,.5,1.2]])
    asset('food_pergola','Pergola for over tables',M,T+'pergola trellis vine food court plastic plants',pergola,climb='easy',walk_boxes=[[x,z,.24,.24,2.5] for x in (-1.75,1.75) for z in (-1.45,1.45)])
    asset('soft_play','Soft play',M,T+'play children climbing frame bars net slide balls trampoline fun',soft,variants=('Tower','Monkey bars','Slide','Ball pit','Trampoline','Net'),texture=PLAY.code(True),climb='easy')
    asset('play_closed_sign','Closed for a deep clean',M,T+'play sign closed board',closed,texture=PLAY.code(True))
    asset('jewel_counter','Jeweller’s counter',J,T+'jewellery jewelry glass counter rings necklace watches',jewel,variants=('Straight','With a till','Corner'))
    asset('jewel_cabinet','Clocks and watches',J,T+'jewellery jewelry cabinet clocks watches',cabinet)
    asset('jewel_dome','Tiara under glass',J,T+'jewellery jewelry tiara crown glass display',dome)
