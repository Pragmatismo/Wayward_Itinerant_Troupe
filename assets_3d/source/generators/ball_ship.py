"""The deck of a boat dressed up for a ball, open on the side towards whoever is watching.

The deck is y=0 and lies flat over ground at that height. Everything below it is hull, for standing
in water about a metre down. The front is +Z. It has a mast, two spars for hanging off and lanterns
on the corners. A part drawn as a bulb gives out light at the monkeys' party.
"""
import json
import math
from kit_recipe import asset,part,parts,place,root,stem,turned
from harbour_houses import CREAM,IRON,onto,shade
from harbour import ROPE,line

NAVY,GOLD,RED,TEAL='1f2f55','d9ac3f','a8323a','2f7f86'
PLANK=('b98d5c','ad8252','c2966a','a57a4b')
W,BACK,FRONT=11.0,-3.7,3.6
def ball(x,y,z,w,h,d,c):part(x,y-h/2,z,w,h,d,c,'ball')
def bar(x,y,z,w,h,d,c,yaw=0):part(x,y,z,w,h,d,c,'box',yaw)
def lamp(x,y,z,c='ffcf86',k=1.):
    part(x,y,z,.13*k,.03,.13*k,IRON,'round');part(x,y+.03,z,.105*k,.17*k,.105*k,c,'bulb');part(x,y+.20*k,z,.15*k,.07*k,.15*k,IRON,'cone')
def swag(a,b,dip,n,colours):
    """Flags on a line, drooping."""
    P=lambda t:(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t-dip*4*t*(1-t),a[2]+(b[2]-a[2])*t)
    for i in range(n*2):line(P(i/(n*2)),P((i+1)/(n*2)),.006)
    yaw=math.degrees(math.atan2(-(b[2]-a[2]),b[0]-a[0]))
    for i in range(n):
        x,y,z=P((i+.5)/n);part(x,y-.17,z,.15,.17,.010,colours[i%len(colours)],'box' if i%2 else 'padded',yaw)

def ship(v,s):
    hull,trim={'Navy and gold':(NAVY,GOLD),'White and red':('ece6d8',RED)}[v];deep=FRONT-BACK;mid=(FRONT+BACK)/2
    n=26
    for i in range(n):
        z=BACK+deep*(i+.5)/n;part(0,-.035,z,W,.045,deep/n-.012,PLANK[(i*7)%4])
        for k in (-1,1):part(k*W*.23+((i*5)%3-1)*.6,.0095,z,.012,.002,deep/n-.012,'7d5a36')
    part(0,-.09,mid,W-.02,.06,deep-.02,'6b4a2c')
    # Down the sides, with a gold line and a row of ports.
    for x,z,w,d in ((0,BACK,W+.3,.24),(0,FRONT+.05,W+.3,.24),(-W/2,mid,.24,deep+.3),(W/2,mid,.24,deep+.3)):
        part(x,-2.2,z,w,2.16,d,shade(hull,.92));part(x,-.50,z,w+.05,.05,d+.05,trim);part(x,-.12,z,w+.07,.09,d+.07,trim);part(x,-1.05,z,w+.03,.10,d+.03,RED if hull==NAVY else TEAL)
    # The rail, on three sides.
    def rail(a,b):
        long=math.dist(a,b);k=max(2,round(long/.92));yaw=math.degrees(math.atan2(-(b[1]-a[1]),b[0]-a[0]))
        for i in range(k+1):
            x,z=(a[j]+(b[j]-a[j])*i/k for j in (0,1));part(x,0,z,.085,.52,.085,CREAM if hull==NAVY else hull,'round');ball(x,.17,z,.13,.15,.13,CREAM if hull==NAVY else hull);
        c=((a[0]+b[0])/2,(a[1]+b[1])/2);part(c[0],.50,c[1],long+.16,.06,.15,trim,'padded',yaw);part(c[0],.0,c[1],long+.1,.07,.12,hull,'box',yaw)
        line((a[0],.30,a[1]),(b[0],.30,b[1]),.012)
    x=W/2-.12;rail((-x,BACK+.12),(x,BACK+.12));rail((-x,BACK+.12),(-x,FRONT-.1));rail((x,BACK+.12),(x,FRONT-.1))
    part(0,0,FRONT-.05,W,.05,.12,trim)
    # The mast, with the sail put away for the evening.
    m=-2.75
    stem((0,0,m),(0,7.4,m),.13,'9a6f42');part(0,0,m,.42,.16,.42,'7d5a36','round');part(0,.16,m,.33,.10,.33,trim,'round')
    for y in (.9,2.2,4.9):part(0,y,m,.285,.07,.285,IRON,'round')
    stem((-3.4,3.62,m+.12),(3.4,3.62,m+.12),.055,'9a6f42')
    for i in range(13):
        x=(i-6)*.50;ball(x,3.60-.03*(i%2),m+.17,.58,.27+.03*(i%3),.29,('efe6d2','e8dcc4')[i%2]);part(x+.25,3.44,m+.17,.03,.30,.31,ROPE,'round')
    part(0,5.2,m,.82,.07,.82,'7d5a36','round')
    for i in range(10):a=i*math.tau/10;stem((.40*math.cos(a),5.24,m+.40*math.sin(a)),(.42*math.cos(a),5.68,m+.42*math.sin(a)),.018,'9a6f42')
    n=20
    for i in range(n):a,b=i*math.tau/n,(i+1)*math.tau/n;stem((.42*math.cos(a),5.68,m+.42*math.sin(a)),(.42*math.cos(b),5.68,m+.42*math.sin(b)),.022,trim)
    ball(0,7.45,m,.17,.17,.17,GOLD)
    for i in range(3):part(.30+.24*i,6.98-.05*i,m,.26,.26-.03*i,.012,(RED,CREAM,NAVY)[i])
    # Ladders of rope from the rail to the top.
    for q in (-1,1):
        feet=[(q*(2.3+.62*k),.54,BACK+.16) for k in range(3)];top=(q*.10,5.0,m)
        for f in feet:line(f,top,.014)
        for i in range(1,13):
            t=i/13.5;a,b=(tuple(p+(r-p)*t for p,r in zip(f,top)) for f in (feet[0],feet[2]));line(a,b,.009)
    # Two spars to swing on.
    for q in (-1,1):
        x=q*3.72;stem((x,0,-1.30),(x,1.92,-1.30),.045,'7d5a36');stem((q*2.62,1.60,-1.12),(q*4.0,1.66,-1.30),.032,'9a6f42');line((x,1.90,-1.30),(q*2.70,1.62,-1.13),.010)
        part(x,1.90,-1.30,.13,.05,.13,trim,'round');ball(x,1.99,-1.30,.09,.09,.09,GOLD)
    # Lanterns: on the corners, in the rigging and along the spars.
    for x,z in ((-W/2+.12,BACK+.12),(W/2-.12,BACK+.12),(-W/2+.12,.2),(W/2-.12,.2)):stem((x,.5,z),(x,1.18,z),.022,IRON);lamp(x,1.18,z,k=1.5)
    for i,c in enumerate(('ff9d6b','ffd27a','8fd8d0','ffd27a','ff9d6b','8fd8d0')):
        x=(i-2.5)*1.18;line((x,3.5,m+.2),(x,3.12-.10*(i%2),m+.2),.006);lamp(x,2.90-.10*(i%2),m+.2,c,1.25)
    flags=(RED,CREAM,NAVY,GOLD,TEAL)
    for q in (-1,1):swag((0,6.6,m),(q*(W/2-.15),1.25,BACK+.15),.5,17,flags);swag((q*3.35,3.60,m+.12),(q*(W/2-.12),1.3,.2),.45,13,flags)
    # What has been pushed to the edges to make room.
    for i,(x,z,yaw) in enumerate(((-4.55,-2.75,20),(4.5,-2.85,-14))):
        f=len(parts);part(0,0,0,.78,.36,.48,'7d5a36','padded');part(0,.33,0,.80,.17,.50,'8a6238','padded')
        for k in (-.27,.27):part(k,0,0,.07,.51,.515,IRON)
        part(0,.28,.25,.12,.13,.03,GOLD,'padded');onto(f,(x,0,z),yaw)
    for k in range(4):
        n=16
        for i in range(n):a,b=i*math.tau/n,(i+1)*math.tau/n;r=.27-.012*k;line((4.75+r*math.cos(a),.03+.05*k,-1.9+r*math.sin(a)),(4.75+r*math.cos(b),.03+.05*k,-1.9+r*math.sin(b)),.026)
    # The wheel, which nobody is minding.
    f=len(parts);part(0,0,0,.20,.62,.16,'7d5a36','padded');n=18
    for r,t,c in ((.33,.022,'9a6f42'),(.10,.03,trim)):
        for i in range(n):a,b=i*math.tau/n,(i+1)*math.tau/n;stem((r*math.cos(a),.78+r*math.sin(a),.12),(r*math.cos(b),.78+r*math.sin(b),.12),t,c)
    for i in range(8):a=i*math.tau/8;stem((.08*math.cos(a),.78+.08*math.sin(a),.12),(.45*math.cos(a),.78+.45*math.sin(a),.12),.013,'9a6f42')
    onto(f,(-3.4,0,-3.05),14)

if __name__=='__main__':
    asset('ball_ship','Deck dressed for a ball','decor/party','party evening ship boat deck mast rigging lantern flags sea outdoor',ship,variants=('Navy and gold','White and red'),climb='rough')
    f=root/'decor/party/ball_ship.kit';d=json.loads(f.read_text())
    d['troupe']=dict(hang=[[-2.84,1.565,-1.14],[-3.42,1.595,-1.21],[2.84,1.565,-1.14],[3.42,1.595,-1.21]],seat=[[-4.55,.51,-2.72],[4.5,.51,-2.82]]);f.write_text(json.dumps(d,separators=(',',':'))+'\n')
    f=root/'equipment/harbour/barrel.kit';d=json.loads(f.read_text());d['troupe']=dict(seat=[[0,.86,0]]);f.write_text(json.dumps(d,separators=(',',':'))+'\n')
