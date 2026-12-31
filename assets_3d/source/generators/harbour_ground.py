"""Metre tiles to pave a harbour with. Each joins up with itself on every side."""
import base64
import io
import numpy as np
from PIL import Image
from kit_recipe import asset, part, parts

N=256
y,x=(np.indices((N,N))+.5)/N


def swatch(c):return np.array(list(bytes.fromhex(c)),float)
def cloud(rng,n):
    a=rng.normal(0,1,(n,n));im=Image.fromarray(np.tile(a,(3,3)).astype('float32')).resize((3*N,3*N),Image.Resampling.BICUBIC)
    return np.asarray(im)[N:2*N,N:2*N]


def tile(key,title,rgb,tags,rough=.86):
    im=Image.fromarray(np.clip(rgb,0,255).astype('uint8'));tint='%02x%02x%02x'%im.resize((1,1)).getpixel((0,0))
    out=io.BytesIO();im.save(out,'JPEG',quality=88,subsampling=0)
    def mesh(v,s):
        part(0,-.1,0,1,.099,1,tint);part(0,-.001,0,1,.001,1,'ffffff','floor_print');parts[-1].append(rough)
    asset(key,title,'terrain/paths','outdoor harbour village street square paving '+tags,mesh,placement='surface',texture=base64.b64encode(out.getvalue()).decode())


def setts(key,title,stone,joint,rows,across,seed,spread=16,moss=0.,groove=False,tags='cobbles setts stone'):
    """Rows of small rounded stones, no two alike."""
    rng=np.random.default_rng(seed)
    bend=.007*np.sin(2*np.pi*x*2+1)+.005*np.sin(2*np.pi*x*5)
    v=((y+bend)%1)*rows;row=v.astype(int)
    shift=rng.uniform(0,1,rows);cuts=[]
    u=np.zeros_like(x);which=np.zeros_like(x);half=np.zeros_like(x)
    for r in range(rows):
        w=rng.uniform(.75,1.25,across);w/=w.sum();edge=np.concatenate([[0],np.cumsum(w)]);m=row==r
        at=(x[m]+shift[r]/across)%1;k=np.clip(np.searchsorted(edge,at,side='right')-1,0,across-1)
        u[m]=(at-edge[k])/w[k]-.5;half[m]=w[k]/2;which[m]=k+r*across
    a=(.5-abs(u))*2*half;b=(.5-abs(v%1-.5))/rows
    # Rounded corners, and a dome on each.
    c=.030;d=np.where((a<c)&(b<c),c-np.hypot(c-a,c-b),np.minimum(a,b))
    tone=rng.uniform(-spread,spread,rows*across)[which.astype(int)];warm=rng.uniform(-7,7,rows*across)[which.astype(int)]
    rise=np.clip((d-.006)/.030,0,1);lit=(1-(1-rise)**2)
    slope=np.where(d<.036,(u*half*2+(v%1-.5)/rows)*-190*(1-rise),0)
    rgb=swatch(stone)+(tone+rng.normal(0,4,x.shape)+5*cloud(rng,24)+7*cloud(rng,5))[...,None]
    rgb=rgb+np.stack([warm,warm*.2,-warm],-1)+(slope+(lit-1)*34)[...,None]
    gap=np.clip(1-(d-.003)/.006,0,1)[...,None]
    dirt=swatch(joint)+(rng.normal(0,7,x.shape)+6*cloud(rng,30))[...,None]
    if moss:
        g=np.clip(cloud(rng,6)*.6+moss,0,1)[...,None];dirt=dirt*(1-g)+swatch('5b6b3a')*g
    rgb=rgb*(1-gap)+dirt*gap
    tile(key,title,rgb,tags)


def slabs(key,title,stone,joint,seed):
    """Big worn slabs, two and a bit to the metre, with the chisel marks still on them."""
    rng=np.random.default_rng(seed);rows=[(0,.44,(.62,.38)),(.44,1.,(.35,.65))]
    d=np.ones_like(x);tone=np.zeros_like(x)
    for lo,hi,w in rows:
        off=.18 if lo else .0
        m=(y>=lo)&(y<hi);at=(x+off)%1
        for l,h in ((0,w[0]),(w[0],1)):
            q=m&(at>=l)&(at<h);d[q]=np.minimum(np.minimum(at-l,h-at),np.minimum(y-lo,hi-y))[q];tone[q]=rng.uniform(-13,13)
    rgb=swatch(stone)+(tone+rng.normal(0,5,x.shape)+6*cloud(rng,30)+8*cloud(rng,6))[...,None]
    rgb+=np.where(d<.018,(d/.018-1)*22,0)[...,None]
    gap=np.clip(1-(d-.004)/.005,0,1)[...,None]
    tile(key,title,rgb*(1-gap)+swatch(joint)*gap,'quay slab granite stone')


setts('harbour_cobbles','Cobbles · harbour grey','8f8d86','57544c',9,7,11,moss=.12)
setts('harbour_cobbles_warm','Cobbles · market square','a8977d','665a49',9,7,12,spread=14)
setts('harbour_cobbles_mossy','Cobbles · back alley','7f8078','4c5038',9,7,13,spread=15,moss=.75)
setts('harbour_slip','Cobbles · slipway','747a70','39422f',6,5,14,spread=12,moss=.9,tags='slipway cobbles stone wet weed boat')
slabs('harbour_slabs','Quay slabs','a5a198','5c5a52',15)
