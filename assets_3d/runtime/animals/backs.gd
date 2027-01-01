extends RefCounted
## Something to stand on, where an animal is big enough. back in its species file is a list of beams
## along its bones: [bone, from, to, how wide, how deep], in metres in the resting pose. They go
## wherever the bones go, so a neck that is down for the grass is a way up.
##
## Nothing here is made until a game asks for it by calling follow() every step. The blocks are on
## the same layers as the furniture in solid.gd, with the animal under "beast" and the bone under
## "bone". by() is how far a block has moved since the step before, for carrying whatever is on it.
## springy in the species file gives like a cushion. See canvas in solid.gd.
const NEAR:=16.
const FAR:=22.
var h                    # animals.gd
var layer:=16            # THINGS in solid.gd
var made:={}             # animal -> [{"body","bone","rest","was"}]

func setup(herd):h=herd

static func beam(row:Array)->Array:
	var u:=Vector3(row[1][0],row[1][1],row[1][2])
	var v:=Vector3(row[2][0],row[2][1],row[2][2])
	var along:=(v-u).normalized()
	return [Transform3D(Basis(Vector3.RIGHT,along.cross(Vector3.RIGHT).normalized(),along),(u+v)*.5),Vector3(row[3],row[4],u.distance_to(v))]

func follow(at:Vector2):
	for a in made.keys():
		if not is_instance_valid(a) or a not in h.list or a.here.distance_to(at)>FAR:forget(a)
	for a in h.list:
		if a.def.has("back") and not made.has(a) and a.here.distance_to(at)<NEAR:make(a)
	for a in made:
		var rig:Skeleton3D=a.body.rig
		for m in made[a]:
			m.was=m.body.global_transform
			m.body.global_transform=place(a,rig,m)

func place(a,rig:Skeleton3D,m:Dictionary)->Transform3D:
	return Transform3D((rig.global_basis*rig.get_bone_global_pose(m.bone).basis*rig.get_bone_global_rest(m.bone).basis.inverse()).orthonormalized(),rig.global_transform*rig.get_bone_global_pose(m.bone)*rig.get_bone_global_rest(m.bone).affine_inverse()*m.rest.origin)*Transform3D(m.rest.basis,Vector3.ZERO)

func make(a):
	var all:=[]
	var rig:Skeleton3D=a.body.rig
	var size:float=a.size_()
	for row in a.def.back:
		var b:=beam(row)
		var body:=StaticBody3D.new()
		var c:=CollisionShape3D.new()
		c.shape=BoxShape3D.new()
		c.shape.size=b[1]*size
		body.add_child(c)
		body.collision_layer=layer
		body.collision_mask=0
		body.set_meta("beast",a)
		body.set_meta("bone",row[0])
		if a.def.get("springy",false):body.set_meta("canvas",true)
		h.g.world.add_child(body)
		var m:={"body":body,"bone":rig.find_bone(row[0]),"rest":b[0]}
		body.global_transform=place(a,rig,m)
		m.was=body.global_transform
		all.append(m)
	made[a]=all

func forget(a):
	for m in made[a]:if is_instance_valid(m.body):m.body.queue_free()
	made.erase(a)

func clear():
	for a in made.keys():forget(a)

# From where a block was to where it is.
func by(body)->Transform3D:
	for m in made.get(body.get_meta("beast"),[]):if m.body==body:return m.body.global_transform*m.was.affine_inverse()
	return Transform3D()
