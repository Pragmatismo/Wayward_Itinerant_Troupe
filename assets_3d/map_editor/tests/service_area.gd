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
	check(b.snap_point(Vector2(-1.37,.71))==Vector2(-1.5,.5),"Half-metre world grid")
	b.step=0
	check(b.snap_point(Vector2(-1.37,.71))==Vector2(-1.37,.71),"Free positioning")
	var recorder:=Plan.feature("Object",[Vector2.ZERO])
	b.bind_model(recorder,"vhs_deck")
	app.Cat.set_rotation(recorder,37.5)
	check(recorder.rotation==37.5 and recorder.width>.42,"Arbitrary angle and rotated bounds")
	app.set_tool("Wall")
	b.draw_wall(Vector2.ZERO,Vector2(8,0))
	app.wall_tab("Doors")
	var x:=2.
	for title in ["Workshop double doors","Elevator doors"]:
		b.wall_id=title
		b.place_insert(Vector2(x,.01))
		x+=4
	app.open_preview()
	var view=app.preview
	view.walk(true)
	for door in view.doors:
		x=door.frame.position.x
		view.walker.position=Vector3(x,0,1.4)
		view.walker.rotation=Vector3.ZERO
		for state in [true,false]:
			var key:=InputEventKey.new()
			key.keycode=KEY_SPACE
			key.pressed=true
			view._input(key)
			for i in 24:await physics_frame
			check(door.open==state and is_equal_approx(door.amount,float(state)),"Space toggles both leaves")
			var query:=PhysicsRayQueryParameters3D.create(Vector3(x+.2,1,.65),Vector3(x+.2,1,-.65))
			check(view.get_world_3d().direct_space_state.intersect_ray(query).is_empty()==state,"Passage collision follows leaves")
	check(view.doors.size()==2,"Both new door models loaded")
	app.close_preview()
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)
