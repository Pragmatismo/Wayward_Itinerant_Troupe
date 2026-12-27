extends SceneTree
## Everything the library offers for a wall has to go on one, both ways round, and come back from a saved map.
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
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var b=app.board
	var titles:=[]
	b.step=.5
	app.set_tool("Object library")
	var row:=0.
	for id in app.Cat.entries:
		var spec:Dictionary=app.Cat.entries[id]
		if spec.placement!="wall":continue
		if not Walls.ITEMS.has(spec.title) or not spec.title in Walls.GROUPS["Wall items"]:
			check(false,spec.title+" is missing from wall_kit/catalog.gd")
			continue
		for variant in spec.get("variants",{"Default":{}}):
			row+=3
			var wall:=Plan.feature("Wall",[Vector2(0,row),Vector2(8,row)])
			wall.height=3.2
			b.doc.features.append(wall)
			for side in [-1,1]:
				app.browser.choose([id,variant])
				check(b.tool=="Wall" and b.wall_id==spec.title,"%s · %s is on the brush"%[spec.title,variant])
				b.place_insert(Vector2(4+2*side,row+.01*side))
			check(wall.inserts.size()==2 and wall.inserts[0].side!=wall.inserts[1].side,"%s · %s goes on both faces"%[spec.title,variant])
			titles.append(spec.title)
			if not spec.has("variants") or wall.inserts.is_empty():continue
			var box:AABB=app.Cat.mesh(Walls.fitting_appearance(wall.inserts[0])).get_aabb()
			var size:Array=Walls.dimensions(wall.inserts[0])
			check(box.position.z>-.03,"%s · %s sits on the wall, not in it"%[spec.title,variant])
			check(box.size.x<=size[1]+.03 and box.size.y<=size[2]+.03,"%s · %s fits its outline"%[spec.title,variant])
	for id in ["glove_dispenser","xray_viewer","back_bar"]:check(app.Cat.entries[id].title in titles,app.Cat.entries[id].title+" can be placed")
	var path:="user://wall-items-"+Plan.uid()+".map"
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	check(b.doc.features.size()==titles.size(),"All of it saves and reloads")
	app.open_preview()
	await process_frame
	check(is_instance_valid(app.preview),"and shows in 3D view")
	print("FAILURES ",failures)
	quit(1 if failures else 0)
