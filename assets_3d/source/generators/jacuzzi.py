"""Two hot tubs for four. One bather per side, facing the middle.

Both keep a 660 mm rim. Seat, water and approach distances are repeated in the
matching animations, so change them together.
"""
import math
from kit_recipe import asset, part, parts, stem

METAL='a3aba8'; GOLD='cba667'; DARK='383c40'; WATER='4fb3c2'; PAPER='e9dfc5'; TEAL='587d80'; DEEP='334d57'
TAU=math.tau

def soft(x,y,z,w,h,d,c,yaw=0,rough=.9,tilt=0,pitch=0):
    part(x,y,z,w,h,d,c,'padded',yaw);parts[-1]+=[rough,tilt,pitch]
def stone(x,y,z,w,h,d,c,yaw=0):
    part(x,y,z,w,h,d,c,'box',yaw);parts[-1]+=[.3,0,0,'marble']
def aligned(shape,colour,centre,along,up,size,rough):
    """Place a primitive with local Y on up and local X close to along."""
    unit=lambda v:[n/math.hypot(*v) for n in v]
    up=unit(up);dot=sum(a*b for a,b in zip(along,up))
    x=unit([a-dot*b for a,b in zip(along,up)])
    side=x[0]*up[2]-x[2]*up[0]
    parts.append([shape,colour,*[round(n,4) for n in (*centre,*size)],round(math.degrees(math.atan2(-x[2],x[0])),2),rough,
                  round(math.degrees(math.asin(max(-1,min(1,x[1])))),2),round(math.degrees(math.atan2(side,up[1])),2)])
def tube(radius,y,thick,colour,n=28,rough=.42,squash=1):
    """A horizontal ring built from overlapping short cylinders."""
    for i in range(n):
        a,b=TAU*i/n,TAU*(i+1)/n
        p,q=[(radius*math.cos(k),y,radius*math.sin(k)) for k in (a,b)]
        aligned('round',colour,[(m+k)/2 for m,k in zip(p,q)],(q[2]-p[2],0,p[0]-q[0]),[k-m for m,k in zip(p,q)],(thick,math.dist(p,q)+thick*.18,thick*squash),rough)
def water(y,width,state,corner,glow=None):
    if state=='Empty':return
    o=dict(jets=1 if state=='Bubbling' else 0,corner=corner)
    if glow:o['glow']=glow
    part(0,y,0,width,0,width,WATER,'spa_water');parts[-1]+=[.16,0,0,o]

# ---- inflatable: a round vinyl tub with a pump beside it
def inflatable(v,s):
    outer,rim,trim,lining={'Harbour blue':('3d6f93','2f5674','e9dfc5','b9d3dc'),'Sandstone':('c9ab80','a98a62','f1eadb','d9d6c6')}[v]
    n=26
    for i in range(n):
        a=TAU*i/n;x,z=math.sin(a),math.cos(a)
        # Bulging outer panels and flatter inner ones, joined by the top ring.
        soft(x*1.070,.02,z*1.070,.285,.545,.125,outer,math.degrees(a),.4)
        soft(x*.915,.03,z*.915,.238,.545,.090,lining,math.degrees(a),.45)
    tube(1.0,.545,.232,rim,32)
    tube(1.125,.415,.034,trim,40);tube(1.125,.175,.034,trim,40)
    part(0,0,0,1.88,.05,1.88,lining,'round')
    part(0,0,0,2.26,.022,2.26,DARK,'round')
    # Four soft headrests, drink wells and jet nozzles.
    for k in range(4):
        a=TAU*k/4;x,z=math.sin(a),math.cos(a);side=(math.cos(a),-math.sin(a))
        soft(x*.920,.605,z*.920,.34,.075,.105,trim,math.degrees(a),.6)
        part(x*.790+side[0]*-.60,.655,z*.790+side[1]*-.60,.085,.012,.085,DARK,'round')
        for m in (-.16,.16):part(x*.863+side[0]*m,.24,z*.863+side[1]*m,.045,.045,.045,METAL,'ball')
    # Pump unit on the corner, clear of all four approaches.
    a=math.radians(45);px,pz=1.41*math.sin(a),1.41*math.cos(a)
    soft(px,0,pz,.42,.50,.34,'e4e2d8',45,.5);soft(px,.47,pz,.37,.055,.29,outer,45,.5)
    for i in range(5):part(px+.155*math.sin(a)*1.12,.12+i*.045,pz+.155*math.cos(a)*1.12,.27,.014,.012,DARK,'box',45)
    part(px,.525,pz,.17,.006,.10,DARK,'box',45);part(px+.03,.531,pz-.03,.035,.004,.035,'8fba61' if s!='Empty' else 'b65349','round')
    for y in (.18,.33):stem((px*.94,y,pz*.94),(px*.72,y,pz*.72),.034,DARK)
    water(.53,1.68,s,2)
asset('jacuzzi_inflatable','Inflatable hot tub','equipment/spa','indoor outdoor hotel spa pool jacuzzi hot tub whirlpool bubbles relax seating cheap',inflatable,
      ('Harbour blue','Sandstone'),('Bubbling','Still','Empty'))

# ---- marble: a square whirlpool with steps, waterfall and champagne
def grand(v,s):
    clad,tile,step={'Pearl marble':('e6ded0','cfe0df','d8cfbe'),'Verde marble':('d9d2c2','9fc3bd','c9c0ae')}[v]
    band=DEEP if v=='Pearl marble' else '24594f'
    # Walls, recessed plinth and gold lines.
    for sx,sz in ((0,1),(0,-1),(1,0),(-1,0)):
        yaw=0 if sx==0 else 90
        x,z=sx*1.105,sz*1.105;w=2.50 if sx==0 else 1.92
        stone(x,.06,z,w,.545,.29,clad,yaw)
        part(sx*1.10,0,sz*1.10,2.42 if sx==0 else 1.9,.06,.24,DARK,'box',yaw)
        for y in (.085,.535):part(sx*1.2515,y,sz*1.2515,2.40,.014,.006,GOLD,'box',yaw)
        part(sx*1.2515,.27,sz*1.2515,2.30,.115,.004,band,'box',yaw)
        for m in range(9):part(sx*1.2545+(m-4)*.245*(sx==0),.300,sz*1.2545+(m-4)*.245*(sx!=0),.060 if sx==0 else .006,.060,.006 if sx==0 else .060,GOLD,'ball')
        # Rim, pool-side tile, bench and headrest.
        soft(sx*1.09,.600,sz*1.09,2.52 if sx==0 else 1.88,.060,.34,clad,yaw,.25)
        part(sx*.952,.05,sz*.952,1.90,.555,.020,tile,'box',yaw)
        for m in range(-4,5):part(sx*.9405+m*.21*(sx==0),.05,sz*.9405+m*.21*(sx!=0),.006 if sx==0 else .004,.55,.004 if sx==0 else .006,'f1eadb')
        part(sx*.735,.03,sz*.735,1.88 if sx==0 else 1.06,.17,.42,tile,'box',yaw)
        part(sx*.735,.198,sz*.735,1.88 if sx==0 else 1.06,.006,.42,'f1eadb','box',yaw)
        soft(sx*.945,.585,sz*.945,.40,.090,.085,TEAL if v=='Pearl marble' else 'cba667',yaw,.6)
        for m in (-.20,.20):
            for y in (.30,.42):part(sx*.936+m*(sx==0),y,sz*.936+m*(sx!=0),.050,.050,.050,GOLD,'ball')
        # Two-tread approach with gold nosing.
        stone(sx*1.41,0,sz*1.41,.86,.24,.32,step,yaw)
        part(sx*1.565,.222,sz*1.565,.86,.014,.016,GOLD,'box',yaw)
        part(sx*1.03-.60*(sx==0)*sz,.661,sz*1.03+.60*(sx!=0)*sx,.052,.006,.052,GOLD,'round')
    part(0,.0,0,1.92,.05,1.92,tile)
    if s!='Empty':
        for sx in (-1,1):
            for sz in (-1,1):part(sx*.40,.055,sz*.40,.09,.02,.09,'fff3cf','bulb')
    # Corners: planter, waterfall, champagne and a lantern.
    for i,(sx,sz) in enumerate(((-1,-1),(1,-1),(1,1),(-1,1))):
        x,z=sx*1.10,sz*1.10
        if i==0:
            part(x,.66,z,.22,.17,.22,band,'round');part(x,.815,z,.235,.018,.235,GOLD,'round')
            for k in range(9):
                a=k*2.4;r=.055+.02*(k%3)
                part(x+r*math.cos(a),.80,z+r*math.sin(a),.13,.17+.03*(k%3),.13,('5f8a4c','79ab53','47703f')[k%3],'ball',k*40)
            for k in range(5):part(x+.075*math.cos(k*1.26),.955+.015*(k%2),z+.075*math.sin(k*1.26),.045,.045,.045,'f4a98f','ball')
        elif i==1:
            soft(x,.655,z,.24,.27,.24,clad,45,.25);part(x,.92,z,.25,.016,.25,GOLD,'box',45)
            d=(-sx/math.sqrt(2),-sz/math.sqrt(2))
            part(x+d[0]*.15,.835,z+d[1]*.15,.17,.022,.11,GOLD,'box',45 if sx*sz>0 else -45)
            if s!='Empty':
                for k in range(6):
                    t=k/5;part(x+d[0]*(.205+.10*t),.835-.28*(t**1.6)-.03,z+d[1]*(.205+.10*t),.155,.085,.016,'bfe6ea' if k%2 else 'd9f2f3','box',45 if sx*sz>0 else -45)
        elif i==2:
            part(x,.66,z,.17,.155,.17,METAL,'round');part(x,.805,z,.185,.014,.185,GOLD,'round')
            for k in range(7):part(x+.05*math.cos(k*.9),.79,z+.05*math.sin(k*.9),.045,.045,.045,'d9eef0','ball')
            parts.append(['round','24594f',x+.012,.86,z,.072,.20,.072,0,.3,-9]);parts.append(['cone','24594f',x+.034,.99,z,.072,.09,.072,0,.3,-9]);parts.append(['round',GOLD,x+.043,1.035,z,.030,.085,.030,0,.4,-9])
            for k in (-1,1):
                gx,gz=x-sx*.17*(k<0),z-sz*.17*(k>0)
                part(gx,.66,gz,.055,.005,.055,'d9eef0','round');part(gx,.665,gz,.008,.075,.008,'d9eef0','round');part(gx,.735,gz,.042,.085,.042,'9cbfc1','round');part(gx,.737,gz,.034,.055,.034,'e9c46a','round')
        else:
            part(x,.66,z,.13,.018,.13,GOLD,'round');part(x,.675,z,.105,.17,.105,'fff0c8','bulb');part(x,.835,z,.13,.020,.13,GOLD,'round');part(x,.85,z,.06,.04,.06,GOLD,'cone')
    # Curved entry rails at two corners.
    for sx,sz in ((-1,1),(1,-1)):
        x,z=sx*1.10,sz*.62
        for dz in (-.0,.20):stem((x,.655,z+dz*sz),(x,.90,z+dz*sz),.016,GOLD)
        stem((x,.90,z),(x,.90,z+.20*sz),.016,GOLD)
        for dz in (0,.20):part(x,.885,z+dz*sz,.034,.034,.034,GOLD,'ball')
    water(.565,1.88,s,9,'2f8f9a')
asset('jacuzzi_grand','Marble whirlpool bath','equipment/spa','indoor outdoor hotel spa pool jacuzzi hot tub whirlpool bubbles relax seating luxury marble gold',grand,
      ('Pearl marble','Verde marble'),('Bubbling','Still','Empty'))
