extends SceneTree
const Plan=preload("res://plan.gd")
var failed:=false
func check(ok:bool,title:String):
	if not ok:
		failed=true
		push_error(title)
	else:print("OK ",title)
func _initialize():call_deferred("run")
func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var b=app.board
	b.step=.5
	app.set_tool("Wall")
	b.draw_wall(Vector2.ZERO,Vector2(24,0))
	var x:=2.
	for tab in ["Doors","Windows"]:
		app.wall_tab(tab)
		var titles=["Shop roller shutter","Garage roller shutter"] if tab=="Doors" else ["Wide window · Oak","Wide window · Metal","Panoramic window"]
		for title in titles:
			b.wall_id=title
			b.place_insert(Vector2(x,.01))
			x+=4
	app.set_tool("Object library")
	app.browser.choose(["salon_mirror","Double"])
	b.place_insert(Vector2(22,.01))
	var count:=1
	for id in ["salon_display","salon_counter","mop_bucket","shampoo","hairbrush","scissors"]:
		var spec:Dictionary=app.Cat.entries[id]
		for variant in spec.variants:
			app.browser.choose([id,variant])
			b.add_feature("Object",[Vector2(count%5*3,3+floori(count/5.0)*3)])
			var f:Dictionary=b.item()
			count+=1
			for state in spec.variants[variant]:
				check(app.Cat.set_state(f,state) and absf(app.Cat.mesh(app.Cat.appearance(f)).get_aabb().position.y)<.002,id+" "+variant+" "+state)
	var path:="user://salon-"+Plan.uid()+".map"
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	check(b.doc.features.size()==count and b.doc.features[0].inserts.size()==6,"Salon fixtures save and reload")
	app.open_preview()
	var view=app.preview
	view.walk(true)
	for door in view.doors:
		x=door.frame.position.x
		view.walker.position=Vector3(x,0,1.4)
		view.walker.rotation=Vector3.ZERO
		view.pose_door(door,.5)
		await physics_frame
		await physics_frame
		for y in [.7,1.7]:
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(x,y,.65),Vector3(x,y,-.65))
			check(view.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()==(y<1),"Partial shutter clearance")
		view.pose_door(door,0)
		for state in [true,false]:
			var key:=InputEventKey.new()
			key.keycode=KEY_SPACE
			key.pressed=true
			view._input(key)
			for i in 74:await physics_frame
			check(door.open==state and is_equal_approx(door.amount,float(state)),"Space toggles shutter")
			var query:=PhysicsRayQueryParameters3D.create(Vector3(x+.2,1,.65),Vector3(x+.2,1,-.65))
			check(view.get_world_3d().direct_space_state.intersect_ray(query).is_empty()==state,"Passage collision follows shutter")
	check(view.doors.size()==2,"Both new door models loaded")
	app.close_preview()
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)
