extends SceneTree
const Cat=preload("res://catalog.gd")
const Walls=preload("res://wall_system.gd")
var failed:=false

func check(ok:bool,title:String):
	if ok:print("OK ",title)
	else:
		failed=true
		push_error(title)

func _initialize():call_deferred("run")

func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var b=app.board
	var panel=app.surfaces
	app.set_tool("Floor")
	check(panel.visible and panel.buttons.size()==Cat.options("surface").size()+1,"All floor choices plus eraser")
	for tab in ["Floor","Wall"]:
		if tab=="Wall":
			app.set_tool(tab)
			app.wall_tab("Finishes")
			check(panel.icons.size()==Walls.STYLES.size() and panel.buttons.size()==Walls.STYLES.size(),"Rendered panel for every finish")
		await process_frame
		var headers=panel.groups.get_children().filter(func(c):return c is Button and c.toggle_mode and c.text.begins_with("▼"))
		check(headers.size()>=6 and headers.all(func(c):return c.button_pressed),tab+" categories start open")
		var first=panel.groups.get_child(headers[0].get_index()+1)
		var key=first.get_child(0).tooltip_text
		headers[0].button_pressed=false
		check(not first.visible,"Collapse first group")
		panel.layout.pressed.emit()
		await process_frame
		var grids=panel.groups.get_children().filter(func(c):return c is HFlowContainer)
		check(grids.size()==headers.size() and not grids[0].visible and grids[0].get_child(0).tooltip_text==key,"Grid preserves collapsed category")
		var id="carpet_pine" if tab=="Floor" else "Blue lattice wallpaper"
		panel.buttons[id].pressed.emit()
		check((b.floor_id if tab=="Floor" else b.wall_id)==id,"Grid selects "+id)
		panel.layout.pressed.emit()
		check(panel.buttons[id].button_pressed and panel.buttons[id].text!="","List preserves choice")
	app.wall_tab("Build")
	b.draw_wall(Vector2(-5,0),Vector2(5,0))
	app.set_tool("Object library")
	for id in ["shop_hours","sunward_stores"]:
		app.browser.choose([id,"Default"])
		b.place_insert(Vector2(-2 if id=="shop_hours" else 1,.01))
		check(Cat.kit_texture(id)!=null and Cat.entries[id].title in Walls.GROUPS["Wall items"],"Sign artwork and wall registration "+id)
	check(b.doc.features[0].inserts.size()==2,"Both signs mount on a full wall")
	for id in ["shop_chiller","shop_snacks","spirits_display","beer_chiller","assorted_clothes"]:
		app.browser.choose([id,Cat.entries[id].variants.keys()[0]])
		b.add_feature("Object",[Vector2(2*b.doc.features.size(),3)])
		var obj=b.item()
		var mesh=Cat.mesh(Cat.appearance(obj))
		check(mesh.get_faces().size()>0 and absf(mesh.get_aabb().position.y)<.001,id+" stands on floor")
		if id!="assorted_clothes":
			check(Cat.set_state(obj,"Empty") and Cat.mesh(Cat.appearance(obj)).get_faces().size()<mesh.get_faces().size(),"Empty shelving")
		b.choose(obj.id)
		var modes=app.property_box.get_children().filter(func(c):return c is OptionButton and c.item_count==4 and c.get_item_text(0)=="Game default")
		if modes.size()==1:
			modes[0].select(1)
			modes[0].item_selected.emit(1)
		check(obj.get("service_mode")=="self","Service toggle on "+id)
	check(b.Plan.valid(JSON.parse_string(JSON.stringify(b.doc))),"Shop map round trip")
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)
