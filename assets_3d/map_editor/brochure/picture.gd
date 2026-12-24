extends Node
## Builds a map out of sight and photographs it on a perfect sunny morning.
const Plan=preload("res://plan.gd")
const SEASIDE=["Ocean","Beach"]
var natural:={"spin":35.,"tilt":36.,"zoom":1.}
var view:=SubViewport.new()
var scene
var lens:=Camera3D.new()
var middle:=Vector3.ZERO
var reach:=20.

func _init(pixels:=Vector2i(1268,1060)):
	view.size=pixels
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(view)

# places come from the survey. The picture frames what guests come for.
func load_map(doc:Dictionary,places:Array):
	if is_instance_valid(scene):scene.free()
	var shown:=doc.duplicate(false)
	shown.features=doc.features.filter(func(f):return f.kind not in ["Region","Person","Portal"])
	scene=preload("res://preview.gd").new()
	view.add_child(scene)
	var box:=Plan.content_bounds(shown)
	var found:=false
	for f in shown.features:
		if f.kind!="Wall":continue
		for p in Plan.points(f):
			box=box.expand(p) if found else Rect2(p,Vector2.ZERO)
			found=true
	# Follow the fun, but do not zoom out for a whole coastline.
	for place in places:
		if place.offers.keys().all(func(id):return id in ["sea_swimming","shore","gardens"]):continue
		box=box.expand(place.at) if found else Rect2(place.at,Vector2.ZERO)
		found=true
	middle=Vector3(box.get_center().x,0,box.get_center().y)
	reach=maxf(8.,box.size.length()*.5)*.74
	natural.spin=best_side(doc)
	scene.build(shown,box.get_center(),22)
	scene.set_process_input(false)
	scene.set_physics_process(false)
	scene.boundaries.hide()
	scene.daylight.set_time(10.5,"Time of day")
	if not lens.is_inside_tree():view.add_child(lens)
	lens.environment=scene.env
	lens.fov=30
	lens.far=2000
	lens.current=true

# Put the sea behind the hotel when there is one.
static func best_side(doc:Dictionary)->float:
	if not Plan.WorldData.active(doc):return 35.
	var box:Rect2=Plan.WorldData.box(doc.world)
	for i in doc.world.edges.size():
		if doc.world.edges[i].get("landscape","") not in SEASIDE:continue
		var out:Vector2=Plan.WorldData.point(box,i,(box.size.y if i%2==0 else box.size.x)*.5)-box.get_center()
		return fposmod(rad_to_deg(atan2(-out.x,-out.y))+30.,360.)
	return 35.

func aim(angle:Dictionary):
	var spin:float=angle.get("spin",natural.spin)
	var tilt:float=clampf(angle.get("tilt",natural.tilt),8.,88.)
	var zoom:float=clampf(angle.get("zoom",natural.zoom),.4,6.)
	lens.rotation_degrees=Vector3(-tilt,spin,0)
	var away:=reach/tan(deg_to_rad(lens.fov*.5))*.92/zoom
	var focus:=middle+Vector3(angle.get("x",0.),0,angle.get("y",0.))
	lens.near=maxf(.05,away*.15)
	lens.position=focus+lens.basis.z*away
	scene.daylight.set_focus(focus)

func shoot()->ImageTexture:
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	for i in 2:
		await RenderingServer.frame_post_draw
	var image:=view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	# Brochure printers have never met a dull day.
	image.adjust_bcs(1.07,1.06,1.28)
	return ImageTexture.create_from_image(image)
