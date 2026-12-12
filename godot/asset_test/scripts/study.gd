extends Node3D

const STUDIES = ["courtyard", "showroom", "joins"]
const TITLES = ["Pool courtyard", "Module collection", "Connection tests"]
var catalog: Dictionary
var lawns := {}
var modules := Node3D.new()
var grid := MeshInstance3D.new()
var boxes := MeshInstance3D.new()
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var info := Label.new()
var hud := CanvasLayer.new()
var target := Vector3.ZERO
var yaw := 35.0
var pitch := 30.0
var span := 22.0
var mode := 1
var study := 0
var light := 0
var walking := false
var walker := CharacterBody3D.new()
var eye := Camera3D.new()

func _ready():
	var lawn := StandardMaterial3D.new()
	lawn.albedo_texture = preload("res://lawn.jpg")
	lawn.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	lawn.uv1_triplanar = true
	lawn.uv1_world_triplanar = true
	lawn.uv1_scale = Vector3.ONE * .25
	lawn.roughness = .95
	var meadow := lawn.duplicate() as StandardMaterial3D
	meadow.albedo_color = Color("#daefd9")
	lawns = {"ground_grass": lawn, "ground_meadow": meadow}
	catalog = JSON.parse_string(FileAccess.get_file_as_string("res://assets/catalog.json"))
	for child in [modules, grid, boxes, cam, sun, walker, hud]:
		add_child(child)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#93c7cf")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e0efff")
	env.ambient_light_energy = 0.62
	cam.environment = env
	eye.environment = env
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85
	sun.shadow_bias = 0.03
	set_light()
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.75
	capsule.radius = 0.25
	collider.shape = capsule
	collider.position.y = 0.875
	walker.add_child(collider)
	walker.add_child(eye)
	eye.position.y = 1.6
	eye.near = 0.04
	var lines := PackedVector3Array()
	for i in range(-12,13):
		lines.append_array([Vector3(i,.045,-12),Vector3(i,.045,12),Vector3(-12,.045,i),Vector3(12,.045,i)])
	draw_lines(grid,lines,Color("#32485b"))
	grid.hide()
	boxes.hide()
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#132e3cee")
	style.set_corner_radius_all(10)
	style.set_content_margin_all(13)
	panel.add_theme_stylebox_override("panel",style)
	panel.position = Vector2(16,16)
	hud.add_child(panel)
	panel.add_child(info)
	info.add_theme_font_size_override("font_size",15)
	show_study(STUDIES.find(str(name)))
	if "--check" in OS.get_cmdline_user_args():
		check_all()

func draw_lines(node,points,color):
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,arrays)
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.no_depth_test = node == boxes
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func show_study(index):
	study = index
	for node in modules.get_children():
		modules.remove_child(node)
		node.queue_free()
	var rows := []
	if study == 1:
		var i := 0
		for id in catalog.items:
			rows.append([id,(i%5-2)*3.5,0,(floori(i/5.0)-(ceilf(catalog.items.size()/5.0)-1)*.5)*3.5,0])
			i += 1
	else:
		rows = catalog[STUDIES[study]]
	var lines := PackedVector3Array()
	for row in rows:
		var spec: Dictionary = catalog.items[row[0]]
		var body := StaticBody3D.new()
		modules.add_child(body)
		body.position = Vector3(row[1],row[2],row[3])
		body.rotation_degrees.y = row[4]
		var packed: PackedScene = load("res://assets/"+spec.model)
		body.add_child(packed.instantiate())
		if lawns.has(row[0]):
			var model := body.get_child(0)
			var meshes := model.find_children("*", "MeshInstance3D")
			if model is MeshInstance3D:
				meshes.append(model)
			for mesh in meshes:
				mesh.material_override = lawns[row[0]]
		var d: Array = spec.dimensions_m
		var shape := BoxShape3D.new()
		shape.size = Vector3(d[0],d[1],d[2])
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position.y = d[1]*(-.5 if spec.placement=="surface" else .5)
		body.add_child(col)
		for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
			for a in [-.5,.5]:
				for b in [-.5,.5]:
					var mid: Vector3 = Vector3(axis.y,axis.z,axis.x)*a+Vector3(axis.z,axis.x,axis.y)*b
					for t in [-.5,.5]:
						lines.append(col.global_transform*((mid+axis*t)*shape.size))
		if study == 1:
			var label := Label3D.new()
			label.text = "%s\n%.1f × %.1f × %.1f m   ·   %d tris\n%s" % [row[0],d[0],d[1],d[2],spec.triangles,", ".join(spec.materials)]
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.font_size = 28
			label.pixel_size = .006
			label.position = Vector3(0,d[1]+.45,0)
			body.add_child(label)
	draw_lines(boxes,lines,Color("#ff4676"))
	reset_view(1)

func set_light():
	sun.rotation_degrees = [Vector3(-53,-35,0),Vector3(-22,58,0),Vector3(-78,140,0)][light]
	sun.light_color = [Color("#fff2da"),Color("#ffc38e"),Color("#f6fbff")][light]
	sun.light_energy = [1.1,1.4,.85][light]

func reset_view(which):
	mode = which
	walking = mode==4
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if walking else Input.MOUSE_MODE_VISIBLE
	yaw = [0,35,0,35,0][mode]
	if study==1 and mode==1:
		yaw = 0
	pitch = [0,30,90,35,10][mode]
	span = [22,22,15][study] if mode!=2 else [24,21,14][study]
	target = Vector3.ZERO
	walker.position = [Vector3(0,.12,5),Vector3(1.6,.12,6),Vector3(2,.12,2)][study]
	walker.velocity = Vector3.ZERO
	eye.current = walking
	cam.current = not walking
	update_view()

func update_view():
	if walking:
		walker.rotation_degrees.y = yaw
		eye.rotation_degrees.x = -pitch
	else:
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE if mode==3 else Camera3D.PROJECTION_ORTHOGONAL
		cam.size = span
		cam.rotation_degrees = Vector3(-pitch,yaw,0)
		cam.position = target+cam.basis.z*(span*1.05 if mode==3 else 45)
	info.text = "WAYWARD    /    %02d    %s     ·     %d pieces     ·     Tab next\n" % [study+1,TITLES[study],modules.get_child_count()]
	info.text += "WASD move    Q/E turn    RMB orbit    MMB pan    Wheel zoom\n" if not walking else "WASD walk    Mouse look    Esc leave walk\n"
	info.text += "1 Iso    2 Plan    3 Perspective    4 Walk    G Grid    C Boxes    L Light    R Reset    H Hide"

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB: show_study((study+1)%3)
			KEY_1,KEY_2,KEY_3,KEY_4: reset_view(event.keycode-KEY_0)
			KEY_ESCAPE,KEY_R: reset_view(1)
			KEY_G: grid.visible = not grid.visible
			KEY_C: boxes.visible = not boxes.visible
			KEY_H: hud.visible = not hud.visible
			KEY_L:
				light = (light+1)%3
				set_light()
	elif event is InputEventMouseMotion:
		if walking or event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			yaw -= event.relative.x*.25
			pitch = clampf(pitch+event.relative.y*.25,-85 if walking else 5,90)
		elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			target += Basis(Vector3.UP,deg_to_rad(yaw))*Vector3(-event.relative.x,0,-event.relative.y)*span/800
		update_view()
	elif event is InputEventMouseButton and event.pressed and not walking:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			span = clampf(span*pow(1.15,1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),1,55)
			update_view()

func held(k):
	return int(Input.is_key_pressed(k))

func _physics_process(delta):
	var turn: int = held(KEY_Q)-held(KEY_E)
	yaw += turn*90*delta
	var move := Vector3(held(KEY_D)-held(KEY_A),0,held(KEY_S)-held(KEY_W)).normalized()
	move = Basis(Vector3.UP,deg_to_rad(yaw))*move
	if walking:
		walker.velocity = move*3.8+Vector3.UP*(walker.velocity.y-18*delta)
		walker.move_and_slide()
		if walker.position.y < -4:
			reset_view(4)
	else:
		target += move*span*.55*delta
	if move or turn:
		update_view()

func check_all():
	for i in range(3):
		show_study(i)
		await get_tree().physics_frame
		await get_tree().physics_frame
		assert(modules.get_child_count()==(catalog.items.size() if i==1 else catalog[STUDIES[i]].size()))
		for body in modules.get_children():
			assert(body.get_child(0).find_children("*","MeshInstance3D").size()>0 or body.get_child(0) is MeshInstance3D)
		if i==0:
			for point in [Vector3(.5,-1,.5),Vector3(.5,0,5.5),Vector3(4.5,1,-9.9)]:
				var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*4,point-Vector3.UP)
				var hit := get_world_3d().direct_space_state.intersect_ray(ray)
				assert(not hit.is_empty() and hit.position.distance_to(point)<.001)
		for view in range(1,5):
			reset_view(view)
		print(TITLES[i]," OK ",modules.get_child_count())
	get_tree().quit()
