"""Original hotel refreshments and potted plants for the Wayward recipe library."""
import base64
import io
import math
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import asset, part, parts, thumbnail

STEEL = 'a3aba8'
BRASS = 'cba667'
GLASS = '9cbfc1'
BLACK = '22282c'
IVORY = 'e6dbc1'
MINT = '88cab3'
TEAL = '236365'
RED = 'a53e34'
ORANGE = 'e9903c'
GREEN = '467453'
TAGS = 'indoor lobby hotel '


def marquee(title, background, accent):
    image = Image.new('RGB', (640, 112), '#'+background)
    draw = ImageDraw.Draw(image)
    for side in [0, 640]:
        for radius in [104, 88, 72, 56, 40]:
            draw.ellipse((side-radius, 56-radius, side+radius, 56+radius), outline='#'+accent, width=5)
    font = ImageFont.truetype('DejaVuSans-Bold.ttf', 58)
    draw.text((320, 52), title, font=font, fill='#fff1cf', anchor='mm')
    stream = io.BytesIO()
    image.save(stream, 'PNG')
    return base64.b64encode(stream.getvalue()).decode()


def cylinder(x, y, z, width, height, colour):
    part(x, y, z, width, height, width, colour, 'round')


def espresso(variant, state):
    # Countertop bean-to-cup machine with twin nozzles, grinder and demitasse.
    part(0, 0, 0, .40, .048, .49, BLACK, 'padded')
    part(0, .048, -.072, .4, .405, .346, TEAL, 'padded')
    part(0, .048, .102, .304, .224, .01, BLACK)
    part(0, .267, .143, .40, .186, .194, TEAL, 'padded')
    part(0, .28, .24, .36, .158, .013, BLACK, 'padded')
    part(0, .37, .248, .303, .054, .002, 'ffffff', 'print')
    part(0, .258, .177, .35, .014, .12, BRASS)
    part(0, .048, .17, .338, .011, .135, STEEL)
    for j in range(11):
        part(.028*(j-5), .059, .17, .009, .002, .113, BLACK)
    for j in range(4):
        part((j-1.5)*.057, .308, .25, .039, .026, .012, MINT if j==0 else STEEL, 'padded')
    for sign in [-1,1]:
        cylinder(sign*.027, .216, .179, .021, .043, STEEL)
    cylinder(0, .061, .179, .116, .009, IVORY)
    cylinder(0, .07, .179, .079, .073, IVORY)
    cylinder(0, .143, .179, .07, .001, '533325')
    for y in [.086,.126]:
        part(.051, y, .179, .031, .008, .012, IVORY)
    part(.065, .086, .179, .008, .046, .012, IVORY)
    cylinder(-.056, .453, -.066, .219, .10, GLASS)
    cylinder(-.056, .453, -.066, .207, .064, '543728')
    for i in range(28):
        a = i*2.4
        r = .016*math.sqrt(i)
        part(-.056+r*math.cos(a), .511, -.066+r*math.sin(a), .03, .019, .021,
             ['734934','492b22','88593a'][i%3], 'ball', i*39)
    cylinder(-.056, .553, -.066, .227, .016, BLACK)


asset('coffee_machine','Coffee machine','electronics/appliances',TAGS+'coffee espresso cafe breakfast countertop',
      espresso,texture=marquee('CAFÉ',TEAL,BRASS))


def vend(snacks):
    finish = TEAL if snacks else RED
    part(0, 0, 0, .89, .10, .71, BLACK)
    part(0, .10, -.096, .98, 1.74, .618, finish, 'padded')
    for side in [-1,1]:
        part(side*.464, .1, .296, .052, 1.74, .198, finish)
    part(0, 1.595, .297, .88, .245, .197, finish)
    part(0, 1.626, .396, .884, .168, .018, IVORY, 'padded')
    part(0, 1.637, .406, .851, .148, .002, 'ffffff', 'print')
    part(-.10, .51, .216, .679, 1.085, .022, BLACK)
    part(-.10, .51, .379, .675, 1.085, .006, GLASS)
    part(0, .10, .30, .884, .41, .195, finish)
    part(-.097, .20, .40, .612, .212, .017, BLACK, 'padded')
    part(-.097, .229, .411, .555, .16, .008, '42474a')
    part(-.097, .36, .419, .53, .016, .021, STEEL)
    for i in range(4):
        part(0, .121+.016*i, .399, .76, .007, .005, BLACK)
    # Coin slot, status display, selection keys, change return.
    part(.34, .51, .296, .196, 1.085, .195, BLACK)
    part(.34, 1.332, .398, .154, .096, .013, MINT)
    for j in range(3):
        part(.3+j*.037, 1.37, .406, .021, .011, .004, TEAL)
    part(.34, 1.202, .407, .114, .087, .03, STEEL)
    part(.34, 1.237, .423, .083, .012, .005, BLACK)
    for j in range(12):
        part(.34+(j%3-1)*.051, 1.115-(j//3)*.051, .401, .04, .037, .023,
             ORANGE if j==11 else IVORY,'padded')
    part(.34, .619, .396, .132, .123, .017, STEEL)
    part(.34, .637, .407, .104, .08, .006, BLACK)
    colours = [ORANGE, RED, '68a598', 'dcb441', '427497', 'ae5573']
    for row in range(5):
        base = .51+row*.214
        part(-.1, base, .30, .68, .023, .144, STEEL)
        for col in range(5):
            x = -.36+col*.13
            colour = colours[(row*3+col+row//2)%6]
            part(x, base+.004, .373, .048, .015, .004, IVORY)
            if snacks:
                part(x, base+.023, .292, .112, .163, .091, colour, 'padded')
                for y in [.025,.175]:
                    part(x,base+y,.292,.109,.012,.098,'ead49a')
                part(x,base+.087,.34,.084,.053,.005,IVORY)
                part(x,base+.106,.345,.061,.012,.004,colour)
            else:
                cylinder(x,base+.023,.30,.087,.155,colour)
                for y in [.023,.176]:
                    cylinder(x,base+y,.30,.09,.006,STEEL)
                cylinder(x,base+.084,.30,.089,.038,IVORY)


def vending_icon(snacks):
    # The small recipe renderer is opaque, so show the stock through the front.
    parts.clear()
    vend(snacks)
    return thumbnail([p for p in parts if p[1] != GLASS])


for snack, title in [(False,'Drinks'),(True,'Snacks')]:
    asset('vending_'+title.lower(),title+' vending machine','electronics/appliances',
          TAGS+'vending refreshments '+('food crisps' if snack else 'drinks soda cans'),
          lambda v,s: vend(snack),icon=vending_icon(snack),texture=marquee(title.upper(),TEAL if snack else RED,ORANGE))


def pot(width, height, colour, trim):
    for y,h,d,material in [(0,.08,.77,trim),(.08,.24,.84,colour),(.32,.31,.90,colour),
                            (.63,.32,.96,colour),(.95,.05,1,trim)]:
        cylinder(0,y*height,0,width*d,h*height,material)
    cylinder(0,height,0,width*.88,.008,'48372b')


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


def banana(v,s):
    pot(.47,.44,TEAL,BRASS)
    for i in range(11):
        a = i*137.5
        r = .06+.036*(i%4)
        tip = (r*math.cos(math.radians(a)),.68+i*.076,-r*math.sin(math.radians(a)))
        stem((tip[0]*.25,.44,tip[2]*.25),tip,.012,'63834b')
        leaf(tip,a,81-i*6.9,.55+.045*(i%3),.26,['397449','558e4b','2b5c40'][i%3])


def snake(v,s):
    pot(.34,.306,IVORY,'996043')
    for i in range(19):
        a = i*137.5
        r = .027*math.sqrt(i)
        base = (r*math.cos(math.radians(a)),.306,-r*math.sin(math.radians(a)))
        leaf(base,a,5+i*1.65,.76-.023*i+.039*(i%3),.095,['426849','739553','9eac56'][i%3])


def palm(v,s):
    pot(.51,.49,'b76543','86422e')
    for i in range(3):
        a = i*math.tau/3
        tip = (.164*math.cos(a),1.02+.29*i,.164*math.sin(a))
        stem((tip[0]*.36,.49,tip[2]*.36),tip,.028,'887348')
        for j in range(5):
            yaw = j*72+i*37
            angle = math.radians(yaw)
            hub = (tip[0]+.21*math.cos(angle),tip[1]+.16,tip[2]-.21*math.sin(angle))
            stem(tip,hub,.009,'627b38')
            for k in range(-4,5):
                leaf(hub,yaw+k*11,48+abs(k)*9,.45-.031*abs(k),.078,
                     ['3d723f','648e43','508047'][(j+k+i)%3])


for key,title,draw,tags in [('fan_palm','Fan palm',palm,'tropical tall terracotta'),
                            ('banana_plant','Banana plant',banana,'broad leaf tropical'),
                            ('snake_plant','Snake plant',snake,'sansevieria compact')]:
    asset('potted_'+key,'Potted '+title.lower(),'decor/plants',TAGS+'potted plant foliage '+tags,draw)
