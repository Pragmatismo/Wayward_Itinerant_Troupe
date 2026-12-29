extends Node
## Runs a project: a folder with a game.json in it, such as minigames/Sunward. Scripts and
## assets come straight from the repository. Nothing is copied into it.
##
##   godot --path sandbox                          the last one, or a list to choose from
##   godot --path sandbox -- --project=Sunward     by name, or the path of any folder
##   godot --path sandbox -- --projects            always show the list
const LAYERS="character_editor/layers.gd"
var base:=ProjectSettings.globalize_path("res://").path_join("../assets_3d").simplify_path()
var game
var project:=""
var Files
var pack_path:="user://runtime-%s.zip"%OS.get_process_id()

func _exit_tree():
	if FileAccess.file_exists(pack_path):DirAccess.remove_absolute(pack_path)

# A project can have its own version of a script too, in the same place as in assets_3d.
func pack(zip,dir,files,prefix:=""):
	for file in files:
		if file.get_extension() not in ["gd","tscn","gdshader"]:continue
		var path=base.path_join(dir).path_join(file)
		var own=project.path_join(dir).path_join(file)
		var data=FileAccess.get_file_as_bytes(own if FileAccess.file_exists(own) else path)
		if data.is_empty():
			push_error("Missing "+path)
			return false
		zip.start_file(prefix+file)
		zip.write_file(data)
		zip.close_file()
	return true

func mount_runtime():
	var zip:=ZIPPacker.new()
	if zip.open(pack_path)!=OK:return false
	var map_files=["world_data.gd","scenery.gd","jetty.gd","surf.gd","surf.gdshader","ceilings.gd","ceiling.gdshader","outside.gdshader","day_sky.gdshader","rain.gdshader","daylight.gd","preview.gd","catalog.gd","photos.gd","plan.gd","wall_system.gd","kit_mesh.gd","landscape.gd","floor_cut.gd","floor_mesh.gd","paint.gd","water.gdshader","basin.gdshader","marble.gdshader"]
	var actor_files=["layers.gd","job_library.gd","pastime_library.gd","chain.gd","temperament.gd","wardrobe_rules.gd","people_library.gd","tattoo_regions.gd","looks.gd","garment.gd","fabric.gdshader","outerwear_mesh.gd","jewellery.gd","tattoo_png.gd","hairstyles.gd","body_hair.gd","appearance.gd","skin.gdshader","interactions.gd","motion.gd","attachments.gd","prop_library.gd","stage.gd","ensemble.gd","bedding.gd","cloth.gd","cloth_heaps.gd","broadcast.gd","spa_water.gd","mud.gd","flex.gd","loft.gd","drape.gdshader"]
	var ok=pack(zip,"map_editor",map_files) and pack(zip,"map_editor/wall_kit",DirAccess.get_files_at(base+"/map_editor/wall_kit"),"wall_kit/") and pack(zip,"character_editor",actor_files) and pack(zip,"runtime",DirAccess.get_files_at(base+"/runtime"),"runtime/") and pack(zip,"runtime/guests",DirAccess.get_files_at(base+"/runtime/guests"),"runtime/guests/") and pack(zip,"runtime/talk",DirAccess.get_files_at(base+"/runtime/talk"),"runtime/talk/") and pack(zip,"runtime/events",DirAccess.get_files_at(base+"/runtime/events"),"runtime/events/") and pack(zip,"runtime/romance",DirAccess.get_files_at(base+"/runtime/romance"),"runtime/romance/") and pack(zip,"runtime/animals",DirAccess.get_files_at(base+"/runtime/animals"),"runtime/animals/") and pack(zip,"map_editor/brochure",DirAccess.get_files_at(base+"/map_editor/brochure"),"brochure/")
	zip.close()
	var loaded=ok and ProjectSettings.load_resource_pack(pack_path)
	return loaded

# Read straight from the library, before anything is mounted, to find the projects.
func _ready():
	if not FileAccess.file_exists(base.path_join(LAYERS)):
		push_error("The sandbox needs the shared assets_3d folder beside it.")
		get_tree().quit(1)
		return
	Files=GDScript.new()
	Files.source_code=FileAccess.get_file_as_string(base.path_join(LAYERS))
	Files.reload()
	Files.library=base
	var wanted:=""
	var ask:=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--project="):
			wanted=Files.find(arg.trim_prefix("--project="))
			if not wanted:push_warning("No project called "+arg.trim_prefix("--project="))
			ask=not wanted
		elif arg=="--projects":ask=true
	var all:Array=Files.projects()
	if not wanted and not ask:
		if "--check" in OS.get_cmdline_user_args():wanted=Files.find("Sunward")
		elif all.size()==1:wanted=all[0]
		else:
			wanted=Files.remembered()
			if wanted=="-":wanted=""
	if wanted:start(wanted)
	else:choose(all)

func choose(all:Array,why:=""):
	var page:=ColorRect.new()
	page.color=Color("172129")
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	var middle:=CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(middle)
	var col:=VBoxContainer.new()
	col.custom_minimum_size.x=520
	col.add_theme_constant_override("separation",12)
	middle.add_child(col)
	var title:=Label.new()
	title.text="Choose a project"
	title.add_theme_font_size_override("font_size",34)
	col.add_child(title)
	if why:
		var note:=Label.new()
		note.text=why
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		note.modulate=Color("ffb958")
		col.add_child(note)
	for folder in all:
		var c:Dictionary=Files.config(folder)
		var b:=Button.new()
		b.text=str(c.get("title",folder.get_file()))+"    ·    "+folder.get_file()
		b.tooltip_text=str(c.get("notes",""))
		b.custom_minimum_size.y=52
		b.pressed.connect(func():
			page.queue_free()
			start(folder))
		col.add_child(b)
	var dialog:=FileDialog.new()
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	dialog.filters=PackedStringArray(["game.json ; Project"])
	dialog.title="Open a project's game.json"
	page.add_child(dialog)
	dialog.file_selected.connect(func(path):
		page.queue_free()
		start(path.get_base_dir()))
	var other:=Button.new()
	other.text="Somewhere else…"
	other.pressed.connect(func():dialog.popup_centered_ratio(.7))
	col.add_child(other)

func failed(why:String):
	push_error(why)
	if DisplayServer.get_name()=="headless":get_tree().quit(1)
	else:choose(Files.projects(),why)

func start(folder:String):
	project=folder.simplify_path()
	var config:Dictionary=Files.config(project)
	if config.is_empty():return failed("game.json in %s cannot be read."%project.get_file())
	if config.maps.is_empty():return failed("%s has no maps yet. Save one in its maps folder."%project.get_file())
	for id in config.maps:
		if not FileAccess.file_exists(config.maps[id].path):return failed("%s is missing the map %s."%[project.get_file(),config.maps[id].file])
	if not FileAccess.file_exists("res://runtime/sandbox.gd") and not mount_runtime():return failed("The shared scripts could not be loaded.")
	var layers=load("res://layers.gd")
	layers.library=base
	layers.use(project)
	Files.remember(project)
	var script=load("res://runtime/sandbox.gd")
	if not script or not script.can_instantiate():return failed("The sandbox script has a mistake in it.")
	get_window().title=str(config.title)
	game=script.new()
	add_child(game)
	game.start(base,config)
	if not game.player:
		push_error("Could not start %s. Check game.json and the map files."%project.get_file())
		get_tree().quit(1)
		return
	if "--check" in OS.get_cmdline_user_args():
		var checks=load("res://check.gd").new()
		add_child(checks)
		checks.run(game)

# Scripts stay mounted, so another project needs a fresh start.
func switch(folder:String):
	Files.remember(folder)
	if EngineDebugger.is_active():
		game.note("Press F5 in Godot again to start "+folder.get_file())
		return
	OS.set_restart_on_exit(true,PackedStringArray(["--path",ProjectSettings.globalize_path("res://"),"--","--project="+folder]))
	get_tree().quit()
