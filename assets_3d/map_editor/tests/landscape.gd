extends SceneTree
const Plan=preload("res://plan.gd")
const W=Plan.Walls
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
	app.set_tool("Landscaping")
	var picker=app.land_panel.get_child(0)
	picker.item_selected.emit(3)
	b.land.width=3
	b.land.value=1
	stroke(b,Vector2(-6,0),Vector2(-2,0))
	check(is_equal_approx(b.land.Terrain.height(b.doc.heights,Vector2(-4,0)),.5),"Shared ramp vertices")
	app.undo()
	check(not b.doc.has("heights"),"Undo a whole stroke")
	app.redo()
	for x in range(-6,8):
		for y in range(-1,6):
			b.doc.floor_tiles[Plan.cell_key(Vector2i(x,y))]="patio_sandstone"
	picker.item_selected.emit(5)
	for p in [Vector2.ZERO,Vector2(6,0),Vector2(6,3),Vector2(4,3),Vector2(3,5),Vector2(0,5),Vector2.ZERO]:
		stroke(b,p,p)
	check(b.doc.features.size()==1 and b.item().kind=="Pool","Closed concave pool")
	picker.item_selected.emit(6)
	stroke(b,Vector2(1,1),Vector2(3,1))
	check(b.item().flow[0]>.4,"Flow arrow")
	var path:="user://land-"+Plan.uid()+".map"
	app.set_tool("Floor")
	for id in ["dance_colour","dance_check","dance_parquet"]:
		b.floor_id=id
		app.update_floor_button()
		app.stamp_button.button_pressed=true
		b.place_stamp(Vector2(14,12))
		check(b.doc.floor_tiles.get("11,9")==id and b.doc.floor_tiles.get("16,14")==id,id+" stamp")
	app.set_tool("Wall")
	b.draw_wall(Vector2(11,8),Vector2(17,8))
	var wall=b.item()
	app.set_tool("Object library")
	app.browser.choose(["dance_wall_speaker","Grille"])
	b.place_insert(Vector2(12,8.03))
	app.browser.choose(["dance_lights","Default"],"On")
	b.place_insert(Vector2(14,8.03))
	check(wall.inserts.size()==2,"Wall speaker and light bar")
	app.browser.choose(["dance_speaker","Exposed cones"])
	b.add_feature("Object",[Vector2(-4,0)])
	check(is_equal_approx(b.item().elevation,.5),"Speaker rests on the ramp")
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	check(b.doc.features.size()==3 and b.doc.has("heights"),"Terrain and water round trip")
	app.open_preview()
	var view=app.preview
	view.daylight.set_time(0.,"Time of day")
	check(view.daylight.water.size()==1 and view.daylight.water[0].get_shader_parameter("outdoor_tint")==view.daylight.tint,"Pool follows outdoor clock")
	view.daylight.set_weather(3)
	check(view.daylight.water[0].get_shader_parameter("rain")==1.,"Pool rain ripples")
	view.daylight.set_weather(5)
	view.daylight.tick_weather(view.daylight.next_flash+.1)
	check(view.daylight.water[0].get_shader_parameter("outdoor_tint").x>view.daylight.tint.x,"Lightning updates exposed water")
	view.daylight.set_weather(0)
	check(view.daylight.water[0].get_shader_parameter("rain")==0.,"Clear water restored")
	check(view.daylight.water[0].get_shader_parameter("roofs")==view.daylight.shade.get_shader_parameter("roofs"),"Water shares the shelter mask")
	await physics_frame
	for sample in [Vector3(-4,.5,0),Vector3(1,-1.6,1),Vector3(5,0,4),Vector3(2,0,-1)]:
		var q:=PhysicsRayQueryParameters3D.create(sample+Vector3.UP*3,sample-Vector3.UP*3,2)
		var result:Dictionary=view.get_world_3d().direct_space_state.intersect_ray(q)
		check(not result.is_empty() and absf(result.position.y-sample.y)<.01,"Collision at "+str(sample))
	view.walk(true)
	view.walker.position=Vector3(2,.05,2)
	for i in 90:await physics_frame
	check(view.walker.position.x>2.2 and absf(view.walker.position.y+1.42)<.05,"Float and drift")
	view.walker.position=Vector3(2,-1.42,.31)
	view.walker.rotation=Vector3.ZERO
	view.use_requested=true
	await physics_frame
	await physics_frame
	check(view.walker.position.y>0,"Space clears coping from inside")
	app.close_preview()
	b.doc.features[0].rim=1.1
	b.doc.features[0].filled=false
	app.open_preview()
	view=app.preview
	view.walk(true)
	view.walker.position=Vector3(2,0,5.31)
	view.use_requested=true
	await physics_frame
	await physics_frame
	check(view.walker.position.y>1.1,"Space clears a raised edge from outside")
	check(Plan.valid(b.doc),"Raised empty pool")
	app.close_preview()
	app.start_doc(Plan.blank(),"")
	app.set_tool("Landscaping")
	picker.item_selected.emit(7)
	b.land.width=3
	b.land.dig_depth=1.5
	stroke(b,Vector2(-1.5,.5),Vector2(1.5,.5))
	var terrain=b.land.Terrain.new(b.doc)
	check(terrain.zone(Vector2.ZERO)==2 and terrain.zone(Vector2(.5,3.9))==1,"Swim to wade on bank")
	check(terrain.zone(Vector2(.5,4.9))==0,"Walk at wet edge")
	check(terrain.band(.099)==0 and terrain.band(.1)==1 and terrain.band(.75)==1 and terrain.band(.751)==2,"Depth boundaries")
	app.undo()
	check(not b.doc.has("natural_water") and not b.doc.has("heights"),"Dig undo restores ground and water")
	app.redo()
	var old=b.doc.heights.duplicate()
	picker.item_selected.emit(9)
	stroke(b,Vector2(.5,.5),Vector2(.5,.5))
	check(b.doc.heights==old and not b.doc.natural_water.has("0,0"),"Drain only")
	picker.item_selected.emit(8)
	stroke(b,Vector2(.5,.5),Vector2(.5,.5))
	check(b.doc.heights==old and b.doc.natural_water.has("0,0"),"Refill existing bed")
	for id in ["beach_golden","beach_wet","beach_ripple","beach_shingle"]:
		check(app.Cat.kit_texture(id)!=null,id)
		b.doc.floor_tiles["0,3"]=id
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	check(Plan.valid(b.doc) and b.doc.natural_water.has("-1,0"),"Shoreline round trip")
	app.open_preview()
	view=app.preview
	check(view.terrain.water_material!=null,"Combined natural water surface")
	view.daylight.set_weather(2)
	check(is_equal_approx(view.terrain.water_material.get_shader_parameter("rain"),.65),"Shore rain ripples")
	view.walk(true)
	view.walker.position=Vector3.ZERO
	for i in 90:await physics_frame
	check(absf(view.walker.position.y+1.22)<.08,"Walk preview floats")
	app.close_preview()
	app.start_doc(Plan.blank(),"")
	app.set_tool("Landscaping")
	picker.item_selected.emit(0)
	b.land.width=9
	b.land.value=2.
	stroke(b,Vector2.ZERO,Vector2.ZERO)
	picker.item_selected.emit(7)
	b.land.width=1
	b.land.dig_depth=.4
	stroke(b,Vector2(.5,.5),Vector2(.5,.5))
	check(b.doc.natural_water["0,0"]==2. and is_equal_approx(b.doc.heights["0,0"],1.6),"Sample raised shore")
	stroke(b,Vector2(.5,.5),Vector2(1.5,.5))
	check(b.doc.natural_water["1,0"]==2.,"Continue pond at same level")
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)

func stroke(b,a:Vector2,end:Vector2):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=b.screen(a)
	event.pressed=true
	b._gui_input(event)
	event.position=b.screen(end)
	event.pressed=false
	b._gui_input(event)
