extends SceneTree
const Jobs=preload("res://job_library.gd")
const Graph=Jobs.Graph
var faults=0
func check(ok,msg):
	if not ok:
		push_error(msg)
		faults+=1

func _initialize():run.call_deferred()

func run():
	var ui=preload("res://studio.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	ui.landing.launch(5)
	await process_frame
	var w=ui.jobs
	print("Jobs · ",w.size," · ",w.preview.size," · ",w.tabs.size)
	var job=w.effective()
	check(job.id=="bartender" and job.staff and job.uniform.has("boots"),"inheritance")
	check(w.access.worn.has("boots") and w.access.worn.has("bottoms"),"uniform preview")
	var report=Jobs.inspect(job,w.chains,w.items)
	print(report.items.size()," items · ",job.tasks.size()," responsibilities")
	for error in report.warnings:check(false,error)
	for lane in Jobs.LANES:check(Jobs.choose(job,lane,w.chains)!="",lane)
	check(Jobs.choose(job,"Reactive",w.chains,"cocktail")=="bar_cocktail","request matching")
	check(Jobs.choose(job,"Reactive",w.chains,"unknown")=="","no matching service")
	check(Jobs.outfit({"head":"hat","body":"jacket"},{"head":{"mode":"remove"},"body":{"mode":"optional"}},{})=={"body":"jacket"},"keep personal")
	for category in Jobs.LANES:w.roll(category)
	var spa=Jobs.resolve(w.book,w.book.massage_therapist)
	var spa_report=Jobs.inspect(spa,w.chains,w.items)
	check(not spa_report.warnings,"Spa equipment and chain references "+str(spa_report.warnings))
	check(Jobs.choose(spa,"Reactive",w.chains,"massage").begins_with("spa_"),"Spa treatments")
	var count=0
	for id in ["bar_table","bar_glass","bar_jigger","ice_bucket"]:check(id in report.items,id)
	var files=[]
	for style in ["bar_service","spa_service"]:
		var folder=ui.library+"/animations/"+style+"/object/"
		for name in DirAccess.get_files_at(folder):files.append(folder+name)
	for path in files:
		var file=path.get_file()
		var data=JSON.parse_string(FileAccess.get_file_as_string(path))
		var issue=Graph.validate(data)
		check(not issue,file+" "+issue)
		if issue:continue
		ui.interactions.open(data,path)
		for v in Graph.objects[data.asset].variants:
			ui.interactions.change_variant(v)
			for model in [0,1]:
				ui.interactions.scene.models[data.roles[0]]=model
				for id in data.actions:
					ui.interactions.select_track("actions",id)
					for t in [0,ui.clip.frames*.5,ui.clip.frames-1]:
						ui._seek(t)
						check(ui.stage.rig.get_bone_global_pose(2).is_finite(),file+" "+id)
						count+=1
		ui.leave_object()
	print(count," animation samples")
	for i in [1,2,3]:
		w.tabs.current_tab=i
		await process_frame
		print(w.tabs.get_tab_title(i)," · ",w.pages[i].size)
	var page=w.pages[2]
	var controls=page.get_child(0)
	var rows=page.get_child(-1).get_child(0)
	var visible_count=func():return rows.get_children().filter(func(row):return row.visible).size()
	check(visible_count.call()==rows.get_child_count() and rows.get_child_count()>100,"all equipment")
	controls.get_child(2).pressed.emit()
	var used=visible_count.call()
	check(used==report.items.size(),"used equipment")
	controls.get_child(3).pressed.emit()
	check(visible_count.call()+used==rows.get_child_count(),"unused equipment")
	controls.get_child(0).text_changed.emit("bar_counter")
	check(visible_count.call()==0,"search within unused")
	controls.get_child(1).pressed.emit()
	check(visible_count.call()==1,"search within all")
	w.tabs.current_tab=1
	w.edit_task("bar_cocktail",job.tasks.bar_cocktail)
	w.get_child(-1).hide()
	w.create(true)
	w.doc.name="Test bartender"
	w.doc.tasks.bar_clean={"enabled":false}
	check(not w.effective().tasks.bar_clean.enabled and w.book.bartender.tasks.bar_clean.enabled,"independent override")
	w.doc.tasks.clear()
	w.access.select_area("tops")
	w.access.change(false,"","tee_plain")
	check(not w.effective().uniform.tops.items.tee_plain and w.book.bartender.uniform.tops.items.tee_plain,"uniform override")
	w.folder=ProjectSettings.globalize_path("user://jobs-tests-"+str(Time.get_ticks_usec()))
	check(w.save(false),"save")
	check(Jobs.scan(w.folder).has(w.doc.id),"read")
	w.doc.parent=w.doc.id
	check(not w.save(false),"cycle rejection")
	DirAccess.remove_absolute(w.folder+"/test_bartender.json")
	DirAccess.remove_absolute(w.folder)
	w.load_job(w.book.bartender)
	w.open_chain("bar_cocktail")
	await process_frame
	ui.pathways.inspect("s3")
	check(ui.pathways.associated.has("bar_table"),"linked behaviour")
	ui.pathways.close()
	await process_frame
	w.open_graph(Graph.resolve(job.styles,"object","bar_counter"))
	await process_frame
	check(ui.interactions.testing and ui.interactions.doc.actions.has("shake"),"animation preview")
	ui.interactions.choose("shake")
	ui.interactions.advance(2)
	ui.home()
	check(w.visible and not ui.landing.visible,"return to jobs")
	w.close()
	ui.queue_free()
	await process_frame
	print("Jobs errors · ",faults)
	quit(int(faults>0))
