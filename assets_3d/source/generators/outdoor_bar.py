"""Original beach kitchen counter, its meat-free food and an outdoor bin, for Wayward and forks.

The timber bar and outdoor bar tables are extra finishes in bar.py, so they keep
the bar's service, seats and animations. Pillow, fontTools and brotli.
"""
import json
import math
from PIL import Image,ImageDraw
from kit_recipe import asset,part,parts,place,root,stem,thumbnail,turned
from signs import encoded,plain,script

TEAK,DEEP,PALE='b07a48','8a5a33','cf9d66'
STEEL,DARK,BRASS='a3aba8','2e3538','cba667'
CREAM,CORAL,SEA='fbf1da','ea6a4b','2f8f98'
FRY,CRUST,CHEESE,TOMATO,LEAF='f5c044','d99a4e','f9d978','d8402c','4f9a45'


def pad(x,y,z,w,h,d,c,yaw=0):part(x,y,z,w,h,d,c,'padded',yaw)
def disc(x,y,z,d,h,c):part(x,y,z,d,h,d,c,'round')


# --- Food, built on the origin at plate height so counters and plates share it
def pizza(x,y,z,d=.30,cut=0,top=0):
    disc(x,y,z,d,.016,CRUST)
    disc(x,y+.015,z,d*.87,.004,TOMATO)
    disc(x,y+.018,z,d*.83,.004,CHEESE)
    for i in range(7):
        a=i*2.4+top;r=d*.36*math.sqrt((i+.3)/7)
        px,pz=x+r*math.cos(a),z+r*math.sin(a)
        if i%2:disc(px,y+.021,pz,d*.12,.004,TOMATO)
        else:part(px,y+.020,pz,d*.13,.006,d*.07,LEAF,'crown',i*50)
    for i in range(4):part(x,y+.0225,z,d*.86,.0012,.004,'b87a35','box',i*45)


def slice_(x,y,z,yaw):
    first=len(parts)
    for k in range(5):
        t=(k+.5)/5
        part(0,0,-.075+.15*t,.012+.095*t,.012,.031,CHEESE)
    part(0,0,.082,.118,.022,.022,CRUST,'padded')
    for px,pz,c in ((0,.035,TOMATO),(-.02,.055,LEAF),(.022,.06,TOMATO),(.002,-.01,LEAF)):disc(px,.012,pz,.024,.003,c)
    place(first,(x,y,z),turned(0,yaw,0))


def fries(x,y,z,n=16,spread=.045,up=.085):
    for i in range(n):
        a=i*2.4;r=spread*math.sqrt(i/n)
        px,pz=x+r*math.cos(a),z+r*math.sin(a)
        stem((px*.0+x+(px-x)*.7,y,z+(pz-z)*.7),(px,y+up*(.8+.25*math.sin(i*1.7)),pz),.0055,(FRY,'efb133','ffd163')[i%3])


def carton(x,y,z,k=1.):
    """A striped paper cone of fries."""
    for i,c in enumerate((CORAL,CREAM,CORAL,CREAM)):pad(x+(i-1.5)*.021*k,y,z,.022*k,.075*k,.058*k,c)
    fries(x,y+.05*k,z,14,.040*k,.075*k)


def burger(x,y,z):
    disc(x,y,z,.105,.020,CRUST);part(x,y+.018,z,.125,.014,.125,LEAF,'crown')
    disc(x,y+.028,z,.104,.020,'7a5a34');disc(x,y+.047,z,.100,.006,CHEESE);disc(x,y+.052,z,.086,.008,TOMATO)
    part(x,y+.055,z,.112,.055,.112,'d08a42','ball')


def corn(x,y,z,yaw=0):
    first=len(parts)
    stem((-.075,.022,0),(.065,.022,0),.021,'ffcf3a')
    for i in range(5):part(-.055+.026*i,.030,0,.018,.018,.038,'ffe07a','padded')
    stem((.06,.022,0),(.115,.022,0),.006,PALE);place(first,(x,y,z),turned(0,yaw,0))


# --- The counter
W=2.6
ROAST=.96


def menu_art():
    im=Image.new('RGB',(1100,300),'#21454a');d=ImageDraw.Draw(im)
    d.rounded_rectangle((12,12,1087,287),24,outline='#f7e4b8',width=6)
    d.text((372,108),'Beach Kitchen',font=script(92),fill='#ffd36b',anchor='mm')
    d.text((372,226),'MEAT-FREE  ·  ALL DAY',font=plain(42),fill='#f7ecd0',anchor='mm')
    d.line((742,46,742,254),fill='#f7e4b8',width=4)
    for i,t in enumerate(('PIZZA','FRIES','VEGGIE BURGER','CORN + HALLOUMI')):d.text((768,66+i*56),t,font=plain(32),fill='#f7ecd0',anchor='lm')
    return im


def kitchen(v,s):
    a,b={'Coral stripe':(CORAL,CREAM),'Sea stripe':(SEA,CREAM)}[v]
    # Slatted front, worktop and a shelf behind.
    part(0,0,0,W,.09,.62,DARK)
    part(0,.09,-.05,W-.06,.86,.50,DEEP)
    for i in range(7):
        pad(0,.115+i*.118,.225,W,.105,.030,(TEAK,'a8713f',PALE)[i%3])
        for x in (-W/2+.012,W/2-.012):pad(x,.115+i*.118,-.045,.030,.105,.54,(TEAK,'a8713f',PALE)[i%3])
    pad(0,ROAST-.01,-.02,W+.08,.05,.74,PALE)
    part(0,.40,-.32,W-.12,.025,.12,TEAK)
    top=ROAST+.04
    # Posts, striped awning and the menu board.
    for x in (-W/2+.05,W/2-.05):
        for z,h in ((.26,2.18),(-.30,2.42)):stem((x,top-.04,z),(x,h,z),.026,TEAK)
    n=13
    for i in range(n):
        x=-W/2-.10+(W+.20)*(i+.5)/n
        c=a if i%2==0 else b
        part(x,2.30,.10,(W+.20)/n,.020,1.32,c);parts[-1].extend([.95,0,14])
        part(x,2.035,.735,(W+.20)/n,.13,.016,c,'box');part(x,1.985,.735,(W+.20)/n*.98,.10,.015,c,'crown')
    part(0,1.50,-.02,1.5,.41,.030,TEAK,'padded');part(0,1.5075,-.003,1.46,.395,.001,'ffffff','print')
    for x in (-.62,.62):stem((x,1.90,-.02),(x,2.30,-.08),.008,DARK)
    # Domed pizza oven at one end, with a fire in it, facing the cook.
    ox=-.90
    disc(ox,top,-.03,.56,.05,'b9b2a2')
    part(ox,top-.16,-.03,.54,.50,.54,'e8ddc6','ball')
    part(ox,top+.05,-.285,.27,.15,.05,DARK,'padded');part(ox,top+.06,-.30,.21,.10,.04,'ff9a35','bulb')
    stem((ox,top+.30,.06),(ox,top+.50,.06),.045,'8f8a7e')
    # Glass display with the day's pizzas.
    pad(-.18,top,.08,.80,.03,.42,STEEL)
    pizza(-.36,top+.032,.08,.32,top=1);pizza(0,top+.032,.08,.32,top=3)
    part(-.18,top+.24,.10,.82,.008,.40,'9cbfc1');part(-.18,top+.03,.297,.82,.215,.008,'9cbfc1')
    for x in (-.585,.225):
        for z in (-.09,.29):stem((x,top,z),(x,top+.245,z),.008,BRASS)
    # Fries under a warm lamp, burgers and corn.
    pad(.47,top,.05,.36,.07,.40,STEEL);part(.47,top+.055,.05,.31,.02,.35,DARK)
    for i in range(3):fries(.37+i*.10,top+.06,.02+.05*(i%2),12,.07,.055)
    stem((.47,top,-.17),(.47,top+.44,-.17),.010,DARK);stem((.47,top+.44,-.17),(.47,top+.44,.04),.010,DARK)
    part(.47,top+.36,.04,.17,.09,.17,a,'cone');part(.47,top+.345,.04,.055,.045,.055,'ffdf8a','bulb')
    pad(.90,top,.06,.42,.018,.38,PALE)
    burger(.80,top+.018,.14);burger(.80,top+.018,-.03)
    for i in range(3):corn(.99,top+.018,-.04+i*.075,8-8*i)
    # Cones ready to fill, sauces and a till bell.
    for i in range(3):pad(1.19,top+i*.012,-.02,.11,.05,.11,(a,b,a)[i])
    for i,c in enumerate((TOMATO,'f2c230','f4ead2')):
        disc(1.17,top,.14+i*.055,.042,.12,c);part(1.17,top+.118,.14+i*.055,.018,.03,.018,c,'cone')
    disc(-.52,top,.26,.06,.02,BRASS);part(-.52,top+.012,.26,.05,.035,.05,BRASS,'ball')
    # Pizza peel leaning on the cook's side.
    stem((-1.22,.12,-.36),(-1.17,1.02,-.33),.012,PALE);pad(-1.225,.02,-.365,.20,.24,.014,PALE)


# --- Bin
def bin_(v,s):
    if v=='Timber slats':
        part(0,0,0,.46,.05,.46,DARK)
        part(0,.05,0,.40,.76,.40,DARK)
        for side in range(4):
            for k in range(5):
                first=len(parts);pad((k-2)*.088,.05,.215,.078,.78,.022,(TEAK,'a8713f',PALE)[(k+side)%3]);place(first,(0,0,0),turned(0,side*90,0))
        pad(0,.835,0,.50,.035,.50,DEEP)
        disc(0,.868,0,.30,.006,DARK)
    else:
        disc(0,0,0,.34,.03,DARK);disc(0,.03,0,.42,.76,'2f6b50')
        for y in (.10,.42,.74):disc(0,y,0,.436,.022,'24533e')
        disc(0,.79,0,.45,.03,'24533e');disc(0,.818,0,.30,.006,DARK)
        for x in (-.19,.19):stem((x,.80,0),(x,1.02,0),.013,DARK)
        part(0,.97,0,.50,.14,.50,'2f6b50','ball')
    pad(0,.52,.232 if v=='Timber slats' else .215,.17,.10,.012,'f4ead2')
    for k in (-1,0,1):part(k*.036,.555,.240 if v=='Timber slats' else .223,.020,.030,.004,LEAF,'crown',k*30)


# --- Plates
MEALS={'Pizza slices':0,'Cone of fries':0,'Veggie burger and fries':0,'Corn and halloumi':0}


def plate_of(v):
    y=.022
    if v=='Pizza slices':slice_(-.035,y,.0,-14);slice_(.045,y+.004,.005,196)
    elif v=='Cone of fries':
        carton(0,y,0,1.05);disc(.075,y,.045,.045,.022,CREAM);disc(.075,y+.02,.045,.036,.003,TOMATO)
    elif v=='Veggie burger and fries':
        burger(-.035,y,-.01)
        for i in range(10):part(.058+.012*math.cos(i*2),y+.010*(i//4),-.045+.026*(i%4),.070,.010,.011,FRY,'padded',i*47)
        for i in range(3):disc(.0+.03*i,y,.075,.026,.008,TOMATO)
    else:
        corn(-.01,y,-.045,6)
        for i in range(3):pad(-.045+.045*i,y,.035,.036,.016,.062,'f3dfa8',12);part(-.045+.045*i,y+.0155,.035,.030,.002,.007,'9a5a24','box',12)
        for i in range(4):part(.07,y,-.01+.02*i,.032,.014,.028,LEAF,'crown',i*40)


if __name__=='__main__':
    board=menu_art()
    asset('beach_kitchen','Beach kitchen counter','equipment/bar','outdoor beach food counter kitchen pizza fries chips burger veggie vegetarian snack hut stall',kitchen,
          variants=('Coral stripe','Sea stripe'),texture=encoded(board),walk_boxes=[[0,0,W,.70,1.05]])
    asset('outdoor_bin','Outdoor bin','furniture/storage','outdoor bin rubbish trash litter',bin_,variants=('Timber slats','Park green'))
    # Add these plates to the hotel's meals, leaving the others as they are.
    path=root/'props/food/plated_meal.kit'
    kit=json.loads(path.read_text())
    crockery=json.loads((root/'props/dining/dining_plate.kit').read_text())['variants']['Default']['Default']
    for v in MEALS:
        parts.clear();parts.extend(json.loads(json.dumps(crockery)));plate_of(v)
        kit['variants'][v]={'Default':parts.copy()};kit['icons'][v]=thumbnail(parts)
    path.write_text(json.dumps(kit,separators=(',',':'))+'\n')
