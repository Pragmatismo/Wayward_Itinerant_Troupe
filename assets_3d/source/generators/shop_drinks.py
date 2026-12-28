"""Local drinks for the hotel shop: a stand of island spirits and wine, a glass-door beer
chiller, and the bottles themselves. Every brand is made up. Original procedural art."""
import base64
import io
import math
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import asset, part, parts, stem

NAVY,TEAL,GOLD,RED='203d52','167a78','f9be47','c8412f'
OAK,WOOD,CREAM='b87746','804b34','f6edd9'
STEEL,INK,GLASS='a3aba8','283338','9cbfc1'
TAGS='indoor shop retail alcohol drinks local island '
FULL,LOW,EMPTY='Stocked','Low','Empty'

# Name on the shelf: shape, glass, foil or cap, label, band.
SPIRITS={
    "Captain's Regret dark rum":('rum','5b2c17','3a2418',CREAM,RED),
    'Old Barnacle golden rum':('rum','b4691f','a9763f',CREAM,TEAL),
    "Widow's Cove red wine":('wine','2a2f2b','812e43',CREAM,'812e43'),
    'Low Tide white wine':('wine','c9cf8c','e3dcae',CREAM,TEAL),
    'Second Honeymoon rosé':('wine','e39a8c','f2c9bd',CREAM,'d2607a'),
    'Sunward Reserve champagne':('champagne','163f36','cba667','efd6aa','cba667'),
    'Coconut Kiss liqueur':('flask','f4edde','a9763f',TEAL,GOLD),
    'Mango Indiscretion liqueur':('flask','f1962c','7f2f1c',CREAM,RED),
}
BEERS={
    'Sandy Bottom lager':('c98a24',GOLD,CREAM,TEAL),
    'Palm Reader pale ale':('b8641c','3f8f5a',CREAM,'3f8f5a'),
    'Barnacle Bitter':('764020',RED,'efd6aa',RED),
    'Moonlight Stout':('2b1d18','d8dde0','2f3f63','d8dde0'),
}


def disc(x,y,z,d,h,c):
    part(x,y,z,d,h,d,c,'round')


def shoulder(x,y,z,d,neck,rise,c,steps=4):
    for i in range(steps):
        ratio=math.cos((i+1)*math.pi/(2*steps+2))
        disc(x,y+i*rise/steps,z,neck+(d-neck)*ratio,rise/steps+.001,c)


def spirit(name,x=0,y=0,z=0,plain=False):
    kind,glass,foil,label,band=SPIRITS[name]
    if kind=='flask':
        part(x,y,z,.088,.15,.05,glass,'padded')
        disc(x,y+.146,z,.03,.045,glass)
        disc(x,y+.188,z,.034,.036,foil)
        if plain:return
        part(x,y+.034,z+.0255,.066,.076,.002,label)
        part(x,y+.062,z+.027,.066,.012,.002,band)
        part(x,y+.09,z+.027,.03,.006,.002,INK)
        return
    d,h,rise,top={'rum':(.082,.158,.034,.27),'wine':(.074,.186,.05,.305),'champagne':(.088,.17,.072,.315)}[kind]
    disc(x,y,z,d,h,glass)
    shoulder(x,y+h,z,d,.028,rise,glass,2 if plain else 4)
    disc(x,y+h+rise-.002,z,.028,top-h-rise,glass)
    disc(x,y+top-(.07 if kind=='champagne' else .042),z,.032,.07 if kind=='champagne' else .042,foil)
    if kind=='champagne':part(x,y+top-.012,z,.038,.03,.038,foil,'ball')
    if plain:return
    if kind=='rum':
        # Twine round the neck. It adds two pounds to the price.
        for i in range(3):disc(x,y+h+rise+.003+i*.007,z,.034,.006,'c9a26b')
    disc(x,y+h*.16,z,d+.0014,h*.6,label)
    for k in (.18,.68):disc(x,y+h*k,z,d+.0024,.007,band)
    stem((x,y+h*.49,z+d*.5),(x,y+h*.49,z+d*.5+.0022),d*.2,band)
    part(x,y+h*.28,z+d*.5+.0005,.034,.005,.002,INK)


def beer(name,x=0,y=0,z=0,plain=False):
    glass,cap,label,band=BEERS[name]
    d=.062
    disc(x,y,z,d,.128,glass)
    shoulder(x,y+.128,z,d,.026,.042,glass,2 if plain else 4)
    disc(x,y+.168,z,.027,.052,glass)
    disc(x,y+.214,z,.032,.011,cap)
    if plain:return
    disc(x,y+.022,z,d+.0014,.08,label)
    disc(x,y+.052,z,d+.0024,.024,band)
    disc(x,y+.176,z,.029,.02,label)
    stem((x,y+.064,z+d*.5),(x,y+.064,z+d*.5+.0022),.013,label)


def encode(im):
    buf=io.BytesIO()
    im.save(buf,format='PNG')
    return base64.b64encode(buf.getvalue()).decode()


def board(size,back,ink,big,small,edge):
    im=Image.new('RGB',size,'#'+back)
    d=ImageDraw.Draw(im)
    w,h=size
    d.rounded_rectangle((5,5,w-6,h-6),12,outline='#'+edge,width=4)
    def text(y,t,n):
        f=ImageFont.truetype('DejaVuSansCondensed-Bold.ttf',n)
        while d.textlength(t,font=f)>w-46:
            n-=1;f=ImageFont.truetype('DejaVuSansCondensed-Bold.ttf',n)
        d.text((w/2,y),t,anchor='mm',fill='#'+ink,font=f)
    text(h*.40,big,int(h*.46))
    text(h*.76,small,int(h*.19))
    return encode(im)


def kept(state,row,i):
    """Which bottles are still there when the shelf is running down."""
    return state==FULL or state==LOW and (i*2+row)%5==1


def stand(v,state):
    part(0,0,0,.58,.07,.48,WOOD,'padded')
    part(0,.06,-.215,.54,1.50,.022,TEAL)
    for side in (-1,1):
        part(.272*side,.06,-.03,.034,1.52,.40,OAK)
        for k in range(4):disc(.272*side,.30+k*.37,.172,.02,.02,GOLD)
    rows=[["Widow's Cove red wine",'Low Tide white wine','Second Honeymoon rosé'],
          ['Sunward Reserve champagne'],
          ['Coconut Kiss liqueur','Mango Indiscretion liqueur'],
          ["Captain's Regret dark rum",'Old Barnacle golden rum']]
    for j,names in enumerate(rows):
        y=.085+.372*j
        # Each shelf stands a little forward of the one above.
        depth=.40-.028*j;front=.17-.014*j
        part(0,y-.022,front-depth*.5,.51,.022,depth,OAK)
        part(0,y-.026,front+.004,.51,.052,.014,WOOD)
        part(0,y-.018,front+.012,.40,.03,.002,CREAM)
        for k in range(3):part((k-1)*.13,y-.006,front+.0135,.062,.006,.002,INK if k else RED)
        count=5
        for i in range(count):
            x=(i-(count-1)/2)*.098
            name=names[i*len(names)//count]
            if kept(state,j,i):spirit(name,x,y,front-.062)
            if state==FULL:spirit(name,x,y,front-.17,True)
    part(0,1.565,-.03,.578,.03,.42,OAK)
    part(0,1.595,-.03,.545,.165,.05,WOOD)
    part(0,1.60,-.003,.525,.155,.004,'ffffff','print')


W,D,H=.68,.62,1.93
FRONT=.262
SHELVES=[.27+.315*i for i in range(4)]
def chiller(v,state):
    # The door comes first so that its parts keep their numbers in every state.
    z=FRONT+.020
    part(0,.205,z,.575,1.345,.008,GLASS)
    for x in (-.309,.309):part(x,.165,z,.046,1.425,.034,INK)
    for y in (.165,1.545):part(0,y,z,.572,.045,.034,INK)
    part(.297,.68,z+.036,.02,.44,.022,STEEL,'padded')
    for y in (.70,1.08):part(.297,y,z+.018,.016,.02,.026,STEEL)
    part(-.13,1.36,z+.006,.30,.09,.002,GOLD)
    part(-.13,1.385,z+.0075,.25,.012,.002,NAVY)
    part(-.13,1.41,z+.0075,.20,.018,.002,NAVY)
    # Cabinet
    part(0,0,-.02,.62,.05,.52,INK)
    part(0,.05,0,W,.105,D-.08,NAVY)
    for i in range(12):part(-.264+i*.048,.075,FRONT+.008,.026,.05,.004,STEEL)
    part(0,.15,-.262,W,1.45,.036,'dfe9e6')
    for x in (-.322,.322):part(x,.15,-.01,.036,1.45,.53,NAVY)
    part(0,.15,-.01,.61,.03,.50,'dfe9e6')
    part(0,1.60,0,W,.33,D-.08,NAVY)
    part(0,1.632,FRONT+.012,.64,.268,.006,GOLD)
    part(0,1.638,FRONT+.017,.628,.256,.003,'ffffff','print')
    part(0,1.572,.02,.60,.018,.05,'dffaff','lamp')
    for j,y in enumerate(SHELVES):
        part(0,y-.02,-.01,.605,.018,.47,STEEL)
        part(0,y-.028,.226,.605,.034,.008,CREAM)
        for k in range(4):part((k-1.5)*.145,y-.018,.231,.05,.012,.002,RED)
        names=list(BEERS)
        for i in range(8):
            x=(i-3.5)*.0725
            name=names[(i//2+j)%4]
            if kept(state,j,i):beer(name,x,y,.178)
            if state==FULL:
                beer(name,x,y,.10,True)
                beer(name,x,y,.02,True)


STAND_SIGN=board((1050,310),NAVY,'fbe6b8','FROM THE ISLAND','Rum · Wine · Champagne · Regret',GOLD)
BEER_SIGN=board((980,400),'0f5b66','fff4d8','LOCAL BEERS','Brewed within staggering distance',GOLD)
asset('spirits_display','Local spirits and wine','equipment/retail',TAGS+'spirits rum wine champagne liqueur bottles display rack stand gift souvenir',
      stand,states=(FULL,LOW,EMPTY),texture=STAND_SIGN)
asset('beer_chiller','Local beer chiller','equipment/retail',TAGS+'beer lager ale stout bottles fridge chiller cabinet cold',
      chiller,states=(FULL,LOW,EMPTY),texture=BEER_SIGN,
      moving_parts={'door':{'pivot':[-.332,0,FRONT+.004],'indices':list(range(11))}})
asset('island_spirits','Local spirits and wine','props/food','indoor outdoor alcohol drinks rum wine champagne liqueur bottle local island gift',
      lambda v,s:spirit(v),variants=tuple(SPIRITS),grip=[0,.10,0,0,0,0])
asset('island_beer','Local beer','props/food','indoor outdoor alcohol drinks beer lager ale stout bottle local island',
      lambda v,s:beer(v),variants=tuple(BEERS),grip=[0,.091,0,0,0,0])
