extends SceneTree
const Plan=preload("res://plan.gd")
const W=Plan.WorldData
var errors:=0

func check(ok:bool,label:String):
	if not ok:
		push_error(label)
		errors+=1
	else:print("OK ",label)

func _initialize():call_deferred("run")

func drag(board,start,end):
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=board.screen(start)
	e.pressed=true
	board._gui_input(e)
	e.position=board.screen(end)
	e.pressed=false
	board._gui_input(e)

func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var b=app.board
	app.set_tool("World")
	var t=b.edges
	check(not W.active(b.doc) and not b.doc.has("world"),"Opt in")
	check(W.presets.size()>=6,"Shared presets")
	check_scenery()
	check_routes()
	t.panel.get_child(0).button_pressed=true
	await process_frame
	check(W.box(b.doc.world).size==Vector2(40,30),"New box")
	var menus=t.panel.find_children("*","OptionButton",false,false)
	var picker=menus[1]
	for i in picker.item_count:
		if picker.get_item_text(i)=="Island coast":
			picker.item_selected.emit(i)
			break
	check(b.doc.world.edges[1].landscape=="Ocean" and b.doc.world.edges[0].landscape=="Empty","Apply a north-only preset")
	var path=t.save_preset(b,"Test shore",b.doc.world.edges[1],"user://")
	check(W.presets.has("Test shore") and FileAccess.file_exists(path),"Save and reload custom preset")
	if path:DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	W.presets.erase("Test shore")
	var start:=W.box(b.doc.world).position
	drag(b,start,start-Vector2(3.4,2.1))
	check(W.box(b.doc.world).size==Vector2(43,32),"Corner snaps")
	app.undo()
	check(W.box(b.doc.world).size==Vector2(40,30),"Undo")
	app.redo()
	var r:=W.box(b.doc.world)
	var edge:=W.point(r,2,10)
	drag(b,edge,edge+Vector2(3,0))
	check(W.box(b.doc.world).size==Vector2(46,32),"East edge")
	t.placing=true
	drag(b,edge+Vector2(3,0),edge+Vector2(3,0))
	check(b.doc.world.gates.size()==1,"Gate marker")
	pick_menu(t.panel,"Double road")
	pick_menu(t.panel,"Barrier")
	pick_menu(t.panel,"Weathered")
	pick_menu(t.panel,"Solid")
	for button in t.panel.get_children():
		if button is Button and button.text=="Save gate":
			button.pressed.emit()
			break
	var g=b.doc.world.gates[0]
	check(g.kind=="Double road" and g.route=="Weathered" and g.closure=="Barrier" and g.mark=="Solid","Edit gate in panel")
	# A jetty on the coast, kept in place when the map grows.
	t.select_side(b,1)
	await process_frame
	var north:Dictionary=b.doc.world.edges[1]
	for box in t.panel.find_children("*","CheckButton",false,false):
		if box.text=="Jetty":box.button_pressed=true
	await process_frame
	check(north.get("jetty",false) and t.panel.find_children("*","HSlider",false,false).size()==1,"Jetty toggle")
	t.panel.find_children("*","HSlider",false,false)[0].value=12.
	check(north.jetty_at==12. and W.valid(b.doc.world),"Jetty slides along")
	var spot:Vector2=t.Jetty.all(b.doc)[0].foot
	check(spot==W.point(W.box(b.doc.world),1,12.),"Jetty is where it says")
	var box_:Array=b.doc.world.bounds.duplicate()
	box_[0]-=5
	check(t.Jetty.all({"world":t.resize(b.doc.world,box_)})[0].foot==spot,"Jetty stays put")
	check(W.plain(north)==W.presets["Island coast"],"Still an island coast")
	north.jetty="yes"
	check(not W.valid(b.doc.world),"Reject a jetty that makes no sense")
	north.jetty=true
	b.doc.floor_tiles["0,0"]="lawn_spring"
	b.edited.emit()
	t.commit(b,t.resize(b.doc.world,[-23,-17,-1,15]))
	check(W.box(b.doc.world).has_point(Vector2.ZERO),"Protect existing work")
	b.doc.heights={"1,1":.6}
	b.doc.world.edges=[W.presets["Island coast"],W.presets["Mountain pass"],W.presets["Tropical forest"],W.presets["Wildlife reserve"]].duplicate(true)
	b.edited.emit()
	var roundtrip=JSON.parse_string(JSON.stringify(b.doc))
	check(Plan.valid(roundtrip),"World round trip")
	var brief=app.Brief.make(roundtrip,"World test")
	check(brief.contains("Gate 1 · East") and brief.contains("West · Ocean"),"Export perimeter and gate")
	var map_path="user://"+Plan.uid()+".map"
	app.write_map(map_path)
	app.load_map(map_path)
	check(app.path==map_path and b.doc.world.gates[0].name=="Gate 1","Load saved gate")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(map_path))
	app.start_doc(roundtrip,"")
	await process_frame
	app.open_preview()
	await process_frame
	var v=app.preview
	check(v.has_node("BoundaryWest") and v.has_node("BoundaryEast"),"Preview scenery")
	check(v.terrain.water_surfaces.size()==1,"Coastal water")
	for id in W.GROUND.values():check(app.Cat.tile_texture(id)!=null,id)
	check(v.world_box==W.box(b.doc.world),"Terrain extent")
	v.walk(true)
	await physics_frame
	app.close_preview()
	t.enable(b,false)
	await process_frame
	check(not W.active(b.doc) and b.doc.world.gates.size()==1,"Disable without losing gates")
	t.enable(b,true)
	b.doc.world.edges[0]=W.presets["Country pasture"].duplicate()
	b.edited.emit()
	await process_frame
	check(app.edit_view.scene.world_box.has_area(),"Rendered editor")
	var malformed=b.doc.duplicate(true)
	malformed.world.bounds[0]=malformed.world.bounds[2]
	check(not Plan.valid(malformed),"Reject collapsed bounds")
	var hotel:=ProjectSettings.globalize_path("res://").path_join("../../minigames/Sunward/maps/Hotel_Sunward.map").simplify_path()
	if FileAccess.file_exists(hotel):
		app.load_map(hotel)
		var original=JSON.parse_string(FileAccess.get_file_as_string(hotel))
		check(app.path==hotel and b.doc.get("world",{})==original.get("world",{}),"Existing hotel unchanged")
		t.enable(b,true)
		app.write_map(map_path)
		var saved_hotel=JSON.parse_string(FileAccess.get_file_as_string(map_path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(map_path))
		check(W.active(b.doc) and W.box(b.doc.world).encloses(Plan.content_bounds(b.doc)) and Plan.valid(saved_hotel) and saved_hotel.get("photos",{})==b.photos.images,"Fit current hotel with photos")
		await process_frame
	app.queue_free()
	await process_frame
	quit(int(errors>0))

# Test actual transformed vertices. Collision planes alone cannot detect
# an edge that faces inward because the collider is symmetric.
func check_scenery():
	var w:={"enabled":true,"bounds":[-25,-38,100,71],"ground":"Sand","edges":[],"gates":[]}
	var box:=W.box(w)
	for preset in ["Island coast","Mountain pass","Tropical forest","Swimming beach"]:
		var view=preload("res://preview.gd").new()
		root.add_child(view)
		var doc:=Plan.blank()
		doc.world=w
		w.edges.clear()
		for i in 4:w.edges.append(W.presets[preset].duplicate())
		view.build(doc,Vector2.ZERO,30.)
		for i in 4:
			var side=view.get_node("Boundary"+W.SIDES[i])
			var nearest:=INF
			var farthest:=-INF
			for child in side.get_children():
				if not child is MeshInstance3D:continue
				for vertex in child.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					var p:Vector3=child.global_transform*vertex
					var distance:float=(Vector2(p.x,p.z)[i%2]-w.bounds[i])*(-1 if i<2 else 1)
					nearest=minf(nearest,distance)
					farthest=maxf(farthest,distance)
			check(nearest>=-.001 and farthest>=299.,preset+" outside "+W.SIDES[i])
			var offset:=13.
			var local_x:=W.length(box,i)-offset if i in [0,3] else offset
			var gate:Vector3=side.global_transform*Vector3(local_x,0,0)
			check(Vector2(gate.x,gate.z).distance_to(W.point(box,i,offset))<.001,"Gate alignment "+W.SIDES[i])
		view.free()

func pick_menu(panel,text:String):
	var menus=panel.find_children("*","OptionButton",false,false)
	menus.reverse()
	for menu in menus:
		for i in menu.item_count:
			if menu.get_item_text(i)==text:
				menu.item_selected.emit(i)
				return
	check(false,"Missing menu item "+text)

func check_routes():
	var doc:=Plan.blank()
	var w:={"enabled":true,"bounds":[-23,-17,23,15],"ground":"Soil","edges":[],"gates":[]}
	doc.world=w
	for i in 4:
		w.edges.append(W.presets["Mountain pass"].duplicate())
		w.gates.append({"edge":i,"offset":8.5,"kind":["Foot","Small road","Double road","Double road"][i],
			"route":["Brick","Weathered","Asphalt","Weathered"][i],"closure":["Gate","Barrier","Open","Gate"][i],
			"name":W.SIDES[i],"target_map":"","target_point":""})
	var canvas=preload("res://canvas.gd").new()
	canvas.doc=doc
	canvas.zoom=25.
	canvas.taxi_begin()
	var entry=Plan.road_gates(doc)["South"]
	for q in [entry,Vector2(-10,0),Vector2(6,0),entry,Vector2(0,0)]:canvas.taxi_click(q)
	var saved=JSON.parse_string(JSON.stringify(doc))
	check(Plan.taxi_points(saved).size()==5 and int(saved.taxi.stop)==2,"Taxi loop and projected stop")
	canvas.taxi_begin()
	canvas.cancel()
	check(doc.has("taxi"),"Cancel preserves taxi route")
	canvas.taxi_begin(true)
	check(not doc.has("taxi"),"Remove route")
	canvas.edges.panel.free()
	canvas.overlays.panel.free()
	canvas.free()
	check(Plan.valid(JSON.parse_string(JSON.stringify(doc))),"Entrance settings round trip")
	var view=preload("res://preview.gd").new()
	root.add_child(view)
	view.build(doc,Vector2.ZERO,30.)
	for i in 4:
		var gate:Dictionary=w.gates[i]
		var center:=W.point(W.box(w),i,gate.offset)
		var width:=0.
		for node in view.get_node("Boundary"+W.SIDES[i]).get_children():
			if not node is MeshInstance3D or not node.mesh is PlaneMesh:continue
			var from:Vector3=node.global_transform*Vector3(0,0,150)
			var to:Vector3=node.global_transform*Vector3(0,0,-150)
			var axis:=1-i%2
			var size:float=node.mesh.size.x
			width+=size
			check(absf(from[i%2*2]-center[i%2])<.001 and absf(from[axis*2]-center[axis])+size*.5<=W.half(gate)+.001,"Meets opening "+gate.name)
			check((to[i%2*2]-from[i%2*2])*(-1 if i<2 else 1)>299. and node.mesh.material.albedo_texture!=null,"Textured outward route "+gate.name)
		check(width==W.width(gate),"Full width "+gate.name)
	view.free()
	var extra:Dictionary=w.gates[2].duplicate()
	extra.offset=14.5
	extra.name="Overlap"
	w.gates.append(extra)
	check(not W.valid(w),"Reject overlapping roads")
	extra.offset=15.5
	check(W.valid(w),"Allow adjacent roads")
	extra.offset=2.5
	check(not W.valid(w),"Reject road beyond corner")
