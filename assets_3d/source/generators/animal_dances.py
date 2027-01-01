"""How a monkey dances. animal_motion.py puts these in with the rest of the macaque.

Everything is on the beat: twelve frames to one, and a clip's "beats" is how long it goes round
for. Whoever plays it sets the speed from the music, so any of them can be danced next to any
other. Weight drops on the beat and comes up between, and arms arrive when the beat does.
"how" is how far gone they are: 1 is polite, 2 is enjoying itself, 3 has lost its mind.
"with" is a clip for somebody else to do at the same time, face to face and "apart" metres off.
"""
import math
import numpy as np
T=math.tau
BEAT=12
S=(('L',1),('R',-1))
sin=lambda b,per=1,at=0:math.sin((b/per+at)*T)
cos=lambda b,per=1,at=0:math.cos((b/per+at)*T)
def snap(v,k=1.8):
    """A swing from side to side that gets there and stays there for a moment."""
    return math.tanh(v*k)/math.tanh(k)
def drop(b,k=1.6):
    """1 right on the beat and 0 between them."""
    return ((1+math.cos(b*T))/2)**k
def mix(a,b,t):return tuple(x+(y-x)*t for x,y in zip(a,b))
def ease(t):t=max(0,min(1,t));return t*t*(3-2*t)

def dances(r,turn,stride):
    HOLD=(.080,.236,.050,20)                       # an arm hanging, a bit bent
    HIP=(.074,.232,.012,40)                        # a paw on its hip
    OUT=(1,-.15,-.25)                              # which way an elbow goes when arms are up
    def on(down=0,x=0,lean=0,twist=0,hands=None,feet=None,nod=0,look=0,tip=0,jaw=0,bow=0,bum=0,wag=0,tail=(58,-4,-18,-16,-6),z=0,elbow=OUT,shin=0):
        """Up on its hind legs. down is how far its knees are bent, x and lean where its hips have gone."""
        f={s:(.060,.038,-.045,0,16) for s,_ in S};f.update(feet or {});h={s:HOLD for s,_ in S};h.update(hands or {})
        return r.pose(move=(x,-.004-.046*down,.090+z),hips=-74+bow*.35+bum,spine=2+bow*.35-bum*.45,chest=4+bow*.3-bum*.45,neck=30-bow*.3,head=(40+nod-bow*.45,look,tip),
            jaw=jaw,lean=lean,twist=twist,hands=h,feet=f,tail=tail,sway=[wag*(.5+.25*i) for i in range(5)],elbow=elbow)
    def spun(p,x=0,y=0,z=0,up=0,about=.27,shift=(0,0)):
        """The whole of it, turned over in the air about its middle."""
        p=dict(p);m=np.array(p.get('root',[0]*7)[3:6],float);c=np.array((0,about,0.));R=turn(x,y,z);m=R@m+c-R@c+np.array((shift[0],up,shift[1]))
        # Past half way round the angles have to keep counting.
        p['root']=[x,y,z,*m,1];return p
    def jig(name,beats,fn,how,step=.25,**extra):
        n=round(beats/step);r.clip(name,beats*BEAT,[(round(i*step*BEAT,3),fn(i*step)) for i in range(n)],beats=beats,how=how,**extra)
    def once(name,beats,keys,**extra):r.clip(name,round(beats*BEAT)+1,[(round(b*BEAT,3),p) for b,p in keys],loop=False,beats=beats,**extra)

    # ---------------------------------------------------------------- 1. Very nice, thank you
    def clap_hands(y,z,open_,k=1.):return {s:(.012+.085*open_,y+.01*open_,z,-10,-60+40*open_) for s,_ in S}
    def sway(b):
        s=snap(cos(b,4),1.3);c=abs(((b+.0)%2)-1);o=min(1,c*1.5)          # together on one and three
        return on(.25+.35*drop(b),.034*s,-10*s,6*s,clap_hands(.375,.150,ease(o)),nod=-6+5*drop(b),tip=-11*s,look=5*s,wag=16*sin(b,4,-.12),jaw=5)
    jig('dance_sway',4,sway,1,shut=[[4,20],[28,44]])
    def step(b):
        # Step, together, step, together, and a click of the fingers.
        s=snap(sin(b,4,.0),2.);f={}
        for q,k in S:
            going=max(0,math.sin(((b/2)%1)*T)) if (int(b//2)%2==0)==(q=='L') else 0
            f[q]=(.060+.016*k*s,.038+.030*going,-.045,26*going,18)
        a={'L':mix(HOLD,(.115,.330,.115,-30),max(0,s)),'R':mix(HOLD,(.115,.330,.115,-30),max(0,-s))}
        return on(.15+.5*drop(b),.036*s,-9*s,-8*s,a,f,nod=-4+6*drop(b),tip=9*s,look=-10*s,wag=20*sin(b,4,-.1),jaw=6)
    jig('dance_step',4,step,1)
    def bob(b):
        d=drop(b);w=abs((b%2)-1)               # clap on two and four
        o=ease(min(1,w*1.6));s=sin(b,4)
        return r.pose(move=(.006*s,-.176-.008*d,.045),hips=-66,spine=8+3*d,chest=12+2*d,neck=24,head=(26+7*d,8*s,8*s),tail=(66,2,-2,-4,-6),sway=[(10+8*s)]*5,lean=3*s,jaw=7,
            feet={'L':(.078,.038,.085,26*(1-d) if s>0 else 0,16),'R':(.078,.038,.085,26*(1-d) if s<=0 else 0,16)},hands={q:(.010+.075*o,.230,.150,-10,-55+40*o) for q,_ in S})
    jig('dance_bob',4,bob,1)

    # ---------------------------------------------------------------- 2. Oh, this is a good one
    def wave(b):
        s=snap(cos(b,2),1.2);d=drop(b)
        return on(.2+.55*d,-.028*s,10*s,6*s,{'L':(.100+.075*s,.640-.035*max(0,s)-.02*abs(s),.050,-150),'R':(.100-.075*s,.640-.035*max(0,-s)-.02*abs(s),.050,-150)},nod=-14+6*d,tip=-14*s,look=-6*s,wag=24*sin(b,2,-.1),jaw=13)
    jig('dance_wave',4,wave,2,shut=[[0,12],[24,36]])
    def twist_(b):
        s=snap(cos(b,1),1.5);slow=sin(b,8);low=.45+.55*(.5-.5*cos(b,8))
        f={'L':(.060,.038,-.045,0,16+24*s),'R':(.060,.038,-.045,0,16-24*s)}
        return on(low,.016*s,3*s,-22*s,{'L':(.085+.020*s,.335+.02*s,.130-.060*s,-30),'R':(.085-.020*s,.335-.02*s,.130+.060*s,-30)},f,nod=-4+4*sin(b,1),tip=6*slow,look=16*s,bow=10*low,wag=30*cos(b,1,-.12),jaw=8)
    jig('dance_twist',8,twist_,2)
    def bum_(b):
        # Hands on knees, looking back over its shoulder to see whether you are looking.
        s=snap(cos(b,1),1.3);side=1 if b<4 else -1;l=ease(min(1,(b%4)*2,(4-b%4)*2))
        return on(.62+.12*drop(b*2),.026*s,13*s,-3*s,{q:(.066,.170,.055,10) for q,_ in S},bum=26,nod=-10,look=52*side*l,tip=-10*side*l,wag=40*cos(b,1,-.15),tail=(30,-22,-22,-10,8),jaw=9,elbow=(1,.3,-.2))
    jig('dance_shimmy',8,bum_,2)
    def chicken(b):
        # Elbows. Four flaps, a wiggle down, and claps.
        p=b%4;d=drop(b)
        if p<2:
            f=(1+cos(b*2))/2;h={q:(.050+.020*f,.390+.012*f,.050,60) for q,_ in S};return on(.25+.5*d,0,0,0,h,nod=-6+14*drop(b),look=0,wag=18*cos(b,1),jaw=8,elbow=(1,-.9+1.7*f,-.1),bow=6)
        if p<3:
            s=cos(b,.5);return on(.75,.020*s,9*s,0,{q:HIP for q,_ in S},bum=14,nod=-2,wag=40*s,jaw=6,tip=-6*s)
        o=abs(cos(b,.5));return on(.2,0,0,0,{q:(.012+.075*o,.480,.120,-60,-50+30*o) for q,_ in S},nod=-16,jaw=15)
    jig('dance_flap',4,chicken,2,step=.125)
    def point(b):
        # One paw to the stars and one to the floor.
        s=1 if (b%4)<2 else -1;w=ease(min(1,(b%2)*2.2));t=s*(2*w-1);d=drop(b)
        up_=(.150,.615,.075,-140);dn=(.030,.215,.120,10)
        a={'L':mix(dn,up_,(t+1)/2),'R':mix(dn,up_,(1-t)/2)}
        return on(.1+.5*d,-.034*t,12*t,-10*t,a,{'L':(.075,.038,-.045,0,20),'R':(.075,.038,-.045,0,20)},nod=-16+4*d,look=26*t,tip=-10*t,wag=26*sin(b,4,.1),jaw=10)
    jig('dance_point',4,point,2)
    def roll(b):
        # Paws going round and round each other, one way and then the other.
        way=1 if (b%8)<4 else -1;a=b*T*2*way;s=snap(sin(b,4),1.5);d=drop(b);y,z=.350+.05*s,.135
        return on(.2+.5*d,.026*s,-8*s,10*s,{'L':(.018,y+.035*math.sin(a),z+.035*math.cos(a),-20,-70),'R':(.018,y-.035*math.sin(a),z-.035*math.cos(a),-20,-70)},nod=-2+8*d,tip=10*s,look=12*s,wag=24*sin(b,2),jaw=8)
    jig('dance_roll',8,roll,2,step=.125)

    # ---------------------------------------------------------------- 3. All is lost
    def hop(b,k=1.):
        """How far off the ground, coming down on the beat."""
        u=b%1;return k*4*u*(1-u) if u>0 else 0
    def pump(b):
        h=hop(b,.075);d=drop(b);s=1 if int(b)%2==0 else -1;p=snap(cos(b,1))
        up_=(.085,.660,.060,-170);dn=(.095,.470,.080,-120);a={'L':mix(dn,up_,(1-p)/2),'R':mix(dn,up_,(1-p)/2)}
        q=on(.85*d,0,4*s*(1-d),0,a,{'L':(.075,.038,-.050+.03*(h>0),h*500,18),'R':(.075,.038,-.050,h*500,18)},nod=-20+16*d,look=14*sin(b,4),tip=8*s*(1-d),wag=22*sin(b,1),jaw=20,tail=(66,-10+40*(1-d)-20,-20,-10,0));return spun(q,up=h)
    jig('dance_pump',4,pump,3)
    def shake(b):
        # Everything at once, and none of it on purpose.
        a=cos(b,.5);c=sin(b,.5);s=cos(b,1);h=hop(b*2,.022)
        q=on(.35+.35*drop(b*2),.030*a,14*a,20*c,{'L':(.170,.420+.13*a,.060+.05*c,-60),'R':(.170,.420-.13*a,.060-.05*c,-60)},{'L':(.085,.038+.05*max(0,s),-.045,30*max(0,s),24),'R':(.085,.038+.05*max(0,-s),-.045,30*max(0,-s),24)},nod=-6+18*a,look=30*c,tip=20*s,wag=44*a,jaw=24,bow=8+8*c,tail=(70,-20,10*a,20*c,10));return spun(q,up=h)
    jig('dance_flail',4,shake,3,step=.125)
    def cossack(b):
        # Arms folded, down on its haunches, and out goes a leg.
        u=b%1;s=1 if int(b)%2==0 else -1;out=math.sin(math.pi*min(1,u*1.15))**.8 if u<.87 else 0;h=.030*math.sin(math.pi*u)
        kick={('L' if s>0 else 'R'):(.082,.060+.085*out,-.045+.245*out,-48*out,10),('R' if s>0 else 'L'):(.040,.038,-.030,18,14)}
        q=r.pose(move=(0,-.140+.012*out,.070),hips=-76,spine=6,chest=6,neck=28,head=(36-6*out,-10*s*out,-8*s*out),jaw=14,twist=6*s*out,lean=-5*s*out,hands={'L':(-.030,.285,.095,0,-85),'R':(-.030,.262,.110,0,-85)},feet=kick,tail=(74,6,-10,-10,-4),sway=[14*s*out]*5,elbow=(1,.0,.1));return spun(q,up=h)
    jig('dance_kick',4,cossack,3,step=.125)
    def pirouette(b):
        # Three times round on one toe with its arms in, and out they come to stop.
        t=ease(b/3) if b<3 else 1;a=T*2*t;w=0 if .4<b<2.7 else 1;arm=mix((.045,.400,.110,-40),(.185,.455,.040,-60),w)
        q=on(.15*w+.0,0,4*(1-w),0,{'L':arm,'R':arm},{'R':(.030,.110,-.020,30,30)} if not w else None,nod=-12,jaw=12 if w else 4,wag=0,tip=0,tail=(50,-20,-20,0,10));return spun(q,y=math.degrees(a),up=.012*(1-w))
    r.clip('dance_spin',4*BEAT,[(round(i*3,2),pirouette(i*.25)) for i in range(13)]+[(39,pirouette(3.3)),(43,on(.6,nod=-6,hands={'L':(.185,.455,.040,-60),'R':(.185,.455,.040,-60)},jaw=16)),(47.99,spun(on(.15,hands={'L':(.185,.455,.040,-60),'R':(.185,.455,.040,-60)},nod=-12,jaw=12),y=720))],beats=4,how=3)
    ball={q:(.050,.330,.110,30) for q,_ in S}
    def flip(back=True):
        k=1 if back else -1;arms=lambda y,z:{q:(.090,y,z,-120) for q,_ in S}
        tuck=r.pose(move=(0,.010,.060),hips=-60,spine=26,chest=26,neck=28,head=(26,0,0),hands={q:(.060,.200,.120,20) for q,_ in S},feet={q:(.055,.140,.080,20) for q,_ in S},tail=(60,20,20,20,20),jaw=10)
        a=[(0,on(.2,hands=arms(.62,.05),nod=-14,jaw=16)),(6,on(.95,bow=22,hands={q:(.100,.260,-.080,60) for q,_ in S},nod=4)),(10,spun(on(0,hands=arms(.66,.03),nod=-20,jaw=20),x=-6*k,up=.05))]
        for f,ang,up in ((13,60,.24),(16,150,.34),(19,250,.32),(22,330,.19)):a.append((f,spun(tuck,x=-ang*k,up=up,about=.24)))
        a+=[(24,spun(on(1.0,bow=18,hands={q:(.170,.400,.080,-20) for q,_ in S},nod=-6,jaw=14),x=-360*k)),(30,spun(on(.1,hands=arms(.64,.05),nod=-18,jaw=22),x=-360*k)),(36,spun(on(.5,hands=arms(.60,.06),nod=-12,tip=9,jaw=22),x=-360*k)),(42,spun(on(.1,hands=arms(.64,.05),nod=-16,tip=-9,jaw=20),x=-360*k)),(47.99,spun(on(.2,hands=arms(.62,.05),nod=-14,jaw=16),x=-360*k))]
        return a
    r.clip('dance_flip',4*BEAT,flip(),beats=4,how=3)
    def cartwheel():
        star=lambda h=0:r.pose(move=(0,.0,.090),hips=-74,spine=0,chest=2,neck=28,head=(38,0,0),jaw=18,hands={q:(.140,.600,.030,-160) for q,_ in S},feet={q:(.150,.050,-.030,10,30) for q,_ in S},tail=(60,-10,-10,0,10),elbow=OUT)
        a=[(0,on(.3,hands={'L':(.09,.64,.04,-150),'R':(.09,.64,.04,-150)},nod=-12,jaw=14)),(6,spun(star(),z=-14,up=.02))]
        for f,ang,up in ((9,70,.05),(12,130,.075),(15,190,.085),(18,250,.075),(21,310,.05)):a.append((f,spun(star(),z=-ang,up=up,about=.30)))
        a+=[(24,spun(on(.8,hands={q:(.170,.420,.060,-30) for q,_ in S},nod=-8,jaw=16),z=-360)),(30,spun(on(.1,hands={q:(.10,.64,.05,-150) for q,_ in S},nod=-16,jaw=20),z=-360)),(36,spun(on(.6,nod=0,jaw=12,hands={q:HIP for q,_ in S}),z=-360)),(47.99,spun(on(.3,hands={q:(.09,.64,.04,-150) for q,_ in S},nod=-12,jaw=14),z=-360))];return a
    r.clip('dance_cartwheel',4*BEAT,cartwheel(),beats=4,how=3,goes=1.25)
    def handstand(b):
        # On its hands, with its feet doing the dancing.
        s=cos(b,1);c=sin(b,1);d=drop(b);l=cos(b,2)
        p=r.pose(move=(0,.0,.090),hips=-74,spine=-4,chest=-6,neck=34,head=(58,16*l,0),jaw=14,lean=4*l,hands={'L':(.075,.690+.018*max(0,l),.050,-178),'R':(.075,.690+.018*max(0,-l),.050,-178)},feet={'L':(.070+.030*c,.075+.045*(1+s)/2,-.045+.120*s,20),'R':(.070-.030*c,.075+.045*(1-s)/2,-.045-.120*s,20)},tail=(20,20*s,20*c,10,10),sway=[18*c]*5,elbow=(1,0,-.3));return spun(p,z=180,about=.352,up=-.004-.012*d)
    jig('dance_handstand',4,handstand,3)
    def worm(b):
        # Flat out, and a wave goes down it from nose to tail.
        a=lambda lag:math.sin((b/2-lag)*T);y=.018+.030*max(0,a(.30));h=lambda s:{'L':(.085,.034+.0*s,.190,10),'R':(.085,.034,.190,10)}
        return r.pose(move=(0,-.150+.040*(1+a(.25))/2,0),hips=-14*a(.38),spine=20*a(.16),chest=22*a(.04),neck=10+10*a(0),head=(-26-16*a(-.06),0,0),jaw=12,hands=h(0),feet={q:(.072,.040+.075*max(0,a(.52)),-.290,60+40*max(0,a(.52))) for q,_ in S},tail=(10*a(.55),14*a(.62),16*a(.7),16*a(.78),14*a(.86)),sway=(0,)*5)
    jig('dance_worm',4,worm,3)
    def branch(b):
        # Hanging off something by its hands, and what is left of it is dancing.
        s=snap(cos(b,2),1.2);c=cos(b,1);return r.pose(move=(.020*s,.050+.012*drop(b),.085),hips=-80,spine=0,chest=-2,neck=26,head=(28+6*c,20*s,14*s),jaw=16,lean=16*s,twist=-6*s,hands={q:(.048,.725,.050,-90) for q,_ in S},feet={'L':(.075+.045*max(0,s),.060+.075*(1+c)/2,.020+.06*c,30),'R':(.075+.045*max(0,-s),.060+.075*(1-c)/2,.020-.06*c,30)},tail=(66,-8,-10,-6,-2),sway=[26*sin(b,2,-.12)]*5)
    jig('dance_branch',4,branch,3,hangs=1)

    # ---------------------------------------------------------------- Two of them
    def jive(k):
        # Holding hands, in and out, and never mind their feet.
        def f(b):
            s=snap(cos(b,2),1.3);d=drop(b);i=.026*cos(b,2);a={'L':(.085+.012*s,.360+.045*sin(b,2)*k,.205+i,-30),'R':(.085-.012*s,.360-.045*sin(b,2)*k,.205+i,-30)};u=(b%1);l=math.sin(math.pi*u);first=(int(b)%2==0)==(k>0)
            return on(.2+.55*d,.022*s*k,-7*s*k,-7*s*k,a,{'L':(.065,.038+.050*l*first,-.045+.05*l*first,26*l*first,16),'R':(.065,.038+.050*l*(not first),-.045+.05*l*(not first),26*l*(not first),16)},nod=-8+6*d,tip=11*s*k,wag=26*sin(b,2,-.1)*k,jaw=15)
        return f
    jig('dance_jive',4,jive(1),2,**{'with':'dance_jive_b','apart':.40});jig('dance_jive_b',4,jive(-1),2)
    def waltz(k):
        # Close, one paw out to the side in the other's, and one two three, one two three.
        def f(b):
            u=b/2*k;s=cos(b,4);rise=.5-.5*cos(b,2);step_=lambda p:max(0,sin(b,2,p))
            out=(.175,.420+.012*s,.105,-60) ;back=(.050,.330 if k>0 else .425,.180,-10,-50)
            a={'L':out,'R':back} if k>0 else {'R':out,'L':back}
            return on(.35-.3*rise,.022*s*k,-6*s*k,3*s*k,a,{'L':(.055,.038+.026*step_(0),-.045+.03*s*k,16*step_(0),14),'R':(.055,.038+.026*step_(.5),-.045-.03*s*k,16*step_(.5),14)},nod=-6,tip=(10 if k>0 else -13)+5*s*k,look=-14*k,wag=12*sin(b,4)*k,jaw=3,tail=(54,-8,-20,-14,-2))
        return f
    jig('dance_waltz',4,waltz(1),1,shut=[[0,47]],**{'with':'dance_waltz_b','apart':.235});jig('dance_waltz_b',4,waltz(-1),1,shut=[[0,47]])

    # ---------------------------------------------------------------- Coming in
    def walk(name,beats,length,lift,body,duty=.56,**extra):
        """On two legs, a step to a beat."""
        keys=[]
        for i in range(beats*4):
            b=i/4;f={}
            for q,o in (('L',0),('R',.5)):
                z,y,u=stride(b/2+o,length,lift,duty);f[q]=(.034,.038+y,-.010+z,u*34-(12 if z>length*.36 else 0),12)
            keys.append((i*3,body(b,f)))
        r.clip(name,beats*BEAT,keys,pace=length/(duty*2*BEAT/24),beats=beats,**extra)
    def swagger(b,f):
        # Chest first, shoulders rolling, and it has all the time in the world.
        s=cos(b,2,-.06);d=drop(b);g=snap(sin(b,8),2.)
        a={'L':(.110,.262+.05*max(0,-s),.050-.110*s,20+20*s),'R':(.110,.262+.05*max(0,s),.050+.110*s,20-20*s)}
        return on(.10+.30*d,.020*s,-9*s,13*s,a,f,nod=-15+5*d,look=-10*s+16*g,tip=9*s,wag=30*sin(b,2),tail=(84,-2,-26,-30,-14),bow=-8,jaw=5,elbow=(1,-.25,-.8))
    walk('strut',8,.245,.050,swagger)
    def stroll(b,f):
        s=cos(b,2,-.06);d=drop(b);return on(.10+.22*d,.012*s,-5*s,7*s,{'L':(.088,.245,.050-.070*s,20),'R':(.088,.245,.050+.070*s,20)},f,nod=-9+3*d,look=14*sin(b,8),tip=4*s,wag=18*sin(b,2),tail=(66,-6,-20,-18,-6))
    walk('stroll',8,.225,.040,stroll)
    def shuffle(b,f):
        # Perhaps nobody will notice.
        s=cos(b,2,-.06);g=snap(sin(b,8),2.5);return on(.45+.10*drop(b),.006*s,-2*s,0,{'L':(.012,.272,.118,-10,-60),'R':(.012,.262,.124,-10,-60)},f,bow=26,nod=2,look=26*g,tip=5*g,wag=6*s,tail=(20,-24,-14,-4,4),jaw=0,elbow=(.5,-1,-.4))
    walk('shuffle',8,.120,.018,shuffle,duty=.66)

    fists={'L':(.100,.215,-.030,30),'R':(.100,.215,-.030,30)}
    def stomp(b,f):
        # Every step of it meant. Arms straight down, chin out, and down comes the foot.
        s=cos(b,2,-.06);d=drop(b,3)
        return on(.06+.62*d,.016*s,-6*s,16*s,{'L':(.104,.222+.03*max(0,-s),.020-.095*s,34),'R':(.104,.222+.03*max(0,s),.020+.095*s,34)},f,bow=20+7*d,nod=-6+15*d,tip=4*s,wag=26*sin(b,2),tail=(30,-26,-6,8,16),jaw=4+9*d,elbow=(1,-.6,-.3))
    walk('stomp',8,.285,.095,stomp,duty=.52)
    # One foot, once, to show that it could.
    lifted={'R':(.060,.150,.010,-10,16)}
    once('stamp',2,[(0,on(.1,hands=fists)),(.5,on(.05,-.020,7,-8,fists,lifted,nod=-14,jaw=10)),(1,on(.55,0,0,6,fists,bow=20,nod=14,jaw=20)),(1.25,on(.3,0,0,4,fists,bow=14,nod=6,jaw=12)),(2,on(.12,hands=fists,bow=8,jaw=4))])
    # Might one have the pleasure. One paw up to her and the other behind its back.
    def offer(b):
        d=drop(b,2);s=sin(b,8);return on(.14+.10*d,-.012+.006*s,3,-8,{'R':(.060,.500+.010*s,.215,-70,20),'L':(-.020,.250,-.085,30)},{'R':(.058,.038,.040,0,8)},bow=10,nod=-34,tip=8*s,wag=12*sin(b,4),jaw=4,tail=(70,-6,-22,-20,-8))
    jig('offer',8,offer,1)

    # Here it is, then. Turns to face them, and there it stands.
    hipped=lambda k,arm,**e:on(.12,.034*k,-11*k,6*k,{('R' if k>0 else 'L'):HIP,('L' if k>0 else 'R'):arm},{('L' if k>0 else 'R'):(.090,.038,-.020,0,34)},**{**dict(tip=11*k,wag=22*k,tail=(80,-4,-24,-26,-12)),**e})
    high=(.120,.640,.060,-150)
    once('ta_da',4,[(0,on(.2)),(.5,on(.85,bow=14,hands={q:(.030,.250,.110,0,-40) for q,_ in S})),(1,on(0,hands={q:high for q,_ in S},nod=-18,jaw=24,wag=0,tail=(84,-4,-24,-26,-12))),(1.5,on(.3,hands={q:(.150,.590,.080,-130) for q,_ in S},nod=-12,jaw=22)),(2,hipped(1,(.150,.590,.070,-140),nod=-14,look=-14,jaw=18)),(3,hipped(1,(.165,.575,.080,-140),nod=-12,look=-18,jaw=16)),(4,hipped(1,(.160,.590,.070,-140),nod=-14,look=-14,jaw=18))])
    def pleased(b):
        k=1 if (b%8)<4 else -1;w=ease(min(1,(b%4)*1.6));t=k*(2*w-1);d=drop(b)
        return on(.12+.2*d,.032*t,-10*t,6*t,{'L':HIP,'R':HIP},nod=-13+3*d,look=22*t,tip=-9*t,wag=22*sin(b,4),tail=(80,-4,-24,-26,-12),jaw=6)
    jig('pose',8,pleased,1)
    dust=lambda y:on(.12,-.030,10,-4,{'L':HIP,'R':(-.030,y,.075,-30,-80)},nod=0,look=26,tip=10,wag=-14,tail=(80,-4,-24,-26,-12),jaw=0,elbow=(1,-.3,.2))
    nails=lambda x,z:on(.12,-.030,10,-6,{'L':HIP,'R':(.060+x,.440,.165+z,-120)},nod=6,look=-18,tip=8,wag=10,tail=(80,-4,-24,-26,-12))
    # A speck of dust, a look at its nails, and is anybody going to say anything?
    r.clip('preen',16*BEAT,[(0,dust(.470)),(6,dust(.440)),(12,dust(.470)),(18,dust(.440)),(26,on(.12,.03,-10,6,{q:HIP for q,_ in S},nod=-18,look=-26,tip=-6)),(54,on(.12,.03,-10,6,{q:HIP for q,_ in S},nod=-18,look=-30,tip=-8)),(66,nails(0,0)),(84,nails(.012,.01)),(96,nails(-.02,-.03)),(104,nails(-.026,-.05)),(110,nails(-.02,-.03)),(116,nails(-.026,-.05)),(130,on(.12,-.03,10,-6,{q:HIP for q,_ in S},nod=-18,look=30,tip=8,jaw=4)),(168,on(.12,-.03,10,-6,{q:HIP for q,_ in S},nod=-16,look=20,tip=8))],beats=16,how=1)
    # Up on its toes for something that has been thrown to it, and in to its chest. on is when it has it.
    def reach(y,z,w):return {q:(w,y,z,-150,-30) for q,_ in S}
    once('catch_it',1.75,[(0,on(.5,hands=reach(.430,.110,.090),nod=-20,jaw=8)),(.45,on(0,hands=reach(.640,.075,.085),nod=-30,jaw=18,wag=12)),(.75,on(0,hands=reach(.665,.070,.016),nod=-26,jaw=22,wag=-8)),(1.2,on(.7,hands=reach(.400,.120,.014),nod=4,jaw=6)),(1.75,on(.3,hands=reach(.340,.120,.014),nod=6))],on=9)
    once('bow',4,[(0,on(.1)),(.75,on(.1,hands={'L':(.150,.500,.080,-90),'R':(.150,.420,.060,-60)},nod=-10)),(1.5,on(.5,bow=62,nod=30,hands={'L':(-.020,.260,.110,0,-80),'R':(.170,.330,-.080,40)},feet={'R':(.055,.038,-.120,24,14)},wag=10)),(2.75,on(.5,bow=64,nod=30,hands={'L':(-.020,.260,.110,0,-80),'R':(.170,.340,-.080,40)},feet={'R':(.055,.038,-.120,24,14)},wag=-10)),(4,on(.1,nod=-8))])
    # Up on its tiptoes with everything in the air.
    def cheer(b):
        h=hop(b,.055);d=drop(b);s=cos(b,2);return spun(on(.7*d,0,3*s,0,{'L':(.110+.02*s,.640,.050,-160),'R':(.110-.02*s,.640,.050,-160)},{q:(.070,.038,-.050,h*600,18) for q,_ in S},nod=-20+12*d,look=10*s,tip=8*s,wag=24*s,jaw=24),up=h)
    jig('cheer',4,cheer,3)
    def clap_(b):
        w=abs((b%1)-.5)*2;o=1-ease(w);return on(.12+.16*drop(b),0,0,0,{q:(.010+.050*o,.385,.150,-10,-58+30*o) for q,_ in S},nod=-4+3*drop(b),look=5*sin(b,8),tip=5*sin(b,8),wag=8*sin(b,8),jaw=3)
    jig('applaud',8,clap_,1)

    # ---------------------------------------------------------------- Watching, from up on something. Its seat is the ground.
    seat=dict(move=(0,-.176,.045),hips=-66,spine=8,chest=12,neck=24,tail=(20,-30,-20,-6,6))
    def perch(hands,b=0,x=0,y=0,z=0,kick=1.,jaw=0,**e):
        """Sitting on an edge with its legs over it."""
        l=lambda p:{'z':.125+.050*kick*sin(b,2,p)};return r.pose(**{**seat,**e},head=(26+x,y,z),jaw=jaw,hands=hands,feet={'L':(.050,-.055+.02*abs(sin(b,2)),l(0)['z'],10),'R':(.050,-.055+.02*abs(sin(b,2)),l(.5)['z'],10)},sway=[14*sin(b,4)]*5)
    chin={q:(.020,.262,.112,-80) for q,_ in S};lap={q:(.026,.150,.120,10,-40) for q,_ in S};edge={q:(.105,.045,.055,10) for q,_ in S};heart={q:(.010,.240,.105,-50,-50) for q,_ in S}
    jig('pine',16,lambda b:perch(chin,b,x=2*sin(b,4)-3*(8<b<10),y=10*sin(b,16),z=13*snap(sin(b,16),2),kick=.8),1,step=.5,shut=[[90,112]])
    jig('perch',8,lambda b:perch(edge,b,x=4*drop(b),y=18*sin(b,8),z=7*sin(b,4),kick=1.1,jaw=4,lean=3*sin(b,4)),1)
    jig('adore',8,lambda b:perch(heart,b,x=-6+2*drop(b),z=12*snap(sin(b,4),1.4),y=5*sin(b,4),kick=1.,jaw=9,lean=5*sin(b,4)),2,shut=[[10,40],[58,88]])
    jig('perch_wild',4,lambda b:perch({'L':(.100+.05*cos(b,2),.500,.050,-150),'R':(.100-.05*cos(b,2),.500,.050,-150)},b*2,x=-10+8*drop(b),z=12*cos(b,2),kick=1.3,jaw=20,lean=7*cos(b,2)),3)
    # Down comes a paw to be taken.
    jig('perch_reach',8,lambda b:perch({'L':(.105,.045,.020,10),'R':(.085,.120-.012*drop(b),.295,60)},b,x=22,z=8*snap(sin(b,8),1.5),kick=.6,jaw=6,spine=20,chest=24),1)
    # The back of a paw to its brow. It is all too much.
    f0=perch(lap,0);f1=lambda b:perch({'L':(.105,.045,-.010,10),'R':(.020,.395,.090,-60,-70)},b,x=-26,z=-12,y=-10,jaw=6,chest=2,spine=0,kick=.3)
    once('swoon',8,[(0,f0),(1,f1(0)),(3,f1(1)),(5,f1(0)),(6.5,perch(heart,0,x=2,z=6)),(8,f0)])

    # ---------------------------------------------------------------- Losing
    fold={'L':(-.030,.375,.085,0,-85),'R':(-.030,.350,.100,0,-85)}
    def sulk(b):
        return on(.10,-.026,8,0,fold,{'L':(.085,.038,-.010,34*(1-drop(b)),30)},nod=2,look=-34+3*sin(b,8),tip=-7,wag=12*sin(b,2),bow=4,tail=(30,-20,-10,0,14),elbow=(1,-.1,.2))
    jig('sulk',8,sulk,1)
    def giving_in(b):
        # It is not enjoying this. It is only that its foot is.
        k=min(1,b/6);s=snap(cos(b,2),1.2);return on(.10+.30*k*drop(b),-.026*(1-k)+.018*s*k,8*(1-k)-6*s*k,0,fold,{'L':(.085,.038,-.010,34*(1-drop(b)),30)},nod=2+9*k*drop(b),look=-34*(1-k),tip=-7*(1-k)+9*s*k,wag=12*sin(b,2)*(1+k),bow=4,tail=(30+30*k,-20+10*k,-10,0,14),jaw=6*k,elbow=(1,-.1,.2))
    r.clip('give_in',8*BEAT+1,[(i*3,giving_in(i/4)) for i in range(32)]+[(96,giving_in(7.99))],loop=False,beats=8)
    aghast={q:(.052,.500,.098,-80) for q,_ in S}
    once('gasp',4,[(0,on(.1)),(.4,on(0,hands=aghast,nod=-20,jaw=34,wag=0,tail=(86,-20,-20,-10,6))),(1.5,on(.25,hands=aghast,nod=-10,jaw=30,tip=8)),(3,on(.3,hands=aghast,nod=-8,jaw=26,tip=-8)),(4,on(.3,hands=aghast,nod=-8,jaw=22))])
    # Off comes the hat, down it goes, and on it goes both feet. "off" is when it leaves its head and "down" when it lands.
    grip={q:(.060,.655,.030,-170) for q,_ in S};thrown={q:(.090,.170,.150,30) for q,_ in S}
    once('hat_down',10,[(0,on(.1,hands=fold)),(1,on(.1,hands=grip,nod=-6,jaw=6,elbow=OUT)),(2,on(0,hands={q:(.070,.680,.050,-160) for q,_ in S},nod=-18,jaw=30)),(2.5,on(.6,bow=40,hands=thrown,jaw=34,nod=10)),(3,on(.4,bow=26,hands=thrown,nod=16,jaw=16))]
        +[(4+i*.5,spun(on(.55*(i%2==0),hands={'L':(.120,.330,-.010,40),'R':(.120,.330,-.010,40)},bow=12,nod=14,jaw=24,feet={q:(.050,.038,.010,0,10) for q,_ in S}),up=.075*(i%2))) for i in range(5)]
        +[(7,on(.25,bow=10,hands={q:HIP for q,_ in S},nod=10,jaw=10)),(8,on(.3,bow=22,hands={q:HOLD for q,_ in S},nod=16)),(10,on(.10,-.026,8,0,fold,nod=2,look=-34,tip=-7,bow=4,elbow=(1,-.1,.2)))],off=2*BEAT,down=round(2.6*BEAT))
    # ---------------------------------------------------------------- Somebody has to do it
    def drum(b):
        def hit(p,ps):
            q=min(abs((p-x+2)%4-2) for x in ps);return 1-ease(min(1,q*3.2))
        l=hit(b,(0,.75,2,2.5,3.5));h=hit(b,(.5,1.5,2.25,3,3.75));s=sin(b,4);d=drop(b)
        return r.pose(move=(0,-.176-.006*d,.045),hips=-66,spine=10,chest=14+3*d,neck=24,head=(20+9*d,14*s,9*s),jaw=11,lean=3*s,twist=4*(h-l),hands={'L':(.066,.262-.050*l,.150,10+20*l),'R':(.066,.262-.050*h,.150,10+20*h)},feet={'L':(.105,.038,.085,24*(1-d),26),'R':(.105,.038,.085,0,26)},tail=(66,2,-2,-4,-6),sway=[16*s]*5)
    jig('dance_drum',4,drum,2,step=.125,shut=[[24,40]])
    def shaker_(b):
        a=cos(b,.5);s=snap(cos(b,2),1.2);d=drop(b)
        return on(.15+.45*d,.024*s,-8*s,5*s,{'L':(.090,.470+.045*a,.110,-60),'R':(.090,.470-.045*a,.110,-60)},nod=-8+6*d,tip=11*s,look=8*s,wag=20*sin(b,2),jaw=12)
    jig('dance_shaker',4,shaker_,2,step=.125,shut=[[0,14]])
