"""A rabbit and a tortoise, and how they move. Both have a cat's joints, in quite different places."""
import math
import sys
import numpy as np
from animal_kit import Animal,mix,noise,rgb,step
from animal_motion import Four,S,stride

# ------------------------------------------------------------------ a rabbit
def rabbit_body():
    a=Animal('rabbit')
    a.bone('root',None,0,0,0);a.bone('hips','root',0,.115,-.070);a.bone('spine','hips',0,.125,-.020);a.bone('chest','spine',0,.115,.035);a.bone('neck','chest',0,.130,.075);a.bone('head','neck',0,.160,.105);a.bone('jaw','head',0,.146,.122)
    a.pair('ear','head',.014,.192,.092,False)
    a.pair('arm','chest',.022,.095,.066,False);a.pair('fore','arm',.024,.056,.056);a.pair('paw','fore',.022,.016,.066)
    a.pair('thigh','hips',.030,.108,-.062,False);a.pair('shin','thigh',.040,.070,-.014);a.pair('hock','shin',.034,.034,-.078);a.pair('toe','hock',.033,.010,-.020);a.bone('tail1','hips',0,.108,-.132)
    a.ball('hips',(0,.104,-.072),(.058,.068,.070),k=.05);a.cone('spine',(0,.108,-.045),(0,.104,.020),.058,.050,k=.04);a.cone('chest',(0,.100,.025),(0,.112,.066),.046,.038,k=.03);a.cone('neck',(0,.118,.066),(0,.152,.100),.034,.030,k=.03)
    a.ball('head',(0,.168,.112),(.034,.033,.041),tag='head',k=.02);a.both(a.ball,'head',(.014,.157,.133),(.019,.018,.020),tag='head',k=.014);a.both(a.ball,'head',(.007,.1525,.1485),(.0095,.0085,.0085),tag='muzzle',k=.008);a.ball('jaw',(0,.1435,.140),(.0085,.006,.010),tag='muzzle',k=.007)
    for p,q,r0,r1 in (((.014,.188,.092),(.021,.235,.078),.0115,.0150),((.021,.235,.078),(.026,.283,.066),.0150,.0045)):a.both(a.cone,'ear',p,q,r0,r1,flat=(1,1,.46),group='ear',k=.010)
    for s in (1,-1):a.cut((s*.0150,.200,.0975),(s*.0225,.252,.0835),.0056,.0030,flat=(1,1,.6))
    a.both(a.cone,'arm',(.022,.100,.064),(.024,.058,.057),.021,.0135,group='fore',k=.014);a.both(a.cone,'fore',(.024,.056,.057),(.022,.018,.066),.0130,.0095,group='fore',k=.010);a.both(a.ball,'paw',(.022,.0095,.074),(.0105,.0090,.0155),group='fore',tag='paw',k=.008)
    a.both(a.ball,'thigh',(.040,.086,-.050),(.026,.044,.046),group='hind',k=.025);a.both(a.cone,'shin',(.040,.066,-.026),(.034,.034,-.074),.021,.0125,group='hind',k=.014);a.both(a.cone,'hock',(.034,.020,-.076),(.033,.011,-.026),.0125,.0105,group='hind',tag='paw',k=.010);a.both(a.ball,'toe',(.033,.0095,-.004),(.0120,.0088,.020),group='hind',tag='paw',k=.008)
    a.ball('tail1',(0,.112,-.146),(.021,.023,.019),group='tail',k=.010)
    for s in (1,-1):
        a.eye('head',np.array((s*.0275,.1755,.1215)),.0085,(s*1,.10,.42),'eyes','round',size=1.05)
        for i in range(3):q=np.array((s*.010,.1535-.003*i,.1535));e=q+np.array((s*.040,.006-.008*i,-.004));a.tube('head',q,e,.0005,.0002,'f3efe6',3,cap=False);a.extras[-1]['fine']=True
    a.tube('head',(0,.1585,.1555),(0,.1565,.1595),.0042,.0026,'nose',8,(1,.7),.3)
    for s in (1,-1):a.tube('head',(s*.0016,.1465,.1525),(s*.0016,.1400,.1525),.0017,.0017,'f6f1e2',5,shine=.3)
    def paint(p,n,tag,c):
        x,y,z=p.T;w=noise(p,55,3);o=np.tile(rgb(c['base']),(len(p),1));head=np.isin(tag,('head','muzzle','ear'));leg=np.isin(tag,('fore','hind','paw'))
        o=mix(o,rgb(c['pale']),step(.20,-.70,n[:,1]+.25*w)*(tag=='body')*.9);o=mix(o,rgb(c['pale']),(tag=='muzzle')*.8)
        if 'belt' in c:
            # As if it had been dipped.
            b=rgb(c['belt']);o=mix(o,b,step(-.006,.004,z+.006*w)*(~head)*1.);o=mix(o,b,(tag=='paw')*1.);o=mix(o,b,(np.isin(tag,('head','muzzle')))*step(.016,.009,np.abs(x)-.25*np.maximum(.158-y,0))*(z>.10));o=mix(o,b,(tag=='muzzle')*1.)
        o[tag=='tail']=rgb(c['tail']);o=mix(o,rgb('e2a49c'),(tag=='ear')*step(.2,.6,n[:,2])*.6)
        return o*(1+.05*noise(p,240,8)[:,None])
    a.save({'White':dict(base='f7f4ec',pale='fdfbf6',tail='ffffff',eyes='c94a4c',nose='e59a98'),'Brown':dict(base='9c7a58',pale='d9c4a4',tail='f3ecdd',eyes='3a2418',nose='7a5048'),'Dutch':dict(base='3c383d',pale='4a464c',belt='f8f4ea',tail='3c383d',eyes='2a1c16',nose='8f6a66'),'Grey':dict(base='8f939a',pale='bfc3c8',tail='eef0f0',eyes='33384a',nose='6a686e'),'Ginger':dict(base='d49a5c',pale='f2dcb8',tail='fbf3e4',eyes='5a3418',nose='d68f80')},paint,.0042,.0085)

def rabbit():
    r=Four('rabbit');P=r.pose;T=math.tau;alert=-4;back=34
    # The nose is never still.
    sniff=lambda i:2.2*(i%2)
    r.clip('stand',96,[(i*6,P(move=(0,-.001+.001*math.sin(i*T/8),0),neck=2,head=(2+sniff(i),10*math.sin(i*T/16),0),ears=alert+8*(i%8==5))) for i in range(16)])
    def hop(name,frames,length,high,lean,ears,pace):
        keys=[]
        for i in range(8):
            t=i/8;up=max(0,math.sin(t*T));f={}
            for s in 'LR':
                z,y,u=stride(t+.02*(s=='L'),length,high*.8,.42);f['B'+s]=(.004,y,z+.01,u*40);z,y,u=stride(t+.52+.08*(s=='L'),length*.7,high*.7,.46);f['F'+s]=(0,y,z,u*40)
            keys.append((i*frames/8,P(move=(0,-.004+high*.55*up,0),hips=lean*math.cos(t*T+.3),spine=-lean*1.1*math.cos(t*T+.3),chest=-lean*.5*math.cos(t*T+.3),neck=4+lean*.5*math.cos(t*T),head=(2,0,0),ears=ears+14*math.cos(t*T),feet=f)))
        r.clip(name,frames,keys,pace=pace)
    hop('walk',16,.14,.040,14,6,.50);hop('run',9,.34,.085,26,30,2.5)
    up=dict(move=(0,.010,-.020),hips=-58,spine=-6,chest=4,neck=26,hock=10,feet={'FL':(-.006,.118,.004,60),'FR':(-.006,.118,.004,60),'BL':(.004,0,.018,0),'BR':(.004,0,.018,0)})
    r.clip('sit',144,[(0,P(**up,head=(34,0,0),ears=alert)),(20,P(**up,head=(32,-38,0),ears=alert-4)),(56,P(**up,head=(34,-40,4),ears=alert)),(72,P(**up,head=(30,34,0),ears=alert-4)),(108,P(**up,head=(33,38,-4),ears=alert)),(126,P(**up,head=(34,0,0),ears=10))])
    loaf=dict(move=(0,-.026,0),hips=4,chest=-2,feet={'FL':(-.004,.006,-.014,-20),'FR':(-.004,.006,-.014,-20),'BL':(.006,0,.014,0),'BR':(.006,0,.014,0)},neck=-6)
    r.clip('lie',120,[(i*15,P(**loaf,head=(4+sniff(i),6*math.sin(i*T/8),0),ears=back+4*math.sin(i*T/8))) for i in range(8)]);r.clip('sleep',120,[(0,P(**loaf,head=(10,0,0),ears=46)),(60,P(**{**loaf,'chest':-1},head=(11,0,0),ears=46))])
    wash=lambda h:P(**{**up,'feet':{**up['feet'],'FL':(-.012,.128+h,.046,70),'FR':(-.012,.128+h,.046,70)}},head=(44-h*260,0,0),ears=12)
    r.clip('groom',64,[(0,wash(0))]+[(6+i*6,wash(.034*(i%2))) for i in range(9)])
    r.clip('sniff',48,[(i*6,P(move=(0,-.006,.006),chest=6,neck=22+4*(i%2),head=(10+sniff(i),12*math.sin(i*T/8),0),ears=12)) for i in range(8)])
    r.clip('eat',32,[(i*4,P(move=(0,-.008,.004),chest=8,neck=34,head=(18+3*(i%2),0,0),jaw=12*(i%2),ears=16)) for i in range(8)])
    r.clip('stretch',60,[(0,P()),(20,P(move=(0,-.018,-.022),hips=16,spine=8,chest=-4,neck=-14,head=(-8,0,0),ears=30,feet={'FL':(0,0,.050),'FR':(0,0,.050)})),(38,P(move=(0,-.018,-.024),hips=17,spine=8,chest=-4,neck=-18,head=(-10,0,0),ears=36,jaw=18,feet={'FL':(0,0,.052),'FR':(0,0,.052)})),(59,P())],loop=False)
    # A kick at nothing, halfway up, for joy.
    r.clip('zoom_kick',18,[(0,P()),(3,P(move=(0,-.030,0),chest=8,ears=20)),(7,P(move=(.01,.110,0),yaw=50,roll=24,bend=12,ears=-16,feet={'BL':(.01,.10,-.07,60),'BR':(.01,.13,-.05,60),'FL':(0,.10,.02,30),'FR':(0,.10,.02,30)})),(11,P(move=(.01,.100,0),yaw=120,roll=-20,bend=-12,ears=34,feet={'BL':(.01,.13,-.05,60),'BR':(.01,.10,-.07,60),'FL':(0,.09,.02,30),'FR':(0,.09,.02,30)})),(17,P(yaw=180))],loop=False)
    thump=lambda y:P(**{**up,'move':(0,-.020,-.012),'hips':-30,'feet':{**up['feet'],'FL':(0,0,0),'FR':(0,0,0),'BL':(.004,y,.01,0),'BR':(.004,y,.01,0)},'neck':16},head=(14,0,0),ears=alert-6)
    r.clip('thump',40,[(0,thump(0)),(4,thump(.036)),(6,thump(0)),(14,thump(0)),(18,thump(.036)),(20,thump(0)),(39,thump(0))],says=[6,20])
    r.clip('leap',14,[(0,P()),(3,P(move=(0,-.030,-.01),hips=-8,chest=8,ears=20)),(7,P(move=(0,.030,.02),hips=-16,spine=-6,ears=34,feet={'FL':(0,.06,.05,40),'FR':(0,.06,.05,40),'BL':(0,.01,-.09,60),'BR':(0,.01,-.09,60)})),(13,P())],loop=False)
    r.save()

# ------------------------------------------------------------------ and something slower
def tortoise_body():
    a=Animal('tortoise')
    a.bone('root',None,0,0,0);a.bone('hips','root',0,.075,-.050);a.bone('spine','hips',0,.080,-.010);a.bone('chest','spine',0,.080,.040);a.bone('neck','chest',0,.066,.090);a.bone('head','neck',0,.080,.140);a.bone('jaw','head',0,.074,.146)
    a.pair('ear','head',.010,.088,.140,False)
    a.pair('arm','chest',.060,.062,.074,False);a.pair('fore','arm',.082,.040,.084);a.pair('paw','fore',.080,.012,.088)
    a.pair('thigh','hips',.056,.060,-.066,False);a.pair('shin','thigh',.074,.040,-.068);a.pair('hock','shin',.074,.024,-.088);a.pair('toe','hock',.074,.009,-.082);a.bone('tail1','hips',0,.050,-.120)
    a.cone('neck',(0,.064,.070),(0,.076,.136),.026,.021,tag='skin',k=.02);a.ball('head',(0,.083,.150),(.021,.019,.027),tag='skin',k=.014);a.ball('jaw',(0,.075,.153),(.015,.008,.021),tag='skin',k=.008)
    a.ball('spine',(0,.055,0),(.092,.022,.124),tag='under',k=.02)
    a.both(a.cone,'arm',(.056,.060,.070),(.081,.040,.083),.027,.021,group='fore',k=.014);a.both(a.cone,'fore',(.081,.040,.083),(.080,.014,.088),.020,.018,group='fore',k=.010);a.both(a.ball,'paw',(.080,.010,.092),(.019,.010,.021),group='fore',k=.008)
    a.both(a.cone,'thigh',(.054,.058,-.064),(.073,.040,-.068),.026,.021,group='hind',k=.014);a.both(a.cone,'shin',(.073,.040,-.068),(.074,.022,-.086),.020,.017,group='hind',k=.010);a.both(a.ball,'toe',(.074,.010,-.080),(.018,.010,.019),group='hind',k=.008)
    a.cone('tail1',(0,.052,-.112),(0,.036,-.140),.011,.004,group='tail',k=.008)
    for s in (1,-1):
        a.eye('head',np.array((s*.0165,.0880,.1600)),.0054,(s*1,.15,.55),'eyes','round',size=1.)
        L='L' if s>0 else 'R'
        for i in range(4):a.tube('paw_'+L,(s*(.068+.008*i),.007,.108),(s*(.067+.0085*i),.004,.117),.0032,.0012,'claw',5)
    # Plates, each one a low hill of its own: a row down the middle, a row each side and a rim.
    R,F=28,48;p=[];n=[];f=[];at=[]
    wide,long,high=.106,.142,.104
    for i in range(R+1):
        t=i/R*math.pi*.5
        for j in range(F):
            q=j/F*math.tau;ring=math.sin(t);x=wide*ring*math.sin(q);z=long*ring*math.cos(q);y=.056+high*math.cos(t)**.80*(1-.05*math.cos(q)*ring);at.append((x/wide,z/long,t));p.append((x,y,z));n.append((x/wide**2,(y-.05)/high**2,z/long**2))
    for i in range(R):
        for j in range(F):k=(j+1)%F;f+=[[i*F+j,i*F+k,(i+1)*F+j],[i*F+k,(i+1)*F+k,(i+1)*F+j]]
    p=np.array(p);n=np.array(n);n/=np.linalg.norm(n,axis=1,keepdims=True);at=np.array(at)
    seeds=[(0,z) for z in (-.66,-.33,0,.33,.66)]+[(s*.52,z) for s in (1,-1) for z in (-.52,-.17,.18,.53)]+[(math.sin(k/20*math.tau)*1.0,math.cos(k/20*math.tau)*1.0) for k in range(20)]
    d=np.stack([np.hypot((at[:,0]-x)*1.05,at[:,1]-z) for x,z in seeds],1);o=np.sort(d,1);edge=o[:,1]-o[:,0];near=o[:,0];p=p+n*(.0045*np.clip(edge/.16,0,1))[:,None]
    a.add('spine',p,n,Animal.facing(p,n,f),lambda c:mix(mix(np.tile(rgb(c['plate']),(len(p),1)),rgb(c['light']),step(.20,.05,near)*.9+.35*(np.sin(near*95)>.3)),rgb(c['dark']),step(.075,.030,edge)),shine=.34)
    def paint(p,n,tag,c):
        x,y,z=p.T;o=np.tile(rgb(c['skin']),(len(p),1));w=noise(p,160,4);o=mix(o,rgb(c['scale']),step(.1,.5,w)*np.isin(tag,('fore','hind'))*.8);o[tag=='under']=rgb(c['under']);o=mix(o,rgb(c['scale']),step(.090,.098,y)*(tag=='skin')*.6);return o*(1+.06*noise(p,300,8)[:,None])
    a.save({'Garden':dict(plate='8d7440',light='d3bd7a',dark='3f3222',skin='8f8a5e',scale='6d683f',under='b9a566',claw='d8ccb0',eyes='2a1c14'),'Star':dict(plate='4a3b2b',light='e8cf7f',dark='2b2119',skin='b39a62',scale='8a7344',under='c9b377',claw='e0d4b6',eyes='2a1c14'),'Red-footed':dict(plate='4b3a34',light='d98a4a',dark='2a2020',skin='5b4a42',scale='c8482f',under='8a6a4a',claw='d0c4ac',eyes='30201a')},paint,.0038,.0078)

def tortoise():
    r=Four('tortoise');P=r.pose;T=math.tau
    r.clip('stand',200,[(0,P()),(30,P(neck=-10,head=(-4,24,0))),(80,P(neck=-12,head=(-4,28,4))),(110,P(neck=-8,head=(-2,-26,0))),(160,P(neck=-10,head=(-4,-24,-4)))])
    def plod(name,frames,length,lift,pace=None):
        keys=[]
        for i in range(8):
            t=i/8;f={}
            for k,o in {'BL':0,'FL':.25,'BR':.5,'FR':.75}.items():z,y,u=stride(t+o,length,lift,.66);f[k]=(0,y,z,u*26)
            keys.append((i*frames/8,P(move=(.006*math.sin(t*T),.002*math.cos(t*T*2),0),roll=4*math.sin(t*T),yaw=3*math.sin(t*T),neck=-8+4*math.sin(t*T*2),head=(-2,-4*math.sin(t*T),0),feet=f)))
        r.clip(name,frames,keys,pace=length/(.66*frames/24))
    plod('walk',44,.055,.014);plod('run',20,.065,.018)
    # Nobody in. move on a limb is not for walking about, so the legs fold up under the rim instead.
    shut={'FL':(-.036,.022,-.020,20),'FR':(-.036,.022,-.020,20),'BL':(-.034,.020,.024,10),'BR':(-.034,.020,.024,10)}
    def hidden(k):
        q=P(move=(0,-.030*k,0),neck=0,feet={a:tuple(v*k for v in b) for a,b in shut.items()});q['neck']=[0,0,0,0,-.006*k,-.066*k,1];q['head']=[10*k,0,0,0,-.004*k,-.030*k,1];return q
    r.clip('sit',160,[(0,hidden(1)),(70,hidden(.94)),(110,hidden(.82)),(130,hidden(1))]);r.clip('sleep',120,[(0,hidden(1)),(60,hidden(.985))]);r.clip('lie',200,[(0,P(move=(0,-.022,0),neck=14,head=(4,0,0))),(100,P(move=(0,-.022,0),neck=12,head=(4,22,0)))])
    r.clip('eat',72,[(0,P(neck=14,head=(8,0,0))),(18,P(neck=20,head=(12,0,0),jaw=26)),(26,P(neck=22,head=(14,0,0),jaw=2)),(40,P(neck=2,head=(-6,0,0),jaw=14)),(48,P(neck=0,head=(-6,0,0),jaw=2)),(58,P(neck=4,head=(-4,0,0),jaw=12))])
    r.clip('sniff',80,[(i*10,P(neck=10+3*(i%2),head=(6,12*math.sin(i*T/8),0))) for i in range(8)]);r.clip('leap',20,[(0,P()),(10,P(neck=-14,feet={k:(0,.01,0,0) for k in ('FL','FR','BL','BR')})),(19,P())],loop=False)
    r.save()

if __name__=='__main__':
    if 'moves' not in sys.argv:rabbit_body();tortoise_body()
    rabbit();tortoise()
