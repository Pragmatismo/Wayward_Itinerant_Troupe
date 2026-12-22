"""Single, double and king beds. Head at -Z, foot at +Z, approach from -X.

Every size shares a 1.96 m mattress with its top at 520 mm and keeps the sleeper
the same distance from the approach side, so one set of motions fits all three.
"""
from kit_recipe import asset, part, parts, thumbnail

OAK='aa784e'; WALNUT='7c573e'; PAPER='e9dfc5'; LINEN='f1eadb'; TEAL='587d80'; DEEP='334d57'
RED='af6959'; GOLD='cba667'; FADED='789491'
TOP=.52; HEAD=-.96; FOOT=1.0
WIDTH={'Single':.92,'Double':1.36,'King':1.82}
# Shape of the duvet: turned back, extra at the approach corner, creases, lift.
MADE=[.17,0,0,0]; MESSY=[.30,.27,1,0]
PILLOW_REST=.525


def soft(x,y,z,w,h,d,colour,yaw=0,rough=.93,tilt=0,pitch=0):
    part(x,y,z,w,h,d,colour,'padded',yaw)
    parts[-1]+=[rough,tilt,pitch]

def pillow(x,w,piping,hidden=False):
    """Pillow and its piped seam, in a fixed order."""
    if hidden:
        for _ in range(2):part(0,.30,0,.001,.001,.001,LINEN)
        return
    part(x,PILLOW_REST-.012,-.735,w,.155,.40,LINEN,'pillow');parts[-1]+=[.93,0,0]
    part(x,PILLOW_REST+.054,-.735,w+.012,.022,.412,piping,'pillow');parts[-1]+=[.93,0,0]

def bed(variant,state):
    w=WIDTH[variant];half=w/2;messy=state=='Messy'
    # Moving pillows first. The far one is a speck inside the single mattress.
    if variant=='Single':
        pillow(0,.70,TEAL);pillow(0,0,TEAL,True)
    elif variant=='Double':
        pillow(-.31,.58,RED);pillow(.31,.58,RED)
    else:
        pillow(-.455,.74,GOLD);pillow(.455,.74,GOLD)
    if messy:shift_pillows()

    if variant=='Single':
        # Honey oak, two rails and turned feet.
        for x in (-half-.01,half+.01):
            part(x,0,HEAD-.045,.055,.92,.055,OAK)
            part(x,.92,HEAD-.045,.068,.022,.068,OAK,'round')
            part(x,0,FOOT+.045,.055,.44,.055,OAK)
            part(x,.21,.02,.034,.13,1.98,OAK)
        part(0,.80,HEAD-.045,w,.085,.036,OAK)
        part(0,.36,HEAD-.045,w,.075,.030,OAK)
        for i in range(7):part((i-3)*w/7.4,.43,HEAD-.045,.052,.38,.020,OAK)
        part(0,.22,FOOT+.045,w,.17,.030,OAK)
    elif variant=='Double':
        # Plain walnut panels.
        part(0,0,HEAD-.045,w+.10,.94,.045,WALNUT)
        part(0,.94,HEAD-.045,w+.13,.028,.066,OAK)
        for x in (-w*.25,w*.25):part(x,.56,HEAD-.018,w*.44,.31,.012,OAK)
        for x in (-half-.012,half+.012):part(x,.17,.02,.036,.17,1.98,WALNUT)
        part(0,.17,FOOT+.045,w+.06,.20,.036,WALNUT)
        for x in (-half+.03,half-.03):part(x,0,FOOT-.02,.060,.17,.060,WALNUT)
    else:
        # Buttoned headboard with wings, upholstered base and gold feet.
        part(0,.10,HEAD-.075,w+.16,1.18,.060,DEEP)
        for i in range(6):
            x=(i-2.5)*(w+.10)/6
            for y,h in ((.50,.36),(.865,.39)):soft(x,y,HEAD-.030,(w+.10)/6-.006,h,.085,TEAL)
        for i in range(5):part((i-2)*(w+.10)/6,.857,HEAD+.008,.030,.030,.016,GOLD,'ball')
        for x in (-half-.075,half+.075):
            soft(x,.10,HEAD+.01,.070,1.18,.20,TEAL)
        soft(0,1.262,HEAD-.060,w+.20,.055,.10,TEAL)
        for x in (-half-.005,half+.005):soft(x,.10,.02,.070,.22,1.98,TEAL)
        soft(0,.10,FOOT+.030,w+.07,.22,.070,TEAL)
        for x in (-half+.10,half-.10):
            for z in (HEAD+.02,FOOT-.06):
                part(x,0,z,.062,.10,.062,GOLD,'round')
    # Base, mattress and fitted sheet.
    part(0,.22,.02,w-.05,.09,1.92,DEEP if variant=='King' else WALNUT)
    soft(0,.30,.02,w,.20,1.96,'d9cdb2')
    soft(0,.41,.02,w+.006,.11,1.966,LINEN)
    style={
        'Single':dict(colour=TEAL,lining=LINEN,band=FADED,stripe=[.115,.22,0,0],thick=.042,puff=0,drop=.20,foot=.16),
        'Double':dict(colour=PAPER,lining='d9a08c',band=RED,stripe=[0,0,1.02,1.34],thick=.046,puff=0,drop=.22,foot=.18),
        'King':dict(colour=LINEN,lining=FADED,band=DEEP,stripe=[0,0,.98,1.38],thick=.068,puff=.030,drop=.27,foot=.23),
    }[variant]
    z0=-.56
    length=FOOT-z0
    options={k:style[k] for k in ('lining','band','stripe','thick','puff','foot')}
    options['fold']=MESSY if messy else MADE
    height=style['drop']+style['thick']
    # Rows store centres: the box covers the lowest hem to the upper surface.
    parts.append(['quilt',style['colour'],0,round(TOP+style['thick']-height/2,5),round((z0+FOOT)/2,5),w,round(height,5),round(length,5),0,.93,0,0,options])

# Every approach-side pillow starts 80-110 mm from the mattress edge.
# Offset and turn of each pillow in a slept-in bed: x, y, z, pitch, yaw, roll.
SLEPT=[(.045,-.006,.03,5,9,0),(-.03,-.004,-.005,0,-7,0)]

def shift_pillows():
    """Bake the same transform that the tidying animation undoes."""
    import math
    for index,(dx,dy,dz,pitch,yaw,roll) in enumerate(SLEPT):
        rows=parts[index*2:index*2+2]
        cx=0  # Shared pivot on the centre line, whatever the bed width.
        py,cz=PILLOW_REST,-.735
        a,b=math.radians(yaw),math.radians(pitch)
        for r in rows:
            x,y,z=r[2]-cx,r[3]-py,r[4]-cz
            y,z=y*math.cos(b)-z*math.sin(b),y*math.sin(b)+z*math.cos(b)
            x,z=x*math.cos(a)+z*math.sin(a),-x*math.sin(a)+z*math.cos(a)
            r[2:5]=[round(v,5) for v in (cx+x+dx,py+y+dy,cz+z+dz)]
            r[8]=yaw
            r+=[.93,0,0][len(r)-9:]
            r[11]=pitch

def icon(variant):
    """The thumbnail renderer draws solid shapes, so stand in for the cloth."""
    parts.clear();bed(variant,'Made')
    for r in parts:
        if r[0]=='pillow':r[0]='padded'
    q=parts.pop();o=q[12];w,h,d=q[5:8]
    top=q[3]+h/2
    for x in (-w/2-.02,w/2+.02):part(x,top-h,.24,.03,h-.01,d-.18,q[1])
    part(0,top-.05,.24,w+.05,.052,d-.18,q[1])
    part(0,top-.04,q[4]-d/2+.24,w+.06,.055,.17,o['lining'])
    if o['stripe'][3]-o['stripe'][2]>.1:part(0,top-.035,q[4]-d/2+sum(o['stripe'][2:])/2,w+.065,.045,o['stripe'][3]-o['stripe'][2],o['band'])
    return thumbnail(parts)

icons={v:icon(v) for v in WIDTH}
# Named pivots are shared by every variant, so they sit on the centre line.
asset('hotel_bed','Hotel bed','furniture/beds','indoor hotel bedroom bed single double king sleep duvet pillow guest room',bed,
      variants=tuple(WIDTH),states=('Made','Messy'),icon=icons,
      moving_parts={'pillow':dict(pivot=[0,PILLOW_REST,-.735],indices=[0,1]),
                    'far_pillow':dict(pivot=[0,PILLOW_REST,-.735],indices=[2,3])})
