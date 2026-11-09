"""Run locally with: python3 -m unittest -v   (does not open a window)."""
import unittest, tempfile, shutil, copy
from pathlib import Path
from PIL import Image, ImageDraw, ImageChops
import puppet as p

class PaperTests(unittest.TestCase):
 def setUp(self):
  self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup);self.folder=Path(self.tmp.name)
  self.src=Image.new('RGBA',(100,100),'#f000f0') # Opaque background is deliberately loud.
  dr=ImageDraw.Draw(self.src)
  dr.rectangle((32,29,50,60),fill='#876544')
  dr.rectangle((51,32,75,40),fill='#45a87d')
  dr.rectangle((75,37,82,55),fill='#995533')
  d=self.d=p.create(self.folder,self.src)
  for n,poly in {'torso':[(32,29),(50,29),(50,60),(32,60)],'right_upper_arm':[(51,32),(75,32),(75,40),(51,40)],'right_forearm':[(75,37),(82,37),(82,55),(75,55)]}.items():d['shapes'][n]=[poly]
  d['pins'].update(root=[41,52,0],right_shoulder=[50,36,4],right_elbow=[75,38,4])
 def make(self):
  count,kept=p.cut(self.folder,self.src,self.d);self.assertEqual(count,3);self.assertEqual(kept,[])
  return p.layers(self.folder,self.d)
 def test_shared_tabs_exist_on_both_parts_and_exclude_background(self):
  self.make()
  for n in ('torso','right_upper_arm'):
   with Image.open(self.folder/'pieces'/(n+'.png')) as im:
    self.assertEqual(im.size,(100,100));self.assertEqual(im.getpixel((50,36))[3],255)
    self.assertNotEqual(im.getpixel((50,33))[:3],(240,0,240))
    self.assertEqual(im.getpixel((8,8))[3],0)
  d=self.d;d['pins']['right_shoulder'][2]=0
  self.make()
  with Image.open(self.folder/'pieces'/'right_upper_arm.png') as im:self.assertEqual(im.getpixel((50,36))[3],0)
 def test_unassigned_background_and_duplicate_ownership(self):
  ids=p.masks(self.src,self.d)
  self.assertEqual(ids.getpixel((75,38)),p.NAMES.index('right_upper_arm')+1)
  self.assertEqual(p.coverage(self.src,self.d).getpixel((5,5)),255)
  self.assertEqual(p.coverage(self.src,self.d).getpixel((45,42)),0)
 def test_parent_rotation_propagates_and_clamps(self):
  d=self.d
  d['limits']['right_upper_arm']=[-60,90];d['pose']['angles'].update(torso=17,right_upper_arm=165,right_forearm=-45)
  d['pose']['move']=[5,-12];states=p.world(d)
  self.assertEqual(states['torso'],((46,40),17))
  self.assertEqual(states['right_upper_arm'][1],107);self.assertEqual(states['right_forearm'][1],62)
  for n,(par,j,_) in p.PARTS.items():
   if par:self.assertLess(__import__('math').dist(states[n][0],p.toworld(d,states,par,d['pins'][j])),1e-9)
 def test_hair_and_depth_switches(self):
  d=self.d;d['pose']['rear_hang']=1;d['pose']['angles'].update(head=43,neck=7)
  self.assertEqual(p.world(d)['front_hair'][1],50);self.assertEqual(p.world(d)['rear_hair'][1],0)
  d['pose']['rear_hang']=0;self.assertEqual(p.world(d)['rear_hair'][1],50)
  V=p.order(d['pose']);self.assertGreater(V.index('right_hand'),V.index('head'))
  d['pose'].update(right_arm='back',near_leg='right');V=p.order(d['pose'])
  self.assertLess(V.index('right_hand'),V.index('head'));self.assertLess(V.index('right_hand'),V.index('right_forearm'))
  self.assertGreater(V.index('right_thigh'),V.index('left_thigh'))
 def test_painted_edit_survives_reload_recut_and_export(self):
  self.make();dst=self.folder/'pieces'/'right_forearm.png'
  with Image.open(dst) as f:im=f.convert('RGBA')
  im.putpixel((82,51),(255,0,12,255));im.save(dst);signature=p.digest(dst)
  d=self.d;d['pose']['angles']['right_forearm']=38;pose=copy.deepcopy(d['pose'])
  art=p.layers(self.folder,d);self.assertEqual(pose,d['pose'])
  d['pins']['right_elbow'][2]=6;cnt,kept=p.cut(self.folder,self.src,d);self.assertIn('right_forearm',kept)
  self.assertEqual(signature,p.digest(dst));self.assertNotEqual(signature,p.digest(self.folder/'generated'/'right_forearm.png'))
  art=p.layers(self.folder,d);f=p.export(self.folder,d,art)
  meta=p.read(f/'rig.json');self.assertEqual(meta['pose'],pose)
  data=next(r for r in meta['parts'] if r['id']=='right_forearm')
  with Image.open(f/data['art']) as cropped:self.assertEqual(cropped.getpixel(tuple(map(int,p.sub((82,51),data['origin'])))),(255,0,12,255))
  self.assertEqual(tuple(d['pins']['right_elbow'][:2]),p.plus(data['pivot'],data['origin']))
 def test_bad_external_resize_is_rejected(self):
  self.make();Image.new('RGBA',(99,100)).save(self.folder/'pieces'/'torso.png')
  with self.assertRaisesRegex(ValueError,'torso.png changed canvas size'):p.layers(self.folder,self.d)
 def test_whole_puppet_translation_and_order_in_pixels(self):
  art=self.make();base=p.render(self.d,art,(125,125));self.d['pose']['move']=[7,11];moved=p.render(self.d,art,(125,125))
  self.assertIsNone(ImageChops.difference(base.crop((0,0,100,100)),moved.crop((7,11,107,111))).convert('RGB').getbbox())
  self.assertEqual(base.getpixel((62,37))[:3],(69,168,125))
  self.d['pose']['move']=[0,0];self.d['pose']['angles']['right_upper_arm']=180
  self.assertGreater(p.render(self.d,art,(100,100)).getpixel((40,36))[1],150)
  self.d['pose']['right_arm']='back';self.assertEqual(p.render(self.d,art,(100,100)).getpixel((40,36))[:3],(135,101,68))
 def test_front_back_templates_anatomical_left_and_right(self):
  f=p.template((0,0,100,100),'front');b=p.template((0,0,100,100),'back')
  self.assertEqual(f['left_elbow'],b['right_elbow']);self.assertGreater(f['left_hip'][0],f['right_hip'][0])
 @unittest.skipUnless((p.ROOT/'sample'/'puppet.json').exists(),'Optional sample project is not included in this checkout')
 def test_sample_round_trip_and_registration(self):
  folder=p.ROOT/'sample';d=p.upgrade(p.read(folder/'puppet.json'));src=p.source(folder/'source.png')
  self.assertEqual(d['lastCut'],p.geomkey(d));arts=p.layers(folder,d);self.assertEqual(set(arts),set(p.NAMES))
  for n in arts:self.assertEqual(p.digest(folder/'pieces'/(n+'.png')),d['baseline'][n])
  neutral=copy.deepcopy(d);neutral['pose']=p.defaultpose()
  pic=p.render(neutral,arts,src.size)
  # Only seam/underpaint pixels should differ visibly in neutral; detect incorrect pivots or missing pieces.
  strong=src.getchannel('A').point(lambda x:255 if x>=230 else 0)
  rgb=ImageChops.difference(src.convert('RGB'),pic.convert('RGB'))
  diff=ImageChops.lighter(ImageChops.lighter(rgb.getchannel('R'),rgb.getchannel('G')),rgb.getchannel('B')).point(lambda x:255 if x>20 else 0)
  err=ImageChops.multiply(strong,diff).histogram()[255]
  self.assertLess(err/strong.histogram()[255],0.015)
  self.assertLess(sum(p.coverage(src,d).histogram()[200:])/strong.histogram()[255],0.015)
  self.assertIsNotNone(ImageChops.difference(pic,p.render(d,arts,src.size)).convert('RGB').getbbox())
 def test_empty_traces_do_not_overwrite_parts(self):
  self.make();dst=self.folder/'pieces'/'torso.png';before=p.digest(dst);self.d['shapes']={n:[] for n in p.NAMES}
  with self.assertRaisesRegex(ValueError,'Trace'):p.cut(self.folder,self.src,self.d)
  self.assertEqual(before,p.digest(dst))
if __name__=='__main__':unittest.main()
