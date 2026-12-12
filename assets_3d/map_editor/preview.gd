extends Node3D
const Plan = preload("res://plan.gd")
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
	var bounds := Rect2(focus,Vector2.ZERO)
	for f in doc.features:
		bounds=bounds.merge(Plan.footprint(f))
	bounds=bounds.grow(maxf(40,span))
	block(Vector3(bounds.size.x,.15,bounds.size.y),Vector3(bounds.get_center().x,-.08,bounds.get_center().y),Color("#596a68"))
	var layer_index := 0
	for kind in ["Region","Floor","Wall","Object","Person","Portal"]:
		for f in doc.features:
			if f.kind!=kind: continue
			var p := Plan.points(f)
			var at := Vector3(p[0].x,0,p[0].y)
			var ink := Color(Plan.COLORS[kind])
			match kind:
				"Wall":
					var d := p[1]-p[0]
					block(Vector3(d.length(),f.height,f.width),at+Vector3(d.x,f.height,d.y)/2,ink,-d.angle())
				"Object": block(Vector3(f.width,f.height,f.depth),at+Vector3.UP*f.height/2,ink)
				"Person": person(f,at,ink)
				"Portal": block(Vector3(.3,.04,.3),at,ink)
				_:
					var indices := Geometry2D.triangulate_polygon(p)
					var poly := ImmediateMesh.new()
					var m := StandardMaterial3D.new()
					m.albedo_color=ink.darkened(.28)
					m.cull_mode=BaseMaterial3D.CULL_DISABLED
					poly.surface_begin(Mesh.PRIMITIVE_TRIANGLES,m)
					for idx in indices:
						poly.surface_set_normal(Vector3.UP)
						poly.surface_add_vertex(Vector3(p[idx].x,.002+layer_index*.00003,p[idx].y))
					poly.surface_end()
					var node := MeshInstance3D.new()
					node.mesh=poly
					add_child(node)
					layer_index+=1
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
