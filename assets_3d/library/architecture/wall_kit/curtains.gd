extends RefCounted
## Windows with curtains on the room side (+Z). `open` on the fitting draws them back.
## A tall window's curtains always reach the floor, wherever its sill is.
const STYLES={
	"Opulent blue":{"base":"22439a","accent":"e0b254","lining":"d9c9a0","pattern":1,"frame":"efe6d0","rail":"c9983f","grand":true},
	"Hotel oatmeal":{"base":"cdb590","accent":"8f9f94","lining":"e6dfcf","pattern":2,"frame":"4a5458","rail":"8b8f8c","grand":false},
	"Hotel rust":{"base":"b0603f","accent":"e0b98a","lining":"e6dfcf","pattern":2,"frame":"4a5458","rail":"8b8f8c","grand":false}}
const FLOOR_GAP=.018
# How far the cloth covers past the opening, and the rail above it.
const LAP=.05
const RAIL=.13
static var materials:={}
static var cache:={}

static func paint(hex:String,metal:=0.,rough:=.6)->StandardMaterial3D:
	var key:=hex+str(metal)
	if not materials.has(key):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(hex)
		mat.metallic=metal
		mat.roughness=rough
		materials[key]=mat
	return materials[key]

static func glass()->StandardMaterial3D:
	if not materials.has("glass"):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(.58,.78,.8,.22)
		mat.roughness=.14
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		materials.glass=mat
	return materials.glass

static func cloth(style:String,hem:float)->ShaderMaterial:
	var key:=style+str(snappedf(hem,.01))
	if not materials.has(key):
		var look:Dictionary=STYLES[style]
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://wall_kit/curtain.gdshader")
		for part in ["base","accent","lining"]:mat.set_shader_parameter(part,Color(look[part]))
		mat.set_shader_parameter("pattern",look.pattern)
		mat.set_shader_parameter("hem",hem)
		materials[key]=mat
	return materials[key]

static func style_of(it:Dictionary)->String:
	return it.variant if STYLES.has(it.get("variant","")) else STYLES.keys()[0]

static func tall(asset:String)->bool:return asset.begins_with("Tall")

static func box(parent:Node3D,mat:Material,at:Vector3,size:Vector3):
	var mesh:=BoxMesh.new()
	mesh.size=size
	mesh.material=mat
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.position=at
	parent.add_child(part)

static func build(f:Dictionary,it:Dictionary,dim:Array)->Node3D:
	var look:Dictionary=STYLES[style_of(it)]
	var w:float=dim[1]
	var h:float=dim[2]
	var root:=Node3D.new()
	var trim:=paint(look.frame)
	var bar:=.05
	# Direct children are the joinery. They are stretched to the thickness of the wall.
	for side in [-1,1]:box(root,trim,Vector3(side*(w-bar)/2,h/2,0),Vector3(bar,h,.21))
	for y in [bar/2,h-bar/2]:box(root,trim,Vector3(0,y,0),Vector3(w-2*bar,bar,.21))
	var lights:=maxi(1,roundi(w))
	for i in range(1,lights):box(root,trim,Vector3(-w/2+i*w/lights,h/2,0),Vector3(.045,h-2*bar,.07))
	if not tall(it.asset):box(root,trim,Vector3(0,h*.72,0),Vector3(w-2*bar,.035,.06))
	box(root,glass(),Vector3(0,h/2,0),Vector3(w-2*bar,h-2*bar,.012))
	# Everything soft hangs off the face of the wall, so it is not stretched.
	var soft:=Node3D.new()
	soft.name="Curtains"
	soft.position.z=f.width*.5
	root.add_child(soft)
	var top:=h+RAIL
	var metal:=paint(look.rail,.55,.35)
	var rod:=CylinderMesh.new()
	rod.top_radius=.014
	rod.bottom_radius=.014
	rod.height=w+2*LAP+.06
	rod.radial_segments=8
	rod.rings=0
	rod.material=metal
	var rail:=MeshInstance3D.new()
	rail.mesh=rod
	rail.rotation.z=PI/2
	rail.position=Vector3(0,top,.09)
	soft.add_child(rail)
	for side in [-1,1]:
		var ball:=SphereMesh.new()
		ball.radius=.028
		ball.height=.056
		ball.radial_segments=10
		ball.rings=5
		ball.material=metal
		var knob:=MeshInstance3D.new()
		knob.mesh=ball
		knob.position=Vector3(side*(w/2+LAP+.04),top,.09)
		soft.add_child(knob)
		box(soft,metal,Vector3(side*(w/2+LAP),top,.045),Vector3(.02,.02,.09))
	var drop:float=it.y+top-FLOOR_GAP if tall(it.asset) else h+RAIL+.16
	var fabric:=MeshInstance3D.new()
	fabric.name="Cloth"
	soft.add_child(fabric)
	if look.grand:
		var pelmet:=MeshInstance3D.new()
		var key:="pelmet"+str(w)
		if not cache.has(key):cache[key]=swags(w)
		pelmet.mesh=cache[key]
		pelmet.position=Vector3(0,top,0)
		soft.add_child(pelmet)
		for side in [-1,1]:
			var tie:=MeshInstance3D.new()
			tie.name="Tie"+str(side)
			var ring:=TorusMesh.new()
			ring.inner_radius=.8
			ring.outer_radius=1.
			ring.rings=16
			ring.ring_segments=6
			ring.material=metal
			tie.mesh=ring
			soft.add_child(tie)
	soft.set_meta("look",[style_of(it),w,snappedf(drop,.001),top])
	pose(soft,1. if it.open else 0.)
	return root

# amount: 0 is drawn across, 1 is drawn back.
static func pose(soft:Node3D,amount:float):
	var look:Array=soft.get_meta("look")
	var style:String=look[0]
	var still:bool=amount==0. or amount==1.
	var key:=str(look,amount)
	var mesh:ArrayMesh=cache.get(key)
	if not mesh:
		mesh=hang(look[1],look[2],amount,STYLES[style].grand)
		mesh.surface_set_material(0,cloth(style,look[2]))
		if still:cache[key]=mesh
	var fabric:MeshInstance3D=soft.get_node("Cloth")
	fabric.mesh=mesh
	fabric.position.y=look[3]
	for side in [-1,1]:
		var tie=soft.get_node_or_null("Tie"+str(side))
		if not tie:continue
		tie.visible=amount>.96
		var gathered:=width(look[1],1.)
		tie.position=Vector3(side*(look[1]/2+LAP-gathered*.27),look[3]-look[2]*TIE,.09)
		tie.scale=Vector3(gathered*.3+.012,.09,.072)

const TIE=.6
static func width(w:float,amount:float)->float:
	return lerpf(w/2+LAP+.012,clampf(w*.15,.17,.5),amount)

# Two pleated panels. The amount of cloth stays the same, so drawing them back deepens the folds.
static func hang(w:float,drop:float,amount:float,grand:bool)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flat:=(w/2+LAP)*1.6
	var pleats:=maxi(3,roundi((w/2+LAP)/.135))
	var across:=pleats*8
	var levels:Array=[0.,.035,.3,.45,.53,TIE,.67,.78,1.] if grand and amount>0. else [0.,.035,.5,1.]
	var wide:=width(w,amount)
	var start:=0
	for side in [-1,1]:
		for v:float in levels:
			var pinch:=0.
			if grand:pinch=exp(-pow((v-TIE)/.13,2))*smoothstep(.75,1.,amount)
			var span:=wide*(1.-.46*pinch)
			# The heading is gathered tight, and the folds loosen on the way down.
			var deep:=lerpf(.024,.05,amount)*(.6+.5*v)*(1.-.35*pinch)
			for i in across+1:
				var u:=float(i)/across
				var wave:=sin(u*pleats*TAU)
				var sway:=.12*sin(u*pleats*2.1+1.7)*v
				var x:float=side*(w/2+LAP-u*span)
				var z:=.09+deep*(wave+sway)+(.008 if side<0 else 0.)*(1.-amount)
				var shade:=clampf(.8+.2*wave-.06*sway,.5,1.)
				if v<.03:shade*=.85
				st.set_color(Color(shade,shade,shade))
				st.set_uv(Vector2(u*flat,v*drop))
				st.add_vertex(Vector3(x,-v*drop,z))
		var row:=across+1
		for j in levels.size()-1:
			for i in across:
				var a:=start+j*row+i
				var quad:=[a,a+1,a+row,a+1,a+row+1,a+row] if side<0 else [a,a+row,a+1,a+1,a+row,a+row+1]
				for k in quad:st.add_index(k)
		start+=levels.size()*row
	st.generate_normals()
	return st.commit()

# A padded pelmet, with swags and a gold fringe.
static func swags(w:float)->ArrayMesh:
	var wide:=w+2*LAP+.1
	var count:=maxi(2,roundi(wide/.52))
	var steps:=count*10
	var mesh:=ArrayMesh.new()
	for part in 2:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows:=[0.,.25,.5,.75,1.] if part==0 else [0.,1.]
		for v:float in rows:
			for i in steps+1:
				var u:=float(i)/steps
				var bow:=absf(sin(u*count*PI))
				var low:=-.1-.13*bow
				var y:float=lerpf(.085,low,v) if part==0 else low-.028*v
				var ruck:=.012*sin(v*TAU*2.)*bow
				st.set_color(Color.WHITE*(.86+.14*cos(v*TAU*2.)*bow if part==0 else (1. if i%2 else .72)))
				st.set_uv(Vector2(u*wide,v*.3))
				st.add_vertex(Vector3((u-.5)*wide,y,.165+.02*bow*sin(v*PI)+ruck+(.004 if part else 0.)))
		for j in rows.size()-1:
			for i in steps:
				var a:=j*(steps+1)+i
				for k in [a,a+1,a+steps+1,a+1,a+steps+2,a+steps+1]:st.add_index(k)
		st.generate_normals()
		st.commit(mesh)
	mesh.surface_set_material(0,cloth("Opulent blue",100.))
	var fringe:=StandardMaterial3D.new()
	fringe.albedo_color=Color(STYLES["Opulent blue"].accent)
	fringe.vertex_color_use_as_albedo=true
	fringe.cull_mode=BaseMaterial3D.CULL_DISABLED
	fringe.roughness=.7
	mesh.surface_set_material(1,fringe)
	# The box it is fixed to: a lid and two ends, in the same cloth.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(.8,.8,.8))
	var e:=wide/2
	for q in [[Vector3(-e,.085,0),Vector3(e,.085,0),Vector3(e,.085,.165),Vector3(-e,.085,.165)],
		[Vector3(-e,.085,0),Vector3(-e,.085,.165),Vector3(-e,-.1,.165),Vector3(-e,-.1,0)],
		[Vector3(e,.085,.165),Vector3(e,.085,0),Vector3(e,-.1,0),Vector3(e,-.1,.165)]]:
		for k in [0,1,2,0,2,3]:
			st.set_uv(Vector2(q[k].x+q[k].z,.1-q[k].y))
			st.add_vertex(q[k])
	st.generate_normals()
	st.commit(mesh)
	mesh.surface_set_material(2,cloth("Opulent blue",100.))
	return mesh

# A thin body across the cloth, so a click or Space finds it.
static func register(frame:Node3D,it:Dictionary,dim:Array)->Dictionary:
	var soft:Node3D=frame.get_node("Curtains")
	var look:Array=soft.get_meta("look")
	var body:=StaticBody3D.new()
	body.set_meta("door_frame",frame)
	var col:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(dim[1]+2*LAP,look[2],.1)
	col.shape=shape
	col.position=Vector3(0,look[3]-look[2]/2,.09)
	body.add_child(col)
	soft.add_child(body)
	return {"frame":frame,"curtain":soft,"width":dim[1],"height":dim[2],"open":it.open,"amount":float(it.open)}
