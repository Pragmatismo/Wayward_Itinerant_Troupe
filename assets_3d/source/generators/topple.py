"""Going over. Flat on the front and up again, with somebody's paws over your eyes beforehand, or with a good deal of
water after. Picking up what went flying.

Whatever plays these does the moving: topple goes forward between frames 5 and 20. release is when whatever was in their
hand is not. Run after riding.py, which has the crop.
"""
from pastime_motion import P,STAND,clip
from pose_kit import pose
from catch_net import WIDE,over
from catch_net import swing
from riding import held

def floor(pitch,y,**k):
    return pose([0,y,0],0,pitch=pitch,legs={'L':(0,3,k.pop('kl',8),-50),'R':(0,3,k.pop('kr',18),-50)},**k)

def down():
    """One foot behind the other, both arms going like a windmill, and then the grass."""
    mill=lambda i:P({'L':(.46,1.44+.26*(-1)**i,.20*(-1)**i),'R':(-.46,1.44-.26*(-1)**i,-.20*(-1)**i)},spine=18+10*i,head=(-24,0,0),crouch=.05+.03*i,fwd=.04+.05*i,feet={'L':(.10,.02+.10*(i%2),.16),'R':(-.10,.02+.12*(1-i%2),-.22)},toes={'L':10,'R':30})
    flat=lambda **k:floor(88,.16,**k)
    kneel=P({'L':(.22,.05,.42),'R':(-.22,.05,.42)},spine=60,crouch=.50,fwd=-.16,feet={'L':(.10,.04,-.14),'R':(-.10,.04,-.14)},toes={'L':50,'R':50},head=(-16,0,0))
    out={'L':(.36,.06,1.20),'R':(-.36,.06,1.20)};push={'L':(.27,.04,.50),'R':(-.27,.04,.50)}
    brush=lambda i:P({'L':(.15,.92-.16*(i%2),.16),'R':(-.15,.76+.16*(i%2),.16)},spine=20,head=(20,0,0),crouch=.03)
    clip('topple','Go flat on your face, and get up again',104,[(3,mill(0)),(6,mill(1)),(9,mill(2)),(13,floor(58,.60,head=(-30,0,0),hands={'L':(.34,.30,.98),'R':(-.34,.30,.98)},kl=20,kr=50)),(18,flat(head=(-20,0,0),hands=out,kl=52,kr=88)),(23,flat(head=(4,0,0),hands=out,kl=30,kr=40)),
        (30,flat(head=(8,0,0),hands=out)),(44,flat(head=(8,0,0),hands=out)),(52,flat(head=(-34,0,0),hands=push)),(58,flat(head=(-30,18,0),hands=push)),(66,floor(74,.30,hands=push,head=(-16,0,0))),(74,kneel),(83,P(spine=22,crouch=.18,head=(6,0,0),feet=WIDE))]+[(88+i*4,brush(i)) for i in range(3)],
        release=5,hits=[18,70],personal_space={'length':1.,'radius':.5})

def blind():
    """It is all gone dark, and something has to be done about it with whatever is in the other hand."""
    def lurch(i):
        s=(-1)**i
        return dict(spine=(-4,12,2,16)[i%4],twist=18*s,tilt=12*s,sway=.07*s,crouch=.06+.05*(i%2),head=((-10,14,-4,18)[i%4],14*s,12*s),feet={'L':(.17,.12*(i%2),.14*s),'R':(-.17,.12*(1-i%2),-.14*s)})
    left=lambda i:{'L':(.16+.10*(i%2),1.62+.10*((i//2)%2),.16)}
    keys=lambda:[(i*6,P(left(i),**lurch(i))) for i in range(8)]+[(47,P(left(0),**lurch(0)))]
    # Mostly it hits her hat.
    lash=[((-.44,1.58,.16),(-.50,.70,.50)),((-.20,1.84,.14),(.50,.80,-.30)),((-.46,1.40,.28),(-.70,.20,.66)),((-.16,1.88,.06),(.56,.50,-.66))]
    clip('crop_blind','Lay about you in the dark with a crop',48,keys(),[held([(i*6,*lash[i%4]) for i in range(8)]+[(47,*lash[0])])],loop=True)
    wide=[((-.38,1.40,.24),(-.44,.84,.30)),((-.16,1.66,.16),(.30,.94,-.12)),((-.42,1.30,.30),(-.60,.60,.52)),((-.14,1.68,.08),(.36,.86,-.36))]
    clip('net_blind','Lay about you in the dark with a pole',48,keys(),[swing([over(i*6,*wide[i%4],1,0) for i in range(8)]+[over(47,*wide[0],1,0)],'Default')],loop=True)

def wet():
    """Every bit of it at once, and very cold."""
    stiff=lambda i:P({'L':(.44,1.30+.05*(i%2),.16),'R':(-.44,1.30+.05*(i%2),.16)},spine=-8,up=.02,head=(-16,6*(-1)**i,0),feet={'L':(.15,.02,.03),'R':(-.15,.02,-.03)},toes={'L':14,'R':14})
    shake=lambda i:P({'L':(.34,1.02+.08*(i%2),.22),'R':(-.34,1.10-.08*(i%2),.22)},twist=16*(-1)**i,spine=14,crouch=.08,head=(14,18*(-1)**i,10*(-1)**i),feet=WIDE)
    wipe=lambda y:P(tips={'L':(.05,y,.13,58),'R':(-.05,y,.13,58)},head=(10,0,0),spine=6)
    clip('soaked','Be soaked to the skin',92,[(3,stiff(0))]+[(8+i*4,stiff(i)) for i in range(6)]+[(34+i*4,shake(i)) for i in range(7)]+[(66,wipe(1.70)),(72,wipe(1.60)),(80,P({'L':(.30,1.0,.24),'R':(-.30,1.0,.24)},spine=10,head=(20,0,0)))])

def picking_up():
    low=P({'R':(-.16,.10,.42)},spine=58,crouch=.34,fwd=-.06,head=(-14,0,0),feet={'L':(.13,0,.20),'R':(-.13,0,-.16)},toes={'R':30})
    clip('snatch_up','Snatch something up off the ground',28,[(0,STAND),(8,low),(12,low),(27,STAND)],hits=[8,12])

if __name__=='__main__':down();blind();wet();picking_up()
