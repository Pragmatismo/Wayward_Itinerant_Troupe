extends SceneTree
const Access=preload("res://personal_wardrobe.gd")
const Regions=preload("res://tattoo_regions.gd")
const A=preload("res://appearance.gd")
var resumed=false

func _initialize():run.call_deferred()

func run():
	seed(721)
	var hats={"head":[["sun","","ivory"],["sun","","honey"],["cap","","blue"]]}
	var rule={"chance":25,"groups":{"sun":true,"cap":true},"group_weights":{"cap":50},"item_weights":{"honey":25}}
	var worn=0
	var sun=0
	var ivory=0
	for i in 30000:
		var choice=Access.choose(hats,{"head":rule})
		if choice:
			worn+=1
			if choice.head!="blue":sun+=1
			if choice.head=="ivory":ivory+=1
	print("Hat ",worn," sun ",sun," ivory ",ivory)
	assert(absf(worn/30000.-.25)<.02 and absf(float(sun)/worn-.667)<.03 and absf(float(ivory)/sun-.8)<.03)
	rule.chance=0
	assert(not Access.choose(hats,{"head":rule}))
	rule.chance=100
	rule.group_weights.cap=0
	rule.item_weights.ivory=0
	assert(Access.choose(hats,{"head":rule}).head=="honey")
	var ui=preload("res://studio.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	var w=ui.designer
	w.open()
	w.new_person("Group")
	w.title.text="Test roll"
	w.hair_panel.set_weight(0,"palette","Natural")
	w.hair_panel.set_weight(100,"palette","Alt")
	w.tabs.current_tab=3
	var panel=w.random_ink
	var z=panel.zones
	panel.fields.chance.value=100
	panel.fields.more.value=100
	panel.fields.maximum.value=15
	panel.sets.mono.button_pressed=false
	z.fill(0)
	w.preview.view(0)
	await process_frame
	var click=InputEventMouseButton.new()
	click.pressed=true
	click.button_index=MOUSE_BUTTON_LEFT
	click.position=w.preview.camera.unproject_position(Vector3(.07,1.37,.12)*w.preview.spec.scale)
	w.pick_input(click)
	assert(z.preset==-1 and z.roll(ui.library,w.d.model).size()>0)
	panel.erase.button_pressed=true
	w.pick_input(click)
	assert(z.roll(ui.library,w.d.model).is_empty())
	z.fill(6)
	w.generate()
	print("Tattoos ",w.d.tattoos.size()," hair ",w.d.hair)
	assert(w.d.tattoos.size()==15 and A.valid(w.d))
	assert(w.d.hair in w.People.HAIR_PALETTES.Alt)
	for mark in w.d.tattoos:
		assert(mark.has("png") and z.enabled(A.vec(mark.at)))
	var mat=w.preview.body_mesh.mesh.surface_get_material(0)
	assert(mat.get_shader_parameter("show_regions") and mat.get_shader_parameter("placements").get_width()==256)
	w.tabs.current_tab=1
	assert(mat.get_shader_parameter("count")==0 and not mat.get_shader_parameter("show_regions"))
	w.tabs.current_tab=4
	assert(mat.get_shader_parameter("count")==15)
	w.tabs.current_tab=3
	var center=A.vec(w.d.tattoos[0].at)
	z.fill(0)
	z.paint(center,6,true)
	var clone=Regions.new()
	clone.configure(z.export_settings())
	assert(clone.enabled(center))
	clone.paint(center,6,false)
	assert(not clone.enabled(center))
	for model in ["mara","leo"]:
		for preset in range(1,7):
			z.fill(preset)
			var marks=z.roll(ui.library,model)
			print(model," preset ",preset," count ",marks.size())
			assert(marks.size()>0)
			for m in marks:assert(z.enabled(A.vec(m.at)))
	w.tabs.current_tab=4
	var a=w.access
	a.select_area("head")
	a.change(true,"straw","")
	a.refresh()
	assert(a.slot_row.get_child_count()==3)
	a.slot_row.get_child(1).value=13
	assert(a.rules.head.chance==13)
	a.percentages.button_pressed=false
	a.refresh()
	assert(a.slot_row.get_child_count()==1)
	var old=ui.library
	ui.library=ProjectSettings.globalize_path("user://rolls-"+str(Time.get_ticks_usec()))
	w.guard(func():resumed=true)
	w.confirm.get_cancel_button().pressed.emit()
	assert(not resumed and w.dirty and not w.last_saved)
	w.guard(func():resumed=true)
	w.confirm.custom_action.emit("discard")
	assert(resumed and not w.last_saved)
	resumed=false
	w.dirty=true
	w.guard(func():resumed=true)
	w.confirm.get_ok_button().pressed.emit()
	assert(resumed and not w.dirty)
	var path=w.last_saved
	var spec=JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(spec.frames.leo.palette.Alt==100 and spec.body.wardrobe.head.chance==13 and spec.tattoo_rules.maximum==15)
	var demo=w.People.sample(spec,old)
	assert(demo.tattoos.size()==15)
	ui.library=old
	for i in 4:
		DirAccess.remove_absolute(path)
		path=path.get_base_dir()
	ui.queue_free()
	await process_frame
	print("Roll checks passed")
	quit()
