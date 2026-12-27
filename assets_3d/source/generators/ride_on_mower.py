"""Original ride-on lawn mower. +Z is forward. As wide as the golf buggy, half as long.

The seat, wheel and step are repeated in mower_motion.py.
"""
import math
from kit_recipe import asset,part,parts,place,stem,turned

BLACK,STEEL,CREAM='252b30','a3aba8','f6e9c9'
PAINT={'Sunward red':('c8392b','8f241c'),'Meadow green':('2f7d43','1f5630')}


def wheel(x,z,r,w):
    side=1 if x>0 else -1
    for o,q,t,c in ((0,r,w,BLACK),(side*(w/2+.002),r*.56,.012,'f0c34a'),(side*(w/2+.010),r*.22,.014,STEEL)):
        part(x+o,r-t/2,z,q*2,t,q*2,c,'round')
        parts[-1].extend([.8,90])
    for i in range(14):
        a=math.tau*i/14
        part(x,r+math.cos(a)*r*.985-.012,z+math.sin(a)*r*.985,w*.94,.024,.055,'1a1f23','box')
        parts[-1].extend([.9,0,math.degrees(a)])


def mower(v,s):
    c,deep=PAINT[v]
    # Steering wheel and its column first: they turn.
    first=len(parts)
    for i in range(14):
        a,b=math.tau*i/14,math.tau*(i+1)/14
        stem((.165*math.cos(a),0,.165*math.sin(a)),(.165*math.cos(b),0,.165*math.sin(b)),.013,BLACK)
    for i in range(3):
        a=math.tau*i/3+math.pi/2
        stem((0,-.012,0),(.158*math.cos(a),0,.158*math.sin(a)),.010,STEEL)
    part(0,-.022,0,.075,.030,.075,c,'round')
    place(first,WHEEL,turned(-32,0,0))
    assert len(parts)==TURNS
    stem((0,.52,.46),WHEEL,.022,BLACK)
    # Cutting deck, wider than the wheels, with a chute.
    part(0,.115,-.02,1.36,.125,.66,deep,'padded')
    part(0,.235,-.02,1.22,.030,.54,c,'padded')
    part(.70,.12,-.06,.12,.09,.34,BLACK,'padded')
    for x in (-.42,0,.42):part(x,.262,-.02,.15,.030,.15,STEEL,'round')
    for x in (-.60,.60):part(x,.075,.34,.07,.10,.10,BLACK,'padded')
    # Chassis and footplates.
    part(0,.30,-.02,.44,.09,1.36,BLACK)
    for x in (-.36,.36):
        part(x,.345,.16,.36,.026,.50,'39424a','padded')
        for k in range(4):part(x,.371,.02+k*.09,.30,.006,.020,BLACK)
    # Bonnet with a grille and lamps.
    part(0,.37,.52,.54,.25,.46,c,'padded')
    part(0,.56,.49,.48,.085,.42,c,'padded')
    part(0,.645,.47,.06,.006,.36,CREAM)
    for k in range(4):part(0,.42+k*.045,.752,.30,.020,.012,BLACK)
    for x in (-.20,.20):part(x,.50,.745,.10,.075,.025,'fff0b8','padded')
    part(0,.33,.755,.60,.06,.035,BLACK,'padded')
    # Rear body, seat and grass box.
    part(0,.36,-.42,.62,.20,.52,c,'padded')
    for x in (-.50,.50):
        part(x,.60,-.42,.27,.045,.60,c,'padded')
        part(x,.50,-.13,.27,.12,.045,c,'padded')
    part(0,.555,-.36,.44,.075,.42,BLACK,'padded')
    part(0,.615,-.35,.42,.035,.38,'d9a441','padded')
    part(0,.66,-.565,.42,.30,.085,BLACK,'padded')
    part(0,.69,-.525,.36,.22,.030,'d9a441','padded')
    part(0,.30,-.715,.86,.34,.14,'3a4a3c','padded')
    part(0,.62,-.70,.88,.030,.16,BLACK,'padded')
    wheel(-.565,-.42,.285,.21);wheel(.565,-.42,.285,.21)
    wheel(-.44,.50,.185,.15);wheel(.44,.50,.185,.15)
    # Height lever and exhaust.
    stem((.335,.58,-.18),(.36,.80,-.10),.010,STEEL);part(.362,.79,-.097,.040,.050,.040,'d23b2b','ball')
    stem((-.24,.60,.62),(-.24,.76,.62),.018,STEEL)


WHEEL=(0,.86,.28)
TURNS=18
asset('ride_on_mower','Ride-on lawn mower','vehicles/resort','outdoor lawn mower mowing grass garden gardener ride tractor vehicle',mower,
      variants=tuple(PAINT),moving_parts={'wheel':{'pivot':list(WHEEL),'indices':list(range(TURNS))}})
