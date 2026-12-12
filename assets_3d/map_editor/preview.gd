extends Node3D
const Plan = preload("res://plan.gd")
const Cat=preload("res://catalog.gd")
var boundaries:=Node3D.new()
var footprints_only:=false
var detail:=2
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

func person(f: Dictionary, at: Vector3, ink: Color):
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
	centre=Vector3(focus.x,0,focus.y)
	span=clampf(view_span,4,10000)
	var bounds := Plan.bounds(doc,focus)
	bounds=bounds.grow(maxf(40,span))
	block(Vector3(bounds.size.x,.15,bounds.size.y),Vector3(bounds.get_center().x,-.08,bounds.get_center().y),Color("#596a68"))
	add_child(boundaries)
	draw_floor(doc.floor_tiles)
	for kind in ["Region","Floor","Wall","Object","Person","Portal"]:
		for f in doc.features:
			if f.kind!=kind: continue
			var p := Plan.points(f)
			var at := Vector3(p[0].x,0,p[0].y)
			var ink := Color(Plan.COLORS[kind])
			match kind:
				"Wall":
					var d := p[1]-p[0]
					for part in preload("res://wall_runs.gd").pieces(f):
						var ends:=Plan.points(part)
						render_wall(part,Vector3(ends[0].x,0,ends[0].y),ends[1]-ends[0],ink)
				"Object":
					if footprints_only:continue
					var model:Mesh=Cat.mesh(f.get("model",""))
					at.y=f.get("elevation",0)
					if model and detail==2:
						at.y=f.get("elevation",0)
						instance_mesh(model,at,Vector3.ONE,deg_to_rad(f.get("rotation",0)))
						collision(Vector3(f.width,f.height,f.depth),at+Vector3.UP*f.height/2)
					else:block(Vector3(f.width,f.height,f.depth),at+Vector3.UP*f.height/2,Color("#559dc5") if model else Color("#8796c4"))
				"Person": person(f,at,ink)
				"Portal": block(Vector3(.3,.04,.3),at,ink)
				"Region": boundary(p,Color(f.get("colour",Plan.REGION_PALETTE[0])))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-54,-35,0)
	sun.light_energy=.8
	sun.shadow_enabled=true
	add_child(sun)
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#819ca4")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.42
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
	walker.position=centre+Vector3.UP*.15
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	refresh()
	camera.current=true

func refresh():
	camera.rotation_degrees=Vector3(-tilt,spin,0)
	camera.size=span
	camera.far=maxf(1000,span*5)
	camera.position=centre+camera.basis.z*maxf(35,span*2)

func walk(on: bool):
	walking=on
	eye.current=on
	camera.current=not on
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func _input(e):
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
	var v := Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized()
	if walking:
		v=walker.basis*v*3.8
		walker.velocity=Vector3(v.x,walker.velocity.y-18*delta,v.z)
		walker.move_and_slide()
		if walker.position.y < -4: walker.position=centre+Vector3.UP*.2
	else:
		centre+=v.rotated(Vector3.UP,deg_to_rad(spin))*span*.5*delta
		refresh()

func instance_mesh(mesh: Mesh,at: Vector3,dimensions: Vector3,yaw:=0.0):
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.transform=Transform3D(Basis(Vector3.UP,yaw).scaled_local(dimensions),at)
	add_child(node)

func collision(dims: Vector3,at: Vector3,yaw:=0.0):
	var body:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=dims
	col.shape=shape
	body.add_child(col)
	body.position=at
	body.rotation.y=yaw
	add_child(body)

func render_wall(f: Dictionary,at: Vector3,d: Vector2,ink: Color):
	var id:String=f.get("wall_type","blank")
	var model:=Cat.mesh(id)
	var mid:=at+Vector3(d.x,0,d.y)/2
	var yaw:=-d.angle()
	var dims:=Vector3(d.length(),f.height,f.width)
	if not model or detail==0:
		block(dims,mid+Vector3.UP*f.height/2,ink,yaw)
		return
	var spec:Dictionary=Cat.entries[id]
	var native:Array=spec.dimensions_m
	var scale_factors:=dims/Vector3(native[0],native[1],native[2])
	instance_mesh(model,mid,scale_factors,yaw)
	if spec.collision=="doorway":
		var along:=Vector3(d.x,0,d.y).normalized()
		for side in [-1,1]:
			collision(Vector3(.07*dims.x,dims.y,dims.z),mid+along*.465*dims.x*side+Vector3.UP*dims.y/2,yaw)
		var clearance:=2.12*scale_factors.y
		collision(Vector3(dims.x,dims.y-clearance,dims.z),mid+Vector3.UP*(clearance+dims.y)/2,yaw)
	else:collision(dims,mid+Vector3.UP*dims.y/2,yaw)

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

func draw_floor(tiles: Dictionary):
	var groups:={}
	for key in tiles:
		var id:String=tiles[key]
		if not groups.has(id):groups[id]=[]
		groups[id].append(Plan.cell_at(key))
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
			var p:Vector2i=groups[id][i]
			batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(p.x+.5,0,p.y+.5)))
		var node:=MultiMeshInstance3D.new()
		node.multimesh=batch
		add_child(node)
