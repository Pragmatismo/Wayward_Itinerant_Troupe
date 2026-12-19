extends RefCounted
## Original procedural clothing for wayward_adult_v1. Build in neutral metres
## and bind to the same skin as the body. No per-frame garment script.
const A=preload("res://appearance.gd")
var tool=SurfaceTool.new()
var binds={}
var unit:float
var design:Dictionary
var main:Color
var contrast:Color
var trim:Color
var part:String
var side:int
var shoulder:float
var count=0
var length_factor=1.
var sheet:Image
var section=0
var shape=""
# One unrolled strip per shell, including separate sleeves, lapels and laces.
func strip():
	var spans=[]
	match part:
		"legs":spans=[[0,0,512]]
		"head":spans=[[0,340,172],[0,0,340],[1,0,80]]
		"body","sleeve":
			spans=[[0,0,512],[1,344,40],[1,384,40]] if shape=="varsity" else [[0,0,512],[1,344,40],[1,384,40],[1,424,40],[1,464,48]]
			spans.append_array([[1,0,172],[1,172,172]])
		"feet":
			var page=0 if side<0 else 1
			if shape=="wellies":return [page,0,512]
			if section%5==4:return [page,0,432]
			return [page,432+20*(section%5),20]
	return spans[section]


func make(stage,d,item,variant,editable=false):
	design=d
	shape=item.get("shape",item.id)
	var settings=item.get("settings",{}).get(str(variant),{})
	length_factor=settings.get("length",1.)
	if editable or settings.has("art"):sheet=Image.create(1024,512,false,Image.FORMAT_RGBA8)
	unit=stage.spec.scale
	shoulder=.188 if d.model=="mara" else .212
	var skin=stage.body_mesh.skin
	for i in skin.get_bind_count():
		binds[String(stage.rig.get_bone_name(skin.get_bind_bone(i)))]=i
	var colours=item.variants[variant]
	main=Color(colours[1]).srgb_to_linear()
	contrast=Color(colours[2]).srgb_to_linear()
	trim=Color(colours[3]).srgb_to_linear()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	part=item.slot
	match part:
		"head":hat(shape=="straw")
		"body":jacket(shape=="varsity")
		"legs":skirt(shape=="pleats")
		"feet":
			for s in [-1,1]:
				side=s
				boot(shape=="wellies")
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.54 if shape=="wellies" else .87
	mat.roughness=settings.get("roughness",mat.roughness)
	mat.metallic=settings.get("metallic",0.)
	if settings.has("art"):sheet.load_png_from_buffer(Marshalls.base64_to_raw(settings.art))
	if sheet:
		mat.vertex_color_use_as_albedo=false
		mat.albedo_texture=ImageTexture.create_from_image(sheet)
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold=.45
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	tool.set_material(mat)
	return tool.commit()

func bind_point(p):
	var suffix="_L" if side==1 else "_R"
	var a="head"
	var b="head"
	var t=0.
	match part:
		"body":
			a="hips" if p.y<1.16 else "spine"
			b="spine" if p.y<1.16 else "chest"
			t=smoothstep(1.01,1.142,p.y) if p.y<1.16 else smoothstep(1.185,1.351,p.y)
		"sleeve":
			a="upper_arm"+suffix
			b="forearm"+suffix
			t=1.-smoothstep(1.098,1.213,p.y)
			if p.y>1.40:
				b="chest"
				t=smoothstep(1.40,1.505,p.y)*.83
		"legs":
			# Keep a continuous skirt across the two moving thighs.
			var amount=.56*(1.-smoothstep(.72,.96,p.y))
			var left=smoothstep(-.14,.14,p.x)
			tool.set_bones(PackedInt32Array([binds.hips,binds.thigh_L,binds.thigh_R,0]))
			tool.set_weights(PackedFloat32Array([1.-amount,amount*left,amount*(1.-left),0.]))
			return
		"feet":
			a="foot"+suffix
			if p.z>.114 and p.y<.094:
				b="toe"+suffix
				t=smoothstep(.115,.173,p.z)
			else:
				b="shin"+suffix
				t=smoothstep(.075,.143,p.y)
	tool.set_bones(PackedInt32Array([binds[a],binds[b],0,0]))
	tool.set_weights(PackedFloat32Array([1.-t,t,0.,0.]))

# Join corresponding points on successive cross-sections. An open section
# leaves its two ends separate, for example the front edges of a jacket.
func shell(rows,n,sample,closed=true):
	var rect=strip()
	section+=1
	var grid=[]
	for row in rows:
		var line=PackedVector3Array()
		for i in n+1:line.append(sample.call(float(i)/n,row))
		grid.append(line)
	var ys=[0.]
	for j in range(1,grid.size()):
		ys.append(ys[-1]+maxf(.004,grid[j][0].distance_to(grid[j-1][0])))
	for j in rows.size():
		var y=roundi((1.-ys[j]/ys[-1])*(rect[2]-1))
		var prev_y=roundi((1.-ys[maxi(0,j-1)]/ys[-1])*(rect[2]-1))
		if sheet:sheet.fill_rect(Rect2i(rect[0]*512,rect[1]+y,512,prev_y-y+1),rows[j].back().linear_to_srgb())
		for i in n+1:
			var p=grid[j][i]
			var prev=n-1 if closed and i==0 else maxi(0,i-1)
			var next=1 if closed and i==n else mini(i+1,n)
			var tangent=grid[j][next]-grid[j][prev]
			var rise=grid[mini(j+1,rows.size()-1)][i]-grid[maxi(0,j-1)][i]
			var normal=tangent.cross(rise).normalized()
			if normal.is_zero_approx():normal=Vector3.UP
			tool.set_normal(normal)
			tool.set_color(rows[j].back())
			tool.set_uv(Vector2((rect[0]*512+1.+510.*i/n)/1024.,(rect[1]+y+.5)/512.))
			if part=="body":p.y+=(length_factor-1.)*minf(0.,p.y-1.34)
			if part=="feet":p.y+=(length_factor-1.)*maxf(0.,p.y-.1)
			if part=="head":p.y+=(length_factor-1.)*maxf(0.,p.y-1.71)
			bind_point(p)
			tool.add_vertex(p*unit)
			if i and j:
				for k in [count-n-2,count-1,count-n-1,count-n-1,count-1,count]:tool.add_index(k)
			count+=1

func ellipse(rows,n=32):
	shell(rows,n,func(t,r):
		return Vector3(r[1]+r[3]*sin(TAU*t),r[0],r[2]+r[4]*cos(TAU*t)))

func hat(straw):
	var radius=.196 if straw else .113
	var brim=[[1.712,1.,main],[1.718,1.,trim],[1.726,.13,main],[1.731,0.,main]]
	shell(brim,56,func(t,r):
		var a=TAU*t
		var reach=r[1]*(1. if straw else pow(maxf(0.,cos(a)),2.))
		var wave=.012*cos(2*a)*reach if straw else -.018*reach
		return Vector3(sin(a)*lerpf(.113,radius if straw else .146,reach),r[0]+wave,
			-.006+cos(a)*lerpf(.124,.205 if straw else .21,reach)))
	ellipse([[1.715,0,-.006,.112,.123,contrast],[1.748,0,-.006,.111,.122,contrast],
		[1.749,0,-.006,.111,.122,main],[1.79,0,-.006,.102,.111,main],
		[1.822,0,-.006,.078,.086,main],[1.837,0,-.006,.048,.053,main],
		[1.84,0,-.006,.0001,.0001,main]],48)
	if not straw:
		ellipse([[1.838,0,-.006,.013,.013,trim],[1.846,0,-.006,.01,.01,trim],
			[1.848,0,-.006,.0001,.0001,trim]],16)

func boot(tall):
	var x=.103*side
	var sole=contrast
	var foot=design.feet*.0175
	var rows=[[-.009,x,.061+foot,.001,.001,sole],[-.008,x,.061+foot,.062,.157+foot,sole],
		[.009,x,.061+foot,.064,.157+foot,sole],[.012,x,.061+foot,.063,.156+foot,trim],
		[.014,x,.061+foot,.063,.156+foot,main],[.048,x,.061+foot,.062,.155+foot,main],
		[.072,x,.058+foot,.059,.151+foot,main],[.082,x,.052+foot,.056,.138+foot,main],
		[.094,x,.013,.05,.088,main],[.116,x,-.008,.048,.063,main],[.148,x,-.012,.047,.058,main]]
	if tall:
		var calf=maxf(1.,1.+design.build*.12+design.muscle*.08)
		for row in [[.216,.054,.067,main],[.302,.073,.084,main],[.33,.076,.086,main],
				[.331,.078,.089,trim],[.338,.078,.089,trim],[.339,.078,.089,contrast],
				[.359,.078,.089,contrast],[.36,.065,.075,contrast]]:
			rows.append([row[0],x,-.022,row[1]*calf,row[2]*calf,row[3]])
	else:
		rows.append_array([[.15,x,-.012,.052,.063,contrast],[.176,x,-.012,.053,.065,contrast],
			[.18,x,-.012,.037,.044,contrast]])
		for j in 4:
			var y=.111+j*.01
			var z=.059-j*.0036
			shell([[y,trim],[y+.004,trim]],8,func(t,r):
				return Vector3(x+(t-.5)*.048,r[0],z-.008*pow(t*2.-1.,2.)),false)
	shell(rows,36,func(t,r):
		var toe=smoothstep(.0,.64,cos(t*TAU))*(1.-smoothstep(.048,.094,r[0]))
		var power=lerpf(.78,.48,toe)
		var dx=signf(sin(t*TAU))*pow(absf(sin(t*TAU)),power)
		var dz=signf(cos(t*TAU))*pow(absf(cos(t*TAU)),power)
		return Vector3(x+(r[3]+.005*toe)*dx,r[0],r[2]+(r[4]+.012*toe)*dz))

func rounded(v):
	return signf(v)*pow(absf(v),.78)

func skirt(pleated):
	var hem=.99-(.30 if pleated else .40)*length_factor
	var w=hip_width()
	var depth=.186+.029*maxf(0.,design.butt)+.016*maxf(0.,design.build)
	var flare=.047 if pleated else .066
	var rows=[[hem,w+flare,depth+.056,main],[hem+.014,w+flare-.003,depth+.052,main],
		[hem+.015,w+flare-.003,depth+.052,contrast],[hem+.026,w+flare-.006,depth+.049,contrast],
		[hem+.027,w+flare-.006,depth+.049,trim],[hem+.034,w+flare-.008,depth+.046,trim],
		[hem+.036,w+flare-.008,depth+.046,main],[.845,w+.026,depth+.018,main],
		[.93,w+.011,depth,main],[.988,w,depth-.012,main]]
	for y in [1.002,1.004,1.025,1.027]:
		var waist=A.shape(Vector3(.16,y,.118),design)
		rows.append([y,waist.x+.022,waist.z+.024,main if y<1.003 else contrast])
	shell(rows,96,func(t,r):
		var a=t*TAU+PI
		var fold=(.006*cos(24.*a) if pleated else .009*cos(8.*a))*(1.-smoothstep(hem,.994,r[0]))
		return Vector3((r[1]+fold)*rounded(sin(a)),r[0],-.012+(r[2]+fold)*rounded(cos(a))))

func hip_width():
	return A.shape(Vector3(.18,.97,0),design).x+.019

func jacket(sport):
	var rib=contrast if sport else main.darkened(.22)
	var front=.165 if design.model=="mara" else .144
	# Neutral half-width, front depth, back depth and angle of the opening.
	var rows=[[1.02,.192,.15,.166,.34,rib],[1.032,.19,.149,.165,.34,rib],
		[1.034,.19,.149,.165,.34,main],[1.043,.178,.135,.15,.34,main],
		[1.044,.178,.135,.15,.34,rib],[1.055,.177,.134,.149,.34,rib],
		[1.058,.18,.137,.15,.34,main],[1.127,.17,.128,.13,.36,main],
		[1.216,.17,.137,.136,.38,main],[1.27,.182,front-.004,.14,.40,main],
		[1.325,shoulder,front,.139,.44,main],[1.366,shoulder+.001,front-.006,.136,.5,main],
		[1.407,shoulder+.012,.13,.127,.56,main],[1.457,shoulder+.022,.109,.105,.65,main],
		[1.485,.172,.095,.087,.74,main],[1.51,.113,.079,.078,.86,main],
		[1.519,.087,.072,.072,.96,rib],[1.544,.075,.068,.068,.95,rib]]
	shell(rows,56,func(t,r):
		return torso(r,lerpf(r[4],TAU-r[4],t)),false)
	for s in [-1,1]:
		side=s
		var edging=[]
		for row in rows:edging.append([row,trim if sport else contrast])
		shell(edging,5,func(t,e):
			var r=e[0]
			var lapel=.075 if sport else .055+.24*smoothstep(1.32,1.45,r[0])
			var pos=torso(r,(r[4]+lapel*t)*side)
			pos.z+=.003+.007*sin(t*PI)
			return pos,false)
		if not sport:
			var pocket=[]
			for j in [9,10,11]:
				pocket.append([rows[j],contrast if j<11 else trim])
			shell(pocket,10,func(t,e):
				return torso(e[0],(.59+.46*t)*side)+Vector3(0,0,.009),false)
	part="sleeve"
	var sleeve=contrast if sport else main
	for s in [-1,1]:
		side=s
		var cuff=main if sport else contrast
		var arm=[[.909,.112,.032,.038,.046,cuff],[.924,.11,.028,.04,.047,cuff],
			[.926,.11,.028,.04,.047,trim],[.934,.109,.027,.04,.048,trim],
			[.935,.109,.027,.04,.048,cuff],[.952,.106,.022,.045,.051,cuff],
			[.96,.104,.019,.049,.057,sleeve],[1.05,.09,0,.059,.068,sleeve],
			[1.11,.081,-.007,.06,.069,sleeve],[1.16,.072,-.012,.058,.062,sleeve],
			[1.23,.057,-.01,.064,.07,sleeve],[1.295,.043,-.008,.068,.077,sleeve],
			[1.38,.019,0,.078,.087,sleeve],[1.441,0,0,.086,.096,sleeve],
			[1.478,-.012,0,.07,.08,sleeve],[1.5,-.027,0,.048,.054,sleeve],
			[1.51,-.044,0,.002,.002,sleeve]]
		shell(arm,28,func(t,r):
			var center=Vector3(side*(shoulder+r[1]),r[0],r[2])
			var size=1.+A.band(r[0],1.294,.19)*(.12*design.build+.20*design.muscle)
			var shift=.015*design.shoulders*A.band(r[0],1.42,.18)
			var inset=maxf(0.,-side*sin(t*TAU))*A.band(r[0],1.39,.135)
			center.x-=side*.028*inset
			return center+Vector3(side*shift+r[3]*size*sin(t*TAU),0,r[4]*size*cos(t*TAU)))

func torso(r,a):
	var x=r[1]*rounded(sin(a))
	var z=(r[2] if cos(a)>0 else r[3])*rounded(cos(a))
	# Keep the torso profile independent of the adjacent arm deformation.
	var pos=A.shape(Vector3(clampf(x,-.155,.155),r[0],z),design)
	pos.x*=maxf(1.,absf(x)/.155)
	return pos

static func tuck_hair(original,unit_scale):
	var tucked=ArrayMesh.new()
	for i in original.get_surface_count():
		var a=original.surface_get_arrays(i)
		var positions=a[Mesh.ARRAY_VERTEX]
		var uv=a[Mesh.ARRAY_TEX_UV]
		if i!=1:
			for j in positions.size():
				if uv[j].y>=0.:continue
				var p=positions[j]/unit_scale
				if p.y<1.66:continue
				var cap=Vector3(p.x,minf(p.y,1.818),p.z+.006)
				var radius=Vector2(cap.x/.104,cap.z/.114).length()
				var limit=1.-.38*smoothstep(1.748,1.82,cap.y)
				var factor=limit/maxf(limit,radius)
				cap.x*=factor
				cap.z=cap.z*factor-.006
				positions[j]=p.lerp(cap,smoothstep(1.66,1.71,p.y))*unit_scale
		a[Mesh.ARRAY_VERTEX]=positions
		tucked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		tucked.surface_set_material(i,original.surface_get_material(i))
	return tucked
