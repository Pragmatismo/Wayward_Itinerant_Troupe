"""Little things people put down for a moment: a croissant, a phone, a handbag, a string of pearls.

Everything stands on the ground with its middle at nothing and its front to +Z. How a monkey
carries each one is in animals/carry.json.
"""
import math
from kit_recipe import asset,part,parts,place,stem,turned

GOLD,STEEL,DARK,CREAM='cba667','a3aba8','2a2f36','f4ead2'
def ball(x,y,z,w,h,d,c,yaw=0):part(x,y-h/2,z,w,h,d,c,'ball',yaw)


# ------------------------------------------------------------------ something to eat
def croissant(v,s):
    n=11
    for i in range(n):
        t=i/(n-1)*2-1;a=t*1.25
        x,z=.070*math.sin(a),.050*(math.cos(a)-.55);r=.060*(1-.62*abs(t)**1.6)
        first=len(parts)
        ball(0,0,0,.030,r,r*1.02,'d99a4e' if i%2 else 'b9702c')
        # The seams, a shade darker, lie across the bend.
        ball(-.007,.001,0,.012,r*1.05,r*1.06,'9a5522')
        place(first,(x,r*.46,z),turned(0,math.degrees(a)))
        if v=='Chocolate' and i in (3,5,7):ball(x,r*.93,z,.022,.010,.030,'4a2616',math.degrees(a))

def doughnut(v,s):
    ice={'Strawberry':'ef8fb0','Chocolate':'5a2f1c','Vanilla':'f3dfae'}[v];n=16
    for i in range(n):
        a=i*math.tau/n;x,z=.033*math.sin(a),.033*math.cos(a)
        ball(x,.018,z,.040,.036,.036,'cf9350',math.degrees(a))
        ball(x,.026,z,.037,.026,.033,ice,math.degrees(a))
    for i in range(18):
        a=i*2.4;r=.026+.013*((i*7)%5)/4
        part(r*math.sin(a),.0385,r*math.cos(a),.009,.003,.003,('f7f3e6','7cc4c9','f1c64b','d9643f')[i%4],yaw=math.degrees(i*1.7))

def baguette(v,s):
    n=21
    for i in range(n):
        t=i/(n-1)*2-1;r=.058*(1-.5*abs(t)**4)
        ball(t*.205,r*.46,0,.082,r,r,'c98a43' if i%4 else 'd0934b')
    for i in range(5):
        first=len(parts);ball(0,0,0,.055,.010,.016,'f0d6a0',28);place(first,((i-2)*.072,.053,0),turned())

def grapes(v,s):
    c,d={'Black':('4b2a56','6d4478'),'Green':('9cb653','b9cf74')}[v];k=0
    for level,(y,n,r) in enumerate(((.024,3,.018),(.045,5,.030),(.066,6,.036),(.086,5,.030),(.104,3,.018))):
        for i in range(n):
            a=i*math.tau/n+level*.6;k+=1;ball(r*math.sin(a),y,r*math.cos(a),.029,.029,.029,c if k%3 else d)
    stem((0,.105,0),(.008,.150,-.004),.0035,'6d5a34');part(.024,.128,0,.040,.003,.034,'5f8a3f','leaf',20)


# ------------------------------------------------------------------ somebody will want this back
def handbag(v,s):
    c,t={'Scarlet':('b23a3a','7d2424'),'Tan':('b98452','7c5230'),'Navy':('2b4468','1c2d47'),'Emerald':('2d7a62','1c5142')}[v]
    part(0,0,0,.235,.150,.085,c,'padded');part(0,.146,0,.215,.016,.075,t,'padded')
    part(0,.066,.042,.170,.088,.012,t,'padded');part(0,.072,.050,.034,.026,.008,GOLD,'padded')
    for x in (-.075,.075):
        part(x,.146,.030,.018,.026,.010,GOLD,'padded')
    pts=[(.078*math.cos(a),.160+.105*math.sin(a),.030) for a in [i*math.pi/10 for i in range(11)]]
    for p,q in zip(pts,pts[1:]):stem(p,q,.0068,t)

def pearls(v,s):
    c={'Ivory':'f6efe0','Rose':'f0c9c4','Black':'3f4650'}[v];n=30
    for i in range(n):
        a=i*math.tau/n;big=.0125+.0055*max(0,math.cos(a));w=.062+.010*math.cos(a)
        ball(w*math.sin(a),big*.5,.074*math.cos(a),big,big,big,c)
    part(0,.001,-.078,.012,.007,.007,GOLD,'padded')

def phone(v,s):
    c={'Midnight':'20262f','Coral':'e07a5f','Mint':'8fc7b0'}[v]
    part(0,0,0,.074,.009,.152,c,'padded');part(0,.0085,0,.066,.0012,.142,'10151c')
    for i in range(12):part((i%3-1)*.019,.0096,(i//3-1.7)*.022,.013,.0006,.013,('6cc3d5','f2b84b','e8665a','8fcf7a','b48be0','f4f1e8')[(i*5)%6],'padded')
    ball(0,.010,-.064,.006,.001,.006,'3b4450')

def purse(v,s):
    c={'Plum':'7a3b68','Red':'b9382f','Turquoise':'2f949b'}[v]
    ball(0,.036,0,.115,.074,.052,c);part(0,.064,0,.092,.009,.020,GOLD,'padded')
    for x in (-.006,.006):ball(x,.079,0,.012,.012,.012,GOLD)
    for i in range(5):ball((i-2)*.019,.036-.004*abs(i-2),.0255,.007,.007,.004,CREAM)

def key(v,s):
    c={'Brass fob':'b98a3d','Teal fob':'2f8f98'}[v]
    part(-.030,0,0,.062,.012,.034,c,'padded');part(-.030,.012,0,.040,.001,.018,CREAM)
    for i in range(12):
        a=i*math.tau/12;b=(i+1.1)*math.tau/12
        stem((.013+.011*math.cos(a),.004,.011*math.sin(a)),(.013+.011*math.cos(b),.004,.011*math.sin(b)),.0014,STEEL)
    part(.036,.001,0,.022,.004,.020,GOLD,'round');part(.066,.001,0,.044,.004,.007,GOLD)
    for x,d in ((.074,.012),(.084,.009)):part(x,.001,.006,.005,.004,d,GOLD)

def duck(v,s):
    c,h={'Classic':('f3c62f',None),'Captain':('f3c62f','f4f1e8'),'Pink':('f0a3b8',None)}[v]
    ball(0,.036,-.004,.086,.066,.108,c);ball(0,.060,-.054,.036,.034,.040,c)
    for x in (-1,1):ball(x*.038,.042,-.010,.018,.036,.060,c,x*-8)
    ball(0,.092,.026,.062,.060,.060,c);part(0,.079,.060,.030,.009,.028,'e8762c','padded');ball(0,.083,.054,.026,.014,.018,'e8762c')
    for x in (-1,1):ball(x*.019,.101,.049,.010,.013,.007,'20262f');ball(x*.018,.104,.0525,.003,.004,.002,'ffffff')
    if h:
        part(0,.114,.022,.056,.014,.056,h,'round');part(0,.128,.022,.066,.010,.066,h,'round');part(0,.114,.046,.050,.005,.030,'20262f','padded');ball(0,.126,.052,.012,.010,.005,GOLD)

def tiara(v,s):
    jewel={'Diamonds':'dff2f7','Rubies':'c32f45','Sapphires':'3a63b8'}[v];n=15
    for i in range(n):
        t=i/(n-1)*2-1;a=t*1.75;x,z=.066*math.sin(a),.066*math.cos(a)-.020
        if i+1<n:
            b=((i+1)/(n-1)*2-1)*1.75;stem((x,.006,z),(.066*math.sin(b),.006,.066*math.cos(b)-.020),.0032,'d9dde0')
        tall=.050*(1-abs(t))**.8+.008
        if i%2==1:
            stem((x,.006,z),(x*.96,.006+tall,z*.96),.0020,'d9dde0');ball(x*.96,.010+tall,z*.96,.011 if i==7 else .008,.014 if i==7 else .009,.008,jewel)
        else:ball(x,.013,z,.007,.007,.006,jewel)

def headphones(v,s):
    c,t={'Black':('2a2f36','c0483f'),'White':('eef0ee','a3aba8'),'Lilac':('b7a1d8','6d5796')}[v]
    pts=[(.076*math.cos(a),.050+.092*math.sin(a),0) for a in [math.pi*i/12 for i in range(13)]]
    for p,q in zip(pts,pts[1:]):stem(p,q,.0070,c)
    for x in (-1,1):
        first=len(parts);part(0,-.012,0,.062,.024,.062,c,'round');part(0,-.022,0,.054,.012,.054,t,'round')
        place(first,(x*.078,.040,0),turned(0,0,x*90))


if __name__=='__main__':
    F='props/food';P='props/personal'
    asset('croissant','Croissant',F,'food pastry breakfast bakery bread buffet snack',croissant,variants=('Butter','Chocolate'))
    asset('doughnut','Doughnut',F,'food pastry cake sweet treat bakery donut ring snack',doughnut,variants=('Strawberry','Chocolate','Vanilla'))
    asset('baguette','Baguette',F,'food bread bakery french loaf stick kitchen',baguette)
    asset('grapes','Bunch of grapes',F,'fruit food buffet fresh grapes',grapes,variants=('Black','Green'))
    asset('handbag','Handbag',P,'bag fashion accessory leather personal valuable',handbag,variants=('Scarlet','Tan','Navy','Emerald'))
    asset('pearl_necklace','String of pearls',P,'jewellery necklace pearls accessory personal valuable',pearls,variants=('Ivory','Rose','Black'))
    asset('mobile_phone','Mobile phone',P,'phone mobile smartphone personal electronics valuable',phone,variants=('Midnight','Coral','Mint'),grip=[0,.02,0,90,0,0])
    asset('purse','Clasp purse',P,'money purse wallet coins personal valuable',purse,variants=('Plum','Red','Turquoise'))
    asset('room_key','Room key',P,'key fob hotel reception room personal valuable',key,variants=('Brass fob','Teal fob'))
    asset('rubber_duck','Rubber duck',P,'duck bath toy pool bathroom personal',duck,variants=('Classic','Captain','Pink'))
    asset('tiara','Tiara',P,'crown jewellery princess wedding accessory personal valuable',tiara,variants=('Diamonds','Rubies','Sapphires'))
    asset('headphones','Headphones',P,'music headset audio electronics personal valuable',headphones,variants=('Black','White','Lilac'))
