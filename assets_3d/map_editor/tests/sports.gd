extends SceneTree
const Plan=preload("res://plan.gd")
const W=Plan.Walls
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
	app.set_tool("Floor")
	for surface in ["tennis_grass","tennis_clay"]:
		b.floor_id=surface
		app.update_floor_button()
		app.stamp_button.button_pressed=true
		for turn in 4:
			b.floor_turns=turn
			var event:=InputEventMouseButton.new()
			event.position=b.screen(Vector2(-10.2,17.3))
			event.button_index=MOUSE_BUTTON_LEFT
			event.pressed=true
			b._gui_input(event)
			var expected:=Vector2(11,24) if turn%2==0 else Vector2(24,11)
			check(b.doc.floor_tiles.size()==264 and Plan.bounds(b.doc).size==expected,"Court paint "+surface+" "+str(turn))
			for id in b.doc.floor_tiles.values():
				if not app.Cat.entries.has(id):check(false,"Missing marking "+id)
			app.undo()
			check(b.doc.floor_tiles.is_empty(),"Single undo")
	app.set_tool("Wall")
	var i:=0
	for family in W.Catalog.FINISHES:
		for style in W.Catalog.FINISHES[family]:
			var title:String={"Hedge":"Hedge · medium","Chain-link":"Chain-link · court","Picket fence":"Picket fence · low","Timber screen":"Timber screen · tall"}[family]
			for idx in app.palette.item_count:
				if app.palette.get_item_metadata(idx)==title:app.pick_style(idx)
			app.boundary_style.item_selected.emit(W.Catalog.FINISHES[family].find(style))
			b.draw_wall(Vector2(0,i*4),Vector2(8,i*4))
			check(b.doc.features[i].finish==style,"Build "+style)
			i+=1
	app.wall_tab("Doors")
	b.wall_id="Chain-link gate"
	b.place_insert(Vector2(3,.01))
	check(b.doc.features[0].inserts.is_empty(),"Reject gate in hedge")
	b.place_insert(Vector2(3,16.01))
	check(b.doc.features[4].inserts.size()==1,"Insert gate")
	b.wall_id="Oak passage"
	b.place_insert(Vector2(6,16.01))
	check(b.doc.features[4].inserts.size()==1,"Reject internal door in fence")
	app.set_tool("Floor")
	b.floor_id="tennis_grass"
	b.floor_turns=0
	app.update_floor_button()
	app.stamp_button.button_pressed=true
	b.place_stamp(Vector2(14.5,13))
	app.set_tool("Object library")
	for id in ["tennis_net","tennis_basket","tennis_score","court_bench","tennis_racket","tennis_ball"]:
		app.browser.choose([id,"Default"])
		b.add_feature("Object",[Vector2(14.5,13) if id=="tennis_net" else Vector2(22,b.doc.features.size())])
		check(b.item().model==id,"Place "+id)
	var path:="user://sports-"+Plan.uid()+".map"
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	check(b.doc.features.size()==i+6 and b.doc.floor_tiles.size()==264 and b.doc.features[4].inserts.size()==1,"Boundary round trip")
	app.open_preview()
	var view=app.preview
	view.walk(true)
	view.walker.position=Vector3(3,0,17.4)
	view.walker.rotation=Vector3.ZERO
	await physics_frame
	check(view.doors.size()==1,"One moving gate")
	for state in [true,false]:
		var key:=InputEventKey.new()
		key.keycode=KEY_SPACE
		key.pressed=true
		view._input(key)
		for j in 24:await physics_frame
		var ray:=PhysicsRayQueryParameters3D.create(Vector3(3,1,16.65),Vector3(3,1,15.35))
		check(view.doors[0].open==state and view.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()==state,"Space moves gate and collision")
	app.close_preview()
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)
