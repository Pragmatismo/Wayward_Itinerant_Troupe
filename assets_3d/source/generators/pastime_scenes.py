"""Pastimes that need somewhere to be, or somebody to be with: a towel on the sand, a sandcastle,
the edge of a pool, a game of catch, a dance floor, and a good sit down with some knitting.

activity_* files are scenes with no object. sandcastle.caj belongs to the sandcastle. seats()
adds a few quiet things to every comfortable seat, so run this again after changing one of those.
Bodies are written facing +Z from their own spot, X to their own left. Run after pastime_motion.py.
"""
import json
import math
from pose_kit import HIP,ROOT,back,matrix,minus,mul,node,pose,tracks,write
from pastime_motion import HIPS,P,STAND,SLOT,at,first,gone,left,prop,right,touch

OBJ='animations/default/object/'
FORMAT='wayward-interaction-1'
D=math.degrees


def whole(a):
    """Something that goes on for a while repeats from end to end unless it says which part."""
    if 'repeat_seconds' in a:a.setdefault('loop_start',0);a.setdefault('loop_end',a['frames']-1)
    return a

class Scene:
    """One or two people. Poses are single poses, or a pair when there are two."""
    def __init__(self,asset,title,nodes,slots=None,space=None,frames=None,**extra):
        self.two=slots is not None;self.pose=nodes
        self.roles=['guest','partner'] if self.two else ['guest']
        self.d={'format':FORMAT,'asset':asset,'title':title,'personal_space':space or {'radius':.45},'roles':self.roles,
            'slots':{'here':{'guest':[0,0,0,0],**({'partner':slots} if self.two else {})}},'occupancy':'exclusive','start':next(iter(nodes)),'nodes':{},'actions':{},'variants':{},**extra}
        for k,p in nodes.items():self.d['nodes'][k]={'frames':(frames or {}).get(k,96),'roles':self.rows([(0,p)])}
    def rows(self,keys):
        if not self.two:return {'guest':tracks(SLOT,keys)}
        return {r:tracks(SLOT,[(f,p[i]) for f,p in keys]) for i,r in enumerate(self.roles)}
    def alive(self,name,keys,frames):
        """A node that moves a little."""
        self.d['nodes'][name].update(frames=frames,roles=self.rows([(0,self.pose[name])]+keys+[(frames-1,self.pose[name])]))
    def act(self,key,label,a,b,frames,keys,props=None,**extra):
        rows=self.rows([(0,self.pose[a])]+keys)
        for t in rows.values():
            for j in list(t):
                t[j]=[r for r in t[j] if r[0]>0]
                if not t[j]:del t[j]
        if props:
            for list_ in props.values() if isinstance(props,dict) else [props]:
                for q in list_:q['keys']=[[*k[:5],*[(v+180)%360-180 if abs(v)>180 else v for v in k[5:8]],*k[8:]] for k in q['keys']]
        self.d['actions'][key]={'label':label,'from':a,'to':b,'frames':frames,'roles':rows,**({'props':props if isinstance(props,dict) else {'guest':props}} if props else {}),**extra}
    def save(self):
        for a in self.d['actions'].values():whole(a)
        write(OBJ+self.d['asset']+'.caj',self.d);print(self.d['asset'],len(self.d['actions']))


def steps(name):return json.loads((ROOT/OBJ/(name+'.caj')).read_text())
def lerp(rows,f):
    """A track the way the game reads it, but without taking the short way round."""
    lo=[r for r in rows if r[0]<=f];hi=[r for r in rows if r[0]>f]
    a=lo[-1] if lo else hi[0];b=hi[0] if hi else a;w=0 if a is b else (f-a[0])/(b[0]-a[0])
    return [x+(y-x)*w for x,y in zip(a[1:],b[1:])]
def cut(clip,first_,last,a,b,shift=0,every=3):
    """Part of an old clip that moved the hips, as poses that move the whole body."""
    t={};n=clip['frames']-1
    for j,rows in clip['roles']['guest'].items():
        t[j]=([[0,*a[j][0][1:]]] if j in a and rows[0][0]>0 else [])+rows+([[n,*b[j][0][1:]]] if j in b and rows[-1][0]<n else [])
    out=[]
    for f in range(first_,last+1,every):
        p={j:lerp(rows,f)[:3] for j,rows in t.items() if j!='hips'}
        h=lerp(t['hips'],f);m=matrix(*h[:3]);p['root']=[*h[:3],*minus([h[3],HIP+h[4],h[5]],mul(m,[0,HIP,0]))]
        out.append((f+shift,p))
    return out
def solid(m):
    """A turn, from where the axes should point."""
    return [D(-math.asin(max(-1,min(1,m[1][2])))),D(math.atan2(m[0][2],m[2][2])),D(math.atan2(m[1][0],m[1][1]))]


# ------------------------------------------------------------------ a towel of their own
SEA=1.26                                          # hips when lying on it
def on_back(arms=None,head=(11,0,0),knee=0,lift=0,**k):
    q=dict(legs={'L':(0,1,8,-10),'R':(0,1,8,-10)}) if not knee else dict(feet={'L':(.10,0,SEA+.52),'R':(-.10,.045,SEA+.85)})
    return pose([0,.155+lift,SEA],0,pitch=-90,arms=arms or {'L':(2,2,-4),'R':(2,2,-4)},head=head,**q,**k)
def on_front(arms=None,head=(-10,66,0),shins=(10,10),**k):
    return pose([0,.156,SEA],180,pitch=90,legs={'L':(0,1,shins[0],36),'R':(0,1,shins[1],36)},arms=arms or {'L':(-12,116,-18,95),'R':(-12,116,-18,95)},head=head,**k)
def propped(head=(-18,0,0),shins=(10,10),dx=0,**k):
    h={'L':(-.15+dx,.05,.60),'R':(.15+dx,.05,.60)};h.update(k.pop('hands',{}))
    return pose([0,.15,SEA],180,pitch=88,legs={'L':(0,2,shins[0],30),'R':(0,2,shins[1],30)},hands=h,spine=-30,chest=-8,head=head,**k)
def sat(hands=None,head=(2,0,0),spine=2,pitch=-14,feet=None,hip=(0,.135,1.06),**k):
    f={'L':(.11,0,1.70),'R':(-.11,0,1.64)};f.update(feet or {})
    h={'L':(.25,.03,.80),'R':(-.25,.03,.80)}
    if hands is not None:h.update(hands)
    return pose(list(hip),0,pitch=pitch,feet=f,hands=h,head=head,spine=spine,**k)
def fingers(p,tips,pitch=0,spine=0,twist=0,tilt=0,hip=(0,.135,1.06),chest=0):
    """Put fingertips somewhere on somebody who is sitting or lying down."""
    for side,q in tips.items():
        s=1 if side=='L' else -1
        u,r,f,w=touch(side,back(matrix(pitch),minus(q[:3],hip)),[0,0,0],spine,twist,tilt,chest,q[3] if len(q)>3 else 40)
        p['upper_arm_'+side]=[u,0,r*s];p['forearm_'+side]=[f,-w*s,0]
    return p

def beach_spot():
    old=steps('activity_sunbathe');S,R,F=(old['nodes'][n]['roles']['guest'] for n in ('standing','resting','face_down'));A=old['actions']
    towel={k:v for k,v in A['recline']['props']['guest'][0].items() if k!='keys'}
    s=Scene('activity_beach_spot','Their towel',{'standing':STAND,'resting':on_back(),'sitting':sat(),'face_down':on_front(),'propped':propped()},space={'length':2.25,'placement':.35})
    s.alive('resting',[(44,on_back(head=(8,16,-2))),(96,on_back(head=(9,-10,1)))],140)
    s.alive('sitting',[(40,sat(head=(-4,16,0),spine=4)),(90,sat(head=(-2,-20,0),spine=1))],130)
    s.alive('face_down',[(60,on_front(head=(-13,60,3),shins=(15,12)))],120)
    s.alive('propped',[(40,propped(head=(-22,18,0),shins=(24,10))),(84,propped(head=(-16,-16,0),shins=(10,26)))],120)
    for n in ('resting','face_down','propped'):s.d['nodes'][n]['personal_space']={'step_over':True,'length':2.25,'placement':.35}
    keys=[k for k in A['recline']['props']['guest'][0]['keys'] if k[0]<=58]
    s.act('lay','Put down the towel','standing','standing',116,cut(A['recline'],15,57,S,R)+[(66,P(spine=22,crouch=.12,head=(6,0,0))),(80,P(HIPS,spine=2,head=(24,0,0))),(100,P(HIPS,spine=0,head=(20,-10,0)))],[dict(towel,keys=keys)])
    s.act('sit','Sit down on it','standing','sitting',98,cut(A['recline'],72,135,S,R,-60)+[(86,sat(spine=8,head=(6,0,0)))])
    s.act('stand','Get up','sitting','standing',98,[(10,sat(spine=8,head=(6,0,0)))]+cut(A['pack'],50,113,R,S,-28))
    s.act('lie_down','Lie down','standing','resting',126,cut(A['recline'],72,167,S,R,-60))
    s.act('get_up','Get up','resting','standing',126,cut(A['pack'],18,113,R,S))
    s.act('pack','Pick up the towel','standing','standing',100,cut(A['pack'],117,177,R,S,-105)+[(88,P({'L':(.06,1.12,.26),'R':(-.06,1.12,.26)},head=(16,0,0)))],
        [dict(towel,keys=[at(0,0,0,1.32,0,0,0,0,0)]+[[k[0]-105,*k[1:]] for k in A['pack']['props']['guest'][0]['keys'] if k[0]>=127])])
    mid=lambda a:pose([0,.14,1.16],0,pitch=a,feet={'L':(.11,0,1.76),'R':(-.11,0,1.74)},hands={'L':(.26,.05,1.02-.2*(a<-30)),'R':(-.26,.05,1.02-.2*(a<-30))},spine=10,head=(14,0,0))
    s.act('lie_back','Lie back','sitting','resting',62,[(16,mid(-26)),(32,mid(-52)),(46,on_back(head=(16,0,0),knee=1))])
    s.act('sit_up','Sit up','resting','sitting',62,[(14,on_back(head=(18,0,0),knee=1)),(30,mid(-52)),(46,mid(-24))])
    s.act('turn_over','Roll onto front','resting','face_down',57,cut(A['turn_over'],5,51,R,F))
    s.act('turn_back','Roll onto back','face_down','resting',57,cut(A['turn_back'],5,51,F,R))
    s.act('prop_up','Up on the elbows','face_down','propped',46,[(16,on_front(head=(-14,20,0),arms={'L':(-40,80,-70,60),'R':(-40,80,-70,60)},spine=-6)),(32,propped(head=(-10,0,0)))])
    s.act('flop','Flop','propped','face_down',40,[(14,propped(head=(4,0,0))),(24,on_front(head=(-6,30,0),spine=-8))])
    s.act('kick_feet','Kick your feet in the sunshine','propped','propped',97,[(12,propped(shins=(74,34),head=(-20,8,0))),(36,propped(shins=(34,82),head=(-20,-8,4))),(60,propped(shins=(82,36),head=(-22,8,-4))),(84,propped(shins=(34,74)))],repeat_seconds=[6,16])
    # Long, lazy ones.
    eyes={'L':(-128,26,-128,10),'R':(2,2,-4)};behind={'L':(-164,34,-128,40),'R':(-164,34,-128,40)}
    s.act('doze','Doze off','resting','resting',260,[(26,on_back(arms=eyes)),(110,on_back(arms=eyes,head=(12,6,3))),(200,on_back(arms=eyes,head=(10,-4,-2))),(232,on_back(arms=eyes))],loop_start=26,loop_end=232,repeat_seconds=[50,130])
    s.act('bask','Bask','resting','resting',240,[(24,on_back(arms=behind,knee=1,head=(14,0,0))),(90,on_back(arms=behind,knee=1,head=(13,12,0))),(160,on_back(arms=behind,knee=1,head=(14,-12,0))),(212,on_back(arms=behind,knee=1,head=(14,0,0)))],loop_start=24,loop_end=212,repeat_seconds=[40,100])
    tap=lambda k:on_back(arms={'L':(-34,8,-92,50),'R':(-34,8,-92,50)},head=(12,6*k,8*k))
    s.act('hum','Hum a tune','resting','resting',146,[(16,tap(0))]+[(26+i*12,tap((-1)**i)) for i in range(9)]+[(132,tap(0))],loop_start=26,loop_end=122,repeat_seconds=[8,24])
    s.act('toast','Toast the other side','face_down','face_down',220,[(40,on_front(head=(-12,58,2),shins=(16,12))),(104,on_front(head=(4,0,0))),(116,on_front(head=(-10,-60,0))),(190,on_front(head=(-10,-64,0),shins=(10,18)))],repeat_seconds=[50,120])
    mag=lambda f,z=.44,rx=16:at(f,0,.055,z,rx,180,0,0,0)
    turn=lambda f:[(f,propped(head=(14,4,0))),(f+7,propped(head=(12,-4,0),hands={'R':(.12,.12,.56)})),(f+13,propped(head=(14,-6,0),hands={'R':(-.04,.14,.56)})),(f+22,propped(head=(14,2,0)))]
    s.act('read','Read a magazine','propped','propped',250,[(20,propped(head=(14,0,0)))]+turn(60)+[(110,propped(head=(12,3,0),shins=(60,20)))]+turn(150)+[(206,propped(head=(14,-3,0),shins=(20,64)))],[prop('magazine',[mag(0),mag(249)])],loop_start=20,loop_end=206,repeat_seconds=[50,140])
    # Sitting up.
    rubbed=lambda side,y,z:sat({side:(.10*(1 if side=='L' else -1),y,z),('R' if side=='L' else 'L'):(.22*(-1 if side=='L' else 1),.04,.84)},spine=26+z*4-5,pitch=2,head=(14,0,0))
    s.act('lotion_legs','Rub lotion into your legs','sitting','sitting',170,[(16,sat({'R':(-.04,.52,1.30),'L':(.04,.50,1.34)},pitch=-2,spine=12,head=(24,0,0))),(28,sat({'R':(-.02,.48,1.32),'L':(.04,.46,1.34)},pitch=-2,spine=14,head=(26,0,0)))]+
        [(44+i*11,rubbed('L',*((.40,1.40),(.22,1.56))[i%2])) for i in range(5)]+[(102+i*11,rubbed('R',*((.40,1.36),(.22,1.52))[i%2])) for i in range(5)],
        [prop('sun_lotion',[right(0),right(16,0,0,0,150),right(30,0,0,0,150),at(38,-.30,.0,1.02),at(156,-.30,.0,1.02),right(160),right(169)],R=[0,.075,0,0,0,0])])
    hold=lambda y=0,x=6:sat({'L':(.09,.40,1.52),'R':(-.09,.38,1.50)},pitch=4,spine=20,head=(x,y,0))
    s.act('hug_knees','Hug your knees and look at the sea','sitting','sitting',200,[(20,hold()),(70,hold(18,-6)),(130,hold(-20,-4)),(176,hold())],loop_start=20,loop_end=176,repeat_seconds=[16,50])
    toe=lambda a,b:sat(feet={'L':(.12,.0,1.84),'R':(-.12,.0,1.84)},toes={'L':a,'R':b},head=(20,0,0),spine=4)
    s.act('wiggle_toes','Wiggle your toes','sitting','sitting',116,[(18,toe(-10,-10))]+[(26+i*8,toe(*((26,-26) if i%2 else (-26,26)))) for i in range(9)]+[(102,toe(-10,-10))],repeat_seconds=[4,10])
    see=lambda y:fingers(sat({'L':(.25,.03,.80)},spine=8,pitch=-10,head=(0,y,0)),{'R':(-.05,.82,1.17,56)},pitch=-10,spine=8)
    s.act('look_out','Look out to sea','sitting','sitting',150,[(16,see(0)),(50,see(-30)),(92,see(28)),(124,see(4))])
    wav=lambda k:sat({'L':(.25,.03,.80),'R':(-.30-.13*k,1.12,1.10)},spine=4,pitch=-6,head=(-2,-8,0),tilt=-4*k)
    s.act('wave','Wave to the ones in the water','sitting','sitting',96,[(14,wav(0))]+[(22+i*9,wav((-1)**i)) for i in range(6)]+[(80,wav(0))])
    s.act('sift_sand','Let the sand run through your fingers','sitting','sitting',150,[(20,sat({'R':(-.42,.05,1.20)},tilt=8,head=(16,-34,0),spine=8)),(32,sat({'R':(-.42,.04,1.22)},tilt=8,head=(18,-34,0),spine=8)),(48,sat({'R':(-.40,.42,1.26)},tilt=4,head=(8,-32,0),spine=6)),(84,sat({'R':(-.40,.40,1.28)},tilt=4,head=(10,-30,0),spine=6)),(96,sat({'R':(-.42,.05,1.18)},tilt=8,head=(16,-34,0),spine=8)),(114,sat({'R':(-.38,.42,1.26)},tilt=4,head=(8,-32,0),spine=6))])
    page=lambda y,x=20:sat({},pitch=-4,spine=10,head=(x,y,0))
    s.act('read_up','Read sitting up','sitting','sitting',240,[(22,page(0)),(80,page(8)),(96,page(-8)),(150,page(8)),(166,page(-6)),(216,page(0))],[prop('magazine',[at(0,-.24,.05,.95,-10,0,0,0,0),at(10,-.20,.30,1.18,-30,10,0,1,0),at(22,0,.53,1.44,-52,0,0,1,1),at(120,.01,.52,1.43,-50,3,0,1,1),at(216,0,.53,1.44,-52,0,0,1,1),at(230,-.20,.30,1.18,-30,10,0,1,0),at(239,-.24,.05,.95,-10,0,0,0,0)],R=[-.079,.004,.046,42,0,0],L=[.079,.004,.046,42,0,0])],loop_start=22,loop_end=216,repeat_seconds=[40,110])
    s.act('brush_off','Brush the sand off','sitting','sitting',84,[(14,sat({'L':(.10,.30,1.44),'R':(-.10,.30,1.42)},pitch=2,spine=22,head=(16,0,0))),(22,sat({'L':(.13,.12,1.62),'R':(-.13,.12,1.58)},pitch=6,spine=30,head=(12,0,0))),(32,sat({'L':(.10,.32,1.44),'R':(-.10,.30,1.42)},pitch=2,spine=22,head=(16,0,0))),(42,sat({'L':(.13,.12,1.62),'R':(-.13,.12,1.58)},pitch=6,spine=30,head=(12,0,0))),(56,sat({'L':(.05,.55,1.36),'R':(-.05,.52,1.36)},pitch=-4,spine=10,head=(10,0,0))),(62,sat({'L':(.05,.51,1.36),'R':(-.05,.56,1.36)},pitch=-4,spine=10,head=(10,0,0))),(68,sat({'L':(.05,.55,1.36),'R':(-.05,.52,1.36)},pitch=-4,spine=10,head=(10,0,0)))])
    s.save()


# ------------------------------------------------------------------ sandcastles
def kneel(hands=None,spine=6,head=(20,0,0),low=0,sway=0,pitch=0,**k):
    """Up on the knees, or sitting back on the heels when low is 1."""
    t=-62*low
    return pose([sway,.49-.235*low,.02-.10*low],0,pitch=pitch,legs={s:(t-pitch,7,88-t*.98,4) for s in 'LR'},hands=hands,spine=spine,head=head,**k)
def castle():
    rest={'L':(.15,.34,.20),'R':(-.15,.34,.20)}
    s=Scene('sandcastle','Sandcastle',{'standing':STAND,'kneeling':kneel(rest,spine=12,low=1)})
    s.d['slots']={'front':{'guest':[0,0,.80,180]},'back':{'guest':[0,0,-.80,0]},'left':{'guest':[.82,0,0,-90]},'right':{'guest':[-.82,0,0,90]}}
    s.d['occupancy']='single'
    s.alive('kneeling',[(40,kneel(rest,spine=14,low=1,head=(24,10,0))),(86,kneel(rest,spine=12,low=1,head=(22,-12,0)))],120)
    s.act('kneel','Kneel down','standing','kneeling',58,[(18,P({'L':(.16,.60,.14),'R':(-.16,.60,.14)},crouch=.30,spine=34,fwd=-.05,feet={'R':(-.095,.05,-.28)},toes={'R':50})),(34,kneel({'L':(.16,.34,.30),'R':(-.16,.30,.30)},spine=28,head=(0,0,0)))])
    s.act('get_up','Get up','kneeling','standing',58,[(20,kneel({'L':(.16,.34,.30),'R':(-.16,.30,.30)},spine=28,head=(0,0,0))),(38,P({'L':(.16,.60,.14),'R':(-.16,.60,.14)},crouch=.30,spine=34,fwd=-.05,feet={'R':(-.095,.05,-.28)},toes={'R':50}))])
    bucket=dict(R=[0,.275,0,0,90,0],L=[0,.275,0,0,-90,0]);side=lambda f,st=0:at(f,-.44,0,.26,0,0,0,0,0)
    scoop=lambda a:kneel({'R':(-.40,.20+.12*a,.52-.14*a),'L':(.17,.12,.50)},spine=40,low=.5,head=(-2,-20,0),tilt=4)
    fill=[(16,scoop(1))]
    spade=[at(0,.30,.0,.30,0,0,60,0,0),right(12,0,0,0,20)]
    for i in range(3):
        f=22+i*26;fill+=[(f,scoop(-.4)),(f+8,scoop(.2)),(f+15,kneel({'R':(-.42,.48,.34),'L':(.20,.20,.42)},spine=26,low=.6,head=(14,-34,0)))]
        spade+=[right(f,0,0,0,40),right(f+8,0,0,0,-30),right(f+13,0,0,0,-30),right(f+18,0,0,0,70)]
    s.act('dig','Fill the bucket','kneeling','kneeling',112,fill+[(98,kneel({'R':(-.36,.40,.40),'L':(.16,.30,.30)},spine=20,low=.8))],
        [prop('seaside_spade',spade+[right(96,0,0,0,20),at(104,.30,.0,.30,0,0,60,0,0)],R=[0,.30,0,0,0,0]),
         prop('seaside_bucket',[side(0),side(46),gone(47)],variant='Red',**bucket),prop('seaside_bucket',[gone(0),gone(46),side(47),side(111)],variant='Red',state='Full',**bucket)])
    def turned_out(key,label,state,result,x,z,h):
        up=h+.18
        over=lambda y,**k:kneel({'L':(x+.13,y,z-.05),'R':(x-.13,y,z-.05)},spine=30,low=.15,head=(22,0,0),**k)
        full=lambda f,y,rx,rz=0:at(f,x,y,z,rx,0,rz,1,1)
        s.act(key,label,'kneeling','kneeling',150,[(18,kneel({'R':(-.36,.30,.30),'L':(-.16,.36,.36)},spine=30,low=.5,twist=-14,head=(14,-20,0))),(34,over(up+.16)),(46,over(up+.18)),(56,over(up)),(64,kneel({'R':(x-.02,up+.12,z-.05),'L':(x+.15,up-.04,z-.05)},spine=32,low=.15,head=(20,0,0))),(69,kneel({'R':(x-.02,up+.02,z-.05),'L':(x+.15,up-.04,z-.05)},spine=33,low=.15,head=(20,0,0))),(75,kneel({'R':(x-.02,up+.12,z-.05),'L':(x+.15,up-.04,z-.05)},spine=32,low=.15,head=(20,0,0))),(80,kneel({'R':(x-.02,up+.02,z-.05),'L':(x+.15,up-.04,z-.05)},spine=33,low=.15,head=(20,0,0))),(94,over(up)),(112,over(up+.22,sway=.0)),(130,kneel({'R':(-.34,.34,.32),'L':(.16,.36,.24)},spine=20,low=.7,head=(20,0,0)))],
            [prop('seaside_bucket',[side(0),at(16,-.42,.02,.28,0,0,0,1,0),at(34,x,up+.24,z-.02,60,0,0,1,1),at(46,x,up+.20,z,150,0,0,1,1),at(56,x,up-.01,z,180,0,0,1,1),at(62,x,up-.01,z,180,0,0,0,1),at(84,x,up-.01,z,180,0,0,0,1),at(94,x,up,z,180,0,0,1,1),gone(95)],variant='Red',state='Full',R=[-.10,.10,0,0,0,90],L=[.10,.10,0,0,0,-90]),
             prop('seaside_bucket',[gone(0),gone(94),at(95,x,up,z,180,0,0,1,1),at(112,x,up+.22,z-.02,180,0,0,1,1),at(130,-.40,.02,.28,0,0,0,1,0),side(140)],variant='Red',R=[-.10,.10,0,0,0,90],L=[.10,.10,0,0,0,-90])],state=state,result=result)
    turned_out('first_tower','Turn out the first tower','Mound','One tower',0,.72,.06)
    turned_out('more_towers','More towers','One tower','Castle',-.06,.66,.10)
    turned_out('finish_it','The keep, and a flag','Castle','Palace',.02,.74,.18)
    pat=lambda i:kneel({'L':(.17,.20+.05*(i%2),.52),'R':(-.17,.25-.05*(i%2),.52)},spine=36,low=.4,head=(8,0,0))
    s.act('pat','Pat it into shape','kneeling','kneeling',104,[(16,pat(0))]+[(24+i*8,pat(i)) for i in range(8)],excluded_states=['Flattened'])
    moat=lambda x,z:kneel({'R':(x,.08,z),'L':(.18,.12,.40)},spine=44,low=.35,head=(-2,-10,0),tilt=3)
    s.act('dig_the_moat','Drag a moat round it','kneeling','kneeling',130,[(18,moat(-.34,.56)),(36,moat(-.26,.42)),(56,moat(-.02,.40)),(74,moat(.16,.44)),(90,moat(-.02,.40)),(110,moat(-.30,.46))],excluded_states=['Mound','Flattened'])
    s.act('decorate','Press in some shells','kneeling','kneeling',150,[(16,kneel({'R':(-.36,.12,.34),'L':(.15,.34,.20)},spine=26,low=.8,tilt=6,head=(14,-30,0))),(38,kneel({'R':(-.08,.34,.50),'L':(.16,.30,.30)},spine=34,low=.35,head=(8,0,0))),(48,kneel({'R':(-.08,.34,.53),'L':(.16,.30,.30)},spine=35,low=.35,head=(8,0,0))),(66,kneel({'R':(-.36,.12,.34),'L':(.15,.34,.20)},spine=26,low=.8,tilt=6,head=(14,-30,0))),(88,kneel({'R':(.06,.30,.52),'L':(.16,.30,.30)},spine=34,low=.35,head=(8,10,0))),(98,kneel({'R':(.06,.30,.54),'L':(.16,.30,.30)},spine=35,low=.35,head=(8,10,0))),(122,kneel({'L':(.18,.42,.16),'R':(-.18,.42,.16)},spine=2,low=.9,head=(14,0,10)))],
        [prop('seashell',[at(0,-.36,.0,.42),right(17),right(47),at(48,-.06,.30,.62),at(149,-.06,.30,.62)],variant='Scallop',R=[0,.012,0,0,0,0]),prop('seashell',[at(0,-.40,.0,.36),at(66,-.40,.0,.36),right(67),right(97),at(98,.08,.26,.62),at(149,.08,.26,.62)],variant='Conch',R=[0,.012,0,0,0,0])],excluded_states=['Mound','Flattened'])
    s.act('admire','Sit back and admire it','kneeling','kneeling',130,[(20,kneel({'L':(.24,.34,.06),'R':(-.24,.34,.06)},spine=-6,low=1,head=(16,0,0))),(54,kneel({'L':(.24,.34,.06),'R':(-.24,.34,.06)},spine=-8,low=1,head=(14,0,14))),(92,kneel({'L':(.24,.34,.06),'R':(-.24,.34,.06)},spine=-8,low=1,head=(14,0,-14)))],excluded_states=['Mound','Flattened'])
    s.act('smooth_over','Start again','kneeling','kneeling',104,[(16,moat(-.30,.50)),(30,moat(.10,.56)),(44,moat(-.24,.44)),(58,moat(.12,.50)),(72,pat(0)),(82,pat(1)),(92,pat(0))],state='Flattened',result='Mound')
    leap=lambda y,z,**k:P({'L':(.40,1.30+y,.10+z),'R':(-.40,1.30+y,.10+z)},up=y,fwd=z,feet={'L':(.12,y+.12,z+.04),'R':(-.12,y+.10,z-.04)},toes={'L':24,'R':24},**k)
    s.act('stamp_on_it','Flatten it','standing','standing',104,[(12,P(head=(0,60,0))),(24,P(head=(0,-60,0))),(36,P({'L':(.26,.90,-.20),'R':(-.26,.90,-.20)},crouch=.20,spine=26,head=(6,0,0))),(44,leap(.34,.34,crouch=.14,spine=10)),(52,P({'L':(.36,1.10,.90),'R':(-.36,1.10,.90)},fwd=.70,crouch=.24,spine=24,feet={'L':(.12,.03,.72),'R':(-.12,.03,.70)})),(62,P({'L':(.40,1.24,.80),'R':(-.40,1.24,.80)},fwd=.70,crouch=.04,up=.10,spine=8,feet={'L':(.12,.10,.72),'R':(-.12,.16,.70)})),(72,P({'L':(.36,1.10,.90),'R':(-.36,1.10,.90)},fwd=.70,crouch=.20,spine=20,feet={'L':(.12,.0,.72),'R':(-.12,.0,.70)})),(90,P(head=(0,50,0),fwd=.30,feet={'L':(.10,.06,.40),'R':(-.10,0,.20)}))],excluded_states=['Mound','Flattened'],result='Flattened')
    s.save()


# ------------------------------------------------------------------ the edge of the pool
def poolside():
    """The water starts at Z .50."""
    def sit(hands=None,head=(6,0,0),spine=4,pitch=-8,kick=(0,0),**k):
        h={'L':(.24,.03,-.14),'R':(-.24,.03,-.14)};h.update(hands or {})
        return pose([0,.125,.12],0,pitch=pitch,legs={'L':(-86-pitch,3,78-kick[0],22),'R':(-86-pitch,3,78-kick[1],22)},hands=h,spine=spine,head=head,**k)
    s=Scene('activity_poolside','The edge of the pool',{'standing':STAND,'sitting':sit()},space={'length':.4,'across':.4},edge='pool')
    s.alive('sitting',[(30,sit(kick=(8,-4),head=(8,14,0))),(64,sit(kick=(-4,8),head=(4,-16,0)))],96)
    down=P({'L':(.22,.32,-.10),'R':(-.22,.32,-.10)},crouch=.60,fwd=-.10,spine=30,feet={'L':(.11,0,.22),'R':(-.11,0,.22)},head=(8,0,0))
    drop=pose([0,.16,-.06],0,feet={'L':(.10,0,.42),'R':(-.10,0,.42)},hands={'L':(.24,.04,-.26),'R':(-.24,.04,-.26)},spine=8,head=(10,0,0),pitch=-10)
    s.act('sit','Sit on the edge','standing','sitting',72,[(20,down),(38,drop),(54,sit(kick=(40,40)))])
    s.act('stand','Get up','sitting','standing',72,[(16,sit(kick=(40,40))),(32,drop),(50,down)])
    k=lambda a,b,**q:sit(kick=(a,b),**q)
    s.act('kick','Kick your feet','sitting','sitting',98,[(12,k(46,0,head=(16,0,0)))]+[(20+i*8,k(*((0,52) if i%2 else (52,0)),head=(14,(-1)**i*5,0))) for i in range(8)],repeat_seconds=[8,24])
    s.act('splash','Splash with your feet','sitting','sitting',84,[(14,k(30,30,spine=-4)),(22,k(66,66,spine=-10,head=(-4,0,0))),(28,k(10,10,spine=4)),(38,k(66,66,spine=-10,head=(-4,0,0))),(44,k(10,10,spine=4)),(56,k(66,66,spine=-10,head=(-6,0,0))),(64,k(6,6,spine=6))])
    scoop=lambda **q:sit({'R':(-.10,-.06,.64),'L':(.24,.04,-.02)},spine=46,pitch=4,head=(-6,0,0),**q)
    s.act('scoop','Cool your arms','sitting','sitting',132,[(18,scoop()),(26,scoop()),(44,sit({'R':(.16,.62,.34),'L':(.26,.50,.44)},spine=8,pitch=0,head=(16,20,0))),(56,sit({'R':(.24,.42,.46),'L':(.26,.40,.50)},spine=10,pitch=0,head=(18,20,0))),(74,scoop()),(92,fingers(sit({'L':(.24,.03,-.14)},spine=2,pitch=-4,head=(-14,0,0)),{'R':(-.03,.63,.18,40)},pitch=-4,spine=2,hip=(0,.125,.12))),(108,fingers(sit({'L':(.24,.03,-.14)},spine=0,pitch=-4,head=(-20,10,0)),{'R':(.05,.62,.17,40)},pitch=-4,hip=(0,.125,.12)))])
    s.act('lean_back','Lean back in the sun','sitting','sitting',180,[(20,sit({'L':(.26,.03,-.34),'R':(-.26,.03,-.34)},pitch=-28,spine=0,head=(-22,0,0))),(70,sit({'L':(.26,.03,-.34),'R':(-.26,.03,-.34)},pitch=-30,spine=-4,head=(-26,10,0),kick=(14,-4))),(120,sit({'L':(.26,.03,-.34),'R':(-.26,.03,-.34)},pitch=-28,spine=0,head=(-22,-8,0),kick=(-4,14))),(158,sit({'L':(.26,.03,-.34),'R':(-.26,.03,-.34)},pitch=-28,spine=0,head=(-20,0,0)))],loop_start=20,loop_end=158,repeat_seconds=[14,40])
    s.save()


# ------------------------------------------------------------------ sitting still
def calm():
    d=[.70,-.04,.71];n=math.sqrt(sum(v*v for v in d));d=[v/n for v in d];down=[0,-1,0]
    cross=lambda a,b:[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
    z=cross(down,[-v for v in d]);thigh=solid([[down[i],-d[i],z[i]] for i in range(3)])
    def lotus(hands=None,spine=2,head=(4,0,0),y=.12,arms=None,sway=0,**k):
        h=None if arms else {'L':(.33,.21,.24),'R':(-.33,.21,.24)}
        if h and hands:h.update(hands)
        p=pose([sway,y,0],0,hands=h,arms=arms,spine=spine,head=head,**k)
        p['thigh_L']=thigh;p['shin_L']=[122,0,0];p['foot_L']=[24,0,0]
        p['thigh_R']=[thigh[0],-thigh[1],-thigh[2]];p['shin_R']=[128,0,0];p['foot_R']=[24,0,0]
        return p
    s=Scene('activity_calm','A quiet sit',{'standing':STAND,'seated':lotus()},space={'radius':.5})
    s.alive('seated',[(48,lotus(spine=-1,head=(0,0,0)))],96)
    down_=P({'L':(.26,.24,-.10),'R':(-.26,.24,-.10)},crouch=.62,fwd=-.14,spine=34,feet={'L':(.12,0,.12),'R':(-.12,0,.12)},head=(0,0,0))
    sit=pose([0,.12,-.02],0,feet={'L':(.14,0,.44),'R':(-.14,0,.42)},hands={'L':(.26,.04,-.20),'R':(-.26,.04,-.20)},spine=12,head=(8,0,0))
    s.act('sit','Sit cross-legged','standing','seated',74,[(22,down_),(42,sit),(58,lotus({'L':(.22,.16,.40),'R':(-.22,.16,.40)},spine=20))])
    s.act('rise','Get up','seated','standing',74,[(16,lotus({'L':(.22,.16,.40),'R':(-.22,.16,.40)},spine=20)),(34,sit),(52,down_)])
    s.act('breathe','Breathe slowly','seated','seated',240,[(40,lotus(spine=-4,chest=-4,head=(-4,0,0))),(100,lotus(spine=4,head=(8,0,0))),(150,lotus(spine=-4,chest=-4,head=(-4,0,0))),(210,lotus(spine=4,head=(8,0,0)))],repeat_seconds=[18,45])
    up=lambda t:lotus({'L':(.05,1.16,.02),'R':(-.05,1.16,.02)},tilt=t,spine=-3,head=(-6,0,0))
    s.act('reach_up','Reach for the sky','seated','seated',170,[(24,lotus({'L':(.50,.62,.06),'R':(-.50,.62,.06)},spine=0)),(44,up(0)),(72,up(16)),(96,up(0)),(122,up(-16)),(146,lotus({'L':(.50,.62,.06),'R':(-.50,.62,.06)},spine=0))])
    s.act('twist','Twist gently','seated','seated',170,[(26,lotus({'L':(-.24,.22,.26),'R':(-.12,.05,-.26)},twist=-34,head=(0,-34,0))),(64,lotus({'L':(-.24,.22,.26),'R':(-.12,.05,-.26)},twist=-40,head=(0,-40,0))),(98,lotus({'R':(.24,.22,.26),'L':(.12,.05,-.26)},twist=34,head=(0,34,0))),(138,lotus({'R':(.24,.22,.26),'L':(.12,.05,-.26)},twist=40,head=(0,40,0)))])
    palms=lambda x=0:lotus({'L':(.035,.50,.24),'R':(-.035,.50,.24)},spine=4+x,head=(10+x,0,0))
    s.act('palms','Palms together','seated','seated',130,[(22,palms()),(60,palms(-4)),(88,palms(18)),(110,palms())])
    s.act('peek','Open one eye','seated','seated',104,[(20,lotus(head=(2,0,0))),(34,lotus(head=(2,-32,0))),(56,lotus(head=(2,-34,0))),(66,lotus(head=(2,28,0))),(82,lotus(head=(2,28,0)))])
    s.save()


# ------------------------------------------------------------------ dancing
def groove():
    s=Scene('activity_groove','Own moves',{'standing':P(crouch=.015,spine=2)},space={'radius':.6})
    N='standing';B=12                              # frames to a beat
    def move(key,label,keys,frames,lo,hi,**k):s.act(key,label,N,N,frames,keys,loop_start=lo,loop_end=hi,repeat_seconds=[7,20],**k)
    def beat(i,**k):
        q=dict(crouch=.02+.04*(i%2));q.update(k);return P(**q)
    def side(i):
        x=.17*(-1)**i;to='L' if x>0 else 'R';fr='R' if x>0 else 'L';g=1 if x>0 else -1
        return P(arms={to:(-40,14,-96),fr:(-28,26,-80)},sway=x,crouch=.03,tilt=5*g,twist=-10*g,feet={to:(x+.10*g,0,0),fr:(x-.06*g,.0,0)},toes={fr:16},head=(4,0,-6*g))
    half=lambda i:P(arms={'L':(-20,14,-60),'R':(-20,14,-60)},crouch=.055,feet={'L':(.17,0,0),'R':(-.17,0,0)})
    move('step_touch','Step and click',[(B,side(0))]+[x for i in range(1,8) for x in ((B*i+B//2,half(i)),(B*(i+1),side(i)))]+[(B*9+4,half(0))],B*10+1,B,B*7)
    # Robots do not blend. Hold, then go.
    R1=P(arms={'L':(-90,0,0),'R':(0,4,-90)},head=(0,40,0));R2=P(arms={'L':(0,4,-90),'R':(-90,0,0)},head=(0,-40,0));R3=P(arms={'L':(0,70,-90),'R':(0,70,-90)},head=(0,0,0),crouch=.05);R4=P(arms={'L':(-90,40,-90),'R':(-90,40,-90)},head=(20,0,0),spine=24);R5=P(arms={'L':(-90,40,-90),'R':(-90,40,-90)},head=(0,0,20),spine=0,twist=34);R6=P(arms={'L':(-90,40,-90),'R':(-90,40,-90)},head=(0,0,-20),spine=0,twist=-34)
    keys=[]
    for i,q in enumerate((R1,R2,R3,R4,R5,R6,R3,R1)):keys+=[(10+i*16,q),(21+i*16,q)]
    move('robot','The robot',keys,150,10,122)
    g=lambda i,**k:P({'L':(.46,1.30,.26)},tips={'R':(-.02,1.06-.10*(i%2),.20,30)},crouch=.05+.03*(i%2),spine=8-14*(k.get('b',0)),fwd=-.04*k.get('b',0),feet={'L':(.18,0,.10),'R':(-.18,0,-.06)},head=(16*(1 if i%2 else -.4),0,0))
    move('air_guitar','Air guitar',[(10+i*6,g(i,b=1 if 8<=i<14 else 0)) for i in range(20)],136,10,118)
    def spray(a,arm):return P({'L':(.18+.0*a,1.42,.60)} if arm else None,tips={'R':(-.10,1.63,-.07,76)},twist=a,head=(0,a*.4,0),crouch=.04,feet={'L':(.16,0,0),'R':(-.16,0,0)})
    keys=[(12,spray(38,1))]
    for i in range(7):keys+=[(20+i*9,spray(38-i*12,1)),(24+i*9,spray(40-i*12,1))]
    move('sprinkler','The sprinkler',keys+[(92,spray(38,1))]+[(100+i*9,spray(38-i*12,1)) for i in range(7)]+[(172,spray(38,1))],190,12,172)
    pull=lambda k:P({'R':(-.20,.62+.52*k,.40-.52*k),'L':(.22,.98,.18)},spine=30-22*k,twist=-6-24*k,crouch=.08,feet={'L':(.14,0,.16),'R':(-.14,0,-.10)},head=(10,0,0))
    push=lambda i:P({'L':(.16,1.02,.46),'R':(-.16,1.02,.46)},spine=14,crouch=.05,sway=.03*(-1)**i,feet={'L':(.10,.07*(i%2),.06),'R':(-.10,.07*((i+1)%2),.06)},head=(10,20*(-1)**(i//3),0))
    move('mow_the_lawn','Mow the lawn',[(12,pull(0)),(18,pull(1)),(28,pull(0)),(34,pull(1)),(44,pull(0)),(50,pull(1))]+[(62+i*8,push(i)) for i in range(9)]+[(140,pull(0))],156,12,140)
    fish=lambda w:P({'L':(w,1.20,.36),'R':(-w,1.20,.36)},crouch=.06 if w<.2 else .02,spine=4,head=(6,0,0))
    boxy=lambda t:P({'L':(.18,1.32,.34),'R':(-.18,1.06,.34)} if t else {'L':(.18,1.06,.34),'R':(-.18,1.32,.34)},crouch=.03,spine=4,twist=10 if t else -10,head=(6,0,0))
    keys=[];o=[fish(.36),fish(.10),boxy(1),boxy(0)]
    for i in range(9):keys.append((12+i*12,o[i%4]))
    move('big_fish','Big fish, little fish',keys,124,12,108)
    hip=lambda a:P({'L':(.20,1.72+.04*math.sin(a),.10),'R':(-.20,1.72-.04*math.sin(a),.10)},sway=.07*math.cos(a),fwd=.05*math.sin(a),tilt=9*math.cos(a),spine=-6*math.sin(a),crouch=.05,feet={'L':(.15,0,0),'R':(-.15,0,0)},head=(0,0,-6*math.cos(a)))
    move('swing_the_hips','Swing the hips',[(12+i*4,hip(i*math.pi/4)) for i in range(25)],124,12,108)
    bird=lambda i:P(tips={'L':(.10,1.32-.0*i,.10,38+46*(i%2)),'R':(-.10,1.32,.10,38+46*(i%2))},crouch=.05+.05*(i%2),spine=10,feet={'L':(.13,0,0),'R':(-.13,0,0)},head=(10*(1 if i%2 else -1),0,0))
    tail=lambda i:P(HIPS,crouch=.10+.03*(i%2),spine=22,sway=.05*(-1)**i,tilt=5*(-1)**i,head=(-10,0,0),feet={'L':(.13,0,0),'R':(-.13,0,0)})
    move('chicken','The chicken',[(10+i*6,bird(i)) for i in range(9)]+[(64+i*6,tail(i)) for i in range(8)]+[(118,bird(0))],132,10,118)
    clap=lambda i:P({'L':(.04 if i%2 else .24,1.90,.12),'R':(-.04 if i%2 else -.24,1.90,.12)},sway=.05*(-1)**(i//2),tilt=6*(-1)**(i//2),crouch=.02+.03*(i%2),head=(-8,0,0))
    move('clap_along','Clap along',[(12+i*6,clap(i)) for i in range(17)],122,12,108)
    keys=[]
    for i in range(9):
        a=i*45;lift=.05*(i%2);m=matrix(0,a);foot=lambda s,up:[mul(m,[.10*s,0,.02])[0],up,mul(m,[.10*s,0,.02])[2]]
        keys.append((14+i*6,pose([0,HIP-.03,0],a,feet={'L':foot(1,lift),'R':foot(-1,.05-lift)},arms={'L':(-20,74,-30),'R':(-20,74,-30)},head=(-4,0,0))))
    s.act('spin','Give it a spin',N,N,98,[(8,P(arms={'L':(-20,40,-60),'R':(10,30,-30)},twist=-20,crouch=.06))]+keys+[(72,P({'L':(.46,1.40,.16),'R':(-.46,1.40,.16)},crouch=.06,feet={'L':(.16,0,.06),'R':(-.12,0,-.06)},spine=-4,head=(-6,0,0)))])
    puff=lambda i:P({'L':(.13,.60,.18),'R':(-.13,.60,.18)},spine=40+4*(i%2),crouch=.10,head=(-16+6*(i%2),0,0))
    s.act('breather','Catch your breath',N,N,130,[(16,puff(0))]+[(26+i*12,puff(i)) for i in range(5)]+[(92,P(tips={'R':(.03,1.67,.10,62)},spine=-3,head=(2,0,0))),(112,P(HIPS,spine=-3,head=(-4,14,0)))])
    s.save()

def groove_pair():
    G=.92
    s=Scene('activity_groove_pair','Dancing together',{'standing':(P(crouch=.01),P(crouch=.01))},slots=[0,0,G,180],space={'radius':.55})
    N='standing'
    # Side on, so that it is hips that meet in the middle.
    def hips(z,t):
        def one(g):
            q=90*g;m=matrix(0,q);return pose([0,HIP-.06,.16+z],q,feet={f:[mul(m,[.12*w,0,0])[0],0,.12+mul(m,[.12*w,0,0])[2]] for f,w in (('L',1),('R',-1))},arms={'L':(-34,24,-100),'R':(-34,24,-100)},tilt=t*g,head=(0,-24*g,-t*g*.6))
        return one(1),one(-1)
    keys=[(16,hips(.0,0))]
    for i in range(6):keys+=[(24+i*14,hips(.0,6)),(31+i*14,hips(.15,-12))]
    s.act('hip_bump','Bump hips',N,N,130,keys+[(112,hips(0,0))],loop_start=24,loop_end=108,repeat_seconds=[6,16])
    def hold(i,z=0,t=0):
        w=.24;y=1.04+.08*t;d=G/2-.03
        a=P({'L':(w,y,d),'R':(-w,y,d)},fwd=z,crouch=.03+.03*(i%2),tilt=6*(-1)**i,sway=.03*(-1)**i,feet={'L':(.11,.05*(i%2),z+.02),'R':(-.11,.05*((i+1)%2),z+.02)},head=(2,0,-5*(-1)**i))
        b=P({'L':(w,y,d),'R':(-w,y,d)},fwd=z,crouch=.03+.03*(i%2),tilt=-6*(-1)**i,sway=-.03*(-1)**i,feet={'L':(.11,.05*((i+1)%2),z+.02),'R':(-.11,.05*(i%2),z+.02)},head=(2,0,5*(-1)**i))
        return a,b
    s.act('jive','Jive',N,N,140,[(14+i*9,hold(i,(.10,0,-.06,0)[i%4],i%2)) for i in range(13)],loop_start=14,loop_end=122,repeat_seconds=[8,24])
    # One does something, and the other has to do it too.
    w1=P({'L':(.44,1.80,.06),'R':(-.44,1.80,.06)},crouch=.04,head=(-6,0,0));w2=P(HIPS,sway=.08,tilt=10,crouch=.05);w3=P({'L':(.12,.62,.18),'R':(-.12,.62,.18)},spine=30,crouch=.16,head=(-16,0,0));look=P(HIPS,head=(4,0,8));idle=lambda i:P(arms={'L':(-26,10,-70),'R':(-26,10,-70)},crouch=.02+.03*(i%2),head=(4,0,0))
    s.act('copy_me','Copy me',N,N,190,[(14,(w1,look)),(26,(w1,look)),(40,(idle(1),w1)),(54,(w2,w1)),(68,(w2,idle(1))),(82,(idle(0),w2)),(96,(w3,w2)),(110,(w3,idle(0))),(124,(idle(1),w3)),(140,(look,w3)),(154,(P({'L':(.10,1.30,.26),'R':(-.10,1.30,.26)},spine=-8,head=(-14,0,0)),P({'L':(.44,1.34,.16),'R':(-.44,1.34,.16)},spine=-4,head=(-4,0,6)))),(172,(idle(0),idle(1)))])
    s.save()


# ------------------------------------------------------------------ games on the beach
def games():
    L=3.3
    ready=lambda x=0,**k:P({'L':(.20,1.10,.34),'R':(-.20,1.10,.34)},crouch=.07,spine=8,sway=x,feet={'L':(.17+x,0,0),'R':(-.17+x,0,0)},head=(0,0,0),**k)
    held=lambda y=1.10,z=.34,**k:P({'L':(.16,y,z),'R':(-.16,y,z)},**k)
    s=Scene('activity_beach_games','Beach games',{'standing':(P(),P())},slots=[0,0,L,180],space={'length':L,'across':.6})
    N='standing'
    A=lambda f,x,y,z,k=0:at(f,x,y-.17,z,k*40,k*30,0,0,0)    # the ball, by its middle
    # Two hands up, over it goes, and back again.
    keys=[(12,(held(),P(head=(4,0,0)))),(26,(P({'L':(.15,1.66,.06),'R':(-.15,1.66,.06)},spine=-8,crouch=.03,head=(-4,0,0)),ready())),(33,(P({'L':(.17,1.64,.44),'R':(-.17,1.64,.44)},spine=8,up=.02,toes={'L':16,'R':16},head=(-4,0,0)),ready())),(48,(ready(),ready(.04))),(56,(ready(),P({'L':(.17,1.50,.38),'R':(-.17,1.50,.38)},spine=-2,head=(-12,0,0)))),(64,(ready(),held(1.16,.34,crouch=.06,spine=8))),
        (78,(ready(),P({'L':(.15,1.66,.06),'R':(-.15,1.66,.06)},spine=-8,crouch=.03,head=(-4,0,0)))),(85,(ready(),P({'L':(.17,1.64,.44),'R':(-.17,1.64,.44)},spine=8,up=.02,toes={'L':16,'R':16},head=(-4,0,0)))),(100,(ready(-.05),ready())),(108,(P({'L':(.17,1.50,.38),'R':(-.17,1.50,.38)},spine=-2,head=(-12,0,0)),ready())),(116,(held(1.16,.34,crouch=.06,spine=8),ready())),(130,(held(),ready()))]
    ball=[A(0,0,1.02,.38),A(12,0,1.12,.42),A(26,0,1.72,.10),A(33,0,1.72,.50),A(38,0,2.12,1.05,1),A(44,0,2.34,1.75,2),A(50,0,2.10,2.40,3),A(56,0,1.56,L-.46,4),A(64,0,1.18,L-.42,4),A(78,0,1.72,L-.10,4),A(85,0,1.72,L-.50,4),A(90,0,2.12,L-1.05,3),A(96,0,2.34,L-1.75,2),A(102,0,2.10,L-2.40,1),A(108,0,1.56,.46),A(116,0,1.18,.42),A(130,0,1.12,.42),A(139,0,1.02,.38)]
    s.act('catch','Throw a beach ball',N,N,140,keys,[prop('beach_ball',ball)],loop_start=12,loop_end=130,repeat_seconds=[14,45])
    # Keeping it off the ground.
    bat=lambda y=1.86:P({'L':(.10,y,.20),'R':(-.10,y,.20)},spine=-6,head=(-18,0,0),up=.03,toes={'L':18,'R':18})
    reach=P({'R':(-.34,1.60,.40),'L':(.20,1.20,.20)},spine=12,twist=16,sway=-.12,feet={'L':(.10,.06,-.10),'R':(-.24,0,.10)},head=(-6,0,0));oops=P({'L':(.10,1.60,.10),'R':(-.10,1.60,.10)},head=(12,0,0),crouch=.02)
    laugh=P({'L':(.10,1.10,.18),'R':(-.12,1.04,.18)},spine=16,crouch=.05,head=(-4,0,0))
    keys=[(12,(held(),ready())),(22,(bat(1.70),ready()))];ball=[A(0,0,1.02,.38),A(12,0,1.12,.40),A(22,0,1.96,.26)]
    for i in range(4):
        f=22+i*26;far=i%2==0;z0,z1=(.26,L-.26) if far else (L-.26,.26);h=[2.55,2.62][i%2]
        ball+=[A(f+9,0,h-.12,z0+(z1-z0)*.33,i+1),A(f+14,0,h,z0+(z1-z0)*.55,i+1),A(f+20,0,h-.24,z0+(z1-z0)*.8,i+1),A(f+26,0,1.98,z1,i+2)]
        keys+=[(f+18,(ready(),ready(.04)) if far else (ready(-.04),ready())),(f+26,(ready(),bat()) if far else (bat(),ready()))]
    f=22+4*26
    ball+=[A(f+10,.20,2.5,1.2,6),A(f+18,.42,2.2,2.1,7),A(f+27,.62,1.0,2.75,8),A(f+32,.70,.20,3.0,9),A(f+37,.78,.5,3.3,9),A(f+43,.86,.20,3.6,10),A(f+50,.72,.18,3.56,10),A(f+60,.72,.18,3.56,10),A(f+92,.40,.90,L-.40,10)]
    keys+=[(f+16,(ready(),ready(-.10))),(f+26,(P({'L':(.30,1.40,.20),'R':(-.30,1.40,.20)},head=(0,0,0)),reach)),(f+42,(laugh,oops)),(f+60,(laugh,P(spine=44,crouch=.28,yaw=-108,hands={'R':(-.16,.26,.58),'L':(.16,.26,.58)},head=(-10,0,0)))),(f+92,(ready(),held()))]
    ball=[k if k[0]<f+76 else k for k in ball]
    s.act('keep_it_up','Keep it off the sand',N,N,f+110,keys,[prop('beach_ball',ball)])
    # The disc goes flat and late.
    wind=P({'R':(.30,1.16,.12),'L':(.22,1.02,.04)},twist=44,crouch=.05,spine=8,head=(0,-34,0),feet={'L':(.10,0,-.12),'R':(-.12,0,.18)});flick=P({'R':(-.36,1.24,.44),'L':(.24,1.0,-.10)},twist=-14,crouch=.04,spine=8,fwd=.06,head=(0,8,0),feet={'L':(.10,.02,-.12),'R':(-.12,0,.22)})
    grab=P({'R':(-.22,1.30,.44),'L':(.12,1.12,.30)},crouch=.07,spine=8,head=(0,6,0),feet={'L':(.15,0,0),'R':(-.15,0,.10)});jump=P({'R':(-.14,1.96,.22),'L':(.30,1.20,.10)},up=.22,crouch=.06,spine=-6,feet={'L':(.12,.30,-.10),'R':(-.12,.22,-.02)},toes={'L':30,'R':30},head=(-16,0,0))
    di=lambda f,x,y,z,r=0,t=0:at(f,x,y,z,t,r,0,0,0)
    keys=[(12,(P({'R':(-.10,1.12,.28)}),P())),(24,(wind,ready())),(31,(flick,ready())),(46,(ready(),ready(.04))),(54,(ready(),jump)),(66,(ready(),P({'R':(-.20,1.36,.34)},crouch=.12,spine=12))),(84,(ready(),wind)),(91,(ready(),flick)),(108,(ready(-.04),ready())),(114,(grab,ready())),(126,(P({'R':(-.10,1.14,.28)},head=(-4,0,8)),P({'L':(.40,1.60,.10),'R':(-.40,1.60,.10)},head=(-6,0,0))))]
    mine=dict(R=[.115,.008,0,90,0,0])
    disc=[right(0),right(30),di(31,-.36,1.24,.62),di(38,-.60,1.46,1.30,120),di(46,-.34,1.86,2.30,240),di(54,.14,2.02,L-.30,330),di(66,.20,1.38,L-.44,330),di(84,-.30,1.16,L-.20,330),di(91,.36,1.24,L-.62,330),di(99,.62,1.44,L-1.4,90),di(107,.30,1.46,1.10,210),di(113,-.20,1.30,.56,300),right(114),right(139)]
    s.act('disc','Throw a flying disc',N,N,140,keys,[prop('flying_disc',disc,**mine)],loop_start=12,loop_end=126,repeat_seconds=[14,45])
    # A line in the sand between them, and something to argue about.
    flex=lambda s_:P(arms={'L':(-8,84,-112,-62),'R':(-8,84,-112,-62)},twist=8*s_,crouch=.03,head=(0,20*s_,0));clap=lambda i:P({'L':(.05+.1*(i%2),1.24,.30),'R':(-.05-.1*(i%2),1.24,.30)},spine=2,head=(-2,0,4))
    wheel=lambda a:P({'L':(.30,1.42+.5*math.cos(a),.5*math.sin(a)),'R':(-.30,1.42+.5*math.cos(a),.5*math.sin(a))},crouch=.06)
    s.act('long_jump','See who can jump the furthest',N,N,190,[(14,(wheel(2.6),P(HIPS))),(22,(P({'L':(.26,1.0,-.30),'R':(-.26,1.0,-.30)},crouch=.24,spine=26),P(HIPS))),(30,(P({'L':(.30,1.7,.7),'R':(-.30,1.7,.7)},up=.36,fwd=.5,crouch=.10,feet={'L':(.12,.40,.62),'R':(-.12,.40,.62)}),P(HIPS))),(38,(P({'L':(.30,.9,1.5),'R':(-.30,.9,1.5)},fwd=.95,crouch=.34,spine=30,feet={'L':(.13,0,1.1),'R':(-.13,0,1.1)}),P(HIPS,head=(10,0,0)))),(56,(P({'L':(.44,1.8,1.1),'R':(-.44,1.8,1.1)},fwd=1.05,feet={'L':(.12,0,1.1),'R':(-.12,0,1.1)}),clap(0))),(66,(P({'L':(.44,1.8,1.1),'R':(-.44,1.8,1.1)},fwd=1.05,feet={'L':(.12,0,1.1),'R':(-.12,0,1.1)}),clap(1))),
        (84,(P(HIPS,fwd=.6,feet={'L':(.12,.05,.7),'R':(-.12,0,.5)}),wheel(2.6))),(94,(P(HIPS,fwd=.2,feet={'L':(.12,0,.3),'R':(-.12,.05,.2)}),P({'L':(.26,1.0,-.30),'R':(-.26,1.0,-.30)},crouch=.24,spine=26))),(102,(P(HIPS),P({'L':(.30,1.7,.7),'R':(-.30,1.7,.7)},up=.36,fwd=.5,crouch=.10,feet={'L':(.12,.40,.62),'R':(-.12,.40,.62)}))),(110,(P(HIPS,head=(10,0,0)),P({'L':(.30,.9,1.5),'R':(-.30,.9,1.5)},fwd=.95,crouch=.34,spine=30,feet={'L':(.13,0,1.1),'R':(-.13,0,1.1)}))),(128,(flex(1),P(HIPS,fwd=1.0,feet={'L':(.12,0,1.0),'R':(-.12,0,1.0)},head=(4,0,-10)))),(146,(flex(-1),P(HIPS,fwd=.5,feet={'L':(.12,.05,.6),'R':(-.12,0,.4)}))),(168,(P(HIPS),P({'R':(-.20,1.30,.40)},head=(0,0,6))))])
    s.save()


# ------------------------------------------------------------------ good company at the bar
def bar():
    G=.95
    s=Scene('activity_bar_fun','Good company',{'standing':(P(),P())},slots=[0,0,G,180],space={'radius':.42});N='standing'
    pint=dict(R=[0,.075,0,0,0,0]);glass=lambda f,*o:right(f,*o)
    hold=lambda **k:P({'R':(-.16,1.12,.26)},**k);up=lambda **k:P({'R':(-.03,1.40,.36)},**k)
    sip=lambda k:[k,'mouth',0,-.10,.115,-60,0,0,1,0];low=lambda k:[k,'mouth',-.14,-.46,.20,0,0,0,1,0];mid=lambda k:[k,'mouth',.10,-.18,.36,0,0,0,1,0]
    s.act('cheers','Cheers',N,N,130,[(14,(hold(),hold())),(30,(up(head=(0,0,4)),up(head=(0,0,4)))),(40,(up(head=(0,0,4)),up(head=(0,0,4)))),(66,(P(spine=-4,head=(-10,0,0)),P(spine=-4,head=(-10,0,0)))),(84,(P(spine=-4,head=(-12,0,0)),P(spine=-4,head=(-12,0,0)))),(104,(hold(head=(4,0,6)),hold(head=(4,0,-6))))],
        {r:[prop('beer_pint',[low(0),low(14),mid(30),mid(40),[62,'mouth',0,-.12,.13,-30,0,0,1,0],sip(72),sip(84),low(104),low(129)],**pint)] for r in ('guest','partner')})
    tell=lambda i:P({'L':(.26,1.20+.10*(i%2),.34),'R':(-.26,1.30-.10*(i%2),.34)},spine=6,head=(2,8*(-1)**i,0))
    nod=lambda i:P(tips={'L':(-.17,1.20,.15,24),'R':(.17,1.25,.17,24)},spine=2,head=(4+5*(i%2),0,4))
    ha=lambda i:P({'L':(.06,1.12,.18),'R':(-.12,1.02,.16)},spine=16+6*(i%2),crouch=.03+.02*(i%2),head=(4-8*(i%2),0,4));back_=P({'L':(.20,1.16,.18),'R':(-.20,1.16,.18)},spine=-9,head=(-20,0,0))
    slap=P({'R':(-.20,1.40,.52),'L':(.08,1.10,.18)},spine=14,fwd=.05,head=(2,0,0))
    s.act('joke','Tell the one about the bishop',N,N,216,[(12,(tell(0),nod(0)))]+[(12+i*14,(tell(i),nod(i))) for i in range(1,6)]+[(94,(P({'R':(-.02,1.44,.30),'L':(.10,1.10,.2)},spine=14,fwd=.06,head=(2,0,8)),P(spine=12,head=(4,24,0)))),(112,(P({'L':(.44,1.36,.20),'R':(-.44,1.36,.20)},spine=-4,head=(-4,0,0)),P(spine=4,head=(0,0,0)))),(124,(back_,back_))]+[(134+i*7,(ha(i),ha(i+1))) for i in range(5)]+[(174,(ha(0),slap)),(181,(ha(1),slap)),(198,(P(HIPS,head=(0,0,4)),P(HIPS,head=(2,0,-4))))])
    whisp=P({'R':(.0,1.50,.34)},spine=16,fwd=.10,twist=14,head=(0,-8,10));ear=P(spine=12,fwd=.08,twist=20,head=(4,46,-8));shock=P(tips={'R':(-.01,1.51,.13)},spine=-6,head=(-6,0,0));peek=P(tips={'R':(-.01,1.51,.13)},spine=2,head=(0,70,0))
    s.act('gossip','Have you heard?',N,N,180,[(14,(P(head=(0,64,0)),P(head=(2,0,0)))),(28,(P(head=(0,-64,0)),P(head=(4,0,6)))),(46,(whisp,ear)),(70,(whisp,ear)),(92,(whisp,ear)),(106,(P({'L':(.30,1.20,.24),'R':(-.30,1.20,.24)},head=(4,0,8)),shock)),(126,(P({'L':(.30,1.20,.24),'R':(-.30,1.20,.24)},head=(6,0,-8)),peek)),(146,(nod(1),shock)),(162,(nod(0),P(HIPS,head=(4,0,-8))))])
    # Shoulder to shoulder, facing across, and out comes the one song they both know.
    half=G/2
    def along(z,yaw,**k):
        m=matrix(0,yaw);return pose([0,HIP-.02,z],yaw,feet={q:[mul(m,[.11*w,0,0])[0],0,z+mul(m,[.11*w,0,0])[2]] for q,w in (('L',1),('R',-1))},**k)
    def sing(t):
        # A faces +X with B on the right. B faces the same way, which is the other hand from there.
        a=along(half-.27,90,arms={'R':(10,74,-34,-20),'L':(-70+t,24,-62)},tilt=-t,head=(-8,0,-t));b=along(half-.27,-90,arms={'L':(10,74,-34,-20),'R':(-70-t,24,-62)},tilt=-t,head=(-8,0,-t))
        return a,b
    keys=[(18,(along(half-.36,60),along(half-.36,-60)))]+[(34+i*16,sing(9*(-1)**i)) for i in range(8)]+[(164,(along(half-.36,60),along(half-.36,-60)))]
    s.act('sing','Arm in arm, and sing',N,N,182,keys,loop_start=34,loop_end=130,repeat_seconds=[8,26])
    s.save()


# ------------------------------------------------------------------ in the garden together
def garden():
    G=1.35
    s=Scene('activity_garden_pair','In the garden together',{'standing':(P(),P())},slots=[0,0,G,180],space={'length':G,'across':.45});N='standing'
    cam=dict(R=[-.062,.036,-.010,0,0,0],L=[.062,.012,.0,0,0,0])
    shoot=P({'R':(-.070,1.585,.165),'L':(.070,1.560,.170)},spine=3);low=P({'R':(-.07,1.02,.36),'L':(.07,1.0,.36)},crouch=.42,fwd=-.10,spine=22,feet={'L':(.13,0,.14),'R':(-.12,.05,-.16)},toes={'R':46},head=(-16,0,0));wavep=P({'R':(-.34,1.40,.30),'L':(.10,1.20,.24)},head=(0,0,0))
    one=P({'L':(.21,1.0,-.02),'R':(-.21,1.0,-.02)},tilt=8,sway=.05,feet={'R':(-.14,0,.10)},head=(-4,0,-10));two=P({'L':(.46,1.78,.0),'R':(-.21,1.0,-.02)},tilt=-10,sway=-.04,head=(-8,0,10));three=P(tips={'L':(.03,1.48,.13),'R':(-.03,1.48,.13)},tilt=4,head=(0,0,12),feet={'L':(.02,.03,-.04)})
    s.act('pose','Take a holiday snap',N,N,220,[(16,(P({'R':(-.08,1.20,.26),'L':(.08,1.18,.26)},head=(20,0,0)),P(head=(0,30,0)))),(34,(shoot,one)),(54,(shoot,one)),(68,(wavep,one)),(80,(wavep,two)),(98,(shoot,two)),(114,(shoot,two)),(138,(low,three)),(166,(low,three)),(194,(P({'R':(-.08,1.24,.26),'L':(.08,1.22,.26)},head=(24,0,0)),P(spine=14,fwd=.12,head=(6,0,0))))],
        [prop('snap_camera',[at(0,0,.95,.20,0,0,0,1,1),at(16,0,1.20,.27,20,0,0,1,1),at(34,0,1.552,.182,0,0,0,1,1),at(54,0,1.552,.182,0,0,0,1,1),at(68,.07,1.18,.28,0,0,0,0,1),at(80,.07,1.18,.28,0,0,0,0,1),at(98,0,1.552,.182,0,0,0,1,1),at(114,0,1.552,.182,0,0,0,1,1),at(138,0,.985,.335,-4,0,0,1,1),at(166,0,.985,.335,-4,0,0,1,1),at(194,0,1.22,.27,24,0,0,1,1),at(219,0,.95,.20,0,0,0,1,1)],**cam)])
    offer=P({'R':(-.06,1.18,.52),'L':(.16,1.0,-.14)},spine=8,fwd=.12,head=(2,0,6));smell=P(tips={'L':(.05,1.24,.18),'R':(-.02,1.28,.18)},spine=6,head=(22,0,0))
    s.act('give_flowers','Give somebody a flower or two',N,N,170,[(16,(P({'R':(-.10,1.0,-.18),'L':(.12,1.02,-.16)},spine=2,head=(4,0,0)),P(head=(2,0,8)))),(40,(offer,P({'L':(.20,1.20,.28),'R':(-.20,1.24,.26)},head=(4,0,0)))),(58,(offer,P({'R':(-.0,1.20,.60),'L':(.16,1.16,.24)},spine=10,fwd=.10,head=(10,0,0)))),(66,(P({'R':(-.12,1.10,.34)},head=(2,0,6)),P({'R':(-.02,1.20,.40),'L':(.10,1.16,.26)},spine=4,head=(14,0,0)))),(92,(P(HIPS,head=(2,0,8)),smell)),(116,(P(HIPS,head=(2,0,-6)),smell)),(140,(P(HIPS,head=(0,0,6)),P({'R':(-.06,1.16,.24),'L':(.04,1.40,.14)},head=(-4,0,-8))))],
        {'guest':[prop('posy',[right(0),right(60),gone(61)],R=[0,.05,0,0,0,0])],'partner':[prop('posy',[gone(0),gone(60),right(61),right(169)],R=[0,.05,0,0,0,0])]})
    bend=lambda y:P({'L':(.13,.62,.20),'R':(-.13,.62,.20)},spine=44,crouch=.16,yaw=y,head=(-4,0,0))
    s.act('look_at_this','Look at this one',N,N,170,[(18,(P(head=(10,60,0),yaw=30),P(head=(4,0,0)))),(36,(bend(60),P(yaw=-40,head=(16,0,0)))),(56,(bend(62),bend(-60))),(78,(P(spine=40,crouch=.14,yaw=60,hands={'R':(-.08,.62,.56),'L':(.13,.62,.20)},head=(-4,0,0)),bend(-62))),(100,(P(spine=40,crouch=.14,yaw=60,hands={'R':(-.04,.58,.58),'L':(.13,.62,.20)},head=(-4,-30,0)),bend(-60))),(122,(bend(58),bend(-60))),(144,(P(yaw=20,head=(0,0,6)),P(yaw=-20,head=(0,0,-6))))])
    s.save()


# ------------------------------------------------------------------ comfortable seats
def upper(tips,spine=0,chest=0):
    """Arms only, for somebody whose legs are the chair's business. Measured from the hips."""
    out={}
    for side,q in tips.items():
        s=1 if side=='L' else -1;u,r,f,w=touch(side,q[:3],[0,0,0],spine,0,0,chest,q[3] if len(q)>3 else 34)
        out['upper_arm_'+side]=[u,0,r*s];out['forearm_'+side]=[f,-w*s,0]
    return out
def H(x=0,y=0,z=0,chest=None,**k):
    out={'head':[x,y,z]}
    if chest is not None:out['chest']=[chest,0,0]
    out.update(k);return out
def fixed(f,x,y,z,rx=0,ry=0,rz=0,r=0,l=0):return [f,'chest',x,y,z,rx,ry,rz,r,l]

QUIET={}
def quiet(key,label,frames,keys,props=None,**extra):
    QUIET[key]=whole({'label':label,'from':'seated','to':'seated','frames':frames,'roles':{'guest':tracks(SLOT,keys)},**({'props':{'guest':props}} if props else {}),**extra})
def quiet_things():
    # Two needles, held from below, crossing and uncrossing.
    a=[(16,H(22,0,0,6))]+[(30+i*18,H(22+2*(i%2),4*(-1)**i,0,6)) for i in range(9)]+[(204,H(-4,-16,0,2)),(226,H(20,0,0,6))]
    knit=[fixed(0,0,-.34,.24,-20,0,0,0,0),fixed(16,0,-.10,.30,-18,0,0,1,1)]+[fixed(24+i*8,.012*(-1)**i,-.10+.010*(i%2),.30,-18+5*(-1)**i,4*(-1)**i,6*(-1)**i,1,1) for i in range(24)]+[fixed(226,0,-.10,.30,-18,0,0,1,1),fixed(245,0,-.34,.24,-20,0,0,0,0)]
    quiet('knit','Do some knitting',246,a,[prop('knitting',knit,R=[-.10,.045,0,0,0,0],L=[.10,.045,0,0,0,0])],loop_start=24,loop_end=208,repeat_seconds=[50,150])
    jot=[(20,H(26,0,0,6))]+[(40+i*20,H(26-2*(i%2),6*(-1)**i,0,6)) for i in range(3)]+[(110,H(-12,14,6,0)),(140,H(-14,-10,-4,0)),(160,H(26,0,0,6)),(206,H(24,4,0,6))]
    pen=[[0,'chest',-.10,-.12,.24,30,0,30,0,0],fixed(20,-.035,-.02,.345,24,0,26,1,0)]+[fixed(30+i*5,-.035+.012*math.sin(i*2.1),-.02+.010*math.cos(i*1.3),.345,24,0,26,1,0) for i in range(11)]+[[104,'mouth',-.03,-.03,.05,60,0,40,1,0],[146,'mouth',-.03,-.03,.05,60,0,40,1,0]]+[fixed(164+i*5,-.035+.012*math.sin(i*1.7),-.02+.010*math.cos(i*1.9),.345,24,0,26,1,0) for i in range(9)]+[fixed(229,-.10,-.12,.24,30,0,30,0,0)]
    quiet('puzzle','Do the crossword',230,jot,[prop('puzzle_book',[fixed(0,.05,-.30,.24,-20),fixed(18,.03,-.08,.33,-42,0,0,0,1),fixed(212,.03,-.08,.33,-42,0,0,0,1),fixed(229,.05,-.30,.24,-20)],L=[.09,.003,.05,90,0,0]),prop('pencil',pen,R=[0,.045,0,0,0,0])],loop_start=20,loop_end=206,repeat_seconds=[45,130])
    quiet('postcard','Write a postcard home',230,jot,[prop('hand_card',[fixed(0,.05,-.34,.24,-50,180),fixed(18,.03,-.14,.32,-50,180,90,0,1),fixed(212,.03,-.14,.32,-50,180,90,0,1),fixed(229,.05,-.34,.24,-50,180)],L=[0,.03,0,0,180,0]),prop('pencil',pen,R=[0,.045,0,0,0,0])],loop_start=20,loop_end=206,repeat_seconds=[25,60])
    turn=lambda f:[(f,H(24,6,0,4)),(f+10,H(24,-8,0,4))]
    quiet('magazine','Read a magazine',220,[(20,H(24,-6,0,4))]+turn(80)+turn(150)+[(200,H(24,4,0,4))],[prop('magazine',[fixed(0,-.20,-.20,.24,-4,21),fixed(12,-.16,-.16,.30,-15,20,0,1,0),fixed(24,0,.0,.40,-56,0,0,1,1),fixed(80,.01,0,.40,-55,2,0,1,1),fixed(150,-.01,.0,.40,-57,-2,0,1,1),fixed(198,0,0,.40,-56,0,0,1,1),fixed(208,-.16,-.16,.30,-15,20,0,1,0),fixed(219,-.20,-.20,.24,-4,21)],R=[-.079,.004,.046,42,0,0],L=[.079,.004,.046,42,0,0])],loop_start=24,loop_end=198,repeat_seconds=[45,140])
    lap=upper({'L':(-.05,.10,.17),'R':(.05,.07,.18)});fold=upper({'L':(-.17,.27,.15,24),'R':(.17,.31,.17,24)})
    quiet('nod_off','Nod off',300,[(30,H(8,0,4,2,**lap)),(80,H(20,0,10,6,**lap)),(104,H(30,0,14,8,**lap)),(112,H(4,0,2,2,**lap)),(150,H(18,0,12,6,**lap)),(200,H(26,2,18,8,**lap)),(250,H(24,0,16,7,**lap)),(280,H(4,0,2,2,**lap))],loop_start=150,loop_end=250,repeat_seconds=[40,120])
    quiet('people_watch','Watch the world go by',240,[(26,H(2,-34,0,0,**fold)),(76,H(2,-14,0,0,**fold)),(110,H(2,22,4,0,**fold)),(150,H(2,40,6,0,**fold)),(172,H(8,30,-4,2,**fold)),(214,H(0,0,0,0,**fold))],loop_start=26,loop_end=214,repeat_seconds=[24,70])
    beat_=lambda i:H(6+6*(i%2),4*(-1)**(i//2),4*(-1)**i,2*(i%2),**lap)
    quiet('hum_a_tune','Hum a tune',146,[(14+i*12,beat_(i)) for i in range(11)],repeat_seconds=[8,22])
    # Anything marked needs_tv is only on offer in front of a television that is on.
    quiet('watch_tv','Watch the television',260,[(24,H(2,0,0,-4)),(70,H(0,2,4,-4)),(120,H(4,-2,-3,-2)),(170,H(1,0,2,-4)),(232,H(2,0,0,-4))],loop_start=24,loop_end=232,repeat_seconds=[24,60],needs_tv=True)
    quiet('laugh_at_tv','Laugh at the television',96,[(14,H(-8,0,0,-6,**upper({'L':(.03,.20,.15,24)})))]+[(22+i*7,H(-10+8*(i%2),0,3*(-1)**i,-6+7*(i%2),**upper({'L':(.03,.20-.04*(i%2),.15,24)}))) for i in range(7)]+[(80,H(2,0,0,-2))],needs_tv=True)
    quiet('tell_the_tv','Tell the television it is wrong',120,[(14,H(4,0,0,6,**upper({'R':(-.16,.46,.46)}))),(24,H(8,0,0,8,**upper({'R':(-.14,.40,.50)}))),(34,H(4,0,0,6,**upper({'R':(-.16,.48,.46)}))),(44,H(8,0,0,8,**upper({'R':(-.14,.40,.50)}))),(62,H(-6,0,0,0,**upper({'R':(-.34,.30,.26),'L':(.34,.30,.26)}))),(80,H(4,14,6,0,**upper({'R':(-.34,.28,.26),'L':(.34,.28,.26)}))),(100,H(6,0,0,-3))],needs_tv=True)
SOFT=['armchair_club','armchair_reader','sofa_modular','sofa_scallop','sofa_slatted']
OUTSIDE=['garden_bench','garden_chair','outdoor_chair','sitting_shed','court_bench']
MEAL=['restaurant_chair']
def seats():
    quiet_things()
    chin=upper({'R':(-.02,.56,.13,40),'L':(-.02,.12,.16)});menu=[(18,H(20,0,0,2)),(52,H(20,10,0,2)),(84,H(22,-10,0,2)),(120,H(18,8,0,2)),(140,H(-4,-24,0,0)),(156,H(20,0,0,2))]
    quiet('read_menu','Study the menu',184,menu,[prop('hand_card',[fixed(0,0,-.24,.26,-30,180),fixed(18,0,-.04,.38,-28,180,0,1,1),fixed(160,0,-.04,.38,-28,180,0,1,1),fixed(183,0,-.24,.26,-30,180)],variant='Menu',R=[.115,.05,0,0,180,0],L=[-.115,.05,0,0,180,0])])
    tummy=lambda i:upper({'L':(.03,.16,.17-.04*(i%2)),'R':(-.03,.12,.13+.04*(i%2))})
    quiet('pat_stomach','Pat a full stomach',130,[(18,H(-6,0,0,-4,**tummy(0)))]+[(28+i*8,H(8,0,0,-4,**tummy(i))) for i in range(6)]+[(88,H(4,0,0,2,**upper({'R':(-.01,.54,.13),'L':(.03,.14,.15)}))),(106,H(-6,16,0,-2,**tummy(0)))])
    quiet('gaze','Chin in hand',200,[(22,H(6,0,6,8,**chin)),(80,H(6,14,8,8,**chin)),(130,H(4,-14,5,8,**chin)),(176,H(6,0,6,8,**chin))],loop_start=22,loop_end=176,repeat_seconds=[14,40])
    telly=('watch_tv','laugh_at_tv','tell_the_tv');sets=[(SOFT+['staff_chair'],telly),(SOFT,('magazine','knit','puzzle','postcard','nod_off','people_watch','hum_a_tune')),(OUTSIDE,('magazine','knit','puzzle','postcard','nod_off','people_watch','hum_a_tune')),(MEAL,('read_menu','pat_stomach','gaze')),(['sun_lounger'],('puzzle','postcard','people_watch'))]
    for names,keys in sets:
        for name in names:
            d=steps(name)
            for k in keys:d['actions'][k]=QUIET[k]
            write(OBJ+name+'.caj',d)
    print('seats',len(QUIET))


if __name__=='__main__':
    beach_spot();castle();poolside();calm();groove();groove_pair();games();bar();garden();seats()
