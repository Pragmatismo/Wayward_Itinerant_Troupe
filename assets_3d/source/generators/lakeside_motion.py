"""Two people on a rug, looking at a lake. Sitting down, getting up, and what one of them does while the other is
still choosing a strawberry. What they do together is in romance_motion.py, and together says which of it
there is the food for.

Needs lakeside.py, and pastime_scenes.py for its quiet things.
"""
import math
from pose_kit import HIP,ROOT,edge,node,pose,write
from pastime_motion import at,gone,prop
from pastime_scenes import QUIET
from shop_motion import FORMAT,HERE,START
from farm_motion import STANDING

SEAT=.50                 # how far on to it they sit down
def sat(hands=None,spine=-6,head=(2,0,0),feet=None,sway=0,y=.155,**k):
    """Legs out in front with the ankles crossed, more or less."""
    return pose([sway,y,SEAT],0,hands=hands or {'L':(.16,.34,SEAT+.30),'R':(-.16,.34,SEAT+.30)},feet=feet or {'L':(.05,.05,SEAT+.80),'R':(-.07,.0,SEAT+.70)},toes={'L':-62,'R':-52},spine=spine,head=head,**k)
def rug():
    down_=pose([0,.42,.28],0,feet={'L':(.15,0,.28),'R':(-.15,0,.22)},hands={'L':(.26,.20,.14),'R':(-.26,.20,.14)},spine=34,head=(0,0,0))
    half=pose([0,.16,SEAT-.03],0,feet={'L':(.14,0,SEAT+.44),'R':(-.14,0,SEAT+.42)},hands={'L':(.28,.05,SEAT-.18),'R':(-.28,.05,SEAT-.18)},spine=12,head=(8,0,0))
    step_=pose([0,HIP-.03,.18],0,feet={'L':(.10,0,.32),'R':(-.10,.03,.04)},head=(12,0,0))
    B=sat();N={'standing':STANDING['standing'],'seated':node(HERE,[(0,B),(48,sat(spine=-4,head=(0,8,0))),(96,B)],97)};a={}
    a['sit']=edge(HERE,'Sit down together','standing','seated',78,[(14,step_),(30,down_),(48,half),(64,sat(spine=8))],start=START)
    a['stand']=edge(HERE,'Get up','seated','standing',80,[(14,sat(spine=14)),(32,half),(50,down_),(66,step_)],start=B)
    def go(key,label,frames,keys,props=None,**k):
        q=edge(HERE,label,'seated','seated',frames,keys,start=B)
        if props:q['props']={'guest':props}
        a[key]={**q,**k}
        if 'repeat_seconds' in k:a[key].setdefault('loop_start',0);a[key].setdefault('loop_end',frames-1)
    back=lambda y=0,x=0:sat({'L':(.24,.04,SEAT-.30),'R':(-.24,.04,SEAT-.30)},spine=-24,head=(12+x,y,0))
    go('gaze','Look at the water',190,[(20,back()),(70,back(18,-2)),(120,back(-16,2)),(160,back())],loop_start=20,loop_end=160,repeat_seconds=[8,26])
    reach=sat({'R':(-.06,.16,SEAT+.58),'L':(.16,.34,SEAT+.30)},spine=30,head=(0,-4,0));mouth=sat({'R':(-.03,.66,SEAT+.20),'L':(.16,.34,SEAT+.30)},spine=2,head=(-2,0,0));chew=lambda y:sat({'R':(-.14,.50,SEAT+.28),'L':(.16,.34,SEAT+.30)},spine=-3,head=(2,y,4))
    b=lambda f,x,y,z:at(f,x,y,z,0,0,0,1,0)
    go('strawberry','Have a strawberry',150,[(18,reach),(40,chew(0)),(56,mouth),(66,mouth),(84,chew(16)),(104,chew(-12)),(124,sat(head=(-6,0,6)))],[prop('strawberry',[gone(0),gone(17),b(18,-.05,.13,SEAT+.66),b(40,-.13,.50,SEAT+.36),b(56,-.02,.70,SEAT+.24),b(64,-.01,.71,SEAT+.20),gone(66)],R=[0,-.02,-.07,0,0,0])])
    hold=lambda y=0,x=2:sat({'R':(-.14,.52,SEAT+.28),'L':(.16,.34,SEAT+.30)},spine=-4,head=(x,y,0));sip=sat({'R':(-.05,.60,SEAT+.24),'L':(.16,.34,SEAT+.30)},spine=-8,head=(-10,0,0));g=lambda f,x=-.14,y=.54,z=SEAT+.34:b(f,x,y,z)
    go('champagne','Have some champagne',190,[(18,reach),(40,hold()),(60,hold(18)),(78,sip),(96,sip),(114,hold(-16)),(136,sip),(148,sip),(170,reach)],[prop('champagne_flute',[gone(0),gone(17),g(18,-.05,.13,SEAT+.64),g(40),g(60),[76,'mouth',-.01,-.112,.205,-48,0,0,1,0],[96,'mouth',-.01,-.100,.212,-58,0,0,1,0],g(114),[134,'mouth',-.01,-.112,.205,-50,0,0,1,0],[148,'mouth',-.01,-.100,.212,-60,0,0,1,0],g(169,-.05,.13,SEAT+.64),gone(170)],R=[0,.075,0,0,0,0])])
    a['people_watch']=QUIET['people_watch'];a['hum_a_tune']=QUIET['hum_a_tune']
    write('animations/default/object/picnic_seat_for_two.caj',dict(format=FORMAT,asset='picnic_seat_for_two',roles=['guest'],slots={'left':{'guest':[.31,0,-1.26,0]},'right':{'guest':[-.31,0,-1.26,0]}},occupancy='single',start='standing',variants={},nodes=N,actions=a,together=['chink','feed']))

if __name__=='__main__':
    if 'people_watch' not in QUIET:
        from pastime_scenes import quiet_things
        quiet_things()
    rug()
