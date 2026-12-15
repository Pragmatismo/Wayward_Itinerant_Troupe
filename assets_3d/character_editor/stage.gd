extends Control
## Local preview only. All model transforms are in metres.
const Motion = preload("res://motion.gd")
signal picked(joint: String)
var viewport := SubViewport.new()
var camera := Camera3D.new()
var overlay := Control.new()
var actor: Node3D
var rig: Skeleton3D
var spec: Dictionary
var selected := "hips"
var yaw := .52
var pitch := .08
var distance := 3.4
var target := Vector3(0,.91,0)

func _ready() -> void:
	clip_contents = true
	var container := SubViewportContainer.new()
	container.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(container)
	container.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	container.stretch = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	container.add_child(viewport)
	camera.fov = 36
	camera.near = .02
	viewport.add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("34434d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e4eeff")
	env.ambient_light_energy = .56
	camera.environment = env
	for key in [true,false]:
		var light := DirectionalLight3D.new()
		light.light_energy = .93 if key else .64
		light.light_color = Color("fff1db") if key else Color("b6defc")
		light.rotation_degrees = Vector3(-43,-30,0) if key else Vector3(-28,145,0)
		light.shadow_enabled = key
		light.directional_shadow_max_distance = 12
		viewport.add_child(light)
	var platform := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.height = .07
	disc.top_radius = 1.18
	disc.bottom_radius = 1.18
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("647980")
	mat.roughness = 1
	disc.material = mat
	platform.mesh = disc
	platform.position.y = -.037
	viewport.add_child(platform)
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	overlay.draw.connect(_draw_rig)
	overlay.hide()
	_update_camera()

func load_body(path: String) -> String:
	var info = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not info is Dictionary or info.get("rig") != Motion.RIG:
		return "Invalid character definition."
	var loader := GLTFDocument.new()
	var state := GLTFState.new()
	if loader.append_from_file(path.get_base_dir().path_join(info.model),state) != OK:
		return "Cannot load " + info.model
	var next := loader.generate_scene(state)
	if not next:
		return "Cannot build the character scene."
	var skeletons := next.find_children("*","Skeleton3D",true,false)
	if skeletons.size() != 1:
		next.free()
		return "Expected one skeleton."
	for bone in Motion.BONES:
		if skeletons[0].find_bone(bone) < 0:
			next.free()
			return "Missing joint " + bone
	if actor:
		actor.get_parent().remove_child(actor)
		actor.queue_free()
	actor = next
	rig = skeletons[0]
	spec = info
	viewport.add_child(actor)
	return ""

func pose(clip: Dictionary, frame: float) -> void:
	if rig:
		Motion.apply(rig,clip,frame,spec.scale)
		overlay.queue_redraw()

func view(angle: float) -> void:
	yaw = angle
	pitch = 0
	distance = 3.4
	target = Vector3(0,.91,0)
	_update_camera()

func _update_camera() -> void:
	camera.position = target + Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
	camera.look_at(target)
	overlay.queue_redraw()

func _point(i: int) -> Vector2:
	var world := rig.to_global(rig.get_bone_global_pose(i).origin)
	if camera.is_position_behind(world):
		return Vector2.INF
	return camera.unproject_position(world)

func _draw_rig() -> void:
	if not rig:
		return
	for i in rig.get_bone_count():
		var p := _point(i)
		if not p.is_finite():
			continue
		var active := rig.get_bone_name(i) == selected
		var parent := rig.get_bone_parent(i)
		if parent > 0 and _point(parent).is_finite():
			overlay.draw_line(_point(parent),p,Color("defff2"),2,true)
		overlay.draw_circle(p,7 if active else 5,Color("113339"))
		overlay.draw_circle(p,5 if active else 3,Color("ffb958") if active else Color("69ffdd"))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().gui_release_focus()
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: distance = maxf(.45,distance*.9)
			MOUSE_BUTTON_WHEEL_DOWN: distance = minf(10,distance/.9)
			MOUSE_BUTTON_LEFT:
				if overlay.visible and rig:
					var closest := 15.0
					var name_hit := ""
					for i in rig.get_bone_count():
						var d: float = event.position.distance_to(_point(i))
						if d < closest:
							closest = d
							name_hit = rig.get_bone_name(i)
					if name_hit:
						picked.emit(name_hit)
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			target += camera.basis * Vector3(-event.relative.x,event.relative.y,0)*distance*.0013
		elif event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			yaw -= event.relative.x*.009
			pitch = clampf(pitch + event.relative.y*.009,-1.5,1.5)
		else:
			return
	_update_camera()
