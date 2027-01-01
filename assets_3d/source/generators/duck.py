"""Ducks, and what comes after them in a row. The same joints as the gull, so Bird in animal_motion.py
moves them, but they live on the water: 0 is the surface, and everything below it is paddling.

paddler.gd does the steering. A duckling is the same duck, a good deal smaller and mostly head.
"""
import json
import math
import sys
import numpy as np
from animal_kit import Animal,OUT,mix,noise,rgb,step
from animal_motion import Bird

LINE=.135                # how much of the model is under water
def body(key,young=False):
    a=Animal(key);h=1.34 if young else 1.
    a.bone('root',None,0,0,0);a.bone('body','root',0,.175,-.01);a.bone('neck','body',0,.215,.105);a.bone('head','neck',0,.300,.135);a.bone('beak','head',0,.296,.172);a.bone('tail','body',0,.205,-.160)
    a.pair('thigh','body',.040,.140,-.03,False);a.pair('shank','thigh',.040,.085,-.040);a.pair('foot','shank',.040,.018,-.03)
    a.pair('fold','body',.062,.215,.060,False);a.pair('wing','body',.055,.222,.045,False);a.pair('wrist','wing',.180,.222,.050);a.pair('tip','wrist',.320,.222,.025)
    a.cone('body',(0,.172,.070),(0,.178,-.070),.088,.086,k=.05,flat=(1,.86,1));a.cone('body',(0,.180,-.070),(0,.212,-.185),.066,.018,k=.05,flat=(1.1,.72,1));a.ball('body',(0,.168,.095),(.078,.076,.070),k=.05)
    a.cone('neck',(0,.205,.110),(0,.290,.134),.047 if not young else .050,.034,k=.04);a.ball('head',(0,.316,.142),(.040*h,.040*h,.047*h),tag='head',k=.03);a.ball('head',(0,.304,.170),(.025*h,.025*h,.024),tag='head',k=.02)
    a.both(a.cone,'fold',(.070,.205,.070),(.066,.205,-.070),.036,.040,group='fold',flat=(.55,1.35,1),k=.02);a.both(a.cone,'fold',(.064,.208,-.070),(.022,.222,-.190),.036,.010,group='fold',flat=(.55,1.1,1),k=.02)
    if not young:
        # A curl, for show.
        a.tube('tail',(0,.222,-.165),(0,.250,-.185),.010,.008,'curl',7);a.tube('tail',(0,.250,-.185),(0,.262,-.165),.008,.003,'curl',7)
    U=7;p=[(0,.206,-.150)]+[(.050*math.sin(t),.214,-.160-.070*math.cos(t)) for t in np.linspace(-.55,.55,U+1)];a.add('tail',p,[(0,1,0)]*len(p),Animal.facing(p,[(0,1,0)]*len(p),[[0,i+1,i+2] for i in range(U)]),'tail',double=True)
    for s in (1,-1):
        Q='L' if s>0 else 'R';a.eye('head',np.array((s*.0305*h,.3235+.006*(h-1)*10*.3,.1620+.004*(h-1)*10)),.0068*(1.25 if young else 1),(s*1,.05,.40),'eyes','round',size=.94)
        a.tube('shank_'+Q,(s*.040,.095,-.040),(s*.040,.018,-.030),.0056,.0050,'legs',7);f=np.array((s*.040,.012,-.030));toes=[f+np.array(v) for v in ((-.030,-.002,.046),(0,-.002,.058),(.030,-.002,.046))]
        for t in toes:a.tube('foot_'+Q,f,t,.0046,.0026,'legs',5)
        a.add('foot_'+Q,[f,*toes],[(0,1,0)]*4,[[0,1,2],[0,2,3]],'legs',double=True)
        # The wing when it is out: short, broad, and with a bright patch that is the envy of pigeons.
        N,V=18,5;p=[];top=[];under=[];bones={k:[] for k in ('wing_'+Q,'wrist_'+Q,'tip_'+Q)}
        for i in range(N+1):
            u=i/N;x=.045+.400*u;lead=.075+.022*math.sin(min(1,u/.4)*math.pi/2)-.12*max(0,u-.45)**1.4*2;chord=(.150-.02*u)*(1 if u<.6 else 1-.80*((u-.6)/.4)**1.8)
            for j in range(V+1):
                v=j/V;p.append((s*x,.222+.014*math.sin(math.pi*v)*(1-.6*u)-.006*v,lead-chord*v-(.010*abs(math.sin(u*math.pi*10)) if j==V and u>.05 else 0)))
                top.append((u,v));under.append((u,v));k=np.clip((x-.150)/.06,0,1);m=np.clip((x-.295)/.06,0,1);bones['wing_'+Q].append(1-k);bones['wrist_'+Q].append(k*(1-m));bones['tip_'+Q].append(k*m)
        q=lambda i,j:i*(V+1)+j;f=[t for i in range(N) for j in range(V) for t in ([q(i,j),q(i+1,j),q(i,j+1)],[q(i+1,j),q(i+1,j+1),q(i,j+1)])];p=np.array(p);bones={k:np.array(v) for k,v in bones.items()}
        for lift,normal,c in ((.0028,(0,1,0),'wing'),(-.0028,(0,-1,0),'under')):
            X=p+np.array((0,1,0))*lift*np.sin(np.linspace(0,1,V+1)*math.pi).reshape(1,-1).repeat(N+1,0).reshape(-1,1);M=[normal]*len(p);a.add(bones,X,M,Animal.facing(X,M,f),c)
    b=.62 if young else 1.
    a.tube('head',(0,.3065,.180),(0,.2995,.180+.034*b),.0165,.0150,'bill',10,(1,.62),.3);a.tube('head',(0,.2995,.180+.034*b),(0,.2960,.180+.058*b),.0165,.0120,'bill',10,(1.1,.42),.3)
    a.tube('beak',(0,.2955,.178),(0,.2900,.178+.052*b),.0130,.0110,'bill',8,(1.05,.42),.3)
    return a
def paint(young):
    def go(p,n,tag,c):
        x,y,z=p.T;o=np.tile(rgb(c['body']),(len(p),1));f=tag=='fold';w=noise(p,42,3)
        o=mix(o,rgb(c['breast']),step(.065,.095,z+.012*w)*(y<.262)*(tag!='head'))
        o[f]=rgb(c['back'])
        if 'rump' in c:o=mix(o,rgb(c['rump']),step(-.120,-.145,z)*(~f))
        o=mix(o,rgb(c['head']),((tag=='head')|((y>.245)&(z>.09)))*1.)
        if 'ring' in c:o=mix(o,rgb(c['ring']),(z>.08)*(tag!='head')*step(.232,.238,y)*step(.256,.250,y))
        if 'flash' in c:o=mix(o,rgb(c['flash']),f*step(-.035,-.042,z)*step(-.088,-.081,z)*(y<.216)*(y>.180))
        if 'speck' in c:o=mix(o,rgb(c['speck']),step(.02,.42,noise(p,95,4))*((tag!='head')|(noise(p,160,5)>.1))*.72)
        if 'cap' in c:o=mix(o,rgb(c['cap']),(tag=='head')*step(.326,.340,y)*.9+(tag=='head')*(np.abs(y-.322)<.007)*(z>.15)*.8)
        return o*(1+.03*noise(p,150,8)[:,None])
    return go
def bodies():
    drake=dict(body='c9c5bd',breast='6b3a26',back='8f8578',head='1f6a48',ring='f8f6ee',rump='2a2724',flash='3557b0',tail='f3f0e8',curl='1f1d1c',wing='8f8578',under='efece4',bill='e0c13c',legs='ee8430',eyes='1c1512')
    hen=dict(body='a9855c',breast='9a7148',back='7d5f41',head='b08f66',speck='4f3a28',cap='4a3626',flash='3557b0',tail='cdb48d',curl='7d5f41',wing='7d5f41',under='d9c8a8',bill='d98a3c',legs='ee8430',eyes='1c1512')
    white=dict(body='fbf8f0',breast='fbf8f0',back='f2eee2',head='fbf8f0',tail='fbf8f0',curl='fbf8f0',wing='f6f2e8',under='fbf8f0',bill='f0a63c',legs='f0923a',eyes='2c4a78')
    body('duck').save({'Drake':drake,'Brown':hen,'White':white},paint(False),.0064,.0125)
    chick=dict(body='f5d654',breast='f9e06c',back='c9a544',head='f8dc60',cap='8a6a34',tail='c9a544',curl='c9a544',wing='e6c650',under='f5d654',bill='d98a3c',legs='e08a3a',eyes='1a1310')
    body('duckling',True).save({'Yellow':chick,'Brown and yellow':{**chick,'back':'7a5c30','tail':'7a5c30','speck':'a8843e'}},paint(True),.0070,.0140)

def moves(key,quick=1.,young=False):
    r=Bird(key);T=math.tau
    def P(move=(0,0,0),**k):return r.pose(move=(move[0],move[1]-LINE,move[2]),**k)
    # One foot pushes while the other comes back, and nothing shows.
    def kick(t,a=1.):return {s:(0,.030*a*max(0,math.sin((t+o)*T)),.040*a*math.cos((t+o)*T)-.015,40*a*max(0,math.sin((t+o)*T))) for s,o in (('L',0),('R',.5))}
    up=dict(neck=(-4,0,0),head=(2,0,0))
    calm=lambda i,n,y=0,**k:P(**{**dict(move=(0,.003*math.sin(i/n*T*2),0),body=(1.5*math.sin(i/n*T*2),0,1.5*math.sin(i/n*T)),neck=(-4,y*.4,0),head=(2,y*.6,0),feet=kick(i/n*2,.3)),**k})
    look=(0,0,26,40,40,10,0,0,-30,-44,-30,0);r.clip('stand',144,[(i*12,calm(i,12,look[i],tail=8*(i in (5,11)))) for i in range(12)]);r.clip('sit',144,[(i*12,calm(i,12,look[-i])) for i in range(12)])
    n=round(20*quick);r.clip('walk',n,[(i*n/8,P(move=(0,.003*math.cos(i/8*T*2),.006*math.cos(i/8*T*2)),body=(0,2.5*math.sin(i/8*T),0),neck=(-2+5*math.cos(i/8*T*2),0,0),head=(2-4*math.cos(i/8*T*2),0,0),feet=kick(i/8))) for i in range(8)],pace=.42)
    n=round(12*quick);r.clip('run',n,[(i*n/8,P(move=(0,.012+.004*math.cos(i/8*T*2),0),body=(-7,3*math.sin(i/8*T),0),neck=(14+5*math.cos(i/8*T*2),0,0),head=(-8-4*math.cos(i/8*T*2),0,0),feet=kick(i/8,1.3))) for i in range(8)],pace=1.1)
    # Up on its feet and along the top of the water, with everything going.
    sp=lambda i:P(move=(0,.090+.012*math.sin(i/4*T),0),body=(-20,4*math.sin(i/4*T),0),neck=(40,0,0),head=(-26,0,0),beak=18*(i%2),tail=14,wing=(18+40*math.sin(i/4*T),-6,-10-20*math.cos(i/4*T),8,-12),feet=kick(i/4,1.8))
    r.clip('skitter',8,[(i*2,sp(i)) for i in range(4)],pace=2.6)
    # Over it goes. For half a minute it is only a tail.
    end=lambda i:P(move=(0,-.045+.006*math.sin(i*1.9),-.02),body=(92+5*math.sin(i*1.3),4*math.sin(i*.9),0),neck=(-8+10*math.sin(i*1.7),8*math.sin(i*1.1),0),head=(4,0,0),beak=12*(i%2),tail=-8+12*(i%2),feet=kick(i*.5,1.3))
    r.clip('dabble',150,[(0,P(**up)),(7,P(move=(0,.01,.01),body=(-6,0,0),neck=(6,0,0))),(13,P(move=(0,-.02,0),body=(48,0,0),neck=(30,0,0),head=(18,0,0)))]+[(20+i*8,end(i)) for i in range(13)]+[(125,P(move=(0,-.01,0),body=(30,0,0),neck=(6,0,0))),(131,P(move=(0,.01,0),body=(-8,0,0),neck=(-10,0,0),head=(-10,0,0)))]+[(136+i*3,P(neck=(-4,0,0),head=(4,26*(-1)**i,10*(-1)**i),tail=12*(-1)**i)) for i in range(4)]+[(149,P(**up))],loop=False)
    r.clip('sip',60,[(0,P(**up)),(10,P(body=(6,0,0),neck=(62,0,0),head=(16,0,0),beak=10)),(18,P(body=(6,0,0),neck=(64,0,0),head=(14,0,0),beak=2)),(28,P(neck=(-10,0,0),head=(-34,0,0),beak=4)),(40,P(neck=(-10,0,0),head=(-36,0,0),beak=10)),(50,P(**up))])
    r.clip('preen',110,[(0,P(**up)),(10,P(neck=(26,64,0),head=(40,74,0)))]+[(18+i*8,P(neck=(30+4*(i%2),70,0),head=(46+8*(i%2),80,6*(i%2)),beak=10*(i%2),fold=(0,-6,8))) for i in range(9)]+[(98,P(neck=(6,20,0),head=(0,12,0)))])
    nap=lambda b:P(move=(0,.002*b,0),body=(b*.5,0,0),neck=(16,72,0),head=(22,92,0));r.clip('sleep',140,[(0,nap(0)),(70,nap(2)),(132,nap(0))])
    q=lambda b,h:P(body=(-3,0,0),neck=(-10+h,0,0),head=(-10+h,0,0),beak=b,tail=b*.5)
    r.clip('call',52,[(0,P(**up))]+[(5+i*5,q(24 if i%2==0 else 3,0 if i%2==0 else 6)) for i in range(7)]+[(44,P(tail=14)),(47,P(tail=-8))],says=[6,16,26,36])
    fl=lambda i:P(move=(0,.085,.01),body=(-44,0,0),neck=(38,0,0),head=(6,0,0),tail=18,wing=(20+44*math.sin(i*1.57),-4,-8-24*math.cos(i*1.57),6,-12),feet=kick(i*.3,1.2))
    r.clip('flap',60,[(0,P(**up)),(6,P(move=(0,-.01,0),body=(8,0,0),neck=(14,0,0)))]+[(12+i*3,fl(i)) for i in range(11)]+[(48,P(move=(0,-.008,0),body=(4,0,0),tail=-10)),(52,P(tail=14)),(56,P(tail=-10))],loop=False)
    r.clip('leap',16,[(0,P(**up)),(5,fl(0)),(10,fl(2)),(15,P(**up))],loop=False);r.save()

def species():
    d={'name':'Duck','plural':'Ducks','about':'Lives on the water, upside down for a good part of it. Has opinions, and a house.','body':'duck','family':'birds','vary':8,'size':1.15,'walk':.34,'run':1.05,'fly':6.,'jumps':.5,'nearest':1.,'indoors':False,'stroke':False,'nuisance':0,'habitat':[],'cross':'fly','group':[2,3],'visits':0,'stay':[30,90],'hours':[300,1290],'steals':[],'eats':[],'cute':78,'majestic':14,'scary':1,'timid':34,'friendly':30,'mischief':10,'tall':.55,
       'paddles':{'deep':.2,'near':1.5,'turns':1.7,'odds':{'swim':46,'dabble':22,'sip':8,'preen':12,'stand':10,'sit':8,'call':7,'flap':4,'sleep':3}},'takes':{'dabble':[6.,6.4],'preen':[4.,9.],'call':[2.,2.2],'flap':[2.4,2.5],'sip':[2.4,2.5],'sleep':[15.,50.]},
       'habits':{'stand':20,'preen':10,'wander':10,'call':4},'names':['Lord Bill','Jemima','Sir Francis','Drake','Orange','Plum Sauce','Mandarin','Crispy','Dabney','Puddle'],
       'calls':{'hello':['Quack.','Quack?'],'happy':['Wak-wak-wak-wak!','Quaaack.'],'cross':['QUACK!','WAK! WAK! WAK!'],'fed':['Gobble.']},'sounds':{'call':{'play':['quack_1','quack_2','quack_3'],'far':16,'loud':.6,'rest':1.5}},'fond':['It went completely upside down and nobody else even LOOKED.'],'shown_as':'a duck','sticker':'duck'}
    c={**d,'name':'Duckling','plural':'Ducklings','about':'The same as a duck, and a great deal later for everything. Goes wherever its mother has just been.','body':'duckling','size':.52,'walk':.30,'run':.95,'cute':99,'majestic':1,'timid':44,'tall':.34,
       'paddles':{'deep':.2,'near':1.5,'turns':4.,'follows':['duck'],'mother':'Brown','gap':.26,'odds':{'swim':20,'dabble':16,'sip':12,'preen':8,'stand':20,'call':12,'flap':3,'sleep':4}},
       'names':['Third','Hoisin','Pip','Late','Bubble','Custard'],'calls':{'hello':['Peep?'],'happy':['Peep peep!'],'cross':['PEEP! PEEP!'],'fed':['Peep.']},'sounds':{'call':{'play':['cheep'],'far':9,'loud':.4,'rest':2.}},'fond':['There were four of them, in order of SIZE.'],'shown_as':'a duckling'}
    for k,v in (('duck',d),('duckling',c)):(OUT/(k+'.json')).write_text(json.dumps(v,ensure_ascii=False,indent='\t')+'\n')

if __name__=='__main__':
    species()
    if 'moves' not in sys.argv[1:]:bodies()
    moves('duck');moves('duckling',.72,True)
