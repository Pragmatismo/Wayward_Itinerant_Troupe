extends "res://preview.gd"
## Keep the plan renderer and door mechanics shared with the editor.
const Props=preload("res://prop_library.gd")
var routes=preload("res://runtime/routes.gd").new()
var objects={}
var animated={}
var portals={}
var walls={}
var hidden=[]
var changes
var obstacles=[]
# Frames are fixed for the life of a plan. Only the panels move.
const DRIVEN=preload("res://runtime/buggy.gd").KINDS
const DOOR_CELL=4.
const OPEN_RANGE=1.8
var door_cells={}
var door_revision=0
var plan

func instance_mesh(mesh:Mesh,at:Vector3,dimensions:Vector3,yaw:=0.0):
	super.instance_mesh(mesh,at,dimensions,yaw)
	if at==Vector3.ZERO:get_child(-1).set_meta("wall_mesh",true)

# Whoever is up against a wall can find out which one it is.
func add_feature(f,features):
	var from=get_child_count()
	super.add_feature(f,features)
	if f.kind=="Wall":
		for i in range(from,get_child_count()):
			if get_child(i) is StaticBody3D:get_child(i).set_meta("wall",f)

func _physics_process(_delta):
	pass

func _input(_event):
	pass

static func read_map(path):
	var doc=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not Plan.valid(doc):return {}
	Plan.normalize_positions(doc)
	return doc

func load_plan(doc,delta,focus):
	plan=doc
	changes=delta
	set_process_input(false)
	set_physics_process(false)
	var structure=doc.duplicate()
	# Keep the pedestrian boundary, but leave the taxi openings clear.
	if Plan.taxi_points(doc):
		structure.world=doc.world.duplicate(true)
		for gate in structure.world.gates:
			if gate.name in [doc.taxi.entry,doc.taxi.exit]:gate.closure="Open"
	structure.features=doc.features.filter(func(f):return f.kind in ["Pool","Wall","Tower"])
	structure.shelters=doc.features.filter(func(f):return Cat.entries.get(f.get("model",""),{}).has("shelter") and not changes.removed.has(f.id))
	build(structure,focus,22)
	camera.free()
	walker.free()
	for i in range(1,get_child_count()):
		var body=get_child(i)
		var prev=get_child(i-1)
		# Reuse the fitting and its existing click collider. The local +Z
		# axis already points into the room on either wall face.
		if body is StaticBody3D and prev.has_meta("mounted_kit"):
			var kit=prev.get_meta("mounted_kit").split("|")
			if kit[0] in animated or kit[0]=="wall_urinal":
				var id=prev.get_meta("fitting_id")
				var f={"id":id,"model":kit[0],"name":Cat.entries[kit[0]].title,"variant":kit[1],"state":kit[2],"rotation":rad_to_deg(prev.rotation.y)}
				Cat.set_rotation(f,f.rotation)
				if changes.states.has(id) and Cat.set_state(f,changes.states[id]):prev.mesh=Cat.mesh(Cat.appearance(f))
				objects[id]={"f":f,"node":prev,"body":body,"at":Vector2(prev.position.x,prev.position.z),"prop":false}
				body.set_meta("item",id)
		if body is StaticBody3D and prev.has_meta("wall_mesh") and body.get_child_count() and body.get_child(0) is CollisionShape3D and body.get_child(0).shape is ConcavePolygonShape3D and body.get_child(0).shape.backface_collision:
			body.collision_layer=4
			walls[body]=prev
	for d in doors:
		var at=Vector2(d.frame.global_position.x,d.frame.global_position.z)
		var reach=Vector2.ONE*OPEN_RANGE
		var lo=door_cell(at-reach)
		var hi=door_cell(at+reach)
		for x in range(lo.x,hi.x+1):
			for y in range(lo.y,hi.y+1):
				var cell=Vector2i(x,y)
				if not door_cells.has(cell):door_cells[cell]=[]
				door_cells[cell].append(d)
		d.id=d.frame.get_meta("fitting_id")
		d.open=changes.doors.get(d.id,d.open)
		# Route around swung leaves, even when starting with the door shut.
		if not d.sliding:
			pose_door(d,1.)
			for panel in d.panels:
				var tr=panel.body.global_transform
				obstacles.append({"swing":true,"center":Vector2(tr.origin.x,tr.origin.z),"size":Vector2(panel.width,.05),"yaw":tr.basis.get_euler().y})
		pose_door(d,float(d.open))
	for d in openings:
		d.id=d.frame.get_meta("fitting_id")
		# Which way is out is usually plain. Otherwise it is up to whoever drew the map.
		if d.has("panes") and not d.settled:
			d.reverse_swing=daylight.sheltered(d.frame.to_global(Vector3(0,0,-.6))) and not daylight.sheltered(d.frame.to_global(Vector3(0,0,.6)))
		d.open=changes.doors.get(d.id,d.open)
		pose_door(d,float(d.open))
	for f in doc.features:
		if f.kind=="Portal":
			portals[f.name]=Plan.points(f)[0]
		elif f.kind=="Object" and not changes.removed.has(f.id):
			if changes.states.has(f.id):Cat.set_state(f,changes.states[f.id])
			place(f)
	for f in changes.drops.values():place(f)
	if world_box.has_area():
		for gate in doc.world.gates:
			var point=Plan.WorldData.point(world_box,int(gate.edge),gate.offset)
			portals[gate.name]=point.clamp(world_box.position+Vector2.ONE*.8,world_box.end-Vector2.ONE*.8)
	routes.build(doc,obstacles)

func ground(p):
	if terrain.jetties:
		var j=terrain.jetty_at(p)
		if j:return Vector3(p.x,terrain.Jetty.height(j,(p-j.foot).dot(j.out)),p.y)
	return Vector3(p.x,terrain.height(terrain.heights,p),p.y)

func place(f):
	var at=Plan.points(f)[0]
	# Something placed before its model had versions to choose from takes the first.
	if Cat.entries.get(f.get("model",""),{}).has("variants") and not (f.has("variant") and f.has("state")):
		var look:PackedStringArray=Cat.appearance(f).split("|")
		f.variant=look[1]
		f.state=look[2]
	var mesh=Cat.mesh(Cat.appearance(f))
	var node=MeshInstance3D.new()
	var yaw=deg_to_rad(f.get("rotation",0))
	node.position=Vector3(at.x,f.get("elevation",0),at.y)
	node.rotation.y=yaw
	if not mesh:
		mesh=BoxMesh.new()
		mesh.size=Vector3(f.width,f.height,f.depth)
		node.position.y+=f.height*.5
		node.rotation.y=0
	node.mesh=mesh
	add_child(node)
	var prop=Props.assets.has(f.get("model",""))
	var bounds=mesh.get_aabb()
	var center=node.transform*bounds.get_center()
	var size=bounds.size
	if changes.drops.has(f.id):
		var lying:=fallen(mesh)
		if lying!=Transform3D():
			node.transform=node.transform*lying
			center=node.transform*bounds.get_center()
			size=(lying*bounds).size
	# Only block the occupied footprint below head height. Canopies overhang
	# several seating positions and don't need their own click target.
	if f.get("model")=="picnic_table":
		center=node.transform*Vector3(0,.39,0)
		size=Vector3(1.94,.78,1.67)
	elif f.get("model")=="resort_tree" and trunk(f).has_volume():
		var stem=trunk(f)
		size=Vector3(stem.size.x,2.92,stem.size.z)
		center=node.transform*Vector3(stem.get_center().x,1.46,stem.get_center().z)
	var obj={"f":f,"node":node,"prop":prop,"at":at}
	objects[f.id]=obj
	if f.get("model")=="hotel_stairs":
		# The navigation grid cannot represent the steps or their side walls.
		obstacles.append({"center":Vector2(center.x,center.z),"size":Vector2(size.x,size.z),"yaw":yaw,"tall":true})
		stair_collision(node.position,yaw)
		return
	if Cat.overhead(f):
		# Nothing to do with anybody down here.
		daylight.keep_over(node)
		add_block(obj,Vector3.ONE*.05,node.position,0.,false)
		return
	# Open-sided structures use only their occupied ground areas for routes and picking.
	var boxes=Cat.entries.get(f.get("model",""),{}).get("walk_boxes",[])
	if boxes is Dictionary:boxes=boxes.get(f.get("variant",""),[])
	if boxes:
		for box in boxes:
			var offset=Vector3(box[0],box[4]*.5,box[1])
			add_block(obj,Vector3(box[2],box[4],box[3]),node.transform*offset,yaw,true)
		return
	if f.get("model")=="bar_table":
		# The gaps between the chairs matter for entry from the side.
		var wide=f.variant.contains("for six")
		var pair=f.variant.contains("for two")
		var span=.84 if pair else .95
		add_block(obj,Vector3(1.98 if wide else span,.77,.93 if wide else span),node.transform*Vector3(0,.385,0),yaw,true)
		if f.state!="Bare":
			if wide:
				for side in [-1,1]:
					for x in [-.636,0,.636]:
						add_block(obj,Vector3(.5,.92,.56),node.transform*Vector3(x,.46,side*.74),yaw,true)
			else:
				var seats=2 if pair else 4
				for i in seats:
					var angle=i*TAU/seats
					var offset=Vector3(0,.46,-.68 if pair else -.745).rotated(Vector3.UP,angle)
					add_block(obj,Vector3(.5,.92,.56),node.transform*offset,yaw+angle,true)
		return
	var base=ground(at).y
	var solid=not prop and center.y+size.y*.5>base+.115 and center.y-size.y*.5<base+1.7
	add_block(obj,size,center,node.rotation.y,solid)
	if DRIVEN.has(f.get("model","")) and solid:
		obj.parking=obstacles.back()
		obj.collider_offset=node.transform.affine_inverse()*obj.body.transform

# Under a tree whose leaves start above head height only the stem is in the way.
# Bushier trees, and conifers that sweep the ground, still take up all their space.
var stems={}
func trunk(f)->AABB:
	var key=Cat.appearance(f)
	if stems.has(key):return stems[key]
	var box=AABB()
	var id=key.split("|")
	for part in Cat.entries[id[0]].variants[id[1]][id[2]]:
		var at=Vector3(part[2],part[3],part[4])
		var size=Vector3(part[5],part[6],part[7])
		if maxf(size.x,size.z)>.5 and at.y>.6 and at.y-size.y*.5<1.55:
			box=AABB()
			break
		if at.y-size.y*.5>.9:continue
		var piece=AABB(at-size*.5,size)
		box=box.merge(piece) if box.has_volume() else piece
	stems[key]=box
	return box

func add_block(obj,size,center,yaw,solid):
	collision(size.max(Vector3.ONE*.035),center,yaw)
	var body=get_child(-1)
	body.set_meta("item",obj.f.id)
	if solid:
		# Nobody walks through anything they cannot see over.
		obstacles.append({"center":Vector2(center.x,center.z),"size":Vector2(size.x,size.z),"yaw":yaw,"tall":center.y+size.y*.5>ground(Vector2(center.x,center.z)).y+1.25})
	else:body.collision_layer=8
	obj.body=body

func change(obj,value):
	if not Cat.set_state(obj.f,value):return false
	changes.states[obj.f.id]=value
	# Somebody may have been in the middle of it when it went.
	if is_instance_valid(obj.node):obj.node.mesh=Cat.mesh(Cat.appearance(obj.f))
	return true

func remove_prop(obj):
	var id=obj.f.id
	if not changes.drops.erase(id):changes.removed[id]=true
	objects.erase(id)
	obj.node.queue_free()
	obj.body.queue_free()

# How something long comes to rest when it is put down: a mallet or a parasol
# has nothing to stand on, so it lies on whichever side brings it lowest.
static var falls:={}
static func fallen(mesh:Mesh)->Transform3D:
	if falls.has(mesh):return falls[mesh]
	var out:=Transform3D()
	var box:=mesh.get_aabb()
	if box.size.y>.45 and box.size.y>maxf(box.size.x,box.size.z):
		var points:=mesh.get_faces()
		var foot:=AABB()
		var some:=false
		for v in points:
			if v.y<box.position.y+box.size.y*.04:
				foot=foot.expand(v) if some else AABB(v,Vector3.ZERO)
				some=true
		if minf(foot.size.x,foot.size.z)<box.size.y*.15:
			var low:=INF
			for along in ["x","z"]:
				var flat:=PackedVector2Array()
				var middle:=Vector2.ZERO
				for v in points:
					flat.append(Vector2(v[along],v.y))
					middle+=flat[-1]/points.size()
				var hull:=Geometry2D.convex_hull(flat)
				for i in hull.size()-1:
					var way:=hull[i+1]-hull[i]
					if way.length()<.02:continue
					way=way.normalized()
					# Only a side that has the weight over it.
					var over:=way.dot(middle-hull[i])
					if over<0. or over>way.dot(hull[i+1]-hull[i]):continue
					var up:=way.orthogonal()
					if up.dot(middle-hull[i])<0.:up=-up
					var high:float=up.dot(middle-hull[i])
					if high>=low:continue
					low=high
					var turn:=up.angle_to(Vector2(0,1))
					var tip:=Basis(Vector3.BACK if along=="x" else Vector3.LEFT,turn)
					var lies:=Transform3D(tip)*box
					var least:=INF
					for v in points:least=minf(least,(tip*v).y)
					out=Transform3D(tip,Vector3(-lies.get_center().x,-least,-lies.get_center().z))
	falls[mesh]=out
	return out

func drop(item,at):
	var f={"model":item.asset,"id":Plan.uid(),"name":Props.assets[item.asset].title,
		"points":[[at.x,at.z]],"elevation":at.y,"variant":item.variant,"state":item.state}
	changes.drops[f.id]=f
	place(f)
	return objects[f.id]

func toggle(d,on):
	d.erase("auto_close")
	d.open=on
	changes.doors[d.id]=on

func nearest_door(p,limit:=1.7):
	var found={}
	for d in doors:
		var at=d.frame.global_position
		var dist=p.distance_to(Vector2(at.x,at.z))
		if dist<limit:
			found=d
			limit=dist
	return found

# What a person at p could open or close by hand: a door, a window or a pair of curtains.
func nearest_opening(p,limit:=1.7):
	var found=nearest_door(p,limit)
	if found:limit=p.distance_to(Vector2(found.frame.global_position.x,found.frame.global_position.z))
	for d in openings:
		# A wide window can be reached anywhere along it.
		var at=d.frame.to_local(Vector3(p.x,d.frame.global_position.y,p.y))
		var dist=Vector2(maxf(0.,absf(at.x)-d.width*.5),at.z).length()
		if (at.z>0. or d.has("panes")) and dist<limit:
			found=d
			limit=dist
	return found

static func door_cell(p:Vector2)->Vector2i:
	return Vector2i((p/DOOR_CELL).floor())

func open_route(p,path,step):
	# Only open the doors the next two metres actually cross. Two
	# neighbouring open leaves can otherwise seal a narrow corridor.
	var cell=door_cell(p)
	if not door_cells.has(cell):return
	for d in door_cells[cell]:
		if d.get("locked",false):continue
		var center=d.frame.global_position
		if p.distance_squared_to(Vector2(center.x,center.z))>OPEN_RANGE*OPEN_RANGE:continue
		var inv=d.frame.global_transform.affine_inverse()
		var last=inv*Vector3(p.x,0,p.y)
		for i in range(step,mini(step+11,path.size())):
			var at=inv*Vector3(path[i].x,0,path[i].y)
			if last.z*at.z<=0 and absf(at.x)<d.width*.5:
				if not d.open:
					toggle(d,true)
					d.auto_close=1.2
				elif d.has("auto_close"):d.auto_close=1.2
				break
			last=at

func tick(dt):
	for d in doors:
		if d.amount!=float(d.open):
			door_revision+=1
			pose_door(d,move_toward(d.amount,float(d.open),dt*(d.get("pull",1.28) if d.has("shutter") else 3.5)))
	for d in openings:
		# Somebody has to get their hands to it first.
		if d.get("wait",0.)>0.:d.wait-=dt
		elif d.amount!=float(d.open):pose_door(d,move_toward(d.amount,float(d.open),dt*1.1))

func cutaway(from,to,enabled):
	for mesh in hidden:mesh.show()
	hidden.clear()
	if not enabled:return
	var ray=PhysicsRayQueryParameters3D.create(from,to,4)
	var exclude=[]
	for i in 8:
		var hit=get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit:break
		var mesh=walls[hit.collider]
		mesh.hide()
		hidden.append(mesh)
		exclude.append(hit.rid)
		ray.exclude=exclude

# One optional unlit mesh, built only when the sandbox inspector requests it.
var overlay_key=""
var overlay_view
func show_overlay(key):
	overlay_key=key
	if overlay_view:
		overlay_view.queue_free()
		overlay_view=null
	var layer=plan.get("overlays",{}).get(key,{})
	if not layer.get("floor_tiles",{}):return
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in layer.floor_tiles:
		var base=Vector2(Plan.cell_at(cell))
		for part in layer.get("floor_parts",{}).get(cell,[{"id":layer.floor_tiles[cell]}]):
			if part.id=="":continue
			var polygon=Plan.points(part) if part.has("points") else PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
			mesh.set_color(Plan.layer_colour(int(part.id)))
			for i in range(2,polygon.size()):
				for j in [0,i-1,i]:mesh.add_vertex(ground(base+polygon[j])+Vector3.UP*.05)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay_view=MeshInstance3D.new()
	overlay_view.mesh=mesh.commit()
	overlay_view.material_override=mat
	overlay_view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(overlay_view)
