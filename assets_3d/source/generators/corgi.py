"""A corgi, and how it moves. Very low, very long, and mostly ears.

The joints are the cat's, with a tongue. The legs are half the length of a cat's for something three
times the weight, so everything it does it does with its whole behind.
"""
import math
import sys
import numpy as np
from animal_kit import Animal,mix,noise,rgb,step
from animal_motion import Four,S,gait,stride,turn as turn_

def body():
    a=Animal('corgi')
    a.bone('root',None,0,0,0);a.bone('hips','root',0,.205,-.150);a.bone('spine','hips',0,.210,-.055);a.bone('chest','spine',0,.212,.060)
    a.bone('neck','chest',0,.250,.140);a.bone('head','neck',0,.322,.195);a.bone('jaw','head',0,.312,.236);a.bone('tongue','jaw',0,.3035,.285);a.pair('ear','head',.052,.402,.192,False)
    a.pair('arm','chest',.056,.166,.128,False);a.pair('fore','arm',.064,.097,.098);a.pair('paw','fore',.060,.030,.124)
    a.pair('thigh','hips',.054,.172,-.148,False);a.pair('shin','thigh',.064,.104,-.112);a.pair('hock','shin',.058,.060,-.178);a.pair('toe','hock',.058,.018,-.160)
    T=[-.212,-.238,-.262,-.284,-.304,-.322]
    for i in range(5):a.bone('tail%d'%(i+1),'tail%d'%i if i else 'hips',0,.236+.006*i,T[i])
    # A loaf with a chest on the front and trousers on the back.
    a.cone('hips',(0,.198,-.150),(0,.194,-.055),.093,.091,k=.05);a.cone('spine',(0,.193,-.055),(0,.192,.055),.091,.093,k=.05);a.cone('chest',(0,.192,.055),(0,.206,.120),.093,.086,k=.05)
    a.both(a.ball,'hips',(.044,.186,-.182),(.058,.068,.052),tag='pants',k=.03);a.ball('chest',(0,.194,.160),(.076,.084,.056),tag='bib',k=.05)
    a.cone('neck',(0,.232,.120),(0,.322,.182),.084,.074,tag='ruff',k=.05)
    a.ball('head',(0,.358,.206),(.086,.071,.071),tag='head',k=.03);a.both(a.ball,'head',(.046,.327,.226),(.045,.040,.043),tag='cheek',k=.03)
    a.cone('head',(0,.327,.250),(0,.3180,.298),.041,.0255,tag='muzzle',flat=(1.12,.92,1),k=.026);a.both(a.ball,'head',(.012,.3115,.300),(.0165,.0135,.0175),tag='muzzle',k=.014)
    a.ball('jaw',(0,.3000,.283),(.0165,.0095,.024),tag='muzzle',k=.010)
    # Ears first, dog second.
    a.both(a.cone,'ear',(.053,.398,.194),(.0860,.484,.186),.0475,.0170,flat=(1,1,.44),group='ear',k=.014)
    for s in (1,-1):a.cut((s*.0560,.406,.2165),(s*.0835,.468,.2030),.0315,.0100,flat=(1,1,.52))
    a.both(a.cone,'arm',(.052,.176,.122),(.064,.100,.100),.046,.031,group='fore',k=.03);a.both(a.cone,'fore',(.064,.098,.099),(.060,.036,.122),.029,.0225,group='fore',k=.02)
    a.both(a.ball,'paw',(.060,.0185,.134),(.0265,.0185,.0315),group='fore',tag='paw',k=.014)
    for x in (-.0145,-.0050,.0050,.0145):a.both(a.ball,'paw',(.060+x,.0140,.1605-abs(x)*.45),.0092,group='fore',tag='paw',k=.005)
    a.both(a.cone,'thigh',(.048,.178,-.146),(.062,.112,-.118),.056,.037,group='hind',k=.03);a.both(a.cone,'shin',(.063,.106,-.114),(.058,.062,-.172),.034,.0215,group='hind',k=.02)
    a.both(a.cone,'hock',(.058,.060,-.176),(.058,.026,-.161),.0205,.0195,group='hind',k=.014);a.both(a.ball,'toe',(.058,.0175,-.142),(.0250,.0175,.0310),group='hind',tag='paw',k=.014)
    for x in (-.0140,-.0048,.0048,.0140):a.both(a.ball,'toe',(.058+x,.0135,-.1160-abs(x)*.45),.0088,group='hind',tag='paw',k=.005)
    for i in range(5):a.cone('tail%d'%(i+1),(0,.236+.006*i,T[i]+.004),(0,.242+.006*i,T[i+1]),(.026,.030,.031,.028,.021)[i],(.030,.031,.028,.021,.010)[i],group='tail',k=.016)
    for s in (1,-1):a.eye('head',np.array((s*.0395,.3590,.2590)),.0190,(s*.40,.06,1),'eyes','round',size=.95)
    # A nose like a wine gum, and a smile that is always there.
    a.tube('head',(0,.3285,.3150),(0,.3240,.3270),.0142,.0100,'nose',10,(1.12,.84),.6)
    for s in (1,-1):
        q=[(s*.0005,.3135,.3215),(s*.0065,.3065,.3175),(s*.0160,.3050,.3035),(s*.0245,.3095,.2850)]
        for u,v in zip(q,q[1:]):a.tube('head',u,v,.0014,.0014,'lip',4,cap=False)
    # The tongue. Put away by making it too small to see.
    U,V=7,4;p=[]
    for i in range(U+1):
        u=i/U;w=.0125*(1-.25*u)*(1 if u<.8 else math.sqrt(max(.05,1-((u-.8)/.2)**2)))
        for j in range(V+1):v=2*j/V-1;p.append((w*v,.3045-.040*max(0,u-.35)**1.35+.0022*abs(v),.268+.062*math.sin(min(1,u*1.15)*math.pi/2)))
    f=[t for i in range(U) for j in range(V) for q in [lambda i,j:i*(V+1)+j] for t in ([q(i,j),q(i+1,j),q(i,j+1)],[q(i+1,j),q(i+1,j+1),q(i,j+1)])]
    a.add('tongue',p,[(0,1,0)]*len(p),Animal.facing(p,[(0,1,0)]*len(p),f),'tongue',double=True,shine=.35)
    def paint(p,n,tag,c):
        x,y,z=p.T;w=noise(p,42,3);o=np.tile(rgb(c['base']),(len(p),1));is_=lambda *t:np.isin(tag,t);head=is_('head','cheek','muzzle','ear');leg=is_('fore','hind','paw');white=rgb(c['white']);trunk=~head&~leg
        if 'patch' in c:                                         # marbled
            v=noise(p,34,12);o=mix(o,rgb(c['patch']),step(.16,.34,v)*(~head|(y>.36)));o=mix(o,rgb(c['grey']),step(-.20,-.45,v)*.6)
        if 'saddle' in c:
            o=mix(o,rgb(c['saddle']),step(.196,.222,y+.010*w)*trunk*step(.215,.170,z)*c.get('deep',1));o=mix(o,rgb(c['saddle']),is_('tail')*step(.1,.6,n[:,1])*c.get('deep',1))
            crown=is_('head')*step(.362,.378,y+.004*w)+is_('ear')*step(.1,-.3,n[:,2]);o=mix(o,rgb(c['saddle']),np.clip(crown,0,1)*c.get('deep',1))
        if 'points' in c:                                        # tan eyebrows, cheeks and stockings
            o=mix(o,rgb(c['points']),is_('cheek')*1.);o=mix(o,rgb(c['points']),step(.0150,.0105,np.hypot(np.abs(x)-.032,y-.392))*(z>.21));o=mix(o,rgb(c['points']),leg*step(.150,.125,y))
        # Underneath, down the front, up the nose and four white socks.
        o=mix(o,white,trunk*step(.158,.128,y+.007*w));o=mix(o,white,is_('bib')*step(.262,.236,y+.006*w)*step(.120,.140,z));ring=is_('ruff','chest','body','bib')*step(.128,.150,z+.10*(y-.24)+.004*w)*step(.345,.325,y);o=mix(o,white,ring)
        o=mix(o,white,is_('pants')*step(.05,-.55,n[:,2]+.12*w)*step(.250,.215,y));o=mix(o,white,is_('tail')*step(-.286,-.308,z));o=mix(o,white,leg*step(.082,.060,y+.006*w))
        o=mix(o,white,is_('muzzle')*1.);o=mix(o,white,is_('cheek')*step(.334,.314,y+.18*np.maximum(np.abs(x)-.040,0))*step(.20,.23,z));o=mix(o,white,is_('head','cheek')*step(.0155,.0085,np.abs(x)-.16*np.maximum(.356-y,0)+.10*np.maximum(y-.376,0))*step(.215,.235,z))
        o=mix(o,rgb('e7ab9d'),is_('ear')*step(.30,.62,n[:,2])*(z>.192)*(y<.470)*.62)
        return o*(1+.05*noise(p,150,8)[:,None])
    a.save({'Red and white':dict(base='d99a60',white='fff9ee',eyes='4a2a16',nose='2a2225',lip='4b3a36',tongue='ec8d92'),
        'Sable':dict(base='c98a50',saddle='7b5436',deep=.72,white='fdf6e9',eyes='43260f',nose='2a2225',lip='4b3a36',tongue='ec8d92'),
        'Tricolour':dict(base='312c30',saddle='2b272b',points='c98448',white='fdf8ee',eyes='3a2212',nose='242024',lip='40332f',tongue='ec8d92'),
        'Fawn':dict(base='ecc489',white='fffbf2',eyes='5a361b',nose='3a2c2c',lip='5a4640',tongue='f09a9c'),
        'Blue merle':dict(base='a4abb5',patch='43454f',grey='c6ccd2',points='c9905c',white='fbf9f4',eyes='6f9cc0',nose='2a2529',lip='4b3f3f',tongue='ec8d92')},paint,.0072,.0145)

class Dog(Four):
    """The cat's way of standing, with a tongue, and a tail that takes the rest of it along."""
    lolling=0
    def start(self,turns,move=(0,0,0),sizes=None):
        turns=dict(turns);turns['tongue']=(-14+34*min(1,self.lolling),0,0)
        return super().start(turns,move,{**(sizes or {}),'tongue':max(.001,self.lolling)})
    def pose(self,tongue=0,**k):
        self.lolling=tongue;return super().pose(**k)
    def raw(self,turns,move=(0,0,0),tongue=0):
        self.lolling=tongue;self.start(turns,move);return self.snap()

def motion():
    r=Dog('corgi');P=r.pose;T=math.tau
    up=(26,10,6,4,2);out=(4,4,4,2,0);down=(-34,-12,-6,-4,0)
    fast=lambda t,a=26,n=1:[a*math.sin(t*T*n-i*.5)*(.8+.12*i) for i in range(5)]
    # Standing about: the tail is always running a little.
    r.clip('stand',96,[(i*6,P(move=(0,-.001+.0015*math.sin(i*T/8),0),head=(-4+2*math.sin(i*T/8),7*math.sin(i*T/16+1),3*math.sin(i*T/16)),ears=2*(i%8==3),tail=up,sway=fast(i/8,12,2),tongue=.9,jaw=9+3*(i%2))) for i in range(16)])
    gait(r,'walk',14,{'BL':0,'FL':.25,'BR':.5,'FR':.75},.125,.024,.60,lambda t:dict(move=(.007*math.sin(t*T),-.003+.004*math.cos(t*T*2),0),roll=4.0*math.sin(t*T),bend=6*math.sin(t*T),neck=2+2*math.cos(t*T*2),head=(-4,-5*math.sin(t*T),-4*math.sin(t*T)),ears=4+4*math.cos(t*T*2),tail=up,sway=fast(t,16),tongue=.8,jaw=8))
    gait(r,'trot',10,{'BL':0,'FR':.02,'BR':.5,'FL':.52},.165,.034,.46,lambda t:dict(move=(0,.006+.012*math.cos(t*T*2),0),roll=2.5*math.sin(t*T),bend=5*math.sin(t*T),hips=2*math.cos(t*T*2),neck=2,head=(-3-4*math.cos(t*T*2),0,0),ears=10+14*math.cos(t*T*2+1.2),tail=up,sway=fast(t,20),tongue=1,jaw=14))
    # Flat out. Both ends go up in turn and the ears come along later.
    run=lambda f,**k:gait(r,f,k.get('n',9),{'BL':0,'BR':.06,'FL':.50,'FR':.58},k.get('l',.27),.050,.32,lambda t:dict(move=(0,.012+k.get('h',.030)*math.sin(t*T+.6),.01*math.cos(t*T)),hips=19*math.cos(t*T+.3),spine=-24*math.cos(t*T+.3),chest=-9*math.cos(t*T+.3),neck=8+12*math.cos(t*T),head=(-4,0,0),ears=26+22*math.sin(t*T-.4),tail=(8,4,2,0,0),sway=(0,)*5,tongue=1.1,jaw=20+4*math.sin(t*T)))
    run('run');run('dash',n=8,l=.31,h=.036)
    # Sitting on a behind like a cushion, head going over to one side at anything interesting.
    seat=dict(move=(0,-.082,-.012),hips=-38,spine=8,chest=5,feet={'FL':(-.004,0,-.030),'FR':(-.004,0,-.030),'BL':(.022,0,.062,0),'BR':(.022,0,.062,0)},hock=48,neck=10)
    def sit(y=0,x=0,z=0,t=0,**k):return P(**{**seat,'head':(10+x,y,z),'tail':(38,6,0,0,0),'sway':fast(t,22),'tongue':.9,'jaw':10,**k})
    shut=dict(tongue=0,jaw=0)
    r.clip('sit',168,[(0,sit()),(16,sit(-20,-4,-6,.25)),(40,sit(-16,-4,-4,.5)),(46,sit(0,-6,24,.25,**shut)),(70,sit(0,-6,26,.0,ears=-6,**shut)),(76,sit(0,-6,-24,.75,**shut)),(100,sit(0,-6,-26,.0,ears=-6,**shut)),(108,sit(0,-4,0,.25)),(132,sit(22,-2,6,.5)),(152,sit(14,2,4,.75))])
    r.clip('beg',64,[(i*8,P(move=(0,-.040+.003*math.sin(i*T/8),-.062),hips=-74,spine=-2,chest=4,neck=20,head=(44+3*math.sin(i*T/4),6*math.sin(i*T/8),9*math.sin(i*T/8)),hock=30,feet={'BL':(.026,0,.040,0),'BR':(.026,0,.040,0),'FL':(-.020,.262+.012*math.sin(i*T/4),-.040,70),'FR':(-.020,.262-.012*math.sin(i*T/4),-.040,70)},ears=6,tail=(66,8,0,0,0),sway=fast(i/8,24,2),tongue=.6,jaw=8)) for i in range(8)])
    # Lying like a rug, with the back legs out behind.
    rug=dict(move=(0,-.112,.0),hips=-2,spine=1,chest=0,feet={'FL':(.012,.004,.070,0),'FR':(.012,.004,.070,0)})
    def flat(neck=0,x=0,y=0,z=0,t=0,sw=14,ears=0,tongue=.9,jaw=9,**k):
        p=P(**{**rug,**k},neck=neck,head=(x,y,z),ears=ears,tail=(6,4,2,0,0),sway=fast(t,sw),tongue=tongue,jaw=jaw)
        for s,m in S:                                            # behind it, soles up
            r.place('thigh_'+s,r.R['hips'].T@turn_(74,0,12*m));r.after('thigh_'+s);r.place('shin_'+s,turn_(26,0,0));r.after('shin_'+s);r.place('hock_'+s,turn_(20,0,0));r.after('hock_'+s);r.place('toe_'+s,turn_(62,0,0))
        return r.snap()
    r.clip('lie',150,[(0,flat(-6,2)),(20,flat(-8,-2,-20,0,.25)),(52,flat(-8,-2,-24,-3,.5)),(70,flat(-6,0,10,4,.75)),(100,flat(-8,-2,24,4,.25)),(130,flat(-6,2,4,0,.5))])
    chin=lambda b=0,y=0,**k:flat(40,-14+b,y,0,tongue=0,jaw=0,sw=k.pop('sw',0),**k)
    r.clip('sulk',150,[(0,chin(ears=22)),(40,chin(1,-10,ears=26)),(60,chin(0,-10,ears=14)),(84,chin(1,12,ears=24)),(120,chin(0,8,ears=28))])
    r.clip('sleep',120,[(0,chin(0,14,ears=10)),(60,chin(2,14,ears=10,spine=-1)),(66,chin(2,14,ears=20)),(70,chin(2,14,ears=8))])
    # Over on its back, all paws, wriggling.
    def belly(i,rub=0):
        k=math.sin(i*T/8);turns={'root':(0,0,172+9*k),'hips':(6,9*k,0),'spine':(4,-9*k,0),'chest':(0,-7*k,0),'neck':(-16,0,0),'head':(-26,14*k,8*k),'jaw':(18,0,0)}
        for j in range(5):turns['tail%d'%(j+1)]=((-20 if j==0 else -4),fast(i/8,26,2)[j],0)
        for s,m in S:turns['arm_'+s]=(-34+12*k*m,0,-14*m);turns['fore_'+s]=(-40+18*k*m,0,0);turns['paw_'+s]=(70,0,0);turns['thigh_'+s]=(-44-14*k*m,0,16*m);turns['shin_'+s]=(34+12*k*m,0,0);turns['hock_'+s]=(-20,0,0)
        for s,m in S:turns['ear_'+s]=(-10,-20*m,-26*m)
        return r.raw(turns,(.012*k,.290,0),1.1)
    r.clip('flop',40,[(i*5,belly(i)) for i in range(8)]);r.clip('roll_over',30,[(0,P(tail=up)),(6,P(**rug,neck=6,tail=up)),(13,r.raw({'root':(0,0,92),'neck':(-10,0,0),'arm_L':(-30,0,0),'arm_R':(-20,0,0),'fore_L':(-20,0,0),'thigh_L':(-30,0,0),'thigh_R':(-20,0,0)},(.02,.110,0),1)),(22,belly(1)),(29,belly(2))],loop=False)
    # Being made a fuss of. The far end cannot keep still.
    glee=lambda i,**k:dict(bend=13*math.sin(i*T/4),hips=-3,yaw=4*math.sin(i*T/4),tail=(34,8,2,0,0),sway=fast(i/4,30),**k)
    r.clip('wag',24,[(i*3,P(**glee(i,move=(.010*math.sin(i*T/4),.003*abs(math.sin(i*T/4)),0),neck=-2,head=(-12,-12*math.sin(i*T/4),6*math.sin(i*T/4)),ears=20,tongue=1,jaw=18))) for i in range(8)])
    r.clip('rub',36,[(i*4.5,P(**glee(i,move=(.012*math.sin(i*T/4),-.004,0),neck=-6,head=(-22+4*math.sin(i*T/4),8*math.sin(i*T/8),16*math.sin(i*T/8)),ears=30,tongue=1,jaw=12))) for i in range(8)])
    r.clip('hello',30,[(i*3.75,P(**glee(i,move=(0,.040*abs(math.sin(i*T/8)),-.010),chest=-6,neck=-10,head=(-16,0,8*math.sin(i*T/4)),ears=12+24*(i%2),tongue=1,jaw=18,feet={'FL':(0,.075*abs(math.sin(i*T/8)),.03,34*abs(math.sin(i*T/8))),'FR':(0,.060*abs(math.sin(i*T/8)),.03,34*abs(math.sin(i*T/8)))}))) for i in range(8)])
    # Come on then.
    bow=lambda i,j=12,h=0:P(move=(.014*math.sin(i*T/4),-.018+h,-.030),hips=26,spine=8,chest=-6,neck=-24,head=(-14,0,8*math.sin(i*T/4)),bend=9*math.sin(i*T/4),feet={'FL':(.012,0,.070),'FR':(.012,0,.070)},ears=4,tail=(6,8,2,0,0),sway=fast(i/4,30),tongue=.9,jaw=j)
    r.clip('play',48,[(i*3,bow(i)) for i in range(12)]+[(36,bow(0,6,.0)),(39,P(move=(0,.040,.02),hips=-4,neck=-8,head=(-8,0,0),jaw=26,ears=30,tail=up,feet={'FL':(0,.05,.03,20),'FR':(0,.05,.03,20)})),(43,bow(1,26))])
    # From the feet up. It lifts itself off the ground with each one.
    woof=lambda j,b,e:P(move=(0,.004+b*.018,-.006*b),hips=2,chest=-5*b,neck=-2-4*b,head=(-6-6*b,0,0),jaw=j,ears=e,tail=(44,8,2,0,0),sway=fast(b*.5,16),feet={'FL':(0,.016*b,.01*b),'FR':(0,.016*b,.01*b)})
    r.clip('bark',34,[(0,woof(0,0,-4)),(3,woof(34,1,20)),(6,woof(6,.1,0)),(9,woof(34,1,20)),(12,woof(4,0,-4)),(20,woof(0,0,-6)),(23,woof(38,1.2,24)),(27,woof(6,.1,0))],says=[2,8,22])
    # Up against a trunk with something at the top of it.
    r.clip('bay',44,[(i*5.5,P(move=(0,.026+.004*(i%2),-.052),hips=-50,spine=-4,chest=4,neck=6,head=(0-8*(i%2),5*math.sin(i*T/8),0),jaw=34*(i%2),ears=4+16*(i%2),feet={'FL':(-.004,.215,-.010,10),'FR':(-.004,.215+.012*(i%2),-.010,10),'BL':(.006,0,.030),'BR':(.006,0,.030)},tail=(52,8,0,0,0),sway=fast(i/8,20,2))) for i in range(8)],says=[5,16,27,38])
    r.clip('howl',84,[(0,sit(0,-10,0,**shut)),(14,sit(0,-46,0,neck=-6,jaw=4,ears=30,tongue=0)),(24,sit(0,-58,0,neck=-10,jaw=17,ears=40,tongue=0)),(48,sit(0,-60,6,neck=-10,jaw=15,ears=40,tongue=0)),(64,sit(0,-54,-4,neck=-8,jaw=12,ears=36,tongue=0)),(74,sit(0,-16,0,**shut))])
    nose=lambda t,a=0:dict(chest=13,neck=50+4*math.sin(t*T*2),head=(4,16*math.sin(t*T)+a,0),ears=6*math.sin(t*T*2),tail=(18,6,2,0,0))
    r.clip('sniff',44,[(i*5.5,P(move=(0,-.012,.012),**nose(i/8),sway=fast(i/8,20,2))) for i in range(8)])
    # Nose down, going along something nobody else can see.
    gait(r,'track',11,{'BL':0,'FL':.25,'BR':.5,'FR':.75},.130,.024,.58,lambda t:dict(move=(.006*math.sin(t*T),-.010+.003*math.cos(t*T*2),.010),roll=3*math.sin(t*T),bend=6*math.sin(t*T),sway=fast(t,24),**nose(t)))
    r.clip('eat',32,[(i*4,P(move=(0,-.014,-.004),chest=15,spine=3,hips=-3,neck=54,head=(6+7*(i%2),3*math.sin(i*T/8),0),jaw=17*(i%2),ears=6*(i%2),tail=up,sway=fast(i/8,22,2),tongue=.5*(i%2))) for i in range(8)])
    r.clip('drink',28,[(i*3.5,P(move=(0,-.012,-.004),chest=15,spine=3,neck=52,head=(6,0,0),jaw=12,tail=out,sway=fast(i/8,10),tongue=.5+.8*(i%2))) for i in range(8)])
    dig=lambda i:P(move=(0,-.016,-.012),hips=16,chest=10,neck=22,head=(6,10*math.sin(i*T/4),0),bend=4*math.sin(i*T/2),ears=10,feet={'FL':(-.010,.030+.030*math.sin(i*T/2),.045+.050*math.cos(i*T/2),20),'FR':(-.010,.030-.030*math.sin(i*T/2),.045-.050*math.cos(i*T/2),20),'BL':(.016,0,.0),'BR':(.016,0,.0)},tail=(30,8,2,0,0),sway=fast(i/4,24))
    r.clip('dig',16,[(i*2,dig(i)) for i in range(8)])
    wet=lambda i:P(move=(0,-.004,0),roll=15*math.sin(i*T/2+.4),bend=5*math.sin(i*T/2),neck=8,head=(0,0,34*math.sin(i*T/2)),ears=14+34*(i%2),splay=.5,feet={'FL':(.012,0,0),'FR':(.012,0,0),'BL':(.012,0,0),'BR':(.012,0,0)},tail=out,sway=fast(i/2,34),jaw=8,tongue=.9)
    r.clip('shake',34,[(0,P(neck=8,tail=out))]+[(4+i*1.5,wet(i)) for i in range(16)]+[(33,P(tail=up))],loop=False)
    it=lambda i:P(**{**seat,'move':(.030,-.090,-.012),'feet':{**seat['feet'],'BR':(.070,.205+.028*(i%2),.180+.016*(i%2),40)}},roll=9,bend=-10,head=(6,-22,-32),ears=10+20*(i%2),tail=(38,6,0,0,0),jaw=8,tongue=.8)
    r.clip('scratch',60,[(0,sit())]+[(8+i*2,it(i)) for i in range(18)]+[(50,sit(0,0,-6))])
    r.clip('stretch',72,[(0,P(tail=up)),(22,P(move=(0,-.026,-.044),hips=22,spine=8,chest=-5,neck=-26,head=(-10,0,0),feet={'FL':(0,0,.072),'FR':(0,0,.072)},tail=up,ears=20,jaw=6)),(38,P(move=(0,-.028,-.048),hips=24,spine=8,chest=-5,neck=-30,head=(-16,0,0),feet={'FL':(0,0,.076),'FR':(0,0,.076)},tail=up,ears=30,jaw=34,tongue=1.1)),(54,P(move=(0,.004,.034),hips=-6,spine=-4,feet={'BL':(0,0,-.03,20),'BR':(0,0,-.01)},tail=out,jaw=4)),(71,P(tail=up))],loop=False)
    # Round and round after the one thing it can never have.
    spin=[]
    for i in range(16):
        t=i/16;feet={f:(0,*(lambda z,y,u:(y,z*.4,u*20))(*stride(t*4+p,.10,.030,.55))) for f,p in {'BL':0,'FL':.25,'BR':.5,'FR':.75}.items()};k=P(move=(0,-.004,0),bend=24,neck=6,head=(0,40,-10),feet=feet,ears=18,tail=(14,4,2,0,0),sway=[-24]*5,tongue=1,jaw=16);k['root']=[0,360*t,0,*k.get('root',[0,0,0,0,-.004,0,1])[3:]];spin.append((i*1.5,k))
    r.clip('spin',24,spin)
    r.clip('leap',20,[(0,P(tail=up)),(4,P(move=(0,-.044,-.014),hips=-8,chest=8,neck=-12,head=(-8,0,0),ears=10,tail=out)),(9,P(move=(0,.030,.02),hips=-14,spine=-6,neck=4,ears=-10,jaw=14,tongue=1,feet={'FL':(0,.050,.060,40),'FR':(0,.050,.060,40),'BL':(0,.010,-.070,70),'BR':(0,.010,-.070,70)},tail=(4,0,0,0,0))),(14,P(move=(0,.020,.01),hips=10,ears=44,feet={'FL':(0,.0,.045),'FR':(0,.0,.045),'BL':(0,.055,.02,40),'BR':(0,.055,.02,40)},tail=(-14,0,0,0,0))),(19,P(ears=6,tail=up))],loop=False)
    # Caught up with whatever it was: both feet up on it and a great deal of joy.
    r.clip('jump_up',26,[(i*3.25,P(move=(.008*math.sin(i*T/4),.030+.018*abs(math.sin(i*T/8)),-.040),hips=-54,spine=-2,bend=9*math.sin(i*T/4),neck=12,head=(4,0,10*math.sin(i*T/4)),jaw=20,tongue=1.1,ears=16+20*(i%2),feet={'FL':(-.004,.210+.030*(i%2),.010,0),'FR':(-.004,.240-.030*(i%2),.010,0),'BL':(.006,0,.028),'BR':(.006,0,.028)},tail=(56,8,0,0,0),sway=fast(i/4,30))) for i in range(8)])
    # Something held down with both feet.
    r.clip('chew',36,[(i*4.5,flat(34,-4+6*(i%2),8*math.sin(i*T/8),16*math.sin(i*T/8),i/8,20,ears=8*(i%2),jaw=15*(i%2),tongue=0,feet={'FL':(-.026,.010,.075,0),'FR':(-.026,.010,.075,0)})) for i in range(8)])
    r.clip('tug',18,[(i*2.25,P(move=(0,-.022,-.050-.012*(i%2)),hips=14,chest=2,neck=8,head=(-6,16*math.sin(i*T/4),14*math.sin(i*T/4)),jaw=6,ears=34,splay=.4,feet={'FL':(.014,0,.060),'FR':(.014,0,.060),'BL':(.012,0,.030),'BR':(.012,0,.030)},tail=(36,8,0,0,0),sway=fast(i/4,24))) for i in range(8)])
    r.save()

if __name__=='__main__':
    if 'moves' not in sys.argv:body()
    motion()
