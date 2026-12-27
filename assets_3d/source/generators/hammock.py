"""Original hammocks slung between two trees, placed as one piece, for Wayward and forks.

The cloth hangs along X with its low point 0.50 m up. hammock_motion.py repeats
the hanging height and the shape of the hollow.
"""
import math
from kit_recipe import asset,part,parts,stem
import resort_garden as garden

HANG,LOW,HALF=1.42,.50,1.30


def dip(t):
    """Height of the middle of the cloth, t from -1 to 1 along its length."""
    return LOW+.50*t*t+.12*t**4


def sling(v):
    net=v.startswith('Shade')
    stripes=('f4ead2','d9cba6','f4ead2','e7dcbd','f4ead2') if net else ('2b8c96','f7edd4','e8693a','f7edd4','2b8c96')
    n=11
    for i in range(n):
        t0,t1=-1+2*i/n,-1+2*(i+1)/n
        x0,x1=t0*HALF*.80,t1*HALF*.80
        y0,y1=dip(t0),dip(t1)
        half=.41*(1-.42*((t0+t1)/2)**2)
        for j in range(5):
            u=(j-2)/2
            # The sides curl up round whoever is lying in it.
            curl=.20*u*u*(1-.35*((t0+t1)/2)**2)
            w=half*2/5
            part((x0+x1)/2,(y0+y1)/2+curl-.0125,u*half*.80,math.hypot(x1-x0,y1-y0)*1.05,.025,w*1.06,stripes[j],'padded')
            parts[-1].extend([.95,math.degrees(math.atan2(y1-y0,x1-x0)),-u*26])
    for side in (-1,1):
        x=side*HALF*.80
        y=dip(1)
        stem((x,y,-.20),(x,y,.20),.018,'9a6a3f')
        for j in range(5):
            z=(j-2)*.095
            stem((x,y,z),(side*1.42,HANG-.03,0),.007,'e9dcbc')
        stem((side*1.42,HANG-.03,0),(side*1.78,HANG+.05,0),.011,'e9dcbc')
    # A cushion at the head end.
    part(-.80,dip(-.77)+.04,0,.30,.11,.46,'f7c948' if not net else '7fb0a5','padded')
    parts[-1].extend([.95,-25])


def hammock(v,s):
    sling(v)
    assert len(parts)==CLOTH,len(parts)
    for side in (-1,1):
        x=side*1.90
        if v.startswith('Palms'):
            garden.palm(3.5 if side<0 else 3.9,.55,13,1.75,(x,0),180 if side<0 else 0,21+side,'b96e28')
        else:
            first=len(parts)
            garden.canopy(2.35,1.25,.75,7,('2f5f3a','44763f','639650'),seed=23+side,width=.125,flat=.5)
            for r in parts[first:]:r[2]+=x
        for k in range(3):part(x,HANG+.02+k*.028,0,.31 if v.startswith('Palms') else .285,.026,.31 if v.startswith('Palms') else .285,'e9dcbc','round')


CLOTH=70
asset('tree_hammock','Hammock between two trees','furniture/seating','outdoor garden beach hammock trees palm swing lie relax nap',hammock,
      variants=('Palms · striped cotton','Shade trees · natural canvas'),moving_parts={'sling':{'pivot':[0,HANG,0],'indices':list(range(CLOTH))}},
      walk_boxes=[[-1.90,0,.34,.34,2.4],[1.90,0,.34,.34,2.4],[0,0,2.10,.62,.60]])
