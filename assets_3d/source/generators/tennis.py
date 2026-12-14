"""Original Sunward sports recipes and metric tennis markings, for Wayward and forks."""
import base64
import io
import json
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import asset, part, parts, root, stem

SPORT='props/sports'
KIT='equipment/tennis'
TAGS='outdoor tennis sport sports court '
DARK='213b40'
WHITE='f8f5e4'
STEEL='a3aba8'
YELLOW='d9ee44'
RED='db553b'


def encoded(image,fmt='PNG'):
    buf=io.BytesIO()
    image.save(buf,format=fmt,quality=87,optimize=True)
    return base64.b64encode(buf.getvalue()).decode()


def court(surface):
    # One metre per cell, centre (5.5,12). Distances to the outer edges of lines.
    n=192
    folder='terrain/tennis'
    key='tennis_'+surface.lower()
    rng=np.random.default_rng(487)
    grass=surface=='Grass'
    tint='57894c' if grass else 'bb623c'
    grain=rng.normal(0,8,(n,n))
    if grass:
        grain=(grain+np.roll(grain,1,axis=0))*.86+np.sin(np.arange(n)*math.pi*2/n)*4
    rgb=np.array(list(bytes.fromhex(tint)))+grain[:,:,None]
    rgb=np.clip(rgb,0,255).astype(np.uint8)

    def tile(suffix,title,mask,hidden=False):
        name=key+suffix
        image=Image.fromarray(rgb.copy())
        image.paste((248,245,230),(0,0,n,n),mask)
        def mesh(v,s):
            part(0,-.1,0,1,.099,1,tint)
            part(0,-.001,0,1,.001,1,'ffffff','floor_print')
            parts[-1].append(.95)
        category=folder+"/markings" if hidden else folder
        asset(name,'Tennis · '+surface+' · '+title,category,TAGS+surface.lower(),mesh,
              placement='surface',texture=encoded(image,'JPEG'))
        path=root/category/(name+'.kit')
        if hidden:
            data=json.loads(path.read_text())
            data['stamp_only']=True
            path.write_text(json.dumps(data,separators=(',',':'))+'\n')
        return path

    def mask(rects):
        m=Image.new('L',(n,n))
        d=ImageDraw.Draw(m)
        for x,y,r,b in rects:
            d.rectangle((round(x*n),round(y*n),round(r*n)-1,round(b*n)-1),255)
        return m

    base=tile('','Plain',mask([]))
    vertical=(.475,0,.525,1)
    right=(.475,.475,1,.525)
    tile('_line','Line',mask([vertical]))
    tile('_corner','Corner',mask([(.475,.475,.525,1),right]))
    tile('_tee','T junction',mask([vertical,right]))
    rects=[(5.475,5.6,5.525,18.4)]
    for side in (0,1):
        for x in (.015,.015+1.37):
            x=x if side==0 else 11-x-.05
            rects.append((x,.115,x+.05,23.885))
        y=.115 if side==0 else 23.805
        rects.append((.015,y,10.985,y+.08))
        y=.195 if side==0 else 23.705
        rects.append((5.475,y,5.525,y+.10))
        y=5.6 if side==0 else 18.35
        rects.append((1.385,y,9.615,y+.05))
    # Reuse rotated cells. Only the generic pieces appear in the manual palette.
    lookup={bytes(n*n):[key,0]}
    stamp=[]
    index=0
    for j in range(24):
        row=[]
        for i in range(11):
            local=[(x-i,y-j,r-i,b-j) for x,y,r,b in rects if x<i+1 and r>i and y<j+1 and b>j]
            m=mask(local)
            if m.tobytes() not in lookup:
                index+=1
                suffix='_mark_%02d'%index
                tile(suffix,'Court marking %02d'%index,m,True)
                for turn in range(4):
                    lookup.setdefault(m.rotate(-turn*90).tobytes(),[key+suffix,turn])
            row.append(lookup[m.tobytes()])
        stamp.append(row)
    data=json.loads(base.read_text())
    data['stamp']=stamp
    base.write_text(json.dumps(data,separators=(',',':'))+'\n')


def net(v,s):
    for side in (-1,1):
        x=6.399*side
        part(x,0,0,.24,.046,.27,DARK,'padded')
        part(x,.04,0,.086,1.03,.086,DARK,'round')
        part(x,1.055,0,.097,.025,.097,WHITE,'round')
        part(x,.82,.053,.061,.106,.061,STEEL)
        stem((x,.85,.08),(x+.073,.92,.08),.009,STEEL)
    # A single double-sided printed mesh carries the weave and sagging headband.
    part(0,0,0,12.798,1.07,.001,'ffffff','net')
    part(0,0,0,.051,.917,.022,WHITE)


def weave():
    w,h=4096,344
    im=Image.new('RGBA',(w,h),(28,44,50,0))
    d=ImageDraw.Draw(im)
    def top(x):return int(50*(1-(2*x/w-1)**2))
    for x in range(0,w,13):d.line((x,top(x),x,h-9),'#21343c',2)
    for y in range(18,h-7,13):
        d.line([(x,y+int(top(x)*(h-y)/h)) for x in range(0,w+1,8)],'#21343c',2)
    d.line((0,h-9,w,h-9),'#2c4242',5)
    for x in range(w):d.line((x,top(x),x,top(x)+18),'#f7f3de')
    return im


def bench(v,s):
    for x in (-.73,.73):
        for z in (-.216,.216):
            part(x,0,z,.082,.425,.078,'724128')
            part(x,0,z,.087,.043,.084,DARK)
        part(x,.36,0,.085,.06,.535,'98522e')
        stem((x,.36,-.218),(x,.916,-.329),.034,DARK)
        part(x,.57,.018,.072,.043,.51,'a76a38','padded')
        stem((x,.42,.213),(x,.58,.213),.021,DARK)
    part(0,.186,0,1.50,.085,.056,'724128')
    for x in (-.73,.73):part(x,.18,0,.078,.076,.439,'724128')
    for i in range(5):
        part(0,.421,(i-2)*.104,1.84,.04,.097,['c78346','b97139'][i%2],'padded')
    for i in range(3):
        z=-.205-.027*i
        part(0,.55+.132*i,z,1.84,.117,.046,'bf783f','padded')
        for x in (-.73,.73):stem((x,.61+i*.132,z+.02),(x,.61+i*.132,z+.027),.008,STEEL)


def ball(x,y,z,seam=True):
    part(x,y-.0335,z,.067,.067,.067,YELLOW,'ball')
    if not seam:return
    pts=[]
    for i in range(33):
        a=i*math.pi/16
        b=.72*math.cos(2*a)
        pts.append((x+.0333*math.cos(b)*math.sin(a),y+.0333*math.sin(b),z+.0333*math.cos(b)*math.cos(a)))
    for a,b in zip(pts,pts[1:]):stem(a,b,.00155,WHITE)


def racket(v,s):
    def point(a):return (.129*math.cos(a),.015,-.168+.167*math.sin(a))
    for i in range(32):
        stem(point(i*math.pi/16),point((i+1)*math.pi/16),.0095,RED if i%16<10 else DARK)
    for i in range(-7,8):
        t=i/8
        r=math.sqrt(1-t*t)
        stem((.129*t,.015,-.168-.167*r),(.129*t,.015,-.168+.167*r),.00084,WHITE)
        stem((-.129*r,.016,-.168+.167*t),(.129*r,.016,-.168+.167*t),.00084,WHITE)
    for side in (-1,1):stem((side*.079,.015,-.036),(0,.015,.146),.009,DARK)
    stem((0,.015,.111),(0,.015,.337),.014,WHITE)
    for i in range(12):stem((0,.015,.117+i*.018),(0,.015,.12+i*.018),.015,'b8c3c1')
    stem((0,.015,.327),(0,.015,.345),.015,RED)


def hopper(v,s):
    for sign in (-1,1):
        for z in (-.145,.145):
            stem((.181*sign,0,z),(.181*sign,.73,z),.009,DARK)
        stem((.181*sign,.73,-.145),(.181*sign,.73,.145),.011,DARK)
    part(0,.42,0,.37,.019,.299,DARK)
    for i in range(5):
        y=.455+i*.046
        for sign in (-1,1):
            stem((-.18,y,.145*sign),(.18,y,.145*sign),.005,DARK)
            stem((.181*sign,y,-.145),(.181*sign,y,.145),.005,DARK)
    for i in range(5):
        for sign in (-1,1):stem(((i-2)*.061,.435,sign*.145),((i-2)*.061,.64,sign*.145),.004,DARK)
    if s=='Full':
        for i in range(5):
            for j in range(4):
                for k in range(3):ball((i-2)*.068,.473+k*.067,(j-1.5)*.068,False)


def score(v,s):
    for x in (-.38,.38):
        part(x,0,0,.085,.044,.44,DARK)
        part(x,.04,0,.042,1.37,.04,DARK)
    part(0,.844,0,.94,.55,.049,DARK)
    part(0,.856,.026,.915,.524,.001,'ffffff','print')


def net_icon():
    im=Image.new('RGBA',(120,120))
    d=ImageDraw.Draw(im)
    for i in range(6,115,6):d.line((i,44,i,78),'#283d42',2)
    for y in range(46,79,5):d.line((6,y,114,y),'#283d42',2)
    for x in (5,114):
        d.line((x,36,x,83),'#204844',6)
        d.line((x-5,83,x+5,83),'#204844',5)
    d.line((6,40,60,46,114,40),'#fffae0',6)
    return encoded(im.resize((40,40),Image.Resampling.LANCZOS))


def board(icon=False):
    im=Image.new('RGB',(732,420),'#14483c')
    d=ImageDraw.Draw(im)
    def label(x,y,t,n):
        d.text((x,y),t,fill='#fff5d8',anchor='mm',font=ImageFont.truetype('DejaVuSans-Bold.ttf',n))
    label(366,42,'SUNWARD   /   COURT  1',36)
    for i,t in enumerate(['HOME','GUEST']):
        x=194+i*344
        label(x,115,t,32)
        d.rounded_rectangle((x-151,156,x+151,393),12,fill='#202c38')
        label(x,272,'0',188)
        d.line((x-151,272,x+151,272),'#425563',4)
    return encoded(im.resize((40,24),Image.Resampling.LANCZOS) if icon else im)


for surface in ['Grass','Clay']:court(surface)
asset('tennis_net','Tennis net with posts',KIT,TAGS+'doubles net posts',net,texture=encoded(weave()),icon=net_icon())
asset('tennis_racket','Tennis racket',SPORT,TAGS+'racquet racket',racket)
asset('tennis_ball','Tennis ball',SPORT,TAGS+'ball',lambda v,s:ball(0,.0335,0))
asset('tennis_basket','Tennis ball basket',KIT,TAGS+'basket balls hopper',hopper,states=('Full','Empty'))
asset('tennis_score','Courtside scoreboard',KIT,TAGS+'score board scoreboard',score,texture=board(),icon=board(True))
asset('court_bench','Wooden bench','furniture/seating',TAGS+'park garden patio bench wood',bench)
