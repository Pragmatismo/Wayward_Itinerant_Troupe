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
	var hotel:=ProjectSettings.globalize_path("res://").path_join("../../minigames/Sunward/Hotel_Sunward.map").simplify_path()
	if FileAccess.file_exists(hotel):
		app.load_map(hotel)
		check(app.path==hotel and not W.active(b.doc),"Existing hotel unchanged")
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
	for preset in ["Island coast","Mountain pass","Tropical forest"]:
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
