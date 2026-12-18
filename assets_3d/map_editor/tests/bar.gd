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
	b.draw_wall(Vector2.ZERO,Vector2(12,0))
	app.wall_tab("Doors")
	for i in 2:
		b.wall_id=["Toilets · Men","Toilets · Women"][i]
		b.place_insert(Vector2(2+i*2,.02))
	app.set_tool("Object library")
	app.browser.choose(["bar_optics","Default"])
	b.place_insert(Vector2(6,.03))
	check(b.doc.features[0].inserts.size()==3,"Both signed doors and optics fit on a wall")
	var count:=1
	for id in ["bar_stool","bar_chair","bar_table","bar_counter","bar_corner","pool_table","pool_table_large","pool_cue","fruit_machine","jukebox","arcade_jim"]:
		var entry=app.Cat.entries[id]
		if entry.has("texture"):check(app.Cat.kit_texture(id)!=null,id+" artwork")
		for v in entry.variants:
			for s in entry.variants[v]:
				app.browser.choose([id,v],s)
				b.add_feature("Object",[Vector2(count%5*4,5+floori(count/5.0)*4)])
				count+=1
		check(absf(app.Cat.mesh(id).get_aabb().position.y)<.002,id+" rests on the floor")
	var path:="user://bar-"+Plan.uid()+".map"
	var small=app.Cat.mesh("pool_table").get_aabb()
	for yaw in [0,90,180,270]:
		var base={"model":"bar_counter","id":"base","points":[[0,0]],"rotation":yaw}
		var turn={"model":"bar_corner","id":"turn"}
		var run={"model":"bar_counter","id":"run"}
		var a:=Vector2(1.3825,0).rotated(-deg_to_rad(yaw))
		var end:=Vector2(1.3825,-1.3825).rotated(-deg_to_rad(yaw))
		check(b.Placement.bar_joint({"features":[base]},turn,a+Vector2(.1,0)) and Plan.points(turn)[0].distance_to(a)<.001,"Snap corner at "+str(yaw))
		check(b.Placement.bar_joint({"features":[turn]},run,end) and is_equal_approx(run.rotation,float((yaw+90)%360)) and Plan.points(run)[0].distance_to(end)<.001,"Connect perpendicular bar at "+str(yaw))
	var large=app.Cat.mesh("pool_table_large").get_aabb()
	check(large.size.x>2.7 and small.size.x<2.2 and absf(small.end.y-large.end.y)<.01,"Two table lengths with equal rail height")
	var corner=app.Cat.mesh("bar_corner")
	var counter=app.Cat.mesh("bar_counter|Plain|Default")
	check(absf(corner.get_aabb().end.y-counter.get_aabb().end.y)<.001,"Counter heights match")
	var vertices=corner.get_faces()
	for end in [Vector3(.3825,1.075,-.3825),Vector3(-.3825,1.075,.3825),Vector3(-.3825,1.075,-.3825)]:
		check(Array(vertices).any(func(p):return p.distance_to(end)<.0001),"Curved top meets straight counter at "+str(end))
	for i in 2:
		app.browser.choose(["picture_frame","Ornate gold leaf"],"Alpine valley")
		b.place_insert(Vector2(8+2*i,.03))
	var wall=b.doc.features[0]
	check(wall.inserts.size()==5,"Mount two framed prints")
	var photo:="user://"+Plan.uid()+".png"
	var test:=Image.create(1800,2400,false,Image.FORMAT_RGB8)
	test.fill(Color.RED)
	test.save_png(photo)
	app.cancel_action()
	b.choose(wall.id,wall.inserts[-1].id)
	check(app.tab=="Select","Inspect mounted artwork from the library")
	var imports=app.property_box.get_children().filter(func(c):return c is Button and c.text=="Import photo…")
	check(imports.size()==2,"Each frame has an import control")
	imports[-1].pressed.emit()
	check(app.dialog.visible and app.action=="photo","Open image picker")
	app.dialog.hide()
	app.dialog.file_selected.emit(photo)
	app.undo()
	check(not b.doc.features[0].inserts[-1].has("photo"),"Undo import")
	app.redo()
	wall=b.doc.features[0]
	var key:String=wall.inserts[-1].photo
	check(b.photos.texture(key).get_size()==Vector2(768,512),"Bound imported pixels")
	check(not wall.inserts[-2].has("photo"),"Other frame keeps its print")
	app.select_fitting(wall.inserts[-2].id)
	app.import_picture(photo)
	DirAccess.remove_absolute(photo)
	check(b.photos.images.size()==1 and wall.inserts[-2].photo==key,"Repeated image stored once")
	var station=b.doc.features.filter(func(f):return f.get("model")=="bar_counter")[0]
	b.choose(station.id)
	var controls=app.property_box.get_children().filter(func(c):return c is OptionButton and c.item_count==4 and c.get_item_text(0)=="Game default")
	if not controls.is_empty():
		controls[0].select(3)
		controls[0].item_selected.emit(3)
	check(station.get("service_mode")=="optional","Select optional counter staffing")
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	check(b.doc.features.size()==count and b.doc.features[0].inserts.size()==5,"Bar save and reload")
	check(b.doc.features.any(func(f):return f.get("service_mode")=="optional"),"Counter mode persists")
	app.open_preview()
	await process_frame
	check(app.preview.doors.size()==2,"Two usable doors")
	check(b.photos.images.size()==1 and b.photos.texture(key)!=null,"Photo reopens without source file")
	var overrides:=0
	for node in app.preview.get_children():
		if node is MeshInstance3D and node.has_meta("fitting_id"):
			for i in node.mesh.get_surface_count():
				var mat=node.get_surface_override_material(i)
				if mat and mat.albedo_texture==b.photos.texture(key):overrides+=1
	check(overrides==2,"Only the two print surfaces use map textures")
	for it in b.doc.features[0].inserts:it.erase("photo")
	check(b.photos.used(b.doc).is_empty(),"Unused photos dropped from saves")
	app.close_preview()
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)
