"""What a harbour market sells, made to be held, and taken by anybody quick enough.
Upright, standing on y=0, with the front towards +Z."""
import math
import random
import zlib
from kit_recipe import asset, part, parts, stem, place, turned

PAPER='e6dcc2'
def shade(c,k):return '%02x%02x%02x'%tuple(max(0,min(255,int(int(c[i:i+2],16)*k))) for i in (0,2,4))
def loft(rows,rough=.7,n=18,**k):parts.append(['loft',rows[0][5],0,0,0,1,1,1,0,rough,0,0,dict(rows=rows,n=n,exact=True,**k)])


def fish_parcel(v,s):
    """Yesterday's paper round today's catch."""
    body,belly={'Mackerel':('5f8494','cfd8d6'),'Red mullet':('cf6a55','f0b9a2'),'Sea bass':('8f9aa0','dfe3df')}[v]
    loft([[0,0,0,.030,.022,PAPER],[.02,0,0,.040,.030,PAPER],[.17,0,0,.056,.042,PAPER],[.185,0,0,.060,.046,shade(PAPER,.9)],[.18,0,0,.050,.036,shade(PAPER,.7)]],.95)
    for i in range(5):part(0,.03+i*.028,.0385+i*.0026,.05+.006*i,.004,.002,'6b655a')
    first=len(parts)
    for i,(y,w,d) in enumerate(((.15,.040,.026),(.19,.037,.024),(.225,.026,.017))):part(0,y,0,w*1.5,.060,d*1.5,body if i else belly,'ball')
    part(0,.17,.012,.040,.07,.018,belly,'ball')
    for q in (-1,1):part(q*.020,.262,0,.050,.034,.010,shade(body,.8),'padded');parts[-1].extend([.6,q*-38,0])
    place(first,(0,0,0),turned(0,24,-7))


def fresh_fish(v,s):
    """One fish, on its side, as they come out of the sea."""
    c,belly={'Mackerel':('5f8494','cfd8d6'),'Red mullet':('cf6a55','f0b9a2'),'Sea bass':('8f9aa0','dfe3df')}[v]
    part(0,.004,0,.25,.048,.085,c,'ball');part(.006,.0,.016,.21,.040,.060,belly,'ball');part(-.090,.010,.004,.075,.040,.062,shade(c,.9),'ball')
    for q in (-1,1):part(.150,.018,q*.024,.075,.012,.040,shade(c,.8),'padded',q*32)
    part(.01,.020,-.044,.080,.010,.030,shade(c,.8),'padded',-10);part(-.108,.038,.010,.012,.010,.012,'f4f1e6','ball');part(-.109,.043,.010,.007,.007,.007,'20303a','ball')
    if v=='Mackerel':
        for i in range(5):part(.075-.034*i,.040,-.016,.008,.012,.040,'33505e','padded',18)


def lobster(v,s):
    """Blue until it is cooked, whatever anybody has told you."""
    c={'Blue':'34506b','Cooked':'c9442e'}[v]
    for i in range(6):part(0,.035-.002*i,-.05-i*.030,.085-.009*i,.055-.005*i,.040,shade(c,1-.05*(i%2)),'ball')
    part(0,.02,.035,.095,.075,.15,c,'ball')
    for q in (-1,0,1):part(q*.030,.026,-.245,.040,.012,.055,shade(c,.9),'padded',q*22)
    for q in (-1,1):
        stem((q*.035,.055,.095),(q*.085,.05,.165),.011,c);part(q*.095,.035,.205,.052,.036,.095,c,'ball');part(q*.075,.035,.245,.020,.022,.060,shade(c,1.15),'ball')
        stem((q*.016,.075,.105),(q*.055,.13,.25),.003,shade(c,1.2));part(q*.018,.082,.105,.014,.014,.014,'1b1b1b','ball')
        for i in range(3):stem((q*.040,.045,.05-i*.035),(q*.095,.004,.06-i*.05),.006,shade(c,.85))


def vegetable(v,s):
    r=random.Random(zlib.crc32(v.encode()))
    if v=='Aubergine':
        loft([[0,0,0,.004,.004,'4a2a52'],[.012,0,0,.036,.036,'4a2a52'],[.06,0,0,.050,.050,'5b3264'],[.12,0,0,.040,.040,'5b3264'],[.17,0,0,.026,.026,'4a2a52'],[.185,0,0,.012,.012,'5d7a3c']],.25)
        for i in range(5):part(.022*math.cos(i*1.257),.158,.022*math.sin(i*1.257),.022,.030,.012,'5d7a3c','padded',-72*i)
        stem((0,.18,0),(.006,.215,0),.006,'6b7f45')
    elif v=='Leeks':
        for i in range(3):
            x=(i-1)*.030;part(x,0,.006*(i%2),.030,.17,.030,'eef0de','round');part(x,.17,.006*(i%2),.034,.06,.030,'9dbf73','round')
            for k in range(3):part(x+(k-1)*.014,.22,(k-1)*.008,.020,.13,.008,('4f8248','5d9450','437040')[k],'padded');parts[-1].extend([.7,(1-k)*12,0])
        part(0,.10,.003,.098,.014,.044,'c9a86a')
    elif v=='Tomatoes':
        loft([[0,0,0,.050,.034,'b99b6c'],[.12,0,0,.056,.040,'b99b6c'],[.13,0,0,.058,.042,'c8ab7c'],[.125,0,0,.048,.032,'8a7048']],.95)
        for x,y,z in ((-.022,.115,.006),(.024,.118,-.004),(.0,.140,.004)):part(x,y,z,.050,.045,.050,'cf3f2c','ball');part(x,y+.042,z,.018,.006,.018,'4f7a35','ball')
    else:
        for i in range(4):
            for k in range(7):
                a=k*math.tau/7+i*.45;w=.040-.007*i;part(w*math.cos(a),.03+i*.022,w*math.sin(a),.034,.038,.020,('6f8f5a','7d9c66','89a771','9ab481')[i],'ball',-math.degrees(a)+90)
        part(0,0,0,.022,.05,.022,'7b8a5a','round')


def cheese(v,s):
    if v=='Whole':
        part(0,0,0,.19,.075,.19,'d9a93f','round');part(0,.0755,0,.13,.002,.13,'f0e2b8','round');part(0,.077,0,.05,.002,.05,'a8402f','round')
    else:
        for i in range(6):
            t=(i+.5)/6;part(0,0,-.075+.15*t,.012+.115*t,.075,.026,'f0cc62')
        part(0,0,.078,.13,.077,.012,'b9702f')
        for x,y,z in ((.02,.076,.03),(-.022,.0755,.045),(.004,.0758,-.01)):part(x,y,z,.018,.002,.014,'d2a63c','round')


def pottery(v,s):
    c,glaze={'Jug':('c9855a','2f6f8f'),'Vase':('e8dcc2','b8483a'),'Fish plate':('eee6d2','2f7f8a'),'Donkey':('b98d62','8a5a34')}[v]
    if v=='Fish plate':
        first=len(parts);part(0,-.008,0,.22,.014,.22,c,'round');part(0,.005,0,.17,.004,.17,shade(c,.94),'round');part(-.01,.008,0,.10,.006,.048,glaze,'ball');part(.052,.008,0,.034,.005,.040,glaze,'ball');part(-.042,.0125,.006,.008,.003,.008,'20303a','round')
        for i in range(12):
            a=i*math.tau/12;part(.098*math.cos(a),.0062,.098*math.sin(a),.014,.002,.014,glaze,'round')
        place(first,(0,.108,0),turned(80,0,0))
    elif v=='Donkey':
        part(0,.075,0,.060,.065,.115,c,'padded')
        for x in (-1,1):
            for z in (-1,1):part(x*.018,0,z*.038,.017,.08,.017,glaze,'round')
        part(0,.115,.055,.030,.055,.034,c,'padded');part(0,.150,.082,.032,.034,.062,c,'padded')
        for q in (-1,1):part(q*.012,.178,.060,.010,.046,.012,glaze,'padded');part(q*.036,.082,-.004,.022,.045,.062,'d9a94a','padded')
        part(0,.138,-.002,.070,.010,.05,'b8402f','padded')
    else:
        tall=.19 if v=='Jug' else .23;b=.058 if v=='Jug' else .050
        loft([[0,0,0,.032,.032,c],[tall*.10,0,0,b*.85,b*.85,c],[tall*.36,0,0,b,b,c],[tall*.37,0,0,b*1.01,b*1.01,glaze],[tall*.52,0,0,b*.97,b*.97,glaze],[tall*.53,0,0,b*.95,b*.95,c],[tall*.78,0,0,b*.55,b*.55,c],[tall,0,0,b*.72,b*.72,glaze],[tall-.006,0,0,b*.55,b*.55,shade(c,.5)]],.35,24)
        if v=='Jug':
            pts=[(-.030,.17,0),(-.070,.165,0),(-.078,.11,0),(-.050,.07,0)]
            for a,b_ in zip(pts,pts[1:]):stem(a,b_,.008,glaze)
        else:
            for i in range(8):
                a=i*math.tau/8;part(.0505*math.cos(a),.065,.0505*math.sin(a),.014,.030,.014,glaze,'ball')


if __name__=='__main__':
    T='outdoor market shop harbour '
    for a in (('fish_parcel','Fish in newspaper','props/food',T+'food fish fresh supper',fish_parcel,('Mackerel','Red mullet','Sea bass')),
              ('fresh_fish','Fish','props/food',T+'food fish fresh supper catch',fresh_fish,('Mackerel','Red mullet','Sea bass')),
              ('lobster','Lobster','props/food',T+'food fish seafood fresh supper',lobster,('Blue','Cooked')),
              ('vegetable','Vegetables','props/food',T+'food vegetable fresh kitchen',vegetable,('Aubergine','Leeks','Tomatoes','Artichoke')),
              ('cheese','Cheese','props/food',T+'food dairy',cheese,('Wedge','Whole')),
              ('pottery','Painted pottery','props/personal',T+'souvenir gift ornament jug vase plate donkey',pottery,('Jug','Vase','Fish plate','Donkey'))):
        asset(a[0],a[1],a[2],a[3],a[4],variants=a[5])
