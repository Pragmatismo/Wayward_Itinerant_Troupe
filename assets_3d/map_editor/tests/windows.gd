extends SceneTree
## Windows that open: placing, the buttons, saving, which way they swing, and what is solid.
const Plan=preload("res://plan.gd")
const Walls=Plan.Walls
var failures:=0
func check(ok,title):
	if ok:print("OK ",title)
	else:
		failures+=1
		push_error(title)
func _initialize():run.call_deferred()
func run():
	root.size=Vector2i(1400,900)
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var b=app.board
	app.set_tool("Wall")
	b.step=0.
	b.wall_id="Full"
	b.draw_wall(Vector2.ZERO,Vector2(32,0))
	var wall:Dictionary=b.item()
	app.wall_tab("Windows")
	var x:=1.
	for title in Walls.Catalog.OPENING:
		check(title in Walls.GROUPS.Windows,title+" is in the list")
		app.apply_style(title)
		x+=Walls.ITEMS[title][1]*.5+.5
		b.place_insert(Vector2(x,.01))
		x+=Walls.ITEMS[title][1]*.5+.5
	check(wall.inserts.size()==7 and wall.inserts.all(func(it):return not it.open),"All seven go on a wall, shut")
	# The button in the properties.
	b.fitting_id=wall.inserts[0].id
	app.refresh()
	await process_frame
	var press:=func(text:String):
		for n in app.property_box.find_children("*","Button",true,false):
			if n.text==text:
				n.pressed.emit()
				return true
		return false
	check(press.call("Open window"),"There is a button to open one")
	await process_frame
	check(wall.inserts[0].open and press.call("Close window"),"And to close it")
	await process_frame
	check(press.call("Open inwards") and wall.inserts.any(func(it):return it.get("reverse_swing",false)),"And to turn it round")
	for it in wall.inserts:
		it.open=true
		it.reverse_swing=it.asset=="Timber casement"
	check(Plan.valid(JSON.parse_string(JSON.stringify(b.doc))),"Saves and reads")
	# In the running world.
	var view=load("res://preview.gd").new()
	root.add_child(view)
	view.build(b.doc,Vector2(16,2),30)
	await process_frame
	await physics_frame
	check(view.openings.size()==7 and view.doors.is_empty(),"Windows are not doors")
	for i in view.openings.size():
		var d:Dictionary=view.openings[i]
		var it:Dictionary=wall.inserts[i]
		check(d.amount==1. and not d.panes.is_empty(),it.asset+" is open")
		var pane:Node3D=d.panes[0].get_parent()
		var box:Rect2=pane.get_meta("pane")
		var middle:Vector3=d.frame.to_local(pane.to_global(Vector3(box.position.x,box.position.y,0)))
		if pane.get_meta("turn"):check((middle.z<-.1)!=(it.asset=="Timber casement"),it.asset+" opens the right way %.2f"%middle.z)
		var at:Vector3=pane.get_meta("at")+Vector3(box.position.x,box.position.y,0)
		for amount in [1.,0.]:
			view.pose_door(d,amount)
			await physics_frame
			await physics_frame
			var ray:=PhysicsRayQueryParameters3D.create(d.frame.to_global(at+Vector3(.03,.03,.5)),d.frame.to_global(at+Vector3(.03,.03,-.5)))
			check(view.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()==(amount==1.),it.asset+(" lets things through" if amount else " does not"))
		var top:=0.
		for part in d.frame.get_children():if part is MeshInstance3D:top=maxf(top,part.position.y+part.mesh.size.y*.5)
		check(absf(top-d.height)<.06,it.asset+" still fits its hole")
	quit(int(failures>0))
