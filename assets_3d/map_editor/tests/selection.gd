extends SceneTree
## Selecting several things, the tick boxes, copy and paste, and redrawing only what changed.
const Plan=preload("res://plan.gd")
const Walls=Plan.Walls
var failures:=0
var app
var b
var view
func check(ok,message):
	if ok:print("OK ",message)
	else:
		failures+=1
		push_error(message)
func _initialize():run.call_deferred()
func settle():for i in 3:await process_frame

func press(at:Vector2,down:bool,button:=MOUSE_BUTTON_LEFT,shift:=false):
	var e:=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=down
	e.position=at
	e.shift_pressed=shift
	(view if view.visible else b)._gui_input(e)
func motion(at:Vector2,held:=true):
	var e:=InputEventMouseMotion.new()
	e.position=at
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
	(view if view.visible else b)._gui_input(e)
func at(p:Vector2,h:=0.)->Vector2:
	return view.project(p,h) if view.visible else b.screen(p)
func drag(from:Vector2,to:Vector2,shift:=false):
	press(from,true,MOUSE_BUTTON_LEFT,shift)
	motion(from.lerp(to,.5))
	motion(to)
	press(to,false,MOUSE_BUTTON_LEFT,shift)
func thing(model,p,up:=0.):
	var f=Plan.feature("Object",[p])
	b.bind_model(f,model)
	f.points=Plan.point_array([p])
	f.elevation=up
	b.doc.features.append(f)
	return f
func wall(p,q):
	var f=Plan.feature("Wall",[p,q])
	f.height=2.8
	b.doc.features.append(f)
	return f
func find(id):
	for f in b.doc.features:if f.id==id:return f
	return {}
func where(id)->Vector2:return Plan.points(find(id))[0]

# What is on screen, feature by feature, without the order it was added in.
func picture()->Array:
	var out:=[]
	for parent in [view.scene,view.scene.boundaries]:
		for n in parent.get_children():
			if n is MeshInstance3D and n.mesh:
				var box:AABB=n.transform*n.get_aabb()
				out.append(str(box.position.snapped(Vector3.ONE*.001),box.size.snapped(Vector3.ONE*.001),n.mesh.get_surface_count()))
			elif n is Node3D and not n is StaticBody3D:out.append(str(n.get_class(),n.transform.origin.snapped(Vector3.ONE*.001),n.get_child_count()))
	out.sort()
	return out
func same_as_new(what):
	await settle()
	var quick:=picture()
	view.forget()
	view.invalidate()
	await settle()
	var full:=picture()
	if quick!=full:
		print("ONLY QUICK ",quick.filter(func(v):return quick.count(v)!=full.count(v)))
		print("ONLY FULL  ",full.filter(func(v):return quick.count(v)!=full.count(v)))
	check(quick==full,"Redrawing only what changed matches a full redraw · "+what)

func run():
	root.size=Vector2i(1400,900)
	app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await settle()
	b=app.board
	view=app.edit_view
	var doc:=Plan.blank()
	for x in range(-2,14):for z in range(-2,10):doc.floor_tiles["%d,%d"%[x,z]]="staff_carpet_weave"
	app.start_doc(doc,"")
	var walls:=[wall(Vector2.ZERO,Vector2(4,0)),wall(Vector2(4,0),Vector2(4,4)),wall(Vector2(4,4),Vector2(0,4)),wall(Vector2(0,4),Vector2.ZERO)]
	var branch=wall(Vector2(4,2),Vector2(9,2))
	var door:=Plan.uid()
	walls[0].inserts.append({"id":door,"asset":Walls.GROUPS.Doors[0],"u":2.,"y":0.,"side":"A","flip":false,"open":false})
	var table=thing("bar_table",Vector2(1,1))
	var chair=thing("bar_table",Vector2(3,3))
	b.Cat.set_rotation(chair,40)
	var cup=thing("towel_trolley",Vector2(1,1))
	cup.width=.2;cup.depth=.2;cup.elevation=table.height
	var region=Plan.feature("Region",[Vector2(-.5,-.5),Vector2(4.5,-.5),Vector2(4.5,4.5),Vector2(-.5,4.5)])
	region.name="Room 1"
	b.doc.features.append(region)
	app.changed()
	app.set_tool("Select")
	b.step=1.
	for angled in [false,true]:
		view.angled=angled
		app.update_view_mode()
		b.centre=Vector2(5,4)
		b.zoom=45.
		view.update_camera()
		await settle()
		var word:="3D edit" if angled else "top down"
		var from:=at(Vector2(6,7)) if angled else at(Vector2(-1.5,-1.5))
		var rect:=Rect2(at(Vector2(-1.,-1.)),Vector2.ZERO)
		for p in [Vector2(-1,-1),Vector2(4.8,-1),Vector2(4.8,4.8),Vector2(-1,4.8)]:rect=rect.expand(at(p))
		b.choose("")
		drag(rect.position,rect.end)
		check([table,chair,cup].all(func(f):return b.group.members.has(f.id)),"Box picks up the objects · "+word)
		check(walls.all(func(f):return b.group.members.has(f.id)) and b.group.members.has(region.id),"Box picks up walls and the region · "+word)
		if not angled:check(not b.group.members.has(branch.id),"A wall only half inside stays out")
		# Unticked kinds are left alone.
		for kind in ["Wall","Fitting","Region"]:
			b.group.allowed[kind]=false
			b.group.drop_unticked()
		check(b.group.members.size()==3,"Unticking lets go of walls and regions · "+word)
		b.choose("")
		drag(rect.position,rect.end)
		check(b.group.members.size()==3,"Box ignores what is not ticked · "+word)
		b.choose("")
		press(at(Vector2(.6,4)),true)
		press(at(Vector2(.6,4)),false)
		check(b.active=="","Clicking an unticked wall does nothing · "+word)
		drag(at(Vector2(.6,4)),at(Vector2(.6,6)))
		check(find(walls[2].id).points==[[4.,4.],[0.,4.]],"An unticked wall cannot be dragged · "+word)
		for kind in ["Wall","Fitting","Region"]:b.group.allowed[kind]=true
		# Move together, and take it back in one go.
		b.group.choose([table.id,chair.id,cup.id])
		var before:=JSON.stringify(JSON.parse_string(JSON.stringify(b.doc)))
		var steps:int=app.previous.size()
		var grip:=at(Vector2(3,3),chair.height*.5) if angled else at(Vector2(3,3))
		drag(grip,grip+at(Vector2(2,5))-at(Vector2(0,0)))
		check(where(table.id).is_equal_approx(Vector2(3,6)) and where(chair.id).is_equal_approx(Vector2(5,8)),"Dragging one moves them all · "+word+str(where(table.id)))
		check(is_equal_approx(find(cup.id).elevation,cup.elevation) and is_equal_approx(find(chair.id).rotation,40.),"Height and rotation are kept · "+word)
		check(app.previous.size()==steps+1,"One undo step · "+word)
		await same_as_new("group move")
		app.undo()
		check(JSON.stringify(b.doc)==before and b.group.members.size()==3,"Undo puts them all back, still selected · "+word)
		await same_as_new("undo")
		# Copy, look, cancel, then place.
		b.group.choose([table.id,chair.id,cup.id,walls[0].id,walls[1].id,walls[2].id,walls[3].id,region.id])
		b.group.copy()
		var count:int=b.doc.features.size()
		app.start_paste()
		motion(at(Vector2(7,6)),false)
		check(b.group.carrying() and b.group.placed and b.doc.features.size()==count,"The ghost follows without changing the map · "+word)
		press(at(Vector2(7,6)),true,MOUSE_BUTTON_RIGHT)
		press(at(Vector2(7,6)),false,MOUSE_BUTTON_RIGHT)
		check(not b.group.carrying() and b.doc.features.size()==count,"Right-click cancels the paste · "+word)
		app.start_paste()
		motion(at(Vector2(2,10)),false)
		press(at(Vector2(2,10)),true)
		press(at(Vector2(2,10)),false)
		check(b.doc.features.size()==count+8 and not b.group.carrying(),"Left-click places the copy once · "+word)
		var copies:Array=b.group.features()
		check(copies.size()==8 and copies.all(func(f):return f.id not in [table.id,chair.id,region.id]),"The copies are new things, and selected · "+word)
		var pair:Array=copies.filter(func(f):return f.get("model","")=="bar_table")
		check(pair.size()==2 and (Plan.points(pair[1])[0]-Plan.points(pair[0])[0]).is_equal_approx(Vector2(2,2)) and is_equal_approx(pair[1].rotation,40.),"Spacing and rotation are kept · "+word)
		var copied_wall:Array=copies.filter(func(f):return f.kind=="Wall" and f.inserts)
		check(copied_wall.size()==1 and copied_wall[0].inserts[0].id!=door,"Doors come along · "+word)
		check(copies.any(func(f):return f.name=="Room 2"),"A copied region gets the next number · "+word)
		await same_as_new("paste")
		app.undo()
		check(b.doc.features.size()==count,"Undo removes the whole copy · "+word)
		# Next door, sharing a wall.
		app.start_paste()
		b.group.grab=Vector2.ZERO
		b.group.drop(Vector2(0,4))
		check(b.group.members.size()==7,"A wall already there is shared · "+word+str(b.group.members.size()))
		app.undo()
		# Shift adds and removes.
		b.choose(table.id)
		press(at(Vector2(3,3),chair.height*.9 if angled else 0.),true,MOUSE_BUTTON_LEFT,true)
		press(at(Vector2(3,3),chair.height*.9 if angled else 0.),false,MOUSE_BUTTON_LEFT,true)
		check(b.group.members.size()==2 and b.group.members.has(chair.id),"Shift-click adds · "+word)
	# A joined wall that is not selected keeps its end on the group.
	b.group.choose(walls.map(func(f):return f.id))
	b.group.begin_drag(Vector2.ZERO)
	b.group.drop(Vector2(0,1))
	check(Plan.points(find(branch.id))[0].is_equal_approx(Vector2(4,3)) and Plan.points(find(branch.id))[1].is_equal_approx(Vector2(9,2)),"A joined wall stretches to follow")
	await same_as_new("walls")
	app.undo()
	await same_as_new("walls undone")
	# M and Delete.
	b.group.choose([table.id,chair.id])
	app.start_move()
	check(b.group.mode=="Move","M picks up a group")
	app.cancel_action()
	check(b.group.mode=="" and where(table.id)==Vector2(1,1),"and right-click puts it down again")
	b.group.choose([table.id,chair.id])
	app.remove_selected()
	check(find(table.id).is_empty() and find(chair.id).is_empty(),"Delete removes the group")
	await same_as_new("delete")
	# A finish, a wall opening, the ground and the sky each redraw what they should.
	find(walls[1].id).faces.A.base=Walls.STYLES.keys()[3]
	app.changed()
	await same_as_new("wall finish")
	b.doc.heights={"8,8":1.,"8,9":1.,"9,8":1.}
	app.changed()
	await same_as_new("ground")
	var ground=view.scene
	b.choose(cup.id)
	await settle()
	check(view.scene==ground,"Selecting leaves the picture alone")
	print("FAILURES ",failures)
	quit(1 if failures else 0)
