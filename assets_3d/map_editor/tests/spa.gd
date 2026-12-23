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
	var i:=0
	for style in W.STYLES:
		if not (style.begins_with("Disco ·") or style.begins_with("Spa ·")):continue
		b.draw_wall(Vector2(i*3,0),Vector2(i*3+3,0))
		b.item().faces.A.base=style
		i+=1
	check(i==12,"Three club, two marble, one clinical and six treatment room finishes")
	b.Paint.apply_tiles(b.doc,{"0,0":true},"spa_vinyl")
	check(app.Cat.kit_texture("spa_vinyl")!=null,"Treatment room vinyl")
	for floor_id in ["spa_pebbles","spa_hexagons","spa_teak","spa_travertine"]:
		b.Paint.apply_tiles(b.doc,{"1,0":true},floor_id)
		check(app.Cat.kit_texture(floor_id)!=null,floor_id)
	app.set_tool("Object library")
	var count:=i
	for id in ["dj_console","vinyl_crate","geraniums","salon_chair","hood_dryer","massage_couch","exam_bed","medicine_cabinet","spa_desk","marble_pillar","instrument_cart","hygiene_station","backwash_basin","beauty_couch","waxing_couch","makeup_station","operating_table","patient_monitor","saline_drip","surgical_light","anaesthetic_machine","gas_cylinder","mayo_stand","clinic_stool","clinical_bin","privacy_screen"]:
		var spec:Dictionary=app.Cat.entries[id]
		for variant in spec.variants:
			app.browser.choose([id,variant])
			b.add_feature("Object",[Vector2(count%5*3,3+floori(count/5.0)*3)])
			var f:Dictionary=b.item()
			count+=1
			for state in spec.variants[variant]:
				check(app.Cat.set_state(f,state) and absf(app.Cat.mesh(app.Cat.appearance(f)).get_aabb().position.y)<.002,id+" "+variant+" "+state)
			if id=="dj_console":check(is_equal_approx(f.width,2.) and is_equal_approx(f.depth,1.),"2 m × 1 m DJ table")
			if id=="geraniums":check(absf(f.width-1.)<.03 and absf(f.depth-.5)<.03,"Borderless planting fits half tile")
	var path:="user://spa-"+Plan.uid()+".map"
	app.write_map(path)
	app.start_doc(Plan.blank(),"")
	app.load_map(path)
	DirAccess.remove_absolute(path)
	check(b.doc.features.size()==count and b.doc.features[-1].state=="Drawn back","Spa save and reload")
	app.open_preview()
	await process_frame
	app.close_preview()
	app.queue_free()
	await process_frame
	quit(1 if failed else 0)
