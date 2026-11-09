"""Wayward puppet format & compositor. Coordinates use source pixels; clockwise is positive."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageChops,ImageStat, ImageOps
import json, math, hashlib, os, tempfile, shutil, copy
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
 return {'angles':dict.fromkeys(NAMES,0),'move':[0,0],'rear_hang':1.0,'right_arm':'front','left_arm':'front','near_leg':'left'}
def template(box,facing):
 x,y,r,b=box;w,h=r-x,b-y
 # Fractions of an upright human silhouette bounding box.
 norm={'root':(.50,.48,0),'collar':(.5,.19,.019),'skull':(.5,.145,.020),'hair_front':(.5,.065,0),'hair_back':(.50,.083,0)}
 for s,m in [('right',-1),('left',1)]:
  if facing=='back':m=-m
  for j,dx,dy,rad in [('shoulder',.23,.218,.030),('elbow',.285,.385,.024),('wrist',.38,.506,.014),('hip',.118,.49,.036),('knee',.140,.693,.028),('ankle',.162,.882,.017)]:
   norm[s+'_'+j]=(.5+m*dx,dy,rad)
 return {k:[round(x+w*a,2),round(y+h*c,2),round(min(h,w*3)*rad,1)] for k,(a,c,rad) in norm.items()}
def fresh(src,facing='front'):
 box=src.getchannel('A').getbbox() or (0,0,*src.size)
 return dict(format=1,size=list(src.size),facing=facing,pins=template(box,facing),shapes={n:[] for n in NAMES},limits={n:[-p[2],p[2]] for n,p in PARTS.items()},pose=defaultpose(),lastCut='',baseline={})
def geomkey(d):
 return hashlib.sha256(json.dumps([d['pins'],d['shapes'],d['size']],sort_keys=True).encode()).hexdigest()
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
 ids=Image.new('L',src.size);dr=ImageDraw.Draw(ids)
 for n in order():
  for poly in d['shapes'][n]:
   if len(poly)>=3:dr.polygon([tuple(p) for p in poly],fill=NAMES.index(n)+1)
 return ids
def coverage(src,d):
 return ImageChops.multiply(src.getchannel('A'),masks(src,d).point(lambda n:0 if n else 255))
def build_piece(src,d,ids,n):
 idx=NAMES.index(n)+1; alpha=ImageChops.multiply(src.getchannel('A'),ids.point(lambda v:255 if v==idx else 0))
 if not alpha.getbbox():return None
 visible=src.copy();visible.putalpha(alpha);out=Image.new('RGBA',src.size);rootpin=PARTS[n][1]
 joints=([rootpin] if PARTS[n][0] else [])+[j for child,(par,j,_) in PARTS.items() if par==n and any(len(g)>=3 for g in d['shapes'][child])]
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
  patch=(x-r,y-r,x+r+1,y+r+1);other=ids.crop(patch).point(lambda v:255 if v and v!=idx else 0)
  sampled=src.crop(patch);cap.paste(sampled,(0,0),ImageChops.multiply(other,sampled.getchannel('A')))
  cap.putalpha(disc.resize((bb,bb),Image.Resampling.LANCZOS));out.alpha_composite(cap,(x-r,y-r))
 tabs=ImageChops.subtract(out.getchannel('A'),alpha);out.alpha_composite(visible);return out,tabs
def cut(folder,src,d):
 if not any(len(p)>=3 for shapes in d['shapes'].values() for p in shapes):raise ValueError('Trace at least one part first (three or more points).')
 ids=masks(src,d)
 if not ImageChops.multiply(ids.point(lambda x:255 if x else 0),src.getchannel('A')).getbbox():raise ValueError('The outlines cover no painted pixels.')
 for name in ['pieces','generated','tabs']:(folder/name).mkdir(exist_ok=True)
 kept=[];found=0
 for n in NAMES:
  dst=folder/'pieces'/(n+'.png');gen=folder/'generated'/(n+'.png');tab=folder/'tabs'/(n+'.png')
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
 d['lastCut']=geomkey(d);dump(folder/'puppet.json',d);return found,kept
def layers(folder,d):
 data={}
 for n in NAMES:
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
 states={};pose=d['pose']
 for n,(parent,j,_) in PARTS.items():
  p=d['pins'][j][:2];ang=max(d['limits'][n][0],min(d['limits'][n][1],pose['angles'][n]))
  if parent:
   q,a=states[parent];base=d['pins'][PARTS[parent][1]][:2];q=plus(q,rot(*sub(p,base),a))
   if n=='rear_hair':a*=1-pose['rear_hang']
   states[n]=(q,a+ang)
  else:states[n]=(plus(p,pose['move']),ang)
 return states
def toworld(d,states,n,p):
 q,a=states[n];return plus(q,rot(*sub(p,d['pins'][PARTS[n][1]]),a))
def bounds(d,layers_,states):
 pts=[]
 for n,(im,(x,y)) in layers_.items():
  pts.extend(toworld(d,states,n,p) for p in [(x,y),(x+im.width,y),(x,y+im.height),(x+im.width,y+im.height)])
 if not pts:return 0,0,*d['size']
 return math.floor(min(x for x,y in pts)),math.floor(min(y for x,y in pts)),math.ceil(max(x for x,y in pts)),math.ceil(max(y for x,y in pts))
def render(d,arts,size,scale=1,offset=(0,0)):
 """Screen-space clipped patches keep interactive poses quick even for large paintings."""
 out=Image.new('RGBA',size);sts=world(d)
 for n in order(d['pose']):
  if n not in arts:continue
  tile,(ox,oy)=arts[n];q,a=sts[n];px,py=d['pins'][PARTS[n][1]][:2];sx=q[0]*scale+offset[0];sy=q[1]*scale+offset[1]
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
 # Only replace the managed export directory after all files are ready.
 tmp=Path(tempfile.mkdtemp(dir=folder,prefix='.rig-'));dest=folder/'rig';old=folder/'.rig-previous'
 try:
  parts=[]
  for n,(parent,j,_) in PARTS.items():
   im,origin=arts.get(n,(None,(0,0)));sockets={joint:list(sub(d['pins'][joint],origin)) for joint in [j]+[v[1] for k,v in PARTS.items() if v[0]==n]}
   if im is not None:im.save(tmp/(n+'.png'))
   parts.append(dict(id=n,parent=parent,joint=j,art=n+'.png' if im is not None else None,origin=origin,pivot=sockets[j],size=list(im.size) if im is not None else [0,0],sockets=sockets))
  dump(tmp/'rig.json',dict(format=1,canvas=d['size'],pins=d['pins'],limits=d['limits'],parts=parts,neutralDrawOrder=order(),poseDrawOrder=order(d['pose']),pose=d['pose']))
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
