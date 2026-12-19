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
	check(w.tabs.get_tab_count()==3,"Three item tabs")
	await process_frame
	var panel=w.outfits
	var folder="user://test_outfits_"+str(Time.get_ticks_usec())
	panel.book.read(ui.library,folder)
	panel.apply_look(w,"Marina")
	check(w.clothing.garments.worn.tops=="tee_stripe" and w.attached.worn.head.variant==0,"outfit recipe")
	check(not w.worn and w.fittings.pieces.is_empty(),"clears accessories")
	w.select_slot("ears")
	w.equip("studs")
	panel.book.local["Saved combination"]={"base":w.clothing.garments.worn.duplicate(),"extras":w.worn.duplicate(),"outer":{"head":["cap",0]}}
	var id="tee_plain"
	panel.book.tags[id]=["swimming"]
	check(panel.book.write(),"Save recipe data")
	panel.book.read(ui.library,folder)
	check("swimming" in panel.book.flags(id,"tee"),"persist tag")
	panel.apply_look(w,"Bar service")
	check(w.worn.wrist_L=="leather_watch" and w.attached.pieces.is_empty(),"removes outer layer")
	panel.apply_look(w,"Saved combination")
	check(w.worn.ears=="studs" and w.attached.pieces.has("head") and w.clothing.garments.worn.has("tops"),"three layer round trip")
	await process_frame
	check(w.get_combined_minimum_size().x<=1280,"studio minimum width")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(panel.book.file))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	ui.queue_free()
	await process_frame
	print("Outfit checks ",failures)
	quit(int(failures>0))
