"""What a river is lying on: stones with weed between them, and the mud at the side that everybody has been in and out by."""
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from garden_ground import N,colour,lawn,tau,tile,wrapped,x,y

rng=np.random.default_rng(611)
pick=lambda cs,j=6:tuple(int(v) for v in np.clip(colour(rng.choice(cs))+rng.integers(-j,j+1),0,255))
def stones():
    base=colour('7d7455')+(7*np.sin(tau*(x+y)))[...,None]+rng.normal(0,7,x.shape)[...,None];im=Image.fromarray(np.clip(base,0,255).astype('uint8'));d=ImageDraw.Draw(im)
    for big,n in (((3,7),420),((8,15),90),((14,22),16)):
        for _ in range(n):
            a,b=(int(v) for v in rng.integers(0,N,2));r,s=(int(v) for v in rng.integers(*big,2));s=max(3,int(s*.8));c=pick(['9c957f','857c66','b0a68a','6f6a58','a58a68','8b9078'],9);wrapped(d,'ellipse',a+2,b+2,r,s,fill=tuple(int(v*.55) for v in c));wrapped(d,'ellipse',a,b,r,s,fill=c);wrapped(d,'ellipse',a-r//4,b-s//3,max(1,r//2),max(1,s//3),fill=tuple(min(255,int(v*1.12)) for v in c))
    for _ in range(70):
        a,b=(int(v) for v in rng.integers(0,N,2));t=pick(['5c7a3c','6e8f48','4a6634'])
        for i in (-N,0,N):
            for j in (-N,0,N):d.line([(a+i,b+j),(a+i+8,b+j+int(rng.integers(-3,4))),(a+i+18,b+j+int(rng.integers(-5,6)))],fill=t,width=2)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(.6)),dtype=float)
def mud():
    g=np.asarray(lawn('7f9a4e'),dtype=float);im=Image.fromarray(np.clip(g,0,255).astype('uint8'));m=Image.new('L',(N,N),0);d=ImageDraw.Draw(m)
    for _ in range(46):
        a,b=(int(v) for v in rng.integers(0,N,2));r,s=(int(v) for v in rng.integers(10,34,2));wrapped(d,'ellipse',a,b,r,s,fill=int(rng.integers(150,235)))
    m=np.asarray(m.filter(ImageFilter.GaussianBlur(7)),dtype=float)[...,None]/255;brown=colour('84694a')+(6*np.sin(tau*(3*x+y)))[...,None]+rng.normal(0,6,x.shape)[...,None]
    o=Image.fromarray(np.clip(np.asarray(im,dtype=float)*(1-m)+brown*m,0,255).astype('uint8'));d=ImageDraw.Draw(o)
    for _ in range(60):a,b=(int(v) for v in rng.integers(0,N,2));r=int(rng.integers(2,5));wrapped(d,'ellipse',a,b,r+1,r,fill=pick(['a39a82','8a8068','b6ab90']))
    return np.asarray(o,dtype=float)
if __name__=='__main__':
    tile('river_bed','River bed','paths',stones());tile('river_bank','Muddy bank','lawns',mud())
