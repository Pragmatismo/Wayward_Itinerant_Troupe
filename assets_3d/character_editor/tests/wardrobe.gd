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
	w.folder="user://test_wardrobe_"+str(Time.get_ticks_usec())
	w.open()
	await process_frame
	await process_frame
	print("Wardrobe minimum ",w.get_combined_minimum_size()," preview ",w.preview.size," save y ",w.panels[0].get_child(-1).global_position.y)
	check(w.get_combined_minimum_size().x<=1280 and w.panels[0].get_child(-1).global_position.y<753,"Fits studio window")
	check(w.people.item_count==ui.body.item_count and w.catalogue.size()==19,"Model and item collection")
	check(w.fittings.pieces.size()==3,"Initial fittings")
	var seen={}
	for model in range(mini(3,w.people.item_count)):
		w.change_body(model)
		for slot in w.slots:
			w.select_slot(slot)
			check(w.list.item_count>0,"Empty slot list")
			for i in w.list.item_count:
				var id=w.list.get_item_metadata(i)
				check(w.catalogue[id].slot==slot.get_slice("_",0),"Incorrect slot "+id)
				w.list.select(i)
				w.list.item_selected.emit(i)
				var piece=w.fittings.pieces.get(slot)
				check(is_instance_valid(piece) and piece.mesh.get_surface_count()==1,"Missing "+id)
				if not piece:continue
				var bounds=piece.mesh.get_aabb()
				check(bounds.size.length()>.01 and bounds.size.length()<.5 and bounds.is_finite(),"Bounds "+id)
				seen[id]=true
		w.close_up.button_pressed=true
		for i in 4:
			w.set_mode(i)
			if i==3:
				w.advance(2.5)
				check(absf(w.preview.origin.rotation.y-PI*.5)<.01,"Half turn")
				w.advance(1.)
				check(w.preview.origin.basis.z.z<-.99,"Walking away")
			for slot in w.worn:
				var piece=w.fittings.pieces[slot]
				var center=piece.to_global(piece.mesh.get_aabb().get_center())
				check(center.distance_to(w.fittings.focus(slot))<.12,"Attachment drift "+slot)
			check(w.preview.target.is_equal_approx(w.fittings.focus(w.selected)),"Follow slot")
		w.cycle.pressed.emit()
		check(w.poses.selected==0 and w.preview.origin.transform==Transform3D.IDENTITY,"Cycle back to standing")
	check(seen.size()==19,"Every item reachable")
	w.slots.wrist_L.pressed.emit()
	check(w.selected=="wrist_L","Slot button chooses the right list")
	w.equip("metal_watch")
	w.select_slot("wrist_R")
	w.equip("sport_watch")
	check(not w.worn.has("wrist_L"),"Only one watch")
	w.clear_button.pressed.emit()
	check(not w.fittings.pieces.has("wrist_R") and not w.inspector.visible,"Remove")
	w.slots.ears.pressed.emit()
	check(w.selected=="ears","Earring button")
	w.equip("studs")
	var original=w.draft.duplicate()
	var p=w.panels[0]
	for key in p.controls:
		p.controls[key][0].value=.66
		check(is_equal_approx(w.draft[key],.66),"Slider "+key)
	p.restore()
	check(w.draft==original,"Revert")
	p.controls.style[0].value=.73
	p.buttons.metal.get_parent().get_child(1).color_changed.emit(Color("bb4269"))
	check(p.dirty and is_equal_approx(w.draft.style,.73) and w.draft.metal=="bb4269","Live edits")
	w.change_body(0)
	check(p.dirty and w.draft.style==.73,"Keep edit across model changes")
	w.guard(w.select_slot.bind("low"))
	check(w.discard.visible and w.selected=="ears","Unsaved item guard")
	w.discard.hide()
	p.save(false)
	check(not p.dirty,"Save item")
	p.controls.size[0].value=1.23
	p.save(false)
	w.close()
	w.open()
	check(w.draft.style==.73 and w.draft.size==1.23 and w.draft.metal=="bb4269" and w.originals.studs==original,"Reload local item")
	var temp=ProjectSettings.globalize_path(w.folder)
	DirAccess.remove_absolute(temp+"/studs.json")
	DirAccess.remove_absolute(temp)
	w.close()
	ui.designer.open()
	ui.designer.dirty=true
	var design=ui.designer.d.duplicate(true)
	w.open()
	check(w.people.text=="Current design","Fit unsaved model")
	w.close()
	check(ui.designer.visible and ui.designer.d==design and ui.designer.dirty,"Preserve unsaved model")
	ui.queue_free()
	await process_frame
	print("Wardrobe checks finished with ",failures," failures")
	quit(int(failures>0))
