extends SceneTree
var failures=0
func _initialize():run.call_deferred()
func check(ok,msg):
	if not ok:
		push_error(msg)
		failures+=1
func run():
	var ui=preload("res://studio.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	await process_frame
	var menu=ui.landing
	var w=ui.interactions
	print("Menu ",menu.size," previews ",menu.left.size,menu.outfit.preview.size,menu.cycle.text,menu.entries.size())
	check(menu.visible and menu.left.rig and menu.outfit.preview.rig,"catwalk")
	menu.select(menu.entries.size()-1)
	menu.launch(1)
	await process_frame
	await process_frame
	print("Editor ",ui.editor.get_combined_minimum_size()," stage ",ui.stage.size," graph ",w.graph.size," pose ",ui.edit_pose.position,ui.status.text)
	check(w.testing and w.active=="standing","movement graph")
	w.choose("start_dancing")
	w.advance(2)
	check(w.active=="dancing","dance")
	w.connect_ports("pose_standing",0,"pose_dancing",Vector2.ZERO)
	await process_frame
	for child in w.graph.get_children():
		if child is ConfirmationDialog:child.queue_free()
	w.start_test()
	w.create_link("standing","","Balanced","Balance on one leg",Vector2(250,100),"",true,true)
	check(w.doc.actions.has("revert_balanced"),"return")
	w.create_link("balanced","balanced","","Hop",Vector2.ZERO,"",false,false)
	w.doc.nodes.balanced.roles.guest.head=[[0,20,0,0]]
	var hop=ui.Graph.clip(w.doc,"actions","hop","guest","Default")
	check(hop.tracks.head[0][1]==20 and hop.tracks.head[-1][1]==20,"auto pose")
	var file=ProjectSettings.globalize_path("user://landing-test.caj")
	w.path=file
	w.save()
	check(not w.dirty() and ui.load_motion(file) and w.doc.actions.has("hop"),"reopen")
	DirAccess.remove_absolute(file)
	await process_frame
	ui.home()
	menu.launch(1)
	ui.leave_object()
	ui.action_graph("prop","beer_bottle")
	print("Prop ",ui.status.text," ",ui.Graph.validate(w.doc,false))
	check(w.testing and ui.clip.has("props"),"prop graph")
	w.choose("use_prop")
	check(w.key=="use_prop","prop action")
	w.advance(10)
	check(w.active=="standing","prop return")
	ui.home()
	for id in ["towel","golf_putter","beer_pint"]:
		ui.leave_object()
		ui.action_graph("prop",id)
		check(w.testing,id+" "+ui.status.text)
	print("Landing failures ",failures)
	quit(int(failures>0))
