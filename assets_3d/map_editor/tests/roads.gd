extends SceneTree
const Plan=preload("res://plan.gd")
func _initialize():call_deferred("run")

func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var b=app.board
	app.set_tool("Floor")
	var count:=0
	for id in app.Cat.options("surface"):
		var data=app.Cat.entries[id]
		if not id.begins_with("road_") or not data.has("stamp"):continue
		b.floor_id=id
		app.update_floor_button()
		app.stamp_button.button_pressed=true
		assert(b.stamping())
		for turn in 4:
			b.doc=Plan.blank()
			b.floor_turns=turn
			b.place_stamp(Vector2(4,7))
			assert(Plan.valid(b.doc))
			for tile in b.doc.floor_tiles.values():
				assert(app.Cat.tile_texture(tile)!=null)
				assert(app.Cat.mesh(tile)!=null)
			assert(b.doc.floor_tiles.size()>5)
			count+=1
	assert(count==64)
	app.set_tool("Object library")
	app.browser.choose(["golf_buggy","Default"])
	b.add_feature("Object",[Vector2.ZERO])
	assert(b.item().model=="golf_buggy" and b.item().depth>3)
	app.open_preview()
	await process_frame
	app.close_preview()
	print("Road placements ",count," and buggy OK")
	app.queue_free()
	await process_frame
	quit()
