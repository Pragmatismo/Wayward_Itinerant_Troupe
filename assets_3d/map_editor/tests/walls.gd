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
	app.set_tool("Wall")
	b.draw_wall(Vector2.ZERO,Vector2(16,0))
	var wall:Dictionary=b.doc.features[0]
	for segment in [[Vector2.ZERO,Vector2(0,3),"Full"],[Vector2(12,0),Vector2(12,3),"Half"],[Vector2(14,-2),Vector2(14,3),"Low"]]:
		b.wall_id=segment[2]
		b.draw_wall(segment[0],segment[1])
	check(W.joints(wall,b.doc.features).size()==3,"Corner, T and cross connections")
	app.wall_tab("Finishes")
	b.wall_id="Trellis wallpaper"
	b.whole_wall=true
	b.repaint_at(Vector2(7,.07))
	b.wall_id="Running-bond brick"
	b.whole_wall=false
	b.repaint_at(Vector2(6.1,-.07))
	check(W.finish(wall,"A",7)=="Trellis wallpaper" and W.finish(wall,"B",6.6)=="Running-bond brick" and W.finish(wall,"B",7)=="Unfinished","Independent finish and one metre brush")
	# Trimmed paint stops at the walls that join this face, and nowhere else.
	var plain:=Plan.feature("Wall",[Vector2(0,40),Vector2(10,40)])
	var near:=Plan.feature("Wall",[Vector2(3.4,40),Vector2(3.4,43)])
	var far:=Plan.feature("Wall",[Vector2(6.3,40),Vector2(6.3,37)])
	b.doc.features.append_array([plain,near,far])
	b.wall_id="Trellis wallpaper"
	b.repaint_at(Vector2(3.1,40.07))
	check(W.finish(plain,"A",3.9)=="Trellis wallpaper" and not plain.faces.A.has("parts"),"Untrimmed paint still fills the metre")
	app.trim_paint.button_pressed=true
	b.wall_id="Running-bond brick"
	b.paint_runs.clear()
	for u in [2.5,3.1,3.6,4.5]:b.repaint_at(Vector2(u,40.07))
	check(W.finish(plain,"A",2.2)=="Running-bond brick" and W.finish(plain,"A",3.39)=="Running-bond brick" and W.finish(plain,"A",3.41)=="Trellis wallpaper" and W.finish(plain,"A",4.5)=="Unfinished","Stroke stops at the joining wall")
	b.whole_wall=true
	b.paint_runs.clear()
	b.repaint_at(Vector2(8,40.07))
	check(W.finish(plain,"A",3.41)=="Running-bond brick" and W.finish(plain,"A",9.9)=="Running-bond brick" and W.finish(plain,"A",1)=="Unfinished","Whole stretch in one room, past a wall on the far side")
	check(not plain.faces.A.has("parts"),"Matching halves become one metre again")
	b.paint_runs.clear()
	b.repaint_at(Vector2(8,39.93))
	check(W.finish(plain,"B",6.31)=="Running-bond brick" and W.finish(plain,"B",6.29)=="Unfinished","The other face has its own cuts")
	var again=JSON.parse_string(JSON.stringify(b.doc))
	check(Plan.valid(again) and W.finish(again.features.filter(func(f):return f.id==plain.id)[0],"B",6.29)=="Unfinished","Cut paint saves and reloads")
	check(preload("res://brief.gd").make(b.doc,"cut test").contains("6.30 to 7.00 m"),"Export lists the cut")
	app.trim_paint.button_pressed=false
	b.repaint_at(Vector2(8,39.93))
	check(not plain.faces.B.has("parts") and W.finish(plain,"B",1)=="Running-bond brick","Whole wall clears the cuts")
	b.whole_wall=false
	b.doc.features=b.doc.features.filter(func(f):return f.id not in [plain.id,near.id,far.id])
	b.step=0 # Exercise exact fitting offsets on both wall faces.
	var x:=1.4
	for mode in ["Doors","Windows","Wall items"]:
		app.wall_tab(mode)
		for id in W.GROUPS[mode].slice(0,2):
			b.wall_id=id
			b.place_insert(Vector2(x,.03))
			x+=1.65
	check(wall.inserts.size()==6,"Six hosted fittings")
	check(b.wall_node(Vector2(11.91,.04),Vector2(12,0)).y==0,"Snap to host centreline")
	var before_count:int=b.doc.features.size()
	b.wall_id="Full"
	b.draw_wall(Vector2(1.4,0),Vector2(1.4,4))
	check(b.doc.features.size()==before_count,"Junction cannot cut through a door")
	b.wall_id="Framed seaside print"
	wall.inserts[0].open=true
	b.place_insert(Vector2(wall.inserts[-1].u,.03))
	check(wall.inserts.size()==6,"Overlap refused")
	var save:=JSON.stringify(b.doc)
	check(Plan.valid(JSON.parse_string(save)),"Version 3 save and read")
	var old=JSON.parse_string(save)
	old.version=2
	check(not Plan.valid(old),"Old map version rejected")
	check(preload("res://brief.gd").make(b.doc,"wall test").contains("Framed seaside print"),"Export contains fittings")
	var p=W.pts(wall)
	check(W.sync_move(b.doc,wall,p,[Vector2(-1,0),p[1]]),"Move connected corner")
	check(W.pts(b.doc.features[1])[0]==Vector2(-1,0),"Connected return follows")
	app.start_doc(JSON.parse_string(save),"")
	app.set_tool("Wall")
	app.wall_tab("Wall items")
	app.edit_view.angled=true
	app.update_view_mode()
	await process_frame
	await process_frame
	var pixel:Vector2=app.edit_view.project(Vector2(7,.1),1.7)
	app.edit_view.aim(pixel,true)
	check(b.pointer_wall==b.doc.features[0].id and absf(b.pointer_height-1.7)<.02 and b.pointer_side=="A","Pick wall face and mounting height in 3D edit")
	# Exercise old-map precision, picking, keyboard edits and cancellable pointer motion.
	var host:Dictionary=b.doc.features[0]
	var shelf:Dictionary=host.inserts[4]
	shelf.y=1.19980514526367
	var map_path:="user://wall-position-"+Plan.uid()+".map"
	var file:=FileAccess.open(map_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(b.doc))
	file.close()
	app.load_map(map_path)
	host=b.doc.features[0]
	shelf=host.inserts[4]
	check(shelf.y==1.2,"Load long fitting coordinates at millimetre precision")
	app.set_tool("Select")
	await process_frame
	await process_frame
	var other_face:=shelf.duplicate()
	other_face.id=Plan.uid()
	other_face.side="B"
	host.inserts.append(other_face)
	for fixture in [shelf,other_face]:
		var frame:=W.fitting_transform(host,fixture)
		var face_target:Vector3=frame*W.fitting_box(host,fixture).get_center()
		check(b.pick_fitting(face_target+frame.basis.z,-frame.basis.z) and b.fitting_id==fixture.id,"Pick nearest fitting on face "+fixture.side)
	host.inserts.erase(other_face)
	var tr:=W.fitting_transform(host,shelf)
	var centre:Vector3=tr*W.fitting_box(host,shelf).get_center()
	var click:=InputEventMouseButton.new()
	click.position=app.edit_view.scene.camera.unproject_position(centre)
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	app.edit_view._gui_input(click)
	check(b.fitting_id==shelf.id and app.fitting_buttons[shelf.id].button_pressed,"Scene click selects and reveals the mounted shelf")
	var heading:Control=app.fitting_buttons[shelf.id].get_parent()
	var fields=heading.get_parent().get_child(heading.get_index()+1)
	var along:LineEdit=fields.get_child(1)
	var base:LineEdit=fields.get_child(3)
	along.text=str(shelf.u)
	base.text="1.34567891"
	base.text_submitted.emit(base.text)
	check(shelf.y==1.346,"Return commits rounded Along and Base")
	var motion:=InputEventMouseMotion.new()
	motion.relative=Vector2(3,-8)
	app.begin_position(host,shelf)
	app.position_input(motion)
	var ghost_height:float=b.fitting_preview.y
	check(ghost_height>shelf.y,"Moving previews a new height")
	click.button_index=MOUSE_BUTTON_RIGHT
	app.position_input(click)
	check(shelf.y==1.346 and app.moving.is_empty(),"Right click discards preview")
	app.begin_position(host,shelf)
	app.position_input(motion)
	click.button_index=MOUSE_BUTTON_LEFT
	app.position_input(click)
	check(shelf.y==ghost_height and app.moving.is_empty(),"Left click commits preview")
	app.undo()
	check(b.doc.features[0].inserts[4].y==1.346,"Movement is one undo step")
	app.write_map(map_path)
	var stored:=FileAccess.get_file_as_string(map_path)
	check(stored.contains("1.346") and not stored.contains("1.199805"),"Save rounded positions")
	DirAccess.remove_absolute(map_path)
	app.open_preview()
	for i in 4:await physics_frame
	var space:PhysicsDirectSpaceState3D=app.preview.get_world_3d().direct_space_state
	for probe in [[1.4,1.5,false,"Open oak door"],[1.4,2.45,true,"Wall above opening"],[3.05,1.5,true,"Closed service door"],[4.7,.58,true,"Wall below window"],[9.65,2.4,true,"Solid wall"]]:
		var ray:=PhysicsRayQueryParameters3D.create(Vector3(probe[0],probe[1],.8),Vector3(probe[0],probe[1],-.8))
		check(not space.intersect_ray(ray).is_empty()==probe[2],probe[3])
	var door:Dictionary=app.preview.doors[0]
	app.preview.pose_door(door,1)
	var swing:float=door.panels[0].pivot.rotation.y
	door.reverse_swing=true
	app.preview.pose_door(door,1)
	check(is_equal_approx(door.panels[0].pivot.rotation.y,-swing) and is_equal_approx(door.panels[0].body.rotation.y,-swing),"Reverse swing moves the door leaf and collision together")
	app.close_preview()
	app.start_doc(Plan.blank(),"")
	app.set_tool("Wall")
	app.wall_tab("Build")
	b.draw_wall(Vector2.ZERO,Vector2(10,0))
	app.set_tool("Object library")
	app.browser.choose(["room_keys","Large"],"Empty")
	b.place_insert(Vector2(.4,.02))
	check(b.doc.features[0].inserts.is_empty(),"Large key rack requires full wall clearance")
	b.place_insert(Vector2(1,.02))
	app.browser.choose(["cork_board","Default"],"Staff memos")
	b.place_insert(Vector2(3,.02))
	app.browser.choose(["sunward_lettering","Neon"])
	b.place_insert(Vector2(6,.02))
	app.browser.choose(["wall_leaflets","Default"],"Half-full")
	b.place_insert(Vector2(9,.02))
	app.write_map(map_path)
	app.start_doc(Plan.blank(),"")
	app.load_map(map_path)
	DirAccess.remove_absolute(map_path)
	host=b.doc.features[0]
	var looks:=["room_keys|Large|Empty","cork_board|Default|Staff memos","sunward_lettering|Neon|Default","wall_leaflets|Default|Half-full"]
	check(host.inserts.size()==looks.size(),"Wall catalogue choices survive placement and reload")
	app.open_preview()
	for i in host.inserts.size():
		var fixture:Dictionary=host.inserts[i]
		var mesh=app.Cat.mesh(looks[i])
		check(W.fitting_appearance(fixture)==looks[i] and W.fitting_box(host,fixture)==mesh.get_aabb(),"Matching bounds for "+looks[i])
		var visible:=false
		for child in app.preview.get_children():
			if child.get_meta("fitting_id","")==fixture.id:visible=child.mesh==mesh
		check(visible,"Preview uses "+looks[i])
	app.close_preview()
	app.set_tool("Object library")
	app.browser.choose(["gym_poster","Lifter"])
	app.browser.choose(["towel","Rolled"])
	app.set_tool("Wall")
	check(b.library_id=="gym_poster" and b.library_variant=="Lifter" and app.browser.current.variant=="Lifter","Return to the last poster after selecting a towel")
	app.browser.choose(["room_keys","Large"],"Empty")
	app.set_tool("Object library")
	app.browser.choose(["treadmill","Default"])
	app.set_tool("Wall")
	check(b.library_id=="room_keys" and b.library_variant=="Large" and b.library_state=="Empty","Restore the wall variant and starting state")
	app.browser.recent.clear()
	app.browser.restore_choice("gym_sign")
	check(b.library_id=="gym_sign" and b.library_variant=="Entrance","Use the first named variant when no recent choice remains")
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)
