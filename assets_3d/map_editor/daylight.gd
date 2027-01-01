extends RefCounted
const Cat=preload("res://catalog.gd")
const Roof=preload("res://ceilings.gd")
const THICK:=.012        # half as thick as a ceiling is, in metres
const Plan=preload("res://plan.gd")
const Tower=preload("res://tower.gd")
var tower:=Tower.new()   # the floors above, if anybody has drawn some
var roof:=MeshInstance3D.new()
var filter:=MeshInstance3D.new()
var sky:=ShaderMaterial.new()
var shade:=ShaderMaterial.new()
var coverage:Image       # how high the lowest roof over anywhere is
var tall:Image           # and the highest
var corner:=Vector2i.ZERO
var scale:=8
var tint:=Vector3.ONE
var hour:=12.
var dark:=false          # there is a film on somewhere
var preset:="Time of day"
var water:Array[ShaderMaterial]=[]
var last_time:=-1.
var last_preset:=""
const WEATHER=["Clear","Light rain","Steady rain","Heavy rain","Storm","Heavy storm"]
const COUNTS=[0,1500,4100,8200,8200,8200]
const RAIN=[0.,.3,.65,1.,1.,1.]
const STORM=4
const HEAVY_STORM=5
const FLASH_LENGTH=.54
var flashes:=true
var next_flash:=0.
var flash_age:=FLASH_LENGTH
var flash_peak:=0.
var flash:=0.
var last_drift:=-1
var storm_rng:=RandomNumberGenerator.new()
var weather:=0
var rain:MultiMeshInstance3D
var rain_material:ShaderMaterial
var focus:=Vector3.ZERO

# Cache the seeds, not the visible count. Each preview owns a batch and
# uploads once. Each transform stores a stable random offset in its origin.
static var seeds:=PackedFloat32Array()
static func make_drops()->MultiMesh:
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=QuadMesh.new()
	batch.instance_count=COUNTS[-1]
	if seeds.is_empty():
		var rng:=RandomNumberGenerator.new()
		rng.seed=70604
		seeds.resize(batch.instance_count*12)
		for i in batch.instance_count:
			for j in 3:
				seeds[12*i+5*j]=1.
				seeds[12*i+4*j+3]=rng.randf()
	batch.buffer=seeds
	return batch

func set_weather(index:int,allow_flashes:=true):
	index=clampi(index,0,WEATHER.size()-1)
	if index==weather and flashes==allow_flashes:return
	weather=index
	flashes=allow_flashes
	flash=0.
	flash_age=FLASH_LENGTH
	sky.set_shader_parameter("lightning",0.)
	sky.set_shader_parameter("storm",storm_strength())
	if weather>=STORM and flashes:schedule_flash()
	if not weather and not rain:return
	if not rain:
		rain=MultiMeshInstance3D.new()
		rain.multimesh=make_drops()
		rain.material_override=ShaderMaterial.new()
		rain_material=rain.material_override
		rain_material.shader=preload("res://rain.gdshader")
		rain_material.render_priority=10
		rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rain.ignore_occlusion_culling=true
		rain.extra_cull_margin=16384
		for key in ["roofs","corner","span"]:
			rain_material.set_shader_parameter(key,shade.get_shader_parameter(key))
		filter.get_parent().add_child(rain)
	rain.visible=weather>0
	rain.multimesh.visible_instance_count=COUNTS[weather]
	rain_material.set_shader_parameter("focus",focus)
	rain_material.set_shader_parameter("first_person",roof.visible)
	rain_material.set_shader_parameter("intensity",RAIN[weather])
	sky.set_shader_parameter("rain",RAIN[weather])
	for surface in water:surface.set_shader_parameter("rain",RAIN[weather])
	last_time=-1.
	set_time(hour,preset)

func storm_strength()->float:
	return clampf((weather-STORM+1)*.5,0.,1.)

func schedule_flash():
	next_flash=storm_rng.randf_range(5.,12.) if weather==HEAVY_STORM else storm_rng.randf_range(10.,24.)

# Real seconds keep lightning spaced out even when fast-forwarding the clock.
func tick_weather(delta:float):
	if weather<3:return
	# Drift continues with the clock frozen and across editor scene rebuilds.
	var drift:=Time.get_ticks_msec()/100
	if last_drift!=drift:
		last_drift=drift
		sky.set_shader_parameter("drift",drift*.0018)
	if weather<STORM or not flashes:return
	next_flash-=delta
	if next_flash<=0.:
		schedule_flash()
		flash_age=0.
		flash_peak=storm_rng.randf_range(.78,1.)*(1. if weather==HEAVY_STORM else .72)
		var direction:=Vector2.from_angle(storm_rng.randf_range(0.,TAU))
		sky.set_shader_parameter("strike",direction)
	if flash_age>=FLASH_LENGTH:return
	flash_age=minf(flash_age+minf(delta,.09),FLASH_LENGTH)
	flash=flash_peak*smoothstep(0.,.085,flash_age)*(1.-smoothstep(.085,FLASH_LENGTH,flash_age))
	sky.set_shader_parameter("lightning",flash)
	apply_tint()

var over:=[]             # things overhead, which come and go with the ceilings

func keep_over(node:Node3D):
	over.append(node)
	node.visible=roof.visible

func set_first_person(on:bool):
	over=over.filter(func(n):return is_instance_valid(n))
	for n in over:n.visible=on
	roof.visible=on
	tower.node.visible=on
	if rain_material:rain_material.set_shader_parameter("first_person",on)

func set_focus(point:Vector3):
	if focus==point:return
	focus=point
	if weather:rain_material.set_shader_parameter("focus",focus)

func setup(view,doc:Dictionary):
	var env:Environment=view.env
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_32
	sky.shader=preload("res://day_sky.gdshader")
	env.sky.sky_material=sky
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.36
	view.sun.rotation_degrees=Vector3(-58,-35,0)
	view.sun.light_energy=.34
	view.sun.shadow_enabled=false
	water=view.terrain.water_surfaces
	build_roof(doc)
	roof.visible=false
	for n in over:n.visible=false
	roof.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(roof)
	tower.build(doc,under)
	tower.node.visible=false
	view.add_child(tower.node)
	shade.shader=preload("res://outside.gdshader")
	shade.render_priority=-100
	# Transparent water shades itself after the opaque pass using the same map.
	var mask:=ImageTexture.create_from_image(tall)
	for material in [shade]+water:
		material.set_shader_parameter("roofs",mask)
		material.set_shader_parameter("corner",Vector2(corner))
		material.set_shader_parameter("span",Vector2(coverage.get_size())/scale)
	var plane:=QuadMesh.new()
	plane.size=Vector2(2,2)
	filter.mesh=plane
	filter.material_override=shade
	filter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	filter.extra_cull_margin=16384
	filter.ignore_occlusion_culling=true
	view.add_child(filter)
	set_time(12.,doc.get("lighting","Daylight"))

func build_roof(doc:Dictionary):
	var tiles:Dictionary=doc.get("ceilings",{})
	var bounds:=Rect2i()
	for key in tiles:
		var box:=Rect2i(Plan.cell_at(key),Vector2i.ONE)
		bounds=bounds.merge(box) if bounds.has_area() else box
	var shelters:=[]
	for obj in doc.get("shelters",doc.features):
		# Anything with a roof on says so in its kit: x, z, width, depth and how high it is.
		for row in Cat.entries.get(obj.get("model",""),{}).get("shelter",[]):
			var turn:=deg_to_rad(obj.get("rotation",0))
			var at:Vector2=Plan.points(obj)[0]+Vector2(row[0],row[1]).rotated(-turn)
			var extent:=Vector2(row[2],row[3])*.5
			var far:=ceili(extent.length())+1
			var box:=Rect2i(Vector2i(at.floor())-Vector2i(far,far),Vector2i.ONE*(2*far+1))
			bounds=bounds.merge(box) if bounds.has_area() else box
			shelters.append([at,extent,turn,obj.get("elevation",0)+float(row[4]),far])
	corner=bounds.position
	var size:=bounds.size.max(Vector2i.ONE)
	while scale>1 and maxi(size.x,size.y)*scale>4096:scale/=2
	# Never allocate an image spanning arbitrarily distant stray tiles.
	if maxi(size.x,size.y)>4096:
		push_warning("Ceiling extent exceeds 4096 m. Coverage lighting disabled.")
		size=Vector2i.ONE
		scale=1
	coverage=Image.create(size.x*scale,size.y*scale,false,Image.FORMAT_RF)
	for shelter in shelters:cover(coverage,shelter)
	tall=coverage
	if tiles.is_empty():return
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low:=Roof.resting(doc)
	for key in tiles:
		var cell:=Plan.cell_at(key)
		var offset:=(cell-corner)*scale
		for part in Roof.faces(doc,key):
			if part.id=="":continue
			var fields:=str(part.id).split("@")
			var h:=float(fields[1])*.001
			if is_equal_approx(h,Plan.Walls.HEIGHTS.Full):h=low.get(key,h)
			var poly:=Roof.polygon(part)
			if Rect2i(Vector2i.ZERO,coverage.get_size()).has_point(offset):
				if not part.has("points"):
					coverage.fill_rect(Rect2i(offset,Vector2i.ONE*scale),Color(h,0,0))
				else:
					for x in scale:
						for y in scale:
							if Geometry2D.is_point_in_polygon(Vector2(x+.5,y+.5)/scale,poly):
								coverage.set_pixelv(offset+Vector2i(x,y),Color(h,0,0))
			var style:=Plan.FINISHES.find(fields[0])
			# An underside and a top, with the tops of the walls hidden in between.
			for face in [-THICK,THICK]:
				for i in range(2,poly.size()):
					for j in [0,i-1,i]:
						var v:=Vector2(cell)+poly[j]
						st.set_uv(v)
						st.set_uv2(Vector2(style,0))
						st.set_normal(Vector3.UP if face>0. else Vector3.DOWN)
						st.add_vertex(Vector3(v.x,h+face,v.y))
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://ceiling.gdshader")
	st.set_material(mat)
	roof.mesh=st.commit()
	# A glass roof over a shop with a ceiling of its own, and a balcony in between.
	if shelters:
		tall=coverage.duplicate()
		for shelter in shelters:cover(tall,shelter)

# shelter is [where, half its size, which way round, how high, how many cells out to look].
func cover(on:Image,shelter:Array):
	var centre:Vector2=shelter[0]
	var far:int=shelter[4]
	var start:=Vector2i(centre.floor())-Vector2i.ONE*far
	var whole:=Rect2i(Vector2i.ZERO,on.get_size())
	for x in range((2*far+1)*scale):
		for y in range((2*far+1)*scale):
			var pixel:=(start-corner)*scale+Vector2i(x,y)
			var local:Vector2=(Vector2(start)+(Vector2(x,y)+Vector2(.5,.5))/scale-centre).rotated(shelter[2]).abs()
			if local.x<=shelter[1].x and local.y<=shelter[1].y and whole.has_point(pixel):
				on.set_pixelv(pixel,Color(maxf(shelter[3],on.get_pixelv(pixel).r),0,0))

# Rooms with a film on are dark, whatever it is like out. rooms is [box, where the screen is, which way it
# faces] for each.
var films:=[]
func in_the_dark(at:Vector3)->bool:return films.any(func(r):return r[0].has_point(Vector2(at.x,at.z)))

func darken(rooms:Array):
	films=rooms
	var boxes:=[]
	var screens:=[]
	var facing:=[]
	for i in 4:
		var box:Rect2=rooms[i][0] if i<rooms.size() else Rect2()
		boxes.append(Vector4(box.get_center().x,box.get_center().y,box.size.x*.5,box.size.y*.5))
		screens.append(rooms[i][1] if i<rooms.size() else Vector3.ZERO)
		facing.append(rooms[i][2] if i<rooms.size() else Vector3.ZERO)
	shade.set_shader_parameter("dark_rooms",mini(rooms.size(),4))
	shade.set_shader_parameter("dark_room",boxes)
	shade.set_shader_parameter("dark_screen",screens)
	shade.set_shader_parameter("dark_facing",facing)
	dark=not rooms.is_empty()
	filter.visible=preset!="Indoor" or dark

func screen_light(colour:Color):shade.set_shader_parameter("dark_light",Vector3(colour.r,colour.g,colour.b))

# How high the roof is over a place, or nothing.
func under(at:Vector2)->float:
	var pixel:=Vector2i(((at-Vector2(corner))*scale).floor())
	return coverage.get_pixelv(pixel).r if Rect2i(Vector2i.ZERO,coverage.get_size()).has_point(pixel) else 0.

func sheltered(at:Vector3)->bool:
	var pixel:=Vector2i(((Vector2(at.x,at.z)-Vector2(corner))*scale).floor())
	if not Rect2i(Vector2i.ZERO,tall.get_size()).has_point(pixel):return false
	var h:=tall.get_pixelv(pixel).r
	return h>0. and at.y<=h+.025

static func clock_text(minutes:float)->String:
	var total:=floori(fposmod(minutes,1440.))
	return "%02d:%02d"%[total/60,total%60]

func set_time(hours:float,mode:String):
	hour=fposmod(hours,24.)
	preset=mode
	var shown:=hour if mode=="Time of day" else 12.
	if last_preset==mode and absf(last_time-shown)<.001:return
	last_time=shown
	last_preset=mode
	var angle:=(shown-6.)*TAU/24.
	var altitude:=sin(angle)
	var day:=smoothstep(-.23,.26,altitude)
	var dusk:=1.-smoothstep(0.,.36,absf(altitude))
	sky.set_shader_parameter("sun_dir",Vector3(cos(angle),altitude*.9,-altitude*.436).normalized())
	sky.set_shader_parameter("daylight",day)
	sky.set_shader_parameter("twilight",dusk)
	sky.set_shader_parameter("phase",angle)
	tint=Vector3(.33,.43,.64).lerp(Vector3(1.08,1.06,1.02),day)
	tint=tint.lerp(Vector3(1.,.70,.54),dusk*.88)
	if weather:
		# Keep a readable moonlit scene even in heavy rain.
		tint=tint.lerp(Vector3(.31,.395,.55).lerp(Vector3(.64,.73,.82),day),RAIN[weather])
		tint*=1.-storm_strength()*lerpf(.12,.31,day)
		rain_material.set_shader_parameter("daylight",day)
	if mode=="Indoor":tint=Vector3.ONE
	filter.visible=mode!="Indoor" or dark
	for paint in tower.paints:paint.set_shader_parameter("evening",Tower.evening(shown) if mode=="Time of day" else 0.)
	apply_tint()

func apply_tint():
	# Both shaders already skip covered surfaces. Keep Studio lighting neutral.
	var lit:=tint if preset=="Indoor" else tint.lerp(Vector3(.97,.99,1.),flash)
	shade.set_shader_parameter("outdoor_tint",lit)
	for surface in water+tower.paints:surface.set_shader_parameter("outdoor_tint",lit)
