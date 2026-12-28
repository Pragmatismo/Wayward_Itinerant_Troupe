extends RefCounted
## Stickers and lettering, loaded once from assets_3d and shared by anything
## that needs them: the brochure today, planners and speech bubbles next.
const Layers=preload("res://layers.gd")
static var base:=""
static var pictures:={}
static var letters:={}

static func sticker(id:String,pixels:=192)->Texture2D:
	var key:="%s|%d"%[id,pixels]
	if not pictures.has(key):
		var image:=Image.new()
		var text:=Layers.text(base.path_join("stickers/"+id+".svg"))
		if text.is_empty() or image.load_svg_from_string(text,pixels/100.)!=OK:
			push_warning("No sticker called "+id)
			image=Image.create_empty(4,4,false,Image.FORMAT_RGBA8)
		image.generate_mipmaps()
		pictures[key]=ImageTexture.create_from_image(image)
	return pictures[key]

# "title" is chunky, "script" is handwriting, "body" is for reading.
static func font(kind:String)->Font:
	if not letters.has(kind):
		var file:=FontFile.new()
		file.data=Layers.bytes(base.path_join("fonts/"+{"title":"titan-one-latin-400-normal","script":"pacifico-latin-400-normal","body":"nunito-latin-800-normal"}[kind]+".woff2"))
		file.generate_mipmaps=true
		letters[kind]=file
	return letters[kind]
