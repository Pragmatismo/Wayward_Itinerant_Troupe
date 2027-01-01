"""Hats for a garden party and a shopping centre, off the head, for clothing.py. They match
character_editor/partywear.gd and mallwear.gd.
y=0 is where the hat sits on somebody, and +Z is the front."""
import math
from kit_recipe import part,parts,place,stem,turned

HATS={'Hat with roses':('f0d9c4','8a5a4a'),'Hat with ostrich feathers':('2b2f45','f4ead6'),'Harvest festival hat':('e8cf96','4d6b3c'),'The dish':('f2e9dc','1f2230'),'Hat with butterflies':('b9cfe0','5c6fa8'),
      'Pink fascinator':('e46f93','8c2f52'),'Net and quill':('23222b','b3343f'),'Modern fascinator':('9bc53d','e55934'),'The pheasant':('8a5a34','2f6b5a'),'Bowler hat':('25252b','3a3a42'),'Riding hat':('1f1e24','3a3842'),
      'Sun visor':('f2c230','b8891f'),'Sweatband':('f6f3ea','d8342c'),'Chicken’s head':('f7cf3a','f08a2a'),'Security cap':('26304a','15171e')}
INNER='4b3b33'
def shade(c,k):return '%02x%02x%02x'%tuple(max(0,min(255,int(int(c[i:i+2],16)*k))) for i in (0,2,4))
def ball(x,y,z,w,h,d,c,yaw=0):part(x,y-h/2,z,w,h,d,c,'ball',yaw)
def rose(x,y,z,r,c,mid=None):
    out=math.atan2(x,z);f=len(parts)
    for i in range(5):a=math.tau*i/5;ball(r*.62*math.sin(a),0,r*.62*math.cos(a),r*1.05,r*.70,r*1.05,shade(c,1-.06*(i%2)))
    ball(0,r*.2,0,r*.95,r*.9,r*.95,mid or shade(c,.86));place(f,(x,y,z),turned(24,math.degrees(out),0))
def blade(a,b,wide,c):
    """A leaf or a feather, from one place to another."""
    d=[q-p for p,q in zip(a,b)];L=math.hypot(*d);f=len(parts);part(0,0,0,wide,L,.006,c,'leaf')
    place(f,a,turned(math.degrees(math.acos(max(-1,min(1,d[1]/L)))),math.degrees(math.atan2(d[0],d[2])),0))
def plume(at,way,bend,wide,c,tip,n=7):
    p=at
    for i in range(1,n+1):
        u=i/n;q=tuple(at[k]+way[k]*u+bend[k]*u*u for k in range(3));w=wide*(.5+.9*math.sin(math.pi*min(1,u*.7+.12)))*(1 if i<n else .7)
        blade(tuple(p[k]-(q[k]-p[k])*.35 for k in range(3)),q,w*2,tip if u>.8 else c);p=q
def bow(x,y,z,s,c,yaw=0,tails=1):
    f=len(parts)
    for q in (-1,1):
        k=len(parts);ball(0,0,0,s*.95,s*.62,s*.42,c);place(k,(q*s*.52,s*.10,0),turned(0,0,q*16))
        if tails:k=len(parts);part(0,-s*1.35*tails,0,s*.30,s*1.35*tails,.006,shade(c,.94));place(k,(q*s*.16,0,0),turned(0,0,q*12))
    ball(0,s*.03,s*.08,s*.30,s*.36,s*.30,shade(c,.9));place(f,(x,y,z),turned(0,yaw,0))
def brim(loft,R,high,a,b,edge=None,droop=.018):
    loft([[.004,0,0,.096,.106,INNER],[.0,0,0,.110,.116,shade(a,.9)],[-droop,0,0,R*.97,R*1.01,shade(a,.9)],[-droop+.002,0,0,R,R*1.04,edge or a],[-droop+.007,0,0,R*.98,R*1.02,a],[.010,0,0,.112,.120,a],[.011,0,0,.114,.123,b],[.036,0,0,.113,.122,b],[.037,0,0,.110,.119,a],[high*.82,0,0,.098,.106,a],[high,0,0,.074,.080,a],[high+.004,0,0,.001,.001,a]],wave=[.030,3],exact=True,rough=.9)

def make(v,loft):
    a,b=HATS[v]
    if v=='Hat with roses':
        brim(loft,.315,.095,a,b)
        for i in range(13):t=-1.15+i*.36;r=.150+.030*(i%2);rose(r*math.sin(t),.024+.022*(i%3),r*math.cos(t),.034+.008*(i%3),('d9607a','eb9db0','f6e3da')[i%3])
        for i in range(9):t=-1.3+i*.52;blade((.17*math.sin(t),.022,.17*math.cos(t)),(.25*math.sin(t+.12),.026,.25*math.cos(t+.12)),.050,'5f7f4c')
    elif v=='Hat with ostrich feathers':
        brim(loft,.300,.110,a,'b83a5c','f4ead6',.010)
        for i,t in enumerate((-.5,.05,.6,-1.0,1.1)):plume((.105,.050,.03),(.05*math.sin(t)-.03,.20-.018*i,.10*math.cos(t)*(1 if i<3 else -1)),(-.20-.03*i,-.09-.02*i,-.20 if i<3 else .05),.056,(shade(a,1.6),b,'dc94a6','f8f1e2',a)[i],'fff8ee')
        ball(.118,.042,.03,.032,.060,.050,'e3b84f');ball(.128,.042,.03,.020,.036,.030,'a9cfe8')
    elif v=='Harvest festival hat':
        brim(loft,.300,.080,a,b)
        for x,y,z,r,c in ((0,.105,.03,.040,'d3453b'),(.075,.095,.01,.038,'e8a13a'),(-.075,.098,.02,.037,'8fae3c'),(.03,.092,-.07,.038,'c23a3a'),(-.045,.095,-.06,.036,'e7b741'),(0,.155,-.015,.036,'e8a13a'),(.12,.040,.06,.034,'d3453b'),(-.125,.040,.05,.034,'d3453b')):ball(x,y,z,2*r,1.9*r,2*r,c)
        ball(-.01,.215,-.015,.068,.104,.068,'d39a34')
        for i in range(9):t=math.tau*i/9*2.1;blade((-.01,.255,-.015),(-.01+.034*math.sin(t),.32-.004*i,-.015+.034*math.cos(t)),.018,'5f8a45')
        for s in (-1,1):
            for i in range(11):ball(s*(.150+.010*(i%3)),.050-.010*(i//3),.02-.012*i+.010*(i%2),.029,.029,.029,'6d3b6b' if s>0 else '9db64a')
        for i in range(6):t=.2+i*1.02;blade((.14*math.sin(t),.022,.14*math.cos(t)),(.225*math.sin(t),.018,.225*math.cos(t)),.058,'6a8f4b')
    elif v=='The dish':
        f=len(parts);brim(loft,.290,.050,a,b,b,-.02)
        bow(.03,.075,.02,.150,b,0,0)
        for i in range(9):t=math.tau*i/9;ball(.25*math.sin(t),.030,.26*math.cos(t),.022,.022,.022,'e8dcc8')
    elif v=='Hat with butterflies':
        brim(loft,.305,.090,a,b,'f0e6d2',.022);bow(-.02,.030,-.128,.080,b,180,1.5)
        for i in range(9):
            t=math.tau*i/9+.3;q=((.16+.02*(i%2))*math.sin(t),.10+.045*((i*2)%3),.18*math.cos(t));stem((.12*math.sin(t),.03,.12*math.cos(t)),q,.0016,'4b4a52');c=('f0a83c','5a8fc9','e06a7d','f4ead0')[i%4];f=len(parts)
            for s in (-1,1):k=len(parts);ball(s*.021,0,0,.042,.006,.052,c);place(k,(0,0,0),turned(0,0,s*28))
            ball(0,0,0,.007,.007,.034,'3a3038');place(f,q,turned(0,math.degrees(t*1.7),0))
    elif v=='Sun visor':
        loft([[.0,0,0,.110,.118,b],[-.004,0,0,.114,.122,a],[.0,0,0,.116,.124,a],[.040,0,0,.113,.121,a],[.043,0,0,.110,.118,'d8342c'],[.040,0,0,.106,.114,INNER],[.0,0,0,.106,.114,INNER]],exact=True,rough=.6)
        k=len(parts);ball(0,0,0,.216,.010,.150,a);place(k,(0,.0,.150),turned(9));ball(0,.020,.123,.060,.028,.010,'d8342c')
    elif v=='Sweatband':
        loft([[.0,0,0,.108,.116,b],[.005,0,0,.116,.124,a],[.016,0,0,.118,.126,a],[.0161,0,0,.1182,.1262,b],[.028,0,0,.1182,.1262,b],[.0281,0,0,.118,.126,a],[.041,0,0,.115,.123,a],[.045,0,0,.107,.115,b],[.040,0,0,.103,.111,a],[.004,0,0,.103,.111,a]],exact=True,rough=.95)
    elif v=='Security cap':
        loft([[.0,0,0,.112,.123,b],[.044,0,0,.114,.125,b],[.045,0,0,.113,.124,'c9ced6'],[.049,0,0,.113,.124,'c9ced6'],[.066,0,.002,.133,.143,a],[.086,0,.004,.151,.162,a],[.094,0,.004,.151,.162,a],[.116,0,0,.106,.115,a],[.130,0,0,.046,.050,a],[.133,0,0,.001,.001,a]],exact=True,rough=.8)
        k=len(parts);ball(0,0,0,.200,.012,.120,b,0);place(k,(0,.002,.140),turned(20));ball(0,.046,.126,.040,.044,.014,'c9ced6');ball(0,.046,.133,.018,.020,.008,'2c3f7a')
    elif v=='Chicken’s head':
        # It is looking at you wherever you put it.
        loft([[.0,0,0,.150,.150,b],[.001,0,0,.165,.165,a],[.05,0,0,.190,.190,a],[.12,0,0,.210,.208,a],[.20,0,0,.214,.212,a],[.28,0,0,.204,.202,a],[.35,0,0,.168,.166,a],[.395,0,0,.108,.106,a],[.415,0,0,.036,.036,a],[.418,0,0,.001,.001,a]],exact=True,rough=.95)
        for i in range(5):ball(0,.418-.011*abs(i-1.7)**2,.092-.050*i,.044,.080-.008*abs(i-1.7),.064,'d8342c')
        k=len(parts);part(0,0,0,.140,.150,.072,b,'cone');place(k,(0,.160,.192),turned(98));k=len(parts);part(0,0,0,.110,.090,.042,shade(b,.88),'cone');place(k,(0,.112,.186),turned(102))
        for q in (-1,1):ball(q*.082,.262,.176,.096,.120,.052,'fbf8ef',q*24);ball(q*.072,.256,.198,.042,.058,.020,'17161a',q*24);ball(q*.074,.272,.208,.014,.018,.008,'fbf8ef');ball(q*.026,.064,.190,.036,.076,.028,'d8342c')
    elif v=='Riding hat':
        loft([[.004,0,0,.096,.106,INNER],[.0,0,0,.110,.120,b],[.006,0,0,.1165,.1275,a],[.030,0,0,.1185,.1290,a],[.065,0,0,.1165,.1260,a],[.098,0,0,.104,.113,a],[.124,0,0,.079,.086,a],[.140,0,0,.043,.047,a],[.145,0,0,.001,.001,a]],exact=True,rough=.95)
        k=len(parts);ball(0,0,0,.190,.016,.110,a);place(k,(0,.008,.128),turned(8));ball(0,.147,0,.022,.012,.022,b)
        for i in range(8):t=i*math.tau/8+.39;[stem((r*math.sin(t),y,r*1.085*math.cos(t)),(s*math.sin(t),z,s*1.085*math.cos(t)),.0014,b) for (r,y),(s,z) in zip(((.1170,.008),(.1192,.032),(.1170,.066),(.1045,.099)),((.1192,.032),(.1170,.066),(.1045,.099),(.0795,.125)))] if i%2 else None
        for q in (-1,1):ball(q*.020,.012,-.131,.040,.020,.014,'2b2a33');k=len(parts);part(0,-.052,0,.014,.054,.004,'2b2a33');place(k,(q*.010,.010,-.132),turned(6,0,q*10))
    elif v=='Bowler hat':
        loft([[.004,0,0,.096,.106,INNER],[.0,0,0,.110,.118,a],[.002,0,0,.150,.160,a],[.008,0,0,.155,.166,b],[.014,0,0,.152,.163,a],[.010,0,0,.113,.123,a],[.011,0,0,.1135,.1235,b],[.034,0,0,.1125,.1225,b],[.035,0,0,.111,.121,a],[.075,0,0,.109,.119,a],[.103,0,0,.097,.106,a],[.126,0,0,.070,.077,a],[.136,0,0,.036,.040,a],[.138,0,0,.001,.001,a]],wave=[.020,2],exact=True,rough=.85)
    else:
        loft([[.0,0,0,.052,.052,a],[.006,0,0,.056,.056,a],[.012,0,0,.040,.040,a],[.016,0,0,.001,.001,a]],exact=True,rough=.85)
        if v=='Pink fascinator':
            for i in range(8):t=-1.2+i*.33;plume((0,.010,0),(.05*math.sin(t),.13+.015*(i%3),.08*math.cos(t)),(.10*math.sin(t),-.02,-.10+.05*(i%2)),.022,('e46f93','ee9bb1','f7c6cf')[i%3],b,5)
            rose(0,.022,0,.036,'f7c6cf',b)
        elif v=='Net and quill':
            for i in range(9):stem(((i-4)*.011,.008,.04),((i-4)*.022,-.004,.125-.006*abs(i-4)),.0012,a)
            for k in range(3):
                for i in range(8):stem(((i-4)*(.014+.003*k),.004-.003*k,.062+.022*k),((i-3)*(.014+.003*k),.004-.003*k,.062+.022*k),.0012,a)
            plume((0,.010,0),(.20,.17,-.10),(.06,.10,-.20),.016,a,'f0e6d6',8);rose(0,.018,0,.034,b)
        elif v=='Modern fascinator':
            for i in range(5):
                f=len(parts);c=(a,b,'fde74c')[i%3];pts=[(.070*math.sin(math.tau*k/12),0,.095*math.cos(math.tau*k/12)) for k in range(13)]
                for p,q in zip(pts,pts[1:]):stem(p,q,.0052,c)
                place(f,(0,.060,0),turned(0,40*i,28+7*i))
            for i in range(5):ball(.05*math.sin(i*2.4),.05+.02*i,.05*math.cos(i*2.4),.032,.032,.032,'fde74c')
        else:
            ball(0,.040,0,.060,.060,.124,a);ball(0,.080,.050,.026,.060,.026,b);ball(0,.112,.062,.034,.034,.040,b);ball(0,.109,.086,.010,.008,.020,'e2c56a')
            for s in (-1,1):ball(s*.013,.116,.068,.016,.018,.016,'b3343f');ball(s*.019,.117,.071,.005,.006,.006,'191512');blade((s*.022,.052,.03),(s*.070,.085,-.055),.050,shade(a,.82))
            for i in range(5):plume((0,.046,-.05),(.05*(i-2),.07,-.16),(.03*(i-2),-.02,-.14),.010,shade(a,.9),b,5)
