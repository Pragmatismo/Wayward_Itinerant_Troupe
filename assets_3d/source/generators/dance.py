"""Original dance-floor finishes and hotel sound kit. +Z is the audience side."""
import base64
import io
import json
import math
import random

from PIL import Image, ImageDraw
from kit_recipe import asset, part, parts, stem, root

BLACK='181d29'
CAB='303544'
EDGE='505567'
CHROME='a3aba8'
BRASS='cba667'
TAGS='indoor hotel bar dance disco nightclub party stage '
LIGHTS=['fc3e6b','ff8438','ffcb44','42df99','21ccff','5350ed','be49ef','f539aa']


def speaker(mounted,grille):
    z=.247 if mounted else 0
    y=0 if mounted else .066
    if mounted:
        part(0,.064,.014,.267,.472,.028,EDGE)
        part(0,.18,.066,.151,.235,.112,BLACK)
    else:
        for x in (-.209,.209):
            for side in (-1,1):part(x,0,side*.153,.079,.07,.079,BLACK,'round')
    w,h,d=(.4,.62,.316) if mounted else (.56,1.09,.436)
    part(0,y,z,w,h,d,BLACK,'padded')
    front=z+d/2
    part(0,y+.03,front,w-.048,h-.06,.017,CAB)
    for x in (-1,1):
        for top in (-1,1):
            part(x*(w/2-.039),y+h/2+top*(h/2-.042)-.04,z,.081,.08,d+.009,EDGE,'padded')
        part(x*(w/2-.007),y+h*.56,z,.022,.141,.11,EDGE,'padded')
        part(x*w/2,y+h*.58,z,.019,.083,.081,BLACK)
    cones=[(.224,.145),(.482,.076)] if mounted else [(.309,.214),(.763,.174)]
    for cy,r in cones:
        for i,(scale,c) in enumerate([(1,BLACK),(.92,BRASS),(.871,BLACK),(.736,EDGE),(.665,CAB),(.321,BLACK),(.244,EDGE)]):
            a=front+.01+i*.004
            stem((0,y+cy,a),(0,y+cy,a+.006),r*scale,c)
    if not mounted:
        for x in (-.147,.147):stem((x,y+.984,front),(x,y+.984,front+.015),.039,BLACK)
    if grille:
        for i in range(21):
            part(0,y+.061+i*(h-.122)/20,front+.045,w-.078,.012,.01,BLACK)
    part(0,y+.045,front+.056,.087,.025,.009,BRASS)
    part(.088,y+.049,front+.054,.01,.011,.012,'50ffbe','lamp')


def bar(v,s):
    for x in (-.531,.531):
        part(x,.022,.015,.081,.154,.03,EDGE)
        part(x,.078,.076,.03,.052,.122,BLACK)
    part(0,0,.136,1.28,.2,.109,BLACK,'padded')
    for i,c in enumerate(LIGHTS):
        x=(i-3.5)*.154
        stem((x,.10,.177),(x,.10,.23),.074,EDGE)
        stem((x,.10,.222),(x,.10,.241),.067,BLACK)
        for j in range(7):
            a=j*math.pi/3
            part(x+(.037*math.cos(a) if j else 0),.082+(.037*math.sin(a) if j else 0),.244,
                 .033,.033,.015,c if s=='On' else '454556','bulb' if s=='On' else 'ball')


for key,name,wall in [('dance_speaker','Freestanding speaker',False),('dance_wall_speaker','Wall speaker',True)]:
    asset(key,name,'electronics/audio',TAGS+'music speaker audio PA sound',lambda v,s:speaker(wall,v=='Grille'),
          variants=('Exposed cones','Grille'),placement='wall' if wall else 'object')
asset('dance_lights','Coloured light bar','electronics/lighting',TAGS+'colour LED light wall lighting',
      bar,states=('On','Off'),placement='wall')


def tile(key,title,tint,image):
    buf=io.BytesIO()
    image.save(buf,'PNG',optimize=True)
    def mesh(v,s):
        part(0,-.1,0,1,.099,1,tint)
        part(0,-.001,0,1,.001,1,'ffffff','floor_print')
        parts[-1].append(.34)
    folder='terrain/tiles'
    asset(key,'Dance floor · '+title,folder,TAGS+'floor tile',mesh,placement='surface',
          texture=base64.b64encode(buf.getvalue()).decode())
    path=root/folder/(key+'.kit')
    data=json.loads(path.read_text())
    data['stamp']=[[[key,(x+y)%2] for x in range(6)] for y in range(6)]
    data['stamp_title']='Dance floor · 6 × 6 m'
    path.write_text(json.dumps(data,separators=(',',':'))+'\n')


im=Image.new('RGB',(256,256),'#151525')
d=ImageDraw.Draw(im)
for i in range(16):
    x,y=i%4*64,i//4*64
    col=bytes.fromhex(LIGHTS[(i*3+i//4)%8])
    for j in range(28):
        d.rounded_rectangle((x+2+j,y+2+j,x+61-j,y+61-j),3,fill=tuple(min(255,int(n*(.69+.014*j)+j*1.2)) for n in col))
tile('dance_colour','Disco squares','9d54ae',im)
for i in range(4):
    x,y=i%2*128,i//2*128
    d.rectangle((x,y,x+127,y+127),'#3a3446')
    d.rectangle((x+1,y+1,x+126,y+126),'#e7dcc7' if i in (0,3) else '#222336')
    d.rectangle((x+5,y+5,x+122,y+122),outline='#bb9861',width=2)
tile('dance_check','Black and ivory','a79e91',im)
rng=random.Random(728)
for i in range(4):
    for j in range(4):
        square=Image.new('RGB',(64,64),'#653827')
        pen=ImageDraw.Draw(square)
        for k in range(4):
            c=rng.choice(['ae6236','d29356','b77743','bf834d'])
            pen.rectangle((k*16,0,k*16+14,62),'#'+c)
            for a in range(7):
                x=k*16+rng.randrange(2,13)
                y=rng.randrange(55)
                pen.line((x,y,x+1,min(62,y+rng.randrange(7,31))),fill=tuple(n-12 for n in bytes.fromhex(c)))
        im.paste(square.rotate(90*((i+j)%2)),(i*64,j*64))
tile('dance_parquet','Honey parquet','ba7740',im)
