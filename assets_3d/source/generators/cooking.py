"""A cook's things: pans, a board and knife, a bowl, a roasting tray, trays of ingredients,
and four dishes that only turn up when somebody has cooked them. Original procedural art."""
import json
import math
from kit_recipe import asset, part, parts, root, stem, thumbnail

STEEL,LIGHT,GREY,DARK,BLACK='a3aba8','cdd3cf','606c70','343e42','20272a'
CREAM,OAK,WALNUT,RED,GREEN,YELLOW='ece2c8','b87c49','71442e','c0392b','5c9440','f0bd45'
TAGS='indoor outdoor kitchen cooking cook chef '


def disc(x,y,z,d,h,c):
    part(x,y,z,d,h,d,c,'round')
def ball(x,y,z,w,h,d,c,yaw=0):
    part(x,y,z,w,h,d,c,'ball',yaw)
def soft(x,y,z,w,h,d,c,yaw=0):
    part(x,y,z,w,h,d,c,'padded',yaw)
def scatter(n,r,start=0):
    """Even spots in a circle, the way seeds sit in a sunflower."""
    for i in range(n):
        a=start+i*2.39996;q=r*math.sqrt((i+.5)/n)
        yield i,q*math.cos(a),q*math.sin(a),math.degrees(a)


def pan(v,s):
    """The handle runs along +Z, towards whoever is holding it."""
    disc(0,0,0,.215,.012,BLACK)
    disc(0,.012,0,.255,.03,DARK)
    disc(0,.0422,0,.236,.0012,BLACK)
    stem((0,.034,.12),(0,.062,.215),.012,GREY)
    stem((0,.062,.21),(0,.074,.375),.0145,BLACK)
    if v=='Eggs':
        for x,z in ((-.045,-.03),(.05,.035),(.02,-.065)):
            ball(x,.040,z,.092,.016,.088,'fffaf0');ball(x,.049,z,.036,.022,.036,'ffa52c')
    elif v=='Vegetables':
        for i,x,z,a in scatter(26,.098):
            soft(x,.043+.006*(i%3),z,.030,.014,.012,[RED,GREEN,YELLOW,'e07b2a'][i%4],a)
    elif v=='Pancake':
        disc(0,.043,0,.19,.009,'dfa24e');disc(0,.052,0,.165,.001,'c07c31')


def board(v,s):
    soft(0,0,0,.40,.024,.27,OAK)
    part(0,.0238,-.105,.36,.0006,.004,WALNUT)
    if s=='Whole':
        for i in range(3):
            x=-.10+i*.055
            stem((x,.040,-.055),(x+.012,.040,.075),.016,'e07b2a')
            for k in (-1,0,1):stem((x,.040,-.055),(x+.012*k,.050,-.095),.003,GREEN)
        ball(.10,.024,-.02,.075,.068,.075,RED)
        ball(.10,.088,-.02,.03,.008,.03,GREEN)
    elif s=='Chopped':
        for i in range(34):
            x=-.13+.028*(i%9)+.006*math.sin(i*3);z=-.07+.034*(i//9)+.008*math.cos(i*5)
            disc(x,.024+.004*(i%2),z,.026,.007,['e07b2a','e07b2a',RED,GREEN][i%4])


def knife(v,s):
    """Edge down, point along -Z, handle along +Z."""
    for i in range(6):
        part(0,.022-.0+.0035*max(0,i-2),-.02-.034*i,.0022,.040-.0055*max(0,i-1),.035,LIGHT)
    soft(0,.030,.065,.019,.030,.125,BLACK)
    for z in (.035,.065,.095):part(0,.042,z,.0205,.005,.005,STEEL)


def bowl(v,s):
    for i,(d,y) in enumerate(((.12,0),(.17,.018),(.212,.04),(.242,.066),(.258,.094))):
        disc(0,y,0,d,.030,LIGHT if i%2 else STEEL)
    disc(0,.119,0,.268,.007,LIGHT)
    disc(0,.1262,0,.246,.0012,GREY)
    disc(0,.1274,0,.234,.002,{'Batter':'f2dfa4','Salad':'6f9e45','Dough':'ecd8b0'}[v])
    if v=='Salad':
        for i,x,z,a in scatter(16,.095):ball(x,.123,z,.055,.020,.036,['7fb04c','4f8a3a',RED][i%3],a)
    if v=='Dough':ball(0,.105,0,.18,.075,.18,'f0dfba')


def tray(v,s):
    part(0,0,0,.44,.008,.32,DARK)
    for x in (-.217,.217):part(x,.006,0,.010,.045,.32,GREY)
    for z in (-.157,.157):part(0,.006,z,.44,.045,.010,GREY)
    for x in (-.232,.232):part(x,.036,0,.030,.010,.13,GREY)
    if v=='Roast':
        soft(-.06,.010,0,.20,.095,.12,'8a4b26');soft(-.06,.088,0,.17,.018,.09,'a5622f')
        for i in range(4):part(-.13+i*.046,.104,0,.006,.004,.085,'5f321a')
        for i in range(9):ball(.09+.045*(i%3),.010,-.10+.075*(i//3),.050,.042,.052,'e0a63f',i*31)
    elif v=='Pizza':
        disc(0,.010,0,.29,.016,'d79a4d');disc(0,.0255,0,.255,.002,'c8482d')
        for i,x,z,a in scatter(24,.118):ball(x,.024,z,.052,.008,.040,'ffe08a' if i%3 else 'fff1c4',a)
        for i,x,z,a in scatter(8,.105,1.1):disc(x,.029,z,.026,.004,[RED,GREEN,BLACK][i%3])
    elif v=='Vegetables':
        for i in range(24):
            x=-.17+.068*(i%6);z=-.115+.076*(i//6)
            soft(x,.010,z,.050,.030,.042,['e07b2a',GREEN,YELLOW,RED][(i+i//6)%4],i*29)


def groceries(v,s):
    """An open crate of whatever the kitchen has plenty of."""
    part(0,0,0,.38,.012,.28,OAK)
    for z in (-.136,.136):
        for y in (.018,.062):part(0,y,z,.38,.034,.010,'c79357')
    for x in (-.186,.186):
        for y in (.018,.062):part(x,y,0,.010,.034,.27,'c79357')
    if v=='Vegetables':
        for i in range(12):
            x,z=(i%4-1.5)*.085,(i//4-1)*.082
            ball(x,.030,z,.082,.078,.080,['7f9e46',RED,'e07b2a','577943'][(i+i//4)%4])
        for i in range(3):stem((-.10+i*.06,.10,-.08),(-.06+i*.06,.115,.09),.014,'e07b2a')
    elif v=='Eggs and flour':
        for i in range(12):ball(-.13+.045*(i%4),.030,-.08+.075*(i//4),.040,.056,.040,'e9c9a0')
        soft(.095,.014,0,.15,.150,.19,'f3ead6');part(.095,.060,.0965,.10,.05,.002,'426c89')
    elif v=='Fish and lemons':
        for i in range(3):
            x=-.10+i*.075
            soft(x,.030,.01,.058,.050,.20,['8fa9b5','a7bcc4','7d98a6'][i],8*i);part(x,.045,-.105,.052,.030,.030,'7d98a6',40)
        for i in range(3):ball(.135,.030,-.075+i*.072,.050,.050,.062,YELLOW)
    else:
        for i in range(3):
            soft(-.115+i*.115,.014,0,.100,.135,.21,['d9b45a','e8d9b0',RED][i])
            part(-.115+i*.115,.060,.1065,.07,.045,.002,CREAM)


# The other plates are made in refreshments.py and outdoor_bar.py. These are added to them.
DISHES=('Vegetable soup','Spaghetti','Paella','Roast dinner')
def dish(v):
    y=.024
    if v=='Vegetable soup':
        disc(0,y,0,.165,.012,CREAM);disc(0,y+.012,0,.182,.022,'f6efdf');disc(0,y+.0345,0,.160,.001,'d9652b')
        for i,x,z,a in scatter(13,.066):soft(x,y+.034,z,.016,.006,.010,['f0bd45',GREEN,'e98b2c','fff0c0'][i%4],a)
        ball(.012,y+.034,-.01,.040,.007,.026,'fff6e4',30)
        soft(.098,y+.002,.055,.052,.030,.036,'d59a52',35)
    elif v=='Spaghetti':
        for i in range(22):
            a=i*2.4;r=.020+.0021*i
            stem((r*math.cos(a),y+.010+.0012*(i%7),r*math.sin(a)),(r*math.cos(a+1.25),y+.012+.0014*(i%5),r*math.sin(a+1.25)),.0042,'f3cf74' if i%2 else 'e9bd58')
        ball(0,y+.014,0,.088,.030,.082,'c23a22');ball(.012,y+.034,-.006,.050,.018,.046,'d6492c')
        for i,x,z,a in scatter(7,.030):part(x,y+.048,z,.009,.004,.004,'fff3cf',a)
        for a in (20,140,260):part(.013*math.cos(math.radians(a)),y+.052,.013*math.sin(math.radians(a)),.030,.003,.016,GREEN,'ball',a)
    elif v=='Paella':
        disc(0,y,0,.176,.018,'eab13c')
        for i,x,z,a in scatter(46,.082):ball(x,y+.015,z,.017,.007,.009,'f4c453' if i%2 else 'dc9c2e',a)
        for i,x,z,a in scatter(11,.070,.7):soft(x,y+.021,z,.024,.009,.010,[RED,GREEN,'f7e2a0'][i%3],a)
        for i in range(3):
            a=math.radians(60+i*120);part(.062*math.cos(a),y+.022,.062*math.sin(a),.034,.018,.020,YELLOW,'cone',-60-i*120)
    else:
        soft(-.040,y,-.028,.078,.018,.060,'9a5a30',12);soft(-.030,y+.017,-.022,.074,.016,.056,'a9673a',4)
        for i in range(4):ball(.046+.028*(i%2),y,-.052+.034*(i//2),.036,.032,.038,'e3aa45',i*40)
        for i in range(10):ball(-.070+.014*(i%5),y,.040+.013*(i//5),.013,.013,.013,GREEN)
        for i in range(4):stem((.020+.017*i,y+.007,.036),(.032+.017*i,y+.007,.076),.0065,'e98b2c')
        disc(-.036,y+.0335,-.022,.052,.002,'6f3a1c')


asset('frying_pan','Frying pan','props/dining',TAGS+'pan skillet hob',pan,variants=('Vegetables','Eggs','Pancake','Empty'))
asset('chopping_board','Chopping board','props/dining',TAGS+'board vegetables countertop',board,states=('Whole','Chopped','Clear'))
asset('chefs_knife',"Cook's knife",'props/dining',TAGS+'knife blade cutlery',knife)
asset('mixing_bowl','Mixing bowl','props/dining',TAGS+'bowl countertop baking',bowl,variants=('Batter','Salad','Dough'))
asset('roasting_tray','Roasting tray','props/dining',TAGS+'oven tray baking roast pizza',tray,variants=('Roast','Pizza','Vegetables','Empty'))
asset('groceries','Crate of groceries','props/food',TAGS+'food ingredients pantry produce vegetables eggs flour fish',groceries,variants=('Vegetables','Eggs and flour','Fish and lemons','Dry goods'))

path=root/'props/food/plated_meal.kit'
kit=json.loads(path.read_text())
crockery=json.loads((root/'props/dining/dining_plate.kit').read_text())['variants']['Default']['Default']
for v in DISHES:
    parts.clear();parts.extend(json.loads(json.dumps(crockery)));dish(v)
    kit['variants'][v]={'Default':parts.copy()};kit['icons'][v]=thumbnail(parts)
path.write_text(json.dumps(kit,separators=(',',':'))+'\n')
