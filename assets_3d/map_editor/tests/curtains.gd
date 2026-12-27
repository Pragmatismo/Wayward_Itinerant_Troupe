extends SceneTree
## Windows with curtains: placing, both faces, toggles, reaching the floor, saving, and opening them on foot.
const Plan=preload("res://plan.gd")
const Walls=Plan.Walls
const Curtains=preload("res://wall_kit/curtains.gd")
var failures:=0
func check(ok,title):
	if ok:print("OK ",title)
	else:
		failures+=1
		push_error(title)
func _initialize():run.call_deferred()
func cloth(node)->AABB:
	var part:MeshInstance3D=node.get_node("Curtains/Cloth")
	return node.global_transform*node.get_node("Curtains").transform*part.transform*part.get_aabb()
func find(view,id):
	for n in view.get_children():if n.has_meta("fitting_id") and n.get_meta("fitting_id")==id:return n
	return null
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
	var x:=2.
	for title in Walls.Catalog.CURTAINS:
		app.apply_style(title)
		check(app.curtain_row.visible,title+" shows the fabric choice")
		check(ResourceLoader.exists("res://object_icons/"+Walls.ITEMS[title][0]+".svg"),title+" has a picture")
		b.curtain_style=Curtains.STYLES.keys()[wall.inserts.size()%3]
		b.curtains_open=wall.inserts.size()%2==0
		b.place_insert(Vector2(x+Walls.ITEMS[title][1]/2,.01 if wall.inserts.size()%3 else -.01))
		x+=Walls.ITEMS[title][1]+1.
	app.apply_style(Walls.Catalog.CURTAINS[0])
	app.update_palette()
	check(app.curtain_row.get_child(1).button_pressed,"The Open switch starts on and stays on")
	check(wall.inserts.size()==7,"All seven go on a wall")
	app.apply_style("Sash window")
	check(not app.curtain_row.visible,"Plain windows do not ask about fabric")
	check(Walls.layout_conflict(b.doc.features,[wall.id])=="","and all fit an ordinary wall")
	var path:="user://curtains-"+Plan.uid()+".map"
	var was:=JSON.stringify(wall.inserts)
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	wall=b.doc.features[0]
	check(wall.inserts.size()==7 and wall.inserts[1].variant==JSON.parse_string(was)[1].variant and wall.inserts[1].open==false,"Fabric and position are saved")
	app.update_view_mode()
	await process_frame
	await process_frame
	for it in wall.inserts:
		var node=find(app.edit_view.scene,it.id)
		var box:=cloth(node)
		var side:float=1. if it.side=="A" else -1.
		check(box.get_center().z*side>.1 and box.position.z*side>.1 and box.end.z*side>.1,it.asset+" hangs clear of the wall on the side that was clicked")
		check(absf(box.position.y-.018)<.004 if Curtains.tall(it.asset) else box.position.y>.6,it.asset+(" reaches the floor" if Curtains.tall(it.asset) else " stops below the sill"))
	# Raise a tall window: the curtains still come down to the floor.
	wall.inserts[0].y=.2
	app.changed()
	await process_frame
	await process_frame
	check(absf(cloth(find(app.edit_view.scene,wall.inserts[0].id)).position.y-.018)<.004,"A raised window still has full-length curtains")
	# The property panel.
	b.choose(wall.id,wall.inserts[1].id)
	var pressed:=false
	for n in app.property_box.find_children("*","Button",true,false):
		if n.text=="Open curtains":
			n.pressed.emit()
			pressed=true
			break
	check(pressed and wall.inserts[1].open,"Open curtains in the inspector")
	await process_frame
	wall.inserts[1].open=false
	app.changed()
	# On foot.
	app.open_preview()
	var view=app.preview
	view.walk(true)
	check(view.curtains.size()==7 and view.doors.is_empty(),"Curtains are not doors")
	for i in [1,2,3]:
		var set:Dictionary=view.curtains[i]
		var it:Dictionary=wall.inserts[i]
		var side:float=1. if it.side=="A" else -1.
		view.walker.position=Vector3(it.u+.3,0,1.5*side)
		view.walker.rotation=Vector3(0,0 if side>0 else PI,0)
		await physics_frame
		await physics_frame
		var before:bool=set.open
		var key:=InputEventKey.new()
		key.keycode=KEY_SPACE
		key.pressed=true
		view._input(key)
		for n in 80:await physics_frame
		check(set.open!=before and is_equal_approx(set.amount,float(set.open)),"Space draws "+it.asset)
	print("FAILURES ",failures)
	quit(1 if failures else 0)
