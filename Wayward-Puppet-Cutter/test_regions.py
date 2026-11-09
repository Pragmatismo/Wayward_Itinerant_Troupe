"""Regression cases for shared contour topology and the outline view controls."""
import copy
import math
import unittest
from PIL import Image
import puppet as p
from region_geometry import overlap_area,edge_direction


class RegionTests(unittest.TestCase):
 def setUp(self):
  self.src=Image.new('RGBA',(640,900),'#baa890')
  self.d=p.fresh(self.src);p.set_rig(self.d,'morphed')

 def assertSolid(self,d):
  p.validate_regions(d)
  for n in d['bones']:
   for poly in d['shapes'][n]:
    # The ring has no duplicated vertices, forks, extra edges, or missing joins.
    self.assertEqual(len(poly),len(set(map(tuple,poly))))
    degrees={tuple(v):0 for v in poly}
    for a,b in zip(poly,poly[1:]+poly[:1]):degrees[tuple(a)]+=1;degrees[tuple(b)]+=1
    self.assertTrue(all(v==2 for v in degrees.values()))
  for j in d['rigs']['morphed']['joins'].values():
   first=edge_direction(d['shapes'][j['parent']][0],j['a'],j['b']);second=edge_direction(d['shapes'][j['child']][0],j['a'],j['b'])
   self.assertNotEqual(first,0);self.assertEqual(first,-second)

 def test_default_regions_are_disjoint_at_different_aspects_and_facings(self):
  for size in ((200,240),(640,900),(1536,2048),(900,640)):
   for facing in ('front','back'):
    with self.subTest(size=size,facing=facing):
     d=p.fresh(Image.new('RGBA',size,'white'),facing);p.set_rig(d,'morphed');self.assertSolid(d)

 def test_torso_connects_armpit_to_shoulder_then_correct_neck_end(self):
  d=self.d;torso=d['shapes']['torso'][0];joins=d['rigs']['morphed']['joins']
  # Default front: character's right shoulder is on the image's left.
  shoulder=joins['right_upper_arm'];neck=joins['neck']
  upper=min((shoulder['a'],shoulder['b']),key=lambda v:v[1]);armpit=max((shoulder['a'],shoulder['b']),key=lambda v:v[1])
  neck_right=min((neck['a'],neck['b']),key=lambda v:v[0]);neck_left=max((neck['a'],neck['b']),key=lambda v:v[0])
  i=torso.index(armpit)
  self.assertEqual(torso[(i+1)%len(torso)],upper)
  self.assertEqual(torso[(i+2)%len(torso)],neck_right)
  self.assertEqual(torso[(i+3)%len(torso)],neck_left)
  self.assertGreater(armpit[0],upper[0]);self.assertGreater(armpit[1],upper[1])

 def test_insert_on_shoulder_neck_arc_preserves_every_join(self):
  d=self.d;poly=d['shapes']['torso'][0];j=d['rigs']['morphed']['joins']['neck']
  i=next(i for i,v in enumerate(poly) if p.same(v,j['a']))
  # Find a free edge beside the neck and add a clavicle contour point there.
  if p.join_edge(d,'torso',poly[i-1],poly[i]):i=(i+1)%len(poly)
  a,b=poly[i-1],poly[i];point=[(a[0]+b[0])/2,(a[1]+b[1])/2-3]
  accepted,reason=p.edit_region_vertex(d,'torso',0,i,point,'insert')
  self.assertTrue(accepted,reason);self.assertIn(point,d['shapes']['torso'][0]);self.assertSolid(d)

 def test_crossing_vertex_drag_is_rejected_without_mutation(self):
  d=self.d;part='right_hand';poly=d['shapes'][part][0]
  free=next(i for i,v in enumerate(poly) if p.shared_vertex(d,part,v) is None)
  before=copy.deepcopy(d['shapes']);target=d['pins']['left_ankle'][:2]
  accepted,_=p.edit_region_vertex(d,part,0,free,target)
  self.assertFalse(accepted);self.assertEqual(d['shapes'],before);self.assertSolid(d)

 def test_shared_join_drag_updates_both_sides_and_rejects_collapse(self):
  d=self.d;key='neck';j=d['rigs']['morphed']['joins'][key];old=list(j['a']);point=[old[0]-2,old[1]-2]
  accepted,reason=p.edit_join_endpoint(d,key,'a',point)
  self.assertTrue(accepted,reason)
  for n in ('torso','neck'):self.assertIn(point,d['shapes'][n][0]);self.assertNotIn(old,d['shapes'][n][0])
  before=copy.deepcopy(d['shapes']);old=list(j['a'])
  accepted,_=p.edit_join_endpoint(d,key,'a',list(j['b']))
  self.assertFalse(accepted);self.assertEqual(d['shapes'],before);self.assertEqual(j['a'],old);self.assertSolid(d)

 def test_overlap_detection_includes_containment_coincident_and_thin_strips(self):
  def mesh(poly):return p.triangulate(poly)
  rect=[[0,0],[20,0],[20,20],[0,20]]
  for second,area in ((rect,400),([[2,2],[4,2],[4,4],[2,4]],4),([[19,0],[21,0],[21,20],[19,20]],20),([[20,0],[40,0],[40,20],[20,20]],0)):
   self.assertAlmostEqual(overlap_area(mesh(rect),mesh(second)),area)

 def test_detached_outline_cannot_cover_another_segment(self):
  d=self.d;part='head';d['shapes'][part].append([]);poly=copy.deepcopy(d['shapes']['right_thigh'][0])
  for v in poly[:2]:self.assertTrue(p.edit_region_vertex(d,part,1,len(d['shapes'][part][1]),v,'insert')[0])
  before=copy.deepcopy(d['shapes'])
  accepted,_=p.edit_region_vertex(d,part,1,2,poly[2],'insert')
  self.assertFalse(accepted);self.assertEqual(d['shapes'],before)

 def test_repair_wrong_neck_and_shoulder_endpoint_order_keeps_traced_point(self):
  d=self.d;poly=d['shapes']['torso'][0];j=d['rigs']['morphed']['joins']['neck']
  # A traced ordinary point on a free edge survives the repair.
  for i in range(len(poly)):
   if not p.join_edge(d,'torso',poly[i],poly[(i+1)%len(poly)]):
    a,b=poly[i],poly[(i+1)%len(poly)];point=[(a[0]+b[0])/2,(a[1]+b[1])/2];poly.insert(i+1,point);break
  i=next(i for i,v in enumerate(poly) if p.same(v,j['b']));poly[i],poly[(i+2)%len(poly)]=poly[(i+2)%len(poly)],poly[i]
  before=copy.deepcopy(d['shapes']);self.assertIn('torso',p.repair_region_boundaries(d));self.assertIn(point,d['shapes']['torso'][0]);self.assertSolid(d)
  self.assertEqual(d['rigs']['morphed']['boundaryRepairBackup']['shapes'],before)

 def test_old_template_is_migrated_without_changing_pin_joints_data(self):
  d=self.d;rig=d['rigs']['morphed'];rig.pop('boundaryVersion')
  # Recreate the original independently-sorted endpoint template.
  for j in rig['joins'].values():
   r=d['bones'][j['child']];a=d['pins'][r['joint']];b=d['pins'][r['end']];dx,dy=p.sub(b,a);length=math.hypot(dx,dy);radius=max(a[2]*1.25,min(d['size'])*.018,2)
   p.move_join(d,j['child'],'a',[a[0]-dy/length*radius,a[1]+dx/length*radius]);p.move_join(d,j['child'],'b',[a[0]+dy/length*radius,a[1]-dx/length*radius])
  for poly in rig['shapes'].values():
   if not poly:continue
   ring=poly[0];center=[sum(v[i] for v in ring)/len(ring) for i in (0,1)];ring.sort(key=lambda v:math.atan2(v[1]-center[1],v[0]-center[0]))
  pin_before=copy.deepcopy(d['rigs']['pin_joints']);old=copy.deepcopy(rig['joins'])
  self.assertTrue(p.repair_region_boundaries(d));self.assertSolid(d);self.assertEqual(d['rigs']['pin_joints'],pin_before)
  self.assertEqual(rig['boundaryRepairBackup']['joins'],old)

 def test_display_toggles_are_independent_and_never_change_project_data(self):
  before=copy.deepcopy(self.d);colors=p.segment_colors(self.d);self.assertEqual(len(colors),len(set(colors.values())))
  hidden=p.outline_preview(self.src,self.d,False,False);self.assertIsNone(hidden.getbbox())
  filled=p.outline_preview(self.src,self.d,False,True);shown=p.outline_preview(self.src,self.d,True,True)
  self.assertEqual(filled.getpixel((0,0))[3],0);self.assertEqual(shown.getpixel((0,0)),self.src.getpixel((0,0)))
  for n in self.d['bones']:
   for tri in p.triangulate(self.d['shapes'][n][0]):
    x,y=[round(sum(v[i] for v in tri)/3) for i in (0,1)]
    self.assertEqual(filled.getpixel((x,y))[:3],colors[n]);break
  self.assertEqual(before,self.d)


if __name__=='__main__':unittest.main()
