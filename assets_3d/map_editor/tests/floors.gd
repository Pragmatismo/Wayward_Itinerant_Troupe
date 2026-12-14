extends SceneTree
const Plan=preload("res://plan.gd")

func _initialize():call_deferred("run")

func paint(board,mode:String,x:float):
	board.brush=mode
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=board.screen(Vector2(x,1.5))
	event.pressed=true
	board._gui_input(event)
	event.pressed=false
	board._gui_input(event)

func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.set_tool("Floor")
	var b=app.board
	b.floor_id="carpet_pine"
	paint(b,"Brush",-1.5)
	var ok:bool=Plan.valid(b.doc) and not b.doc.has("floor_turns")
	var event:=InputEventKey.new()
	event.keycode=KEY_R
	event.pressed=true
	app._input(event)
	paint(b,"Line",-.5)
	paint(b,"Rotate",-.5)
	ok=ok and b.doc.floor_turns["-1,1"]==2
	app.undo()
	ok=ok and b.doc.floor_turns["-1,1"]==1
	app.redo()
	ok=ok and b.doc.floor_turns["-1,1"]==2
	paint(b,"Fill",-1.5)
	ok=ok and b.doc.floor_turns=={"-1,1":1,"-2,1":1}
	var path:="user://rotation-"+Plan.uid()+".map"
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	ok=ok and int(b.doc.floor_turns["-2,1"])==1 and b.doc.floor_tiles["-2,1"]=="carpet_pine"
	app.open_preview()
	await process_frame
	app.close_preview()
	app.set_tool("Floor")
	b.floor_id="erase"
	paint(b,"Fill",-.5)
	ok=ok and not b.doc.has("floor_turns") and b.doc.floor_tiles.is_empty()
	app.start_doc(Plan.blank(),"")
	app.set_tool("Wall")
	b.wall_id="Full"
	b.draw_wall(Vector2.ZERO,Vector2(3,3))
	app.set_tool("Floor")
	app.trim_button.button_pressed=true
	b.floor_id="lawn_spring"
	b.floor_turns=0
	paint(b,"Brush",1.25)
	b.floor_id="carpet_pine"
	b.floor_turns=1
	paint(b,"Line",1.75)
	ok=ok and halves(b.doc,"carpet_pine","lawn_spring")
	paint(b,"Rotate",1.75)
	ok=ok and b.doc.floor_parts["1,1"][0].turn+b.doc.floor_parts["1,1"][1].turn==2
	b.floor_id="erase"
	paint(b,"Brush",1.25)
	ok=ok and halves(b.doc,"carpet_pine","")
	app.undo()
	ok=ok and halves(b.doc,"carpet_pine","lawn_spring")
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	ok=ok and halves(b.doc,"carpet_pine","lawn_spring")
	var builder:=preload("res://floor_mesh.gd").new()
	for piece in b.doc.get("floor_parts",{}).get("1,1",[]):builder.append(Vector2i.ONE,piece)
	var mesh:=builder.build()
	ok=ok and mesh.get_surface_count()==4
	for i in mesh.get_surface_count():
		var arrays:=mesh.surface_get_arrays(i)
		var carpet:bool=mesh.surface_get_material(i)==app.Cat.mesh("carpet_pine").surface_get_material(0) or mesh.surface_get_material(i)==app.Cat.mesh("carpet_pine").surface_get_material(1)
		for v in arrays[Mesh.ARRAY_VERTEX]:
			ok=ok and (v.x>=v.z-.0001 if carpet else v.x<=v.z+.0001)
	app.set_tool("Floor")
	app.trim_button.button_pressed=false
	b.floor_id="ground_cement"
	paint(b,"Brush",1.25)
	ok=ok and not b.doc.has("floor_parts")
	app.start_doc(Plan.blank(),"")
	app.set_tool("Wall")
	b.draw_wall(Vector2.ZERO,Vector2(3,3))
	b.draw_wall(Vector2.ZERO,Vector2(3,0))
	b.draw_wall(Vector2(3,0),Vector2(3,3))
	app.set_tool("Floor")
	app.trim_button.button_pressed=true
	paint(b,"Fill",2.5)
	ok=ok and b.doc.floor_tiles.size()==6 and b.doc.get("floor_parts",{}).size()==3
	print("Floor rotation, history, wall trims, fill and round trip: ",ok)
	app.queue_free()
	await process_frame
	quit(0 if ok else 1)

func halves(doc:Dictionary,right:String,left:String)->bool:
	var pieces:Array=doc.get("floor_parts",{}).get("1,1",[])
	if pieces.size()!=2:return false
	for piece in pieces:
		var poly:=Plan.points(piece)
		if not is_equal_approx(Plan.area(poly),.5):return false
		var center:=preload("res://floor_cut.gd").centre(poly)
		if piece.id!=(right if center.x>center.y else left):return false
	return true
