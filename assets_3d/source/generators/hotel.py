"""Original Wayward hotel fittings, lobby and dining recipes. Run with Python, Pillow and NumPy."""
import base64
import io
import math
from pathlib import Path

import numpy as np
from PIL import Image
from kit_recipe import asset, part, parts

root = Path(__file__).resolve().parents[2]
brass, steel, glass = 'cba667', 'a3aba8', '9cbfc1'
walnut, oak, dark = '744432', 'a76a43', '422f29'
cream, porcelain, teal, claret = 'e3d6b9', 'ece8db', '246261', '893b46'


def add(key, title, category, tags, make, variants=('Default',)):
    asset(key, title, category, 'hotel indoor '+tags, make, variants=variants)


def disc(x, y, z, diameter, height, colour):
    part(x, y, z, diameter, height, diameter, colour, 'round')


def desk(variant, state):
    # A lowered worktop behind the raised guest counter. Open knee wells for two clerks.
    part(0, 0, .28, 3.5, .105, .34, dark)
    part(0, .105, .28, 3.54, .95, .34, walnut)
    for side in [-1, 1]:
        part(side*1.7, 0, -.16, .14, .78, .67, walnut)
        part(side*1.7, .78, -.16, .16, .025, .67, brass)
        for i in range(3):
            x = side*(.29+.57*i)
            part(x, .17, .457, .53, .82, .024, dark)
            part(x, .185, .472, .50, .79, .012, teal)
            for j in range(7):
                part(x+(j-3)*.064, .21, .483, .027, .74, .019, '357772', 'padded')
            for y in [.185, .966]:
                part(x, y, .484, .5, .012, .012, brass)
    for y in [.1, 1.015]:
        part(0, y, .46, 3.55, .035, .05, brass)
    part(0, 1.05, .30, 3.64, .065, .48, cream, 'padded')
    part(0, .745, -.19, 3.28, .055, .64, oak, 'padded')
    part(0, 0, -.14, .52, .745, .56, dark)
    for i in range(3):
        part(0, .06+i*.225, -.43, .49, .21, .035, walnut)
        part(0, .18+i*.225, -.46, .14, .02, .03, brass)
    # Concierge bell on a small felt mat.
    part(1.27, 1.115, .28, .27, .006, .2, teal)
    disc(1.27, 1.121, .28, .142, .018, dark)
    part(1.27, 1.139, .28, .125, .076, .125, brass, 'ball')
    disc(1.27, 1.21, .28, .03, .014, brass)


add('lobby_desk', 'Lobby desk', 'furniture/desks', 'reception concierge counter bell', desk)


def coffee(variant, state):
    if variant == 'Round travertine':
        for diameter, y, h, colour in [(.48, 0, .04, brass), (.29, .04, .31, walnut),
                                       (.31, .34, .03, brass), (.73, .37, .055, cream)]:
            disc(0, y, 0, diameter, h, colour)
        for i in range(16):
            a = i*math.tau/16
            disc(.14*math.cos(a), .045, .14*math.sin(a), .027, .29, oak)
    else:
        for x in [-.465, .465]:
            for z in [-.24, .24]:
                part(x, 0, z, .044, .41, .044, walnut)
                part(x, 0, z, .046, .045, .046, brass)
        part(0, .395, 0, 1.06, .042, .61, walnut, 'padded')
        part(0, .437, 0, 1.01, .009, .56, oak)
        for i in range(9):
            part(0, .115, (i-4)*.057, .934, .025, .039, oak)


add('lobby_coffee', 'Lobby coffee table', 'furniture/tables', 'lounge wood stone',
    coffee, ('Round travertine', 'Slatted walnut'))


def chair(variant, state):
    fabric = teal if variant == 'Peacock' else claret
    for x in [-.197, .197]:
        for z in [-.19, .19]:
            part(x, 0, z, .035, .425 if z > 0 else .91, .035, walnut)
            part(x, 0, z, .037, .034, .037, brass)
        part(x, .205, 0, .022, .027, .38, oak)
    part(0, .385, 0, .452, .048, .45, walnut, 'padded')
    part(0, .433, 0, .464, .061, .455, fabric, 'padded')
    part(0, .578, -.197, .43, .345, .055, walnut, 'padded')
    part(0, .60, -.185, .374, .296, .071, fabric, 'padded')
    part(0, .903, -.195, .455, .037, .065, oak, 'padded')
    for x in [-.092, 0, .092]:
        disc(x, .915, -.192, .013, .027, brass)


add('restaurant_chair', 'Restaurant chair', 'furniture/seating', 'dining upholstered',
    chair, ('Peacock', 'Claret'))


def dining_piece(kind, x=0, y=0, z=0, facing=1):
    def detail(dx, dy, dz, w, h, d, colour=steel, shape='box'):
        part(x+dx*facing, y+dy, z+dz*facing, w, h, d, colour, shape)
    if kind == 'plate':
        for diameter, base, h, colour in [(.16,0,.005,cream),(.22,.005,.008,porcelain),
                                          (.259,.013,.006,brass),(.25,.019,.003,porcelain),
                                          (.205,.022,.001,teal),(.2,.023,.001,porcelain)]:
            disc(x, y+base, z, diameter, h, colour)
    elif kind == 'glass':
        for diameter, base, h in [(.066,0,.006),(.012,.006,.062),(.071,.088,.07),(.075,.158,.004)]:
            disc(x, y+base, z, diameter, h, glass)
        detail(0,.065,0,.071,.05,.071,glass,'ball')
    else:
        detail(0,0,.039,.014,.007,.125,steel,'padded')
        detail(0,.007,.084,.012,.001,.008,brass)
        if kind == 'fork':
            detail(0,.002,-.035,.026,.005,.027)
            for i in range(4):
                detail((i-1.5)*.007,.003,-.069,.003,.004,.045)
        elif kind == 'knife':
            detail(.004,.002,-.065,.018,.004,.096,steel,'padded')
        else:
            detail(0,0,-.055,.036,.011,.068,steel,'ball')


for key, title in [('plate','Dinner plate'), ('glass','Stemmed glass'), ('fork','Dinner fork'),
                   ('knife','Table knife'), ('spoon','Dessert spoon')]:
    add('dining_'+key, title, 'props/dining', 'restaurant place setting '+('cutlery' if key in ('fork','knife','spoon') else 'tableware'),
        lambda v, s: dining_piece(key))


def restaurant(seats, variant):
    width = .82 if seats == 2 else 1.5
    places = [0] if seats == 2 else [-.36,.36]
    for x in places:
        disc(x,0,0,.49,.035,dark)
        disc(x,.035,0,.41,.014,brass)
        disc(x,.049,0,.113,.625,walnut)
        disc(x,.64,0,.14,.05,brass)
    part(0,.69,0,width-.06,.045,.78,walnut)
    part(0,.735,0,width,.035,.85,cream,'padded')
    for x in places:
        part(x,.77,0,.265,.003,.845,teal)
        for side in [-1,1]:
            part(x+side*.114,.773,0,.007,.001,.845,brass)
            if variant == 'Set':
                dining_piece('plate',x,.774,.232*side,side)
                dining_piece('glass',x+.159*side,.77,.065*side,side)
                for piece, dx in [('fork',-.161),('knife',.161),('spoon',.197)]:
                    dining_piece(piece,x+dx*side,.77,.251*side,side)


for count in [2,4]:
    add('restaurant_table_'+str(count), 'Restaurant table for '+str(count), 'furniture/tables',
        'dining tableware linen', lambda v, s: restaurant(count,v), ('Unset','Set'))


def stairs(variant, state):
    # Two eight-riser runs, with a 1.2 m transfer landing centred at local Z=0.
    for run in range(2):
        start = 3 if run == 0 else -.6
        for i in range(8):
            y = (run*8+i+1)*.17
            z = start-(i+.5)*.3
            part(0,0,z,1.8,y-.03,.3,walnut)
            part(0,y-.03,z,1.8,.03,.3,oak)
            part(0,y,z,1.21,.003,.3,claret)
            part(0,y-.17,z+.151,1.21,.149,.003,'743440')
            part(0,y-.024,z+.149,1.72,.02,.008,brass)
            for side in [-1,1]:
                part(side*.563,y+.003,z,.022,.002,.3,cream)
                part(side*.86,y,z,.037,.88,.037,dark)
                disc(side*.86,y,z,.076,.055,brass)
        for side in [-1,1]:
            # Tilt in local XY and yaw the rail towards -Z.
            part(side*.86,run*1.36+.68+.85,start-1.2,math.hypot(2.4,1.36),.075,.072,walnut,'padded',90)
            parts[-1].extend([.43,math.degrees(math.atan2(1.36,2.4))])
    part(0,0,0,1.8,1.36,1.2,oak)
    part(0,1.36,0,1.21,.004,1.2,claret)
    for side in [-1,1]:
        part(side*.563,1.364,0,.022,.002,1.2,cream)
        part(side*.86,2.21,0,.072,.075,1.2,walnut)
        for z in [-.48,-.16,.16,.48]:
            part(side*.86,1.36,z,.037,.85,.037,dark)
        for z,y in [(2.85,.17),(-2.85,2.72)]:
            part(side*.86,y,z,.11,.91,.11,walnut)
            disc(side*.86,y+.91,z,.13,.028,brass)
            part(side*.86,y+.938,z,.11,.11,.11,oak,'ball')


add('hotel_stairs','Hotel stairs with landing','architecture/stairs','stairwell staircase flight steps carpet',stairs)


def surface(key, title, rgb, marble=False):
    def encode(image, fmt):
        buffer=io.BytesIO()
        image.save(buffer,fmt,quality=89)
        return base64.b64encode(buffer.getvalue()).decode()

    def tile(v,s):
        part(0,-.1,0,1,.098,1,'9d9385')
        part(0,-.002,0,1,.002,1,'ffffff','floor_print')
        parts[-1].append(.19 if marble else .92)

    image=Image.fromarray(np.clip(rgb,0,255).astype(np.uint8))
    category='terrain/tiles' if marble else 'terrain/carpets'
    asset(key,title,category,'indoor hotel lobby floor',tile,placement='surface',
          texture=encode(image,'JPEG'),icon=encode(image.resize((64,64)),'PNG'))


rng=np.random.default_rng(372)
y,x=np.mgrid[0:512,0:512]/512
# Periodic bands of mineral veins with progressively finer ripples.
def cloud():
    field=np.zeros_like(x)
    for octave in [1,2,4,8,16,32,64]:
        for _ in range(5):
            a,b=rng.integers(-octave,octave+1,2)
            field+=np.sin(math.tau*(a*x+b*y+rng.random()))/octave**.87
    return field


warp, grain = cloud(), cloud()
line=np.abs(np.sin(math.pi*(x+2*y+.12*warp+.023*grain)))
vein=np.exp(-line*38)*45+np.exp(-line*6)*21
shade=grain*3+warp*2+rng.normal(0,1.5,x.shape)
edge=np.minimum.reduce([x,y,1-x,1-y])
for green in [False,True]:
    base=[39,77,70] if green else [213,205,186]
    stone=base+(shade+vein*(1.45 if green else -1))[...,None]
    stone[edge<.003]=[116,111,98]
    if green:
        trim=np.abs(x-.5)+np.abs(y-.5)
        stone[np.abs(trim-.49)<.005]=[196,161,92]
        stone[trim>.925]=[211,201,175]
    surface('marble_jade' if green else 'marble_ivory',
            'Polished marble · Jade and brass' if green else 'Polished marble · Ivory',stone,True)

for fan in [True,False]:
    field=np.zeros((512,512,3),float)
    field[:]=[24,72,78] if fan else [108,36,52]
    for row in range(-2,4):
        for col in range(-2,4):
            dx=x-col*.5-(row%2)*.25
            dy=y-row*.5
            if fan:
                radius=np.hypot(dx,dy)
                angle=np.arctan2(dx,-dy)
                inside=(radius<.34)&(np.abs(angle)<math.pi/4)
                field[inside]=[42,102,104]
                field[inside&(np.cos(angle*32)>.89)]=[188,144,78]
                field[inside&((radius>.326)|(np.abs(radius-.296)<.005))]=[226,185,111]
                field[inside&(radius<.083)]=[186,107,64]
            else:
                r=np.abs(dx)+np.abs(dy)
                field[np.abs(r-.193)<.008]=[188,120,78]
                field[r<.146]=[66,41,55]
                flower=np.hypot(dx,dy)-.026*np.cos(8*np.arctan2(dy,dx))
                field[flower<.091]=[209,162,92]
                field[flower<.068]=[141,60,59]
                field[r<.029]=[231,200,134]
    field+=(rng.normal(0,9,x.shape)+3*np.cos(x*math.tau*171)+2*np.sin(y*math.tau*148))[...,None]
    surface('lobby_fan' if fan else 'lobby_rosette',
            'Lobby carpet · Peacock fans' if fan else 'Lobby carpet · Claret rosettes',field)
