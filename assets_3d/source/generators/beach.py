"""Seamless metre-square shore materials, generated from periodic noise."""
import base64
import io
import numpy as np
from PIL import Image, ImageDraw
from kit_recipe import asset, part, parts

rng=np.random.default_rng(8759)
n=256
y,x=np.indices((n,n))/n
tau=2*np.pi


def sand(name,title,base,roughness,grain,pebbles=0):
    noise=rng.normal(0,grain,(n,n))
    for freq,weight in [(2,3),(7,2.4),(17,1.9),(39,1.6)]:
        for _ in range(3):
            a,b=rng.integers(-freq,freq+1,2)
            noise+=weight*np.sin(tau*(x*a+y*b+rng.random()))
    phase=tau*(y*8+.29*np.sin(tau*x)+.13*np.sin(tau*(2*x+y)))
    if name=='ripple':noise+=9*np.sin(phase)+4*np.sin(phase*2)
    rgb=np.array(list(bytes.fromhex(base)))+noise[...,None]
    image=Image.fromarray(np.clip(rgb,0,255).astype('uint8'))
    brush=ImageDraw.Draw(image)
    for _ in range(pebbles):
        cx,cy=rng.integers(0,n,2)
        size=rng.integers(2,10 if name=='shingle' else 5)
        color=rng.choice(['e7d5b7','827568','aa9075','745f4c','c6b6a4','ede0ca'])
        for dx in (0,n if cx<128 else -n):
            for dy in (0,n if cy<128 else -n):
                a,b=cx+dx,cy+dy
                brush.ellipse((a-size,b-size*.65,a+size,b+size*.8+1),fill='#725c48')
                brush.ellipse((a-size,b-size*.7,a+size,b+size*.65),fill='#'+color)
                brush.line((a-size*.4,b-size*.5,a,b-size*.55),fill='#e2d6c2')
    def mesh(v,s):
        part(0,-.1,0,1,.099,1,base)
        part(0,-.001,0,1,.001,1,'ffffff','floor_print')
        parts[-1].append(roughness)
    buf=io.BytesIO()
    image.save(buf,format='JPEG',quality=89)
    asset('beach_'+name,'Beach · '+title,'terrain/beach','outdoor beach sand shore '+name,
          mesh,placement='surface',texture=base64.b64encode(buf.getvalue()).decode())


sand('golden','Golden sand','dfbf87',.94,8)
sand('wet','Wet sand','af8b60',.49,5,35)
sand('ripple','Rippled sand','d4b987',.76,6)
sand('shingle','Sand and pebbles','b3a28c',.88,8,740)
