"""Skeleton editing, project migration, independent rigs and actual mesh deformation."""
import copy
import math
import tempfile
import unittest
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw
import puppet as p


class RigTests(unittest.TestCase):
 def setUp(self):
  self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup)
  self.folder=Path(self.tmp.name)
  self.src=Image.new('RGBA',(200,240),(60,140,100,255))
  self.d=p.create(self.folder,self.src)

 def small_rig(self):
  d=self.d;p.clear_skeleton(d)
  torso=p.add_bone(d,'Torso',None,[70,90],[70,160])
  arm=p.add_bone(d,'Arm',torso,[100,100],[170,100])
  d['shapes'][torso]=[[[30,60],[100,60],[100,140],[30,140]]]
  d['shapes'][arm]=[[[100,60],[180,60],[180,140],[100,140]]]
  return torso,arm

 def morph_rig(self):
  torso,arm=self.small_rig();d=self.d;p.set_rig(d,'morphed')
  j=d['rigs']['morphed']['joins'][arm]
  p.move_join(d,arm,'a',[100,60]);p.move_join(d,arm,'b',[100,140])
  d['shapes'][torso]=[[[30,60],[100,60],[100,140],[30,140]]]
  d['shapes'][arm]=[[[100,60],[180,60],[180,140],[100,140]]]
  p.set_falloff(d,arm,50,0)
  return torso,arm,j

 def test_legacy_project_migrates_without_losing_geometry_or_hair_art(self):
  old={k:copy.deepcopy(self.d[k]) for k in ('size','facing','pins','shapes','limits','pose','lastCut','baseline')}
  old['format']=1;old['pins']['root']=[100,115,0];old['pose']['rear_hang']=1
  old['shapes']['rear_hair']=[[[80,10],[100,5],[120,10]]]
  before=copy.deepcopy(old)
  migrated=p.upgrade(old)
  self.assertEqual(migrated['format'],2)
  self.assertNotIn('rear_hair',migrated['bones']);self.assertIn('rear_hair',migrated['connectors'])
  self.assertEqual(migrated['shapes'],before['shapes'])
  self.assertEqual(migrated['pose'],before['pose'])
  for key,value in before['pins'].items():self.assertEqual(migrated['pins'][key],value)
  self.assertIn('rear_hair',migrated['legacyConnectorArt'])

 def test_migrating_a_current_legacy_cut_does_not_force_a_recut(self):
  d={k:copy.deepcopy(self.d[k]) for k in ('size','facing','pins','shapes','limits','pose','lastCut','baseline')};d['format']=1
  d['lastCut']=p.geomkey(d)
  p.upgrade(d);self.assertEqual(d['lastCut'],p.geomkey(d))

 def test_rig_settings_survive_switch_save_and_reopen_in_both_directions(self):
  d=self.d;original=copy.deepcopy(d['shapes']);d['pose']['angles']['neck']=29;d['lastCut']='pin-cut'
  p.set_rig(d,'morphed');d['pose']['angles']['neck']=-15;d['limits']['neck']=[-30,30];d['lastCut']='morph-cut'
  morph=copy.deepcopy(d['shapes']);p.sync_rig(d);p.dump(self.folder/'puppet.json',d)
  reopened=p.upgrade(p.read(self.folder/'puppet.json'))
  p.set_rig(reopened,'pin_joints')
  self.assertEqual(reopened['shapes'],original);self.assertEqual(reopened['pose']['angles']['neck'],29);self.assertEqual(reopened['lastCut'],'pin-cut')
  p.set_rig(reopened,'morphed')
  self.assertEqual(reopened['shapes'],morph);self.assertEqual(reopened['pose']['angles']['neck'],-15);self.assertEqual(reopened['lastCut'],'morph-cut')
  self.assertEqual(reopened['limits']['neck'],[-30,30])

 def test_two_ends_add_split_remove_and_reconnect_descendants(self):
  d=self.d;p.clear_skeleton(d);root=p.add_bone(d,'Torso',None,[50,50],[50,90])
  arm=p.add_bone(d,'Arm',root,d['bones'][root]['end'],[90,90])
  hand=p.add_bone(d,'Hand',arm,d['bones'][arm]['end'],[120,90])
  middle=p.split_bone(d,arm)
  self.assertEqual(d['bones'][middle]['parent'],arm);self.assertEqual(d['bones'][hand]['parent'],middle)
  self.assertEqual(d['bones'][arm]['end'],d['bones'][middle]['joint'])
  self.assertEqual(d['pins'][d['bones'][middle]['joint']][:2],[70,90])
  p.remove_bone(d,middle)
  self.assertEqual(d['bones'][hand]['parent'],arm);self.assertEqual(d['bones'][hand]['joint'],d['bones'][arm]['end'])
  d['pose']['angles'][arm]=40;self.assertAlmostEqual(p.world(d)[hand][1],40)
  with self.assertRaisesRegex(ValueError,'Clear skeleton'):p.remove_bone(d,root)

 def test_connector_inherits_rotation_and_translation_without_art(self):
  torso,arm=self.small_rig();d=self.d
  socket=p.add_bone(d,'Hat socket',arm,[150,80],[150,80],True)
  d['pose']['angles'][torso]=17;d['pose']['angles'][arm]=43;d['pose']['move']=[9,-4]
  states=p.world(d)
  self.assertAlmostEqual(states[socket][1],60)
  self.assertLess(math.dist(states[socket][0],p.toworld(d,states,arm,d['pins'][d['connectors'][socket]['joint']])),1e-7)
  count,kept=p.cut(self.folder,self.src,d)
  self.assertEqual(count,2);self.assertEqual(kept,[]);self.assertNotIn(socket,p.layers(self.folder,d))
  metadata=p.read(p.export(self.folder,d,p.layers(self.folder,d))/'rig.json')
  self.assertEqual(next(r for r in metadata['parts'] if r['id']==socket)['kind'],'connector')

 def test_import_skeleton_scales_nodes_but_does_not_copy_artwork(self):
  other=p.fresh(Image.new('RGBA',(100,120),'white'));other['bones']['head']['name']='Helmet'
  other['shapes']['head']=[[[1,1],[2,1],[2,2]]]
  before=copy.deepcopy(other);p.load_skeleton(self.d,other)
  self.assertEqual(self.d['bones']['head']['name'],'Helmet')
  self.assertEqual(self.d['pins']['skull'][0],other['pins']['skull'][0]*2)
  self.assertFalse(any(self.d['shapes'].values()));self.assertEqual(other,before)

 def test_default_torso_has_five_shared_labelled_edges(self):
  d=self.d;p.set_rig(d,'morphed');joins=p.joins_for(d,'torso')
  self.assertEqual({j['child'] for j in joins.values()},{'neck','right_upper_arm','left_upper_arm','right_thigh','left_thigh'})
  self.assertGreaterEqual(len(d['shapes']['torso'][0]),5)
  for j in d['rigs']['morphed']['joins'].values():
   for n in (j['parent'],j['child']):
    poly=d['shapes'][n][0]
    self.assertIn(j['a'],poly);self.assertIn(j['b'],poly)
    i=poly.index(j['a']);self.assertTrue(poly[(i+1)%len(poly)]==j['b'] or poly[i-1]==j['b'],n)
  for shapes in d['shapes'].values():
   for poly in shapes:p.triangulate(poly)

 def test_shared_endpoint_edit_updates_both_regions(self):
  torso,arm,j=self.morph_rig();p.move_join(self.d,arm,'a',[110,55])
  for n in (torso,arm):self.assertIn([110,55],self.d['shapes'][n][0]);self.assertNotIn([100,60],self.d['shapes'][n][0])

 def test_adding_a_bone_to_an_existing_mesh_creates_shared_boundaries(self):
  d=self.d;p.set_rig(d,'morphed')
  n=p.add_bone(d,'Tail','torso',d['bones']['torso']['end'],[100,190])
  j=d['rigs']['morphed']['joins'][n]
  for part in (n,'torso'):
   poly=d['shapes'][part][0];self.assertIn(j['a'],poly);self.assertIn(j['b'],poly)
   i=poly.index(j['a']);self.assertTrue(poly[(i+1)%len(poly)]==j['b'] or poly[i-1]==j['b'])
   p.triangulate(poly)

 def test_falloff_anchors_zero_side_and_fades_other_side(self):
  torso,arm,j=self.morph_rig();d=self.d;d['pose']['angles'][arm]=60;states=p.world(d)
  for point in ([100,60],[100,100],[100,140]):
   self.assertLess(math.dist(p.deform_point(d,states,torso,point),p.deform_point(d,states,arm,point)),1e-7)
  self.assertEqual(p.deform_point(d,states,arm,[130,90]),p.toworld(d,states,arm,[130,90]))
  self.assertEqual(p.deform_point(d,states,torso,[40,90]),p.toworld(d,states,torso,[40,90]))
  near=p.deform_point(d,states,torso,[90,90]);self.assertGreater(math.dist(near,[90,90]),1)
  p.set_falloff(d,arm,40,40)
  self.assertLess(math.dist(p.deform_point(d,states,torso,[100,60]),p.deform_point(d,states,arm,[100,60])),1e-7)
  with self.assertRaises(ValueError):p.set_falloff(d,arm,-1,20)

 def test_morphed_pixels_warp_and_no_tab_is_generated(self):
  torso,arm,j=self.morph_rig();d=self.d
  src=Image.new('RGBA',self.src.size);dr=ImageDraw.Draw(src)
  dr.rectangle((30,60,99,140),fill='#ee5533');dr.rectangle((100,60,180,140),fill='#33bb88')
  dr.rectangle((86,84,94,92),fill='#1748e0')
  p.cut(self.folder,src,d);arts=p.layers(self.folder,d)
  with Image.open(self.folder/'morphed'/'tabs'/(torso+'.png')) as mask:self.assertIsNone(mask.getbbox())
  neutral=p.render(d,arts,src.size);self.assertIsNone(ImageChops.difference(neutral,src).convert('RGB').getbbox());self.assertEqual(neutral.getchannel('A').tobytes(),src.getchannel('A').tobytes())
  d['pose']['angles'][arm]=45;posed=p.render(d,arts,(240,280))
  self.assertIsNotNone(ImageChops.difference(neutral,posed.crop((0,0,*src.size))).convert('RGB').getbbox())
  target=p.deform_point(d,p.world(d),torso,[90,88]);x,y=map(round,target)
  # A painted marker on the torso follows the falloff field, not the torso's rigid transform.
  patch=posed.crop((x-3,y-3,x+4,y+4));self.assertTrue(any(b>r*1.5 and b>g*1.5 and a>200 for r,g,b,a in [patch.getpixel((x,y)) for x in range(7) for y in range(7)]))
  self.assertEqual(posed.getpixel((45,100))[:3],(238,85,51))

 def test_both_cut_sets_and_external_edits_survive_switching(self):
  torso,arm=self.small_rig();d=self.d;p.cut(self.folder,self.src,d)
  path=self.folder/'pieces'/(torso+'.png');before=p.digest(path)
  pin_export=p.export(self.folder,d,p.layers(self.folder,d));export_before=p.digest(pin_export/'rig.json')
  p.set_rig(d,'morphed');p.cut(self.folder,self.src,d);morph_export=p.export(self.folder,d,p.layers(self.folder,d))
  self.assertNotEqual(pin_export,morph_export);self.assertEqual(p.digest(pin_export/'rig.json'),export_before)
  self.assertEqual(before,p.digest(path));self.assertTrue((self.folder/'morphed'/'pieces'/(torso+'.png')).exists())
  p.set_rig(d,'pin_joints');self.assertEqual(p.digest(path),before);self.assertEqual(set(p.layers(self.folder,d)),{torso,arm})

 def test_falloff_changes_do_not_require_recutting_pixels(self):
  torso,arm,j=self.morph_rig();d=self.d;p.cut(self.folder,self.src,d);key=d['lastCut']
  p.set_falloff(d,arm,80,20);self.assertEqual(p.geomkey(d),key)

 def test_morphed_recut_preserves_external_paint(self):
  torso,arm,j=self.morph_rig();d=self.d;p.cut(self.folder,self.src,d)
  path=self.folder/'morphed'/'pieces'/(torso+'.png')
  with Image.open(path) as im:paint=im.convert('RGBA')
  paint.putpixel((55,100),(244,18,120,255));paint.save(path);before=p.digest(path)
  p.move_join(d,arm,'a',[106,65]);count,kept=p.cut(self.folder,self.src,d)
  self.assertIn(torso,kept);self.assertEqual(p.digest(path),before)

 def test_cycles_and_disconnected_roots_are_rejected(self):
  d=self.d
  with self.assertRaisesRegex(ValueError,'connect'):p.add_bone(d,'Other root',None,[10,10],[20,20])
  d['bones']['torso']['parent']='head'
  with self.assertRaises(ValueError):p.validate_skeleton(d)

 def test_crossed_region_is_rejected_before_overwriting_cuts(self):
  torso,arm,j=self.morph_rig();d=self.d;p.cut(self.folder,self.src,d)
  path=self.folder/'morphed'/'pieces'/(torso+'.png');before=p.digest(path)
  d['shapes'][torso]=[[[30,60],[100,140],[30,140],[100,60]]]
  with self.assertRaisesRegex(ValueError,'crosses'):p.cut(self.folder,self.src,d)
  self.assertEqual(p.digest(path),before)

 def test_triangulation_retains_collinear_seam_endpoints(self):
  polygon=[[0,0],[15,0],[25,0],[40,0],[40,40],[0,40]]
  mesh=p.triangulate(polygon)
  self.assertTrue(all(tuple(v) in {p for tri in mesh for p in tri} for v in polygon))

 def test_splitting_a_traced_mesh_preserves_coverage_and_divides_the_contour(self):
  torso,arm,j=self.morph_rig();d=self.d;before=p.coverage(self.src,d).tobytes()
  new=p.split_bone(d,arm)
  self.assertEqual(p.coverage(self.src,d).tobytes(),before)
  self.assertEqual(max(v[0] for v in d['shapes'][arm][0]),135)
  self.assertEqual(min(v[0] for v in d['shapes'][new][0]),135)
  join=d['rigs']['morphed']['joins'][new]
  for n in (arm,new):
   p.triangulate(d['shapes'][n][0]);self.assertIn(join['a'],d['shapes'][n][0]);self.assertIn(join['b'],d['shapes'][n][0])

 def test_default_mesh_stays_valid_when_splitting_or_removing_chain_nodes(self):
  for operation in ('split','remove'):
   for bone in ('torso','neck','right_upper_arm','right_forearm','left_thigh'):
    if operation=='remove' and bone=='torso':continue
    with self.subTest(operation=operation,bone=bone):
     d=p.fresh(self.src);p.set_rig(d,'morphed')
     if operation=='split':p.split_bone(d,bone)
     else:p.remove_bone(d,bone)
     for n in d['bones']:
      for poly in d['shapes'][n]:p.triangulate(poly)
     for j in d['rigs']['morphed']['joins'].values():
      for n in (j['parent'],j['child']):
       self.assertIn(j['a'],d['shapes'][n][0]);self.assertIn(j['b'],d['shapes'][n][0])


if __name__=='__main__':unittest.main()
