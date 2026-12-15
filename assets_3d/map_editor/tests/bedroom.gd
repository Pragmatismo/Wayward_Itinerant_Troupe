extends SceneTree
const Cat=preload("res://catalog.gd")
const Plan=preload("res://plan.gd")
func _initialize():call_deferred("run")
func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.set_tool("Object library")
	var count:=0
	for id in Cat.entries:
		var spec:Dictionary=Cat.entries[id]
		if not spec.has("variants"):continue
		for variant in spec.variants:
			for state in spec.variants[variant]:
				var key:=Cat.appearance({"model":id,"variant":variant,"state":state})
				if Cat.mesh(key).get_faces().is_empty():quit(1);return
				count+=1
	app.browser.choose(["wastebasket","Wicker"],"Full")
	app.board.add_feature("Object",[Vector2.ZERO])
	var f:Dictionary=app.board.item()
	var ok:bool=f.variant=="Wicker" and f.state=="Full" and Cat.set_state(f,"Empty") and f.variant=="Wicker"
	ok=ok and Plan.valid(JSON.parse_string(JSON.stringify(app.board.doc)))
	app.browser.search.text="glass cabinet #bedroom #indoor -outdoor"
	app.browser.populate()
	ok=ok and app.browser.tree.get_root().get_child_count()==1 and app.browser.tree.get_root().get_child(0).get_metadata(0)[0]=="bedside"
	print("Built ",count," bedroom appearances; placement, state, search and version 3 round-trip: ",ok)
	app.queue_free()
	await process_frame
	quit(0 if ok else 1)
