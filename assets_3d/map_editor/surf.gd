extends Node
## Rectangular swimming lanes inside the same outward fans as the world scenery.
## Never add offshore cells to the land navigation grid or the saved map.
const OUT=[Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]
const SEA=-.15
const LIMIT=40.
const AMPLITUDE=[.10,.15,.22,.36,.56,.84]
var shores:Array[Dictionary]=[]
var materials:Array[ShaderMaterial]=[]
var daylight
var clock:=0.
var amplitude:=.1

func tick(dt:float,weather:int):
	amplitude=move_toward(amplitude,AMPLITUDE[weather],dt*.09)
	clock+=dt*(1.65+amplitude*.64)
	for mat in materials:
		mat.set_shader_parameter("phase",clock)
		mat.set_shader_parameter("amplitude",amplitude)

func _process(delta):
	tick(delta,daylight.weather)

func shore_at(p:Vector2)->Dictionary:
	for s in shores:
		var offset:Vector2=p-s.start
		var d:=offset.dot(s.out)
		if d<=0 or d>LIMIT:continue
		var u:=offset.dot(s.along)
		if u>=0 and u<=s.width:return s
	return {}

static func bed(d:float)->float:
	if d<=3.:return -.05*d
	return SEA-minf(2.4,(d-3.)*.15)

func depth(p:Vector2)->float:
	var s:=shore_at(p)
	if not s:return 0.
	return maxf(0.,SEA-bed((p-s.start).dot(s.out)))

# Same travelling phase as surf.gdshader. Only the surface moves, keeping
# wading and swimming thresholds stable as a breaker passes.
func crest(s:Dictionary,p:Vector2)->float:
	var offset:Vector2=p-s.start
	var d:=offset.dot(s.out)
	var u:=offset.dot(s.along)
	return sin(d*.88+clock+.48*sin(u*.21+clock*.24)+.18*sin(u*.51-clock*.31))

func level(p:Vector2)->float:
	var s:=shore_at(p)
	if not s:return SEA
	var d:float=(p-s.start).dot(s.out)
	return SEA+amplitude*crest(s,p)*smoothstep(1.,11.,d)

func drift(p:Vector2)->Vector2:
	var s:=shore_at(p)
	if not s:return Vector2.ZERO
	var d:float=(p-s.start).dot(s.out)
	var pulse:float=pow(maxf(0.,crest(s,p)),3.)*(.22+amplitude*.63)
	var offshore:=smoothstep(20.-amplitude*9.,36.-amplitude*11.,d)
	return -s.out*(pulse*smoothstep(4.,9.,d)+offshore*1.65)

func attach(view,root:Node3D,side:int,width:int,open:bool):
	daylight=view.daylight
	# 3D edit disables the preview walker but keeps animated scenery live.
	process_mode=Node.PROCESS_MODE_PAUSABLE
	var start:=Vector2(root.position.x,root.position.z)
	var out:Vector2=OUT[side]
	var along:=Vector2(-out.y,out.x)
	if open:
		shores.append({"start":start,"out":out,"along":along,"width":width,"side":side})
		# Backstop beyond the return current and end caps at neighbouring edges.
		for x in [0.,float(width)]:
			var at:Vector2=start+along*x+out*LIMIT*.5
			view.collision(Vector3(.1,32,LIMIT),Vector3(at.x,0,at.y),root.rotation.y)
	var sand:=SurfaceTool.new()
	sand.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Follow authored edge elevations, then slope down to the waterline.
	var profile:=[0.,1.5,3.,8.,19.,LIMIT,300.]
	var columns:=mini(width,2048)
	for row in profile.size():
		var d:float=profile[row]
		for i in range(columns+1):
			var x:=float(i)*width/columns
			var h:=bed(d)
			if row==0:h=view.terrain.height(view.terrain.heights,start+along*x)
			sand.set_color(Color.WHITE.lerp(Color(.55,.49,.38),smoothstep(.5,2.8,d)))
			sand.set_uv(Vector2(x,d))
			sand.set_normal(Vector3.UP)
			sand.add_vertex(Vector3(x,h,-d))
			if row and i:quad(sand,row*(columns+1)+i,columns+1)
	var ground:=MeshInstance3D.new()
	ground.mesh=sand.commit()
	var base:=StandardMaterial3D.new()
	base.albedo_texture=preload("res://catalog.gd").tile_texture("beach_golden")
	base.vertex_color_use_as_albedo=true
	base.cull_mode=BaseMaterial3D.CULL_DISABLED
	ground.material_override=base
	root.add_child(ground)
	if open:view.terrain.collide(root,ground.mesh)

	# Densely sample only the surf. The horizon occupies one final row.
	var waves:=SurfaceTool.new()
	waves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count:=clampi(width,12,512)
	for j in 106:
		var d:=j*.5 if j<105 else 300.
		for i in range(count+3):
			var x:=width*float(i-1)/count
			if i==0:x=-d
			if i==count+2:x=width+d
			waves.set_normal(Vector3.UP)
			waves.add_vertex(Vector3(x,SEA,-d))
			if j and i:quad(waves,j*(count+3)+i,count+3)
	var sheet:=MeshInstance3D.new()
	sheet.name="Surf"
	sheet.mesh=waves.commit()
	sheet.extra_cull_margin=1.
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://surf.gdshader")
	sheet.material_override=mat
	root.add_child(sheet)
	view.terrain.water_surfaces.append(mat)
	materials.append(mat)

static func quad(mesh:SurfaceTool,k:int,stride:int):
	for i in [k-stride-1,k-1,k,k-stride-1,k,k-stride]:mesh.add_index(i)
