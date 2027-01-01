extends VBoxContainer
## Roster records outlive the optional Person feature with the same ID.
const Layers=preload("res://layers.gd")
const Plan=preload("res://plan.gd")
const Catalog=preload("res://catalog.gd")
var app
var board
var current=""
var source=""
var sources={}
var jobs={}
var events={}   # id -> name, from assets_3d/events
var rides=[]    # [record value, what it is called]
var people
var roles
var outfits
var stage_script
var idle
var root=ProjectSettings.globalize_path("res://../").simplify_path()
var pack="user://map-people-%s.zip"%OS.get_process_id()
var models={}
var dialog=ConfirmationDialog.new()
var pending={}
var camera_before=[]

func setup(owner_ui):
	app=owner_ui
	board=app.board
	board.roster=self
	board.person_drop.connect(drop)
	app.add_child(dialog)
	dialog.title="Move this person?"
	dialog.ok_button_text="Yes"
	dialog.cancel_button_text="No"
	dialog.add_button("Clone",true,"clone")
	dialog.confirmed.connect(resolve.bind("move"))
	dialog.canceled.connect(resolve.bind("cancel"))
	dialog.custom_action.connect(resolve)

func _exit_tree():
	clear_models()
	if FileAccess.file_exists(pack):DirAccess.remove_absolute(ProjectSettings.globalize_path(pack))

func clear_models():
	for entry in models.values():entry.node.free()
	models.clear()

# Use the same trusted Studio scripts as Sunward without importing a second project.
func prepare():
	if people:return true
	if not FileAccess.file_exists("res://people_library.gd"):
		var zip=ZIPPacker.new()
		if zip.open(pack)!=OK:return false
		for file in ["people_library.gd","job_library.gd","pastime_library.gd","chain.gd","temperament.gd","wardrobe_rules.gd","tattoo_regions.gd","looks.gd","garment.gd","fabric.gdshader","outerwear_mesh.gd","seawear.gd","partywear.gd","mallwear.gd","jewellery.gd","tattoo_png.gd","hairstyles.gd","body_hair.gd","appearance.gd","skin.gdshader","interactions.gd","motion.gd","attachments.gd","prop_library.gd","stage.gd","ensemble.gd","bedding.gd","cloth.gd","cloth_heaps.gd","broadcast.gd","spa_water.gd","flex.gd","loft.gd","drape.gdshader","outfits.gd"]:
			var folder="runtime" if file=="outfits.gd" else "character_editor"
			var path=root.path_join(folder).path_join(file)
			if not FileAccess.file_exists(path):
				zip.close()
				return false
			zip.start_file(file)
			zip.write_file(FileAccess.get_file_as_bytes(path))
			zip.close_file()
		zip.close()
		if not ProjectSettings.load_resource_pack(pack):return false
	people=load("res://people_library.gd")
	roles=load("res://job_library.gd")
	stage_script=load("res://stage.gd")
	idle=JSON.parse_string(Layers.text(root+"/animations/default/basic/idle.caj"))
	outfits=load("res://outfits.gd").new()
	outfits.reload_looks(root)
	reload_sources()
	return true

func reload_sources():
	sources.clear()
	var paths=[]
	var unique=people.A.collection(root,paths)
	for i in paths.size():
		sources["unique/"+paths[i].get_file().get_basename()]=[("This project · " if Layers.project and paths[i].begins_with(Layers.project+"/") else "Library · ")+unique[i].name,unique[i]]
	for pair in people.templates(root):
		sources["group/"+pair[0].get_file().get_basename()]=["Group · "+pair[1].body.name,pair[1]]
	jobs=roles.scan(root+"/jobs")
	events.clear()
	for file in Layers.files(root+"/events"):
		if file.get_extension()!="json" or file=="common.json":continue
		var e=JSON.parse_string(Layers.text(root+"/events/"+file))
		if e is Dictionary and e.get("name") is String:events[file.get_basename()]=e.name
	rides=[["","Lives in"],["taxi","Comes by taxi"]]
	Catalog.read_library()
	for id in Catalog.entries:
		if Catalog.entries[id].get("vehicle",{}).get("kind","") not in ["car","bike","motorbike"]:continue
		for variant in Catalog.entries[id].variants:rides.append([id+"/"+variant,Catalog.entries[id].title+" · "+variant.to_lower()])
	if not sources.has(source):source=sources.keys().front() if sources else ""

func roster():
	return board.doc.get("people",{})

func find_person(id):
	for f in board.doc.features:
		if f.id==id and f.kind=="Person":return f
	return {}

func create(key):
	if not sources.has(key):return
	var data=sources[key][1]
	var design
	if key.begins_with("unique/"):
		for id in roster():
			if roster()[id].source==key:
				select_person(id)
				app.notice("Already on this roster. Use Clone for another copy.")
				return
		var body=people.as_state(data,data.get("state",""))
		var wear=people.clothes(roles.Rules,outfits.catalogue,body,key.trim_prefix("unique/"))
		# The map only remembers where they are and what they do. The copy of their looks is a spare.
		add_record({"name":data.name,"source":key,"linked":true,"look":people.look(body),"appearance":people.looks_only(body),"personal":wear,"wear":wear.duplicate(),"staff":false,"job":"","team":""})
		app.changed()
		refresh()
		return
	else:design=people.sample(data,root)
	var personal=roles.Rules.choose(outfits.catalogue,design.wardrobe,design.model) if design.has("wardrobe") else {"tops":"tee_plain","bottoms":"shorts_plain"}
	design.erase("wardrobe")
	add_record({"name":design.name,"source":key,"appearance":design,"personal":personal,"wear":personal.duplicate(),"staff":false,"job":"","team":""})
	app.changed()
	refresh()

# A linked person is whoever their file says they are today.
func shown(record):
	if not record.get("linked",false) or not sources.has(record.source):return record
	var doc=sources[record.source][1]
	var start=record.get("state","") if record.get("state","") else doc.get("state","")
	var body=people.as_state(doc,start if doc.get("states",{}).has(start) else "")
	var out=record.duplicate()
	out.appearance=people.looks_only(body)
	if not record.get("renamed",false):out.name=doc.name
	if body.get("wardrobe",{}) and people.look(body)!=record.get("look",""):
		body.as=start
		out.personal=people.clothes(roles.Rules,outfits.catalogue,body,record.source.trim_prefix("unique/"))
		out.wear=out.personal
		var job=roles.resolve(jobs,jobs[record.job]) if jobs.has(record.job) else null
		if job:out.wear=roles.outfit(out.personal,job.uniform,roles.Rules.choose(outfits.catalogue,job.uniform,body.model))
	return out

# Give somebody on the map a file of their own in this project.
func keep(record):
	var stem=record.name.to_snake_case().validate_filename()
	if not stem or stem.begins_with("."):return app.notice("Give them a name first.")
	var id=stem
	var n=2
	while id in people.A.RESERVED or FileAccess.file_exists(Layers.project.path_join("people/"+id+".json")):
		id=stem+"_"+str(n)
		n+=1
	var doc=record.appearance.duplicate(true)
	doc.name=record.name.left(32)
	doc.wardrobe=people.only(record.personal)
	doc.merge({"about":{},"story":"","notes":"","lines":"","links":{},"states":{}},false)
	if not write_person(id,doc):return
	record.source="unique/"+id
	record.linked=true
	record.look=people.look(doc)
	app.changed()
	refresh()
	app.notice("%s now lives in %s/people/%s.json. Open them in Character Studio."%[doc.name,Layers.project.get_file(),id])

func write_person(id,doc)->bool:
	DirAccess.make_dir_recursive_absolute(Layers.project.path_join("people"))
	if not app.write_file(Layers.project.path_join("people/"+id+".json"),JSON.stringify(doc,"  ")+"\n"):return false
	Layers.use(Layers.project)
	reload_sources()
	return true

func copy_here(record):
	var id=record.source.trim_prefix("unique/")
	if write_person(id,sources[record.source][1]):
		refresh()
		app.notice("Copied to %s. The one in the library stays as it is."%Layers.project.get_file())

# Where somebody comes from and which version of them turns up.
func character(record):
	var linked:bool=record.get("linked",false) and sources.has(record.source)
	if record.get("linked",false) and not linked:app.label(self,"Their file is missing. Showing the last copy.",12)
	if linked:
		var doc=sources[record.source][1]
		var states=[""]+doc.get("states",{}).keys()
		if states.size()>1:
			var usual=doc.get("state","")
			var pick=app.option(self,states.map(func(s):return "Starts as · "+(s if s else (usual+" (from their file)" if usual else "their usual self"))),maxi(0,states.find(record.get("state",""))))
			pick.fit_to_longest_item=false
			pick.item_selected.connect(func(i):
				if states[i]:record.state=states[i]
				else:record.erase("state")
				app.changed())
		if Layers.project and sources[record.source][0].begins_with("Library"):
			app.button(self,"Copy to this project",copy_here.bind(record)).tooltip_text="Changes to the copy only affect this project"
		return
	if sources.has(record.source) and record.source.begins_with("unique/"):
		app.button(self,"Use their character file",func():
			record.linked=true
			record.look=""
			app.changed()
			refresh()).tooltip_text="This map has its own old copy of them. Follow the file instead."
	var b=app.button(self,"Save as a character",keep.bind(record))
	b.disabled=not Layers.project
	b.tooltip_text="Makes a file in this project's people folder, with room for a story, notes and dialogue" if Layers.project else "Choose a project at the top first"

func add_record(record):
	if not board.doc.has("people"):board.doc.people={}
	var title=record.name
	var n=2
	while roster().values().any(func(p):return p.name==record.name):
		record.name=title+" "+str(n)
		n+=1
	current=Plan.uid()
	board.doc.people[current]=record
	board.cancel()
	board.active=""

func select_person(id):
	board.cancel()
	current=id
	board.active=id if find_person(id) else ""
	board.queue_redraw()
	refresh()

func clone_person():
	add_record(roster()[current].duplicate(true))
	app.changed()
	refresh()

func set_job(record,key):
	board.cancel()
	record.job=key
	record.team=""
	record.wear=record.personal.duplicate()
	if key!="run_event":record.erase("event")
	elif not events.has(record.get("event","")) and events:
		# Somebody in just for this comes and goes. Everybody else has a bed downstairs.
		record.event=events.keys()[0]
		if not record.get("room",""):record.vehicle=record.get("vehicle","") if record.get("vehicle","") else "taxi"
	if key and not record.get("vehicle","") and not record.get("room",""):record.room=next_room()
	if jobs.has(key):
		var job=roles.resolve(jobs,jobs[key])
		if job:
			var uniform=roles.Rules.choose(outfits.catalogue,job.uniform,record.appearance.model)
			record.wear=roles.outfit(record.personal,job.uniform,uniform)
	app.changed()
	refresh()

# B1, B2 and so on, for rooms nobody has drawn yet. People can share one.
func next_room()->String:
	var n=1
	while roster().values().any(func(p):return p.get("room","").to_lower()=="b%d"%n):n+=1
	return "B%d"%n

# Which event, how they get here, and which room is theirs.
func work_life(record):
	if record.job=="run_event":
		var ids=events.keys()
		if ids.is_empty():app.label(self,"No events in assets_3d/events",12)
		else:
			var which=app.option(self,ids.map(func(k):return events[k]),ids.find(record.get("event","")))
			which.fit_to_longest_item=false
			which.tooltip_text="The event this person runs"
			which.item_selected.connect(func(i):
				record.event=ids[i]
				app.changed())
			if record.get("event","") not in ids:app.label(self,"Missing event · "+str(record.get("event","")),12)
	app.label(self,"Getting to work",12)
	var at=rides.find_custom(func(v):return v[0]==record.get("vehicle",""))
	var travel=app.option(self,rides.map(func(v):return v[1]),at)
	travel.fit_to_longest_item=false
	travel.tooltip_text="Paint a Car park and a Bike park in the overlays for people who drive or ride in"
	travel.item_selected.connect(func(i):
		record.vehicle=rides[i][0]
		if record.vehicle:record.erase("room")
		elif not record.get("room",""):record.room=next_room()
		app.changed()
		refresh())
	if at<0:app.label(self,"Missing vehicle · "+str(record.get("vehicle","")),12)
	if record.get("vehicle",""):return
	var row=HBoxContainer.new()
	add_child(row)
	app.label(row,"Room",12)
	var field=LineEdit.new()
	field.text=record.get("room","")
	field.placeholder_text=next_room()
	field.max_length=24
	field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	field.tooltip_text="Any name. Give two people the same one and they share it."
	row.add_child(field)
	var share=app.label(self,"",12)
	var tell=func():
		var with=roster().values().filter(func(p):return p!=record and record.get("room","") and p.get("room","")==record.room).map(func(p):return p.name)
		share.text="Shares with "+", ".join(with) if with else ""
		share.visible=share.text!=""
	tell.call()
	field.text_changed.connect(func(v):
		if v.strip_edges():record.room=v.strip_edges()
		else:record.erase("room")
		tell.call()
		app.changed())

func make_team(record):
	var title=jobs[record.job].name.strip_edges().left(32)
	var name_text=title+" zone"
	var n=2
	var existing=Plan.layers(board.doc).map(func(k):return k.to_lower())
	while name_text.to_lower() in existing:
		name_text=title+" "+str(n)+" zone"
		n+=1
	if not board.doc.has("overlays"):board.doc.overlays={}
	record.team=Plan.uid()
	board.doc.overlays[name_text]={"team_id":record.team,"job":record.job,"floor_tiles":{}}
	app.changed()
	paint(name_text)

func paint(key):
	board.overlays.key=key
	app.set_tool("Overlays")
	app.scroll.scroll_vertical=0

func rename_team(old,text):
	var title=text.strip_edges()
	if not title or title.length()>48:
		app.notice("Use a team name of 1–48 characters.")
		return
	for k in Plan.layers(board.doc):
		if k!=old and k.nocasecmp_to(title)==0:
			app.notice("That layer name is in use.")
			return
	var layers=board.doc.overlays
	var data=layers[old]
	layers.erase(old)
	layers[title]=data
	board.overlays.select_layer(app,title)
	app.changed()

func arm():
	if not board.shown("Person"):
		app.notice("Choose Everything to place people.")
		return
	board.cancel()
	board.tool="Select"
	board.person_id=current
	app.notice("Click to place "+roster()[current].name+" · Drag to turn · Right-click cancels")

func locate(id):
	var feature=find_person(id)
	if not feature:return
	board.active=id
	board.centre=Plan.points(feature)[0]
	board.zoom=clampf(board.zoom,65,115)
	board.queue_redraw()
	app.edit_view.update_camera()

func drop(candidate):
	board.cancel()
	current=candidate.id
	if find_person(current):
		pending=candidate
		camera_before=[board.centre,board.zoom,board.active]
		locate(current)
		dialog.dialog_text=roster()[current].name+" is here. Move this person?"
		dialog.popup_centered()
		# Keep the centre of the map visible while inspecting the old location.
		dialog.position.y=int(app.get_viewport_rect().size.y)-dialog.size.y-52
	else:place(candidate)

func resolve(choice):
	dialog.hide()
	if not pending:return
	board.centre=camera_before[0]
	board.zoom=camera_before[1]
	board.active=camera_before[2]
	app.edit_view.update_camera()
	board.queue_redraw()
	var candidate=pending
	pending={}
	if choice=="cancel":return
	if choice=="clone":
		add_record(roster()[current].duplicate(true))
		candidate.id=current
		candidate.name=roster()[current].name
	place(candidate)

func place(candidate):
	var old=find_person(candidate.id)
	if old:old.merge(candidate,true)
	else:board.doc.features.append(candidate)
	board.active=current
	app.changed()
	refresh()
	app.notice("Placed "+candidate.name)

func unplace():
	board.cancel()
	var f=find_person(current)
	if f:board.doc.features.erase(f)
	board.active=""
	app.changed()
	refresh()

func refresh():
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if not prepare():
		app.label(self,"Studio files unavailable")
		return
	var select=app.option(self,sources.values().map(func(v):return v[0]),sources.keys().find(source))
	select.fit_to_longest_item=false
	select.item_selected.connect(func(i):source=sources.keys()[i])
	app.button(self,"+ Add person",func():create(source)).disabled=not source
	app.button(self,"Read people again",func():
		Layers.use(Layers.project)
		reload_sources()
		clear_models()
		refresh()).tooltip_text="After changing somebody in Character Studio"
	var list=ItemList.new()
	list.custom_minimum_size.y=145
	add_child(list)
	if not roster().has(current):current=roster().keys().front() if roster() else ""
	for id in roster():
		var p=roster()[id]
		var index=list.add_item(("●  " if find_person(id) else "○  ")+shown(p).name)
		list.set_item_tooltip(index,id)
		if id==current:list.select(index)
	list.ensure_current_is_visible()
	list.item_selected.connect(func(i):select_person(roster().keys()[i]))
	list.item_activated.connect(func(i):locate(roster().keys()[i]))
	if not current:return
	var record=roster()[current]
	var identifier=LineEdit.new()
	identifier.text=current
	identifier.editable=false
	identifier.tooltip_text="Map person ID · select to copy"
	add_child(identifier)
	var caption=app.label(self,sources.get(record.source,[record.source])[0],12)
	caption.clip_text=true
	character(record)
	var title=LineEdit.new()
	title.text=shown(record).name
	title.max_length=48
	add_child(title)
	title.text_changed.connect(func(v):
		if not v.strip_edges():return
		record.name=v.strip_edges()
		if record.get("linked",false):record.renamed=true
		list.set_item_text(roster().keys().find(current),("●  " if find_person(current) else "○  ")+record.name)
		var f=find_person(current)
		if f:f.name=record.name
		app.changed())
	var staff=CheckBox.new()
	staff.text="Staff"
	staff.button_pressed=record.staff
	add_child(staff)
	staff.toggled.connect(func(on):
		record.staff=on
		set_job(record,""))
	if record.staff:
		var choices=[""]+jobs.keys()
		var job=app.option(self,["Choose job…"]+jobs.values().map(func(j):return j.name),choices.find(record.job))
		job.fit_to_longest_item=false
		job.item_selected.connect(func(i):set_job(record,choices[i]))
		if record.job and not jobs.has(record.job):app.label(self,"Missing job · "+record.job,12)
		if jobs.has(record.job):
			var keys=[""]
			var names=["Choose team zone…"]
			for name_text in board.doc.get("overlays",{}):
				var layer=board.doc.overlays[name_text]
				if layer.has("team_id") and layer.job==record.job:
					keys.append(layer.team_id)
					names.append(name_text)
			var team=app.option(self,names,keys.find(record.team))
			team.fit_to_longest_item=false
			team.item_selected.connect(func(i):
				record.team=keys[i]
				app.changed()
				refresh())
			if record.team in keys and record.team:app.button(self,"Paint team zone",paint.bind(names[keys.find(record.team)]))
			app.button(self,"+ New team zone",make_team.bind(record))
			work_life(record)
	var placed=not find_person(current).is_empty()
	app.button(self,"Place on map",arm)
	var row=HBoxContainer.new()
	add_child(row)
	app.button(row,"Find",func():locate(current)).disabled=not placed
	app.button(row,"Clone",clone_person)
	app.button(row,"Unplace",unplace).disabled=not placed
	app.button(self,"Remove from roster",func():
		app.guard_remove_person(current))

func figure(id):
	if not roster().has(id) or not prepare():return null
	var p=shown(roster()[id])
	var key=JSON.stringify([p.appearance,p.wear])
	if models.has(id) and models[id].key==key:return models[id].node.duplicate()
	var design=p.appearance.duplicate(true)
	if not people.A.valid(design):return null
	var stage=stage_script.new()
	stage.detail_mode="medium"
	var err=stage.load_body(root+"/characters/"+design.model+".json",design)
	var node=stage.origin
	if not err:
		stage.pose(idle,0.)
		var selected={}
		for slot in outfits.catalogue:
			if outfits.catalogue[slot].any(func(item):return item[2]==p.wear.get(slot)):selected[slot]=p.wear[slot]
		var look=outfits.book.resolve_recipe(roles.Rules.recipe(selected),outfits.library.items,outfits.attached_ids,outfits.jewel_ids)
		if look:
			outfits.dress({"body":stage,"preview":{},"layers":[],"bare_meshes":{},"identity":{"model":design.model,"appearance":design},"mind":{},"outfit":{}},look)
	for helper in [stage.camera,stage.overlay,stage.viewport,stage]:helper.free()
	if err:
		node.free()
		return null
	if models.has(id):models[id].node.free()
	models[id]={"node":node,"key":key}
	return node.duplicate()
