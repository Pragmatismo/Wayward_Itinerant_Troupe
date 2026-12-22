extends SceneTree
const Plan=preload("res://plan.gd")
func _initialize():call_deferred("run")
func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var ids=["air_hockey","ruby_rush","citrus_club","lucky_tide","coin_pusher","arcade_redline"]
	app.set_tool("Object library")
	var b=app.board
	for id in ids:
		app.browser.choose([id,"Default"])
		b.add_feature("Object",[Vector2(ids.find(id)*3,0)])
		var f=b.item()
		var mesh=app.Cat.mesh(app.Cat.appearance(f))
		var animated=false
		for i in mesh.get_surface_count():
			if mesh.surface_get_material(i) is ShaderMaterial:animated=true
		if f.model!=id or animated!=(id not in ["air_hockey","arcade_redline"]) or absf(mesh.get_aabb().position.y)>.002:
			push_error(id+" mesh or material")
			quit(1)
			return
	var path="user://arcade-"+Plan.uid()+".map"
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	app.open_preview()
	await process_frame
	app.close_preview()
	var ok=b.doc.features.map(func(f):return f.model)==ids
	print("Arcade map round trip ",ok)
	app.queue_free()
	await process_frame
	quit(0 if ok else 1)
