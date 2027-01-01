"""What people hold, wear and lose at a garden party, and three things for them to do it at.

Whatever is held stands up along Y with y=0 where the hand goes, unless it says otherwise. Fiddles have
their front to +Z. Glasses, cups and trays stand on y=0.
"""
import math
from kit_recipe import asset,part,parts,place,stem,turned
from harbour_houses import onto,shade,loose
from manor import box,drum,ball,loft,turn,PALE,GOLD,WHITE,IRON
from garden_party import cloth,leg,flowers,cup as set_cup,SILVER,CHINA,TEAK,IVORY,CREAM,BLUSH,SAGE

BRASS,WOOD,DARK,VARNISH,RIB='c99b45','a8713f','2b2522','a4562a','7d3d1d'
def tilted(first,at=(0,0,0),pitch=0,yaw=0,roll=0):place(first,at,turned(pitch,yaw,roll))
def rose(x,y,z,r,c,pitch=0,yaw=0,roll=0):
    f=len(parts)
    for i in range(5):a=math.tau*i/5;ball(r*.62*math.sin(a),0,r*.62*math.cos(a),r*1.05,r*.70,r*1.05,shade(c,1-.06*(i%2)))
    ball(0,r*.20,0,r*.95,r*.90,r*.95,shade(c,.86));tilted(f,(x,y,z),pitch,yaw,roll)

# ------------------------------------------------------------------ in the hand
CLOTHS={'Blush':('efb9b6','f8e9df'),'Ivory':('f4ecd8','ffffff'),'Lemon':('f3dc86','fff8df'),'Sky':('a9c9e4','f4f8fb')}
def lace_parasol(v,s):
    """Keeps the sun off, and everybody else about a yard away."""
    c,lace=CLOTHS[v];stem((0,-.13,0),(0,.86,0),.0075,'c9a87a')
    pts=[(.030-.030*math.cos(math.pi*i/6),-.13-.030*math.sin(math.pi*i/6),0) for i in range(7)];[stem(a,b,.0085,'c9a87a') for a,b in zip(pts,pts[1:])]
    ball(0,.89,0,.018,.05,.018,GOLD)
    if s=='Open':
        rows=[[.625,0,0,.440,.440,shade(c,.93)],[.640,0,0,.436,.436,lace],[.655,0,0,.425,.425,c],[.735,0,0,.330,.330,c],[.800,0,0,.200,.200,c],[.838,0,0,.070,.070,c],[.848,0,0,.010,.010,c]]
        loft(rows,c=c,n=32,wave=[.022,8]);loft([[.632,0,0,.420,.420],[.725,0,0,.318,.318],[.790,0,0,.190,.190],[.826,0,0,.012,.012]],c=shade(c,.80),n=32,wave=[.022,8])
        for i in range(32):a=math.tau*i/32;f=len(parts);ball(0,-.012,0,.080,.052,.012,lace);onto(f,(.436*math.sin(a),.628,.436*math.cos(a)),math.degrees(a))
        for i in range(8):a=math.tau*i/8;stem((0,.60,0),(.24*math.sin(a),.755,.24*math.cos(a)),.0025,GOLD)
    else:
        loft([[.20,0,0,.016,.016,lace],[.24,0,0,.034,.034,lace],[.30,0,0,.040,.040],[.55,0,0,.032,.032],[.84,0,0,.012,.012]],c=c,n=24,wave=[.12,8]);drum(0,.42,0,.082,.014,GOLD)

def umbrella(v,s):
    """Somebody always brings one. Held like the parasol, and made for worse."""
    c,d={'Black':('26292e','26292e'),'Navy and white':('2b3a5c','f0ece0'),'Racing green':('2f5240','2f5240'),'Borrowed from the hotel':('d9634b','f0ece0')}[v];n=8
    stem((0,-.10,0),(0,.90,0),.009,'8a6a48');pts=[(.035-.035*math.cos(math.pi*i/8),-.10-.040*math.sin(math.pi*i/8),0) for i in range(9)];[stem(a,b,.0125,'7d5230') for a,b in zip(pts,pts[1:])]
    ball(0,.93,0,.016,.07,.016,'3a3d42')
    if s=='Open':
        for i in range(n):
            # Eight panels, each sagging a little between its ribs.
            a0,a1=(math.tau*(i+k)/n for k in (0,1));c2=c if i%2 else d
            for j,(r0,y0,r1,y1) in enumerate(((.02,.885,.20,.855),(.20,.855,.37,.775),(.37,.775,.50,.645))):
                m=(a0+a1)/2;r=(r0+r1)/2;k=len(parts);w=2*r1*math.sin(math.pi/n)+.006
                box(0,-.005,0,w,.010,math.hypot(r1-r0,y1-y0)+.010,shade(c2,1-.04*j));tilted(k,(0,0,0),math.degrees(math.atan2(y0-y1,r1-r0)));onto(k,(r*math.cos(math.pi/n)*math.sin(m),(y0+y1)/2,r*math.cos(math.pi/n)*math.cos(m)),math.degrees(m))
            stem((0,.62,0),(.27*math.sin(a0),.80,.27*math.cos(a0)),.0028,'9a9fa5');stem((.02*math.sin(a0),.878,.02*math.cos(a0)),(.365*math.sin(a0),.768,.365*math.cos(a0)),.003,'9a9fa5');stem((.365*math.sin(a0),.768,.365*math.cos(a0)),(.515*math.sin(a0),.632,.515*math.cos(a0)),.003,'9a9fa5')
    else:loft([[.18,0,0,.014,.014],[.22,0,0,.036,.036],[.30,0,0,.044,.044],[.58,0,0,.034,.034],[.88,0,0,.012,.012]],c=c,n=24,wave=[.14,8]);drum(0,.40,0,.092,.016,'3a3d42')

COLOURS={'Blue':'2f62a8','Red':'c5303a','Black':'26282c','Yellow':'e5bd3c'}
def croquet_mallet(v,s):
    c=COLOURS[v];stem((0,.14,0),(0,-.74,0),.0125,'d9b27a');stem((0,.14,0),(0,-.12,0),.0165,shade(c,.9))
    for y in (-.13,-.17):drum(0,y,0,.034,.012,c)
    f=len(parts);drum(0,-.13,0,.072,.26,TEAK)
    for y in (-.13,.095):drum(0,y,0,.075,.035,BRASS)
    tilted(f,(0,-.78,0),90)
def croquet_ball(v,s):ball(0,0,0,.092,.092,.092,COLOURS[v]);drum(0,-.002,0,.0935,.004,shade(COLOURS[v],1.18))

def champagne_flute(v,s):
    """The bubbles go to the knees, which are not mentioned."""
    turn([[0,.030],[.003,.031],[.006,.008],[.085,.004],[.092,.010],[.115,.022],[.215,.026],[.216,.024]],0,0,0,'dfe9e8',16)
    if s!='Empty':
        h=.205 if s=='Full' else .155;turn([[.096,.010],[.116,.0205],[h,.0245],[h+.001,.0005]],0,0,0,'eccd70',14)
        for i in range(6):ball(.012*math.sin(i*2.1),h-.005*i,.012*math.cos(i*2.1),.004,.004,.004,'fff6d8')
def teacup(v,s):
    turn([[0,.042],[.004,.046],[.012,.074],[.015,.072],[.010,.040]],0,0,0,CHINA,20)
    turn([[.012,.024],[.020,.030],[.040,.041],[.070,.046],[.0705,.043],[.045,.036]],0,0,0,CHINA,20);turn([[.066,.0465],[.0705,.0470]],0,0,0,GOLD,20)
    for i in range(6):
        a=-1.1+2.2*i/5;ball(.043+.022*math.cos(a),.044+.018*math.sin(a),0,.010,.010,.008,GOLD if i in(0,5) else CHINA)
    for i in range(5):a=math.tau*i/5+.5;f=len(parts);ball(0,0,0,.018,.018,.006,{'Roses':'d3657d','Violets':'8a6ab8','Forget-me-nots':'6a94cf'}[v]);ball(0,0,.002,.007,.007,.006,'f3c24a');onto(f,(.041*math.sin(a),.045,.041*math.cos(a)),math.degrees(a))
    if s=='Full':drum(0,.058,0,.084,.003,'a8683a')
    stem((-.05,.018,.030),(-.02,.017,.062),.0022,SILVER);ball(-.055,.019,.025,.014,.006,.018,SILVER)
def flute_at(x,y,z):f=len(parts);champagne_flute('','Full');tilted(f,(x,y,z))
def silver_tray(v,s):
    """You can see your face in it. He has seen his."""
    turn([[0,.17],[.004,.185],[.016,.200],[.020,.200],[.016,.190],[.008,.176],[.0085,.001]],0,0,0,SILVER,28)
    for i in range(20):a=math.tau*i/20;ball(.200*math.sin(a),.019,.200*math.cos(a),.022,.010,.022,shade(SILVER,1.05))
    if v=='Champagne':
        for i in range(7):a=math.tau*i/6;r=0 if i==6 else .115;flute_at(r*math.sin(a),.009,r*math.cos(a))
    elif v=='Canapés':
        box(0,.009,0,.20,.002,.20,'ffffff',45)
        for i in range(14):
            r=.055 if i<4 else .135;a=math.tau*i/(4 if i<4 else 10);x,z=r*math.sin(a),r*math.cos(a)
            drum(x,.010,z,.044,.010,'d9a35c');ball(x,.026,z,.036,.018,.036,('f2efe2','e8917a','c8d49a')[i%3]);ball(x,.038,z,.012,.012,.012,('2b2b30','7fa35a','c23a3a')[i%3])
    elif v=='Tea':
        turn([[0,.045],[.02,.062],[.08,.068],[.12,.045],[.126,.020],[.14,.012],[.150,.014],[.156,.004]],-.03,.009,-.03,SILVER,18);stem((.03,.06,-.03),(.085,.115,-.03),.009,SILVER)
        for i in range(5):a=math.pi*(i-2)/5;ball(-.098-.030*math.cos(a),.075+.036*math.sin(a),-.03,.014,.014,.012,DARK)
        for x,z in ((.10,.10),(-.09,.12)):f=len(parts);teacup('Roses','Full');tilted(f,(x,.009,z))
    elif v=='A letter':
        f=len(parts);box(0,0,0,.17,.003,.11,'f6efe0');box(0,.0032,0,.10,.0006,.004,'4a4550');ball(.055,.005,.03,.020,.006,.020,'a4262f');onto(f,(0,.009,.01),14)

def fiddle(L,wide,deep,neck,back=0,spike=0.):
    """Bottom of the body at y=0, front to +Z. L is the body."""
    w=wide/2
    q=[(0,.30),(.03,.62),(.09,.86),(.18,1.),(.27,.95),(.36,.72),(.44,.56),(.50,.53),(.57,.58),(.64,.74),(.72,.86),(.80,.88),(.90,.76),(.97,.50),(1.,.20)]
    for z,k,c in ((0,1.,RIB),(deep*.40,1.035,VARNISH),(-deep*.40,1.035,shade(VARNISH,.92))):
        loft([[L*a,0,z,w*b*k,deep*(.42 if z==0 else .17),c] for a,b in q],c=c,n=26,corner=3.2 if z==0 else 2.4,rough=.35)
    top=L+neck;front=deep*.56
    box(0,L*.96,deep*.18,wide*.115,neck+L*.04,deep*.36,'b9824a');box(0,L*.60,front+deep*.06,wide*.125,top-L*.60,deep*.12,DARK)
    box(0,top,deep*.10,wide*.10,L*.17,deep*.42,VARNISH)
    f=len(parts);drum(0,-wide*.07,0,wide*.15,wide*.14,VARNISH);ball(0,0,0,wide*.17,wide*.07,wide*.07,shade(VARNISH,.8));tilted(f,(0,top+L*.20,deep*.02),0,0,90)
    for i in range(4):sd=-1 if i%2 else 1;stem((0,top+L*(.04+.032*i),deep*.12),(sd*wide*.17,top+L*(.045+.032*i),deep*.10),wide*.014,DARK);ball(sd*wide*.18,top+L*(.045+.032*i),deep*.10,wide*.05,wide*.08,wide*.03,DARK)
    # Bridge, tailpiece, strings and the holes.
    by=L*.43;box(0,by,front,wide*.23,wide*.02,deep*.62,'d9b27a')
    f=len(parts);box(0,0,0,wide*.15,L*.29,deep*.16,DARK);tilted(f,(0,L*.05,front+deep*.10),4)
    for i in range(4):
        x=(i-1.5)*wide*.040;stem((x*1.3,L*.33,front+deep*.30),(x*1.5,by+wide*.01,front+deep*.62),wide*.004,'e4dfd2');stem((x*1.5,by+wide*.01,front+deep*.62),(x*.8,top+L*.03,front+deep*.10),wide*.004,'e4dfd2')
    for sd in (-1,1):
        f=len(parts);box(0,-L*.075,0,wide*.020,L*.15,.0012,DARK);ball(sd*wide*.012,L*.080,0,wide*.045,wide*.045,.002,DARK);ball(-sd*wide*.012,-L*.080,0,wide*.045,wide*.045,.002,DARK);tilted(f,(sd*wide*.23,by+L*.01,front+deep*.045),0,0,-sd*9)
def violin(v,s):
    k=1. if v=='Violin' else 1.13;fiddle(.355*k,.208*k,.038*k,.135*k);ball(-.05*k,.012,.030*k,.075*k,.045*k,.014,DARK)
def cello(v,s):
    f=len(parts);fiddle(.755,.440,.125,.300);tilted(f,(0,.28,0));stem((0,0,0),(0,.30,0),.006,SILVER);drum(0,.265,0,.030,.03,DARK)
def string_bow(v,s):
    """y=0 is where the hand holds it. The hair is towards +Z."""
    L=.68 if v=='Violin' else .66
    stem((0,-.045,0),(0,L*.5,-.006),.0042,'7a3f22');stem((0,L*.5,-.006),(0,L,.006),.0036,'7a3f22');box(0,-.030,.010,.010,.045,.020,DARK);ball(0,-.050,0,.010,.016,.010,SILVER)
    box(0,L-.006,.010,.007,.012,.022,'f3ecdc');box(0,-.020,.0195,.008,L+.012,.0014,'f4f0e4')

def ear_trumpet(v,s):
    """y=0 goes in the ear. It is for not hearing with."""
    c=BRASS if v=='Brass' else '7a4a2a';pts=[(0,0,0),(0,.05,.004),(0,.11,.022),(0,.17,.055),(0,.215,.105)];r=(.006,.009,.014,.020)
    ball(0,-.004,0,.016,.018,.016,CREAM)
    for a,b,k in zip(pts,pts[1:],r):stem(a,b,k,c);ball(*b,k*2.1,k*2.1,k*2.1,shade(c,.94))
    f=len(parts);turn([[0,.020],[.03,.026],[.07,.044],[.10,.070],[.108,.074],[.104,.066],[.05,.030]],0,0,0,c,22);tilted(f,(0,.208,.098),58)
    drum(0,.052,.004,.024,.008,GOLD)
def topiary_shears(v,s):
    """Handles at the bottom, blades up. The hands go at x = ±0.09 at y=0."""
    a=17 if s=='Open' else 3
    for sd in (-1,1):
        f=len(parts);stem((sd*.020,-.21,0),(sd*.004,.02,0),.0125,'8a5a34');stem((sd*.021,-.215,0),(sd*.021,-.225,0),.015,DARK)
        k=len(parts);box(0,0,0,.030,.26,.004,'b9c0c4');tilted(k,(-sd*.010,.02,sd*.003),0,0,0);k=len(parts);box(0,.0,0,.006,.25,.0045,'e6eaec');tilted(k,(-sd*.025,.025,sd*.003))
        tilted(f,(0,0,0),0,0,sd*a)
    drum(0,-.004,0,.022,.008,BRASS);parts[-1].extend([.4,0,90])
def garden_can(v,s):
    c={'Green':'4d7a52','Galvanised':'a9b2b5'}[v];turn([[0,.090],[.01,.095],[.20,.088],[.21,.092],[.212,.080]],0,0,0,c,20);drum(0,.190,0,.160,.004,'6f9fb4')
    stem((0,.05,.085),(0,.255,.30),.013,c);f=len(parts);turn([[0,.014],[.03,.040],[.036,.040]],0,0,0,BRASS,14);tilted(f,(0,.250,.292),45)
    pts=[(0,.205+.115*math.sin(math.pi*i/8),-.005-.085*math.cos(math.pi*i/8)) for i in range(9)];[stem(a,b,.009,shade(c,.85)) for a,b in zip(pts,pts[1:])]
def hose_nozzle(v,s):
    """It points along +Z. The hand goes round y=0."""
    f=len(parts);turn([[-.16,.013],[-.05,.013],[-.045,.020],[.03,.022],[.035,.014],[.12,.0095],[.125,.013],[.135,.013],[.136,.006]],0,0,0,BRASS,16);turn([[-.42,.012],[-.16,.012]],0,0,0,'4f7f55',12);tilted(f,(0,0,0),90)
    f=len(parts);stem((0,-.16,0),(0,0,0),.0125,'4f7f55');tilted(f,(0,0,-.41),-35)
def lace_fan(v,s):
    c=CLOTHS[v][0];n=13
    for i in range(n):
        a=(i-(n-1)/2)*(11.5 if s=='Open' else 1.2);f=len(parts);box(0,0,.0009*i-.006,.010,.21,.0012,'e9d8b8');
        if s=='Open':box(0,.085,.0009*i-.006,.046,.125,.0008,c if i%2 else CLOTHS[v][1]);ball(0,.212,.0009*i-.006,.044,.022,.002,CLOTHS[v][1])
        tilted(f,(0,0,0),0,0,-a)
    ball(0,.004,0,.016,.016,.018,GOLD)
def party_cake(v,s):
    """Three layers, jam, and somebody's whole Thursday. It does not like to be run with."""
    turn([[0,.07],[.01,.075],[.03,.025],[.075,.020],[.085,.12],[.10,.165],[.106,.165],[.100,.05]],0,0,0,CHINA,24);y=.106
    c,j,t={'Victoria sponge':('e2ad5f','b8293c','f7ecd4'),'Chocolate':('5a3424','e9d3b0','6d4030'),'Coffee and walnut':('b98a56','f0dfc0','e0c49a')}[v]
    for i in range(3):drum(0,y,0,.27,.045,c);y+=.045;drum(0,y,0,.275,.010,j if i<2 else t);y+=.010
    for i in range(10):
        a=math.tau*i/10;x,z=.105*math.sin(a),.105*math.cos(a);ball(x,y+.010,z,.040,.026,.040,'fff8ea');ball(x,y+.028,z,.022,.022,.022,'c9303f' if v!='Coffee and walnut' else '7a4f2c')
    if s=='Cut':
        k=len(parts);box(0,-.012,.075,.115,.19,.13,'fffaf0');tilted(k,(0,.112,0),0,0,0);parts.pop()
        # A slice short. It was like that when it got here.
        for q in (-1,1):f=len(parts);box(0,0,.066,.006,.150,.132,shade(c,1.18));onto(f,(0,.107,0),q*17)

# ------------------------------------------------------------------ off somebody
def mayoral_chain(v,s):
    """Laid out as it lies when somebody has just had it taken off them."""
    c,e={'The mayor’s':('e3ae3a','a8283a'),'The next town’s':('d4dae0','2f5ea8')}[v];n=26
    for i in range(n):
        a=math.tau*(i+.5)/n;x,z=.135*math.sin(a),.035-.150*math.cos(a);f=len(parts)
        if i%2:box(0,0,0,.030,.009,.026,c);ball(0,.010,0,.019,.008,.016,e)
        else:ball(-.008,.005,0,.018,.010,.020,c);ball(.008,.005,0,.018,.010,.020,c)
        onto(f,(x,0,z),-math.degrees(a)+0)
    f=len(parts);drum(0,0,0,.112,.012,c);drum(0,.012,0,.080,.004,e)
    for i in range(12):a=math.tau*i/12;ball(.056*math.sin(a),.007,.056*math.cos(a),.018,.014,.018,c)
    ball(0,.018,-.003,.046,.007,.016,c);ball(-.024,.018,-.003,.012,.006,.024,c)
    for q in (-1,0,1):box(q*.012,.014,.020,.005,.006,.018,c)
    for q in range(5):ball((q-2)*.014,.008,-.066-.003*(2-abs(q-2)),.011,.010,.024,c)
    onto(f,(0,0,.245))
def fox_fur(v,s):
    """It still has its face, and has not forgiven anybody."""
    c,p={'Red fox':('b5652f','f3e6d0'),'Silver fox':('6d7178','e6e8ea')}[v];n=15
    for i in range(n):
        a=-2.35+4.7*i/(n-1);x,z=.150*math.sin(a),-.135*math.cos(a);f=len(parts);ball(0,.034,0,.074,.064+.010*(i%2),.072,shade(c,1-.07*(i%3)));onto(f,(x,0,z),-math.degrees(a))
    for i in range(7):u=i/6;ball(-.110-.045*math.sin(u*2.2),.030,.115+.165*u,.052+.034*math.sin(math.pi*min(1,u*1.15)),.052,.060,shade(c,1-.05*(i%2)) if u<.70 else p)
    f=len(parts);ball(0,.036,0,.070,.060,.074,c);ball(0,.028,.048,.034,.028,.062,shade(c,1.06));ball(0,.019,.044,.030,.018,.056,p);ball(0,.032,.080,.014,.012,.012,'1d1816')
    for q in (-1,1):ball(q*.022,.070,-.008,.022,.040,.012,shade(c,.6));ball(q*.017,.048,.026,.013,.013,.011,'f3b63a');ball(q*.018,.049,.031,.004,.009,.004,'120e0c');ball(q*.040,.012,.034,.022,.022,.080,shade(c,.5))
    onto(f,(.115,0,.135),-14)
def rosette(v,s):
    c,t={'First':('b3283c','1'),'Second':('2f5ea8','2'),'Highly commended':('d9a83a','')}[v];f=len(parts)
    for i in range(14):a=math.tau*i/14;ball(.032*math.sin(a),.032*math.cos(a),0,.022,.022,.008,c if i%2 else shade(c,1.14))
    f2=len(parts);drum(0,-.004,0,.050,.010,CREAM);drum(0,.0062,0,.030,.002,c);tilted(f2,(0,0,.003),90)
    if t=='1':box(0,-.008,.0095,.003,.016,.001,CREAM)
    elif t:box(-.004,-.008,.0095,.003,.016,.001,CREAM);box(.004,-.008,.0095,.003,.016,.001,CREAM)
    for q in (-1,1):k=len(parts);box(0,-.095,-.004,.020,.085,.002,c);tilted(k,(0,0,0),0,0,q*11)
    tilted(f,(0,.006,0),-90)
def false_moustache(v,s):
    c={'Colonel':'d8d2c6','Auburn':'8a4524','Black':'26232a'}[v]
    for q in (-1,1):
        for i in range(8):u=i/7;ball(q*(.006+.056*u),.006,.012*math.sin(u*math.pi)-.020*u*u,.026*(1-.6*u),.012,.020*(1-.5*u),shade(c,1-.07*(i%2)))

# ------------------------------------------------------------------ things to do it at
def gilt_chair(x,z,yaw=0):
    f=len(parts)
    for a in (-1,1):
        stem((a*.19,0,.19),(a*.18,.44,.17),.014,GOLD);stem((a*.17,.90,-.23),(a*.185,.0,-.20),.014,GOLD)
        stem((a*.185,.20,.18),(a*.18,.20,-.20),.009,GOLD)
    stem((-.18,.20,.18),(.18,.20,.18),.009,GOLD);box(0,.42,-.01,.42,.035,.42,GOLD);part(0,.445,-.01,.38,.045,.38,'9c2f3c','padded')
    for y in (.62,.76,.90):stem((-.175,y,-.215),(.175,y,-.215),.010,GOLD)
    for i in range(4):x_=(i-1.5)*.085;stem((x_,.62,-.215),(x_,.90,-.222),.007,GOLD)
    onto(f,(x,0,z),yaw)
def quartet_seat(v,s):
    """A gilt chair, a stand, and a piece of music everybody knows and nobody can name."""
    gilt_chair(0,-.14);z=.72 if v=='Cello' else .62;x=-.30 if v=='Cello' else .0
    for i in range(3):a=math.tau*i/3+.5;stem((x,.22,z),(x+.20*math.sin(a),.0,z+.20*math.cos(a)),.007,IRON)
    stem((x,.16,z),(x,.90,z),.008,IRON);f=len(parts);box(0,0,0,.42,.27,.012,IRON);box(0,0,-.025,.42,.012,.05,IRON)
    for q in (-1,1):
        k=len(parts);box(0,.012,-.0085,.195,.245,.003,'f8f3e4')
        for j in range(6):
            for n in range(2):box(0,.040+.036*j+.006*n,-.0102,.165,.0012,.001,'6a6670')
            for n in range(5):ball(-.065+.032*n,.043+.036*j+.004*((n*j)%3-1),-.0108,.007,.005,.001,'33303a')
        onto(k,(q*.100,0,0))
    tilted(f,(x,.86,z),14)
def speech_stand(v,s):
    """For saying a few words from. It has never been a few."""
    box(0,0,-.30,1.5,.16,1.15,TEAK);box(0,.16,-.30,1.42,.012,1.07,'a8323c')
    c={'Cream':'f1ecdf','Walnut':'6d4630'}[v];g=GOLD
    box(0,.172,.0,.52,.90,.34,c);box(0,.172,.0,.60,.07,.42,shade(c,.9));box(0,1.05,.0,.60,.05,.42,shade(c,.9))
    f=len(parts);box(0,0,0,.56,.030,.40,c);box(0,.03,-.19,.56,.025,.02,g);box(-.02,.031,-.02,.30,.004,.21,'fffaf0');box(-.02,.0355,-.02,.24,.001,.15,'d6d2c8');tilted(f,(0,1.10,-.01),20)
    ball(0,.68,.175,.24,.24,.03,g);ball(0,.68,.186,.18,.18,.02,'a8323c');ball(0,.68,.196,.12,.040,.012,g)
    for i in range(7):t=(i-3)/3;ball(t*.25,.40-.07*(1-t*t),.178,.085,.055,.02,('d3657d','f4e4d8','7f9c62')[i%3])
    stem((.20,1.12,-.02),(.17,1.30,-.10),.006,IRON);ball(.165,1.315,-.112,.036,.050,.036,'3a3d44')
def show_table(v,s):
    """Judged at noon, disputed from five past."""
    W,D,H=2.4,.80,.80
    for x in (-1.14,1.14):
        for z in (-.34,.34):leg(x,z,H-.03)
    cloth(W,D,H,{'Roses':SAGE,'Sweet peas':IVORY,'Marrows':'8fa9b8'}[v])
    n=6 if v!='Marrows' else 4
    for i in range(n):
        x=(i-(n-1)/2)*2.12/n;z=-.08
        box(x+.02,H,.27,.10,.001,.07,'fffaf0');k=len(parts);box(0,0,0,.10,.07,.003,'fffaf0');box(0,.045,.002,.07,.004,.001,'8a8690');box(0,.030,.002,.05,.003,.001,'8a8690');tilted(k,(x,H,.25),-18)
        if v=='Marrows':
            L=.36+.10*((i*3)%4)/3;k=len(parts);loft([[-L/2,0,0,.01,.01],[-L/2+.03,0,0,.05,.05],[-.02,0,0,.085,.080],[L/2-.05,0,0,.070,.066],[L/2,0,0,.02,.02]],c=('5f8a45','7a9a4a','4f7a3f','8aa656')[i],n=28,rough=.4,wave=[.045,7]);stem((0,L/2,0),(.01,L/2+.05,0),.012,'8a7a4a')
            tilted(k,(x,H+.085,z),90,20*(i%2)-10,0);drum(x,H,z,.12,.02,'d9c38a')
        else:
            turn([[0,.030],[.01,.040],[.10,.036],[.15,.022],[.17,.026]],x,H,z,'cfe0dc',14)
            if v=='Roses':
                c=('c8283c','f3e6d0','e88aa0','f0b84a','a84a78','f7f2ea')[i]
                for j in range(3):a=math.tau*j/3+i;q=(x+.05*math.sin(a),H+.30+.05*(j%2),z+.05*math.cos(a));stem((x,H+.12,z),q,.004,'5f7f4c');rose(*q,.040,c,20*math.cos(a),0,-20*math.sin(a))
            else:
                for j in range(9):a=math.tau*j/9+i;r=.03+.045*(j%3)/2;q=(x+r*math.sin(a),H+.24+.045*(j%4),z+r*math.cos(a));stem((x,H+.12,z),q,.0025,'7f9c62');c=('a77fc0','e58fb0','f3ecf5','7a5fa8')[(i+j)%4];ball(*q,.045,.034,.022,c);ball(q[0],q[1]+.012,q[2]-.004,.034,.038,.012,shade(c,1.08))
    if s=='Judged':
        for i,vv in ((1,'First'),(3,'Second')):
            x=(i-(n-1)/2)*2.12/n;k=len(parts);rosette(vv,'');tilted(k,(x+.09,H+.10,.27),72)
    for i in range(3):
        a=(i-1)*.95;ball(a,.56-.02,.425,.16,.10,.03,GOLD);[ball(a+(j-2)*.075,.60-.03*(1-((j-2)/2)**2),.43,.075,.045,.018,GOLD) for j in range(5)]

if __name__=='__main__':
    T='outdoor garden party country posh ';P='props/personal';C='props/clothing';M='props/music'
    C4=tuple(CLOTHS);G0=[0,0,0,0,0,0]
    asset('lace_parasol','Parasol',P,T+'umbrella shade sun accessory valuable',lace_parasol,variants=C4,states=('Open','Closed'),grip=G0)
    asset('umbrella','Umbrella','props/personal','rain weather umbrella outdoor accessory',umbrella,variants=('Black','Navy and white','Racing green','Borrowed from the hotel'),states=('Open','Closed'),grip=G0)
    asset('lace_fan','Lace fan',P,T+'fan hot accessory valuable',lace_fan,variants=C4,states=('Open','Shut'),grip=G0)
    asset('croquet_mallet','Croquet mallet','props/sports',T+'croquet game sport',croquet_mallet,variants=tuple(COLOURS),grip=G0)
    asset('croquet_ball','Croquet ball','props/sports',T+'croquet game sport ball',croquet_ball,variants=tuple(COLOURS),grip=G0)
    asset('champagne_flute','Glass of champagne','props/bar',T+'drink drinks alcohol champagne glass bubbles',champagne_flute,states=('Full','Half','Empty'),grip=[0,.075,0,0,0,0])
    asset('teacup','Cup of tea','props/dining',T+'drink drinks tea cup saucer china',teacup,variants=('Roses','Violets','Forget-me-nots'),states=('Full','Empty'),grip=[0,.01,0,0,0,0])
    asset('silver_tray','Silver tray','props/bar',T+'tray butler waiter silver valuable serving',silver_tray,variants=('Empty','Champagne','Canapés','Tea','A letter'),grip=[0,-.01,0,0,0,0])
    asset('party_cake','Cake on a stand','props/food',T+'food cake sweet tea victoria sponge',party_cake,variants=('Victoria sponge','Chocolate','Coffee and walnut'),states=('Whole','Cut'))
    asset('violin','Violin',M,T+'music fiddle strings quartet instrument valuable',violin,variants=('Violin','Viola'))
    asset('cello','Cello',M,T+'music strings quartet instrument valuable',cello)
    asset('string_bow','Bow for a violin',M,T+'music fiddle strings quartet bow',string_bow,variants=('Violin','Cello'),grip=G0)
    asset('ear_trumpet','Ear trumpet',P,T+'hearing horn brass antique valuable',ear_trumpet,variants=('Brass','Tortoiseshell'),grip=[0,.09,.01,0,0,0])
    asset('topiary_shears','Garden shears','props/tools',T+'gardener shears clippers hedge tools',topiary_shears,states=('Open','Shut'))
    asset('garden_can','Watering can','props/tools',T+'gardener watering can water flowers tools',garden_can,variants=('Green','Galvanised'),grip=[0,.32,0,0,0,0])
    asset('hose_nozzle','End of a hose','props/tools',T+'gardener hose water nozzle tools',hose_nozzle,grip=G0)
    asset('mayoral_chain','Mayor’s chain',C,T+'mayor chain gold jewellery accessory valuable',mayoral_chain,variants=('The mayor’s','The next town’s'))
    asset('fox_fur','Fox fur',C,T+'fur stole clothing accessory valuable',fox_fur,variants=('Red fox','Silver fox'))
    asset('rosette','Rosette',C,T+'prize show ribbon winner accessory',rosette,variants=('First','Second','Highly commended'))
    asset('false_moustache','Moustache',C,T+'moustache whiskers disguise accessory',false_moustache,variants=('Colonel','Auburn','Black'))
    E='equipment/garden_party'
    asset('quartet_seat','Seat in a string quartet',E,T+'music chair stand violin viola cello quartet band',quartet_seat,variants=('Violin','Second violin','Viola','Cello'),climb='rough',walk_boxes=[[0,-.14,.46,.46,.92],[0,.64,.44,.22,1.12]])
    asset('speech_stand','Stand for a speech',E,T+'speech lectern microphone mayor stage talk',speech_stand,variants=('Cream','Walnut'),climb='rough',walk_boxes=[[0,0,.60,.42,1.16]])
    asset('show_table','Table for the flower show',E,T+'flower show judge roses prize marrow table hide',show_table,variants=('Roses','Sweet peas','Marrows'),states=('Before the judging','Judged'),climb='rough',walk_boxes=[[0,0,2.4,.8,.80]])
