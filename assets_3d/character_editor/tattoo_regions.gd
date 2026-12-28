extends RefCounted
## A 1 cm grid in neutral body coordinates, shared by both frames.
## Flatten Z into rows to match the preview shader.
const Layers=preload("res://layers.gd")
const A=preload("res://appearance.gd")
const PRESETS=["Clear","Upper arms","Arms","Back","Legs","Arms and legs","Full body"]
const ORIGIN=Vector3(48,0,24)
const WIDTH=96
const DEPTH=48
const HEIGHT=192
const TILE=8
static var surfaces={}
static var colour_art=[]
var grid=Image.create(WIDTH*TILE,HEIGHT*DEPTH/TILE,false,Image.FORMAT_L8)
var texture:ImageTexture
var options={}
var preset=1

static func cell(p):
	return Vector3i((p*100.+ORIGIN).floor())

static func index(c):
	return Vector2i(c.x+(c.z%TILE)*WIDTH,c.y+int(c.z/TILE)*HEIGHT)

func enabled(p):
	var c=cell(p)
	if c.x<0 or c.x>=WIDTH or c.y<0 or c.y>=HEIGHT or c.z<0 or c.z>=DEPTH:return false
	return grid.get_pixelv(index(c)).r>.5

func upload():
	if texture:texture.update(grid)
	else:texture=ImageTexture.create_from_image(grid)

func fill(which):
	preset=which
	grid.fill(Color.BLACK)
	for z in DEPTH:
		for y in range(8,155):
			var x=18 if y>131 else 20
			var left=index(Vector3i(0,y,z))
			if which==6 or (which==3 and z<23 and y>=99 and y<=144):
				grid.fill_rect(Rect2i(left+Vector2i(48-x,0),Vector2i(x*2,1)),Color.WHITE)
			if (which in [1,2,5,6]) and y>= (117 if which==1 else 91) and y<=145:
				for start in [0,48+x]:
					grid.fill_rect(Rect2i(left+Vector2i(start,0),Vector2i(48-x,1)),Color.WHITE)
			if which in [4,5] and y<81:
				grid.fill_rect(Rect2i(left+Vector2i(29,0),Vector2i(38,1)),Color.WHITE)
	upload()

func paint(p,radius,on):
	var center=cell(p)
	preset=-1
	for z in range(maxi(0,center.z-radius),mini(DEPTH,center.z+radius+1)):
		for y in range(maxi(0,center.y-radius),mini(HEIGHT,center.y+radius+1)):
			var delta=radius*radius-(z-center.z)**2-(y-center.y)**2
			if delta<0:continue
			var dx=floori(sqrt(delta))
			var x=maxi(0,center.x-dx)
			var width=mini(WIDTH,center.x+dx+1)-x
			if width>0:grid.fill_rect(Rect2i(index(Vector3i(x,y,z)),Vector2i(width,1)),Color.WHITE if on else Color.BLACK)
	upload()

func configure(settings):
	options={"chance":0,"maximum":4,"more":35,"mono":true,"colour":true}
	for key in options:options[key]=settings.get(key,options[key])
	if settings.has("mask"):
		var image=Image.new()
		if image.load_png_from_buffer(Marshalls.base64_to_raw(settings.mask))==OK and image.get_size()==grid.get_size():
			image.convert(Image.FORMAT_L8)
			grid=image
			preset=-1
			upload()
			return
	fill(int(settings.get("preset",1)))

func export_settings():
	var result=options.duplicate()
	if preset<0:result.mask=Marshalls.raw_to_base64(grid.save_png_to_buffer())
	else:result.preset=preset
	return result

# Sample triangle interiors in neutral metres, never generated hair geometry.
static func surface(root,model):
	var file=root.path_join("characters/"+model+".json")
	if surfaces.has(file):return surfaces[file]
	var info=JSON.parse_string(Layers.text(file))
	var gltf=GLTFDocument.new()
	var state=GLTFState.new()
	if gltf.append_from_file(file.get_base_dir().path_join(info.model),state)!=OK:return []
	var scene=gltf.generate_scene(state)
	var mesh=scene.find_children("*","MeshInstance3D",true,false)[0].mesh
	var a=mesh.surface_get_arrays(0)
	var idx=a[Mesh.ARRAY_INDEX]
	var verts=a[Mesh.ARRAY_VERTEX]
	var normals=a[Mesh.ARRAY_NORMAL]
	var result=[]
	for i in range(0,idx.size(),3):
		var u=idx[i]
		var v=idx[i+1]
		var w=idx[i+2]
		var p=(verts[u]+verts[v]+verts[w])/(3.*info.scale)
		if p.y>1.55 or p.y<.07:continue
		var n=(normals[u]+normals[v]+normals[w]).normalized()
		if n.length_squared()>.9:result.append([p,n])
	scene.free()
	surfaces[file]=result
	return result

static func colours(root):
	if not colour_art:
		var folder=root.path_join("characters/tattoos")
		for file in Layers.files(folder):
			if file.get_extension().to_lower()=="png":
				var stamp=A.PNG.read(folder.path_join(file))
				if stamp:colour_art.append(stamp)
	return colour_art

func roll(root,model):
	if options.chance<=0 or (options.chance<100 and randf()*100.>=options.chance):return []
	var choices=[]
	if options.mono:
		for name in A.STAMPS:choices.append({"design":name})
	if options.colour:choices.append_array(colours(root))
	if not choices:return []
	var pool=[]
	for sample in surface(root,model):
		if enabled(sample[0]):pool.append(sample)
	pool.shuffle()
	var count=1
	while count<mini(int(options.maximum),pool.size()) and (options.more>=100 or randf()*100.<options.more):count+=1
	var result=[]
	for candidate in pool:
		var p=candidate[0]
		var n=candidate[1]
		var width=randf_range(.048,.105)
		var clear=true
		for t in result:
			if p.distance_to(A.vec(t.at))<(width+t.size)*.54:
				clear=false
				break
		if not clear:continue
		var up=Vector3.UP if absf(n.y)<.95 else Vector3.FORWARD
		var mark=choices.pick_random().duplicate()
		mark.merge({"at":[p.x,p.y,p.z],"normal":[n.x,n.y,n.z],"up":[up.x,up.y,up.z],"angle":randf_range(-15.,15.),"opacity":.85,"size":width,"ink":"182534"})
		result.append(mark)
		if result.size()>=count:break
	return result
