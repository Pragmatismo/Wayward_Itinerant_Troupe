extends Node
## Runs a project: a folder with a game.json in it, such as minigames/Sunward. Scripts and
## assets come straight from the repository. Nothing is copied into it.
##
##   godot --path sandbox                          the last one, or a list to choose from
##   godot --path sandbox -- --project=Sunward     by name, or the path of any folder
##   godot --path sandbox -- --projects            always show the list
const LAYERS="character_editor/layers.gd"
const MOUNT="runtime/mount.gd"
var base:=ProjectSettings.globalize_path("res://").path_join("../assets_3d").simplify_path()
var game
var project:=""
var Files
var Mount

func _exit_tree():
	if Mount:Mount.tidy()

# Read straight from the library, before anything is mounted, to find the projects.
func _ready():
	if not FileAccess.file_exists(base.path_join(LAYERS)):
		push_error("The sandbox needs the shared assets_3d folder beside it.")
		get_tree().quit(1)
		return
	Files=script(LAYERS)
	Mount=script(MOUNT)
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

func script(path:String)->GDScript:
	var s:=GDScript.new()
	s.source_code=FileAccess.get_file_as_string(base.path_join(path))
	s.reload()
	return s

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
	if not FileAccess.file_exists("res://runtime/sandbox.gd") and not Mount.all(base,project):return failed("The shared scripts could not be loaded.")
	var layers=load("res://layers.gd")
	layers.library=base
	layers.use(project)
	Files.remember(project)
	var world=load("res://runtime/sandbox.gd")
	if not world or not world.can_instantiate():return failed("The sandbox script has a mistake in it.")
	get_window().title=str(config.title)
	game=world.new()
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
