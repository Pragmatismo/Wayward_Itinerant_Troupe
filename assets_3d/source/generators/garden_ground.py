"""Ground for a country house: raked gravel, and a lawn in two shades to lay in broad mown bands."""
import base64
import io
import math
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from kit_recipe import asset,part,parts

N=256
rng=np.random.default_rng(1911)
y,x=(np.indices((N,N))+.5)/N
tau=math.tau

def colour(c):return np.array(list(bytes.fromhex(c)),dtype=float)

def tile(key,title,folder,rgb,rough=.95):
    image=Image.fromarray(np.clip(rgb,0,255).astype('uint8'));out=io.BytesIO();image.save(out,format='JPEG',quality=87,subsampling=0)
    tint='%02x%02x%02x'%image.resize((1,1)).getpixel((0,0))
    def mesh(v,s):
        part(0,-.1,0,1,.099,1,tint);part(0,-.001,0,1,.001,1,'ffffff','floor_print');parts[-1].append(rough)
    asset(key,title,'terrain/'+folder,'outdoor garden country house estate '+folder,mesh,placement='surface',texture=base64.b64encode(out.getvalue()).decode())

def wrapped(draw,shape,a,b,r,s,**k):
    for i in (-N,0,N):
        for j in (-N,0,N):getattr(draw,shape)((a+i,b+j,a+i+r,b+j+s),**k)

def gravel():
    base=colour('cdb687')+4*np.sin(tau*(x+y))[...,None]+rng.normal(0,6,x.shape)[...,None]
    im=Image.fromarray(np.clip(base,0,255).astype('uint8'));d=ImageDraw.Draw(im)
    for _ in range(2600):
        a,b=rng.integers(0,N,2);r,s=rng.integers(2,6,2);c=colour(rng.choice(['cdb687','dcc79c','bba377','e6d6b0','b39a70','c9b48c']))+rng.integers(-8,9)
        wrapped(d,'ellipse',int(a),int(b)+1,int(r),int(s),fill=(150,128,90));wrapped(d,'ellipse',int(a),int(b),int(r),int(s),fill=tuple(int(v) for v in np.clip(c,0,255)))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(.5)),dtype=float)

def lawn(c):
    im=Image.fromarray(np.clip(colour(c)+(3*np.sin(tau*(2*x+y))+2*np.cos(tau*(3*y-x)))[...,None]+rng.normal(0,5,x.shape)[...,None],0,255).astype('uint8'));d=ImageDraw.Draw(im)
    for _ in range(1800):
        a,b=(int(v) for v in rng.integers(0,N,2));e,f=(int(v) for v in rng.integers(-3,4,2));t=tuple(int(v) for v in np.clip(colour(c)+rng.integers(-14,15),0,255))
        for i in (-N,0,N):
            for j in (-N,0,N):d.line((a+i,b+j,a+i+e,b+j+f),fill=t)
    return np.asarray(im,dtype=float)

if __name__=='__main__':
    tile('path_gravel_raked','Gravel · raked','paths',gravel())
    tile('lawn_fine_light','Fine lawn · mown away from you','lawns',lawn('7fa656'))
    tile('lawn_fine_dark','Fine lawn · mown towards you','lawns',lawn('6d9649'))
