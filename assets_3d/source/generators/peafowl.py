"""A peacock and a peahen, and how they move.

The train is a fan of feathers, each on its own joint and at rest halfway up. Folding turns them all
down behind it, and opening lifts them and spreads them, so there is one tail and no trick to it.
"""
import math
import sys
import numpy as np
from animal_kit import Animal,mix,noise,rgb,step
from animal_motion import Bird,S,stride,turn

N=19                          # feathers across
MID=(N-1)//2
LONG=1.18                     # and how long the middle one is
ROOT=np.array((0,.500,-.165)) # where they all start
REST=45                       # degrees above flat they are made at
SPREAD=102                    # and how far round the outside ones go
def way(i):return (i-MID)/MID

def bird(key,hen):
    a=Animal(key)
    a.bone('root',None,0,0,0);a.bone('body','root',0,.44,-.02);a.bone('neck','body',0,.545,.125);a.bone('neck2','neck',0,.690,.168);a.bone('head','neck2',0,.845,.170);a.bone('beak','head',0,.846,.205);a.bone('tail','body',0,.490,-.200)
    a.pair('thigh','body',.056,.36,.005,False);a.pair('shank','thigh',.058,.215,-.040);a.pair('foot','shank',.056,.022,.010)
    a.pair('fold','body',.085,.51,.09,False);a.pair('wing','body',.075,.515,.075,False);a.pair('wrist','wing',.32,.515,.10);a.pair('tip','wrist',.58,.515,.05)
    if not hen:
        for i in range(N):a.bone('fan%d'%i,'body',*ROOT)
    a.cone('body',(0,.445,.070),(0,.440,-.090),.108,.096,tag='breast',k=.06);a.cone('body',(0,.442,-.090),(0,.485,-.225),.082,.036,tag='rump',k=.06);a.ball('body',(0,.440,.085),(.098,.108,.092),tag='breast',k=.06)
    a.cone('neck',(0,.505,.110),(0,.690,.168),.074,.040,tag='neck',k=.05);a.cone('neck2',(0,.690,.168),(0,.835,.170),.040,.0285,tag='neck',k=.04)
    a.ball('head',(0,.862,.182),(.032,.031,.043),tag='head',k=.03);a.ball('head',(0,.853,.208),(.019,.018,.024),tag='head',k=.018)
    a.both(a.cone,'thigh',(.052,.365,.005),(.058,.232,-.034),.050,.019,group='thigh',k=.03)
    a.both(a.cone,'fold',(.092,.500,.095),(.094,.470,-.080),.050,.056,group='fold',flat=(.44,1.25,1),k=.03);a.both(a.cone,'fold',(.092,.470,-.080),(.040,.475,-.250),.052,.014,group='fold',flat=(.44,1.0,1),k=.03)
    # A little crown, on wires.
    for i in range(7):
        t=(i-3)/3;q=np.array((.006*t,.888,.176));e=q+np.array((.026*t,.060-.010*abs(t),-.018-.004*abs(t)));a.tube('head',q,e,.0014,.0010,'wire',4,cap=False);a.tube('head',e,e+np.array((.005*t,.013,-.003)),.0050,.0062,'crest',6,(1,.5))
    a.tube('head',(0,.8555,.224),(0,.8515,.250),.0098,.0062,'bill',9,(.8,1),.25);a.tube('head',(0,.8515,.250),(0,.8425,.262),.0060,.0022,'bill',8,(.8,1),.25);a.tube('beak',(0,.8465,.222),(0,.8435,.250),.0072,.0034,'bill',7,(.85,.8),.25)
    for s in (1,-1):
        L='L' if s>0 else 'R'
        a.eye('head',np.array((s*.0245,.8655,.1985)),.0086,(s*1,.05,.42),'eyes','round',size=.86)
        a.tube('shank_'+L,(s*.058,.236,-.036),(s*.057,.020,.008),.0085,.0074,'legs',7);f=np.array((s*.056,.010,.010))
        for v in ((-.036,-.004,.060),(0,-.004,.084),(.036,-.004,.060),(-.012*s,.0,-.042)):a.tube('foot_'+L,f,f+np.array(v),.0070,.0036,'legs',6)
        # The spread wing.
        U,V=22,6;p=[];which=[[],[]];light=[[],[]];bones={k:[] for k in ('wing_'+L,'wrist_'+L,'tip_'+L)}
        for i in range(U+1):
            u=i/U;x=.066+.70*u;lead=.115+.040*math.sin(min(1,u/.36)*math.pi/2)-.20*max(0,u-.42)**1.4*1.6;chord=(.265-.03*u)*(1 if u<.62 else 1-.66*((u-.62)/.38)**1.9)
            for j in range(V+1):
                v=j/V;finger=.040*abs(math.sin(u*math.pi*(8 if u<.62 else 13)))*(u>.06)*(j==V);p.append((s*x,.515+.018*math.sin(math.pi*v)*(1-.7*u)-.008*v,lead-chord*v-finger))
                which[0].append(1 if u>.52 else 0);light[0].append((1.10 if int(u*30+v*5)%2 else .80) if u<=.52 else 1-.18*(int(u*40)%2));which[1].append(1);light[1].append(.86)
                k=np.clip((x-.28)/.08,0,1);m=np.clip((x-.54)/.08,0,1);bones['wing_'+L].append(1-k);bones['wrist_'+L].append(k*(1-m));bones['tip_'+L].append(k*m)
        q=lambda i,j:i*(V+1)+j;f=[t for i in range(U) for j in range(V) for t in ([q(i,j),q(i+1,j),q(i,j+1)],[q(i+1,j),q(i+1,j+1),q(i,j+1)])]
        p=np.array(p);bones={k:np.array(v) for k,v in bones.items()}
        for side,(lift,normal) in enumerate(((.004,(0,1,0)),(-.004,(0,-1,0)))):
            P=p+np.array((0,1,0))*lift*np.sin(np.linspace(0,1,V+1)*math.pi).reshape(1,-1).repeat(U+1,0).reshape(-1,1);M=[normal]*len(p);a.add(bones,P,M,Animal.facing(P,M,f),dict(names=['wing','flight'],which=np.array(which[side]),light=np.array(light[side])))
    # What it sits on, and what holds the rest up from behind.
    far=.30 if hen else .27
    for i in range(9):
        t=(i-4)*.105;y=.498-.003*abs(i-4);d=np.array((math.sin(t),-.16,-math.cos(t)));r=np.array((math.cos(t),0,math.sin(t)));o=np.array((0,y,-.185))
        p=[o+d*far*u+r*w*v for u in (0,.35,.7,.93,1.) for v,w in ((-1,.010+.026*min(1,u*1.6)*(1 if u<.95 else .55)),(1,.010+.026*min(1,u*1.6)*(1 if u<.95 else .55)))];f=[t_ for k in range(4) for t_ in ([2*k,2*k+1,2*k+2],[2*k+1,2*k+3,2*k+2])];n=[(0,1,-.16)]*10
        a.add('tail',p,n,Animal.facing(p,n,f),dict(names=['quill','edge'],which=np.array([0]*6+[1]*4),light=np.array([1-.10*(i%2)]*10)),double=True)
    if not hen:train(a)
    def paint(p,n,tag,c):
        x,y,z=p.T;w=noise(p,70,4);is_=lambda *t:np.isin(tag,t);o=np.tile(rgb(c['body']),(len(p),1))
        o=mix(o,rgb(c['back']),is_('rump','breast')*step(.25,.7,n[:,1])*step(.05,-.02,z));o=mix(o,rgb(c['neck']),is_('neck','head')*1.);shine=.5+.5*np.sin(n[:,0]*3+n[:,1]*4+y*22);o=mix(o,rgb(c['gleam']),is_('neck')*shine*.42+is_('breast')*step(-.02,.07,z)*shine*.30)
        o=mix(o,rgb(c['neck']),is_('breast')*step(.02,.09,z)*step(.36,.42,y)*.9)
        f=is_('fold');o[f]=rgb(c['wing']);bars=np.sin(z*150+y*46+1.5*w);o=mix(o,rgb(c['bars']),f*step(-.05,.35,bars)*step(-.15,-.10,z));o=mix(o,rgb(c['flight']),f*step(-.115,-.155,z)*1.);o=mix(o,rgb(c['thigh']),is_('thigh')*1.)
        # A bare white patch over and under the eye.
        o=mix(o,rgb(c['patch']),is_('head')*(step(.0065,.0030,np.abs(y-.8785-.10*(z-.19)))+step(.0080,.0040,np.abs(y-.8500)))*step(.170,.180,z)*step(.222,.212,z)*(np.abs(x)>.010))
        if 'pale' in c:o=mix(o,rgb(c['pale']),is_('breast')*step(.44,.38,y));o=mix(o,rgb(c['pale']),is_('head','neck')*step(.875,.850,y)*step(.76,.82,y)*step(-.2,.4,n[:,2]))
        return o*(1+.035*noise(p,130,8)[:,None])
    if hen:a.save({'Brown':dict(body='8f7358',back='7d644c',neck='4f7f62',gleam='7fa56a',wing='826a52',bars='6f5842',flight='5d4a39',thigh='a88d70',patch='f3ead8',pale='efe3cd',quill='6b5542',edge='d9c6a4',wire='6b5542',crest='4f7f62',bill='a59a86',legs='9a8b78',eyes='5a3a1e'),
        'White':dict(body='fbf8f0',back='f6f2e6',neck='fdfbf5',gleam='fffdf8',wing='f7f3e8',bars='f0eadb',flight='f3eee2',thigh='f4efe4',patch='ffffff',quill='f6f1e5',edge='fffdf7',wire='e4dcc8',crest='fbf7ec',bill='d9cbb4',legs='d8b9a2',eyes='5b86a8')},paint,.0105,.021)
    else:a.save({'Blue':dict(body='1d3f86',back='2c7a62',neck='1f55c4',gleam='22a0c8',wing='e4d6ba',bars='4a4034',flight='b4643a',thigh='b79a74',patch='fbf8f0',quill='5b4a3a',edge='7a6650',wire='2b3f6b',crest='2a6fd0',bill='b9ae9a',legs='8f8478',eyes='5a2f18',barb='3f8f55',barb2='7fb04e',shaft='d8c47a',ring='c9a043',ring2='7fbf62',bronze='a5602f',teal='21a9b5',deep='1a2c8c',under='6f5f48'),
        'White':dict(body='fcfaf4',back='f8f5ec',neck='fefdf9',gleam='ffffff',wing='f9f6ee',bars='f1ecdf',flight='f4f0e5',thigh='f6f2e8',patch='ffffff',quill='f6f2e8',edge='fffdf8',wire='e6dfce',crest='fdfaf2',bill='dccdb6',legs='dcbda6',eyes='5b86a8',barb='f6f3ea',barb2='fdfbf6',shaft='fffef9',ring='ece4d0',ring2='fbf8ef',bronze='e3d8bf',teal='f7f2e4',deep='cfc3a8',under='ebe5d6'),
        'Green':dict(body='1f5c46',back='3a7d3f',neck='2f8f58',gleam='8fc04a',wing='2b4f78',bars='24405f',flight='a8683c',thigh='4a4038',patch='f2e08a',quill='54452f',edge='77654a',wire='2f5a3c',crest='3f9a63',bill='6d675d',legs='6f665b',eyes='4a2a16',barb='4c9a48',barb2='a6b843',shaft='e2cd6f',ring='d8b23f',ring2='9ccb58',bronze='b06a2c',teal='2bb0a0',deep='20307c',under='66583d'),
        'Bronze':dict(body='4a3a55',back='6a4d58',neck='5b3f86',gleam='8a62c0',wing='cbb596',bars='6f5644',flight='9c5a3c',thigh='a08468',patch='fbf4e8',quill='5a4640',edge='7c6458',wire='4a3570',crest='7a55b0',bill='b3a692',legs='8c7f74',eyes='4a2a16',barb='8a6a4c',barb2='b58d58',shaft='e6cf9c',ring='d5a860',ring2='c98f9c',bronze='8c4a3c',teal='a77fd0',deep='3d2468',under='63503f')},paint,.0105,.021)

def train(a):
    """One feather is a wedge of the whole fan, with its share of the eyes on it."""
    r=math.radians(REST);along=np.array((0,math.sin(r),-math.cos(r)));face=np.array((0,math.cos(r),math.sin(r)));right=np.array((1.,0,0))
    half=math.radians(SPREAD/MID)*.5*1.12
    for i in range(N):
        t=way(i);long=LONG*(1-.13*abs(t)**2);lift=-.0034*abs(i-MID)-.0010*(i<MID);bone='fan%d'%i
        # Long barbs, thin at the bottom and frayed at the end.
        rows=[0,.10,.22,.36,.50,.64,.78,.90,1.];p=[];which=[];light=[];C=6
        at=lambda u,v:ROOT+along*(.02+long*u)+right*v+face*(lift-.055*math.sin(math.pi*min(1,u))*u)
        for k,u in enumerate(rows):
            w=long*u*math.tan(half)+.010
            for j in range(C+1):
                v=2*j/C-1;fray=(.030 if j%2 else -.012) if k==len(rows)-1 else 0;p.append(at(u+(fray-.030*v*v*(k==len(rows)-1)),w*v));which.append(2 if j==C//2 and k<len(rows)-1 else (k+j)%2);light.append(.62+.42*u+.05*((j+k)%2))
        f=[q for k in range(len(rows)-1) for j in range(C) for q in ([k*(C+1)+j,k*(C+1)+j+1,(k+1)*(C+1)+j],[k*(C+1)+j+1,(k+1)*(C+1)+j+1,(k+1)*(C+1)+j])]
        m=len(p);p=np.array(p);a.add(bone,p,[face]*m,Animal.facing(p,[face]*m,f),dict(names=['barb','barb2','shaft'],which=np.array(which),light=np.array(light)))
        a.add(bone,p-face*.0015,[-face]*m,Animal.facing(p,[-face]*m,f),dict(names=['under','under','shaft'],which=np.array(which),light=np.array(light)))
        # Eyes in rings: more and bigger ones towards the edge.
        spots=[(.955,0,.062)]+([(.80,-.52,.052),(.80,.52,.052)] if i%2==0 else [(.845,0,.054)])+([(.67,0,.046)] if i%2==0 else [(.69,-.5,.044),(.69,.5,.044)])+[(.52,0 if i%2 else -.45,.036),(.38,0,.028)]
        for u,v,r0 in spots:
            c=at(u,v*long*u*math.tan(half));K=12
            for ring,(k,name,up_) in enumerate(((1.,'ring',0),(.82,'ring2',.0),(.66,'bronze',0),(.44,'teal',.05),(.25,'deep',.16))):
                q=[c+face*(.0032+.0011*ring)+along*r0*up_]+[c+face*(.0032+.0011*ring)+along*r0*(up_+k*1.16*math.cos(b)*(1 if name!='deep' else .8))+right*r0*k*.92*math.sin(b) for b in np.linspace(0,math.tau,K,endpoint=False)]
                g=[[0,1+j,1+(j+1)%K] for j in range(K)];a.add(bone,q,[face]*(K+1),Animal.facing(q,[face]*(K+1),g),name,shine=.12)
                if name in ('ring2','bronze'):a.extras[-1]['fine']=True

class Peafowl(Bird):
    """fan is how far up it has gone and how far out, 0 to 1, and what it is doing about it."""
    fan=(0,0);droop=0;wave=None;hen=False
    def start(self,turns,move=(0,0,0),sizes=None):
        turns=dict(turns);n=turns.pop('neck',(0,0,0));turns['neck']=tuple(v*.55 for v in n);turns['neck2']=tuple(v*.45 for v in n);body=turns.get('body',(0,0,0))
        if not self.hen:
            up,out=self.fan
            for i in range(N):
                t=way(i);w=self.wave(i) if self.wave else 0
                # Folded they lie one on top of another, sloping to the ground whatever it is doing.
                low=turn(-(REST+21+self.droop)-body[0]*(1-up),t*3.6,0);high=turn(0,0,-t*SPREAD*out)@turn(REST-9+w,0,0)
                turns['fan%d'%i]=low if up<=0 else blend(low,high,up)
        return super().start(turns,move,sizes)
    def pose(self,fan=(0,0),droop=0,wave=None,**k):
        self.fan=fan;self.droop=droop;self.wave=wave;return super().pose(**k)

def quat(m):
    w=math.sqrt(max(0,1+m[0,0]+m[1,1]+m[2,2]))/2
    if w>1e-3:return np.array((w,(m[2,1]-m[1,2])/(4*w),(m[0,2]-m[2,0])/(4*w),(m[1,0]-m[0,1])/(4*w)))
    x=math.sqrt(max(0,1+m[0,0]-m[1,1]-m[2,2]))/2;return np.array(((m[2,1]-m[1,2])/(4*x),x,(m[0,1]+m[1,0])/(4*x),(m[0,2]+m[2,0])/(4*x)))
def blend(a,b,t):
    p,q=quat(a),quat(b)
    if p@q<0:q=-q
    c=min(1,p@q);h=math.acos(c);v=p if h<1e-4 else (p*math.sin((1-t)*h)+q*math.sin(t*h))/math.sin(h);w,x,y,z=v
    return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])

def motion(key,hen):
    r=Peafowl(key);r.hen=hen;P=r.pose;T=math.tau
    calm=dict(neck=(0,0,0),head=(0,0,0))
    r.clip('stand',160,[(0,P()),(14,P(neck=(-3,-10,0),head=(0,-34,0))),(48,P(neck=(-3,-10,0),head=(2,-40,4))),(56,P(neck=(2,8,0),head=(-4,26,8))),(92,P(neck=(2,8,0),head=(-2,32,8))),(100,P(neck=(6,0,0),head=(0,0,0))),(130,P(neck=(3,0,0),head=(4,8,0)))])
    def go(name,frames,length,lift,duty,body,**extra):
        keys=[]
        for i in range(8):
            t=i/8;f={}
            for s,o in (('L',0),('R',.5)):z,y,u=stride(t+o,length,lift,duty);f[s]=(-.018,y,z,u*56)
            keys.append((round(i*frames/8,2),P(feet=f,**body(t))))
        r.clip(name,frames,keys,pace=length/(duty*frames/24),**extra)
    # The head stays where it is while the rest catches up, and then goes on ahead.
    nod=lambda t,a=1:dict(neck=(12*a*math.cos(t*T*2),0,0),head=(-12*a*math.cos(t*T*2),0,0))
    go('walk',24,.25,.075,.62,lambda t:dict(move=(.012*math.sin(t*T),-.004+.005*math.cos(t*T*2),0),body=(0,4*math.sin(t*T),-3*math.sin(t*T)),droop=1.5*math.cos(t*T*2),**nod(t)))
    go('run',12,.44,.100,.46,lambda t:dict(move=(.010*math.sin(t*T),.006+.014*math.cos(t*T*2),0),body=(8,5*math.sin(t*T),-4*math.sin(t*T)),neck=(26,0,0),head=(-30,0,0),droop=-9+3*math.cos(t*T*2)))
    down=lambda y,b,x=0:P(body=(50,0,0),neck=(118+x,y,0),head=(10,0,0),beak=b,tail=-10)
    r.clip('peck',56,[(0,P(body=(14,0,0),neck=(62,0,0),head=(6,0,0))),(8,down(0,14)),(12,down(0,2)),(17,down(0,2,-12)),(21,down(8,14)),(25,down(8,2)),(34,P(body=(4,0,0),neck=(10,-10,0),head=(0,-24,0),beak=8)),(44,P(body=(4,0,0),neck=(8,-10,0),head=(0,-28,0),beak=0)),(50,P(body=(14,0,0),neck=(60,4,0),head=(6,0,0)))])
    r.clip('preen',120,[(0,P(neck=(20,44,0),head=(50,60,0)))]+[(10+i*9,P(neck=(24+5*(i%2),58,0),head=(60+9*(i%2),70,8*(i%2)),beak=12*(i%2),fold=(0,-6,6))) for i in range(10)]+[(108,P(neck=(8,20,0),head=(10,12,0)))])
    low=dict(move=(0,-.285,0),feet={'L':(0,0,.05),'R':(0,0,.05)},droop=-13)
    r.clip('sit',150,[(0,P(**low,neck=(10,0,0),head=(-6,0,0))),(50,P(**low,neck=(10,10,0),head=(-6,34,0))),(100,P(**low,neck=(12,-10,0),head=(-4,-30,0)))])
    # Up on something, with the train hanging down behind like a curtain.
    up=dict(move=(0,-.285,0),feet={'L':(0,0,.05),'R':(0,0,.05)},droop=26)
    r.clip('roost',150,[(0,P(**up,neck=(2,0,0),head=(0,0,0))),(40,P(**up,neck=(4,10,0),head=(10,34,0))),(90,P(**up,neck=(4,-10,0),head=(12,-30,0))),(120,P(**{**up,'move':(0,-.281,0)},neck=(10,-10,0),head=(0,-20,0)))])
    r.clip('sleep',130,[(0,P(**low,neck=(34,66,0),head=(50,86,0))),(65,P(**{**low,'move':(0,-.280,0)},neck=(36,66,0),head=(50,86,0)))])
    # Heard three streets away. May-AWE, may-AWE.
    cry=lambda b,h=0,**k:P(**{**dict(body=(10,0,0),neck=(18+h,0,0),head=(-24-h,0,0),beak=b,droop=3),**k})
    beat=[(0,P(body=(-4,0,0),neck=(-8,0,0),head=(-6,0,0))),(7,cry(20,-6)),(11,cry(46,8)),(20,cry(42,10)),(25,cry(4,-4)),(30,cry(22,-6)),(34,cry(48,8)),(45,cry(42,10)),(51,cry(4,-6)),(56,cry(22,-4)),(60,cry(50,10)),(76,cry(40,12)),(84,cry(4,0))]
    r.clip('call',96,beat,says=[8,31,57])
    air=dict(body=(-2,0,0),neck=(58,0,0),head=(-44,0,0),tuck=1,droop=-17)
    def flap(t,a=44,up=12,**k):
        s=math.sin(t*T);c=math.cos(t*T);return P(**{**air,**k},move=(0,-.045*s,0),wing=(up+a*s,-4+7*c,-5-22*c-8*s,5+12*max(0,c),-9-25*c,-9*c,5*max(0,c)))
    r.clip('fly',12,[(i*1.5,flap(i/8)) for i in range(8)],pace=6)
    glide=lambda z,w:P(**{**air,'body':(-2,0,z)},wing=(10+w,-2,-8-w*.5,-3,4))
    r.clip('glide',96,[(0,glide(0,0)),(24,glide(3,1.5)),(48,glide(0,-1)),(72,glide(-3,1.5))],pace=6)
    r.clip('hover',10,[(i*1.25,flap(i/8,52,18,body=(-30,0,0),neck=(30,0,0),head=(0,0,0),tuck=.35,tail=20,droop=4)) for i in range(8)])
    r.clip('leap',14,[(0,P(move=(0,-.07,0),body=(-8,0,0),neck=(14,0,0))),(4,P(move=(0,.05,0),body=(-20,0,0),wing=(60,0,10,0,10))),(9,P(move=(0,.09,0),body=(-18,0,0),wing=(-30,4,-10,4,-10))),(13,flap(.2))],loop=False)
    shuffle=lambda t:{s:(-.018,*(lambda z,y,u:(y,z,u*40))(*stride(t+o,.09,.035,.6))) for s,o in (('L',0),('R',.5))}
    if hen:
        r.clip('admire',120,[(0,P(neck=(-6,0,0),head=(0,20,14))),(30,P(neck=(-8,0,0),head=(0,24,18))),(46,P(neck=(-6,0,0),head=(0,-20,-14))),(90,P(neck=(-8,0,0),head=(0,-24,-18)))])
        r.clip('fuss',28,[(i*3.5,P(body=(8,8*math.sin(i*T/8),0),neck=(6+6*(i%2),0,0),head=(-10,14*math.sin(i*T/4),0),beak=16*(i%2),feet=shuffle(i/8),wing=(16+10*(i%2),20,-40,-70,-20))) for i in range(8)])
        return r.save()
    # Up it goes. Slowly, with a rattle, in case anybody was looking somewhere else.
    proud=dict(body=(-6,0,0),neck=(-16,0,0),head=(14,0,0),tail=48)
    ease=lambda t:t*t*(3-2*t)
    rise=lambda t,j=0:P(**{**proud,'body':(-6*t,0,0),'neck':(-16*t,0,0),'head':(14*t,0,0),'tail':48*t},fan=(ease(min(1,t*1.25)),ease(max(0,(t-.15)/.85))),wave=(lambda i:j*math.sin(i*2.1)) if j else None,fold=(0,0,-10*t))
    r.clip('fan_open',44,[(i*3,rise(i/14,2.2*(1 if i%2 else -1)*(i>3))) for i in range(15)]+[(43,rise(1))],loop=False)
    r.clip('fan_shut',30,[(i*2.4,rise(1-i/12)) for i in range(13)],loop=False)
    full=dict(fan=(1,1))
    ripple=lambda t,a:(lambda i:a*math.sin(t*T-i*.62))
    r.clip('fan',96,[(i*4,P(**{**proud,**full,'head':(14,16*math.sin(i*T/24),0)},move=(0,.002*math.sin(i*T/12),0),wave=ripple(i/12,1.8))) for i in range(24)])
    # Every feather at once, so that the whole thing hums.
    r.clip('fan_rattle',12,[(i*.75,P(**{**proud,**full,'body':(-8,2.5*(1 if i%2 else -1),0)},fold=(0,0,-14+8*(i%2)),wave=(lambda k:lambda j:3.2*(1 if (j+k)%2 else -1))(i))) for i in range(16)])
    go('fan_walk',30,.13,.060,.64,lambda t:dict(**proud,**full,move=(.010*math.sin(t*T),0,0),wave=ripple(t,2.4)))
    r.clip('fan_turn',36,[(i*4.5,P(**{**proud,**full,'body':(-6,5*math.sin(i*T/8),0)},feet=shuffle(i/8),wave=ripple(i/8,2.4))) for i in range(8)])
    r.clip('fan_call',96,[(f,P(**full,body=(-2,0,0),neck=(6+(8 if 0<k<12 else 0),0,0),head=(-20 if 0<k<12 else 0,0,0),tail=48,beak=[0,20,46,42,4,22,48,42,4,22,50,40,4][k],wave=ripple(f/24,2.6))) for k,(f,_) in enumerate(beat)],says=[8,31,57])
    # A bow, with the fan coming down over the top of it like an umbrella.
    r.clip('fan_bow',60,[(0,P(**proud,**full)),(16,P(**{**proud,'body':(20,0,0),'neck':(30,0,0),'head':(10,0,0)},**full,wave=lambda i:10)),(34,P(**{**proud,'body':(22,0,0),'neck':(32,0,0),'head':(14,0,0)},**full,wave=lambda i:14)),(50,P(**proud,**full))])
    r.save()

if __name__=='__main__':
    for key,hen in (('peacock',False),('peahen',True)):
        if 'moves' not in sys.argv:bird(key,hen)
        motion(key,hen)
