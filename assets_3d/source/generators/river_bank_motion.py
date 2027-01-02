"""Up a lifeguard's chair and down again, and sitting by a river being ignored by fish.

Needs river_bank.py, and pastime_scenes.py for its quiet things. Clips for guests are in
animations/default/object, and the lifeguard has the same ones for work in animations/water_service.
"""
import math
from pose_kit import HIP,ROOT,edge,node,pose,stand,write
from pastime_motion import at,gone,prop
from pastime_scenes import QUIET,upper
from shop_motion import FORMAT,HERE,START
from farm_motion import STANDING

def scene(paths,asset,slots,N,a,**k):
    for path in paths:
        (ROOT/path).mkdir(parents=True,exist_ok=True)
        write(path+asset+'.caj',dict(format=FORMAT,asset=asset,roles=['guest'],slots={s:{'guest':v} for s,v in slots.items()},occupancy='single',start='standing',variants={},nodes=N,actions=a,**k))
def kitty(a,B):
    def go(key,label,frames,keys,props=None,**k):
        q=edge(HERE,label,'seated','seated',frames,keys,start=B)
        if props:q['props']={'guest':props}
        a[key]={**q,**k}
        if 'repeat_seconds' in k:a[key].setdefault('loop_start',0);a[key].setdefault('loop_end',frames-1)
    return go

# ------------------------------------------------------------------ six feet up
Z=1.06                   # from where they stand to the middle of the chair, which is in front of them
def chair():
    y=1.62
    def sat(R=None,L=None,head=(4,0,0),spine=2,**k):
        h={'L':L or (-.35,1.90,Z-.04),'R':R or (.35,1.90,Z-.04)}
        return pose([0,y+.085,Z+.06],180,hands=h,feet={'L':(-.13,1.255,Z-.50),'R':(.13,1.255,Z-.50)},spine=spine,head=head,**k)
    def near(tip,**k):
        p=sat(**k);p.update(upper({'R':tip},k.get('spine',2)*.6));return p
    def rung(k,up):
        """Hands on the rails, and one foot above the other."""
        f=lambda q:max(0,up+(.16 if q==k else -.16));z=lambda v:Z-.62+.26*min(1,v/1.6)
        return pose([0,HIP+up-.02,Z-.62+.16*up-.13],0,feet={'L':(.13,f(0),z(f(0))-.02),'R':(-.13,f(1),z(f(1))-.02)},hands={'L':(.40-.05*up,min(1.9,up+1.18),Z-.50+.14*up),'R':(-.40+.05*up,min(1.9,up+1.18),Z-.50+.14*up)},spine=12,head=(-10,0,0))
    top=pose([0,1.24+HIP-.10,Z-.52],0,feet={'L':(.12,1.255,Z-.46),'R':(-.12,1.255,Z-.46)},hands={'L':(.34,1.92,Z-.22),'R':(-.34,1.92,Z-.22)},spine=20,head=(0,0,0))
    half=pose([0,1.24+HIP-.14,Z-.44],90,feet={'L':(.0,1.255,Z-.56),'R':(0,1.255,Z-.32)},hands={'R':(-.20,1.92,Z-.20)},spine=8,head=(8,0,0))
    about=pose([0,1.24+HIP-.22,Z-.40],180,feet={'L':(-.13,1.255,Z-.48),'R':(.13,1.255,Z-.48)},hands={'L':(-.34,1.90,Z-.16),'R':(.34,1.90,Z-.16)},spine=20,head=(6,0,0))
    B=sat();N={'standing':STANDING['standing'],'seated':node(HERE,[(0,B),(48,sat(head=(4,10,0),spine=1)),(96,B)],97)};a={}
    way=[(14,stand(0,Z-.86)),(26,rung(0,.14)),(38,rung(1,.44)),(50,rung(0,.76)),(62,rung(1,1.04)),(74,top),(88,half),(102,about)]
    a['climb']=edge(HERE,'Up you go','standing','seated',124,way,start=START)
    a['climb_down']=edge(HERE,'Down, backwards, with dignity','seated','standing',132,[(16,about),(30,half),(44,top),(56,rung(1,1.04)),(68,rung(0,.76)),(80,rung(1,.44)),(92,rung(0,.14)),(110,stand(0,Z-.86))],start=B)
    go=kitty(a,B);far=lambda y_,x=0:sat(head=(4+x,y_,0),spine=3,twist=y_*.35)
    go('keep_watch','Look at all of it',240,[(24,far(38)),(70,far(44,2)),(110,far(0,6)),(150,far(-42)),(200,far(-36,4))],loop_start=24,loop_end=200,repeat_seconds=[9,30]);a['keep_watch']['roles']={'guest':a['keep_watch']['roles']['guest']}
    shade=lambda y_:near((-.06,.735,.19,64),head=(2,y_,0),spine=8,twist=y_*.3)
    go('shade_eyes','Is that a lilo?',150,[(18,shade(0)),(48,shade(26)),(86,shade(-24)),(122,shade(6))])
    w=lambda x=0,c=0:near((-.012,.605,.17,40),head=(-4+x*.5,0,0),spine=2+c,chest=-c)
    go('blow_whistle','PHEEP',110,[(16,w()),(26,w(-6,-4)),(34,w(4,6)),(42,w(-4,-3)),(58,w(4,7)),(70,w())],events=[{'frame':22,'type':'sound','id':'pea_whistle'}])
    p_=lambda d=0:sat(R=(.18,2.10+d,Z-.62),head=(4,-8,0),spine=12);wag_=lambda q:sat(R=(.14+q,2.20,Z-.52),head=(2,-6,4),spine=8)
    go('tell_them','Yes, YOU',130,[(14,p_()),(26,p_(.06)),(36,p_()),(50,wag_(.09)),(60,wag_(-.07)),(70,wag_(.09)),(80,wag_(-.07)),(92,sat(head=(-8,0,-6),spine=-2)),(112,sat(head=(12,0,6)))])
    go('doze','Keep watch with his eyes shut',260,[(40,sat(head=(20,8,8),spine=8)),(90,sat(head=(26,10,10),spine=10)),(150,sat(head=(24,10,10),spine=9)),(200,sat(head=(27,10,11),spine=10)),(216,sat(head=(-8,0,0),spine=-4)),(234,sat(head=(2,26,0)))])
    a['people_watch']=QUIET['people_watch']
    scene(('animations/default/object/','animations/water_service/object/'),'lifeguard_chair',{'front':[0,0,Z,180]},N,a)

# ------------------------------------------------------------------ by the water since it was dark
def pitch():
    S=-.44
    def sat(L=None,R=None,spine=16,head=(4,0,0),sway=0,**k):
        h={'L':L or (.15,.60,S+.40),'R':R or (-.15,.60,S+.40)}
        return pose([sway,.50,S],0,hands=h,feet={'L':(.17,0,S+.44),'R':(-.17,0,S+.40)},spine=spine,head=head,**k)
    B=sat();N={'standing':STANDING['standing'],'seated':node(HERE,[(0,B),(48,sat(spine=14,head=(2,6,0))),(96,B)],97)};a={}
    down=pose([0,.66,S+.14],0,feet={'L':(.15,0,S+.46),'R':(-.15,0,S+.42)},hands={'L':(.16,.58,S+.34),'R':(-.16,.58,S+.34)},spine=34,head=(-8,0,0))
    a['sit']=edge(HERE,'Sit down on the stool','standing','seated',52,[(12,stand(0,-.03,spine=10)),(32,down)],start=START);a['stand']=edge(HERE,'Get up, in stages','seated','standing',60,[(14,sat(spine=32)),(30,down),(46,stand(0,-.03,spine=12))],start=B)
    go=kitty(a,B)
    go('watch_float','Watch the float',260,[(30,sat(spine=20,head=(-6,-8,0))),(90,sat(spine=22,head=(-4,-10,0))),(150,sat(spine=20,head=(-8,-6,2))),(220,sat(spine=20,head=(-6,-8,0)))],loop_start=30,loop_end=220,repeat_seconds=[14,55])
    hold=lambda d=0,s=10,x=0:sat(L=(.35,.57+d*.25,S+.52),R=(.31,.54+d*.25,S+.26),spine=s,twist=24,head=(-4+x,-30,0))
    go('a_bite','Something is at it',170,[(8,sat(spine=26,head=(-16,-10,0))),(26,sat(spine=32,head=(-18,-10,0))),(36,hold(0,24))]+[(44+i*7,hold(.16+.10*(i%2),-4+8*(i%2),-8*(i%2))) for i in range(9)]+[(116,hold(.1,14,10)),(134,sat(spine=26,head=(22,0,0))),(150,sat(spine=22,head=(8,12,0)))])
    big=lambda w,x=0:sat(L=(.20+w,.92,S+.36),R=(-.20-w,.92,S+.36),spine=4,head=(-6+x,22,0))
    go('this_big','It was this big',150,[(18,big(.10)),(38,big(.20,4)),(50,big(.19)),(70,big(.36,-4)),(84,big(.35)),(104,big(.52,-8)),(124,big(.50,4))])
    dig=sat(L=None,R=(-.48,.40,S+.10),spine=26,twist=-18,head=(20,-26,0));up=sat(R=(-.10,.80,S+.34),L=(.06,.78,S+.36),spine=18,head=(22,0,0))
    go('choose_a_maggot','Choose a maggot',190,[(20,dig),(46,sat(R=(-.44,.42,S+.14),spine=26,twist=-18,head=(24,-28,4))),(64,up),(92,sat(R=(-.07,.84,S+.32),L=(.05,.80,S+.36),spine=16,head=(16,0,-6))),(116,sat(R=(-.10,1.00,S+.24),spine=8,head=(0,0,0))),(132,dig),(160,up)])
    tea=lambda y_,x:sat(R=(-.03,.80+y_,S+.24),spine=8,head=(x,0,0));cup=lambda f,y_,z,r=0:at(f,-.05,y_,z,r,0,0,1,0)
    go('flask','Tea, out of the lid',200,[(20,sat(L=(.30,.40,S+.08),spine=24,head=(18,26,0))),(44,tea(0,8)),(72,tea(.13,-6)),(92,tea(.13,-10)),(110,tea(0,4)),(136,tea(.13,-10)),(156,tea(0,6)),(178,sat(L=(.30,.40,S+.08),spine=24,head=(18,26,0)))],[prop('teacup',[gone(0),gone(38),cup(44,.86,S+.34),[72,'mouth',0,-.045,.075,-30,0,0,1,0],[92,'mouth',0,-.045,.075,-36,0,0,1,0],cup(110,.86,S+.34),[136,'mouth',0,-.045,.075,-36,0,0,1,0],cup(156,.86,S+.34),gone(172)],R=[-.02,-.01,-.06,0,0,0])])
    go('nod_off','Rest his eyes',280,[(50,sat(spine=26,head=(26,0,6))),(110,sat(spine=30,head=(30,0,8))),(180,sat(spine=27,head=(28,0,7))),(226,sat(spine=31,head=(32,0,8))),(236,sat(spine=2,head=(-16,0,0))),(256,sat(spine=18,head=(-4,-14,0)))])
    a['people_watch']=QUIET['people_watch'];a['hum_a_tune']=QUIET['hum_a_tune']
    scene(('animations/default/object/',),'angling_pitch',{'front':[0,0,.44,0]},N,a)

if __name__=='__main__':
    if 'people_watch' not in QUIET:
        from pastime_scenes import quiet_things
        quiet_things()
    chair();pitch();print('chair and pitch')
