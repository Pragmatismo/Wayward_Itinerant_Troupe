"""Sunward gift shop. Original procedural art for Wayward and forks."""
import base64
import io
import math
from PIL import Image, ImageDraw, ImageFont, ImageOps
from kit_recipe import asset, part, parts, stem, leaf, thumbnail

NAVY='203d52'
MINT='6dc9bc'
TEAL='167a78'
RED='ed5944'
GOLD='f9be47'
OAK='b87746'
WOOD='804b34'
WHITE='f6edd9'
STEEL='a3aba8'
INK='283338'
PALETTE=(RED,TEAL,GOLD,NAVY,MINT)
SHOP='indoor hotel shop gift retail souvenir holiday '
PERSONAL='props/personal'
RETAIL='equipment/retail'


def encode(im):
    buf=io.BytesIO()
    im.save(buf,format='PNG',optimize=True)
    return base64.b64encode(buf.getvalue()).decode()


def swatch(im):
    return encode(ImageOps.contain(im,(40,40),Image.Resampling.LANCZOS))


def disc(x,y,z,d,h,c):
    part(x,y,z,d,h,d,c,'round')


def caption(d,x,y,t,n,c):
    d.text((x,y),t,anchor='mm',font=ImageFont.truetype('DejaVuSans-Bold.ttf',n),fill='#'+c)


def palm(x,y,z):
    disc(x,y,z,.111,.015,WOOD)
    disc(x,y+.015,z,.102,.012,GOLD)
    stem((x-.014,y+.026,z),(x+.014,y+.155,z),.009,OAK)
    for i in range(7):
        leaf((x+.014,y+.155,z),i*360/7,58+i%3*15,.079,.036,('327852','5c9b47')[i%2])
    for i in (-1,1):
        part(x+.014+i*.01,y+.134,z+.012,.022,.024,.022,WOOD,'ball')
    part(x-.022,y+.023,z+.019,.043,.032,.032,WHITE,'ball')


def lotion(x,y,z,c):
    part(x,y,z,.056,.024,.037,TEAL,'padded')
    part(x,y+.023,z,.073,.143,.041,c,'padded')
    part(x,y+.161,z,.072,.008,.038,c)
    part(x,y+.052,z+.021,.06,.087,.002,WHITE)
    stem((x,y+.112,z+.022),(x,y+.112,z+.024),.019,GOLD)
    for j,width in enumerate((.046,.031,.038)):
        part(x,y+.08-j*.009,z+.023,width,.005,.002,TEAL if j==0 else NAVY)


def glasses(x,y,z,c):
    for sign in (-1,1):
        xx=x+sign*.037
        part(xx,y,z,.065,.054,.012,c,'ball',0)
        part(xx,y+.005,z+.005,.054,.043,.012,'233443','ball')
        part(xx-.01,y+.033,z+.011,.018,.004,.002,'93cad3')
        stem((x+sign*.068,y+.042,z),(x+sign*.068,y+.04,z-.075),.003,c)
    part(x,y+.032,z,.024,.007,.007,c)


def beach(x,y,z):
    part(x,y,z,.32,.32,.32,'ffffff','printed_ball')


def ball_print():
    im=Image.new('RGB',(384,192),'#'+WHITE)
    d=ImageDraw.Draw(im)
    for i,c in enumerate((RED,WHITE,TEAL,WHITE,GOLD,WHITE)):
        d.rectangle((i*64,10,i*64+63,181),fill='#'+c)
    return encode(im)


def beach_icon():
    im=Image.new("RGBA",(160,160))
    d=ImageDraw.Draw(im)
    d.ellipse((7,7,153,153),fill='#'+WHITE)
    for angle,c in [(20,GOLD),(140,TEAL),(260,RED)]:
        d.pieslice((7,7,153,153),angle,angle+60,fill='#'+c)
    d.ellipse((63,63,97,97),fill='#'+WHITE)
    return swatch(im)


def shelf_icon():
    parts.clear()
    shelves("Beach balls","Stocked")
    for i,r in enumerate(parts):
        if r[0]=="printed_ball":
            r[:2]=["ball",(RED,TEAL,GOLD)[i%3]]
    return thumbnail(parts)


def postcard():
    im=Image.new('RGB',(420,280),'#'+WHITE)
    d=ImageDraw.Draw(im)
    d.rectangle((11,11,409,200),fill='#7cd7dc')
    d.ellipse((255,33,347,125),fill='#ffcf52')
    d.polygon([(11,128),(100,55),(210,133),(280,100),(409,148),(409,195),(11,195)],fill='#347577')
    d.rectangle((11,136,409,202),fill='#17889e')
    d.polygon([(11,165),(125,147),(234,183),(357,171),(409,202),(11,202)],fill='#ffcd7c')
    d.line([(86,180),(112,104),(117,60)],fill='#633935',width=11)
    for dx,dy in [(-83,47),(-72,-16),(-7,-44),(75,-29),(72,42)]:
        d.polygon([(115,60),(115+dx*.65,41+dy*.46),(115+dx,60+dy),(115+dx*.38,66+dy*.45)],fill='#184c47')
    caption(d,210,235,'SUNWARD ISLAND',33,NAVY)
    return im


def textile(kind):
    # Draw the fabric mask separately so motifs and piping follow the cut.
    mask=Image.new('L',(400,480))
    cut=ImageDraw.Draw(mask)
    shirt=kind=='Shirt'
    shorts=kind=='Swim shorts'
    bikini=kind=='Bikini'
    color=WHITE if shirt else TEAL if shorts else RED if bikini else NAVY
    im=Image.new('RGBA',mask.size,'#'+color)
    d=ImageDraw.Draw(im)
    if shirt:
        cut.polygon([(9,163),(65,52),(150,19),(197,48),(250,19),(342,56),(393,167),(331,202),
                     (310,159),(322,453),(90,457),(94,153),(72,198)],255)
    elif shorts:
        cut.polygon([(52,35),(348,43),(387,432),(223,459),(201,327),(175,445),(13,424)],255)
        d.rectangle((0,10,400,82),fill='#193754')
        for sign in (-1,1):
            d.line((200,69,200+sign*28,146),fill='#fff3ce',width=6)
        d.line((10,378,394,406),fill='#ffb749',width=23)
        d.line((10,410,394,438),fill='#fff1dd',width=10)
    elif bikini:
        for sign in (-1,1):
            x=200+sign*81
            cut.polygon([(x,83),(x-75,199),(x-45,221),(x+54,216),(x+74,193)],255)
            cut.line([(x,87),(x+sign*12,21),(x+sign*62,38)],255,9)
        cut.line([(9,149),(53,187),(201,198),(353,183),(390,144)],255,10)
        cut.polygon([(40,278),(204,308),(356,263),(359,308),(284,355),(228,449),(164,450),
                     (115,358),(38,320)],255)
        d.line([(37,297),(204,330),(369,281)],fill='#ffcc59',width=15)
    else:
        cut.polygon([(60,41),(101,25),(156,125),(245,130),(289,23),(339,37),(359,165),
                     (322,253),(363,336),(286,376),(229,465),(170,462),(115,386),(37,343),
                     (76,237),(43,147)],255)
        for y,c in [(148,RED),(183,GOLD),(218,MINT)]:
            d.line((0,y+66,400,y-22),fill='#'+c,width=29)
    for j in range(10):
        for i in range(7):
            x=i*64+30*(j%2)
            y=28+j*51
            if bikini:
                d.ellipse((x-7,y-7,x+7,y+7),fill='#fff8d7')
            elif shirt or (shorts and 120<y<350):
                for a in range(5):
                    dx,dy=11*math.cos(a*math.tau/5),11*math.sin(a*math.tau/5)
                    d.ellipse((x+dx-8,y+dy-8,x+dx+8,y+dy+8),fill='#f1e4a8')
                d.ellipse((x-5,y-5,x+5,y+5),fill='#a14230')
    if shirt:
        d.line((203,46,203,470),fill='#9f9788',width=6)
        for x in (126,274):
            d.polygon([(x,0),(202,45),(x+(-12 if x>200 else 12),119)],fill='#c8bb9a')
        for y in range(127,450,53):d.ellipse((196,y,206,y+10),fill='#423a36')
    im.putalpha(mask)
    return im


cuts={'Swim shorts':(.46,.39),'Bikini':(.43,.62),'One-piece':(.40,.69)}
art={v:textile(v) for v in cuts}
card=postcard()


def swimsuit(v,s):
    w,d=cuts[v]
    part(0,0,0,w,.014,d,'ffffff','fabric')


def shelves(v,s):
    for side in (-1,1):
        part(.582*side,0,0,.036,1.73,.44,OAK)
    part(0,.06,-.203,1.14,1.65,.028,TEAL)
    part(0,.02,0,1.14,.11,.41,WOOD)
    part(0,1.68,0,1.205,.066,.458,OAK)
    for j in range(4):
        h=.145+.386*j
        part(0,h-.038,0,1.14,.038,.44,WHITE)
        part(0,h-.038,.222,1.14,.038,.011,TEAL)
        for i in range(3):
            x=(i-1)*.367
            part(x,h-.033,.229,.083,.024,.003,WHITE)
            part(x,h-.026,.231,.04,.007,.002,NAVY)
            if s=='Empty' or s=='Low' and (i+j)%3:continue
            if v=='Beach balls':beach(x,h,.019)
            if v=='Sun care':
                for k in range(4):lotion(x+(k-1.5)*.085,h,.128,PALETTE[(j+i)%3])
            if v=='Trinkets':
                if j%2:
                    for dx in (-.081,.081):palm(x+dx,h,.084)
                else:
                    for dx in (-.082,.082):
                        disc(x+dx,h,.097,.096,.112,WHITE)
                        disc(x+dx,h+.105,.097,.097,.008,TEAL)
                        disc(x+dx,h+.113,.097,.079,.001,WOOD)
                        part(x+dx+.056,h+.023,.097,.041,.065,.015,WHITE,'padded')
                        stem((x+dx,h+.064,.139),(x+dx,h+.064,.147),.022,RED)
            if v=='Swimwear':
                for k in range(4):
                    part(x,h+.056*k,.035,.316,.056,.297,PALETTE[(i+j+k)%5],'padded')
                    part(x-.093,h+.056*k+.021,.185,.063,.014,.003,WHITE)


def display(v,s):
    part(0,0,0,.58,.066,.484,WOOD,'padded')
    disc(0,.055,0,.079,1.62,STEEL)
    part(0,.335,0,.545,1.403,.089,TEAL)
    part(0,1.715,0,.575,.048,.124,OAK)
    cards=v=='Postcards'
    for i in range(6 if cards else 9):
        y=.388+i*(.216 if cards else .147)
        part(0,y,.096,.555,.018,.135,OAK)
        for j in range(3):
            x=(j-1)*.175
            gone=s=='Empty' or s=='Low' and (i+j)%3
            if cards:
                if gone:continue
                part(x,y+.018,.083,.156,.106,.046,WHITE)
                part(x,y+.018,.107,.155,.105,.001,'ffffff','print')
            else:
                part(x,y+.018,.081,.019,.054,.063,STEEL)
                if not gone:glasses(x,y+.03,.152,PALETTE[(j+i)%5])
        if cards:part(0,y+.035,.123,.542,.009,.009,STEEL)


def rail(v,s):
    for sign in (-1,1):
        x=sign*.79
        part(x,0,0,.086,.055,.53,WOOD,'padded')
        disc(x,.055,0,.041,1.52,STEEL)
    stem((-.82,1.557,0),(.82,1.557,0),.022,STEEL)
    shirts=v=='Holiday shirts'
    count=6 if shirts else 3
    for i in range(count):
        x=(i-2.5)*.25 if shirts else (i-1)*.5
        a=58 if shirts else 0
        stem((x,1.46,0),(x,1.577,0),.007,STEEL)
        for side in (-1,1):
            tip=(x+side*.128,1.36,-side*.205) if shirts else (x+side*.186,1.38,0)
            stem((x,1.47,0),tip,.013,OAK)
        if s=='Empty' or s=='Low' and i%3!=1:continue
        if shirts:
            part(x,.735,0,.663,.756,.035,PALETTE[i%5],'jersey',a)
        else:
            w,h=cuts[v]
            if v=='Bikini':
                stem((x-.166,1.135,0),(x+.166,1.135,0),.007,OAK)
            if v=='Swim shorts':
                stem((x-.192,1.39,0),(x+.192,1.39,0),.008,OAK)
            part(x,1.43-h,0,w,h,.034,'ffffff','jersey',a)


def counter(v,s):
    part(0,0,0,1.68,.105,.58,WOOD)
    part(0,.101,0,1.755,.834,.634,TEAL)
    for i in range(20):part((i-9.5)*.085,.137,.321,.046,.762,.018,OAK)
    part(0,.935,0,1.85,.072,.72,WHITE,'padded')
    part(0,.926,0,1.829,.019,.711,GOLD)
    if v=='With register':
        register(.478,1.007,0)
        stool(*STOOL)


# Whoever is on the till sits here, behind the counter.
STOOL=(.12,-.84)
def stool(x,z):
    disc(x,0,z,.35,.022,INK)
    disc(x,.022,z,.06,.62,STEEL)
    disc(x,.64,z,.20,.03,INK)
    disc(x,.67,z,.345,.022,GOLD)
    disc(x,.688,z,.352,.05,TEAL)
    disc(x,.735,z,.325,.012,TEAL)
    for i in range(16):
        a,b=(math.tau*(i+k)/16 for k in (0,1))
        stem((x+.155*math.cos(a),.335,z+.155*math.sin(a)),(x+.155*math.cos(b),.335,z+.155*math.sin(b)),.011,STEEL)
    for i in range(4):
        a=math.tau*i/4+math.pi/4
        stem((x,.335,z),(x+.155*math.cos(a),.335,z+.155*math.sin(a)),.009,STEEL)


def register(x,y,z):
    part(x,y,z,.431,.097,.397,INK,'padded')
    part(x,y+.011,z-.197,.389,.059,.012,STEEL)
    part(x,y+.097,z,.399,.056,.374,WHITE,'padded')
    part(x,y+.15,z+.105,.395,.113,.149,WHITE,'padded')
    part(x+.066,y+.174,z+.181,.203,.059,.004,INK)
    for i in range(5):part(x+.116-i*.023,y+.19,z+.184,.013,.027,.002,MINT)
    part(x-.124,y+.262,z+.108,.108,.003,.017,INK)
    part(x-.124,y+.265,z+.108,.088,.064,.002,'fff9e7')
    for i in range(8):
        for j in range(4):
            part(x+(i-3.5)*.042,y+.153,z-.006-.044*j,.034,.014,.033,
                 RED if i==7 else TEAL if i<2 else INK)


def bag(v,s):
    for x in (-.139,.139):part(x,0,0,.006,.339,.122,'c79454')
    part(0,0,0,.28,.006,.122,OAK)
    for sign in (-1,1):
        z=sign*.061
        part(0,0,z,.28,.34,.006,'edc185')
        for i in range(12):
            def handle(j):return (.067*math.cos(j*math.pi/12),.316+.127*math.sin(j*math.pi/12),z*1.08)
            stem(handle(i),handle(i+1),.005,TEAL)
        stem((0,.19,z),(0,.19,z*1.09),.066,TEAL)
        part(0,.15,z*1.10,.066,.008,.003,WHITE)


asset('shop_shelves','Gift shop shelves','furniture/storage',SHOP+'sunscreen lotion trinkets souvenirs beach balls swimsuits swimwear mugs',
      shelves,variants=('Beach balls','Sun care','Trinkets','Swimwear'),states=('Stocked','Low','Empty'),
      texture={'Beach balls':ball_print()},icon={'Beach balls':shelf_icon()})
asset('gift_display','Shop display stand',RETAIL,SHOP+'rack stand postcards sunglasses shades',
      display,variants=('Postcards','Sunglasses'),states=('Default','Low','Empty'),texture={'Postcards':encode(card)})
rail_art={'Holiday shirts':textile('Shirt'),**art}
asset('holiday_shirts','Holiday clothing rail',RETAIL,SHOP+'clothing rack shirts tropical swimwear swimsuits',
      rail,variants=tuple(rail_art),states=('Default','Low','Empty'),texture={v:encode(im) for v,im in rail_art.items()},
      icon={v:swatch(im) for v,im in rail_art.items()})
asset('shop_counter','Shop counter','furniture/desks',SHOP+'checkout till cash register',
      counter,variants=('With register','Bare'),
      walk_boxes={'With register':[[0,0,1.85,.72,1.1],[*STOOL,.35,.35,.75]]})
asset('cash_register','Cash register',RETAIL,SHOP+'till checkout',lambda v,s:register(0,0,0))
asset('gift_bag','Paper shopping bag',PERSONAL,SHOP+'bag paper',bag)
asset('sun_lotion','Sun lotion',PERSONAL,SHOP+'sunblock sunscreen beach pool',lambda v,s:lotion(0,0,0,GOLD))
asset('palm_souvenir','Palm tree memento',PERSONAL,SHOP+'palmtree momento ornament trinket',
      lambda v,s:palm(0,0,0))
asset('beach_ball','Beach ball',PERSONAL,SHOP+'outdoor pool inflatable ball',
      lambda v,s:beach(0,0,0),texture=ball_print(),icon=beach_icon())
def loose_card(v,s):
    part(0,0,0,.156,.001,.106,WHITE)
    part(0,.001,0,.155,.001,.105,'ffffff','floor_print')
asset('island_postcard','Island postcard',PERSONAL,SHOP+'post card stationery',loose_card,texture=encode(card),icon=swatch(card))
# The ones on the rack, to pick up and try on. They stand on the nose pads, facing +Z.
asset('beach_shades','Sunglasses',PERSONAL,SHOP+'outdoor beach glasses shades',lambda v,s:glasses(0,0,0,{'Red':RED,'Teal':TEAL,'Gold':GOLD,'Navy':NAVY,'Mint':MINT}[v]),
      variants=('Red','Teal','Gold','Navy','Mint'),grip=[-.068,.03,-.03,0,0,0])
