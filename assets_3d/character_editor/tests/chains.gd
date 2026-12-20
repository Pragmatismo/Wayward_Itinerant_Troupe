extends SceneTree
func _initialize():run.call_deferred()
func run():
	var ui=preload("res://studio.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	ui.landing.launch(4)
	var w=ui.get_child(-1)
	await process_frame
	print("Library ",w.book.size()," graph ",w.graph.size)
	assert(w.book.size()>=9)
	for d in w.book.values():
		w.load_doc(d)
		w.test(1)
		assert(not w.simulation.failed)
	w.failed_steps.button_pressed=true
	w.load_doc(w.book.wash_hands)
	w.test(1)
	assert(w.simulation.failed)
	w.failed_steps.button_pressed=false
	w.load_doc(w.book.mini_golf)
	w.inspect("s3")
	w.inspect("s1")
	w.test(1000)
	print(w.trace.text)
	w.test(0)
	w.add_step()
	w.history(false)
	w.scan_objects(ui.library+"/library")
	print(w.objects.size()," objects")
	w.folder=ProjectSettings.globalize_path("user://chains-test")
	assert(w.save(true))
	assert(w.Chain.scan(w.folder,{}).has(w.doc.id))
	DirAccess.remove_absolute(w.doc._path)
	w.close()
	ui.queue_free()
	await process_frame
	print("Chain editor passed")
	quit()
