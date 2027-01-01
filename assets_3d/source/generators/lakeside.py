"""The edge of a lake on a nice afternoon: a rug for exactly two, bulrushes, lily pads, a bit of a jetty, and a
house for the ducks. Also one strawberry, and a box of chocolates with some gone.

The rug faces +Z, which is where the water wants to be. Lily pads and the duck house go at the height of the
water, like a boat.
"""
import json
import math
import random
from PIL import Image,ImageDraw,ImageFilter
from kit_recipe import asset,part,parts,place,root,stem,turned
from harbour_houses import shade
from mall import Sheet,ball,box,bulb,drum,picture,tilted

OAK,PALE,STEEL,GLASS,LEAF='7a5a3a','b39468','c6ced0','dcebe6',('3f6b35','4c7b3d','5a8a45','6b9a4f')
QUILT=Sheet(1024,512)
STYLES={'Roses':('fbf1e6','c64a5c','e9a0a8'),'Blue ribbon':('f4f1e6','4d7fb3','a9c6de'),'Lemon':('fdf6dc','d9a52c','f0d684')}

def heart(d,x,y,r,c):
    pts=[]
    for i in range(40):t=i*math.tau/40;pts.append((x+r*16*math.sin(t)**3/17,y-r*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/17))
    d.polygon(pts,fill=c)
def quilts():
    for v,(back,main,soft) in STYLES.items():
        im=Image.new('RGB',(340,340),'#'+back);d=ImageDraw.Draw(im)
        n=6;w=340/n
        for i in range(n):
            for j in range(n):
                edge=i in (0,n-1) or j in (0,n-1);x,y=(i+.5)*w,(j+.5)*w
                if edge:d.rectangle((i*w+1,j*w+1,i*w+w-2,j*w+w-2),fill='#'+(soft if (i+j)%2 else main))
                if edge and (i+j)%2==0:heart(d,x,y,15,'#'+back)
                elif edge:
                    for k in range(4):a=k*math.pi/2+.78;d.ellipse((x+9*math.cos(a)-7,y+9*math.sin(a)-7,x+9*math.cos(a)+7,y+9*math.sin(a)+7),fill='#'+back)
                    d.ellipse((x-5,y-5,x+5,y+5),fill='#'+main)
                elif (i+j)%2:heart(d,x,y,11,'#'+soft)
        # Stitches.
        for i in range(n+1):
            for k in range(0,340,9):d.line((i*w,k,i*w,k+4),fill='#'+shade(main,.9),width=1);d.line((k,i*w,k+4,i*w),fill='#'+shade(main,.9),width=1)
        d.rectangle((1,1,338,338),outline='#'+main,width=5);QUILT.add(v,im)

def berry(x=0,y=0,z=0,k=1.,lean=0):
    f=len(parts);part(0,-.017*k,0,.034*k,.036*k,.034*k,'cf2f3c','ball');part(0,-.022*k,0,.020*k,.024*k,.020*k,'c02534','ball')
    for i in range(5):a=i*math.tau/5;ball(.010*k*math.cos(a),.018*k,.010*k*math.sin(a),.014*k,.006*k,.012*k,'5d8f48')
    stem((0,.016*k,0),(.004*k,.030*k,0),.0022*k,'5d8f48');place(f,(x,y+.020*k,z),turned(lean,lean*3,0))
def strawberry(v,s):berry(k=1.15)
def chocolates(v,s):
    c={'Red':'b3283a','Gold':'c99a3a'}[v]
    for k,(y,r,h) in enumerate(((0,.125,.030),)):
        ball(-.050,y+.020,.030,.125,.042,.125,c);ball(.050,y+.020,.030,.125,.042,.125,c);f=len(parts);box(0,0,0,.128,.040,.128,c,45);place(f,(0,y,-.020),turned())
    for i,(x,z) in enumerate(((-.055,.045),(.0,.02),(.055,.045),(-.03,-.005),(.03,-.005),(.0,-.045),(-.075,.01),(.075,.01))):
        if i in (2,5):ball(x,.041,z,.030,.006,.030,'5a2a1c');continue
        ball(x,.048,z,.030,.024,.030,('5a3320','7a4a2c','f0e0c4')[i%3]);ball(x,.058,z,.012,.008,.012,('f0e0c4','c0392b','5a3320')[i%3])
    # The lid, leaning on the rest of it, with a bow.
    f=len(parts);ball(-.050,.012,.030,.130,.026,.130,shade(c,1.12));ball(.050,.012,.030,.130,.026,.130,shade(c,1.12));box(0,0,-.020,.130,.024,.130,shade(c,1.12),45);ball(-.022,.032,.01,.040,.018,.024,'fbf1e6');ball(.022,.032,.01,.040,.018,.024,'fbf1e6');ball(0,.032,.01,.014,.016,.016,'fbf1e6');place(f,(.0,.035,-.125),turned(-62,8,0))
def rose(x,y,z,c,tall=.30,lean=6):
    f=len(parts);stem((0,0,0),(0,tall,0),.005,LEAF[0]);ball(0,tall+.012,0,.046,.050,.046,c);[ball(.014*math.cos(i*2.1),tall+.020,.014*math.sin(i*2.1),.030,.034,.030,shade(c,(1.14,.88,1.04)[i])) for i in range(3)];ball(.022,tall*.55,0,.040,.006,.020,LEAF[1]);ball(-.022,tall*.72,0,.036,.006,.018,LEAF[2]);place(f,(x,y,z),turned(lean,40,0))

def cushion(x,z,yaw,c):
    f=len(parts);part(0,0,0,.40,.11,.34,c,'padded');[ball(q*.20,.055,w*.17,.035,.035,.035,shade(c,.8)) for q in (-1,1) for w in (-1,1)];ball(0,.108,0,.022,.010,.022,shade(c,.7));place(f,(x,.022,z),turned(0,yaw))
def for_two(v,s):
    """They sit at z -.75 with their feet towards +Z. Everything is where either of them can reach it."""
    back,main,soft=STYLES[v]
    part(0,0,0,2.2,.022,2.2,shade(main,.9),'padded');k=len(parts);picture(0,-1.08,0,2.16,2.16,QUILT.at[v]);tilted(k,(0,.0235,0),-90)
    cushion(-.50,-.92,8,main);cushion(.50,-.94,-12,soft)
    if s=='Bare':return
    # A bucket, with the good one in it, and a cloth round its neck.
    x,z=.86,-.42;drum(x,.022,z,.19,.03,shade(STEEL,.8));part(x,.04,z,.225,.19,.225,STEEL,'round');drum(x,.225,z,.245,.014,shade(STEEL,1.08));drum(x,.226,z,.205,.012,'e8f2f4')
    for i in range(9):a=i*2.4;r=.085*math.sqrt(i/9);f=len(parts);box(0,0,0,.040,.036,.040,'eef7f8');place(f,(x+r*math.cos(a),.225,z+r*math.sin(a)),turned(i*31,i*47,0))
    f=len(parts);drum(0,0,0,.080,.20,'2f5a3c');part(0,.20,0,.080,.07,.080,'2f5a3c','cone');drum(0,.24,0,.030,.08,'2f5a3c');drum(0,.25,0,.036,.075,'d9b25a');box(0,.06,.041,.055,.07,.002,'f6efdc');place(f,(x,.10,z),turned(16,30,-14))
    f=len(parts);box(0,0,0,.23,.012,.06,'fbf7ec');place(f,(x+.02,.240,z+.09),turned(20,18,0))
    for q in (-1,1):ball(x+q*.118,.16,z,.022,.05,.03,shade(STEEL,.75))
    # Two flutes, side by side.
    flute=json.loads((root/'props/bar/champagne_flute.kit').read_text())['variants']['Default']['Full']
    for fx,fz in ((.10,.34),(-.08,.37)):f=len(parts);parts.extend(json.loads(json.dumps(flute)));place(f,(fx,.022,fz),turned())
    # Strawberries, and a bowl of cream that somebody has had a finger in.
    drum(0,.022,-.16,.11,.012,'f4f0e4');part(0,.030,-.16,.21,.055,.21,'f4f0e4','round');drum(0,.083,-.16,.19,.006,'fffaf0')
    for i in range(13):a=i*2.4;r=.078*math.sqrt(i/13);berry(r*math.cos(a),.080+.028*(1-i/13),-.16+r*math.sin(a),.95,(i*37)%70-35)
    drum(.02,.022,.06,.085,.05,main);drum(.02,.068,.06,.074,.006,'fffaf0');ball(.025,.076,.065,.03,.014,.03,'fffaf0')
    f=len(parts);chocolates('Red' if v!='Blue ribbon' else 'Gold','');place(f,(.03,.022,.60),turned(0,-16))
    # One rose each, in a bottle that had something else in it.
    drum(.0,.022,.86,.070,.13,'7fa08a');part(0,.15,.86,.070,.045,.070,'7fa08a','cone');drum(0,.18,.86,.030,.05,'7fa08a');c={'Roses':'c8303f','Blue ribbon':'f0a8b0','Lemon':'f2c43d'}[v];rose(0,.13,.86,c,.27,7);rose(.006,.13,.86,shade(c,1.08),.22,-11)
    for jx,jz in ((-.56,.62),(.54,.66)):drum(jx,.022,jz,.13,.012,main);drum(jx,.034,jz,.062,.075,'f6ecd2');ball(jx+.012,.100,jz+.022,.018,.05,.014,'f6ecd2');stem((jx,.105,jz),(jx,.118,jz),.002,'2b2c30');bulb(jx,.130,jz,.022,'ffc35a')
    # A straw hat that has come off, and one sandal.
    f=len(parts);drum(0,0,0,.34,.012,'e9cf94');part(0,.01,0,.19,.09,.19,'e9cf94','round');ball(0,.10,0,.185,.05,.185,'e9cf94');drum(0,.014,0,.198,.030,main);place(f,(-.84,.022,-.16),turned(0,20,0))
    for i in range(9):a=i*2.1;ball((.22+.085*i)*math.cos(a),.027,.1+(.16+.07*i)*math.sin(a),.030,.006,.022,shade(c,1+.1*(i%3)))

# ------------------------------------------------------------------ the edge of the water
def rushes(v,s):
    n,r,tall={'Clump':(26,.42,1.45),'Wide clump':(48,.95,1.55),'Short grass':(30,.48,.70)}[v];rng=random.Random(len(v)*5)
    for i in range(n):
        a=i*2.4;q=r*math.sqrt((i+.5)/n);x,z=q*math.cos(a),q*math.sin(a)*(.55 if v=='Wide clump' else .9);h=tall*rng.uniform(.68,1.);lx,lz=rng.uniform(-.16,.16)*h,rng.uniform(-.16,.16)*h;c=LEAF[i%4]
        mid=(x+lx*.35,h*.6,z+lz*.35);stem((x,-.3,z),mid,.010,c);stem(mid,(x+lx,h,z+lz),.006,shade(c,1.12))
        if v!='Short grass' and i%4==0:
            y=h*.80;f=len(parts);drum(0,0,0,.040,.15,'6a4326');part(0,.145,0,.040,.016,.040,'6a4326','ball');stem((0,.15,0),(0,.22,0),.0035,PALE);place(f,(x+lx*.62,y-.06,z+lz*.62),turned(lz*30,0,-lx*30))
def lilies(v,s):
    rng=random.Random(4 if v=='Pink' else 9);c={'Pink':'eaa0b8','White':'fbf7ef'}[v]
    for i,(x,z,r) in enumerate(((0,0,.24),(.38,.14,.20),(-.33,.22,.22),(.12,-.36,.21),(-.30,-.24,.17),(.54,-.22,.16),(-.06,.44,.18),(-.62,.0,.15),(.34,.48,.13))):
        g=LEAF[1+i%3];drum(x,.004,z,r*2,.010,g);drum(x,.012,z,r*1.84,.004,shade(g,1.12));f=len(parts);box(0,0,0,r*.16,.013,r*.62,'3c6a62');place(f,(x+r*.72*math.cos(i*2),.004,z+r*.72*math.sin(i*2)),turned(0,90-math.degrees(i*2)))
        for k in range(5):a=i+k*1.1;stem((x,.017,z),(x+r*.8*math.cos(a),.017,z+r*.8*math.sin(a)),.0025,shade(g,.86))
        if i in (0,3,7):
            for ring,(m,d,h,lean) in enumerate(((8,.062,.040,50),(6,.036,.058,26))):
                for k in range(m):a=k*math.tau/m+ring*.4;f=len(parts);part(0,0,0,.040,.085,.018,shade(c,1-.05*(k%2)),'ball');place(f,(x+.05+d*.4*math.cos(a),.022,z+d*.4*math.sin(a)),turned(lean,90-math.degrees(a),0))
            ball(x+.05,.058,z,.034,.030,.034,'f0c23c')
def jetty(v,s):
    """Six planks out over the water, +Z. Nobody has gone through it yet."""
    W,L=1.15,3.2;y=.34
    for i in range(16):z=-.9+i*.20;c=shade(PALE,(.94,1.05,.88,1.0)[i%4]);f=len(parts);box(0,0,0,W+.05*((i*7)%3-1),.040,.178,c);place(f,(.012*((i*5)%3-1),y,z),turned(0,((i*13)%5-2)*.6,0))
    for q in (-1,1):
        box(q*(W/2-.10),y-.09,L/2-.8,.09,.09,L-.1,OAK)
        for z,h in ((-.6,.0),(.75,.0),(2.05,.34)):drum(q*(W/2-.02),-1.5,z,.13,1.5+y+h+.04,OAK);h and drum(q*(W/2-.02),y+h+.03,z,.145,.03,'5b6a52')
    for i in range(4):a=i*math.tau/4;stem((W/2-.02+.075*math.cos(a),y+.16+.012*i,2.05+.075*math.sin(a)),(W/2-.02+.075*math.cos(a+1.6),y+.17+.012*i,2.05+.075*math.sin(a+1.6)),.014,'d9c79a')
def duck_house(v,s):
    c={'Blue':'7fa3bd','Green':'6f9a7c'}[v]
    for q in (-1,1):drum(q*.34,-1.2,0,.10,1.25,OAK)
    box(0,.04,.10,.95,.05,1.0,PALE);f=len(parts);box(0,0,0,.34,.022,.55,PALE);[box(0,.022,-.2+i*.1,.34,.014,.02,OAK) for i in range(5)];place(f,(0,-.02,.82),turned(17,0,0))
    for q in (-1,1):box(q*.30,.09,-.06,.05,.42,.58,c)
    box(0,.09,-.33,.62,.42,.05,c);box(-.215,.09,.22,.19,.42,.05,c);box(.215,.09,.22,.19,.42,.05,c);box(0,.37,.22,.26,.14,.05,c);box(0,.09,-.05,.56,.02,.5,'d9b25a')
    for q in (-1,1):f=len(parts);box(0,0,0,.50,.035,.76,'8a4a3a');[box(-.2+i*.1,.035,0,.012,.008,.76,shade('8a4a3a',.8)) for i in range(5)];place(f,(q*.205,.585,-.05),turned(0,0,-q*33))
    f=len(parts);part(0,0,0,.62,.20,.05,c,'cone');place(f,(0,.50,.20),turned());box(0,.42,.25,.20,.07,.012,'f4ead0');part(0,.72,-.05,.05,.10,.05,'d9a53c','cone')

if __name__=='__main__':
    quilts();T='outdoor lake water '
    asset('strawberry','Strawberry','props/food','food snack strawberry fruit picnic',strawberry);asset('chocolate_box','Box of chocolates','props/food','food snack chocolate heart gift',chocolates,variants=('Red','Gold'))
    asset('picnic_seat_for_two','Picnic for two','furniture/tables','outdoor picnic blanket rug romantic champagne couple lake',for_two,variants=tuple(STYLES),states=('Champagne','Bare'),texture=QUILT.code(True),climb='rough')
    L='landscaping/lakeside';asset('bulrushes','Bulrushes',L,T+'reeds rushes plant',rushes,variants=('Clump','Wide clump','Short grass'));asset('lily_pads','Lily pads',L,T+'lily flower plant',lilies,variants=('Pink','White'))
    asset('lake_jetty','Little jetty',L,T+'jetty pier planks',jetty,climb='rough');asset('duck_house','Duck house',L,T+'duck house nest',duck_house,variants=('Blue','Green'),climb='rough',home={'species':'duck','coat':'Drake','with':[['duck','Brown'],['duckling','']]+[['duckling','']]*3+[['duck','White']]})
