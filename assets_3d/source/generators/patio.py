"""Original patio furniture and seamless one-metre paving for Wayward and forks."""
import base64
import io
import math
import numpy as np
from PIL import Image
from kit_recipe import asset, part, parts, stem

TEAK='ad6641'
DARK='75422d'
IVORY='f2e5c6'
BRASS='cba667'
STEEL='a3aba8'
SIDES=(-1,1)


def picnic(v,s):
    wood,frame,canvas=('b77749',DARK,'168482') if v=='Teak and teal' else ('d6a569',IVORY,'bd4933')
    for i in range(6):
        part(0,.722,(i-2.5)*.133,1.94,.054,.126,wood,'padded')
    for side in SIDES:
        x=.712*side
        part(x,.632,0,.095,.09,.76,frame)
        part(x,.337,0,.095,.07,1.66,frame)
        for j in SIDES:
            part(x,0,j*.414,.078,.772,.103,frame)
            parts[-1][3]=.36004
            parts[-1].extend([.8,0,-30*j])
            for y,z in [(.37,.414),(.668,.242)]:
                stem((x,y,z*j),(x+side*.06,y,z*j),.016,STEEL)
        for z in (.596,.757):
            part(0,.407,z*side,1.94,.055,.155,wood,'padded')
    part(0,.776,0,.093,.009,.093,BRASS,'round')
    if s=='None':
        part(0,.785,0,.048,.001,.048,DARK,'round')
        return
    stem((0,.036,0),(0,2.413,0),.022,frame)
    part(0,0,0,.37,.036,.37,'34484a','round')
    radius,edge=(1.22,2.01) if s=='Up' else (.207,1.256)
    part(0,edge,0,radius*2,2.412-edge,radius*2,canvas,'cone')
    if s=='Up':parts[-1].extend([.72,0,0,'canvas'])
    part(0,edge-.065,0,radius*2,.065,radius*2,canvas,'round')
    part(0,edge-.072,0,radius*2+.004,.017,radius*2+.004,IVORY,'round')
    for i in range(8):
        a=i*math.pi/4
        x,z=radius*math.cos(a),radius*math.sin(a)
        stem((0,2.411,0),(x,edge,z),.008,IVORY)
        if s=='Up':
            stem((0,1.782,0),(x*.72,edge-.071,z*.72),.01,STEEL)
    if s=='Down':part(0,1.56,0,.313,.073,.313,IVORY,'round')
    part(0,2.395,0,.077,.075,.077,BRASS,'ball')


asset('picnic_table','Picnic table with benches','furniture/tables',
      'outdoor wooden patio table bar seating picnic garden umbrella parasol pool bench',picnic,
      variants=('Teak and teal','Honey and ivory'),states=('None','Up','Down'))


def paving(key,name,base,cols,rows,stagger,accent=False):
    rng=np.random.default_rng(671)
    y,x=(np.indices((256,256))+.5)/256
    u,v=x*cols,y*rows
    if stagger:u=u+.5*(v.astype(int)%2)
    slab=rng.uniform(-10,10,(rows,cols))[v.astype(int),u.astype(int)%cols]
    grain=rng.normal(0,3.2,x.shape)
    for freq in (4,9,23,59):
        noise=rng.normal(128,3,(freq,freq)).astype('uint8')
        grain+=np.array(Image.fromarray(np.tile(noise,(3,3))).resize((768,768),Image.Resampling.BICUBIC),float)[256:512,256:512]-128
    a,b=(u%1-.5)/cols,(v%1-.5)/rows
    dist=np.minimum(.5/cols-abs(a),.5/rows-abs(b))
    level=slab+grain+np.where(dist<.011,np.where(a+b>0,-19,12),0)
    rgb=np.array(list(bytes.fromhex(base)))+level[:,:,None]
    if accent:
        diamond=abs(a)+abs(b)
        rgb[diamond<.064]=np.array([40,132,142])+grain[diamond<.064,None]
        rgb[diamond<.037]=np.array([249,222,163])+grain[diamond<.037,None]
    rgb[dist<.0045]=np.array([126,121,106])+grain[dist<.0045,None]
    im=Image.fromarray(np.clip(rgb,0,255).astype('uint8'))
    buf=io.BytesIO()
    im.save(buf,'JPEG',quality=89,subsampling=0)
    def mesh(v,s):
        part(0,-.1,0,1,.099,1,base)
        part(0,-.001,0,1,.001,1,'ffffff','floor_print')
        parts[-1].append(.82)
    asset('patio_'+key,'Patio · '+name,'terrain/paths','outdoor patio paver bar pool terrace paving',mesh,
          placement='surface',texture=base64.b64encode(buf.getvalue()).decode())


paving('brick','Bar clay brick','b66e51',3,6,True)
paving('sandstone','Pool sandstone','dfca9f',2,2,False)
paving('inlay','Pool turquoise inlay','dfca9f',2,2,False,True)
