extends SceneTree

var failures=0
func check(ok,message):
	if not ok:
		failures+=1
		push_error(message)

func _initialize():
	run.call_deferred()

func click(stage,screen,down):
	var mouse=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.position=screen
	mouse.pressed=down
	stage.gui_input.emit(mouse)

func drag(stage,screen):
	var move=InputEventMouseMotion.new()
	move.position=screen
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	stage.gui_input.emit(move)

func check_piece(piece,stage):
	check(piece.get_node(piece.skeleton)==stage.rig and piece.skin==stage.body_mesh.skin,"Shared armature")
	var a=piece.mesh.surface_get_arrays(0)
	var verts=a[Mesh.ARRAY_VERTEX]
	var weights=a[Mesh.ARRAY_WEIGHTS]
	var ids=a[Mesh.ARRAY_BONES]
	check(verts.size()>100 and weights.size()==4*verts.size(),"Skinned geometry")
	for i in verts.size():
		var sum=0.
		for j in range(i*4,i*4+4):
			sum+=weights[j]
			if ids[j]<0 or ids[j]>=piece.skin.get_bind_count():check(false,"Invalid bind")
		# Mesh weights are packed to unsigned 16-bit values.
		if absf(sum-1.)>4./65535. or not verts[i].is_finite():
			check(false,"Invalid vertex")
			break

func run():
	var ui=preload("res://studio.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	var w=ui.wardrobe
	var c=w.clothing
	var outer=w.attached
	var stage=w.preview
	w.open()
	w.tabs.current_tab=1
	for key in ["tee","shorts","socks"]:
		c.pick(c.garments.families[key].slot)
		c.groups[key].select(0)
	var base=c.garments.worn.duplicate()
	w.tabs.current_tab=2
	for i in 3:await process_frame
	check(outer.size.x<=470 and outer.size.y<720,"Attached controls fit")
	check(w.tabs.get_tab_title(1)=="Base Layer" and w.tabs.get_tab_title(2)=="Attached Clothing","Layer tabs")
	for key in outer.SLOTS:
		outer.buttons[key].pressed.emit()
		check(outer.selected==key and outer.choices.item_count=={"head":20,"body":31,"feet":15,"legs":11}[key],"Slot and variants "+key)
		var n=outer.pieces.size()
		for i in outer.choices.item_count:
			outer.choices.item_selected.emit(i)
			check(outer.pieces.size()==n+1,"One attached item per slot")
			check_piece(outer.pieces[key],stage)
			check(stage.body_mesh.get_surface_override_material(0).next_pass==c.garments.material,"Fabric remains visible")
	check(c.garments.worn==base,"Independent layers")
	for i in range(mini(3,w.people.item_count)):
		w.change_body(i)
		check(outer.worn.size()==4 and outer.pieces.size()==4,"Refit all four items")
		for node in outer.pieces.values():check_piece(node,stage)
		w.close_up.button_pressed=true
		w.set_mode(3)
		w.advance(.25)
		check(stage.target.is_equal_approx(outer.focus()),"Follow attached slot")
	outer.pick("head")
	outer.clear_slot()
	check(stage.body_mesh.mesh==stage.detail_meshes.high and not outer.pieces.has("head"),"Restore hair on removal")
	outer.choose(0)
	check(stage.body_mesh.mesh!=stage.detail_meshes.high,"Hair fitted locally")
	w.close_up.button_pressed=false
	w.tabs.current_tab=1
	c.pick("tops")
	c.start(false)
	for i in 2:await process_frame
	check(w.tabs.is_tab_disabled(2) and not outer.pieces.body.visible,"Solo painting")
	var canvas=c.canvas
	var painter=c.painter
	canvas.colour=Color.MAGENTA
	for mode in [0,1,2,3]:
		w.set_mode(mode)
		if mode==3:w.advance(.3)
		for back in [false,true]:
			w.view(PI if back else 0.)
			var target=stage.origin.to_global(Vector3.UP*1.3*stage.spec.scale)
			var screen=stage.camera.unproject_position(target)
			var hit=painter.pick(screen)
			check(hit and hit.side==int(back),"Expected printed face for pose "+str(mode))
			if not hit:continue
			var elapsed=w.elapsed
			var prev=canvas.image.get_data()
			click(stage,screen,true)
			check(painter.active and canvas.side==hit.side,"Choose correct panel")
			if mode==3:
				w.advance(.3)
				check(w.elapsed==elapsed,"Pause during model drag")
			drag(stage,screen+Vector2(14,0))
			click(stage,screen,false)
			check(not painter.active and canvas.image.get_pixelv(hit.at)==Color.MAGENTA,"Model writes to pattern")
			c.history(false)
			check(canvas.image.get_data()==prev,"One undo restores stroke")
			if mode==3:
				w.advance(.01)
				check(w.elapsed>elapsed,"Resume after drawing")
	w.set_mode(0)
	w.view(0)
	var point=stage.camera.unproject_position(Vector3.UP*1.3*stage.spec.scale)
	var centre=painter.pick(point)
	for tool in ["Eraser","Text","Line"]:
		c.set_tool(tool)
		var old=canvas.image.get_data()
		click(stage,point,true)
		drag(stage,point+Vector2(6,0))
		click(stage,point,false)
		check(canvas.image.get_data()!=old,"Model "+tool)
		c.history(false)
		check(canvas.image.get_data()==old,"Pattern undo "+tool)
		if tool=="Eraser":check(canvas.image.get_pixelv(centre.at).a>.9,"Fabric restored")
	check(not painter.pick(Vector2(1,1)) and not painter.project(Vector3(0,.3,0)),"Background and out-of-cut ignored")
	c.finish()
	check(outer.pieces.body.visible and c.garments.worn==base and not w.tabs.is_tab_disabled(2),"Restore all layers")
	ui.queue_free()
	await process_frame
	print("Clothing layers and model paint checks: ",failures," failures")
	quit(int(failures>0))
