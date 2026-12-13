"""Dining room service equipment, food displays and planters. Dimensions in metres."""
import math
import random
from kit_recipe import asset, part, parts, stem, leaf

STEEL = 'a3aba8'
RIM = 'ced3c9'
CHARCOAL = '303838'
SHADOW = '566365'
BRASS = 'cba667'
OAK = 'ac7040'
WALNUT = '734432'
CREAM = 'f1e4c6'
CLOTH = 'e2d7ba'
TEAL = '27625d'
RED = 'ae4538'
GOLD = 'efa832'
GLASS = '9cbfc1'
TAGS = 'hotel indoor dining buffet '


def disc(x,y,z,d,h,colour):
    part(x,y,z,d,h,d,colour,'round')


def oval(x,y,z,w,h,d,colour,angle=0):
    part(x,y,z,w,h,d,colour,'ball',angle)


def frame(width,depth,height,wood):
    colour = WALNUT if wood else STEEL
    for x in [-width/2+.065,width/2-.065]:
        for z in [-depth/2+.065,depth/2-.065]:
            part(x,0,z,.058,height,.058,colour)
            part(x,0,z,.062,.048,.062,BRASS if wood else CHARCOAL)
    part(0,.155,0,width-.098,.035,depth-.098,colour)
    part(0,height-.094,0,width-.063,.094,depth-.063,colour)


def hot_food(index,x,state):
    rng=random.Random(42+index)
    y=.84
    if state=='Dirty':
        for i in range(12):
            oval(x+rng.uniform(-.11,.11),y-.001,rng.uniform(-.196,.196),
                 rng.uniform(.022,.098),.005,.051,['835235','b88439','836c36'][i%3],i*39)
        for i in range(4):
            part(x+.06*i-.09,y,.244,.032,.006+i*.009,.003,'94633a')
    if state=='Breakfast':
        if index<2:
            part(x,y,0,.294,.045,.469,STEEL)
            y+=.045
        for i in range(6):
            px=x+(i%2-.5)*.138
            pz=(i//2-1)*.146
            if index==0:
                oval(px,y,pz,.132,.016,.115,CREAM,i*29)
                oval(px+.014,y+.012,pz,.054,.03,.055,GOLD)
            elif index==1:
                part(px,y,pz,.115,.033,.091,'bd722b','padded',(-1)**i*12)
                for j in range(3):
                    part(px+.024*(j-1),y+.033,pz,.009,.002,.051,'e09938')
        if index==2:
            part(x,y,0,.294,.048,.47,'edb942','padded')
            for i in range(24):
                oval(x+(i%4-1.5)*.067,y+.033,(i//4-2.5)*.075,.084,.038,.09,
                     ['f6cf68','e5ac3e','f4c65d'][i%3],i*81)
    if state=='Dinner':
        part(x,y,0,.294,.056,.472,['397143','e9dcbc','8f3723'][index],'padded')
        for i in range(18):
            px=x+(i%3-1)*.088
            pz=(i//3-2.5)*.076
            if index==0:
                oval(px,y+.035,pz,.089,.062,.096,['548640','82a945','326637'][i%3],i*81)
            elif index==1:
                oval(px,y+.04,pz,.098,.038,.084,['f8edce','efe4c5'][i%2],i*32)
            else:
                oval(px+rng.uniform(-.024,.024),y+.051,pz,.042,.018,.025,
                     ['ce7339','632c26','c74925','648944'][i%4],i*57)


def bain_marie(style,state):
    cabinet=style=='Carvery'
    frame(1.32,.76,.818,cabinet)
    if cabinet:
        part(0,.1,0,1.28,.69,.715,TEAL)
        for x in [-.414,0,.414]:
            part(x,.17,.361,.38,.48,.018,WALNUT)
            part(x,.193,.376,.34,.434,.014,OAK)
            part(x,.586,.4,.14,.017,.042,BRASS)
        for x in [-.61,.61]:
            disc(x,.932,-.27,.041,.48,BRASS)
            part(x,1.385,-.037,.042,.038,.51,BRASS)
        part(0,1.425,-.04,1.32,.06,.58,WALNUT,'padded')
        part(0,1.409,-.04,1.21,.016,.4,'ffda8c')
        part(0,1.15,.208,1.245,.24,.009,GLASS)
    else:
        for x in [-.59,.59]:
            part(x,.462,0,.031,.033,.632,STEEL)
        for i in range(9):
            part((i-4)*.122,.187,0,.078,.005,.55,SHADOW)
    part(0,.8,0,1.32,.04,.76,STEEL)
    part(0,.70,.353,1.258,.1,.036,STEEL)
    for z in [-.315,.315]:
        part(0,.84,z,1.32,.092,.13,STEEL)
    for x in [-.602,-.19,.19,.602]:
        part(x,.84,0,.116 if abs(x)>.5 else .05,.092,.5,STEEL)
    for i,x in enumerate([-.38,0,.38]):
        part(x,.832,0,.332,.008,.5,SHADOW)
        for side in [-1,1]:
            part(x+side*.158,.84,0,.015,.099,.50,RIM)
            part(x,.84,side*.246,.316,.099,.012,RIM)
            part(x,.935,side*.263,.123,.016,.036,CHARCOAL)
        part(x,.706,.375,.246,.105,.035,CHARCOAL)
        stem((x,.757,.38),(x,.757,.415),.033,STEEL)
        part(x,.757,.417,.005,.024,.006,CHARCOAL)
        part(x+.079,.75,.397,.017,.016,.01,RED if state in ['Breakfast','Dinner'] else SHADOW)
        hot_food(i,x,state)


asset('bain_marie','Bain-marie','electronics/appliances',TAGS+'bain marie hot food steam table serving trays',
      bain_marie,variants=('Stainless stand','Carvery'),states=('Empty','Breakfast','Dinner','Dirty'))


def rolls(x,y,breakfast=False):
    part(x,y,0,.55,.023,.48,OAK,'padded')
    for sign in [-1,1]:
        part(x+sign*.267,y,0,.017,.063,.48,WALNUT)
        part(x,y,sign*.232,.55,.063,.017,WALNUT)
    for i in range(9):
        px=x+(i%3-1)*.158
        pz=(i//3-1)*.135
        if breakfast:
            for j in range(-2,3):
                oval(px+.027*j,y+.022,pz+.011*j*j,.053,.065-abs(j)*.014,.073-abs(j)*.012,
                     'd78c37' if j%2 else 'b96f27',j*23)
        else:
            oval(px,y+.023,pz,.134,.079,.11,'d99a50')
            for j in [-1,1]:
                part(px+j*.021,y+.099,pz,.007,.003,.045,'f1ca85','box',-24)


def urn(x,y,colour):
    disc(x,y,0,.252,.03,CHARCOAL)
    disc(x,y+.03,-.024,.155,.12,STEEL)
    disc(x,y+.15,-.024,.237,.333,colour)
    disc(x,y+.483,-.024,.253,.021,STEEL)
    disc(x,y+.504,-.024,.06,.031,CHARCOAL)
    for sign in [-1,1]:
        part(x+sign*.131,y+.375,-.024,.05,.043,.08,CHARCOAL)
    part(x,y+.177,.113,.034,.031,.077,CHARCOAL)
    disc(x,y+.158,.14,.029,.08,STEEL)
    part(x,y+.232,.14,.056,.014,.043,RED)


def cake(x,y,z,icing,base):
    disc(x,y,z,.317,.019,CREAM)
    disc(x,y+.019,z,.254,.114,base)
    for h in [.068,.133]:
        disc(x,y+h,z,.26,.015,icing)
    for i in range(8):
        a=i*math.pi/4
        px,pz=x+.094*math.cos(a),z+.094*math.sin(a)
        oval(px,y+.148,pz,.042,.028,.042,CREAM)
        oval(px,y+.171,pz,.023,.022,.023,RED)


def buffet(variant,state):
    frame(1.96,.84,.765,True)
    part(0,.765,0,1.96,.041,.84,OAK)
    part(0,.806,0,1.99,.009,.864,CLOTH)
    for side in [-1,1]:
        part(0,.599,side*.427,1.99,.208,.01,CLOTH)
        part(0,.628,side*.433,1.99,.021,.004,TEAL)
        part(side*.989,.6,0,.012,.206,.845,CLOTH)
        part(side*.996,.628,0,.004,.021,.846,TEAL)
    y=.815
    if state=='Breakfast':
        rolls(.56,y,True)
        for i in range(3):
            x=-.79+i*.265
            disc(x,y,0,.213,.018,STEEL)
            disc(x,y+.018,0,.051,.146,STEEL)
            disc(x,y+.164,0,.192,.321,GLASS)
            disc(x,y+.165,0,.18,.229+i*.028,['bb823a','deb25e','89522f'][i])
            disc(x,y+.485,0,.202,.024,TEAL)
            part(x,y+.137,.077,.035,.044,.122,STEEL)
            part(x,y+.156,.14,.101,.022,.024,CHARCOAL)
        for i in range(5):
            disc(.095,y+i*.03,0,.169,.043,CREAM)
    elif state=='Drinks':
        for i,c in enumerate([WALNUT,STEEL,'eb9725','b35449']):
            urn(-.775+i*.363,y,c)
        for i in range(12):
            x,z=.53+i%3*.125,(i//3-1.5)*.138
            disc(x,y,z,.085,.115,GLASS if i%3==2 else CREAM)
            if i%3!=2:disc(x,y+.115,z,.073,.002,'baaa8a')
    elif state=='Dinner':
        rolls(-.574,y)
        for i in range(6):
            x=-.092+.167*(i%3)
            z=-.125+.22*(i//3)
            disc(x,y,z,.098,.207,[RED,'e6b649',CREAM][i%3])
            disc(x,y+.207,z,.063,.035,CHARCOAL)
            disc(x,y+.242,z,.024,.029,CHARCOAL)
            disc(x,y+.074,z,.099,.064,CLOTH)
        for z,c in [(-.159,'8d5033'),(.159,'ebe2c1')]:
            disc(.62,y,z,.27,.094,CREAM)
            disc(.62,y+.094,z,.243,.003,c)
            part(.768,y+.098,z,.204,.012,.024,STEEL)
    elif state=='Cakes':
        for i,(icing,base) in enumerate([('673425','8c5038'),('e69899','e1aa69'),(CREAM,'b06339')]):
            x=-.71+i*.51
            height=.17 if i==1 else .072
            disc(x,y,0,.194,.014,BRASS)
            disc(x,y+.014,0,.054,height-.014,BRASS)
            cake(x,y+height,0,icing,base)
        part(.729,y,0,.343,.018,.526,STEEL)
        for i in range(12):
            x,z=.64+.176*(i%2),.085*(i//2-2.5)
            part(x,y+.018,z,.142,.05,.067,'734230','padded')
            part(x,y+.068,z,.13,.008,.061,'c68f52')


asset('buffet_table','Wooden buffet table','furniture/tables',TAGS+'cloth cereal croissants coffee sauces dessert',
      buffet,states=('Empty','Breakfast','Drinks','Dinner','Cakes'))


def cutlery(v,s):
    frame(1.03,.69,.814,True)
    part(0,.814,0,1.038,.042,.708,TEAL,'padded')
    for i in range(3):
        x=-.359+i*.194
        disc(x,.856,.068,.157,.186,STEEL)
        disc(x,1.042,.068,.14,.002,CHARCOAL)
        for j in range(6):
            px,pz=x+(j%3-1)*.037,.068+(j//3-.5)*.061
            part(px,1.043,pz,.013,.103,.009,RIM)
            if i==0:
                for k in range(3):part(px+(k-1)*.009,1.145,pz,.005,.048,.008,STEEL)
            elif i==1:oval(px,1.144,pz,.036,.054,.013,STEEL)
            else:part(px,1.145,pz,.024,.071,.007,STEEL)
    for i in range(12):
        part(.29,.856+i*.009,.047,.272,.009,.26,CLOTH if i%2 else CREAM,'box',i%3-1)
    for side in [-1,1]:part(.29+side*.149,.856,.047,.016,.142,.28,WALNUT)
    part(.29,.967,.047,.29,.015,.02,BRASS)


asset('cutlery_station','Cutlery island','furniture/tables',TAGS+'station napkins utensils',cutlery)


def bottle(x,y,z,inverted=False):
    for offset,d,h,colour in [(0,.25,.037,'5092b1'),(.037,.25,.297,'70b5cf'),(.334,.216,.042,'70b5cf'),
                              (.376,.138,.037,'6aa8c4'),(.413,.062,.059,'5a99b8'),(.472,.071,.022,'285682')]:
        disc(x,y+(.494-offset-h if inverted else offset),z,d,h,colour)
    for level in [.052,.093,.268,.309]:
        disc(x,y+(.494-level-.014 if inverted else level),z,.262,.014,'94cce0')


def cooler(v,s):
    part(0,0,0,.328,.068,.337,CHARCOAL)
    part(0,.068,-.049,.343,.92,.267,CREAM,'padded')
    part(0,.068,.107,.343,.497,.135,CREAM)
    part(0,.565,.126,.296,.027,.156,STEEL)
    part(0,.593,.086,.291,.223,.007,SHADOW)
    part(0,.813,.106,.343,.175,.139,CREAM)
    for sign in [-1,1]:
        disc(sign*.072,.756,.137,.033,.059,STEEL)
        part(sign*.072,.811,.164,.058,.036,.069,RED if sign<0 else '3872ac')
    disc(0,.988,0,.263,.025,TEAL)
    bottle(0,.953,0,True)


asset('water_cooler','Water cooler','electronics/appliances',TAGS+'bottle dispenser',cooler)
asset('water_cooler_refill','Spare water cooler bottle','props/dining',TAGS+'plastic refill jug',
      lambda v,s:bottle(0,0,0))


def desktop(style,state):
    colour={'Aloe':TEAL,'Flowering cactus':'c27a50','Peace lily':CREAM}[style]
    disc(0,0,0,.133,.015,BRASS)
    disc(0,.015,0,.15,.104,colour)
    disc(0,.119,0,.162,.021,colour)
    disc(0,.14,0,.146,.005,'473629')
    if style=='Flowering cactus':
        for x,z,h,d in [(0,0,.176,.079),(-.049,.024,.094,.044),(.042,-.027,.117,.05)]:
            oval(x,.138,z,d,h,d,'488558')
            for i in range(5):
                a=i*math.tau/5
                oval(x+d*.37*math.cos(a),.148,z+d*.37*math.sin(a),d*.36,h-.026,d*.36,'78a55c')
        for i in range(6):
            a=i*math.tau/6
            oval(.016*math.cos(a),.306,.016*math.sin(a),.019,.023,.019,'eb7472')
        disc(0,.309,0,.018,.02,GOLD)
    else:
        for i in range(15):
            leaf((0,.142,0),i*137.5,16+i*4.3,.198-i*.005,.042 if style=='Aloe' else .073,
                 ['538556','81a65c','39734c'][i%3])
        if style=='Peace lily':
            for i in [-1,0,1]:
                tip=(i*.05,.364-.041*abs(i),.016*i)
                stem((0,.143,0),tip,.003,'49854a')
                leaf(tip,i*106,27,.07,.046,CREAM)
                disc(*tip,.009,.046,'f3d679')


def planter(style,wide):
    rng=random.Random(21)
    width=1 if wide else .5
    colour={'Bamboo':WALNUT,'Paradise flowers':TEAL,'Dragon tree':'c5b59e'}[style]
    part(0,0,0,width-.065,.073,.438,CHARCOAL)
    part(0,.073,0,width-.022,.453,.478,colour)
    part(0,.526,0,width,.03,.50,BRASS)
    part(0,.556,0,width-.052,.004,.448,'4c3b31')
    for sign in [-1,1]:
        for j in range(10 if wide else 5):
            part(.05-width/2+j*.1,.09,.242*sign,.014,.416,.009,colour)
    for centre in ([-.29,0,.29] if wide else [0]):
        if style=='Bamboo':
            for i in range(5):
                x,z=centre+rng.uniform(-.112,.112),rng.uniform(-.145,.145)
                height=rng.uniform(.85,1.49)
                disc(x,.558,z,.027,height,'8d9949')
                for j in range(7):
                    y=.56+height*(.19+.13*j)
                    disc(x,y,z,.033,.018,'586f36')
                    if j>=2:
                        a=rng.randrange(360)
                        for k in [-1,0,1]:
                            leaf((x,y,z),a+24*k,54+k*22,.228,.046,['698736','3d7847','789e49'][k+1])
        elif style=='Paradise flowers':
            for i in range(10):
                a=i*137.5
                tip=(centre+.116*math.cos(math.radians(a)),.85+i*.071,.116*math.sin(math.radians(a)))
                stem((centre,.56,0),tip,.009,'648546')
                leaf(tip,a,78-6*i,.427,.175,['488145','286448','597d3e'][i%3])
            for sign in [-1,1]:
                tip=(centre+sign*.10,1.54+sign*.088,.07)
                stem((centre,.56,0),tip,.008,'668241')
                for i in range(4):leaf(tip,sign*53,12+i*21,.156,.039,'e18731' if i<3 else '744c79')
        else:
            for i in range(3):
                tip=(centre+(i-1)*.127,1.18+i*.271,.09 if i==1 else -.058)
                stem((centre+(i-1)*.091,.56,0),tip,.026,'886548')
                for j in range(19):
                    leaf(tip,j*137.5,13+j*5.4,.34-.003*j,.057,['678447','789d45','395e41'][j%3])


asset('desk_plant','Desk plant','decor/plants','indoor hotel dining small potted tabletop foliage',
      desktop,variants=('Aloe','Flowering cactus','Peace lily'))
for kind in ['Square','Rectangular']:
    asset('planter_'+kind.lower(),kind+' planter','decor/plants','indoor hotel dining tall potted foliage divider',
          lambda v,s:planter(v,kind=='Rectangular'),variants=('Bamboo','Paradise flowers','Dragon tree'))
