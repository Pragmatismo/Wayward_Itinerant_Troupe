extends SceneTree
## Projects, one-file people and their states, in Studio.
const Layers=preload("res://layers.gd")
const People=preload("res://people_library.gd")
const A=preload("res://appearance.gd")
var failures=0
func expect(ok,what):
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what)
func _initialize():call_deferred("run")
func put(path,text):
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(text)
	f.close()
func read(path):return JSON.parse_string(FileAccess.get_file_as_string(path))
func wipe(folder):
	for sub in DirAccess.get_directories_at(folder):wipe(folder.path_join(sub))
	for file in DirAccess.get_files_at(folder):DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)

func run():
	var home=ProjectSettings.globalize_path("user://project-test-"+str(Time.get_ticks_usec()))
	put(home+"/game.json",'{"title":"Trial"}')
	var ui=load("res://studio.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	ui.use_project("")
	var plain=ui.saved_people.size()
	var alba=ui.library+"/characters/collection/alba.json"
	var original=FileAccess.get_file_as_string(alba)
	# The project comes first, file by file.
	put(home+"/kitchen.json",'{"mine":true}')
	put(home+"/jobs/juggler.json",'{"id":"juggler","name":"Juggler"}')
	put(home+"/people/names.json",'{"not":"a person"}')
	ui.use_project(home)
	expect(Layers.json(ui.library+"/kitchen.json").get("mine")==true,"The project's version of a file is used")
	expect(Layers.text(ui.library+"/shop.json")==FileAccess.get_file_as_string(ui.library+"/shop.json"),"And the library's where it has none")
	expect("juggler.json" in Layers.files(ui.library+"/jobs") and "chef.json" in Layers.files(ui.library+"/jobs"),"Lists have both")
	expect(Layers.place(ui.library+"/jobs/new.json")==home+"/jobs/new.json" and Layers.place(ui.library+"/jobs/chef.json")==ui.library+"/jobs/chef.json" and Layers.place(ui.library+"/kitchen.json")==home+"/kitchen.json","New things are saved in the project and old ones where they are")
	expect(Layers.owner(home+"/maps/a.map")==home and Layers.owner(ui.library+"/x.map")=="","A map knows its project")
	expect(ui.saved_people.size()==plain,"Word lists are not people")
	# Somebody new.
	var w=ui.designer
	w.open()
	w.set_unique(A.preset("mara"))
	w.title.text="Purpala"
	w.d.hair="543123"
	w.d.story="She came for a weekend in 1994."
	w.d.notes="Secretly the owner."
	w.tale.put("age",44)
	w.tale.put("home","Whitby")
	w.d.lines="# hello\nA: Darling.\n"
	w.d.personality={"fun":70}
	w.d.future_idea={"kept":[1,2]}
	expect(w.save(false),"Saved")
	var file=home+"/people/purpala.json"
	expect(w.current_path==file and FileAccess.file_exists(file),"In the project's people folder · "+w.current_path)
	var doc=read(file)
	expect(doc.story.begins_with("She came") and doc.about.age==44 and doc.lines.contains("Darling") and doc.notes!="","Everything in one file")
	# Another version of her.
	w.add_state("Pink hair")
	w.d.hair="e05fa0"
	w.d.about.status="married"
	w.d.personality.temper=80
	w.tale.what.text="After the wedding"
	w.tale.what.text_changed.emit("After the wedding")
	w.access.rules={"tops":{"chance":100,"groups":{},"items":{"tee_plain":true}}}
	expect(w.save(false),"Saved with a state")
	doc=read(file)
	var pink=doc.states["Pink hair"]
	expect(doc.hair=="543123" and pink.hair=="e05fa0" and pink.what=="After the wedding","Her usual self is untouched")
	expect(not pink.has("story") and not pink.has("skin") and pink.about=={"status":"married"} and pink.personality=={"temper":80.} and pink.has("wardrobe"),"Only what is different is kept · "+str([pink.keys(),pink.about,pink.personality]))
	w.switch_state("")
	expect(w.d.hair=="543123" and not w.d.about.has("status") and not w.dirty,"Back to her usual self")
	w.d.story="She came for a weekend in 1993."
	w.d.skin="cc906a"
	expect(w.save(false),"Saved again")
	doc=read(file)
	expect(People.as_state(doc,"Pink hair").story.contains("1993") and People.as_state(doc,"Pink hair").skin=="cc906a" and People.as_state(doc,"Pink hair").hair=="e05fa0","Changes to her usual self reach the other one")
	expect(doc.future_idea.kept==[1.,2.],"Things Studio does not know about are left alone")
	expect(A.valid(People.as_state(doc,"Pink hair")),"The other version can be shown")
	w.switch_state("Pink hair")
	w.tale.starts.button_pressed=true
	w.save(false)
	expect(read(file).get("state")=="Pink hair","Starts like this")
	w.drop_state()
	w.save(false)
	expect(not read(file).states.has("Pink hair") and not read(file).has("state"),"Deleted a state")
	# Somebody from the library.
	var i=ui.saved_paths.find(alba)
	w.set_unique(ui.saved_people[i],ui.saved_paths[i])
	expect(w.to_project.visible,"Can be copied to the project")
	expect(w.save(true) and w.current_path==home+"/people/alba.json","Copied")
	w.d.hair="e05fa0"
	w.save(false)
	expect(FileAccess.get_file_as_string(alba)==original,"The library's Alba is as she was")
	expect(ui.saved_people.filter(func(p):return p.name=="Alba").size()==1 and ui.saved_people[ui.saved_paths.find(home+"/people/alba.json")].hair=="e05fa0","The project's Alba is used instead")
	# Who she knows.
	i=ui.saved_paths.find(file)
	w.set_unique(ui.saved_people[i],ui.saved_paths[i])
	w.tale.links()["alba"]={"says":"sister","bond":90}
	w.tale.relate()
	w.save(false)
	expect(read(file).links.alba.says=="sister","Relationships")
	w.tale.lines.text="# hallo\nA: Hm.\n\n# hello\nBert: no"
	w.tale.check()
	expect(w.tale.report.text.contains("hallo") and w.tale.report.text.contains("line 5"),"Mistakes in dialogue are pointed out · "+w.tale.report.text)
	w.load_template(People.templates(ui.library)[0])
	expect(not w.tale.bar.visible and w.tabs.is_tab_hidden(w.tale.pages[0]),"Groups have no story")
	w.dirty=false
	ui.use_project("")
	expect(ui.saved_people.size()==plain and Layers.json(ui.library+"/kitchen.json").has("dishes"),"Library only")
	wipe(home)
	print("Project failures ",failures)
	quit(int(failures>0))
