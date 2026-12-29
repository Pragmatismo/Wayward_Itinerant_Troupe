"""Somewhere for a pet to live. Placing one on a map brings the animal with it.

`home` names a file in animals/, and each variant is a coat from that animal's model.
"""
import math
from kit_recipe import asset,parts,part,stem

WICKER=['a9783f','bf8f52','8f6231'];DARK='6d4823'
# Cushion, and the edging on it.
CUSHION={'Brown tabby':('4f7a78','e8dcc0'),'Ginger':('2f5f8a','f0e4c8'),'Black':('c8493c','f2e2b8'),
         'Black and white':('d9a13a','fff3d8'),'Tortoiseshell and white':('7d8f4e','f3ead2'),'Grey':('b7637c','f6e6e0')}
W,D,H=.56,.46,.17

def rim(a,r=1.):return (W/2*r*math.cos(a),D/2*r*math.sin(a))
def height(a):
    """Low in front, where it gets in."""
    front=max(0.,math.cos(a-math.pi/2))
    return H*(1-.55*front**3)
def basket(coat,_state):
    pad,edge=CUSHION[coat]
    part(0,0,0,W*.98,.022,D*.98,WICKER[2],'round')
    n=30
    for i in range(n):
        a,b=i*math.tau/n,(i+1)*math.tau/n
        for j in range(5):
            u=(j+.5)/5;r=.90+.12*u
            (x,z),(X,Z)=rim(a,r),rim(b,r)
            stem((x,.02+height(a)*u,z),(X,.02+height(b)*u,Z),.0165,WICKER[(i+j)%2])
        if i%2==0:
            x,z=rim(a,.90);X,Z=rim(a,1.03)
            stem((x,.01,z),(X,.02+height(a),Z),.010,WICKER[2])
        (x,z),(X,Z)=rim(a,1.03),rim(b,1.03)
        stem((x,.022+height(a),z),(X,.022+height(b),Z),.019,DARK if i%2 else WICKER[2])
    part(0,.022,0,W*.86,.030,D*.86,pad,'round')
    part(0,.012,0,W*.86,.075,D*.86,pad,'ball')
    for i in range(22):
        a=i*math.tau/22;x,z=rim(a,.80);X,Z=rim(a+math.tau/22,.80)
        stem((x,.055,z),(X,.055,Z),.008,edge)
    # A mouse that has seen better days.
    part(.17,.0,.27,.048,.026,.030,'9a9a9e','ball',24)
    part(.194,.018,.262,.014,.012,.010,'d79a9a','ball');part(.191,.018,.279,.014,.012,.010,'d79a9a','ball')
    stem((.147,.010,.281),(.105,.004,.300),.0025,'d79a9a')

if __name__=='__main__':
    asset('cat_basket','Cat basket','furniture/beds','cat pet animal bed basket wicker indoor outdoor hotel',basket,
          variants=tuple(CUSHION),home={'species':'cat'})
