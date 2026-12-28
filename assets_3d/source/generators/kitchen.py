"""Original Wayward catering equipment. Run with Python, Pillow and DejaVu Sans Bold."""
import base64
import io
import math
import random
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import asset, part, parts, stem

STEEL='a3aba8'
LIGHT='cdd3cf'
GREY='606c70'
DARK='343e42'
BLACK='20272a'
RED='b83b32'
GREEN='548051'
CREAM='ece2c8'
OAK='b87c49'
WALNUT='71442e'
BLUE='426c89'
APPLIANCES='electronics/appliances'


def add(key,title,category,tags,make,**options):
    asset(key,title,category,'indoor hotel kitchen '+tags,make,**options)


def disc(x,y,z,d,h,c):
    part(x,y,z,d,h,d,c,'round')


def feet(w,d,h):
    for x in [-w/2+.05,w/2-.05]:
        for z in [-d/2+.05,d/2-.05]:
            disc(x,0,z,.05,.044,DARK)
            disc(x,.044,z,.042,h-.044,STEEL)


def worktop(style,state):
    width=1.8 if style=='Long' else 1.2
    feet(width,.7,.836)
    part(0,.157,0,width-.06,.036,.651,STEEL)
    part(0,.836,0,width,.064,.7,STEEL)
    part(0,.867,.351,width-.01,.005,.003,LIGHT)
    part(0,.9,-.336,width,.119,.028,STEEL)
    part(0,1.019,-.336,width,.009,.029,LIGHT)


def rack(style,state):
    width=1.25 if style.startswith('Wide') else .75
    feet(width,.51,1.865)
    for j in range(5):
        y=.134+.412*j
        part(0,y,0,width,.033,.51,GREY)
        for i in range(12):
            part((i-5.5)*width/12,y+.033,0,width/12-.011,.012,.505,STEEL)
        for z in [-.255,.255]:
            part(0,y,z,width,.047,.013,STEEL)
            part(0,y+.009,z*1.03,width-.12,.007,.006,DARK)
        part(0,y+.046,-.243,width,.05,.015,STEEL)
        if style.endswith('boxes'):
            count=3 if width>1 else 2
            spacing=(width-.16)/count
            for i in range(count):
                x=(i-(count-1)/2)*spacing
                h=.219+.041*((i+j)%4)
                d=.36+.02*((i+2*j)%3)
                base=y+.045
                part(x,base,0,spacing-.016,h,d,['c5925b','ae7b4f','d3aa79'][(i+j)%3])
                part(x,base+h,0,.048,.002,d,'dbb884')
                part(x,base+h-.067,d/2,.048,.067,.002,'dbb884')
                part(x-.039,base+.035,d/2,.123,.073,.003,CREAM)
                for k in range(6):
                    part(x-.083+k*.011,base+.047,d/2+.002,.004+.002*(k%2),.032,.002,DARK)
                part(x+.058,base+.042,d/2,.043,.039,.002,[BLUE,RED,GREEN][j%3])


def dial(x,y,z):
    stem((x,y,z),(x,y,z+.052),.034,BLACK)
    part(x,y,z+.053,.007,.027,.005,CREAM)


def cooker(v,s):
    feet(.9,.79,.15)
    part(0,.132,0,.896,.695,.79,STEEL)
    part(0,.168,.402,.79,.486,.03,DARK)
    part(0,.207,.42,.715,.363,.01,BLACK)
    for y in [.26,.374,.488]:part(0,y,.429,.66,.006,.004,GREY)
    for x in [-.337,.337]:part(x,.594,.45,.028,.036,.092,STEEL)
    part(0,.59,.496,.748,.044,.035,LIGHT,'padded')
    part(0,.689,.4,.87,.117,.02,GREY)
    for i in range(5):dial((i-2)*.166,.746,.408)
    part(0,.827,0,.9,.054,.798,STEEL)
    part(0,.881,-.388,.9,.14,.022,STEEL)
    for x in [-.215,.215]:
        for z in [-.186,.186]:
            disc(x,.881,z,.268,.015,DARK)
            disc(x,.896,z,.155,.019,BLACK)
            disc(x,.915,z,.114,.008,GREY)
            for i in range(6):
                a=i*math.pi/3
                part(x+.115*math.cos(a),.896,z-.115*math.sin(a),.113,.039,.023,BLACK,'box',i*60)
    # What you see when the door is down.
    part(0,.196,.3955,.70,.40,.002,BLACK)
    for y in [.29,.42]:
        for i in range(9):part((i-4)*.078,y,.398,.05,.006,.003,GREY)
    part(0,.575,.398,.62,.008,.003,'e8843a')
# The door is everything on the front below the dials.
DOOR=list(range(9,17))


def microwave(v,s):
    feet(.55,.406,.056)
    # Open cavity with a turntable and separate right-hand control column.
    part(0,.035,0,.566,.036,.417,STEEL)
    part(0,.321,0,.566,.034,.417,STEEL)
    part(-.271,.071,0,.024,.25,.417,STEEL)
    part(.211,.071,0,.144,.25,.417,STEEL)
    part(-.06,.071,-.191,.40,.25,.035,DARK)
    disc(-.06,.071,.01,.316,.013,LIGHT)
    part(-.061,.054,.205,.404,.28,.035,BLACK,'padded')
    part(-.079,.094,.224,.313,.19,.006,DARK)
    for i in range(14):part(-.079,.103+.013*i,.228,.31,.004,.003,BLACK)
    part(.113,.092,.242,.027,.198,.048,LIGHT,'padded')
    part(.211,.259,.214,.105,.063,.014,BLACK)
    for x in [.183,.203,.224,.244]:part(x,.277,.224,.011,.026,.004,'9bd698')
    for i in range(9):part(.177+.034*(i%3),.218-.033*(i//3),.213,.026,.023,.014,GREY)
    part(.211,.08,.215,.10,.041,.017,DARK)
    for side in [-1,1]:
        for i in range(8):part(side*.284,.21+i*.012,-.056,.003,.006,.18,DARK)


def sink(v,s):
    feet(1.72,.74,.84)
    part(0,.14,0,1.65,.04,.683,STEEL)
    part(0,.841,-.353,1.72,.24,.034,STEEL)
    part(0,.844,-.285,1.72,.056,.103,STEEL)
    part(0,.844,.328,1.72,.056,.084,STEEL)
    for side in [-1,1]:
        part(.599*side,.844,.026,.522,.056,.522,STEEL)
        for i in range(8):part(side*(.393+i*.06),.9,.026,.014,.008,.424,LIGHT)
        part(side*.327,.57,.026,.022,.33,.522,STEEL)
        part(0,.57,.026+side*.251,.646,.33,.02,STEEL)
    part(0,.566,.026,.65,.019,.52,GREY)
    disc(0,.585,.026,.093,.005,DARK)
    disc(0,.18,.026,.059,.39,STEEL)
    for x in [-.127,.127]:
        disc(x,.90,-.28,.061,.056,STEEL)
        part(x,.956,-.28,.088,.021,.026,RED if x<0 else BLUE)
    disc(0,.90,-.28,.034,.442,STEEL)
    stem((0,1.326,-.28),(0,1.326,.018),.017,STEEL)
    disc(0,1.249,.018,.035,.094,STEEL)
    disc(0,1.226,.018,.044,.029,DARK)


def dishwasher(v,s):
    feet(.745,.75,.14)
    part(0,.121,0,.742,.759,.732,STEEL)
    part(0,.14,.369,.71,.549,.015,GREY)
    part(0,.148,.379,.692,.532,.013,STEEL)
    for i in range(5):part(0,.20+.021*i,.388,.555,.008,.006,GREY)
    part(0,.708,.372,.695,.121,.022,DARK)
    part(-.163,.734,.389,.205,.065,.008,'82b7a1')
    for i in range(3):
        x=.09+i*.077
        stem((x,.767,.38),(x,.767,.401),.022,[LIGHT,GREEN,RED][i])
    part(0,.88,0,.751,.04,.748,LIGHT)
    part(0,.92,0,.732,.618,.697,STEEL)
    part(0,1.538,0,.748,.038,.715,GREY)
    for side in [-1,1]:
        part(side*.389,.944,-.303,.033,.519,.047,GREY)
        stem((side*.391,1.32,-.306),(side*.391,1.105,.471),.018,LIGHT)
    stem((-.408,1.105,.471),(.408,1.105,.471),.021,BLACK)
    # A rack of plates under the hood, for when it goes up.
    part(0,.925,0,.56,.025,.52,BLUE)
    for i in range(6):
        for c,d,x in (CREAM,.25,0),(BLUE,.238,.007),(CREAM,.225,.0085):
            parts.append(['round',c,round((i-2.5)*.092+x,4),1.07,0,d,.010,d,0,.5,90])
HOOD=[22,23,25,27,28]


def crate(v,s):
    part(0,0,0,.601,.027,.399,OAK)
    for sign in [-1,1]:
        for other in [-1,1]:part(.271*sign,.027,.171*other,.043,.214,.043,'916038')
        for j in range(3):
            part(0,.032+j*.072,sign*.193,.603,.062,.016,OAK)
            part(sign*.293,.032+j*.072,0,.018,.062,.375,'c79357')
    part(0,.027,0,.53,.106,.341,'566437')
    for i in range(12):
        x,z=(i%4-1.5)*.127,(i//4-1)*.118
        part(x,.132,z,.12,.126,.117,['7f9e46','ba4031','d56a2e','577943'][i%4],'ball')
        for angle in range(0,180,60):
            part(x,.245,z,.073,.02,.021,GREEN,'ball',angle)


def rice(v,s):
    part(0,0,0,.392,.492,.292,'d7bc88','padded')
    part(0,.472,0,.349,.097,.197,'c5a778','padded')
    part(0,.55,0,.37,.046,.062,'dfc99e','padded')
    for i in range(16):part((i-7.5)*.021,.568,.032,.012,.004,.003,WALNUT)
    part(0,.112,.148,.295,.247,.003,'ffffff','print')


def plates(v,s):
    for i in range(10):
        disc(0,i*.017,0,.207,.011,'e0d4ba')
        disc(0,i*.017+.011,0,.265,.006,CREAM)
    disc(0,.17,0,.24,.002,BLUE)
    disc(0,.172,0,.231,.002,CREAM)


def pots(v,s):
    for x in [-.551,.551]:part(x,.511,.063,.047,.082,.126,STEEL)
    stem((-.595,.55,.115),(.595,.55,.115),.017,DARK)
    for i,d in enumerate([.25,.19,.3,.23]):
        x=[-.449,-.18,.104,.404][i]
        part(x,.486,.123,.018,.078,.022,STEEL)
        part(x,.201,.128,.036,.309,.036,BLACK)
        depth=.11 if i%2 else .055
        stem((x,.16,.082),(x,.16,.082+depth),d/2,STEEL)
        stem((x,.16,.083+depth),(x,.16,.085+depth),d*.44,DARK if i%2==0 else GREY)
        stem((x,.16,.085+depth),(x,.16,.088+depth),d*.36,BLACK if i%2==0 else LIGHT)


def bin_model(style,state):
    colour={'General':DARK,'Food waste':GREEN,'Recycling':BLUE}[style]
    disc(0,0,0,.38,.059,BLACK)
    disc(0,.059,0,.37,.541,STEEL)
    part(0,.06,-.186,.081,.56,.034,GREY)
    disc(0,.60,0,.396,.048,colour)
    disc(0,.648,0,.347,.011,colour)
    part(0,.026,.215,.14,.029,.125,DARK,'padded')
    for i in range(5):part((i-2)*.023,.056,.234,.008,.003,.053,STEEL)
    part(0,.392,.184,.128,.102,.011,colour)
    for i in range(3):part(0,.412+i*.022,.191,.071-.011*i,.007,.004,CREAM)


def knife_block(v,s):
    part(0,0,0,.226,.21,.152,OAK,'padded')
    part(0,.019,0,.233,.018,.159,WALNUT)
    for i in range(5):
        x,z=(i-2)*.04,(i%2-.5)*.055
        part(x,.21,z,.03,.009,.045,STEEL)
        part(x,.219,z,.023,.125-.009*i,.032,BLACK,'padded')
        for y in [.237,.293]:part(x,y,z+.016,.005,.005,.002,STEEL)


def encode(image,fmt='PNG'):
    stream=io.BytesIO()
    image.save(stream,format=fmt,quality=88)
    return base64.b64encode(stream.getvalue()).decode()


def label(lines,colour):
    im=Image.new('RGB',(420,300),'#f1e7cc')
    draw=ImageDraw.Draw(im)
    draw.rounded_rectangle((4,4,415,295),radius=12,outline='#'+colour,width=9)
    draw.rectangle((10,10,410,111),fill='#'+colour)
    for i,line in enumerate(lines):
        font=ImageFont.truetype('DejaVuSans-Bold.ttf',58)
        if font.getlength(line)>363:
            font=font.font_variant(size=int(58*363/font.getlength(line)))
        draw.text((210,[56,163,235][i]),line,font=font,anchor='mm',fill='#fffaeb' if i==0 else '#273438')
    return im


def plaque(v,s):
    part(0,0,.005,.35,.25,.01,DARK)
    part(0,0,.011,.35,.25,.001,'ffffff','print')


def floor_tile(v,s):
    part(0,-.1,0,1,.099,1,'777971')
    part(0,-.001,0,1,.001,1,'ffffff','floor_print')


def tile_pattern():
    rng=random.Random(836)
    image=Image.new('RGB',(512,512))
    pixels=image.load()
    for y in range(512):
        for x in range(512):
            dx,dy=x%128,y%128
            edge=min(dx,127-dx,dy,127-dy)
            grain=rng.gauss(0,3)
            if edge<2:
                base=(93,100,95)
            else:
                base=(162,177,168) if (x//128+y//128)%2 else (184,193,181)
                grain+=6*math.cos((x+y)*math.pi/8)*math.cos((x-y)*math.pi/8)
                if edge==2:grain+=13 if min(dx,dy)==2 else -17
            pixels[x,y]=tuple(int(c+grain) for c in base)
    return image


add('prep_bench','Stainless prep bench','furniture/tables','work surface freestanding steel',worktop,variants=('Standard','Long'))
add('kitchen_rack','Metal shelving rack','furniture/storage','steel shelves pantry boxes shop stockroom storage',rack,variants=('Wide','Narrow','Wide with boxes','Narrow with boxes'))
add('four_hob_range','Four-hob cooker',APPLIANCES,'industrial gas oven range stove',cooker,
    moving_parts={'door':{'pivot':[0,.172,.402],'indices':DOOR}})
add('microwave','Microwave',APPLIANCES,'oven countertop',microwave,
    moving_parts={'door':{'pivot':[-.263,0,.205],'indices':list(range(14,31))}})


def stockpot(v,s):
    disc(0,0,0,.208,.014,DARK)
    disc(0,.014,0,.228,.145,STEEL)
    disc(0,.155,0,.236,.012,LIGHT)
    disc(0,.167,0,.22,.002,DARK)
    disc(0,.169,0,.209,.002,'b5522c')
    for i in range(12):
        a=i*2.4
        r=.023+.006*i
        disc(r*math.cos(a),.171,r*math.sin(a),.016,.003,['e5c674','528245','f09e2e'][i%3])
    for sign in [-1,1]:
        for z in [-.04,.04]:part(.128*sign,.109,z,.052,.016,.014,LIGHT)
        part(.153*sign,.105,0,.022,.024,.104,BLACK,'padded')


add('stockpot','Stockpot of soup','props/dining','hob saucepan stew',stockpot)
add('washup_sink','Dishwashing sink','architecture/plumbing','steel sink drainers tap',sink)
add('hood_dishwasher','Industrial dishwasher',APPLIANCES,'dish washing hood steel',dishwasher,
    moving_parts={'hood':{'pivot':[0,.92,0],'indices':HOOD}})
add('vegetable_crate','Box of vegetables','props/food','produce crate tomatoes',crate)
add('rice_sack','Sack of rice','props/food','pantry grain bag',rice,texture=encode(label(['RICE','LONG GRAIN','20 kg'],RED)))
add('plate_stack','Stack of plates','props/dining','dining crockery buffet',plates)
add('knife_block','Wooden knife block','props/dining','countertop utensils',knife_block)
add('pedal_bin','Kitchen pedal bin','props/containers','rubbish trash waste',bin_model,variants=('General','Food waste','Recycling'))
add('pots_rail','Pots and pans rack','furniture/storage','wall hanging cookware',pots,placement='wall')
for key,title,lines,colour in [
        ('wash_hands','Hand washing sign',['HYGIENE','WASH YOUR','HANDS'],BLUE),
        ('wet_floor','Wet floor sign',['CAUTION','WET','FLOOR'],'d18a23'),
        ('oven_gloves','Oven gloves sign',['HOT OVENS','WEAR OVEN','GLOVES'],RED)]:
    image=label(lines,colour)
    add(key,title,'decor/signs','wall sign safety hygiene',plaque,placement='wall',
        texture=encode(image),icon=encode(image.resize((84,60))))
add('kitchen_quarry','Kitchen floor · sage grip tiles','terrain/tiles','tiled floor ceramic',floor_tile,
    placement='surface',texture=encode(tile_pattern(),'JPEG'))
