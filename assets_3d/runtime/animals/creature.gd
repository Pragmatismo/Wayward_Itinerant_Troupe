extends Node3D
## The body of one animal: a skeleton, a skin that bends with it, and clips blended together.
## It knows nothing about behaviour. animal.gd says what to play and where to be.
const Layers=preload("res://layers.gd")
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
var worn:={}                   # what it has on -> {"node","on","up","slip","down"}
var look:=Vector2.ZERO         # how far round and up the head has turned
var gaze:=Vector2.ZERO
var pose_now:={}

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

static var closet:={}
# Everything there is to put on.
static func clothes()->Dictionary:
	if closet.is_empty():
		var d=Layers.json(root.path_join("wear.json"))
		if d is Dictionary:
			for k in d:
				if d[k] is Dictionary:closet[k]=d[k]
	return closet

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
	var closed:=clip in ["sleep","rub"] and blend>.6 or blink<0.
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
		if name_=="neck":rot=rot*Quaternion.from_euler(Vector3(-look.y*.4,look.x*.45,0))
		elif name_=="head":rot=rot*Quaternion.from_euler(Vector3(-look.y*.6,look.x*.55,0))
		rig.set_bone_pose_rotation(i,rot)
		rig.set_bone_pose_position(i,rig.get_bone_rest(i).origin+move)
		rig.set_bone_pose_scale(i,Vector3.ONE*maxf(.001,size))
	pose_now=now
	for id in worn:
		worn[id].on=move_toward(worn[id].on,worn[id].want,dt*7.)
		set_wear(id,sample(c.slip,clock,c.frames,false)[0]*blend if c.has("slip") else 0.)

# Where a joint is just now, in the world.
func joint(id:String)->Vector3:
	var b:=rig.find_bone(id)
	return rig.global_transform*rig.get_bone_global_pose(b).origin if b>=0 else global_position+Vector3.UP*.2

# Puts something on, or only pushed up out of the way until settle() sees to it.
func wear(id:String,up:=false)->bool:
	var d:Dictionary=clothes().get(id,{})
	if worn.has(id) or not d.has(kind):return false
	var a:=BoneAttachment3D.new()
	a.bone_name=d[kind].bone
	rig.add_child(a)
	var n:=MeshInstance3D.new()
	n.mesh=preload("res://kit_mesh.gd").build(d.parts)
	a.add_child(n)
	worn[id]={"node":n,"on":0. if up else 1.,"want":0. if up else 1.}
	set_wear(id,0.)
	return true

func settle():for w in worn.values():w.want=1.
func unsettled()->bool:return worn.values().any(func(w):return w.want<1.)

func bare(id:String):
	if not worn.has(id):return
	worn[id].node.get_parent().queue_free()
	worn.erase(id)

# slip is how far down the nose.
func set_wear(id:String,slip:float):
	var d:Dictionary=clothes()[id][kind]
	var w:Dictionary=worn[id]
	var off:float=1.-w.on
	var at:=Vector3(d.at[0],d.at[1],d.at[2]).lerp(Vector3(d.up[0],d.up[1],d.up[2]),off)+Vector3(d.slip[0],d.slip[1],d.slip[2])*slip
	w.node.transform=Transform3D(Basis(Vector3.RIGHT,deg_to_rad(d.up[3]*off+d.slip[3]*slip)),at)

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
