"""How the animals move. Poses are places to put the feet, and the legs are worked out from there.

A clip is {frames, loop, pace, tracks}. pace is the speed in metres a second at which its feet do not
slide. A track is rows of [frame, x, y, z turn, x, y, z shift, size]. There are no clips for getting
from one to another, because the game eases between any two. Run after animals.py.
"""
import json
import math
import numpy as np
from animal_kit import OUT

def turn(x=0,y=0,z=0):
    x,y,z=(math.radians(v) for v in (x,y,z));cx,sx,cy,sy,cz,sz=math.cos(x),math.sin(x),math.cos(y),math.sin(y),math.cos(z),math.sin(z)
    return np.array([[cy*cz+sy*sx*sz,sy*sx*cz-cy*sz,sy*cx],[cx*sz,cx*cz,-sx],[cy*sx*sz-sy*cz,cy*sx*cz+sy*sz,cy*cx]])
def angles(m):
    return [math.degrees(v) for v in (math.asin(max(-1,min(1,-m[1,2]))),math.atan2(m[0,2],m[2,2]),math.atan2(m[1,0],m[1,1]))]
def swing(a,b):
    """The shortest turn that takes one direction to another."""
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);v=np.cross(a,b);c=a@b
    if c<-.9999:return turn(180)
    k=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]);return np.eye(3)+k+k@k/(1+c)

class Rig:
    def __init__(self,key):
        d=json.loads((OUT/'models'/(key+'.json')).read_text());self.key=key;self.names=[b[0] for b in d['bones']];self.up={b[0]:b[1] for b in d['bones']};self.at={b[0]:np.array(b[2:]) for b in d['bones']};self.clips={}
    def start(self,turns,move=(0,0,0),sizes=None):
        """turns: {joint: (x,y,z), or a matrix} inside the joint above it. move shifts the whole body."""
        self.R={};self.P={};self.L={};self.size=dict(sizes or {});self.move=np.array(move,float);self.turns=turns
        for n in self.names:
            v=turns.get(n,(0,0,0));self.place(n,v if isinstance(v,np.ndarray) else turn(*v))
        return self
    def place(self,n,local):
        u=self.up[n];self.L[n]=local
        if not u:self.R[n]=local;self.P[n]=self.at[n]+self.move
        else:self.R[n]=self.R[u]@local;self.P[n]=self.P[u]+self.R[u]@(self.at[n]-self.at[u])
    def after(self,n):
        """Joints below this one follow."""
        for k in self.names:
            if self.up[k]==n:self.place(k,self.L[k]);self.after(k)
    def aim(self,n,to,way):
        """Turn a joint so that the next one down lies in this direction."""
        u=self.R[self.up[n]];self.place(n,u.T@(swing(u@(self.at[to]-self.at[n]),way)@u));self.after(n)
    def limb(self,a,b,c,goal,hint):
        """Two bones reaching a place, with the middle joint pushed towards hint."""
        s=self.P[a];l1=np.linalg.norm(self.at[b]-self.at[a]);l2=np.linalg.norm(self.at[c]-self.at[b]);d=goal-s;k=min(np.linalg.norm(d),(l1+l2)*.997);k=max(k,abs(l1-l2)*1.05);d=d/np.linalg.norm(d)
        h=np.array(hint,float);h=h-d*(h@d);h/=np.linalg.norm(h);x=(l1*l1-l2*l2+k*k)/(2*k);y=math.sqrt(max(0,l1*l1-x*x))
        self.aim(a,b,d*x+h*y);self.aim(b,c,s+d*k-self.P[b])
    def level(self,n,x=0,y=0,z=0):
        """Hold a foot at this angle to the ground whatever the leg is doing."""
        self.place(n,self.R[self.up[n]].T@turn(x,y,z));self.after(n)
    def snap(self):
        out={}
        for n in self.names:
            a=angles(self.L[n]);m=self.move if not self.up[n] else np.zeros(3);s=self.size.get(n,1)
            if any(abs(v)>.05 for v in a) or np.abs(m).max()>1e-5 or s!=1:out[n]=[*a,*m,s]
        return out
    def clip(self,name,frames,keys,loop=True,pace=0,**extra):
        """keys: [(frame, pose)]. Turns take the short way from one key to the next."""
        tracks={};names=[n for n in self.names if any(n in p for _,p in keys)]
        for n in names:
            rows=[];last=None
            for f,p in keys:
                v=list(p.get(n,[0,0,0,0,0,0,1]))
                if last:
                    for i in range(3):
                        while v[i]-last[i]>180:v[i]-=360
                        while v[i]-last[i]<-180:v[i]+=360
                last=v;rows.append([f,*[round(x,2) for x in v[:3]],*[round(x,4) for x in v[3:6]],round(v[6],3)])
            if all(r[4:7]==[0,0,0] and r[7]==1 for r in rows):rows=[r[:4] for r in rows]
            if all(r[1:]==rows[0][1:] for r in rows):rows=rows[:1]
            tracks[n]=rows
        self.clips[name]={'frames':frames,'loop':loop,**({'pace':round(pace,3)} if pace else {}),**extra,'tracks':tracks}
    def save(self):
        (OUT/'motions').mkdir(exist_ok=True);(OUT/'motions'/(self.key+'.json')).write_text(json.dumps(self.clips)+'\n');print(self.key,len(self.clips),'clips')

S=(('L',1),('R',-1))
def stride(t,length,lift,duty):
    """Where a foot is, from its middle position, through one step."""
    t%=1
    if t<duty:return length*(.5-t/duty),0,0
    u=(t-duty)/(1-duty);e=u*u*(3-2*u);return length*(e-.5),lift*math.sin(math.pi*u),math.sin(math.pi*u)
def wag(t,a,n=5,lag=.7):return [a*math.sin(t*math.tau-i*lag)*(.5+.25*i) for i in range(n)]


# ------------------------------------------------------------------ four legs, for the cat and its relations
class Four(Rig):
    def pose(self,move=(0,0,0),hips=0,spine=0,chest=0,neck=0,head=(0,0,0),ears=0,tail=(0,)*5,sway=(0,)*5,feet=None,jaw=0,roll=0,yaw=0,bend=0,puff=1,flat=(0,0),hock=0,splay=0):
        """feet: {'FL': (x, y, z, toe)} from where that paw normally stands. bend curves the back sideways."""
        t={'root':(0,yaw,roll),'hips':(hips,-bend,0),'spine':(spine,bend,0),'chest':(chest,bend,0),'neck':(neck,bend*.5,0),'head':head,'jaw':(jaw,0,0)}
        for s,k in S:t['ear_'+s]=(-ears*.7,-ears*k*.6,ears*k*.5)
        for i in range(5):t['tail%d'%(i+1)]=(-tail[i],sway[i],0)
        self.start(t,move,{'tail%d'%(i+1):puff for i in range(1)} if puff!=1 else None);g=self.R['root']
        feet=feet or {}
        for s,k in S:
            x,y,z,*e=(*feet.get('F'+s,(0,0,0)),0)[:4];q=self.at['paw_'+s]+np.array((x*k,y,z))
            self.limb('arm_'+s,'fore_'+s,'paw_'+s,q if not flat[0] else q,(k*.25+splay*k,-.1,-1));self.level('paw_'+s,e[0] if e else 0,yaw)
            x,y,z,*e=(*feet.get('B'+s,(0,0,0)),0)[:4];toe=self.at['toe_'+s]+np.array((x*k,y,z));lift=(e[0] if e else 0)+hock
            h=toe+turn(lift)@(self.at['hock_'+s]-self.at['toe_'+s]);self.limb('thigh_'+s,'shin_'+s,'hock_'+s,h,(k*.35+splay*k,0,1));self.aim('hock_'+s,'toe_'+s,toe-self.P['hock_'+s]);self.level('toe_'+s,(e[0] if e else 0)*.8,yaw)
        return self.snap()

def gait(r,name,frames,phases,length,lift,duty,body,extra=None,steps=8):
    keys=[]
    for i in range(steps):
        t=i/steps;feet={}
        for f,p in phases.items():
            z,y,u=stride(t+p,length,lift,duty);feet[f]=(-.006,y,z,u*(38 if f[0]=='F' else 46))
        keys.append((round(i*frames/steps,2),r.pose(feet=feet,**body(t))))
    r.clip(name,frames,keys,pace=length/(duty*frames/24),**(extra or {}))

def cat():
    r=Four('cat');P=r.pose;T=math.tau;up=(-55,-18,-10,14,24);low=(28,10,-6,-16,-20);calm=(18,8,-4,-12,-18)
    r.clip('stand',120,[(i*15,P(move=(0,-.002+.0015*math.sin(i*T/8),0),head=(3+2*math.sin(i*T/8),6*math.sin(i*T/8+1),0),tail=calm,sway=wag(i/8,9))) for i in range(8)])
    gait(r,'walk',19,{'BL':0,'FL':.25,'BR':.5,'FR':.75},.185,.026,.62,lambda t:dict(move=(.004*math.sin(t*T),-.004+.003*math.cos(t*T*2),0),bend=3*math.sin(t*T),neck=4,head=(2+2*math.cos(t*T*2),0,0),tail=low,sway=wag(t,7)))
    gait(r,'trot',13,{'BL':0,'FR':.02,'BR':.5,'FL':.52},.27,.040,.48,lambda t:dict(move=(0,.004+.007*math.cos(t*T*2),0),neck=2,head=(2,0,0),tail=(10,2,-4,-8,-10),sway=wag(t,4)))
    gait(r,'run',10,{'BL':0,'BR':.07,'FL':.50,'FR':.60},.46,.060,.30,lambda t:dict(move=(0,.012+.020*math.sin(t*T+.6),.01*math.cos(t*T)),hips=16*math.cos(t*T+.3),spine=-20*math.cos(t*T+.3),chest=-10*math.cos(t*T+.3),neck=10+10*math.cos(t*T),head=(4,0,0),ears=18,tail=(6,0,-4,-4,-2),sway=(0,)*5))
    # Sitting: haunches down, front legs straight, tail round the feet.
    seat=dict(move=(0,-.150,-.010),hips=-52,spine=6,chest=8,feet={'FL':(-.012,0,-.075),'FR':(-.012,0,-.075),'BL':(.010,0,.050,0),'BR':(.010,0,.050,0)},hock=62,neck=14)
    curl=(58,2,0,-2,0);round_=(20,34,40,42,38)
    sit=lambda y=0,x=0,z=0,b=0,**k:P(**{**seat,'head':(22+x,y,z),'tail':curl,'sway':round_,'chest':8+b,**k})
    r.clip('sit',168,[(0,sit()),(24,sit(-26,2,-3,1)),(60,sit(-22,0,-2)),(80,sit(18,-4,4,1)),(120,sit(24,-2,4)),(144,sit(2,4,0,1))])
    def paw(gap,**k):
        """Sitting, with the right paw this far from the mouth."""
        y,x,z,b=(k.pop(n,0) for n in 'yxzb');sit(y,x,z,b,**k);m=r.P['jaw']+r.R['head']@np.array((0,-.006,.030));q=m+np.array(gap)-r.at['paw_R']
        return sit(y,x,z,b,feet={**seat['feet'],'FR':(-q[0],q[1],q[2],75)},**k)
    lick=lambda i:paw((-.004,-.012-.012*(i%2),.020),y=-8,x=16-10*(i%2),z=4,b=3,jaw=12*(i%2));wash=lambda h:paw((-.030,.020+h,.0),y=-12,x=18,z=16,b=3)
    r.clip('groom',120,[(0,sit())]+[(12+i*6,lick(i)) for i in range(12)]+[(90,wash(.045)),(98,wash(-.005)),(106,wash(.045))])
    loaf=dict(move=(0,-.128,.0),hips=2,spine=2,chest=-3,feet={'FL':(-.014,.012,-.050,-30),'FR':(-.014,.012,-.050,-30),'BL':(.018,0,.055,0),'BR':(.018,0,.055,0)},hock=70,tail=(44,6,-14,-16,-10),sway=(24,34,36,34,30))
    r.clip('lie',144,[(0,P(**loaf,neck=-4,head=(8,0,0))),(40,P(**loaf,neck=-4,head=(4,-22,-3))),(76,P(**loaf,neck=-2,head=(10,8,2))),(110,P(**loaf,neck=-4,head=(4,24,3)))])
    r.clip('sleep',120,[(0,P(**loaf,neck=22,head=(24,20,10),ears=4)),(60,P(**{**loaf,'chest':-1},neck=21,head=(24,20,10),ears=4))])
    # On one side with everything out, asking for it.
    flop=lambda a,b:P(move=(-.215,.050,0),roll=78+a,neck=-14,head=(-10,8,-16+b),feet=None,tail=(20,6,6,10,14),sway=wag(a/8,10),**{})
    def side(a,b,w):
        r.start({'root':(0,0,82+a),'hips':(4,0,0),'chest':(-6,0,0),'neck':(-12,0,0),'head':(-14,10*b,-20+b*8),**{'tail%d'%(i+1):(-6,wag(w,14)[i],0) for i in range(5)},**{'arm_'+s:(-46+k*14+b*10,0,-10*k) for s,k in S},**{'fore_'+s:(40-k*10,0,0) for s,k in S},**{'paw_'+s:(46,0,0) for s,k in S},**{'thigh_'+s:(28+k*12-b*6,0,0) for s,k in S},**{'shin_'+s:(-10,0,0) for s,k in S}},(.205,.050,0));return r.snap()
    r.clip('flop',96,[(0,side(0,0,0)),(24,side(8,1,.25)),(48,side(16,.2,.5)),(72,side(6,-1,.75))])
    r.clip('stretch',84,[(0,P(tail=calm)),(26,P(move=(0,-.030,-.055),hips=16,spine=10,chest=-6,neck=-24,head=(-8,0,0),feet={'FL':(0,0,.105),'FR':(0,0,.105)},tail=up,ears=10,jaw=0)),(44,P(move=(0,-.034,-.062),hips=18,spine=11,chest=-6,neck=-30,head=(-14,0,0),feet={'FL':(0,0,.115),'FR':(0,0,.115)},tail=up,ears=24,jaw=26)),(62,P(move=(0,.006,.045),hips=-6,spine=-4,feet={'BL':(0,0,-.03,20)},tail=calm))],loop=False)
    r.clip('eat',48,[(i*6,P(move=(0,-.038,-.012),chest=16,spine=6,hips=-6,neck=46,head=(18+5*(i%2),3*math.sin(i*T/8),0),jaw=10*(i%2),feet={'FL':(0,0,-.02),'FR':(0,0,-.02)},tail=calm,sway=wag(i/8,8))) for i in range(8)])
    r.clip('sniff',60,[(i*7.5,P(move=(0,-.018,.02),chest=9,neck=22+4*(i%2),head=(8-4*(i%2),12*math.sin(i*T/8),0),tail=(-20,-6,4,10,14),sway=wag(i/8,8))) for i in range(8)])
    # Up against a leg, or a hand.
    r.clip('rub',56,[(i*7,P(move=(.012*math.sin(i*T/8),.004,0),hips=-5,spine=4,bend=9*math.sin(i*T/8),neck=-8,head=(-10,14*math.sin(i*T/8),22*math.sin(i*T/8)),tail=(-62,-12,-4,10,26),sway=wag(i/8,10))) for i in range(8)])
    r.clip('hiss',60,[(i*7.5,P(move=(0,.030+.003*(i%2),.010),yaw=22,hips=-34,spine=44,chest=30,neck=-30,head=(-4,-16+4*math.sin(i*T/8),6),jaw=34,ears=44,feet={'FL':(0,0,-.075),'FR':(0,0,-.075),'BL':(0,0,.055),'BR':(0,0,.055)},tail=(-66,-30,-6,30,44),sway=wag(i/8,8),puff=1.55)) for i in range(8)])
    r.clip('stalk',30,[(i*3.75,P(move=(0,-.058,0),chest=5,neck=20,head=(-18,0,0),ears=-6,feet={f:(0,*(lambda z,y,u:(y,z,u*30))(*stride(i/8+p,.12,.018,.68))) for f,p in {'BL':0,'FL':.25,'BR':.5,'FR':.75}.items()},tail=(24,4,-4,-8,-6),sway=wag(i/8,3))) for i in range(8)],pace=.12/(.68*30/24))
    r.clip('leap',22,[(0,P(tail=calm)),(5,P(move=(0,-.060,-.02),hips=-8,chest=8,neck=-14,head=(-8,0,0),tail=low)),(10,P(move=(0,.030,.03),hips=-14,spine=-6,neck=6,feet={'FL':(0,.060,.10,40),'FR':(0,.060,.10,40),'BL':(0,.010,-.11,70),'BR':(0,.010,-.11,70)},tail=(4,0,0,0,0))),(15,P(move=(0,.020,.01),hips=10,feet={'FL':(0,.0,.07),'FR':(0,.0,.07),'BL':(0,.075,.02,40),'BR':(0,.075,.02,40)},tail=(-14,0,0,0,0))),(21,P(tail=calm))],loop=False)
    # Hunting. Flat to the grass with only the tip of the tail going, creeping, winding up, and off.
    lurk=lambda k,**o:P(**{**dict(move=(0,-.066,.004),chest=4,spine=-2,neck=16,head=(-12,0,0),ears=-8,hock=22,feet={'BL':(.006,0,.020,0),'BR':(.006,0,.020,0)},tail=(26,4,-2,-4,-6),sway=(0,0,4*k,14*k,26*k)),**o})
    r.clip('lurk',72,[(0,lurk(0)),(10,lurk(1)),(18,lurk(-1)),(26,lurk(.2)),(48,lurk(0)),(56,lurk(-1)),(64,lurk(.8))])
    r.clip('creep',22,[(i*2.75,P(move=(0,-.060,0),chest=4+2*math.sin(i*T/4),bend=4*math.sin(i*T/8),neck=18,head=(-14,0,0),ears=-8,feet={f:(0,*(lambda z,y,u:(y,z,u*32))(*stride(i/8+p,.20,.022,.62))) for f,p in {'BL':0,'FL':.25,'BR':.5,'FR':.75}.items()},tail=(24,4,-4,-8,-6),sway=wag(i/8,5))) for i in range(8)],pace=.20/(.62*22/24))
    # The behind has to be just right before anything else can happen.
    r.clip('wiggle',16,[(i*2,P(move=(.016*math.sin(i*T/8),-.052,-.022),hips=13,spine=3,chest=-2,bend=8*math.sin(i*T/8),neck=0,head=(-12,-8*math.sin(i*T/8),0),ears=-10,feet={'BL':(.008,.012*max(0,math.sin(i*T/8)),.026,14*max(0,math.sin(i*T/8))),'BR':(.008,.012*max(0,-math.sin(i*T/8)),.026,14*max(0,-math.sin(i*T/8)))},tail=(-4,-8,0,8,12),sway=wag(i/8,26))) for i in range(8)])
    gait(r,'dash',9,{'BL':0,'BR':.05,'FL':.50,'FR':.57},.66,.070,.26,lambda t:dict(move=(0,-.004+.030*math.sin(t*T+.6),.016*math.cos(t*T)),hips=24*math.cos(t*T+.3),spine=-28*math.cos(t*T+.3),chest=-14*math.cos(t*T+.3),neck=8+14*math.cos(t*T),head=(2,0,0),ears=26,tail=(-4,-4,-2,-2,0),sway=(0,)*5))
    r.clip('pounce',16,[(0,P(move=(0,-.070,-.030),hips=-6,chest=4,neck=-4,head=(-10,0,0),ears=10,tail=low)),(3,P(move=(0,.010,.050),hips=-26,spine=-6,neck=-2,head=(-8,0,0),ears=24,feet={'FL':(.010,.110,.110,-20),'FR':(.010,.110,.110,-20),'BL':(0,.004,-.120,76),'BR':(0,.004,-.120,76)},tail=(-10,0,4,6,6))),(8,P(move=(0,.045,.040),hips=-4,spine=6,chest=6,neck=-8,head=(-6,0,0),jaw=18,ears=34,splay=.5,feet={'FL':(.034,.120,.185,-46),'FR':(.034,.120,.185,-46),'BL':(.010,.060,-.150,80),'BR':(.010,.060,-.150,80)},tail=(-26,-10,0,8,10))),(12,P(move=(0,.010,.010),hips=16,spine=8,chest=10,neck=-10,head=(-6,0,0),jaw=8,ears=26,feet={'FL':(.014,.020,.120,-10),'FR':(.014,.020,.120,-10),'BL':(0,.090,-.030,40),'BR':(0,.090,-.030,40)},tail=(-40,-14,0,8,12))),(15,P(move=(0,-.046,-.010),chest=8,neck=6,head=(-6,0,0),ears=10,feet={'FL':(.010,0,.050),'FR':(.010,0,.050)},tail=(-10,-10,0,6,8)))],loop=False)
    # Not where it was meant to be.
    r.clip('skid',20,[(0,P(move=(0,-.034,-.040),hips=-14,spine=6,chest=4,neck=-10,head=(-4,0,0),ears=30,splay=.4,feet={'FL':(.022,0,.110,-14),'FR':(.022,0,.110,-14),'BL':(.016,0,.080,0),'BR':(.016,0,.080,0)},hock=30,tail=(-34,-10,6,10,12))),(8,P(move=(0,-.028,-.034),hips=-12,spine=5,bend=8,neck=-8,head=(-2,10,4),ears=24,splay=.4,feet={'FL':(.022,0,.095,-10),'FR':(.022,0,.085,-10),'BL':(.016,0,.070,0),'BR':(.016,0,.060,0)},hock=24,tail=(-30,-10,4,8,10),sway=wag(.25,16))),(13,P(neck=2,head=(4,-18,10),tail=calm)),(16,P(neck=2,head=(4,18,-10),tail=calm)),(19,P(tail=calm))],loop=False)
    r.save()


# ------------------------------------------------------------------ the macaque
class Monkey(Rig):
    def pose(self,move=(0,0,0),hips=0,spine=0,chest=0,neck=0,head=(0,0,0),jaw=0,tail=(20,8,0,-8,-12),sway=(0,)*5,hands=None,feet=None,twist=0,lean=0,elbow=None):
        """hands: {'L': (x, y, z, palm)} from the ground under its middle, or None to stay where they stand. feet the same."""
        t={'hips':(hips,0,lean),'spine':(spine,twist,0),'chest':(chest,twist,0),'neck':(neck,0,0),'head':head,'jaw':(jaw,0,0)}
        for i in range(5):t['tail%d'%(i+1)]=(-tail[i],sway[i],0)
        self.start(t,move)
        for s,k in S:
            g=(hands or {}).get(s);q=self.at['hand_'+s] if g is None else np.array((g[0]*k,g[1],g[2]));self.limb('arm_'+s,'fore_'+s,'hand_'+s,q,(elbow or (.55,-.35,-1))*np.array((k,1,1)));self.level('hand_'+s,g[3] if g is not None and len(g)>3 else 0,g[4]*k if g is not None and len(g)>4 else 0)
            g=(feet or {}).get(s);q=self.at['foot_'+s] if g is None else np.array((g[0]*k,g[1],g[2]));self.limb('thigh_'+s,'shin_'+s,'foot_'+s,q,(k*.7,.2,1));self.level('foot_'+s,g[3] if g is not None and len(g)>3 else 0,g[4]*k if g is not None and len(g)>4 else 8*k)
        return self.snap()

def monkey():
    r=Monkey('macaque');P=r.pose;T=math.tau;H=r.at['hand_L'];F=r.at['foot_L']
    def go(name,frames,ph,length,lift,duty,body,steps=8):
        keys=[]
        for i in range(steps):
            t=i/steps;h={};f={}
            for s,_ in S:
                z,y,u=stride(t+ph['F'+s],length,lift,duty);h[s]=(H[0]-.006,H[1]+y,H[2]+z,u*40);z,y,u=stride(t+ph['B'+s],length,lift,duty);f[s]=(F[0]-.004,F[1]+y,F[2]+z,u*40)
            keys.append((round(i*frames/steps,2),P(hands=h,feet=f,**body(t))))
        r.clip(name,frames,keys,pace=length/(duty*frames/24))
    r.clip('stand',110,[(i*13.75,P(head=(4*math.sin(i*T/8),16*math.sin(i*T/8+1),0),spine=1.5*math.sin(i*T/8),sway=wag(i/8,8))) for i in range(8)])
    go('walk',20,{'BL':0,'FL':.25,'BR':.5,'FR':.75},.20,.034,.62,lambda t:dict(move=(.006*math.sin(t*T),-.004+.004*math.cos(t*T*2),0),twist=2.5*math.sin(t*T),head=(3*math.cos(t*T*2),0,0),tail=(-10,-10,4,14,18),sway=wag(t,8)))
    go('run',11,{'BL':.02,'BR':.10,'FL':.50,'FR':.58},.50,.070,.32,lambda t:dict(move=(0,.016+.026*math.sin(t*T+.6),0),hips=18*math.cos(t*T+.3),spine=-20*math.cos(t*T+.3),chest=-10*math.cos(t*T+.3),neck=6+8*math.cos(t*T),tail=(-30,-14,4,14,18),sway=wag(t,4)))
    go('trot',13,{'BL':0,'FR':.04,'BR':.5,'FL':.54},.36,.058,.46,lambda t:dict(move=(.004*math.sin(t*T),.004+.013*math.cos(t*T*2),0),spine=3*math.cos(t*T*2),neck=4,head=(-3+4*math.cos(t*T*2),0,0),twist=3*math.sin(t*T),tail=(-24,-20,-4,12,20),sway=wag(t,8)))
    # Sitting up, knees out, hands free.
    base=dict(move=(0,-.176,.045),hips=-66,spine=8,chest=12,neck=24,tail=(66,2,-2,-4,-6),sway=(10,14,16,16,12),feet={'L':(.078,.038,.085,0,16),'R':(.078,.038,.085,0,16)})
    knees={'L':(.070,.135,.095,30),'R':(.070,.135,.095,30)}
    sit=lambda hands=None,y=0,x=0,z=0,**k:P(**{**base,'hands':{**knees,**(hands or {})},'head':(28+x,y,z),**k})
    r.clip('sit',180,[(0,sit()),(18,sit(None,-34,-2,-4)),(58,sit(None,-30,2,-3)),(70,sit(None,28,-4,4)),(112,sit(None,34,0,4)),(126,sit(None,6,-14,0)),(156,sit(None,0,4,0))])
    r.clip('sleep',120,[(0,sit({'L':(.030,.150,.070,20),'R':(.030,.140,.075,20)},0,26,6,neck=34)),(60,sit({'L':(.030,.150,.070,20),'R':(.030,.140,.075,20)},0,28,6,neck=34,spine=10))])
    r.clip('scratch',56,[(0,sit({'R':(.115,.205,-.005,60)},14,8,10)),(8,sit({'R':(.115,.165,.000,60)},14,8,10)),(14,sit({'R':(.115,.205,-.005,60)},14,8,10)),(20,sit({'R':(.115,.165,.000,60)},14,8,12)),(26,sit({'R':(.115,.205,-.005,60)},12,8,10)),(32,sit({'R':(.115,.165,.000,60)},14,8,10)),(40,sit({'R':(.085,.18,.06,40)},0,10,0)),(48,sit({'R':(.112,.200,-.005,60)},14,8,10))])
    sit(None,0,0);m=r.P['jaw']+r.R['head']@np.array((0,-.004,.034));mouth={'L':(.014,m[1]-.012,m[2]+.004,-70),'R':(.014,m[1]-.016,m[2]+.006,-70)};lap={'L':(.022,.185,.125,-20),'R':(.022,.180,.128,-20)}
    r.clip('eat',64,[(0,sit(lap,0,12)),(9,sit(mouth,0,-2,0,jaw=22)),(14,sit(mouth,0,2,3,jaw=4)),(24,sit(lap,-14,6,0,jaw=10)),(29,sit(lap,-16,4,0,jaw=0)),(34,sit(lap,-16,4,0,jaw=10)),(39,sit(lap,8,6,0,jaw=0)),(44,sit(lap,10,6,0,jaw=9)),(50,sit(lap,6,10,0,jaw=0)),(57,sit(lap,0,12,0,jaw=6))],held='hands')
    r.clip('beg',72,[(0,sit({'R':(.045,.205,.185,-60)},0,-14,6)),(14,sit({'R':(.045,.230,.195,-60)},0,-18,-8,jaw=10)),(28,sit({'R':(.045,.205,.185,-60)},4,-14,8)),(44,sit({'R':(.045,.232,.195,-60)},-4,-18,10,jaw=10)),(58,sit({'R':(.045,.208,.188,-60)},0,-14,-6))])
    # On its hind legs.
    tall=dict(move=(0,.030,.090),hips=-74,spine=2,chest=4,neck=30,tail=(60,-6,-16,-14,-8),feet={'L':(.055,.038,-.045,0,14),'R':(.055,.038,-.045,0,14)})
    up=lambda l=(.075,.250,.070,20),h=(.075,.250,.070,20),y=0,x=0,z=0,**k:P(**{**tall,'hands':{'L':l,'R':h},'head':(40+x,y,z),**k})
    r.clip('look_out',120,[(0,up()),(16,up(y=-36)),(48,up(y=-30,x=-4)),(62,up(y=30)),(94,up(y=36,x=-4)),(108,up(x=-12))])
    r.clip('take',34,[(0,P()),(9,up((.050,.330,.190,-20),(.050,.340,.200,-20),x=4)),(15,up((.030,.300,.230,-30),(.030,.300,.230,-30),x=14)),(22,up((.026,.330,.120,-60),(.026,.330,.120,-60),x=10)),(33,sit(lap,0,12))],loop=False)
    r.clip('pick_up',30,[(0,P()),(10,P(move=(0,-.050,.01),chest=12,neck=10,hands={'R':(.030,.030,.175,10)},head=(16,0,0))),(16,P(move=(0,-.050,.01),chest=12,neck=10,hands={'R':(.030,.032,.170,10)},head=(16,0,0))),(29,sit(lap,0,12))],loop=False)
    r.clip('throw',36,[(0,up()),(9,up((.060,.330,.170,0),(.120,.560,-.050,-110),x=-4,twist=-16)),(14,up((.085,.260,.080,0),(.080,.620,.080,-80),x=0,twist=0)),(18,up((.100,.240,.020,0),(.030,.330,.215,20),x=12,twist=14,chest=16)),(26,up((.090,.250,.040,0),(.060,.250,.130,20),x=8,twist=8,chest=8)),(35,up())],loop=False,release=15)
    hop=lambda h,a,j:up((.120,.300+a,.040,0),(.120,.300-a,.040,0),x=-10,jaw=j,move=(0,.030+h,.090),feet={'L':(.060,.038+h,-.045,h*300,14),'R':(.060,.038+h,-.045,h*300,14)})
    r.clip('screech',28,[(0,hop(0,.03,26)),(5,hop(.055,-.05,30)),(10,hop(0,.02,22)),(14,hop(0,-.03,28)),(19,hop(.055,.05,30)),(24,hop(0,-.02,24))])
    # Straight up something. The game stands it on end.
    def grip(i):
        t=i/8;h={};f={}
        for s,k in S:
            z,y,u=stride(t+(0 if s=='L' else .5),.17,.030,.6);h[s]=(.055,.035+y,.150+z,-10);z,y,u=stride(t+(.5 if s=='L' else 0),.17,.030,.6);f[s]=(.075,.035+y,-.085+z,-6)
        return P(move=(0,-.105,0),hands=h,feet=f,neck=0,head=(4,8*math.sin(t*T),0),tail=(-30,-20,-10,0,10),sway=wag(t,8))
    r.clip('climb',18,[(i*2.25,grip(i)) for i in range(8)],pace=.17/(.6*18/24))
    r.clip('leap',22,[(0,P()),(5,P(move=(0,-.070,-.02),hips=-10,chest=10,neck=-8)),(10,P(move=(0,.040,.03),hips=-18,neck=10,hands={'L':(.060,.150,.260,40),'R':(.060,.150,.260,40)},feet={'L':(.050,.080,-.260,60),'R':(.050,.080,-.260,60)},tail=(0,0,0,0,0))),(15,P(move=(0,.020,0),hips=10,hands={'L':(.060,.040,.200,10),'R':(.060,.040,.200,10)},feet={'L':(.060,.120,-.10,30),'R':(.060,.120,-.10,30)},tail=(-20,0,0,0,0))),(21,P())],loop=False)
    # Sunglasses: out of the hands and on to the nose, a push with one finger, and a look round to see who saw.
    def touch(pose,off,palm=-60,s=1):
        # Where a hand has to be for its fingers to be at this spot on the face. off is from the middle of the eyes.
        pose();q=r.P['head']+r.R['head']@np.array((off[0]*s,.0435+off[1],.061+off[2]));return (q[0]*s,q[1],q[2],palm)
    def both(off,palm=-60,**k):
        f=lambda h=None:up(*([h['L'],h['R']] if h else []),**k);return f({'L':touch(f,off,palm),'R':touch(f,off,palm,-1)})
    def one(off,palm=-60,**k):
        f=lambda h=None:up(*([(.075,.250,.070,20),h] if h else []),**k);return f(touch(f,off,palm,-1))
    top_=(.050,.040,.030);arm=(.056,.000,.022);bridge=(-.004,-.006,.036)
    r.clip('shades_on',54,[(0,up((.050,.330,.150,-20),(.050,.330,.150,-20),x=12)),(8,both(top_,x=14)),(12,both(top_,x=14)),(17,both(arm,x=2)),(20,both(arm,x=-2)),(27,one((.004,-.004,.052),-70,x=-4)),(31,one(bridge,-70,x=-14)),(38,up(x=-10,y=-30,z=-6)),(47,up(x=-8,y=28,z=8)),(53,up())],loop=False,on=12)
    lazy={'L':(.074,.120,.105,30),'R':(.074,.120,.105,30)};back=dict(hips=-78,spine=2,chest=4,neck=22,move=(0,-.176,.030))
    def pull(y,x,z,off):
        f=lambda h=None:sit({**lazy,**({'R':h} if h else {})},y,x,z,**back);return f(touch(f,off,-60,-1))
    held_=(.046,-.004,.030);down_=(.046,-.020,.036)
    r.clip('cool',200,[(0,sit(lazy,0,2,0,**back)),(12,sit(lazy,-6,8,-5,**back)),(24,sit(lazy,-10,2,0,**back)),(36,sit(lazy,-6,8,5,**back)),(48,sit(lazy,0,2,0,**back)),(70,sit(lazy,26,0,6,**back)),(100,sit(lazy,30,4,8,**back)),(112,pull(24,8,4,held_)),(120,pull(24,16,4,down_)),(146,pull(-16,16,-4,down_)),(154,pull(-12,4,-2,held_)),(170,sit(lazy,-4,0,0,**back))],slip=[[0,0],[113,0],[120,1],[146,1],[153,0]])
    # What it does with whatever it has made off with. held is where the thing is meanwhile.
    knee=(.070,.135,.095,30);chin=dict(neck=30)
    def dab(off,palm=-60,s=-1,**k):
        """Sitting, with one hand just so on the face."""
        f=lambda h=None:sit({('L' if s>0 else 'R'):h} if h else None,**k);return f(touch(f,off,palm,s))
    lips=(0,-.052,.024)
    r.clip('lipstick',190,[(0,sit({'R':(.040,.235,.150,-40)},0,8,0)),(14,dab((.030,-.052,.020),x=-4,jaw=9)),(24,dab((-.018,-.052,.022),x=-4,z=3,jaw=9)),(34,dab((.030,-.054,.020),x=-6,jaw=11)),(44,dab((-.020,-.054,.022),x=-6,z=4,jaw=11)),(54,dab((.022,-.060,.022),x=-8,jaw=8)),
        (66,sit({'R':(.075,.215,.130,-20)},0,-2,0,jaw=0)),(72,sit({'R':(.075,.215,.130,-20)},0,-4,0,jaw=12)),(77,sit({'R':(.075,.215,.130,-20)},0,-4,0,jaw=0)),(82,sit({'R':(.075,.215,.130,-20)},0,-5,0,jaw=13)),(88,sit({'R':(.075,.215,.130,-20)},0,-5,0,jaw=0)),
        (104,sit({'L':(.105,.300,.060,-70),'R':(.075,.205,.120,-20)},-34,-12,-9,twist=8)),(128,sit({'L':(.108,.310,.050,-70),'R':(.075,.205,.120,-20)},-38,-15,-11,twist=9)),(146,sit({'L':(.105,.300,.060,-70),'R':(.075,.205,.120,-20)},30,-12,10,twist=-8)),(170,sit({'L':(.105,.300,.060,-70),'R':(.075,.205,.120,-20)},34,-14,11,twist=-8))],held='lips')
    def stroke_(side,k):return [(k,dab((side*.012,.062,.016),-90,x=10,z=-6*side)),(k+9,dab((side*.030,.074,-.040),-120,x=16,z=-10*side)),(k+15,dab((side*.052,.030,-.070),-130,x=16,z=-12*side)),(k+20,dab((side*.050,.050,.020),-90,x=8,z=-4*side))]
    r.clip('comb',170,[(0,sit({'R':(.050,.230,.140,-40)},0,4,0))]+stroke_(1,14)+stroke_(1,42)+stroke_(.2,70)+[(104,sit({'R':(.070,.200,.130,-20)},-30,-10,-8)),(124,sit({'R':(.070,.200,.130,-20)},-34,-12,-10)),(142,sit({'R':(.070,.200,.130,-20)},30,-10,8)),(156,sit({'R':(.060,.220,.135,-30)},20,-4,6))],held='crown')
    glass=(.020,.300,.175,-70)
    pat=lambda y,z,o:(lambda f:f(touch(f,o,-80,-1)))(lambda h=None:sit({'L':glass,**({'R':h} if h else {})},y,2,z))
    r.clip('mirror',200,[(0,sit({'L':glass},0,2,0)),(20,sit({'L':glass},-26,0,-10)),(46,sit({'L':glass},-30,-2,-12)),(64,sit({'L':glass},26,0,10)),(88,sit({'L':glass},30,-2,12)),(106,pat(4,0,(.040,.040,-.010))),(114,pat(4,2,(.044,.054,-.014))),(122,pat(4,0,(.040,.040,-.010))),(130,pat(4,2,(.044,.054,-.014))),(150,sit({'L':glass},0,-10,0,jaw=12)),(172,sit({'L':glass},0,-10,-6,jaw=12)),(186,sit({'L':glass},0,0,0))],held='hand_L')
    far=(.120,.395,.185,-40)
    r.clip('selfie',190,[(0,sit({'R':(.050,.225,.150,-50)},0,14,0)),(16,sit({'R':(.050,.232,.150,-50)},-4,16,0)),(30,sit({'R':far},-22,-22,-10,twist=-8)),(38,sit({'R':far},-24,-24,-14,twist=-8,jaw=15)),(62,sit({'R':far},-24,-24,-14,twist=-8,jaw=15)),(76,sit({'R':far,'L':(.085,.340,.075,-90)},-22,-18,12,twist=-8,jaw=2)),(84,sit({'R':far,'L':(.082,.352,.080,-90)},-22,-20,14,twist=-8,jaw=6)),(108,sit({'R':far,'L':(.082,.352,.080,-90)},-22,-20,14,twist=-8,jaw=6)),
        (126,sit({'R':(.036,.240,.140,-60),'L':(.036,.230,.140,-60)},0,16,0)),(140,sit({'R':(.036,.240,.140,-60),'L':(.036,.230,.140,-60)},3,18,4)),(156,sit({'R':(.036,.240,.140,-60),'L':(.036,.230,.140,-60)},0,14,-4,jaw=10)),(174,sit({'R':(.050,.225,.150,-50)},0,14,0))],held='hand_R')
    page={'L':(.066,.215,.145,-50),'R':(.066,.215,.145,-50)};low_={'L':(.066,.150,.150,-40),'R':(.066,.150,.150,-40)}
    r.clip('read',240,[(0,sit(page,-10,14,0)),(22,sit(page,10,14,0)),(26,sit(page,-10,17,0)),(50,sit(page,10,17,0)),(54,sit(page,-10,20,0)),(76,sit(page,8,20,0)),(92,sit({**page,'R':touch(lambda:sit(page,0,10,0),(.006,-.055,.030),-60,-1)},0,8,4)),(108,sit(page,0,12,0)),(126,sit(low_,-34,-14,-4)),(150,sit(low_,30,-14,4)),(166,sit(page,0,10,0)),(178,sit(page,0,4,0,jaw=20)),(204,sit(page,4,6,3,jaw=16)),(220,sit(page,-6,12,0))],held='hands')
    snug={'L':(.030,.215,.095,-30),'R':(.030,.225,.100,-30)}
    r.clip('hug',150,[(0,sit(snug,16,18,16)),(36,sit(snug,16,20,18,lean=5)),(74,sit(snug,-14,18,-16)),(112,sit(snug,-14,20,-18,lean=-5))],held='hands')
    def sup(x,j,**k):
        """Both hands round something with its top in the mouth."""
        f=lambda h=None:sit(h,0,x,0,jaw=j,**k);f();m=r.P['head']+r.R['head']@np.array((0,-.030,.150));return f({s:(.034,m[1],m[2],-60) for s in 'LR'})
    r.clip('drink',150,[(0,sup(6,4)),(18,sup(-6,8)),(34,sup(-34,10)),(44,sup(-36,5)),(52,sup(-34,10)),(60,sup(-36,5)),(68,sup(-34,10)),(82,sup(-6,2)),(92,sup(2,16)),(104,sup(4,18)),(116,sup(4,0)),(134,sup(6,3))],held='mouth')
    look_=lambda h,x=12,y=0,z=0,**k:sit({'L':(.030,h,.140,-40),'R':(.030,h,.140,-40)},y,x,z,**k);aloft={'L':(.050,.500,.060,-150),'R':(.050,.500,.060,-150)}
    r.clip('show',200,[(0,look_(.190)),(18,look_(.215,14,8,8)),(36,look_(.215,14,-8,-8)),(52,look_(.245,6,0,0)),(58,look_(.250,4,3,0,jaw=6)),(64,look_(.245,8,-3,0)),(82,look_(.200,10)),(94,sit(aloft,0,-26,0,jaw=16)),(118,sit(aloft,-16,-28,-6,jaw=16)),(140,sit(aloft,16,-28,6,jaw=16)),(158,look_(.200,10)),(176,look_(.190,4,-26,0))],held='hands')
    beat=lambda i:sit({'L':(.070,.135+.024*(i%2),.095,30),'R':(.070,.135+.024*((i+1)%2),.095,30)},12*math.sin(i*T/8),6+12*(i%2),7*math.sin(i*T/8),chest=12+3*(i%2),feet={'L':(.078,.038,.085,24*(i%2),16),'R':(.078,.038,.085,0,16)})
    r.clip('tap',80,[(i*5,beat(i)) for i in range(16)])
    # Up on somebody's shoulders with a leg either side of their neck, holding on to their hair.
    astride=lambda y,x,z=0,j=0,b=0:P(move=(0,-.150+b,.050),hips=-70,spine=10,chest=14,neck=26,head=(30+x,y,z),jaw=j,tail=(50,-10,-20,-10,10),sway=(6,10,12,10,6),hands={'L':(.050,.150,.170,10),'R':(.050,.150,.170,10)},feet={'L':(.100,-.020,.090,30,10),'R':(.100,-.020,.090,30,10)})
    r.clip('ride',48,[(0,astride(0,-6)),(12,astride(-22,-10,-4,8,.008)),(24,astride(0,-6,0,0)),(36,astride(24,-10,4,8,.008))])
    # And then somebody's whole view of the world is two small palms.
    peek=lambda y,x,z=0,j=0,b=0:P(move=(0,-.130+b,.085),hips=-58,spine=20,chest=22,neck=22,head=(26+x,y,z),jaw=j,tail=(40,-20,-20,-10,10),sway=(10,14,10,10,6),hands={'L':(.048,-.010,.300,75),'R':(.048,-.010,.300,75)},feet={'L':(.100,-.020,.090,30,10),'R':(.100,-.020,.090,30,10)})
    r.clip('blindfold',24,[(0,peek(0,-6,0,14)),(6,peek(-14,-10,-8,20,.010)),(12,peek(0,-6,0,14)),(18,peek(14,-10,8,20,.010))])
    # Held out at arm's length under the arms, and having none of it.
    def kick_(i):
        a=math.sin(i*T/4);b=math.cos(i*T/4)
        return P(move=(0,.060,.080),hips=-84+4*a,spine=2,chest=4,neck=32,head=(36+6*b,14*a,6*b),jaw=10+14*(i%2),twist=5*a,tail=(70,10*b,-10*a,20,20),sway=wag(i/4,26),hands={'L':(.135,.330+.040*a,.110+.02*b,-40),'R':(.135,.330-.040*a,.110-.02*b,-40)},feet={'L':(.060,.010+.060*max(0,a),.020+.070*a,20),'R':(.060,.010+.060*max(0,-a),.020-.070*a,20)})
    r.clip('dangle',14,[(i*3.5,kick_(i)) for i in range(4)])
    # With something round it from the knees to the neck, and its arms inside.
    def squeezed(i):
        a=math.sin(i*T/4);b=math.cos(i*T/4)
        return P(move=(0,.004+.006*b,.090),hips=-76,spine=2,chest=4,neck=30,head=(32+5*b,16*a,9*a),jaw=14+12*(i%2),lean=3*a,tail=(60,-20+10*b,-20,-10*a,10),sway=wag(i/4,22),hands={'L':(.056,.226,.040,30),'R':(.056,.226,.040,30)},feet={'L':(.040,.038+.016*max(0,a),-.040,20*max(0,a),10),'R':(.040,.038+.016*max(0,-a),-.040,20*max(0,-a),10)})
    r.clip('squeezed',12,[(i*3,squeezed(i)) for i in range(4)])
    # A jump in three parts, for somebody who does not know how far it is until they get there.
    reach=lambda h,f,**k:dict(hands={'L':h,'R':h},feet={'L':f,'R':f},**k)
    r.clip('rise',9,[(0,P(**reach((.058,.040,.110,0),(.055,.038,-.170,30),move=(0,-.050,.01),hips=-8,chest=6,neck=-6,tail=(-6,10,14,8,4)))),(3,P(**reach((.055,.190,.250,30),(.050,.050,-.290,64),move=(0,.040,.03),hips=-20,chest=4,neck=8,head=(6,0,0),tail=(-20,-10,0,6,8)))),(8,P(**reach((.062,.180,.235,20),(.055,.095,-.230,54),move=(0,.040,.02),hips=-14,neck=6,head=(2,0,0),tail=(-34,-16,4,14,16))))],loop=False)
    r.clip('fall',20,[(i*5,P(**reach((.095+.006*math.sin(i*T/4),.130,.190,10),(.090-.006*math.sin(i*T/4),.085,-.150,20),move=(0,.040,0),hips=6,chest=-6,neck=-4,head=(-14,0,0),tail=(-62,-26,6,20,24),sway=wag(i/4,14)))) for i in range(4)])
    r.clip('land',10,[(0,P(**reach((.070,.040,.120,0),(.066,.038,-.110,0),move=(0,-.085,.005),hips=8,chest=-4,neck=-10,head=(-10,0,0),tail=(-50,-20,8,20,20)))),(3,P(**reach((.066,.040,.105,0),(.060,.038,-.120,0),move=(0,-.060,.004),hips=4,neck=-4,head=(-4,0,0),tail=(-10,0,6,8,6)))),(9,P())],loop=False)
    # Flat out up a wall. Like climb, the game stands it on end: forward is up and the ground is the wall.
    def bound(i):
        t=i/8;h={};f={}
        for s,k in S:
            z,y,u=stride(t+(0 if s=='L' else .16),.34,.050,.5);h[s]=(.062,.035+y,.165+z,-10);z,y,u=stride(t+(.52 if s=='L' else .68),.34,.050,.5);f[s]=(.080,.035+y,-.095+z,-6)
        c=math.cos(t*T);return P(move=(0,-.100+.012*math.sin(t*T),.018*c),hands=h,feet=f,hips=7*c,spine=-7*c,neck=2,head=(6,0,0),tail=(-26-10*c,-22,-10,6,16),sway=wag(t,12))
    r.clip('scramble',11,[(i*11/8,bound(i)) for i in range(8)],pace=.34/(.5*11/24))
    paw={'hands':{'L':(.070,.035,.205,-10),'R':(.066,.035,.150,-10)},'feet':{'L':(.086,.035,-.060,-6),'R':(.082,.035,-.125,-6)}}
    r.clip('cling',90,[(0,P(move=(0,-.112,0),neck=-4,head=(4,0,0),tail=(-20,-24,-16,-4,8),sway=wag(0,10),**paw)),(22,P(move=(0,-.110,0),neck=-6,head=(0,38,0),tail=(-20,-24,-16,-4,8),sway=wag(.25,10),**paw)),(45,P(move=(0,-.112,0),neck=-4,head=(4,16,0),tail=(-20,-24,-16,-4,8),sway=wag(.5,10),**paw)),(68,P(move=(0,-.110,0),neck=-6,head=(0,-40,0),tail=(-20,-24,-16,-4,8),sway=wag(.75,10),**paw))])
    # By its hands. They are at (0, .725, .05) from its feet, and the game turns it about them.
    held=lambda l,h,**k:P(**{**dict(hips=-80,spine=0,chest=-2,neck=26,hands={'L':(.048,.725,.050,-90),'R':(.048,.725,.050,-90)},feet={'L':l,'R':h}),**k})
    down=(.050,.030,.010,30);
    r.clip('hang',80,[(i*20,held((.050,.030,.012+.012*math.sin(i*T/4),34),(.050,.044,.004-.012*math.sin(i*T/4),34),move=(0,.050,.085),head=(30,14*math.sin(i*T/4),0),tail=(66,-8,-10,-6,-2),sway=wag(i/4,12))) for i in range(4)])
    # Not played but looked up: 0 is right at the back of a swing and 20 right at the front.
    r.clip('swing',21,[(0,held((.052,.075,-.120,70),(.052,.085,-.105,70),move=(0,.055,.075),hips=-70,chest=6,neck=16,head=(18,0,0),tail=(30,-22,-14,0,8))),(10,held(down,down,move=(0,.050,.085),head=(26,0,0),tail=(54,-10,-10,-6,0))),(20,held((.058,.175,.190,-20),(.058,.165,.200,-20),move=(0,.060,.085),hips=-92,chest=-10,neck=34,head=(24,0,0),tail=(84,10,4,-4,-12)))],loop=False)
    # Hands on the edge, over the top, and up.
    r.clip('pull_up',11,[(0,held(down,down,move=(0,.050,.085),head=(10,0,0),tail=(50,-10,-10,-6,0))),(4,P(move=(0,.070,.060),hips=-50,chest=8,neck=8,hands={'L':(.075,.190,.215,0),'R':(.075,.190,.215,0)},feet={'L':(.060,.090,-.060,50),'R':(.060,.050,-.100,60)},head=(4,0,0),tail=(10,-20,-10,4,10))),(7,P(move=(0,-.030,.010),hips=-14,neck=-6,hands={'L':(.060,.040,.130,0),'R':(.060,.040,.130,0)},feet={'L':(.066,.060,-.010,20),'R':(.060,.040,-.120,30)},tail=(-24,-20,4,14,16))),(10,P())],loop=False)
    # Along something no wider than its hands.
    thin=lambda t,b:dict(hands={'L':(.012,.040,.110+b,0),'R':(.012,.040,.060-b,0)},feet={'L':(.012,.038,-.095-b,0),'R':(.012,.038,-.145+b,0)})
    r.clip('balance',72,[(i*9,P(move=(.010*math.sin(i*T/8),-.030,0),lean=5*math.sin(i*T/8),neck=6,head=(-2,10*math.sin(i*T/8+2),-5*math.sin(i*T/8)),tail=(4,-14,-6,4,8),sway=(16*math.sin(i*T/8+2.6),22*math.sin(i*T/8+2.2),24*math.sin(i*T/8+1.8),22*math.sin(i*T/8+1.4),16*math.sin(i*T/8+1)),**thin(0,.004*math.sin(i*T/8)))) for i in range(8)])
    keys=[]
    for i in range(8):
        t=i/8;h={};f={}
        for s,_ in S:
            z,y,u=stride(t+{'L':.0,'R':.46}[s],.44,.055,.38);h[s]=(.012,H[1]+y,H[2]+z,u*40);z,y,u=stride(t+{'L':.52,'R':.98}[s],.44,.055,.38);f[s]=(.012,F[1]+y,F[2]+z,u*40)
        keys.append((i*12/8,P(hands=h,feet=f,move=(0,-.020+.014*math.sin(t*T*2),0),hips=8*math.cos(t*T),spine=-8*math.cos(t*T),neck=4,head=(-2,0,0),tail=(-26,-16,0,12,18),sway=(14*math.sin(t*T),20*math.sin(t*T-.5),22*math.sin(t*T-1),18*math.sin(t*T-1.5),12*math.sin(t*T-2)))))
    r.clip('rail',12,keys,pace=.44/(.38*12/24))
    # Frightened out of its skin, and off.
    yikes=lambda h,a,j:up((.120,.560+a,.060,-150),(.120,.560-a,.060,-150),x=-16,jaw=j,move=(0,.030+h,.070),hips=-70,chest=-8,feet={'L':(.090,.038+h*.7,-.020,h*200,24),'R':(.090,.038+h*.7,-.020,h*200,24)},tail=(80,-30,-24,-10,6),elbow=(1,.2,-.4))
    r.clip('fright',14,[(0,yikes(0,0,10)),(3,yikes(.070,.03,34)),(7,yikes(.085,-.03,36)),(10,yikes(.040,.03,34)),(13,P(jaw=20,move=(0,-.040,0),tail=(-50,-20,0,8,10)))],loop=False)
    go('bolt',9,{'BL':.02,'BR':.08,'FL':.50,'FR':.56},.66,.095,.27,lambda t:dict(move=(0,.010+.034*math.sin(t*T+.6),0),hips=24*math.cos(t*T+.3),spine=-26*math.cos(t*T+.3),chest=-12*math.cos(t*T+.3),neck=-2+10*math.cos(t*T),head=(-6,14*math.sin(t*T),0),jaw=26,tail=(-70,-24,-4,8,14),sway=wag(t,10)))
    # Which way up is it?
    woozy=lambda a,h=0:sit({'L':(.110,.036,.060,0),'R':(.110,.036,.060,0)},16*math.cos(a),-6+10*math.sin(a),16*math.sin(a),lean=5*math.sin(a),jaw=8)
    r.clip('dazed',30,[(i*5,woozy(i*T/3)) for i in range(5)]+[(25,sit({'L':(.050,.330,.130,-60),'R':(.050,.330,.130,-60)},0,10)),(29,P(move=(0,-.030,0)))],loop=False)
    # Rolled up, for going head over heels.
    ball=dict(move=(0,-.020,0),hips=-26,spine=34,chest=36,neck=34,head=(26,0,0),hands={'L':(.050,.130,.060,30),'R':(.050,.130,.060,30)},feet={'L':(.052,.120,.020,20),'R':(.052,.120,.020,20)},tail=(60,34,34,34,30))
    r.clip('tuck',8,[(0,P(**ball)),(4,P(**{**ball,'head':(30,0,0)}))])
    # Flat out along the floor, hands first.
    r.clip('slide',10,[(i*2.5,P(move=(.003*math.sin(i*T/4),-.158+.003*math.cos(i*T/4),0),hips=0,spine=2,chest=4,neck=26,head=(-30,0,0),tail=(-2,-4,-2,2,4),sway=wag(i/4,7),hands={'L':(.062,.034+.010*max(0,math.sin(i*T/4)),.262,6),'R':(.062,.034+.010*max(0,-math.sin(i*T/4)),.262,6)},feet={'L':(.080,.036,-.275+.012*math.sin(i*T/4),58),'R':(.080,.036,-.275-.012*math.sin(i*T/4),58)})) for i in range(4)])
    # On a night out.
    from animal_dances import dances
    dances(r,turn,stride)
    r.save()


# ------------------------------------------------------------------ birds
class Bird(Rig):
    def pose(self,move=(0,0,0),body=(0,0,0),neck=(0,0,0),head=(0,0,0),beak=0,tail=0,feet=None,wing=None,tuck=0,fold=(0,0,0)):
        """wing: None when folded away, or (up, back, wrist up, wrist back, tip up) in degrees for both sides. feet: {'L': (x, y, z, toes)}."""
        t={'body':body,'neck':neck,'head':head,'beak':(beak,0,0),'tail':(tail,0,0)};z={}
        for s,k in S:
            z['wing_'+s]=1 if wing else .001;z['fold_'+s]=.001 if wing else 1;t['fold_'+s]=(fold[0],fold[1]*k,fold[2]*k)
            if wing:t['wing_'+s]=(wing[5] if len(wing)>5 else 0,wing[1]*k,wing[0]*k);t['wrist_'+s]=(0,wing[3]*k,wing[2]*k);t['tip_'+s]=(0,(wing[6] if len(wing)>6 else 0)*k,wing[4]*k)
        if tuck:
            for s,k in S:t['thigh_'+s]=(78*tuck,0,0);t['shank_'+s]=(18*tuck,0,0);t['foot_'+s]=(62*tuck,0,0)
        self.start(t,move,z)
        if not tuck:
            for s,k in S:
                x,y,q,e=(*(feet or {}).get(s,(0,0,0)),0)[:4];self.limb('thigh_'+s,'shank_'+s,'foot_'+s,self.at['foot_'+s]+np.array((x*k,y,q)),(0,0,-1));self.level('foot_'+s,e)
        return self.snap()

def gull():
    r=Bird('gull');P=r.pose;T=math.tau
    r.clip('stand',130,[(0,P()),(14,P(head=(0,-40,0))),(44,P(head=(0,-44,0))),(50,P(head=(-6,20,6))),(84,P(head=(-4,24,6))),(90,P(neck=(6,0,0),head=(0,0,0))),(112,P(neck=(4,0,0)))])
    keys=[]
    for i in range(8):
        t=i/8;f={}
        for s,o in (('L',0),('R',.5)):
            z,y,u=stride(t+o,.13,.030,.6);f[s]=(-.008,y,z,u*50)
        keys.append((i*2,P(move=(.008*math.sin(t*T),.002*math.cos(t*T*2),0),body=(0,4*math.sin(t*T),-3*math.sin(t*T)),neck=(5*math.cos(t*T*2),0,0),head=(-5*math.cos(t*T*2),-4*math.sin(t*T),0),feet=f)))
    r.clip('walk',16,keys,pace=.13/(.6*16/24))
    keys=[]
    for i in range(8):
        t=i/8;f={}
        for s,o in (('L',0),('R',.5)):
            z,y,u=stride(t+o,.20,.045,.5);f[s]=(-.008,y,z,u*60)
        keys.append((i*1.25,P(move=(0,.004*math.cos(t*T*2),0),body=(-4,0,0),neck=(16,0,0),head=(-10,0,0),feet=f)))
    r.clip('run',10,keys,pace=.20/(.5*10/24))
    r.clip('peck',40,[(0,P(body=(16,0,0),neck=(44,0,0),head=(20,0,0))),(7,P(body=(38,0,0),neck=(76,0,0),head=(26,0,0),beak=14,tail=-10)),(11,P(body=(38,0,0),neck=(76,0,0),head=(26,0,0),beak=2,tail=-10)),(18,P(body=(16,0,0),neck=(40,0,0),head=(10,10,0),beak=8)),(24,P(body=(38,0,0),neck=(74,8,0),head=(28,0,0),beak=14,tail=-10)),(28,P(body=(38,0,0),neck=(74,8,0),head=(28,0,0),beak=2,tail=-10))])
    cry=lambda b,h:P(body=(-6,0,0),neck=(-14+h,0,0),head=(-34+h,0,0),beak=b)
    r.clip('call',64,[(0,P(body=(14,0,0),neck=(50,0,0),head=(20,0,0),beak=20)),(12,P(body=(16,0,0),neck=(56,0,0),head=(22,0,0),beak=24)),(20,cry(26,0)),(25,cry(8,4)),(30,cry(28,-2)),(35,cry(8,4)),(40,cry(28,-2)),(45,cry(8,4)),(50,cry(28,0)),(58,P(neck=(10,0,0),beak=4))])
    r.clip('preen',96,[(0,P(neck=(30,60,0),head=(40,70,0)))]+[(10+i*8,P(neck=(34+4*(i%2),66,0),head=(44+8*(i%2),74,6*(i%2)),beak=10*(i%2),fold=(0,-6,6))) for i in range(9)]+[(86,P(neck=(10,20,0),head=(0,10,0)))])
    r.clip('sit',120,[(0,P(move=(0,-.092,0),neck=(16,0,0),head=(-6,0,0),feet={'L':(0,0,.02),'R':(0,0,.02)})),(50,P(move=(0,-.092,0),neck=(16,0,0),head=(-6,34,0),feet={'L':(0,0,.02),'R':(0,0,.02)})),(90,P(move=(0,-.092,0),neck=(16,0,0),head=(-6,-28,0),feet={'L':(0,0,.02),'R':(0,0,.02)}))])
    r.clip('sleep',110,[(0,P(move=(0,-.092,0),neck=(20,70,0),head=(20,84,0),feet={'L':(0,0,.02),'R':(0,0,.02)})),(55,P(move=(0,-.090,0),neck=(21,70,0),head=(20,84,0),feet={'L':(0,0,.02),'R':(0,0,.02)}))])
    air=dict(body=(-4,0,0),neck=(52,0,0),head=(-40,0,0),tuck=1)
    def flap(t,a=46,up=10,**k):
        s=math.sin(t*T);c=math.cos(t*T);return P(**{**air,**k},move=(0,-.022*s,0),wing=(up+a*s,-4+8*c,-6-22*c-8*s,6+14*max(0,c),-10-26*c,-10*c,6*max(0,c)))
    r.clip('fly',11,[(i*11/8,flap(i/8)) for i in range(8)],pace=7)
    glide=lambda z,w:P(**{**air,'body':(-3,0,z)},wing=(9+w,-3,-9-w*.5,-4,-6))
    r.clip('glide',96,[(0,glide(0,0)),(24,glide(3,1.5)),(48,glide(0,-1)),(72,glide(-3,1.5))],pace=6)
    r.clip('hover',9,[(i*9/8,flap(i/8,52,16,body=(-34,0,0),neck=(56,0,0),head=(-6,0,0),tuck=.35,tail=20)) for i in range(8)])
    r.clip('leap',12,[(0,P(move=(0,-.03,0),body=(-10,0,0))),(3,P(move=(0,.03,0),body=(-22,0,0),wing=(62,0,10,0,10))),(7,P(move=(0,.05,0),body=(-20,0,0),wing=(-30,4,-10,4,-10))),(11,flap(.2))],loop=False)
    # Elbows in and down it comes. Then feet first, wings up, with an open mind and an open beak.
    fall=lambda z:P(**{**air,'body':(4,0,z)},wing=(20,34,-34,-62,-12,0,-8))
    r.clip('stoop',24,[(0,fall(0)),(8,fall(5)),(16,fall(-5))],pace=11)
    r.clip('strike',12,[(0,P(body=(-30,0,0),neck=(50,0,0),head=(10,0,0),beak=26,wing=(58,-6,14,4,10),feet={'L':(-.01,.02,.09,-40),'R':(-.01,.02,.09,-40)})),(4,P(body=(-20,0,0),neck=(74,0,0),head=(22,0,0),beak=6,wing=(-20,2,-8,8,-14),feet={'L':(-.01,.0,.06,-20),'R':(-.01,.0,.06,-20)})),(11,flap(.3))],loop=False)
    r.save()

def pelican():
    r=Bird('pelican');P=r.pose;T=math.tau
    # The bill rests on the chest unless there is something to see.
    calm=dict(neck=(-4,0,0),head=(32,0,0))
    r.clip('stand',170,[(0,P(**calm)),(30,P(neck=(-4,8,0),head=(30,26,0))),(70,P(neck=(-4,10,0),head=(28,34,4))),(100,P(neck=(-2,-8,0),head=(26,-24,0))),(140,P(neck=(-4,-8,0),head=(30,-30,-4)))])
    keys=[]
    for i in range(8):
        t=i/8;f={}
        for s,o in (('L',0),('R',.5)):
            z,y,u=stride(t+o,.24,.060,.6);f[s]=(-.022,y,z,u*46)
        keys.append((i*3,P(move=(.030*math.sin(t*T),.006*math.cos(t*T*2),0),body=(0,7*math.sin(t*T),-9*math.sin(t*T)),neck=(-2+3*math.cos(t*T*2),0,6*math.sin(t*T)),head=(30-3*math.cos(t*T*2),-6*math.sin(t*T),0),feet=f)))
    r.clip('walk',24,keys,pace=.24/(.6*24/24))
    keys=[]
    for i in range(8):
        t=i/8;f={}
        for s,o in (('L',0),('R',.5)):
            z,y,u=stride(t+o,.38,.085,.5);f[s]=(-.020,y,z,u*55)
        keys.append((i*1.75,P(move=(.022*math.sin(t*T),.010*math.cos(t*T*2),0),body=(-6,6*math.sin(t*T),-7*math.sin(t*T)),neck=(16,0,0),head=(4,0,0),beak=8+6*math.cos(t*T*2),feet=f,wing=(26+20*math.sin(t*T*2),10,-30,-70,-20))))
    r.clip('run',14,keys,pace=.38/(.5*14/24))
    r.clip('peck',60,[(0,P(body=(10,0,0),neck=(30,0,0),head=(30,0,0))),(12,P(body=(26,0,0),neck=(66,0,0),head=(20,0,0),beak=26,tail=-10)),(20,P(body=(26,0,0),neck=(66,0,0),head=(20,0,0),beak=2,tail=-10)),(32,P(body=(0,0,0),neck=(-14,0,0),head=(-40,0,0),beak=16)),(38,P(body=(0,0,0),neck=(-16,0,0),head=(-46,0,0),beak=4)),(46,P(**calm))])
    r.clip('call',72,[(0,P(neck=(-10,0,0),head=(-20,0,0),beak=10)),(14,P(neck=(-18,0,0),head=(-52,0,0),beak=44)),(24,P(neck=(-18,6,0),head=(-54,8,0),beak=36)),(34,P(neck=(-18,-6,0),head=(-52,-8,0),beak=46)),(44,P(neck=(-14,0,0),head=(-30,0,0),beak=6)),(52,P(neck=(-4,0,0),head=(10,14,0),beak=18)),(58,P(neck=(-4,0,0),head=(14,-14,0),beak=2)),(64,P(neck=(-4,0,0),head=(20,10,0),beak=12))])
    r.clip('preen',110,[(0,P(neck=(16,50,0),head=(60,40,0)))]+[(10+i*9,P(neck=(20+4*(i%2),54,0),head=(66+8*(i%2),44,8*(i%2)),beak=12*(i%2),fold=(0,-5,5))) for i in range(9)]+[(98,P(neck=(6,20,0),head=(30,10,0)))])
    low=dict(move=(0,-.215,0),feet={'L':(0,0,.05),'R':(0,0,.05)})
    r.clip('sit',150,[(0,P(**low,neck=(-6,0,0),head=(34,0,0))),(60,P(**low,neck=(-6,12,0),head=(32,22,0))),(110,P(**low,neck=(-6,-10,0),head=(34,-18,0)))])
    r.clip('sleep',130,[(0,P(**low,neck=(6,56,0),head=(60,70,0))),(65,P(**{**low,'move':(0,-.211,0)},neck=(8,56,0),head=(60,70,0)))])
    air=dict(body=(-3,0,0),neck=(-34,0,0),head=(42,0,0),tuck=1)
    def flap(t,a=36,up=8,**k):
        s=math.sin(t*T);c=math.cos(t*T);return P(**{**air,**k},move=(0,-.050*s,0),wing=(up+a*s,-4+6*c,-4-20*c-8*s,4+10*max(0,c),-8-24*c,-8*c,4*max(0,c)))
    r.clip('fly',19,[(i*19/8,flap(i/8)) for i in range(8)],pace=7)
    glide=lambda z,w:P(**{**air,'body':(-2,0,z)},wing=(7+w,-2,-6-w*.5,-3,4))
    r.clip('glide',120,[(0,glide(0,0)),(30,glide(3,1.5)),(60,glide(0,-1)),(90,glide(-3,1.5))],pace=6)
    r.clip('hover',14,[(i*14/8,flap(i/8,46,16,body=(-34,0,0),neck=(-6,0,0),head=(44,0,0),tuck=.3,tail=20)) for i in range(8)])
    r.clip('leap',17,[(0,P(move=(0,-.07,0),body=(-10,0,0),neck=(6,0,0),head=(10,0,0))),(5,P(move=(0,.06,0),body=(-20,0,0),wing=(56,0,10,0,10))),(11,P(move=(0,.10,0),body=(-18,0,0),wing=(-28,4,-10,4,-10))),(16,flap(.2))],loop=False)
    fall=lambda z,b:P(**{**air,'body':(8,0,z),'neck':(4,0,0),'head':(-4,0,0)},beak=b,wing=(16,16,-18,-26,-6))
    r.clip('stoop',30,[(0,fall(0,30)),(10,fall(5,40)),(20,fall(-5,34))],pace=8)
    r.clip('strike',16,[(0,P(body=(-20,0,0),neck=(28,0,0),head=(0,0,0),beak=46,wing=(50,-6,14,4,10),tuck=.4)),(6,P(body=(-10,0,0),neck=(46,0,0),head=(6,0,0),beak=4,wing=(-16,2,-8,8,-14),tuck=.6)),(15,flap(.3))],loop=False)
    # Whatever it was, it is in the bag now.
    r.clip('gulp',52,[(0,P(body=(4,0,0),neck=(8,0,0),head=(8,0,0),beak=20)),(6,P(move=(0,-.03,.05),body=(22,0,0),neck=(54,0,0),head=(6,0,0),beak=50)),(10,P(move=(0,-.03,.06),body=(24,0,0),neck=(58,0,0),head=(8,0,0),beak=3)),(18,P(neck=(-8,0,0),head=(-20,0,0),beak=6)),(26,P(neck=(-18,0,0),head=(-56,0,0),beak=24)),(31,P(neck=(-18,0,0),head=(-58,0,0),beak=4)),(36,P(neck=(-18,0,0),head=(-54,0,0),beak=16)),(41,P(neck=(-16,0,0),head=(-50,0,0),beak=2)),(51,P(**calm))],loop=False,release=9)
    r.save()

if __name__=='__main__':cat();monkey();gull();pelican()
