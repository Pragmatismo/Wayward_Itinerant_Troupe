extends SceneTree

func _initialize():run.call_deferred()

func run():
	var ui=preload("res://studio.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	var w=ui.designer
	w.open()
	w.new_person("Group")
	w.title.text="Probability test"
	w.tabs.current_tab=2
	var hair=w.hair_panel.sliders.styles.Bob
	hair.value=40
	w.selector.pressed.emit()
	assert(w.selector.text=="Female")
	hair.value=70
	assert(hair.female==70 and hair.male==40 and hair.value==70)
	w.tabs.current_tab=4
	var a=w.access
	a.select_area("head")
	var item=a.data.head[0]
	a.change(true,item[0],"")
	a.refresh()
	a.slot_row.get_child(1).value=100
	a.list.get_child(0).get_child(1).value=66
	a.list.get_child(1).get_child(2).value=0
	w.selector.pressed.emit()
	assert(w.selector.text=="Male" and hair.value==40)
	a.slot_row.get_child(1).value=0
	w.selector.pressed.emit()
	assert(w.selector.text=="Both" and hair.value==55)
	var bar=a.slot_row.get_child(1)
	assert(bar.female==100 and bar.male==0)
	var old=ui.library
	ui.library=ProjectSettings.globalize_path("user://probability-test-"+str(Time.get_ticks_usec()))
	assert(w.save(false))
	var file=w.last_saved
	var spec=w.People.templates(ui.library)[0][1]
	ui.library=old
	w.load_template([file,spec])
	assert(a.list.get_child(0).get_child(1).female==66)
	assert(a.list.get_child(1).get_child(2).female==0)
	for i in 10:
		assert(a.Rules.choose(a.data,a.rules,"mara").head!=item[2])
		assert(not a.Rules.choose(a.data,a.rules,"leo").has("head"))
	a.slot_row.get_child(1).value=100
	assert(a.Rules.choose(a.data,a.rules,"leo").has("head"))
	assert(a.rules.head.overrides.mara.group_weights[item[0]]==66)
	for i in 4:
		DirAccess.remove_absolute(file)
		file=file.get_base_dir()
	ui.queue_free()
	await process_frame
	print("Probability checks passed")
	quit()
