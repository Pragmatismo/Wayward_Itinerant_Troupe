"""Original cabinet prints and metre-scale models for Wayward and its forks."""
import base64
import io
import math
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import asset, part, stem

INK='181925'
GOLD='e2ad46'
RED='9e2338'
JADE='26bbba'
CREAM='ffdf91'
SIDES=(-1,1)


def encode(im):
    out=io.BytesIO()
    im.save(out,'PNG',optimize=True)
    return base64.b64encode(out.getvalue()).decode()


def label(d,y,title,size,fill='white',x=240):
    font=ImageFont.truetype('DejaVuSans-Bold.ttf',size)
    d.text((x,y),title,font=font,anchor='mm',fill=fill,stroke_width=max(1,size//20),stroke_fill='#31162a')


def cherry(d,x,y,r):
    d.line((x,y,x+r*.35,y-r*1.4,x+r,y-r*2),fill='#633633',width=r//5)
    d.ellipse((x-r,y-r,x+r,y+r),'#9e1034','#42112b',3)
    d.ellipse((x-r*.92,y-r*.93,x+r*.8,y+r*.51),'#fa2048')
    d.ellipse((x-r*.62,y-r*.63,x-r*.13,y-r*.27),'#ffd3ad')
    d.ellipse((x-r*.78,y-r*1.91,x+r*.68,y-r*1.31),'#24944b','#144837',2)


def jackpot():
    im=Image.new('RGB',(480,640),'#631535')
    d=ImageDraw.Draw(im)
    for i in range(24):
        d.polygon([(240,200)]+[(240+800*math.cos(a*.131),200+800*math.sin(a*.131)) for a in (2*i,2*i+1)],'#912043')
    for i in range(16):
        for y in (17,622):
            d.ellipse((10+i*30,y-6,22+i*30,y+6),'#fff5a5')
    for x in (113,240,367):
        y=135 if x==240 else 163
        d.ellipse((x-61,y-61,x+61,y+61),'#ffce5e')
        cherry(d,x,y,53)
    label(d,288,'Jackpot',100,'#cd7524')
    label(d,282,'Jackpot',100,'#ffdc55')
    d.rounded_rectangle((16,350,464,594),14,'#241434','#f6b648',5)
    for x in (96,240,384):
        d.rounded_rectangle((x-63,370,x+63,520),9,'#fff1c9')
        cherry(d,x,462,40)
    label(d,557,'CREDIT   020      WIN   500',25,'#fdd955')
    return im


def jim():
    im=Image.new('RGB',(480,640),'#191826')
    d=ImageDraw.Draw(im)
    for i in range(5):
        d.rectangle((0,i*34,479,i*34+31),'#873327','#bc5a37',2)
    label(d,42,"JIM DAMND'S",49,'#ffed94')
    label(d,108,'BATTERING RAM 2',42,'#ffc44e')
    for x in (12,467):
        for y in (13,155):
            d.ellipse((x-6,y-6,x+6,y+6),'#f9b933')
    screen=Image.new('RGB',(108,92),'#618d44')
    p=ImageDraw.Draw(screen)
    p.polygon([(45,0),(63,0),(87,92),(21,92)],'#d89d58')
    for i in range(100):
        x,y=i*31%108,i*13%92
        if abs(x-54)>12+y*.34:
            p.rectangle((x,y,x+2,y+1),'#8abb52')
    for x in (10,93,24,77):
        y=35+(x*23)%44
        p.rectangle((x,y,x+2,y+8),'#5d3b2a')
        p.ellipse((x-5,y-6,x+6,y+4),'#244e33')
        p.ellipse((x-4,y-7,x+4,y),'#479447')
    for x,y,w in ((0,11,108),(30,5,12),(65,5,12)):
        p.rectangle((x,y,x+w,24),'#888396','#413748')
        for a in range(x,x+w,5):
            p.rectangle((a,y-2,a+2,y),'#d2cbb7')
            p.rectangle((a,y+4,a+2,y+6),'#514961')
    p.rectangle((46,11,61,24),'#362432')
    for y in (50,70):
        p.rectangle((38,y,69,y+3),'#633729')
        for x in (35,66):
            p.rectangle((x,y-4,x+6,y+6),'#332438')
            p.rectangle((x+1,y-3,x+5,y+4),'#b4713a')
    p.rectangle((48,38,59,81),'#5c3020')
    p.rectangle((50,39,52,80),'#e58a3b')
    for y in (38,58,76):
        p.rectangle((47,y,60,y+3),'#b4bbc6','#363146')
    for x,y in [(50,43)]+[(x,y) for x in (40,60) for y in (53,63,73)]:
        p.rectangle((x,y,x+6,y+6),'#cc2830' if x==50 else '#273e7a')
        p.rectangle((x+1,y-1,x+5,y+3),'#f5c180')
        p.rectangle((x-1,y-2,x+7,y),'#571c29')
    im.paste(screen.resize((432,368),Image.Resampling.NEAREST),(24,200))
    label(d,601,'PRESS START',27,'#ffeb71')
    return im


def records():
    im=Image.new('RGB',(480,440),'#402733')
    d=ImageDraw.Draw(im)
    for r,c in [(136,'#141925'),(112,'#343241'),(106,'#121422'),(90,'#2f2c35'),(83,'#121422'),(55,'#e75e41'),(10,'#ffc870')]:
        d.ellipse((240-r,150-r,240+r,150+r),c)
    d.line((411,54,388,150,320,190),'#e5bb78',12)
    d.rectangle((307,179,337,200),'#fcab4a')
    label(d,250,'S U N W A V E',39,'#ffcf68')
    for i,name in enumerate(('Blue Bay','Sundown','Sun Trip','Lagoon','Daybreak','Islands','Calypso','Waves','Seaside')):
        x,y=82+158*(i%3),311+48*(i//3)
        d.rectangle((x-72,y-19,x+72,y+19),'#fed992' if i%2 else '#7fe0cd')
        label(d,y,name,19,x=x)
    return im


def base(w,h,d,c):
    part(0,0,0,w-.04,.08,d-.04,INK)
    part(0,.08,0,w,h-.08,d,c)
    part(0,.085,0,w+.01,.026,d+.01,GOLD)


def coins(y,z):
    part(0,y,z,.24,.31,.035,INK,'padded')
    for sign in SIDES:
        x=.058*sign
        part(x,y+.16,z+.021,.071,.111,.014,'9ea0a2')
        part(x,y+.19,z+.03,.013,.06,.006,INK)
        part(x,y+.061,z+.024,.069,.043,.02,RED)


def cabinet(arcade):
    color=INK if arcade else RED
    trim=JADE if arcade else GOLD
    base(.7,1.81,.62,color)
    for side in SIDES:
        part(.34*side,.09,.322,.034,1.72,.04,trim)
        for i in range(3):
            part(.352*side,.12,.21-i*.058,.009,1.63,.029,trim if i!=1 else RED)
    part(0,.919,.313,.648,.864,.001,'ffffff','print')
    part(0,1.79,.02,.735,.052,.73,color)
    part(0,.752,.35,.729,.115,.314,color,'padded')
    part(0,.775,.505,.715,.024,.013,trim)
    coins(.278,.321)
    for i in range(6):
        part(.105+i*.037 if arcade else (i-2.5)*.096,.81,.421,.032 if arcade else .074,.019,.052,
             (RED,CREAM,JADE)[i%3],'round' if arcade else 'padded')
    if arcade:
        part(-.174,.81,.409,.098,.018,.098,INK,'round')
        stem((-.174,.825,.409),(-.174,.916,.409),.011,'a3aba8')
        part(-.174,.891,.409,.064,.064,.064,'e93532','ball')
    else:
        stem((.35,1,.12),(.433,1,.12),.051,GOLD)
        stem((.416,1,.12),(.416,1.34,.27),.018,'a3aba8')
        part(.416,1.30,.27,.096,.096,.096,'ef3439','ball')


def jukebox(v,s):
    base(.82,1.04,.48,'733128')
    for z,r,c in [(0,.41,'733128'),(.251,.389,GOLD),(.254,.364,INK)]:
        stem((0,1.04,z-.24 if z==0 else z-.01),(0,1.04,z+.24 if z==0 else z+.01),r,c)
    part(0,.09,.247,.78,.95,.028,INK)
    for radius,c in ((.378,CREAM),(.329,JADE),(.283,'fc6145')):
        for sign in SIDES:
            stem((sign*radius,.12,.29),(sign*radius,1.04,.29),.021,c)
        def point(i):
            return (radius*math.cos(i*math.pi/20),1.04+radius*math.sin(i*math.pi/20),.29)
        for i in range(20):
            stem(point(i),point(i+1),.021,c)
    part(0,.674,.273,.497,.456,.001,'ffffff','print')
    part(0,.588,.3,.542,.064,.116,GOLD,'padded')
    for i in range(12):
        part((i-5.5)*.04,.65,.325,.031,.015,.046,CREAM if i%2 else RED)
    for i in range(-5,6):
        stem((i*.042,.145,.274),(-i*.042,.57,.274),.006,GOLD)
        stem((i*.042,.145,.27),(i*.042,.57,.27),.007,'ad623b')
    stem((0,.36,.28),(0,.36,.309),.09,GOLD)
    stem((0,.36,.31),(0,.36,.32),.063,RED)


controls={
    'arcade_jim':{'stick':{'pivot':[-.174,.825,.409],'indices':[29,30]}},
    'fruit_machine':{'lever':{'pivot':[.416,1,.12],'indices':[29,30]}}
}
for key,title,tags,make,im in [
    ('fruit_machine','Fruit machine · Jackpot','slot cherries casino',lambda v,s:cabinet(False),jackpot()),
    ('arcade_jim','Arcade machine · Jim Damnd’s Battering Ram 2','jim damnd retro arcade',lambda v,s:cabinet(True),jim()),
    ('jukebox','Jukebox','music records retro',jukebox,records())]:
    icon=Image.new('RGBA',(48,48))
    pen=ImageDraw.Draw(icon)
    music=key=='jukebox'
    pen.rounded_rectangle((7,2,41,46),16 if music else 2,'#241829','#e7ab51',2)
    icon.paste(im.resize((28,22 if music else 30),Image.Resampling.LANCZOS),(10,10 if music else 5))
    pen.rectangle((8,34,40,36),'#f4ca72')
    asset(key,title,'equipment/games','indoor hotel bar games '+tags,make,texture=encode(im),icon=encode(icon),moving_parts=controls.get(key))
