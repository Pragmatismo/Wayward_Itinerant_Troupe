"""Original motions for the mower, hammocks, pool steps, diving boards and beach kitchen.

Dimensions match ride_on_mower.py, hammock.py, pool_gear.py and outdoor_bar.py.
"""
import json
import math
from pose_kit import HIP,ROOT,edge,matrix,mul,node,pose,reverse,stand,write
from service_actions import action

FORMAT='wayward-interaction-1'


# ------------------------------------------------------------------ mower
def mower():
    slot=[.98,0,.10,-90]
    seat=[0,.755,-.34]
    plates={'L':(.33,.37,.22),'R':(-.33,.37,.22)}
    def ride(turn=0,lean=0,bob=0,head=(0,0,0)):
        """Hands follow the rim of the wheel round."""
        a=math.radians(turn);n=(0,.848,-.530);u=(math.cos(a),-.530*math.sin(a),-.848*math.sin(a))
        c=(0,.875,.255)
        return pose([seat[0]+lean*.004,seat[1]+bob,seat[2]],feet=plates,spine=7,twist=turn*.10,head=head,
                    hands={'L':[c[i]+.150*u[i] for i in range(3)],'R':[c[i]-.150*u[i] for i in range(3)]},roll=lean)
    start=stand(.98,.10,-90)
    up=[(9,stand(.90,.12,-90,spine=6,head=(10,0,0))),
        (20,pose([.80,.90,.12],-90,feet={'R':(.40,.40,.03),'L':(.78,0,.22)},hands={'L':(.14,.90,.33),'R':(.44,.66,-.22)},spine=20,head=(14,0,0))),
        (32,pose([.50,1.16,.10],-82,feet={'R':(.38,.37,.03),'L':(.62,.22,.24)},hands={'L':(.14,.90,.33),'R':(.40,.68,-.24)},spine=26,head=(8,0,0))),
        (43,pose([.34,1.20,.10],-45,feet={'R':(.24,.44,.12),'L':(.37,.37,.22)},hands={'L':(.15,.89,.28),'R':(.10,.90,.36)},spine=24,head=(6,0,0))),
        (55,pose([.12,1.10,-.10],-12,feet={'R':(-.20,.47,.22),'L':(.34,.37,.22)},hands={'L':(.15,.88,.27),'R':(-.12,.88,.30)},spine=28,head=(4,0,0))),
        (68,pose([0,.86,-.27],0,feet={'R':(-.33,.37,.22),'L':(.33,.37,.22)},hands={'L':(.15,.88,.26),'R':(-.15,.88,.26)},spine=20,head=(0,0,0)))]
    riding=[(0,ride(bob=0)),(12,ride(bob=.004)),(24,ride(bob=0,head=(2,5,0))),(36,ride(bob=.004,head=(1,6,0))),(47,ride(bob=0))]
    turns=[(0,0),(14,16),(24,24),(42,-6),(60,-28),(80,-4),(96,24),(110,8)]
    drive=[(f,ride(t,lean=t*.10,bob=.004 if f%4 else 0,head=(3,t*.45,0))) for f,t in turns if f]
    wheel=[[f,0,0,0,0,round(t*.848,2),round(-t*.530,2)] for f,t in turns]+[[120,0,0,0,0,0,0]]
    shake=[[f,0,round(.004*(i%2),4),0,0,0,round(.25*(-1)**i,2)] for i,f in enumerate(range(0,121,3))];shake[0]=shake[-1]=[0,0,0,0,0,0,0];shake[-1][0]=120
    off=[(82-f,p) for f,p in reversed(up)]
    return {'format':FORMAT,'asset':'ride_on_mower','roles':['guest'],'slots':{'step':{'guest':slot}},'occupancy':'exclusive','start':'standing','variants':{},'story':True,
        'nodes':{'standing':node(slot,start),'riding':node(slot,riding,48)},
        'actions':{'get_on':edge(slot,'Climb on','standing','riding',82,up,start=start),
                   'drive':{**edge(slot,'Drive','riding','riding',121,drive,start=ride()),'loop_start':24,'loop_end':96,'repeat_seconds':[12,30],'parts':{'wheel':wheel}},
                   'get_off':edge(slot,'Climb off','riding','standing',82,[(f-1,p) for f,p in off],start=ride())}}


# ------------------------------------------------------------------ hammock
def hammock():
    slot=[0,0,.86,180]
    HANG,DROP=1.42,.80
    def lie(sway=0,head=(16,0,0),arm='rest',breath=0):
        a=math.radians(sway)
        hip=[.10,HANG-DROP*math.cos(a)+.02,-DROP*math.sin(a)]
        arms={'rest':{'L':(6,5,-78,58),'R':(6,5,-78,58)},'behind':{'L':(-150,14,-118),'R':(6,5,-78,58)},'trail':{'L':(-16,-2,-66),'R':(6,46,-6)}}[arm]
        return pose(hip,90,roll=sway,lean=-73,spine=6+breath,head=head,legs={'L':(-41,1,4,24),'R':(-39,1,9,22)},arms=arms)
    start=stand(0,.86,180)
    def sit(y=.70,z=.13,**k):return pose([0,y,z],k.pop('yaw',0),feet=k.pop('feet',{'L':(.10,0,.56),'R':(-.10,0,.56)}),hands=k.pop('hands',{'L':(.32,.76,.10),'R':(-.32,.76,.10)}),**k)
    into=[(10,stand(0,.74,145,head=(14,0,0))),(22,stand(0,.60,60,head=(18,30,0))),(34,stand(0,.50,0,spine=6,head=(16,-20,0))),
          (46,pose([0,.80,.26],0,feet={'L':(.10,0,.55),'R':(-.10,0,.55)},hands={'L':(.34,.80,.10),'R':(-.34,.80,.10)},spine=30,head=(10,0,0))),
          (56,sit(yaw=0,spine=10,head=(6,0,0))),
          (68,pose([.04,.66,.06],38,lean=-26,feet=None,legs={'L':(-62,4,42,10),'R':(-58,2,50,10)},hands={'L':(.0,.86,-.18),'R':(-.36,.80,.14)},spine=4,head=(22,0,0))),
          (82,pose([.08,.625,.02],78,lean=-55,legs={'L':(-54,2,16,16),'R':(-50,2,24,16)},arms={'L':(-20,16,-50),'R':(-14,20,-46)},spine=6,head=(24,0,0)))]
    lying=[(0,lie(0)),(24,lie(1.6,breath=1)),(48,lie(0,(15,4,0))),(72,lie(-1.6,(15,4,0),breath=1)),(95,lie(0))]
    def sling(f,amp,n,phase=0):return [[i,0,0,0,round(amp(i)*math.sin(2*math.pi*(i-phase)/f),3),0,0] for i in n]
    sway=lambda i:1.6
    big=lambda i:min(1,i/30,(168-i)/30)*7.
    beats=list(range(0,169,6))
    swing=[(i,lie(big(i)*math.sin(2*math.pi*i/56),(14,10*math.sin(2*math.pi*i/112),0),'trail')) for i in beats[1:-1]]
    doze=[(0,lie(0,(10,24,8),'behind')),(48,lie(1.2,(11,25,8),'behind',2)),(95,lie(0,(10,24,8),'behind'))]
    n1=node(slot,lying,96);n1['parts']={'sling':[[f,0,0,0,r,0,0] for f,r in ((0,0),(24,1.6),(48,0),(72,-1.6),(95,0))]}
    n2=node(slot,doze,96);n2['parts']={'sling':[[0,0,0,0,0,0,0],[48,0,0,0,1.2,0,0],[95,0,0,0,0,0,0]]}
    space={'personal_space':{'step_over':True,'placement':.36}}
    act=edge(slot,'Swing gently','lying','lying',169,swing,start=lie(0));act.update(loop_start=56,loop_end=112,repeat_seconds=[18,45],parts={'sling':[[i,0,0,0,round(big(i)*math.sin(2*math.pi*i/56),3),0,0] for i in beats]})
    press=[[0,0,0,0,0,0,0],[40,0,0,0,0,0,0],[56,0,0,0,-5,0,0],[72,0,0,0,3,0,0],[86,0,0,0,-1.5,0,0],[95,0,0,0,0,0,0]]
    return {'format':FORMAT,'asset':'tree_hammock','roles':['guest'],'slots':{'side':{'guest':slot}},'occupancy':'exclusive','start':'standing','variants':{},
        'nodes':{'standing':node(slot,start),'lying':{**n1,**space},'dozing':{**n2,**space}},
        'actions':{'climb_in':{**edge(slot,'Climb in','standing','lying',96,into,start=start),'parts':{'sling':press}},
                   'swing':act,
                   'doze':edge(slot,'Doze off','lying','dozing',49,[(20,lie(.6,(12,10,4),'rest')),(34,lie(.4,(10,20,7),'behind'))],start=lie(0)),
                   'wake':edge(slot,'Wake up','dozing','lying',49,[(14,lie(.4,(12,16,5),'behind')),(30,lie(.4,(18,0,0),'rest'))],start=lie(0,(10,24,8),'behind')),
                   'climb_out':{**edge(slot,'Climb out','lying','standing',96,[(95-f,p) for f,p in reversed(into)],start=pose([.10,.62,0],90,lean=-73,spine=6,head=(16,0,0),legs={'L':(-41,1,4,24),'R':(-39,1,9,22)},arms={'L':(6,5,-78,58),'R':(6,5,-78,58)})),'parts':{'sling':[[95-r[0],*r[1:]] for r in reversed(press)]}}}}


# ------------------------------------------------------------------ pool
FLOAT=-1.32     # soles of somebody treading water, below the deck


def tread(x,z,yaw,phase=0,y=FLOAT):
    """Sculling with the arms and a slow kick."""
    s=math.sin(phase)
    return pose([x,y+HIP+.015*s,z],yaw,spine=4,head=(-6,0,0),legs={'L':(-34+14*s,6,40-10*s,24),'R':(-34-14*s,6,40+10*s,24)},
                arms={'L':(-52+6*s,34+10*s,-30),'R':(-52-6*s,34+10*s,-30)})


def treading(slot,x,z,yaw):return node(slot,[(f,tread(x,z,yaw,2*math.pi*f/48)) for f in range(0,49,12)],49)


def ladder():
    slot=[0,0,-.90,0]
    start=stand(0,-.90,0)
    rail=lambda y,z=.13:{'L':(-.25,y,z),'R':(.25,y,z)}      # facing the deck, left is -X
    def rung(k,low,z=.40):
        """Standing on rung k with one foot already looking for the next."""
        y=(-.24,-.53,-.82,-1.09)[k];n=(-.24,-.53,-.82,-1.09)[min(3,k+1)]
        f={'L':(-.10,y,.15),'R':(.10,n if low else y,.17)}
        if k%2:f={'L':(-.10,n if low else y,.17),'R':(.10,y,.15)}
        return pose([0,y+.80,z],180,feet=f,hands=rail(min(.62,y+1.02)),spine=10,head=(16,0,0))
    down=[(10,stand(0,-.60,20,head=(16,0,0))),(20,stand(0,-.36,100,head=(18,0,0))),
          (31,pose([0,.90,-.17],180,feet={'L':(-.10,0,-.22),'R':(.10,0,-.18)},hands=rail(.80,-.13),spine=8,head=(20,18,0))),
          (43,pose([0,.70,.20],180,feet={'L':(-.10,0,-.08),'R':(.10,-.24,.15)},hands=rail(.72,.02),spine=22,head=(26,0,0))),
          (55,rung(0,True)),(66,rung(1,True)),(77,rung(2,True)),(88,rung(3,False,.44)),
          (99,pose([0,-.38,.80],150,hands={'L':(-.25,-.10,.16),'R':(.32,-.20,.95)},legs={'L':(-30,4,46,20),'R':(-44,4,52,20)},spine=4,head=(0,0,0))),
          (110,tread(0,1.15,60,1))]
    up=[(10,tread(0,1.02,60,1)),(22,pose([0,-.40,.66],180,hands=rail(-.02),legs={'L':(-40,4,50,20),'R':(-24,4,40,20)},spine=6,head=(-8,0,0))),
        (34,pose([0,-.30,.46],180,feet={'L':(-.10,-1.09,.15),'R':(.10,-.82,.16)},hands=rail(.30),spine=8,head=(-12,0,0))),
        (45,pose([0,-.02,.40],180,feet={'L':(-.10,-.53,.16),'R':(.10,-.82,.15)},hands=rail(.52),spine=10,head=(-6,0,0))),
        (56,pose([0,.27,.38],180,feet={'L':(-.10,-.53,.15),'R':(.10,-.24,.16)},hands=rail(.66,.12),spine=14,head=(0,0,0))),
        (67,pose([0,.58,.24],180,feet={'L':(-.10,.0,-.06),'R':(.10,-.24,.15)},hands=rail(.80,.02),spine=22,head=(6,0,0))),
        (79,pose([0,.88,-.16],180,feet={'L':(-.10,0,-.10),'R':(.10,.06,-.24)},hands=rail(.84,-.13),spine=12,head=(4,0,0))),
        (91,stand(0,-.52,180,spine=4)),(102,stand(0,-.80,110)),(111,stand(0,-.90,40))]
    return slot,start,(0,1.25),down,120,up,120


def tiled():
    slot=[0,0,-.62,0]
    start=stand(0,-.62,0)
    tread_y=lambda k:0 if k<0 else -.24*(k+1)
    tread_z=lambda k:-.18 if k<0 else .17+.30*k
    def step(k,sign):
        """One foot on tread k, the other coming past it to k+1."""
        y,z=tread_y(k),tread_z(k);n,m=tread_y(k+1),tread_z(k+1)
        a,b=('L','R') if (k%2==0) else ('R','L')
        side={'L':.09,'R':-.09}
        f={a:(side[a],y,z),b:(side[b],(y+n)/2+.07 if sign>0 else (y+n)/2+.09,(z+m)/2+.03*sign)}
        return pose([0,y+HIP-.05,z+.06*sign],0 if sign>0 else 180,feet=f if sign>0 else {('R' if s=='L' else 'L'):p for s,p in f.items()},
                    hands={'L':(.55,y+.94,z+.12),'R':(-.42,y+1.02,z+.10)} if sign>0 else {'L':(-.42,y+1.0,z-.10),'R':(.42,y+1.0,z-.10)},spine=4,head=(18 if sign>0 else 0,0,0))
    down=[(9,pose([0,.90,-.30],0,feet={'L':(.09,.03,-.22),'R':(-.09,0,-.55)},spine=3,head=(18,0,0)))]+[(19+11*i,step(k,1)) for i,k in enumerate(range(-1,5))]+[(86,tread(0,1.86,0,.6,-1.26))]
    up=[(9,tread(0,1.82,120,1))]+[(21+11*i,step(k,-1)) for i,k in enumerate((4,3,2,1,0,-1))]+[(87,stand(0,-.40,180)),(97,stand(0,-.62,60))]
    return slot,start,(0,2.10),down,98,up,106


def pool_steps():
    def graph(make):
        slot,start,(x,z),down,a,up,b=make()
        return slot,{'standing':node(slot,start),'in_water':treading(slot,x,z,0)},{
            'climb_in':edge(slot,'Climb into the water','standing','in_water',a,down+[],start=start),
            'climb_out':edge(slot,'Climb out','in_water','standing',b,up,start=tread(x,z,0))}
    slot,nodes,actions=graph(ladder)
    s2,n2,a2=graph(tiled)
    return {'format':FORMAT,'asset':'pool_steps','roles':['guest'],'slots':{'deck':{'guest':slot}},'occupancy':'exclusive','start':'standing','story':True,
        'variants':{'Tiled steps':{'slots':{'deck':{'guest':s2}},'nodes':n2,'actions':a2}},'nodes':nodes,'actions':actions}


def board(h,rungs):
    slot=[0,0,-3.42,0]
    start=stand(0,-3.42,0)
    keys=[];flex=[[0,0,0,0,0,0,0]]
    def bent(f,d):flex.append([f,0,0,0,round(math.degrees(math.atan2(-d,3.3)),2),0,0])
    f=0
    foot=-2.72-.10*(rungs-1)
    # Up the back, a hand on each rail.
    f+=10;keys.append((f,stand(0,foot-.30,0,spine=5,head=(12,0,0))))
    for k in range(rungs):
        y=h*(k+1)/(rungs+1);z=-2.72-.10*(rungs-k-1);prev=h*k/(rungs+1)
        f+=11;a,b=('L','R') if k%2==0 else ('R','L');q={'L':.09,'R':-.09}
        keys.append((f,pose([0,prev+HIP+.04,z-.17],0,feet={a:(q[a],y,z),b:(q[b],prev,z-(.26 if k==0 else .10))},hands={'L':(.30,y+.92,z+.12),'R':(-.30,y+.92,z+.12)},spine=14,head=(6,0,0))))
    f+=13;keys.append((f,pose([0,h+HIP-.06,-2.42],0,feet={'L':(.09,h,-2.36),'R':(-.09,h-.10,-2.62)},hands={'L':(.30,h+.80,-2.20),'R':(-.30,h+.80,-2.20)},spine=8,head=(4,0,0))))
    # Along the board. It gives a little under each step.
    n=6;z0,z1=-2.15,.80
    for i in range(n):
        f+=10;z=z0+(z1-z0)*i/(n-1);a,b=('R','L') if i%2==0 else ('L','R');q={'L':.075,'R':-.075}
        give=.012*max(0,(z+.9)) if z>-.9 else 0;last=i==n-1
        feet={a:(q[a],h-give,z+(.06 if last else .20)),b:(q[b],h-give+(0 if last else .035),z-(-.06 if last else .24))}
        keys.append((f,pose([0,h-give+HIP-(.012 if last else .035),z+(.04 if last else 0)],0,feet=feet,spine=2,head=(10,0,0),arms={'L':(-16 if a=='R' else 14,4,-18),'R':(-16 if a=='L' else 14,4,-18)})))
        bent(f,-give)
    ez=.84
    def tip(d,crouch,arms,head=(6,0,0),toes=None,off=0):
        """Feet together on the end of the board. d is how far the end has moved."""
        return pose([0,h+d+off+HIP-crouch,ez-crouch*.10],0,feet={'L':(.07,h+d+off,ez+.03),'R':(-.07,h+d+off,ez+.03)},spine=crouch*70,head=head,arms=arms,toes=toes)
    UP={'L':(-168,8,-6),'R':(-168,8,-6)};DOWN={'L':(26,8,-12),'R':(26,8,-12)};SIDE={'L':(-60,40,-8),'R':(-60,40,-8)}
    f+=14;keys.append((f,tip(-.03,.02,{'L':(-88,6,-4),'R':(-88,6,-4)})));bent(f,-.03)
    f+=12;keys.append((f,tip(-.10,.20,DOWN)));bent(f,-.10)
    f+=6;keys.append((f,tip(0,.0,UP,toes={'L':30,'R':30},off=.05)));bent(f,.02)
    f+=6;keys.append((f,tip(0,.03,UP,toes={'L':34,'R':34},off=.26)));bent(f,-.02);bent(f+3,.03)
    f+=8;keys.append((f,tip(-.24,.26,DOWN)));bent(f,-.24)
    f+=5;keys.append((f,tip(.02,.0,UP,toes={'L':40,'R':40},off=.04)));bent(f,.05);bent(f+4,-.05);bent(f+8,.03);bent(f+13,-.015);bent(f+19,0)
    # Away. The hips follow a thrown ball, and the body turns over about them.
    launch=f;vy,vz=3.05,1.55;y0,p0=h+.06+HIP,ez+.05
    land=(vy+math.sqrt(vy*vy+2*9.81*(y0-.62)))/9.81
    for t,turn,bendy in ((.30,26,24),(.55,74,62),(.78,120,26),(1.0,156,4)):
        s=t*land;hip=[0,y0+vy*s-4.905*s*s,p0+vz*s]
        keys.append((launch+round(s*24),pose(hip,0,pitch=turn-bendy*.5,lean=0,spine=bendy*.8,head=(-10 if turn<60 else 6,0,0),legs={'L':(-bendy*.55,1,2,38),'R':(-bendy*.55,1,2,38)},arms={'L':(-172,-4,-3),'R':(-172,-4,-3)})))
    f=launch+round(land*24);z=p0+vz*land
    for dt,y,dz,turn,arch in ((5,-.45,.30,146,-6),(12,-.98,.95,112,-16),(22,-.98,1.75,74,-14),(33,-.66,2.35,42,-6)):
        kick=10 if dt in (12,33) else -10
        keys.append((f+dt,pose([0,y,z+dz],0,pitch=turn,spine=arch,head=(-22,0,0),legs={'L':(-4+kick,1,8,40),'R':(-4-kick,1,8,40)},arms={'L':(-165 if dt<22 else -120,6,-6),'R':(-165 if dt<22 else -120,6,-6)})))
    end=z+2.55
    f+=46
    bent(f-1,0)
    back_=[(14,pose([-.45,-.50,end-1.0],160,pitch=60,spine=-10,head=(-30,0,0),legs={'L':(-14,1,10,36),'R':(8,1,10,36)},arms={'L':(-150,8,-10),'R':(-40,20,-40)})),
           (30,pose([-1.0,-.44,1.9],180,pitch=60,spine=-10,head=(-30,0,0),legs={'L':(8,1,10,36),'R':(-14,1,10,36)},arms={'L':(-40,20,-40),'R':(-150,8,-10)})),
           (44,pose([-1.05,-.42,.62],180,feet=None,hands={'L':(-1.29,.02,-.04),'R':(-0.81,.02,-.04)},spine=6,head=(-8,0,0))),
           (56,pose([-1.05,.42,.22],180,hands={'L':(-1.29,.04,-.12),'R':(-0.81,.04,-.12)},legs={'L':(-10,2,30,20),'R':(-60,6,90,0)},spine=34,head=(0,0,0))),
           (68,pose([-1.05,.66,-.16],180,feet={'L':(-1.17,0,.0),'R':(-0.93,0,-.26)},hands={'L':(-1.27,.42,-.36),'R':(-0.83,.42,-.36)},spine=36,head=(-6,0,0))),
           (80,stand(-1.05,-.50,180)),(100,stand(-1.05,-1.9,175)),(124,stand(-.6,-3.30,60))]
    flex=[r for i,r in enumerate(sorted(flex)) if i==0 or r[0]!=sorted(flex)[i-1][0]]
    return slot,{'standing':node(slot,start),'in_water':treading(slot,0,end,0)},{
        'dive':{**edge(slot,'Dive in','standing','in_water',f,keys,start=start),'parts':{'board':flex},'splash':launch+round(land*24)+2},
        'swim_back':edge(slot,'Swim back and climb out','in_water','standing',134,back_,start=tread(0,end,0))}


def diving_board():
    slot,nodes,actions=board(.46,1)
    s2,n2,a2=board(1.05,3)
    return {'format':FORMAT,'asset':'diving_board','roles':['guest'],'slots':{'deck':{'guest':slot}},'occupancy':'exclusive','start':'standing','story':True,
        'variants':{'High springboard':{'slots':{'deck':{'guest':s2}},'nodes':n2,'actions':a2}},'nodes':nodes,'actions':actions}


# ------------------------------------------------------------------ beach kitchen
def beach_kitchen(asset='beach_kitchen',plate='Pizza slices'):
    top=1.022
    def serve(label,motion,meal,**extra):
        a=action(label,motion,top,'plated_meal:'+meal);a.update(extra);return a
    base=json.loads((ROOT/'animations/default/object/bar_counter.caj').read_text())
    idle={'standing':base['nodes']['standing']}
    head=dict(format=FORMAT,asset=asset,roles=['guest'],occupancy='exclusive',start='standing',variants={},grounded=True,nodes=idle)
    # A guest helping themselves from the front when nobody is on duty.
    write('animations/default/object/%s.caj'%asset,dict(head,slots={'front':{'guest':[.62,0,.92,180]}},
        actions={'serve':serve('Help yourself','collect',plate,gives=['plated_meal'])}))
    write('animations/bar_service/object/%s.caj'%asset,dict(head,slots={'back':{'guest':[-.05,0,-.80,0]}},
        actions={'take_order':action('Take the order','chat'),'bake':serve('Plate it up','stock',plate),
                 'serve':serve('Hand it over','handover',plate),'wipe':action('Wipe the counter','wipe',top)}))


if __name__=='__main__':
    for make in (mower,hammock,pool_steps,diving_board):
        d=make();write('animations/default/object/%s.caj'%d['asset'],d)
    beach_kitchen()
    beach_kitchen('fish_fryer','Fried fish in paper')
