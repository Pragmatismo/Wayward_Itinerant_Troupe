"""Things for the beach and the gardens: an outdoor shower, a fingerpost, a clothes stall, a washing line and workout bars.

People walk round and under them. Everything thin and level is also somewhere for a monkey to swing.
Lettering uses the hotel's own fonts from assets_3d/fonts (Open Font Licence). Needs Pillow, fontTools and brotli.
"""
import base64
import io
import json
import math
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
from fontTools.ttLib import TTFont
import garment_art as art
from kit_recipe import asset,part,parts,place,stem,turned

FONTS=Path(__file__).resolve().parents[2]/'fonts'
STEEL,GOLD,CREAM,DARK='a3aba8','cba667','fff0cd','784332'


def font(size,name='nunito-latin-800-normal.woff2'):
    data=io.BytesIO()
    f=TTFont(FONTS/name);f.flavor=None;f.save(data);data.seek(0)
    return ImageFont.truetype(data,size)


def round_x(x,y,z,long,thick,colour):
    """A bar lying along X."""
    stem((x-long/2,y,z),(x+long/2,y,z),thick/2,colour)


# ------------------------------------------------------------------ the shower
SHOWERS={'Teak · four heads':(4,'b87640','7d4e2b',STEEL),'Teak · three heads':(3,'b87640','7d4e2b',STEEL),
         'Sea blue · four heads':(4,'2f8f98','e9f1f0',GOLD),'Sea blue · three heads':(3,'2f8f98','e9f1f0',GOLD)}
ARM=2.06          # the middle of the arms
OUT=.76           # how far out the water falls


def shower(v,s):
    n,wood,trim,metal=SHOWERS[v]
    part(0,0,0,2.06,.036,2.06,'d9ceb6','round')
    part(0,.036,0,1.90,.006,1.90,'c9bda3','round')
    part(0,.042,0,.30,.006,.30,'384347','round')
    part(0,.036,0,.15,2.26,.15,wood,'padded')
    part(0,.036,0,.21,.17,.21,trim,'padded')
    part(0,1.93,0,.185,.035,.185,trim,'padded')
    part(0,2.296,0,.20,.03,.20,trim,'padded')
    part(0,2.326,0,.12,.10,.12,metal,'ball')
    for i in range(n):
        a=i*360/n
        first=len(parts)
        # Built for the one that faces +Z.
        stem((0,ARM,.05),(0,ARM,OUT+.06),.021,metal)
        part(0,ARM-.026,.085,.075,.052,.02,trim)
        part(0,ARM-.085,OUT,.022,.075,.022,metal,'round')
        part(0,ARM-.113,OUT,.15,.030,.15,metal,'round')
        part(0,ARM-.119,OUT,.128,.006,.128,'384347','round')
        # The tap, and somewhere to hang a towel.
        part(0,1.02,.085,.05,.05,.03,metal,'round');parts[-1].extend([.36,0,90])
        part(0,1.012,.112,.10,.018,.018,trim,'padded')
        part(0,1.52,.085,.018,.018,.05,metal,'padded')
        part(0,1.525,.108,.018,.035,.012,metal,'padded')
        for k in range(5):part((k-2)*.108,.042,OUT,.086,.016,.56,wood,'padded')
        for z in (OUT-.2,OUT+.2):part(0,.040,z,.50,.008,.05,trim)
        place(first,(0,0,0),turned(0,a))


# ------------------------------------------------------------------ the fingerpost
#           words, height of the top, which way it points, and its colour
POSTS={
    'Beach and gardens':[('Butterfly garden',2.16,18,'3c7a5a'),('Beach food',1.98,-66,'d9643f'),('Bathrooms',1.80,166,'2f8f98'),('Jetty',1.62,-128,'39618f'),('Reception',1.44,96,'b98a3d')],
    'Round the pool':[('Pool',2.16,-24,'2f8f98'),('Hot tubs',1.98,62,'d9643f'),('Spa',1.80,-158,'7d5a94'),('Bar',1.62,142,'b98a3d'),('Bathrooms',1.44,-92,'3c7a5a')],
    'Sports and games':[('Tennis',2.16,30,'3c7a5a'),('Crazy golf',1.98,-58,'b98a3d'),('Archery',1.80,152,'c0483f'),('Arcade',1.62,-140,'7d5a94'),('Gym',1.44,88,'39618f')],
    'Round the farm':[('Meadow',2.16,-60,'3c7a5a'),('Horses',1.98,40,'b98a3d'),('Kitchen garden',1.80,150,'c0483f'),('The lake',1.62,-140,'2f8f98'),('Cows, mostly',1.44,92,'7d5a94')],
    'Round the harbour':[('Church',2.16,126,'39618f'),('The Mermaid',1.98,35,'c0483f'),('Market',1.80,160,'3c7a5a'),('Harbour light',1.62,-66,'2f8f98'),('Boats',1.44,-156,'b98a3d')],
}
LONG,TALL_=.98,.145


def finger_art(v):
    im=Image.new('RGB',(720,120*len(POSTS[v])));d=ImageDraw.Draw(im)
    for i,(words,_,_,c) in enumerate(POSTS[v]):
        y=i*120
        rgb=tuple(int(c[k:k+2],16) for k in (0,2,4))
        d.rectangle((0,y,720,y+119),fill=rgb)
        # A little grain under the paint.
        for k in range(0,120,4):
            t=.5+.5*math.sin(k*.33+i*2+1.7*math.sin(k*.05))
            d.line([(0,y+k),(720,y+k+3)],fill=tuple(int(q*(.93+.09*t)) for q in rgb),width=3)
        size=76
        while font(size).getlength(words)>640:size-=2
        d.text((360,y+58),words,font=font(size),fill='#fff6e0',anchor='mm')
    return im


def encoded(im):
    out=io.BytesIO();im.convert('RGB').quantize(96,dither=Image.Dither.NONE).save(out,'PNG',optimize=True)
    return base64.b64encode(out.getvalue()).decode()


def post(v,s):
    part(0,0,0,.34,.07,.34,'b9b09c','round')
    part(0,.05,0,.112,2.28,.112,'b98a5c','round')
    part(0,2.33,0,.15,.03,.15,DARK,'round')
    part(0,2.36,0,.11,.10,.11,GOLD,'ball')
    rows=POSTS[v]
    for i,(words,top,yaw,c) in enumerate(rows):
        first=len(parts)
        x=.045+LONG/2
        part(x,top-TALL_,.070,LONG,TALL_,.034,c)
        # The point is a square on its corner.
        side=TALL_/math.sqrt(2)
        part(.045+LONG,top-TALL_/2-side/2,.070,side,side,.034,c);parts[-1].extend([.72,45,0])
        for face,z in ((0,.0876),(180,.0524)):
            part(x,top-TALL_+.003,z,LONG-.012,TALL_-.006,.001,'ffffff','print',face)
            parts[-1].extend([.8,0,0,'atlas',[0,i/len(rows),1,1/len(rows)]])
        part(.085,top-TALL_/2-.012,.090,.024,.024,.010,GOLD,'round');parts[-1].extend([.35,0,90])
        place(first,(0,0,0),turned(0,yaw))


# ------------------------------------------------------------------ the clothes stall
STALLS={'Coral stripe':('e4694f',CREAM,'b87640',('Hawaiian shirt','Summer dress','Beach shorts','Sunset T-shirt')),
        'Sea stripe':('2f8f98',CREAM,'8d6239',('Striped T-shirt','Blouse','Palm board shorts','Tie-dye T-shirt'))}
WIDE,DEEP=2.60,1.20
FRONT,BACK=1.60,1.78       # the two rails


def stall_art(v):
    """The garments side by side with the name board underneath."""
    names=STALLS[v][3];ims=[art.art(n,230) for n in names]
    w=max(sum(i.width+8 for i in ims),900);h=max(i.height for i in ims)
    im=Image.new('RGBA',(w,h+150),(128,120,110,0));at={};x=0
    for n,i in zip(names,ims):
        im.paste(i,(x,0));at[n]=[round(x/w,5),0,round(i.width/w,5),round(i.height/(h+150),5)];x+=i.width+8
    c=STALLS[v][0];d=ImageDraw.Draw(im)
    d.rectangle((0,h+6,w,h+150),fill='#'+c)
    d.rectangle((14,h+18,w-15,h+138),outline='#fff0cd',width=5)
    d.text((w/2,h+80),'Sun & Sarong',font=font(82,'pacifico-latin-400-normal.woff2'),fill='#fff6e0',anchor='mm')
    return im,at,[0,round((h+6)/(h+150),5),1,round(144/(h+150),5)]


def pegged(name,rect,x,top,z):
    w,l=art.size(name)
    return ['cloth','ffffff',round(x,4),round(top-l/2,4),z,round(w,3),round(l,3),.014,0,.96,0,0,{'size':[round(w,3),round(l,3)],'cut':True,'rect':rect,'heap':'wide_a','lie':'hung','rumple':.18}]


def hung(name,rect,x,y,z,turn=0):
    """Something on a hanger, seen from +Z."""
    first=len(parts)
    stem((-.19,-.045,0),(0,.0,0),.006,'8d6239');stem((.19,-.045,0),(0,.0,0),.006,'8d6239')
    stem((0,0,0),(0,.045,0),.004,STEEL)
    parts.append(pegged(name,rect,0,-.012,.008))
    place(first,(x,y-.045,z),turned(0,turn))


STALL={}
def stall(v,s):
    stripe,pale,wood,names=STALLS[v];_,at,board=STALL[v]
    X,Z=WIDE/2-.06,DEEP/2-.06
    for x in (-X,X):
        for z in (-Z,Z):part(x,0,z,.07,2.24,.07,wood)
        part(x,.10,0,.045,.07,DEEP-.18,wood)
        part(x,2.13,0,.05,.08,DEEP-.18,wood)
        part(x,2.24,0,.05,.30,.05,wood)
    for z in (-Z,Z):part(0,2.15,z,WIDE-.12,.08,.05,wood)
    # The awning: a ridge and two slopes, in stripes.
    n=13;w=(WIDE+.16)/n
    for i in range(n):
        x=-(WIDE+.16)/2+w*(i+.5);c=stripe if i%2==0 else pale
        for k in (1,-1):
            slope=math.hypot(DEEP/2+.16,.30)
            part(x,2.40-.009,k*(DEEP/2+.16)/2,w+.001,.018,slope,c);parts[-1].extend([.85,0,k*math.degrees(math.atan2(.30,DEEP/2+.16)),'canvas'])
            part(x,2.10,k*(DEEP/2+.157),w+.001,.15,.014,c,'padded')
    part(0,2.115,DEEP/2+.178,1.02,.17,.018,DARK,'padded')
    part(0,2.123,DEEP/2+.1885,1.0,.154,.001,'ffffff','print');parts[-1].extend([.8,0,0,'atlas',board])
    # Two rails with hardly anything on them.
    for y,z in ((FRONT,.30),(BACK,-.32)):
        round_x(0,y,z,WIDE-.16,.034,STEEL)
        for x in (-X,X):part(x,y-.03,z,.05,.06,.07,wood)
    a,b,c,d=names
    hung(a,at[a],-.92,FRONT-.017,.30)
    hung(b,at[b],.90,BACK-.017,-.32)
    hung(c,at[c],.93,FRONT-.017,.30)
    hung(d,at[d],-.88,BACK-.017,-.32)
    # What there is of the rest of the stock.
    part(-.90,0,-.12,.46,.30,.34,wood,'padded')
    part(-.90,.28,-.12,.40,.03,.28,DARK)
    for i,c in enumerate((stripe,pale,'f2b84b')):part(-.98+i*.085,.30,-.12,.07,.055,.24,c,'padded',i*5-4)
    part(.92,.43,.02,.34,.035,.34,wood,'round')
    for i in range(3):
        a=math.radians(90+i*120);stem((.92+.13*math.cos(a),0,.02+.13*math.sin(a)),(.92+.09*math.cos(a),.44,.02+.09*math.sin(a)),.016,DARK)


# ------------------------------------------------------------------ the washing line
LINES={'Beach towels':'towels','Holiday washing':'clothes','Bare':''}
SPAN,LINE=4.2,1.72
WASHING=('Hawaiian shirt','Palm board shorts','Striped one-piece','Vest')


def washing_art():
    ims=[art.art(n,200) for n in WASHING];w=sum(i.width+8 for i in ims);h=max(i.height for i in ims)
    im=Image.new('RGBA',(w,h),(128,120,110,0));at={};x=0
    for n,i in zip(WASHING,ims):im.paste(i,(x,0));at[n]=[round(x/w,5),0,round(i.width/w,5),round(i.height/h,5)];x+=i.width+8
    return im,at


WASH=washing_art()
def line(v,s):
    for x in (-SPAN/2,SPAN/2):
        part(x,0,0,.24,.05,.24,'b9b09c','round')
        part(x,.03,0,.075,1.80,.075,'8d6239','round')
        part(x,1.78,0,.07,.07,.52,'8d6239','padded')
        part(x,1.83,0,.095,.05,.095,DARK,'round')
        for z in (-.2,.2):part(x,1.69,z,.02,.10,.02,STEEL,'round')
    round_x(0,LINE,0,SPAN-.07,.013,'f3ead0')
    def peg(x):part(x,LINE-.035,0,.014,.06,.022,'d9a15f','padded')
    if v=='Beach towels':
        for x,w,l,a,b in ((-1.52,.62,.80,'2f8f98',CREAM),(1.50,.66,.72,'e4694f','f2b84b')):
            for i in range(6):part(x,LINE-l+i*l/6,0,w,l/6+.001,.016,a if i%2 else b)
            for k in (-.4,.4):peg(x+k*w)
    elif v=='Holiday washing':
        for n,x in zip(WASHING,(-1.55,-1.02,1.10,1.56)):
            w,l=art.size(n)
            parts.append(pegged(n,WASH[1][n],x,LINE-.002,.010))
            for k in (-.3,.3):peg(x+k*min(w,.5))


# ------------------------------------------------------------------ the workout bars
BARS={'Timber':('b87640',DARK,STEEL),'Painted steel':('2f8f98',CREAM,GOLD)}
HIGH=(1.42,1.78,2.14)
BAY=1.34


def bars(v,s):
    wood,trim,metal=BARS[v]
    # Each post is as tall as the higher of the bars it holds.
    for i in range(4):
        x=(i-1.5)*BAY;h=max(HIGH[k] for k in (i-1,i) if 0<=k<3)+.10
        part(x,0,0,.26,.04,.26,'b9b09c','padded')
        part(x,.02,0,.105,h-.02,.105,wood,'padded')
        part(x,h,0,.125,.03,.125,trim,'padded')
    for i,y in enumerate(HIGH):
        x=(i-1)*BAY
        round_x(x,y,0,BAY-.10,.038,metal)
        for k in (-1,1):part(x+k*(BAY/2-.062),y-.035,0,.02,.07,.07,trim)


# ------------------------------------------------------------------ using them
MOVES=Path(__file__).resolve().parents[2]/'animations/default/object'
def borrow(from_,to,change):
    d=json.loads((MOVES/(from_+'.caj')).read_text());d['asset']=to;change(d)
    (MOVES/(to+'.caj')).write_text(json.dumps(d,separators=(',',':'))+'\n')


def rinse():
    """The bathroom shower's own moves, under the head that faces +Z."""
    def change(d):
        off=OUT-.168;d['slots']={'front':{'guest':[0,.045,round(.61+off,3),180]}}
        water=[0,round(ARM-.119,3),OUT]
        for beat in [*d['nodes'].values(),*d['actions'].values()]:
            if 'spray' in beat:beat['spray'][2:]=water
        d['nodes']['washing']['spray'][2:]=water
    borrow('shower_head','outdoor_shower',change)


def rummage():
    """Going through the front rail, as in the hotel shop."""
    def change(d):
        d['slots']={'left':{'guest':[.92,0,.90,180]},'right':{'guest':[-.92,0,.90,180]}}
        d['actions']={'browse':d['actions']['browse']};d['variants']={}
    borrow('holiday_shirts','clothes_stall',change)


# ------------------------------------------------------------------
if __name__=='__main__':
    # Whoever is under a head has the pole behind them.
    pole=[[0,0,.21,.21,2.3]]
    asset('outdoor_shower','Outdoor shower','landscaping/features','outdoor beach pool shower rinse wash sand swim',shower,variants=tuple(SHOWERS),walk_boxes=pole,climb='rough')
    rinse()
    pictures={v:finger_art(v) for v in POSTS}
    asset('finger_post','Fingerpost','decor/signs','outdoor garden beach sign signpost direction arrow pointer way',post,variants=tuple(POSTS),
          texture={v+'|Default':encoded(i) for v,i in pictures.items()},walk_boxes=[[0,0,.30,.30,2.4]])
    rummage()
    STALL.update({v:stall_art(v) for v in STALLS})
    corners=[[x*(WIDE/2-.06),z*(DEEP/2-.06),.08,.08,2.2] for x in (-1,1) for z in (-1,1)]
    asset('clothes_stall','Clothes stall','equipment/retail','outdoor beach market stall shop clothes clothing shirts sarong awning seller',stall,variants=tuple(STALLS),
          texture={v+'|Default':art.encode(STALL[v][0],128) for v in STALLS},walk_boxes=corners+[[0,.30,WIDE-.2,.10,1.62],[0,-.32,WIDE-.2,.10,1.80],[-.90,-.12,.48,.36,.4],[.92,.02,.36,.36,.5]])
    asset('washing_line','Washing line','landscaping/features','outdoor garden beach laundry clothes line rope towels drying pegs',line,variants=tuple(LINES),
          texture={'Holiday washing|Default':art.encode(WASH[0],128)},walk_boxes=[[0,0,SPAN+.1,.24,1.75]])
    asset('workout_bars','Workout bars','equipment/gym','outdoor beach gym exercise pull-up chin-up bars calisthenics fitness',bars,variants=tuple(BARS),
          walk_boxes=[[0,0,3*BAY+.2,.22,2.2]])
