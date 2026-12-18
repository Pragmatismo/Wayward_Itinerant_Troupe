extends SceneTree

var failures=0
func check(ok,message):
	if not ok:
		failures+=1
		push_error(message)

func _initialize():
	run.call_deferred()

func run():
	var ui=preload("res://studio.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	var w=ui.wardrobe
	var c=w.clothing
	var g=c.garments
	g.folder="user://test_cloth_"+str(Time.get_ticks_usec())
	w.open()
	w.tabs.current_tab=1
	for i in 4:await process_frame
	print("Clothing ",c.size," tree ",c.tree.size," diagram ",c.diagram.size)
	check(c.size.y<730 and c.tree.size.x>=410,"Clothing list fits window")
	check(g.items.size()==25,"Starter designs")
	for item in g.items.values():
		var art=g.art(item)
		check(art and art.get_used_rect().size.x>512 and art.get_size().x==1024,"Both panels "+item.id)
		if not art:continue
		var rows=g.ROWS[item.family]
		for x in [256,768]:
			var y={"tops":154,"bottoms":403,"full":278,"feet":940}[item.slot]-rows[0]
			check(art.get_pixel(x,y).a>.95,"Pattern centre "+item.id)
		g.equip(item)
		g.display()
	c.slots.tops.pressed.emit()
	c.groups.tee.get_first_child().select(0)
	check(g.worn.tops=="tee_sun","T-shirt from diagram and tree")
	c.pick("bottoms")
	c.groups.shorts.select(0)
	check(g.worn.tops=="tee_sun" and g.worn.bottoms=="shorts_wave","Two separates")
	c.pick("full")
	c.groups.swimsuit.select(0)
	check(g.worn.has("full") and not g.worn.has("tops") and not g.worn.has("bottoms"),"Suit replaces both")
	c.pick("tops")
	c.groups.bikini_top.select(0)
	c.match_button.pressed.emit()
	check(g.worn.tops=="bikini_top_dot" and g.worn.bottoms=="bikini_bottom_dot" and not g.worn.has("full"),"Matching swimwear")
	c.groups.tee.get_first_child().select(0)
	var before=g.worn.duplicate()
	c.create_button.pressed.emit()
	for i in 4:await process_frame
	print("Editor ",c.size," canvas ",c.canvas.size," last setting y ",c.controls.colour[0].global_position.y)
	check(c.controls.colour[0].global_position.y<762,"Tools fit default window")
	check(w.tabs.is_tab_disabled(0) and c.draft and not w.fittings.pieces.ears.visible,"Solo fitting")
	check(g.material.get_shader_parameter("lower_fit").y==0.,"Hide other garments")
	var canvas=c.canvas
	var mid=canvas.size*.5
	var centre=canvas.pixel(mid)
	canvas.zoom_at(mid,3.)
	check(canvas.pixel(mid)==centre and canvas.magnification==3.,"Zoom stays centred")
	canvas.move_view(Vector2(40,0))
	check(canvas.pixel(mid).x<centre.x,"Pan")
	canvas.reset_view()
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.position=mid
	click.pressed=true
	canvas._gui_input(click)
	click.pressed=false
	canvas._gui_input(click)
	check(canvas.history.size()==1 and not canvas.drawing,"Canvas click")
	c.history(false)
	var at=Vector2i(256,131)
	var orig=canvas.image.get_pixelv(at)
	c.tools.Brush.pressed.emit()
	canvas.colour=Color.RED
	canvas.press(at)
	canvas.drag(at+Vector2i(50,18))
	check(canvas.image.get_pixelv(at)==Color.RED and c.changed,"Brush")
	c.history(false)
	check(canvas.image.get_pixelv(at)==orig,"Undo")
	c.history(true)
	check(canvas.image.get_pixelv(at)==Color.RED,"Redo")
	c.tools.Eraser.pressed.emit()
	canvas.press(at)
	check(canvas.image.get_pixelv(at).a==0,"Cut fabric")
	c.flip.pressed.emit()
	c.set_tool("Line")
	canvas.press(at+Vector2i(492,0))
	canvas.drag(at+Vector2i(532,0))
	check(canvas.image.get_pixelv(at+Vector2i(512,0))==Color.RED and canvas.image.get_pixelv(at).a==0,"Back panel line")
	c.set_tool("Text")
	canvas.press(Vector2i(768,204))
	check(canvas.mark and canvas.mark.get_used_rect().has_area(),"Text block")
	await process_frame
	await process_frame
	check(c.size.y<=710 and c.get_combined_minimum_size().x<=468,"Text controls fit default window")
	var path=g.folder+".png"
	var source=Image.create(50,35,false,Image.FORMAT_RGBA8)
	source.fill_rect(Rect2i(14,10,26,15),Color.GREEN)
	source.save_png(path)
	c.import_png(path)
	check(canvas.tool=="Stamp" and canvas.mark,"PNG import")
	canvas.press(Vector2i(768,252))
	check(canvas.image.get_pixel(768,252).g>.98,"Stamp")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	c.set_tool("Recolour")
	canvas.colour=Color.BLUE
	canvas.press(Vector2i(768,252))
	check(canvas.image.get_pixel(768,252).b>.98,"Recolour")
	c.controls.style[0].value=-.41
	c.controls.condition[0].value=.73
	c.title.text="Test shirt"
	w.close_up.button_pressed=true
	w.set_mode(3)
	w.advance(2.7)
	check(w.preview.target.is_equal_approx(c.focus()),"Follow catwalk")
	for i in range(mini(3,w.people.item_count)):
		w.change_body(i)
		var skin=w.preview.body_mesh.get_surface_override_material(0)
		check(skin.next_pass==g.material and not w.preview.body_mesh.mesh.surface_get_material(0).next_pass,"Preview-only pass")
		check(g.material.get_shader_parameter("upper_print")==g.editing_texture,"Live preview across models")
		check(not w.fittings.pieces.ears.visible,"Stay solo")
	c.cancel()
	check(c.discard.visible,"Confirm discard")
	c.discard.hide()
	var data=canvas.image.get_data()
	c.save()
	check(not c.draft and g.worn.bottoms==before.bottoms and w.fittings.pieces.ears.visible,"Restore outfit")
	var id=g.worn.tops
	check(id.begins_with("custom_"),"Saved new variant")
	w.close()
	w.open()
	check(g.items[id].name=="Test shirt" and g.items[id].style==-.41 and g.items[id].condition==.73,"Metadata from disk")
	check(g.art(g.items[id]).get_data()==data,"Exact pattern from disk")
	c.start(true)
	c.title.text="Revised"
	c.save()
	check(g.items.size()==26 and g.items[id].name=="Revised","Edit custom without duplicating")
	c.start(false)
	c.save()
	check(g.items.size()==27 and g.worn.tops!=id,"Fork custom")
	c.start(true)
	canvas.press(Vector2i(256,110))
	c.cancel()
	c.discard.confirmed.emit()
	c.discard.hide()
	check(not c.draft and g.art(c.current()).get_data()==data,"Discard leaves saved design intact")
	c.remove_item()
	check(not g.worn.has("tops"),"Remove")
	var temp=ProjectSettings.globalize_path(g.folder)
	for file in DirAccess.get_files_at(temp):DirAccess.remove_absolute(temp.path_join(file))
	DirAccess.remove_absolute(temp)
	ui.queue_free()
	await process_frame
	print("Clothing checks finished with ",failures," failures")
	quit(int(failures>0))
