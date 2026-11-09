#!/usr/bin/env python3
"""Wayward • Puppet Cutter — a local cut-paper rigging desk."""
import tkinter as tk
from tkinter import ttk,filedialog,messagebox,simpledialog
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
  self.mode='Skeleton';self.sel='torso';self.shape=0;self.folder=None;self.d=None;self.arts={};self.dirty=False;self.hist=[];self.future=[];self.drag=None;self.box=False;self.scale=1.;self.off=[0,0];self.pending=None;self.fit_pending=True;self.freeze=False;self.tintcache=None;self.coverimg=None;self.adding=None;self.join_sel=None
  self.show_bg=tk.BooleanVar(value=True);self.solid_segments=tk.BooleanVar(value=False);self.show_connectors=tk.BooleanVar(value=True);self.attach_end=tk.StringVar(value='End joint')
  top=ttk.Frame(root,padding=(11,7));top.pack(fill='x');ttk.Label(top,text='Wayward',style='Title.TLabel').pack(side='left');ttk.Label(top,text='   /   PUPPET CUTTER').pack(side='left')
  self.project=tk.StringVar();ttk.Label(top,textvariable=self.project).pack(side='left',padx=14)
  def button(parent,txt,fn,**kwargs):
   b=ttk.Button(parent,text=txt,command=lambda:self.safe(fn));b.pack(**kwargs);return b
  self.btn=button
  for name,fn in [('Save project',self.save),('Open…',self.open),('New image…',self.new)]:button(top,name,fn,side='right',padx=2)
  self.msg=tk.StringVar(value='');ttk.Label(root,textvariable=self.msg,padding=(12,5)).pack(side='bottom',fill='x')
  main=ttk.Frame(root,padding=(10,0,10,0));main.pack(fill='both',expand=True)
  sideframe=ttk.Frame(main,width=300);sideframe.pack(side='right',fill='y');sideframe.pack_propagate(False)
  scroller=tk.Canvas(sideframe,bg=PAPER,highlightthickness=0,width=282);scroll=ttk.Scrollbar(sideframe,orient='vertical',command=scroller.yview);scroll.pack(side='right',fill='y');scroller.pack(side='left',fill='both',expand=True);scroller.configure(yscrollcommand=scroll.set)
  side=ttk.Frame(scroller,padding=(8,4));window=scroller.create_window(0,0,window=side,anchor='nw');side.bind('<Configure>',lambda e:scroller.configure(scrollregion=scroller.bbox('all')));scroller.bind('<Configure>',lambda e:scroller.itemconfigure(window,width=e.width))
  left=ttk.Frame(main);left.pack(side='left',fill='both',expand=True)
  bar=ttk.Frame(left);bar.pack(fill='x',pady=4);self.modevar=tk.StringVar(value=self.mode)
  for i,m in enumerate(['Skeleton','Pins','Outlines','Pose']):ttk.Radiobutton(bar,text=str(i+1)+'  '+('Outline' if m=='Outlines' else m),value=m,variable=self.modevar,command=lambda m=m:self.safe(lambda:self.switch(m)),style='Toolbutton').pack(side='left',padx=1)
  for t,cmd in [('Fit',self.fit),('+',lambda:self.zoom(1.3)),('−',lambda:self.zoom(1/1.3))]:button(bar,t,cmd,side='right')
  self.canvas=c=tk.Canvas(left,bg='#e5e1d4',highlightthickness=1,highlightbackground='#b8beae',takefocus=True);c.pack(fill='both',expand=True)
  for event,fn in [('<Button-1>',self.down),('<B1-Motion>',self.motion),('<ButtonRelease-1>',self.up),('<Button-3>',self.erase),('<Button-2>',self.panstart),('<B2-Motion>',self.pan),('<MouseWheel>',lambda e:self.zoom(1.18 if e.delta>0 else 1/1.18,e)),('<Button-4>',lambda e:self.zoom(1.18,e)),('<Button-5>',lambda e:self.zoom(1/1.18,e))]:c.bind(event,lambda e,f=fn:self.safe(lambda:f(e)))
  c.bind('<Configure>',lambda e:self.later())
  foot=ttk.Frame(left);foot.pack(fill='x',pady=4)
  viewbar=ttk.Frame(foot);viewbar.pack(fill='x');files=ttk.Frame(foot);files.pack(fill='x',pady=(3,0))
  self.btn(viewbar,'Undo',lambda:self.undo(False),side='left').configure(width=6);self.btn(viewbar,'Redo',lambda:self.undo(True),side='left').configure(width=6)
  ttk.Checkbutton(viewbar,text='Background',variable=self.show_bg,command=self.later).pack(side='left',padx=(10,3))
  ttk.Checkbutton(viewbar,text='Solid fills',variable=self.solid_segments,command=self.later).pack(side='left',padx=3)
  self.btn(files,'Cut / update pieces',self.build,side='right');self.btn(files,'Pieces folder ↗',self.showfolder,side='right')
  ttk.Label(side,text='Rig inspector',style='Section.TLabel').pack(anchor='w')
  row=ttk.Frame(side);row.pack(fill='x',pady=5);ttk.Label(row,text='Rig Type').pack(side='left');self.rigvar=tk.StringVar(value='Pin Joints');rig=ttk.Combobox(row,textvariable=self.rigvar,state='readonly',values=list(RIG_TYPES),width=13);rig.pack(side='right');rig.bind('<<ComboboxSelected>>',lambda e:self.safe(self.rigchange))
  def tree_section(heading,height):
   ttk.Label(side,text=heading).pack(anchor='w',pady=(4,1));row=ttk.Frame(side);row.pack(fill='x')
   tree=ttk.Treeview(row,show='tree',height=height,selectmode='browse');tree.pack(side='left',fill='x',expand=True)
   sb=ttk.Scrollbar(row,orient='vertical',command=tree.yview);sb.pack(side='right',fill='y');tree.configure(yscrollcommand=sb.set);tree.bind('<<TreeviewSelect>>',self.tree_select)
   return tree
  self.part=tree_section('Bones',6);self.conpart=tree_section('Connection points',2)
  self.selvar=tk.StringVar();ttk.Checkbutton(side,text='Show connection points',variable=self.show_connectors,command=self.later).pack(anchor='w')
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
   if (ROOT/'sample'/'puppet.json').exists():shutil.copytree(ROOT/'sample',work,dirs_exist_ok=True)
   else:create(work,source(ROOT/'practice-images'/'nude_woman_censor.png'))
  self.load(work);self.switch('Skeleton')
 def safe(self,fn):
  try:return fn()
  except Exception as e:messagebox.showerror('Puppet Cutter',str(e),parent=self.r)
 def note(self,s):self.msg.set(s)
 def close(self):
  if self.proceed():self.r.destroy()
 def proceed(self):
  if not self.dirty:return True
  ans=messagebox.askyesnocancel('Save changes?','Save the skeleton, both rig types, outlines and poses before leaving?')
  if ans:self.save()
  return ans is not None
 def invalidate(self):
  self.coverimg=None;self.tintcache=None;self.colorcache=None
 def push(self):
  self.hist.append(self.snapshot());self.hist=self.hist[-60:];self.future.clear()
 def snapshot(self):
  sync_rig(self.d)
  return copy.deepcopy({k:self.d[k] for k in ('pins','bones','connectors','legacyConnectorArt','rigs','rigType')})
 def changed(self):
  self.dirty=True;self.project.set(self.folder.name+'  •');self.invalidate()
 def undo(self,redo):
  if not self.d:return
  a,b=(self.future,self.hist) if redo else (self.hist,self.future)
  if not a:return
  b.append(self.snapshot());self.d.update(a.pop());upgrade(self.d);self.arts=layers(self.folder,self.d);self.changed();self.refresh_tree()
  if self.mode=='Pose' and self.d['lastCut']!=geomkey(self.d):self.mode='Outlines';self.modevar.set(self.mode)
  self.controls();self.later()
 def escape(self):
  self.box=False;self.drag=None;self.adding=None;self.note('Selection cancelled.');self.later()
 def save(self):
  sync_rig(self.d);dump(self.folder/'puppet.json',self.d);self.dirty=False;self.project.set(self.folder.name);self.note('Saved '+str(self.folder/'puppet.json'))
 def new(self):
  if not self.proceed():return
  file=filedialog.askopenfilename(title='Select one upright character painting',filetypes=[('Character images','*.png *.jpg *.jpeg *.webp *.PNG *.JPG'),('All files','*')])
  if not file:return
  im=source(file)
  folder=filedialog.askdirectory(title='Choose or create an EMPTY project folder',mustexist=False)
  if not folder:return
  f=messagebox.askyesnocancel('Anatomical left and right','Is this a FRONT view?\nYes = front; No = back; Cancel = stop.')
  if f is None:return
  create(Path(folder),im,'front' if f else 'back');self.load(Path(folder));self.switch('Skeleton');self.note('Human skeleton placed. Fit it to a box, then drag joints to match your character.')
 def open(self):
  if not self.proceed():return
  p=filedialog.askopenfilename(title='Open puppet.json',filetypes=[('Puppet project','puppet.json'),('JSON','*.json')])
  if p:self.load(Path(p).parent);self.switch('Skeleton')
 def load(self,folder):
  d=upgrade(read(folder/'puppet.json'))
  repaired=repair_region_boundaries(d)
  img=source(folder/'source.png')
  if list(img.size)!=d['size']:raise ValueError('Source size differs from the project.')
  arts=layers(folder,d);self.folder=folder;self.d=d;self.src=img;self.arts=arts;self.hist.clear();self.future.clear();self.dirty=False;self.invalidate();self.project.set(folder.name);self.fit_pending=True;self.sel=next(iter(d['bones']),None);self.shape=0;self.join_sel=None;self.refresh_tree()
  if repaired:self.changed();self.note('Repaired shared boundary connections. Original Morphed outlines are retained in the project backup; update the cuts after reviewing.')
 def showfolder(self):
  p=rig_folder(self.folder,self.d)/'pieces'
  if not p.is_dir():raise ValueError('Cut pieces first.')
  runfolder(p)
 def build(self):
  cnt,kept=cut(self.folder,self.src,self.d);self.arts=layers(self.folder,self.d);self.invalidate();export(self.folder,self.d,self.arts);self.save();self.later();self.details()
  location='morphed/pieces/' if self.d['rigType']=='morphed' else 'pieces/'
  self.note(f'Cut {cnt} parts. Cropped rig exported.'+(' Preserved external edits: '+', '.join(kept) if kept else ' Full-canvas PNGs are in '+location+'.'))
 def reload(self):
  fresh=layers(self.folder,self.d)
  if not fresh:raise ValueError('No painted PNGs found for this rig type. Cut pieces first.')
  self.arts=fresh;self.tintcache=None;self.colorcache=None;self.later();self.note('Reloaded painted pieces. Pose and pins retained. Export rig to refresh cropped game art.')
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
  self.drag=None;self.box=False;self.adding=None
  if m=='Pose' and (not self.arts or self.d['lastCut']!=geomkey(self.d)):
   self.modevar.set(self.mode)
   if not messagebox.askyesno('Update puppet pieces?','The cuts are new or changed. Build them now? Externally edited PNGs are preserved.'):return
   self.build()
  self.mode=m;self.modevar.set(m);self.controls();self.later()
 def refresh_tree(self):
  self.freeze=True
  for tree in (self.part,self.conpart):
   for n in tree.get_children():tree.delete(n)
  for n in names(self.d):
   par=self.d['bones'][n]['parent'];self.part.insert(par or '','end',iid=n,text=label(self.d,n),open=True)
  for n in self.d['connectors']:self.conpart.insert('','end',iid=n,text=label(self.d,n))
  if self.sel not in parts(self.d):self.sel=next(iter(self.d['bones']),None)
  if self.sel:
   tree=self.part if self.sel in self.d['bones'] else self.conpart;tree.selection_set(self.sel);tree.see(self.sel)
  self.rigvar.set(next(k for k,v in RIG_TYPES.items() if v==self.d['rigType']));self.freeze=False
 def tree_select(self,e):
  if self.freeze:return
  picked=e.widget.selection()
  if picked and picked[0] in parts(self.d) and picked[0]!=self.sel:self.select(picked[0])
 def rigchange(self):
  kind=RIG_TYPES[self.rigvar.get()]
  if kind==self.d['rigType']:return
  self.push();set_rig(self.d,kind);self.arts=layers(self.folder,self.d);self.shape=0;self.join_sel=None;self.changed()
  if self.mode=='Pose' and (not self.arts or self.d['lastCut']!=geomkey(self.d)):self.mode='Outlines';self.modevar.set(self.mode)
  self.controls();self.later();self.note('Switched rig type. Both sets of outlines, poses and painted pieces are retained.')
 def select(self,n):
  self.sel=n;self.selvar.set(label(self.d,n));self.shape=0;self.join_sel=None
  tree=self.part if n in self.d['bones'] else self.conpart;other=self.conpart if tree is self.part else self.part
  other.selection_remove(*other.selection())
  if tree.selection()!=(n,):tree.selection_set(n)
  self.controls();self.later()
 def controls(self):
  for ch in self.panel.winfo_children():ch.destroy()
  p=self.panel;m=self.mode;self.freeze=True
  def lab(t):ttk.Label(p,text=t).pack(anchor='w',pady=(5,1))
  def btn(t,fn):self.btn(p,t,fn,fill='x',pady=2)
  def toggle(t,var):ttk.Checkbutton(p,text=t,variable=var,command=self.later).pack(anchor='w')
  def num(t,value,fn):
   lab(t);row=ttk.Frame(p);row.pack(fill='x');self.entry.set(str(round(value,2)));w=ttk.Entry(row,textvariable=self.entry,width=10);w.pack(side='left',expand=True,fill='x');self.btn(row,'Apply',fn,side='right');w.bind('<Return>',lambda e:self.safe(fn))
  self.hint.set({'Skeleton':'Drag round start joints or square bone ends. Add a bone from the selected start/end joint, then click its other endpoint. Connection points inherit their parent and need no outline.','Pins':'Drag a shared pin. In Pin Joints, its gold handle resizes the circular tab. Rotation limits apply to the selected rig type.','Outlines':('Click near an outline edge to insert a point; drag to refine. Blue joins remain complete edges of both regions. Moves stop before crossings or overlaps.' if self.d['rigType']=='morphed' else 'Click to trace; drag vertices to refine. Shift-click an edge to insert; right-click to remove.'),'Pose':'Select a bone and drag around its joint, or enter a local rotation. Drag the root to move the puppet. Morphed regions bend across join lines.'}[m])
  if m=='Skeleton':
   toggle('Show background image',self.show_bg)
   if self.sel:
    lab('Bone name' if self.sel in self.d['bones'] else 'Connection point name');self.namevar=tk.StringVar(value=label(self.d,self.sel));ttk.Entry(p,textvariable=self.namevar).pack(fill='x');btn('Rename',self.rename)
   if self.sel in self.d['bones']:
    lab('Attach new bone at');ttk.Combobox(p,textvariable=self.attach_end,state='readonly',values=['Start joint','End joint']).pack(fill='x')
   btn('Add bone…',lambda:self.begin_add(False));btn('Add connection point…',lambda:self.begin_add(True))
   if self.sel in self.d['bones']:btn('Split bone into two',self.split)
   if self.sel and parts(self.d)[self.sel][0]:btn('Remove selected node',self.remove)
   btn('Fit skeleton to box…',self.boxmode);btn('Load human skeleton…',self.human);btn('Load skeleton from puppet…',self.import_skeleton);btn('Clear skeleton…',self.clearbones)
  elif not self.sel:
   lab('The skeleton is empty. Add a torso in 1 Skeleton.')
  elif m=='Pins':
   if self.d['rigType']=='pin_joints' and parts(self.d)[self.sel][0] and self.sel in self.d['bones']:num('Connection radius · source pixels',self.pin()[2],self.radius)
   elif self.sel in self.d['connectors']:lab('Connection point · no cut-out or tab required')
   elif self.d['rigType']=='morphed':lab('Morphed rig · edit join lines in 3 Outline')
   else:lab('Torso root · no connecting tab')
   lab('Rotation limits · degrees from neutral')
   row=ttk.Frame(p);row.pack(fill='x');lo,hi=self.d['limits'][self.sel];self.limitlo.set(str(lo));self.limithi.set(str(hi))
   for v in [self.limitlo,self.limithi]:ttk.Entry(row,textvariable=v,width=5).pack(side='left',padx=1)
   self.btn(row,'Set',self.limits,side='right')
  elif m=='Outlines':
   if self.sel in self.d['connectors']:lab('Connection points follow the skeleton. They do not need cut-out outlines.')
   else:
    shapes=self.d['shapes'][self.sel];self.shape=min(self.shape,max(0,len(shapes)-1))
    lab('Outline within this part')
    combo=ttk.Combobox(p,state='readonly',values=[f'Outline {i+1}  ·  {len(poly)} points' for i,poly in enumerate(shapes)] or ['Outline 1  ·  empty']);combo.pack(fill='x');combo.current(self.shape);combo.bind('<<ComboboxSelected>>',lambda e:self.change_shape(combo.current()))
    btn('Add another outline',self.addshape);btn('Reset this region…' if self.d['rigType']=='morphed' and self.shape==0 else 'Clear this outline…',self.clearshape)
    toggle('Snap to other outlines',self.snap_on);toggle('Highlight unassigned pixels',self.unassigned)
    if self.d['rigType']=='morphed':
     adjacent=joins_for(self.d,self.sel);keys=list(adjacent)
     if self.join_sel not in adjacent:self.join_sel=next(iter(adjacent),None)
     if keys:
      lab('Shared join line · drag blue endpoints')
      jc=ttk.Combobox(p,state='readonly',values=[label(self.d,j['parent'])+' ↔ '+label(self.d,j['child']) for j in adjacent.values()]);jc.pack(fill='x');jc.current(keys.index(self.join_sel));jc.bind('<<ComboboxSelected>>',lambda e:self.choose_join(keys[jc.current()]))
      j=adjacent[self.join_sel];self.fall_parent=tk.StringVar(value=str(j['falloff'][j['parent']]));self.fall_child=tk.StringVar(value=str(j['falloff'][j['child']]))
      for n,v in ((j['parent'],self.fall_parent),(j['child'],self.fall_child)):
       lab(label(self.d,n)+' falloff · px');ttk.Entry(p,textvariable=v).pack(fill='x')
      btn('Apply falloff',self.falloff)
     btn('Repair boundary connections',self.repair_boundaries);btn('Regenerate segmented regions…',self.regions)
  else:
   num('Local rotation · clockwise degrees',self.d['pose']['angles'][self.sel],self.angle)
   toggle('Show joint pins',self.viz)
   if self.d['rigType']=='pin_joints':toggle('Highlight generated tab areas',self.showtabs)
   if self.sel=='rear_hair':
    self.hangvar=tk.BooleanVar(value=bool(self.d['pose']['rear_hang']));ttk.Checkbutton(p,text='Keep rear hair hanging down',variable=self.hangvar,command=lambda:self.poseflag('rear_hang',int(self.hangvar.get()))).pack(anchor='w')
   for k,opts in [('right_arm',['front','back']),('left_arm',['front','back']),('near_leg',['left','right'])]:
    row=ttk.Frame(p);row.pack(fill='x',pady=2);ttk.Label(row,text=title(k)).pack(side='left');w=ttk.Combobox(row,state='readonly',width=8,values=opts);w.pack(side='right');w.set(self.d['pose'][k]);w.bind('<<ComboboxSelected>>',lambda e,w=w,k=k:self.poseflag(k,w.get()))
   btn('Neutral pose',self.neutral);btn('Reload edited PNGs',self.reload);btn('Export cropped rig',self.deliver);btn('Save posed PNG…',self.posepng)
  self.freeze=False;self.details()
 def pin(self):return self.d['pins'][parts(self.d)[self.sel][1]]
 def details(self):
  if not self.d:return
  if not self.sel:self.selinfo.set('Empty skeleton · add the torso first.');return
  par,j,_=parts(self.d)[self.sel];p=self.pin();n=sum(any(len(poly)>=3 for poly in self.d['shapes'].get(k,[])) for k in self.d['bones'])
  self.selinfo.set(f'{label(self.d,self.sel)}\nParent: {label(self.d,par) if par else "none (root)"}\nJoint: {p[0]:.1f}, {p[1]:.1f} px\n{n} of {len(self.d["bones"])} bones traced\n\nWheel to zoom · middle-drag to pan')
 def number(self,txt):
  n=float(txt)
  if not math.isfinite(n):raise ValueError('Use a finite number.')
  return n
 def rename(self):
  value=self.namevar.get().strip()
  if not value:raise ValueError('Enter a name.')
  self.push();{**self.d['bones'],**self.d['connectors']}[self.sel]['name']=value;self.changed();self.refresh_tree();self.controls();self.later()
 def begin_add(self,connector):
  parent=self.sel
  if parent in self.d['connectors']:parent=self.d['connectors'][parent]['parent']
  if connector and not parent:raise ValueError('Select a bone first.')
  name=simpledialog.askstring('Add connection point' if connector else 'Add bone','Name:',initialvalue='Connection point' if connector else ('Torso' if not self.d['bones'] else 'New bone'),parent=self.r)
  if not name:return
  if not name.strip():raise ValueError('Enter a name.')
  start=None
  if parent:start=self.d['bones'][parent]['end' if self.attach_end.get()=='End joint' else 'joint']
  self.adding=dict(name=name,parent=parent,start=start,connector=connector)
  self.note('Click the connection point location.' if connector else ('Click the new bone’s end. Escape cancels.' if start else 'Click the torso start, then its end. Escape cancels.'))
 def split(self):
  accepted,new=self.skeleton_edit(lambda:split_bone(self.d,self.sel))
  if not accepted:return
  self.sel=new;self.changed();self.refresh_tree();self.controls();self.later();self.note('Bone split. Review the two regions in Outline, then update the cuts.')
 def remove(self):
  if not self.skeleton_edit(lambda:remove_bone(self.d,self.sel))[0]:return
  self.changed();self.refresh_tree();self.controls();self.later();self.note('Node removed. Its children now connect to its parent.')
 def skeleton_edit(self,fn):
  self.push();before=self.hist[-1]
  try:result=fn();validate_regions(self.d)
  except ValueError as err:
   self.d.update(copy.deepcopy(before));upgrade(self.d);self.hist.pop();self.controls();self.later();self.note('Skeleton edit stopped: '+str(err));return False,None
  return True,result
 def clearbones(self):
  if not messagebox.askyesno('Clear skeleton?','Remove all bones and connection points? Undo is available.'):return
  self.push();clear_skeleton(self.d);self.sel=None;self.arts={};self.changed();self.refresh_tree();self.controls();self.later()
 def human(self):
  if not messagebox.askyesno('Load human skeleton?','Replace this skeleton and start new outlines for both rig types? Undo is available.'):return
  self.push();load_skeleton(self.d,fresh(self.src,self.d['facing']));self.arts={};self.changed();self.refresh_tree();self.controls();self.later()
 def import_skeleton(self):
  path=filedialog.askopenfilename(title='Load skeleton from an existing puppet',filetypes=[('Puppet project','puppet.json'),('JSON','*.json')])
  if not path:return
  other=upgrade(read(path))
  if not messagebox.askyesno('Load skeleton?','Fit this saved skeleton to the image and start new outlines for both rig types? Undo is available.'):return
  self.push();load_skeleton(self.d,other);self.arts={};self.changed();self.refresh_tree();self.controls();self.later()
 def choose_join(self,key):self.join_sel=key;self.controls();self.later()
 def falloff(self):
  a=self.number(self.fall_parent.get());b=self.number(self.fall_child.get())
  if min(a,b)<0:raise ValueError('Falloff must be zero or positive.')
  self.push();set_falloff(self.d,self.join_sel,a,b);self.changed();self.controls();self.later()
 def regions(self):
  if not messagebox.askyesno('Regenerate regions?','Replace Morphed outlines with segmented regions around this skeleton? Pin Joints outlines stay saved. Undo is available.'):return
  self.push();before=copy.deepcopy(self.d['rigs']['morphed']['shapes'])
  try:segment_regions(self.d);validate_regions(self.d)
  except ValueError:
   self.d['rigs']['morphed']['shapes'].clear();self.d['rigs']['morphed']['shapes'].update(before);raise
  self.changed();self.controls();self.later()
 def repair_boundaries(self):
  self.push();repaired=repair_region_boundaries(self.d);validate_regions(self.d)
  if repaired:self.changed()
  self.controls();self.later();self.note('Repaired boundary connections; traced points retained.' if repaired else 'All segment boundaries are already valid.')
 def region_edit(self,result):
  accepted,reason=result
  if not accepted:
   if 'cross' in reason:self.note('Move stopped before a boundary crossing. The last valid outline is kept.')
   elif 'overlap' in reason:self.note('Move stopped before overlapping another segment. The last valid outline is kept.')
   else:self.note('Edit stopped: '+reason)
  return accepted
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
 def neutral(self):
  self.push();self.d['pose']=defaultpose();self.d['pose']['angles']={n:0 for n in parts(self.d)};self.changed();self.controls();self.later()
 def boxmode(self):
  self.box=True;self.note('Drag a box around the character. The current skeleton is scaled to fit; outlines stay on the image.')
 def addshape(self):
  pp=self.d['shapes'][self.sel]
  if not pp or pp[-1]:self.push();pp.append([]);self.changed()
  self.shape=len(pp)-1;self.controls();self.later()
 def change_shape(self,i):self.shape=i;self.controls();self.later()
 def clearshape(self):
  pp=self.d['shapes'][self.sel]
  if self.d['rigType']=='morphed' and self.shape==0:
   if messagebox.askyesno('Reset region?','Reset this region around its bone, keeping all shared join endpoints? Undo is available.'):
    self.push();poly=region_polygon(self.d,self.sel);before=copy.deepcopy(pp)
    if pp:pp[0]=poly
    else:pp.append(poly)
    try:validate_regions(self.d,{self.sel})
    except ValueError as err:
     self.d['shapes'][self.sel]=before;self.note('Reset stopped: '+str(err));return
    self.changed();self.controls();self.later()
   return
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
  return self.cv(sts[n][0] if sts else self.d['pins'][parts(self.d)[n][1]])
 def draw(self):
  self.pending=None
  if not self.d:return
  c=self.canvas;w,h=c.winfo_width(),c.winfo_height()
  if min(w,h)<8:return
  if self.fit_pending:self.fit()
  c.delete('all');s=self.scale;ox,oy=self.off;sz=(w,h)
  if self.mode=='Pose':
   arts=self.arts
   if self.solid_segments.get():
    if self.colorcache is None:
     self.colorcache={};colors=segment_colors(self.d)
     for n,(im,origin) in arts.items():
      tile=Image.new('RGBA',im.size,colors.get(n,(125,125,125))+(255,));tile.putalpha(im.getchannel('A'));self.colorcache[n]=(tile,origin)
    arts=self.colorcache
   elif self.showtabs.get() and self.d['rigType']=='pin_joints':
    if self.tintcache is None:
     self.tintcache={}
     for n,(im,(x,y)) in arts.items():
      f=rig_folder(self.folder,self.d)/'tabs'/(n+'.png');mask=Image.open(f).convert('L').crop((x,y,x+im.width,y+im.height)) if f.exists() else Image.new('L',im.size)
      pink=Image.composite(Image.new('RGBA',im.size,'#f64096'),im,mask);pink.putalpha(im.getchannel('A'));self.tintcache[n]=(pink,(x,y))
    arts=self.tintcache
   pic=render(self.d,arts,sz,s,(ox,oy))
  else:
   src=outline_preview(self.src,self.d,self.show_bg.get(),self.solid_segments.get(),self.mode=='Outlines' and self.unassigned.get())
   pic=src.transform(sz,Image.Transform.AFFINE,(1/s,0,-ox/s,0,1/s,-oy/s),Image.Resampling.BILINEAR)
  self.tkimg=ImageTk.PhotoImage(pic);c.create_image(0,0,image=self.tkimg,anchor='nw')
  if self.mode!='Pose':
   x,y=self.cv((0,0));r,b=self.cv(self.d['size']);c.create_rectangle(x,y,r,b,outline='#aaa693',dash=(3,4))
  if self.mode in ('Skeleton','Pins') or self.mode=='Pose' and self.viz.get():
   sts=world(self.d) if self.mode=='Pose' else None
   for n,r in self.d['bones'].items():
    a=self.pinpos(n,sts);end=self.d['pins'][r['end']];b=self.cv(toworld(self.d,sts,n,end) if sts else end)
    c.create_line(*a,*b,fill=BRASS if n==self.sel else '#3e7770',width=3 if n==self.sel else 2)
    if r['parent']:
     # Offset sockets on the torso remain explicit and follow the parent transform.
     c.create_line(*self.pinpos(r['parent'],sts),*a,fill='#83998b',width=1,dash=(3,5))
    if self.mode=='Skeleton':
     c.create_rectangle(b[0]-3,b[1]-3,b[0]+3,b[1]+3,fill='#e9fff5',outline='#3e7770');c.create_text((a[0]+b[0])/2+7,(a[1]+b[1])/2,text=label(self.d,n),anchor='w',fill=INK,font=('TkDefaultFont',9))
   visible=names(self.d,self.show_connectors.get())
   for n in [i for i in visible if i!=self.sel]+([self.sel] if self.sel in visible else []):
    x,y=self.pinpos(n,sts);col=BRASS if n==self.sel else INK;r=self.d['pins'][parts(self.d)[n][1]][2]*s
    if n in self.d['connectors']:
     c.create_line(*self.pinpos(self.d['connectors'][n]['parent'],sts),x,y,fill='#916fa5',dash=(3,4));c.create_polygon(x,y-5,x+5,y,x,y+5,x-5,y,fill='#eee1f5',outline=col)
     if self.mode=='Skeleton':c.create_text(x+8,y,text=label(self.d,n),anchor='w',fill='#714a85')
     continue
    if self.mode=='Pins' and self.d['rigType']=='pin_joints' and r>0:c.create_oval(x-r,y-r,x+r,y+r,outline=col,width=2 if n==self.sel else 1)
    c.create_oval(x-3,y-3,x+3,y+3,fill='#fff5ca',outline=col,width=2)
    if n==self.sel and self.mode=='Pins' and self.d['rigType']=='pin_joints' and parts(self.d)[n][0]:
     c.create_rectangle(x+max(9,r)-4,y-4,x+max(9,r)+4,y+4,fill='#ffd07c',outline=INK)
  if self.mode=='Outlines':
   for n in [i for i in self.d['bones'] if i!=self.sel]+([self.sel] if self.sel in self.d['bones'] else []):
    for idx,pp in enumerate(self.d['shapes'].get(n,[])):
     flat=[self.cv(p) for p in pp];active=n==self.sel and self.shape==idx
     if len(pp)>=2:c.create_line(*sum((list(a) for a in flat+([flat[0]] if len(flat)>=3 else [])),[]),fill=('#e39428' if active else '#438876'),width=2 if active else 1)
     if active:
      for x,y in flat:c.create_rectangle(x-3,y-3,x+3,y+3,fill='#fff4c8',outline='#6d4a11')
   if self.d['rigType']=='morphed':
    for key,j in self.d['rigs']['morphed']['joins'].items():
     a=self.cv(j['a']);b=self.cv(j['b']);active=key==self.join_sel;color='#1768c4' if active else '#4d8ca7'
     c.create_line(*a,*b,fill=color,width=4 if active else 2)
     if self.sel in (j['parent'],j['child']):
      other=j['child'] if self.sel==j['parent'] else j['parent'];c.create_text((a[0]+b[0])/2+6,(a[1]+b[1])/2-9,text=label(self.d,other),anchor='w',fill=color)
     if active:
      for x,y in (a,b):c.create_oval(x-5,y-5,x+5,y+5,fill='#cde8ff',outline=color,width=2)
  if self.adding and self.adding['start'] is not None:
   start=self.adding['start'];x,y=self.cv(self.d['pins'][start] if isinstance(start,str) else start);c.create_oval(x-7,y-7,x+7,y+7,outline=BRASS,width=3)
  if self.drag and self.drag[0]=='box':
   _,a,b=self.drag;c.create_rectangle(*a,*b,outline=BRASS,width=2,dash=(5,4))
 def nearest(self,seq,e,threshold):
  candidates=[(math.dist(self.cv(p),(e.x,e.y)),i) for i,p in enumerate(seq)]
  return min(candidates)[1] if candidates and min(candidates)[0]<=threshold else None
 def hitart(self,p):
  sts=world(self.d)
  for n in reversed(draw_order(self.d,self.d['pose'])):
   if n not in self.arts:continue
   if self.d['rigType']=='morphed':
    for poly in self.d['shapes'].get(n,[]):
     edge=[]
     for a,b in zip(poly,poly[1:]+poly[:1]):
      edge.extend(deform_point(self.d,sts,n,(a[0]+(b[0]-a[0])*i/8,a[1]+(b[1]-a[1])*i/8)) for i in range(8))
     inside=False
     for a,b in zip(edge,edge[1:]+edge[:1]):
      if (a[1]>p[1])!=(b[1]>p[1]) and p[0]<(b[0]-a[0])*(p[1]-a[1])/(b[1]-a[1])+a[0]:inside=not inside
     if inside:return n
    continue
   im,o=self.arts[n];q,a=sts[n];local=plus(self.d['pins'][parts(self.d)[n][1]],rot(*sub(p,q),-a));x,y=map(math.floor,sub(local,o))
   if 0<=x<im.width and 0<=y<im.height and im.getpixel((x,y))[3]>25:return n
 def down(self,e):
  self.canvas.focus_set();p=self.original(e.x,e.y);sx,sy=e.x,e.y
  if self.box:self.drag=('box',(sx,sy),(sx,sy));return
  if self.mode=='Skeleton':
   if self.adding:
    a=self.adding
    if a['start'] is None and not a['connector']:a['start']=list(p);self.note('Click the torso’s second endpoint.');self.later();return
    accepted,n=self.skeleton_edit(lambda:add_bone(self.d,a['name'],a['parent'],list(p) if a['connector'] else a['start'],p,a['connector']))
    if not accepted:return
    if a['connector']:self.d['connectors'][n]['anchor']=a['start']
    self.adding=None;self.sel=n;self.changed();self.refresh_tree();self.controls();self.later();return
   candidates=[]
   for n in names(self.d,self.show_connectors.get()):
    r={**self.d['bones'],**self.d['connectors']}[n]
    for node in [r['joint']]+([r['end']] if n in self.d['bones'] else []):
     dist=math.dist(self.cv(self.d['pins'][node]),(sx,sy));candidates.append((dist,0 if n==self.sel else 1,n,node))
   if candidates:
    dist,_,n,node=min(candidates)
    if dist<=11:self.select(n);self.push();self.drag=('skelnode',node);return
   best=None
   for n,r in self.d['bones'].items():
    distance=segment_distance(p,self.d['pins'][r['joint']],self.d['pins'][r['end']])*self.scale
    if best is None or distance<best[0]:best=(distance,n)
   if best and best[0]<10:self.select(best[1])
   return
  if not self.sel:return
  if self.mode=='Pins':
   x,y=self.pinpos(self.sel);r=self.pin()[2]*self.scale
   if self.sel in self.d['bones'] and parts(self.d)[self.sel][0] and self.d['rigType']=='pin_joints' and math.dist((x+max(9,r),y),(sx,sy))<7:self.push();self.drag=('radius',);return
   if math.dist((x,y),(sx,sy))<=6:self.push();self.drag=('pin',);return
   visible=names(self.d,self.show_connectors.get());idx=self.nearest([self.d['pins'][parts(self.d)[n][1]][:2] for n in visible],e,12)
   if idx is not None:self.select(visible[idx]);self.push();self.drag=('pin',)
   return
  if self.mode=='Outlines':
   if self.sel in self.d['connectors']:return
   if not 0<=p[0]<self.src.width or not 0<=p[1]<self.src.height:return
   if self.d['rigType']=='morphed':
    adjacent=joins_for(self.d,self.sel)
    for key,j in adjacent.items():
     for end in ('a','b'):
      if math.dist(self.cv(j[end]),(sx,sy))<=8:
       self.join_sel=key;self.push();self.drag=('join',key,end);self.controls();self.later();return
    for key,j in adjacent.items():
     if segment_distance(p,j['a'],j['b'])*self.scale<5:self.choose_join(key);return
   pp=self.d['shapes'][self.sel];self.push()
   if not pp:pp.append([])
   poly=pp[self.shape];idx=self.nearest(poly,e,8)
   if idx is None:
    pos=self.snap(p)
    if self.d['rigType']=='morphed' and len(poly)>=3:
     edges=[i for i in range(len(poly)) if not join_edge(self.d,self.sel,poly[i],poly[(i+1)%len(poly)])]
     if not edges:self.note('Move a blue join endpoint to reshape this boundary.');return
     edge=min(edges,key=lambda i:segment_distance(p,poly[i],poly[(i+1)%len(poly)]))
     idx=edge+1
     if not self.region_edit(edit_region_vertex(self.d,self.sel,self.shape,idx,pos,'insert')):return
    elif (e.state&1) and len(poly)>=2:
     def dist(i):
      a,b=poly[i],poly[(i+1)%len(poly)];dx,dy=sub(b,a);k=max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/(dx*dx+dy*dy or 1)));return math.dist(p,(a[0]+k*dx,a[1]+k*dy))
     edge=min(range(len(poly)),key=dist)
     one=shared_vertex(self.d,self.sel,poly[edge]);two=shared_vertex(self.d,self.sel,poly[(edge+1)%len(poly)])
     if one and two and one[0]==two[0]:raise ValueError('A shared join is one straight edge. Move its blue endpoints instead.')
     idx=1+edge;poly.insert(idx,pos)
    else:
     idx=len(poly)
     if self.d['rigType']=='morphed':
      if not self.region_edit(edit_region_vertex(self.d,self.sel,self.shape,idx,pos,'insert')):return
     else:poly.append(pos)
    self.changed()
   self.drag=('node',idx);self.later();return
  n=self.hitart(p)
  # A selected pivot remains accessible for root translation even when covered by art.
  if self.viz.get():
   states=world(self.d);visible=names(self.d,self.show_connectors.get());idx=self.nearest([states[k][0] for k in visible],e,9)
   if idx is not None:n=visible[idx]
  if n is None:n=self.sel  # a longer lever on empty paper gives finer rotation
  self.select(n);self.push();q=world(self.d)[n][0]
  self.drag=('move',p,list(self.d['pose']['move'])) if parts(self.d)[n][0] is None else ('turn',q,math.atan2(p[1]-q[1],p[0]-q[0]),self.d['pose']['angles'][n])
 def snap(self,p):
  if not self.snap_on.get():return [round(max(0,min(self.src.width-1,p[0])),1),round(max(0,min(self.src.height-1,p[1])),1)]
  best=None;dist=6/self.scale
  for n in self.d['bones']:
   ps=self.d['shapes'].get(n,[])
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
  elif k=='skelnode':self.d['pins'][args[0]][:2]=[round(max(0,min(n,q)),1) for n,q in zip(self.d['size'],p)]
  elif k=='join':
   if not self.region_edit(edit_join_endpoint(self.d,args[0],args[1],self.snap(p))):return
  elif k=='radius':self.pin()[2]=round(max(0,min(min(self.d['size'])/2,math.dist(self.pin()[:2],p))),1);self.entry.set(str(self.pin()[2]))
  elif k=='node':
   poly=self.d['shapes'][self.sel][self.shape];shared=shared_vertex(self.d,self.sel,poly[args[0]])
   if shared:
    if not self.region_edit(edit_join_endpoint(self.d,*shared,self.snap(p))):return
   elif self.d['rigType']=='morphed':
    if not self.region_edit(edit_region_vertex(self.d,self.sel,self.shape,args[0],self.snap(p))):return
   else:poly[args[0]]=self.snap(p)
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
    points=[self.d['pins'][j] for r in self.d['bones'].values() for j in (r['joint'],r['end'])]
    if points:
     self.push();x=min(p[0] for p in points);y=min(p[1] for p in points);w=max(p[0] for p in points)-x;h=max(p[1] for p in points)-y
     left,top=min(a[0],b[0]),min(a[1],b[1]);sx=abs(a[0]-b[0])/max(1,w);sy=abs(a[1]-b[1])/max(1,h)
     used={r['joint'] for r in {**self.d['bones'],**self.d['connectors']}.values()}|{r['end'] for r in self.d['bones'].values()}
     for j in used:
      p=self.d['pins'][j];p[:]=[left+(p[0]-x)*sx,top+(p[1]-y)*sy,p[2]*min(sx,sy)]
     self.changed()
   self.box=False
  self.drag=None;self.controls();self.later()
 def erase(self,e):
  if self.mode!='Outlines' or self.sel not in self.d['bones']:return
  pp=self.d['shapes'][self.sel]
  if not pp:return
  poly=pp[self.shape];i=self.nearest(poly,e,10)
  if i is not None:
   if shared_vertex(self.d,self.sel,poly[i]):self.note('Keep shared join endpoints. Drag the blue handle to reshape both regions.');return
   self.push()
   if self.d['rigType']=='morphed':
    if not self.region_edit(edit_region_vertex(self.d,self.sel,self.shape,i,operation='remove')):return
   else:poly.pop(i)
   self.changed();self.controls();self.later()
def main():
 root=tk.Tk()
 try:app=Desk(root,sys.argv[1] if len(sys.argv)>1 else None)
 except Exception as err:
  messagebox.showerror('Unable to open Puppet Cutter',str(err),parent=root);root.destroy();return
 root.mainloop()
if __name__=='__main__':main()
