extends Node3D
const Plan = preload("res://plan.gd")
const Cat=preload("res://catalog.gd")
var photos:=preload("res://photos.gd").new()
var terrain
var world_box:=Rect2()
var spawn:=Vector3.ZERO
var boundaries:=Node3D.new()
var footprints_only:=false
var detail:=2
var show_wall_items:=true
var daylight:=preload("res://daylight.gd").new()
var sun:=DirectionalLight3D.new()
var env:=Environment.new()
var roster
var ghost_id:=""
# The map editor picks things by sum, so it needs no collision except the ground.
var editing:=false
var camera := Camera3D.new()
var walker := CharacterBody3D.new()
var eye := Camera3D.new()
var walking := false
var centre := Vector3.ZERO
var span := 22.0
var spin := 35.0
var tilt := 30.0

func solid(mesh: PrimitiveMesh, at: Vector3, colour: Color, parent: Node3D):
	var node := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color=colour
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.material_override=mat
	node.mesh=mesh
	node.position=at
	parent.add_child(node)
	return node

func block(dims: Vector3, at: Vector3, ink: Color, angle:=0.0):
	var body := StaticBody3D.new()
	add_child(body)
	body.position=at
	body.rotation.y=angle
	var box := BoxMesh.new()
	box.size=dims
	solid(box,Vector3.ZERO,ink,body)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size=dims
	col.shape=shape
	body.add_child(col)
	return body.get_child(0)

func person(f: Dictionary, at: Vector3, ink: Color):
	if roster and not footprints_only:
		var actor=roster.figure(f.id)
		if actor:
			add_child(actor)
			actor.position=at
			actor.rotation_degrees.y=f.get("rotation",0)
			if f.id==ghost_id:
				for m in actor.find_children("*","MeshInstance3D",true,false):fade_origin(m)
			return
	var figure := Node3D.new()
	add_child(figure)
	figure.position=at
	figure.scale=Vector3(f.width/.52,f.height/1.75,f.depth/.32)
	for part in [[0,1.61,.24,.28],[0,1.17,.34,.62],[-.205,1.16,.10,.61],[.205,1.16,.10,.61],[-.105,.45,.15,.90],[.105,.45,.15,.90]]:
		var capsule := CapsuleMesh.new()
		capsule.radius=part[2]/2
		capsule.height=part[3]
		solid(capsule,Vector3(part[0],part[1],0),ink,figure)

func build(doc: Dictionary, focus: Vector2, view_span: float):
	if doc.has("photos"):photos.images=doc.photos
	if Plan.WorldData.active(doc):
		world_box=Plan.WorldData.box(doc.world)
		focus=focus.clamp(world_box.position+Vector2.ONE*.4,world_box.end-Vector2.ONE*.4)
	centre=Vector3(focus.x,0,focus.y)
	span=clampf(view_span,4,10000)
	var bounds := Plan.bounds(doc,focus)
	if not world_box.has_area():bounds=bounds.grow(maxf(40,span))
	terrain=preload("res://landscape.gd").new(doc)
	if not world_box.has_area() and terrain.cells.is_empty():block(Vector3(bounds.size.x,.15,bounds.size.y),Vector3(bounds.get_center().x,-.08,bounds.get_center().y),Color("#596a68"))
	add_child(boundaries)
	draw_floor(doc.floor_tiles,doc.get("floor_turns",{}),doc.get("floor_parts",{}),doc,bounds)
	terrain.basins(self)
	if world_box.has_area():preload("res://scenery.gd").new().build(self,doc.world)
	# The map editor adds these itself, so it can change one without the rest.
	for kind in ["Region","Floor","Wall","Object","Person","Portal"] if not editing else []:
		for f in doc.features:
			if f.kind==kind:add_feature(f,doc.features)
	add_child(sun)
	daylight.setup(self,doc)
	camera.environment=env
	eye.environment=env
	add_child(camera)
	add_child(walker)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height=1.75
	capsule.radius=.23
	collider.shape=capsule
	collider.position.y=.875
	walker.add_child(collider)
	walker.add_child(eye)
	eye.position.y=1.6
	spawn=centre+Vector3.UP*(terrain.height(terrain.heights,focus)+.15)
	var basin:Dictionary=terrain.pool_at(focus)
	if not basin.is_empty():spawn.y=basin.rim+.2
	walker.position=spawn
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	refresh()
	camera.current=true

# Twenty of the same shrub can share one shape.
static var shapes:={}
static func shape_of(f:Dictionary)->ConcavePolygonShape3D:
	var id:=Cat.appearance(f)
	if not shapes.has(id):shapes[id]=Cat.mesh(id).create_trimesh_shape()
	return shapes[id]

func add_feature(f:Dictionary,features:Array):
	var p := Plan.points(f)
	var at := Vector3(p[0].x,0,p[0].y)
	var ink := Color(Plan.COLORS[f.kind])
	match f.kind:
		"Wall":
			Plan.Walls.render(self,f,features)
		"Object":
			if footprints_only:return
			var model:Mesh=Cat.mesh(Cat.appearance(f))
			at.y=f.get("elevation",0)
			if model and detail==2:
				at.y=f.get("elevation",0)
				var visual=instance_mesh(model,at,Vector3.ONE,deg_to_rad(f.get("rotation",0)))
				if f.id==ghost_id:fade_origin(visual)
				if Cat.overhead(f):
					visual.set_meta("overhead",f.id)
					if not editing:daylight.keep_over(visual)
				if editing:pass
				elif f.model=="hotel_stairs":
					stair_collision(at,deg_to_rad(f.get("rotation",0)))
				elif Cat.entries.get(f.model,{}).has("variants"):
					var body:=StaticBody3D.new()
					var collider:=CollisionShape3D.new()
					var shape:=shape_of(f)
					if f.model=="tennis_net":shape.backface_collision=true
					collider.shape=shape
					body.add_child(collider)
					body.position=at
					body.rotation.y=deg_to_rad(f.get("rotation",0))
					add_child(body)
				else:
					var extent:=model.get_aabb()
					var yaw:=deg_to_rad(f.get("rotation",0))
					collision(extent.size,at+extent.get_center().rotated(Vector3.UP,yaw),yaw)
			else:
				var visual=block(Vector3(f.width,f.height,f.depth),at+Vector3.UP*f.height/2,Color("#559dc5") if model else Color("#8796c4"))
				if f.id==ghost_id:fade_origin(visual)
		"Person": person(f,at+Vector3.UP*terrain.height(terrain.heights,p[0]),ink)
		"Portal": block(Vector3(.3,.04,.3),at+Vector3.UP*terrain.height(terrain.heights,p[0]),ink)
		"Region": boundary(p,Color(f.get("colour",Plan.REGION_PALETTE[0])))

# The two sloped walk surfaces meet the transfer landing at the object's origin.
# A capsule can climb these continuously without catching on each 17 cm riser.
func stair_collision(at:Vector3,yaw:float):
	var body:=StaticBody3D.new()
	body.position=at
	body.rotation.y=yaw
	add_child(body)
	for span in [[3.0,.6,0.0,1.36],[.6,-.6,1.36,1.36],[-.6,-3.0,1.36,2.72]]:
		for side in [-1,0,1]:
			var points:=PackedVector3Array()
			var rail_height:=.9 if side!=0 else 0.0
			var half_width:=.04 if side!=0 else .82
			for end in 2:
				for edge in [-1,1]:
					var x:float=side*.86+edge*half_width
					points.append(Vector3(x,-.01,span[end]))
					points.append(Vector3(x,span[end+2]+rail_height,span[end]))
			var hull:=ConvexPolygonShape3D.new()
			hull.points=points
			hull.margin=.001
			var collider:=CollisionShape3D.new()
			collider.shape=hull
			body.add_child(collider)

func set_lighting(preset:String):
	daylight.set_time(daylight.hour,preset)

func refresh():
	daylight.set_focus(centre)
	camera.rotation_degrees=Vector3(-tilt,spin,0)
	camera.size=span
	camera.far=maxf(1000,span*5)
	camera.position=centre+camera.basis.z*maxf(35,span*2)

var doors:Array=[]
# Curtains and windows. Kept apart from the doors, because nobody walks through these.
var openings:Array=[]
var use_requested:=false

func register_door(frame:Node3D,it:Dictionary,dim:Array):
	if it.asset in Plan.Walls.Catalog.SHUTTERS:
		var shutter:=Plan.Walls.Shutter.register(frame,it,dim)
		doors.append(shutter)
		pose_door(shutter,shutter.amount)
		return
	var panels:=[]
	var single:=frame.has_node("Leaf")
	var sliding:bool=it.asset=="Elevator doors"
	for pivot in frame.get_children():
		if pivot is MeshInstance3D:continue
		var hand:float=1 if pivot.position.x<0 else -1
		var width:float=dim[1]-.118 if single else (dim[1]-.105)/2
		if single and it.flip:
			hand=-hand
			pivot.scale.x=-1
			pivot.position.x=-pivot.position.x
		var body:=AnimatableBody3D.new()
		body.sync_to_physics=false
		var col:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=Vector3(width,dim[2]-.073,.045)
		col.shape=shape
		body.add_child(col)
		frame.add_child(body)
		body.set_meta("door_frame",frame)
		panels.append({"pivot":pivot,"body":body,"x":pivot.position.x,"hand":hand,"width":width,"height":shape.size.y})
	var door:={"cubicle":it.asset=="Cubicle door","frame":frame,"width":dim[1],"height":dim[2],"open":it.open,"reverse_swing":it.get("reverse_swing",false),"sliding":sliding,"panels":panels,"amount":1.0 if it.open else 0.0}
	doors.append(door)
	pose_door(door,door.amount)

func pose_door(door:Dictionary,amount:float):
	door.amount=amount
	if door.has("curtain"):
		Plan.Walls.Curtains.pose(door.curtain,amount)
		return
	if door.has("panes"):
		Plan.Walls.Windows.set_open(door,amount)
		return
	if door.has("shutter"):
		Plan.Walls.Shutter.pose(door,amount)
		return
	for panel in door.panels:
		var pivot:Node3D=panel.pivot
		pivot.position.x=panel.x-panel.hand*amount*panel.width if door.sliding else panel.x
		pivot.rotation.y=0 if door.sliding else -panel.hand*amount*deg_to_rad(85)*(-1 if door.reverse_swing else 1)
		panel.body.rotation.y=pivot.rotation.y
		var offset:=Vector3(panel.hand*panel.width/2,panel.height/2+.006,0)
		panel.body.position=pivot.position+offset.rotated(Vector3.UP,pivot.rotation.y)

func use_door():
	var origin:=eye.global_position
	var end:=origin-eye.global_basis.z*2.3
	var query:=PhysicsRayQueryParameters3D.create(origin,end)
	query.exclude=[walker.get_rid()]
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	var nearest:=origin.distance_to(end)
	var choice:Dictionary={}
	if not hit.is_empty():nearest=origin.distance_to(hit.position)+.01
	for door in doors+openings:
		var frame:Node3D=door.frame
		if not hit.is_empty() and hit.collider.has_meta("door_frame") and hit.collider.get_meta("door_frame")==frame:
			choice=door
			break
		var box:=AABB(Vector3(-door.width/2,0,-.03),Vector3(door.width,door.height,.06))
		var at=box.intersects_segment(frame.to_local(origin),frame.to_local(end))
		if at!=null and origin.distance_to(frame.to_global(at))<nearest:
			nearest=origin.distance_to(frame.to_global(at))
			choice=door
	if choice.is_empty():return
	choice.open=not choice.open
	if choice.has("motion"):choice.motion.kill()
	var motion:=create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	choice.motion=motion
	motion.tween_method(func(t):pose_door(choice,t),float(choice.amount),1.0 if choice.open else 0.0,.95 if choice.has("shutter") or choice.has("curtain") else .6 if choice.has("panes") else .28)

func walk(on: bool):
	walking=on
	daylight.set_first_person(on)
	eye.current=on
	camera.current=not on
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func _input(e):
	if walking and e is InputEventKey and e.keycode==KEY_SPACE and e.pressed and not e.echo:
		use_requested=true
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion:
		if walking:
			walker.rotate_y(-e.relative.x*.004)
			eye.rotation.x=clampf(eye.rotation.x-e.relative.y*.004,-1.48,1.48)
		elif e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			spin-=e.relative.x*.35
			tilt=clampf(tilt+e.relative.y*.35,5,89)
			refresh()
	if e is InputEventMouseButton and e.pressed and not walking:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			span=clampf(span*(.85 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/.85),1,10000)
			refresh()

func _physics_process(delta):
	if use_requested:
		use_requested=false
		if walking:
			var pool:Dictionary=terrain.pool_at(Vector2(walker.position.x,walker.position.z))
			var pos:=Vector2(walker.position.x,walker.position.z)
			var ahead:=pos-Vector2(walker.basis.z.x,walker.basis.z.z)*.68
			if pool.is_empty():pool=terrain.pool_at(ahead)
			if pool.is_empty():use_door()
			elif Plan.inner_distance(Plan.points(pool),pos)<.75:
				# Briefly clear the coping while the player walks across the edge.
				walker.position.y=maxf(pool.rim,terrain.height(terrain.heights,ahead))+.18
				walker.velocity.y=1.6
	var v := Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized()
	if walking:
		v=walker.basis*v*3.8
		var vy:float=walker.velocity.y-18*delta
		var pool:Dictionary=terrain.pool_at(Vector2(walker.position.x,walker.position.z))
		if not pool.is_empty() and pool.filled and walker.position.y<pool.rim-.1:
			var depth:float=pool.rim-.1-walker.position.y
			v*=.52
			v+=Vector3(pool.flow[0],0,pool.flow[1])
			if pool.basin_depth>1.38 and depth>1.05:
				vy=clampf((depth-1.32)*6,-1.8,3)
		elif pool.is_empty():
			var pos:=Vector2(walker.position.x,walker.position.z)
			match terrain.zone(pos):
				1:v*=.4
				2:
					v*=.52
					if terrain.surf and terrain.surf.shore_at(pos):
						var flow:Vector2=terrain.surf.drift(pos)
						v=v.limit_length(1.04)+Vector3(flow.x,0,flow.y)
					vy=clampf((terrain.water_level(pos)-minf(terrain.depth(pos),1.22)-walker.position.y)*7,-2.,3.)
		walker.velocity=Vector3(v.x,vy,v.z)
		walker.move_and_slide()
		if walker.position.y < -10010 or (walker.position.y < -4 and walker.velocity.y < -26):walker.position=spawn
	else:
		centre+=v.rotated(Vector3.UP,deg_to_rad(spin))*span*.5*delta
		centre=Plan.WorldData.confine(centre,world_box)
		refresh()

func instance_mesh(mesh: Mesh,at: Vector3,dimensions: Vector3,yaw:=0.0):
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.transform=Transform3D(Basis(Vector3.UP,yaw).scaled_local(dimensions),at)
	add_child(node)
	return node

func fade_origin(node:MeshInstance3D):
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#82bfff50")
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	node.material_override=mat

func collision(dims: Vector3,at: Vector3,yaw:=0.0):
	if editing:return
	var body:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=dims
	col.shape=shape
	body.add_child(col)
	body.position=at
	body.rotation.y=yaw
	add_child(body)

func boundary(p: PackedVector2Array,colour: Color):
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=Color(colour,.22)
	var outline:=ImmediateMesh.new()
	outline.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	for i in p.size():
		var start:=Vector3(p[i].x,.012,p[i].y)
		var end_point:=Vector3(p[(i+1)%p.size()].x,.012,p[(i+1)%p.size()].y)
		for v in [start,end_point,end_point+Vector3.UP*1.8,start,end_point+Vector3.UP*1.8,start+Vector3.UP*1.8]:
			outline.surface_add_vertex(v)
	outline.surface_end()
	var node:=MeshInstance3D.new()
	node.mesh=outline
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boundaries.add_child(node)

func draw_floor(tiles:Dictionary,turns:Dictionary,splits:Dictionary,doc:Dictionary,bounds:Rect2):
	var cut:=preload("res://floor_mesh.gd").new()
	var groups:={}
	if world_box.has_area() or not terrain.cells.is_empty():terrain.ground(self,bounds,cut,doc)
	for key in tiles:
		if not terrain.cells.is_empty() and terrain.cells.has(Plan.cell_at(key)) and not terrain.levels.has(key):continue
		if detail!=0 and splits.has(key):
			for piece in splits[key]:cut.append(Plan.cell_at(key),piece)
			continue
		var id:String=tiles[key]
		if not groups.has(id):groups[id]=[]
		groups[id].append(key)
	if not cut.batches.is_empty():
		var trimmed:=MeshInstance3D.new()
		trimmed.mesh=cut.build()
		add_child(trimmed)
	for id in groups:
		var model:=Cat.mesh(id)
		if not model or detail==0:
			model=BoxMesh.new()
			model.size=Vector3(1,.01,1)
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=model
		batch.instance_count=groups[id].size()
		for i in batch.instance_count:
			var key:String=groups[id][i]
			var p:=Plan.cell_at(key)
			var basis:=Basis(Vector3.UP,-int(turns.get(key,0))*PI/2)
			batch.set_instance_transform(i,Transform3D(basis,Vector3(p.x+.5,terrain.levels.get(key,0),p.y+.5)))
		var node:=MultiMeshInstance3D.new()
		node.multimesh=batch
		add_child(node)
