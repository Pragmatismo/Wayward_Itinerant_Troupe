extends SceneTree
const Studio = preload("res://studio.tscn")
const Library = preload("res://prop_library.gd")
const Motion = preload("res://motion.gd")
const Attach = preload("res://attachments.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, reason: String) -> void:
	if not ok:
		if failures < 6:
			push_error(reason)
		failures += 1

func run() -> void:
	var ui = Studio.instantiate()
	root.add_child(ui)
	ui.landing.hide()
	ui.editor.show()
	await process_frame
	var panel = ui.props
	for choice in Library.choices:
		var p := Attach.create(choice)
		check(Library.mesh(p).get_surface_count()>0,choice[0])
		if p.asset=="beer_bottle":
			panel.browser.select(Library.choices.find(choice))
	print("Loaded ",Library.choices.size()," library choices")
	var tmp := "user://wayward-prop-test.json"
	for name in ["beer_bottle","golf_putter","towel","carry_cleaning_cart","carry_floor_mop","carry_dirty_tray","carry_black_bag","pick_litter","clear_surface","clear_high","empty_bin","mop_spill","wash_tray","tray_pick_litter","tray_clear_surface","tray_clear_high"]:
		var path: String = ui.library.path_join("animations/default/prop/"+name+".caj")
		ui._example(path,true)
		ui._pause()
		await process_frame
		check(panel.visible and ui.clip.has("props"),"Open "+name)
		check(ui.get_child(1).get_combined_minimum_size().x<=1280,"Window width")
		check(ui.save_motion(tmp) and ui.load_motion(tmp),"Save and reopen "+name)
		for id in 2:
			ui._change_body(id)
			var stage = ui.stage
			for frame in int(ui.clip.frames):
				ui._seek(frame)
				check(panel.limit.text.is_empty(),"%s %d grip %d" % [name,id,frame])
				var t: Transform3D = stage.items[0].transform
				check(t.is_finite(),"Finite transform")
				match name:
					"beer_bottle":
						if frame in [25,32,40,46,53]:
							var mouth := Attach.socket(stage.rig,"mouth",stage.spec.scale)
							check(mouth.origin.distance_to(t*Vector3(0,.227,0))<.001,"Bottle rim")
					"golf_putter":
						check(stage.items.size()==2,"Ball and club")
						if frame==36:
							var ball: Vector3 = stage.items[1].position
							check(absf(ball.x-t.origin.x-.044)<.003,"Strike")
						if frame==75:
							check(stage.items[1].position.x>.9,"Ball rolls")
					"towel":
						if frame>=58:
							check(t.is_equal_approx(Transform3D.IDENTITY),"Released towel stays still")
						if frame==180:
							var head := Attach.joint(stage.rig,"head")
							check(head.origin.y<.2 and head.origin.z<-.6,"Recline")
			ui._seek(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	ui._new()
	ui.prop_toggle.button_pressed = true
	panel.add()
	ui._seek(4)
	panel.edit(.15,2)
	check(panel.keys().size()==2,"Key creation")
	ui._seek(8)
	var before: Transform3D = ui.stage.items[0].transform
	panel.release()
	check(before.origin.distance_to(ui.stage.items[0].position)<.001,"Release position")
	ui.undo.pressed.emit()
	check(panel.keys().size()==2,"Undo release")
	ui.redo.pressed.emit()
	check(panel.keys().size()==3,"Redo release")
	panel.delete_key()
	check(panel.keys().size()==2,"Delete")
	panel.edit_grip(.1,1)
	check(panel.current().grip_R[1]==.1,"Grip edit")
	panel.reparent_key(1)
	check(panel.keys().back()[1]=="hand_L","Switch hands")
	ui._setting(5,"frames")
	check(ui.clip.frames==24,"Protect later prop keys")
	var broken: Dictionary = ui.clip.duplicate(true)
	broken.props[0]["keys"][0][1] = "unknown"
	check(not Motion.validate(broken).is_empty(),"Unknown socket")
	panel.remove()
	check(ui.stage.items.is_empty(),"Remove")
	print("Prop checks: ",failures," failures")
	quit(1 if failures else 0)
