extends Node
## Starts the game, and gets from the party to a stage and back again. The shared world comes
## straight from assets_3d and the maps from whichever project a level names, so work on the hotel
## is here the next time this is run.
##
##   godot --path minigames/WaywardMonkeys                       the title
##   godot --path minigames/WaywardMonkeys -- --level=hotel      a file from levels/, with no story
##   godot --path minigames/WaywardMonkeys -- --stage=2          straight into the second stage
##   godot --path minigames/WaywardMonkeys -- --party=prep --stage=2
##   godot --path minigames/WaywardMonkeys -- --party=debrief --stage=2 --seconds=80
var base:=ProjectSettings.globalize_path("res://").path_join("../../assets_3d").simplify_path()
var Files
var Mount
var game
var cover:ColorRect
var words:Label
var saga                 # saga.gd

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
	if not prepare():return failed("The shared scripts could not be loaded.")
	saga=load("res://saga.gd").new()
	saga.open(saga.names()[0])
	var said:={}
	for arg in OS.get_cmdline_user_args():
		var b:PackedStringArray=arg.trim_prefix("--").split("=")
		said[b[0]]=b[1] if b.size()>1 else ""
	var checking:=said.has("check")
	var n:=clampi(int(said.get("stage","1"))-1,0,saga.stages.size()-1)
	if said.has("party"):
		var wearing:Array=saga.stages[n].wants.map(func(w):return saga.named(w.show))
		await party({"kind":said.party,"stage":n,"seconds":float(said.get("seconds",saga.stages[n].medals.gold)),"wearing":wearing})
	elif said.has("stage"):await stage(n)
	elif said.has("level") or checking:await start(said.get("level","playground"))
	else:await party({"kind":"title"})
	if game and checking:
		var checks=load("res://check.gd").new()
		add_child(checks)
		checks.run(self)

# Everything shared, once, before anything that needs it is read.
func prepare()->bool:
	if FileAccess.file_exists("res://runtime/sandbox.gd"):return true
	for dir in DirAccess.get_directories_at("res://worlds"):
		var w=JSON.parse_string(FileAccess.get_file_as_string("res://worlds/%s/world.json"%dir)) if FileAccess.file_exists("res://worlds/%s/world.json"%dir) else null
		if w is Dictionary:return Mount.all(base,Files.find(w.level.project))
	return Mount.all(base)

static func levels()->Array:
	var out:=[]
	for file in DirAccess.get_files_at("res://levels"):
		var d=JSON.parse_string(FileAccess.get_file_as_string("res://levels/"+file))
		if d is Dictionary:out.append([file.get_basename(),d])
	return out

func start(id:String):
	var level=JSON.parse_string(FileAccess.get_file_as_string("res://levels/%s.json"%id))
	if not level is Dictionary:return failed("There is no level called %s."%id)
	await run(level)

func stage(n:int):await run(saga.level(n))
func party(scene:Dictionary):await run(saga.party(scene))

func run(level:Dictionary):
	words.text=level.title if level.get("scene",{}).is_empty() else ""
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
	# A map of this game's own.
	if level.has("file"):config.maps[level.map]={"name":level.title,"file":level.file.get_file(),"path":ProjectSettings.globalize_path(level.file)}
	if not config.maps.has(level.map):return failed("%s has no map called %s."%[level.project,level.map])
	var layers=load("res://layers.gd")
	layers.library=base
	layers.use(project)
	config.start=level.map
	config.maps[level.map].spawn=level.start
	game=load(level.get("script","res://play.gd")).new()
	add_child(game)
	game.begin(self,level,config)
	if not game.world:return failed("That map could not be opened.")
	cover.hide()

func failed(why:String):
	push_error(why)
	words.text=why
	cover.show()
	if DisplayServer.get_name()=="headless":get_tree().quit(1)
