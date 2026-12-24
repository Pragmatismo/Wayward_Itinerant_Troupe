"""Original mud baths and mud props for Wayward and forks. Metres, head end towards -Z.

One tub, three finishes. The 600 mm rim, 500 mm mud line, rinse grate, stool and
table positions are repeated in mud_bath.caj, so change them together.
"""
import math
from kit_recipe import asset,part,parts,place,stem,thumbnail,turned
TAU=math.tau
STEEL,COPPER,DARK,WHITE,GOLD='a3aba8','b8733f','2f2b28','f2efe6','cba667'
CZ=.23                       # middle of the tub
RIM,MUD=.60,.50
FINISH={'Volcanic stone':dict(mud='77736a',outer='4b4947',low='3b3a39',rim='8d877c',inner='5f5b55',pad='4f6f66',wood='9a7048'),
        'Cedar tub':dict(mud='5c4333',outer='a86b3e',low='8a5530',rim='c08a55',inner='7d5030',pad='e7dcc3',wood='b88450'),
        'Terracotta tile':dict(mud='ac7650',outer='c4714a',low='a65a3a',rim='ead9b8',inner='b5694a',pad='2f7f86',wood='8f6340')}

def loft(rows,x=0,y=0,z=0,rough=.6,yaw=0,tilt=0,pitch=0,**k):
    parts.append(['loft',rows[0][5],x,y,z,1,1,1,yaw,rough,tilt,pitch,dict(rows=[[*[round(v,4) for v in r[:5]],r[5]] for r in rows],exact=True,**k)])
def soft(x,y,z,w,h,d,c,yaw=0,rough=.75,tilt=0,pitch=0):
    part(x,y,z,w,h,d,c,'padded',yaw);parts[-1]+=[rough,tilt,pitch]
def disc(x,y,z,d,h,c):part(x,y,z,d,h,d,c,'round')
def ball(x,y,z,d,c):part(x,y-d/2,z,d,d,d,c,'ball')
def outline(a,w,d,corner=3.4):
    c,s=math.cos(a),math.sin(a);p=2/corner
    return math.copysign(abs(c)**p,c)*w,math.copysign(abs(s)**p,s)*d+CZ
def around(n,w,d):
    """Evenly spaced places on the tub's outline: x, z, yaw, spacing."""
    pts=[outline(TAU*i/720,w,d) for i in range(721)];run=[0]
    for p,q in zip(pts,pts[1:]):run.append(run[-1]+math.dist(p,q))
    out=[];k=0
    for i in range(n):
        t=run[-1]*(i+.5)/n
        while run[k+1]<t:k+=1
        p,q=pts[k],pts[k+1];u=(t-run[k])/max(1e-9,run[k+1]-run[k]);dx,dz=q[0]-p[0],q[1]-p[1]
        out.append((p[0]+dx*u,p[1]+dz*u,math.degrees(math.atan2(-dz,dx)),run[-1]/n))
    return out

def shell(f):
    o,l,r,i=f['outer'],f['low'],f['rim'],f['inner']
    loft([[0,0,CZ,.505,.875,l],[.05,0,CZ,.530,.900,l],[.10,0,CZ,.548,.918,o],[.30,0,CZ,.560,.930,o],[.50,0,CZ,.558,.928,o],[.515,0,CZ,.558,.928,o],
          [.52,0,CZ,.585,.955,r],[.575,0,CZ,.592,.962,r],[RIM,0,CZ,.578,.948,r],[RIM,0,CZ+.005,.470,.835,r],[.585,0,CZ+.01,.452,.812,r],[.55,0,CZ+.012,.446,.803,i],
          [.30,0,CZ+.05,.415,.735,i],[.14,0,CZ+.09,.350,.620,i],[.12,0,CZ+.10,.300,.560,i],[.12,0,CZ+.10,.002,.002,i]],rough=.55,n=72,corner=3.4)

def dress(v,f):
    if v=='Volcanic stone':
        # Rough basalt blocks in three courses, with a few warm lava seams.
        shades=('4b4947','565350','42403f','5e5a55')
        for row,(y,h,n) in enumerate(((.03,.15,19),(.185,.155,17),(.345,.165,18))):
            for k,(x,z,yaw,w) in enumerate(around(n,.565,.935)):
                j=(k*7+row*5)%4;soft(x,y,z,w*(.985-.02*(j%2)),h*(.97-.015*j),.075+.012*j,shades[(k*3+row)%4],yaw,.95)
        for k,(x,z,yaw,w) in enumerate(around(9,.606,.976)):
            if k%2==0:part(x,.337,z,w*.42,.010,.012,'e8742c','bulb',yaw)
        for x,z,s,c in ((.66,1.02,.30,'565350'),(.53,1.24,.22,'42403f'),(.80,.84,.18,'5e5a55')):
            loft([[0,0,0,s*.42,s*.36,c],[s*.25,0,0,s*.52,s*.45,c],[s*.52,.01,0,s*.40,s*.36,c],[s*.66,.015,0,s*.18,s*.16,c],[s*.68,.015,0,.002,.002,c]],x,0,z,.95,yaw=x*200,n=14,wave=[.05,4])
        for k in range(7):
            a=k*2.4;soft(.67+.05*math.cos(a),.19,1.02+.05*math.sin(a),.018,.13+.02*(k%3),.05,('5f8a4c','47703f')[k%2],k*51,.8,18*math.cos(a),18*math.sin(a))
    elif v=='Cedar tub':
        tones=('a86b3e','b57747','9c6137','ad7143')
        for k,(x,z,yaw,w) in enumerate(around(46,.566,.936)):soft(x,.015,z,w*.95,.50,.036,tones[(k*5)%4],yaw,.7)
        for y in (.10,.40):
            pts=around(60,.590,.960)
            for x,z,yaw,w in pts:part(x,y,z,w*1.06,.034,.007,COPPER,'box',yaw);parts[-1]+=[.35]
            for k in (7,8,37,38):x,z,yaw,w=pts[k];ball(x,y+.024,z,.020,'d99a63')
    else:
        # Fired panels with a sea-coloured mosaic band.
        for k,(x,z,yaw,w) in enumerate(around(22,.563,.933)):
            soft(x,.02,z,w*.95,.23,.034,('c4714a','bb6843','cc7a52')[k%3],yaw,.8);soft(x,.40,z,w*.95,.105,.034,('bb6843','cc7a52','c4714a')[k%3],yaw,.8)
        for row in range(3):
            for k,(x,z,yaw,w) in enumerate(around(66,.571,.941)):part(x,.264+row*.044,z,w*.86,.038,.022,('2f7f86','ead9b8','4aa3a2','e0a13c','2f7f86','8cc4bd')[(k+row*2)%6],'padded',yaw);parts[-1]+=[.35]

def rinse(f):
    """Slatted grate, copper column and rose. The guest stands on the grate to get in and to rinse."""
    x,z=-.98,.15
    part(x,0,z,.70,.012,.78,DARK)
    for k in range(9):soft(x,.012,z-.344+k*.086,.68,.022,.068,f['wood'],0,.65)
    for a in (-1,1):soft(x+a*.345,.0,z,.025,.036,.80,f['wood'],0,.65)
    px,pz=-1.12,.665
    disc(px,0,pz,.13,.018,COPPER);stem((px,0,pz),(px,2.18,pz),.017,COPPER)
    for y in (.95,1.13):ball(px,y+.02,pz,.052,GOLD)
    stem((px+.07,.95,pz-.02),(px+.125,.95,pz-.03),.007,GOLD);stem((px+.07,1.13,pz-.02),(px+.125,1.13,pz-.03),.007,GOLD)
    disc(px,.93,pz-.045,.050,.022,GOLD)
    pts=[(px+(x-px)*u,2.18+.07*math.sin(math.pi*min(1,u*1.25)*.8),pz+(z-pz)*u) for u in [k/8 for k in range(9)]]
    for a,b in zip(pts,pts[1:]):stem(a,b,.014,COPPER);ball(*[b[0],b[1]+.014,b[2]],.028,COPPER)
    y=pts[-1][1];stem((x,y,z),(x,2.135,z),.013,COPPER);part(x,2.098,z,.17,.040,.17,COPPER,'round');disc(x,2.092,z,.155,.008,'6d4a30')

def side(f,v):
    """Attendant's stool and table beside the head, and a board across the far rim."""
    w=f['wood']
    # Stool for the bucket.
    x,z=.60,-1.12
    soft(x,.505,z,.34,.045,.34,w,0,.6)
    for a in (-1,1):
        for b in (-1,1):stem((x+a*.13,0,z+b*.13),(x+a*.105,.51,z+b*.105),.017,w)
    # Table with the mask bowl, brush rest and cucumber dish.
    x=-.62
    soft(x,.70,z,.44,.035,.32,w,0,.6);soft(x,.30,z,.36,.022,.25,w,0,.6)
    for a in (-1,1):
        for b in (-1,1):stem((x+a*.18,0,z+b*.12),(x+a*.18,.70,z+b*.12),.015,w)
    bowl(x+.10,.735,z,.066,.055,'e9e2d2',f['mud']);bowl(x-.08,.735,z+.03,.058,.022,WHITE,WHITE)
    for k in range(5):
        a=k*1.257;first=len(parts);disc(0,0,0,.044,.0045,'7fa45a');disc(0,.0008,0,.040,.0045,'d7e6ac');place(first,(x-.08+.024*math.cos(a),.748+.004*k,z+.03+.022*math.sin(a)),turned(12,k*70,0))
    for k in range(3):soft(x,.322+k*.040,z,.27-.01*k,.040,.19,(WHITE,'dfe8df',WHITE)[k],0,.95)
    # Board on the far rim, with a rolled flannel, glass mat and candle.
    soft(.535,RIM,.14,.17,.022,.46,w,0,.6);part(.535,.622,.155,.085,.004,.085,DARK,'round')
    disc(.535,.622,.28,.074,.010,GOLD);disc(.535,.632,.28,.056,.060,'f6ecd2');part(.535,.690,.28,.006,.012,.006,'5a4a3a','round');part(.535,.700,.28,.013,.026,.013,'ffd37a','bulb')
    stem((.485,.650,.03),(.585,.650,.03),.028,'dfe8df')
    # Waterproof headrest, buckled over the rim.
    soft(0,.570,-.665,.42,.115,.135,f['pad'],0,.6,0,-14)
    for a in (-.13,.13):part(a,.50,-.744,.035,.16,.008,DARK)

def bowl(x,y,z,r,h,c,fill):
    rows=[[0,0,0,r*.5,r*.5,c],[h*.35,0,0,r*.84,r*.84,c],[h,0,0,r,r,c],[h,0,0,r*.9,r*.9,c],[h*.62,0,0,r*.82,r*.82,fill],[h*.60,0,0,.001,.001,fill]]
    loft(rows,x,y,z,.35,n=20)

def bucket_body(level,mud,lift=0):
    """Wooden pail with its base at the origin and a rope handle standing up."""
    for k in range(12):
        a=TAU*k/12;x,z=math.sin(a),math.cos(a)
        soft(x*.098,0,z*.098,.055,.20,.018,('b88450','a87542','c08f5c')[k%3],math.degrees(a),.7)
    loft([[.005,0,0,.092,.092,'8a5f38'],[.02,0,0,.092,.092,'8a5f38'],[.02,0,0,.002,.002,'8a5f38']],rough=.8,n=20)
    for y in (.035,.155):loft([[y,0,0,.110,.110,COPPER],[y+.016,0,0,.110,.110,COPPER]],rough=.35,n=24)
    if level:loft([[level-.03,0,0,.088,.088,mud],[level,0,0,.090,.090,mud],[level+.008,0,0,.045,.050,mud],[level+.010,0,0,.002,.002,mud]],rough=.35,n=20,wave=[.05,5])
    pts=[(math.cos(math.pi*k/10)*.104,.185+math.sin(math.pi*k/10)*.115,0) for k in range(11)]
    for a,b in zip(pts,pts[1:]):stem(a,b,.0065,'d9c398')

STATES=('Ready','In use','Empty')
def tub(v,s):
    f=FINISH[v]
    first=len(parts);bucket_body(.165,f['mud']);place(first,(.60,.55,-1.12),turned(0,90,0))
    assert len(parts)==PAIL,len(parts)
    shell(f);dress(v,f);rinse(f);side(f,v)
    if s!='Empty':part(0,MUD,CZ+.017,.890,0,1.605,f['mud'],'mud');parts[-1]+=[.35,0,0,dict(corner=3.4,stir=1 if s=='In use' else 0,steam=1)]
    else:
        # Rinsed out, with a tide mark and a little left round the drain.
        loft([[.122,0,CZ+.10,.20,.34,f['mud']],[.127,0,CZ+.10,.15,.27,f['mud']],[.127,0,CZ+.10,.002,.002,f['mud']]],rough=.4,n=28,wave=[.09,6]);disc(0,.122,CZ+.42,.055,.010,STEEL)
bucket_body(.165,'77736a');PAIL=len(parts);parts.clear()

def picture(v):
    f=FINISH[v];r=[['round',f['outer'],0,.25,CZ,1.15,.5,1.9,0],['round',f['rim'],0,.55,CZ,1.22,.09,1.96,0],['round',f['mud'],0,.60,CZ,.96,.02,1.66,0],['padded',f['pad'],0,.68,-.62,.46,.14,.16,0],
        ['ball','c9c2b4',.12,.63,.1,.10,.05,.10,0],['ball','c9c2b4',-.14,.63,.45,.14,.06,.14,0],['round',COPPER,-1.0,1.1,.6,.05,2.2,.05,0],['round',COPPER,-.86,2.15,.35,.26,.06,.26,0]]
    return thumbnail(r)
asset('mud_bath','Mud bath','equipment/spa','indoor outdoor spa beauty treatment mud bath soak clay volcanic tub relax warm',tub,tuple(FINISH),STATES,
      icon={v:picture(v) for v in FINISH},moving_parts={'pail':{'pivot':[.60,.55,-1.12],'indices':list(range(PAIL))}},
      walk_boxes=[[0,CZ,1.18,1.92,.72],[-1.12,.665,.10,.10,2.2],[.60,-1.12,.34,.34,.72],[-.62,-1.12,.44,.32,.8]])

# ---- held things
def handful(v,s):
    c=FINISH[v]['mud'];big={'Heaped':1,'Smeared':.55}[s]
    loft([[-.012*big,0,0,.030,.036,c],[0,0,0,.046,.054,c],[.022*big,.002,.002,.040,.046,c],[.040*big,-.003,.004,.022,.026,c],[.046*big,-.004,.004,.002,.002,c]],rough=.35,n=18,wave=[.08,4])
    if s=='Heaped':
        for x,z,l in ((.036,.02,.035),(-.030,.034,.050),(.004,-.046,.030)):loft([[-l,x,z,.002,.002,c],[-l+.010,x,z,.007,.007,c],[0,x*.8,z*.8,.010,.010,c]],rough=.35,n=10)
asset('mud_handful','Handful of mud','props/personal','indoor spa beauty treatment mud clay handful',handful,tuple(FINISH),('Heaped','Smeared'),grip=[0,-.004,0,0,0,0])
def pail(v,s):
    m=FINISH[v]['mud'];bucket_body({'Full':.165,'Half':.09,'Empty':0}[s],m)
asset('mud_pail','Pail of warm mud','props/personal','indoor spa beauty treatment mud clay bucket pail wooden',pail,tuple(FINISH),('Full','Half','Empty'),grip=[0,.292,0,0,90,0])
def pour(v,s):
    """A thick ribbon falling from the origin and folding where it lands."""
    c=FINISH[v]['mud'];l={'Start':.12,'Stream':.30,'Drip':.16}[s];w={'Start':.8,'Stream':1,'Drip':.35}[s]
    rows=[[-l,0,0,.002,.002,c],[-l+.006,.004,0,.030*w,.026*w,c],[-l+.03,.006,0,.020*w,.018*w,c]]+[[-l+.03+(l-.03)*k/5,.006*math.sin(k*1.7),.004*math.cos(k*2.1),(.018+.006*k/5)*w,(.013+.004*k/5)*w,c] for k in range(1,6)]+[[.004,0,0,.002,.002,c]]
    loft(rows,rough=.3,n=16)
asset('mud_pour','Pouring mud','props/mess','indoor spa beauty treatment mud clay pouring stream',pour,tuple(FINISH),('Start','Stream','Drip'))
def mask(v,s):
    """Worn on the head joint. The same fit as the clay mask, in bath mud and rougher at the edge."""
    c=FINISH[v]['mud']
    rows=[[-.004,0,.050,.030,.040],[.004,0,.046,.050,.054],[.020,0,.044,.064,.062],[.045,0,.042,.076,.066],[.075,0,.040,.081,.070],[.100,0,.040,.082,.066],[.130,0,.038,.080,.068],[.155,0,.036,.072,.068],[.172,0,.034,.054,.062],[.180,0,.034,.030,.050]]
    if s=='Started':rows=rows[:5]+[[.080,0,.040,.060,.050]]
    loft([[y-.235,x,z,w,d,c] for y,x,z,w,d in rows],rough=.5,n=36,wave=[.012,9])
asset('mud_mask','Mud face mask','props/personal','indoor spa beauty treatment mud facial mask face',mask,tuple(FINISH),('Finished','Started'))
