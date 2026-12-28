extends SceneTree
## Projects in the map editor, and people on the map who follow their own file.
const Plan=preload("res://plan.gd")
const Layers=preload("res://layers.gd")
var failures=0
func check(ok,what):
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what)
func _initialize():run.call_deferred()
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
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.use_project("")
	var title="Trial %d"%Time.get_ticks_usec()
	check(app.new_project(title),"New project")
	var home=Layers.project
	check(home.get_file()==title and DirAccess.dir_exists_absolute(home+"/maps") and DirAccess.dir_exists_absolute(home+"/people"),"Folders")
	check(not app.new_project(title),"Not twice")
	var target=home+"/maps/First.map"
	app.write_map(target)
	var config=Layers.config(home)
	check(config.maps.size()==1 and config.start=="First" and config.maps.First.path==target,"The first map starts the game without being told")
	# Somebody rolled on the map gets a file.
	app.set_tool("Person")
	var r=app.roster
	r.prepare()
	r.create(r.sources.keys().filter(func(k):return k.begins_with("group/"))[0])
	var id=r.current
	var record=r.roster()[id]
	record.name="Purpala"
	r.keep(record)
	var file=home+"/people/purpala.json"
	check(FileAccess.file_exists(file) and record.linked and record.source=="unique/purpala","Saved as a character")
	check(r.sources["unique/purpala"][0]=="This project · Purpala","Listed under the project")
	check(r.shown(record).wear==record.wear,"Still dressed the same")
	check(Plan.valid(JSON.parse_string(JSON.stringify(app.board.doc))),"The map is still good")
	# Changing the file changes the map.
	var doc=read(file)
	doc.hair="e05fa0"
	doc.name="Purpala Finch"
	doc.states={"Short":{"hairstyle":"Original","hair":"111111"}}
	put(file,JSON.stringify(doc))
	r.reload_sources()
	r.refresh()
	check(r.shown(record).appearance.hair=="e05fa0" and r.shown(record).name=="Purpala Finch","The map follows the file")
	record.state="Short"
	check(r.shown(record).appearance.hair=="111111","A map can choose who turns up")
	check(r.figure(id)!=null,"And they can be drawn")
	# Clothes chosen in Studio.
	doc.wardrobe={"tops":{"chance":100,"groups":{},"items":{"tee_polo":true}},"bottoms":{"chance":100,"groups":{},"items":{"yoga_tailored":true}}}
	put(file,JSON.stringify(doc))
	r.reload_sources()
	check(r.shown(record).wear.get("tops")=="tee_polo","New wardrobe, new clothes")
	# From the library.
	r.create("unique/alba")
	var alba=r.roster()[r.current]
	check(alba.linked and not alba.appearance.has("story"),"People from the library are followed too")
	r.copy_here(alba)
	check(FileAccess.file_exists(home+"/people/alba.json") and r.sources["unique/alba"][0].begins_with("This project"),"Copied to the project")
	app.write_map(target)
	# Another project does not see them.
	app.start_doc(Plan.blank(),"")
	app.use_project("")
	check(not r.sources.has("unique/purpala") and r.sources["unique/alba"][0]=="Library · Alba","Out of sight elsewhere")
	app.load_map(target)
	check(Layers.project==home and app.project_pick.disabled and r.sources.has("unique/purpala"),"Opening the map brings its project")
	# Its own version of a chair.
	var kit=read(Layers.root()+"/library/"+find(Layers.root()+"/library","yoga_mat.kit"))
	kit.title="Trial mat"
	put(home+"/library/"+find(Layers.root()+"/library","yoga_mat.kit"),JSON.stringify(kit))
	app.start_doc(Plan.blank(),"")
	app.use_project("")
	check(app.Cat.entries.yoga_mat.title!="Trial mat","The library's mat")
	app.use_project(home)
	check(app.Cat.entries.yoga_mat.title=="Trial mat","The project's mat")
	app.use_project("")
	check(app.Cat.entries.yoga_mat.title!="Trial mat","And back")
	wipe(home)
	print("Project failures ",failures)
	quit(int(failures>0))

func find(folder,file,at="")->String:
	for name in DirAccess.get_files_at(folder.path_join(at)):if name==file:return at.path_join(name)
	for sub in DirAccess.get_directories_at(folder.path_join(at)):
		var got=find(folder,file,at.path_join(sub))
		if got:return got
	return ""
