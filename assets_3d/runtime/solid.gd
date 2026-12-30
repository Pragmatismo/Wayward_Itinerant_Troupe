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
const MASK=THINGS|PLACE
const NEAR=14.
const FAR=20.
const EACH=3             # made in one step
# Leaves give way, water parts, and print is only on the surface.
const SOFT=["crown","leaf","lash","lettering","print","floor_print","printed_ball","spa_water","mud","neon","broadcast"]
static var shapes:={}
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

# The hard parts of something, or null if a monkey could walk straight through it.
static func shape(look:String)->Shape3D:
	if shapes.has(look):return shapes[look]
	var keys:=look.split("|")
	var mesh:Mesh
	if keys.size()==3:
		var all:Array=Cat.entries[keys[0]].variants[keys[1]][keys[2]]
		# So does washing.
		var hard:=all.filter(func(row):return not (row[0] is String and (row[0] in SOFT or row[0]=="cloth" and row[12].get("lie","")=="hung")))
		mesh=Cat.mesh(look) if hard.size()==all.size() else Kit.build(hard) if hard else null
	else:mesh=Cat.mesh(look)
	var s:ConcavePolygonShape3D=mesh.create_trimesh_shape() if mesh and mesh.get_surface_count() else null
	if s:s.backface_collision=true
	shapes[look]=s
	return s

# Keep up with wherever they have got to. all makes everything near at once.
func follow(at:Vector2,dt:=1.,all:=false):
	wait-=dt
	if wait>0. and not all:return
	wait=.1
	for id in made.keys():
		var m:Dictionary=made[id]
		var o=world.objects.get(id)
		if o==null or not is_instance_valid(o.node) or o.at.distance_to(at)>FAR or m.look!=Cat.appearance(o.f):forget(id)
		elif m.at!=o.node.global_transform:
			m.at=o.node.global_transform
			if m.body:m.body.global_transform=m.at
	var todo:=[]
	for id in world.objects:
		var o:Dictionary=world.objects[id]
		if made.has(id) or not is_instance_valid(o.node):continue
		var d:float=o.at.distance_squared_to(at)
		if d<NEAR*NEAR:todo.append([d,id])
	if not all and todo.size()>EACH:
		todo.sort_custom(func(a,b):return a[0]<b[0])
		todo.resize(EACH)
	for row in todo:make(row[1])

func make(id):
	var o:Dictionary=world.objects[id]
	var look:=Cat.appearance(o.f)
	var s:=shape(look)
	var body:StaticBody3D
	if s:
		body=StaticBody3D.new()
		var c:=CollisionShape3D.new()
		c.shape=s
		body.add_child(c)
		body.collision_layer=THINGS
		body.collision_mask=0
		body.set_meta("thing",id)
		world.add_child(body)
		body.global_transform=o.node.global_transform
	made[id]={"body":body,"look":look,"at":o.node.global_transform}

func forget(id):
	if is_instance_valid(made[id].body):made[id].body.queue_free()
	made.erase(id)
