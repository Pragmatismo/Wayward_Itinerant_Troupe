extends SceneTree
const Plan=preload("res://plan.gd")
var failed:=false

func check(ok:bool,title:String):
	if ok:print("OK ",title)
	else:
		failed=true
		push_error(title)

func _initialize():call_deferred("run")

func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var b=app.board
	check(b.detail==2 and not b.object_labels,"Rendered models without labels on startup")
	var toolbar=app.tools_row.get_parent()
	var labels=toolbar.get_child(toolbar.get_child_count()-2)
	check(labels.text=="Object labels" and toolbar.get_child(labels.get_index()+1).text=="3D view","Label toggle beside preview")
	labels.button_pressed=true
	check(b.object_labels,"Show object labels")
	app.set_tool("Wall")
	b.draw_wall(Vector2.ZERO,Vector2(10,0))
	app.wall_tab("Doors")
	for i in 2:
		b.wall_id=["Toilets · Men","Toilets · Women"][i]
		b.place_insert(Vector2(2+i*2,.02))
	app.set_tool("Object library")
	app.browser.choose(["bar_optics","Default"])
	b.place_insert(Vector2(7,.03))
	check(b.doc.features[0].inserts.size()==3,"Both signed doors and optics fit on a wall")
	var count:=1
	for id in ["bar_stool","bar_chair","bar_table","bar_counter","pool_table","pool_cue","fruit_machine","jukebox","arcade_jim"]:
		var entry=app.Cat.entries[id]
		if entry.has("texture"):check(app.Cat.kit_texture(id)!=null,id+" artwork")
		for v in entry.variants:
			for s in entry.variants[v]:
				app.browser.choose([id,v],s)
				b.add_feature("Object",[Vector2(count%5*4,5+floori(count/5.0)*4)])
				count+=1
		check(absf(app.Cat.mesh(id).get_aabb().position.y)<.002,id+" rests on the floor")
	var path:="user://bar-"+Plan.uid()+".map"
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	check(b.doc.features.size()==count and b.doc.features[0].inserts.size()==3,"Bar save and reload")
	app.open_preview()
	await process_frame
	check(app.preview.doors.size()==2,"Two usable doors")
	app.close_preview()
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)
