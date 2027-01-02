extends Control
## Local preview only. All model transforms are in metres.
const Layers=preload("res://layers.gd")
const Attach = preload("res://attachments.gd")
const Flex = preload("res://flex.gd")
const Library = preload("res://prop_library.gd")
var items: Array[MeshInstance3D] = []
var without := []        # assets that are not in their hands after all, whatever the clip says
var cache := {}
var show_sockets := false
const Motion = preload("res://motion.gd")
signal picked(joint: String)
signal detail_changed(level: String, triangles: int)
const DETAIL_MODES = ["auto","high","medium","low"]
var detail_mode := "auto"
var active_detail := ""
var body_mesh: MeshInstance3D
var detail_meshes := {}
var templates={}
var original_scale=1.
var original_height=1.
const Appearance=preload("res://appearance.gd")
var origin := Node3D.new()
var viewport := SubViewport.new()
var camera := Camera3D.new()
var overlay := Control.new()
var actor: Node3D
var rig: Skeleton3D
var binding: Motion.Binding
var spec: Dictionary
var selected := "hips"
var yaw := .52
var pitch := .08
var distance := 3.4
var min_distance := .45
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
	viewport.add_child(origin)
	viewport.add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("34434d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e4eeff")
	env.ambient_light_energy = .46
	camera.environment = env
	for key in [true,false]:
		var light := DirectionalLight3D.new()
		light.light_energy = .72 if key else .48
		light.light_specular = .35
		light.light_color = Color("fff1db") if key else Color("b6defc")
		light.rotation_degrees = Vector3(-43,-30,0) if key else Vector3(-28,145,0)
		light.shadow_enabled = key
		light.directional_shadow_max_distance = 12
		viewport.add_child(light)
	var platform := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.height = .07
	disc.top_radius = 2.4
	disc.bottom_radius = 2.4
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

func _read_model(path: String) -> Node3D:
	var loader := GLTFDocument.new()
	var state := GLTFState.new()
	if loader.append_from_file(path,state) != OK:
		return null
	return loader.generate_scene(state) as Node3D

func _body_in(scene: Node3D) -> MeshInstance3D:
	var bodies := scene.find_children("*","MeshInstance3D",true,false)
	if bodies.size()!=1:
		return null
	var body: MeshInstance3D = bodies[0]
	if not body.mesh or not body.skin:
		return null
	# Runtime glTF imports can leave vertex tint off on untextured surfaces.
	for i in body.mesh.get_surface_count():
		var mat := body.mesh.surface_get_material(i) as BaseMaterial3D
		if mat and mat.resource_name.begins_with("Pigment"):
			mat.vertex_color_use_as_albedo = true
	return body

func _same_binding(reference: MeshInstance3D, other: MeshInstance3D) -> bool:
	if not other or not reference.transform.is_equal_approx(other.transform):
		return false
	var a := reference.skin
	var b := other.skin
	if b.get_bind_count()!=a.get_bind_count():
		return false
	for i in a.get_bind_count():
		if a.get_bind_bone(i)!=b.get_bind_bone(i) or a.get_bind_name(i)!=b.get_bind_name(i):
			return false
		if not a.get_bind_pose(i).is_equal_approx(b.get_bind_pose(i)):
			return false
	return true

func load_body(path: String,design: Dictionary={}) -> String:
	var info = JSON.parse_string(Layers.text(path))
	if not info is Dictionary or info.get("rig") != Motion.RIG:
		return "Invalid character definition."
	var folder := path.get_base_dir()
	Appearance.folder = folder
	var next := _read_model(folder.path_join(info.model))
	if not next:
		return "Cannot load " + info.model
	var skeletons := next.find_children("*","Skeleton3D",true,false)
	var body := _body_in(next)
	if skeletons.size()!=1 or not body:
		next.free()
		return "Expected one skeleton and one skinned mesh."
	for bone in Motion.BONES:
		if skeletons[0].find_bone(bone)<0:
			next.free()
			return "Missing joint " + bone

	# Keep one armature in the viewport. Import other levels once, retaining
	# only the mesh resources. A single-GLB definition still works on its own.
	var available := {"medium":body.mesh}
	for level in ["high","low"]:
		if not info.get("lods",{}).has(level):
			continue
		var file: String = info.lods[level].model
		var scene := _read_model(folder.path_join(file))
		if scene:
			var alternate := _body_in(scene)
			if _same_binding(body,alternate):
				available[level] = alternate.mesh
			scene.free()
		if not available.has(level):
			push_warning("Missing or incompatible detail mesh: "+file)
	if actor:
		actor.get_parent().remove_child(actor)
		actor.queue_free()
	actor = next
	binding=null
	rig = skeletons[0]
	spec = info
	body_mesh = body
	templates=available
	original_height=info.height_m
	original_scale=info.scale
	detail_meshes = available
	origin.add_child(actor)
	if design:
		Appearance.apply(self,design,true)
		templates={}
	else:_update_detail(true)
	return ""

# Small overlap bands prevent idle or walking movement flipping between meshes.
static func automatic_detail(metres: float, previous: String) -> String:
	var near_limit := 3.0
	var far_limit := 15.0
	if not previous.is_empty():
		near_limit *= 1.05 if previous=="high" else .95
		far_limit *= .95 if previous=="low" else 1.05
	if metres<near_limit:
		return "high"
	return "low" if metres>=far_limit else "medium"

func set_detail(mode: String) -> void:
	detail_mode = mode
	_update_detail(true)

func _update_detail(reset := false) -> void:
	if not rig:
		return
	var level := detail_mode
	if level=="auto":
		var hips := rig.get_bone_global_pose(rig.find_bone("hips")).origin
		var metres := camera.global_position.distance_to(rig.to_global(hips))
		level = automatic_detail(metres,"" if reset else active_detail)
	if not detail_meshes.has(level):
		level = "medium"
	if reset or level!=active_detail:
		active_detail = level
		body_mesh.mesh = detail_meshes[level]
		var triangles:=0
		for i in body_mesh.mesh.get_surface_count():
			triangles+=body_mesh.mesh.surface_get_array_index_len(i)/3
		detail_changed.emit(level,triangles)

func face_view() -> void:
	if not rig:
		return
	var head := Attach.joint(rig,"head")
	target = rig.to_global(head * (Vector3(0,.1,.018)*spec.scale))
	distance = .69*spec.scale
	pitch = .02
	yaw = .22
	_update_camera()

func pose(clip: Dictionary, frame: float, body_shift:=Vector3.ZERO) -> void:
	if rig:
		Motion.apply(rig,clip,frame,spec.scale,binding)
		_pose_props(clip,frame,body_shift)
		if detail_mode=="auto":
			_update_detail()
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
	if detail_mode=="auto":
		_update_detail()
	overlay.queue_redraw()

func _point(i: int) -> Vector2:
	var world := rig.to_global(rig.get_bone_global_pose(i).origin)
	if camera.is_position_behind(world):
		return Vector2.INF
	return camera.unproject_position(world)

func _draw_rig() -> void:
	if rig and show_sockets:
		for anchor in Attach.ANCHORS:
			if anchor=="stage":
				continue
			var pos := rig.to_global(Attach.socket(rig,anchor,spec.scale).origin)
			if not camera.is_position_behind(pos):
				overlay.draw_circle(camera.unproject_position(pos),4,Color("ff9375"))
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
			MOUSE_BUTTON_WHEEL_UP: distance = maxf(min_distance,distance*.9)
			MOUSE_BUTTON_WHEEL_DOWN: distance = minf(26,distance/.9)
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

func _pose_props(clip: Dictionary, frame: float, body_shift:Vector3) -> void:
	var props: Array = clip.get("props",[])
	while items.size()>props.size():
		var old: MeshInstance3D = items.pop_back()
		origin.remove_child(old)
		old.queue_free()
	for i in props.size():
		var p: Dictionary = props[i]
		var asset_key := JSON.stringify([p.asset,p.variant,p.state])
		if i>=items.size():
			var instance := MeshInstance3D.new()
			items.append(instance)
			origin.add_child(instance)
		var item := items[i]
		item.visible = p.asset not in without
		if p.has("cloth"):
			item.set_meta("recipe","")
			item.material_override=null
			Flex.clear(item)
			preload("res://cloth.gd").pose(item,rig,spec.scale,body_shift,p,frame,Library.picture.bind(Library.assets[p.asset],p.variant,p.state))
			continue
		if item.has_meta("cloth_key"):item.remove_meta("cloth_key")
		var bends: bool = p.has("flex")
		if bends:asset_key+="flex"
		else:Flex.clear(item)
		var drape: bool = DisplayServer.get_name()!="headless" and p.asset=="towel" and p.variant=="Beach" and p.get("drape",false)==true
		if item.get_meta("recipe","")!=asset_key+str(drape):
			item.mesh = null
			if not cache.has(asset_key):
				cache[asset_key] = Library.rigid(p) if bends else Library.mesh(p)
			item.mesh = cache[asset_key]
			item.set_meta("recipe",asset_key+str(drape))
			for surface in item.mesh.get_surface_count():
				var mat: ShaderMaterial
				if drape:
					mat = ShaderMaterial.new()
					mat.shader = preload("res://drape.gdshader")
					mat.set_shader_parameter("tint",item.mesh.surface_get_material(surface).albedo_color)
				item.set_surface_override_material(surface,mat)
		var key := Attach.sample(p["keys"],clip,frame)
		# Props on the stage stay in slot metres, even when a shorter
		# participant's origin shifts to reach the authored pose.
		if key[1]=="stage":
			for axis in 3:key[2+axis]-=body_shift[axis]
		item.transform = Attach.apply(rig,p,key,spec.scale)
		if bends:Flex.pose(item,rig,spec.scale,body_shift,Flex.part_of(Library.assets[p.asset],p.variant),p.flex,frame)
		if drape:
			# The hem height is relative to the floor, not the shifted rig.
			var drop=hem_height(item.position,body_shift)
			for surface in item.mesh.get_surface_count():
				item.get_surface_override_material(surface).set_shader_parameter("drop",drop)

static func hem_height(local:Vector3,body_shift:Vector3)->float:
	return maxf(0.,local.y+body_shift.y)
