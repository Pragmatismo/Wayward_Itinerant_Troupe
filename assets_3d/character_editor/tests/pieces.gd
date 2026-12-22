extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var ui=preload("res://studio.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	var w=ui.wardrobe
	var a=w.attached
	var c=w.clothing
	var folder="user://pieces-"+str(Time.get_ticks_usec())
	a.folder=folder
	c.garments.folder=folder
	w.folder=folder
	w.open()
	var j=w.panels[0]
	j.buttons.metal.get_popup().index_pressed.emit(0)
	var picker=j.buttons.metal.get_parent().get_child(1)
	assert(picker.get_popup().visible)
	picker.get_popup().hide()
	var field=j.controls.size[1]
	field.bar.value=1.42
	field.toggle.button_pressed=true
	await process_frame
	var press=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	press.position=field.track.size
	field.drag(press)
	assert(is_equal_approx(field.pair[1],1.5))
	for i in 8:
		j.roll()
		assert(j.data.size>=1.419 and j.data.size<=1.501)
	w.tabs.current_tab=2
	assert(w.discard.visible and w.tabs.current_tab==0)
	w.discard.custom_action.emit("copy")
	assert(w.tabs.current_tab==2 and w.draft.id.begins_with("custom_"))
	assert(w.draft.ranges.size.size()==2)
	a.pick("legs")
	a.choose(0)
	var p=w.panels[2]
	p.controls.length[0].value=.87
	assert(p.dirty)
	p.buttons.metal.get_popup().index_pressed.emit(2)
	c.start_outer()
	for i in 3:await process_frame
	assert(is_equal_approx(c.draft.length,.87) and c.outer_mode)
	var screen=w.preview.camera.unproject_position(w.preview.origin.to_global(Vector3.UP*.86*w.preview.spec.scale))
	var hit=c.painter.pick(screen)
	assert(hit)
	c.canvas.colour=Color.MAGENTA
	var mouse=InputEventMouseButton.new()
	mouse.position=screen
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	w.preview.gui_input.emit(mouse)
	assert(c.canvas.image.get_pixelv(hit.at)==Color.MAGENTA)
	var saved_pixels=c.canvas.atlas.get_data()
	c.turn()
	assert(c.canvas.region()==Rect2i(256,0,256,512))
	var rear=c.painter.pick(w.preview.camera.unproject_position(w.preview.origin.to_global(Vector3.UP*.86*w.preview.spec.scale)))
	assert(rear and rear.side==1)
	c.canvas.press(Vector2i(384,256))
	assert(c.canvas.atlas.get_pixel(0,256)==Color.MAGENTA)
	assert(c.canvas.atlas.get_pixel(511,256)==Color.MAGENTA)
	c.history(false)
	assert(c.canvas.atlas.get_data()==saved_pixels)
	c.title.text="New skirt"
	c.cancel()
	assert(c.discard.visible)
	c.discard.custom_action.emit("copy")
	assert(not c.draft and a.choices.item_count==9)
	w.close()
	w.open()
	assert(p.data.name=="New skirt" and p.data.modes.metal==2)
	assert(p.art().get_data()==saved_pixels)
	a.pick("body")
	a.choose(0)
	c.start_outer()
	for page in 7:
		assert(c.canvas.side==page)
		if page<6:
			var point=Vector3([.12,.12,-.28,-.28,.28,.28][page],1.225,0)
			var projected=w.preview.camera.unproject_position(w.preview.origin.to_global(point*w.preview.spec.scale))
			var picked=c.painter.pick(projected)
			assert(picked and picked.side==page,"Panel "+str(page)+" picked "+str(picked))
		var center=c.canvas.region().get_center()
		var uv=Vector2i([0,256,512,768,512,768,768][page],center.y)
		var mapped=c.canvas.atlas_hit(uv)
		assert(mapped.side==page and mapped.at==center)
		c.canvas.colour=Color.MAGENTA
		c.canvas.press(center)
		assert(c.canvas.atlas.get_pixelv(uv)==Color.MAGENTA)
		c.history(false)
		c.turn()
	assert(c.canvas.side==0)
	c.finish()
	w.tabs.current_tab=1
	c.pick("tops")
	c.groups.tee.select(0)
	var base=w.panels[1]
	base.controls.length[0].value=.9
	c.start(true)
	assert(c.changed and is_equal_approx(c.draft.length,.9))
	c.save(false)
	assert(is_equal_approx(c.current().length,.9) and c.current().has("png"))
	w.close()
	for file in DirAccess.get_files_at(folder):DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	ui.queue_free()
	await process_frame
	print("Piece checks passed")
	quit()
