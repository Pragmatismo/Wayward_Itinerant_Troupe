extends Node
## Mount trusted repository scripts at their normal res:// paths. No generated
## copies in the checkout and no editor UI dependencies in the running scene.
var base:=ProjectSettings.globalize_path("res://").path_join("../../assets_3d").simplify_path()
var game
var pack_path:="user://runtime-%s.zip"%OS.get_process_id()

func _exit_tree():
	if FileAccess.file_exists(pack_path):DirAccess.remove_absolute(pack_path)

func pack(zip,dir,files,prefix:=""):
	for file in files:
		if file.get_extension() not in ["gd","tscn","gdshader"]:continue
		var path=base.path_join(dir).path_join(file)
		var data=FileAccess.get_file_as_bytes(path)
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
	var actor_files=["job_library.gd","chain.gd","temperament.gd","wardrobe_rules.gd","people_library.gd","tattoo_regions.gd","looks.gd","garment.gd","fabric.gdshader","outerwear_mesh.gd","jewellery.gd","tattoo_png.gd","hairstyles.gd","body_hair.gd","appearance.gd","skin.gdshader","interactions.gd","motion.gd","attachments.gd","prop_library.gd","stage.gd","ensemble.gd","bedding.gd","cloth.gd","cloth_heaps.gd","broadcast.gd","spa_water.gd","mud.gd","flex.gd","loft.gd","drape.gdshader"]
	var ok=pack(zip,"map_editor",map_files) and pack(zip,"map_editor/wall_kit",DirAccess.get_files_at(base+"/map_editor/wall_kit"),"wall_kit/") and pack(zip,"character_editor",actor_files) and pack(zip,"runtime",DirAccess.get_files_at(base+"/runtime"),"runtime/") and pack(zip,"runtime/guests",DirAccess.get_files_at(base+"/runtime/guests"),"runtime/guests/") and pack(zip,"runtime/talk",DirAccess.get_files_at(base+"/runtime/talk"),"runtime/talk/") and pack(zip,"runtime/events",DirAccess.get_files_at(base+"/runtime/events"),"runtime/events/") and pack(zip,"runtime/romance",DirAccess.get_files_at(base+"/runtime/romance"),"runtime/romance/") and pack(zip,"map_editor/brochure",DirAccess.get_files_at(base+"/map_editor/brochure"),"brochure/")
	zip.close()
	var loaded=ok and ProjectSettings.load_resource_pack(pack_path)
	return loaded

func _ready():
	if not FileAccess.file_exists("res://runtime/sandbox.gd") and not mount_runtime():
		push_error("Sunward needs the shared assets_3d folder.")
		get_tree().quit(1)
		return
	var script=load("res://runtime/sandbox.gd")
	if not script or not script.can_instantiate():
		get_tree().quit(1)
		return
	game=script.new()
	add_child(game)
	game.start(base,JSON.parse_string(FileAccess.get_file_as_string("res://game.json")))
	if not game.player:
		push_error("Could not start Sunward. Check game.json and the map files.")
		get_tree().quit(1)
		return
	if "--check" in OS.get_cmdline_user_args():
		var checks=load("res://check.gd").new()
		add_child(checks)
		checks.run(game)
