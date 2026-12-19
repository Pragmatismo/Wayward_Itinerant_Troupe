extends SceneTree
const Plan=preload("res://plan.gd")
var failures=0
func check(ok,message):
	if not ok:
		failures+=1
		push_error(message)
	else:print("OK ",message)

func _initialize():run.call_deferred()

func stroke(b,a,end):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=b.screen(a)
	event.pressed=true
	b._gui_input(event)
	event.position=b.screen(end)
	event.pressed=false
	b._gui_input(event)

func run():
	var ui=preload("res://planner.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	var doc=Plan.blank()
	var f=Plan.feature("Region",PackedVector2Array([Vector2.ZERO,Vector2(3,0),Vector2(3,3)]))
	f.merge({"access":"staff","preferred":"staff","transit":"guest"})
	f.name="Office"
	var lobby=Plan.feature("Region",PackedVector2Array([Vector2.ZERO,Vector2(4,0),Vector2(4,4),Vector2(0,4)]))
	lobby.name="Lobby"
	doc.features=[lobby,f]
	ui.start_doc(doc,"")
	ui.set_tool("Overlays")
	var b=ui.board
	var tool=b.overlays
	var at=Vector2(.8,.2)
	check(ui.tools_row.get_parent().get_combined_minimum_size().x<=1280,"Toolbar fits")
	check(not f.has("access") and not f.has("transit") and not f.has("preferred") and not doc.has("overlays"),"Legacy access discarded")
	check(Plan.regions_at(doc.features,at).map(func(r):return r.name)==["Office","Lobby"],"Named nested places")
	tool.mode="Region"
	stroke(b,at,at)
	check(Plan.level(b.doc,"Staff",at)==2 and Plan.level(b.doc,"Staff",Vector2(.2,.8))==0,"Triangle edge clipped")
	ui.undo()
	check(not b.doc.has("overlays"),"Undo paint")
	ui.redo()
	tool.select_layer(ui,"Keep Clear")
	tool.mode="Brush"
	tool.strength=3
	stroke(b,at,at)
	check(Plan.level(b.doc,"Keep Clear",at)==3,"Keep Clear paint")
	tool.select_layer(ui,"Crowd")
	tool.mode="Rectangle"
	tool.strength=3
	tool.negative=true
	stroke(b,Vector2(-1.5,-1.5),at)
	check(Plan.level(b.doc,"Crowd",at)==-3 and Plan.level(b.doc,"Staff",at)==2,"Signed independent layers")
	tool.mode="Brush"
	tool.strength=0
	stroke(b,at,at)
	check(Plan.level(b.doc,"Crowd",at)==0 and Plan.level(b.doc,"Crowd",Vector2(-1,-1))==-3,"Erase")
	tool.mode="Line"
	tool.negative=false
	tool.strength=1
	stroke(b,at,Vector2(3.5,.2))
	check(Plan.level(b.doc,"Crowd",Vector2(1.5,.2))==1,"Line")
	tool.custom(ui,"Romantic")
	tool.mode="Rectangle"
	stroke(b,at,Vector2(2.5,2.5))
	tool.mode="Fill"
	tool.strength=2
	stroke(b,at,at)
	check(Plan.level(b.doc,"Romantic",at)==2 and Plan.level(b.doc,"Romantic",Vector2(.5,2.5))==2,"Flood across labels")
	tool.mode="Room"
	ui.set_tool("Wall")
	var loop:=[Vector2.ZERO,Vector2(5,0),Vector2(5,2),Vector2(3,4),Vector2(0,4)]
	for i in loop.size():b.draw_wall(loop[i-1],loop[i])
	ui.set_tool("Overlays")
	tool.select_layer(ui,"Fun")
	stroke(b,at,at)
	check(Plan.level(b.doc,"Fun",Vector2(4.1,2.1))==2 and Plan.level(b.doc,"Fun",Vector2(4.9,2.8))==0,"Room trim at diagonal")
	check(b.doc.floor_tiles.is_empty() and not b.doc.has("ceilings"),"No physical surfaces changed")
	await process_frame
	ui.edit_view.angled=true
	ui.update_view_mode()
	await process_frame
	await process_frame
	check(tool.batch(tool.layer(b.doc),{}).get_surface_count()==1,"Batch painted cells")
	var path="user://layers-"+Plan.uid()+".map"
	ui.write_map(path)
	ui.start_doc(Plan.blank(),"")
	ui.load_map(path)
	DirAccess.remove_absolute(path)
	check(ui.path==path and Plan.level(b.doc,"Crowd",Vector2(-1,-1))==-3 and Plan.level(b.doc,"Romantic",at)==2,"Round trip")
	if ui.path==path:
		b.doc.overlays.Fun.floor_tiles["0,0"]="-1"
		check(not Plan.valid(b.doc),"Reject negative Fun")
	await process_frame
	ui.queue_free()
	await process_frame
	print("Region checks ",failures)
	quit(int(failures>0))
