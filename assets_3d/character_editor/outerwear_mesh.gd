extends RefCounted
## Original procedural clothing for wayward_adult_v1. Build in neutral metres
## and bind to the same skin as the body. No per-frame garment script.
const A=preload("res://appearance.gd")
const Sea=preload("res://seawear.gd")
const Party=preload("res://partywear.gd")
const Mall=preload("res://mallwear.gd")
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
var plain=false          # the colours are exactly what they say
const SHIRTS=["aloha_open","aloha_buttoned","nightshirt","maid_dress"]
const TOWELS=["towel_body","towel_waist"]
const SHOES=["flip","clog","tennis","deck"]
const CLINIC=["white_coat","surgical_gown","nurse_dress","patient_gown","chef_jacket"]
const CLINIC_HATS=["scrub_cap","nurse_cap","chef_hat"]
# Garments that carry on below the hips and follow both thighs.
const LONG=["nightshirt","maid_dress","towel_body","tailcoat","white_coat","surgical_gown","nurse_dress","patient_gown","chef_jacket","oilskin","livery","blazer","tea_dress","ball_gown","cassock","civic_robe"]
var shoe_start=0
# One unrolled strip per shell, including separate sleeves, lapels and laces.
func strip():
	if shape in TOWELS:return [[0,0,512],[1,0,64]][section]
	if shape in SHIRTS:
		return [[0,0,512],[1,344,84],[1,428,84],[1,0,172],[1,172,172]][section]
	if shape in SHOES:
		var page=0 if side<0 else 1
		var offset=section-shoe_start
		return [page,0,384] if offset==0 else [page,384+(offset-1)*16,16]
	if shape in CLINIC:
		# Body, two sleeves, then one narrow strip for every trim.
		return [[0,0,512],[1,0,150],[1,150,150]][section] if section<3 else [1,300+(section-3)%26*8,8]
	if shape in CLINIC_HATS:return [0,section%8*64,64]
	if shape in Sea.ALL:return Sea.strip(shape,section)
	if shape in Party.ALL:return Party.strip(shape,section)
	if shape in Mall.ALL:return Mall.strip(shape,section)
	if shape=="bistro_apron":return [0,0,512] if section==0 else [1,(section-1)%16*32,32]
	var spans=[]
	match part:
		"legs":spans=[[0,0,512]]
		"head":spans=[[0,340,172],[0,0,340],[1,0,80]]
		"body","sleeve":
			if shape=="tailcoat":
				# Coat, waistcoat, two sleeves and two tails, then narrow trims.
				return ([[0,0,512],[1,0,96],[1,96,120],[1,216,120],[1,336,56],[1,392,56]][section] if section<6
					else [1,448+(section-6)%8*8,8])
			spans=[[0,0,512],[1,344,40],[1,384,40]] if shape=="varsity" else [[0,0,512],[1,344,40],[1,384,40],[1,424,40],[1,464,48]]
			spans.append_array([[1,0,172],[1,172,172]])
		"feet":
			var page=0 if side<0 else 1
			if shape in ["wellies","riding"]:return [page,0,512]
			if section%5==4:return [page,0,432]
			return [page,432+20*(section%5),20]
	return spans[section]


func make(stage,d,item,variant,editable=false):
	design=d
	shape=item.get("shape",item.id)
	var settings=item.get("settings",{}).get(str(variant),{})
	length_factor=settings.get("length",1.)
	if editable or settings.has("art") or shape in SHIRTS or shape in TOWELS or shape in ["nurse_dress","patient_gown"] or shape in Party.PRINTED or shape in Mall.PRINTED:sheet=Image.create(1024,512,false,Image.FORMAT_RGBA8)
	unit=stage.spec.scale
	shoulder=.188 if d.model=="mara" else .212
	var skin=stage.body_mesh.skin
	for i in skin.get_bind_count():
		binds[String(stage.rig.get_bone_name(skin.get_bind_bone(i)))]=i
	var colours=item.variants[variant]
	main=Color(colours[1]).srgb_to_linear()
	contrast=Color(colours[2]).srgb_to_linear()
	trim=Color(colours[3]).srgb_to_linear()
	plain=shape in Sea.ALL or shape in Party.ALL or shape in Mall.ALL
	if plain:
		# These are drawn exactly the colour they say, to match what is painted on underneath.
		main=Color(colours[1])
		contrast=Color(colours[2])
		trim=Color(colours[3])
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	part=item.slot
	match "sea" if shape in Sea.ALL else ("party" if shape in Party.ALL else "mall" if shape in Mall.ALL else part):
		"sea":Sea.make(self,variant)
		"party":Party.make(self,variant)
		"mall":Mall.make(self,variant)
		"head":
			if shape=="bell_cap":
				ellipse([[1.74,0,0,.125,.135,trim],[1.762,0,0,.126,.136,contrast],[1.772,0,0,.126,.136,main],[1.836,0,0,.121,.131,main],[1.846,0,0,.121,.131,contrast],[1.85,0,0,.115,.125,main],[1.85,0,0,.001,.001,main]],48)
			elif shape=="maid_cap":linen_cap()
			elif shape=="topper":top_hat()
			elif shape=="scrub_cap":scrub_cap(variant)
			elif shape=="nurse_cap":nurse_cap()
			elif shape=="chef_hat":chef_hat(variant)
			else:hat(shape=="straw")
		"body":
			if shape in TOWELS:towel(item,variant)
			elif shape in SHIRTS:resort_shirt(variant)
			elif shape=="tailcoat":tailcoat()
			elif shape in CLINIC:clinic_wear(variant)
			else:jacket(shape=="varsity")
		"legs":
			if shape in TOWELS:towel(item,variant)
			elif shape=="bistro_apron":
				apron(.47,main,contrast)
			else:skirt(shape=="pleats")
		"feet":
			for s in [-1,1]:
				side=s
				shoe_start=section
				if shape in SHOES:summer_shoe()
				else:boot(shape in ["wellies","riding"])
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.54 if shape in ["wellies","riding","oilskin","souwester"] else .87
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
	var mesh=tool.commit()
	if item.has("belt_prop"):add_belt_prop(mesh,item.belt_prop)
	return mesh

# Reuse a library prop at the sash. Bind its surfaces rigidly to the hips,
# separate from the paintable textile surface.
func add_belt_prop(mesh,id):
	const Props=preload("res://prop_library.gd")
	Props.scan()
	if not Props.assets.has(id):return
	var variants=Props.assets[id].variants
	var variant=variants.keys()[0]
	var prop=Props.mesh({"asset":id,"variant":variant,"state":variants[variant].keys()[0]})
	var tilt=Basis(Vector3.BACK,-.42)
	for i in prop.get_surface_count():
		var a=prop.surface_get_arrays(i)
		var vertices=a[Mesh.ARRAY_VERTEX]
		var normals=a[Mesh.ARRAY_NORMAL]
		var bones=PackedInt32Array()
		var weights=PackedFloat32Array()
		for j in vertices.size():
			vertices[j]=(Vector3(hip_width()-.022,.905,.103)+tilt*vertices[j])*unit
			normals[j]=tilt*normals[j]
			bones.append_array(PackedInt32Array([binds.hips,0,0,0]))
			weights.append_array(PackedFloat32Array([1.,0.,0.,0.]))
		a[Mesh.ARRAY_VERTEX]=vertices
		a[Mesh.ARRAY_NORMAL]=normals
		a[Mesh.ARRAY_BONES]=bones
		a[Mesh.ARRAY_WEIGHTS]=weights
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.surface_set_material(mesh.get_surface_count()-1,prop.surface_get_material(i))

func bind_point(p):
	var suffix="_L" if side==1 else "_R"
	var a="head"
	var b="head"
	var t=0.
	match part:
		"body":
			if (shape in LONG or shape in Mall.LONG) and p.y<.96:
				part="gown" if shape in Party.GOWNS or shape in Mall.GOWNS else "legs"
				bind_point(p)
				part="body"
				return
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
		"gown":
			# To the ground: from the hips to both thighs, and from the knee down to both shins.
			var l=smoothstep(-.20,.20,p.x)
			if p.y>.56:
				var a_=.86*(1.-smoothstep(.56,.97,p.y))
				tool.set_bones(PackedInt32Array([binds.hips,binds.thigh_L,binds.thigh_R,0]))
				tool.set_weights(PackedFloat32Array([1.-a_,a_*l,a_*(1.-l),0.]))
			else:
				var b_=1.-smoothstep(.40,.56,p.y)
				tool.set_bones(PackedInt32Array([binds.thigh_L,binds.thigh_R,binds.shin_L,binds.shin_R]))
				tool.set_weights(PackedFloat32Array([(1.-b_)*l,(1.-b_)*(1.-l),b_*l,b_*(1.-l)]))
			return
		"legs":
			# Keep a continuous skirt across the two moving thighs.
			# A towel is snug, so it follows the thighs more than a flared skirt.
			var amount=(.84 if shape in TOWELS else .56)*(1.-smoothstep(.72,.96,p.y))
			var left=smoothstep(-.14,.14,p.x)
			tool.set_bones(PackedInt32Array([binds.hips,binds.thigh_L,binds.thigh_R,0]))
			tool.set_weights(PackedFloat32Array([1.-amount,amount*left,amount*(1.-left),0.]))
			return
		"flare":
			a="thigh"+suffix
			b="shin"+suffix
			t=1.-smoothstep(.45,.55,p.y)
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
		if sheet:sheet.fill_rect(Rect2i(rect[0]*512,rect[1]+y,512,prev_y-y+1),rows[j].back() if plain else rows[j].back().linear_to_srgb())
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
			if part=="body":
				var anchor=.99 if shape in LONG or shape in Mall.LONG else 1.34
				p.y+=(length_factor-1.)*minf(0.,p.y-anchor)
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

func linen_cap():
	shell([[1.731,.117,main],[1.753,.121,main],[1.76,.142,contrast],[1.782,.142,contrast],[1.79,.11,contrast]],56,func(t,r):
		var a=TAU*t
		var gather=.009*sin(18*a) if r[0]>1.759 else 0.
		return Vector3((r[1]+gather)*sin(a),r[0]+gather,(r[1]+gather)*cos(a)-.009))
	ellipse([[1.755,0,-.009,.115,.12,contrast],[1.818,0,-.009,.095,.094,contrast],
		[1.848,0,-.009,.04,.04,contrast],[1.852,0,-.009,.001,.001,contrast]],48)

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
		if shape=="riding":
			# Tall leather boots with a turned-over top just below the knee.
			for row in [[.216,.053,.066,main],[.302,.071,.082,main],[.372,.073,.083,main],[.374,.078,.088,trim],
					[.380,.078,.088,trim],[.381,.078,.088,contrast],[.430,.076,.085,contrast],[.436,.076,.085,trim],
					[.442,.075,.084,trim],[.443,.064,.073,trim]]:
				rows.append([row[0],x,-.020,row[1]*calf,row[2]*calf,row[3]])
		else:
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

# A towel wound once round the body with its end tucked over the front.
# The long side runs around, so the woven or printed ends stand upright.
func towel(item,variant):
	var tall=shape=="towel_body"
	var w=hip_width()
	var depth=.190+.029*maxf(0.,design.butt)+.018*maxf(0.,design.build)
	var hem=.655 if tall else .99-.455*length_factor
	var rows=[]
	for y in ([hem,hem+.006,.74,.84,.93] if tall else [hem,hem+.006,lerpf(hem,.93,.33),lerpf(hem,.93,.66),.93]):
		var spread=smoothstep(.95,.5,y)
		rows.append([y,w+.012+.030*spread,depth+.042*spread+.012*spread*(1.-spread),depth+.022+.022*spread,main])
	if tall:
		var front=(.176 if design.model=="mara" else .156)
		rows.append_array([[.984,w-.002,.172,.176,main],[1.05,.190,.160,.160,main],[1.13,.184,.152,.149,main],
			[1.21,.182,front-.006,.150,main],[1.27,.183,front+.005,.150,main],[1.312,.181,front+.004,.149,main]])
	else:
		for y in [.985,1.028]:
			var waist=A.shape(Vector3(.16,y,.118),design)
			rows.append([y,waist.x+.028,waist.z+.034,waist.z+.044,main])
	# Roll the top edge outwards and turn it in against the skin.
	var top=rows[-1]
	for q in [[.012,.011],[.024,.014],[.034,.009],[.034,-.002],[.020,-.010]]:
		rows.append([top[0]+q[0],top[1]+q[1],top[2]+q[1],top[3]+q[1],main])
	var from=.42
	var turns=TAU*1.13
	var around=func(t,r):
		var a=from+turns*t
		# Both ends lie flat. The outer one rests on top of the inner.
		var lap=.011*smoothstep(.86,.93,t)-.004*(1.-smoothstep(0.,.07,t))
		var sway=.004*sin(a*7.+1.)*(1.-smoothstep(.6,1.,r[0]))
		var p
		if r[0]>=.984 and tall:p=torso([r[0],r[1],r[2],r[3]],a)
		else:p=Vector3(r[1]*rounded(sin(a)),r[0],(r[2] if cos(a)>0 else r[3])*rounded(cos(a))-.009)
		return p+Vector3(sin(a),0,cos(a))*(lap+sway)
	shell(rows,72,around,false)
	# The tucked corner folds down over the rolled edge.
	var edge=rows[-3]
	var flap=[]
	for q in [[-.085,.006],[-.080,.014],[-.030,.016],[.004,.015],[.012,.004]]:
		flap.append([edge[0]+q[0],edge[1]+q[1],edge[2]+q[1],edge[3]+q[1],main if q[0]<-.078 else contrast])
	shell(flap,8,func(t,r):
		var narrow=lerpf(.25,1.,smoothstep(edge[0]-.085,edge[0],r[0]))
		return around.call(.955+(t-.5)*.052*narrow,r)+Vector3(0,0,.006),false)
	if item.has("print"):print_towel(item["print"][variant])

# Share the artwork of the towel prop, turned to run around the body.
func print_towel(design_name):
	const Props=preload("res://prop_library.gd")
	Props.scan()
	var picture=Props.picture(Props.assets.towel,design_name,"Default")
	if not picture:return
	var art=picture.get_image()
	art.decompress()
	art.clear_mipmaps()
	art.convert(Image.FORMAT_RGBA8)
	art.rotate_90(CLOCKWISE)
	art.resize(512,512,Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(art,Rect2i(0,0,512,512),Vector2i.ZERO)

# A ringmaster's coat: cut away at the front over a waistcoat, with long tails.
# main is the cloth, contrast the gold braid and trim the waistcoat and lining.
func tailcoat():
	var gold=contrast
	var lining=trim
	var front=.171 if design.model=="mara" else .150
	var rows=[[1.0,.194,.154,.170,.62,gold],[1.012,.194,.154,.170,.60,gold],[1.013,.193,.153,.169,.60,main],
		[1.055,.184,.143,.157,.50,main],[1.127,.180,.136,.138,.40,main],[1.216,.183,.146,.142,.34,main],
		[1.27,.188,front+.005,.146,.36,main],[1.325,shoulder+.005,front+.008,.145,.41,main],
		[1.366,shoulder+.006,front+.002,.142,.47,main],[1.407,shoulder+.016,.137,.132,.54,main],
		[1.457,shoulder+.025,.115,.110,.63,main],[1.485,.174,.099,.091,.72,main],[1.51,.115,.082,.081,.84,main],
		[1.522,.090,.076,.076,.90,gold],[1.529,.088,.075,.075,.90,gold],[1.530,.087,.074,.074,.90,main],[1.556,.082,.074,.073,.90,main],
		[1.557,.082,.074,.073,.90,gold],[1.563,.081,.073,.072,.90,gold]]
	shell(rows,56,func(t,r):return torso(r,lerpf(r[4],TAU-r[4],t)),false)
	# Waistcoat, ending in two points at the waist.
	var vest=[]
	for r in rows.slice(0,11):vest.append([r[0],r[1]-.006,r[2]-.008,r[3],r[4],lining])
	vest[0][5]=gold;vest[1][5]=gold
	shell(vest,24,func(t,r):
		var a=lerpf(-.86,.86,t)
		var p=torso(r,a)
		p.y-=(.030*A.band(absf(a),.20,.24))*(1.-smoothstep(1.,1.09,r[0]))
		return p,false)
	long_sleeves(main,lining,.055)
	part="body"
	# Tails hang from the back seam and part in the middle.
	var w=hip_width()
	var depth=.196+.030*maxf(0.,design.butt)+.016*maxf(0.,design.build)
	for s in [-1,1]:
		side=s
		var tail=[]
		for q in [[.505,.10,.74],[.512,.08,.78],[.513,.08,.78],[.62,.06,.95],[.74,.05,1.12],[.86,.035,1.28],[.95,.03,1.42],[1.0,.02,1.50],[1.03,.0,1.46]]:
			tail.append([q[0],q[1],q[2],gold if q[0]<.5125 else main])
		shell(tail,14,func(t,r):
			var a=PI-lerpf(r[1],r[2],t)
			var drop=1.-smoothstep(.55,1.0,r[0])
			var p
			if r[0]>=.984:p=torso([r[0],.196,.156,.172],a)
			else:p=Vector3((w+.014+.018*drop)*rounded(sin(a)),r[0],-.010+(depth+.012+.050*drop)*rounded(cos(a)))
			# Curve the hem up towards the outside.
			p.y+=.10*pow(t,2.)*(1.-smoothstep(.505,.80,r[0]))
			return Vector3(p.x*side,p.y,p.z-.004),false)
	for s in [-1,1]:
		side=s
		# Wide gold-edged lapels folded back from the opening.
		var fold=[]
		for r in rows.slice(5,14):fold.append([r,main.lightened(.07) if r[0]<1.52 else gold])
		shell(fold,8,func(t,e):
			var r=e[0]
			var wide=.10+.36*smoothstep(1.24,1.42,r[0])*(1.-smoothstep(1.44,1.52,r[0]))
			var p=torso(r,(r[4]-.01+wide*t)*side)
			p.z+=.006+.008*sin(t*PI)
			return p,false)
		var edge=[]
		for r in rows.slice(0,14):edge.append([r,gold])
		shell(edge,2,func(t,e):
			var r=e[0]
			var wide=.10+.36*smoothstep(1.24,1.42,r[0])*(1.-smoothstep(1.44,1.52,r[0])) if r[0]>1.2 else 0.
			return torso(r,(r[4]-.02+wide+.055*t)*side)+Vector3(0,0,.012),false)
		# Braided frogs with a button at each end.
		for i in 3:
			var y=1.07+i*.058
			shell([[y-.006,gold],[y+.006,gold]],10,func(t,e):
				var a=lerpf(.07,.62,t)
				return torso([e[0]+.006*sin(t*PI),.188,.152,.150],a*side)+Vector3(0,0,.006),false)
		# Fringed epaulettes.
		var sx=side*(shoulder+.004+A.shoulder_shift(1.46,design))
		ellipse([[1.468,sx,-.002,.066,.062,gold],[1.476,sx,-.002,.060,.058,gold],[1.500,sx-side*.012,-.002,.050,.052,gold],[1.516,sx-side*.022,-.002,.030,.036,gold],[1.518,sx-side*.024,-.002,.0001,.0001,gold]],24)
	# Bow tie.
	for s in [-1,1]:
		side=s
		shell([[-1.,gold],[-.5,gold],[.5,gold],[1.,gold]],8,func(t,e):
			var open=.008+.020*t
			return Vector3(side*(.004+.050*t),1.500+open*e[0],.094+.006*sin(t*PI)*(1.-e[0]*e[0])),false)
	ellipse([[1.490,0,.100,.0001,.0001,gold],[1.493,0,.100,.009,.008,gold],[1.507,0,.100,.009,.008,gold],[1.510,0,.100,.0001,.0001,gold]],10)

# Coats, gowns and dresses for the treatment rooms. One long body with sleeves,
# then pockets, ties and trims resting just above the cloth.
func clinic_wear(variant):
	var coat=shape=="white_coat"
	var dress=shape=="nurse_dress"
	var loose=shape=="patient_gown"
	var gown=shape=="surgical_gown"
	var chef=shape=="chef_jacket"
	var hem={"white_coat":.50,"surgical_gown":.43,"nurse_dress":.555,"patient_gown":.50,"chef_jacket":.80}[shape]
	var w=hip_width()+(.016 if dress else .024)
	var depth=.200+.029*maxf(0.,design.butt)+.017*maxf(0.,design.build)
	var spread=.040 if dress else .030
	var front=(.176 if design.model=="mara" else .152)+(.004 if coat or gown else 0.)
	# Half the angle left open: down the front of a coat, down the back of a gown.
	var gap=.13 if coat else (-.05 if loose else 0.)
	var rows=[]
	for q in [[hem,1.],[hem+.012,.98],[hem+.014,.98],[lerpf(hem,.96,.3),.72],[lerpf(hem,.96,.62),.42],[.94,.10]]:
		rows.append([q[0],w+spread*q[1],depth+spread*q[1],depth+spread*q[1]+.008,gap*(1.+.5*q[1]),main if q[0]!=hem else (contrast if dress or loose else main)])
	var waist=0. if dress else .010
	rows.append_array([[.984,w-.004,.176+waist,.186+waist,gap,main],[1.05,.188+waist,.150+waist,.160+waist,gap,main],[1.127,.182+waist,.139+waist,.144+waist,gap,main],
		[1.216,.184+waist*.6,.148+waist*.6,.146+waist*.6,gap,main],[1.27,.189,front+.004,.147,gap,main],[1.325,shoulder+.005,front+.006,.146,gap+(.04 if coat else 0.),main],
		[1.366,shoulder+.006,front,.143,gap+(.12 if coat else 0.),main],[1.407,shoulder+.016,.137,.133,gap+(.24 if coat else 0.),main],[1.457,shoulder+.025,.115,.111,.50 if coat else (.22 if dress else gap),main]])
	if gown:rows.append_array([[1.488,.172,.100,.094,0.,main],[1.512,.112,.083,.082,0.,main],[1.530,.086,.076,.076,0.,contrast],[1.546,.083,.075,.074,0.,contrast]])
	elif chef:rows.append_array([[1.488,.172,.100,.094,0.,main],[1.512,.112,.083,.082,0.,main],[1.530,.084,.074,.074,0.,main],[1.552,.080,.072,.071,0.,main]])
	elif loose:rows.append_array([[1.484,.174,.099,.093,gap,main],[1.504,.128,.088,.084,gap,main],[1.516,.104,.080,.078,gap,contrast],[1.520,.100,.078,.077,gap,contrast]])
	else:rows.append_array([[1.486,.174,.100,.093,.62 if coat else .36,main],[1.512,.115,.082,.081,.74 if coat else .54,main],[1.526,.088,.075,.075,.86 if coat else .74,main]])
	var turn=PI if loose else 0.
	var around=func(r,a):
		if r[0]>=.984:return torso(r,a)
		var fold=.0045*cos(a*9.+.7)*(1.-smoothstep(hem,.95,r[0]))
		return Vector3((r[1]+fold)*rounded(sin(a)),r[0],((r[2] if cos(a)>0 else r[3])+fold)*rounded(cos(a))-.009)
	shell(rows,64,func(t,r):return around.call(r,turn+lerpf(r[4],TAU-r[4],t)),false)
	if dress or loose:short_sleeves(1.255 if dress else 1.20,.0 if dress else .010)
	else:
		# Plain cuffs. The trim colour belongs to the pens and stethoscope.
		var kept=trim
		trim=contrast
		long_sleeves(main,contrast if gown else main)
		trim=kept
	part="body"
	# Everything below lies on the body at a height, angle and small offset.
	var row_at=func(y):
		var i=0
		while i<rows.size()-2 and rows[i+1][0]<y:i+=1
		var a=rows[i]
		var b=rows[i+1]
		var u=clampf((y-a[0])/maxf(.0001,b[0]-a[0]),0.,1.)
		return [y,lerpf(a[1],b[1],u),lerpf(a[2],b[2],u),lerpf(a[3],b[3],u)]
	var on=func(y,a,out):
		var p=around.call(row_at.call(y),a)
		return p+Vector3(sin(a),0,cos(a))*out
	var patch=func(y0,y1,a0,a1,out,c,n=8):
		var strip_rows=[]
		var steps=maxi(2,ceili((y1-y0)/.035)+1)
		for i in steps:strip_rows.append([lerpf(y0,y1,float(i)/(steps-1)),c])
		shell(strip_rows,n,func(t,e):return on.call(e[0],lerpf(a0,a1,t),out),false)
	if coat:
		for s in [-1,1]:
			# Front facings, lapels, hip pockets and one breast pocket.
			var fold=[]
			for r in rows.slice(8,17):fold.append([r,main.lightened(.05)])
			shell(fold,8,func(t,e):
				var r=e[0]
				var wide=.05+.40*smoothstep(1.24,1.42,r[0])*(1.-smoothstep(1.45,1.53,r[0]))
				var p=torso(r,(r[4]-.01+wide*t)*s)
				return p+Vector3(0,0,.009+.006*sin(t*PI)),false)
			patch.call(.775,.905,.50*s,1.02*s,.006,main.darkened(.05))
			patch.call(.897,.909,.49*s,1.03*s,.008,contrast)
		patch.call(1.252,1.338,.52,.86,.011,main.darkened(.05))
		patch.call(1.300,1.372,.60,.635,.016,trim,2)
		patch.call(1.300,1.366,.67,.70,.016,contrast.darkened(.2),2)
		for i in 3:
			var c=on.call(.86+i*.13,-.05,.009)
			ellipse([[c.y-.008,c.x,c.z,.001,.001,contrast],[c.y,c.x,c.z,.0085,.004,contrast],[c.y+.008,c.x,c.z,.001,.001,contrast]],10)
		patch.call(1.020,1.060,PI-.42,PI+.42,.007,main.darkened(.05),10)
		if variant==0:worn_stethoscope(on)
	elif gown:
		# Wrapped front edge, waist tie with its ends, and stitched yoke.
		patch.call(hem+.02,1.44,.62,.655,.004,main.darkened(.18),2)
		patch.call(1.052,1.078,-PI,PI,.007,main.darkened(.14),56)
		for q in [[.86,.70,.735],[.80,.76,.795]]:patch.call(q[0],1.066,q[1],q[2],.011,contrast,2)
		patch.call(1.395,1.401,-1.1,1.1,.004,main.darkened(.18),24)
	elif dress:
		# A bibbed apron, belt with a buckle, open collar and a fob watch.
		patch.call(hem+.055,1.040,-.92,.92,.010,contrast,30)
		patch.call(1.040,1.300,-.52,.52,.009,contrast,18)
		patch.call(1.036,1.074,-PI,PI,.013,trim,56)
		patch.call(1.034,1.076,-.13,.13,.017,Color("d8b45c").srgb_to_linear(),6)
		patch.call(.80,.905,.34,.74,.014,contrast.darkened(.06))
		for s in [-1,1]:
			var collar=[]
			for r in rows.slice(13,18):collar.append([r,contrast])
			shell(collar,8,func(t,e):
				var r=e[0]
				return torso(r,(r[4]-.02+(.16+.34*smoothstep(1.44,1.50,r[0]))*t)*s)+Vector3(0,.004,.006+.006*sin(t*PI)),false)
		patch.call(1.335,1.375,.545,.575,.009,Color("d8b45c").srgb_to_linear(),2)
		var c=on.call(1.318,.56,.012)
		ellipse([[c.y-.020,c.x,c.z,.001,.001,Color("d8b45c").srgb_to_linear()],[c.y-.014,c.x,c.z,.015,.005,Color("d8b45c").srgb_to_linear()],[c.y,c.x,c.z,.020,.007,Color("f6f2e2").srgb_to_linear()],
			[c.y+.014,c.x,c.z,.015,.005,Color("d8b45c").srgb_to_linear()],[c.y+.020,c.x,c.z,.001,.001,Color("d8b45c").srgb_to_linear()]],14)
	elif chef:
		# Double breasted, with a neckerchief and a long apron tied over the top.
		patch.call(hem+.015,1.47,.335,.352,.0045,main.darkened(.16),2)
		for y in [1.09,1.17,1.25,1.33]:
			for a in [-.26,.26]:
				var c=on.call(y,a,.007)
				ellipse([[c.y-.0095,c.x,c.z,.0001,.0001,trim],[c.y-.006,c.x,c.z,.008,.005,trim],[c.y+.006,c.x,c.z,.008,.005,trim],[c.y+.0095,c.x,c.z,.0001,.0001,trim]],10)
		for s in [-1,1]:patch.call(1.395,1.401,.45*s,.95*s,.005,main.darkened(.12),6)
		# Rolled cloth at the neck with two short ends.
		ellipse([[1.500,0,.002,.096,.090,contrast],[1.512,0,.002,.104,.098,contrast],[1.526,0,.002,.098,.092,contrast],[1.536,0,.002,.084,.080,contrast]],40)
		ellipse([[1.478,0,.108,.0001,.0001,contrast],[1.486,0,.108,.015,.012,contrast],[1.504,0,.106,.016,.013,contrast],[1.513,0,.104,.0001,.0001,contrast]],14)
		for s in [-1,1]:
			shell([[0.,contrast],[.5,contrast],[1.,contrast]],4,func(t,e):return Vector3(s*(.006+.030*e[0])+(t-.5)*.026*(.5+e[0]*.7),1.482-.058*e[0],.114+.010*e[0]),false)
		apron(.52,main.darkened(.03),main.darkened(.12),.020)
	else:
		# Two bows close the back of the patient's gown.
		for y in [1.475,1.20]:
			patch.call(y-.006,y+.006,PI-.16,PI+.16,.006,contrast,8)
			for s in [-1,1]:patch.call(y-.10,y,PI+.035*s,PI+.062*s,.010,contrast,2)
		if sheet:print_gown()

# A long apron over whatever is underneath, open at the back, with its strings in a bow.
func apron(hem,cloth,band,out:=0.):
	var w=hip_width()+.034+out
	var depth=.216+out+.029*maxf(0.,design.butt)+.017*maxf(0.,design.build)
	var rows=[[hem,cloth.darkened(.10)],[hem+.010,cloth.darkened(.10)],[hem+.012,cloth],[lerpf(hem,.95,.35),cloth],[lerpf(hem,.95,.7),cloth],[.95,cloth],[1.00,cloth],[1.030,cloth]]
	var at=func(y,a,off):
		var u=1.-smoothstep(hem,.96,y)
		var waist=smoothstep(.93,1.03,y)
		var x=lerpf(w+.030*u,w-.008,waist)+off
		var z=lerpf(depth+.034*u,depth-.024,waist)+off+.004*cos(a*7.)*u
		return Vector3(x*rounded(sin(a)),y,z*rounded(cos(a))-.009)
	shell(rows,40,func(t,r):return at.call(r[0],lerpf(-1.24,1.24,t),0.),false)
	# Waistband, one wide pocket and the bow.
	shell([[1.016,band],[1.018,band],[1.044,band],[1.046,band]],56,func(t,r):return at.call(r[0],lerpf(-PI,PI,t),.004))
	shell([[.80,cloth.darkened(.05)],[.885,cloth.darkened(.05)],[.890,band],[.902,band]],16,func(t,r):return at.call(r[0],lerpf(-.62,.62,t),.006),false)
	var back=at.call(1.030,PI,.008)
	for s in [-1,1]:
		shell([[-1.,band],[-.4,band],[.4,band],[1.,band]],8,func(t,e):return back+Vector3(s*(.004+.072*t),(.006+.026*t)*e[0]+.010*t,-.012*sin(t*PI)*(1.-e[0]*e[0])),false)
		shell([[0.,band],[.5,band],[1.,band]],4,func(t,e):return back+Vector3(s*(.008+.030*e[0])+(t-.5)*.020,-.13*e[0],-.012-.010*e[0]),false)

# A tall pleated hat, or a plain round one for hot days.
func chef_hat(variant):
	var tall=int(variant)%2==0
	ellipse([[1.708,0,-.008,.113,.124,main],[1.712,0,-.008,.116,.127,main],[1.768 if tall else 1.752,0,-.010,.118,.129,main],[1.770 if tall else 1.754,0,-.010,.114,.125,contrast]],48)
	if tall:
		shell([[1.768,.114,main],[1.800,.128,main],[1.850,.146,main],[1.888,.150,main],[1.912,.136,main],[1.926,.100,main],[1.932,.050,main],[1.933,.0001,main]],96,func(t,r):
			var a=TAU*t
			var fold=.0055*cos(20.*a)*smoothstep(1.765,1.82,r[0])*(1.-smoothstep(1.905,1.933,r[0]))
			return Vector3((r[1]+fold)*sin(a)+.010*smoothstep(1.80,1.93,r[0]),r[0]-.010*sin(a+1.)*smoothstep(1.85,1.93,r[0]),(r[1]+fold)*1.05*cos(a)-.012))
	else:
		ellipse([[1.754,0,-.010,.114,.125,main],[1.782,0,-.012,.111,.122,main],[1.790,0,-.012,.100,.110,main],[1.792,0,-.012,.0001,.0001,main]],48)

func short_sleeves(cuff,flare):
	part="sleeve"
	for s in [-1,1]:
		side=s
		var arm=[[cuff,.055,.078+flare,.086+flare,contrast],[cuff+.020,.052,.077+flare,.085+flare,contrast],[cuff+.022,.052,.077+flare,.085+flare,main],
			[1.38,.02,.083,.093,main],[1.441,0,.087,.096,main],[1.48,-.012,.07,.08,main],[1.51,-.04,.004,.006,main]]
		shell(arm,28,func(t,r):
			var size=1.+A.band(r[0],1.294,.19)*(.12*design.build+.20*design.muscle)
			return Vector3(side*(shoulder+r[1]+A.shoulder_shift(r[0],design))+r[2]*size*sin(t*TAU),r[0],r[3]*size*cos(t*TAU)-.005))

# Small repeated sprigs, clear of the hem band.
func print_gown():
	var ink="#"+trim.linear_to_srgb().to_html(false)
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="512">'
	for y in range(12,500,26):
		for x in range(8+int(y/26)%2*17,1024,34):
			if x>=512 and y>294:continue
			svg+='<path d="M%d %dl4 5 -4 5 -4 -5Z" fill="%s"/>'%[x,y,ink]
	var layer=Image.new()
	if layer.load_svg_from_string(svg+"</svg>")==OK:
		layer.convert(Image.FORMAT_RGBA8)
		sheet.blend_rect(layer,Rect2i(0,0,1024,512),Vector2i.ZERO)

# A soft round cord through a list of points.
func cord(points,radius,c,n=8):
	var rows=[]
	for i in points.size():rows.append([i,c])
	shell(rows,n,func(t,r):
		var i=r[0]
		var way=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var u=way.cross(Vector3(.2,.1,1.)).normalized()
		return points[i]+(u*cos(t*TAU)+way.cross(u)*sin(t*TAU))*radius)

func worn_stethoscope(on):
	var rubber=trim
	var steel=Color("c9d1d5").srgb_to_linear()
	var path=[]
	# Round the back of the neck and down both sides of the chest.
	for q in [[1.215,.30],[1.27,.30],[1.33,.33],[1.39,.42],[1.44,.60],[1.485,.95],[1.522,1.5]]:path.append(on.call(q[0],q[1],.016))
	path.append(on.call(1.536,PI-.9,.012))
	path.append(on.call(1.540,PI,.012))
	path.append(on.call(1.536,PI+.9,.012))
	for q in [[1.522,-1.5],[1.485,-.95],[1.44,-.60],[1.39,-.44],[1.34,-.36],[1.30,-.34]]:path.append(on.call(q[0],q[1],.016))
	cord(path,.0062,rubber)
	# Chest piece on one side, ear tubes on the other.
	var c=on.call(1.196,.30,.020)
	ellipse([[c.y-.024,c.x,c.z,.001,.001,steel],[c.y-.018,c.x,c.z,.017,.007,steel],[c.y,c.x,c.z,.024,.009,steel],[c.y+.018,c.x,c.z,.017,.007,steel],[c.y+.024,c.x,c.z,.001,.001,steel]],16)
	for s in [-1,1]:
		cord([on.call(1.302,-.34,.016),on.call(1.27,-.34+.07*s,.017),on.call(1.225,-.34+.11*s,.018),on.call(1.185,-.34+.06*s,.019)],.0036,steel,6)
		var e=on.call(1.180,-.34+.05*s,.020)
		ellipse([[e.y-.007,e.x,e.z,.001,.001,rubber],[e.y,e.x,e.z,.0075,.0075,rubber],[e.y+.007,e.x,e.z,.001,.001,rubber]],8)

# Tied cotton cap. The second and later variants add a pleated mask.
func scrub_cap(variant):
	ellipse([[1.700,0,-.010,.110,.121,contrast],[1.724,0,-.010,.112,.123,contrast],[1.726,0,-.010,.114,.125,main],[1.760,0,-.012,.117,.129,main],
		[1.800,0,-.016,.110,.122,main],[1.832,0,-.022,.084,.096,main],[1.848,0,-.026,.048,.058,main],[1.853,0,-.028,.0001,.0001,main]],48)
	# Ties at the nape.
	for s in [-1,1]:
		shell([[1.625,contrast],[1.66,contrast],[1.70,contrast]],4,func(t,e):return Vector3(s*(.012+.030*(1.705-e[0])/.08)+(t-.5)*.012,e[0],-.128-.10*(1.70-e[0])),false)
	if int(variant)%2==0:return
	var cloth=contrast.lerp(main,.45)
	# Three pleats over the nose and under the chin.
	var rows=[]
	for q in [[1.542,.036,.050],[1.546,.050,.074],[1.560,.066,.098],[1.576,.074,.111],[1.578,.077,.115],[1.594,.080,.120],[1.596,.083,.124],[1.612,.084,.125],[1.614,.086,.128],[1.632,.084,.128],[1.644,.080,.122],[1.648,.078,.118]]:
		rows.append([q[0],q[1],q[2],cloth])
	shell(rows,22,func(t,r):
		var a=lerpf(-1.42,1.42,t)
		return Vector3(r[1]*sin(a),r[0]-.012*absf(sin(a)),(r[2]+.006)*cos(a)),false)
	for s in [-1,1]:
		for q in [[1.632,1.664],[1.572,1.612]]:
			shell([[0.,contrast],[1.,contrast]],10,func(t,e):
				var a=lerpf(1.36,2.95,t)*s
				return Vector3(lerpf(.088,.104,t)*sin(a),lerpf(q[0],q[1],t)+.006*e[0],lerpf(.112,.118,t)*cos(a)-.008),false)

# Folded linen cap with a ribbon, pinned high at the back of the head.
func nurse_cap():
	shell([[1.742,.90,main],[1.752,.98,main],[1.762,1.,main],[1.764,1.01,contrast],[1.776,1.02,contrast],[1.778,1.02,main],[1.812,1.05,main],[1.834,1.06,main]],40,func(t,r):
		var a=lerpf(-2.0,2.0,t)
		var lift=.022*cos(a)*smoothstep(1.76,1.83,r[0])
		return Vector3(.108*r[1]*sin(a),r[0]+lift-.018*(1.-cos(a))*.5,.112*r[1]*cos(a)-.022),false)
	shell([[0.,main],[.35,main],[.7,main],[1.,main]],24,func(t,r):
		var a=lerpf(-2.0,2.0,t)
		var u=1.-r[0]*.96
		return Vector3(.114*u*sin(a),1.812+.020*r[0]+.012*cos(a)*u,.117*u*cos(a)-.022-.03*r[0]),false)

func top_hat():
	# Curled brim, slightly waisted crown and a wide band.
	shell([[1.706,.16,contrast],[1.712,.93,main],[1.714,1.,trim],[1.721,1.,trim],[1.723,.97,main],[1.722,.14,main],[1.728,0.,main]],56,func(t,r):
		var a=TAU*t
		var curl=.030*pow(absf(sin(a)),3.)*r[1]-.010*absf(cos(a))*r[1]
		return Vector3(sin(a)*lerpf(.112,.176,r[1]),r[0]+curl,-.006+cos(a)*lerpf(.124,.192,r[1])))
	ellipse([[1.715,0,-.006,.113,.124,contrast],[1.764,0,-.006,.110,.121,contrast],[1.765,0,-.006,.112,.123,trim],[1.771,0,-.006,.112,.123,trim],
		[1.772,0,-.006,.109,.120,main],[1.84,0,-.006,.106,.116,main],[1.90,0,-.006,.112,.122,main],[1.938,0,-.006,.119,.129,main],
		[1.943,0,-.006,.115,.125,main],[1.944,0,-.006,.0001,.0001,main]],48)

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
	long_sleeves(contrast if sport else main,main if sport else contrast)

func long_sleeves(sleeve,cuff,turnback=0.):
	part="sleeve"
	for s in [-1,1]:
		side=s
		var arm=[[.909,.112,.032,.038,.046,cuff],[.924,.11,.028,.04,.047,cuff],
			[.926,.11,.028,.04,.047,trim],[.934,.109,.027,.04,.048,trim],
			[.935,.109,.027,.04,.048,cuff],[.952,.106,.022,.045,.051,cuff],
			[.96,.104,.019,.049,.057,sleeve],[1.05,.09,0,.059,.068,sleeve],
			[1.11,.081,-.007,.06,.069,sleeve],[1.16,.072,-.012,.058,.062,sleeve],
			[1.23,.057,-.01,.064,.07,sleeve],[1.295,.043,-.008,.068,.077,sleeve],
			[1.38,.019,0,.078,.087,sleeve],[1.441,0,0,.086,.096,sleeve],
			[1.478,-.012,0,.07,.08,sleeve],[1.5,-.027,0,.048,.054,sleeve],
			[1.51,-.044,0,.002,.002,sleeve]]
		if turnback>0.:
			# A deep turned-back cuff edged with braid.
			for row in arm:
				if row[0]>.95:continue
				row[5]=cuff if row[0]<.935 else trim
			arm.insert(6,[.958,.105,.020,.049,.057,cuff])
			arm.insert(7,[.99+turnback,.100,.014,.060,.069,cuff])
			arm.insert(8,[.997+turnback,.099,.013,.0605,.0695,trim])
			arm.insert(9,[1.006+turnback,.098,.012,.0605,.0695,trim])
			arm.insert(10,[1.007+turnback,.098,.012,.054,.063,sleeve])
			arm=arm.filter(func(row):return row[0]<.98 or row[0]>=.99+turnback)
		shell(arm,28,func(t,r):
			var center=Vector3(side*(shoulder+r[1]),r[0],r[2])
			var size=1.+A.band(r[0],1.294,.19)*(.12*design.build+.20*design.muscle)
			var shift=A.shoulder_shift(r[0],design)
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

# Each shoe gets a separate half of the editable sheet. Reserve the top
# portion for straps, stitching and laces, and the rest for the upper.
func summer_shoe():
	var x=.103*side
	var foot=design.feet*.0175
	var sandal=shape=="flip"
	var rows=[[-.009,x,.061+foot,.001,.001,contrast],[-.008,x,.061+foot,.064,.159+foot,contrast],
		[.003,x,.061+foot,.064,.159+foot,trim],[.006,x,.061+foot,.064,.159+foot,main]]
	if sandal:
		rows.append([.007,x,.061+foot,.001,.001,main])
	else:
		rows.append_array([[.016,x,.061+foot,.064,.159+foot,trim],[.02,x,.061+foot,.064,.159+foot,main],
			[.049,x,.061+foot,.062,.155+foot,main],[.073,x,.056+foot,.059,.15+foot,main],
			[.085,x,.049+foot,.057,.131+foot,main],[.094,x,.014,.05,.086,main],
			[.101,x,0,.05,.075,contrast],[.104,x,0,.042,.065,contrast]])
	shell(rows,36,func(t,r):
		var a=t*TAU
		var toe=smoothstep(0.,.65,cos(a))*(1.-smoothstep(.049,.092,r[0]))
		var power=lerpf(.78,.48,toe)
		var y=r[0]
		if shape=="clog":y-=maxf(0.,y-.028)*smoothstep(.1,.7,-cos(a))
		return Vector3(x+(r[3]+.005*toe)*signf(sin(a))*pow(absf(sin(a)),power),y,
			r[2]+(r[4]+.012*toe)*signf(cos(a))*pow(absf(cos(a)),power)))
	if sandal:
		for s in [-1,1]:
			shell([[-.009,contrast],[.005,contrast],[.01,trim]],14,func(t,r):
				return Vector3(x+s*.062*sin(t*PI*.5),.067+.043*sin(t*PI)-.062*t*t,
					.158+foot*2.-.13*t+r[0]),false)
	elif shape=="clog":
		shell([[.054,contrast],[.068,contrast],[.071,trim]],24,func(t,r):
			return Vector3(x+.064*cos(PI*t),r[0]+.014*sin(PI*t),.032-.121*sin(PI*t)),false)
		for j in 2:
			for k in [-1,0,1]:
				var cx=x+k*.026
				var cz=.119+.038*j+foot*1.7
				var cy=.094-.004*j-.002*abs(k)
				ellipse([[cy,cx,cz,.008,.009,main.darkened(.78)],[cy+.001,cx,cz,.0001,.0001,main.darkened(.78)]],10)
	else:
		var tennis=shape=="tennis"
		for i in (4 if tennis else 2):
			shell([[0.,trim],[.006,trim]],10,func(t,r):
				return Vector3(x+.058*(t-.5),.092+i*.003-.005*pow(t*2.-1.,2.),.112-i*.014+r[0]+foot),false)
		if tennis:
			for s in [-1,1]:
				for i in 2:
					shell([[0.,contrast],[.014,contrast]],6,func(t,r):
						return Vector3(x+s*(.065-.005*t),.025+.047*t,.048+.028*i-.034*t+r[0]),false)
		else:
			shell([[.079,trim],[.083,trim]],28,func(t,r):
				return Vector3(x+.049*cos(t*PI),r[0],.057+(.142+foot*2)*sin(t*PI)),false)

func resort_shirt(variant):
	var night=shape in ["nightshirt","maid_dress"]
	var opened=shape=="aloha_open"
	var gap=.33 if opened else 0.
	var y=[.71,.745,.68][variant%3] if night else .984
	if shape=="maid_dress":y=.605
	var w=hip_width()
	var front=.174 if design.model=="mara" else .147
	var rows=[]
	if night:
		var depth=.22+.028*maxf(0.,design.butt)
		for dy in [0.,.012,.024,.14,.22]:
			rows.append([y+dy,w+.05-dy*.16,depth-dy*.21,depth+.01-dy*.17,0.,contrast if dy==.012 else main])
	rows.append_array([[.984,.196,.155,.167,gap,main],[1.05,.186,.144,.15,gap,main],
		[1.155,.178,.129,.136,gap,main],[1.24,.18,.146,.141,gap,main],
		[1.31,shoulder,front,.14,gap,main],[1.367,shoulder+.004,front-.006,.136,gap,main],
		[1.41,shoulder+.015,.134,.127,gap,main],[1.455,shoulder+.022,.112,.107,.5 if opened else (.12 if night else .29),main],
		[1.486,.17,.099,.093,.64,main],[1.51,.113,.08,.079,.78,main],[1.523,.075,.069,.072,.87,main]])
	if night:
		rows[-4][4]=[.16,.44,.02][variant%3]
		rows[-3][4]=[.38,.62,.14][variant%3]
	shell(rows,56,func(t,r):return shirt_point(r,lerpf(r[4],TAU-r[4],t)),false)
	for s in [-1,1]:
		var edging=[]
		for r in rows:
			if night and r[0]<1.41:continue
			edging.append([r,trim if night else contrast])
		shell(edging,6,func(t,e):
			var r=e[0]
			var lapel=.085 if night else .049+.39*A.band(r[0],1.455,.063)
			return shirt_point(r,s*(r[4]+lapel*t))+Vector3.BACK*(.003+.006*sin(PI*t)),false)
	part="sleeve"
	for s in [-1,1]:
		side=s
		var cuff=[1.31,1.35,1.225][variant%3] if night else 1.235
		var arm=[[cuff,.056,.076,.084,contrast],[cuff+.012,.054,.076,.084,trim],
			[cuff+.018,.053,.076,.084,main],[1.38,.02,.083,.093,main],
			[1.441,0,.087,.096,main],[1.48,-.012,.07,.08,main],[1.51,-.04,.004,.006,main]]
		shell(arm,28,func(t,r):
			var size=1.+A.band(r[0],1.294,.19)*(.12*design.build+.20*design.muscle)
			var shift=A.shoulder_shift(r[0],design)
			return Vector3(side*(shoulder+r[1]+shift)+r[2]*size*sin(t*TAU),r[0],r[3]*size*cos(t*TAU)-.005))
	if sheet:print_fabric(variant%3,night,opened)

func shirt_point(r,a):
	if r[0]>=.984:return torso(r,a)
	var fold=.006*cos(a*10.)*(1.-smoothstep(.7,.97,r[0]))
	return Vector3((r[1]+fold)*rounded(sin(a)),r[0],(r[2]+fold)*rounded(cos(a))-.009)

# Bake the original print into the same atlas used by Edit Design.
func print_fabric(variant,night,opened):
	var dye="#"+contrast.linear_to_srgb().to_html(false)
	var ink="#"+trim.linear_to_srgb().to_html(false)
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="512">'
	if shape=="maid_dress":
		# The open edges of the original UV strip meet at the apron centre.
		svg+='<rect y="244" width="512" height="25" fill="%s"/>'%dye
		for x in [0,512]:
			svg+='<g transform="translate(%d 0) scale(%d 1)">'%[x,1 if x==0 else -1]
			svg+='<path fill="%s" d="M0 42L62 16L34 80Z M0 94H42L32 253H0Z M0 255H76L105 417Q96 453 0 454Z"/>'%dye
			for i in 9:svg+='<circle cx="%d" cy="%d" r="9" fill="%s"/>'%[i*12,453-i*i*.36,dye]
			svg+='<path fill="none" stroke="#bdad9b" stroke-width="3" d="M32 311H77V364Q50 380 32 364Z"/></g>'
	elif night and variant==2:
		for x in range(8,1024,16):svg+='<rect x="%d" width="3" height="512" fill="%s"/>'%[x,dye]
	else:
		var gap=48 if night else 66
		for y in range(24,512,gap):
			for x in range(18+int(y/gap)%2*gap/2,1024,gap):
				svg+='<g transform="translate(%d %d) rotate(%d)">'%[x,y,(x*7+y)%360]
				if night and variant==0:
					svg+='<path d="M0 -10L2 -2L9 0L2 2L0 10L-2 2L-9 0L-2 -2Z" fill="%s"/>'%dye
				else:
					if night:svg+='<g transform="scale(.45)">'
					for i in 3:
						svg+='<path transform="rotate(%d)" d="M0 0Q-22 -13 -6 -32Q7 -17 0 0" fill="%s"/>'%[i*85,ink]
					for i in 5:
						svg+='<ellipse transform="rotate(%d)" cy="-9" rx="7" ry="10" fill="%s"/>'%[i*72,dye]
					svg+='<circle r="4" fill="%s"/>'%ink
					if night:svg+='</g>'
				svg+='</g>'
	if not opened and not night:
		for y in range(131,498,75):svg+='<circle cx="773" cy="%d" r="5" fill="%s"/>'%[y,ink]
	var layer=Image.new()
	if layer.load_svg_from_string(svg+"</svg>")==OK:
		layer.convert(Image.FORMAT_RGBA8)
		sheet.blend_rect(layer,Rect2i(0,0,1024,512),Vector2i.ZERO)
