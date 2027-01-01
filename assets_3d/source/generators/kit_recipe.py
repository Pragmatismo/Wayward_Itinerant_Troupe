"""Metre-scale furniture recipes. Positions are X, base height, Z (+Z faces room)."""
import json
import base64
import io
import math
import re
from PIL import Image
from pathlib import Path
root=Path(__file__).resolve().parents[2]/'library'
parts=[]
def part(x,y,z,w,h,d,c,shape='box',yaw=0):
    parts.append([shape,c,*[round(n,5) for n in (x,y+h/2,z,w,h,d,yaw)]])
def thumbnail(recipe):
    """Orthographic icon of the default state, using the same authored primitives."""
    faces=[]
    solid=[]
    for row in recipe:
        if row[0]!='loft':
            solid.append(row)
            continue
        # Stacked ovals become short drums, enough for a small icon.
        for a,b in zip(row[12]['rows'],row[12]['rows'][1:]):
            if b[0]-a[0]>.0005:
                y=(a[0]+b[0])/2
                across,deep=((a[k]+b[k])/2 for k in (1,2))
                if len(row)>11 and row[11]==90:solid.append(['round',b[5],row[2]+across,row[3]-deep,row[4]+y,a[3]+b[3],b[0]-a[0],a[4]+b[4],0,.7,0,90])
                else:solid.append(['round',b[5],row[2]+across,row[3]+y,row[4]+deep,a[3]+b[3],b[0]-a[0],a[4]+b[4],row[8]])
    for shape,c,x,y,z,w,h,d,yaw,*options in solid:
        shape={'cloth':'padded','pillow':'padded','broadcast':'box','spa_water':'round','mud':'round','quilt':'padded','wall':'box'}.get(shape,shape)
        a=math.radians(yaw)
        tilt=math.radians(options[1]) if len(options)>1 else 0
        pitch=math.radians(options[2]) if len(options)>2 else 0
        def point(i,j,k):
            if pitch:
                j,k=(j*h*math.cos(pitch)-k*d*math.sin(pitch))/h,(j*h*math.sin(pitch)+k*d*math.cos(pitch))/d
            horizontal=i*w*math.cos(tilt)-j*h*math.sin(tilt)
            xx=x+horizontal*math.cos(a)+k*d*math.sin(a)
            zz=z-horizontal*math.sin(a)+k*d*math.cos(a)
            yy=y+i*w*math.sin(tilt)+j*h*math.cos(tilt)
            return (xx*.84-zz*.54,-yy*.9+(xx*.54+zz*.84)*.43,xx*.54+zz*.84+yy*.48)
        if shape == 'leaf':
            rings=[]
            for level in range(7):
                t=level/6
                arch=math.sin(math.pi*t)
                rings.append([point(-.59*arch,t-.5,-.5*arch),point(-.82*arch,t-.5,0),
                              point(-.59*arch,t-.5,.5*arch)])
        elif shape=='quarter':
            rings=[[point(0,y,0)]+[point(math.cos(i*math.pi/48),y,math.sin(i*math.pi/48)) for i in range(25)] for y in [-.5,.5]]
        elif shape=='gable':
            rings=[[point(i,-.5,k) for i,k in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]],[point(0,.5,k) for k in (-.5,-.5,.5,.5)]]
        elif shape in ['box','padded']:
            rings=[[point(i,j,k) for i,k in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]] for j in [-.5,.5]]
        else:
            rings=[]
            for level in (range(7) if shape in ('ball','crown') else [0,6]):
                angle=math.pi*level/6
                radius=.5*math.sin(angle) if shape in ('ball','crown') else .5
                if shape=='cone' and level==6:radius=0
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
    # Interpolate depth across each convex face. Sorting whole faces hides small
    # props on the far side of a long countertop and details under overhangs.
    cx, cy = (max(xs)+min(xs))/2, (max(ys)+min(ys))/2
    depth = [[-math.inf]*128 for _ in range(128)]
    pixels = image.load()
    for _, poly, colour in faces:
        vertices = [(64+(x-cx)*scale,64+(y-cy)*scale,z) for x,y,z in poly]
        spans = {}
        for i, end in enumerate(vertices):
            (x0,y0,z0),(x1,y1,z1) = sorted((vertices[i-1],end), key=lambda p:p[1])
            for row in range(math.ceil(y0),math.ceil(y1)):
                t = (row-y0)/(y1-y0)
                spans.setdefault(row,[]).append((x0+t*(x1-x0),z0+t*(z1-z0)))
        for row, span in spans.items():
            left, near = min(span)
            right, far = max(span)
            for col in range(math.ceil(left),math.ceil(right)):
                z = near+(far-near)*(col-left)/(right-left)
                if z > depth[row][col]:
                    depth[row][col] = z
                    pixels[col,row] = colour
    out=io.BytesIO()
    image.resize((40,40),Image.Resampling.LANCZOS).save(out,format='PNG')
    return base64.b64encode(out.getvalue()).decode()

TAG_RULES=json.loads((Path(__file__).resolve().parents[1]/'tag_rules.json').read_text())

def tidy_tags(key,category,tags):
    """Lower-case, deduplicate and correct search tags using source/tag_rules.json."""
    tags=[t.lower() for t in tags]
    gone=set(TAG_RULES['drop_everywhere'].split())
    tags=[t for t in tags if t not in gone]
    for rule in TAG_RULES['rules']:
        if key not in rule.get('objects','').split() and category not in rule.get('folder','').split():continue
        out=rule.get('drop','').split()
        tags=[t for t in tags if t not in out]+rule.get('add','').split()
    return list(dict.fromkeys(tags))

def asset(key,title,category,tags,make,variants=('Default',),states=('Default',),placement='object',texture=None,icon=None,moving_parts=None,walk_boxes=None,uses=None,grip=None,interactive=False,pick_up=None,home=None,climb=None,feeds=None,shelter=None):
    folder=root/category
    folder.mkdir(parents=True,exist_ok=True)
    data=dict(id=key,title=title,category=category,tags=tidy_tags(key,category,tags.split()),placement=placement,variants={})
    for variant in variants:
        data['variants'][variant]={}
        for state in (states(variant) if callable(states) else states):
            parts.clear()
            make(variant,state)
            data['variants'][variant][state]=parts.copy()
    data['icons']={v:thumbnail(next(iter(states.values()))) for v,states in data['variants'].items()}
    if isinstance(icon,dict):data['icons'].update(icon)
    elif icon is not None:data['icons']['Default']=icon
    if texture is not None:
        data['texture']=texture
    if uses: data['uses']=uses
    if grip: data['grip']=grip
    if climb: data['climb']=climb
    if interactive: data['interactive']=True
    if pick_up: data['pick_up']=pick_up
    if home: data['home']=home
    if feeds: data['feeds']=feeds
    if walk_boxes: data["walk_boxes"]=walk_boxes
    if shelter: data["shelter"]=shelter
    if moving_parts:
        data['moving_parts']=moving_parts
    (folder/(key+'.kit')).write_text(json.dumps(data,separators=(',',':'))+'\n')


def turned(pitch=0,yaw=0,roll=0):
    """Rotation rows for degrees applied roll, then pitch, then yaw, as in the motion files."""
    x,y,z=(math.radians(v) for v in (pitch,yaw,roll))
    cx,sx,cy,sy,cz,sz=math.cos(x),math.sin(x),math.cos(y),math.sin(y),math.cos(z),math.sin(z)
    return [[cy*cz+sy*sx*sz,sy*sx*cz-cy*sz,sy*cx],[cx*sz,cx*cz,-sx],[cy*sx*sz-sy*cz,cy*sx*cz+sy*sz,cy*cx]]


def place(first, at=(0,0,0), turn=((1,0,0),(0,1,0),(0,0,1))):
    """Turn and move every part added since index first, as one rigid piece."""
    mul=lambda a,b:[[sum(a[i][k]*b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    for row in parts[first:]:
        old=[math.radians(v) for v in (row[8],row[10] if len(row)>10 else 0,row[11] if len(row)>11 else 0)]
        (cy,sy),(cz,sz),(cx,sx)=[(math.cos(v),math.sin(v)) for v in old]
        r=mul(mul([[cy,0,sy],[0,1,0],[-sy,0,cy]],[[cz,-sz,0],[sz,cz,0],[0,0,1]]),[[1,0,0],[0,cx,-sx],[0,sx,cx]])
        r=mul(turn,r)
        row[2:5]=[round(sum(turn[i][k]*row[2+k] for k in range(3))+at[i],5) for i in range(3)]
        tilt=math.asin(max(-1,min(1,r[1][0])))
        if abs(r[1][0])<.99999: yaw,pitch=math.atan2(-r[2][0],r[0][0]),math.atan2(-r[1][2],r[1][1])
        else: yaw,pitch=0,math.atan2(r[2][1],r[2][2])
        row[8]=round(math.degrees(yaw),3)
        extra=[row[9] if len(row)>9 else .72,round(math.degrees(tilt),3),round(math.degrees(pitch),3)]
        row[9:12]=extra


FINISHES=dict(re.findall('"([^"]+)":\\["([0-9a-f]{6})"',(root/'architecture/wall_kit/catalog.gd').read_text()))

def walling(x,y,z,w,h,d,style,yaw=0,roll=0,pitch=0,shape='wall'):
    """A box with one of the wall finishes on it, by name, so a model can match a real wall.
    shape='gable' brings the top to a ridge along Z."""
    part(x,y,z,w,h,d,FINISHES[style],shape,yaw)
    parts[-1].extend([.84,roll,pitch,style])


def stem(start, end, radius, colour):
    dx,dy,dz = (b-a for a,b in zip(start,end))
    length = math.dist(start,end)
    middle = [(a+b)/2 for a,b in zip(start,end)]
    yaw = math.degrees(math.atan2(-dz,dx))
    tilt = -math.degrees(math.acos(dy/length))
    parts.append(['round',colour,*middle,radius*2,length,radius*2,yaw,.76,tilt])


def leaf(origin, yaw, inclination, length, width, colour):
    # A folded blade starts on the stem and curves away from its long axis.
    x,y,z = origin
    a,b = math.radians(yaw),math.radians(inclination)
    reach = length*math.sin(b)/2
    parts.append(['leaf',colour,x+reach*math.cos(a),y+length*math.cos(b)/2,
                  z-reach*math.sin(a),length*.135,length,width,yaw,.56,-inclination])
