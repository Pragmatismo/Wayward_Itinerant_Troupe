"""What people do on a farm: sit round a rug and eat pie, lean on a gate, give a horse a carrot, milk a cow,
pitch hay, whistle, and look at the sky as if it owed them money.

Needs the kits from farm.py and farm_goods.py. Clips for one person are in animations/default/prop. What
guests do at things is in animations/default/object and what the staff do at them in animations/farm_service.
"""
import math
from pose_kit import HIP,ROOT,edge,node,pose,stand,tracks,write
from pastime_motion import HIPS,P,at,clip,gone,prop,right
from pastime_scenes import D,H,fixed,quiet,solid,upper,QUIET
from shop_motion import FORMAT,HERE,START,act,loop,me

OBJ='animations/default/object/';STAFF='animations/farm_service/object/'
STANDING={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(3,5,0),spine=1))],96)}
def thing(path,asset,slots,actions,nodes=None,**extra):
    (ROOT/path).mkdir(parents=True,exist_ok=True)
    write(path+asset+'.caj',dict(format=FORMAT,asset=asset,roles=['guest'],slots={k:{'guest':v} for k,v in slots.items()},occupancy='single',start='standing',variants={},nodes=nodes or STANDING,actions=actions,**extra))

# ------------------------------------------------------------------ on the rug
SEAT=.52                 # how far on to it they sit
def legs_crossed():
    d=[.70,-.04,.71];n=math.sqrt(sum(v*v for v in d));d=[v/n for v in d];down=[0,-1,0]
    cross=lambda a,b:[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
    z=cross(down,[-v for v in d]);return solid([[down[i],-d[i],z[i]] for i in range(3)])
THIGH=legs_crossed()
def sat(hands=None,tips=None,spine=4,head=(4,0,0),y=.145,sway=0,**k):
    h={'L':(.33,.24,SEAT+.24),'R':(-.33,.24,SEAT+.24)};h.update(hands or {})
    p=pose([sway,y,SEAT],0,hands=h,spine=spine,head=head,**k)
    p['thigh_L']=THIGH;p['shin_L']=[122,0,0];p['foot_L']=[24,0,0];p['thigh_R']=[THIGH[0],-THIGH[1],-THIGH[2]];p['shin_R']=[128,0,0];p['foot_R']=[24,0,0]
    if tips:p.update(upper(tips,spine*.6))
    return p
def rug():
    down_=pose([0,.42,.30],0,feet={'L':(.15,0,.30),'R':(-.15,0,.24)},hands={'L':(.26,.20,.16),'R':(-.26,.20,.16)},spine=34,head=(0,0,0))
    half=pose([0,.15,SEAT-.03],0,feet={'L':(.15,0,SEAT+.44),'R':(-.15,0,SEAT+.42)},hands={'L':(.28,.05,SEAT-.18),'R':(-.28,.05,SEAT-.18)},spine=12,head=(8,0,0))
    step_=pose([0,HIP-.03,.20],0,feet={'L':(.10,0,.34),'R':(-.10,.03,.04)},head=(12,0,0))
    N={'standing':STANDING['standing'],'seated':node(HERE,[(0,sat()),(48,sat(spine=1,head=(1,8,0))),(96,sat())],97)}
    a={};B=sat()
    a['sit']=edge(HERE,'Sit down on the rug','standing','seated',78,[(14,step_),(30,down_),(48,half),(64,sat({'L':(.22,.18,SEAT+.40),'R':(-.22,.18,SEAT+.40)},spine=20))],start=START)
    a['stand']=edge(HERE,'Get up, eventually','seated','standing',80,[(14,sat({'L':(.22,.18,SEAT+.40),'R':(-.22,.18,SEAT+.40)},spine=22)),(32,half),(50,down_),(66,step_)],start=B)
    def go(key,label,frames,keys,props=None,**k):
        q=edge(HERE,label,'seated','seated',frames,keys,start=B)
        if props:q['props']={'guest':props}
        a[key]={**q,**k}
        if 'repeat_seconds' in k:a[key].setdefault('loop_start',0);a[key].setdefault('loop_end',frames-1)
    bite=lambda y=0:sat(tips={'R':(-.012,.60,.15,40)},head=(-2,y,0),spine=3);rest=lambda y=0,x=6:sat({'R':(-.14,.52,SEAT+.30)},head=(x,y,0),spine=5)
    reach=sat({'R':(-.10,.16,SEAT+.62)},spine=30,head=(0,-6,0))
    food=lambda f,x,y,z,r=1:at(f,x,y,z,0,20,0,r,0)
    go('sandwich','Have a sandwich',190,[(16,reach),(34,rest())]+[q for i,y in enumerate((0,18,-22)) for q in ((48+i*40,bite()),(58+i*40,bite()),(70+i*40,rest(y)))]+[(172,sat({'R':(-.20,.30,SEAT+.30)},head=(-4,0,6)))],
        [prop('sausage_roll',[gone(0),gone(15),food(17,-.10,.12,SEAT+.70),food(34,-.12,.55,SEAT+.38)]+[q for i in range(3) for q in ((48+i*40,'mouth',0,-.012,.050,0,90,0,1,0),(58+i*40,'mouth',0,-.012,.050,0,90,0,1,0),food(70+i*40,-.12,.55,SEAT+.38))]+[gone(151)],R=[0,-.05,-.06,0,0,0])])
    cup=lambda f,y=.50,z=SEAT+.30,x=-.10:at(f,x,y,z,0,0,0,1,0)
    sip=sat(tips={'R':(-.03,.585,.16,44)},head=(-8,0,0),spine=1);hold=lambda y=0:sat({'R':(-.14,.48,SEAT+.28)},head=(4,y,0),spine=4)
    go('tea','Have some tea out of a flask',200,[(16,reach),(36,hold()),(54,hold(-20)),(70,sip),(84,sip),(100,hold(24)),(130,hold(20)),(146,sip),(158,sip),(178,hold())],
        [prop('teacup',[gone(0),gone(15),cup(17,.10,SEAT+.68),cup(36),cup(54),[70,'mouth',0,-.045,.075,-34,0,0,1,0],[84,'mouth',0,-.045,.075,-34,0,0,1,0],cup(100),cup(130),[146,'mouth',0,-.045,.075,-34,0,0,1,0],[158,'mouth',0,-.045,.075,-34,0,0,1,0],cup(178),gone(192)],R=[-.02,-.01,-.06,0,0,0])])
    # One of them always does. It was only looking at the jam.
    flap=lambda i:sat({'L':(.20+.16*(i%2),.62+.16*((i//2)%2),SEAT+.34),'R':(-.20-.16*((i+1)%2),.62+.16*(((i+1)//2)%2),SEAT+.34)},head=(-10+6*(i%2),24*math.sin(i*1.4),0),spine=-4,twist=10*math.sin(i*1.4))
    go('wasp','Wasp!',150,[(10,sat(head=(-6,26,0),spine=-4))]+[(18+i*7,flap(i)) for i in range(12)]+[(112,sat({'L':(.20,.44,SEAT+.30),'R':(-.20,.44,SEAT+.30)},head=(-2,-30,0),spine=-2)),(132,sat(head=(-2,20,0),spine=0))])
    back_=lambda y=0,x=0:pose([0,.14,SEAT+.02],0,pitch=-62,feet={'L':(.13,0,SEAT+.66),'R':(-.11,.0,SEAT+.50)},hands={'L':(.24,.03,SEAT-.42),'R':(-.24,.03,SEAT-.42)},head=(34+x,y,0),spine=6)
    go('lie_back','Lean back in the sun',230,[(22,sat({'L':(.28,.05,SEAT-.10),'R':(-.28,.05,SEAT-.10)},spine=-4)),(46,back_()),(90,back_(16,-6)),(140,back_(-14,-4)),(184,back_()),(208,sat({'L':(.28,.05,SEAT-.10),'R':(-.28,.05,SEAT-.10)},spine=-2))],loop_start=46,loop_end=184,repeat_seconds=[14,45])
    tell=lambda i:sat({'L':(.32,.50+.08*(i%2),SEAT+.32),'R':(-.32,.50+.08*((i+1)%2),SEAT+.32)},head=(-4,(14,-14,4)[i%3],4*(-1)**i),spine=6-4*(i%2))
    go('chat','Say something about the cows',150,[(14+i*14,tell(i)) for i in range(8)]+[(134,sat(head=(-10,0,0),spine=-5))])
    go('laugh','Laugh until it is not funny',130,[(12+i*8,sat({'L':(.16,.26,SEAT+.20),'R':(-.16,.26,SEAT+.20)},head=((-16,10)[i%2],0,0),spine=(-6,16)[i%2])) for i in range(10)]+[(104,sat(tips={'R':(-.035,.64,.12,40)},head=(10,0,0),spine=8))])
    a['people_watch']=QUIET['people_watch'];a['hum_a_tune']=QUIET['hum_a_tune']
    thing(OBJ,'picnic_blanket',{'near_1':[.60,0,1.60,180],'near_2':[-.60,0,1.60,180],'far_1':[-.60,0,-1.60,0],'far_2':[.60,0,-1.60,0]},a,N)

# ------------------------------------------------------------------ things to lean on, and who is behind them
def gates():
    top=1.16;on={'L':(.20,top,.30),'R':(-.20,top,.30)}
    l=lambda y=0,x=0,**k:me(**{**dict(R=(-.16,top,.34),L=(.18,top,.34),spine=17,z=-.03),**k},head=(-6+x,y,0))
    foot=dict()
    lean=loop('Lean on the gate',[(16,l()),(40,l(18)),(84,l(-16,2)),(120,l(-10,-4)),(150,l())],16,150,170,[14,50],staff_idle=True)
    fold=loop('Look at the field',[(18,l(0,4)),(50,l(30,0)),(96,l(34,2)),(130,l(0,4))],18,130,150,[12,40])
    nod=act('Nod at a cow',90,[(16,l()),(34,l(0,10)),(44,l(0,-4)),(54,l(0,8)),(70,l())])
    for path in (OBJ,STAFF):
        for asset,x,z in (('field_gate',.48,.46),('field_fence',.62,.44)):
            thing(path,asset,{'front_1':[x,0,z,180],'front_2':[-x,0,z,180],'back_1':[x,0,-z,0],'back_2':[-x,0,-z,0]},{'lean':{**lean,'state':'Shut'} if asset=='field_gate' else lean,'gaze':{**fold,'state':'Shut'} if asset=='field_gate' else fold,'nod':{**nod,'state':'Shut'} if asset=='field_gate' else nod})
    # The nose comes over the door at about this height, and wants to know what you have got.
    nose=lambda x=0,y=1.50,z=.42,**k:me(R=(-.02+x,y,z),L=(.20,1.02,.10),spine=5,head=(-2,0,0),**k)
    stroke=loop('Stroke a nose',[(16,nose(0,1.46,.36)),(30,nose()),(44,nose(.01,1.66,.40)),(58,nose(0,1.48,.44)),(72,nose(-.01,1.66,.40)),(86,nose()),(100,nose(.01,1.64,.40)),(114,nose())],30,114,134,[8,26])
    hand=lambda f,x=-.02,y=1.40,z=.46:at(f,x,y,z,-70,0,0,1,0)
    give=act('Give it a carrot',130,[(14,me(R=(-.18,1.02,.18),head=(12,0,0))),(34,me(R=(-.04,1.36,.42),spine=6,head=(0,0,0))),(64,me(R=(-.04,1.38,.42),spine=6,head=(0,0,4))),(78,me(R=(-.10,1.30,.30),spine=-6,head=(-6,0,0),z=-.03)),(100,me(R=(-.16,1.0,.14),L=(.10,1.06,.18),head=(12,0,0)))],[prop('carrots',[at(0,-.18,.94,.16,0,0,0,1,0),at(14,-.18,1.02,.22,0,0,0,1,0),hand(34),hand(64),gone(70)],R=[0,.0,.10,0,0,0])])
    brush=lambda x,y:me(R=(x-.10,y,.42),L=(.20,1.20,.34),spine=6,head=(2,x*50,0))
    groom=loop('See to its neck',[(16,brush(0,1.30)),(30,brush(.05,1.52)),(44,brush(-.05,1.24)),(58,brush(.06,1.54)),(72,brush(-.06,1.26)),(86,brush(.05,1.50)),(100,brush(0,1.30))],16,100,120,[10,30],staff_idle=True,props=[prop('dandy_brush',[at(0,-.20,.92,.14,0,0,0,1,0)]+[at(f,x-.08,y+.03,.50,90,0,0,1,0) for f,x,y in ((16,0,1.30),(30,.05,1.52),(44,-.05,1.24),(58,.06,1.54),(72,-.06,1.26),(86,.05,1.50),(100,0,1.30))]+[at(119,-.20,.92,.14,0,0,0,1,0)],R=[0,.02,-.08,90,0,0])])
    shut=lambda d:{k:{**v,'state':'Shut'} for k,v in d.items()}
    thing(OBJ,'loose_box',{'front':[0,0,2.62,180]},shut({'stroke':stroke,'carrot':give}),)
    thing(STAFF,'loose_box',{'front':[0,0,2.62,180]},shut({'stroke':stroke,'carrot':give,'groom':groom}))

def milking():
    """Round the chain, on to the stool, and the head goes against her side. It is warm there."""
    w=lambda f,x,z,yaw,i:(f,pose([x,HIP-.03,z],yaw,feet={'L':(x+.095*math.cos(math.radians(yaw)),.0 if i%2 else .05,z-.095*math.sin(math.radians(yaw))+(.12 if i%2 else -.10)*math.cos(math.radians(yaw))),'R':(x-.095*math.cos(math.radians(yaw)),.05 if i%2 else 0,z+.095*math.sin(math.radians(yaw))+(-.10 if i%2 else .12)*math.cos(math.radians(yaw)))},hands={'R':(x-.24,.92,z+.06)},head=(4,0,0)))
    walk=[w(12,0,.35,0,1),w(24,.02,.72,0,0),w(36,.10,1.06,0,1),w(48,.24,1.32,10,0),(60,pose([.34,HIP-.05,1.40],60,feet={'L':(.44,0,1.30),'R':(.34,0,1.52)},head=(8,0,0))),(74,pose([.36,.66,1.40],90,feet={'L':(.66,0,1.24),'R':(.66,0,1.56)},spine=24,hands={'R':(.56,.50,1.52)}))]
    def s(l,r,y=0,x=0):return pose([.38,.47,1.40],90,lean=10,feet={'L':(.74,0,1.16),'R':(.74,0,1.64)},hands={'L':(.985,.50-.07*l,1.33),'R':(.985,.50-.07*r,1.47)},spine=26,head=(6+x,y,-8))
    keys=walk+[(88,s(0,0))]+[(96+i*9,s(i%2,(i+1)%2,(0,0,10)[i%3])) for i in range(16)];end=96+15*9
    keys+=[(end+14,pose([.38,.48,1.40],90,feet={'L':(.74,0,1.16),'R':(.74,0,1.64)},spine=2,hands={'L':(.60,.56,1.24),'R':(.50,1.02,1.66)},head=(-6,24,0))),(end+30,walk[5][1]),(end+44,walk[4][1])]
    back=[(end+56+i*12,pose([x,HIP-.03,z],yaw,feet={'L':(x+.095*math.cos(math.radians(yaw)),.04*(i%2),z+.08),'R':(x-.095*math.cos(math.radians(yaw)),.04*((i+1)%2),z-.08)},hands={'R':(x-.24*math.cos(math.radians(yaw)),.90,z+.24*math.sin(math.radians(yaw)))})) for i,(x,z,yaw) in enumerate(((.22,1.16,150),(.08,.80,180),(.02,.40,180),(0,.06,180)))]
    last=end+56+48;p=lambda f,x,y,z,r=1:at(f,x,y,z,0,0,0,r,0);full=end+30
    pail=[p(0,-.24,.54,.04),p(12,-.24,.55,.40),p(36,-.14,.55,1.12),p(48,0,.55,1.38),p(74,.80,.03,1.46,0),p(full,1.02,.03,1.42,0)]
    milk=[gone(0),gone(full-16),p(full-15,1.02,.03,1.42,0),p(end+38,.70,.30,1.46),p(end+56,.40,.55,1.26),p(end+80,.26,.55,.50),p(last+13,-.24,.54,.04)]
    one=[q for q in pail if q[0]<full-15]+[p(full-16,1.02,.03,1.42,0),gone(full-15)]
    thing(STAFF,'milking_stall',{'side':[.95,0,2.25,180]},{'milk':{**loop('Milk her',keys+back,96,end-9,last+14,[24,70],props=[prop('milk_pail',one,state='Empty',R=[0,.395,0,0,90,0]),prop('milk_pail',milk,state='Milk',R=[0,.395,0,0,90,0])],staff_idle=True),'state':'Shut'}})

# ------------------------------------------------------------------ wherever they are standing
def about():
    w=lambda y=0,x=0:P(tips={'R':(-.035,1.60,.145,50),'L':(.035,1.60,.145,50)},head=(-6+x,y,0),spine=-4)
    clip('whistle_up','Whistle',90,[(16,w()),(26,w(0,-6)),(44,w(10,-8)),(58,w(0,-4)),(72,P({'R':(-.24,1.30,.34)},head=(-4,10,0)))])
    sky=lambda y=0,z=0:P({'L':(.21,1.0,-.02)},tips={'R':(-.05,1.76,.06,60)},head=(-24,y,z),spine=-9)
    clip('look_at_the_sky','Look at the sky',190,[(18,sky()),(56,sky(20)),(92,sky(-18,4)),(118,P(HIPS,head=(-22,0,0),spine=-8)),(140,P(HIPS,head=(4,0,8),spine=0)),(158,P(HIPS,head=(4,0,-8),spine=0)),(172,P(HIPS,head=(8,0,0)))])
    ch=lambda y=0,z=0,x=0:P({'L':(.15,1.02,.14),'R':(-.15,1.02,.14)},head=(x,y,z),spine=-4)
    clip('chew_a_straw','Chew a straw',210,[(20,P(tips={'R':(-.03,1.59,.16,46)},head=(2,0,0)))]+[(40+i*16,ch((0,16,20,6,-14,-20,-16,0)[i],3*(-1)**i,-2+3*(i%2))) for i in range(8)]+[(178,P(tips={'R':(-.03,1.59,.16,46)},head=(4,0,0)))])
    # Down, in, up, and over the shoulder.
    def held(f,R,L):
        """A long handle through both hands, wherever they are."""
        d=[b-a for a,b in zip(R,L)];n=math.sqrt(sum(v*v for v in d));d=[v/n for v in d];o=[a-.17*v for a,v in zip(R,d)];return at(f,*[round(v,3) for v in o],round(D(math.acos(d[1])),1),round(D(math.atan2(d[0],d[2])),1),0,1,1)
    poses=[((-.14,1.06,.20),(.06,.72,.46),dict(spine=26,head=(6,0,0),crouch=.06,fwd=-.04)),((-.14,.94,.28),(.06,.56,.60),dict(spine=36,head=(2,0,0),crouch=.08,fwd=-.06)),((-.18,.94,.20),(.10,1.10,.50),dict(spine=4,head=(-6,0,0),twist=12)),((-.16,1.08,.22),(.20,1.46,.34),dict(spine=-6,head=(-10,24,0),twist=34))]
    keys=[(0,P({'R':(-.20,1.10,.20)})),(12,P({'R':(-.16,1.12,.20),'L':(.06,.92,.36)},spine=10,head=(8,0,0)))];fk=[held(0,(-.20,1.14,.24),(-.20,.69,.24)),held(12,(-.16,1.14,.22),(.06,.92,.44))]
    for i in range(3):
        for (R,L,k),f in zip(poses,(24,36,52,62)):keys.append((f+i*52,P({'R':R,'L':L},**k)));fk.append(held(f+i*52,(R[0],R[1],R[2]+.05),(L[0],L[1],L[2]+.05)))
    keys+=[(182,P({'R':(-.20,1.16,.20)},tips={'L':(.03,1.66,.14,50)},head=(4,0,0),spine=-3)),(203,P({'R':(-.20,1.10,.20)}))];fk+=[held(182,(-.20,1.20,.24),(-.20,.75,.24)),held(203,(-.20,1.14,.24),(-.20,.69,.24))]
    clip('pitch_hay','Shift some hay',204,keys,[prop('pitchfork',fk,R=[0,.17,0,0,0,0],L=[0,.62,0,0,0,0])])
    cast=lambda i:[(28+i*30,P({'L':(.20,1.0,.20),'R':(.06,1.06,.28)},head=(16,10,0),spine=8)),(42+i*30,P({'L':(.20,1.0,.20),'R':(-.50,1.06,.34)},head=(6,-26,0),spine=6,twist=-20))]
    clip('scatter_feed','Scatter some corn',180,[(14,P({'L':(.20,1.0,.20),'R':(-.10,1.0,.20)},head=(10,0,0)))]+[q for i in range(4) for q in cast(i)]+[(160,P({'L':(.20,1.0,.20)},head=(8,0,0)))],
        [prop('feed_bucket',[at(0,.24,.58,.08,0,0,0,0,1),at(14,.21,.62,.22,0,0,0,0,1),at(160,.21,.62,.22,0,0,0,0,1),at(179,.24,.58,.08,0,0,0,0,1)],L=[0,.37,0,0,90,0])])
    # It was not mud.
    sole=lambda x=0:P({'R':(-.30,1.10,.10),'L':(.16,.72,.02)},feet={'L':(.10,.34,.06)},toes={'L':-10},tilt=-6,head=(28+x,18,0),spine=14,sway=-.07)
    clip('step_in_something','Step in something',150,[(12,P(head=(20,0,0))),(24,P({'L':(.34,1.10,.06),'R':(-.34,1.10,.06)},head=(28,0,0),spine=6)),(44,sole()),(62,sole(4)),(84,P({'L':(.30,1.0,.06),'R':(-.30,1.0,.06)},feet={'L':(.11,.01,.16)},head=(24,0,0),spine=8)),(96,P({'L':(.30,1.0,.06),'R':(-.30,1.0,.06)},feet={'L':(.11,.01,-.14)},head=(24,0,0),spine=8)),(108,P({'L':(.30,1.0,.06),'R':(-.30,1.0,.06)},feet={'L':(.11,.01,.16)},head=(24,0,0),spine=8)),(126,P(head=(-6,-20,0),spine=-3))])
    clip('kick_a_tyre','Kick a tyre',130,[(16,P(HIPS,head=(10,0,8))),(32,P({'L':(.30,1.06,.10),'R':(-.30,1.06,.04)},feet={'R':(-.095,.10,-.24)},toes={'R':30},head=(14,0,0),spine=4)),(40,P({'L':(.30,1.06,.0),'R':(-.30,1.06,.10)},feet={'R':(-.095,.16,.40)},toes={'R':-16},head=(10,0,0),spine=-6)),(56,P(HIPS,head=(6,0,-8))),(84,P(HIPS,head=(4,0,8),spine=-3)),(110,P(tips={'R':(-.05,1.69,.13,56)},head=(2,0,6)))])

if __name__=='__main__':
    for d in ('object',):(ROOT/'animations/farm_service'/d).mkdir(parents=True,exist_ok=True)
    if 'people_watch' not in QUIET:
        from pastime_scenes import quiet_things
        quiet_things()
    rug();gates();milking();about()
