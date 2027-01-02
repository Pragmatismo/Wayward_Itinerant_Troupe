extends RefCounted
## Furniture as it really is, for anybody small enough to care. To people a table is a solid box.
## To a monkey it is a top and four legs, with a perfectly good way through.
##
## Only what is near is made, a little at a time, and it is on layers of its own. Whoever wants
## it looks at MASK. Nothing else in the world can tell it is there.
const Cat=preload("res://catalog.gd")
const Kit=preload("res://kit_mesh.gd")
const THINGS=16          # furniture, trees and props
const PLACE=32           # ground, walls, doors, roofs, fences and the edge of the world
const FINE=64            # ropes and wires. As solid as anything, but a camera can see past them
const MASK=THINGS|PLACE|FINE
const NEAR=14.
const FAR=20.
const BIGGEST=16.        # nothing in the library reaches further than this from its middle
const EACH=3             # made in one step
const BLOCK=.9           # a solid block at least this big every way has a middle to be in
const DEEP=.1            # and this far in is in it
# Leaves give way, water parts, and print is only on the surface.
const SOFT=["crown","leaf","lash","lettering","print","floor_print","printed_ball","spa_water","mud","neon","broadcast"]
# A part can also say what it is made of, thirteenth in its row. canvas is stretched tight, and
# whatever lands on it goes up again. line is a rope or a wire. loose is hung up and gives way.
const LOOSE="loose"
const KINDS=["","canvas","line"]
static var shapes:={}    # look -> a shape for each of those, or null
static var lumps:={}     # look -> its big solid blocks
static var sizes:={}     # look -> the furthest any of it is from the middle
var world
var holds=preload("res://runtime/holds.gd").new()   # and where to grab it
var made:={}             # object id -> {"body","look","at"}
var wait:=0.

func enter(w):
	world=w
	made.clear()
	for body in w.find_children("*","StaticBody3D",true,false):
		if not body.has_meta("item"):body.collision_layer|=PLACE
	roof()
	holds.enter(self)

# To people a ceiling is something overhead. To anybody who can get up there it is a floor.
func roof():
	var mesh:Mesh=world.daylight.roof.mesh
	if mesh==null or mesh.get_surface_count()==0:return
	var body:=StaticBody3D.new()
	var c:=CollisionShape3D.new()
	c.shape=mesh.create_trimesh_shape()
	c.shape.backface_collision=true
	body.add_child(c)
	body.collision_layer=PLACE
	body.collision_mask=0
	body.set_meta("roof",true)
	world.add_child(body)
	# Nobody gets into the floors above, or up the side of them.
	for tower in world.daylight.tower.node.get_children():
		var up:=StaticBody3D.new()
		var side:=CollisionShape3D.new()
		side.shape=tower.mesh.create_trimesh_shape()
		side.shape.backface_collision=true
		up.add_child(side)
		up.collision_layer=PLACE
		up.collision_mask=0
		world.add_child(up)

static func stuff(row:Array)->String:
	return row[12] if row.size()>12 and row[12] is String else ""

# The hard parts of something by what they are made of. None at all if a monkey could walk
# straight through it.
static func shape(look:String)->Array:
	if shapes.has(look):return shapes[look]
	var keys:=look.split("|")
	var out:=[null,null,null]
	if keys.size()==3:
		var all:Array=Cat.entries[keys[0]].variants[keys[1]][keys[2]]
		var piles:=[[],[],[]]
		for row in all:
			# So does washing.
			if row[0] is String and (row[0] in SOFT or stuff(row)==LOOSE or row[0]=="cloth" and row[12].get("lie","")=="hung"):continue
			piles[maxi(0,KINDS.find(stuff(row)))].append(row)
		for i in 3:
			if piles[i]:out[i]=moulded(Cat.mesh(look) if piles[i].size()==all.size() else Kit.build(piles[i]))
	else:out[0]=moulded(Cat.mesh(look))
	shapes[look]=out
	return out

static func moulded(mesh:Mesh)->Shape3D:
	var s:ConcavePolygonShape3D=mesh.create_trimesh_shape() if mesh and mesh.get_surface_count() else null
	if s:s.backface_collision=true
	return s

# A house is near when its front door is, not when the middle of it is.
static func size(look:String)->float:
	if not sizes.has(look):
		var m:=Cat.mesh(look)
		var box:=m.get_aabb() if m else AABB()
		sizes[look]=maxf(box.position.length(),box.end.length())
	return sizes[look]

# Keep up with wherever they have got to. all makes everything near at once.
func follow(at:Vector2,dt:=1.,all:=false):
	wait-=dt
	if wait>0. and not all:return
	wait=.1
	holds.collect()
	for id in made.keys():
		var m:Dictionary=made[id]
		var o=world.objects.get(id)
		if o==null or not is_instance_valid(o.node) or o.at.distance_to(at)>FAR+size(m.look) or m.look!=Cat.appearance(o.f):forget(id)
		elif m.at!=o.node.global_transform:
			m.at=o.node.global_transform
			for body in m.all:body.global_transform=m.at
	var todo:=[]
	for id in world.objects:
		var o:Dictionary=world.objects[id]
		# What floats is somewhere else by now. afloat.gd keeps something solid under each of those.
		if made.has(id) or not is_instance_valid(o.node) or Cat.entries.get(o.f.get("model",""),{}).has("floats"):continue
		var d:float=o.at.distance_to(at)
		if d>NEAR+BIGGEST:continue
		d-=size(Cat.appearance(o.f))
		if d<NEAR:todo.append([d,id])
	if not all and todo.size()>EACH:
		todo.sort_custom(func(a,b):return a[0]<b[0])
		todo.resize(EACH)
	for row in todo:make(row[1])

func make(id):
	var o:Dictionary=world.objects[id]
	var look:=Cat.appearance(o.f)
	var all:=[]
	var kinds:=shape(look)
	for i in 3:
		if kinds[i]==null:continue
		var body:=StaticBody3D.new()
		var c:=CollisionShape3D.new()
		c.shape=kinds[i]
		body.add_child(c)
		body.collision_layer=FINE if KINDS[i]=="line" else THINGS
		body.collision_mask=0
		body.set_meta("thing",id)
		if KINDS[i]:body.set_meta(KINDS[i],true)
		world.add_child(body)
		body.global_transform=o.node.global_transform
		all.append(body)
	made[id]={"body":all[0] if all else null,"all":all,"look":look,"at":o.node.global_transform}

func forget(id):
	for body in made[id].all:if is_instance_valid(body):body.queue_free()
	made.erase(id)

# The big solid blocks a model is made of: [the way into it, half its size, whether it is round].
static func blocks(look:String)->Array:
	if lumps.has(look):return lumps[look]
	var keys:=look.split("|")
	var out:=[]
	if keys.size()==3:
		for row in Cat.entries[keys[0]].variants[keys[1]][keys[2]]:
			if row[0] is not String or row[0] not in ["box","padded","wall","round","gable"] or stuff(row)==LOOSE:continue
			var half:=Vector3(row[5],row[6],row[7])*.5
			if minf(half.x,minf(half.y,half.z))*2.<BLOCK:continue
			out.append([Transform3D(Kit.facing(row),Vector3(row[2],row[3],row[4])).affine_inverse(),half,row[0]])
	lumps[look]=out
	return out

# In the middle of something with no inside to it, such as a house that is only a front.
func within(p:Vector3,deep:=DEEP)->bool:
	for m in made.values():
		if blocks(m.look).is_empty() or m.at.origin.distance_to(p)>size(m.look):continue
		var at:Vector3=m.at.affine_inverse()*p
		for b in blocks(m.look):
			var q:Vector3=b[0]*at
			var far:Vector3=b[1]-Vector3.ONE*deep
			if absf(q.x)>far.x or absf(q.y)>far.y or absf(q.z)>far.z:continue
			if b[2]=="round" and Vector2(q.x/far.x,q.z/far.z).length()>1.:continue
			if b[2]=="gable" and absf(q.x)/b[1].x+(q.y+b[1].y)/(b[1].y*2.)>.9:continue
			return true
	return false
