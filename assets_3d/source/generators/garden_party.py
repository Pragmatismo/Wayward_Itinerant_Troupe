"""Everything that gets carried out on to the lawn for a garden party, and what the gardener would
rather nobody touched. Tablecloths reach the ground and hang loose, so there is room underneath.
"""
import math
import random
from kit_recipe import asset,part,parts,place,turned,stem,leaf
from harbour_houses import onto,shade,canvas,loose
from manor import box,drum,ball,loft,turn,balustrade,PALE,STONE,GOLD,WHITE,IRON,GLASS

IVORY,CREAM,BLUSH,SAGE='f6f0e2','ece2cc','e9c9c0','a9bd9c'
SILVER,CHINA,TEAK='c9ced2','fbf8f0','9a6a42'

def swag(x,y,z,w,c,n=5,yaw=0,dip=.16):
    """A scalloped edge hanging down."""
    f=len(parts)
    for i in range(n):
        a=(i+.5-n/2)*w/n
        for j,k in ((-1,.62),(0,1.),(1,.62)):loose(a+j*w/n/3,-dip*k,0,w/n/3+.004,dip*k,.012,c if i%2 else CREAM)
    onto(f,(x,y,z),yaw)

def wheel(x,y,z,across,wide,c,deep=None):
    parts.append(["round",c,x,y,z,across,wide,deep or across,0,.6,90,0])

def rope(a,b,r=.008):stem(a,b,r,'d9cfb8');parts[-1].extend([0,'line'])

def marquee(v,s):
    """Ten metres by seven. The roof is tight enough to bounce on and the sides are tied back."""
    W,D,E,R=10.,7.,2.55,4.5;c={'Ivory and gold':(IVORY,'d9b765'),'Ivory and blush':(IVORY,BLUSH),'Ivory and sage':(IVORY,SAGE)}[v]
    pitch=math.degrees(math.atan2(R-E,D/2));long=math.hypot(R-E,D/2)
    for q in (-1,1):
        for i in range(10):
            canvas((i-4.5)*W/10,(E+R)/2,q*D/4,W/10+.002,.026,long+.10,c[0] if i%2 else shade(c[0],.955),q*pitch)
        canvas(0,E+.05,q*(D/2+.01),W+.04,.10,.03,c[1])
        swag(0,E+.02,q*(D/2+.03),W,c[1],20)
    for q in (-1,1):
        # The ends come up to the top in steps, as near as makes no difference.
        n=9
        for i in range(n):
            z=(i+.5-n/2)*D/n;h=(R-E)*(1-abs(z)/(D/2));canvas(q*W/2,E,z,.02,max(.05,h-.04),D/n+.002,c[0] if i%2 else shade(c[0],.955))
        swag(q*(W/2+.02),E+.02,0,D,c[1],14,90)
    box(0,R-.06,0,W,.07,.07,TEAK)
    for x in (-3.2,0,3.2):
        drum(x,0,0,.12,R-.05,TEAK);part(x,R+.0,0,.10,.55,.10,GOLD,'cone')
        for i in range(8):
            # Ribbon, up the pole.
            box(x,.35+i*.46,0,.126,.10,.126,c[1],i*37)
        for a in range(8):
            t=math.tau*a/8;k=(x+1.5*math.cos(t),E+.35,1.5*math.sin(t))
            loose((x+k[0])/2,E+.52,k[2]/2,1.5,.02,.16,c[1]);parts[-1][8]=-math.degrees(t);parts[-1][10]=-22
    corners=[(x,q*D/2) for x in (-5,-2.5,0,2.5,5) for q in (-1,1)]
    for x,z in corners:
        drum(x,0,z,.09,E,WHITE);ball(x,E+.10,z,.13,.13,.13,GOLD)
        q=1 if z>0 else -1;rope((x,E+.05,z),(x,.05,z+q*1.5));stem((x,0,z+q*1.5),(x,.22,z+q*1.62),.022,TEAK)
    # Sides, tied back at the posts, and shut along the back.
    for x,z in corners:
        for i in range(5):loose(x+(.10+.045*i if x<0 else -.10-.045*i),0,z-(.03 if z>0 else -.03),.05,E,.07,shade(c[0],.93+.03*(i%2)));
    for i in range(24):loose((i-11.5)*W/24,0,-D/2+.02,W/24+.004,E,.02+.02*(i%2),shade(c[0],.94+.04*(i%2)))
    for x in (-1.6,1.6):
        # Chandeliers. In a tent.
        stem((x,R-.35,0),(x,3.05,0),.010,GOLD);turn([[0,.02],[.05,.10],[.10,.05],[.22,.04],[.24,.09]],x,2.85,0,GOLD,12)
        for i in range(8):a=math.tau*i/8;stem((x,2.93,0),(x+.42*math.cos(a),2.98,.42*math.sin(a)),.010,GOLD);drum(x+.42*math.cos(a),2.98,.42*math.sin(a),.035,.10,CHINA);part(x+.42*math.cos(a),3.08,.42*math.sin(a),.035,.06,.035,'ffdf9a','bulb')

def pavilion(v,s):
    """Three metres square, with a point on the top."""
    c,d={'Blush stripe':(BLUSH,IVORY),'Sage stripe':(SAGE,IVORY),'Sky stripe':('a9c4d6',IVORY),'Ivory':(IVORY,CREAM)}[v];W,E=3.,2.3
    for q in range(4):
        f=len(parts);n=10
        for i in range(n):
            x=(i+.5-n/2)*W/n;up=1-abs(x)/(W/2)
            # Each side of the roof is a triangle of strips, tight as a drum.
            long=math.hypot(1.25,W/2)*up
            if long>.05:canvas(x,E+.62*up+.02,W/2-W/4*up,W/n+.003,.024,long+.03,c if i%2 else d,math.degrees(math.atan2(1.25,W/2)))
        canvas(0,E+.02,W/2,W+.03,.08,.03,c);swag(0,E,W/2+.02,W,c,10)
        onto(f,(0,0,0),q*90)
    for x in (-1,1):
        for z in (-1,1):
            drum(x*W/2,0,z*W/2,.08,E,WHITE);ball(x*W/2,E+.09,z*W/2,.11,.11,.11,GOLD)
            for i in range(3):loose(x*(W/2-.06-.04*i),0,z*(W/2-.05),.045,E,.06,shade(c,.96+.03*(i%2)))
    part(0,E+1.18,0,.12,.40,.12,GOLD,'cone');box(.17,E+1.46,0,.30,.17,.012,c)

def bandstand(v,s):
    """Eight sides, up two steps. Nobody has asked for a request since 1974."""
    R=2.7
    for i,(r,h) in enumerate(((3.35,.18),(3.0,.36))):
        for k in range(2):drum(0,-.3,0,2*r,.3+h,shade(STONE,.94+.05*i))
    drum(0,.36,0,5.7,.05,'b98d5c')
    for i in range(8):
        a=math.tau*(i+.5)/8;x,z=R*math.cos(a),R*math.sin(a);turn([[0,.10],[.20,.10],[.24,.055],[2.3,.050],[2.36,.09],[2.42,.09]],x,.41,z,WHITE,10)
        for k in (-1,1):f=len(parts);[ball(.12+.10*j,-.06-.10*j*j,0,.14,.05,.03,'5f8f7d') for j in range(3)];onto(f,(x,2.80,z),-math.degrees(a)+k*112)
        if i!=1:
            b=math.tau*(i+1)/8;m=R*math.cos(math.pi/8);f=len(parts);box(0,.90,0,1.98,.06,.07,WHITE);box(0,.10,0,1.98,.05,.05,WHITE)
            for j in range(11):box((j-5)*.18,.14,0,.025,.78,.025,'5f8f7d')
            onto(f,(m*math.cos(b),.41,m*math.sin(b)),90-math.degrees(b))
    turn([[0,3.05],[.10,3.10],[.16,2.95],[.55,2.35],[.95,1.45],[1.22,.70],[1.34,.42],[1.62,.40],[1.70,.55],[1.95,.30],[2.15,.05]],0,2.80,0,'5f8f7d',8)
    for i in range(8):a=math.tau*(i+.5)/8;f=len(parts);[box((j-4)*.255,-.13-.03*(j%2),0,.13,.16,.02,WHITE) for j in range(9)];b=math.tau*(i+1)/8;onto(f,(2.84*math.cos(b),2.86,2.84*math.sin(b)),90-math.degrees(b))
    part(0,4.9,0,.10,.42,.10,GOLD,'cone')

# ------------------------------------------------------------------ tables
def cup(x,y,z,full=True):turn([[0,.062],[.008,.070],[.010,.03]],x,y,z,CHINA,12);turn([[0,.018],[.02,.034],[.052,.042],[.052,.036]],x,y+.010,z,CHINA,12);full and drum(x,y+.048,z,.07,.006,'a8683a');ball(x+.047,y+.038,z,.022,.028,.010,CHINA)
def tier(x,y,z,what='cakes'):
    rng=random.Random(int(x*10)+3)
    for r,h in ((.17,.03),(.13,.20),(.09,.36)):
        turn([[0,r*.9],[.008,r],[.016,r],[.016,r*.8]],x,y+h,z,CHINA,18);n=round(r*48)
        for i in range(n):
            a=math.tau*i/n;px,pz=x+r*.70*math.cos(a),z+r*.70*math.sin(a);k=(i+round(r*100))%3
            if what=='cakes':drum(px,y+h+.014,pz,.050,.028,('d9a35c','7a4a30','e6b06a')[k]);ball(px,y+h+.050,pz,.052,.034,.052,('f7c4d0','fff3dc','c8e0c4')[k]);ball(px,y+h+.070,pz,.015,.015,.015,'c62f3f')
            else:k2=len(parts);box(0,0,0,.065,.045,.032,'f4ead2');box(0,.045,0,.055,.008,.030,'c79a5c');place(k2,(px,y+h+.014,pz),turned(0,math.degrees(-a),0))
    drum(x,y,z,.014,.48,GOLD);turn([[0,.012],[.02,.03],[.045,.012]],x,y+.48,z,GOLD,8);turn([[0,.07],[.03,.02]],x,y,z,CHINA,12)
def flowers(x,y,z,k=1.):
    turn([[0,.05*k],[.04*k,.07*k],[.12*k,.06*k],[.16*k,.075*k]],x,y,z,SILVER,14);rng=random.Random(9)
    for i in range(20):
        a=i*2.4;r=.115*math.sqrt((i+.5)/20)*k;part(x+r*1.3*math.cos(a),y+(.17+.10*(1-r/.13/k))*k,z+r*1.3*math.sin(a),.065*k,.055*k,.065*k,('e58aa6','f7e4e0','c93a5a','6f9a5c','f3d8a0')[i%5],'crown')
OFF=.115  # what shows of the legs, so that it looks worth trying
def leg(x,z,h):
    box(x,.13,z,.075,h-.13,.075,'6f4528');drum(x,.03,z,.062,.10,'6f4528');ball(x,.03,z,.075,.06,.075,GOLD)
def cloth(w,d,h,c=IVORY,edge=GOLD,round_=False):
    if round_:
        drum(0,h-.03,0,w,.034,c);n=26
        for i in range(n):a=math.tau*i/n;r=w/2+.012+.014*(i%2);loose(r*math.cos(a),OFF,r*math.sin(a),math.tau*r/n+.012,h-.01-OFF,.014,shade(c,.96+.04*(i%2)));parts[-1][8]=90-math.degrees(a);loose(r*1.01*math.cos(a),OFF+.03,r*1.01*math.sin(a),math.tau*r/n+.012,.03,.016,edge);parts[-1][8]=90-math.degrees(a)
        return
    box(0,h-.03,0,w,.034,d,c)
    for q in (-1,1):
        n=round(w/.16)
        for i in range(n):loose((i+.5-n/2)*w/n,OFF,q*(d/2+.010+.014*(i%2)),w/n+.012,h-.005-OFF,.014,shade(c,.96+.04*(i%2)));loose((i+.5-n/2)*w/n,OFF+.03,q*(d/2+.014+.014*(i%2)),w/n+.012,.03,.016,edge)
        m=round(d/.16)
        for i in range(m):loose(q*(w/2+.010+.014*(i%2)),OFF,(i+.5-m/2)*d/m,.014,h-.005-OFF,d/m+.012,shade(c,.96+.04*(i%2)));loose(q*(w/2+.014+.014*(i%2)),OFF+.03,(i+.5-m/2)*d/m,.016,.03,d/m+.012,edge)

def long_table(v,s):
    W,D,H=3.,.95,.78
    for x in (-1.44,0,1.44):
        for z in (-.42,.42):leg(x,z,H-.03)
    cloth(W,D,H,IVORY if v=='Ivory' else SAGE)
    if s=='Bare':return
    if s=='Tea':
        turn([[0,.10],[.03,.14],[.16,.17],[.27,.12],[.29,.05],[.33,.03]],-1.1,H,-.12,SILVER,18);stem((-1.1,H+.10,.03),(-1.1,H+.09,.12),.013,SILVER)
        for i in range(8):cup(-.62+.17*(i%4),H,-.12+.26*(i//4))
        tier(.42,H,-.06);tier(1.18,H,-.06,'sandwiches');flowers(.80,H,-.12)
    elif s=='Sandwiches':
        for x in (-1.0,-.2,.6):tier(x,H,-.05,'sandwiches' if x!=-.2 else 'cakes')
        flowers(1.15,H,-.05,1.2)
        for i in range(5):turn([[0,.05],[.01,.085],[.014,.085]],-1.25+.62*i,H,.30,CHINA,14)
    elif s=='Champagne':
        # A tower of it. Four, three, two, one.
        def glass(x,y,z):turn([[0,.026],[.004,.026],[.008,.005],[.055,.005],[.075,.034],[.088,.040],[.088,.036]],x,y,z,'dfe8e6',10);drum(x,y+.078,z,.066,.006,'e8c56a')
        y=H
        for n in (4,3,2,1):
            for i in range(n):
                for j in range(n):glass((i-(n-1)/2)*.085,y,(j-(n-1)/2)*.085-.05)
            y+=.090
        for i in range(6):glass(.55+.12*(i%3),H,-.16+.14*(i//3))
        for x in (-1.1,-.72):turn([[0,.09],[.02,.12],[.20,.14],[.21,.13],[.15,.12]],x,H,-.05,SILVER,16);k=len(parts);turn([[0,.040],[.17,.040],[.23,.016],[.30,.016],[.33,.019]],0,0,0,'2f5340',12);drum(0,.23,0,.040,.10,GOLD);place(k,(x,H+.06,-.05),turned(8,0,14))
        flowers(1.15,H,-.05,1.2)
    elif s=='The cake':
        # Five floors.
        y=H
        for i,(r,h) in enumerate(((.36,.16),(.29,.15),(.22,.14),(.155,.13),(.095,.11))):
            turn([[0,r],[h-.015,r],[h,r-.012],[h,.01]],0,y,0,CHINA if i%2==0 else 'f9e3e4',28)
            n=round(r*52)
            for k in range(n):a=math.tau*k/n;ball(r*math.cos(a),y+.012,r*math.sin(a),.035,.030,.035,'f3c9cf' if i%2==0 else CHINA)
            for k in range(3+2*(i<3)):a=k*2.1+i;ball(r*math.cos(a),y+h*.55,r*math.sin(a),.05,.05,.03,'d9617f')
            y+=h
        ball(0,y+.05,0,.10,.10,.10,'d9617f');flowers(-1.1,H,0);flowers(1.1,H,0)

def round_table(v,s):
    for i in range(4):a=math.tau*(i+.5)/4;leg(.56*math.cos(a),.56*math.sin(a),.73)
    cloth(1.25,1.25,.76,IVORY if v=='Ivory' else BLUSH,GOLD,True)
    if s=='Set for tea':
        flowers(0,.76,0,.85)
        for i in range(4):a=math.tau*(i+.5)/4;cup(.44*math.cos(a),.76,.44*math.sin(a));turn([[0,.05],[.01,.08],[.014,.08]],.42*math.cos(a+.5),.76,.42*math.sin(a+.5),CHINA,14)

def parasol(v,s):
    c=IVORY if v=='Ivory' else BLUSH;drum(0,0,0,.52,.09,STONE);drum(0,.09,0,.06,2.65,WHITE)
    part(0,2.05,0,3.0,.62,3.0,c,'cone');parts[-1].extend([.9,0,0,'canvas'])
    for i in range(24):a=math.tau*i/24;loose(1.47*math.cos(a),1.90,1.47*math.sin(a),.39,.16-.05*(i%2),.012,c if i%2 else CREAM);parts[-1][8]=90-math.degrees(a)
    for i in range(8):a=math.tau*i/8;stem((0,2.0,0),(1.2*math.cos(a),2.13,1.2*math.sin(a)),.010,WHITE)
    ball(0,2.78,0,.10,.12,.10,GOLD)

# ------------------------------------------------------------------ croquet
def hoop(v,s):
    c=dict(White=WHITE,Winning='c5303a')[v]
    for q in (-1,1):drum(q*.10,0,0,.022,.34,WHITE)
    box(0,.32,0,.24,.030,.026,c)
def peg(v,s):
    drum(0,0,0,.04,.62,WHITE)
    for i,c in enumerate(('2f62a8','c5303a','26282c','e5bd3c')):drum(0,.56-.055*i,0,.044,.045,c)
def mallets(v,s):
    """A stand of them, and the balls. One mallet has been thrown at some time."""
    for x in (-.42,.42):box(x,0,0,.05,.70,.05,TEAK);box(x,0,0,.06,.05,.46,TEAK)
    for y,z in ((.14,.0),(.62,.0)):box(0,y,z,.90,.05,.07,TEAK)
    for i,c in enumerate(('2f62a8','c5303a','26282c','e5bd3c')):
        x=-.27+.18*i;k=len(parts);drum(0,.0,0,.026,.86,'d9b27a');box(0,-.09,0,.075,.09,.24,TEAK);drum(0,.62,0,.034,.18,c);place(k,(x,.16,.08),turned(-8,0,0));ball(x,.21,-.10,.09,.09,.09,c)

# ------------------------------------------------------------------ on the drive
def car_flag(v,s):
    """Stands on its own stick. The other end goes in a wing of a limousine, or in a monkey."""
    c,d={'Her ladyship’s':('8f2f35',GOLD),'The mayor’s':('274b7a','f1ecdf'),'Somebody foreign':('3f8a5c','e9c14a')}[v]
    drum(0,0,0,.014,.44,SILVER);ball(0,.45,0,.030,.030,.030,GOLD)
    for i in range(5):
        k=len(parts);box(0,-.075,0,.007,.15-.006*i,.052,c);box(0,-.012,0,.009,.030,.052,d);place(k,(.010*math.sin(i*1.5),.345-.004*i,-.03-.048*i),turned(0,14*math.cos(i*1.5)))

def limousine(v,s):
    """As long as a bus and about as easy to park."""
    c,d={'Black and silver':('24262c','c9ced2'),'Cream and burgundy':('efe3c6','6e1f2c')}[v]
    k=lambda rows,col=c,**o:parts.append(['loft',col,0,0,0,1,1,1,0,.28,0,0,dict(rows=[[*r[:5],r[5] if len(r)>5 else col] for r in rows],n=36,exact=True,corner=4.5,**o)])
    k([[.38,0,0,.80,2.72],[.50,0,0,.86,2.80],[.78,0,-.02,.87,2.78],[.92,0,-.10,.84,2.60],[.95,0,-.10,.80,2.50]])
    parts.append(['loft',d,0,0,0,1,1,1,0,.28,0,0,dict(rows=[[.92,0,1.55,.42,1.25,d],[1.12,0,1.50,.40,1.24,d],[1.20,0,1.46,.30,1.16,d],[1.21,0,1.46,.01,.01,d]],n=30,exact=True,corner=5)])
    k([[.92,0,-.95,.78,1.62],[1.30,0,-1.00,.75,1.52,GLASS],[1.62,0,-1.08,.70,1.36,GLASS],[1.66,0,-1.08,.72,1.40],[1.76,0,-1.10,.62,1.22],[1.79,0,-1.10,.01,.01]])
    for q in (-1,1):
        for z in (-.42,-1.25):box(q*.725,.94,z,.045,.66,.09,c)
        for z in (1.92,-1.92):
            two=v!='Black and silver';wheel(q*.73,.50,z,.88,.30,d if two else c,1.16)
            for wide,across,col in ((.20,.72,'1d1e21'),(.23,.46,d if two else SILVER),(.25,.14,SILVER)):wheel(q*.80,.36,z,across,wide,col)
        box(q*.86,.28,0,.26,.05,2.9,'2a2b2e');ball(q*.56,.86,2.66,.30,.30,.26,SILVER);part(q*.56,.79,2.76,.22,.14,.10,'fff2c8','ball');box(q*.88,.80,.05,.012,.03,.18,SILVER);box(q*.88,.80,-.95,.012,.03,.18,SILVER)
        for z in (.40,-.42,-1.26):box(q*.872,.52,z,.008,.42,.012,shade(c,.7))
    box(0,.46,2.78,.62,.68,.10,SILVER)
    for i in range(9):box((i-4)*.062,.50,2.835,.022,.58,.02,'8d9398')
    part(0,1.12,2.78,.72,.16,.14,SILVER,'ball');ball(0,1.24,2.80,.05,.10,.12,SILVER);[ball(q*.05,1.27,2.77,.09,.03,.05,SILVER) for q in (-1,1)]
    box(0,.30,2.90,1.70,.11,.09,SILVER);box(0,.30,-2.88,1.70,.11,.09,SILVER);box(0,.52,-2.80,.46,.12,.04,'efe9da')
    # Somewhere to put a flag, for when somebody is in it.
    for q in (-1,1):drum(q*.66,.90,2.10,.035,.055,SILVER)

# ------------------------------------------------------------------ the gardener's
def barrow(v,s):
    c='3f6b57';wheel(0,.20,.62,.40,.09,'1d1e21');wheel(0,.20,.62,.13,.11,GOLD)
    parts.append(['loft',c,0,0,0,1,1,1,0,.6,0,0,dict(rows=[[.30,0,.10,.20,.30,c],[.58,0,.12,.33,.46,c],[.60,0,.12,.34,.47,c],[.60,0,.12,.31,.44,shade(c,.7)],[.36,0,.10,.19,.28,shade(c,.7)]],n=24,exact=True,corner=4)])
    for q in (-1,1):stem((q*.09,.20,.62),(q*.29,.56,-.75),.022,TEAK);stem((q*.29,.56,-.75),(q*.29,.57,-.92),.026,'2a2b2e');stem((q*.24,.38,-.20),(q*.26,.0,-.30),.020,IRON)
    if s=='Full':
        rng=random.Random(4);ball(0,.56,.10,.56,.26,.78,'5b4636')
        for i in range(16):part(rng.uniform(-.24,.24),.60+rng.uniform(0,.10),.10+rng.uniform(-.34,.34),.17,.12,.17,rng.choice(('4c7d45','6f9a4f','8d9a4a','c98a4a')),'crown')
        k=len(parts);drum(0,0,0,.030,.95,TEAK);box(0,-.24,0,.17,.26,.02,'8d9398');place(k,(.16,.75,-.05),turned(-58,20,0))

def hose(v,s):
    """On a reel with wheels. He can have it going in about a second and a half."""
    for q in (-1,1):wheel(q*.20,.40,0,.66,.03,'3f6b57');stem((q*.24,.40,0),(q*.24,.95,-.42),.018,IRON);wheel(q*.28,.14,.0,.28,.05,'1d1e21')
    box(0,.93,-.42,.54,.035,.035,IRON)
    for j in range(6):
        for i in range(18):a=math.tau*i/18;ball(-.15+.06*j,.40+.23*math.cos(a),.23*math.sin(a),.062,.085,.085,'6fa04a' if (i+j)%2 else '669545')
    pts=[(.10,.12,.24),(.20,.04,.50),(.05,.03,.75),(-.25,.03,.72),(-.36,.03,.95),(-.15,.03,1.15)]
    for a,b in zip(pts,pts[1:]):stem(a,b,.022,'6fa04a')
    stem(pts[-1],(.06,.06,1.24),.026,'c9a14a')

def glasshouse(v,s):
    """Five metres by three. Tomatoes, and a chair he is not to be found in."""
    W,D,E,R=5.,3.,1.9,2.9
    for q in (-1,1):
        box(0,-.2,q*D/2,W,.85,.18,'a85c45');box(0,.65,q*D/2,W+.06,.06,.24,WHITE);box(0,.71,q*D/2,W,E-.71,.02,'9cbfc1')
        for i in range(8):box((i-3.5)*W/7,.71,q*D/2,.045,E-.71,.06,WHITE)
        box(0,E,q*D/2,W+.1,.07,.10,WHITE);k=len(parts);a=math.degrees(math.atan2(R-E,D/2));long=math.hypot(R-E,D/2);box(0,0,0,W,.02,long,'9cbfc1');[box((i-3.5)*W/7,.0,0,.045,.05,long,WHITE) for i in range(8)];place(k,(0,(E+R)/2+.03,q*D/4),turned(q*a))
        if q<0:box(q*W/2,-.2,0,.18,.85,D,'a85c45');box(q*W/2,.65,0,.24,.06,D,WHITE)
        else:[box(q*W/2,-.2,z*1.0,.18,.85,1.0,'a85c45') for z in (-1,1)]
        for i in range(7):
            z=(i-3)*D/6;h=E+(R-E)*(1-abs(z)/(D/2));low=.68
            if q>0 and abs(z)<.6:low=2.05
            box(q*W/2,low,z,.06,max(.05,h-low),.045,WHITE)
        for i in range(6):
            z=(i-2.5)*D/6;h=E+(R-E)*(1-abs(z)/(D/2))
            if q>0 and abs(z)<.55:continue
            box(q*W/2,.70,z,.02,h-.70,D/6,'9cbfc1')
    box(0,R,0,W+.1,.07,.10,WHITE);part(-W/2,R+.05,0,.08,.30,.08,WHITE,'cone')
    rng=random.Random(8)
    for q in (-1,1):
        box(-.3,.70,q*1.05,4.0,.05,.62,TEAK)
        for x in (-2.1,-.3,1.5):box(x,0,q*1.05,.06,.70,.5,TEAK)
        for i in range(9):
            x=-2.05+.44*i;turn([[0,.07],[.16,.10],[.17,.11],[.17,.09]],x,.75,q*1.05,'b9643f',12)
            for j in range(4):part(x+rng.uniform(-.08,.08),.95+.13*j,q*1.05+rng.uniform(-.08,.08),.22-.02*j,.18,.22-.02*j,rng.choice(('4c7d45','5f9150','6fa055')),'crown')
            for j in range(3):ball(x+rng.uniform(-.10,.10),.95+rng.uniform(0,.35),q*(1.05-.09),.055,.055,.055,rng.choice(('d8432f','e2703a','c9b43a')))

def oak(v,s):
    """Hundreds of years old and empty inside, with a hole at the front to go in by."""
    rng=random.Random(21);B,D='6b5138','4c3a29';n=15;R=1.15
    for i in range(n):
        a=math.tau*i/n+.2
        # Leave a way in, at the front.
        d=abs((math.degrees(a)-90+180)%360-180);x,z=R*math.cos(a),R*math.sin(a)
        if d<30:
            stem((x,1.25,z),(x*.80,3.4,z*.80),.30,B);continue
        stem((x*1.14,-.2,z*1.14),(x*.80,3.4,z*.80),.31+rng.uniform(-.03,.05),B if i%2 else shade(B,1.10));stem((x*1.0,.35,z*1.0),(x*1.75,-.12,z*1.75),.17,shade(B,.92))
    drum(0,-.1,0,1.7,.12,D);drum(0,3.2,0,1.5,.4,D)
    greens=('3f6b35','4c7b3d','5a8a45','6b9a4f','7ca75a')
    limbs=[(20,2.9,5.0),(95,2.5,5.6),(160,3.1,4.8),(235,2.8,5.3),(305,3.0,5.1)]
    for a,r,h in limbs:
        a=math.radians(a);m=(.5*r*math.cos(a),h*.80,.5*r*math.sin(a));e=(r*math.cos(a),h,r*math.sin(a));stem((.45*math.cos(a),3.0,.45*math.sin(a)),m,.24,B);stem(m,e,.15,B)
        for j in range(5):b=j*1.257+a;part(e[0]+.95*math.cos(b),e[1]+rng.uniform(-.55,.35),e[2]+.95*math.sin(b),1.75,1.15,1.75,rng.choice(greens),'crown')
        part(e[0],e[1]+.35,e[2],1.9,1.3,1.9,greens[3],'crown')
    stem((0,3.0,0),(.1,5.9,0),.22,B)
    for i in range(12):a=i*2.4;r=1.5*math.sqrt((i+.5)/12);part(r*math.cos(a),5.9+rng.uniform(-.2,.6),r*math.sin(a),1.8,1.25,1.8,greens[i%5],'crown')
    stem((1.0,2.2,.9),(2.6,2.45,1.7),.13,B);rope((2.3,2.42,1.55),(2.3,.95,1.55),.014);k=len(parts);drum(0,0,0,.08,.46,'8a6238');place(k,(2.3,.92,1.32),turned(90))

if __name__=='__main__':
    T='outdoor garden party lawn country house ';P='equipment/garden_party'
    asset('marquee','Marquee',P,T+'tent canvas canopy ribbon chandelier bounce wedding',marquee,variants=('Ivory and gold','Ivory and blush','Ivory and sage'),climb='rough',walk_boxes=[[x,q*3.5,.12,.12,2.4] for x in (-5,-2.5,0,2.5,5) for q in (-1,1)]+[[x,0,.14,.14,3.] for x in (-3.2,0,3.2)]+[[0,-3.5,10.,.12,2.4]],shelter=[[0,0,10.0,7.0,2.6]])
    asset('garden_pavilion','Pavilion',P,T+'tent gazebo canvas canopy stripe bounce',pavilion,variants=('Blush stripe','Sage stripe','Sky stripe','Ivory'),climb='rough',walk_boxes=[[x*1.5,z*1.5,.12,.12,2.2] for x in (-1,1) for z in (-1,1)],shelter=[[0,0,3.0,3.0,2.35]])
    asset('bandstand','Bandstand','landscaping/structures',T+'band music stage quartet park',bandstand,climb='rough',shelter=[[0,0,5.6,3.4,3.1],[0,0,3.4,5.6,3.1]])
    asset('long_tea_table','Long table with a cloth',P,T+'buffet tea cake sandwiches champagne hide',long_table,variants=('Ivory','Sage'),states=('Tea','Sandwiches','Champagne','The cake','Bare'),climb='rough',walk_boxes=[[0,0,3.05,1.0,.78]])
    asset('round_tea_table','Round table with a cloth',P,T+'tea table flowers hide',round_table,variants=('Ivory','Blush'),states=('Set for tea','Bare'),climb='rough',walk_boxes=[[0,0,1.25,1.25,.76]])
    asset('garden_parasol','Big parasol',P,T+'parasol umbrella shade canvas bounce',parasol,variants=('Ivory','Blush'),climb='rough',walk_boxes=[[0,0,.5,.5,2.]])
    asset('croquet_hoop','Croquet hoop','equipment/croquet',T+'croquet game sport',hoop,variants=('White','Winning'))
    asset('croquet_peg','Croquet peg','equipment/croquet',T+'croquet game sport',peg)
    asset('croquet_stand','Croquet mallets','equipment/croquet',T+'croquet game sport mallet ball',mallets,climb='rough')
    asset('limousine','Limousine','vehicles/cars','outdoor vehicle car road posh wedding mayor',limousine,variants=('Black and silver','Cream and burgundy'))
    asset('car_flag','Little flag off a car','props/souvenirs','outdoor flag pennant car official souvenir garden party',car_flag,variants=('Her ladyship’s','The mayor’s','Somebody foreign'))
    asset('wheelbarrow','Wheelbarrow','equipment/gardening',T+'gardener barrow soil spade',barrow,states=('Full','Empty'),climb='rough')
    asset('hose_reel','Hose on a reel','equipment/gardening',T+'gardener water hose',hose,climb='rough')
    asset('glasshouse','Greenhouse','landscaping/structures',T+'gardener glass tomatoes',glasshouse,climb='rough',walk_boxes=[[0,q*1.25,5.,.7,1.9] for q in (-1,1)]+[[-2.5,0,.2,3.,1.9]]+[[2.5,z*1.0,.2,1.,1.9] for z in (-1,1)],shelter=[[0,0,5.0,3.2,2.0]])
    asset('hollow_oak','Hollow oak','landscaping/trees','outdoor garden park tree oak old hollow climb hide',oak,climb='easy')
