"""Original Sunward Stores fixtures and procedural signage for Wayward and forks."""
from base64 import b64encode
from io import BytesIO
from math import sin, cos, radians
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import asset, part, stem

cream, teal, gold, navy, red = 'fff1cf', '147a79', 'f6b744', '183448', 'dd5144'
steel, white, oak = 'a7b8b9', 'eff5ef', 'b87843'
tags = 'shop retail hotel sunward stores indoor '
retail = 'equipment/retail'


def png(image):
    buf = BytesIO()
    image.save(buf, 'PNG', optimize=True)
    return b64encode(buf.getvalue()).decode()


def sign(hours):
    w, h = (480, 600) if hours else (1200, 240)
    im = Image.new('RGB', (w, h), '#'+navy)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((7, 7, w-8, h-8), 14, outline='#'+gold, width=4)

    def text(x, y, label, size, colour=cream):
        font = ImageFont.truetype('DejaVuSansCondensed-Bold.ttf', size)
        d.text((x, y), label, anchor='mm', fill='#'+colour, font=font)

    x, y = (240, 95) if hours else (120, 121)
    d.ellipse((x-64, y-64, x+64, y+64), fill='#'+gold)
    for i, colour in enumerate([red, teal, cream, teal]):
        d.rectangle((x-71, y+5+i*16, x+71, y+14+i*16), '#'+colour)
    if hours:
        text(240, 202, 'Sunward Stores', 46)
        text(240, 287, 'OPENING HOURS', 39, gold)
        text(240, 362, 'MONDAY – SUNDAY', 31)
        text(240, 430, '08:00 – 21:00', 48)
        d.line((62, 484, 418, 484), '#'+teal, 5)
        text(240, 533, 'OPEN EVERY DAY', 26, gold)
    else:
        text(688, 113, 'Sunward Stores', 117)
        d.rectangle((256, 193, 1120, 202), '#'+teal)
    width, height = (.48, .60) if hours else (2.4, .48)

    def panel(v, s):
        part(0, 0, .02, width, height, .04, gold)
        part(0, 0, .041, width, height, .002, 'ffffff', 'print')

    asset('shop_hours' if hours else 'sunward_stores',
          'Shop opening hours' if hours else 'Sunward Stores', 'decor/signs',
          tags+'wall sign opening hours name', panel, placement='wall',
          texture=png(im), icon=png(im.resize((128, round(h*128/w)), Image.Resampling.LANCZOS)))


def shelves(v, state):
    cold = v == 'Refrigerated'
    depth = .72 if cold else .46
    frame = white if cold else oak
    z = depth/2
    part(0, 0, 0, 1.36, .17, depth, navy)
    part(0, .17, .02-z, 1.36, 1.62, .04, 'afcdd1' if cold else '693e31')
    for x in [-.661, .661]:
        part(x, .17, 0, .038, 1.62, depth, frame)
    part(0, 1.79, 0, 1.36, .16, depth, teal if cold else red)
    part(0, 1.81, z, 1.36, .014, .008, gold)
    if cold:
        for i in range(11):
            part(0, .022+.011*i, z, 1.14, .004, .008, steel)
        part(0, 1.765, z-.056, 1.25, .025, .04, 'cffbff', 'lamp')
    else:
        part(0, .06, z, 1.36, .07, .012, oak)
    for row in range(5):
        y = .21+row*.315
        part(0, y-.04, 0, 1.29, .04, depth, frame)
        part(0, y-.038, z, 1.29, .032, .012, teal if cold else navy)
        for i, c in enumerate([teal, red, gold, '704c99']):
            x = (i-1.5)*.31
            part(x, y-.035, z+.008, .114, .026, .004, cream)
            part(x-.024, y-.03, z+.011, .042, .014, .003, red)
            if state=='Empty' or state=='Low' and (i+row)%4!=1:continue
            if cold:
                for dx in (-.092, 0, .092):
                    a, b = x+dx, z-.105
                    if row>=3:
                        part(a, y, b, .081, .2, .084, white)
                        part(a, y+.2, b, .077, .021, .068, c)
                        part(a, y+.221, b, .077, .02, .012, white)
                        part(a, y+.04, b+.043, .081, .096, .004, c)
                        part(a, y+.08, b+.046, .055, .017, .003, cream)
                    else:
                        drink = ['8ebccb', 'e6a33a', '723c25', 'aece76'][i]
                        part(a,y,b,.08,.172,.08,drink,'round')
                        part(a,y+.172,b,.068,.026,.068,drink,'round')
                        part(a,y+.198,b,.033,.032,.033,drink,'round')
                        part(a,y+.23,b,.043,.02,.043,c,'round')
                        part(a,y+.052,b,.083,.076,.083,c,'round')
                        part(a,y+.079,b,.084,.018,.084,cream,'round')
            elif row>=2:
                for dx in [-.075, .075]:
                    a, b = x+dx, z-.103
                    part(a,y,b,.14,.205,.084,c,'padded')
                    for h in [0,.199]:part(a,y+h,b,.14,.015,.035,gold)
                    part(a,y+.086,b+.042,.103,.052,.009,cream,'padded')
                    part(a,y+.104,b+.048,.075,.013,.004,navy)
                    part(a,y+.043,b+.043,.067,.023,.004,gold)
            else:
                for j in range(4):
                    h = y+.045*j
                    part(x,h,z-.087,.27,.044,.132,'532f26','padded')
                    part(x,h,z-.018,.24,.041,.009,c)
                    part(x,h+.012,z-.012,.126,.016,.004,cream)


def rail(v, s):
    for x in [-.76,.76]:
        part(x,0,0,.09,.054,.58,navy,'padded')
        part(x,.054,0,.038,1.575,.038,steel,'round')
    stem((-.8,1.62,0),(.8,1.62,0),.021,steel)
    for i,c in enumerate([teal,red,cream,'5e76a0',gold,navy,'bb6e9b','8ebbbb']):
        x=(i-3.5)*.18
        angle=65
        def offset(dx,y,dz=0):
            a=radians(angle)
            return x+dx*cos(a)+dz*sin(a), y, -dx*sin(a)+dz*cos(a)
        stem((x,1.51,0),(x,1.65,0),.007,gold)
        for side in [-1,1]:
            stem((x,1.53,0),offset(.22*side,1.42),.011,oak)
        if s=='Empty' or s=='Low' and i%3!=1:continue
        def cloth(dx,y,width,height,depth,colour,dz=0):
            part(*offset(dx,y,dz),width,height,depth,colour,'padded',angle)
        if i%3==0:
            cloth(0,.43,.47,1.015,.055,c)
            cloth(0,.93,.48,.052,.065,cream)
            cloth(0,.46,.47,.036,.06,red)
        elif i%3==1:
            cloth(0,1.18,.44,.275,.066,c)
            for side in [-1,1]:
                cloth(side*.116,.57,.221,.65,.06,c)
                cloth(side*.116,.58,.225,.032,.068,cream)
        else:
            cloth(0,.78,.46,.67,.07,c)
            for side in [-1,1]:cloth(side*.26,1.19,.135,.24,.074,c)
            for j in range(3):cloth(0,1.02+j*.075,.46,.031,.076,teal)
        cloth(0,1.41,.16,.056,.08,cream)


for hours in [False, True]:
    sign(hours)
for key,title,look,keywords in [
    ('shop_chiller','Refrigerated shop shelves','Refrigerated','milk drinks juice cold fridge'),
    ('shop_snacks','Snack and chocolate shelves','Snacks','snacks crisps chocolate bars sweets')]:
    asset(key,title,retail,tags+keywords+' shelf shelving',shelves,variants=(look,),states=('Stocked','Low','Empty'))
asset('assorted_clothes','Assorted clothes rail',retail,tags+'clothing rack dresses trousers shirts',rail,states=('Default','Low','Empty'))
