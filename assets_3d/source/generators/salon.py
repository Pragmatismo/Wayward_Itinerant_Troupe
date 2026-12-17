"""Original Wayward salon and housekeeping recipes, in metres. +Z faces the room."""
from math import cos, sin, tau
from kit_recipe import asset, part, parts, stem, thumbnail

IVORY='eee5d5'
WHITE='e5eeea'
JADE='21625f'
SEA='77b7af'
DARK='293039'
GOLD='cba667'
STEEL='a3aba8'
WOOD='985e3e'
GLASS='9cbfc1'
PINK='d88283'
BLUE='4f80a7'
LILAC='a28bb0'
BLACK='223039'
SIDES=(-1,1)
SALON='indoor spa salon hair care hairdresser beauty stylist '
COLOURS=('Jade','Rose','Blue','Lilac')
BOTTLES=(JADE,PINK,BLUE,LILAC)


def pad(x,y,z,w,h,d,c):
    part(x,y,z,w,h,d,c,'padded')


def disc(x,y,z,d,h,c):
    part(x,y,z,d,h,d,c,'round')


def bottle(x,y,z,c,pump=False):
    disc(x,y,z,.074,.162,c)
    part(x,y+.135,z,.074,.053,.074,c,'ball')
    disc(x,y+.172,z,.037,.023,GOLD)
    disc(x,y+.191,z,.033,.014,DARK)
    if pump:
        disc(x,y+.205,z,.012,.021,STEEL)
        pad(x+.018,y+.226,z,.061,.01,.016,DARK)
        disc(x+.044,y+.217,z,.009,.011,DARK)
    disc(x,y+.048,z,.075,.081,IVORY)
    disc(x,y+.041,z,.075,.006,GOLD)
    pad(x,y+.098,z+.037,.021,.016,.003,c)
    for i in range(3):
        part(x,y+.062+i*.009,z+.038,.025+.005*i,.003,.001,DARK)


def scissors(x,y,z):
    # Two open finger loops, tangs, offset blades and a brass pivot screw.
    for s in SIDES:
        cx=x+.019*s
        def ring(a):
            return (cx+.014*cos(a),y+.003,z+.058+.017*sin(a))
        for j in range(16):
            stem(ring(j*tau/16),ring((j+1)*tau/16),.003,DARK)
        stem((cx,y+.003,z+.044),(x,y+.004,z+.003),.0035,STEEL)
        part(x-.005*s,y+.003+s*.001,z-.036,.009,.002,.084,STEEL,'box',s*7)
        stem((x-.007*s,y+.004,z-.07),(x-.012*s,y+.004,z-.086),.0018,STEEL)
    stem((x+.026,y+.003,z+.072),(x+.034,y+.003,z+.086),.0023,DARK)
    disc(x,y+.004,z+.002,.013,.005,GOLD)
    part(x,y+.009,z+.002,.008,.0007,.0014,DARK)


def brush(x,y,z):
    pad(x,y,z-.042,.068,.026,.119,WOOD)
    pad(x,y+.024,z-.042,.059,.011,.109,DARK)
    pad(x,y+.004,z+.056,.024,.018,.112,WOOD)
    pad(x,y+.004,z+.029,.026,.02,.012,GOLD)
    disc(x,y+.022,z+.098,.009,.001,DARK)
    for i in range(5):
        for j in range(8):
            disc(x+(i-2)*.011,y+.034,z-.084+j*.012,.003,.017,BLACK)


def mirror(variant,state):
    w=2.16 if variant=='Double' else 1.12
    part(0,0,.022,w,1.24,.044,JADE)
    part(0,.029,.049,w-.058,1.182,.012,GOLD)
    # Silvered glass with a cool horizon and two highlights, no live viewport.
    part(0,.046,.058,w-.096,1.148,.012,'aac3ca')
    part(0,.046,.065,w-.098,.334,.003,'94aeb5')
    for s in SIDES:
        for i in range(7):
            disc_x=s*(w*.5-.064)
            part(disc_x,.092+i*.166,.068,.048,.048,.045,IVORY,'bulb')
    for x in ([-.5,.5] if w>2 else [0]):
        for dx,width in [(-.121,.086),(-.035,.019),(.061,.008)]:
            parts.append(['box','cedfe0',x+dx,.758,.066,width,.808,.002,0,.21,-29])
    if w>2:part(0,.03,.065,.022,1.18,.015,GOLD)
    pad(0,.016,.069,w,.027,.128,JADE)
    part(0,.026,.133,w-.022,.006,.003,GOLD)


def cabinet(variant,state):
    # Shelves sit behind a glazed pair of sliding doors.
    part(0,0,0,1.054,.10,.381,DARK)
    pad(0,.10,0,1.16,.26,.44,JADE)
    part(0,.36,-.202,1.145,1.477,.025,IVORY)
    for side in SIDES:
        pad(side*.28,.122,.221,.537,.214,.023,SEA)
        pad(side*.085,.252,.241,.099,.017,.02,GOLD)
        for z in (-.196,.196):part(side*.554,.36,z,.04,1.48,.04,JADE)
        part(side*.553,.37,0,.008,1.446,.35,GLASS)
        part(side*.267,.372,.186,.527,1.452,.006,GLASS)
        part(side*.014,.372,.194,.012,1.452,.012,STEEL)
        pad(side*.05,.92,.211,.017,.204,.028,GOLD)
    pad(0,1.834,0,1.17,.096,.454,JADE)
    part(0,1.834,.224,1.146,.014,.009,GOLD)
    for i in range(4):
        y=.36+i*.367
        part(0,y,0,1.089,.023,.39,WHITE)
        part(0,y,.196,1.097,.019,.009,GOLD)
        if state=='Empty':continue
        for j in range(8):
            x=(j-3.5)*.13
            c=BOTTLES[(j//2+i)%4]
            if (i+j//2)%3==1:
                for k in range(2):
                    disc(x,y+.023+.088*k,.031,.103,.063,c)
                    disc(x,y+.086+.088*k,.031,.107,.025,GOLD)
            elif (i+j//2)%3==2:
                pad(x,y+.023,.018,.112,.254,.126,c)
                part(x,y+.108,.082,.074,.109,.003,IVORY)
                part(x,y+.148,.085,.053,.012,.003,GOLD)
            else:bottle(x,y+.023,.03,c,i%2)


def counter(variant,state):
    part(0,0,0,1.693,.109,.515,DARK)
    part(0,.109,0,1.76,.728,.588,JADE)
    for x in (-.666,-.237,.237,.666):
        count=3 if x<0 else 1
        for i in range(count):
            h=.693/count
            y=.124+h*i
            pad(x,y,.303,.411,h-.014,.032,SEA if x<0 else JADE)
            pad(x,y+h-.075,.333,.155,.016,.024,GOLD)
    # The worktop surrounds a lowered basin, leaving the centre open.
    for x,w in [(-.373,1.054),(.783,.234)]:
        part(x,.837,0,w,.068,.658,IVORY)
    for z in (-.263,.263):part(.41,.837,z,.512,.068,.132,IVORY)
    part(.41,.837,0,.512,.012,.394,WHITE)
    for s in SIDES:
        pad(.41+.247*s,.847,0,.018,.067,.394,WHITE)
        pad(.41,.847,.188*s,.486,.067,.018,WHITE)
    disc(.41,.849,0,.061,.004,STEEL)
    disc(.41,.853,0,.027,.002,DARK)
    disc(.41,.905,-.263,.052,.179,STEEL)
    stem((.41,1.077,-.263),(.41,1.077,-.029),.014,STEEL)
    disc(.41,1.019,-.029,.032,.06,STEEL)
    for s in SIDES:
        disc(.41+s*.112,.905,-.255,.045,.038,STEEL)
        disc(.41+s*.112,.943,-.255,.025,.004,PINK if s<0 else BLUE)
    for i,c in enumerate(BOTTLES):bottle(-.765+.108*i,.905,-.206,c,i%2)
    bottle(.779,.905,-.199,JADE,True)
    pad(-.324,.905,.104,.716,.009,.318,'384756')
    scissors(-.261,.914,.093)
    brush(-.505,.914,.086)
    # Comb, clipper and a tin of wax.
    part(-.104,.914,.1,.014,.008,.187,STEEL)
    for i in range(18):part(-.08,.914,.018+i*.006,.041,.006,.003,STEEL)
    pad(-.628,.914,.086,.046,.036,.151,DARK)
    pad(-.628,.95,.086,.029,.005,.056,SEA)
    part(-.628,.914,.005,.05,.019,.019,STEEL)
    disc(-.234,.905,-.179,.132,.066,PINK)
    disc(-.234,.971,-.179,.136,.021,GOLD)


def mop(variant,state):
    yellow='ebbb38'
    for s in SIDES:
        for t in SIDES:
            x,z=s*.157,t*.198
            stem((x-.02,.041,z),(x+.02,.041,z),.041,DARK)
            disc(x,.06,z,.031,.061,STEEL)
    pad(0,.106,0,.424,.077,.552,yellow)
    for s in SIDES:
        pad(s*.191,.162,0,.032,.319,.51,yellow)
        pad(0,.162,.244*s,.369,.318,.032,yellow)
        pad(s*.206,.456,0,.037,.042,.555,'d79221')
        pad(0,.456,.26*s,.413,.042,.035,'d79221')
        disc(s*.21,.327,0,.033,.04,DARK)
        stem((s*.212,.347,0),(s*.212,.491,.248),.008,STEEL)
    stem((-.216,.491,.248),(.216,.491,.248),.014,DARK)
    part(0,.257,0,.351,.009,.456,'759ca0')
    # Slotted wringer on the back half.
    pad(0,.481,-.129,.364,.109,.2,DARK)
    for i in range(9):part((i-4)*.035,.59,-.129,.015,.002,.147,STEEL)
    stem((-.151,.516,-.202),(-.151,.873,-.352),.013,STEEL)
    stem((-.151,.823,-.331),(-.151,.931,-.38),.022,BLACK)
    stem((0,.365,.115),(.235,1.728,.032),.014,BLUE)
    stem((.212,1.597,.04),(.24,1.761,.03),.019,DARK)
    pad(0,.354,.114,.252,.058,.077,BLUE)
    for i in range(13):
        x=(i-6)*.018
        stem((x,.362,.112),(x*1.24,.264,.17+.025*(i%2)),.011,IVORY if i%2 else WHITE)
    for s in SIDES:
        part(0,.248,s*.261,.121,.131,.005,DARK)
        part(0,.298,s*.265,.015,.058,.004,yellow)
        part(0,.27,s*.265,.017,.017,.004,yellow)


asset('salon_mirror','Salon mirror','decor/artwork',SALON+'wall mirror vanity lights',mirror,
      variants=('Single','Double'),placement='wall')
parts.clear()
cabinet('Default','Stocked')
# The icon renderer is opaque. Leave the glass off the preview so stock is visible.
cabinet_icon=thumbnail([p for p in parts if p[1]!=GLASS])
asset('salon_display','Hair care display cabinet','furniture/storage',SALON+'glass retail products display shelves',
      cabinet,states=('Stocked','Empty'),icon=cabinet_icon)
asset('salon_counter','Salon wash counter','equipment/spa',SALON+'shampoo sink basin counter workstation tools',counter)
asset('mop_bucket','Mop and bucket','equipment/housekeeping','cleaning janitor housekeeping trolley mop water bucket wringer',mop)
asset('scissors','Hairdressing scissors','props/tools',SALON+'scissors shears cut',lambda v,s:scissors(0,0,0))
asset('hairbrush','Hairbrush','props/personal',SALON+'hairbrush hair brush comb',lambda v,s:brush(0,0,0))
asset('shampoo','Shampoo','props/personal',SALON+'bottle shampoo toiletries conditioner',
      lambda v,s:bottle(0,0,0,BOTTLES[COLOURS.index(v)],True),
      variants=COLOURS)
