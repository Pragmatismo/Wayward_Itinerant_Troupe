extends SceneTree
const Plan=preload("res://plan.gd")
func _initialize():call_deferred("run")
func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.set_tool("Object library")
	var b=app.board
	b.library_id="staff_single_bed"
	b.add_feature("Object",[Vector2.ZERO])
	b.library_id="staff_chair"
	var centre:=Vector2(.28,.32)
	b.add_feature("Object",[centre])
	var chair:Dictionary=b.item()
	app.edit_view.angled=true
	app.update_view_mode()
	await process_frame
	await process_frame
	var seat:=float(b.Placement.support(b.doc,{"id":"probe","width":.187,"depth":.104},centre))
	var aim:Vector2=app.edit_view.aim(app.edit_view.project(centre,seat),true)
	b.step=0 # Precise placement on a sub-metre seat.
	b.library_id="staff_vhs"
	b.add_feature("Object",[b.snap_point(aim)],aim)
	var tape:Dictionary=b.item()
	var loaded=JSON.parse_string(JSON.stringify(b.doc))
	var ok:bool=chair.elevation>0 and seat>chair.elevation+.25 and seat<chair.elevation+.65 and aim.distance_to(centre)<.01 and absf(tape.elevation-seat)<.001 and Plan.valid(loaded) and absf(loaded.features[2].elevation-seat)<.001
	print("Bed / chair / VHS: chair base %.3f, seat %.3f, tape %.3f; aim error %.4f"%[chair.elevation,seat,tape.elevation,aim.distance_to(centre)])
	app.queue_free()
	await process_frame
	quit(0 if ok else 1)
