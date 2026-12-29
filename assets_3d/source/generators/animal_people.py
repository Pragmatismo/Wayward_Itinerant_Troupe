"""What people do about animals: stroke one, throw it a peanut, or wave it off.

The game stands a cat BACK high and AWAY in front of them, side on, before the stroking starts.
Run after animals.py. The animals' own motions are in animal_motion.py.
"""
import math
from pastime_motion import P,STAND,clip

BACK=.185
AWAY=.50
def crouched(hand,**k):
    a=dict(crouch=.44,spine=34,fwd=-.10,head=(16,0,0),feet={'R':(-.11,0,-.12),'L':(.11,0,.10)})
    a.update(k)
    return P({'R':hand,'L':(.17,.46,.24)},**a)
def along(u,lift=0):
    """Down the back from the neck to the tail, 0 to 1."""
    return (.13-.30*u,BACK+.03+.02*math.sin(math.pi*u)+lift,AWAY)

def stroke():
    rows=[(0,STAND),(9,P({'R':(-.20,.80,.24),'L':(.18,.80,.18)},crouch=.16,spine=18,head=(12,0,0))),
        (22,crouched((-.02,.36,.40))),(30,crouched((.02,.34,.50),head=(18,4,0)))]
    f=36
    for i in range(3):
        for u in (0,.34,.68,1.):rows.append((f,crouched(along(u),head=(18,6-14*u,3*(-1)**i))));f+=6
        rows.append((f,crouched(along(.45,.12),head=(16,0,0))));f+=7
    # Under the chin to finish.
    for i in range(4):rows.append((f,crouched((.15,.20+.018*(i%2),AWAY-.05),head=(18,8,6))));f+=5
    rows+=[(f+8,crouched((-.12,.44,.30),head=(8,0,0))),(f+22,P({'R':(-.20,.82,.16),'L':(.18,.82,.14)},crouch=.12,spine=14,head=(6,0,0))),(f+34,STAND)]
    clip('stroke_the_cat','Stroke the cat',f+36,rows)

def peanut():
    """Out of the pocket, a rattle to get its attention, and underarm so as not to alarm anybody."""
    pocket=(-.19,.93,.03);show=(-.13,1.14,.34)
    rows=[(0,STAND),(6,P({'R':pocket},tilt=-2,head=(10,-14,0))),(10,P({'R':(-.19,.90,.03)},tilt=-2,head=(10,-14,0))),(15,P({'R':show},head=(6,0,0))),
        (18,P({'R':(-.27,.86,-.24)},spine=10,twist=-10,head=(2,6,0),fwd=-.01)),(21,P({'R':(-.20,1.17,.44)},spine=8,twist=8,head=(4,0,0),fwd=.03)),
        (26,P({'R':(-.19,1.34,.44)},spine=4,twist=8,head=(4,0,0),fwd=.03)),(48,P({'R':(-.20,.96,.20),'L':(.20,.90,.10)},spine=10,crouch=.05,head=(10,0,0))),
        (78,P({'R':(-.19,.94,.19),'L':(.20,.90,.10)},spine=12,crouch=.07,head=(10,6,4))),(95,STAND)]
    clip('throw_a_peanut','Throw a peanut',96,rows)

def shoo():
    def flap(i):
        k=i%2
        return P({'R':(-.20,.98+.17*k,.40+.10*k),'L':(.20,.98+.17*(1-k),.38+.10*(1-k))},spine=14,crouch=.06,fwd=.03,head=(8,-6+12*k,0),feet={'R':(-.11,0,-.12),'L':(.11,0,.14)})
    rows=[(0,STAND),(7,P({'R':(-.26,1.16,.18),'L':(.26,1.16,.18)},spine=2,head=(4,0,0)))]+[(12+i*6,flap(i)) for i in range(7)]
    rows+=[(60,P({'R':(-.24,.98,.02),'L':(.24,.98,.02)},spine=4,head=(2,0,0),feet={'R':(-.11,0,-.12),'L':(.11,0,.14)})),(71,STAND)]
    clip('shoo_away','Shoo something away',72,rows)

if __name__=='__main__':
    stroke();peanut();shoo()
