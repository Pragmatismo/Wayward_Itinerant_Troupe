"""How people get to work: cars, push bikes, a motorbike and a scooter, and how to ride them.
+Z is forward, metres, wheels on the ground at y=0. Each kit carries a `vehicle` block that
the game reads: what kind it is, how fast, where the rider sits, who it suits, and which
rows of the recipe are wheels and pedals so that they can turn.
Original work for Wayward and forks. Run from anywhere: python3 source/generators/vehicles.py"""
import json
import math
from kit_recipe import asset, part, parts, stem, root
from lessons import save

RUBBER='1b2027'; CHROME='a3aba8'; GLASS='25353f'; DARK='23272d'; LAMP='f3e6b8'; TAIL='a3272c'; AMBER='c9782a'; PLATE='e6dfc8'; LEATHER='4a2c22'
turns=[]

# --- Shapes ------------------------------------------------------------------

def lid(rows):
    """Close the top."""
    y,x,z,w,d,c=rows[-1];return rows+[[y,x,z,.001,.001,c]]
def rim(rows,corner,y,z=None,side=1):
    """A point on the skin at this height: at this z, or right on the front (side=1) or back corner."""
    for a,b in zip(rows,rows[1:]):
        if a[0]<=y<=b[0]:break
    t=(y-a[0])/max(1e-6,b[0]-a[0]);mid,w,d=(a[k]+(b[k]-a[k])*t for k in(2,3,4))
    if z is None:k=.5**(1/corner);return w*k,y,mid+side*d*k
    return w*max(0,1-abs((z-mid)/d)**corner)**(1/corner),y,z
def pillar(rows,corner,low,high,a,b,r,c):
    """Follows the glass from a to b (z at the bottom and top), or up a corner if those are 'front' or 'back'."""
    if isinstance(a,str):k=1 if a=='front' else -1;ends=[rim(rows,corner,y,None,k) for y in(low,(low+high)/2,high)]
    else:ends=[rim(rows,corner,y,z) for y,z in((low,a),((low+high)/2,(a+b)/2),(high,b))]
    for s in(-1,1):tube([(s*x,y,z) for x,y,z in ends],r,c)
def loft(rows,corner=5,n=44,shine=.34):
    rows=lid(rows)
    parts.append(['loft',rows[-1][5],0,0,0,1,1,1,0,shine,0,0,dict(rows=rows,corner=corner,n=n,exact=True)])
def disc(x,y,z,r,w,c,shine=.6):parts.append(['round',c,x,y,z,r*2,w,r*2,0,shine,90,0])      # axis along X
def lamp(x,y,z,r,w,c,shine=.25):parts.append(['round',c,x,y,z,r*2,w,r*2,0,shine,0,90])      # axis along Z
def block(x,y,z,w,h,d,c,soft=False,shine=.5,pitch=0,yaw=0,tilt=0):parts.append(['padded' if soft else 'box',c,x,y,z,w,h,d,yaw,shine,tilt,pitch])
def tube(points,r,c):
    for a,b in zip(points,points[1:]):
        if math.dist(a,b)>1e-4:stem(a,b,r,c)
def arc(y,z,r,a,b,n,x=0):return [(x,y+r*math.cos(math.radians(a+(b-a)*i/n)),z+r*math.sin(math.radians(a+(b-a)*i/n))) for i in range(n+1)]
def turning(first,at,r,gear=False):turns.append(dict({'from':first,'to':len(parts),'at':[round(v,4) for v in at],'r':r},**({'gear':True} if gear else {})))

# --- Cars --------------------------------------------------------------------

def car_wheels(track,front,back,r,hub,arch=None):
    for z in(front,back):
        for s in(-1,1):
            if arch:disc(s*(arch-.05),r+.03,z,r+.065,.11,RUBBER,.9)
    for z in(front,back):
        for s in(-1,1):
            first=len(parts)
            disc(s*track,r,z,r,.17,RUBBER,.9);disc(s*(track+.082),r,z,r*.66,.02,CHROME);disc(s*(track+.094),r,z,r*.52,.014,hub)
            disc(s*(track+.102),r,z,r*.17,.018,CHROME)
            for i in range(5):
                a=math.tau*i/5;block(s*(track+.101),r+r*.36*math.cos(a),z+r*.36*math.sin(a),.008,.042,.042,DARK)
            turning(first,(s*track,r,z),r)

HATCH={'Mustard':('b5832b','8d6420'),'Petrol':('28575f','1d4148'),'Plum':('5f3148','462235'),'Cream':('d8cba8','b09f78')}
def hatchback(v='Mustard',s='Default'):
    """Small, round and slightly overloaded."""
    turns.clear();c,d=HATCH[v]
    loft([[.19,0,0,.66,1.62,DARK],[.27,0,0,.735,1.74,DARK],[.275,0,0,.74,1.75,c],[.46,0,0,.775,1.80,c],[.62,0,0,.77,1.785,c],[.74,0,-.02,.745,1.73,c],[.81,0,-.05,.70,1.63,c],[.835,0,-.08,.62,1.50,c]])
    # The glasshouse, with a painted roof.
    top=[[.80,0,-.42,.675,1.22,GLASS],[1.02,0,-.44,.635,1.08,GLASS],[1.27,0,-.46,.565,.86,GLASS],[1.275,0,-.46,.575,.875,c],[1.335,0,-.46,.55,.83,c],[1.37,0,-.46,.45,.69,c],[1.378,0,-.46,.30,.5,c]]
    loft(top,corner=6,shine=.22);pillar(top,6,.81,1.268,'front','',.030,c);pillar(top,6,.81,1.268,'back','',.055,c);pillar(top,6,.81,1.268,-.42,-.44,.028,c)
    for s in(-1,1):
        block(s*.774,.545,-.05,.012,.022,3.0,CHROME)
        for z in(.52,-.44):block(s*.772,.60,z,.008,.36,.010,d)
        block(s*.785,.67,-.28,.018,.022,.13,CHROME,True)
        tube([(s*.70,.83,.60),(s*.80,.90,.58)],.012,DARK);block(s*.82,.925,.57,.11,.09,.055,c,True)
        lamp(s*.51,.60,1.755,.115,.07,CHROME);lamp(s*.51,.60,1.78,.098,.05,LAMP);lamp(s*.51,.43,1.775,.045,.05,AMBER)
        block(s*.56,.62,-1.775,.15,.21,.05,TAIL,True);block(s*.56,.56,-1.79,.13,.05,.04,AMBER)
        block(s*.23,.862,.82,.30,.010,.018,DARK,pitch=20)
    for z in(1.80,-1.83):block(0,.335,z,1.40,.10,.10,CHROME,True)
    for i in range(4):block(0,.525+i*.04,1.775,.62,.016,.03,DARK)
    block(0,.355,1.862,.42,.09,.012,PLATE);block(0,.50,-1.80,.42,.09,.02,PLATE)
    lamp(0,.70,1.755,.035,.03,CHROME)
    # A cushion and a map on the parcel shelf, and an aerial.
    tube([(.52,1.33,.18),(.60,1.72,-.06)],.005,DARK)
    car_wheels(.725,1.16,-1.17,.27,d,.79)

ESTATE={'Forest':('2c4636','8a5a34'),'Navy':('27344f','8a5a34'),'Burgundy':('632a2e','946640'),'Bronze':('6d5233','4c2f1d')}
def estate(v='Forest',s='Default'):
    """Long, wooden and room for a dog. There has been a dog."""
    turns.clear();c,wood=ESTATE[v]
    loft([[.22,0,0,.74,2.10,DARK],[.30,0,0,.82,2.24,DARK],[.305,0,0,.825,2.25,c],[.52,0,0,.86,2.28,c],[.70,0,0,.855,2.26,c],[.80,0,-.01,.83,2.21,c],[.855,0,-.03,.77,2.12,c],[.87,0,-.05,.66,2.0,c]],corner=7)
    top=[[.84,0,-.62,.755,1.60,GLASS],[1.05,0,-.65,.72,1.49,GLASS],[1.33,0,-.70,.655,1.30,GLASS],[1.335,0,-.70,.665,1.315,c],[1.39,0,-.70,.645,1.28,c],[1.42,0,-.70,.54,1.14,c],[1.427,0,-.70,.36,.95,c]]
    loft(top,corner=8,shine=.22);pillar(top,8,.86,1.325,'front','',.030,c);pillar(top,8,.86,1.325,'back','',.050,c)
    for z in(-.12,-1.0):pillar(top,8,.86,1.325,z,z,.030,c)
    for s in(-1,1):
        # Wood down the side, framed.
        for a,b in((1.02,-.10),(-.12,-.98),(-1.0,-2.02)):
            block(s*.861,.60,(a+b)/2,.012,.20,abs(a-b)-.03,wood);block(s*.866,.60,(a+b)/2,.010,.012,abs(a-b)-.06,LEATHER)
        for y in(.495,.705):block(s*.864,y,-.50,.018,.022,3.06,'b88a55')
        for z in(-.30,-1.14):block(s*.872,.76,z,.018,.022,.14,CHROME,True)
        for z in(.98,-.11,-.99):block(s*.858,.60,z,.008,.44,.010,DARK)
        tube([(s*.77,.87,.76),(s*.88,.95,.74)],.013,CHROME);block(s*.90,.98,.73,.12,.10,.05,CHROME,True)
        for k in(.52,.70):lamp(s*k,.62,2.215,.092,.08,CHROME);lamp(s*k,.62,2.24,.078,.05,LAMP)
        block(s*.74,.62,-2.245,.13,.30,.05,TAIL,True);block(s*.74,.545,-2.262,.11,.07,.04,AMBER)
        block(s*.27,.893,1.05,.36,.010,.018,DARK,pitch=16)
        # Roof rack.
        tube([(s*.55,1.49,.32),(s*.55,1.49,-1.78)],.014,CHROME)
        for z in(.25,-.42,-1.09,-1.72):tube([(s*.55,1.39,z),(s*.55,1.49,z)],.011,CHROME)
    for z in(.18,-.33,-.84,-1.35,-1.70):tube([(-.55,1.49,z),(.55,1.49,z)],.011,CHROME)
    for z in(2.27,-2.31):block(0,.40,z,1.66,.13,.12,CHROME,True);block(0,.40,z+(.045 if z>0 else -.045),1.60,.030,.05,DARK)
    block(0,.62,2.235,.78,.18,.06,CHROME,True)
    for i in range(9):block(-.32+i*.08,.62,2.262,.022,.14,.03,DARK)
    block(0,.40,2.338,.44,.095,.012,PLATE);block(0,.63,-2.285,.44,.095,.02,PLATE)
    block(0,.75,-2.24,.60,.018,.05,CHROME)
    car_wheels(.815,1.42,-1.38,.31,c,.875)

VAN={'Moss':('4f6140','d9cda9'),'Rust':('9a4a2a','dccfae'),'Lagoon':('2b6a72','d9cda9')}
def camper(v='Rust',s='Default'):
    """Home for the summer. The curtains stay shut until ten."""
    turns.clear();c,top=VAN[v]
    top_=[[.24,0,0,.74,1.98,DARK],[.32,0,0,.83,2.08,DARK],[.325,0,0,.835,2.09,c],[.70,0,0,.875,2.13,c],[.98,0,0,.87,2.12,c],[1.0,0,0,.872,2.12,CHROME],[1.03,0,0,.872,2.12,CHROME],[1.035,0,0,.865,2.11,top],[1.12,0,-.01,.855,2.085,top],
        [1.125,0,-.01,.845,2.07,GLASS],[1.55,0,-.06,.80,1.93,GLASS],[1.555,0,-.06,.812,1.945,top],[1.70,0,-.08,.785,1.87,top],[1.80,0,-.09,.69,1.74,top],[1.83,0,-.09,.52,1.52,top]]
    loft(top_,corner=6,shine=.36);pillar(top_,6,1.12,1.55,'front','',.045,top);pillar(top_,6,1.12,1.55,'back','',.06,top)
    for z in(.98,.16,-.68,-1.50):pillar(top_,6,1.12,1.55,z,z,.034,top)
    for s in(-1,1):
        # Curtains, on their little wires.
        for i,z in enumerate((-.02,-.13,-.41,-.52,-.84,-.95,-1.24,-1.35)):block(s*.834,1.33,z,.018,.36,.075,('8d3f34','c98a3a')[i%2],tilt=s*6.5)
        for z in(.98,.10):block(s*.874,.72,z,.008,.60,.010,DARK)
        tube([(s*.877,.82,-.02),(s*.877,.82,-1.62)],.009,CHROME)
        block(s*.885,.90,.24,.018,.024,.14,CHROME,True)
        tube([(s*.84,1.14,1.48),(s*.96,1.20,1.52)],.012,CHROME);block(s*.985,1.27,1.52,.085,.17,.03,CHROME,True)
        lamp(s*.58,.76,2.085,.135,.08,CHROME);lamp(s*.58,.76,2.112,.115,.05,LAMP);lamp(s*.58,.98,2.085,.04,.05,AMBER)
        block(s*.70,.72,-2.10,.10,.26,.05,TAIL,True)
        block(s*.33,1.21,2.055,.40,.012,.018,DARK,tilt=s*12,pitch=-18)
    tube([(0,1.10,2.09),(0,1.58,1.89)],.022,top)
    # Spare wheel on the nose, a flower on that.
    lamp(0,.72,2.145,.27,.11,RUBBER,.9);lamp(0,.72,2.205,.20,.03,top)
    for i in range(6):
        a=math.tau*i/6;lamp(.085*math.cos(a),.72+.085*math.sin(a),2.224,.045,.012,'8d3f34',.7)
    lamp(0,.72,2.232,.045,.014,'c98a3a',.7)
    for z in(2.17,-2.18):block(0,.40,z,1.62,.13,.09,CHROME,True)
    block(0,.52,-2.12,.44,.095,.02,PLATE);block(0,.405,2.222,.44,.09,.012,PLATE)
    # Roof bars, a rolled awning and a board that has never been in the sea.
    for z in(.72,-.92):
        tube([(-.62,1.80,z),(-.62,1.90,z),(.62,1.90,z),(.62,1.80,z)],.014,CHROME)
    parts.append(['round','c98a3a',-.40,1.965,-.10,.12,1.95,.12,0,.9,0,90])
    parts.append(['ball',top,.24,1.955,-.10,.50,.065,2.25,0,.3,0,0]);parts.append(['ball','8d3f34',.24,1.962,-.10,.07,.066,2.22,0,.3,0,0])
    tube([(.24,1.90,-1.06),(.24,1.80,-1.10)],.022,'8d3f34')
    car_wheels(.795,1.34,-1.32,.31,top,.89)

# --- For day trips --------------------------------------------------------------

BUS={'Sunrise':('c8842c','e2d6b4','7c3324'),'Harbour':('2a5660','e2d6b4','b5832b'),'Fig':('553049','ddcfae','b5832b')}
def minibus(v='Harbour',s='Default'):
    """Seats eleven. Has been to all of the places on the leaflet, several times."""
    turns.clear();c,top,trim=BUS[v]
    skin=[[.26,0,0,.80,2.72,DARK],[.34,0,0,.93,2.86,DARK],[.345,0,0,.935,2.87,c],[.72,0,0,.975,2.92,c],[1.02,0,0,.97,2.91,c],[1.03,0,0,.974,2.915,trim],[1.10,0,0,.970,2.91,trim],[1.105,0,0,.962,2.90,top],[1.17,0,0,.955,2.88,top],
        [1.175,0,0,.945,2.865,GLASS],[1.86,0,-.05,.895,2.72,GLASS],[1.865,0,-.05,.908,2.735,top],[2.03,0,-.07,.885,2.67,top],[2.14,0,-.08,.79,2.53,top],[2.18,0,-.08,.60,2.30,top]]
    loft(skin,corner=8,n=52,shine=.34);pillar(skin,8,1.17,1.862,'front','',.055,top);pillar(skin,8,1.17,1.862,'back','',.050,top)
    for z in(1.86,.98,.08,-.82,-1.72):pillar(skin,8,1.17,1.862,z,z,.040,top)
    for s in(-1,1):
        # A curtain gathered at each window, and heads of seats behind the glass.
        for i,z in enumerate((.86,.20,-.04,-.70,-.94,-1.60)):block(s*.918,1.56,z,.016,.50,.075,trim,tilt=s*4.2)
        block(s*.982,.62,-.42,.012,.030,3.6,CHROME)
        for z in(1.86,.98):block(s*.979,.78,z,.008,.80,.010,DARK)
        block(s*.99,.95,1.74,.018,.024,.14,CHROME,True)
        tube([(s*.90,1.22,2.52),(s*1.06,1.30,2.62)],.014,CHROME);block(s*1.09,1.44,2.62,.10,.30,.05,DARK,True)
        lamp(s*.68,.70,2.86,.13,.08,CHROME);lamp(s*.68,.70,2.89,.11,.05,LAMP);lamp(s*.68,.48,2.86,.05,.05,AMBER)
        block(s*.80,.72,-2.90,.10,.34,.05,TAIL,True);block(s*.80,.50,-2.90,.10,.08,.05,AMBER)
        block(s*.34,1.23,2.86,.52,.012,.020,DARK,tilt=s*10,pitch=-12)
        for z in(1.62,-1.70):block(s*.972,.42,z,.02,.03,.70,DARK)
    # Sliding door on the left, with a step.
    block(.984,.80,.56,.010,.92,.82,c);block(.990,.95,.24,.018,.030,.16,CHROME,True);block(.93,.27,.56,.26,.045,.76,DARK)
    block(.990,1.07,.56,.008,.07,.83,trim)
    # Name board, grille, bumpers, a ladder and other people's luggage.
    block(0,1.97,2.66,1.10,.20,.10,DARK,True);block(0,1.97,2.715,.98,.13,.012,LAMP)
    for i in range(6):block(0,.58+i*.045,2.905,.78,.018,.03,DARK)
    for z in(2.94,-2.95):block(0,.42,z,1.80,.14,.11,CHROME,True)
    block(0,.425,3.002,.44,.10,.012,PLATE);block(0,.62,-2.915,.44,.10,.02,PLATE)
    for s in(-1,1):
        tube([(s*.62,2.29,1.50),(s*.62,2.29,-2.30)],.016,CHROME)
        for z in(1.44,.18,-1.08,-2.24):tube([(s*.62,2.12,z),(s*.62,2.29,z)],.013,CHROME)
        tube([(-.44+s*.15,.62,-2.97),(-.44+s*.15,2.16,-2.90),(-.44+s*.15,2.29,-2.52)],.014,CHROME)
    for z in(1.42,.66,-.10,-.86,-1.62,-2.24):tube([(-.62,2.27,z),(.62,2.27,z)],.012,CHROME)
    for i in range(6):y=.76+i*.26;tube([(-.59,y,-2.965+i*.012),(-.29,y,-2.965+i*.012)],.011,CHROME)
    block(-.26,2.41,-1.30,.56,.22,.42,LEATHER,True);block(.28,2.39,-1.36,.50,.18,.60,'2f4a55',True);block(-.05,2.40,-.62,.86,.20,.40,trim,True)
    parts.append(['round','c98a3a',.30,2.36,.30,.13,1.15,.13,0,.9,0,90]);parts.append(['ball','a3272c',-.26,2.42,.24,.30,.30,.30,0,.5,0,0])
    car_wheels(.925,1.72,-1.78,.35,top,.985)

LAUNCH={'Gannet':('27344f','d9cda9','a3272c'),'Kelp':('2c4636','d9cda9','c98a3a'),'Rosehip':('6b2730','d9cda9','2a5660')}
def launch(v='Gannet',s='Default'):
    """A small wooden boat with a wheelhouse, a bench down each side and an opinion of the weather.
    The waterline is y=0."""
    turns.clear();c,cream,trim=LAUNCH[v];deck='9a7446'
    # Outside from the keel up, over the rail and down again to the floor. The bow is +Z.
    skin='7d5c35'
    rows=[[-.52,0,.05,.28,2.2,DARK],[-.34,0,.10,.68,2.65,DARK],[-.10,0,.14,.92,2.95,trim],[-.02,0,.15,.96,3.02,trim],[-.015,0,.15,.965,3.03,cream],[.05,0,.16,.99,3.06,cream],[.055,0,.16,.995,3.07,c],[.34,0,.20,1.09,3.18,c],[.56,0,.22,1.16,3.26,c],
        [.57,0,.22,1.20,3.31,deck],[.64,0,.22,1.20,3.31,deck],[.645,0,.22,1.09,3.18,deck],[.63,0,.22,1.08,3.17,skin],[.115,0,.16,.95,3.0,skin],[.11,0,.16,.94,2.99,deck],[.108,0,.16,.001,.001,deck]]
    parts.append(['loft',c,0,0,0,1,1,1,0,.45,0,0,dict(rows=rows,corner=4.5,bow=1,n=56,exact=True)])
    for i in range(-5,6):block(i*.165,.105,-.55,.010,.006,3.9,'6e5130')
    for s in(-1,1):
        # Benches, cushions and the rail.
        block(s*.74,.40,-1.05,.44,.055,2.85,deck,True);block(s*.74,.455,-1.05,.40,.075,2.75,trim,True,.75)
        for z in(-2.25,-1.05,.15):block(s*.62,.24,z,.05,.28,.05,'7d5c35')
        tube([(s*1.10,.66,.70),(s*1.10,1.02,.62),(s*1.13,1.02,-1.40),(s*1.02,1.02,-2.55),(s*1.00,.66,-2.58)],.016,CHROME)
        for z in(-.10,-.80,-1.50):stem((s*1.13,.64,z),(s*1.13,1.02,z),.011,CHROME)
        # Old tyres down the side.
        for z in(.62,-.62,-1.80):disc(s*1.235,.36,z,.17,.10,RUBBER,.95);disc(s*1.29,.36,z,.085,.012,c,.9)
        # Awning posts.
        for z in(.55,-2.35):stem((s*.98,.62,z),(s*.96,1.98,z),.020,cream)
    tube([(-1.00,1.02,-2.56),(1.00,1.02,-2.56)],.016,CHROME)
    # A striped awning.
    for i in range(12):
        z=.62-(i+.5)*.262;block(0,2.02,z,2.12,.035,.262,cream if i%2 else trim)
        for s in(-1,1):block(s*1.07,1.945,z,.030,.15,.262,cream if i%2 else trim)
    # Wheelhouse, forward.
    house=[[.60,0,1.55,.62,.68,cream],[1.18,0,1.52,.62,.66,cream],[1.185,0,1.52,.605,.645,GLASS],[1.80,0,1.46,.575,.60,GLASS],[1.805,0,1.46,.60,.625,cream],[1.86,0,1.45,.70,.76,trim],[1.92,0,1.45,.70,.76,trim],[1.96,0,1.45,.55,.62,trim]]
    loft(house,corner=6,n=36,shine=.4)
    for z in('front','back'):pillar(house,6,1.18,1.802,z,'',.040,cream)
    pillar(house,6,1.18,1.802,1.50,1.46,.030,cream)
    block(0,.88,.845,.52,.62,.03,deck);block(.18,.90,.825,.03,.10,.03,CHROME)
    # Funnel, mast, lamp, life ring, anchor and rope.
    stem((.30,1.94,1.20),(.30,2.42,1.12),.085,trim);stem((.30,2.34,1.135),(.30,2.44,1.115),.092,DARK)
    stem((-.10,1.94,1.45),(-.10,3.05,1.38),.024,deck);lamp(-.10,2.86,1.42,.045,.07,LAMP);tube([(-.10,3.0,1.38),(0,.70,3.18)],.005,DARK);tube([(-.10,3.0,1.38),(0,2.04,-2.46)],.005,DARK)
    for i,k in enumerate(('8d3f34','d9cda9','2a5660','c98a3a','8d3f34','d9cda9')):
        t=(i+1)/7;block(-.10+.10*t,3.0-2.3*t-.10,1.38+1.8*t,.012,.17,.13,k)
    first=[(.63*1.02,1.0+.17*math.cos(a),1.50+.17*math.sin(a)) for a in(math.tau*i/20 for i in range(21))]
    for s in(-1,1):tube([(s*x,y,z) for x,y,z in first],.040,'c05a2a')
    tube([(.0,.70,2.60),(.0,.70,3.05)],.03,DARK);tube([(-.16,.70,2.72),(.0,.68,2.60),(.16,.70,2.72)],.024,DARK)
    for i in range(3):tube([(-.32+.13*math.cos(a),.67+i*.035,2.45+.13*math.sin(a)) for a in(math.tau*k/14 for k in range(15))],.018,'b98a4d')
    block(0,.44,-2.86,.34,.26,.22,DARK,True);block(0,.30,-3.02,.46,.10,.03,cream)
    stem((-.55,.64,-2.62),(-.55,1.72,-2.78),.014,deck);block(-.55,1.52,-2.98,.012,.28,.42,trim)
# --- Push bikes ----------------------------------------------------------------

def bike_wheel(z,r,tyre,rim,spokes=14,x=0,wide=1.,hub=.028):
    first=len(parts);n=28
    ring=[(x,r+(r-tyre)*math.cos(math.tau*i/n),z+(r-tyre)*math.sin(math.tau*i/n)) for i in range(n+1)];tube(ring,tyre,RUBBER)
    inner=r-tyre*2.25
    ring=[(x,r+inner*math.cos(math.tau*i/n),z+inner*math.sin(math.tau*i/n)) for i in range(n+1)];tube(ring,tyre*.62,rim)
    for i in range(spokes):
        a=math.tau*i/spokes;b=a+(.5 if i%2 else -.5);k=.022*(1 if i%4<2 else -1)
        stem((x+k,r+hub*.7*math.cos(b),z+hub*.7*math.sin(b)),(x,r+inner*math.cos(a),z+inner*math.sin(a)),.0028,CHROME)
    disc(x,r,z,hub,.075,CHROME)
    turning(first,(0,r,z),r)

def cranks(bb,long=.165,ring=.095,guard=None):
    """Right pedal starts at the top."""
    y,z=bb;first=len(parts);disc(-.052,y,z,ring,.008,CHROME);disc(-.050,y,z,ring*.62,.012,DARK);disc(0,y,z,.024,.13,CHROME)
    for s in(-1,1):
        k=-s # right side (x<0) up
        stem((s*.066,y,z),(s*.074,y+k*long,z),.010,CHROME);block(s*.118,y+k*long,z,.085,.022,.085,RUBBER)
    turning(first,(0,y,z),long,True)

def drive(bb,hub,c,r=.095,h=.040,x=-.052):
    # Chain, top and bottom run.
    for t in(1,-1):stem((x,bb[0]+t*r,bb[1]),(x,hub[0]+t*h,hub[1]),.0045,c)
    disc(x,hub[0],hub[1],h,.014,DARK)

def saddle(y,z,c=LEATHER,long=.27,wide=.19):
    parts.append(['loft',c,0,y,z,1,1,1,0,.6,0,0,dict(rows=[[-.045,0,-.02,.03,.08,c],[-.028,0,-.02,wide*.42,long*.42,c],[-.008,0,-.025,wide*.5,long*.48,c],[.004,0,-.025,wide*.44,long*.45,c],[.008,0,-.025,wide*.2,long*.25,c],[.009,0,-.025,.001,.001,c]],corner=2.4,toe=-.9,n=24,exact=True)])

TOWN={'Bottle':('24473a','c98a3a'),'Claret':('6b2730','dccfae'),'Powder':('4c6f86','8a5a34')}
def town(v='Bottle',s='Default'):
    """Sit up, basket on the front, ring the bell at everybody."""
    turns.clear();c,d=TOWN[v];R=.325;bb=(.275,-.05);back=(R,-.49);front=(R,.56)
    bike_wheel(back[1],R,.021,CHROME);bike_wheel(front[1],R,.021,CHROME);cranks(bb);drive(bb,back,DARK)
    top=(0,.88,.355);low=(0,.74,.385);seat=(0,.70,-.20)
    tube([(0,bb[0],bb[1]),(0,.80,-.235)],.017,c);tube([top,low],.022,c)
    # The dip in the middle, for skirts and dignity.
    tube([low,(0,.52,.27),(0,.36,.11),(0,bb[0],bb[1])],.019,c);tube([(0,.83,.365),(0,.62,.27),(0,.50,.08),(0,.48,-.125)],.014,c)
    for k in(-.045,.045):
        tube([(k*.5,bb[0],bb[1]-.02),(k,back[0],back[1])],.010,c);tube([(k*.4,.70,-.20),(k,back[0],back[1])],.009,c)
        tube([(k,front[0],front[1]),(k,.62,.44),(k*.7,.72,.395)],.011,c)
    for z,a,b in((back[1],-118,38),(front[1],-100,35)):tube(arc(R,z,R+.035,a,b,12),.012,c)
    # Chain guard, rack, stand and lamp.
    block(-.066,.315,-.24,.012,.115,.52,c,True,pitch=-5)
    for k in(-.06,.06):tube([(k,.70,-.26),(k,.705,-.72)],.007,CHROME);tube([(k,.70,-.66),(k*.8,back[0],back[1])],.006,CHROME)
    for z in(-.34,-.46,-.58,-.70):tube([(-.06,.704,z),(.06,.704,z)],.006,CHROME)
    stem((.05,.27,-.12),(.135,.012,-.17),.009,CHROME)
    tube([(0,.80,-.235),(0,.835,-.243)],.013,CHROME);saddle(.875,-.255,d if v!='Claret' else LEATHER,wide=.23)
    tube([top,(0,.99,.33)],.013,CHROME)
    for k in(-1,1):tube([(0,.99,.33),(k*.12,1.01,.36),(k*.235,1.00,.29),(k*.255,.985,.16)],.011,CHROME);tube([(k*.252,.987,.20),(k*.258,.982,.065)],.017,d)
    parts.append(['ball',CHROME,.12,1.045,.345,.055,.04,.055,0,.2,0,0])
    # Basket: woven rows and a rim, with the shopping in it.
    for i,y in enumerate((.70,.755,.81,.865)):
        w=.145+.012*i;l=.105+.010*i;at=.575
        tube([(-w,y,at-l),(w,y,at-l),(w,y,at+l),(-w,y,at+l),(-w,y,at-l)],.0085 if i==3 else .0065,'a9773f' if i%2 else '8a5a2c')
    for i in range(7):
        x=-.145+i*.29/6
        for z in(-1,1):stem((x,.70,.575+z*.105),(x*1.25,.865,.575+z*.137),.0045,'a9773f')
    for i in range(4):
        z=-.07+i*.14/3
        for x in(-1,1):stem((x*.145,.70,.575+z),(x*.181,.865,.575+z*1.3),.0045,'a9773f')
    block(0,.703,.575,.27,.010,.20,'8a5a2c')
    block(-.05,.80,.58,.13,.19,.12,'cdb98c',yaw=14);stem((.07,.72,.55),(.10,1.0,.60),.020,'b98a4d');block(.045,.76,.60,.10,.09,.09,'7f9150',True)
    lamp(0,.665,.62,.035,.05,CHROME);lamp(0,.665,.648,.028,.01,LAMP);block(0,.60,-.80,.05,.05,.02,TAIL)

RACE={'Scarlet':('8f2528','e6dfc8'),'Ink':('263050','c98a3a'),'Lime':('6f8a2c','23272d')}
def racer(v='Scarlet',s='Default'):
    """All the gears, and an opinion about each of them."""
    turns.clear();c,d=RACE[v];R=.33;bb=(.275,-.03);back=(R,-.44);front=(R,.555)
    bike_wheel(back[1],R,.0125,CHROME,18);bike_wheel(front[1],R,.0125,CHROME,18);cranks(bb,ring=.10);drive(bb,back,DARK,.10,.045)
    seat=(0,.745,-.185);top=(0,.77,.345);low=(0,.66,.385)
    tube([(0,bb[0],bb[1]),seat],.0155,c);tube([seat,top],.0145,c);tube([top,low],.019,c);tube([low,(0,bb[0],bb[1])],.0175,c)
    a,b=(0,.60,.27),(0,.40,.095);stem(a,b,.0182,d)
    for k in(-.045,.045):
        tube([(k*.4,bb[0],bb[1]-.02),(k,back[0],back[1])],.0085,c);tube([(k*.3,.735,-.187),(k,back[0],back[1])],.0075,c)
        tube([(k,front[0],front[1]),(k,.50,.455),(k*.6,.655,.39)],.0095,c)
    tube([seat,(0,.855,-.225)],.0125,CHROME);saddle(.90,-.235,DARK,.27,.135)
    tube([top,(0,.80,.335),(0,.815,.43)],.013,CHROME)
    for k in(-1,1):
        tube([(0,.815,.43),(k*.19,.815,.43),(k*.20,.81,.50),(k*.20,.76,.54),(k*.20,.70,.52),(k*.20,.675,.45),(k*.20,.675,.39)],.0125,d)
        tube([(k*.20,.815,.51),(k*.20,.74,.565)],.008,CHROME)
    # Bottle, gears and brakes.
    stem((0,.42,-.055),(0,.57,-.105),.032,'cdd3cf');stem((0,.57,-.105),(0,.60,-.115),.016,DARK)
    block(-.058,.235,-.46,.012,.10,.035,CHROME,pitch=12);disc(-.058,.19,-.465,.022,.010,DARK)
    block(0,.685,.47,.05,.05,.03,CHROME);block(0,.665,-.29,.05,.05,.03,CHROME);stem((.045,.27,-.10),(.13,.012,-.14),.006,CHROME)

MOUNTAIN={'Orange':('a85224','23272d'),'Purple':('4c3570','8a9a3a'),'Steel':('58656b','a3272c')}
def mountain(v='Orange',s='Default'):
    """There are no mountains. It is about being ready."""
    turns.clear();c,d=MOUNTAIN[v];R=.33;bb=(.30,-.04);back=(R,-.46);front=(R,.60)
    for z in(back[1],front[1]):bike_wheel(z,R,.025,DARK,14)
    for z in(back[1],front[1]):
        for i in range(30):
            a=math.tau*i/30;f=len(parts);block((.010 if i%2 else -.010),R+(R-.004)*math.cos(a),z+(R-.004)*math.sin(a),.026,.012,.020,RUBBER,pitch=math.degrees(a),shine=.95)
    # The knobbles belong to the wheels too.
    mark=len(parts)-60
    turns.append({'from':mark,'to':mark+30,'at':[0,R,back[1]],'r':R});turns.append({'from':mark+30,'to':mark+60,'at':[0,R,front[1]],'r':R})
    cranks(bb,ring=.085);drive(bb,back,DARK,.085,.05)
    seat=(0,.66,-.175);top=(0,.80,.345);low=(0,.68,.385)
    tube([(0,bb[0],bb[1]),seat],.019,c);tube([seat,top],.021,c);tube([top,low],.024,c);tube([low,(0,bb[0],bb[1])],.027,c)
    stem((0,.555,.225),(0,.44,.10),.0278,d)
    for k in(-1,1):
        tube([(k*.03,bb[0],bb[1]-.03),(k*.055,back[0],back[1])],.012,c);tube([(k*.02,.65,-.18),(k*.055,back[0],back[1])],.011,c)
        # Suspension fork.
        tube([(k*.062,front[0]-.02,front[1]),(k*.062,.56,.515)],.019,d);tube([(k*.062,.56,.515),(k*.062,.70,.455)],.013,CHROME)
    block(0,.70,.435,.17,.045,.06,d,True);tube([(0,.70,.42),low],.017,d)
    tube([seat,(0,.835,-.235)],.014,CHROME);saddle(.885,-.25,DARK,.27,.16)
    tube([top,(0,.87,.33),(0,.895,.40)],.016,DARK)
    for k in(-1,1):
        tube([(0,.895,.40),(k*.10,.90,.405),(k*.18,.92,.385),(k*.30,.925,.355)],.012,DARK);tube([(k*.20,.922,.38),(k*.305,.926,.354)],.018,d)
        tube([(k*.19,.91,.40),(k*.27,.90,.42)],.006,CHROME)
    block(-.07,.25,-.48,.014,.12,.04,DARK,pitch=12);block(0,.80,-.325,.055,.075,.09,DARK,True);stem((.055,.30,-.12),(.14,.012,-.16),.008,DARK)
    # Mud, further up than you would think.
    for x,y,z in((.02,.47,.15),(-.02,.40,.05),(.018,.55,.24)):parts.append(['ball','5a4330',x,y,z,.03,.03,.03,0,.95,0,0])

# --- With an engine --------------------------------------------------------------

def motor_wheel(z,r,w,c):
    first=len(parts);disc(0,r,z,r,w,RUBBER,.9);disc(0,r,z,r*.70,w+.006,DARK);disc(0,r,z,r*.62,w+.010,CHROME);disc(0,r,z,r*.54,w+.013,DARK)
    for i in range(6):
        a=math.tau*i/6;block(0,r+r*.33*math.cos(a),z+r*.33*math.sin(a),w+.018,r*.50,.028,CHROME,pitch=math.degrees(a))
    disc(0,r,z,r*.17,w+.05,CHROME);turning(first,(0,r,z),r)

MOTOR={'Black':('23272d','b5832b'),'Oxblood':('5e2226','dccfae'),'Racing green':('24473a','c9a24a')}
def motorbike(v='Oxblood',s='Default'):
    """Sounds like it means it. Mostly it means the shops."""
    turns.clear();c,d=MOTOR[v];R=.31;back=-.64;front=.74
    motor_wheel(back,R,.125,c);motor_wheel(front,R,.10,c)
    # Frame and engine.
    for k in(-1,1):
        tube([(k*.10,.70,.36),(k*.13,.36,.30),(k*.13,.25,.02),(k*.12,.28,-.28),(k*.10,.60,-.38)],.018,DARK);tube([(k*.10,.34,-.18),(k*.10,R,back)],.024,DARK)
        tube([(k*.095,R,front),(k*.095,.86,.50)],.026,CHROME);tube([(k*.095,R-.02,front),(k*.095,.52,.655)],.034,DARK)
        tube([(k*.115,.36,back),(k*.115,.64,-.52)],.028,CHROME)
        for i in range(5):disc(k*.115,.40+i*.05,back+.022+i*.022,.036,.028,DARK)
        # Pipes that turn blue near the front.
        tube([(k*.08,.50,.20),(k*.13,.43,.34),(k*.16,.25,.24)],.024,CHROME);tube([(k*.16,.25,.24),(k*.17,.21,-.20)],.024,CHROME);tube([(k*.17,.21,-.20),(k*.175,.26,-.78)],.040,CHROME)
        # Footrests, bars and grips.
        tube([(k*.12,.30,-.02),(k*.25,.30,-.02)],.013,RUBBER)
        tube([(0,.93,.45),(k*.13,.97,.44),(k*.29,.95,.33)],.012,CHROME);tube([(k*.24,.957,.365),(k*.355,.935,.285)],.018,RUBBER)
        tube([(k*.21,.96,.38),(k*.25,1.09,.36)],.006,CHROME);block(k*.26,1.12,.36,.10,.065,.025,CHROME,True)
        stem((k*.09,.80,.55),(k*.17,.80,.57),.009,CHROME);lamp(k*.17,.80,.58,.032,.05,AMBER);stem((k*.06,.665,-.84),(k*.15,.655,-.86),.009,CHROME);lamp(k*.15,.655,-.87,.030,.05,AMBER)
        for y in(.345,.42):block(k*.095,y,.10,.10,.05,.18,CHROME,True)
    block(0,.33,.02,.25,.20,.40,'59605f',True)
    for i in range(6):block(0,.44+i*.028,.13,.24,.013,.18,CHROME,pitch=-14);block(0,.44+i*.028,-.07,.22,.013,.16,CHROME,pitch=14)
    disc(.15,.33,.02,.085,.04,CHROME);disc(-.15,.33,-.02,.095,.04,CHROME)
    # Tank, side panels, long seat, tail.
    parts.append(['loft',c,0,.62,.19,1,1,1,0,.24,0,0,dict(rows=[[0,0,-.02,.09,.24,c],[.05,0,0,.145,.285,c],[.12,0,.015,.155,.29,c],[.155,0,.005,.135,.27,d],[.165,0,.005,.13,.265,d],[.172,0,0,.125,.255,c],[.205,0,-.02,.075,.18,c],[.212,0,-.02,.001,.001,c]],corner=2.6,n=28,exact=True)])
    lamp(0,.826,.21,.032,.02,CHROME);parts[-1][11]=0
    block(0,.735,-.36,.25,.10,.66,LEATHER,True,.55);block(0,.765,-.55,.255,.10,.28,LEATHER,True,.55);block(0,.68,-.36,.255,.014,.65,CHROME)
    for k in(-1,1):block(k*.115,.55,-.27,.035,.17,.24,c,True,.24)
    tube(arc(R,back,R+.055,-95,25,10),.040,c);tube(arc(R,front,R+.05,-62,40,8),.032,c)
    block(0,.70,-.80,.15,.07,.17,c,True,.24);block(0,.675,-.895,.10,.055,.02,TAIL);block(0,.55,-.93,.18,.13,.012,PLATE,pitch=-14)
    lamp(0,.83,.63,.098,.12,CHROME);lamp(0,.83,.69,.085,.02,LAMP);lamp(-.055,.95,.52,.036,.05,DARK);lamp(.055,.95,.52,.036,.05,DARK)
    stem((.13,.27,-.06),(.27,.012,-.12),.012,DARK)

SCOOT={'Pistachio':('7c9468','d9cda9'),'Oyster':('c8bda0','6b2730'),'Midnight':('26324a','c98a3a')}
def scooter(v='Pistachio',s='Default'):
    """Buzzes. Goes everywhere at the speed of a rumour."""
    turns.clear();c,d=SCOOT[v];R=.215;back=-.52;front=.60
    for z in(back,front):
        first=len(parts);disc(0,R,z,R,.10,RUBBER,.9);disc(0,R,z,R*.60,.106,CHROME);disc(0,R,z,R*.40,.112,c);disc(0,R,z,.025,.15,CHROME)
        for i in range(4):a=math.tau*i/4+.4;block(0,R+R*.28*math.cos(a),z+R*.28*math.sin(a),.118,.022,.022,DARK)
        turning(first,(0,R,z),R)
    # Rear body with its two round cheeks.
    parts.append(['loft',c,0,.28,-.42,1,1,1,0,.24,0,0,dict(rows=[[0,0,0,.10,.26,c],[.10,0,-.01,.135,.33,c],[.24,0,0,.145,.33,c],[.34,0,.03,.125,.29,c],[.37,0,.04,.10,.26,c],[.372,0,.04,.001,.001,c]],corner=2.8,n=28,exact=True)])
    for k in(-1,1):
        parts.append(['ball',c,k*.135,.42,-.50,.17,.30,.52,0,.24,0,0]);block(k*.222,.43,-.50,.010,.022,.34,CHROME)
        lamp(k*.15,.43,-.755,.030,.05,AMBER);lamp(k*.19,.66,.43,.028,.05,AMBER)
    # Floor, leg shield and the tunnel between.
    block(0,.255,.10,.36,.045,.56,c,True,.24)
    for k in(-.13,-.075,.075,.13):block(k,.281,.10,.018,.008,.50,RUBBER)
    rows=[[-.31,0,0,.19,.030,c],[-.20,0,.012,.215,.034,c],[0,0,.026,.235,.036,c],[.18,0,.020,.215,.034,c],[.27,0,.010,.165,.030,c],[.31,0,.004,.09,.022,c]]
    parts.append(['loft',c,0,.585,.395,1,1,1,0,.24,0,13,dict(rows=lid(rows),corner=2.3,n=28,exact=True)])
    tube([(-.225,.29,.29),(-.245,.60,.37),(-.18,.87,.44),(0,.895,.455),(.18,.87,.44),(.245,.60,.37),(.225,.29,.29)],.012,CHROME)
    block(0,.66,.375,.24,.20,.10,d,True);block(0,.72,.323,.05,.018,.012,CHROME)
    # Mudguard, fork, headset.
    parts.append(['ball',c,0,.35,.59,.17,.26,.44,0,.24,0,0]);tube([(.07,R,front),(.05,.46,.52)],.020,CHROME)
    tube([(0,.40,.52),(0,.90,.42)],.032,c)
    parts.append(['ball',c,0,.955,.425,.25,.13,.19,0,.24,0,0]);lamp(0,.955,.51,.062,.05,CHROME);lamp(0,.955,.535,.052,.012,LAMP)
    for k in(-1,1):
        tube([(k*.08,.955,.40),(k*.23,.965,.36)],.015,c);tube([(k*.21,.964,.365),(k*.325,.96,.325)],.019,RUBBER);tube([(k*.17,.965,.38),(k*.29,.955,.40)],.006,CHROME)
        tube([(k*.13,.98,.41),(k*.20,1.12,.38)],.005,CHROME);lamp(k*.215,1.15,.38,.048,.014,CHROME)
    # Seat, rack, spare.
    block(0,.685,-.30,.235,.09,.34,d,True,.6);block(0,.70,-.60,.215,.085,.25,d,True,.6)
    lamp(0,.52,-.84,.165,.085,RUBBER,.9);lamp(0,.52,-.885,.10,.012,c)
    tube([(-.09,.70,-.74),(-.09,.72,-.90),(.09,.72,-.90),(.09,.70,-.74)],.008,CHROME)
    block(0,.33,-.80,.10,.05,.03,TAIL);block(0,.255,-.80,.16,.09,.012,PLATE)
    tube([(-.10,.17,-.30),(-.13,.16,-.75)],.026,CHROME);stem((.09,.24,-.08),(.19,.012,-.12),.010,DARK)

# --- Helmets ------------------------------------------------------------------------

def crash_helmet(v='Cream',s='Default'):
    c,d={'Cream':('d8cba8','5e2226'),'Black':('23272d','b5832b')}[v]
    parts.append(['loft',c,0,0,0,1,1,1,0,.25,0,0,dict(rows=[[.012,0,-.01,.124,.134,DARK],[.02,0,-.01,.127,.139,c],[.05,0,-.008,.127,.140,c],[.11,0,-.008,.108,.122,c],[.150,0,-.01,.068,.080,c],[.168,0,-.01,.015,.02,c],[.169,0,-.01,.001,.001,c]],corner=2.2,n=28,exact=True)])
    # Open at the front, down over the ears and neck behind.
    parts.append(['loft',c,0,0,0,1,1,1,0,.25,0,0,dict(rows=[[-.085,0,-.055,.100,.078,DARK],[-.078,0,-.055,.106,.084,c],[-.03,0,-.050,.120,.095,c],[.03,0,-.045,.125,.104,c]],corner=2.4,n=28,exact=True)])
    tube([(0,.032+.139*math.sin(a),-.008+.139*math.cos(a)) for a in(math.radians(v) for v in range(8,180,14))],.012,d)
    block(0,.052,.150,.19,.016,.050,DARK,True)
def cycle_helmet(v='White',s='Default'):
    c,d={'White':('d5d2c4','8f2528'),'Purple':('4c3570','8a9a3a')}[v]
    parts.append(['loft',c,0,.055,-.005,1,1,1,0,.45,0,0,dict(rows=[[0,0,0,.113,.142,DARK],[.012,0,0,.120,.150,c],[.055,0,-.004,.112,.142,c],[.095,0,-.01,.080,.110,c],[.115,0,-.012,.03,.055,c],[.116,0,-.012,.001,.001,c]],corner=2.2,n=24,exact=True)])
    for x in(-.055,0,.055):block(x,.135+(.018 if x==0 else 0),-.01,.020,.030,.19-abs(x)*.8,DARK,True)
    for k in(-1,1):block(k*.117,.085,0,.010,.018,.17,d)

# --- Riding -------------------------------------------------------------------------

def spun(x,y,z):
    x,y,z=(math.radians(v) for v in(x,y,z));cx,sx,cy,sy,cz,sz=math.cos(x),math.sin(x),math.cos(y),math.sin(y),math.cos(z),math.sin(z)
    return [[cy*cz+sy*sx*sz,sy*sx*cz-cy*sz,sy*cx],[cx*sz,cx*cz,-sx],[cy*sx*sz-sy*cz,cy*sx*cz+sy*sz,cy*cx]]
def mul(a,b):return [[sum(a[i][k]*b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
def turn(m,v):return [sum(m[i][k]*v[k] for k in range(3)) for i in range(3)]
def add(a,b):return [p+q for p,q in zip(a,b)]

def settle(cost,start,step=12.):
    """Shrinking pattern search. Slow, simple and always gets there."""
    best=list(start);value=cost(best)
    while step>.05:
        moved=False
        for i in range(len(best)):
            for d in(step,-step):
                trial=list(best);trial[i]+=d;c=cost(trial)
                if c<value:best,value,moved=trial,c,True
        if not moved:step*=.55
    return best

def leg(seat,lean,side,ankle,splay,start):
    """Thigh pitch and roll, and shin pitch, that put this ankle where it should be."""
    hip=spun(lean,0,0);joint=add(seat,turn(hip,[side*.087,0,0]))
    def foot(a):
        m=mul(hip,spun(a[0],0,a[1]));knee=add(joint,turn(m,[side*.003,-.393,0]))
        return add(knee,turn(mul(m,spun(a[2],0,0)),[side*.003,-.369,0]))
    def cost(a):
        return math.dist(foot(a),ankle)**2*400+((a[1]-side*splay)/90)**2*.05+(1 if a[2]<0 else 0)*abs(a[2])
    return settle(cost,start)

def arm(seat,lean,chest,side,grip,start,out=16):
    hip=spun(lean,0,0);body=mul(hip,spun(chest,0,0))
    shoulder=add(add(seat,turn(hip,[0,.285,0])),turn(body,[side*.169,.169,0]))
    def palm(a):
        m=mul(body,spun(a[0],a[1],a[2]));elbow=add(shoulder,turn(m,[side*.066,-.258,-.011]))
        return add(elbow,turn(mul(m,spun(a[3],a[4],0)),[side*.050,-.305,.050]))
    def cost(a):
        return math.dist(palm(a),grip)**2*400+sum(((p-q)/90)**2 for p,q in zip(a,[start[0],0,side*out,start[3],0]))*.012+(max(0,a[3]+4)*.1)
    return settle(cost,start)

FOOT=.081
def ride(name,title,seat,grips,lean,chest,pedals=None,pegs=None,splay=4,out=16,hat=None):
    """Pedals turn a full circle over the clip. Right pedal starts at the top."""
    frames=48;tr={'hips':[],'chest':[[0,chest,0,0]],'head':[[0,-(lean+chest)*.82,0,0]]}
    for side,k in((1,'L'),(-1,'R')):
        a=arm(seat,lean,chest,side,[side*grips[0],grips[1]-.03,grips[2]-.025],[-40,0,side*out,-35,0],out)
        tr['upper_arm_'+k]=[[0,a[0],a[1],a[2]]];tr['forearm_'+k]=[[0,a[3],a[4],0]];tr['hand_'+k]=[[0,-18,0,0]]
        thigh,shin,foot=[],[],[];last=[-70,side*splay,70]
        for f in range(0,frames if pedals else 1,3):
            if pedals:
                (y,z),long=pedals;angle=math.tau*f/frames+(0 if k=='R' else math.pi)
                # Heel a little up at the back of the stroke.
                tip=8+14*max(0,-math.sin(angle));px,py,pz=side*.105,y+long*math.cos(angle)+.012,z+long*math.sin(angle)
                ankle=[px,py+FOOT*math.cos(math.radians(tip))+.075*math.sin(math.radians(tip)),pz-.085]
            else:tip,ankle=pegs[3],[side*pegs[0],pegs[1]+FOOT,pegs[2]]
            last=leg(seat,lean,side,ankle,splay,last);thigh.append([f,last[0],0,last[1]]);shin.append([f,last[2],0,0]);foot.append([f,tip-(lean+last[0]+last[2]),0,-last[1]*.6])
        tr['thigh_'+k],tr['shin_'+k],tr['foot_'+k]=thigh,shin,foot
    tr['hips']=[[0,lean,0,0,0,0,0]]
    if pedals:tr['hips']=[[f,lean,0,1.6*math.sin(math.tau*f/frames),0,0,0] for f in range(0,frames,6)]
    props=[dict(asset=hat[0],variant=hat[1],state='Default',grip_R=[0]*6,grip_L=[0]*6,keys=[[0,'head',0,hat[2],hat[3],0,0,0,0,0]])] if hat else ()
    save(name,title,frames,True,tr,props)

def vehicle(key,title,tags,make,variants,**about):
    asset(key,title,'vehicles/'+about.pop('folder'),tags,make,variants=tuple(variants))
    parts.clear();make(next(iter(variants)));path=root/('vehicles/'+FOLDER[key]+'/'+key+'.kit');data=json.loads(path.read_text())
    data['vehicle']=dict(about,turns=[dict(t) for t in turns]);path.write_text(json.dumps(data,separators=(',',':'))+'\n')
FOLDER=dict(small_hatchback='cars',estate_car='cars',camper_van='cars',minibus='trips',launch='trips',town_bicycle='bicycles',racing_bicycle='bicycles',mountain_bicycle='bicycles',motorbike='motorbikes',motor_scooter='motorbikes')

if __name__=='__main__':
    vehicle('small_hatchback','Small hatchback','car small parked road transport',hatchback,HATCH,folder='cars',kind='car',speed=7.0,suits={'fun':.6,'spending':-.4,'patience':.3})
    vehicle('estate_car','Estate car','car estate wood parked road transport',estate,ESTATE,folder='cars',kind='car',speed=6.4,suits={'tidiness':.6,'rules':.5,'adventure':-.3})
    vehicle('camper_van','Camper van','car van camper parked road transport',camper,VAN,folder='cars',kind='car',speed=5.4,suits={'adventure':.7,'patience':.5,'tidiness':-.5})
    # `kind` keeps these two out of the staff car park. `seats` is where each passenger's hips go: x, y, z, facing.
    vehicle('minibus','Minibus','bus van coach day trip parked road transport',minibus,BUS,folder='trips',kind='bus',speed=6.0,places=11,door=[1.6,.56])
    vehicle('launch','Pleasure launch','boat ferry launch day trip sea transport',launch,LAUNCH,folder='trips',kind='boat',speed=5.0,places=8,pose='ride_launch',
        seats=[[s*.70,.60,z,-s*90] for z in(-2.10,-1.40,-.70,0.) for s in(1,-1)],door=[-1.2,-.55])
    seats=dict(town=[0,.955,-.225],race=[0,.975,-.205],mountain=[0,.965,-.215],motor=[0,.865,-.30],scoot=[0,.815,-.33])
    vehicle('town_bicycle','Town bicycle','bicycle bike push cycle basket transport',town,TOWN,folder='bicycles',kind='bike',speed=3.6,seat=seats['town'],pose='ride_town',suits={'patience':.6,'sociability':.4,'tidiness':.3})
    vehicle('racing_bicycle','Racing bicycle','bicycle bike push cycle racing transport',racer,RACE,folder='bicycles',kind='bike',speed=5.0,seat=seats['race'],pose='ride_racer',suits={'energy':.8,'temper':.2,'spending':.3})
    vehicle('mountain_bicycle','Mountain bike','bicycle bike push cycle mountain transport',mountain,MOUNTAIN,folder='bicycles',kind='bike',speed=4.2,seat=seats['mountain'],pose='ride_mountain',suits={'adventure':.7,'energy':.5})
    vehicle('motorbike','Motorbike','motorbike motorcycle engine transport',motorbike,MOTOR,folder='motorbikes',kind='motorbike',speed=7.4,seat=seats['motor'],pose='ride_motorbike',suits={'adventure':.5,'temper':.5,'rules':-.5})
    vehicle('motor_scooter','Motor scooter','scooter motor engine moped transport',scooter,SCOOT,folder='motorbikes',kind='motorbike',speed=5.8,seat=seats['scoot'],pose='ride_scooter',suits={'fun':.6,'sociability':.5})
    asset('crash_helmet','Crash helmet','props/sports','helmet motorbike scooter safety',crash_helmet,variants=('Cream','Black'),pick_up='small')
    asset('cycle_helmet','Cycle helmet','props/sports','helmet bicycle safety',cycle_helmet,variants=('White','Purple'),pick_up='small')
    ride('ride_town','Ride a town bicycle',seats['town'],(.255,.995,.115),4,4,pedals=((.275,-.05),.165))
    ride('ride_racer','Ride a racing bicycle',seats['race'],(.205,.83,.485),30,20,pedals=((.275,-.03),.165),out=8,hat=('cycle_helmet','White',-.135,.0))
    ride('ride_mountain','Ride a mountain bike',seats['mountain'],(.265,.945,.355),16,14,pedals=((.30,-.04),.165),out=24,hat=('cycle_helmet','Purple',-.135,.0))
    ride('ride_motorbike','Ride a motorbike',seats['motor'],(.30,.955,.325),8,8,pegs=(.185,.312,-.06,4),splay=16,out=24,hat=('crash_helmet','Black',-.145,.0))
    ride('ride_launch','Sit on a bench in a boat',[0,.60,0],(.13,.66,.36),4,4,pegs=(.10,.10,.42,2),splay=5,out=12)
    ride('ride_scooter','Ride a scooter',seats['scoot'],(.27,.975,.345),2,4,pegs=(.095,.285,.02,0),splay=6,out=14,hat=('crash_helmet','Cream',-.145,.0))
