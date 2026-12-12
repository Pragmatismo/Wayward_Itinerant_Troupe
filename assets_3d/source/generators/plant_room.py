"""Original hotel plant-room assets. Run with Python, Pillow and NumPy."""
import base64
import io
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import asset, part, parts

STEEL='a3aba8'
IRON='374446'
BRASS='b99a58'
COPPER='aa7051'
GREEN='477773'
BLUE='607a87'
CREAM='e5dec4'
RED='a64d40'
TAGS='indoor basement boiler-room plant-room hotel maintenance '

def tube(a,b,r,colour):
    dx,dy,dz=(v-u for u,v in zip(a,b))
    length=math.sqrt(dx*dx+dy*dy+dz*dz)
    yaw=math.degrees(math.atan2(-dz,dx))
    tilt=-math.degrees(math.acos(max(-1,min(1,dy/length))))
    centre=[(u+v)/2 for u,v in zip(a,b)]
    parts.append(['round',colour,*centre,2*r,length,2*r,yaw,.48,tilt])

def sphere(x,y,z,w,h,d,c):
    part(x,y-h/2,z,w,h,d,c,'ball')

def dial(x,y,z,r):
    tube((x,y,z),(x,y,z+.023),r,IRON)
    tube((x,y,z+.023),(x,y,z+.026),r*.85,CREAM)
    for i in range(7):
        a=math.radians(-140+i*45)
        dx,dy=math.sin(a)*r,math.cos(a)*r
        tube((x+dx*.59,y+dy*.59,z+.029),(x+dx*.77,y+dy*.77,z+.029),r*.026,IRON)
    tube((x,y,z+.031),(x+r*.43,y+r*.31,z+.031),r*.042,RED)

def plate(x,y,z,w,h):
    part(x,y,z,w,h,.016,IRON)
    for i in range(3):part(x-w*.09,y+h*(.72-i*.2),z+.009,w*(.59-i*.09),.006,.003,CREAM)

def boiler(vertical):
    if vertical:
        part(0,0,0,.9,.12,.9,IRON)
        part(0,.12,0,.86,1.44,.86,GREEN,'round')
        sphere(0,1.56,0,.86,.26,.86,GREEN)
        for y in [.27,.93,1.49]:part(0,y,0,.873,.032,.873,BRASS,'round')
        part(0,1.65,0,.19,.23,.19,IRON,'round')
        part(0,.24,.399,.52,.40,.14,IRON,'padded')
        for i in range(5):part(0,.29+i*.055,.475,.35,.019,.018,STEEL)
        dial(0,1.18,.418,.095)
        for y in [.73,1.34]:
            tube((-.27,y,.29),(-.27,y,.42),.038,BRASS)
        tube((-.27,.73,.42),(-.27,1.34,.42),.017,CREAM)
    else:
        part(0,0,0,1.14,.12,.75,IRON)
        part(0,.12,0,1.10,1.19,.72,BLUE,'padded')
        for x in [-.28,.28]:
            part(x,.2,.361,.529,.78,.028,BLUE)
            for j in range(6):part(x,.27+j*.051,.383,.39,.018,.013,IRON)
            part(x+.18,.78,.386,.025,.14,.03,STEEL)
            part(x,1.29,-.09,.13,.22,.13,COPPER,'round')
        part(0,1.07,.374,.82,.16,.021,IRON)
        dial(-.25,1.15,.389,.059)
        for i,c in enumerate([GREEN,BRASS,RED]):sphere(.06+i*.08,1.15,.394,.035,.035,.02,c)
    plate(0,.71,.435 if vertical else .387,.19,.07)

def vessel():
    for x in [-.20,.20]:part(x,0,0,.075,.27,.36,IRON)
    sphere(0,.32,0,.67,.30,.67,RED)
    part(0,.32,0,.67,.73,.67,RED,'round')
    sphere(0,1.05,0,.67,.30,.67,RED)
    part(0,.66,0,.678,.018,.678,IRON,'round')
    part(0,1.19,0,.09,.09,.09,BRASS,'round')
    plate(0,.77,.336,.17,.073)

def pipe(kind):
    z=.105
    if kind in ['straight','short','tee','valve']:
        half=.25 if kind=='short' else .5
        tube((-half,.08,z),(half,.08,z),.041,COPPER)
        for x in [-half+.105,half-.105]:
            part(x,.05,.036,.046,.06,.072,IRON)
            tube((x-.021,.08,z),(x+.021,.08,z),.048,BRASS)
    if kind=='riser':
        tube((0,0,z),(0,1,z),.041,COPPER)
        for y in [.16,.84]:
            part(0,y-.025,.038,.06,.05,.076,IRON)
            part(0,y-.018,z,.096,.036,.096,BRASS,'round')
    if kind=='tee':
        tube((0,.08,z),(0,.33,z),.041,COPPER)
        part(0,.17,z,.095,.05,.095,BRASS,'round')
    if kind in ['elbow','return']:
        sign=-1 if kind=='return' else 1
        tube((sign*-.25,.08,z),(sign*.10,.08,z),.041,COPPER)
        for i in range(8):
            def bend(k):
                a=k*math.pi/16
                return (sign*(.10+.10*math.sin(a)),.18-.10*math.cos(a),z)
            tube(bend(i),bend(i+1),.041,COPPER)
        tube((sign*.20,.18,z),(sign*.20,.40,z),.041,COPPER)
    if kind=='valve':
        sphere(0,.08,z,.16,.11,.12,BRASS)
        tube((0,.08,z),(0,.17,z+.084),.024,BRASS)
        for i in range(16):
            def rim(k):
                a=k*math.tau/16
                return (.088*math.cos(a),.17+.088*math.sin(a),.204)
            tube(rim(i),rim(i+1),.012,RED)
            if i%4==0:tube((0,.17,.204),rim(i),.007,RED)

def breaker(wide):
    w=.65 if wide else .34
    h=.82 if wide else .48
    part(0,0,.064,w,h,.128,IRON)
    part(0,.015,.132,w-.02,h-.03,.02,'878e87')
    for row in range(2 if wide else 1):
        y=.13+row*.25
        part(0,y,.148,w*.79,.115,.018,IRON)
        n=8 if wide else 4
        for i in range(n):
            x=w*.72*((i+.5)/n-.5)
            part(x,y+.008,.164,w*.65/n,.092,.022,CREAM)
            part(x,y+.051,.179,w*.52/n,.027,.017,RED if i==0 else IRON)
        part(0,y-.039,.147,w*.76,.022,.006,CREAM)
    plate(0,h-.12,.149,w*.48,.084)
    for x in [-1,1]:
        for y in [.027,h-.028]:sphere(x*(w/2-.026),y,.146,.009,.009,.006,IRON)

def pump():
    part(0,0,0,.76,.06,.42,IRON)
    for x in [-.21,.22]:part(x,.06,0,.12,.13,.22,BLUE)
    tube((-.06,.26,0),(.31,.26,0),.138,GREEN)
    tube((.30,.26,0),(.36,.26,0),.145,IRON)
    for i in range(12):
        a=i*math.tau/12
        y,z=.26+.137*math.cos(a),.137*math.sin(a)
        tube((-.02,y,z),(.26,y,z),.011,GREEN)
    sphere(-.18,.245,0,.31,.34,.28,BLUE)
    tube((-.4,.245,0),(-.18,.245,0),.061,BLUE)
    tube((-.405,.245,0),(-.38,.245,0),.097,STEEL)
    part(-.17,.38,0,.11,.10,.11,BLUE,'round')
    part(-.17,.48,0,.18,.023,.18,STEEL,'round')
    part(.10,.39,0,.12,.069,.098,IRON)

def drain():
    part(0,0,0,.41,.012,.41,STEEL)
    part(0,.012,0,.35,.002,.35,IRON)
    for i in range(9):part(-.155+i*.039,.014,0,.019,.003,.335,STEEL)

def encoded(image,fmt):
    buf=io.BytesIO()
    image.save(buf,format=fmt)
    return base64.b64encode(buf.getvalue()).decode()

def floor_texture():
    rng=np.random.default_rng(819)
    size=256
    yy,xx=np.mgrid[:size,:size]*math.tau/size
    value=2.7*np.sin(2*xx+np.cos(yy))+1.8*np.cos(3*yy-xx)+rng.normal(0,4,(size,size))
    rgb=np.array([113,112,102])+value[:,:,None]
    image=Image.fromarray(rgb.clip(0,255).astype('uint8'))
    draw=ImageDraw.Draw(image)
    for _ in range(310):
        x,y=rng.integers(2,253,2)
        col=int(rng.integers(70,154))
        draw.line((x,y,x+int(rng.integers(1,3)),y+1),fill=(col,col,col-6))
    return image

def sign_image(electric):
    img=Image.new('RGB',(384,256),'#ede5ca')
    draw=ImageDraw.Draw(img)
    draw.rounded_rectangle((3,3,380,252),radius=9,outline='#293235',width=6)
    draw.polygon([(192,16),(122,125),(262,125)],fill='#333535')
    draw.polygon([(192,30),(135,117),(249,117)],fill='#ecc94e')
    if electric:
        draw.polygon([(198,48),(180,83),(193,83),(183,107),(210,71),(197,72),(208,48)],fill='#302e2b')
    else:
        for x in [174,190,206]:
            draw.line([(x,98),(x-4,85),(x+4,73),(x,62)],fill='#333535',width=5)
        draw.line((164,105,219,105),fill='#333535',width=6)
    font=ImageFont.truetype('DejaVuSans-Bold.ttf',31)
    for i,line in enumerate(['DANGER','HIGH VOLTAGE'] if electric else ['CAUTION','HOT SURFACE']):
        draw.text((192,152+i*44),line,fill='#292d2e',anchor='mm',font=font)
    return img

def make(key,title,category,placement,draw,tags,texture=None):
    icon=None
    if texture is not None:
        small=texture.copy()
        small.thumbnail((80,80),Image.Resampling.LANCZOS)
        icon=encoded(small,'PNG')
    asset(key,title,category,TAGS+tags,lambda _v,_s:draw(),placement=placement,
          texture=encoded(texture,'PNG' if placement=='wall' else 'JPEG') if texture else None,icon=icon)

for vertical,key,title in [(True,'jacket_boiler','Jacketed vertical boiler'),(False,'cabinet_boiler','Twin-panel heating boiler')]:
    make(key,title,'architecture/plumbing','object',lambda:boiler(vertical),'heating equipment')
make('expansion_vessel','Expansion vessel','architecture/plumbing','object',vessel,'tank heating')
make('circulation_pump','Flanged circulation pump','architecture/plumbing','object',pump,'motor pump heating')
make('plant_drain','Cast floor drain','architecture/plumbing','object',drain,'grate drain')
for kind,title in [('straight','Pipe run · 1 m'),('short','Pipe run · half metre'),('return','Pipe return elbow'),('riser','Pipe riser · 1 m'),('tee','Pipe tee'),('elbow','Pipe elbow'),('valve','Pipe with handwheel valve')]:
    make('plant_pipe_'+kind,title,'architecture/plumbing/pipes','wall',lambda:pipe(kind),'pipe copper wall')
for wide,key,title in [(False,'plant_isolator','Branch breaker box'),(True,'plant_breakers','Distribution breaker cabinet')]:
    make(key,title,'architecture/electrical','wall',lambda:breaker(wide),'electrical switchboard breaker wall')
for electric,key,title in [(False,'hot_surface_sign','Hot surface warning'),(True,'voltage_sign','High voltage warning')]:
    def plaque():
        part(0,0,.007,.36,.24,.014,IRON)
        part(0,0,.0145,.36,.24,.001,'ffffff','print')
    make(key,title,'decor/signs','wall',plaque,'sign warning safety wall',sign_image(electric))
def slab():
    part(0,-.1,0,1,.099,1,'716f67')
    part(0,-.001,0,1,.001,1,'ffffff','floor_print')
make('plant_screed','Plant-room aggregate screed','terrain/concrete','surface',slab,'floor concrete worn',floor_texture())
