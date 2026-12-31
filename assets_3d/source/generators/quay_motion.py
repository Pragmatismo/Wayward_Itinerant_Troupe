"""What fishermen do all day once the fish are in: mend, sort, coil, mutter at the lobster pots and
stand with one boot on a bollard. Run it for the motions, the behaviours in behaviours/quay_work
and nothing else. Sizes match harbour.py. shop_motion.py has the parts.

Written in the place of whoever is doing it: X is to their left, Y is up and Z is ahead.
"""
import json
from pose_kit import HIP,ROOT,edge,node,pose,stand,write
from shop_motion import FORMAT,HERE,START,act,loop,me,key,thing

FISH=('fresh_fish','Mackerel','Default')
FLAT=(0,90,0)
GRIP=[.0,.03,0,40,90,0]
def held(keys,goods=FISH):return dict(asset=goods[0],variant=goods[1],state=goods[2],grip_R=GRIP,grip_L=[0,.03,0,40,-90,0],keys=[[f,'stage',*[round(n,4) for n in p],*t,r,l] for f,p,t,r,l in keys])


def crouch(R=None,L=None,head=(10,0,0),x=0,s=22,twist=0):
    """Down on one knee, or as good as."""
    return pose([x,.47,-.13],0,feet={'L':(.13,0,.07),'R':(-.12,.02,-.10)},hands={'L':L or (.17,.50,.24),'R':R or (-.15,.52,.21)},spine=s,twist=twist,head=head,toes={'R':28})
DOWN=[(16,me(down=.20,z=-.06,spine=20,head=(14,0,0)))]
def low_loop(label,keys,a,b,frames,seconds,**k):
    """Down, whatever it is, and up again with a hand on a knee."""
    return loop(label,DOWN+keys+[(frames-20,me(L=(.17,.62,.20),down=.22,z=-.07,spine=22,head=(6,0,0)))],a,b,frames,seconds,**k)


def mending():
    """Nets on the rack: in with the needle, pull it through, and a tug to see if it holds."""
    y,z=1.30,.42;hold=(.15,y+.02,z-.03)
    def stitch(f,x=0,dy=0,look=0):
        return [(f,me(R=(-.02+x,y+dy,z),L=(hold[0]+x,hold[1]+dy,hold[2]),spine=8,head=(9-dy*30,look,0),z=.02,x=x*.4)),
                (f+8,me(R=(.05+x,y+.03+dy,z+.02),L=(hold[0]+x,hold[1]+dy,hold[2]),spine=9,head=(11-dy*30,look,3),z=.02,x=x*.4)),
                (f+20,me(R=(-.34+x,y+.10+dy,z-.24),L=(hold[0]+x,hold[1]+dy,hold[2]),spine=5,head=(8-dy*30,look-6,-2),x=x*.4))]
    keys=[(10,me(spine=4,head=(6,8,0)))]
    for i,(x,dy,l) in enumerate(((0,0,4),(.02,.02,4),(-.05,-.10,2),(-.07,-.12,-2),(0,0,4))):keys+=stitch(24+i*30,x,dy,l)
    mend=loop('Mend the net',keys+[(186,me(spine=3,head=(4,0,0)))],24,144,199,[24,70])
    tug=act('See if it holds',109,[(14,me(R=(-.16,1.34,.40),L=(.16,1.34,.40),spine=8,head=(6,0,0),z=.03)),(28,me(R=(-.16,1.30,.26),L=(.16,1.30,.26),spine=-6,head=(2,0,0),z=-.05)),(38,me(R=(-.16,1.34,.38),L=(.16,1.34,.38),spine=6,head=(6,0,0),z=.02)),
        (50,me(R=(-.16,1.28,.22),L=(.16,1.28,.22),spine=-9,head=(0,0,5),z=-.07)),(66,me(R=(-.12,1.10,.16),L=(.12,1.10,.16),spine=2,head=(8,0,-6))),(88,me(R=(-.24,.98,.10),L=(.24,.98,.10),spine=-2,head=(-4,10,0)))])
    hole=act('Find another hole',129,[(16,me(R=(-.10,1.44,.40),spine=4,head=(-4,-8,0),z=.02)),(34,me(R=(-.24,1.24,.40),spine=8,head=(8,-14,0),x=-.04)),(52,me(R=(.10,1.02,.40),spine=16,head=(12,10,0),x=.03,z=.03)),
        (66,me(R=(.12,1.04,.45),spine=17,head=(12,12,0),x=.03,z=.03)),(74,me(R=(.10,1.04,.40),spine=16,head=(12,12,6),x=.03,z=.03)),(92,me(R=(-.22,1.0,.10),L=(.22,1.0,.10),spine=-3,head=(-8,0,-8))),(112,me(spine=0,head=(4,-10,0)))])
    rest={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(2,6,0),spine=1))],96)}
    slots={'left':{'guest':[.95,0,.52,180]},'right':{'guest':[-.95,0,.52,180]},'middle':{'guest':[0,0,.52,180]}}
    write('animations/quay_service/object/net_rack.caj',dict(format=FORMAT,asset='net_rack',roles=['guest'],slots=slots,occupancy='single',start='standing',variants={},nodes=rest,actions={'mend':mend,'tug':tug,'hole':hole}))
    # A heap of it, with the bit that matters pulled out over one knee.
    h=lambda x,yy,zz:(x,yy,zz)
    keys=[(28,crouch(R=h(-.10,.52,.50),L=h(.16,.54,.46),head=(18,0,0)))]
    t=28
    for i in range(5):
        keys+=[(t+10,crouch(R=h(-.02,.55,.47),L=h(.13,.56,.46),head=(22,4,2),x=.01)),(t+20,crouch(R=h(-.36,.72,.30),L=h(.13,.56,.46),head=(16,-4,-2),s=17)),(t+30,crouch(R=h(-.10,.52,.50),L=h(.16,.54,.46),head=(18,0,0)))];t+=30
    sew=low_loop('Mend it on the ground',keys,28,178,206,[22,60])
    keys=[(28,crouch(R=h(-.14,.42,.56),L=h(.14,.42,.56),head=(16,0,0),s=28))]
    t=28
    for i in range(4):
        keys+=[(t+12,crouch(R=h(-.14,.66,.26),L=h(.14,.42,.60),head=(12,-6,0),s=20)),(t+24,crouch(R=h(-.14,.42,.60),L=h(.14,.66,.26),head=(12,6,0),s=20))];t+=24
    keys.append((t+8,crouch(R=h(-.14,.42,.56),L=h(.14,.42,.56),head=(16,0,0),s=28)))
    haul=low_loop('Pull it through',keys,28,t+8,t+36,[10,24])
    write('animations/quay_service/object/fishing_net.caj',dict(format=FORMAT,asset='fishing_net',roles=['guest'],slots={'front':{'guest':[0,0,1.02,180]},'side':{'guest':[-1.12,0,.05,90]}},occupancy='single',start='standing',variants={},nodes=rest,actions={'sew':sew,'haul':haul}))


def sorting():
    """A look at each, a sniff at some, and into one box or the other."""
    y,z=.96,.40
    def round_(f,sniff):
        a=[(f,(-.06,y,z),FLAT,0,0),(f+6,(-.06,y,z),FLAT,1,0),(f+16,(-.10,1.22,.32),(0,40,0),1,0)]
        b=[(f,me(R=(-.06,y+.02,z),spine=20,head=(14,0,0),z=.03)),(f+6,me(R=(-.06,y+.02,z),spine=20,head=(14,0,0),z=.03)),(f+16,me(R=(-.10,1.24,.32),spine=4,head=(10,-4,0)))]
        if sniff:
            a+=[(f+26,(-.03,1.50,.22),(0,20,0),1,0),(f+36,(-.03,1.50,.22),(0,20,0),1,0)];b+=[(f+26,me(R=(-.03,1.50,.20),spine=2,head=(6,0,0))),(f+32,me(R=(-.03,1.50,.20),spine=0,head=(-8,4,4))),(f+38,me(R=(-.08,1.34,.30),spine=0,head=(-6,12,0)))]
            f+=24
        a+=[(f+30,(-.52,.72,.30),(0,90,0),1,0),(f+34,(-.60,.44,.32),(0,90,40),0,0),(f+38,(-.60,.28,.32),(0,90,0),0,0),(f+39,(0,-9,0),(0,0,0),0,0),(f+42,(0,-9,0),(0,0,0),0,0),(f+43,(-.06,y,z),FLAT,0,0)]
        b+=[(f+30,me(R=(-.50,.80,.28),spine=22,twist=-14,head=(12,-30,0),x=-.05,down=.03)),(f+36,me(R=(-.40,.98,.24),spine=8,twist=-8,head=(8,-18,0),x=-.03))]
        return a,b,f+48
    props=[(0,(0,-9,0),(0,0,0),0,0),(19,(0,-9,0),(0,0,0),0,0)];body=[(10,me(spine=8,head=(10,0,0)))];f=22
    for sniff in (False,True,False):
        a,b,f=round_(f,sniff);props+=a;body+=b
    props+=[(f,(-.06,y,z),FLAT,0,0),(f+1,(0,-9,0),(0,0,0),0,0)];body.append((f,me(R=(-.06,y+.02,z),spine=20,head=(14,0,0),z=.03)))
    sort=loop('Sort the fish',body+[(f+16,me(spine=2,head=(2,0,0)))],22,f,f+30,[20,60]);sort['props']={'guest':[held(props)]}
    count=act('Count the boxes',109,[(16,me(R=(-.10,1.16,.46),spine=4,head=(6,-6,0))),(28,me(R=(-.04,1.08,.50),spine=6,head=(8,0,0))),(34,me(R=(-.02,1.14,.46),spine=4,head=(6,2,0))),(46,me(R=(.06,1.06,.50),spine=6,head=(8,8,0))),(52,me(R=(.08,1.14,.46),spine=4,head=(6,8,0))),
        (70,me(arms={'R':(-14,-10,-136,22),'L':(-14,-6,-84,58)},spine=2,head=(-6,-10,5))),(90,me(arms={'R':(-14,-10,-136,22),'L':(-14,-6,-84,58)},spine=1,head=(0,12,-5)))])
    wipe=act('Wipe your hands',97,[(14,me(R=(-.10,.98,.20),L=(.10,.98,.20),spine=6,head=(12,0,0))),(24,me(R=(-.16,.86,.18),L=(.16,.88,.18),spine=5,head=(12,0,0))),(34,me(R=(-.12,.98,.20),L=(.12,.96,.20),spine=6,head=(12,0,0))),(46,me(R=(-.18,.86,.18),L=(.18,.86,.18),spine=4,head=(8,0,0))),(64,me(R=(-.24,1.0,.04),L=(.24,1.0,.04),spine=-4,head=(-6,14,0))),(80,me(spine=0,head=(0,0,0)))])
    rest={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(4,-4,0),spine=2))],96)}
    write('animations/quay_service/object/fish_boxes.caj',dict(format=FORMAT,asset='fish_boxes',roles=['guest'],slots={'front':{'guest':[0,0,.64,180]}},occupancy='single',start='standing',variants={'A long row':{'actions':{'sort':{**sort,'props':{}}}},'Empty':{'actions':{'sort':{**sort,'props':{}}}}},nodes=rest,actions={'sort':sort,'count':count,'wipe':wipe}))


def creels():
    """One hand in the pot. It was only a matter of time."""
    rest={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(6,4,0),spine=2))],96)}
    look=low_loop('Look in the pots',[(30,crouch(L=(.18,.42,.42),R=(-.16,.44,.42),head=(12,0,0),s=28)),(50,crouch(L=(.18,.42,.42),R=(-.16,.44,.42),head=(14,16,8),s=30,x=.03)),(76,crouch(L=(.18,.42,.42),R=(-.16,.44,.42),head=(14,-16,-8),s=30,x=-.03)),(96,crouch(L=(.18,.42,.42),R=(-.16,.44,.42),head=(12,0,0),s=28))],30,96,126,[6,14])
    ouch=act('Reach in',151,DOWN+[(30,crouch(L=(.18,.42,.42),R=(-.10,.40,.40),head=(14,0,0),s=28)),(46,crouch(L=(.18,.42,.42),R=(-.04,.30,.60),head=(6,-14,10),s=32)),(58,crouch(L=(.18,.42,.42),R=(.02,.28,.62),head=(-2,-20,10),s=32)),
        (64,crouch(L=(.16,.60,.30),R=(-.16,.74,.24),head=(-6,0,0),s=6)),(74,me(R=(-.18,1.30,.26),L=(-.06,1.20,.26),down=.04,spine=2,head=(8,-8,0))),(80,me(R=(-.26,1.36,.24),L=(.02,1.18,.24),down=.02,spine=0,head=(6,-10,0))),(86,me(R=(-.16,1.28,.26),L=(0,1.18,.24),spine=1,head=(8,-8,0))),(92,me(R=(-.26,1.36,.24),L=(.04,1.16,.22),spine=0,head=(6,-10,0))),(98,me(R=(-.16,1.28,.26),L=(.06,1.14,.22),spine=1,head=(8,-8,0))),
        (112,me(R=(-.06,1.48,.16),L=(.18,1.0,.18),spine=2,head=(10,-4,0))),(126,me(R=(-.06,1.48,.16),L=(.20,1.0,.10),spine=0,head=(10,10,0))),(138,me(spine=0,head=(6,0,-5)))])
    write('animations/quay_service/object/lobster_pots.caj',dict(format=FORMAT,asset='lobster_pots',roles=['guest'],slots={'front':{'guest':[0,0,.74,180]}},occupancy='single',start='standing',variants={'A pile':{'slots':{'front':{'guest':[.4,0,.78,180]}}}},nodes=rest,actions={'look':look,'reach':ouch}))


def coiling():
    """Over the elbow and round, for as long as there is rope."""
    rest={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(4,0,0),spine=1))],96)}
    keys=[(12,me(spine=18,head=(12,0,0),down=.04,R=(-.12,.62,.42)))];f=26
    first=f
    for i in range(5):
        L=(.16,1.14,.26)
        keys+=[(f,me(L=L,R=(-.10,.92,.34),spine=5,head=(10,6,0))),(f+7,me(L=L,R=(-.34,1.10,.24),spine=2,head=(7,0,0),x=-.02)),(f+14,me(L=(.16,1.17,.27),R=(-.06,1.34,.30),spine=1,head=(5,6,0))),(f+20,me(L=L,R=(.10,1.16,.32),spine=4,head=(9,10,0),x=.02))];f+=26
    keys.append((f,me(L=(.16,1.14,.26),R=(-.10,.92,.34),spine=5,head=(10,6,0))))
    coil=loop('Coil the rope',keys+[(f+16,me(L=(.10,.60,.44),R=(-.10,.60,.44),spine=26,down=.06,head=(12,0,0)))],first,f,f+32,[14,40])
    write('animations/quay_service/object/rope_coil.caj',dict(format=FORMAT,asset='rope_coil',roles=['guest'],slots={'front':{'guest':[0,0,.62,180]}},occupancy='single',start='standing',variants={},nodes=rest,actions={'coil':coil}))
    # One boot on it, and the horizon to look after.
    foot=.44
    def lean(head,x=0,R=None):
        return pose([x,HIP-.03,.02],0,feet={'L':(.10,foot,.34),'R':(-.12,0,-.10)},hands={'L':(.13,foot+.50,.36),'R':R or (-.20,.98,.02)},spine=13,head=head)
    keys=[(12,pose([0,HIP-.02,-.02],0,feet={'L':(.10,foot+.10,.20),'R':(-.12,0,-.08)},hands=None,spine=4,head=(8,0,0))),(24,lean((-8,0,0))),(70,lean((-8,26,0),.01)),(116,lean((-8,-24,0),-.01)),(134,lean((-10,-20,0),-.01,(-.08,1.66,.14))),(170,lean((-10,-12,0),-.01,(-.08,1.66,.14))),(196,lean((-8,0,0)))]
    out=loop('Look at the weather',keys+[(208,pose([0,HIP-.02,-.02],0,feet={'L':(.10,foot+.10,.20),'R':(-.12,0,-.08)},hands=None,spine=2,head=(0,0,0)))],24,196,220,[14,45])
    write('animations/quay_service/object/bollard.caj',dict(format=FORMAT,asset='bollard',roles=['guest'],slots={'front':{'guest':[0,0,-.36,0]}},occupancy='single',start='standing',variants={},nodes=rest,actions={'lookout':out}))


# Going round looking at things that are somebody else's job.
ROUNDS={'quay_rounds':('Do the rounds','quay_crane,lobster_pots,fish_boxes,fishing_net,net_rack,market_stall,buoys,old_anchor,notice_board,fish_line',['peer_in|check_watch|weigh_it_up','point_out|check_watch|admire_view'])}
WORK={'quay_mend':('Mend the nets','net_rack','mend,hole|tug,mend'),'quay_heap':('Go through a net','fishing_net','haul,sew*1-2'),'quay_sort':('Sort the catch','fish_boxes','count|sort,sort,wipe'),
      'quay_pots':('See to the lobster pots','lobster_pots','look,reach|look'),'quay_rope':('Coil a rope','rope_coil','coil'),'quay_look':('Look at the weather','bollard','lookout')}
if __name__=='__main__':
    (ROOT/'animations/quay_service/object').mkdir(parents=True,exist_ok=True);(ROOT/'behaviours/quay_work').mkdir(parents=True,exist_ok=True)
    mending();sorting();creels();coiling()
    for k,(name,model,arg) in WORK.items():
        d={"id":k,"name":name,"need":"quay_work","start":"work","nodes":{"work":{"op":"Use","title":name,"models":model,"arg":arg,"yes":"end","no":"end","x":40,"y":60},"end":{"op":"Finish","title":"Done","x":360,"y":60}}}
        (ROOT/('behaviours/quay_work/%s.beh'%k)).write_text(json.dumps(d,indent=2)+'\n')
    for k,(name,models,acts) in ROUNDS.items():
        n={"find":{"op":"Find","title":"Something to inspect","models":models,"arg":"","yes":"go","no":"end","x":40,"y":60},"go":{"op":"Move","title":"Go over","arg":"","yes":"a0","no":"end","x":350,"y":60}}
        for i,a in enumerate(acts):n['a%d'%i]={"op":"Act","title":("Hm","That will have to go in the book")[i],"arg":a+" look","yes":'a%d'%(i+1) if i+1<len(acts) else 'end',"no":"end","x":660+310*i,"y":60}
        n["end"]={"op":"Finish","title":"Done","x":660+310*len(acts),"y":60}
        (ROOT/('behaviours/quay_work/%s.beh'%k)).write_text(json.dumps({"id":k,"name":name,"need":"quay_work","start":"find","nodes":n},indent=2)+'\n')
