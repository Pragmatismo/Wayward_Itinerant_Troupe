"""What people do in a river, and on it. Clips in animations/default/prop, played by runtime/water/dip.gd.

In all of them the surface of the water is 1.22 above the floor, which is where somebody treading water
has their chin. Anything lying on a ring or an air bed is written round the middle of it, facing +Z, with
the feet in front. hits, and grabs, are frames that something happens on. Run after pastime_motion.py.
"""
import json
import math
from pose_kit import HIP,matrix,minus,mul,tracks
from pastime_motion import OUT,P,SLOT,STAND

W=1.22
T=math.tau
S=(('L',1),('R',-1))
sin=lambda t,at=0:math.sin((t+at)*T)
cos=lambda t,at=0:math.cos((t+at)*T)
DONE=[]
def lay(p,pitch=0,hip=(0,HIP,0),yaw=0,roll=0):
    """The whole of somebody, tipped over. -90 is on their back with the feet forwards, 90 on their front going forwards."""
    m=matrix(pitch,yaw,roll);p=dict(p);p['root']=[pitch,yaw,roll,*minus(hip,mul(m,[0,HIP,0]))];return p
def both(t,r,f,fold=0):return {s:(t,r,f,fold) for s,_ in S}
def save(key,name,frames,keys,loop=False,**extra):
    # A loop ends on the pose it began with.
    if loop:keys=keys+[(frames,keys[0][1])];frames+=1
    d={'format':'wayward-motion-1','rig':'wayward_adult_v1','name':name,'fps':24,'frames':frames,'loop':loop,'tracks':tracks(SLOT,keys),**extra}
    (OUT/(key+'.caj')).write_text(json.dumps(d)+'\n');DONE.append(key)
def loop(key,name,frames,n,fn,**k):save(key,name,frames,[(round(i*frames/n),fn(i/n)) for i in range(n)],True,**k)

# ------------------------------------------------------------------ getting in
def going_in():
    def cold(t):
        # On tiptoe, with everything that can be kept dry kept dry.
        s=sin(t);k={'L':(.10,.07+.05*max(0,s),.16*cos(t)),'R':(-.10,.07+.05*max(0,-s),-.16*cos(t))}
        return P(arms={q:(-38+6*sin(t*2),58,-96,0) for q,_ in S},feet=k,toes={'L':34,'R':34},up=0,spine=-3,twist=7*s,tilt=4*cos(t),chest=-4,head=(-6,9*s,-5*s))
    loop('wade_cold','In by inches',44,8,cold)
    tuck=lambda k=1.,pitch=-14:lay(P(hands={'L':(.13,.72+.1*(1-k),.44),'R':(-.13,.72+.1*(1-k),.44)},legs={s:(-128*k,10,132*k,10) for s,_ in S},spine=34*k,head=(18*k,0,0)),pitch,(0,.95,0))
    save('jump_bomb','A bomb',20,[(0,P(hands={'L':(.30,1.60,.20),'R':(-.30,1.60,.20)},legs={'L':(-40,4,60,10),'R':(-10,4,40,20)},head=(-8,0,0))),(6,tuck(.8)),(10,tuck()),(19,tuck(1.,-20))])
    nose=lambda k:P(hands={'R':(.00,1.49,.150),'L':(.26+.10*k,1.66+.12*k,.06)},legs={'L':(-22-14*k,3,38,24),'R':(-8,3,26+10*k,28)},spine=4,head=(10,0,0),chest=2)
    save('jump_nose','Holding their nose',20,[(0,nose(0)),(7,nose(1)),(13,nose(.4)),(19,nose(0))])
    star=lambda k:P(arms=both(-20,118+20*k,-10),legs={s:(-8,30+10*k,10,24) for s,_ in S},chest=-8,head=(-16,0,0))
    save('jump_star','A star',22,[(0,star(-.6)),(6,star(.8)),(12,star(.2)),(21,star(.6))])
    def flop(pitch,k):return lay(P(arms=both(-96,46*k+18,-12),legs={s:(4,16*k,10+12*k,40) for s,_ in S},chest=-10,head=(-34,0,0)),pitch,(0,HIP,0))
    save('jump_flop','Oh no',22,[(0,flop(4,.2)),(7,flop(34,1)),(13,flop(62,.8)),(21,flop(84,1))])
    dive=lambda pitch,k=1.:lay(P(hands={'L':(.05,1.98,.06),'R':(-.05,1.98,.06)},legs={s:(2,2,4,58) for s,_ in S},spine=10*k,head=(16,0,0)),pitch,(0,HIP,0))
    save('jump_dive','A proper dive',22,[(0,dive(12,2.)),(7,dive(58,1.6)),(13,dive(104,.6)),(21,dive(142,0))])
    # And back up, wiping their eyes.
    eyes=lambda y,z=.17:{'L':(.06,y,z),'R':(-.06,y,z)}
    legs=lambda t:{'L':(-26+16*sin(t),8,44-18*sin(t),30),'R':(-26-16*sin(t),8,44+18*sin(t),30)}
    save('wet_up','Up again',60,[(0,P(arms=both(-150,26,-14),legs=legs(0),head=(-20,0,0))),(9,P(arms=both(-60,70,-16),legs=legs(.3),head=(-34,0,0),chest=-8)),(16,P(hands=eyes(1.60),legs=legs(.55),head=(-14,0,0))),(22,P(hands=eyes(1.49,.155),legs=legs(.8),head=(-4,0,0))),
        (29,P(hands={'L':(.13,1.70,.02),'R':(-.13,1.70,.02)},legs=legs(1.),head=(-26,0,0))),(35,P(hands={'L':(.14,1.58,-.09),'R':(-.14,1.58,-.09)},legs=legs(1.2),head=(-20,0,0))),(41,P(arms=both(-34,60,-30),legs=legs(1.45),head=(4,34,0))),(45,P(arms=both(-34,60,-30),legs=legs(1.6),head=(4,-34,0))),(49,P(arms=both(-34,60,-30),legs=legs(1.75),head=(2,22,0))),(59,P(arms=both(-34,58,-28),legs=legs(2.),head=(0,0,0)))])
    # Somebody has stood on them.
    save('wet_dunk','Dunked',54,[(0,P(arms=both(-40,60,-30),legs=legs(0),head=(20,0,0),spine=8)),(5,P(arms=both(-160,40,-14),legs={s:(-60,12,80,20) for s,_ in S},head=(32,0,8),spine=14)),(16,P(arms=both(-130,70,-30),legs=legs(.5),head=(6,16,0))),(25,P(hands=eyes(1.60),legs=legs(.8),head=(-10,0,0))),(31,P(hands={'L':(.13,1.68,.03),'R':(-.13,1.68,.03)},legs=legs(1.),head=(-20,0,0))),(39,P(arms={'L':(-34,60,-30),'R':(-132,18,-62)},legs=legs(1.3),head=(-18,-14,0))),(43,P(arms={'L':(-34,60,-30),'R':(-120,18,-92)},legs=legs(1.45),head=(-18,-14,0))),(47,P(arms={'L':(-34,60,-30),'R':(-132,18,-62)},legs=legs(1.6),head=(-18,-10,0))),(53,P(arms=both(-34,58,-28),legs=legs(1.8),head=(-4,0,0)))])

# ------------------------------------------------------------------ on a rope
def rope():
    """Hands together round it at 2.15. The water is a good way off, to begin with."""
    grip={'L':(.03,2.05,.10),'R':(-.03,1.93,.10)}
    save('rope_reach','Take hold of a rope',20,[(0,P(hands={'L':(.06,1.6,.4),'R':(-.06,1.5,.4)},head=(-20,0,0))),(8,P(hands=grip,head=(-16,0,0))),(19,P(hands=grip,feet={'L':(.10,0,.14),'R':(-.10,.02,-.20)},toes={'R':30},crouch=.06,head=(-4,0,0)))])
    def hang(t):
        k=.5+.5*sin(t,-.25);return P(hands=grip,legs={'L':(-62*k-8,8,58*k+14,26),'R':(-50*k-6,8,70*k+14,26)},chest=-6+8*k,head=(-10+6*k,0,3*sin(t)))
    loop('rope_hang','On a rope',40,8,hang)

# ------------------------------------------------------------------ swimming
def strokes():
    def doggy(t):
        a=lambda o:(lambda s,c:(-96-26*s,10,-54-34*c))(sin(t,o),cos(t,o))
        return lay(P(arms={'L':(*a(0),0),'R':(*a(.5),0)},legs={'L':(-14+20*sin(t*2),4,34-18*sin(t*2),40),'R':(-14-20*sin(t*2),4,34+18*sin(t*2),40)},head=(-58,4*sin(t),5*sin(t)),twist=5*sin(t)),58,(0,W-.25,-.22))
    loop('wet_doggy','Doggy paddle',26,8,doggy)
    def crawl(t):
        # One over and one under, and a breath every other.
        def arm(o):
            u=(t+o)%1
            if u<.45:k=u/.45;return (-172+190*k,8+34*math.sin(math.pi*k),-16-70*math.sin(math.pi*k))       # pulling through underneath
            k=(u-.45)/.55;return (18-190*k-(0 if k<1 else 0),22+48*math.sin(math.pi*k),-16-64*math.sin(math.pi*k))
        roll=26*sin(t,.08);k=lambda o:13*sin(t*3,o)
        return lay(P(arms={'L':arm(0),'R':arm(.5)},legs={'L':(k(0)-3,3,9-k(.15)*.5,52),'R':(k(.5)-3,3,9-k(.65)*.5,52)},head=(-26,-max(0,sin(t,.1))*52,0)),87,(0,W-.10,-.34),0,roll)
    loop('wet_crawl','Front crawl',34,12,crawl)
    def backstroke(t):
        def arm(o):u=(t+o)%1;return (-360*u if u<.5 else -180-180*(u-.5)*2*.5-90*(u-.5)*2,10+16*abs(sin(u)),-8-40*max(0,-sin(u)))
        k=lambda o:13*sin(t*3,o)
        a={};
        for s,o in (('L',0),('R',.5)):
            u=(t+o)%1;ang=-360*u;a[s]=(ang,14+22*max(0,-sin(u)),-10-46*max(0,-sin(u)))
        return lay(P(arms=a,legs={'L':(k(0)-8,3,14-k(.1)*.6,46),'R':(k(.5)-8,3,14-k(.6)*.6,46)},head=(14,0,0)),-84,(0,W-.12,.30),180,16*sin(t))
    loop('wet_backstroke','Backstroke',40,12,backstroke)

# ------------------------------------------------------------------ not going anywhere
def about():
    kick=lambda t:{'L':(-24+18*sin(t),10,46-20*sin(t),30),'R':(-24-18*sin(t),10,46+20*sin(t),30)}
    scull=lambda t,y=0:{'L':(-46+8*sin(t),62+12*cos(t),-34,18),'R':(-46+8*sin(t),62+12*cos(t),-34,18)}
    def afloat(t):
        # As good as a bed, and nobody can ring.
        return lay(P(arms={'L':(-14+6*sin(t),86+5*cos(t),-10),'R':(-14+6*sin(t,.2),86+5*cos(t,.2),-10)},legs={'L':(-2+3*sin(t),16+2*cos(t),6,34),'R':(-5-3*sin(t),16,8,34)},chest=-5,head=(4,3*sin(t),0)),-88+1.5*sin(t),(0,W-.075+.012*sin(t),0))
    loop('wet_back','Floating on their back',120,8,afloat)
    loop('wet_wave','Waving, not drowning',48,8,lambda t:P(arms={'L':scull(t)['L'],'R':(-168,14+16*sin(t*2),-16-10*cos(t*2))},legs=kick(t*2),head=(-12,-8,6*sin(t)),chest=-3))
    def talk(t):
        a=scull(t*2);a['R']=(-84+12*sin(t*2),20+10*sin(t),-62-18*sin(t*3));return P(arms=a,legs=kick(t*3),head=(-4+5*sin(t*3),10*sin(t),7*sin(t*2)),twist=4*sin(t))
    loop('wet_chat','Talking about it',96,16,talk)
    back=P(arms=both(-34,42,-64,10),legs=kick(.1),spine=-4,head=(-8,0,0));push=lambda k:P(arms=both(-58-22*k,22-10*k,-22+6*k,10),legs=kick(.35),spine=12*k,head=(-4,0,0),chest=4*k)
    save('wet_splash','Splash somebody',22,[(0,back),(5,P(arms=both(-22,46,-70,10),legs=kick(.2),spine=-8,head=(-10,6,0))),(9,push(1)),(13,push(.6)),(21,back)],hits=[8])
    wind=P(arms={'L':(-46,62,-34,18),'R':(-150,30,-70)},legs=kick(.2),twist=-18,chest=-6,head=(-8,14,0))
    save('wet_throw','Throw them in',44,[(0,P(arms=scull(0),legs=kick(0))),(8,P(arms={'L':scull(.2)['L'],'R':(-120,10,-50)},legs=kick(.4),head=(-4,-10,0))),(15,wind),(20,P(arms={'L':scull(.6)['L'],'R':(-96,4,-8)},legs=kick(.7),twist=16,spine=8,head=(0,-6,0))),(28,P(arms={'L':scull(.8)['L'],'R':(-50,20,-20)},legs=kick(1.),twist=8)),(43,P(arms=scull(1.),legs=kick(1.5)))])
    # Head down, up go the legs, and there is a good while of nothing at all.
    down=lambda pitch,hip,leg,arm=(-176,6,-6):lay(P(arms=both(*arm),legs={s:(leg,3,6,56) for s,_ in S},head=(10,0,0)),pitch,hip)
    under=(0,W-1.35,0);ready=P(arms=scull(0),legs=kick(0));aloft=lambda t:P(arms={'L':scull(t)['L'],'R':(-170,10+8*sin(t*2),-10)},legs=kick(t*2),head=(-16,-6,0),chest=-4)
    save('wet_dive','Down for it',104,[(0,ready),(7,P(arms=both(-30,70,-20),legs=kick(.3),chest=-8,head=(-24,0,0))),(13,lay(P(arms=both(-130,20,-20),legs={s:(-70,4,30,40) for s,_ in S},spine=40,head=(20,0,0)),38,(0,W-.20,.05))),(20,down(150,(0,W-.05,.18),-40)),(26,down(178,(0,W-.15,.16),-4)),(36,down(176,(0,W-.95,.10),0)),(46,down(140,under,-6,(-150,12,-20))),(58,lay(P(arms={'L':(-90,40,-30),'R':(-138,6,-10)},legs={'L':(-10,8,30,44),'R':(10,8,20,44)},head=(-20,0,0)),104,under)),(66,lay(P(arms={'L':(-70,40,-30),'R':(-160,6,-10)},legs=kick(.2),head=(-30,0,0)),40,(0,W-1.0,.05))),(76,aloft(0)),(86,aloft(.4)),(95,aloft(.7)),(103,ready)],grabs=58)
    legs_=lambda wob,split=0:lay(P(arms=both(-172,8,-4),legs={'L':(2+split,2+split*.3,3,56),'R':(2-split,2+split*.3,3,56)},head=(-30,0,0)),180,(0,W-.16,0),0,wob)
    save('wet_handstand','A handstand, apparently',112,[(0,ready),(7,P(arms=both(-30,70,-20),legs=kick(.3),chest=-8,head=(-24,0,0))),(13,lay(P(arms=both(-130,20,-20),legs={s:(-70,4,30,40) for s,_ in S},spine=40,head=(20,0,0)),38,(0,W-.20,.05))),(20,down(150,(0,W-.05,.12),-40)),(28,legs_(3)),(38,legs_(-5)),(47,legs_(4,14)),(56,legs_(-6,24)),(64,legs_(8,6)),(72,legs_(20)),(79,lay(P(arms=both(-120,40,-20),legs={s:(-30,6,40,40) for s,_ in S}),150,(0,W-.25,0),0,46)),(86,P(arms=both(-150,26,-14),legs=kick(.5),head=(-20,0,0))),(94,P(arms=both(-150,44,-10),legs=kick(.8),chest=-8,head=(-18,0,0))),(103,P(arms=both(-144,50,-10),legs=kick(1.1),chest=-8,head=(-16,12,0))),(111,ready)])

# ------------------------------------------------------------------ on a ring
def ring():
    """Bottom in the hole, and everything else over the side."""
    def sat(arms,head=(20,0,0),k=0,t=0,pitch=-50,hip=(0,W+.035,-.06),legs=None,**e):
        return lay(P(arms=arms,legs=legs or {'L':(-66-k,13,74+5*sin(t),26),'R':(-64-k,13,70-5*sin(t),26)},head=head,**e),pitch,hip)
    rim={'L':(-12,76,-16),'R':(-12,76,-16)};rest=lambda t:{'L':(-10+3*sin(t),78,-18-4*cos(t)),'R':(-10+3*cos(t),78,-18-4*sin(t))}
    loop('ring_loll','Nothing whatever to do',150,8,lambda t:sat(rest(t),(8+4*sin(t),16*sin(t,.1),5*sin(t)),t=t,pitch=-54))
    loop('ring_twirl','Going round',90,8,lambda t:sat({'L':rest(t)['L'],'R':(-2+22*sin(t*2),58,-24)},(16,-22+8*sin(t),4),t=t*2))
    loop('ring_wave','Yoo-hoo',54,8,lambda t:sat({'L':rim['L'],'R':(-160,20+18*sin(t*2),-14)},(14,-18,-6),t=t))
    def pad(t):
        a=lambda o:(-26+30*sin(t,o),54+8*cos(t,o),-14-16*max(0,cos(t,o)));return sat({'L':a(0),'R':a(.06)},(22,6*sin(t),0),k=5*sin(t),t=t,pitch=-42)
    loop('ring_paddle','Paddling it home',34,8,pad)
    # Winded. It had been such a nice afternoon.
    fold=sat({'L':(-74,24,-50),'R':(-74,24,-50)},(38,0,0),k=52,pitch=-22,hip=(0,W-.13,-.05),legs={s:(-118,12,70,10) for s,_ in S},spine=24)
    save('ring_oof','Oof',46,[(0,sat(rest(0))),(3,fold),(9,sat({'L':(-60,60,-40),'R':(-60,60,-40)},(8,0,0),k=30,pitch=-36,hip=(0,W-.05,-.05))),(15,sat({'L':(-96,50,-40),'R':(-96,50,-40)},(2,0,0),k=14,pitch=-46,hip=(0,W+.07,-.06))),(23,sat({'L':rim['L'],'R':(-130,16,-40)},(4,-10,0),pitch=-44)),(28,sat({'L':rim['L'],'R':(-118,16,-80)},(4,-10,0),pitch=-44)),(33,sat({'L':rim['L'],'R':(-130,16,-40)},(6,-10,0),pitch=-44)),(45,sat(rest(0)))])
    save('ring_on','Get in one',42,[(0,P(arms=both(-60,50,-30),legs={s:(-20,8,40,30) for s,_ in S})),(8,P(arms=both(-84,30,-40),legs={'L':(-30,10,50,30),'R':(-10,8,30,30)},spine=14)),(16,lay(P(arms=both(-40,40,-50),legs={s:(-50,10,70,20) for s,_ in S},spine=20),14,(0,W+.05,-.1))),(27,sat({'L':(20,50,-40),'R':(20,50,-40)},(24,0,0),k=20,pitch=-28,hip=(0,W+.20,-.08))),(34,sat(rim,(16,0,0),k=8,pitch=-46,hip=(0,W-.03,-.06))),(41,sat(rest(0)))])

# ------------------------------------------------------------------ on an air bed
def bed():
    TOP=W+.16                                     # the top of it, and hips are about .11 above that
    sky=lambda arms,legs,head=(4,0,0),y=.0,**e:lay(P(arms=arms,legs=legs,head=head,**e),-88,(0,TOP+.10+y,-.10))
    flat={'L':(-4,6,8,30),'R':(-4,6,8,30)};behind=(-176,40,-128,20)
    def sun(t):return sky({'L':behind,'R':(-8,34+3*sin(t),-16)},{'L':(-52+2*sin(t),6,92,24),'R':flat['R']},(6,10*sin(t,.1),4*sin(t)),.004*sin(t))
    loop('bed_sun','Sunning',170,8,sun)
    front=lambda arms,legs,head,y=0,chest=-16,**e:lay(P(arms=arms,legs=legs,head=head,chest=chest,**e),86,(0,TOP+.10+y,.12),180)
    chin={'L':(-150,26,-122,46),'R':(-150,26,-122,46)}
    def kicking(t):return front(chin,{'L':(-2,4,48+40*sin(t),40),'R':(-2,4,48-40*sin(t),40)},(-44,14*sin(t*.5 if False else t),6*sin(t)),0,-22)
    loop('bed_front','Chin in hands',60,8,kicking)
    def pad(t):
        a=lambda o:(-118+52*sin(t,o),52,-18-20*max(0,cos(t,o)));return front({'L':a(0),'R':a(.5)},{'L':(-2,7,20+6*sin(t),44),'R':(-2,7,20-6*sin(t),44)},(-52,8*sin(t),0),0,-12,twist=6*sin(t))
    loop('bed_paddle','Paddling an air bed',34,8,pad)
    save('bed_oof','Ooh',48,[(0,sun(0)),(3,lay(P(arms=both(-80,40,-60),legs={s:(-70,10,70,20) for s,_ in S},spine=46,head=(30,0,0)),-70,(0,TOP,-.10))),(10,lay(P(arms=both(-70,60,-40),legs={s:(-50,10,60,20) for s,_ in S},spine=40,head=(10,0,0)),-62,(0,TOP+.10,-.10))),(20,lay(P(arms={'L':(10,40,-20),'R':(-130,16,-40)},legs=flat,spine=40,head=(6,-10,0)),-60,(0,TOP+.10,-.10))),(25,lay(P(arms={'L':(10,40,-20),'R':(-118,16,-80)},legs=flat,spine=40,head=(6,-10,0)),-60,(0,TOP+.10,-.10))),(30,lay(P(arms={'L':(10,40,-20),'R':(-130,16,-40)},legs=flat,spine=40,head=(6,-10,0)),-60,(0,TOP+.10,-.10))),(47,sun(0))])
    save('bed_on','Get on top of one',46,[(0,P(arms=both(-60,50,-30),legs={s:(-20,8,40,30) for s,_ in S})),(9,P(arms=both(-110,26,-40),legs={'L':(-30,10,50,30),'R':(-10,8,30,30)},spine=14)),(20,lay(P(arms=both(-130,30,-60),legs={'L':(-60,20,80,30),'R':(0,8,20,40)},head=(-30,0,0)),62,(0,TOP+.05,.3),180)),(30,front(both(-140,40,-80),{'L':(-10,8,20,40),'R':(0,8,10,40)},(-20,0,0))),(45,kicking(0))])
    # Two to a raft, with something behind them to lean on.
    def back(arms,head,t,k=0):return lay(P(arms=arms,legs={'L':(-52,8,40+3*sin(t),24),'R':(-40,7,18,30)},head=head,spine=4),-52,(0,TOP+.10,0))
    loop('raft_lounge','Feet up',160,8,lambda t:back({'L':(14,40,-60,0),'R':(-30,26+2*sin(t),-50)},(14+4*sin(t),14*sin(t),5*sin(t)),t))
    loop('raft_cheers','To the river',60,8,lambda t:back({'L':(14,40,-60,0),'R':(-92-14*sin(t),12,-40)},(8,-12,-4*sin(t)),t))

if __name__=='__main__':going_in();rope();strokes();about();ring();bed();print(len(DONE),'clips')
