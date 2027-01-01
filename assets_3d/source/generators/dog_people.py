"""What people do with a dog that is pleased to see them: both hands behind the ears, a belly rubbed, a ball
thrown properly and waited for. And how to say hello to a horse. Clips in animations/default/prop.

A species file says which of these it is for, and what the animal does meanwhile, under fuss. A collie's head
is about .6 high. Run after pastime_motion.py.
"""
import math
from pastime_motion import P,STAND,at,clip,gone,prop

KNEE=dict(crouch=.50,spine=18,fwd=-.08,head=(14,0,0),feet={'R':(-.11,0,-.30),'L':(.13,0,.16)},toes={'R':44})
def down(R,L,**k):return P({'R':R,'L':L},**{**KNEE,**k})
def fuss():
    """One knee down and both hands in it."""
    ear=lambda i,y=.60,z=.44:down((-.10-.03*(i%2),y+.045*(i%2),z+.02*math.sin(i)),(.10+.03*((i+1)%2),y+.045*((i+1)%2),z-.02*math.sin(i)),head=(12+5*(i%2),8*math.sin(i*1.3),9*(-1)**(i//3)),spine=20+3*(i%2))
    rows=[(0,STAND),(8,P({'R':(-.24,.86,.24),'L':(.24,.86,.24)},crouch=.14,spine=16,head=(14,0,0))),(20,down((-.22,.66,.36),(.22,.66,.36)))]
    f=27
    for i in range(14):rows.append((f,ear(i)));f+=5
    # Down the chest, and a good thump on the side of it.
    for i in range(6):rows.append((f,down((-.12,.40+.05*(i%2),.42),(.20,.48,.36),head=(18,-8,6),spine=26)));f+=5
    for i in range(6):rows.append((f,down((-.20-.08*(i%2),.46,.42),(.10,.58,.40),head=(14,8,-6),spine=22)));f+=4
    rows+=[(f+6,down((-.14,.62,.42),(.14,.62,.42),head=(2,0,0),spine=12)),(f+20,down((-.14,.62,.42),(.14,.62,.42),head=(6,0,10),spine=14)),(f+34,P({'R':(-.24,.86,.20),'L':(.24,.86,.20)},crouch=.14,spine=14,head=(8,0,0))),(f+46,STAND)]
    clip('fuss_the_dog','Make a fuss of a dog',f+47,rows)

def belly():
    """It knew what it was doing when it fell over."""
    rub=lambda a,r=.07:down((-.05+r*math.cos(a),.38+.012*math.sin(a*2),.56+r*.9*math.sin(a)),(.24,.40,.30),crouch=.56,spine=38,head=(14,6*math.sin(a),5*math.cos(a*.5)))
    rows=[(0,STAND),(8,P({'R':(-.24,.86,.24),'L':(.24,.86,.24)},crouch=.14,spine=18,head=(16,0,0))),(22,down((-.10,.52,.46),(.24,.44,.28),crouch=.56,spine=32))]
    f=30
    for i in range(20):rows.append((f,rub(i*1.15,.06+.03*(i%3))));f+=4
    tickle=lambda i:down((-.07+.03*(i%2),.40,.50),(.07-.03*(i%2),.40,.62),crouch=.56,spine=42,head=(10,0,8*(-1)**(i//2)))
    for i in range(12):rows.append((f,tickle(i)));f+=3
    for i in range(3):rows+=[(f,down((-.06,.50,.50),(.24,.42,.28),crouch=.56,spine=32)),(f+4,down((-.06,.39,.54),(.24,.42,.28),crouch=.56,spine=36))];f+=9
    rows+=[(f+12,P({'R':(-.24,.86,.20),'L':(.24,.86,.20)},crouch=.16,spine=16,head=(10,0,0))),(f+26,P({'R':(-.19,.88,.10),'L':(.19,.88,.10)},head=(12,0,0),spine=6)),(f+32,P({'R':(-.19,.78,.12),'L':(.19,.78,.12)},head=(12,0,0),spine=10)),(f+42,STAND)]
    clip('rub_a_belly','Rub a belly',f+43,rows)

def throw():
    """Shown to it first, because that is half of the fun. release is when it goes."""
    hand=lambda f,x,y,z:at(f,x,y,z,0,0,0,1,0)
    show=lambda x,y:P({'R':(x,y,.42),'L':(.18,.94,.14)},spine=10,crouch=.05,head=(14,x*30,0))
    wind=P({'R':(-.44,1.52,-.34),'L':(.30,1.34,.40)},spine=-12,twist=-34,head=(-8,30,0),feet={'L':(.11,.06,.26),'R':(-.11,0,-.20)},fwd=-.05)
    rows=[(0,STAND),(6,show(-.16,1.10)),(11,show(-.02,1.24)),(16,show(-.24,1.12)),(23,wind),(28,P({'R':(-.20,1.86,.22),'L':(.26,1.10,.20)},spine=4,twist=8,head=(-6,-6,0),feet={'L':(.11,0,.34),'R':(-.11,0,-.20)},fwd=.06)),
        (33,P({'R':(.10,1.20,.52),'L':(.24,.98,-.10)},spine=22,twist=28,head=(-14,-20,0),feet={'L':(.11,0,.34),'R':(-.11,.03,-.20)},toes={'R':30},fwd=.12)),(44,P({'R':(.04,1.02,.40),'L':(.22,.96,.0)},spine=12,twist=12,head=(-6,-10,0),feet={'L':(.11,0,.30),'R':(-.11,0,-.16)},fwd=.08)),
        (62,P(tips={'R':(-.08,1.72,.13,60)},head=(-4,0,0),spine=2)),(96,P(tips={'R':(-.08,1.72,.13,60)},head=(-4,8,0),spine=3)),(112,STAND)]
    clip('throw_a_ball','Throw a ball for it',113,rows,[prop('tennis_ball',[hand(0,-.20,.92,.10),hand(6,-.16,1.14,.50),hand(11,-.02,1.28,.50),hand(16,-.24,1.16,.50),hand(23,-.44,1.60,-.38),hand(27,-.24,1.90,.14),gone(28)],R=[0,-.03,-.06,0,0,0])],release=28)
    # Hands on knees. Come on. Come ON, then.
    clap_=lambda i:P({'R':(-.20+.06*(i%2),.62+.12*(i%2),.36),'L':(.20-.06*(i%2),.62+.12*(i%2),.36)},crouch=.16,spine=34,head=(-22,6*(-1)**i,0),feet={'L':(.15,0,.06),'R':(-.15,0,-.06)})
    clip('call_it_back','Come on, then!',100,[(10,P({'R':(-.17,.58,.20),'L':(.17,.58,.20)},crouch=.16,spine=34,head=(-22,0,0),feet={'L':(.15,0,.06),'R':(-.15,0,-.06)}))]+[(18+i*7,clap_(i)) for i in range(8)]+[(82,P({'R':(-.17,.58,.20),'L':(.17,.58,.20)},crouch=.14,spine=30,head=(-20,0,0),feet={'L':(.15,0,.06),'R':(-.15,0,-.06)}))])
    # It is soaking.
    wipe=lambda i:P({'R':(-.19,.84-.12*(i%2),.12),'L':(.20,.96,.10)},spine=8,head=(16,-12,0))
    clip('wipe_your_hand','Wipe your hand on your trousers',70,[(10,P({'R':(-.10,1.20,.36)},head=(12,0,0),spine=-4)),(22,P({'R':(-.10,1.20,.36)},head=(14,0,10),spine=-6))]+[(30+i*5,wipe(i)) for i in range(6)])

def horse():
    """The neck of a horse is about here. They all say the same thing to it."""
    pat=lambda y,x=0,**k:P({'R':(-.06+x,y,.46),'L':(.20,1.02,.20)},spine=6,head=(-8,-4,0),**k)
    rows=[(12,P({'R':(-.10,1.16,.40)},head=(-6,0,0))),(22,P({'R':(-.08,1.22,.44)},head=(-8,0,0)))]
    for i in range(3):rows+=[(32+i*22,pat(1.50)),(44+i*22,pat(1.18,.02))]
    rows+=[(100+i*6,pat(1.30+.02*(i%2),-.10*(i%2))) for i in range(6)]+[(146,P({'R':(-.12,1.10,.30)},head=(-4,0,0)))]
    clip('pat_a_horse','Pat a horse',164,rows)

if __name__=='__main__':fuss();belly();throw();horse()
