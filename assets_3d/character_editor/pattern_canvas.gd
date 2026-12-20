extends Control
## Edit one face at a time. Snapshots store only the affected panel.
signal changed
signal sampled(c:Color)
const TOOLS=["Brush","Line","Text","Stamp","Eraser","Recolour"]
var image:Image
var texture:ImageTexture
var tool="Brush"
var colour=Color("ffad42")
var diameter=14
var words="SUNWARD"
var stamp:Image
var mark:Image
var ghost:ImageTexture
var side=0
var pages=[]
var wraps=[]
var atlas:Image
var inset=0
var split=0
var history=[]
var future=[]
var drawing=false
var start:Vector2i
var previous:Vector2i
var hover=Vector2(-1,-1)
var magnification=1.
var pan=Vector2.ZERO

func _ready():
	mouse_default_cursor_shape=CURSOR_CROSS
	mouse_exited.connect(func():
		hover=Vector2(-1,-1)
		queue_redraw())

func begin(img,item):
	history.clear()
	future.clear()
	drawing=false
	reset_view()
	image=img
	texture=ImageTexture.create_from_image(img)
	side=0
	pages.clear()
	wraps.clear()
	atlas=img
	if item.family=="outer":
		image=img.duplicate()
		attached_pages(item.slot,item.shape)
	inset=0 if item.family in ["tee","pyjamas","crop"] else 110
	split=0
	if item.family in ["yoga","shorts","socks","pyjamas"]:
		split=maxi(1,450-preload("res://garment.gd").ROWS[item.family][0])
	tool="Brush"
	queue_redraw()

# The mesh UVs wrap around each shell. Shift the seam to the side in
# the working copy, then undo the exact pixel permutation for rendering
# and saving. No resampling or migration of existing designs.
func shift_strip(src,dst,rect,delta):
	var cut=posmod(delta,rect.size.x)
	var width=rect.size.x-cut
	dst.blit_rect(src,Rect2i(rect.position,Vector2i(width,rect.size.y)),rect.position+Vector2i(cut,0))
	dst.blit_rect(src,Rect2i(rect.position+Vector2i(width,0),Vector2i(cut,rect.size.y)),rect.position)

func wrap_faces(rect,offset,prefix=""):
	wraps.append([rect,offset])
	shift_strip(atlas,image,rect,offset)
	for i in 2:
		var face=Rect2i(rect.position+Vector2i(i*256,0),Vector2i(256,rect.size.y))
		pages.append([prefix+["Front","Back"][i],face,PI*i])

func attached_pages(slot,shape):
	var first=Rect2i(0,0,512,512)
	match slot:
		"legs":wrap_faces(first,-128)
		"body":
			wrap_faces(first,128)
			wrap_faces(Rect2i(512,0,512,172),128,"R sleeve · ")
			wrap_faces(Rect2i(512,172,512,172),128,"L sleeve · ")
			pages.append(["Trim",Rect2i(512,344,512,80 if shape=="varsity" else 168),0.])
		"head":
			wrap_faces(first,128)
			if shape=="cap":pages.append(["Button",Rect2i(512,0,512,80),0.])
		"feet":
			pages=[["Right",first,0.],["Left",Rect2i(512,0,512,512),0.]]

func atlas_hit(at):
	for wrap in wraps:
		var rect=wrap[0]
		if rect.has_point(at):
			at.x=rect.position.x+posmod(at.x-rect.position.x+wrap[1],rect.size.x)
			break
	for i in pages.size():
		if pages[i][1].has_point(at):return {"side":i,"at":at,"arm":false}
	return {}

func page_yaw():
	return pages[side][2] if pages else PI*side

func region():
	if pages:return pages[side][1]
	return Rect2i(side*512+inset,0,512-2*inset,image.get_height())

func area():
	var dims=Vector2(region().size)
	var scale_factor=magnification*maxf(.01,minf((size.x-12)/dims.x,(size.y-12)/dims.y))
	return Rect2((size-dims*scale_factor)*.5+pan,dims*scale_factor)

func reset_view():
	magnification=1.
	pan=Vector2.ZERO
	queue_redraw()

func move_view(offset):
	var limit=((area().size-size)*.5).max(Vector2.ZERO)
	pan=(pan+offset).clamp(-limit,limit)
	queue_redraw()

func zoom_at(point,ratio):
	var old=magnification
	magnification=clampf(old*ratio,1.,6.)
	move_view((point-size*.5-pan)*(1.-magnification/old))

func _draw():
	if not image:return
	var dest=area()
	var zoom=dest.size.x/region().size.x
	draw_rect(Rect2(Vector2.ZERO,size),Color("121c23"))
	draw_rect(dest,Color("42545c"))
	var visible_rect=dest.intersection(Rect2(Vector2.ZERO,size))
	for row in range(floori((visible_rect.position.y-dest.position.y)/12),ceili((visible_rect.end.y-dest.position.y)/12)):
		var first_col=floori((visible_rect.position.x-dest.position.x)/12)
		for col in range(first_col+(row+first_col)%2,ceili((visible_rect.end.x-dest.position.x)/12),2):
			var at=dest.position+Vector2(col,row)*12
			draw_rect(Rect2(at,(dest.end-at).min(Vector2(12,12))),Color("384850"))
	draw_texture_rect_region(texture,dest,region())
	if split:
		draw_dashed_line(dest.position+Vector2(dest.size.x*.5,split*zoom),dest.end-Vector2(dest.size.x*.5,0),Color("95ffffff"),1.,5.)
	draw_rect(dest,Color("65858c"),false)
	if not dest.has_point(hover):return
	if tool in ["Text","Stamp"] and ghost and not drawing:
		var extent=ghost.get_size()*zoom
		draw_texture_rect(ghost,Rect2(hover-extent*.5,extent),false,Color(1,1,1,.72))
	elif tool in ["Brush","Line","Eraser"]:
		draw_circle(hover,diameter*.5*zoom,Color.BLACK,false,2.)
		draw_circle(hover,diameter*.5*zoom,Color.WHITE,false,1.)

func pixel(at):
	var rect=region()
	var uv=(at-area().position)/area().size
	return rect.position+Vector2i(uv*Vector2(rect.size)).clamp(Vector2i.ZERO,rect.size-Vector2i.ONE)

func _gui_input(event):
	if not image:return
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_at(event.position,1.25 if event.button_index==MOUSE_BUTTON_WHEEL_UP else .8)
			accept_event()
		elif event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
			drawing=false
			queue_redraw()
		elif event.pressed and area().has_point(event.position):
			var at=pixel(event.position)
			if event.button_index==MOUSE_BUTTON_RIGHT:
				var c=image.get_pixelv(at)
				if c.a>0:sampled.emit(c)
			elif event.button_index==MOUSE_BUTTON_LEFT:press(at)
	elif event is InputEventMouseMotion:
		hover=event.position
		if event.button_mask&MOUSE_BUTTON_MASK_MIDDLE:move_view(event.relative)
		elif drawing and event.button_mask&MOUSE_BUTTON_MASK_LEFT:drag(pixel(hover))
		queue_redraw()

func snapshot(both=false):
	var rect=Rect2i(Vector2i.ZERO,image.get_size()) if both else region()
	return [rect,image.get_region(rect),side]

func restore(src,dst):
	if not src:return
	drawing=false
	var step=src.pop_back()
	side=step[2]
	dst.append(snapshot(step[0].size.x==1024))
	image.blit_rect(step[1],Rect2i(Vector2i.ZERO,step[0].size),step[0].position)
	refresh()

func refresh():
	if pages:
		atlas.copy_from(image)
		for wrap in wraps:shift_strip(image,atlas,wrap[0],-wrap[1])
	texture.update(atlas)
	queue_redraw()
	changed.emit()

func press(at,both=false):
	if tool in ["Stamp","Text"] and not mark:return
	history.append(snapshot(both or tool=="Recolour"))
	if history.size()>16:history.pop_front()
	future.clear()
	start=at
	previous=at
	if tool=="Recolour":
		replace_colour(image.get_pixelv(at))
		refresh()
		return
	drawing=true
	drag(at)

func drag(at,upload=true):
	if tool in ["Line","Stamp","Text"]:
		var step=history.back()
		image.blit_rect(step[1],Rect2i(Vector2i.ZERO,step[0].size),step[0].position)
	if tool in ["Stamp","Text"]:
		var origin=at-mark.get_size()/2
		var crop=Rect2i(origin,mark.get_size()).intersection(region())
		image.blend_rect(mark,Rect2i(crop.position-origin,crop.size),crop.position)
	else:
		var a=start if tool=="Line" else previous
		var count=maxi(1,ceili(Vector2(a).distance_to(at)/maxf(1.,diameter*.15)))
		for i in range(count+1):
			dab(Vector2i(Vector2(a).lerp(at,float(i)/count).round()))
	previous=at
	if upload:refresh()

func dab(at):
	var radius=diameter*.5
	var bounds=region()
	var ink=Color.TRANSPARENT if tool=="Eraser" else colour
	for dy in range(-floori(radius),floori(radius)+1):
		var dx=floori(sqrt(radius*radius-dy*dy))
		var line=Rect2i(at.x-dx,at.y+dy,dx*2+1,1).intersection(bounds)
		if line.has_area():image.fill_rect(line,ink)

func replace_colour(source):
	if source.a<.01:return
	var data=image.get_data()
	var find=source.to_rgba32()
	var paint=colour.to_rgba32()
	for i in range(0,data.size(),4):
		if data[i+3]>0 and data[i]==((find>>24)&255) and data[i+1]==((find>>16)&255) and data[i+2]==((find>>8)&255):
			data[i]=(paint>>24)&255
			data[i+1]=(paint>>16)&255
			data[i+2]=(paint>>8)&255
	image.set_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8,data)

func update_mark():
	mark=null
	ghost=null
	if tool=="Stamp" and stamp:
		mark=stamp.duplicate()
		var scale_factor=float(diameter)/maxi(mark.get_width(),mark.get_height())
		mark.resize(maxi(1,roundi(mark.get_width()*scale_factor)),maxi(1,roundi(mark.get_height()*scale_factor)),Image.INTERPOLATE_LANCZOS)
	elif tool=="Text" and not words.strip_edges().is_empty():
		mark=lettering(words.to_upper(),colour,diameter)
	if mark:ghost=ImageTexture.create_from_image(mark)
	queue_redraw()

func load_stamp(path):
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>32000000:return false
	var bytes=file.get_buffer(file.get_length())
	if bytes.size()<33 or bytes.slice(0,8)!=PackedByteArray([137,80,78,71,13,10,26,10]):return false
	var dims=bytes.slice(16,24)
	dims.reverse()
	var w=dims.decode_u32(4)
	var h=dims.decode_u32(0)
	if w<1 or h<1 or maxi(w,h)>8192 or w*h>24000000:return false
	var img=Image.new()
	if img.load_png_from_buffer(bytes)!=OK:return false
	img.convert(Image.FORMAT_RGBA8)
	if not img.get_used_rect().has_area():return false
	img.fix_alpha_edges()
	if maxi(w,h)>512:
		var ratio=512./maxi(w,h)
		img.resize(maxi(1,roundi(w*ratio)),maxi(1,roundi(h*ratio)),Image.INTERPOLATE_LANCZOS)
	stamp=img
	update_mark()
	return true

# Small block lettering for sports numbers, band names and souvenir prints.
# Seven 5-bit scan lines per glyph, independent of installed system fonts.
const FONT={
	"A":"0e11111f111111","B":"1e11111e11111e","C":"0f10101010100f","D":"1e11111111111e",
	"E":"1f10101e10101f","F":"1f10101e101010","G":"0f10101711110f","H":"1111111f111111",
	"I":"1f04040404041f","J":"0702020212120c","K":"11121418141211","L":"1010101010101f",
	"M":"111b1515111111","N":"11191513111111","O":"0e11111111110e","P":"1e11111e101010",
	"Q":"0e11111115120d","R":"1e11111e141211","S":"0f10100e01011e","T":"1f040404040404",
	"U":"1111111111110e","V":"11111111110a04","W":"11111115151b11","X":"11110a040a1111",
	"Y":"11110a04040404","Z":"1f01020408101f","0":"0e11131519110e","1":"040c040404040e",
	"2":"0e11010204081f","3":"1e01010e01011e","4":"02060a121f0202","5":"1f10101e01011e",
	"6":"0e10101e11110e","7":"1f010204080808","8":"0e11110e11110e","9":"0e11110f01010e",
	" ":"00000000000000","!":"04040404040004","-":"0000001f000000","?":"0e110102040004",
	".":"00000000000606","'":"04040000000000","&":"0c12140815120d","/":"01010204081010"
}

static func lettering(text,ink,height):
	var img=Image.create(text.length()*6-1,7,false,Image.FORMAT_RGBA8)
	for i in text.length():
		var glyph=FONT.get(text[i],FONT["?"])
		for row in 7:
			var bits=glyph.substr(row*2,2).hex_to_int()
			for col in 5:
				if bits&(16>>col):img.set_pixel(i*6+col,row,ink)
	img.resize(maxi(1,roundi(img.get_width()*height/7.)),height,Image.INTERPOLATE_NEAREST)
	return img
