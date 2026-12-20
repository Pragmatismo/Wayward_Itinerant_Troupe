extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var ui=preload("res://studio.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	ui.landing.launch(3)
	var w=ui.designer
	var a=w.access
	assert(w.kind=="Unique" and w.current_path)
	w.new_person("Group")
	w.title.text="Athletes"
	w.tabs.current_tab=5
	assert(w.tabs.get_tab_title(5)=="Personality")
	var t=w.traits
	t.fields.energy.adjust(0,70)
	t.fields.patience.toggle.button_pressed=false
	t.fields.patience.bar.value=14
	for key in t.colours:t.colours[key][2].value=100 if key=="Red" else 0
	var field=w.inputs.muscle[1]
	field.numbers[0].editable=true
	field.numbers[0].text="1.25"
	field.commit(0)
	assert(is_equal_approx(w.ranges.muscle[0],1.25))
	w.inputs.height[1].toggle.button_pressed=false
	var height=w.d.height
	w.generate()
	assert(w.d.muscle>=1.25 and w.d.height==height and w.d.name=="Athletes")
	w.tabs.current_tab=4
	for i in 3:await process_frame
	print("People minimum ",w.get_combined_minimum_size()," preview ",w.preview.size," wardrobe ",a.size)
	assert(w.get_combined_minimum_size().x<=1280 and w.get_combined_minimum_size().y<=800)
	a.select_area("tops")
	a.change(true,"tee","")
	a.change(false,"tee","tee_plain")
	assert(a.Rules.allows(a.rules,"tops",["tee","","future"]) and not a.Rules.allows(a.rules,"tops",["tee","","tee_plain"]))
	a.filter.select(1)
	a.refresh()
	assert(a.list.get_child_count()==4)
	a.select_area("body")
	a.change(true,"varsity","varsity/0")
	a.select_area("ears")
	a.change(true,"Earrings","studs")
	assert(a.worn.ears=="studs" and a.nodes.size()==1 and a.worn.tops!="tee_plain")
	w.walking.button_pressed=true
	await process_frame
	w.walking.button_pressed=false
	var old=ui.library
	ui.library=ProjectSettings.globalize_path("user://people-test-"+str(Time.get_ticks_usec()))
	w.save(false)
	var path=w.last_saved
	var saved=w.People.templates(ui.library)
	assert(saved.size()==1 and saved[0][1].body.wardrobe==a.rules)
	ui.library=old
	w.load_template(saved[0])
	assert(w.kind=="Group" and w.ranges.muscle[0]==1.25 and not w.ranges.has("height"))
	w.generate()
	assert(w.d.personality.energy>=70 and w.d.personality.patience==14)
	assert(w.d.body_hair in t.T.HAIR.Red)
	w.set_unique(w.d)
	assert(not t.fields.energy.toggle.visible)
	t.preview("Match head")
	assert(w.d.body_hair=="")
	w.new_person("Group")
	assert(not a.rules and w.kind=="Group")
	w.open_picker()
	assert(w.chooser.visible and w.chooser_tabs.current_tab==1)
	w.open_choice()
	assert(w.current_path and w.kind=="Group")
	var opened=w.current_path
	w.close()
	var home=ui.landing
	assert(home.entries[home.picker.selected][3]==opened)
	for index in home.entries.size():
		if not home.entries[index][2]:continue
		home.select(index)
		assert(home.info.text.begins_with("Wardrobe"))
		assert(home.design.name==home.entries[index][2].body.name)
		assert(home.outfit.clothing.garments.worn.size()>0)
	for dir in [path,path.get_base_dir(),path.get_base_dir().get_base_dir(),path.get_base_dir().get_base_dir().get_base_dir()]:DirAccess.remove_absolute(dir)
	ui.queue_free()
	await process_frame
	print("People checks passed")
	quit()
