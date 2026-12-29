"""The maintenance man: carrying the toolbox about, tinkering with machinery, and the staff room TV.

activity_repair is a scene with no object of its own. The game stands somebody FACE metres in front
of whatever needs looking at, so one set of motions does for a boiler, a pump, a buggy or anything
else. Names ending _low are done kneeling at something knee high, _floor at a drain or a grate, and
the rest standing up. The toolbox sits open on their right throughout.
Run after pastime_scenes.py. seats() there has the motions for watching the television sitting down.
"""
import copy
import json
import math
from pose_kit import ROOT,mirror,mul,plus,write
from pastime_motion import HIPS,P,STAND,at,clip,gone,prop,right
from pastime_scenes import OBJ,Scene,kneel,solid

FACE=.51                                           # from their toes to the front of the machine
HANDLE=.285                                        # up from the bottom of the box
CASE=dict(R=[0,HANDLE,0,0,90,0],L=[0,HANDLE,0,0,90,0])
SIDE=(-.31,.50,.02)                                # where it hangs when carried
FLOOR=(-.47,.0,.22)                                # and where it goes down
def case(rows,state='Default'):return prop('tool_case',rows,state=state,**CASE)
def hung(f,r=1):return at(f,*SIDE,0,90,0,r,0)
def down(f,r=0,dy=0):return at(f,FLOOR[0],FLOOR[1]+dy,FLOOR[2],0,90,0,r,0)

# ------------------------------------------------------------------ on the move
LOADED=P({'R':(SIDE[0],SIDE[1]+HANDLE+.06,SIDE[2])},tilt=-5,sway=.02,head=(2,0,3))
def reach_down(k):
    """k is 0 upright with the box in hand and 1 with it on the floor."""
    return P({'R':(SIDE[0]+(FLOOR[0]-SIDE[0])*k,SIDE[1]+HANDLE+.06-(SIDE[1]-.02)*k,SIDE[2]+(FLOOR[2]-SIDE[2])*k),'L':(.20,.92-.34*k,.04+.12*k)},
        crouch=.47*k,spine=40*k,tilt=-5+27*k,sway=.02-.07*k,fwd=-.09*k,head=(2+8*k,-24*k,3-3*k),feet={'R':(-.105,0,-.05*k),'L':(.10,0,.05*k)})
def carrying():
    d=json.loads((ROOT/'animations/default/prop/carry_black_bag.caj').read_text())
    t=mirror(d['tracks']);n=d['frames']
    # Start half way through a step, so that standing still is not a stride.
    for j,rows in t.items():
        rows=[r for r in rows if r[0]<n]
        t[j]=sorted([[(r[0]+n-8)%n,*r[1:]] for r in rows])
    for r in t['spine']:r[3]=round(r[3]-5,3)
    for r in t['head']:r[3]=round(r[3]+4,3)
    d.update(name='Walk with toolbox',tracks=t)
    d['props']=[case([at(f,SIDE[0],SIDE[1]+.012*math.sin(f*math.tau/12),SIDE[2]+.018*math.sin(f*math.tau/24),0,90,0,1,0) for f in range(0,24,4)]+[at(24,SIDE[0],SIDE[1],SIDE[2],0,90,0,1,0)])]
    d['props'][0]['keys']=[k for k in d['props'][0]['keys'] if k[0]<24]
    (ROOT/'animations/default/prop/carry_tool_case.caj').write_text(json.dumps(d)+'\n')
    clip('hold_tool_case','Stand with toolbox',96,[(0,LOADED),(40,P({'R':(SIDE[0],SIDE[1]+HANDLE+.06,SIDE[2])},tilt=-6,sway=.025,head=(0,14,3))),(95,LOADED)],[case([hung(0)])],loop=True)
    clip('put_down_tool_case','Put the toolbox down',60,[(0,LOADED),(14,reach_down(.5)),(26,reach_down(1)),(34,reach_down(1)),(46,P({'R':(-.24,.74,.10)},spine=12,crouch=.06,head=(8,-10,0)))],
        [case([hung(0),at(14,(SIDE[0]+FLOOR[0])/2,.27,(SIDE[2]+FLOOR[2])/2,0,90,0,1,0),down(26,1),down(32,1),down(40,0)])])
    clip('pick_up_tool_case','Pick up the toolbox',60,[(0,STAND),(14,P({'R':(-.36,.62,.18)},spine=20,crouch=.14,head=(12,-20,0))),(24,reach_down(1)),(30,reach_down(1)),(44,reach_down(.45)),(59,LOADED)],
        [case([down(0),down(18),down(24,1),down(30,1),at(44,(SIDE[0]*.55+FLOOR[0]*.45),.28,(SIDE[2]*.55+FLOOR[2]*.45),0,90,0,1,0),hung(59)])])


# ------------------------------------------------------------------ tools that meet the work
def frame(x,y,z):
    """Where a tool's own X, Y and Z point, as a turn."""
    return solid([[x[i],y[i],z[i]] for i in range(3)])
def cross(a,b):return [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
def spin(f,target,turn,r=1):
    """A spanner on a nut that faces them. turn is how far round the handle is: 0 points to their right."""
    a=math.radians(turn);z=[-math.cos(a),-math.sin(a),0];y=[0,0,-1]
    return at(f,*plus(target,[v*.125 for v in z]),*frame(cross(y,z),y,z),r,0)
def drive(f,target,turn,r=1,back=0):
    """A screwdriver, straight in."""
    a=math.radians(turn);z=[0,0,-1];x=[-math.cos(a),math.sin(a),0]
    return at(f,target[0],target[1],target[2]-.215-back,*frame(x,cross(z,x),z),r,0)
def strike(f,target,back,r=1):
    """A hammer from the right. back is how far off the work the head is, in degrees."""
    a=math.radians(back);x=[-math.sin(a),0,math.cos(a)];y=[0,1,0];z=cross(x,y)
    head=[.066*x[i]-.306*z[i]+.016*y[i] for i in range(3)];face=plus(target,[0,0,-.0])
    # The hand stays put and the head comes round.
    still=[-(.055*v) for v in (0,0,0)]
    a0=[.306-.055,0,0];grip=[face[0]-a0[0],face[1]-.016,face[2]-.066]
    return at(f,*[grip[i]+.055*z[i] for i in range(3)],*frame(x,y,z),r,0)
def cloth(f,x,y,z,r=1):return at(f,x,y,z-.02,90,0,0,r,0)
GRIP={'adjustable_spanner':[0,.018,-.045,0,90,-90],'screwdriver':[0,.0168,-.055,0,180,-90],'claw_hammer':[0,.016,-.055,0,90,-90],'service_cloth':[-.035,.025,0,75,0,0]}

BOX=(FLOOR[0]+.02,.25,FLOOR[2]-.02)                # a hand in the toolbox

class Repair(Scene):
    """Adds the toolbox to everything, open on the floor unless it says otherwise."""
    def act(self,key,label,a,b,frames,keys,props=None,box=None,**extra):
        last=frames-1
        box=box or [case([down(0)],'Open')]
        super().act(key,label,a,b,frames,keys,box+(props or []),**extra)

def dip(k=1,**o):
    """Kneeling, with a hand in the toolbox."""
    o={'low':.35,'spine':22,'tilt':16*k,'head':(22,-44*k,0),'sway':-.05*k,**o}
    return kneel({'R':plus(BOX,[0,.05,0]),'L':(.16,.52,.20)},**o)
def stoop():
    """The same, but standing up."""
    return P({'R':plus(BOX,[0,.05,0]),'L':(.18,.62,.18)},crouch=.36,spine=46,tilt=10,fwd=-.12,sway=-.05,head=(4,-34,0),feet={'R':(-.11,.0,-.10),'L':(.12,0,.10)})

def repair():
    calm=kneel({'L':(.17,.44,.22),'R':(-.17,.44,.22)},spine=8,low=.75,head=(8,0,0))
    up=P(arms={'L':(6,4,-12),'R':(6,4,-12)},head=(8,0,0),feet={'L':(.12,0,.03),'R':(-.11,0,-.03)})
    s=Repair('activity_repair','Tinkering',{'standing':LOADED,'kneeling':calm,'upright':up},space={'radius':.45},face=FACE)
    N=s.d['nodes'];N['standing']['props']={'guest':[case([hung(0)])]}
    s.alive('kneeling',[(36,kneel({'L':(.17,.44,.22),'R':(-.17,.44,.22)},spine=9,low=.75,head=(2,14,4))),(80,kneel({'L':(.17,.44,.22),'R':(-.17,.44,.22)},spine=7,low=.75,head=(10,-12,-3)))],120)
    s.alive('upright',[(40,P(arms={'L':(6,4,-12),'R':(6,4,-12)},head=(-4,12,4),feet={'L':(.12,0,.03),'R':(-.11,0,-.03)},spine=-2)),(86,P(arms={'L':(6,4,-12),'R':(6,4,-12)},head=(12,-10,-3),feet={'L':(.12,0,.03),'R':(-.11,0,-.03)}))],120)
    for n in ('kneeling','upright'):N[n]['props']={'guest':[case([down(0)],'Open')]}
    # Down goes the box, down go the knees, up goes the lid.
    half=P({'L':(.16,.60,.14),'R':(-.20,.60,.14)},crouch=.30,spine=34,fwd=-.05,feet={'R':(-.095,.05,-.28)},toes={'R':50})
    lid=lambda y,x:kneel({'R':(x,y,FLOOR[2]-.02),'L':(x+.06,y,FLOOR[2]+.14)},spine=24,twist=-40,tilt=8,low=.35,head=(18,-26,0),sway=-.04)
    s.act('set_down','Put down the toolbox and open it','standing','kneeling',118,[(14,reach_down(.5)),(26,reach_down(1)),(34,reach_down(1)),(48,half),(62,kneel({'L':(.17,.40,.26),'R':(-.17,.40,.26)},spine=18,low=.3)),(76,lid(.24,FLOOR[0]+.16)),(84,lid(.32,FLOOR[0]+.12)),(94,lid(.50,FLOOR[0]-.02)),(104,lid(.44,FLOOR[0]+.06))],
        box=[case([hung(0),at(14,(SIDE[0]+FLOOR[0])/2,.27,(SIDE[2]+FLOOR[2])/2,0,90,0,1,0),down(26,1),down(32,1),down(40,0),down(83),gone(84)]),case([gone(0),gone(83),down(84),down(117)],'Open')])
    s.act('pack_up','Shut the toolbox and pick it up','kneeling','standing',118,[(12,lid(.46,FLOOR[0]+.02)),(22,lid(.50,FLOOR[0]-.02)),(33,lid(.32,FLOOR[0]+.12)),(42,lid(.24,FLOOR[0]+.16)),(56,kneel({'L':(.17,.40,.26),'R':(-.17,.40,.26)},spine=18,low=.3)),(70,half),(84,reach_down(1)),(91,reach_down(1)),(104,reach_down(.45))],
        box=[case([down(0),down(32),gone(33),gone(117)],'Open'),case([gone(0),gone(32),down(33),down(76),down(84,1),down(91,1),at(104,SIDE[0]*.55+FLOOR[0]*.45,.28,SIDE[2]*.55+FLOOR[2]*.45,0,90,0,1,0),hung(117)])])
    rise=P({'L':(.18,.70,.16),'R':(-.18,.70,.16)},crouch=.26,spine=30,fwd=-.05,feet={'R':(-.095,.05,-.26)},toes={'R':46},head=(4,0,0))
    s.act('get_up','Get up','kneeling','upright',48,[(16,kneel({'L':(.17,.46,.28),'R':(-.17,.46,.28)},spine=24,head=(6,0,0))),(30,rise)])
    s.act('kneel_down','Kneel down','upright','kneeling',48,[(18,rise),(32,kneel({'L':(.17,.46,.28),'R':(-.17,.46,.28)},spine=24,head=(6,0,0)))])

    def tool(key,label,asset,work,hold,node='kneeling',beats=8,step=9,intro=46,span=(9,22),**extra):
        """Take it out of the box, use it for a while, put it back. work(f, i) is the tool on the job."""
        dig=dip() if node=='kneeling' else stoop();n=intro+beats*step;end=n+44
        keys=[(16,dig),(24,dig),(intro-8,hold(0)),(intro,hold(0))]+[(intro+i*step,hold(i)) for i in range(1,beats+1)]+[(n+8,hold(0)),(n+24,dig),(n+31,dig)]
        rows=[gone(0),gone(19),at(20,*BOX,20,40,0,1,0),at(26,BOX[0]+.04,BOX[1]+.16,BOX[2],20,30,0,1,0)]
        rows+=[work(intro-6,0)]+[work(intro+i*step,i) for i in range(beats+1)]+[work(n+6,0),at(n+22,BOX[0]+.04,BOX[1]+.16,BOX[2],20,30,0,1,0),at(n+28,*BOX,20,40,0,1,0),gone(n+29)]
        if node!='kneeling':extra.setdefault('personal_space',{'radius':.45})
        s.act(key,label,node,node,end,keys,[prop(asset,rows,R=GRIP[asset])],loop_start=intro,loop_end=n,repeat_seconds=list(span),**extra)
    # The three heights: where the work is, and how they get to it.
    lowly=lambda t,l=None,**k:(lambda i:kneel({'R':(t[0]-.12,t[1],t[2]-.10),'L':l or (.14,t[1]+.06,t[2]-.09)},**{'spine':22+1.5*(i%2),'low':.25,'head':(18,-4+3*(i%3),4*(-1)**i),**k}))
    LOW=(.0,.42,FACE);GROUND=(.0,.05,FACE-.15);HIGH=(.0,1.14,FACE)
    floorly=lambda i:kneel({'R':(-.12,.14,FACE-.22),'L':(.24,.06,FACE-.20)},spine=46+1.5*(i%2),low=.15,head=(-14,-4,4*(-1)**i),pitch=30)
    tall=lambda i:P({'R':(-.20,1.12,FACE-.18),'L':(.18,1.22,FACE-.10)},spine=9+1.5*(i%2),head=(10,-2+3*(i%3),4*(-1)**i),fwd=.03,feet={'L':(.13,0,.10),'R':(-.12,0,-.08)})
    ratchet=lambda t,lo,hi:(lambda f,i:spin(f,t,lo if i%2==0 else hi))
    tool('spanner_low','Tighten a nut','adjustable_spanner',ratchet(LOW,-4,-52),lowly(LOW))
    tool('spanner_floor','Loosen a nut','adjustable_spanner',lambda f,i:at(f,GROUND[0]-.02-.10*math.cos(math.radians(-10-40*(i%2))),.05,GROUND[2]-.10*math.sin(math.radians(20+40*(i%2))),0,-90+(-20-40*(i%2)),0,1,0),floorly)
    tool('spanner','Tighten a nut','adjustable_spanner',ratchet(HIGH,8,-44),tall,'upright')
    tool('screwdriver_low','Do up a screw','screwdriver',lambda f,i:drive(f,(-.06,.44,FACE),(-46,46)[i%2]),lowly((-.06,.44,FACE-.10)),step=8,beats=10)
    tool('screwdriver','Do up a screw','screwdriver',lambda f,i:drive(f,(-.06,1.16,FACE),(-46,46)[i%2]),lambda i:P({'R':(-.08,1.16,FACE-.30),'L':(.18,1.24,FACE-.10)},spine=7,head=(8,-6,5*(-1)**i),fwd=.03,feet={'L':(.13,0,.10),'R':(-.12,0,-.08)}),'upright',step=8,beats=10)
    tool('hammer_low','A few taps','claw_hammer',lambda f,i:strike(f,(.04,.42,FACE),0 if i%2 else 52),lambda i:kneel({'R':(-.24,.42,FACE-.17),'L':(.18,.50,FACE-.08)},spine=20,low=.25,twist=-6 if i%2==0 else 2,head=(14,0,-4)),step=7,beats=8,span=(5,11))
    tool('hammer','A few taps','claw_hammer',lambda f,i:strike(f,(.04,1.12,FACE),0 if i%2 else 52),lambda i:P({'R':(-.24,1.12,FACE-.18),'L':(.20,1.24,FACE-.08)},spine=8,twist=-7 if i%2==0 else 2,head=(8,0,-4),fwd=.03,feet={'L':(.13,0,.10),'R':(-.12,0,-.08)}),'upright',step=7,beats=8,span=(5,11))
    ring=lambda i:(.10*math.cos(i*math.tau/8),.07*math.sin(i*math.tau/8))
    tool('wipe_low','Give it a wipe','service_cloth',lambda f,i:cloth(f,-.02+ring(i)[0],.46+ring(i)[1],FACE),lambda i:kneel({'R':(-.08+ring(i)[0],.44+ring(i)[1],FACE-.12),'L':(.18,.50,FACE-.10)},spine=22,low=.25,head=(16,0,0)),step=6,beats=8,span=(6,14))
    tool('wipe','Give it a wipe','service_cloth',lambda f,i:cloth(f,-.04+ring(i)[0],1.20+ring(i)[1],FACE),lambda i:P({'R':(-.10+ring(i)[0],1.18+ring(i)[1],FACE-.12),'L':(.20,1.10,FACE-.08)},spine=8,head=(8,0,0),fwd=.02,feet={'L':(.13,0,.10),'R':(-.12,0,-.08)}),'upright',step=6,beats=8,span=(6,14))

    # Things that need no tools.
    s.act('rummage','Look for the right one','kneeling','kneeling',122,[(14,dip(low=.4))]+[(24+i*9,dip(low=.4,head=(26,-40+8*(-1)**i,4*(-1)**i),spine=24+3*(i%2))) for i in range(7)]+[(92,kneel({'R':(-.20,.72,.30),'L':(.17,.44,.22)},spine=8,low=.7,head=(20,-16,0))),(104,kneel({'R':(-.20,.74,.30),'L':(.17,.44,.22)},spine=8,low=.7,head=(8,-10,10)))],loop_start=24,loop_end=78,repeat_seconds=[4,9])
    s.act('peer_in','Have a good look','kneeling','kneeling',150,[(18,kneel({'L':(.20,.46,FACE-.12),'R':(-.18,.34,.30)},spine=34,low=.2,head=(2,0,0))),(44,kneel({'L':(.20,.46,FACE-.12),'R':(-.18,.34,.30)},spine=40,low=.2,tilt=10,head=(-6,8,14))),(76,kneel({'L':(.20,.46,FACE-.12),'R':(-.18,.34,.30)},spine=40,low=.2,tilt=-10,head=(-6,-8,-14))),(104,kneel({'L':(.20,.46,FACE-.12),'R':(-.18,.34,.30)},spine=34,low=.2,head=(4,0,0))),(128,kneel({'L':(.17,.44,.22),'R':(-.17,.44,.22)},spine=4,low=.7,head=(0,0,-10)))])
    s.act('sit_back_and_think','Sit back and think about it','kneeling','kneeling',130,[(18,kneel({'L':(.20,.40,.14)},spine=-2,low=1,head=(4,0,0),arms={'R':(-46,30,-128,52)})),(44,kneel({'L':(.20,.40,.14)},spine=-2,low=1,head=(4,16,8),arms={'R':(-46,30,-124,52)})),(74,kneel({'L':(.20,.40,.14)},spine=-2,low=1,head=(4,-14,-8),arms={'R':(-46,30,-130,52)})),(104,kneel({'L':(.20,.40,.14),'R':(-.20,.40,.14)},spine=2,low=1,head=(14,0,0)))])
    stance={'L':(.13,0,.06),'R':(-.12,0,-.05)}
    def wheel(i):
        a=math.radians(-34+68*(i%2));c=(0,1.14,FACE-.05);r=.12
        return P({'R':(c[0]-r*math.cos(a)-.02,c[1]-r*math.sin(a)-.02,c[2]),'L':(c[0]+r*math.cos(a)+.02,c[1]+r*math.sin(a)-.02,c[2])},spine=8,tilt=-5*(-1)**i,twist=4*(-1)**i,head=(8,0,5*(-1)**i),fwd=.07,feet=stance)
    s.act('turn_valve','Turn the valve','upright','upright',112,[(16,wheel(0))]+[(26+i*10,wheel(i)) for i in range(7)]+[(98,P(HIPS,head=(4,0,0),feet=stance))],loop_start=26,loop_end=86,repeat_seconds=[5,12])
    tap=lambda z:P({'R':(-.05,1.18,FACE-.17-z),'L':(.21,1.0,-.02)},spine=8,head=(4,0,8),fwd=.02,feet=stance)
    s.act('tap_the_gauge','Tap the gauge','upright','upright',124,[(18,P({'L':(.21,1.0,-.02),'R':(-.21,1.0,-.02)},spine=14,head=(-2,0,6),fwd=.04,feet=stance)),(38,tap(.06)),(43,tap(0)),(48,tap(.06)),(53,tap(0)),(58,tap(.06)),(63,tap(0)),(72,tap(.10)),(88,P(HIPS,spine=16,head=(-2,0,-8),fwd=.05,feet=stance)),(106,P(HIPS,spine=-2,head=(6,0,0),feet=stance))])
    s.act('listen','Listen to it','upright','upright',150,[(20,P({'R':(-.22,1.22,FACE-.06),'L':(.24,1.28,FACE-.06)},spine=27,head=(-10,60,0),fwd=.12,feet=stance)),(34,P({'R':(-.22,1.22,FACE-.06),'L':(.24,1.28,FACE-.06)},spine=31,head=(-4,66,4),fwd=.15,feet=stance)),(100,P({'R':(-.22,1.22,FACE-.06),'L':(.24,1.28,FACE-.06)},spine=31,head=(-6,66,-2),fwd=.15,feet=stance)),(122,P(HIPS,spine=0,head=(6,0,8),feet=stance)),(134,P(HIPS,spine=0,head=(12,0,-6),feet=stance))])
    slap=lambda z,y=1.24:P({'R':(-.10,y,FACE-.14-z),'L':(.21,1.0,-.02)},spine=6+8*(z<.05),twist=(12 if z<.05 else -12),head=(4,0,0),fwd=.02,feet=stance)
    s.act('persuade','Give it a thump','upright','upright',108,[(14,slap(.26,1.40)),(20,slap(0)),(30,slap(.26,1.40)),(36,slap(0)),(48,P(HIPS,spine=14,head=(0,40,6),fwd=.05,feet=stance)),(70,P(HIPS,spine=16,head=(0,46,8),fwd=.05,feet=stance)),(90,P(HIPS,spine=-3,head=(-2,0,0),feet=stance))])
    ouch=lambda i:P({'R':(-.26+.05*(-1)**i,1.24,.26),'L':(.18,1.06,.16)},spine=-4,head=(10,-14,0),feet=stance)
    s.act('burn_fingers','Find out it is hot','upright','upright',128,[(16,P({'R':(-.10,1.20,FACE-.15),'L':(.21,1.0,-.02)},spine=8,head=(6,0,0),feet=stance)),(20,P({'R':(-.12,1.20,FACE-.13),'L':(.21,1.0,-.02)},spine=9,head=(6,0,0),feet=stance)),(24,P({'R':(-.30,1.36,.14),'L':(.24,1.20,.16)},spine=-10,head=(-8,0,0),fwd=-.04,feet=stance))]+[(32+i*5,ouch(i)) for i in range(8)]+[(82,P(tips={'R':(-.03,1.56,.17)},spine=2,head=(10,0,0),feet=stance)),(100,P(tips={'R':(-.03,1.56,.17)},spine=2,head=(12,0,4),feet=stance)),(114,P(HIPS,head=(6,0,-8),feet=stance))])
    s.act('scratch_head','Scratch your head','upright','upright',110,[(18,P(tips={'R':(-.08,1.76,-.02,70)},hands={'L':(.21,1.0,-.02)},head=(6,8,6),feet=stance))]+[(26+i*7,P(tips={'R':(-.08+.02*(i%2),1.76,-.02+.02*(i%2),70)},hands={'L':(.21,1.0,-.02)},head=(6,8,6),feet=stance)) for i in range(6)]+[(78,P(HIPS,head=(4,-16,-8),feet=stance)),(94,P(HIPS,head=(4,14,8),feet=stance))])
    fold=dict(arms={'L':(-34,2,-98,62),'R':(-40,2,-104,58)})
    s.act('stand_back','Stand back and nod','upright','upright',130,[(22,P(spine=-6,head=(2,0,8),feet=stance,**fold)),(48,P(spine=-6,head=(2,0,-8),feet=stance,**fold)),(64,P(spine=-5,head=(16,0,0),feet=stance,**fold)),(74,P(spine=-5,head=(0,0,0),feet=stance,**fold)),(84,P(spine=-5,head=(16,0,0),feet=stance,**fold)),(96,P(spine=-5,head=(2,0,0),feet=stance,**fold)),(112,P(HIPS,head=(4,0,0),feet=stance))])
    s.act('wipe_hands','Wipe your hands','kneeling','kneeling',104,[(16,dip()),(24,dip())]+[(38+i*7,kneel({'L':(.05,.72+.03*(i%2),.30),'R':(-.05,.75-.03*(i%2),.30)},spine=6,low=.7,head=(20,6*(-1)**i,0))) for i in range(6)]+[(86,dip()),(92,dip())],
        [prop('service_cloth',[gone(0),gone(19),at(20,*BOX,20,40,0,1,0)]+[at(38+i*7,.0,.73,.36,60,20*(-1)**i,0,1,1) for i in range(6)]+[at(86,*BOX,20,40,0,1,0),gone(89)],R=[-.05,.02,0,60,0,0],L=[.05,.02,0,60,0,0])])
    s.save()


# ------------------------------------------------------------------ the set in the staff room
def telly():
    """The same as the wall television, but the button is on the front."""
    d=json.loads((ROOT/(OBJ+'hotel_tv.caj')).read_text());d['asset']='staff_crt'
    UP=.747                                        # the height of a desk
    d['slots']={'front':{'guest':[0,-UP,.80,180]}}
    y=.86;press=P({'R':(-.10,y+.02,.44),'L':(.14,y-.14,.30)},spine=26,crouch=.07,head=(6,0,4),fwd=-.02);near=P({'R':(-.12,y+.05,.36),'L':(.14,y-.14,.28)},spine=24,crouch=.07,head=(6,0,4),fwd=-.02)
    from pastime_motion import SLOT,tracks
    def poke(a,label,**k):
        rows=tracks(SLOT,[(14,near),(20,press),(24,press),(30,near),(46,P(spine=4,head=(8,0,0)))])
        d['actions'][a]={'label':label,'from':'standing','to':'standing','frames':60,**k,'roles':{'guest':rows}}
    poke('turn_on','Turn on the television',state='Off',result='News')
    for a,b in (('News','Film'),('Film','Weather'),('Weather','Sport'),('Sport','News')):poke('channel_'+a.lower(),'Change channel',state=a,result=b)
    poke('turn_off','Turn off the television',excluded_states=['Off'],result='Off')
    write(OBJ+'staff_crt.caj',d);print('staff_crt',len(d['actions']))


if __name__=='__main__':
    carrying();repair();telly()
