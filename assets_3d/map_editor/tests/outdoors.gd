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
	var count:=1
	for id in ["bar_table","picnic_table","resort_tree","flowering_shrub","garden_roses","golf_hole","golf_kiosk","golf_sign","golf_putter","golf_ball"]:
		var entry:Dictionary=app.Cat.entries[id]
		if id in ["resort_tree","flowering_shrub","golf_hole"]:check(entry.variants.size()==5,id+" choices")
		for v in entry.variants:
			if id=="bar_table" and v!="Rectangle for six":continue
			app.browser.choose([id,v])
			b.add_feature("Object",[Vector2(count%5*6,10+floori(count/5.0)*8)])
			count+=1
			var f:Dictionary=b.item()
			var fits:bool=f.model==id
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
