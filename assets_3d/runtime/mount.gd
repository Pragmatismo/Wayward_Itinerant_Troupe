extends RefCounted
## Makes the shared scripts available inside a Godot project, straight from assets_3d. Nothing
## is copied into the project. Each game reads this file itself, because nothing is mounted yet:
##
##   var Mount:=GDScript.new()
##   Mount.source_code=FileAccess.get_file_as_string(base.path_join("runtime/mount.gd"))
##   Mount.reload()
##   Mount.all(base,own)
##
## own is a folder that may have its own version of a script, in the same place as in assets_3d.
const MAP:=["world_data.gd","scenery.gd","jetty.gd","surf.gd","surf.gdshader","ceilings.gd","ceiling.gdshader","tower.gd","tower.gdshader","outside.gdshader","day_sky.gdshader","rain.gdshader","daylight.gd","preview.gd","catalog.gd","photos.gd","plan.gd","wall_system.gd","kit_mesh.gd","landscape.gd","floor_cut.gd","floor_mesh.gd","paint.gd","water.gdshader","basin.gdshader","marble.gdshader","clipped.gdshader"]
const PEOPLE:=["layers.gd","job_library.gd","pastime_library.gd","chain.gd","temperament.gd","wardrobe_rules.gd","people_library.gd","tattoo_regions.gd","looks.gd","garment.gd","fabric.gdshader","outerwear_mesh.gd","seawear.gd","partywear.gd","mallwear.gd","jewellery.gd","tattoo_png.gd","hairstyles.gd","body_hair.gd","appearance.gd","skin.gdshader","interactions.gd","motion.gd","attachments.gd","prop_library.gd","stage.gd","ensemble.gd","bedding.gd","cloth.gd","cloth_heaps.gd","broadcast.gd","spa_water.gd","mud.gd","flex.gd","loft.gd","drape.gdshader"]
# Folders taken whole, and what they are called inside the project.
const FOLDERS:={"map_editor/wall_kit":"wall_kit/","runtime":"runtime/","runtime/guests":"runtime/guests/","runtime/talk":"runtime/talk/","runtime/events":"runtime/events/","runtime/romance":"runtime/romance/","runtime/animals":"runtime/animals/","runtime/water":"runtime/water/","map_editor/brochure":"brochure/"}

static func file()->String:return "user://runtime-%s.zip"%OS.get_process_id()

# Call when the game closes.
static func tidy():
	for path in ["res://appearance.gd","res://runtime/holds.gd"]:if ResourceLoader.exists(path):load(path).drop_everything()
	if FileAccess.file_exists(file()):DirAccess.remove_absolute(file())

static func pack(zip:ZIPPacker,base:String,own:String,dir:String,files,prefix:="")->bool:
	for name in files:
		if name.get_extension() not in ["gd","tscn","gdshader"]:continue
		var path:=base.path_join(dir).path_join(name)
		var mine:=own.path_join(dir).path_join(name)
		var data:=FileAccess.get_file_as_bytes(mine if own and FileAccess.file_exists(mine) else path)
		if data.is_empty():
			push_error("Missing "+path)
			return false
		zip.start_file(prefix+name)
		zip.write_file(data)
		zip.close_file()
	return true

static func all(base:String,own:="")->bool:
	var zip:=ZIPPacker.new()
	if zip.open(file())!=OK:return false
	var ok:=pack(zip,base,own,"map_editor",MAP) and pack(zip,base,own,"character_editor",PEOPLE)
	for dir in FOLDERS:ok=ok and pack(zip,base,own,dir,DirAccess.get_files_at(base.path_join(dir)),FOLDERS[dir])
	zip.close()
	return ok and ProjectSettings.load_resource_pack(file())
