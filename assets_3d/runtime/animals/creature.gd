extends Node3D
## The body of one animal: a skeleton, a skin that bends with it, and clips blended together.
## It knows nothing about behaviour. animal.gd says what to play and where to be.
const Layers=preload("res://layers.gd")
const Cat=preload("res://catalog.gd")
const Cape=preload("res://runtime/animals/cape.gd")
static var root:=""            # assets_3d/animals
static var models:={}
static var motions:={}
static var skins:={}
static var fur:Shader
var kind:=""
var coat:=""
var rig:=Skeleton3D.new()
var skin:=MeshInstance3D.new()
var level:=-1
var clip:=""
var clock:=0.
var rate:=1.
var before:={}                 # the pose it is blending out of
var blend:=1.
var over:=.18
var blink:=2.            # seconds to the next one
var lids:=false
var ended:=false
var held:Node3D
var loads:={}                  # what it is carrying, by where it is carrying it
var ground:=-INF               # for anything that trails
var look:=Vector2.ZERO         # how far round and up the head has turned
var gaze:=Vector2.ZERO
var pose_now:={}
var chatter:=0.                # 0 to 1, for a jaw that is going
var swell:=0.                  # 0 to 1, how full a pouch is

static func model(id:String)->Dictionary:
	if not models.has(id):
		var d=Layers.json(root.path_join("models/%s.json"%id))
		models[id]=d if d is Dictionary else {}
	return models[id]

static func moves(id:String)->Dictionary:
	if not motions.has(id):
		var path:=root.path_join("motions/%s.json"%id)
		var d=Layers.json(path) if Layers.has(path) else null
		motions[id]=d if d is Dictionary else {}
	return motions[id]

# --- How things are carried. See animals/carry.json.
static var book_:={}
static var ways:={}
static func book()->Dictionary:
	if book_.is_empty():
		var d=Layers.json(root.path_join("carry.json"))
		book_=d if d is Dictionary else {"things":{},"plays":[],"minds":[]}
	return book_

static func tags(id:String)->Array:return Cat.entries.get(id,{}).get("tags",[])+[Cat.entries.get(id,{}).get("category","").get_file()]

static func tagged(rows:Array,id:String,otherwise):
	var t:=tags(id)
	for row in rows:if row[0] in t:return row[1]
	return otherwise

# How much somebody would like it back, 0 to 1.
static func minded(id:String)->float:return book().things.get(id,{}).get("minds",tagged(book().minds,id,.3))

static func shown(what:Dictionary)->Mesh:
	var own:Dictionary=book().things.get(what.asset,{})
	if own.has("parts") or own.has("like"):
		var rows:Array=own.get("parts",book().things.get(own.get("like",""),{}).get("parts",[])).duplicate(true)
		var paint:String=own.get("frame",{}).get(what.get("variant",""),"")
		if paint:for r in rows:if r[1]==rows[0][1]:r[1]=paint
		return preload("res://kit_mesh.gd").build(rows)
	var looks:Dictionary=Cat.entries.get(what.asset,{}).get("variants",{})
	if looks.is_empty():return null
	var variant:String=what.get("variant","") if looks.has(what.get("variant","")) else looks.keys()[0]
	var state:String=own.get("state",what.get("state",""))
	if not looks[variant].has(state):state=looks[variant].keys()[0]
	return Cat.mesh(Cat.appearance({"model":what.asset,"variant":variant,"state":state}))

# Turns it so that its longest side lies along the first of these, and its shortest along the last.
static func lie(size:Vector3,long:Vector3,short:Vector3)->Basis:
	var order:=[0,1,2]
	order.sort_custom(func(a,b):return size[a]>size[b])
	var to:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
	to[order[0]]=long
	to[order[2]]=short
	to[order[1]]=short.cross(long)
	if to[0].cross(to[1]).dot(to[2])<0.:to[order[1]]*=-1.
	return Basis(to[0],to[1],to[2])

# {"slot","bone","at","hand","plays"...}, or nothing if it is not the sort of thing it could carry.
static func way(what:Dictionary)->Dictionary:
	var key:String="%s|%s"%[what.asset,what.get("variant","")]
	if ways.has(key):return ways[key]
	var out:={}
	var own:Dictionary=book().things.get(what.asset,{})
	var mesh_:=shown(what)
	if mesh_ and mesh_.get_surface_count() and own.get("slot","?")!="":
		var box:=mesh_.get_aabb()
		var size:float=own.get("size",1.)
		var by:=[box.size.x*size,box.size.y*size,box.size.z*size]
		by.sort()
		var slot:String=own.get("slot","")
		if not slot:
			if by[0]<=.10 and by[1]<=.20 and (by[2]<=book().mouthful or by[1]<=.075 and by[2]<=book().biggest):slot="mouth"
			elif by[2]<=book().biggest and by[1]<=.36:slot="arm"
		if slot:
			var turn:Array=own.get("turn",[0,0,0])
			var tip:=Basis.from_euler(Vector3(turn[0],turn[1],turn[2])*PI/180.)
			var middle:=Transform3D(Basis(),-box.get_center())
			var small:=Transform3D(Basis().scaled(Vector3.ONE*size),Vector3.ZERO)
			out={"slot":slot,"mesh":mesh_,"plays":own.get("plays",tagged(book().plays,what.asset,"show")),"cape":own.get("cape",false),"big":by[2]}
			match slot:
				"mouth":
					# Something flat is held by its edge, and hangs.
					var flat:bool=by[1]>.10 and by[0]<.05
					out.bone="head"
					out.at=Transform3D(tip*lie(box.size,Vector3.RIGHT,Vector3.BACK if flat else Vector3.UP),Vector3(0,-.010-(by[1]*.44 if flat else 0.),.070+by[0]*.3))*small*middle
				"arm":
					out.bone="chest"
					out.at=Transform3D(tip*lie(box.size,Vector3.BACK,Vector3.RIGHT),Vector3(.050+by[0]*.42,-.062,.0))*small*middle
				"tail":
					out.bone="tail4"
					out.at=small*Transform3D(Basis(),Vector3(-box.get_center().x,-own.get("from",box.end.y),-box.get_center().z))
				_:
					var at:Array=own.get("at",own.get("macaque",{}).get("at",[0,0,0]))
					out.bone=own.get("bone",own.get("macaque",{}).get("bone","neck"))
					out.at=Transform3D(tip,Vector3(at[0],at[1],at[2]))*small
			if slot=="eyes":
				var from_:Dictionary=own.get("macaque",book().things.get(own.get("like",""),{}).get("macaque",{}))
				out.bone=from_.bone
				out.eyes=from_
			# And in its hands, when it has sat down to have a proper look.
			var level:=Transform3D(lie(box.size,Vector3.RIGHT,Vector3.BACK if by[1]>.10 and by[0]<.05 else Vector3.UP),Vector3.ZERO)*small*middle
			var upright:=small*middle
			# Front page out, the right way up.
			if out.plays=="read" and is_equal_approx(by[0],box.size.y*size):upright=Transform3D(Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN),Vector3.ZERO)*upright
			out.both=upright if out.plays in ["read","hug","show"] else level
			# Reaching from the hand to the face, whichever way the hand has come round.
			out.reach=Transform3D(lie(box.size,Vector3.BACK,Vector3.UP),Vector3(0,0,by[2]*.30))*small*middle
			# Tipped up, with the top of it in its mouth.
			out.sip=Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3.ZERO)*small*Transform3D(Basis(),Vector3(-box.get_center().x,-box.end.y,-box.get_center().z))
			out.fist=Transform3D(lie(box.size,Vector3.UP,Vector3.RIGHT),Vector3(0,by[2]*.28,0))*small*middle
	ways[key]=out
	return out

static func raw(text:String)->PackedByteArray:return Marshalls.base64_to_raw(text)

static func mesh(id:String,dress:String,detail:int)->ArrayMesh:
	var key:="%s|%s|%d"%[id,dress,detail]
	if skins.has(key):return skins[key]
	var d:Dictionary=model(id).meshes[detail]
	var n:int=d.count
	var p:=raw(d.p)
	var nn:=raw(d.n)
	var c:=raw(d.c.get(dress,d.c.values()[0]))
	var s:=raw(d.s)
	var lo:=Vector3(d.lo[0],d.lo[1],d.lo[2])
	var size:=(Vector3(d.hi[0],d.hi[1],d.hi[2])-lo)/65535.
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colours:=PackedColorArray()
	var uv:=PackedVector2Array()
	var uv2:=PackedVector2Array()
	for a in [points,normals,colours,uv,uv2]:a.resize(n)
	for i in n:
		var q:=lo+Vector3(p.decode_u16(i*6),p.decode_u16(i*6+2),p.decode_u16(i*6+4))*size
		points[i]=q
		normals[i]=Vector3(nn.decode_s8(i*3),nn.decode_s8(i*3+1),nn.decode_s8(i*3+2)).normalized()
		colours[i]=Color8(c[i*3],c[i*3+1],c[i*3+2],s[i])
		uv[i]=Vector2(q.x,q.y)
		uv2[i]=Vector2(q.z,0)
	var bones:=PackedInt32Array(Array(raw(d.b)))
	var weights:=PackedFloat32Array(Array(raw(d.w)).map(func(v):return v/255.))
	var f:=raw(d.f)
	var index:=PackedInt32Array()
	index.resize(f.size()/2)
	for i in index.size():index[i]=f.decode_u16(i*2)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colours
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=uv2
	arrays[Mesh.ARRAY_BONES]=bones
	arrays[Mesh.ARRAY_WEIGHTS]=weights
	arrays[Mesh.ARRAY_INDEX]=index
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat:=ShaderMaterial.new()
	if fur==null:fur=load("res://runtime/animals/fur.gdshader")
	mat.shader=fur
	m.surface_set_material(0,mat)
	skins[key]=m
	return m

func setup(id:String,dress:String)->bool:
	var d:=model(id)
	if d.is_empty():return false
	kind=id
	coat=dress if dress in d.coats else d.coats[0]
	add_child(rig)
	for b in d.bones:
		var i:=rig.add_bone(b[0])
		var at:=Vector3(b[2],b[3],b[4])
		if b[1]:
			var up:=rig.find_bone(b[1])
			rig.set_bone_parent(i,up)
			at-=rig.get_bone_global_rest(up).origin
		rig.set_bone_rest(i,Transform3D(Basis(),at))
	rig.reset_bone_poses()
	rig.add_child(skin)
	skin.skin=rig.create_skin_from_rest_transforms()
	skin.skeleton=NodePath("..")
	skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail(0)
	# Lids are the colour of the face round them.
	var pale:=Color(d.get("lids",{}).get(coat,"8a7560"))
	var tone:=Vector3(pale.r,pale.g,pale.b)
	skin.set_instance_shader_parameter("lid",tone)
	return true

func detail(n:int):
	if n==level:return
	level=n
	skin.mesh=mesh(kind,coat,n)

func has_clip(id:String)->bool:return moves(kind).has(id)

# Starts a clip, easing out of whatever it was doing.
func play(id:String,speed:=1.,ease_:=.18,again:=false):
	rate=speed
	if id==clip and not again:return
	if not moves(kind).has(id):return
	before=pose_now
	blend=0. if before else 1.
	over=maxf(.01,ease_)
	clip=id
	clock=0.
	ended=false

static func sample(rows:Array,f:float,frames:float,loop:bool)->PackedFloat32Array:
	var n:=rows.size()
	var out:=PackedFloat32Array()
	var a:Array=rows[0]
	var b:Array=rows[0]
	var t:=0.
	if n>1:
		if f<=a[0]:
			if loop and f<a[0]:
				a=rows[n-1]
				t=(f+frames-a[0])/maxf(.001,b[0]+frames-a[0])
		elif f>=rows[n-1][0]:
			a=rows[n-1]
			b=a
			if loop:
				b=rows[0]
				t=(f-a[0])/maxf(.001,b[0]+frames-a[0])
		else:
			for i in range(1,n):
				if f<rows[i][0]:
					a=rows[i-1]
					b=rows[i]
					t=(f-a[0])/(b[0]-a[0])
					break
	t=t*t*(3.-2.*t)*.6+t*.4
	for i in range(1,a.size()):out.append(lerpf(a[i],b[i],t))
	return out

func advance(dt:float,draw:=true):
	var set_:=moves(kind)
	if not set_.has(clip):return
	var c:Dictionary=set_[clip]
	clock+=dt*24.*rate
	if c.get("loop",false):clock=fposmod(clock,c.frames)
	elif clock>=c.frames-1:
		clock=c.frames-1
		ended=true
	blend=minf(1.,blend+dt/over)
	look=look.lerp(gaze,minf(1.,dt*5.))
	blink-=dt
	if blink<-.14:blink=randf_range(1.6,7.)
	if not draw:return
	var closed:bool=blend>.6 and (clip in ["sleep","rub"] or c.has("shut") and c.shut.any(func(r):return clock>=r[0] and clock<=r[1])) or blink<0.
	if closed!=lids:
		lids=closed
		skin.set_instance_shader_parameter("shut",float(closed))
	var now:={}
	var w:=blend*blend*(3.-2.*blend)
	for i in rig.get_bone_count():
		var name_:=rig.get_bone_name(i)
		var rows:Array=c.tracks.get(name_,[])
		var rot:=Quaternion.IDENTITY
		var move:=Vector3.ZERO
		var size:=1.
		if rows:
			var v:=sample(rows,clock,c.frames,c.get("loop",false))
			rot=Quaternion.from_euler(Vector3(v[0],v[1],v[2])*PI/180.)
			if v.size()>=6:move=Vector3(v[3],v[4],v[5])
			if v.size()>=7:size=v[6]
		if blend<1. and before.has(name_):
			var old:Array=before[name_]
			rot=old[0].slerp(rot,w)
			move=old[1].lerp(move,w)
			size=lerpf(old[2],size,w)
		now[name_]=[rot,move,size]
		if name_=="pouch":size*=1.+.7*swell
		if loads:rot=burdened(name_,rot,c)
		if name_=="neck":rot=rot*Quaternion.from_euler(Vector3(-look.y*.4,look.x*.45,0))
		elif name_=="jaw" and chatter>0.:rot=rot*Quaternion(Vector3.RIGHT,chatter*(.14+.15*sin(Time.get_ticks_msec()*.024)))
		elif name_=="head":rot=rot*Quaternion.from_euler(Vector3(-look.y*.6,look.x*.55,0))
		rig.set_bone_pose_rotation(i,rot)
		rig.set_bone_pose_position(i,rig.get_bone_rest(i).origin+move)
		rig.set_bone_pose_scale(i,Vector3.ONE*maxf(.001,size))
	pose_now=now
	for slot in loads:put(loads[slot],c,dt)

# What it is carrying gets in the way a bit. A tail with a bag on it stays up, and an arm round
# something stays round it.
const HOOK:={"tail1":62.,"tail2":34.,"tail3":8.,"tail4":-30.,"tail5":-62.}
func burdened(bone:String,rot:Quaternion,c:Dictionary)->Quaternion:
	if loads.has("tail") and HOOK.has(bone):return rot.slerp(Quaternion(Vector3.RIGHT,deg_to_rad(HOOK[bone])),.86)
	if loads.has("arm") and not c.has("held"):
		if bone=="arm_L":return Quaternion.from_euler(Vector3(deg_to_rad(18.),0.,deg_to_rad(34.)))
		if bone=="fore_L":return Quaternion.from_euler(Vector3(deg_to_rad(-96.),deg_to_rad(-20.),0.))
	if bone=="jaw" and loads.has("mouth") and not c.has("held"):return Quaternion(Vector3.RIGHT,deg_to_rad(clampf(6.+loads.mouth.way.big*18.,8.,15.)))
	return rot

# Where a joint is just now, in the world.
func joint(id:String)->Vector3:
	var b:=rig.find_bone(id)
	return rig.global_transform*rig.get_bone_global_pose(b).origin if b>=0 else global_position+Vector3.UP*.2

# Picks something up and puts it wherever that goes. from is where it was, for it to come from
# there. Says where it went, or nothing if there is something there already or nowhere for it.
func carry(what:Dictionary,from=null)->String:
	var w:=way(what)
	if w.is_empty() or loads.has(w.slot) or not kind=="macaque":return ""
	if what.has("mesh"):
		w=w.duplicate()
		w.mesh=what.mesh
	var n:MeshInstance3D
	if w.cape:
		n=Cape.new()
		n.setup(cloth(what))
	else:
		n=MeshInstance3D.new()
		n.mesh=w.mesh
		n.top_level=true
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	loads[w.slot]={"what":what,"way":w,"node":n,"from":from,"t":0. if from!=null else 1.,"on":1.,"want":1.,"swing":Vector3.ZERO,"last":Vector3.INF,"held":0.}
	if from!=null and not w.cape:n.global_transform=from
	return w.slot

# Only pushed up out of the way, until settle() sees to it.
func loosely(slot:String):
	loads[slot].on=0.
	loads[slot].want=0.
func settle():for l in loads.values():l.want=1.
func unsettled()->bool:return loads.values().any(func(l):return l.want<1.)

# Lets go of it. What it was, or nothing.
func let_go(slot:String)->Dictionary:
	if not loads.has(slot):return {}
	var l:Dictionary=loads[slot]
	l.node.queue_free()
	loads.erase(slot)
	return l.what

# What it would do with it if it had a moment, best first.
func amusements()->Array:
	var out:=[]
	for slot in ["mouth","arm","eyes","head","neck","tail","back","wrist"]:
		if loads.has(slot) and has_clip(loads[slot].way.plays) and loads[slot].way.plays not in out:out.append(loads[slot].way.plays)
	return out

static var cloths:={}
static func cloth(what:Dictionary)->Material:
	var key:String=what.asset+"|"+what.get("variant","")
	if cloths.has(key):return cloths[key]
	var m:=StandardMaterial3D.new()
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=.9
	var kit:Dictionary=Cat.entries.get(what.asset,{})
	var looks:Dictionary=kit.get("variants",{}).get(what.get("variant",""),{})
	for state in looks:
		for row in looks[state]:
			if row[0]=="cloth" and m.albedo_texture==null:
				m.albedo_texture=preload("res://prop_library.gd").picture(kit,what.variant,state)
				if m.albedo_texture==null:m.albedo_color=Color(row[1])
	if m.albedo_texture==null and m.albedo_color==Color.WHITE:
		# Two broad stripes of whatever it is made of.
		var inks:=[]
		for state in looks:for row in looks[state]:if row[1] is String and Color(row[1]) not in inks:inks.append(Color(row[1]))
		var im:=Image.create(4,64,false,Image.FORMAT_RGB8)
		for y in 64:for x in 4:im.set_pixel(x,y,inks[0] if inks and (y/8)%3 else inks[mini(1,inks.size()-1)] if inks else Color("c0483f"))
		m.albedo_texture=ImageTexture.create_from_image(im)
	cloths[key]=m
	return m

func bone_at(id:String)->Transform3D:return rig.global_transform*rig.get_bone_global_pose(rig.find_bone(id))

# Where each thing is just now.
func put(l:Dictionary,c:Dictionary,dt:float):
	var w:Dictionary=l.way
	if w.cape:
		var neck:=bone_at("neck")
		neck.origin+=neck.basis.y*.030-neck.basis.z*.030
		l.node.follow(neck,[bone_at("hips").origin,bone_at("chest").origin],ground if ground>-INF else global_position.y,dt)
		return
	var to:Transform3D
	if w.slot=="eyes":
		l.on=move_toward(l.on,l.want,dt*7.)
		var e:Dictionary=w.eyes
		var slip:float=sample(c.slip,clock,c.frames,false)[0]*blend if c.has("slip") else 0.
		var off:float=1.-l.on
		to=bone_at(w.bone)*Transform3D(Basis(Vector3.RIGHT,deg_to_rad(e.up[3]*off+e.slip[3]*slip)),Vector3(e.at[0],e.at[1],e.at[2]).lerp(Vector3(e.up[0],e.up[1],e.up[2]),off)+Vector3(e.slip[0],e.slip[1],e.slip[2])*slip)
	elif w.slot=="tail":
		var at:=bone_at(w.bone).origin
		if l.last.is_finite() and dt>0.:
			var push:Vector3=(at-l.last)/dt
			l.swing=(l.swing+((-push*.10).limit_length(.95)-l.swing)*minf(1.,dt*5.))
		l.last=at
		var down:Vector3=(Vector3.DOWN+Vector3(l.swing.x,0,l.swing.z)).normalized()
		var x:Vector3=global_basis.x.normalized()
		x=(x-down*x.dot(down)).normalized()
		to=Transform3D(Basis(x,-down,x.cross(-down)),at)*w.at
	else:
		to=bone_at(w.bone)*w.at
		# Balanced, and not very well.
		if l.has("tip"):to.basis=l.tip*to.basis
		# Sat down with it, it is in its hands.
		var held_:String=c.get("held","") if w.slot in ["mouth","arm"] and clip==w.plays else ""
		l.held=move_toward(l.held,1. if held_ else 0.,dt*6.)
		if held_:l.hand=held_
		if l.held>0.:
			var hand:Transform3D
			if l.hand=="hands":
				var a:=bone_at("hand_L").origin
				var b:=bone_at("hand_R").origin
				hand=Transform3D(global_basis.orthonormalized(),(a+b)*.5-global_basis.y.normalized()*.012+global_basis.z.normalized()*.018)*w.both
			elif l.hand=="mouth":hand=bone_at("head")*Transform3D(Basis(Vector3.RIGHT,deg_to_rad(14.)),Vector3(0,-.012,.058))*w.sip
			elif l.hand in ["lips","crown"]:
				var fist:=bone_at("hand_R").origin
				var face:Vector3=bone_at("head")*(Vector3(0,-.010,.064) if l.hand=="lips" else Vector3(0,.045,.0))
				hand=Transform3D(Basis.looking_at(fist-face,global_basis.y),fist)*w.reach
			else:hand=bone_at(l.hand)*Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(0,-.022,.012))*w.fist
			to=hand if l.held>=1. else blended(to,hand,smoothstep(0.,1.,l.held))
	if l.t<1.:
		# On its way there from wherever it was.
		l.t=minf(1.,l.t+dt/.17)
		to=blended(l.from,to,smoothstep(0.,1.,l.t))
	l.node.global_transform=to

static func blended(a:Transform3D,b:Transform3D,t:float)->Transform3D:
	var sa:=a.basis.get_scale()
	var sb:=b.basis.get_scale()
	return Transform3D(Basis(a.basis.orthonormalized().get_rotation_quaternion().slerp(b.basis.orthonormalized().get_rotation_quaternion(),t)).scaled_local(sa.lerp(sb,t)),a.origin.lerp(b.origin,t))

# Something in the hand, the mouth or the beak.
func hold(node:Node3D,bone:="",at:=Transform3D()):
	drop()
	if node==null:return
	var a:=BoneAttachment3D.new()
	a.bone_name=bone
	rig.add_child(a)
	a.add_child(node)
	node.transform=at
	held=node

func drop()->Node3D:
	if not is_instance_valid(held):
		held=null
		return null
	var n:=held
	var a:=n.get_parent()
	a.remove_child(n)
	a.queue_free()
	held=null
	return n
