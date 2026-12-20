extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var ui=preload("res://studio.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	var w=ui.designer
	w.open()
	w.new_person("Group")
	w.title.text="Frame test"
	w.tabs.current_tab=2
	assert(w.tabs.get_tab_title(2)=="Hair")
	var field=w.inputs.height[1]
	w.select_scope("mara")
	field.adjust(1,.98)
	w.inputs.arm_hair[1].toggle.button_pressed=false
	w.inputs.arm_hair[0].value=.08
	var h=w.hair_panel
	h.set_weight(0,"palette","Natural")
	h.set_weight(100,"palette","Glam")
	for cut in w.A.Cuts.STYLES:h.set_weight(100 if cut=="Bob" else 0,"styles",cut)
	w.generate()
	assert(w.d.model=="mara" and w.d.height<=.98 and w.d.hairstyle=="Bob")
	assert(w.d.hair in w.People.HAIR_PALETTES.Glam)
	w.select_scope("leo")
	field.adjust(0,1.02)
	var female=w.frames.mara.duplicate(true)
	w.inputs.arm_hair[1].adjust(0,.7)
	h.preview("styles","Shaved")
	assert(w.d.hairstyle=="Shaved")
	w.generate()
	assert(w.d.model=="leo" and w.d.height>=1.02 and w.d.arm_hair>=.7)
	assert(female==w.frames.mara)
	w.select_scope("")
	assert(field.intervals[0][1]<field.intervals[1][0])
	w.inputs.build[1].adjust(0,.25)
	assert(w.frames.mara.ranges.build==w.frames.leo.ranges.build)
	var old=ui.library
	ui.library=ProjectSettings.globalize_path("user://frame-test-"+str(Time.get_ticks_usec()))
	assert(w.save(false))
	var file=w.last_saved
	var spec=w.People.templates(ui.library)[0][1]
	ui.library=old
	w.load_template([file,spec])
	for i in 100:
		var d=w.People.sample(spec)
		if d.model=="mara":assert(d.height<=.98 and d.hairstyle=="Bob" and is_equal_approx(d.arm_hair,.08))
		else:assert(d.height>=1.02 and d.arm_hair>=.7)
	for i in 4:
		DirAccess.remove_absolute(file)
		file=file.get_base_dir()
	ui.queue_free()
	await process_frame
	print("Frame settings passed")
	quit()
