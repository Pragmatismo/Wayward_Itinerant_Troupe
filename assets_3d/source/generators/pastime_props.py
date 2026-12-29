"""Things people bring along or make on holiday: sandcastles, buckets, sketchbooks, knitting
and a teddy to win. Everything stands on Y 0 unless it says otherwise. Original work for
Wayward and forks. Run from anywhere: python3 source/generators/pastime_props.py
"""
import json
import math
from kit_recipe import asset,part,parts,place,root,stem,turned

BEACH='props/beach'
HAND='props/personal'
SAND,DAMP,DRY,DARK='dcb273','c4955a','ecca90','a87b48'
RED,BLUE,YELLOW,WHITE,CREAM,CORAL,TEAL,GREEN,PINK,NAVY='d8432f','2f7fb8','f6c23b','fbf6ea','f3e6c8','ef7d63','239a96','4c9a52','ee8fb0','24405c'
WOOD='b07a45'


def extra(category,key,**fields):
    """A few settings that only one or two kits need."""
    path=root/category/(key+'.kit');data=json.loads(path.read_text());data.update(fields)
    path.write_text(json.dumps(data,separators=(',',':'))+'\n')


# ------------------------------------------------------------------ sand
def bucketful(x,z,y=0,size=1.,c=SAND,top=True):
    """What comes out of a bucket: wider at the bottom, with the rim's teeth on top."""
    for i,(w,h) in enumerate(((.20,.05),(.186,.05),(.172,.05))):part(x,y+i*.05*size,z,w*size,h*size+.002,w*size,c if i%2==0 else DRY,'round')
    if top:
        for i in range(5):
            a=i*math.tau/5+.3
            part(x+math.cos(a)*.064*size,y+.15*size,z+math.sin(a)*.064*size,.036*size,.030*size,.036*size,DRY,yaw=-math.degrees(a))
    return y+.15*size


def flag(x,y,z,c):
    stem((x,y,z),(x,y+.17,z),.004,WOOD)
    part(x+.045,y+.115,z,.085,.05,.004,c)


def shell_on(x,y,z,c=PINK,s=1.):
    part(x,y,z,.034*s,.016*s,.03*s,c,'ball')


def ground(size,h=.05):
    part(0,-.012,0,size,h,size*.94,DAMP,'ball')
    part(.03,-.010,-.02,size*.82,h*1.2,size*.8,SAND,'ball')


def wall(x0,z0,x1,z1,h=.085):
    n=max(2,round(math.dist((x0,z0),(x1,z1))/.075));yaw=-math.degrees(math.atan2(z1-z0,x1-x0))
    part((x0+x1)/2,0,(z0+z1)/2,math.dist((x0,z0),(x1,z1)),h,.055,SAND,yaw=yaw)
    for i in range(n):
        t=(i+.5)/n
        if i%2==0:part(x0+(x1-x0)*t,h,z0+(z1-z0)*t,.04,.024,.057,DRY,yaw=yaw)


def castle(v,s):
    square=v=='Square keep'
    c={'Round towers':RED,'Square keep':BLUE,'With a moat':YELLOW}[v]
    if s=='Flattened':
        ground(.98,.07)
        for x,z,w,h in ((-.2,.1,.26,.07),(.16,-.12,.30,.09),(.22,.18,.18,.05),(-.12,-.2,.22,.06),(.02,.02,.20,.10)):part(x,.0,z,w,h,w*.8,SAND if h>.06 else DRY,'ball')
        part(-.05,.05,.12,.10,.012,.25,DAMP,'ball',20);part(.12,.055,-.02,.10,.012,.25,DAMP,'ball',-14)
        first=len(parts);flag(0,0,0,c);place(first,(.24,.04,.02),turned(0,30,78))
        return
    ground(.62 if s=='Mound' else .98,.07 if s=='Mound' else .05)
    if s=='Mound':
        part(0,.0,0,.40,.20,.36,SAND,'ball');part(.10,0,.09,.22,.12,.20,DRY,'ball');part(-.12,0,.05,.18,.09,.18,DAMP,'ball')
        return
    if v=='With a moat':
        for i in range(18):
            a=i*math.tau/18
            part(math.cos(a)*.42,.012,math.sin(a)*.40,.17,.022,.09,DARK,'ball',-math.degrees(a)+90)
    if square:
        part(0,.02,0,.26,.20,.26,SAND);part(0,.22,0,.29,.03,.29,DRY)
        for x in (-.12,0,.12):
            for z in (-.12,.12):part(x,.25,z,.045,.03,.045,DRY)
        top=.25
    else:top=bucketful(0,0,.02,1.35)
    part(0,.02,.142 if square else .135,.07,.10,.02,DARK);part(0,.10,.142 if square else .135,.07,.045,.021,DARK,'round')
    if s=='One tower':return
    ring=[(-.27,.25),(.27,.25),(.27,-.25),(-.27,-.25)]
    for x,z in ring:bucketful(x,z,0,.86)
    for i in range(4):
        (x0,z0),(x1,z1)=ring[i],ring[(i+1)%4]
        if i==0:
            wall(x0+.06,z0,-.07,z1);wall(.07,z0,x1-.06,z1)
        else:wall(x0,z0,x1,z1)
    flag(0,top,0,c)
    if s=='Castle':return
    # The last touches. Somebody has been collecting shells.
    for i,(x,z) in enumerate(ring):
        flag(x,.13,z,(RED,YELLOW,BLUE,WHITE)[i])
        for k in range(3):shell_on(x+math.cos(k*2.1+.4)*.088,.03+.03*k,z+math.sin(k*2.1+.4)*.088,(PINK,WHITE,CORAL)[k])
    for i in range(9):
        a=i*math.tau/9+.2
        shell_on(math.cos(a)*.145,.075 if square else .10,math.sin(a)*.145,(WHITE,PINK,CORAL)[i%3],.9)
    bucketful(0,0,top+.0,.62)
    flag(0,top+.10,0,c)
    for x in (-.075,.075):part(x,.0,.36,.05,.05,.05,DRY,'cone')
    part(0,.012,.40,.12,.010,.18,DRY)

asset('sandcastle','Sandcastle',BEACH,'outdoor beach sand castle bucket spade build holiday',castle,
      variants=('Round towers','Square keep','With a moat'),states=('Mound','One tower','Castle','Palace','Flattened'),interactive=True)
extra(BEACH,'sandcastle',only_on='beach')


def pail(v,s):
    c,d={'Red':(RED,YELLOW),'Blue':(BLUE,WHITE),'Yellow':(YELLOW,RED)}[v]
    for i,w in enumerate((.132,.142,.152,.162,.172)):part(0,i*.032,0,w,.033,w,c,'round')
    part(0,.158,0,.186,.012,.186,d,'round');part(0,.163,0,.152,.009,.152,DARK if s=='Full' else 'a3352a' if v=='Red' else '1f5c88' if v=='Blue' else 'c9962a','round')
    if s=='Full':part(0,.155,0,.150,.045,.150,SAND,'ball')
    part(0,.066,.0,.158,.022,.158,d,'round')
    # A wire handle, up.
    pts=[(-.088,.160,0),(-.080,.225,0),(-.045,.270,0),(0,.284,0),(.045,.270,0),(.080,.225,0),(.088,.160,0)]
    for a,b in zip(pts,pts[1:]):stem(a,b,.0035,WHITE)
asset('seaside_bucket','Seaside bucket',BEACH,'outdoor beach sand pail toy',pail,variants=('Red','Blue','Yellow'),states=('Empty','Full'),grip=[0,.275,0,0,90,90])

def spade(v,s):
    # Blade on the ground, handle up. Held near the top.
    c={'Red':RED,'Blue':BLUE,'Yellow':YELLOW}[v]
    part(0,0,0,.082,.11,.012,c,'padded');part(0,.0,0,.055,.02,.010,c);part(0,.10,0,.05,.03,.014,c)
    stem((0,.10,0),(0,.36,0),.0075,WOOD);part(0,.35,0,.085,.022,.022,c,'padded')
asset('seaside_spade','Seaside spade',BEACH,'outdoor beach sand shovel toy',spade,variants=('Red','Blue','Yellow'),grip=[0,.27,0,0,0,0])

def shell(v,s):
    if v=='Conch':
        for i,(w,x) in enumerate(((.052,0),(.044,.022),(.034,.040),(.022,.054),(.012,.064))):
            first=len(parts);part(0,-w/2,0,w,.022,w,CREAM if i%2 else PINK,'round');place(first,(x-.02,.026,0),turned(0,0,90))
        part(-.03,.004,.012,.03,.034,.026,'f7c9b4','ball')
    elif v=='Scallop':
        for i in range(7):
            a=math.radians(-54+18*i);first=len(parts);part(0,0,.026,.019,.008,.058,(CORAL,CREAM)[i%2],'ball');place(first,(0,.004,-.022),turned(0,math.degrees(a),0))
        part(0,.002,-.026,.026,.008,.014,CORAL)
    else:part(0,0,0,.058,.014,.046,'8f8b86','ball')
asset('seashell','Seashell or pebble',BEACH,'outdoor beach shell conch scallop stone skimming collect',shell,variants=('Conch','Scallop','Flat pebble'),grip=[0,.01,0,0,0,0])

def frisbee(v,s):
    c,d={'Orange':('f07f2e',WHITE),'Lagoon':(TEAL,YELLOW)}[v]
    part(0,.012,0,.268,.008,.268,c,'round');part(0,.0195,0,.17,.0022,.17,d,'round');part(0,.0212,0,.12,.002,.12,c,'round')
    for i in range(24):
        a=i*math.tau/24;part(math.cos(a)*.131,0,math.sin(a)*.131,.036,.022,.012,c,'padded',90-math.degrees(a))
asset('flying_disc','Flying disc',BEACH,'outdoor beach garden frisbee throw catch game',frisbee,variants=('Orange','Lagoon'),grip=[.115,.008,0,90,0,0])

# ------------------------------------------------------------------ treats
def ice(v,s):
    for i in range(6):part(0,i*.018,0,.014+i*.0082,.0185,.014+i*.0082,'d9a05b' if i%2 else 'c98d48','round')
    part(0,.104,0,.064,.014,.064,'d9a05b','round')
    a,b={'Vanilla':('fdf3d6','fffaf0'),'Strawberry':('f59ab0','fbc4d0'),'Mint':('a5e0c0','cdf0dc')}[v]
    if s=='Two scoops':part(0,.108,0,.074,.062,.074,a,'ball');part(.004,.152,0,.066,.058,.066,b,'ball');part(.022,.16,.006,.015,.09,.015,'6b4023','round')
    elif s=='One scoop':part(0,.108,0,.072,.056,.072,a,'ball')
asset('ice_cream','Ice cream cone','props/food','outdoor beach treat cornet scoop dessert',ice,variants=('Vanilla','Strawberry','Mint'),states=('Two scoops','One scoop','Cone'),grip=[0,.055,0,0,0,0])

def floss(v,s):
    c,d={'Pink':('f7a8cc','fbc9df'),'Blue':('9fd0f2','c8e6fa')}[v]
    stem((0,0,0),(0,.20,0),.005,WHITE)
    if s=='Whole':
        for x,y,z,w,k in ((0,.17,0,.17,c),(.03,.23,.02,.16,d),(-.03,.24,-.01,.15,c),(0,.29,.01,.13,d),(.01,.15,-.02,.12,d)):part(x,y,z,w,w*.86,w,k,'ball')
    elif s=='Half eaten':
        for x,y,z,w,k in ((0,.16,0,.13,c),(-.02,.22,-.01,.10,d)):part(x,y,z,w,w*.86,w,k,'ball')
asset('candyfloss','Candyfloss','props/food','outdoor fair carnival fairground sweet treat',floss,variants=('Pink','Blue'),states=('Whole','Half eaten','Stick'),grip=[0,.07,0,0,0,0])

# ------------------------------------------------------------------ paper and wool
def sketch(v,s):
    # Open book lying flat, spine along Z, facing up.
    part(0,0,0,.30,.008,.21,NAVY)
    for x in (-.074,.074):part(x,.008,0,.142,.005,.20,'fdfaf0')
    for i in range(7):part(0,.0125,-.085+i*.028,.016,.004,.006,'8a8f96')
    if v=='Flowers':
        for x,z,c in ((.05,-.02,CORAL),(.09,.03,PINK),(.08,-.05,YELLOW)):
            part(x,.0132,z,.026,.0014,.026,c,'round');part(x,.0136,z,.010,.0016,.010,YELLOW if c!=YELLOW else CORAL,'round');part(x+.004,.0132,z+.032,.003,.0012,.044,GREEN)
    else:
        part(.075,.0132,.0,.12,.0012,.07,'8fc7dd');part(.075,.0134,.035,.12,.0013,.03,'e9cf95');part(.10,.0136,-.03,.018,.0014,.018,YELLOW,'round')
    part(-.075,.0132,0,.08,.0010,.003,'a9a69c');part(-.075,.0132,.02,.09,.0010,.003,'a9a69c')
asset('sketchbook','Sketchbook',HAND,'outdoor indoor art drawing paper paint picture',sketch,variants=('Flowers','Seaside'),grip=[-.13,.004,.03,90,0,0])
def pencil(v,s):
    stem((0,.014,0),(0,.150,0),.0040,{'Yellow':'f0b429','Red':RED}[v]);part(0,.150,0,.0084,.012,.0084,PINK,'round');part(0,0,0,.004,.015,.004,'4a4a4a','round')
asset('pencil','Pencil',HAND,'indoor outdoor stationery writing drawing',pencil,variants=('Yellow','Red'),grip=[0,.05,0,0,0,0])

def card(v,s):
    # Stands up with its face towards +Z.
    if v=='Golf score card':
        part(0,0,0,.10,.15,.002,'f4efdd');part(0,.118,.0011,.10,.032,.001,GREEN)
        for i in range(5):part(0,.098-i*.022,.0011,.086,.0016,.001,'9aa39a')
        part(.018,.006,.0011,.0016,.106,.001,'9aa39a')
        if s=='Filled in':
            for i in range(5):part(.034,.084-i*.022,.0012,.008,.012,.001,NAVY)
    else:
        for x,y in ((-.056,14),(.056,-14)):
            first=len(parts);part(0,0,0,.112,.27,.004,'7a2433');part(0,.014,.0024,.098,.242,.001,CREAM)
            for i in range(6):part(-.006 if i%2 else 0,.215-i*.034,.003,.066 if i%3 else .05,.004,.001,'8a6b4a')
            place(first,(x,0,.0),turned(0,y,0))
asset('hand_card','Score card or menu',HAND,'indoor outdoor golf score menu restaurant paper',card,variants=('Golf score card','Menu'),states=('Default','Filled in'),grip=[0,.03,0,0,0,0])

def knitting(v,s):
    c,d={'Coral':(CORAL,'f7b19e'),'Lagoon':(TEAL,'7fcfc4')}[v]
    # Two crossed needles with a strip of scarf hanging from them. The middle of the needles is the origin.
    for a in (58,-58):
        first=len(parts);stem((0,-.13,0),(0,.13,0),.0032,'d9d4c8');part(0,.128,0,.013,.012,.013,'d9d4c8','ball');place(first,(0,0,.004 if a>0 else -.004),turned(0,0,a))
    for i in range(12):part((i%2)*.002,-.028-i*.022,0,.13,.0225,.012,c if i%4<2 else d,'padded')
asset('knitting','Knitting',HAND,'indoor outdoor wool needles scarf craft hobby',knitting,variants=('Coral','Lagoon'),grip=[-.10,.03,0,0,0,0])

def crossword(v,s):
    part(0,0,0,.20,.006,.28,'e9e6db');part(0,.006,.0,.18,.001,.26,'f7f5ee')
    for i in range(6):
        for k in range(6):part(-.058+i*.0235,.007,-.09+k*.0235,.021,.001,.021,'3a3f46' if (i*3+k*5)%7==0 else 'ffffff')
    for i in range(5):part(0,.007,.07+i*.014,.15,.001,.003,'8b8b86')
asset('puzzle_book','Puzzle book',HAND,'indoor outdoor crossword puzzle paper hobby',crossword,grip=[-.09,.003,.05,90,0,0])

# ------------------------------------------------------------------ garden and fair
def posy(v,s):
    for i in range(7):
        a=i*2.4;r=.0 if i==0 else .035;x,z=math.cos(a)*r,math.sin(a)*r;h=.20+.02*(i%3)
        stem((x*.2,0,z*.2),(x,h,z),.003,GREEN);c=(CORAL,YELLOW,PINK,WHITE)[i%4]
        for k in range(5):
            b=k*math.tau/5;part(x+math.cos(b)*.016,h-.004,z+math.sin(b)*.016,.022,.010,.022,c,'ball')
        part(x,h,z,.014,.012,.014,YELLOW if c!=YELLOW else 'a0522d','ball')
    part(0,.06,0,.034,.028,.034,WHITE,'round')
asset('posy','Posy of flowers',HAND,'outdoor garden flowers bouquet bunch picked',posy,grip=[0,.05,0,0,0,0])
def butterfly(v,s):
    c,d={'Orange':('f08a2c','3a2a24'),'Blue':('4a8fe0','1f2d4a'),'White':('fbf7ea','8d9aa0')}[v]
    part(0,.004,0,.006,.008,.042,d,'ball')
    lift={'Open':14,'Closed':72}[s];a=math.radians(lift)
    for side in (1,-1):
        for z,w,l in ((-.009,.038,.032),(.015,.028,.026)):
            for off,ww,ll,col,up in ((.5,1.,1.,c,0),(.74,.42,.55,d,.0009)):
                r=w*off
                parts.append(['round',col,round(side*r*math.cos(a),5),round(.009+r*math.sin(a)+up,5),z,round(w*ww,5),.0014,round(l*ll,5),0,.6,side*lift])
asset('butterfly','Butterfly',HAND,'outdoor garden insect nature',butterfly,variants=('Orange','Blue','White'),states=('Open','Closed'))

def camera(v,s):
    part(0,0,0,.128,.074,.046,'2f3238' if v=='Black' else 'b8bcc2','padded');part(0,.074,0,.05,.016,.034,'2f3238','padded')
    first=len(parts);part(0,-.016,0,.052,.032,.052,'1d1f23','round');part(0,.016,0,.040,.006,.040,'5b84a8','round');place(first,(0,.036,.036),turned(90,0,0))
    part(-.045,.074,0,.016,.008,.016,RED,'round');part(.044,.052,.024,.024,.014,.004,'e8e2c8')
asset('snap_camera','Holiday camera',HAND,'indoor outdoor photo photograph picture snapshot',camera,variants=('Black','Silver'),grip=[-.062,.03,-.004,0,0,0])

def teddy(v,s):
    c,d={'Honey':('c98a45','e9bf82'),'Rose':('e592a8','f8cfd8'),'Blue':('6f9fd0','c5dcf2')}[v]
    part(0,.02,0,.20,.22,.17,c,'ball');part(0,.05,.045,.13,.15,.10,d,'ball')
    part(0,.21,0,.17,.16,.155,c,'ball');part(0,.235,.062,.078,.06,.06,d,'ball');part(0,.262,.092,.024,.018,.016,'3a2a24','ball')
    for x in (-1,1):
        part(x*.066,.335,0,.062,.062,.036,c,'ball');part(x*.066,.345,.012,.036,.036,.024,d,'ball')
        part(x*.034,.295,.068,.014,.018,.010,'241c1a','ball')
        first=len(parts);part(0,-.06,0,.062,.13,.062,c,'ball');place(first,(x*.112,.165,.03),turned(-28,0,x*34))
        first=len(parts);part(0,-.06,0,.074,.13,.074,c,'ball');part(0,-.075,0,.048,.03,.048,d,'ball');place(first,(x*.062,.05,.085),turned(-78,x*12,0))
    part(0,.205,.055,.07,.028,.024,RED,'ball');part(0,.21,.066,.02,.022,.02,YELLOW,'ball')
asset('prize_teddy','Prize teddy bear','props/carnival','indoor outdoor fair carnival fairground prize toy bear soft win',teddy,variants=('Honey','Rose','Blue'))

def cup(v,s):
    for i,w in enumerate((.066,.070,.074,.078,.082)):part(0,i*.02,0,w,.0205,w,RED if i%2 else WHITE,'round')
    part(0,.094,0,.070,.006,.070,'6d5a2f','round')
    if s=='Full':
        for i in range(9):
            a=i*2.4;r=.006+.0028*i;first=len(parts);part(0,0,0,.024,.004,.024,'e8c04a' if i%3 else 'cfd3d6','round');place(first,(math.cos(a)*r,.097+.003*(i%4),math.sin(a)*r),turned(20*math.sin(i*3),0,24*math.cos(i*2)))
asset('coin_cup','Cup of coins',HAND,'indoor arcade money change coins slots',cup,states=('Full','Empty'),grip=[-.0,.045,0,0,0,0])

def rope(v,s):
    c={'Red':RED,'Blue':BLUE}[v]
    for x in (-.03,.03):stem((x,0,0),(x,.13,0),.013,c);part(x,.128,0,.03,.012,.03,WHITE,'round')
    for i in range(16):
        a=i*math.tau/16;first=len(parts);part(math.cos(a)*.07,.13+.055+math.sin(a)*.055,.0,.030,.007,.007,WHITE,'padded');parts[-1][9:]=[.7,round(math.degrees(a)+90,1)]
asset('skipping_rope','Skipping rope','props/sports','indoor outdoor gym exercise jump fitness',rope,variants=('Red','Blue'),grip=[0,.06,0,0,0,0])
def handle(v,s):
    c={'Red':RED,'Blue':BLUE}[v];stem((0,-.065,0),(0,.065,0),.013,c);part(0,.063,0,.03,.012,.03,WHITE,'round')
asset('rope_handle','Skipping rope handle','props/sports','indoor outdoor gym exercise jump fitness',handle,variants=('Red','Blue'),grip=[0,0,0,0,0,0])
def loop(v,s):
    """The rope itself, as one stiff bow through the origin between the hands. It turns about X."""
    pts=[(-.34,0),(-.35,-.18),(-.33,-.42),(-.28,-.66),(-.20,-.84),(-.10,-.94),(0,-.97),(.10,-.94),(.20,-.84),(.28,-.66),(.33,-.42),(.35,-.18),(.34,0)]
    for (x0,y0),(x1,y1) in zip(pts,pts[1:]):stem((x0,y0,0),(x1,y1,0),.0045,WHITE if v=='White' else YELLOW)
asset('rope_loop','Skipping rope in the air','props/sports','indoor outdoor gym exercise jump fitness',loop,variants=('White','Yellow'))

def nut(v,s):part(0,-.008,0,.026,.016,.014,'c08a4a','ball');part(.007,-.007,0,.014,.015,.014,'c99a5c','ball')
asset('peanut','Peanut','props/food','indoor bar snack nut',nut,grip=[0,0,0,0,0,0])
def coin(v,s):
    first=len(parts);part(0,-.0015,0,.024,.003,.024,'e8c04a','round');place(first,(0,0,0),turned(90,0,0))
asset('arcade_coin','Coin',HAND,'indoor arcade money token',coin,grip=[0,0,0,0,0,0])

# ------------------------------------------------------------------ darts
def dart(v,s):
    # Lies along Z with the point towards -Z, balanced on the origin.
    c={'Red':RED,'Blue':BLUE}[v]
    for z,r,l,k in ((-.062,.0016,.036,'c9ced2'),(-.022,.0042,.050,'b89145'),(.030,.0022,.056,'2f3238')):
        first=len(parts);part(0,-l/2,0,r*2,l,r*2,k,'round');place(first,(0,0,z),turned(90,0,0))
    for a in (45,135):
        first=len(parts);part(0,-.017,0,.036,.034,.0012,c);place(first,(0,0,.068),turned(90,0,0));
        for row in parts[first:]:row[8]=0
        parts[-1][:]=['box',c,0,0,.068,.036 if a==45 else .0012,.0012 if a==45 else .036,.034,0]
asset('dart','Dart','props/sports','indoor bar pub darts game throw',dart,variants=('Red','Blue'),grip=[0,-.004,-.01,0,0,0])

if __name__=='__main__':print('Pastime props')
