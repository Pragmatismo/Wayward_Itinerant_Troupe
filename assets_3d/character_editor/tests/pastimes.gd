extends SceneTree
const Files=preload("res://pastime_library.gd")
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
	ui.landing.launch(6)
	await process_frame
	var w=ui.jobs
	check(w.book.size()>=15 and w.doc.id=="beach_time" and w.effective().minutes[1]>w.effective().minutes[0],"opens on beach time")
	for i in 4:
		w.tabs.current_tab=i
		await process_frame
		print(w.tabs.get_tab_title(i)," · ",w.pages[i].get_child_count())
		check(w.pages[i].get_child_count()>1,"page %d"%i)
	for id in w.book:
		w.load_job(w.book[id])
		var d=w.effective()
		check(not w.linked(d).warnings and w.problem(d)=="",id+" "+str(w.linked(d).warnings)+w.problem(d))
		check(w.linked(d).items.size()>0,id+" uses things")
		w.show_page(1)
		for part in Files.PARTS:w.roll(part)
	check(w.clean==JSON.stringify(w.doc),"looking changes nothing")
	# --- One of its own, from a parent.
	w.load_job(w.book.night_at_the_bar)
	w.create(true)
	var d=w.effective()
	check(d.tasks.has("bar_darts") and d.wear=="formal","takes after its parent")
	w.set_task("bar_darts",d.tasks.bar_darts,"lane","Main Easy")
	w.doc.name="A quick half"
	w.doc.minutes=[20,45]
	d=w.effective()
	check(d.minutes==[20,45] and Files.possible(d,"Easy",w.chains).has("bar_darts") and Files.possible(d,"Main",w.chains).has("bar_darts"),"its own times, and darts in two parts")
	check(w.doc.tasks.keys()==["bar_darts"],"only what is different is kept")
	w.doc.minutes=[60,20]
	check(w.problem(w.effective())!="" and not w.save(false),"will not save nonsense")
	w.doc.minutes=[20,45]
	# --- Its behaviour, and the new kinds of step.
	w.open_chain("bar_darts")
	await process_frame
	var g=ui.pathways
	check(g.doc.id=="bar_darts" and g.doc.counts=="darts","opens the chain")
	var kinds=0
	for id in w.chains:
		if w.chains[id].need!="pastime":continue
		g.load_doc(w.chains[id])
		for step in g.doc.nodes:
			g.inspect(step)
			kinds+=1
		check(g.clean==JSON.stringify(g.doc),"looking at %s changes nothing"%id)
	check(g.scenes(2).has("activity_bar_fun") and g.scenes(1).has("activity_groove") and not g.scenes(1).has("activity_bar_fun"),"scenes for one and for two")
	check("lay" in g.scene_actions("activity_beach_spot"),"what a towel is for")
	print(kinds," steps looked at")
	print("Pastimes failures ",faults)
	quit(faults)
