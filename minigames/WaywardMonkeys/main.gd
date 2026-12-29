extends Node
## Starts the game. The shared world comes straight from assets_3d and the maps from whichever
## project a level names, so work on the hotel is here the next time this is run.
##
##   godot --path minigames/WaywardMonkeys                       the playground
##   godot --path minigames/WaywardMonkeys -- --level=hotel      another file from levels/
const FIRST:="playground"
var base:=ProjectSettings.globalize_path("res://").path_join("../../assets_3d").simplify_path()
var Files
var Mount
var game
var cover:ColorRect
var words:Label

func _exit_tree():
	if Mount:Mount.tidy()

func script(path:String)->GDScript:
	var s:=GDScript.new()
	s.source_code=FileAccess.get_file_as_string(base.path_join(path))
	s.reload()
	return s

func _ready():
	if not FileAccess.file_exists(base.path_join("runtime/mount.gd")):
		push_error("Wayward Monkeys needs the shared assets_3d folder, two folders up.")
		get_tree().quit(1)
		return
	Files=script("character_editor/layers.gd")
	Files.library=base
	Mount=script("runtime/mount.gd")
	var layer:=CanvasLayer.new()
	layer.layer=20
	add_child(layer)
	cover=ColorRect.new()
	cover.color=Color("1d2a22")
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cover)
	words=Label.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size",30)
	cover.add_child(words)
	var id:=FIRST
	for arg in OS.get_cmdline_user_args():if arg.begins_with("--level="):id=arg.trim_prefix("--level=")
	await start(id)
	if game and "--check" in OS.get_cmdline_user_args():
		var checks=load("res://check.gd").new()
		add_child(checks)
		checks.run(self)

static func levels()->Array:
	var out:=[]
	for file in DirAccess.get_files_at("res://levels"):
		var d=JSON.parse_string(FileAccess.get_file_as_string("res://levels/"+file))
		if d is Dictionary:out.append([file.get_basename(),d])
	return out

func start(id:String):
	var level=JSON.parse_string(FileAccess.get_file_as_string("res://levels/%s.json"%id))
	if not level is Dictionary:return failed("There is no level called %s."%id)
	words.text=level.title
	cover.show()
	# Let that be seen before the work starts.
	await get_tree().process_frame
	await get_tree().process_frame
	if game:
		game.free()
		game=null
	var project:String=Files.find(level.project)
	if not project:return failed("There is no project called %s."%level.project)
	var config:Dictionary=Files.config(project)
	if not config.maps.has(level.map):return failed("%s has no map called %s."%[level.project,level.map])
	if not FileAccess.file_exists("res://runtime/sandbox.gd") and not Mount.all(base,project):return failed("The shared scripts could not be loaded.")
	var layers=load("res://layers.gd")
	layers.library=base
	layers.use(project)
	config.start=level.map
	config.maps[level.map].spawn=level.start
	game=load("res://play.gd").new()
	add_child(game)
	game.begin(self,level,config)
	if not game.monkey:return failed("That map could not be opened.")
	cover.hide()

func failed(why:String):
	push_error(why)
	words.text=why
	cover.show()
	if DisplayServer.get_name()=="headless":get_tree().quit(1)
