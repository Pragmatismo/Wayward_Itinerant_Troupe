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
	w.open()
	w.tabs.current_tab=3
	await process_frame
	var panel=w.outfits
	var folder="user://test_outfits_"+str(Time.get_ticks_usec())
	panel.book.read(ui.library,folder)
	panel.refresh_names("Marina")
	panel.apply_look()
	check(w.clothing.garments.worn.tops=="tee_stripe" and w.attached.worn.head.variant==0,"outfit recipe")
	check(not w.worn and w.fittings.pieces.is_empty(),"clears accessories")
	w.select_slot("ears")
	w.equip("studs")
	panel.title.text="Saved combination"
	panel.request_save()
	panel.pieces.select(0)
	panel.show_flags(0)
	var id=panel.pieces.get_item_metadata(0)[0]
	panel.switches.swimming.button_pressed=true
	panel.book.read(ui.library,folder)
	check("swimming" in panel.book.flags(id,"tee"),"persist tag")
	panel.refresh_names("Bar service")
	panel.apply_look()
	check(w.worn.wrist_L=="leather_watch" and w.attached.pieces.is_empty(),"removes outer layer")
	panel.refresh_names("Saved combination")
	panel.apply_look()
	check(w.worn.ears=="studs" and w.attached.pieces.has("head") and w.clothing.garments.worn.has("tops"),"three layer round trip")
	await process_frame
	check(w.get_combined_minimum_size().x<=1280,"studio minimum width")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(panel.book.file))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	ui.queue_free()
	await process_frame
	print("Outfit checks ",failures)
	quit(int(failures>0))
