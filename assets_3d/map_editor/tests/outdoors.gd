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
	var tiles:=["patio_brick","patio_sandstone","patio_inlay"]
	for i in tiles.size():
		b.Paint.apply_tiles(b.doc,{Plan.cell_key(Vector2i(i,0)):true},tiles[i],i)
		check(app.Cat.kit_texture(tiles[i])!=null,tiles[i]+" texture")
	app.set_tool("Wall")
	b.wall_id="Picket fence · low"
	b.draw_wall(Vector2(-2,0),Vector2(4,3))
	app.wall_tab("Doors")
	b.wall_id="Oak passage"
	b.place_insert(Vector2(1,1.5))
	check(b.doc.features[0].inserts.is_empty(),"No door openings in pickets")
	app.set_tool("Object library")
	var browser=app.browser
	browser.search.text="Resort tree"
	browser.populate()
	browser.tree.get_root().get_child(0).collapsed=true
	for pixels in [38,57,80,38]:
		browser.layout.pressed.emit()
		check(browser.grid_scroll.visible and browser.grid.get_child_count()==11,"All tree variants in grid")
		check(browser.grid.get_child(0).custom_minimum_size.x==pixels,"Grid size "+str(pixels))
	browser.search.text="Italian cypress"
	browser.populate()
	check(browser.grid.get_child_count()==1,"Only matching variant")
	browser.grid.get_child(0).pressed.emit()
	check(b.library_variant=="Italian cypress","Pick tree from grid")
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_RIGHT
	click.pressed=true
	browser.layout.gui_input.emit(click)
	check(browser.tree.visible and not browser.grid_scroll.visible,"Return to list")
	browser.search.text=""
	browser.populate()
	var totals:={"resort_tree":11,"flowering_shrub":10,"wildflowers":5,"golf_hole":5}
	var count:=1
	for id in ["garden_arch","pergola","garden_table","garden_chair","garden_bench","sitting_shed","butterfly_border","privacy_bush","tiki_bar","wildflowers","courtyard_fountain","office_shelves","bar_table","picnic_table","resort_tree","flowering_shrub","garden_roses","golf_hole","golf_kiosk","golf_sign","golf_putter","golf_ball"]:
		var entry:Dictionary=app.Cat.entries[id]
		if totals.has(id):check(entry.variants.size()==totals[id],id+" choices")
		for v in entry.variants:
			if id=="bar_table" and v!="Rectangle for six":continue
			app.browser.choose([id,v])
			b.add_feature("Object",[Vector2(count%5*6,10+floori(count/5.0)*8)])
			count+=1
			var f:Dictionary=b.item()
			var fits:bool=f.model==id
			if id in ["pergola","garden_arch","tiki_bar"]:
				var probe={"id":"probe","width":.1,"depth":.1}
				var center=Plan.points(f)[0]
				check(is_zero_approx(b.Placement.support(b.doc,probe,center)),id+" ground under roof")
				if id=="tiki_bar":
					var ray_start=Vector3(center.x,4,center.y+.49)
					var dir=Vector3(0,-1,.14).normalized()
					check(b.Placement.surface_hit(f,ray_start,dir).y>2.0,"Select bar roof")
					check(is_equal_approx(b.Placement.surface_hit(f,ray_start,dir,true).y,1.096),"Aim through roof to counter")
					check(is_equal_approx(b.Placement.support(b.doc,probe,center+Vector2(0,.89)),1.096),"Drinks on bar")
			for state in entry.variants[v]:
				fits=fits and app.Cat.set_state(f,state)
				var bounds:AABB=app.Cat.mesh(app.Cat.appearance(f)).get_aabb()
				fits=fits and absf(bounds.position.y)<.003
				for turn in 4:
					app.Cat.set_rotation(f,90*turn)
					fits=fits and f.width>0 and f.depth>0
			check(fits,id+" "+v+" all states and turns")
	var path:="user://outdoors-"+Plan.uid()+".map"
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	check(b.doc.features.size()==count and b.doc.floor_tiles.size()==3,"Outdoor map round trip")
	app.open_preview()
	await physics_frame
	var ray:=PhysicsRayQueryParameters3D.create(Vector3(1,.55,1),Vector3(1,.55,2))
	check(not app.preview.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),"Diagonal picket fence collision")
	app.close_preview()
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)
