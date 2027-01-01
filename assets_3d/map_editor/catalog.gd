extends RefCounted
## The editor runs beside the canonical asset library. Models are loaded once per ID.
const Layers=preload("res://layers.gd")
const WallKit=preload("res://wall_kit/catalog.gd")
static var entries := {}
static var meshes := {}
static var swatches := {}
static var fallback := {"Region":"62bdb0","Floor":"a6a89a","Wall":"d1be9f","Object":"a5a3e1"}
static func read_library():
	if not entries.is_empty(): return
	scan(ProjectSettings.globalize_path("res://").path_join("../library").simplify_path())

	for title in WallKit.GROUPS["Wall items"]:
		var id:String=WallKit.ITEMS[title][0]
		if entries.has(id):continue
		var category:="decor/artwork" if "print" in id else "furniture/storage"
		entries[id]={"id":id,"title":title,"category":category,"placement":"wall","tags":["indoor","wall", "poster" if "print" in id else "storage"]}

# A different project may have its own versions of things.
static func reset():
	for cache in [entries,meshes,swatches,kit_textures]:cache.clear()
	read_library()

static func scan(folder: String):
	var dir := DirAccess.open(folder)
	if dir==null: return
	for sub in dir.get_directories(): scan(folder.path_join(sub))
	for file in dir.get_files():
		if file.get_extension()=="world":preload("res://world_data.gd").read(folder.path_join(file))
		if file.get_extension()=="kit":
			var kit:Dictionary=JSON.parse_string(Layers.text(folder.path_join(file)))
			kit.tint=kit.variants.values()[0].values()[0][0][1]
			# The hidden cells share the stamp tile geometry and differ only in print.
			for id in kit.get("stamp_textures",{}):
				var cell:=kit.duplicate(false)
				for field in ["stamp","stamp_textures","stamp_title"]:cell.erase(field)
				cell.id=id
				cell.texture=kit.stamp_textures[id]
				cell.stamp_only=true
				entries[id]=cell
			entries[kit.id]=kit
			continue
		if file.get_extension()!="json": continue
		var spec: Variant=JSON.parse_string(Layers.text(folder.path_join(file)))
		if not spec is Dictionary or not spec.has("model") or not spec.has("placement"): continue
		spec.category=folder.split("/library/")[-1]
		spec.path=Layers.at(folder.path_join(spec.model))
		spec.title=spec.get("display_name",str(spec.id).capitalize())
		spec.tint=spec.get("colour",legacy_tint(spec))
		entries[spec.id]=spec

static func legacy_tint(spec: Dictionary) -> String:
	var colours={"grass":"8fba61","meadow":"79ab53","sand":"eac586","cement":"c4beb2","stone":"e4ceaa","lagoon":"51b7ce","lagoon_deep":"297da9","clay":"dc8965","cream":"ffe5bd","brick":"b85b43","ivory":"fff2d9","blush":"f9ba9e","cedar":"a96741"}
	for mat in spec.materials:
		if colours.has(mat): return colours[mat]
	return "b7aa93"

static func options(placement: String) -> Array:
	var result := entries.keys().filter(func(k):return entries[k].placement==placement and not entries[k].get("stamp_only",false))
	result.sort_custom(func(a,b):
		var a_staff:bool=entries[a].has("family")
		if a_staff!=entries[b].has("family"): return a_staff
		return entries[a].title<entries[b].title)
	return result

static func appearance(f:Dictionary)->String:
	var id:String=f.get("model","")
	var spec:Dictionary=entries.get(id,{})
	if not spec.has("variants"):return id
	var variant:String=f.get("variant","")
	if not spec.variants.has(variant):variant=spec.variants.keys()[0]
	var states:Dictionary=spec.variants[variant]
	var state:String=f.get("state","")
	if not states.has(state):state=states.keys()[0]
	return "|".join([id,variant,state])

# Runtime and inspector share this operation. Position, variant, rotation and notes survive.
static func set_state(f:Dictionary,state:String)->bool:
	var spec:Dictionary=entries.get(f.get("model",""),{})
	if not spec.has("variants"):return false
	var variant:String=appearance(f).split("|")[1]
	if not spec.variants[variant].has(state):return false
	f.state=state
	set_rotation(f,f.get("rotation",0))
	return true

static func set_rotation(f:Dictionary,degrees:float):
	var model:=mesh(appearance(f))
	if model==null:return
	f.rotation=fposmod(degrees,360)
	var bounds:=Transform3D(Basis(Vector3.UP,deg_to_rad(f.rotation)),Vector3.ZERO)*model.get_aabb()
	f.width=2*maxf(absf(bounds.position.x),absf(bounds.end.x))
	f.depth=2*maxf(absf(bounds.position.z),absf(bounds.end.z))
	f.height=bounds.end.y

static func mesh(id: String) -> Mesh:
	if meshes.has(id): return meshes[id]
	var keys:=id.split("|")
	if keys.size()==3:
		var parts:Array=entries[keys[0]].variants[keys[1]][keys[2]]
		meshes[id]=preload("res://kit_mesh.gd").build(parts,kit_texture(keys[0],keys[1],keys[2]))
		return meshes[id]
	if not entries.has(id): return null
	if entries[id].has("variants"):return mesh(appearance({"model":id}))
	if entries[id].placement=="wall":
		var node:Node3D=load("res://wall_kit/"+id+".tscn").instantiate()
		var result:=ArrayMesh.new()
		for part in node.get_children():
			if part is MeshInstance3D:
				var st:=SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				st.set_material(part.mesh.surface_get_material(0))
				st.append_from(part.mesh,0,part.transform)
				st.commit(result)
		node.free()
		meshes[id]=result
		return result
	var gltf:=GLTFDocument.new()
	var state:=GLTFState.new()
	if gltf.append_from_file(entries[id].path,state)!=OK or state.get_meshes().is_empty(): return null
	var imported: ImporterMesh=state.get_meshes()[0].mesh
	meshes[id]=imported.get_mesh()
	return meshes[id]

static func tint(id: String) -> Color:
	return Color(entries.get(id,{}).get("tint","a5ac9e"))

static var kit_textures:={}
# Over everybody's heads: a roof, or a floor above. Seen from underneath, and otherwise in the way.
static func overhead(f:Dictionary)->bool:return entries.get(f.get("model",""),{}).get("overhead",false)

static func kit_texture(id:String,variant:="",state:="")->Texture2D:
	var data=entries[id].get("texture")
	var key:=id
	if data is Dictionary:
		key=id+"|"+variant+"|"+state
		data=data.get(variant+"|"+state,data.get(variant))
	if data==null:return null
	if not kit_textures.has(key):
		var image:=Image.new()
		var bytes:=Marshalls.base64_to_raw(data)
		if bytes.is_empty():return null
		var err:=image.load_png_from_buffer(bytes) if bytes[0]==137 else image.load_jpg_from_buffer(bytes)
		if err!=OK:return null
		image.generate_mipmaps()
		kit_textures[key]=ImageTexture.create_from_image(image)
	return kit_textures[key]

static func tile_texture(id: String) -> Texture2D:
	if swatches.has(id):return swatches[id]
	var result:Texture2D
	if entries.has(id) and entries[id].get("placement")=="surface" and entries[id].has("texture"):
		result=kit_texture(id)
	elif id.begins_with("staff_carpet"):
		var m:=mesh(id)
		if m!=null:
			var mat:=m.surface_get_material(0) as BaseMaterial3D
			if mat: result=mat.albedo_texture
	swatches[id]=result
	return result
