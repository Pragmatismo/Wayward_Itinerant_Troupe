#!/usr/bin/env python3
"""Wayward • Puppet Cutter — a local cut-paper rigging desk."""
import tkinter as tk
from tkinter import ttk,filedialog,messagebox
from PIL import ImageTk
from puppet import *
import sys,subprocess
PAPER='#f4f0e5';CARD='#fbf8ef';INK='#29423b';MUTED='#59675e';BRASS='#b47625';MINT='#5b9e88'
def runfolder(path):
 if sys.platform.startswith('win'):os.startfile(path)
 else:subprocess.Popen(['open' if sys.platform=='darwin' else 'xdg-open',str(path)])
class Desk:
 def __init__(self,root,project=None):
  self.r=root;root.title('Wayward · Puppet Cutter');root.geometry('%dx%d'%(min(1410,root.winfo_screenwidth()-28),min(870,root.winfo_screenheight()-65)));root.minsize(760,550)
  style=ttk.Style();style.theme_use('clam');style.configure('.',font=('TkDefaultFont',10),background=PAPER,foreground=INK);style.configure('Title.TLabel',font=('Georgia',21,'bold'));style.configure('Section.TLabel',font=('Georgia',14,'bold'))
  self.mode='Pins';self.sel='torso';self.shape=0;self.folder=None;self.d=None;self.arts={};self.dirty=False;self.hist=[];self.future=[];self.drag=None;self.box=False;self.scale=1.;self.off=[0,0];self.pending=None;self.fit_pending=True;self.freeze=False;self.tintcache=None;self.coverimg=None
  top=ttk.Frame(root,padding=(11,7));top.pack(fill='x');ttk.Label(top,text='Wayward',style='Title.TLabel').pack(side='left');ttk.Label(top,text='   /   PUPPET CUTTER').pack(side='left')
  self.project=tk.StringVar();ttk.Label(top,textvariable=self.project).pack(side='left',padx=14)
  def button(parent,txt,fn,**kwargs):
   b=ttk.Button(parent,text=txt,command=lambda:self.safe(fn));b.pack(**kwargs);return b
  self.btn=button
  for name,fn in [('Save project',self.save),('Open…',self.open),('New image…',self.new)]:button(top,name,fn,side='right',padx=2)
  self.msg=tk.StringVar(value='');ttk.Label(root,textvariable=self.msg,padding=(12,5)).pack(side='bottom',fill='x')
  main=ttk.Frame(root,padding=(10,0,10,0));main.pack(fill='both',expand=True)
  side=ttk.Frame(main,width=270,padding=(8,4));side.pack(side='right',fill='y');side.pack_propagate(False)
  left=ttk.Frame(main);left.pack(side='left',fill='both',expand=True)
  bar=ttk.Frame(left);bar.pack(fill='x',pady=4);self.modevar=tk.StringVar(value=self.mode)
  for i,m in enumerate(['Pins','Outlines','Pose']):ttk.Radiobutton(bar,text=str(i+1)+'  '+m,value=m,variable=self.modevar,command=lambda m=m:self.safe(lambda:self.switch(m)),style='Toolbutton').pack(side='left',padx=1)
  for t,cmd in [('Fit',self.fit),('+',lambda:self.zoom(1.3)),('−',lambda:self.zoom(1/1.3))]:button(bar,t,cmd,side='right')
  self.canvas=c=tk.Canvas(left,bg='#e5e1d4',highlightthickness=1,highlightbackground='#b8beae',takefocus=True);c.pack(fill='both',expand=True)
  for event,fn in [('<Button-1>',self.down),('<B1-Motion>',self.motion),('<ButtonRelease-1>',self.up),('<Button-3>',self.erase),('<Button-2>',self.panstart),('<B2-Motion>',self.pan),('<MouseWheel>',lambda e:self.zoom(1.18 if e.delta>0 else 1/1.18,e)),('<Button-4>',lambda e:self.zoom(1.18,e)),('<Button-5>',lambda e:self.zoom(1/1.18,e))]:c.bind(event,lambda e,f=fn:self.safe(lambda:f(e)))
  c.bind('<Configure>',lambda e:self.later())
  foot=ttk.Frame(left);foot.pack(fill='x',pady=4)
  self.btn(foot,'Undo',lambda:self.undo(False),side='left');self.btn(foot,'Redo',lambda:self.undo(True),side='left')
  self.btn(foot,'Cut / update pieces',self.build,side='right');self.btn(foot,'Pieces folder ↗',self.showfolder,side='right')
  ttk.Label(side,text='Rig inspector',style='Section.TLabel').pack(anchor='w')
  self.selvar=tk.StringVar(value=title(self.sel));self.part=ttk.Combobox(side,textvariable=self.selvar,state='readonly',values=[title(k) for k in PARTS]);self.part.pack(fill='x',pady=(6,2));self.part.bind('<<ComboboxSelected>>',lambda e:self.select(NAMES[self.part.current()]))
  self.hint=tk.StringVar();ttk.Label(side,textvariable=self.hint,wraplength=240,justify='left').pack(fill='x',pady=6)
  self.panel=ttk.Frame(side);self.panel.pack(fill='x')
  self.viz=tk.BooleanVar(value=True);self.unassigned=tk.BooleanVar();self.snap_on=tk.BooleanVar(value=True);self.showtabs=tk.BooleanVar()
  self.limitlo=tk.StringVar();self.limithi=tk.StringVar();self.entry=tk.StringVar()
  self.selinfo=tk.StringVar();self.ref=tk.StringVar(value='Source')
  ttk.Separator(side).pack(fill='x',pady=8);ttk.Label(side,textvariable=self.selinfo,wraplength=240,justify='left').pack(fill='x')
  root.protocol('WM_DELETE_WINDOW',lambda:self.close());root.bind('<Control-s>',lambda e:self.safe(self.save));root.bind('<Control-z>',lambda e:self.undo(False));root.bind('<Control-y>',lambda e:self.undo(True));root.bind('<Escape>',lambda e:self.escape())
  # Seed a working copy. The shipped reference always remains available.
  work=Path(project).expanduser().resolve() if project else ROOT/'projects'/'First puppet'
  if project and work.is_file():work=work.parent
  if not project and not (work/'puppet.json').exists():
   if work.exists() and any(work.iterdir()):work=Path(tempfile.mkdtemp(prefix='wayward-demo-'))
   shutil.copytree(ROOT/'sample',work,dirs_exist_ok=True)
  self.load(work);self.switch('Pose' if self.arts and self.d['lastCut']==geomkey(self.d) else 'Pins')
 def safe(self,fn):
  try:return fn()
  except Exception as e:messagebox.showerror('Puppet Cutter',str(e),parent=self.r)
 def note(self,s):self.msg.set(s)
 def close(self):
  if self.proceed():self.r.destroy()
 def proceed(self):
  if not self.dirty:return True
  ans=messagebox.askyesnocancel('Save changes?','Save the current pins, outlines and pose before leaving?')
  if ans:self.save()
  return ans is not None
 def invalidate(self):
  self.coverimg=None;self.tintcache=None
 def push(self):
  self.hist.append(copy.deepcopy({k:self.d[k] for k in ('pins','shapes','limits','pose')}));self.hist=self.hist[-60:];self.future.clear()
 def changed(self):
  self.dirty=True;self.project.set(self.folder.name+'  •');self.invalidate()
 def undo(self,redo):
  if not self.d:return
  a,b=(self.future,self.hist) if redo else (self.hist,self.future)
  if not a:return
  b.append(copy.deepcopy({k:self.d[k] for k in ('pins','shapes','limits','pose')}));self.d.update(a.pop());self.changed()
  if self.mode=='Pose' and self.d['lastCut']!=geomkey(self.d):self.mode='Outlines';self.modevar.set(self.mode)
  self.controls();self.later()
 def escape(self):
  self.box=False;self.drag=None;self.note('Selection cancelled.');self.later()
 def save(self):
  dump(self.folder/'puppet.json',self.d);self.dirty=False;self.project.set(self.folder.name);self.note('Saved '+str(self.folder/'puppet.json'))
 def new(self):
  if not self.proceed():return
  file=filedialog.askopenfilename(title='Select one upright character painting',filetypes=[('Character images','*.png *.jpg *.jpeg *.webp *.PNG *.JPG'),('All files','*')])
  if not file:return
  im=source(file)
  folder=filedialog.askdirectory(title='Choose or create an EMPTY project folder',mustexist=False)
  if not folder:return
  f=messagebox.askyesnocancel('Anatomical left and right','Is this a FRONT view?\nYes = front; No = back; Cancel = stop.')
  if f is None:return
  create(Path(folder),im,'front' if f else 'back');self.load(Path(folder));self.switch('Pins');self.note('Template placed. Use “Fit template to box” if the painting has a background.')
 def open(self):
  if not self.proceed():return
  p=filedialog.askopenfilename(title='Open puppet.json',filetypes=[('Puppet project','puppet.json'),('JSON','*.json')])
  if p:self.load(Path(p).parent);self.switch('Pins')
 def load(self,folder):
  d=read(folder/'puppet.json')
  if d.get('format')!=1 or not all(n in d.get('shapes',{}) for n in NAMES):raise ValueError('Open a Puppet Cutter project (puppet.json).')
  img=source(folder/'source.png')
  if list(img.size)!=d['size']:raise ValueError('Source size differs from the project.')
  arts=layers(folder,d);self.folder=folder;self.d=d;self.src=img;self.arts=arts;self.hist.clear();self.future.clear();self.dirty=False;self.invalidate();self.project.set(folder.name);self.fit_pending=True;self.sel='torso';self.selvar.set(title(self.sel));self.shape=0
 def showfolder(self):
  p=self.folder/'pieces'
  if not p.is_dir():raise ValueError('Cut pieces first.')
  runfolder(p)
 def build(self):
  cnt,kept=cut(self.folder,self.src,self.d);self.arts=layers(self.folder,self.d);self.invalidate();export(self.folder,self.d,self.arts);self.save();self.later();self.details()
  self.note(f'Cut {cnt} parts. Cropped rig exported.'+(' Preserved external edits: '+', '.join(kept) if kept else ' Full-canvas PNGs are in pieces/.'))
 def reload(self):
  fresh=layers(self.folder,self.d)
  if not fresh:raise ValueError('No painted PNGs found in pieces/.')
  self.arts=fresh;self.tintcache=None;self.later();self.note('Reloaded painted pieces. Pose and pins retained. Export rig to refresh cropped game art.')
 def deliver(self):
  if self.d['lastCut']!=geomkey(self.d):raise ValueError('Update the cuts before exporting this rig.')
  self.reload();p=export(self.folder,self.d,self.arts);self.save();self.note('Exported '+str(p/'rig.json'))
 def posepng(self):
  path=filedialog.asksaveasfilename(title='Save transparent posed character',defaultextension='.png',filetypes=[('PNG','*.png')],initialfile='posed-puppet.png')
  if path:
   x,y,r,b=bounds(self.d,self.arts,world(self.d));w,h=r-x+8,b-y+8
   if w*h>30000000:raise ValueError('Pose extends too far. Move parts closer together.')
   render(self.d,self.arts,(w,h),1,(4-x,4-y)).save(path);self.note('Saved the current posed portrait.')
 def switch(self,m):
  self.drag=None;self.box=False
  if m=='Pose' and (not self.arts or self.d['lastCut']!=geomkey(self.d)):
   self.modevar.set(self.mode)
   if not messagebox.askyesno('Update puppet pieces?','The cuts are new or changed. Build them now? Externally edited PNGs are preserved.'):return
   self.build()
  self.mode=m;self.modevar.set(m);self.controls();self.later()
 def select(self,n):
  self.sel=n;self.selvar.set(title(n));self.shape=0;self.controls();self.later()
 def controls(self):
  for ch in self.panel.winfo_children():ch.destroy()
  p=self.panel;m=self.mode;self.selvar.set(title(self.sel));self.freeze=True
  def lab(t):ttk.Label(p,text=t).pack(anchor='w',pady=(5,1))
  def btn(t,fn):self.btn(p,t,fn,fill='x',pady=2)
  def toggle(t,var):ttk.Checkbutton(p,text=t,variable=var,command=self.later).pack(anchor='w')
  def num(t,value,fn):
   lab(t);row=ttk.Frame(p);row.pack(fill='x');self.entry.set(str(round(value,2)));w=ttk.Entry(row,textvariable=self.entry,width=10);w.pack(side='left',expand=True,fill='x');self.btn(row,'Apply',fn,side='right');w.bind('<Return>',lambda e:self.safe(fn))
  self.hint.set({'Pins':'Drag a pin to move the shared connection. Drag its gold square handle to resize the circle. Both pieces use this pin.','Outlines':'Click around the part to trace; the third point closes the polygon. Drag a node to refine it. Shift-click an edge to insert; right-click a node to remove.','Pose':'Choose or click a painted piece, then drag it around its pin. Drag the torso to move the whole puppet. Use the angle box for precise poses.'}[m])
  if m=='Pins':
   if self.sel!='torso':num('Connection radius · source pixels',self.pin()[2],self.radius)
   else:lab('Torso root · no connecting tab')
   lab('Rotation limits · degrees from neutral')
   row=ttk.Frame(p);row.pack(fill='x');lo,hi=self.d['limits'][self.sel];self.limitlo.set(str(lo));self.limithi.set(str(hi))
   for v in [self.limitlo,self.limithi]:ttk.Entry(row,textvariable=v,width=5).pack(side='left',padx=1)
   self.btn(row,'Set',self.limits,side='right')
   btn('Fit template to box…',self.boxmode)
  elif m=='Outlines':
   shapes=self.d['shapes'][self.sel];self.shape=min(self.shape,max(0,len(shapes)-1))
   lab('Outline within this part')
   combo=ttk.Combobox(p,state='readonly',values=[f'Outline {i+1}  ·  {len(poly)} points' for i,poly in enumerate(shapes)] or ['Outline 1  ·  empty']);combo.pack(fill='x');combo.current(self.shape);combo.bind('<<ComboboxSelected>>',lambda e:self.change_shape(combo.current()))
   btn('Add another outline',self.addshape);btn('Clear this outline…',self.clearshape)
   toggle('Snap to other outlines',self.snap_on);toggle('Highlight unassigned pixels',self.unassigned)
  else:
   num('Local rotation · clockwise degrees',self.d['pose']['angles'][self.sel],self.angle)
   toggle('Show joint pins',self.viz);toggle('Highlight generated tab areas',self.showtabs)
   if self.sel=='rear_hair':
    self.hangvar=tk.BooleanVar(value=bool(self.d['pose']['rear_hang']));ttk.Checkbutton(p,text='Keep rear hair hanging down',variable=self.hangvar,command=lambda:self.poseflag('rear_hang',int(self.hangvar.get()))).pack(anchor='w')
   for k,opts in [('right_arm',['front','back']),('left_arm',['front','back']),('near_leg',['left','right'])]:
    row=ttk.Frame(p);row.pack(fill='x',pady=2);ttk.Label(row,text=title(k)).pack(side='left');w=ttk.Combobox(row,state='readonly',width=8,values=opts);w.pack(side='right');w.set(self.d['pose'][k]);w.bind('<<ComboboxSelected>>',lambda e,w=w,k=k:self.poseflag(k,w.get()))
   btn('Neutral pose',self.neutral);btn('Reload edited PNGs',self.reload);btn('Export cropped rig',self.deliver);btn('Save posed PNG…',self.posepng)
  self.freeze=False;self.details()
 def pin(self):return self.d['pins'][PARTS[self.sel][1]]
 def details(self):
  if not self.d:return
  par,j,_=PARTS[self.sel];p=self.pin();n=sum(any(len(poly)>=3 for poly in ss) for ss in self.d['shapes'].values())
  self.selinfo.set(f'{title(self.sel)}  •  {title(j)} pin\nParent: {title(par) if par else "none (root)"}\nNeutral: {p[0]:.1f}, {p[1]:.1f} px   •   radius {p[2]:.1f}\n{n} of {len(NAMES)} parts traced\n\nWheel to zoom · middle-drag to pan')
 def number(self,txt):
  n=float(txt)
  if not math.isfinite(n):raise ValueError('Use a finite number.')
  return n
 def radius(self):
  v=self.number(self.entry.get());self.push();self.pin()[2]=max(0,min(v,min(self.d['size'])/2));self.changed();self.controls();self.later()
 def limits(self):
  lo=self.number(self.limitlo.get());hi=self.number(self.limithi.get())
  if not -180<=lo<=0<=hi<=180:raise ValueError('Use a minimum between −180 and 0 and maximum between 0 and 180.')
  self.push();self.d['limits'][self.sel]=[lo,hi];self.d['pose']['angles'][self.sel]=max(lo,min(hi,self.d['pose']['angles'][self.sel]));self.changed();self.controls();self.later()
 def angle(self):
  v=self.number(self.entry.get());self.push();self.setangle(v);self.changed();self.controls();self.later()
 def setangle(self,v):
  l,h=self.d['limits'][self.sel];self.d['pose']['angles'][self.sel]=round(max(l,min(v,h)),2)
 def poseflag(self,k,v):self.push();self.d['pose'][k]=v;self.changed();self.later()
 def neutral(self):self.push();self.d['pose']=defaultpose();self.changed();self.controls();self.later()
 def boxmode(self):
  self.box=True;self.note('Drag a box from top-left to bottom-right around the entire upright figure. Only the pin template is replaced.')
 def addshape(self):
  pp=self.d['shapes'][self.sel]
  if not pp or pp[-1]:self.push();pp.append([]);self.changed()
  self.shape=len(pp)-1;self.controls();self.later()
 def change_shape(self,i):self.shape=i;self.later()
 def clearshape(self):
  pp=self.d['shapes'][self.sel]
  if pp and messagebox.askyesno('Clear outline?','Remove this outline? Undo is available.'):
   self.push();pp.pop(self.shape);self.changed();self.controls();self.later()
 def cv(self,p):return p[0]*self.scale+self.off[0],p[1]*self.scale+self.off[1]
 def original(self,x,y):return (x-self.off[0])/self.scale,(y-self.off[1])/self.scale
 def fit(self):
  w,h=self.canvas.winfo_width(),self.canvas.winfo_height()
  if min(w,h)<10:return
  x,y,r,b=(0,0,*self.d['size'])
  if self.mode=='Pose' and self.arts:
   xx,yy,rr,bb=bounds(self.d,self.arts,world(self.d));x=min(x,xx);y=min(y,yy);r=max(r,rr);b=max(b,bb)
  self.scale=max(.025,min((w-34)/max(1,r-x),(h-34)/max(1,b-y)));self.off=[(w-(r+x)*self.scale)/2,(h-(b+y)*self.scale)/2];self.fit_pending=False;self.later()
 def zoom(self,f,e=None):
  x=e.x if e else self.canvas.winfo_width()/2;y=e.y if e else self.canvas.winfo_height()/2;p=self.original(x,y);self.scale=max(.025,min(18,self.scale*f));self.off=[x-p[0]*self.scale,y-p[1]*self.scale];self.later()
 def panstart(self,e):self.pan0=(e.x,e.y,*self.off)
 def pan(self,e):
  x,y,ox,oy=self.pan0;self.off=[ox+e.x-x,oy+e.y-y];self.later()
 def later(self):
  if self.pending is None:self.pending=self.r.after(16,self.draw)
 def pinpos(self,n,sts=None):
  return self.cv(sts[n][0] if sts else self.d['pins'][PARTS[n][1]])
 def draw(self):
  self.pending=None
  if not self.d:return
  c=self.canvas;w,h=c.winfo_width(),c.winfo_height()
  if min(w,h)<8:return
  if self.fit_pending:self.fit()
  c.delete('all');s=self.scale;ox,oy=self.off;sz=(w,h)
  if self.mode=='Pose':
   arts=self.arts
   if self.showtabs.get():
    if self.tintcache is None:
     self.tintcache={}
     for n,(im,(x,y)) in arts.items():
      f=self.folder/'tabs'/(n+'.png');mask=Image.open(f).convert('L').crop((x,y,x+im.width,y+im.height)) if f.exists() else Image.new('L',im.size)
      pink=Image.composite(Image.new('RGBA',im.size,'#f64096'),im,mask);pink.putalpha(im.getchannel('A'));self.tintcache[n]=(pink,(x,y))
    arts=self.tintcache
   pic=render(self.d,arts,sz,s,(ox,oy))
  else:
   src=self.src
   if self.mode=='Outlines' and self.unassigned.get():
    if self.coverimg is None:
     mask=coverage(src,self.d).point(lambda v:round(v*.65));self.coverimg=src.copy();self.coverimg.paste('#eb4f99',(0,0,*src.size),mask)
    src=self.coverimg
   pic=src.transform(sz,Image.Transform.AFFINE,(1/s,0,-ox/s,0,1/s,-oy/s),Image.Resampling.BILINEAR)
  self.tkimg=ImageTk.PhotoImage(pic);c.create_image(0,0,image=self.tkimg,anchor='nw')
  if self.mode!='Pose':
   x,y=self.cv((0,0));r,b=self.cv(self.d['size']);c.create_rectangle(x,y,r,b,outline='#aaa693',dash=(3,4))
  if self.mode=='Pins' or self.mode=='Pose' and self.viz.get():
   sts=world(self.d) if self.mode=='Pose' else None
   for n,(par,j,_) in PARTS.items():
    if par:c.create_line(*self.pinpos(par,sts),*self.pinpos(n,sts),fill='#3e7770',width=1,dash=(4,3))
   for n in [i for i in NAMES if i!=self.sel]+[self.sel]:
    x,y=self.pinpos(n,sts);col=BRASS if n==self.sel else INK;r=self.d['pins'][PARTS[n][1]][2]*s
    if self.mode=='Pins' and r>0:c.create_oval(x-r,y-r,x+r,y+r,outline=col,width=2 if n==self.sel else 1)
    c.create_oval(x-3,y-3,x+3,y+3,fill='#fff5ca',outline=col,width=2)
    if n==self.sel and self.mode=='Pins' and n!='torso':
     c.create_rectangle(x+max(9,r)-4,y-4,x+max(9,r)+4,y+4,fill='#ffd07c',outline=INK)
  if self.mode=='Outlines':
   for n in [i for i in NAMES if i!=self.sel]+[self.sel]:
    for idx,pp in enumerate(self.d['shapes'][n]):
     flat=[self.cv(p) for p in pp];active=n==self.sel and self.shape==idx
     if len(pp)>=2:c.create_line(*sum((list(a) for a in flat+([flat[0]] if len(flat)>=3 else [])),[]),fill=('#e39428' if active else '#438876'),width=2 if active else 1)
     if active:
      for x,y in flat:c.create_rectangle(x-3,y-3,x+3,y+3,fill='#fff4c8',outline='#6d4a11')
  if self.drag and self.drag[0]=='box':
   _,a,b=self.drag;c.create_rectangle(*a,*b,outline=BRASS,width=2,dash=(5,4))
 def nearest(self,seq,e,threshold):
  candidates=[(math.dist(self.cv(p),(e.x,e.y)),i) for i,p in enumerate(seq)]
  return min(candidates)[1] if candidates and min(candidates)[0]<=threshold else None
 def hitart(self,p):
  sts=world(self.d)
  for n in reversed(order(self.d['pose'])):
   if n not in self.arts:continue
   im,o=self.arts[n];q,a=sts[n];local=plus(self.d['pins'][PARTS[n][1]],rot(*sub(p,q),-a));x,y=map(math.floor,sub(local,o))
   if 0<=x<im.width and 0<=y<im.height and im.getpixel((x,y))[3]>25:return n
 def down(self,e):
  self.canvas.focus_set();p=self.original(e.x,e.y);sx,sy=e.x,e.y
  if self.box:self.drag=('box',(sx,sy),(sx,sy));return
  if self.mode=='Pins':
   x,y=self.pinpos(self.sel);r=self.pin()[2]*self.scale
   if self.sel!='torso' and math.dist((x+max(9,r),y),(sx,sy))<7:self.push();self.drag=('radius',);return
   if math.dist((x,y),(sx,sy))<=6:self.push();self.drag=('pin',);return
   idx=self.nearest([self.d['pins'][PARTS[n][1]][:2] for n in NAMES],e,12)
   if idx is not None:self.select(NAMES[idx]);self.push();self.drag=('pin',)
   return
  if self.mode=='Outlines':
   if not 0<=p[0]<self.src.width or not 0<=p[1]<self.src.height:return
   pp=self.d['shapes'][self.sel];self.push()
   if not pp:pp.append([])
   poly=pp[self.shape];idx=self.nearest(poly,e,8)
   if idx is None:
    pos=self.snap(p)
    if (e.state&1) and len(poly)>=2:
     def dist(i):
      a,b=poly[i],poly[(i+1)%len(poly)];dx,dy=sub(b,a);k=max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/(dx*dx+dy*dy or 1)));return math.dist(p,(a[0]+k*dx,a[1]+k*dy))
     idx=1+min(range(len(poly)),key=dist);poly.insert(idx,pos)
    else:poly.append(pos);idx=len(poly)-1
    self.changed()
   self.drag=('node',idx);self.later();return
  n=self.hitart(p)
  # A selected pivot remains accessible for root translation even when covered by art.
  if self.viz.get() and math.dist(self.pinpos(self.sel,world(self.d)),(sx,sy))<7:n=self.sel
  if n is None:n=self.sel  # a longer lever on empty paper gives finer rotation
  self.select(n);self.push();q=world(self.d)[n][0]
  self.drag=('move',p,list(self.d['pose']['move'])) if n=='torso' else ('turn',q,math.atan2(p[1]-q[1],p[0]-q[0]),self.d['pose']['angles'][n])
 def snap(self,p):
  if not self.snap_on.get():return [round(max(0,min(self.src.width-1,p[0])),1),round(max(0,min(self.src.height-1,p[1])),1)]
  best=None;dist=6/self.scale
  for n,ps in self.d['shapes'].items():
   if n==self.sel:continue
   for poly in ps:
    for pt in poly:
     v=math.dist(p,pt)
     if v<dist:best=pt;dist=v
  return list(best) if best is not None else [round(max(0,min(self.src.width-1,p[0])),1),round(max(0,min(self.src.height-1,p[1])),1)]
 def motion(self,e):
  if not self.drag:return
  k,*args=self.drag;p=self.original(e.x,e.y)
  if k=='box':self.drag=('box',args[0],(e.x,e.y));self.later();return
  if k=='pin':self.pin()[:2]=[round(max(0,min(n,q)),1) for n,q in zip(self.d['size'],p)]
  elif k=='radius':self.pin()[2]=round(max(0,min(min(self.d['size'])/2,math.dist(self.pin()[:2],p))),1);self.entry.set(str(self.pin()[2]))
  elif k=='node':self.d['shapes'][self.sel][self.shape][args[0]]=self.snap(p)
  elif k=='move':self.d['pose']['move']=list(plus(args[1],sub(p,args[0])))
  elif k=='turn':
   q,a,old=args
   if math.dist(q,p)<1:return
   delta=math.degrees(math.atan2(p[1]-q[1],p[0]-q[0])-a);self.setangle(old+(delta+180)%360-180);self.entry.set(str(self.d['pose']['angles'][self.sel]))
  self.changed();self.later()
 def up(self,e):
  if self.drag and self.drag[0]=='box':
   _,a,b=self.drag;a=self.original(*a);b=self.original(e.x,e.y)
   if min(abs(a[i]-b[i]) for i in (0,1))>8:
    self.push();self.d['pins']=template((min(a[0],b[0]),min(a[1],b[1]),max(a[0],b[0]),max(a[1],b[1])),self.d['facing']);self.changed()
   self.box=False
  self.drag=None;self.controls();self.later()
 def erase(self,e):
  if self.mode!='Outlines':return
  pp=self.d['shapes'][self.sel]
  if not pp:return
  poly=pp[self.shape];i=self.nearest(poly,e,10)
  if i is not None:self.push();poly.pop(i);self.changed();self.controls();self.later()
def main():
 root=tk.Tk()
 try:app=Desk(root,sys.argv[1] if len(sys.argv)>1 else None)
 except Exception as err:
  messagebox.showerror('Unable to open Puppet Cutter',str(err),parent=root);root.destroy();return
 root.mainloop()
if __name__=='__main__':main()
