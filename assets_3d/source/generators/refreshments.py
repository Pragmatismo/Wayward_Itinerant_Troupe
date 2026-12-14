"""Hotel meals and refreshments, in metres. Original Wayward recipes for reuse in forks."""
import math
import json
from kit_recipe import part, parts, stem, asset, root, thumbnail

WHITE='f4edde'
DISH='ece8db'
BLUE='246261'
GREEN='68a340'
RED='c63b2b'
YELLOW='ffcb44'
ORANGE='f68b27'
GOLD='cba667'
GLASS='9cbfc1'
SILVER='a3aba8'
BROWN='754021'
LABEL='efd6aa'
FOOD='props/food'
fruit_tags='fruit food buffet kitchen restaurant fresh '
drink_tags='drink drinks beverage hotel bar restaurant '
plate=json.loads((root/'props/dining/dining_plate.kit').read_text())['variants']['Default']['Default']


def disc(x,y,z,d,h,c):
    part(x,y,z,d,h,d,c,'round')


def oval(x,y,z,w,h,d,c,yaw=0):
    part(x,y,z,w,h,d,c,'ball',yaw)


def piece(x,y,z,w,h,d,c,yaw=0):
    part(x,y,z,w,h,d,c,'padded',yaw)


def fruit(kind,x,y,z):
    if kind=='Banana':
        def point(t):return (x+t*.098,y+.017+.043*t*t,z+.011*t)
        for i in range(8):
            stem(point(i*.25-1),point((i+1)*.25-1),.017,YELLOW)
        stem(point(-1),point(-1.14),.007,'79932f')
        stem(point(1),point(1.04),.009,BROWN)
        return
    apple=kind=='Apple'
    if apple:
        for i in range(5):
            t=math.tau*i/5
            oval(x+.012*math.cos(t),y,z+.012*math.sin(t),.057,.073,.057,RED)
        stem((x,y+.061,z),(x+.006,y+.087,z),.0028,BROWN)
    else:
        oval(x,y,z,.081,.077,.081,ORANGE)
        disc(x,y+.076,z,.013,.003,'738238')
    oval(x-.012,y+.075,z,.036,.006,.015,GREEN,29)


def fruit_bowl(v,s):
    for y,d,h,c in [(0,.132,.02,BLUE),(.019,.174,.018,DISH),(.037,.209,.023,DISH),
                    (.06,.245,.021,DISH),(.081,.258,.016,BLUE),(.097,.267,.008,GOLD)]:
        disc(0,y,0,d,h,c)
    for i in range(6):
        a=math.tau*i/6
        fruit(('Apple','Orange')[i%2],.082*math.cos(a),.094,.082*math.sin(a))
    fruit('Apple',0,.1,0)
    fruit('Banana',0,.145,0)


def meal(v,s):
    parts.extend(plate)
    y=.024
    if v=='Breakfast':
        for x in (-.042,.041):
            oval(x,y,-.039,.084,.015,.083,'fff9e9')
            oval(x,y+.011,-.04,.037,.023,.037,'ffa52c')
        for i in range(2):
            z=.015+i*.024
            stem((-.07,y+.011,z),(.006,y+.011,z+.018),.011,'a35434')
            for x in [-.052,-.018]:piece(x,y+.02,z+.011,.005,.003,.011,BROWN,14)
        for i in range(2):
            piece(.052,y+i*.012,.04,.065,.012,.075,'af5e2d',-12+i*23)
            piece(.052,y+.011+i*.012,.04,.056,.002,.067,'efbe68',-12+i*23)
        piece(.051,y+.025,.04,.022,.007,.018,'ffdf82')
    elif v=='Fish and chips':
        oval(-.042,y,-.012,.079,.035,.152,'ce782d',-13)
        for i in range(8):
            oval(-.042+.013*math.sin(i),y+.026,-.068+i*.016,.038,.011,.02,'e39840',i*47)
        for i in range(13):
            piece(.046+.013*math.cos(i*2),y+.009*(i//4),-.052+.028*(i%4),.074,.01,.012,'f4be52',i*47)
        for i in range(15):
            oval(-.012+.012*(i%5),y,.058+.011*(i//5),.012,.012,.012,GREEN)
        disc(-.05,y,.063,.039,.008,YELLOW)
        disc(-.05,y+.008,.063,.032,.001,'fff4ae')
    else:
        for i in range(18):
            a=i*2.4
            r=.018*math.sqrt(i)
            x,z=r*math.cos(a),r*math.sin(a)
            oval(x,y+.009*(1-r/.08),z,.052,.018,.037,(GREEN,'98be55','467d3f')[i%3],i*31)
        for i in range(6):
            a=math.tau*i/6
            x,z=.063*math.cos(a),.063*math.sin(a)
            disc(x,y+.017,z,.04,.012,RED if i%2 else '387336')
            disc(x,y+.029,z,.032,.001,'ed7655' if i%2 else 'bbd994')
            piece(x*.46,y+.025,z*.46,.019,.016,.019,WHITE,i*17)
            oval(x*.79,y+.024,z*.79,.012,.013,.015,'353326')


def snack(v,s):
    if v=='Crisps':
        for y,d,h,c in [(0,.078,.01,BLUE),(.01,.114,.022,WHITE),(.032,.139,.023,BLUE)]:
            disc(0,y,0,d,h,c)
        for i in range(18):
            a=i*2.4
            r=.048*(1-i/22)
            oval(r*math.cos(a),.052+i*.002,r*math.sin(a),.043,.008,.031,
                 ['e5ad48','f8ca67'][i%2],i*74)
    elif v=='Cookies':
        for i in range(3):
            x,z=math.cos(i*3)*.005,i*.005
            y=i*.012
            disc(x,y,z,.068,.012,'bd733f')
            for j in range(8):
                a=j*2.4
                r=.009*math.sqrt(j)
                oval(x+math.cos(a)*r,y+.011,z+math.sin(a)*r,.008,.003,.008,'613421')
    else:
        piece(0,0,0,.145,.019,.049,'663449')
        for x in [-.076,.076]:part(x,.005,0,.012,.004,.052,GOLD)
        part(0,.019,0,.095,.001,.048,RED)
        for i in range(4):piece((i-1.5)*.019,.02,0,.013,.001,.027,WHITE,12)


def can(v,s):
    for y,h,d,c in [(0,.006,.058,SILVER),(.006,.004,.062,SILVER),(.01,.101,.066,RED),
                     (.111,.004,.063,RED),(.115,.005,.058,SILVER),(.12,.001,.051,'899899')]:
        disc(0,y,0,d,h,c)
    for y in [.02,.097]:disc(0,y,0,.0665,.004,WHITE)
    stem((0,.061,.03),(0,.061,.034),.023,WHITE)
    stem((0,.061,.034),(0,.061,.035),.016,ORANGE)
    oval(0,.121,.011,.019,.002,.016,'424648')
    piece(0,.121,-.003,.013,.003,.022,SILVER)


def bottle(kind):
    d,h,neck,body,foil={'Beer':(.063,.136,.224,'764020',RED),
                         'Wine':(.076,.185,.307,'284737','812e43'),
                         'Champagne':(.089,.176,.32,'163f36',GOLD)}[kind]
    disc(0,0,0,d,h,body)
    for i in range(6):
        ratio=math.cos((i+1)*math.pi/14)
        disc(0,h+i*d*.115,0,.026+(d-.026)*ratio,d*.116,body)
    disc(0,h+.65*d,0,.027,neck-h-.65*d,body)
    disc(0,neck-.043,0,.029,.043,foil)
    disc(0,neck-.006,0,.034,.009,foil)
    if kind=='Champagne':
        oval(0,.296,0,.04,.035,.04,GOLD)
        disc(0,.255,0,.03,.027,GOLD)
    disc(0,h*.19,0,d+.001,h*.59,LABEL)
    for y in [.2,.72]:disc(0,h*y,0,d+.002,.005,foil)
    stem((0,h*.52,d*.5),(0,h*.52,d*.5+.002),d*.202,foil)
    part(0,h*.34,d*.5+.001,.036,.004,.002,BROWN)


def pint(v,s):
    disc(0,0,0,.068,.014,GLASS)
    for i in range(5):
        d=.063+i*.005
        y=.014+i*.026
        disc(0,y,0,d,.026,'cd7720')
        disc(0,y,0,d+.004,.026,GLASS)
    disc(0,.144,0,.086,.014,'ffebbf')
    disc(0,.158,0,.089,.004,GLASS)
    for i in range(6):oval(.027*math.cos(i),.155,.027*math.sin(i),.024,.006,.023,WHITE)


def wine_glass(v,s):
    disc(0,0,0,.072,.005,GLASS)
    disc(0,.005,0,.008,.094,GLASS)
    oval(0,.089,0,.087,.075,.087,GLASS)
    oval(0,.094,0,.081,.06,.081,'8a2441')
    disc(0,.125,0,.081,.017,'832340')
    disc(0,.14,0,.083,.042,GLASS)
    disc(0,.182,0,.085,.003,'bdd9d7')


def drink_icon(make):
    parts.clear()
    make('Default','Default')
    # Show the drink through the glass in the opaque thumbnail renderer.
    return thumbnail([r for r in parts if r[1]!=GLASS or r[3]<.01 or (make==wine_glass and r[5]<.01)])


for name in ['Apple','Orange','Banana']:
    asset(name.lower(),name,FOOD,fruit_tags+name.lower(),lambda v,s:fruit(name,0,0,0))
asset('fruit_bowl','Bowl of fruit',FOOD,fruit_tags+'bowl apple banana orange',fruit_bowl)
asset('plated_meal','Plate of food',FOOD,'food dining restaurant meal buffet lunch dinner breakfast',
      meal,variants=('Breakfast','Fish and chips','Greek salad'))
asset('snack','Snack',FOOD,'food snacks minibar crisps chips chocolate cookies biscuits',
      snack,variants=('Crisps','Cookies','Chocolate bar'))
asset('drink_can','Can of drink',FOOD,drink_tags+'soda pop soft drink can',can)
asset('beer_pint','Pint of beer',FOOD,drink_tags+'glass pint lager beer',pint,icon=drink_icon(pint))
asset('wine_glass','Glass of wine',FOOD,drink_tags+'red wine glass',wine_glass,icon=drink_icon(wine_glass))
for name in ['Beer','Wine','Champagne']:
    asset(name.lower()+'_bottle',name+' bottle',FOOD,drink_tags+name.lower()+' bottle',lambda v,s:bottle(name))
