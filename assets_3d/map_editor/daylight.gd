extends RefCounted
const Roof=preload("res://ceilings.gd")
const Plan=preload("res://plan.gd")
var roof:=MeshInstance3D.new()
var filter:=MeshInstance3D.new()
var sky:=ShaderMaterial.new()
var shade:=ShaderMaterial.new()
var coverage:Image
var corner:=Vector2i.ZERO
var scale:=8
var tint:=Vector3.ONE
var hour:=12.
var preset:="Time of day"
var water:Array[ShaderMaterial]=[]
var last_time:=-1.
var last_preset:=""
const WEATHER=["Clear","Light rain","Steady rain","Heavy rain"]
const COUNTS=[0,1500,4100,8200]
const RAIN=[0.,.3,.65,1.]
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

func set_weather(index:int):
	index=clampi(index,0,WEATHER.size()-1)
	if index==weather:return
	weather=index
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

func set_first_person(on:bool):
	roof.visible=on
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
	roof.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(roof)
	shade.shader=preload("res://outside.gdshader")
	shade.render_priority=-100
	# Transparent water shades itself after the opaque pass using the same map.
	var mask:=ImageTexture.create_from_image(coverage)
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
		if obj.get("model","") not in ["tiki_bar","sitting_shed"]:continue
		var at:=Plan.points(obj)[0]
		var extent:=Vector2(1.68,1.3) if obj.model=="tiki_bar" else Vector2(1.3,1.)
		var box:=Rect2i(Vector2i(at.floor())-Vector2i(3,3),Vector2i(7,7))
		bounds=bounds.merge(box) if bounds.has_area() else box
		shelters.append([at,extent,deg_to_rad(obj.get("rotation",0)),obj.get("elevation",0)+2.3])
	corner=bounds.position
	var size:=bounds.size.max(Vector2i.ONE)
	while scale>1 and maxi(size.x,size.y)*scale>4096:scale/=2
	# Never allocate an image spanning arbitrarily distant stray tiles.
	if maxi(size.x,size.y)>4096:
		push_warning("Ceiling extent exceeds 4096 m. Coverage lighting disabled.")
		size=Vector2i.ONE
		scale=1
	coverage=Image.create(size.x*scale,size.y*scale,false,Image.FORMAT_RF)
	for shelter in shelters:
		var centre:Vector2=shelter[0]
		var start:=Vector2i(centre.floor())-Vector2i(3,3)
		for x in range(7*scale):
			for y in range(7*scale):
				var pixel:=(start-corner)*scale+Vector2i(x,y)
				var local:=(Vector2(start)+(Vector2(x,y)+Vector2(.5,.5))/scale-centre).rotated(shelter[2]).abs()
				if local.x<=shelter[1].x and local.y<=shelter[1].y and Rect2i(Vector2i.ZERO,coverage.get_size()).has_point(pixel):
					coverage.set_pixelv(pixel,Color(shelter[3],0,0))
	if tiles.is_empty():return
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for key in tiles:
		var cell:=Plan.cell_at(key)
		var offset:=(cell-corner)*scale
		for part in Roof.faces(doc,key):
			if part.id=="":continue
			var fields:=str(part.id).split("@")
			var h:=float(fields[1])*.001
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
			for i in range(2,poly.size()):
				for j in [0,i-1,i]:
					var v:=Vector2(cell)+poly[j]
					st.set_uv(v)
					st.set_uv2(Vector2(style,0))
					st.set_normal(Vector3.DOWN)
					st.add_vertex(Vector3(v.x,h,v.y))
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://ceiling.gdshader")
	st.set_material(mat)
	roof.mesh=st.commit()

func sheltered(at:Vector3)->bool:
	var pixel:=Vector2i(((Vector2(at.x,at.z)-Vector2(corner))*scale).floor())
	if not Rect2i(Vector2i.ZERO,coverage.get_size()).has_point(pixel):return false
	var h:=coverage.get_pixelv(pixel).r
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
		rain_material.set_shader_parameter("daylight",day)
	if mode=="Indoor":tint=Vector3.ONE
	filter.visible=mode!="Indoor"
	shade.set_shader_parameter("outdoor_tint",tint)
	for surface in water:surface.set_shader_parameter("outdoor_tint",tint)
