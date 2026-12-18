extends SceneTree
const Plan=preload("res://plan.gd")
var failed:=false
func check(ok:bool,title:String):
	if not ok:
		failed=true
		push_error(title)
	else:print("OK ",title)

func click(button:int,at:=Vector2.ZERO)->InputEventMouseButton:
	var e:=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=true
	e.position=at
	return e

func drop(view,at:Vector2,delta:=Vector2.ZERO):
	var button:=click(MOUSE_BUTTON_LEFT,at)
	view._gui_input(button)
	button.pressed=false
	button.position+=delta
	view._gui_input(button)

func _initialize():call_deferred("run")
func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	var b=app.board
	var view=app.edit_view
	app.set_tool("Object library")
	check(b.tool=="Select" and not app.property_box.visible and not app.feature_list.visible,"Library opens idle without inspector")
	app.browser.choose(["wastebasket","Wicker"],"Full")
	var motion:=InputEventMouseMotion.new()
	motion.position=view.project(Vector2(.1,.15))
	view._gui_input(motion)
	check(app.ghost.visible and app.ghost.specimen.mesh!=null and b.doc.features.is_empty(),"Rendered ghost without map changes")
	drop(view,motion.position)
	drop(view,view.project(Vector2(3,0)),Vector2(80,3))
	check(b.doc.features[1].rotation==90 and Plan.points(b.doc.features[1])[0]==Vector2(3,0),"Drag snaps facing and preserves anchor")
	check(b.doc.features.size()==2 and b.doc.features[0].id!=b.doc.features[1].id and b.doc.features[0].variant=="Wicker","Independent repeated copies")
	view._gui_input(click(MOUSE_BUTTON_RIGHT))
	check(b.tool=="Select" and app.tab=="Object library" and not app.ghost.visible,"Disarm in library")
	view._gui_input(click(MOUSE_BUTTON_LEFT,view.project(Vector2.ZERO)))
	var up:=click(MOUSE_BUTTON_LEFT,view.project(Vector2.ZERO))
	up.pressed=false
	view._gui_input(up)
	check(app.tab=="Select" and app.property_box.visible and b.active==b.doc.features[0].id,"Pick to inspect")
	var key:=InputEventKey.new()
	key.keycode=KEY_M
	key.pressed=true
	app._input(key)
	motion.position=view.project(Vector2(-2,1))
	view._gui_input(motion)
	check(b.relocating and Plan.points(b.item())[0]==Vector2.ZERO and Plan.points(b.ghost)[0]==Vector2(-2,1),"M previews without modifying original")
	view._gui_input(click(MOUSE_BUTTON_RIGHT))
	check(not b.relocating and app.previous.size()==2 and app.tab=="Select","Cancel keeps original")
	app._input(key)
	drop(view,motion.position)
	check(Plan.points(b.item())[0]==Vector2(-2,1) and app.previous.size()==3,"Move is one edit")
	app.undo()
	check(Plan.points(b.item())[0]==Vector2.ZERO,"Undo move")
	app.cancel_action()
	check(app.tab=="Object library" and b.tool=="Select","Return to library")
	app.set_tool("Wall")
	b.draw_wall(Vector2(-6,3),Vector2(6,3))
	var wall:Dictionary=b.doc.features[-1]
	var count:=0
	for mode in ["Doors","Windows","Wall items"]:
		app.wall_tab(mode)
		if mode=="Wall items":app.browser.choose(["bar_optics","Default"])
		else:app.pick_style(0)
		var at:Vector2=b.screen(Vector2(-4+4*count,3))
		b._gui_input(click(MOUSE_BUTTON_LEFT,at))
		check(app.ghost.visible and app.ghost.fitting!=null and wall.inserts.size()==count,mode+" preview before commit")
		motion.relative=Vector2(2,-2)
		app.position_input(motion)
		app.position_input(click(MOUSE_BUTTON_LEFT))
		count+=1
		check(wall.inserts.size()==count and app.moving.is_empty(),mode+" confirmed")
		b._gui_input(click(MOUSE_BUTTON_LEFT,at))
		app.position_input(click(MOUSE_BUTTON_LEFT))
		check(not app.moving.is_empty(),"Overlap rejected")
		app.position_input(click(MOUSE_BUTTON_RIGHT))
		check(wall.inserts.size()==count and b.tool=="Select" and not app.ghost.visible,"Cancel fitting")
	app.set_tool("Object library")
	app.browser.choose(["staff_single_bed","Default"])
	view.angled=true
	app.update_view_mode()
	await process_frame
	await process_frame
	motion.position=view.project(Vector2(-2,-1))
	motion.button_mask=MOUSE_BUTTON_MASK_RIGHT
	motion.relative=Vector2(25,10)
	view._gui_input(click(MOUSE_BUTTON_RIGHT,motion.position))
	view._gui_input(motion)
	var release:=click(MOUSE_BUTTON_RIGHT,motion.position)
	release.pressed=false
	view._gui_input(release)
	check(b.carrying() and app.ghost.visible,"Orbit preserves placement")
	view._gui_input(click(MOUSE_BUTTON_WHEEL_UP,motion.position))
	check(app.ghost.camera.transform.is_equal_approx(view.scene.camera.transform) and app.ghost.camera.size==view.scene.camera.size,"Ghost follows 3D camera and zoom")
	var anchor:Vector2=view.project(Vector2(4,-2))
	drop(view,anchor,view.project(Vector2(5,-2.8))-anchor)
	check(b.doc.features[-1].rotation==130 and Plan.points(b.doc.features[-1])[0]==Vector2(4,-2),"3D facing follows projected drag")
	view._gui_input(click(MOUSE_BUTTON_RIGHT,motion.position))
	view._gui_input(release)
	check(b.tool=="Select" and not app.ghost.visible,"Stationary 3D right-click cancels")
	b.detail=0
	view.angled=false
	app.update_view_mode()
	app.browser.choose(["staff_single_bed","Default"])
	motion.button_mask=0
	motion.position=b.screen(Vector2(-2,-1))
	b._gui_input(motion)
	check(app.ghost.visible and app.ghost.specimen.position.is_equal_approx(Vector3(-2,0,-1)),"Top-down outline mode shows snapped model")
	var before:int=app.previous.size()
	b._gui_input(click(MOUSE_BUTTON_LEFT,motion.position))
	motion.position+=Vector2(-75,25)
	b._gui_input(motion)
	check(b.turning and b.ghost.rotation==290,"Live snapped rotation")
	b._gui_input(click(MOUSE_BUTTON_RIGHT))
	check(not b.turning and app.previous.size()==before,"Cancel during turn leaves no undo entry")
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)
