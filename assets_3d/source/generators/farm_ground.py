"""Ground for a farm: a meadow with things in it, grass that something has been eating, stubble, and a track that was dry once."""
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
import garden_ground as g
from garden_ground import N,colour,lawn,tau,tile,wrapped,x,y

rng=np.random.default_rng(1702)
def dots(rgb,cs,n,r=(3,6)):
    im=Image.fromarray(np.clip(rgb,0,255).astype('uint8'));d=ImageDraw.Draw(im)
    for _ in range(n):
        a,b=(int(v) for v in rng.integers(0,N,2));s=int(rng.integers(*r));wrapped(d,'ellipse',a,b,s,s,fill=tuple(int(v) for v in colour(rng.choice(cs))))
    return np.asarray(im,dtype=float)
def track():
    base=colour('8a6d4c')+(8*np.sin(tau*x)+5*np.sin(tau*(2*y+x)))[...,None]+rng.normal(0,7,x.shape)[...,None];im=Image.fromarray(np.clip(base,0,255).astype('uint8'));d=ImageDraw.Draw(im)
    for _ in range(420):
        a,b=(int(v) for v in rng.integers(0,N,2));r,s=(int(v) for v in rng.integers(3,12,2));wrapped(d,'ellipse',a,b,r,s,fill=tuple(int(v) for v in np.clip(colour(rng.choice(['7a5f41','96795a','a58a68','6c5339']))+rng.integers(-6,7),0,255)))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(1.1)),dtype=float)
def stubble():
    base=colour('c9ab63')+(10*np.sin(tau*8*x))[...,None]+rng.normal(0,7,x.shape)[...,None];im=Image.fromarray(np.clip(base,0,255).astype('uint8'));d=ImageDraw.Draw(im)
    for _ in range(1500):
        a=(int(rng.integers(0,8))*32+int(rng.normal(8,5)))%N;b=int(rng.integers(0,N));t=tuple(int(v) for v in colour(rng.choice(['e3c983','b5944d','d6b970','a3843f'])))
        for i in (-N,0,N):
            for j in (-N,0,N):d.line((a+i,b+j,a+i+int(rng.integers(-2,3)),b+j-int(rng.integers(3,8))),fill=t,width=1)
    return np.asarray(im,dtype=float)
if __name__=='__main__':
    tile('meadow_grass','Meadow','lawns',dots(lawn('77a14a'),['f6f1da','f6f1da','f2cf4a','e9a2b8','a9c46a'],46))
    tile('pasture_grass','Pasture','lawns',dots(lawn('82a854'),['6f9346','97b768','8d9a55'],90,(4,11)))
    tile('farm_track','Farm track','paths',track());tile('stubble','Stubble','lawns',stubble())
