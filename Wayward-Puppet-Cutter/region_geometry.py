"""Geometry for simple segment rings. A join is an indivisible, directed edge."""
import math
from itertools import permutations

EPS=1e-7

def same(a,b):
 return math.dist(a,b)<EPS

def signed_area(poly):
 return sum(a[0]*b[1]-a[1]*b[0] for a,b in zip(poly,poly[1:]+poly[:1]))/2

def edge_direction(poly,a,b):
 """Direction of a complete join in a positive-winding polygon, or zero."""
 for p,q in zip(poly,poly[1:]+poly[:1]):
  if same(p,a) and same(q,b):return 1 if signed_area(poly)>0 else -1
  if same(p,b) and same(q,a):return -1 if signed_area(poly)>0 else 1
 return 0

def boundary_ring(blocks,triangulate):
 """Order whole edges, never their individual ends, into one simple cycle."""
 blocks=[[list(p) for p in block] for block in blocks]
 if sum(map(len,blocks))<3:raise ValueError('A segment needs at least three boundary points.')
 center=[sum(p[i] for block in blocks for p in block)/sum(map(len,blocks)) for i in (0,1)]
 blocks.sort(key=lambda block:math.atan2(sum(p[1] for p in block)/len(block)-center[1],sum(p[0] for p in block)/len(block)-center[0]))
 def ring(sequence):return [p for block in sequence for p in block]
 def valid(sequence):
  poly=ring(sequence)
  if signed_area(poly)<=EPS:return False
  try:triangulate(poly);return True
  except ValueError:return False
 if valid(blocks):return ring(blocks)
 # Small branch junctions can need a different cyclic order after moving joins.
 if len(blocks)<=8:
  best=None;cost=math.inf
  for rest in permutations(blocks[1:]):
   sequence=[blocks[0],*rest]
   length=sum(math.dist(a[-1],b[0]) for a,b in zip(sequence,sequence[1:]+sequence[:1]))
   if length<cost and valid(sequence):best=sequence;cost=length
  if best is not None:return ring(best)
 raise ValueError('These join lines cannot form a simple boundary in their current positions.')

def _cross(a,b,c):return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])

def _box(poly):return min(p[0] for p in poly),min(p[1] for p in poly),max(p[0] for p in poly),max(p[1] for p in poly)

def _boxes_meet(a,b):return min(a[2],b[2])-max(a[0],b[0])>EPS and min(a[3],b[3])-max(a[1],b[1])>EPS

def overlap_area(first,second):
 """Exact positive-area intersection of two triangulated simple polygons.

 Boundary contact and shared join edges are allowed. Containment, aligned
 rectangles and coincident outlines are detected as well as crossing edges.
 """
 total=0.
 for one in first:
  box=_box(one)
  for two in second:
   if not _boxes_meet(box,_box(two)):continue
   poly=list(one);clip=list(two)
   if signed_area(clip)<0:clip.reverse()
   for a,b in zip(clip,clip[1:]+clip[:1]):
    result=[]
    for p,q in zip(poly,poly[1:]+poly[:1]):
     dp,dq=_cross(a,b,p),_cross(a,b,q)
     if dp>=0:result.append(p)
     if dp<0<dq or dq<0<dp:
      t=dp/(dp-dq);result.append((p[0]+(q[0]-p[0])*t,p[1]+(q[1]-p[1])*t))
    poly=result
    if len(poly)<3:break
   if len(poly)>=3:total+=abs(signed_area(poly))
 return total
