extends SceneTree

const Motion = preload("res://motion.gd")
const Studio = preload("res://studio.tscn")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		push_error(detail)

func run() -> void:
	var ui = Studio.instantiate()
	root.add_child(ui)
	ui.landing.hide()
	ui.editor.show()
	await process_frame
	await process_frame
	check(ui.playing and ui.clip.name == "Walk","Start with the walk playing")
	ui._pause()
	check(ui.get_child(1).get_combined_minimum_size().x <= 1280 and ui.get_child(1).get_combined_minimum_size().y <= 800,"Controls fit the default window")
	print("Minimum window: ",ui.get_child(1).get_combined_minimum_size()," preview: ",ui.stage.size)
	var walk: Dictionary = ui.clip.duplicate(true)
	check(Motion.validate(walk).is_empty(),"Walk format")
	for id in 2:
		ui._change_body(id)
		var rig: Skeleton3D = ui.stage.rig
		var size: float = ui.stage.spec.scale
		check(rig.get_bone_count() == Motion.BONES.size(),"Wrong skeleton")
		var mesh = ui.stage.actor.find_children("*","MeshInstance3D",true,false)[0]
		check(mesh.skin != null and mesh.skin.get_bind_count() >= 19,"Skinned mesh required")
		var foot := rig.find_bone("foot_L")
		var first := Vector3.ZERO
		for tick in 97:
			var t := tick / 4.0
			ui.stage.pose(walk,t)
			var ankle := rig.get_bone_global_pose(foot).origin / size
			if tick == 0:
				first = ankle
				check(ankle.z > .25,"Forward heel strike")
			if t >= 2 and t <= 8:
				check(abs(ankle.y-.09) < .006,"Planted ankle height")
				check(abs(ankle.z + t*.045 - .27) < .009,"Planted stride velocity")
			if tick == 48:
				check(ankle.z < -.24,"Opposite step")
			if tick == 96:
				check(ankle.is_equal_approx(first),"Loop seam")
			for i in rig.get_bone_count():
				check(rig.get_bone_global_pose(i).is_finite(),"Non-finite pose")
	ui._seek(7)
	ui._select("head")
	ui.values[0].value = 17
	check(Motion.sample(ui.clip,"head",7)[0] == 17,"Auto key")
	ui._change_body(0)
	check(ui.time == 7 and ui.stage.selected == "head","Body change keeps frame and selection")
	ui.undo.pressed.emit()
	check(ui.clip == walk,"Undo")
	ui.redo.pressed.emit()
	check(Motion.sample(ui.clip,"head",7)[0] == 17,"Redo")
	var file := "user://studio-roundtrip-test.json"
	check(ui.save_motion(file),"Save")
	ui._new()
	check(ui.clip.tracks.is_empty(),"New clip")
	ui._select("hips")
	ui.values[4].value = -.1
	check(is_equal_approx(Motion.sample(ui.clip,"hips",0)[4],-.1),"Translation")
	check(ui.load_motion(file),"Load")
	check(Motion.sample(ui.clip,"head",7)[0] == 17,"Round trip")
	ui._seek(7)
	ui._select("head")
	ui.erase.pressed.emit()
	check(ui.clip == walk,"Remove key")
	var invalid = walk.duplicate(true)
	invalid.tracks.head[1][0] = 0
	check(not Motion.validate(invalid).is_empty(),"Repeated times")
	invalid.tracks.head = [[0,0,"oops",0]]
	FileAccess.open(file,FileAccess.WRITE).store_string(JSON.stringify(invalid))
	check(not ui.load_motion(file) and ui.clip == walk,"Bad file cannot replace motion")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	ui._setting(false,"loop")
	ui._playing(true)
	ui._process(2)
	check(not ui.playing and ui.time == 23,"Stop at last frame")
	ui.stage.overlay.visible = true
	await process_frame
	print("Character Studio checks: ",failures," failures")
	quit(1 if failures else 0)
