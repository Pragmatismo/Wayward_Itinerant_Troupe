"""Sunward reception and travel collection. Original metre-scale recipes and print artwork."""
import base64
import io
import math
import random
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageOps
from kit_recipe import asset, part, stem, parts, thumbnail

BRASS='cba667'
STEEL='a3aba8'
WOOD='754735'
OAK='ad7147'
INK='243337'
CREAM='f3e7cc'
RED='ac414b'
TEAL='216762'
BLACK='242626'
TAGS='indoor hotel reception lobby '
STORAGE='furniture/storage'
BAGS='props/luggage'


def encoded(image):
    stream=io.BytesIO()
    if image.mode=='RGB':
        image.quantize(colors=64).save(stream,format='PNG',optimize=True)
    else:
        image.quantize(colors=128).save(stream,format='PNG',optimize=True)
    return base64.b64encode(stream.getvalue()).decode()


def font(size,face='Sans-Bold'):
    return ImageFont.truetype('DejaVu'+face+'.ttf',size)


def frame(width,height,depth,colour):
    part(0,0,depth/2,width,height,depth,colour)
    for sign in [-1,1]:
        part(sign*(width/2-.015),0,depth+.011,.03,height,.022,WOOD)
        part(0,(height-.03 if sign>0 else 0),depth+.011,width-.06,.03,.022,WOOD)


def keys(style,state):
    w,h,columns,rows=(.66,.48,6,3) if style=='Small' else (1.2,.76,12,5)
    frame(w,h,.025,'86593e')
    for j in range(rows):
        y=h-.086-j*.14
        for i in range(columns):
            x=(i-(columns-1)/2)*.09
            part(x,y,.045,.01,.011,.04,BRASS)
            part(x,y,.065,.011,.019,.008,BRASS)
            if state=='Full':
                part(x,y-.041,.058,.006,.05,.006,STEEL)
                part(x-.012,y-.079,.059,.028,.055,.008,TEAL if j%2==0 else RED)
                part(x-.012,y-.068,.064,.021,.023,.003,BRASS)
                part(x+.014,y-.078,.057,.006,.056,.005,BRASS)
                part(x+.02,y-.077,.057,.009,.013,.005,BRASS)
                part(x+.008,y-.029,.058,.022,.007,.007,STEEL)
    part(0,.03,.026,w-.06,h-.06,.001,'ffffff','lettering')


def numbers(style):
    w,h,cols,rows=(600,420,6,3) if style=='Small' else (1140,700,12,5)
    img=Image.new('RGBA',(w,h))
    draw=ImageDraw.Draw(img)
    for j in range(rows):
        for i in range(cols):
            x=w//2+(i-(cols-1)/2)*90
            y=25+j*140
            draw.rounded_rectangle((x-27,y-13,x+27,y+13),4,fill='#e6c382')
            draw.text((x,y),str((j+1)*100+i+1),font=font(17),anchor='mm',fill='#392821')
    return encoded(img)


def key_icon(style):
    parts.clear()
    keys(style,'Full')
    return thumbnail([p for p in parts if p[0]!='lettering'])


key_textures={v:numbers(v) for v in ['Small','Large']}
asset('room_keys','Room key rack',STORAGE,TAGS+'wall keys rack desk',keys,
      variants=('Small','Large'),states=('Full','Empty'),placement='wall',
      texture={v+'|'+s:tex for v,tex in key_textures.items() for s in ['Full','Empty']},
      icon={v:key_icon(v) for v in key_textures})


def lettering(style):
    size=(1300,230)
    text='Sunward Hotel'
    face={'Bold gold':'Sans-Bold','Italic silver':'Serif-Italic','Neon':'Sans-Oblique'}[style]
    face_font=font(154,face)
    bbox=face_font.getbbox(text)
    mask=Image.new('L',(bbox[2]-bbox[0]+8,bbox[3]-bbox[1]+8))
    ImageDraw.Draw(mask).text((4-bbox[0],4-bbox[1]),text,font=face_font,fill=255)
    mask=mask.resize((1216,159),Image.Resampling.LANCZOS)
    result=Image.new('RGBA',size)
    if style=='Neon':
        stroke=ImageOps.invert(mask.filter(ImageFilter.MinFilter(11)))
        from PIL import ImageChops
        tubes=ImageChops.multiply(stroke,mask)
        for radius,colour in [(12,'#ff208a'),(4,'#ff2e97'),(0,'#fff4e8')]:
            glow=tubes.filter(ImageFilter.GaussianBlur(radius))
            result.paste(colour,(42,32,1258,191),glow)
        draw=ImageDraw.Draw(result)
        draw.rounded_rectangle((54,202,1246,208),3,fill='#15f7ef')
    else:
        gold=style=='Bold gold'
        for d in range(8,0,-1):
            result.paste('#825025' if gold else '#48525a',(42+d,31+d,1258+d,190+d),mask)
        metal=Image.new('RGB',mask.size)
        draw=ImageDraw.Draw(metal)
        for y in range(mask.height):
            t=.48+.36*math.cos(y*.055-1)+.14*math.cos(y*.134)
            rgb=(int(190+65*t),int(127+109*t),int(41+107*t)) if gold else (int(132+118*t),int(146+106*t),int(157+96*t))
            draw.line((0,y,1216,y),fill=rgb)
        result.paste(metal,(42,31),mask)
    return result


def wordmark(style,state):
    part(0,0,.004,2.6,.46,.001,'ffffff','neon' if style=='Neon' else 'lettering')


signs={style:lettering(style) for style in ['Bold gold','Italic silver','Neon']}
asset('sunward_lettering','Sunward Hotel lettering','decor/signs',TAGS+'wall sign logo name neon',
      wordmark,variants=tuple(signs),placement='wall',
      texture={v+'|Default':encoded(img) for v,img in signs.items()},
      icon={v:encoded(img.resize((192,34),Image.Resampling.LANCZOS)) for v,img in signs.items()})


def cork_art(state):
    rng=random.Random(118)
    image=Image.new('RGB',(1080,720),'#b87e49')
    draw=ImageDraw.Draw(image)
    for i in range(10400):
        x,y=rng.randrange(1080),rng.randrange(720)
        draw.rectangle((x,y,x+rng.randrange(1,5),y+rng.randrange(1,4)),
                       fill=rng.choice(['#936238','#dfaa6e','#a06c41','#ce965e']))
    def note(x,y,w,h,title,colour,angle,kind=''):
        card=Image.new('RGBA',(w,h),colour)
        pen=ImageDraw.Draw(card)
        pen.text((w/2,25),title,fill='#24383a',anchor='mm',font=font(min(28,int(w*1.32/len(title)))))
        if kind=='tour':
            pen.rectangle((12,51,w-12,h-56),fill='#84ced3')
            pen.ellipse((w-91,72,w-41,122),fill='#ffe3a1' if title!='SUNSET CRUISE' else '#ee8645')
            pen.polygon([(12,h-57),(12,h-154),(w*.42,h-216),(w-12,h-124),(w-12,h-57)],fill='#438278')
            pen.rectangle((12,h-100,w-12,h-56),fill='#287f9b')
            if title=='SUNSET CRUISE':
                pen.polygon([(60,h-98),(176,h-98),(158,h-80),(83,h-80)],fill='#f6e2c4')
                pen.polygon([(96,h-103),(123,h-184),(123,h-103)],fill='#fff4cd')
                pen.polygon([(129,h-103),(129,h-178),(165,h-103)],fill='#ffae6c')
            elif title=='ISLAND WALK':
                pen.line([(88,h-83),(148,h-117),(105,h-144),(132,h-171)],width=9,fill='#ecdbad')
            pen.text((w/2,h-29),'BOOK AT RECEPTION',anchor='mm',font=font(16),fill='#263939')
        elif kind=='rota':
            for i,name in enumerate(['MON','TUE','WED','THU','FRI','SAT','SUN']):
                top=53+39*i
                pen.text((12,top+6),name,font=font(15),fill='#304744')
                for j in range(4):
                    left=65+74*j
                    pen.rectangle((left,top,left+70,top+33),fill=['#e4b68f','#87b9ab','#b0c7d3'][(i+2*j)%3])
                    pen.text((left+35,top+15),['AM','PM','OFF'][(i+2*j)%3],anchor='mm',font=font(14),fill='#263535')
        elif kind=='taxi':
            for j in range(14):
                pen.rectangle((j*17,52+(j%2)*10,j*17+16,61+(j%2)*10),fill='#2c3432')
            pen.text((w/2,102),'24 HOUR SERVICE',anchor='mm',font=font(18),fill='#25393b')
        else:
            for j in range(56,h-15,22):
                pen.line((17,j,rng.randrange(w//2,w-13),j),fill='#57656a',width=3)
        pen.ellipse((w//2-6,2,w//2+6,14),fill='#be3342')
        card=card.rotate(angle,resample=Image.Resampling.BICUBIC,expand=True)
        image.paste(card,(x,y),card)
    if state=='Taxis and excursions':
        note(38,31,306,408,'CORAL BAY','#fff0c8',-5,'tour')
        note(395,59,263,348,'ISLAND WALK','#e6eed5',4,'tour')
        note(741,25,274,406,'SUNSET CRUISE','#ffcd9a',-4,'tour')
        for i,name in enumerate(['PALM TAXI','BAY CABS','TAXI EXPRESS','AIRPORT TAXI']):
            note(25+264*i,506+i%2*43,230,131,name,['#ffda63','#f6f0dd'][i%2],i*3-5,'taxi')
    if state=='Staff memos':
        note(47,51,378,367,'WEEKLY ROTA','#faf4dd',3,'rota')
        note(499,39,246,324,'STAFF MEETING','#f0ede3',-6)
        note(792,68,212,253,'CHECKLIST','#c2dbd8',7)
        for i,title in enumerate(['Keys','Call back','Late shift','Laundry','Stock']):
            note(42+i*204,454-(i%2)*42,163,162,title,['#ffe580','#f4aaa4','#aeceb0'][i%3],i*5-11)
    return encoded(image)


def cork(v,state):
    frame(1.14,.78,.026,'bc8451')
    part(0,.03,.027,1.08,.72,.001,'ffffff','print')


board_states=('Blank','Taxis and excursions','Staff memos')
asset('cork_board','Cork noticeboard','decor/signs',TAGS+'wall board taxi cards excursions notes rota schedule memos',
      cork,states=board_states,placement='wall',texture={'Default|'+s:cork_art(s) for s in board_states})


def leaflets(standing,state):
    base=.635 if standing else 0
    back=-.095 if standing else 0
    if standing:
        for x in [-.273,.273]:
            part(x,0,0,.063,.041,.462,INK,'padded')
            part(x,.041,back+.02,.036,.621,.043,BRASS)
        part(0,.18,back+.02,.542,.032,.023,TEAL)
    frame_z=back+.015
    part(0,base,frame_z,.68,.84,.03,TEAL)
    for x in [-.322,.322]:
        part(x,base,back+.063,.036,.84,.126,WOOD)
    for row in range(3):
        y=base+.022+row*.265
        part(0,y,back+.077,.612,.021,.096,OAK)
        part(0,y+.021,back+.123,.612,.056,.01,BRASS)
        for col in range(4):
            x=(col-1.5)*.149
            if state=='Empty' or (state=='Half-full' and (col+row)%2):continue
            colour=['e77b47','55b6b0','d3a341','a8566a','5684a6'][(col+3*row)%5]
            part(x,y+.021,back+.075,.128,.222,.058,CREAM)
            part(x,y+.021,back+.106,.128,.222,.005,colour)
            part(x,y+.204,back+.11,.101,.014,.004,CREAM)
            part(x,y+.184,back+.11,.072,.006,.004,CREAM)
            part(x+.022,y+.122,back+.111,.045,.045,.004,'ffdd85','ball')
            part(x,y+.08,back+.112,.124,.034,.004,'295f68')
            part(x-.027,y+.095,back+.115,.059,.023,.004,'34785c','box',0)


for standing in [False,True]:
    asset('floor_leaflets' if standing else 'wall_leaflets',
          'Freestanding leaflet rack' if standing else 'Excursion leaflet rack',
          STORAGE,TAGS+'leaflets brochures excursions tours '+('floor' if standing else 'wall'),
          lambda v,s:leaflets(standing,s),states=('Empty','Half-full','Full'),
          placement='object' if standing else 'wall')


def trolley(v,s):
    # Carpeted platform, brass corner towers, two bowed hoops and a rear hanging bar.
    for x in [-.416,.416]:
        for z in [-.239,.239]:
            stem((x,.083,z-.029),(x,.083,z+.029),.083,BLACK)
            stem((x,.083,z-.032),(x,.083,z+.032),.046,STEEL)
            part(x,.084,z,.032,.124,.077,STEEL)
            part(x,.201,z,.079,.08,.079,BRASS)
    part(0,.194,0,1.102,.083,.674,BRASS,'padded')
    part(0,.217,0,1.116,.032,.689,BLACK,'padded')
    part(0,.277,0,1.076,.022,.646,'963943')
    for x in [-.487,.487]:
        for sign in [-1,1]:
            z=sign*.277
            stem((x,.299,z),(x,1.388,z),.021,BRASS)
            for y in [.299,1.322]:
                stem((x,y,z),(x,y+.065,z),.032,BRASS)
        for i in range(14):
            a=i*math.pi/14
            b=(i+1)*math.pi/14
            stem((x,1.388+.277*math.sin(a),.277*math.cos(a)),
                 (x,1.388+.277*math.sin(b),.277*math.cos(b)),.021,BRASS)
        stem((x,.973,-.277),(x,.973,.277),.018,BRASS)
        stem((x,.973,-.167),(x,.973,.167),.024,WOOD)
        part(x,1.671,0,.08,.08,.08,BRASS,'ball')
    stem((-.487,1.388,-.277),(.487,1.388,-.277),.02,BRASS)


asset('bellhop_trolley','Bellhop luggage trolley','furniture/storage',TAGS+'bell-hop cart baggage porter brass',trolley)


def suitcase(style,state):
    width,height,depth,body,trim={
        'Coral spinner':(.456,.645,.275,'ca604c','f5a078'),
        'Ocean ribbed':(.51,.733,.30,'28647c','4c8da0'),
        'Cabin canvas':(.383,.489,.247,'7c8059','b5af82'),
        'Plum weekender':(.442,.584,.28,'643950','b37183'),
        'Vintage leather':(.678,.407,.235,'985233','522f26')
    }[style]
    vintage=style=='Vintage leather'
    floor=0 if vintage else .059
    top=floor+height
    front=depth/2
    part(0,floor,0,width,height,depth,body,'padded')
    if not vintage:
        for x in [-width*.38,width*.38]:
            for z in [-depth*.33,depth*.33]:
                stem((x-.017,.034,z),(x+.017,.034,z),.034,BLACK)
                part(x,.034,z,.038,.04,.042,INK)
        for x in [-.083,.083]:
            part(x,top-.02,-.071,.022,.24,.022,STEEL)
        part(0,top+.204,-.071,.204,.035,.038,INK,'padded')
    for sign in [-1,1]:
        part(sign*(width/2),floor+height/2-.013,0,.005,.026,.012,trim)
        part(sign*(width/2-.001),floor+.042,0,.006,height-.084,.017,INK)
        part(sign*.082,top,.018,.031,.034,.035,BRASS if vintage else trim)
    part(0,top+.028,.018,.189,.024,.034,trim,'padded')
    if vintage:
        for sign in [-1,1]:
            x=sign*.212
            for face in [-1,1]:
                part(x,.012,front*face,.041,height-.024,.01,trim)
                part(x,.238,front*face,.055,.059,.015,BRASS)
                part(x,.25,(front+.009)*face,.037,.039,.006,trim)
            part(x,height,0,.041,.006,depth-.02,trim)
            for y in [0,height-.066]:
                for face in [-1,1]:
                    part(sign*(width/2-.038),y,face*(front-.012),.079,.066,.037,trim,'padded')
        part(0,.14,front+.003,.135,.083,.008,'d6b96e','box',0)
        part(0,.159,front+.009,.10,.04,.005,TEAL)
    elif style=='Plum weekender':
        part(0,floor+.041,front+.015,width-.044,height-.094,.067,trim,'padded')
        for x in [-.126,.126]:
            part(x,floor+.022,front+.049,.034,height-.039,.011,body)
            part(x,floor+.34,front+.059,.045,.052,.013,BRASS)
        part(0,floor+.1,front+.053,.191,.145,.02,body,'padded')
        part(0,floor+.209,front+.065,.152,.009,.004,STEEL)
    elif style=='Cabin canvas':
        for y,h in [(.061,.43),(.56,.29)]:
            part(0,floor+y*height,front+.011,width-.073,height*h,.061,trim,'padded')
            part(0,floor+(y+h-.062)*height,front+.042,width-.119,.012,.007,INK)
            part(width*.27,floor+(y+h-.1)*height,front+.05,.015,.034,.009,BRASS)
        part(0,top-.074,front,.091,.028,.012,CREAM)
    elif style=='Coral spinner':
        for i in range(6):
            for face in [-1,1]:
                part(0,floor+.065+i*.096,front*face,width-.074,.027,.022,trim,'padded')
        part(0,top-.138,front+.018,.116,.038,.018,BRASS,'padded')
    else:
        for i in range(-3,4):
            for face in [-1,1]:
                part(i*width*.111,floor+.055,front*face,.025,height-.11,.023,trim,'padded')
        part(0,top-.145,front+.016,.113,.048,.016,STEEL,'padded')
        part(0,top-.131,front+.026,.068,.014,.004,INK)


asset('suitcase','Suitcase',BAGS,TAGS+'travel luggage baggage case holiday',suitcase,
      variants=('Coral spinner','Ocean ribbed','Cabin canvas','Plum weekender','Vintage leather'))


def rucksack(v,s):
    green='50694b'
    web='364739'
    canvas='8d995c'
    part(0,0,0,.424,.765,.301,green,'padded')
    part(0,.68,0,.46,.143,.34,canvas,'padded')
    part(0,.058,.155,.345,.244,.125,canvas,'padded')
    part(0,.334,.158,.307,.266,.114,'6e834d','padded')
    for sign in [-1,1]:
        x=sign*.124
        part(x,.073,.218,.032,.642,.016,web)
        part(x,.66,.197,.032,.056,.053,web)
        for y in [.181,.524]:
            part(x,y,.228,.047,.057,.021,BLACK)
            part(x,y+.018,.239,.035,.017,.006,STEEL)
        part(sign*.21,.097,0,.109,.23,.231,canvas,'padded')
        part(sign*.207,.294,0,.11,.027,.236,web)
        # Padded shoulder loops, waist belt and external frame.
        stem((x,.1,-.147),(x,.719,-.147),.012,STEEL)
        stem((x,.194,-.15),(x,.49,-.231),.029,web)
        stem((x,.49,-.231),(x,.725,-.15),.029,web)
        part(sign*.165,.093,-.159,.223,.098,.053,web,'padded')
    for x in [-.124,.124]:
        part(x,.277,.194,.032,.068,.058,web)
        part(x,.574,.194,.032,.097,.058,web)
    part(0,.37,.218,.12,.046,.008,OAK)
    part(0,.384,.224,.063,.019,.006,CREAM)
    stem((-.289,.901,0),(.289,.901,0),.083,'be6c3f')
    for x in [-.17,.17]:
        stem((x-.017,.901,0),(x+.017,.901,0),.088,web)
    for x in [-.292,.292]:
        stem((x-.002,.901,0),(x+.002,.901,0),.052,'8f492f')


asset('hiking_pack','Large hiking rucksack',BAGS,TAGS+'hiking pack luggage backpack camping bedroll',rucksack)
