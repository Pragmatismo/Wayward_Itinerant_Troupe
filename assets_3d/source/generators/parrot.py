"""Parrots, macaws and budgies, and how they move. One body in several coats, and a budgie is a small one.

They stand very upright on anything thin, hold things up in one foot to look at them, hang by their
toes and undo latches.
"""
import math
import sys
import numpy as np
from animal_kit import Animal,mix,noise,rgb,step
from animal_motion import Bird,S,stride

def hooked(a,bone,rings,tip):
    """Half a beak, as one piece. The last of it, from tip on, is the colour of the hook."""
    k=14;p=[];n=[];w=[]
    for i,(c,r) in enumerate(rings):
        d=rings[min(i+1,len(rings)-1)][0]-rings[max(i-1,0)][0];d=d/np.linalg.norm(d);v=np.cross(d,(1.,0,0))
        for j in range(k):t=j/k*math.tau;o=np.array((math.cos(t)*.74,0,0))+v*math.sin(t)*1.06;p.append(c+o*r);n.append(o/np.linalg.norm(o));w.append(1 if i>=tip else 0)
    f=[t for i in range(len(rings)-1) for j in range(k) for t in ([i*k+j,i*k+(j+1)%k,(i+1)*k+j],[i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j])]
    a.add(bone,p,n,Animal.facing(p,n,f),dict(names=['bill','hook'],which=np.array(w),light=np.ones(len(p))),shine=.35)

def body():
    a=Animal('parrot')
    a.bone('root',None,0,0,0);a.bone('body','root',0,.150,-.008);a.bone('neck','body',0,.176,.062);a.bone('head','neck',0,.212,.100);a.bone('beak','head',0,.203,.128);a.bone('tail','body',0,.152,-.098)
    a.pair('thigh','body',.026,.118,.002,False);a.pair('shank','thigh',.027,.062,-.010);a.pair('foot','shank',.027,.012,.0)
    a.pair('fold','body',.040,.172,.046,False);a.pair('wing','body',.034,.178,.036,False);a.pair('wrist','wing',.150,.178,.050);a.pair('tip','wrist',.285,.178,.024)
    a.cone('body',(0,.150,.036),(0,.148,-.040),.050,.045,k=.03);a.cone('body',(0,.148,-.045),(0,.153,-.110),.038,.018,k=.03);a.ball('body',(0,.144,.038),(.047,.049,.045),tag='breast',k=.03)
    a.cone('neck',(0,.168,.048),(0,.208,.094),.043,.036,tag='neck',k=.03);a.ball('head',(0,.224,.106),(.036,.037,.039),tag='head',k=.025);a.both(a.ball,'head',(.014,.216,.122),(.023,.022,.020),tag='cheek',k=.014)
    a.both(a.cone,'thigh',(.024,.118,.004),(.027,.072,-.008),.022,.011,group='thigh',k=.015)
    a.both(a.cone,'fold',(.043,.170,.048),(.043,.160,-.046),.024,.026,group='fold',flat=(.50,1.25,1),k=.018);a.both(a.cone,'fold',(.042,.158,-.046),(.013,.162,-.170),.025,.007,group='fold',flat=(.50,1.0,1),k=.018)
    # A beak that could have your finger off, and would.
    curve=lambda t:(np.array((0,.2215-.016*t-.027*t*t,.130+.040*math.sin(t*1.75))),.0178*(1-t)**.62+.0006)
    hooked(a,'head',[curve(t) for t in (0,.12,.26,.4,.54,.68,.8,.9,.97,1)],6)
    hooked(a,'beak',[(np.array((0,.2010-.011*math.sin(t*2.2),.126+.032*t)),.0128*(1-t)**.5+.0006) for t in (0,.2,.4,.6,.8,1)],0)
    for s in (1,-1):
        L='L' if s>0 else 'R'
        a.eye('head',np.array((s*.0325,.2310,.1180)),.0078,(s*1,.05,.40),'eyes','round',size=.95)
        a.tube('shank_'+L,(s*.027,.072,-.008),(s*.027,.012,.0),.0062,.0058,'legs',7);f=np.array((s*.027,.0075,.0))
        for v in ((-.011,-.002,.034),(.011,-.002,.032),(-.010,-.002,-.028),(.011,-.002,-.026)):a.tube('foot_'+L,f,f+np.array(v),.0052,.0036,'legs',6)
        # The open wing, in three broad bands.
        U,V=22,7;p=[];which=[[],[]];light=[[],[]];bones={k:[] for k in ('wing_'+L,'wrist_'+L,'tip_'+L)}
        for i in range(U+1):
            u=i/U;x=.030+.400*u;lead=.058+.024*math.sin(min(1,u/.36)*math.pi/2)-.115*max(0,u-.42)**1.4*1.9;chord=(.128-.014*u)*(1 if u<.58 else 1-.80*((u-.58)/.42)**1.8)
            for j in range(V+1):
                v=j/V;finger=.020*abs(math.sin(u*math.pi*(9 if u<.6 else 13)))*(u>.06)*(j==V);p.append((s*x,.178+.010*math.sin(math.pi*v)*(1-.7*u)-.004*v,lead-chord*v-finger))
                k=v+u*.34;which[0].append(0 if k<.40 else 1 if k<.72 else 2);light[0].append(1-.10*(int(u*22)%2));which[1].append(3 if v>.35 else 0);light[1].append(.92)
                k=np.clip((x-.128)/.045,0,1);m=np.clip((x-.262)/.045,0,1);bones['wing_'+L].append(1-k);bones['wrist_'+L].append(k*(1-m));bones['tip_'+L].append(k*m)
        q=lambda i,j:i*(V+1)+j;f=[t for i in range(U) for j in range(V) for t in ([q(i,j),q(i+1,j),q(i,j+1)],[q(i+1,j),q(i+1,j+1),q(i,j+1)])]
        p=np.array(p);bones={k:np.array(v) for k,v in bones.items()}
        for side,(lift,normal) in enumerate(((.0024,(0,1,0)),(-.0024,(0,-1,0)))):
            P=p+np.array((0,1,0))*lift*np.sin(np.linspace(0,1,V+1)*math.pi).reshape(1,-1).repeat(U+1,0).reshape(-1,1);N=[normal]*len(p);a.add(bones,P,N,Animal.facing(P,N,f),dict(names=['back','band','flight','under'],which=np.array(which[side]),light=np.array(light[side])))
    # A tail longer than the rest of it put together, the middle two longest.
    for i,(x,long) in enumerate(((0,.330),(-.010,.300),(.010,.300),(-.018,.235),(.018,.235),(-.025,.165),(.025,.165))):
        y=.1535-.0016*i;w=.0150;p=[];n=[]
        for u in (0,.3,.7,.92,1.):
            half=w*(1-.25*u)*(1 if u<.95 else .30)
            for v in (-1,1):p.append((x*(1+u*1.1)+half*v,y-.006*u,-.095-long*u));n.append((0,1,0))
        f=[t for k in range(4) for t in ([2*k,2*k+1,2*k+2],[2*k+1,2*k+3,2*k+2])];a.add('tail',p,n,Animal.facing(p,n,f),dict(names=['tail','tailtip'],which=np.array([0]*6+[1]*4),light=np.array([1-.07*(i%2)]*10)),double=True)
    def paint(p,n,tag,c):
        x,y,z=p.T;o=np.tile(rgb(c['body']),(len(p),1));w=noise(p,90,3)
        o=mix(o,rgb(c['breast']),(tag=='breast')*1.);o=mix(o,rgb(c['breast']),(tag=='body')*step(.1,-.4,n[:,1]))
        o=mix(o,rgb(c['back']),(tag=='body')*step(.45,.8,n[:,1])*(z<.03));o[tag=='neck']=rgb(c['neck']);o=mix(o,rgb(c['breast']),(tag=='neck')*step(-.05,-.6,n[:,1])*.8)
        head=tag=='head';o[head]=rgb(c['head']);o=mix(o,rgb(c.get('crown',c['head'])),head*step(.238,.246,y)*step(.085,.10,z))
        ch=tag=='cheek';o[ch]=rgb(c['cheek'])
        # Lines of tiny feathers on a bare face, like a grandmother's writing.
        if c.get('lines'):o=mix(o,rgb(c['lines']),ch*step(.55,.9,np.sin(y*1500+z*260))*step(.018,.026,np.abs(x)))
        f=tag=='fold';o[f]=rgb(c['back']);o=mix(o,rgb(c['band']),f*step(-.004,-.012,z+.006*w));o=mix(o,rgb(c['flight']),f*step(-.050,-.058,z+.006*w))
        if c.get('bars'):o=mix(o,rgb(c['bars']),np.isin(tag,('fold','neck'))*step(.1,.7,np.sin(z*330+y*120)))
        return o*(1+.05*noise(p,260,8)[:,None])
    grey='4a4644'
    a.save({'Scarlet macaw':dict(body='d2332b',breast='d83a2f',neck='d2332b',head='d2332b',cheek='f6eee2',lines='c8453a',back='cf3029',band='f2b52e',flight='2a63b5',under='c8403a',tail='cf3530',tailtip='3b6bb8',bill='f0e4cc',hook='332e2c',legs=grey,eyes='f0e2a0'),
        'Blue and gold macaw':dict(body='f0a92a',breast='f2ae2c',neck='2f86c9',head='2f86c9',crown='55b06a',cheek='f7f2e8',lines='3a3430',back='2a7cc4',band='2f86cf',flight='2350a5',under='e3b13c',tail='2a72bd',tailtip='2450a0',bill='35302f',hook='262221',legs=grey,eyes='efe6b8'),
        'Hyacinth macaw':dict(body='2c49b8',breast='2f4dc0',neck='2f50c6',head='3054cc',cheek='2f50c6',back='2743ad',band='2a48b6',flight='20368f',under='3c4a76',tail='2743ad',tailtip='1e338a',bill='2b2828',hook='f0c530',legs='3c3a3e',eyes='2a1c14'),
        'African grey':dict(body='a5a9b0',breast='b4b8be',neck='9a9ea6',head='a9adb4',cheek='dfe0e0',back='8c9099',band='83878f',flight='5f636c',under='9a9ea6',tail='c23a34',tailtip='a42e2a',bill='2c2a2c',hook='2c2a2c',legs='5d5c60',eyes='efe2a6'),
        'Green amazon':dict(body='4f9f45',breast='6cb356',neck='57a84a',head='5aae4c',crown='f2c93c',cheek='64b455',back='428f3d',band='4a9a42',flight='2f5f9e',under='5c9f58',tail='4a9a42',tailtip='c9cc4a',bill='d8cdb6',hook='5b5350',legs='8a8580',eyes='e2802e'),
        'Green budgie':dict(body='6cc04a',breast='74c94f',neck='d8cf4a',head='f2e052',cheek='f2e052',back='b9b23e',band='c8c04a',flight='4a4f3e',under='8fc77a',bars='3c3d2c',tail='2c5f9e',tailtip='234e86',bill='d9c48c',hook='c9b47c',legs='c89a92',eyes='241c18'),
        'Blue budgie':dict(body='5fb0dd',breast='69b9e6',neck='dfe5ea',head='f7f7f2',cheek='f7f7f2',back='b8c2ca',band='c5ced5',flight='474d56',under='8cc4e2',bars='3b4048',tail='2c4f9e',tailtip='233f86',bill='d9c9a0',hook='c9b890',legs='c89aa0',eyes='241c20'),
        'Yellow budgie':dict(body='f2d93c',breast='f5df48',neck='f5e25a',head='f8ea70',cheek='f8ea70',back='f0e27a',band='f5ea94',flight='f8f2c4',under='f5e88a',tail='f2ecc0',tailtip='f8f4dc',bill='e6b25a',hook='d9a24c',legs='e2a096',eyes='7a1f24')},paint,.0044,.0090)


def motion():
    r=Bird('parrot');P=r.pose;T=math.tau
    # On the ground it leans and keeps its tail out of the way. On anything thin it is bolt upright and the tail hangs.
    low=lambda k=0,**o:P(**{**dict(move=(0,-.016,0),body=(-24,0,0),neck=(18,0,0),head=(4,0,0),tail=17+k),**o})
    up=lambda y=0,x=0,z=0,b=0,n=0,**o:P(**{**dict(move=(0,-.026,0),body=(-56+b,0,0),neck=(38+n,y*.3,0),head=(16+x,y,z),tail=-4,feet={'L':(-.004,0,.0,0),'R':(-.004,0,.0,0)}),**o})
    r.clip('stand',150,[(0,low()),(12,low(head=(4,-38,0))),(38,low(head=(0,-42,-26))),(50,low(head=(6,26,0))),(78,low(head=(-2,30,38))),(92,low(head=(-2,30,38))),(104,low(neck=(14,0,0))),(130,low(head=(10,8,-10)))])
    r.clip('roost',200,[(0,up()),(14,up(-44)),(44,up(-48,-4,-22)),(54,up(-20,8)),(64,up(40)),(96,up(44,-6,34)),(112,up(40,-6,30)),(124,up(0,18,n=10)),(150,up(6,20,-8,n=12)),(166,up(0)),(184,up(-10,2,6))])
    def steps(name,frames,length,lift,duty,bend):
        keys=[]
        for i in range(8):
            t=i/8;f={}
            for s,o in (('L',0),('R',.5)):
                z,y,u=stride(t+o,length,lift,duty);f[s]=(-.010,y,z,u*48)
            keys.append((i*frames/8,low(move=(.012*math.sin(t*T),.003*math.cos(t*T*2),0),body=(bend,10*math.sin(t*T),-13*math.sin(t*T)),neck=(14+4*math.cos(t*T*2),0,6*math.sin(t*T)),head=(8-4*math.cos(t*T*2),-9*math.sin(t*T),0),feet=f)))
        r.clip(name,frames,keys,pace=length/(duty*frames/24))
    steps('walk',18,.090,.024,.6,-22);steps('run',9,.135,.034,.5,-14)
    dip=lambda b,x=0,y=0:P(body=(14,0,0),neck=(66,y,0),head=(34+x,0,0),beak=b,tail=-8)
    r.clip('peck',44,[(0,dip(4,-26)),(6,dip(16)),(10,dip(2)),(18,dip(8,-22,12)),(26,dip(16,0,12)),(30,dip(2,0,12)),(38,dip(6,-18))])
    # Wings half out, and the whole street told.
    yell=lambda b,h,w:P(move=(0,-.002,0),body=(-44+h,0,0),neck=(18+h,0,0),head=(-8+h,0,0),beak=b,tail=6,wing=(28+w,-18,-38,-54,-30))
    r.clip('call',56,[(0,yell(6,6,-10)),(6,yell(34,-4,10)),(12,yell(28,0,-4)),(17,yell(36,-6,14)),(23,yell(26,0,-6)),(28,yell(36,-6,14)),(34,yell(8,6,-8)),(42,yell(30,-2,6)),(49,yell(10,4,-8))],says=[5,16,27,41])
    say=lambda b,y,z,n=0:up(y,-2,z,n=n,beak=b)
    r.clip('talk',72,[(0,say(0,-14,-20)),(5,say(20,-16,-22)),(9,say(4,-16,-22,3)),(14,say(24,-12,-18)),(18,say(6,-10,-16,3)),(24,say(20,10,14)),(29,say(2,18,20)),(44,say(0,26,34)),(50,say(22,20,28)),(54,say(4,20,28,3)),(60,say(20,6,8)),(66,say(0,0,0))],says=[4,13,49])
    r.clip('preen',110,[(0,up(50,30,n=12))]+[(10+i*9,up(70,46+10*(i%2),8*(i%2),n=16+4*(i%2),beak=12*(i%2),fold=(0,-7,8))) for i in range(9)]+[(99,up(20,6))])
    # One foot up to have a good look at it, and then take it to bits.
    hold=lambda i:P(move=(.008,-.006,0),body=(-52,0,-5),neck=(40+3*(i%2),0,0),head=(30+8*(i%2),-6,10*(-1)**(i//3)),beak=16*(i%2),tail=-2,feet={'L':(-.016,0,.0,0),'R':(-.012,.118,.092,-50)})
    r.clip('eat',48,[(i*4,hold(i)) for i in range(12)])
    r.clip('sit',140,[(0,low(move=(0,-.048,0),body=(-16,0,0),tail=13)),(50,low(move=(0,-.048,0),body=(-16,0,0),tail=13,head=(6,36,12))),(100,low(move=(0,-.048,0),body=(-16,0,0),tail=13,head=(6,-30,-14)))])
    r.clip('sleep',120,[(0,up(0,0,move=(0,-.016,0),b=8,n=0,neck=(20,80,0),head=(34,78,0))),(60,up(0,0,move=(0,-.013,0),b=7,n=0,neck=(21,80,0),head=(34,78,0)))])
    # To the beat, whether there is one or not.
    def jive(i):
        d=i%2;side=(-1)**(i//2);return up(18*side*(1-d),-10+44*d,10*side,b=4+10*d,n=-24+40*d,move=(.014*side,-.004-.022*d,0),feet={'L':(-.002,.034*(1-d)*(side>0),0,26*(1-d)*(side>0)),'R':(-.002,.034*(1-d)*(side<0),0,26*(1-d)*(side<0))},beak=14*(1-d))
    r.clip('bob',48,[(i*6,jive(i)) for i in range(8)])
    # By the toes, to see what it is all like the other way up.
    def under(i):
        k=math.sin(i*T/8);p=P(body=(-30+6*k,0,0),neck=(8,0,0),head=(-22,34*k,24*k),tail=24,feet={'L':(0,0,0,0),'R':(0,0,0,0)});p['root']=[0,0,180+7*k,0,0,0,1];return p
    r.clip('dangle',80,[(i*10,under(i)) for i in range(8)])
    # A latch is only a question of patience.
    pick=lambda i,b:P(move=(0,-.004,.010),body=(-30,0,6*(-1)**i),neck=(46+8*(i%2),0,0),head=(22-14*(i%2),10*(-1)**i,40*(-1)**i),beak=b,tail=12)
    r.clip('unlatch',60,[(0,low(neck=(30,0,0)))]+[(8+i*6,pick(i,4+12*(i%2))) for i in range(7)]+[(54,P(body=(-40,0,0),neck=(6,0,0),head=(-14,0,0),tail=14,beak=10))],loop=False)
    air=dict(body=(-4,0,0),neck=(34,0,0),head=(-24,0,0),tail=2,tuck=1)
    def flap(t,a=52,lift=12,**k):
        s=math.sin(t*T);c=math.cos(t*T);return P(**{**air,**k},move=(0,-.016*s,0),wing=(lift+a*s,-4+8*c,-6-22*c-8*s,6+14*max(0,c),-10-26*c,-10*c,6*max(0,c)))
    r.clip('fly',8,[(i,flap(i/8)) for i in range(8)],pace=7)
    glide=lambda z,w:P(**{**air,'body':(-3,0,z)},wing=(10+w,-3,-9-w*.5,-4,-6))
    r.clip('glide',72,[(0,glide(0,0)),(18,glide(4,1.5)),(36,glide(0,-1)),(54,glide(-4,1.5))],pace=6)
    r.clip('hover',7,[(i*7/8,flap(i/8,58,18,body=(-42,0,0),neck=(46,0,0),head=(2,0,0),tuck=.3,tail=-14)) for i in range(8)])
    flutter=lambda t:P(move=(0,.004*math.sin(t*T),0),body=(-50,0,0),neck=(28,0,0),head=(8,0,0),tail=-2,wing=(14+58*math.sin(t*T),-4,-10-20*math.cos(t*T),4,-10-20*math.cos(t*T)),beak=12)
    r.clip('flap',32,[(i,flutter(i/8)) for i in range(32)])
    r.clip('leap',10,[(0,P(move=(0,-.020,0),body=(-20,0,0),neck=(18,0,0))),(3,P(move=(0,.02,0),body=(-34,0,0),neck=(20,0,0),wing=(64,0,10,0,10))),(6,P(move=(0,.04,0),body=(-30,0,0),neck=(20,0,0),wing=(-30,4,-10,4,-10))),(9,flap(.2))],loop=False)
    r.save()

if __name__=='__main__':
    if 'moves' not in sys.argv:body()
    motion()
