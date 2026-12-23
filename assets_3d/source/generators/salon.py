"""Original Wayward salon and housekeeping recipes, in metres. +Z faces the room."""
from math import cos, sin, tau
from kit_recipe import asset, part, parts, place, stem, thumbnail, turned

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


def cut_scissors(opened):
    """Held upright scissors. Both blades turn about the pivot at the origin."""
    for s in SIDES:
        first=len(parts);a=s*(11 if opened else 2.2)
        part(-.0035*s,.0035+.0012*s,-.041,.0085,.0022,.082,STEEL)
        stem((-.0035*s,.0046+.0012*s,-.080),(-.0005*s,.0046+.0012*s,-.092),.0016,STEEL)
        stem((.002*s,.0045,.002),(.017*s,.0045,.046),.0032,STEEL)
        for j in range(14):
            p=lambda q:(.0205*s+.0135*cos(q),.0045,.062+.0165*sin(q))
            stem(p(j*tau/14),p((j+1)*tau/14),.003,DARK)
        place(first,(0,0,0),turned(0,a,0))
    disc(0,.0025,0,.011,.0055,GOLD)


def comb(x,y,z,c):
    """Tail comb lying flat, teeth towards -X, tail at +Z."""
    pad(x,y,z-.035,.011,.0045,.125,c)
    stem((x,y+.0022,z+.025),(x,y+.0022,z+.115),.0028,c)
    for i in range(24):part(x-.0155,y+.0008,z-.093+i*.0048,.022,.0026,.0021 if i<12 else .0016,c)


def hand_dryer(c):
    """1990s hair dryer on its side, nozzle towards -Z, handle towards +X."""
    stem((0,.041,.055),(0,.041,-.075),.036,c)
    stem((0,.041,-.075),(0,.041,-.135),.027,DARK)
    stem((0,.041,-.133),(0,.041,-.141),.0225,'5b4a44')
    part(0,.005,.058,.072,.072,.05,c,'ball')
    for i in range(5):part(0,.018+i*.0115,.0815,.034 if i in(0,4) else .05,.004,.006,DARK)
    stem((.03,.041,.02),(.145,.038,.036),.0165,c)
    stem((.14,.038,.035),(.150,.038,.0365),.0175,DARK)
    part(.072,.036,.006,.026,.012,.006,IVORY)
    stem((.150,.038,.0365),(.185,.036,.041),.005,DARK)
    stem((0,.041,-.052),(0,.041,-.058),.037,GOLD)


def cape(v,s):
    """A cutting cape. Worn, it hangs from the neck over the sitter's lap and arms."""
    c,edge=[('66737f','8b97a2'),('4a9e92',GOLD),('b9a5cf',IVORY)][CAPES.index(v)]
    if s=='Folded':
        for i in range(4):pad(.004*(i%2),.013*i,.003*(i%2),.31-.008*i,.0135,.21-.006*i,c)
        pad(0,.052,.03,.296,.002,.012,edge)
        return
    def sheet(rows,toe=.7,wave=(.025,11),colour=c):
        parts.append(['loft',colour,0,0,0,1,1,1,0,.6,0,0,dict(rows=rows,n=36,toe=toe,wave=list(wave))])
    # Origin at the base of the throat, +Z out of the chest.
    if s=='Open':
        sheet([[-.62,0,.05,.335,.010,edge],[-.60,0,.05,.335,.012,c],[-.3,0,.03,.32,.012,c],[-.05,0,.01,.28,.012,c],[0,0,0,.14,.010,c],[.012,0,0,.13,.008,edge]],0,(.05,13))
        return
    sheet([[-.70,0,.36,.315,.285,edge],[-.68,0,.358,.312,.283,c],[-.56,0,.345,.302,.278,c],[-.455,0,.325,.298,.286,c],[-.405,0,.29,.300,.262,c],[-.37,0,.215,.302,.225,c],
        [-.29,0,.10,.305,.205,c],[-.18,0,.035,.292,.182,c],[-.09,0,-.012,.262,.152,c],[-.035,0,-.03,.205,.122,c],[-.004,0,-.042,.118,.093,c],[.018,0,-.044,.078,.076,c],[.030,0,-.044,.074,.074,edge]])


def nail_file():
    pad(0,0,0,.017,.004,.176,PINK)
    part(0,.0038,-.012,.0145,.0006,.13,'e9dcc4')


def varnish(c,opened):
    """Bottle of nail varnish. The cap carries the brush and comes away separately."""
    disc(0,0,0,.026,.003,GLASS)
    part(0,.001,0,.031,.029,.031,c,'padded')
    disc(0,.029,0,.013,.007,GLASS)
    if not opened:
        disc(0,.034,0,.015,.031,DARK)
        disc(0,.0345,0,.0158,.0025,GOLD)


def varnish_brush(c):
    stem((0,.0075,.012),(0,.0075,.044),.0075,DARK)
    stem((0,.0075,.0115),(0,.0075,.0145),.0079,GOLD)
    stem((0,.0075,.012),(0,.0075,-.012),.0018,IVORY)
    part(0,.0052,-.018,.0052,.0046,.014,c,'padded')


def foot_brush():
    pad(0,0,-.03,.058,.017,.11,WOOD)
    pad(0,.002,.062,.022,.014,.095,WOOD)
    part(0,.017,-.03,.05,.006,.10,'8f8a82')
    for i in range(5):
        for j in range(9):disc((i-2)*.0095,-.016,-.074+j*.011,.0055,.017,IVORY)


CAPES=('Charcoal','Jade','Lilac')
VARNISH={'Coral':'e0604f','Cherry':'a3172f','Shell pink':'eeb2b0','Teal':'1f8a8a'}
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

asset('cutting_scissors','Cutting scissors','props/tools',SALON+'scissors shears cut held',lambda v,s:cut_scissors(s=='Open'),
      states=('Closed','Open'),grip=[0,.0045,.050,0,180,-90])
asset('tail_comb','Tail comb','props/personal',SALON+'comb parting',lambda v,s:comb(0,0,0,{'Black':BLACK,'Tortoiseshell':'8a4a24'}[v]),
      variants=('Black','Tortoiseshell'),grip=[0,.0022,.062,0,180,-90])
asset('hair_dryer','Hand-held hair dryer','props/personal',SALON+'blow dry drier hairdryer 1990s',lambda v,s:hand_dryer({'Cream':IVORY,'Jade':SEA,'Rose':PINK}[v]),
      variants=('Cream','Jade','Rose'),grip=[.09,.040,.028,0,180,180])
asset('salon_cape','Cutting cape','props/linen',SALON+'cape gown cloth cover haircut',cape,variants=CAPES,states=('Folded','Open','Worn'),grip=[0,.03,.08,0,0,0])
asset('nail_file','Nail file','props/personal',SALON+'nails manicure emery board',lambda v,s:nail_file(),grip=[0,.002,.05,0,180,-90])
asset('nail_varnish','Nail varnish','props/personal',SALON+'nails polish manicure pedicure bottle',lambda v,s:varnish(VARNISH[v],s=='Open'),
      variants=tuple(VARNISH),states=('Closed','Open'),grip=[0,.018,0,0,0,0])
asset('varnish_brush','Nail varnish brush','props/personal',SALON+'nails polish manicure pedicure brush cap',lambda v,s:varnish_brush(VARNISH[v]),
      variants=tuple(VARNISH),grip=[0,.0075,.030,0,180,-90])
asset('foot_brush','Pedicure brush','props/personal',SALON+'foot scrub pumice pedicure brush',lambda v,s:foot_brush(),grip=[0,.008,.055,0,180,0])
