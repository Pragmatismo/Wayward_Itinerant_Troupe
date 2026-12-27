"""Original pool entries for Wayward and forks: a ladder, tiled steps and diving boards.

The origin is the pool's edge at deck level, with +Z out over the water. A pool is
normally 1.6 m deep. The heights here are repeated in pool_gear_motion.py.
"""
import math
from kit_recipe import asset,part,parts,stem

STEEL,DARK,RUBBER='a3aba8','3b4a52','27323a'
WHITE,BLUE,TEAL='f1f4ee','2f7fae','4fb3bf'
TAGS='outdoor indoor pool swimming water '


def rail(points,r=.021,c=STEEL):
    for a,b in zip(points,points[1:]):
        stem(a,b,r,c)
    for p in points[1:-1]:part(p[0],p[1]-r,p[2],r*2,r*2,r*2,c,'ball')


def hoop(x,back,top,front,low):
    """A handrail that rises from the deck, bends over the edge and goes down."""
    pts=[(x,0,back)]
    for i in range(9):
        a=math.pi*i/8
        pts.append((x,top-.20+.20*math.sin(a),(back+front)/2-(front-back)/2*math.cos(a)))
    return pts+[(x,low,front)]


def steps(v,s):
    if v=='Steel ladder':
        for x in (-.25,.25):
            rail(hoop(x,-.40,.86,.13,-1.18))
            part(x,0,-.40,.10,.014,.10,STEEL,'round')
            part(x,-1.20,.09,.05,.05,.09,RUBBER,'padded')
        for y in (-.27,-.56,-.85,-1.12):
            part(0,y,.13,.50,.030,.105,STEEL,'padded')
            for k in range(3):part(0,y+.029,.10+k*.03,.42,.004,.010,DARK)
        return
    # Six treads down to the floor. Each is solid to the bottom.
    for k in range(6):
        top=-.24*(k+1)
        z=.16+.30*k
        part(0,-1.62,z,1.70,1.62+top,.30,WHITE)
        part(0,top-.001,z+.125,1.70,.004,.05,BLUE)
        part(0,top-.055,z+.151,1.70,.055,.003,BLUE)
        for i in range(-8,9):part(i*.10,-1.6,z+.1505,.004,1.54+top,.002,'cfdbd6')
    part(0,-.012,-.045,1.78,.016,.11,BLUE,'padded')
    for x in (-.93,.93):
        rail([(x,0,-.42),(x,.84,-.36),(x,.86,-.10),(x,-.36,1.28),(x,-1.45,1.40)])
        part(x,0,-.42,.10,.014,.10,STEEL,'round')


BOARD={'Low springboard':.46,'High springboard':1.05}


def board(v,s):
    h=BOARD[v]
    # The board first, so its indices never move. It bends about the rear clamp.
    part(0,h-.045,-.80,.50,.045,3.60,'e9f1f0','padded')
    part(0,h-.0005,-.80,.44,.004,3.52,'39a0ac')
    part(0,h-.046,.985,.505,.048,.03,'e4572e')
    for i in range(16):part(0,h+.002,-2.45+i*.215,.42,.003,.012,'7cc6cc')
    for z in (-2.46,-2.34):part(0,h-.052,z,.56,.016,.045,STEEL)
    assert len(parts)==FLEX
    # Two frames and a roller for the fulcrum.
    for x in (-.24,.24):
        stem((x,0,-2.52),(x,h-.06,-2.40),.030,STEEL)
        stem((x,0,-1.05),(x,h-.10,-.95),.032,STEEL)
        stem((x,.10,-2.50),(x,.10,-1.04),.022,STEEL)
        for z in (-2.52,-1.05):part(x,0,z,.13,.016,.13,DARK,'round')
    stem((-.27,h-.085,-.95),(.27,h-.085,-.95),.038,RUBBER)
    stem((-.24,h-.075,-2.40),(.24,h-.075,-2.40),.024,STEEL)
    part(0,.0,-1.78,.62,.055,1.72,'d7ddd6','padded')
    # Way up at the back, and rails to hold until the edge of the pool.
    n=1 if h<.6 else 3
    for k in range(n):
        y=h*(k+1)/(n+1)
        part(0,y-.028,-2.66-.10*(n-k-1)-.06,.46,.03,.15,STEEL,'padded')
        part(0,y+.001,-2.66-.10*(n-k-1)-.06,.40,.004,.11,DARK)
    foot=-2.72-.10*(n-1)
    for x in (-.30,.30):
        rail([(x,0,foot-.05),(x,h+.62,-2.50),(x,h+.78,-2.36),(x,h+.78,-1.05),(x,h+.62,-.94),(x,h-.10,-.95)],.019)
        stem((x,h-.10,-1.75),(x,h+.78,-1.75),.016,STEEL)
        part(x,0,foot-.05,.09,.014,.09,STEEL,'round')


FLEX=21
asset('pool_steps','Pool steps','landscaping/features',TAGS+'ladder steps stairs handrail entry',steps,
      variants=('Steel ladder','Tiled steps'),walk_boxes={'Steel ladder':[[-.25,-.40,.08,.08,.9],[.25,-.40,.08,.08,.9]],'Tiled steps':[[-.93,-.36,.08,.16,.9],[.93,-.36,.08,.16,.9]]})
asset('diving_board','Diving board','landscaping/features',TAGS+'springboard dive jump',board,variants=tuple(BOARD),
      moving_parts={'board':{'pivot':[0,.5,-2.40],'indices':list(range(FLEX))}},walk_boxes=[[0,-1.62,.66,2.0,1.2]])
