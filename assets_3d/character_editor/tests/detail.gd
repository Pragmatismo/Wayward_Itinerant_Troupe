extends SceneTree

const Studio = preload("res://studio.tscn")
const StudioGraph = preload("res://interactions.gd")
const Stage = preload("res://stage.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, reason: String) -> void:
	if not ok:
		if failures<6:
			push_error(reason)
		failures += 1

func check_mesh(stage: Stage, level: String) -> void:
	check(stage.active_detail==level, "Missing "+level)
	var mesh := stage.body_mesh.mesh
	var triangles := 0
	var painted := false
	var tinted := false
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		triangles += int(arrays[Mesh.ARRAY_INDEX].size()/3)
		var mat := mesh.surface_get_material(surface) as BaseMaterial3D
		if mat and mat.albedo_texture:
			painted = mat.albedo_texture.get_width()==stage.spec.lods[level].portrait_px
		if arrays[Mesh.ARRAY_COLOR]!=null and mat and mat.vertex_color_use_as_albedo:
			tinted = true
	check(painted and tinted,"Portrait and pigmentation on "+level)
	check(triangles==stage.spec.lods[level].triangles,"Triangle count on "+level)

func run() -> void:
	var ui = Studio.instantiate()
	root.add_child(ui)
	await process_frame
	ui._pause()
	var stage: Stage = ui.stage
	for id in 2:
		ui._change_body(id)
		var rig := stage.rig
		var skin := stage.body_mesh.skin
		check(stage.detail_meshes.size()==3,"All levels loaded")
		for level in ["medium","low","high"]:
			stage.set_detail(level)
			check_mesh(stage,level)
		for clip in StudioGraph.EXAMPLES:
			check(ui.load_motion(ui.library.path_join("animations/default/"+clip+".caj")),clip)
			for f in int(ui.clip.frames):
				ui._seek(f)
				var before := rig.get_bone_global_pose(rig.find_bone("hand_R"))
				var held := Transform3D.IDENTITY
				if not stage.items.is_empty():
					held = stage.items[0].transform
				for level in ["high","medium","low"]:
					stage.set_detail(level)
					check(stage.active_detail==level and stage.rig==rig and stage.body_mesh.skin==skin,"Shared skin")
					check(ui.time==f and before.is_equal_approx(rig.get_bone_global_pose(rig.find_bone("hand_R"))),"Same frame and wrist")
					if not stage.items.is_empty():
						check(held.is_equal_approx(stage.items[0].transform),"Same prop transform")
			check(ui.clip==ui.saved, "Viewing detail cannot dirty "+clip)
		ui.load_motion(ui.library.path_join("animations/default/basic/walk.caj"))
		stage.set_detail("auto")
		stage.face_view()
		check(stage.active_detail=="high","Close view")
		stage.view(0)
		check(stage.active_detail=="medium","Normal view")
		stage.distance = 20
		stage._update_camera()
		check(stage.active_detail=="low","Far view")
	check(Stage.automatic_detail(3.05,"high")=="high","Near overlap")
	check(Stage.automatic_detail(14.9,"low")=="low","Far overlap")
	print("Character detail checks: ",failures," failures")
	quit(1 if failures else 0)
