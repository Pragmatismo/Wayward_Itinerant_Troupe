extends RefCounted
## A map owns its pictures. Keep the encoded bytes out of the editor's JSON undo snapshots.
var images:Dictionary={}
var textures:Dictionary={}

func import_file(path:String)->String:
	var image:=Image.load_from_file(path)
	if image==null or image.is_empty():return ""
	var size:=image.get_size()
	# Fit the full image in a 3:2 mount. Avoid upscaling small originals.
	var unit:=mini(256,maxi(1,ceili(maxf(size.x/3.0,size.y/2.0))))
	var mount:=Vector2i(unit*3,unit*2)
	var ratio:=minf(1.0,minf(float(mount.x)/size.x,float(mount.y)/size.y))
	if ratio<1:
		image.resize(maxi(1,roundi(size.x*ratio)),maxi(1,roundi(size.y*ratio)),Image.INTERPOLATE_LANCZOS)
	image.convert(Image.FORMAT_RGBA8)
	var result:=Image.create(mount.x,mount.y,false,Image.FORMAT_RGBA8)
	result.fill(Color("eee5d3"))
	result.blend_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),(mount-image.get_size())/2)
	result.convert(Image.FORMAT_RGB8)
	var data:=Marshalls.raw_to_base64(result.save_jpg_to_buffer(.86))
	if data.is_empty():return ""
	var key:=data.sha256_text()
	images[key]=data
	return key

func used(doc:Dictionary)->Dictionary:
	var refs:={}
	for f in doc.features:
		if f.kind!="Wall":continue
		for it in f.inserts:
			var key=it.get("photo")
			if images.has(key):refs[key]=images[key]
	return refs

func texture(key:String)->Texture2D:
	if not images.has(key):return null
	var cached:Texture2D=textures[key].get_ref() if textures.has(key) else null
	if cached==null:
		var pic:=Image.new()
		if pic.load_jpg_from_buffer(Marshalls.base64_to_raw(images[key]))!=OK:return null
		pic.generate_mipmaps()
		cached=ImageTexture.create_from_image(pic)
		textures[key]=weakref(cached)
	return cached

func apply(fixture:MeshInstance3D,key:String):
	var picture:=texture(key)
	if picture==null:return
	# Only the print surface gets an override. Never mutate the library's shared mesh.
	for i in fixture.mesh.get_surface_count():
		var original:=fixture.mesh.surface_get_material(i) as StandardMaterial3D
		if original and original.albedo_texture:
			var mat:=original.duplicate() as StandardMaterial3D
			mat.albedo_texture=picture
			fixture.set_surface_override_material(i,mat)
