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
	print("Floor rotation, history, fill and round trip: ",ok)
	app.queue_free()
	await process_frame
	quit(0 if ok else 1)
