extends SceneTree
const Plan=preload("res://plan.gd")
var failed:=false

func check(ok:bool,title:String):
	if not ok:
		failed=true
		push_error(title)
	else:print("OK ",title)

func _initialize():call_deferred("run")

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
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var b=app.board
	app.set_tool("Ceilings")
	var tool=b.ceilings
	var picker=app.roof_panel.get_child(0)
	picker.item_selected.emit(1)
	stroke(b,Vector2(-2.5,-1.5),Vector2(-.5,-.5))
	check(b.doc.ceilings.size()==6,"Rectangle covers negative coordinates")
	app.undo()
	check(not b.doc.has("ceilings"),"Undo entire rectangle")
	app.redo()
	picker.item_selected.emit(0)
	tool.erase=true
	stroke(b,Vector2(-.5,-.5),Vector2(-.5,-.5))
	check(b.doc.ceilings.size()==5,"Erase brush")
	tool.erase=false
	app.set_tool("Wall")
	var loop:=[Vector2.ZERO,Vector2(5,0),Vector2(5,2),Vector2(3,4),Vector2(0,4)]
	for i in loop.size():b.draw_wall(loop[i-1],loop[i])
	app.wall_tab("Doors")
	b.wall_id="Oak passage"
	b.place_insert(Vector2(2,0))
	b.doc.floor_tiles["2,0"]="ground_grass"
	app.set_tool("Ceilings")
	picker.item_selected.emit(2)
	tool.finish="Timber"
	stroke(b,Vector2(.5,.5),Vector2(.5,.5))
	check(b.doc.has("ceiling_parts") and b.doc.ceilings.has("4,2") and not b.doc.ceilings.has("4,3"),"Fill trims sloping wall")
	check(b.doc.ceilings.get("2,0")=="Timber@2650" and b.doc.floor_tiles.size()==1,"Fill across floor finishes and stop at doors")
	var before:=JSON.stringify(b.doc)
	stroke(b,Vector2(6.1,2.1),Vector2(6.1,2.1))
	check(before==JSON.stringify(b.doc),"Open area rejected")
	var path:="user://ceiling-"+Plan.uid()+".map"
	check(Plan.valid(b.doc),"Valid plan")
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	check(b.doc.has("ceiling_parts"),"Load ceiling polygons")
	await process_frame
	app.open_preview()
	var v=app.preview
	var day=v.daylight
	check(day.roof.mesh!=null and not day.roof.visible,"No ceiling in orbit")
	v.walk(true)
	check(day.roof.visible and day.sheltered(Vector3(2.5,1.6,1.5)) and not day.sheltered(Vector3(2.5,3,1.5)),"Walk under ceiling")
	check(day.sheltered(Vector3(4.2,1.6,2.2)) and not day.sheltered(Vector3(4.8,1.6,2.8)),"Diagonal coverage mask")
	check(v.env.background_mode==Environment.BG_SKY and not v.sun.shadow_enabled,"Sky and shadow-free lighting")
	app.hour_controls[1].value=0
	check(day.tint.x<.5 and day.sky.get_shader_parameter("daylight")==0. and app.hour_controls[0].value==0,"Midnight preview")
	app.hour_controls[1].value=360
	check(day.sky.get_shader_parameter("twilight")>.99,"Sunrise")
	app.hour_controls[1].value=720
	check(day.tint.x>=1. and day.sky.get_shader_parameter("daylight")==1.,"Midday")
	app.hour_controls[1].value=1080
	check(day.sky.get_shader_parameter("twilight")>.99,"Sunset")
	app.lighting_controls[1].item_selected.emit(0)
	check(not day.filter.visible and day.tint==Vector3.ONE,"Studio")
	v.walk(false)
	check(not day.roof.visible,"Return to orbit")
	app.close_preview()
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)
