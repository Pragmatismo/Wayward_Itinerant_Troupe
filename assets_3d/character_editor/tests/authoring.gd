extends SceneTree
const Studio=preload("res://studio.tscn")
const Graph=preload("res://interactions.gd")
var failures:=0
var w
var ui

func _initialize():
	run.call_deferred()

func check(ok,description):
	if not ok:
		failures+=1
		push_error(description)

func click(text):
	for child in w.forms.col.get_children():
		if child is Button and child.text==text:
			child.pressed.emit()
			check(not w.forms.visible,text+" failed: "+w.forms.error.text)
			return
	check(false,"Missing "+text)

func line(index,value):
	w.forms.col.find_children("*","LineEdit",true,false).filter(func(field):return field.get_parent().get_parent()==w.forms.col)[index].text=value

func run():
	ui=Studio.instantiate()
	root.add_child(ui)
	await process_frame
	ui._pause()
	w=ui.interactions
	Graph.scan()
	var prior=Graph.root
	var original=FileAccess.get_file_as_string(Graph.resolve([],"object","wardrobe"))
	Graph.root=ProjectSettings.globalize_path("user://").path_join("test_"+str(Time.get_ticks_usec()))
	var base=Graph.root+"/default/object/wardrobe.caj"
	check(ui.write_data(base,original),"Seed base file")
	var browser=ui.browser
	browser.browse(2)
	browser.styles.text="elderly"
	browser.search.text="wardrobe"
	browser.refresh()
	check(not browser.copy_button.disabled,"Inherited")
	browser.choose(true)
	check(w.testing,"Opens in graph mode")
	w.leave_test()
	var file=Graph.root+"/elderly/object/wardrobe.caj"
	check(w.path==file and FileAccess.file_exists(file),"Custom file")
	w.forms.open(0)
	line(0,"inspect")
	click("Create")
	check(w.kind=="nodes" and w.key=="inspect","Add pose")
	ui._select("head")
	ui.values[0].value=13
	w.forms.open(1)
	line(0,"finish")
	click("Create")
	check(w.current.from=="inspect" and w.current.to=="standing","Endpoints")
	ui._seek(9)
	ui._select("chest")
	ui.values[0].value=16
	w.forms.open(3)
	click("Create")
	check(w.current.roles.guest.chest[0][0]==38,"Reverse")
	w.forms.open(4)
	line(0,"helper")
	click("Add participant")
	check(w.scene.role=="helper" and w.scene.partners.size()==1,"Add helper")
	w.forms.open(4)
	line(0,"rear")
	click("Duplicate point with all participants")
	check(w.scene.slot=="rear","Add point")
	w.forms.open(6)
	click("Set key")
	w.forms.open(10)
	click("Set target")
	w.forms.open(7)
	line(0,"footstep")
	click("Add at frame 0")
	w.forms.open(2)
	click("Apply")
	w.forms.open(5)
	click("Make separate copy of finish_back • Default")
	w.save()
	check(not w.dirty(),"Save draft")
	check(FileAccess.get_file_as_string(base)==original,"Unchanged base")
	var result=JSON.parse_string(FileAccess.get_file_as_string(file))
	check(not Graph.validate(result),"Validate customised interaction")
	var bad=result.duplicate(true)
	bad.actions.finish_back.events[0].type="not_supported"
	check(not Graph.validate(bad).is_empty(),"Unknown event rejected")
	w.enter_test()
	w.buttons.finish_back.pressed.emit()
	check(w.key=="finish_back","Graph action")
	w.advance(3)
	check(w.active=="inspect","New pose reached")
	w.leave_test()
	ui.back_to_walk()
	for p in [file,base]:
		DirAccess.remove_absolute(p)
		DirAccess.remove_absolute(p.get_base_dir())
		DirAccess.remove_absolute(p.get_base_dir().get_base_dir())
	DirAccess.remove_absolute(Graph.root)
	Graph.root=prior
	await process_frame
	print("Authoring checks: ",failures," failures")
	quit(1 if failures else 0)
