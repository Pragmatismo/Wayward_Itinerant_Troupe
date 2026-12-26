extends SceneTree
const Plan=preload("res://plan.gd")
func _initialize():run.call_deferred()
func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	app.set_tool("Person")
	var r=app.roster
	var b=app.board
	print(r.sources.keys(),r.jobs.keys())
	r.create("unique/alba")
	var id=r.current
	r.create("unique/alba")
	assert(r.roster().size()==1)
	var p=r.roster()[id]
	p.staff=true
	r.set_job(p,"bartender")
	r.make_team(p)
	var name1=b.overlays.key
	# How they get to work.
	assert(p.room=="B1" and not p.has("event"))
	r.create("unique/basil")
	var other=r.roster()[r.current]
	other.staff=true
	r.set_job(other,"run_event")
	assert(other.event in r.events and other.vehicle=="taxi" and not other.has("room"))
	assert(r.rides.size()>20 and r.rides.any(func(v):return v[0].begins_with("town_bicycle/")))
	other.vehicle=""
	r.set_job(other,"bartender")
	assert(other.room=="B2" and not other.has("event"))
	other.room="B1"
	r.refresh()
	assert(Plan.valid(b.doc))
	other.vehicle=3
	assert(not Plan.valid(b.doc))
	other.vehicle="motorbike/Black"
	assert(Plan.valid(b.doc))
	b.doc.people.erase(r.current)
	r.select_person(id)
	r.make_team(p)
	r.paint(name1)
	b.doc.overlays.erase("Bartender 2 zone")
	p.team=b.doc.overlays[name1].team_id
	b.overlays.strength=3
	b.overlays.begin(b,Vector2(.5,.5))
	b.overlays.release(b,Vector2(.5,.5))
	r.rename_team(name1,"Main bar")
	assert(Plan.level(b.doc,"Main bar",Vector2(.5,.5))==3)
	assert(b.doc.overlays["Main bar"].team_id==p.team)
	app.undo()
	assert(b.doc.overlays.has(name1) and b.doc.overlays[name1].team_id==r.roster()[id].team)
	app.redo()
	assert(b.doc.overlays["Main bar"].team_id==r.roster()[id].team)
	p=r.roster()[id]
	app.set_tool("Person")
	r.arm()
	b.cursor=Vector2.ZERO
	b.start_turn(b.cursor,Vector2.ZERO)
	assert(app.ghost.fitting!=null)
	var release=InputEventMouseButton.new()
	release.button_index=MOUSE_BUTTON_LEFT
	release.position=Vector2(80,0)
	b.turn_input(release)
	assert(b.doc.features.size()==1 and b.doc.features[0].rotation==90)
	await process_frame
	var old=b.centre
	for action in ["cancel","move","clone"]:
		r.arm()
		b.cursor+=Vector2.ONE
		b.start_turn(b.cursor,Vector2.ZERO)
		b.turn_input(release)
		assert(r.dialog.visible)
		r.resolve(action)
		assert(b.centre==old)
		if action=="cancel":assert(Plan.points(r.find_person(id))[0]==Vector2.ZERO)
		if action=="move":assert(Plan.points(r.find_person(id))[0]==Vector2(2,2))
	assert(r.current!=id and r.roster().size()==2 and b.doc.features.size()==2)
	r.roster()[r.current].appearance.skin="123456"
	assert(p.appearance.skin!="123456")
	r.create("group/guest")
	var worker=r.roster()[r.current]
	worker.staff=true
	r.set_job(worker,"cleaner")
	assert(worker.wear.tops=="tee_polo" and worker.wear.bottoms=="yoga_tailored")
	r.set_job(worker,"cleaner_classic")
	assert(worker.wear.body=="maid_dress/0" and worker.wear.head=="maid_cap/0")
	r.make_team(worker)
	app.set_tool("Person")
	r.arm()
	b.cursor=Vector2(4,4)
	b.start_turn(b.cursor,Vector2.ZERO)
	b.turn_input(release)
	assert(Plan.valid(b.doc))
	var group_id=r.current
	var path=ProjectSettings.globalize_path("user://test-"+Plan.uid()+".map")
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	assert(b.doc.people[group_id].job=="cleaner_classic" and b.doc.people[group_id].team==worker.team)
	assert(b.doc.people.has(group_id) and b.doc.people[id].team==b.doc.overlays["Main bar"].team_id)
	DirAccess.remove_absolute(path)
	var invalid=b.doc.duplicate(true)
	invalid.people[id].team="missing"
	assert(not Plan.valid(invalid))
	invalid=b.doc.duplicate(true)
	invalid.features.append(invalid.features[0])
	assert(not Plan.valid(invalid))
	r.select_person(group_id)
	r.unplace()
	assert(not r.find_person(group_id) and r.roster().has(group_id))
	app.undo()
	assert(r.find_person(group_id))
	await process_frame
	app.open_preview()
	await process_frame
	print("Rendered ",app.preview.find_children("*","Skeleton3D",true,false).size())
	assert(app.preview.find_children("*","Skeleton3D",true,false).size()==3)
	app.close_preview()
	r.select_person(id)
	r.make_team(r.roster()[id])
	assert(b.overlays.key=="Bartender zone")
	r.make_team(r.roster()[id])
	assert(b.overlays.key=="Bartender 2 zone")
	app.set_tool("People")
	r.arm()
	app.cancel_action()
	assert(not b.carrying())
	r.select_person(id)
	r.arm()
	var press=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.position=app.edit_view.project(Vector2(3,2))
	press.pressed=true
	app.edit_view._gui_input(press)
	press.pressed=false
	app.edit_view._gui_input(press)
	assert(r.dialog.visible)
	r.dialog.get_cancel_button().pressed.emit()
	assert(r.pending.is_empty())
	assert(Plan.valid(b.doc))
	app.queue_free()
	await process_frame
	print("Roster checks passed")
	quit()
