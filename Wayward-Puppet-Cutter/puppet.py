"""Wayward puppet format & compositor. Coordinates use source pixels; clockwise is positive."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageChops,ImageStat, ImageOps
import json, math, hashlib, os, tempfile, shutil, copy
from region_geometry import same, signed_area, edge_direction, boundary_ring, overlap_area
ROOT=Path(__file__).resolve().parent
PARTS={'torso':(None,'root',180),'neck':('torso','collar',35),'head':('neck','skull',75),
       'rear_hair':('head','hair_back',180),'front_hair':('head','hair_front',45)}
for side in ['right','left']:
 for name,parent,joint,limit in [('upper_arm','torso','shoulder',180),('forearm','upper_arm','elbow',155),('hand','forearm','wrist',100),('thigh','torso','hip',115),('shin','thigh','knee',150),('foot','shin','ankle',80)]:
  PARTS[side+'_'+name]=(parent if parent=='torso' else side+'_'+parent,side+'_'+joint,limit)
NAMES=list(PARTS)
def title(k):return k.replace('_',' ').title()
def order(d=None):
 d=d or {}; legs=['right','left'] if d.get('near_leg','left')=='left' else ['left','right']
 def chain(s,g):return [s+'_'+v for v in g]
 arms={s:chain(s,['hand','forearm','upper_arm']) for s in legs}
 back=[s for s in legs if d.get(s+'_arm','front')=='back']
 return ['rear_hair']+sum([chain(s,['foot','shin','thigh']) for s in legs],[])+sum([arms[s] for s in back],[])+['neck','head','front_hair','torso']+sum([arms[s] for s in legs if s not in back],[])
def read(p):return json.loads(Path(p).read_text(encoding='utf-8'))
def dump(p,d):
 p=Path(p);tmp=p.with_suffix('.writing');tmp.write_text(json.dumps(d,indent=2,ensure_ascii=False)+'\n',encoding='utf-8');os.replace(tmp,p)
def put_png(p,im):
 tmp=p.with_suffix('.writing');im.save(tmp,format='PNG');os.replace(tmp,p)
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def defaultpose():
 return {'angles':dict.fromkeys(NAMES,0),'move':[0,0],'rear_hang':0.0,'right_arm':'front','left_arm':'front','near_leg':'left'}
def template(box,facing):
 x,y,r,b=box;w,h=r-x,b-y
 # Fractions of an upright human silhouette bounding box.
 norm={'root':(.50,.29,0),'collar':(.5,.19,.019),'skull':(.5,.145,.020),'hair_front':(.5,.065,0),'hair_back':(.50,.083,0)}
 for s,m in [('right',-1),('left',1)]:
  if facing=='back':m=-m
  for j,dx,dy,rad in [('shoulder',.23,.218,.030),('elbow',.285,.385,.024),('wrist',.38,.506,.014),('hip',.118,.49,.036),('knee',.140,.693,.028),('ankle',.162,.882,.017)]:
   norm[s+'_'+j]=(.5+m*dx,dy,rad)
 return {k:[round(x+w*a,2),round(y+h*c,2),round(min(h,w*3)*rad,1)] for k,(a,c,rad) in norm.items()}
def fresh(src,facing='front'):
 box=src.getchannel('A').getbbox() or (0,0,*src.size)
 d=dict(format=1,size=list(src.size),facing=facing,pins=template(box,facing),shapes={n:[] for n in NAMES},limits={n:[-p[2],p[2]] for n,p in PARTS.items()},pose=defaultpose(),lastCut='',baseline={})
 return upgrade(d)
RIG_FIELDS=('shapes','limits','pose','lastCut','baseline')
RIG_TYPES={'Pin Joints':'pin_joints','Morphed':'morphed'}

def default_skeleton(pins,size):
 """Keep the original pivot positions, with explicit distal ends for editing."""
 h=abs((pins['right_hip'][1]+pins['left_hip'][1])/2-pins['collar'][1])/.30 or size[1]
 ends={'torso':('pelvis',[pins['root'][0],(pins['right_hip'][1]+pins['left_hip'][1])/2,0]),
       'neck':('skull',None),'head':('head_tip',[pins['skull'][0],pins['skull'][1]-h*.12,0])}
 for side in ('right','left'):
  for name,end in [('upper_arm','elbow'),('forearm','wrist'),('thigh','knee'),('shin','ankle')]:
   ends[side+'_'+name]=(side+'_'+end,None)
  x,y,_=pins[side+'_wrist'];ends[side+'_hand']=(side+'_hand_tip',[x,y+h*.07,0])
  x,y,_=pins[side+'_ankle'];ends[side+'_foot']=(side+'_foot_tip',[x,y+h*.07,0])
 bones={};connectors={}
 for n,(parent,joint,_) in PARTS.items():
  rec=dict(name=title(n),parent=parent,joint=joint)
  if n in ('rear_hair','front_hair'):
   connectors[n]=rec;continue
  end,point=ends[n]
  if point is not None:pins.setdefault(end,point)
  rec['end']=end;bones[n]=rec
 return bones,connectors

def sync_rig(d):
 d['rigs'][d['rigType']].update({k:d[k] for k in RIG_FIELDS})

def upgrade(d):
 """Migrate v1 in memory. Originals and inactive rig data are never discarded."""
 if d.get('format') not in (1,2):raise ValueError('Open a Puppet Cutter project (puppet.json).')
 legacy_current=d.get('format')==1 and d.get('lastCut')==hashlib.sha256(json.dumps([d['pins'],d['shapes'],d['size']],sort_keys=True).encode()).hexdigest()
 if 'bones' not in d:
  d['bones'],d['connectors']=default_skeleton(d['pins'],d['size'])
  # Preserve old hair outlines/PNGs as optional connector artwork.
  d['legacyConnectorArt']=[n for n in ('rear_hair','front_hair') if any(len(p)>=3 for p in d.get('shapes',{}).get(n,[]))]
 d.setdefault('connectors',{});d.setdefault('legacyConnectorArt',[])
 d.setdefault('rigType','pin_joints')
 if 'rigs' not in d:
  d['rigs']={'pin_joints':{k:d[k] for k in RIG_FIELDS}}
  d['rigs']['morphed']=dict(shapes={n:[] for n in d['bones']},limits=copy.deepcopy(d['limits']),pose=copy.deepcopy(d['pose']),lastCut='',baseline={},joins={})
 for k in RIG_FIELDS:d[k]=d['rigs'][d['rigType']][k]
 d['format']=2
 validate_skeleton(d)
 for n in parts(d):
  for rig in d['rigs'].values():
   rig['shapes'].setdefault(n,[]);rig['limits'].setdefault(n,[-180,180]);rig['pose']['angles'].setdefault(n,0)
 if legacy_current:d['lastCut']=geomkey(d);sync_rig(d)
 return d

def parts(d):
 """Topologically sorted transforms, including optional attachment points."""
 records={**d['bones'],**d['connectors']};result={};pending=dict(records)
 while pending:
  ready=[n for n,r in pending.items() if r['parent'] is None or r['parent'] in result]
  if not ready:raise ValueError('Skeleton has a cycle or missing parent.')
  for n in ready:
   r=pending.pop(n);result[n]=(r['parent'],r['joint'],180)
 return result

def validate_skeleton(d):
 if set(d['bones']) & set(d['connectors']):raise ValueError('Bone and connector IDs must be unique.')
 roots=[]
 for n,r in {**d['bones'],**d['connectors']}.items():
  if not n or Path(n).name!=n or '/' in n or '\\' in n or n in ('.','..'):raise ValueError('Invalid skeleton ID.')
  if r['parent'] is not None and r['parent'] not in d['bones']:raise ValueError('Attach bones and connectors to a bone.')
  if r['joint'] not in d['pins']:raise ValueError('Missing joint: '+r['joint'])
  if n in d['bones']:
   if r['end'] not in d['pins']:raise ValueError('Missing bone endpoint.')
   if r['parent'] is None:roots.append(n)
 if d['bones'] and len(roots)!=1:raise ValueError('A skeleton needs exactly one root bone.')
 parts(d)

def label(d,n):
 return ({**d['bones'],**d['connectors']}.get(n) or {}).get('name',title(n))

def names(d,connectors=False):
 return [n for n in parts(d) if connectors or n in d['bones']]

def draw_order(d,pose=None):
 traditional=order(pose);available=parts(d)
 return [n for n in traditional if n in available]+[n for n in available if n not in traditional]

def mask_names(d):
 available=parts(d)
 return [n for n in NAMES if n in available]+[n for n in available if n not in NAMES]

def rig_folder(folder,d):
 return Path(folder) if d['rigType']=='pin_joints' else Path(folder)/'morphed'

def set_rig(d,kind):
 if kind not in ('pin_joints','morphed'):raise ValueError('Unknown rig type.')
 sync_rig(d);d['rigType']=kind
 for k in RIG_FIELDS:d[k]=d['rigs'][kind][k]
 if kind=='morphed' and not any(d['shapes'].get(n) for n in d['bones']):segment_regions(d)

def unique_id(d,name):
 import re
 base=re.sub(r'[^a-z0-9]+','_',name.lower()).strip('_') or 'bone';key=base;i=2
 # Retired IDs stay reserved so old artwork/settings can be recovered safely.
 reserved=set(parts(d))|set().union(*(set(r['shapes']) for r in d['rigs'].values()))
 while key in reserved:key=base+'_'+str(i);i+=1
 return key

def add_bone(d,name,parent,start,end,connector=False,update_regions=True):
 if not name.strip():raise ValueError('Give the bone or connector a name.')
 if parent is not None and parent not in d['bones']:raise ValueError('Select a parent bone.')
 if parent is None and d['bones']:raise ValueError('New bones must connect to the existing skeleton.')
 if connector and parent is None:raise ValueError('Create a bone before adding a connector.')
 if not connector and math.dist(d['pins'][start][:2] if isinstance(start,str) else start,end)<.1:raise ValueError('Place the second endpoint away from the first.')
 n=unique_id(d,name);j=start if isinstance(start,str) else n+'_joint'
 if not isinstance(start,str):d['pins'][j]=[*start,0]
 rec=dict(name=name.strip(),parent=parent,joint=j)
 if not connector:
  rec['end']=n+'_end';d['pins'][rec['end']]=[*end,0]
 d['connectors' if connector else 'bones'][n]=rec
 for rig in d['rigs'].values():
  rig['shapes'][n]=[];rig['limits'][n]=[-180,180];rig['pose']['angles'][n]=0
 validate_skeleton(d)
 if update_regions and d['rigs']['morphed'].get('joins'):ensure_joins(d)
 return n

def split_bone(d,n):
 if n not in d['bones']:raise ValueError('Select a bone to split.')
 r=d['bones'][n];a=d['pins'][r['joint']][:2];b=d['pins'][r['end']][:2];end=r['end']
 old_regions=copy.deepcopy(d['rigs']['morphed']['shapes'].get(n,[]))
 direction=sub(b,a);length2=direction[0]**2+direction[1]**2 or 1
 children=[k for k,v in {**d['bones'],**d['connectors']}.items() if v['parent']==n and sum(x*y for x,y in zip(sub(d['pins'][v['joint']],a),direction))/length2>.5]
 new=add_bone(d,label(d,n)+' 2',n,[(a[0]+b[0])/2,(a[1]+b[1])/2],b,update_regions=False)
 middle=d['bones'][new]['joint'];d['bones'][new]['end']=end;r['end']=middle
 for k in children:(d['bones'].get(k) or d['connectors'][k])['parent']=new
 ensure_joins(d,update_shapes=False)
 # Split the existing Morphed silhouette at the new joint rather than overlapping it.
 if old_regions:
  center=d['pins'][middle];proximal=[];distal=[];crossings=[]
  for poly in old_regions:
   if len(poly)<3:continue
   one=clip_region(poly,center,direction,-1);two=clip_region(poly,center,direction,1)
   if len(one)>=3:proximal.append(one)
   if len(two)>=3:distal.append(two)
   crossings.extend(p for p in one if abs(sum(x*y for x,y in zip(sub(p,center),direction)))<1e-5)
  if proximal and distal and len(crossings)>=2:
   across=(-direction[1],direction[0]);crossings.sort(key=lambda p:p[0]*across[0]+p[1]*across[1])
   j=d['rigs']['morphed']['joins'][new];j['a']=list(crossings[0]);j['b']=list(crossings[-1])
   d['rigs']['morphed']['shapes'][n]=proximal;d['rigs']['morphed']['shapes'][new]=distal
 return new

def remove_bone(d,n):
 records={**d['bones'],**d['connectors']}
 if n not in records:return
 rec=records[n];par=rec['parent']
 if n in d['bones'] and par is None:raise ValueError('Use Clear skeleton to remove the root.')
 original=copy.deepcopy(d['rigs']['morphed']['shapes']);old_joins=copy.deepcopy(d['rigs']['morphed']['joins'])
 children=[k for k,r in d['bones'].items() if r['parent']==n]
 for group in (d['bones'],d['connectors']):
  for child,r in group.items():
   if r['parent']==n:
    r['parent']=par
    if child in d['bones']:r['joint']=rec['joint']
 d['bones'].pop(n,None);d['connectors'].pop(n,None)
 d['legacyConnectorArt']=[k for k in d['legacyConnectorArt'] if k!=n]
 ensure_joins(d,update_shapes=False)
 for i,child in enumerate(children):
  new=d['rigs']['morphed']['joins'][child]
  if child in old_joins and original.get(child):d['rigs']['morphed']['shapes'][child]=replace_seam(original[child],old_joins[child],new)
  if i==0 and n in old_joins and original.get(par):d['rigs']['morphed']['shapes'][par]=replace_seam(original[par],old_joins[n],new)
 validate_skeleton(d)

def clear_skeleton(d):
 d['bones']={};d['connectors']={};d['legacyConnectorArt']=[]
 d['rigs']['morphed']['joins']={}

def load_skeleton(d,other):
 """Fit another puppet's neutral skeleton to this source canvas, without its cuts."""
 other=upgrade(copy.deepcopy(other));sx=d['size'][0]/other['size'][0];sy=d['size'][1]/other['size'][1]
 sync_rig(d)
 d['bones']=copy.deepcopy(other['bones']);d['connectors']=copy.deepcopy(other['connectors'])
 d['pins']={j:[p[0]*sx,p[1]*sy,p[2]*min(sx,sy)] for j,p in other['pins'].items()}
 # Preserve both old rigs as an undoable skeleton replacement; new cuts start blank.
 for kind,rig in d['rigs'].items():
  rig['shapes']={n:[] for n in parts(d)};rig['pose']=defaultpose();rig['pose']['angles']={n:0 for n in parts(d)}
  rig['limits']={n:copy.deepcopy(other['rigs'][kind]['limits'].get(n,[-180,180])) for n in parts(d)}
  rig['lastCut']=''
  if kind=='morphed':rig['joins']={}
 d['legacyConnectorArt']=[]
 for k in RIG_FIELDS:d[k]=d['rigs'][d['rigType']][k]
 if d['rigType']=='morphed':segment_regions(d)

def geomkey(d):
 geometry=[d['pins'],d['shapes'],d['size']]
 if 'bones' in d:
  geometry.extend([{n:{k:v for k,v in r.items() if k!='name'} for n,r in d['bones'].items()},d['connectors'],d['rigType']])
  if d['rigType']=='morphed':geometry.append({n:{k:v for k,v in j.items() if k!='falloff'} for n,j in d['rigs']['morphed']['joins'].items()})
 return hashlib.sha256(json.dumps(geometry,sort_keys=True).encode()).hexdigest()
def source(path):
 with Image.open(path) as im:
  if im.width*im.height>6000000 or max(im.size)>4096:raise ValueError('Please resize the artwork first (maximum 4096 px per side and 6 megapixels).')
  return ImageOps.exif_transpose(im).convert('RGBA')
def create(folder,img,facing='front'):
 folder=Path(folder);folder.mkdir(parents=True,exist_ok=True)
 if any(folder.iterdir()):raise ValueError('Choose an empty project folder.')
 img.save(folder/'source.png');d=fresh(img,facing);dump(folder/'puppet.json',d);return d
def masks(src,d):
 # Stencils compete in neutral drawing order: a source pixel is owned once.
 allnames=mask_names(d);ids=Image.new('L' if len(allnames)<256 else 'I',src.size);dr=ImageDraw.Draw(ids)
 for n in draw_order(d):
  if n in d['connectors'] and n not in d['legacyConnectorArt']:continue
  for poly in d['shapes'].get(n,[]):
   if len(poly)>=3:dr.polygon([tuple(p) for p in poly],fill=allnames.index(n)+1)
 return ids
def idmask(ids,predicate):
 # Mode I permits arbitrary skeleton sizes; Pillow's point LUT is 8-bit only.
 if ids.mode=='L':return ids.point(lambda v:255 if predicate(v) else 0)
 return Image.frombytes('L',ids.size,bytes(255 if predicate(v) else 0 for v in ids.getdata()))
def coverage(src,d):
 return ImageChops.multiply(src.getchannel('A'),idmask(masks(src,d),lambda n:not n))

def segment_colors(d):
 import colorsys
 return {n:tuple(round(v*255) for v in colorsys.hsv_to_rgb((i*.61803398875)%1,.56,.88)) for i,n in enumerate(names(d))}

def outline_preview(src,d,background=True,solid=False,unassigned=False):
 """View-only colours cover whole geometric regions, including transparent art."""
 out=src.copy() if background else Image.new('RGBA',src.size)
 if solid:
  dr=ImageDraw.Draw(out);colors=segment_colors(d)
  for n in draw_order(d):
   if n not in colors:continue
   for poly in d['shapes'].get(n,[]):
    if len(poly)>=3:dr.polygon([tuple(p) for p in poly],fill=colors[n]+(255,))
 if unassigned:
  mask=coverage(src,d).point(lambda v:round(v*.65));out.paste('#eb4f99',(0,0,*src.size),mask)
 return out
def build_piece(src,d,ids,n):
 skeleton=parts(d);idx=mask_names(d).index(n)+1; alpha=ImageChops.multiply(src.getchannel('A'),idmask(ids,lambda v:v==idx))
 if not alpha.getbbox():return None
 visible=src.copy();visible.putalpha(alpha)
 if d['rigType']=='morphed':return visible,Image.new('L',src.size)
 out=Image.new('RGBA',src.size);rootpin=skeleton[n][1]
 joints=([rootpin] if skeleton[n][0] else [])+[j for child,(par,j,_) in skeleton.items() if par==n and child in d['bones'] and any(len(g)>=3 for g in d['shapes'].get(child,[]))]
 for joint in joints:
  cx,cy,rad=d['pins'][joint]
  if rad<=0:continue
  x,y,r=round(cx),round(cy),max(1,round(rad))
  area=(max(0,x-r*2),max(0,y-r*2),min(src.width,x+r*2+1),min(src.height,y+r*2+1))
  if area[0]>=area[2] or area[1]>=area[3]:continue
  a=alpha.crop(area)
  if not a.getbbox():continue  # A misplaced pin must not create a floating, unrelated disc.
  colour=tuple(int(k) for k in ImageStat.Stat(src.crop(area).convert('RGB'),a).median)
  # Reuse painted detail where another traced part already covers this tab.
  # Untraced background is never used. Elsewhere a neutral underpaint is editable.
  bb=2*r+1;disc=Image.new('L',(bb*2,bb*2));ImageDraw.Draw(disc).ellipse((0,0,bb*2-1,bb*2-1),fill=255)
  cap=Image.new('RGBA',(bb,bb),colour+(255,))
  patch=(x-r,y-r,x+r+1,y+r+1);other=idmask(ids.crop(patch),lambda v:v and v!=idx)
  sampled=src.crop(patch);cap.paste(sampled,(0,0),ImageChops.multiply(other,sampled.getchannel('A')))
  cap.putalpha(disc.resize((bb,bb),Image.Resampling.LANCZOS));out.alpha_composite(cap,(x-r,y-r))
 tabs=ImageChops.subtract(out.getchannel('A'),alpha);out.alpha_composite(visible);return out,tabs
def cut(folder,src,d):
 folder=Path(folder);active=rig_folder(folder,d)
 if not any(len(p)>=3 for n in d['bones'] for p in d['shapes'].get(n,[])):raise ValueError('Trace at least one part first (three or more points).')
 if d['rigType']=='morphed':
  validate_regions(d)
 ids=masks(src,d)
 if not ImageChops.multiply(idmask(ids,bool),src.getchannel('A')).getbbox():raise ValueError('The outlines cover no painted pixels.')
 for name in ['pieces','generated','tabs']:(active/name).mkdir(parents=True,exist_ok=True)
 kept=[];found=0
 for n in parts(d):
  dst=active/'pieces'/(n+'.png');gen=active/'generated'/(n+'.png');tab=active/'tabs'/(n+'.png')
  manual=dst.exists() and digest(dst)!=d['baseline'].get(n)
  result=build_piece(src,d,ids,n)
  if result:
   found+=1;im,mask=result;put_png(gen,im);put_png(tab,mask)
   if not manual:shutil.copyfile(gen,dst)
   else:kept.append(n)
   d['baseline'][n]=digest(gen)
  else:
   for path in (gen,tab):path.unlink(missing_ok=True)
   if manual:kept.append(n)
   else:dst.unlink(missing_ok=True)
   d['baseline'].pop(n,None)
 d['lastCut']=geomkey(d);sync_rig(d);dump(folder/'puppet.json',d);return found,kept
def layers(folder,d):
 data={};folder=rig_folder(folder,d)
 for n in parts(d):
  if n in d['connectors'] and n not in d['legacyConnectorArt']:continue
  p=folder/'pieces'/(n+'.png')
  if not p.exists():continue
  with Image.open(p) as f:
   if list(f.size)!=d['size']:raise ValueError(n+'.png changed canvas size. Use the original full canvas; move the art inside it.')
   f=f.convert('RGBA');r=f.getchannel('A').getbbox()
   if r:data[n]=(f.crop(r),r[:2])
 return data
def rot(x,y,a):
 c,s=math.cos(math.radians(a)),math.sin(math.radians(a));return c*x-s*y,s*x+c*y
def plus(a,b):return a[0]+b[0],a[1]+b[1]
def sub(a,b):return a[0]-b[0],a[1]-b[1]
def world(d):
 states={};pose=d['pose'];skeleton=parts(d)
 for n,(parent,j,_) in skeleton.items():
  p=d['pins'][j][:2];ang=max(d['limits'][n][0],min(d['limits'][n][1],pose['angles'].get(n,0)))
  if parent:
   q,a=states[parent];base=d['pins'][skeleton[parent][1]][:2];q=plus(q,rot(*sub(p,base),a))
   if n=='rear_hair':a*=1-pose['rear_hang']
   states[n]=(q,a+ang)
  else:states[n]=(plus(p,pose['move']),ang)
 return states
def toworld(d,states,n,p):
 q,a=states[n];rec=d['bones'].get(n) or d['connectors'][n]
 return plus(q,rot(*sub(p,d['pins'][rec['joint']]),a))
def bounds(d,layers_,states):
 pts=[]
 for n,(im,(x,y)) in layers_.items():
  pts.extend(toworld(d,states,n,p) for p in [(x,y),(x+im.width,y),(x,y+im.height),(x+im.width,y+im.height)])
  if d['rigType']=='morphed':
   pts.extend(deform_point(d,states,n,p) for poly in d['shapes'].get(n,[]) for p in poly)
   # A blend remains inside the convex hull of its rigid position and seam targets.
   for j in d['rigs']['morphed']['joins'].values():
    if n in (j['parent'],j['child']):pts.extend(seam_point(d,states,j,p) for p in [(x,y),(x+im.width,y),(x,y+im.height),(x+im.width,y+im.height)])
 if not pts:return 0,0,*d['size']
 return math.floor(min(x for x,y in pts)),math.floor(min(y for x,y in pts)),math.ceil(max(x for x,y in pts)),math.ceil(max(y for x,y in pts))
def render(d,arts,size,scale=1,offset=(0,0)):
 """Screen-space clipped patches keep interactive poses quick even for large paintings."""
 if d['rigType']=='morphed' and any(abs(v)>1e-8 for v in d['pose']['angles'].values()):return render_morphed(d,arts,size,scale,offset)
 out=Image.new('RGBA',size);sts=world(d)
 skeleton=parts(d)
 for n in draw_order(d,d['pose']):
  if n not in arts:continue
  tile,(ox,oy)=arts[n];q,a=sts[n];px,py=d['pins'][skeleton[n][1]][:2];sx=q[0]*scale+offset[0];sy=q[1]*scale+offset[1]
  corners=[rot(x-px,y-py,a) for x in (ox,ox+tile.width) for y in (oy,oy+tile.height)]
  l=max(0,math.floor(sx+min(x for x,y in corners)*scale)-1);t=max(0,math.floor(sy+min(y for x,y in corners)*scale)-1)
  r=min(size[0],math.ceil(sx+max(x for x,y in corners)*scale)+1);b=min(size[1],math.ceil(sy+max(y for x,y in corners)*scale)+1)
  if r<=l or b<=t:continue
  c=math.cos(math.radians(a))/scale;s=math.sin(math.radians(a))/scale
  x,y=l-sx,t-sy
  coeff=(c,s,c*x+s*y+px-ox,-s,c,-s*x+c*y+py-oy)
  out.alpha_composite(tile.transform((r-l,b-t),Image.Transform.AFFINE,coeff,Image.Resampling.BICUBIC),(l,t))
 return out
def export(folder,d,arts):
 if not arts:raise ValueError('No pieces to export.')
 if d['rigType']=='morphed':validate_regions(d)
 folder=rig_folder(folder,d);folder.mkdir(parents=True,exist_ok=True)
 # Only replace the managed export directory after all files are ready.
 tmp=Path(tempfile.mkdtemp(dir=folder,prefix='.rig-'));dest=folder/'rig';old=folder/'.rig-previous'
 try:
  records=[]
  skeleton=parts(d)
  for n,(parent,j,_) in skeleton.items():
   im,origin=arts.get(n,(None,(0,0)));sockets={joint:list(sub(d['pins'][joint],origin)) for joint in [j]+[v[1] for k,v in skeleton.items() if v[0]==n]}
   if im is not None:im.save(tmp/(n+'.png'))
   records.append(dict(id=n,name=label(d,n),kind='bone' if n in d['bones'] else 'connector',parent=parent,joint=j,art=n+'.png' if im is not None else None,origin=origin,pivot=sockets[j],size=list(im.size) if im is not None else [0,0],sockets=sockets))
  dump(tmp/'rig.json',dict(format=2,rigType=d['rigType'],canvas=d['size'],pins=d['pins'],bones=d['bones'],connectors=d['connectors'],limits=d['limits'],parts=records,joins=d['rigs']['morphed']['joins'] if d['rigType']=='morphed' else {},shapes=d['shapes'],neutralDrawOrder=draw_order(d),poseDrawOrder=draw_order(d,d['pose']),pose=d['pose']))
  if old.exists():shutil.rmtree(old)
  if dest.exists():dest.rename(old)
  try:tmp.rename(dest)
  except BaseException:
   if old.exists():old.rename(dest)
   raise
  if old.exists():shutil.rmtree(old)
 finally:
  if tmp.exists():shutil.rmtree(tmp)
 return dest

def default_join(d,n):
 r=d['bones'][n];par=r['parent'];a=d['pins'][r['joint']];b=d['pins'][r['end']];parent=d['bones'][par]
 center=d['pins'][parent['joint']][:2]
 # At a hanging shoulder this gives a shoulder-to-armpit edge, rather than
 # a horizontal slice whose two neighbouring regions both extend downwards.
 dx,dy=[(a[i]+b[i])/2-center[i] for i in (0,1)];length=math.hypot(dx,dy) or 1
 radius=max(a[2]*1.25,min(d['size'])*.018,2)
 return dict(parent=par,child=n,joint=r['joint'],a=[a[0]-dy/length*radius,a[1]+dx/length*radius],b=[a[0]+dy/length*radius,a[1]-dx/length*radius],falloff={par:50,n:0})

def ensure_joins(d,update_shapes=True):
 joins=d['rigs']['morphed'].setdefault('joins',{});wanted={}
 previous_directions=boundary_directions(d) if joins else {}
 for n,r in d['bones'].items():
  par=r['parent']
  if par is None:continue
  if n in joins and joins[n]['parent']==par and joins[n].get('joint',r['joint'])==r['joint']:
   wanted[n]=joins[n];continue
  if n in joins and joins[n].get('joint',r['joint'])==r['joint']:
   previous=joins[n];wanted[n]={**previous,'parent':par,'falloff':{par:previous['falloff'].get(previous['parent'],50),n:previous['falloff'].get(n,0)}};continue
  wanted[n]=default_join(d,n)
 d['rigs']['morphed']['joins']=wanted
 if not update_shapes:return wanted
 shapes=d['rigs']['morphed']['shapes']
 if any(shapes.get(n) for n in d['bones']):
  affected={n for key,j in wanted.items() if key not in joins or j is not joins[key] for n in (j['parent'],j['child'])}
  directions=boundary_directions(d)
  directions.update({key:previous_directions[key] for key,j in wanted.items() if key in previous_directions and j is joins.get(key)})
  for n in names(d):
   if n not in affected:continue
   if not shapes.get(n):shapes[n]=[region_polygon(d,n,directions=directions)];continue
   incident=list(joins_for(d,n).values())
   regular=[v for v in shapes[n][0] if not any(same(v,j[e]) for j in incident for e in ('a','b'))]
   shapes[n][0]=region_polygon(d,n,regular,directions)
 return wanted

def join_direction(d,j):
 """Use opposite directed boundary edges on the two sides of every join."""
 return boundary_directions(d)[j['child']]

def boundary_directions(d):
 shapes=d['rigs']['morphed']['shapes']
 result={};joins=d['rigs']['morphed']['joins']
 for n in names(d):
  r=d['bones'][n];poly=next(iter(shapes.get(n,[])),[]);valid=len(poly)>=3
  try:
   if valid:triangulate(poly)
  except ValueError:valid=False
  valid=valid and all(edge_direction(poly,j['a'],j['b']) for j in joins_for(d,n).values())
  if n in joins and n in result:valid=valid and edge_direction(poly,joins[n]['a'],joins[n]['b'])==-result[n]
  center=[(d['pins'][r['joint']][i]+d['pins'][r['end']][i])/2 for i in (0,1)]
  for key,j in joins.items():
   if j['parent']==n:result[key]=edge_direction(poly,j['a'],j['b']) if valid else (1 if _cross(j['a'],j['b'],center)>0 else -1)
 return result

def region_polygon(d,n,regular=None,directions=None):
 """Minimal region retaining every incident shared line, plus a distal cap."""
 r=d['bones'][n];joins=d['rigs']['morphed']['joins']
 blocks=[];incident=[j for j in joins.values() if n in (j['parent'],j['child'])];directions=directions or boundary_directions(d)
 for j in incident:
  pair=[list(j['a']),list(j['b'])]
  if directions[j['child']]*(1 if n==j['parent'] else -1)<0:pair.reverse()
  blocks.append(pair)
 if regular is not None:blocks.extend([[list(p)] for p in regular])
 elif not any(j['parent']==n for j in incident):
  a=d['pins'][r['joint']];b=d['pins'][r['end']];dx,dy=sub(b,a);length=math.hypot(dx,dy) or 1
  radius=max(a[2],min(d['size'])*.018,2)
  blocks.extend([[[b[0]-dy/length*radius,b[1]+dx/length*radius]],[[b[0]+dy/length*radius,b[1]-dx/length*radius]]])
 if r['parent'] is None and sum(map(len,blocks))<3:
  a=d['pins'][r['joint']];b=d['pins'][r['end']];dx,dy=sub(b,a);length=math.hypot(dx,dy) or 1;radius=max(2,min(d['size'])*.05)
  blocks.extend([[[a[0]-dy/length*radius,a[1]+dx/length*radius]],[[a[0]+dy/length*radius,a[1]-dx/length*radius]]])
 return boundary_ring(blocks,triangulate)

def segment_regions(d):
 """Seed editable regions. Each incident seam is a labelled, shared boundary edge."""
 ensure_joins(d);shapes=d['rigs']['morphed']['shapes']
 for n in d['bones']:shapes[n]=[region_polygon(d,n)]
 d['rigs']['morphed']['boundaryVersion']=1
 return shapes

def joins_for(d,n):
 return {k:j for k,j in d['rigs']['morphed']['joins'].items() if n in (j['parent'],j['child'])}

def move_join(d,key,end,point):
 j=d['rigs']['morphed']['joins'][key];old=j[end];point=list(point)
 for n in (j['parent'],j['child']):
  for poly in d['rigs']['morphed']['shapes'].get(n,[]):
   for i,p in enumerate(poly):
    if math.dist(p,old)<1e-6:poly[i]=list(point)
 j[end]=point

def shared_vertex(d,n,point):
 if d['rigType']!='morphed':return None
 for key,j in joins_for(d,n).items():
  for end in ('a','b'):
   if math.dist(point,j[end])<1e-6:return key,end

def join_edge(d,n,a,b):
 return any(same(a,j['a']) and same(b,j['b']) or same(a,j['b']) and same(b,j['a']) for j in joins_for(d,n).values())

def validate_regions(d,changed=None):
 """Every solid contour is a simple degree-two cycle, with disjoint interiors.

 A local edit checks its neighbours too, but lets another unfinished region be
 repaired separately. A cut/export always validates the entire rig.
 """
 shapes=d['rigs']['morphed']['shapes'];mesh={};directions={}
 for n in d['bones']:
  contours=shapes.get(n,[])
  try:
   for i,poly in enumerate(contours):
    if len(poly)<3:continue
    if len({tuple(p) for p in poly})!=len(poly):raise ValueError('A boundary point can occur only once in a segment.')
    mesh[n,i]=triangulate(poly)
   if any(len(poly)>=3 for poly in contours):
    for key,j in joins_for(d,n).items():
     found=[edge_direction(poly,j['a'],j['b']) for poly in contours if len(poly)>=3]
     found=[v for v in found if v]
     if len(found)!=1:raise ValueError('Each join must be one complete edge of the segment outline.')
     count_a=sum(same(p,j['a']) for poly in contours for p in poly);count_b=sum(same(p,j['b']) for poly in contours for p in poly)
     if count_a!=1 or count_b!=1:raise ValueError('Each join endpoint needs exactly two boundary connections.')
     directions[key,n]=found[0]
  except ValueError as err:
   if changed is None or n in changed:raise ValueError(label(d,n)+': '+str(err)) from err
   mesh={k:v for k,v in mesh.items() if k[0]!=n}
 for key,j in d['rigs']['morphed']['joins'].items():
  one=directions.get((key,j['parent']));two=directions.get((key,j['child']))
  if one and two and one==two and (changed is None or changed.intersection((j['parent'],j['child']))):
   raise ValueError('The two sides of a join must face away from each other.')
 items=list(mesh.items())
 for index,((n,i),first) in enumerate(items):
  for (other,k),second in items[index+1:]:
   if changed is not None and n not in changed and other not in changed:continue
   if overlap_area(first,second)>1e-5:raise ValueError(label(d,n)+' and '+label(d,other)+' would overlap.')
 return True

def edit_region_vertex(d,n,index,vertex,point=None,operation='move'):
 """Apply a contour edit only if the complete affected boundary stays valid."""
 shapes=d['rigs']['morphed']['shapes'];before=copy.deepcopy(shapes[n]);poly=shapes[n][index]
 if operation=='remove' and len(poly)<=3:return False,'Keep at least three points, or clear the detached outline.'
 if operation=='insert':poly.insert(vertex,list(point))
 elif operation=='remove':poly.pop(vertex)
 else:poly[vertex]=list(point)
 try:validate_regions(d,{n})
 except ValueError as err:
  shapes[n]=before;return False,str(err)
 return True,''

def edit_join_endpoint(d,key,end,point):
 shapes=d['rigs']['morphed']['shapes'];j=d['rigs']['morphed']['joins'][key]
 affected={j['parent'],j['child']};before={n:copy.deepcopy(shapes.get(n,[])) for n in affected};old=list(j[end])
 move_join(d,key,end,point)
 try:validate_regions(d,affected)
 except ValueError as err:
  shapes.update(before);j[end]=old;return False,str(err)
 return True,''

def repair_region_boundaries(d):
 """Repair older loose endpoint order without dropping traced ordinary vertices.

 Keep a persisted copy of the original geometry, and never apply a repair that
 would introduce a crossing, discard a join, or create overlapping interiors.
 """
 rig=d['rigs']['morphed'];shapes=rig['shapes'];before=copy.deepcopy(shapes);old_joins=copy.deepcopy(rig['joins'])
 try:validate_regions(d);return []
 except ValueError:pass
 repaired=[]
 if not rig.get('boundaryVersion'):
  # Only migrate untouched old template lines. Hand-positioned joins retain
  # their exact coordinates; the user's original geometry is backed up below.
  for key,j in list(rig['joins'].items()):
   r=d['bones'][j['child']];a=d['pins'][r['joint']];b=d['pins'][r['end']];dx,dy=sub(b,a);length=math.hypot(dx,dy) or 1;radius=max(a[2]*1.25,min(d['size'])*.018,2)
   old_a=[a[0]-dy/length*radius,a[1]+dx/length*radius];old_b=[a[0]+dy/length*radius,a[1]-dx/length*radius]
   if same(j['a'],old_a) and same(j['b'],old_b):
    replacement=default_join(d,j['child']);move_join(d,key,'a',replacement['a']);move_join(d,key,'b',replacement['b']);repaired.extend((j['parent'],j['child']))
 directions=boundary_directions(d)
 try:
  for n in names(d):
   polys=shapes.get(n,[])
   if not polys or len(polys[0])<3:continue
   incident=list(joins_for(d,n).values());points=[]
   for point in polys[0]:
    if not any(same(point,j[e]) for j in incident for e in ('a','b')) and not any(same(point,p) for p in points):points.append(point)
   # Already-valid cycles retain their traced concavity and point order.
   try:
    triangulate(polys[0])
    if all(edge_direction(polys[0],j['a'],j['b'])==directions[j['child']]*(1 if j['parent']==n else -1) for j in incident):continue
   except ValueError:pass
   shapes[n][0]=region_polygon(d,n,points,directions);repaired.append(n)
  validate_regions(d)
 except ValueError:
  shapes.clear();shapes.update(before);rig['joins'].clear();rig['joins'].update(old_joins);return []
 if repaired:
  rig.setdefault('boundaryRepairBackup',{'shapes':before,'joins':old_joins});rig['boundaryVersion']=1
 return list(dict.fromkeys(repaired))

def replace_seam(polygons,old,new):
 pairs=[(old['a'],new['a']),(old['b'],new['b'])]
 if sum(math.dist(a,b) for a,b in pairs)>math.dist(old['a'],new['b'])+math.dist(old['b'],new['a']):pairs=[(old['a'],new['b']),(old['b'],new['a'])]
 return [[list(next((b for a,b in pairs if math.dist(point,a)<1e-6),point)) for point in poly] for poly in polygons]

def clip_region(poly,center,direction,side):
 """Clip a contour against the perpendicular plane through a new joint."""
 def distance(p):return side*sum(x*y for x,y in zip(sub(p,center),direction))
 result=[]
 for a,b in zip(poly,poly[1:]+poly[:1]):
  da,db=distance(a),distance(b)
  if da>=-1e-8:result.append(list(a))
  if (da<0<db) or (db<0<da):
   t=da/(da-db);result.append([a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t])
 return result

def set_falloff(d,key,parent,child):
 if not all(math.isfinite(v) and v>=0 for v in (parent,child)):raise ValueError('Falloff must be zero or a positive number of source pixels.')
 j=d['rigs']['morphed']['joins'][key];j['falloff']={j['parent']:parent,j['child']:child}

def segment_distance(p,a,b):
 dx,dy=sub(b,a);t=max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/(dx*dx+dy*dy or 1)))
 return math.dist(p,(a[0]+t*dx,a[1]+t*dy))

def seam_point(d,states,j,p):
 par,child=j['parent'],j['child'];fp=j['falloff'].get(par,0);fc=j['falloff'].get(child,0)
 # A side with zero falloff stays rigid. The other side conforms to its line.
 fraction=fp/(fp+fc) if fp+fc else 1
 angle=states[par][1]+(states[child][1]-states[par][1])*fraction
 pivot=d['pins'][d['bones'][child]['joint']]
 return plus(states[child][0],rot(*sub(p,pivot),angle))

def deform_point(d,states,n,p,incident=None):
 base=toworld(d,states,n,p);dx=dy=total=0.
 for j in (incident if incident is not None else joins_for(d,n).values()):
  falloff=j['falloff'].get(n,0)
  if falloff<=0:continue
  distance=segment_distance(p,j['a'],j['b'])
  if distance>=falloff:continue
  t=1-distance/falloff;weight=t*t*(3-2*t)
  target=seam_point(d,states,j,p)
  if distance<1e-8:return target
  weight=weight/max(1e-9,1-weight)
  dx+=(target[0]-base[0])*weight;dy+=(target[1]-base[1])*weight;total+=weight
 return base[0]+dx/(1+total),base[1]+dy/(1+total)

def _cross(a,b,c):return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])

def _on_segment(p,a,b):
 return abs(_cross(a,b,p))<1e-8 and min(a[0],b[0])-1e-8<=p[0]<=max(a[0],b[0])+1e-8 and min(a[1],b[1])-1e-8<=p[1]<=max(a[1],b[1])+1e-8

def _crossed(a,b,c,e):
 x,y,z,w=_cross(a,b,c),_cross(a,b,e),_cross(c,e,a),_cross(c,e,b)
 return x*y<0 and z*w<0 or any((_on_segment(c,a,b),_on_segment(e,a,b),_on_segment(a,c,e),_on_segment(b,c,e)))

def triangulate(poly):
 """Ear clipping supports editable concave regions; reject crossed outlines."""
 points=[]
 for p in poly:
  if not points or math.dist(points[-1],p)>1e-7:points.append(tuple(p))
 if len(points)>1 and math.dist(points[0],points[-1])<1e-7:points.pop()
 if len(points)<3:return []
 for i,a in enumerate(points):
  b=points[(i+1)%len(points)]
  for k in range(i+2,len(points)):
   if i==0 and k==len(points)-1:continue
   if _crossed(a,b,points[k],points[(k+1)%len(points)]):raise ValueError('A Morphed outline crosses itself. Move its vertices apart before posing.')
 area=sum(a[0]*b[1]-a[1]*b[0] for a,b in zip(points,points[1:]+points[:1]))
 if abs(area)<1e-8:raise ValueError('A Morphed region needs three non-collinear points.')
 if area<0:points.reverse()
 result=[]
 while len(points)>3:
  for i,b in enumerate(points):
   a=points[i-1];c=points[(i+1)%len(points)]
   cross=_cross(a,b,c)
   if cross<=1e-8:continue
   if any(_cross(a,b,p)>=-1e-8 and _cross(b,c,p)>=-1e-8 and _cross(c,a,p)>=-1e-8 for k,p in enumerate(points) if k not in ((i-1)%len(points),i,(i+1)%len(points))):continue
   result.append((a,b,c));points.pop(i);break
  else:raise ValueError('A Morphed outline crosses itself. Move its vertices apart before posing.')
 if len(points)==3:result.append(tuple(points))
 return result

def _subdivide(triangle,levels):
 if levels<=0:
  yield triangle;return
 a,b,c=triangle;ab=((a[0]+b[0])/2,(a[1]+b[1])/2);bc=((b[0]+c[0])/2,(b[1]+c[1])/2);ca=((c[0]+a[0])/2,(c[1]+a[1])/2)
 for t in ((a,ab,ca),(ab,b,bc),(ca,bc,c),(ab,bc,ca)):yield from _subdivide(t,levels-1)

def _paint_triangle(canvas,tile,origin,neutral,posed):
 l=max(0,math.floor(min(p[0] for p in posed)));t=max(0,math.floor(min(p[1] for p in posed)))
 r=min(canvas.width,math.ceil(max(p[0] for p in posed))+1);b=min(canvas.height,math.ceil(max(p[1] for p in posed))+1)
 if r<=l or b<=t:return
 a,c,e=posed;det=_cross(a,c,e)
 if abs(det)<1e-8:return
 u,v,w=[sub(p,origin) for p in neutral]
 coeff=[]
 for axis in (0,1):
  ac=v[axis]-u[axis];ae=w[axis]-u[axis]
  x=(ac*(e[1]-a[1])-ae*(c[1]-a[1]))/det;y=((c[0]-a[0])*ae-(e[0]-a[0])*ac)/det
  coeff.extend((x,y,u[axis]+x*(l-a[0])+y*(t-a[1])))
 patch=tile.transform((r-l,b-t),Image.Transform.AFFINE,tuple(coeff),Image.Resampling.BICUBIC).convert('RGBA')
 mask=Image.new('L',patch.size);ImageDraw.Draw(mask).polygon([(p[0]-l,p[1]-t) for p in posed],fill=255)
 canvas.paste(patch,(l,t),mask)

def render_morphed(d,arts,size,scale=1,offset=(0,0)):
 out=Image.new('RGBA',size);states=world(d)
 for n in draw_order(d,d['pose']):
  if n not in arts:continue
  tile,origin=arts[n];tile=tile.convert('RGBa')  # Premultiply once, rather than recopying the whole tile for each triangle.
  layer=Image.new('RGBA',size);incident=list(joins_for(d,n).values());cache={}
  def project(p):
   if p not in cache:
    q=deform_point(d,states,n,p,incident);cache[p]=(q[0]*scale+offset[0],q[1]*scale+offset[1])
   return cache[p]
  for poly in d['shapes'].get(n,[]):
   for triangle in triangulate(poly):
    longest=max(math.dist(a,b) for a,b in zip(triangle,triangle[1:]+triangle[:1]))
    # Bound screen error and resolve the smallest nonzero falloff in source pixels.
    radii=[j['falloff'].get(n,0) for j in incident if j['falloff'].get(n,0)>0]
    step=max(3,min(18/max(scale,.025),min(radii,default=60)/3))
    levels=max(0,min(8,math.ceil(math.log2(max(1,longest/step)))))
    def adaptive(tri,depth):
     left=min(p[0] for p in tri);right=max(p[0] for p in tri);top=min(p[1] for p in tri);bottom=max(p[1] for p in tri)
     near=any(j['falloff'].get(n,0)>0 and abs(states[j['child']][1]-states[j['parent']][1])>1e-8 and
              right>=min(j['a'][0],j['b'][0])-j['falloff'][n] and left<=max(j['a'][0],j['b'][0])+j['falloff'][n] and
              bottom>=min(j['a'][1],j['b'][1])-j['falloff'][n] and top<=max(j['a'][1],j['b'][1])+j['falloff'][n] for j in incident)
     if depth<=0 or not near:
      yield tri;return
     for child in _subdivide(tri,1):yield from adaptive(child,depth-1)
    for tri in adaptive(triangle,levels):_paint_triangle(layer,tile,origin,tri,[project(p) for p in tri])
  out.alpha_composite(layer)
 return out
