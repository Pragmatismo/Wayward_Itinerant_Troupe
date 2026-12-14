extends SceneTree
const Plan=preload("res://plan.gd")
const W=Plan.Walls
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
	b.step=.5
	app.set_tool("Wall")
	b.draw_wall(Vector2(-1,-2),Vector2(8,-2))
	for i in app.palette.item_count:
		if app.palette.get_item_metadata(i)=="Cubicle divider":app.pick_style(i)
	b.draw_wall(Vector2.ZERO,Vector2(2,0))
	for x in [0,1,2]:b.draw_wall(Vector2(x,0),Vector2(x,-2))
	check(b.doc.features[1].get("cubicle",false),"Cubicle preset")
	app.wall_tab("Doors")
	b.wall_id="Cubicle door"
	for x in [.5,1.5]:b.place_insert(Vector2(x,.01))
	check(b.doc.features[1].inserts.size()==2,"Two adjoining cubicle doors")
	b.place_insert(Vector2(4,-2.01))
	check(b.doc.features[0].inserts.is_empty(),"No raised doorway on a solid wall")
	app.set_tool("Object library")
	app.browser.choose(["toilet_roll","Default"])
	b.place_insert(Vector2(.99,-1))
	check(b.doc.features[3].inserts.size()==1,"Mount toilet roll inside the stall")
	var fittings:=[["wall_urinal","Porcelain"],["wall_urinal","Metal"],["hand_dryer","Default"],["towel_dispenser","Default"]]
	for i in fittings.size():
		app.browser.choose(fittings[i])
		b.place_insert(Vector2(3+i,-1.99))
	check(b.doc.features[0].inserts.size()==4,"Place urinals and dispensers")
	for pair in [["public_wc",Vector2(.5,-1.65)],["washing_machine",Vector2(7,-1.6)],["wet_floor_board",Vector2(4,1)]]:
		app.browser.choose([pair[0],"Default"])
		b.add_feature("Object",[pair[1]])
		check(absf(app.Cat.mesh(pair[0]).get_aabb().position.y)<.001,pair[0]+" rests on the floor")
	var path:="user://washroom-"+Plan.uid()+".map"
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	check(b.doc.features.size()==8 and b.doc.features[0].inserts[1].variant=="Metal","Washroom save and reload")
	app.open_preview()
	var view=app.preview
	check(view.doors.size()==2,"Cubicle hinges registered")
	view.walk(true)
	view.walker.position=Vector3(.5,0,1.35)
	view.walker.rotation=Vector3.ZERO
	await physics_frame
	for state in [true,false]:
		var key:=InputEventKey.new()
		key.keycode=KEY_SPACE
		key.pressed=true
		view._input(key)
		for i in 24:await physics_frame
		var ray:=PhysicsRayQueryParameters3D.create(Vector3(.5,1,.56),Vector3(.5,1,-.56))
		check(view.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()==state,"Space toggles cubicle collision")
	app.close_preview()
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)
