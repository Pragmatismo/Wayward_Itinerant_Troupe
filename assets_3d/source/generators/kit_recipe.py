"""Metre-scale furniture recipes. Positions are X, base height, Z (+Z faces room)."""
import json
import base64
import io
import math
from PIL import Image, ImageDraw
from pathlib import Path
root=Path(__file__).resolve().parents[2]/'library'
parts=[]
def part(x,y,z,w,h,d,c,shape='box',yaw=0):
    parts.append([shape,c,*[round(n,5) for n in (x,y+h/2,z,w,h,d,yaw)]])
def thumbnail(recipe):
    """Orthographic icon of the default state, using the same authored primitives."""
    faces=[]
    for shape,c,x,y,z,w,h,d,yaw,*options in recipe:
        a=math.radians(yaw)
        tilt=math.radians(options[1]) if len(options)>1 else 0
        def point(i,j,k):
            horizontal=i*w*math.cos(tilt)-j*h*math.sin(tilt)
            xx=x+horizontal*math.cos(a)+k*d*math.sin(a)
            zz=z-horizontal*math.sin(a)+k*d*math.cos(a)
            yy=y+i*w*math.sin(tilt)+j*h*math.cos(tilt)
            return (xx*.84-zz*.54,-yy*.9+(xx*.54+zz*.84)*.43,xx*.54+zz*.84+yy*.48)
        if shape in ['box','padded']:
            rings=[[point(i,j,k) for i,k in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]] for j in [-.5,.5]]
        else:
            rings=[]
            for level in (range(7) if shape=='ball' else [0,6]):
                angle=math.pi*level/6
                radius=.5*math.sin(angle) if shape=='ball' else .5
                rings.append([point(radius*math.cos(i*math.tau/12),-.5*math.cos(angle),radius*math.sin(i*math.tau/12)) for i in range(12)])
        rgb=bytes.fromhex(c)
        def face(vertices,light):
            faces.append((sum(v[2] for v in vertices)/len(vertices),vertices,tuple(min(255,int(n*light)) for n in rgb)))
        face(rings[-1],1.10)
        for bottom,top in zip(rings,rings[1:]):
            for i in range(len(top)):
                face([bottom[i-1],bottom[i],top[i],top[i-1]],.76+.17*math.cos(i*math.tau/len(top)))
    pts=[p for _,poly,_ in faces for p in poly]
    xs,ys=zip(*[(p[0],p[1]) for p in pts])
    scale=112/max(max(xs)-min(xs),max(ys)-min(ys))
    image=Image.new('RGBA',(128,128))
    draw=ImageDraw.Draw(image)
    for _,poly,col in sorted(faces,key=lambda f:f[0]):
        draw.polygon([(64+(x-(max(xs)+min(xs))/2)*scale,64+(y-(max(ys)+min(ys))/2)*scale) for x,y,_ in poly],fill=col)
    out=io.BytesIO()
    image.resize((40,40),Image.Resampling.LANCZOS).save(out,format='PNG')
    return base64.b64encode(out.getvalue()).decode()

def asset(key,title,category,tags,make,variants=('Default',),states=('Default',),placement='object',texture=None,icon=None):
    folder=root/category
    folder.mkdir(parents=True,exist_ok=True)
    data=dict(id=key,title=title,category=category,tags=tags.split(),placement=placement,variants={})
    for variant in variants:
        data['variants'][variant]={}
        for state in states:
            parts.clear()
            make(variant,state)
            data['variants'][variant][state]=parts.copy()
    data['icons']={v:thumbnail(next(iter(states.values()))) for v,states in data['variants'].items()}
    if icon is not None:data['icons']['Default']=icon
    if texture is not None:
        data['texture']=texture
    (folder/(key+'.kit')).write_text(json.dumps(data,separators=(',',':'))+'\n')
