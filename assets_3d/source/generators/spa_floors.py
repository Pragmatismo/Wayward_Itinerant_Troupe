"""Original spa floors for Wayward and forks. Each square metre repeats without a seam."""
import base64
import io
import math
import random
from PIL import Image,ImageDraw,ImageFilter
from kit_recipe import asset,part

N=512
S=3
TAGS='indoor spa wellness treatment room beauty salon floor tile '


def rgb(c,k=1.):
    return tuple(max(0,min(255,round(int(c[i:i+2],16)*k))) for i in (0,2,4))


def blank(c):
    image=Image.new('RGB',(N*S,N*S),rgb(c))
    return image,ImageDraw.Draw(image)


def wrapped(draw,points,fill):
    """Draw a polygon on every side it crosses, so the metre repeats."""
    for dx in (-1,0,1):
        for dy in (-1,0,1):
            moved=[((x+dx)*N*S,(y+dy)*N*S) for x,y in points]
            if max(p[0] for p in moved)<0 or min(p[0] for p in moved)>N*S:continue
            if max(p[1] for p in moved)<0 or min(p[1] for p in moved)>N*S:continue
            draw.polygon(moved,fill=fill)


def finish(image,grain,seed):
    image=image.resize((N,N),Image.Resampling.LANCZOS)
    rng=random.Random(seed)
    pixels=image.load()
    for x in range(N):
        for y in range(N):
            k=1+rng.uniform(-grain,grain)
            pixels[x,y]=tuple(min(255,int(v*k)) for v in pixels[x,y])
    out=io.BytesIO()
    image.save(out,'JPEG',quality=86)
    return base64.b64encode(out.getvalue()).decode()


def floor(key,title,tags,texture,colour,rough):
    def make(v,s):
        part(0,-.1,0,1,.099,1,colour)
        part(0,-.001,0,1,.001,1,'ffffff','floor_print')
        parts_rough(rough)
    asset(key,'Spa \u00b7 '+title,'terrain/tiles',TAGS+tags,make,placement='surface',texture=texture)


def parts_rough(value):
    from kit_recipe import parts
    parts[-1].append(value)


def pebbles():
    """Flat river stones set in pale grout."""
    rng=random.Random(71)
    seeds=[]
    tries=0
    gap=lambda a,b:math.hypot(*[min(abs(p-q),1-abs(p-q)) for p,q in zip(a,b)])
    while tries<9000:
        tries+=1
        p=(rng.random(),rng.random())
        if all(gap(p,q)>.062 for q in seeds):seeds.append(p)
    # A Voronoi cell round every stone, pulled in and rounded.
    image,draw=blank('d8cfba')
    tones=['8f9a94','b9b3a2','a49a86','6f7f7d','c9bda5','97a6a0','7d776b']
    for i,(cx,cy) in enumerate(seeds):
        near=[(q[0]+dx,q[1]+dy) for q in seeds for dx in (-1,0,1) for dy in (-1,0,1) if 0<math.hypot(q[0]+dx-cx,q[1]+dy-cy)<.24]
        reach=[]
        for k in range(48):
            a=k*math.tau/48
            u=(math.cos(a),math.sin(a))
            r=.075
            for q in near:
                d=(q[0]-cx,q[1]-cy)
                along=u[0]*d[0]+u[1]*d[1]
                if along>1e-6:r=min(r,(d[0]**2+d[1]**2)/2/along)
            reach.append(r)
        smooth=[sum(reach[(k+j)%48] for j in range(-5,6))/11 for k in range(48)]
        base=rng.choice(tones)
        light=rng.uniform(.92,1.08)
        for shrink,tone in ((.0045,.78),(.0075,1.),(.017,1.07),(.027,1.11)):
            outline=[(cx+(min(smooth[k],reach[k])-shrink)*math.cos(k*math.tau/48),cy+(min(smooth[k],reach[k])-shrink)*math.sin(k*math.tau/48)) for k in range(48)]
            wrapped(draw,outline,rgb(base,tone*light))
    return finish(image,.022,5)


def hexagons():
    """Small ivory hexagons with a scatter of sea-green flowers."""
    image,draw=blank('b7bfb6')
    cols,rows=16,18
    rng=random.Random(12)
    w,h=1/cols,1/rows
    flowers=[(4,4),(12,4),(0,13),(8,13)]
    for r in range(rows):
        for c in range(cols):
            cx,cy=(c+.5*(r%2)+.25)*w,(r+.5)*h
            colour,k='efeadc',rng.uniform(.965,1.02)
            for fc,fr in flowers:
                fx,fy=(fc+.5*(fr%2)+.25)*w,(fr+.5)*h
                d=math.hypot(min(abs(cx-fx),1-abs(cx-fx)),min(abs(cy-fy),1-abs(cy-fy)))
                if d<.01:colour='d9b45c'
                elif d<w*1.1:colour='4f9c97'
            for shrink,tone in ((.90,.90),(.84,1.)):
                wrapped(draw,[(cx+w*.5774*shrink*math.sin(i*math.pi/3),cy+h*.6667*shrink*math.cos(i*math.pi/3)) for i in range(6)],rgb(colour,k*tone))
    return finish(image,.012,8)


def teak():
    """Oiled duckboard: seven slats to the metre with dark gaps."""
    image,draw=blank('2f241b')
    rng=random.Random(33)
    slats=7
    for i in range(slats):
        y0,y1=(i+.055)/slats,(i+.945)/slats
        tone=rng.uniform(.90,1.08)
        draw.rectangle([0,y0*N*S,N*S,y1*N*S],fill=rgb('b07b4b',tone))
        # Whole waves along the metre keep the grain continuous.
        for j in range(26):
            y=y0+(y1-y0)*rng.uniform(.04,.96)
            a,b=rng.uniform(.0008,.004),rng.uniform(0,math.tau)
            n=rng.choice([1,1,2,3])
            line=[(x/64*N*S,(y+a*math.sin(x/64*math.tau*n+b))*N*S) for x in range(65)]
            draw.line(line,fill=rgb('b07b4b',tone*rng.uniform(.80,1.12)),width=rng.choice([2,3,4]))
        draw.line([(0,y0*N*S),(N*S,y0*N*S)],fill=rgb('d6a673',tone),width=5)
        draw.line([(0,y1*N*S),(N*S,y1*N*S)],fill=rgb('7a512f',tone),width=5)
        for x in (.125,.625):
            q=6*S/2
            draw.ellipse([x*N*S-q,(y0+y1)/2*N*S-q,x*N*S+q,(y0+y1)/2*N*S+q],fill=rgb('7a512f',.8))
    return finish(image,.02,4)


def travertine():
    """Honed half-metre slabs with soft bands and filled pores."""
    image,draw=blank('d9cab0')
    rng=random.Random(58)
    for gx in range(2):
        for gy in range(2):
            slab=Image.new('RGB',(N*S//2,N*S//2),rgb('dfd1b9',rng.uniform(.965,1.03)))
            pen=ImageDraw.Draw(slab)
            m=N*S//2
            for j in range(70):
                y=rng.uniform(-.1,1.1)
                a,b,n=rng.uniform(.004,.03),rng.uniform(0,math.tau),rng.uniform(.5,1.6)
                pen.line([(x/40*m,(y+a*math.sin(x/40*math.tau*n+b))*m) for x in range(41)],fill=rgb('dfd1b9',rng.uniform(.88,1.06)),width=rng.choice([4,8,14,22]))
            slab=slab.filter(ImageFilter.GaussianBlur(4))
            pen=ImageDraw.Draw(slab)
            for j in range(110):
                x,y,q=rng.uniform(.02,.98)*m,rng.uniform(.02,.98)*m,rng.uniform(1,5)
                pen.ellipse([x-q*2.6,y-q*.7,x+q*2.6,y+q*.7],fill=rgb('bda988',rng.uniform(.9,1.05)))
            if (gx+gy)%2:slab=slab.rotate(90)
            image.paste(slab,(gx*m,gy*m))
    draw=ImageDraw.Draw(image)
    for k in (0,.5,1):
        for w,c in ((9,'b8a585'),(4,'a18d6d')):
            draw.line([(k*N*S,0),(k*N*S,N*S)],fill=rgb(c),width=w)
            draw.line([(0,k*N*S),(N*S,k*N*S)],fill=rgb(c),width=w)
    return finish(image,.012,9)


floor('spa_pebbles','River pebbles','pebble stone shower natural',pebbles(),'a9a28f',.62)
floor('spa_hexagons','Ivory hexagons and flowers','hexagon mosaic ceramic',hexagons(),'e2ded0',.34)
floor('spa_teak','Teak duckboard','wood timber slats decking sauna',teak(),'9b6c42',.58)
floor('spa_travertine','Honed travertine','stone marble natural slab',travertine(),'d3c4a9',.46)
