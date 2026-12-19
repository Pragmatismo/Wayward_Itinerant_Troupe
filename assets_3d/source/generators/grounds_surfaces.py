"""Original metre tiles for Wayward. Paths connect at the middle of each tile edge."""
import base64
import io
import math
import numpy as np
from PIL import Image, ImageDraw
from kit_recipe import asset, part, parts

N=256
rng=np.random.default_rng(4483)
y,x=(np.indices((N,N))+.5)/N
tau=math.tau


def jpeg(image):
    out=io.BytesIO()
    image.save(out,format='JPEG',quality=87,subsampling=0)
    return base64.b64encode(out.getvalue()).decode()


def swatch(colour):
    return np.array(list(bytes.fromhex(colour)),dtype=float)


def texture(rgb):
    return Image.fromarray(np.clip(rgb,0,255).astype('uint8'))


def tile(key,title,folder,image,rough=.85):
    if not isinstance(image,Image.Image):
        image=texture(image)
    tint='%02x%02x%02x'%image.resize((1,1)).getpixel((0,0))
    def mesh(v,s):
        part(0,-.1,0,1,.099,1,tint)
        part(0,-.001,0,1,.001,1,'ffffff','floor_print')
        parts[-1].append(rough)
    tags='indoor hotel carpet' if folder=='carpets' else 'outdoor garden '+folder
    asset(key,title,'terrain/'+folder,tags,mesh,placement='surface',texture=jpeg(image))


def fabric(key,title,base,accent,mask):
    yarn=rng.normal(0,6,x.shape)+3*np.sin(x*tau*87)+3*np.cos(y*tau*119)
    tone=swatch(base)+(swatch(accent)-swatch(base))*mask[...,None]
    tile(key,'Carpet · '+title,'carpets',tone+yarn[...,None],.96)


fabric('carpet_pine','Pine pinstripe','204938','69936b',
       np.where((x*5%1)<.045,1.,np.where((x*5%1)<.1,.3,0.)))
fabric('carpet_fern','Forest herringbone','284634','44664c',
       ((y*10+abs(x*6%1-.5)*2)%1<.5).astype(float))
fabric('carpet_midnight','Midnight dash','1b304e','6684a0',
       (((x*8+.5*np.floor(y*8))%1<.12)&(y*8%1<.43)).astype(float))
fabric('carpet_harbour','Deep blue bands','203c61','477291',
       ((x*4%1<.36)*.6+(x*4%1<.055)*.4))
fabric('carpet_sand','Oatmeal basketweave','b69e80','dfcbb2',
       np.where((np.floor(x*8)+np.floor(y*8))%2==0,x*24%1,y*24%1)*.6)
fabric('carpet_clay','Rose diagonal','915858','ce9181',
       np.where((x*6+y*6)%1<.095,.7,.0))


def lawn(base):
    mottling=4*np.sin(tau*(2*x+y))+3*np.cos(tau*(3*y-x))+rng.normal(0,6,x.shape)
    im=texture(swatch(base)+mottling[...,None])
    draw=ImageDraw.Draw(im)
    for _ in range(1800):
        px,py=rng.integers(0,N,2)
        dx,dy=rng.integers(-3,4,2)
        colour=tuple(np.clip(swatch(base)+rng.integers(-23,26),0,255).astype(int))
        draw.line((px,py,px+dx,py+dy),fill=colour)
    return np.asarray(im,dtype=float)


grass=lawn('709749')
tile('lawn_spring','Lawn · spring green','lawns',grass)
tile('lawn_shade','Lawn · shaded emerald','lawns',lawn('477849'))
tile('lawn_stripe','Lawn · mown stripes','lawns',grass+np.where(x<.5,9,-7)[...,None])
soil=texture(swatch('78503a')+rng.normal(0,11,x.shape)[...,None])
grit=ImageDraw.Draw(soil)
for _ in range(840):
    a,b=rng.integers(0,N,2)
    r=rng.integers(1,4)
    grit.ellipse((a,b,a+r,b+r),fill=rng.choice(['#62422e','#905f40','#986e50','#553824']))
tile('garden_soil','Garden soil · loam','lawns',soil)


def joint(t):
    return np.minimum(t%1,1-t%1)


def path(kind,curve):
    # Polar coordinates turn the same cross section through a right angle.
    across=np.hypot(x,y) if curve else x
    along=np.arctan2(y,x)*2/math.pi if curve else y
    edge=abs(across-.5)
    if kind=='flagstone':
        c=across*4+.5*(np.floor(along*4)%2)
        gaps=(joint(c)<.022)|(joint(along*4)<.022)
        centre=swatch('c1af90')+(6*np.cos(8*np.floor(c)+17*np.floor(along*4)))[...,None]
        centre[gaps]=swatch('786f5f')
        trim=swatch('85634b')
    elif kind=='brick':
        c=along*5+.5*(np.floor(across*8)%2)
        gaps=(joint(across*8)<.045)|(joint(c)<.026)
        centre=swatch('b66b4d')+(11*np.cos(27*np.floor(c)+6*np.floor(across*8)))[...,None]
        centre[gaps]=swatch('e4c594')
        trim=swatch('cda478')
    else:
        centre=swatch('d6bf91')+rng.normal(0,16,x.shape)[...,None]
        trim=swatch('958971')
    centre[edge>.302]=trim
    centre[(edge>.302)&(joint(along*9)<.04)]=swatch('635942')
    centre[(abs(edge-.304)<.005)|(abs(edge-.365)<.005)]=swatch('514538')
    centre+=rng.normal(0,4,x.shape)[...,None]
    return np.where((edge<.37)[...,None],centre,grass)


for material in ['flagstone','brick','gravel']:
    for shape in ['straight','curve']:
        tile('path_'+material+'_'+shape,material.title()+' path · '+shape,'paths',
             path(material,shape=='curve'))


for road,base in [('asphalt','48494c'),('weathered','797777')]:
    dust=rng.normal(0,9,x.shape)+3*np.cos(tau*(x*3+y*2))
    surface=swatch(base)+dust[...,None]
    if road=='weathered':
        cracks=abs(np.sin(tau*(2*x+y)+.31*np.cos(32*tau*y)+.15*np.sin(73*tau*x)))
        surface[cracks<.031]-=24
    for marking in ['plain','centre dash','white line','yellow edge','crossing']:
        paint=np.zeros(x.shape,bool)
        if marking=='centre dash':paint=(abs(x-.5)<.055)&(abs(y-.5)<.32)
        if marking=='white line':paint=abs(x-.5)<.055
        if marking=='yellow edge':paint=(abs(x-.11)<.034)|(abs(x-.22)<.034)
        if marking=='crossing':paint=(x>.25)&(x<.75)
        asphalt=surface.copy()
        colour=swatch('e9b547' if marking=='yellow edge' else 'e5e1ce')
        asphalt[paint]=colour+dust[paint,None]*.68
        tile('road_'+road+'_'+marking.replace(' ','_'),'Road · '+road+' · '+marking,'roads',asphalt)


# Original Wayward extensions for reuse in the library and its forks.
# Continue the north/south bond through the junction. Turn the branch at the kerb.
vertical=path('brick',False)
branch=np.rot90(vertical,-1)
tee=vertical.copy()
mouth=(x>.80)&(abs(y-.5)<.37)
tee[mouth]=branch[mouth]
tile('path_brick_tee','Brick path · T junction','paths',tee)

# Use the same edge positions on both tarmac finishes. Fade tyre rub at the
# ends so individual worn patches can be interspersed with clean tiles.
for road,base in [('asphalt','48494c'),('weathered','797777')]:
    dust=rng.normal(0,9,x.shape)+3*np.cos(tau*(x*3+y*2))
    surface=swatch(base)+dust[...,None]
    if road=='weathered':
        cracks=abs(np.sin(tau*(2*x+y)+.31*np.cos(32*tau*y)+.15*np.sin(73*tau*x)))
        surface[cracks<.031]-=24
    def detail(label,paint=False,kerb=False,wear=False):
        rgb=surface.copy()
        if kerb:
            rgb[x<.16]=swatch('b9b2a4')+dust[x<.16,None]*.6
            rgb[(x<.16)&(joint(y*2)<.013)]=swatch('625f5b')
            rgb[abs(x-.16)<.009]=swatch('353536')
            rgb[abs(x-.144)<.007]+=23
        if paint is not False:
            rgb[paint]=swatch('e5e1ce')+dust[paint,None]*.68
        if wear:
            offset=x-.36-.22*y*y
            rub=np.exp(-(offset/.11)**4)*np.sin(math.pi*y)**2
            tread=1+.22*np.sin(180*offset)+.2*np.cos(108*y+abs(offset)*74)
            rgb-=(rub*tread*(28+dust*.65))[...,None]
            for _ in range(34):
                u,v=rng.uniform(.1,.9,2)
                rgb[((x-u+.24*(y-v))/.008)**2+((y-v)/.065)**2<1]-=11
        tile('road_'+road+'_'+label.replace(' ','_'),'Road · '+road+' · '+label,'roads',rgb)
    line=abs(x-.11)<.045
    detail('kerb',kerb=True)
    detail('kerb white',abs(x-.27)<.045,True)
    detail('white edge',line)
    detail('edge dashed',line&(abs(y-.5)<.32))
    detail('parking corner',(line&(y>=.065))|((abs(y-.11)<.045)&(x>=.065)))
    detail('parking tee',line|((abs(y-.5)<.045)&(x>.11)))
    detail('double white',(abs(x-.4)<.04)|(abs(x-.6)<.04))
    detail('chevron',abs(y-.26-abs(x-.5))<.066)
    detail('arrow',((abs(x-.5)<.063)&(y>.32)&(y<.9))|((abs(x-.5)<.8*(y-.08))&(y<.47)))
    detail('scuffed',wear=True)
    detail('worn edge',line,wear=True)
    detail('worn dash',(abs(x-.5)<.055)&(abs(y-.5)<.32),wear=True)

# Narrow pedestrian path with matching brick-path width and segmented edging.
walk=surface.copy()
walk[abs(x-.5)>.302]=vertical[abs(x-.5)>.302]
tile('path_tarmac_straight','Tarmac path · straight','paths',walk)
tile('path_tarmac_scuffed','Tarmac path · scuffed','paths',walk-(
     np.exp(-((x-.5-.06*np.sin(y*tau))/.17)**2)*np.sin(math.pi*y)**2*(27+dust*1.3))[...,None])
