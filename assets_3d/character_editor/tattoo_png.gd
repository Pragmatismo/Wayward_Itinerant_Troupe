extends RefCounted
## Store the reduced artwork on each placement, never the path on the artist's computer.
const SIDE=256
const LOCAL="user://tattoos"
static var cache={}

static func decode(bytes,limit):
	if bytes.size()<33 or bytes.slice(0,8)!=PackedByteArray([137,80,78,71,13,10,26,10]):return null
	# Check the big-endian IHDR dimensions before decoding user artwork.
	var header=bytes.slice(16,24)
	header.reverse()
	var w=header.decode_u32(4)
	var h=header.decode_u32(0)
	if w<1 or h<1 or maxi(w,h)>limit or w*h>24000000:return null
	var img=Image.new()
	if img.load_png_from_buffer(bytes)!=OK:return null
	img.convert(Image.FORMAT_RGBA8)
	if img.detect_alpha()==Image.ALPHA_NONE or img.get_used_rect().size==Vector2i.ZERO:return null
	return img

static func read(path):
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>32000000:return {}
	var img=decode(f.get_buffer(f.get_length()),8192)
	if not img:return {}
	var scale=minf(1.,float(SIDE-4)/maxi(img.get_width(),img.get_height()))
	if scale<1.:
		img.resize(maxi(1,roundi(img.get_width()*scale)),maxi(1,roundi(img.get_height()*scale)),Image.INTERPOLATE_LANCZOS)
	img.fix_alpha_edges()
	return {"design":path.get_file().get_basename().left(60),"png":Marshalls.raw_to_base64(img.save_png_to_buffer())}

static func unpack(data):
	if not data is String or data.length()>400000:return null
	return decode(Marshalls.base64_to_raw(data),SIDE)

static func persist(stamp,folder):
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	var bytes=Marshalls.base64_to_raw(stamp.png)
	var stem=stamp.design.validate_filename()
	if not stem or stem.begins_with("."):stem="Tattoo"
	var path=folder.path_join(stem+".png")
	var i=2
	while FileAccess.file_exists(path):
		if FileAccess.get_file_as_bytes(path)==bytes:return true
		path=folder.path_join(stem+" "+str(i)+".png")
		i+=1
	var f=FileAccess.open(path,FileAccess.WRITE)
	if not f:return false
	f.store_buffer(bytes)
	f.flush()
	return f.get_error()==OK

# Cache by artwork only. Moving or rotating a tattoo must never rebuild the sheet.
static func atlas(images):
	if cache.has(images):return cache[images]
	var out=Image.create(SIDE*mini(images.size(),16),SIDE*ceili(images.size()/16.),false,Image.FORMAT_RGBA8)
	for i in images.size():
		var img=unpack(images[i])
		if not img:continue
		# Tiny flash should still fill the chosen placement size.
		var scale=float(SIDE-4)/maxi(img.get_width(),img.get_height())
		if scale>1.:
			img.resize(maxi(1,roundi(img.get_width()*scale)),maxi(1,roundi(img.get_height()*scale)))
		var at=Vector2i((i%16)*SIDE,int(i/16)*SIDE)+(Vector2i.ONE*SIDE-img.get_size())/2
		out.blit_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),at)
	out.generate_mipmaps()
	if cache.size()>=12:cache.erase(cache.keys()[0])
	cache[images]=ImageTexture.create_from_image(out)
	return cache[images]
