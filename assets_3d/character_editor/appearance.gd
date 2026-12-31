extends RefCounted
const Layers=preload("res://layers.gd")
## Shared by Studio and the runtime. Recipes have no model paths or executable fields.
const PNG=preload("res://tattoo_png.gd")
const SKIN=preload("res://skin.gdshader")
const BodyHair=preload("res://body_hair.gd")
const Cuts=preload("res://hairstyles.gd")
const SKINS=["f7dbce","f6dbc2","f3ceb3","e6b28c","cc906a","b97a54","975b40","75452f","543328","412721"]
const HAIR=["241c1a","513329","885739","a84e30","cc9e59","e7ce96","88817d","ded8cc"]
const CONTROLS=["build","muscle","shoulders","waist","hips","chest","butt","hands","feet","jaw","nose","cheeks","eye_spacing"]
const REGIONS=["arm_hair","leg_hair","belly_hair","chest_hair","pubic_hair"]
const DETAILS=["variation","freckles","marks"]+REGIONS
# Things a recipe may say, from 0 to 1. Left out, everybody gets something that suits them.
const OPTIONAL=["age","makeup","beard"]
const EYES={"Dark brown":"32190d","Brown":"553015","Hazel":"70501f","Amber":"8d5a1e","Green":"56703f","Grey":"66757b","Blue":"41719a","Pale blue":"789fb8"}
static func maximum(key):
	return 1.65 if key in ["build","muscle"] else 1.

static func defaults(d):
	if not d is Dictionary:return
	if not d.has("hairstyle"):d.hairstyle="Original"
	for key in REGIONS+["chest","butt","hands","feet"]:
		if not d.has(key):d[key]=0.

const STAMPS=["North star","Anchor","Heart","Crescent","Swallow","Fern"]
const ICONS=[
	'<path d="M50 4L59 37 94 50 59 59 50 96 41 59 6 50 41 37Z"/><circle cx="50" cy="50" r="28" fill="none" stroke-width="4"/>',
	'<g fill="none" stroke-width="7"><circle cx="50" cy="18" r="10"/><path d="M50 29V87M25 38H75M12 54Q14 78 50 88Q86 78 88 54M6 67L12 53 26 62M74 62L88 53 94 67"/></g>',
	'<path d="M50 89C42 79 5 57 6 32Q16 1 50 24Q84 1 94 32C95 57 58 79 50 89Z"/>',
	'<path d="M66 5A46 46 0 1 0 92 72A40 40 0 0 1 66 5Z"/><path d="M73 17L77 30 91 34 77 38 73 52 69 38 55 34 69 30Z"/>',
	'<path d="M4 13Q35 26 47 45L68 9 65 41Q73 35 82 41L96 43 77 49 56 64 65 90 43 71 21 92 35 62 15 49 32 50Z"/>',
	'<path d="M48 95Q54 35 48 10" stroke-width="4"/><path d="M50 77Q12 69 14 49Q38 53 50 77M50 67Q86 59 87 39Q62 44 50 67M50 53Q18 43 22 25Q40 30 50 53M50 44Q73 33 74 17Q57 22 50 44M50 32Q36 14 48 4Q59 14 50 32"/>'
]
# Where the skin maps are. Set by whoever loads a body, since that is where they live.
static var folder=""
static var maps={}
static func map(name):
	if not maps.has(name):
		var img=Image.new()
		if img.load(folder.path_join("skin/"+name+".png"))!=OK:
			push_warning("Missing skin map "+name)
			return null
		img.generate_mipmaps()
		maps[name]=ImageTexture.create_from_image(img)
	return maps[name]

# A number from 0 to 1 that is always the same for the same person.
static func chance(d,what):
	return (hash("%s/%s"%[int(d.pattern),what])%1000)/1000.

# Age, make-up, stubble and eyes, chosen or not.
static func looks(d):
	var hair=Color(d.hair)
	var grey=hair.s<.2 and hair.get_luminance()>.12
	var fair=Color(d.skin).srgb_to_linear().get_luminance()
	var out={"age":d.get("age",.62+.28*chance(d,"age") if grey else .04+.34*chance(d,"age"))}
	var painted=chance(d,"makeup")
	out.makeup=d.get("makeup",(0. if painted<.34 else painted) if d.model=="mara" else (.45 if painted>.97 else 0.))
	out.beard=d.get("beard",.12+.75*pow(chance(d,"beard"),1.5) if d.model=="leo" else 0.)
	var eyes=d.get("eyes","")
	if not eyes:
		# Blue eyes want fair skin. Most of the world has brown.
		var odds={"Dark brown":2.5+9.*(1.-smoothstep(.05,.30,fair)),"Brown":3.,"Hazel":2.*smoothstep(.10,.32,fair),"Amber":.8,"Green":1.3*smoothstep(.30,.5,fair),"Grey":1.1*smoothstep(.40,.58,fair),"Blue":3.2*smoothstep(.38,.6,fair),"Pale blue":1.8*smoothstep(.45,.62,fair)}
		var total=0.
		for key in odds:total+=odds[key]
		var at=chance(d,"eyes")*total
		for key in odds:
			at-=odds[key]
			if at<=0.:
				eyes=EYES[key]
				break
		if not eyes:eyes=EYES["Brown"]
	out.eyes=eyes
	# Brows are a shade or two darker than the hair, whatever has been done to it.
	var line=hair.lerp(Color("241812"),.45 if hair.get_luminance()>.10 else .15)
	if grey:line=hair.lerp(Color("5b5148"),.55)
	elif hair.s>.72 and hair.get_luminance()>.12 and (hair.h>.13 and hair.h<.97):line=Color("3a261c")
	out.brow=line
	return out

static var atlas:Texture2D
static var meshes={}
static func sheet():
	if not atlas:
		var svg='<svg xmlns="http://www.w3.org/2000/svg" width="1152" height="192" viewBox="0 0 600 100">'
		for i in ICONS.size():svg+='<g fill="white" stroke="white" transform="translate(%d 0)">'%(i*100)+ICONS[i]+'</g>'
		var img=Image.new()
		if img.load_svg_from_string(svg+"</svg>")!=OK:return null
		img.generate_mipmaps()
		atlas=ImageTexture.create_from_image(img)
	return atlas

static func preset(model="mara"):
	var d={"version":1,"model":model,"name":"","skin":"b87550" if model=="mara" else "e1a077","hair":"402633" if model=="mara" else "70402e","height":1.0,"variation":.75,"freckles":.18,"marks":.25,"pattern":21,"tattoos":[]}
	defaults(d)
	for key in CONTROLS:d[key]=0.
	return d

static func random_adult():
	var d=preset(["mara","leo"].pick_random())
	d.hairstyle=Cuts.STYLES.pick_random()
	d.skin=SKINS.pick_random()
	d.hair=HAIR.pick_random()
	d.height=randf_range(.96,1.04)
	d.pattern=randi_range(1,9999)
	for key in CONTROLS:d[key]=clampf(randfn(0,.56),-1,maximum(key))
	for key in DETAILS:d[key]=randf_range(.32 if key=="variation" else .0,.96)
	for key in REGIONS:
		d[key]=randf_range(.12,.82) if randf()<.38 else 0.
	return d

static func valid(d):
	defaults(d)
	if not d is Dictionary or d.get("version")!=1 or d.get("model") not in ["mara","leo"]:return false
	if d.hairstyle not in Cuts.STYLES:return false
	var shade=d.get("body_hair","")
	if not shade is String or (shade and not shade.is_valid_html_color()):return false
	var iris=d.get("eyes","")
	if not iris is String or (iris and not iris.is_valid_html_color()):return false
	for key in OPTIONAL:
		if d.has(key) and (typeof(d[key]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(d[key]) or d[key]<0 or d[key]>1):return false
	var traits=d.get("personality",{})
	if not traits is Dictionary:return false
	for value in traits.values():
		if typeof(value) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(value) or value<0 or value>100:return false
	if not d.get("name") is String or d.name.strip_edges().is_empty() or d.name.length()>32:return false
	for key in ["skin","hair"]:
		if not d.get(key) is String or not d[key].is_valid_html_color():return false
	for key in CONTROLS+DETAILS+["height","pattern"]:
		if typeof(d.get(key)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(d[key]):return false
		if key in CONTROLS and (d[key]<-1 or d[key]>maximum(key)):return false
		if key in DETAILS and (d[key]<0 or d[key]>1):return false
	if d.height<.96 or d.height>1.04 or abs(d.pattern)>9999:return false
	if not d.get("tattoos") is Array:return false
	for t in d.tattoos:
		if not t is Dictionary or not t.get("design") is String:return false
		if t.has("png"):
			if not PNG.unpack(t.png):return false
		elif t.design not in STAMPS:return false
		if not t.get("ink") is String or not t.ink.is_valid_html_color():return false
		for key in ["at","normal","up"]:
			if not t.get(key) is Array or t[key].size()!=3:return false
			for n in t[key]:
				if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or abs(n)>3:return false
		for key in ["size","angle","opacity"]:
			if typeof(t.get(key)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(t[key]):return false
		if t.size<.02 or t.size>.25 or abs(t.angle)>180 or t.opacity<0 or t.opacity>1:return false
	return true

# Files in people/ that are the hotel's word lists and not people.
const RESERVED=["names","towns","jobs","reasons","travel","pasts"]

static func person_path(base,id)->String:
	if Layers.project and id not in RESERVED:
		var own=Layers.project.path_join("people/"+id+".json")
		if FileAccess.file_exists(own):return own
	return Layers.at(base.path_join("characters/collection/"+id+".json"))

# Everybody unique. The project's own people come first, and one with the same file name as
# somebody in the library is used instead of them.
static func collection(base,paths=null):
	var out=[]
	var seen=[]
	for folder in ([Layers.project.path_join("people")] if Layers.project else [])+[base.path_join("characters/collection")]:
		for file in Layers.files(folder):
			if not file.ends_with(".json") or file in seen:continue
			var local=Layers.project!="" and folder.begins_with(Layers.project+"/")
			if local and file.get_basename() in RESERVED:continue
			var path=Layers.at(folder.path_join(file))
			var d=JSON.parse_string(FileAccess.get_file_as_string(path))
			if valid(d):
				seen.append(file)
				out.append(d)
				if paths!=null:paths.append(path)
			else:push_warning("Skipping invalid character "+path)
	return out

static func vec(a):
	return Vector3(a[0],a[1],a[2])

static func ink(material,designs):
	var centers=PackedVector4Array()
	var rights=PackedVector4Array()
	var downs=PackedVector4Array()
	var inks=PackedVector4Array()
	var images=[]
	for t in designs:
		var normal=vec(t.normal).normalized()
		var u=vec(t.up).cross(normal).normalized().rotated(normal,deg_to_rad(-t.angle))
		var v=u.cross(normal)
		var col=Color(t.ink).srgb_to_linear()
		centers.append(Vector4(t.at[0],t.at[1],t.at[2],t.size))
		rights.append(Vector4(u.x,u.y,u.z,clampf(t.size*.34,.016,.046)))
		var slot=STAMPS.find(t.design)
		if t.has("png"):
			if t.png not in images:images.append(t.png)
			slot=-1-images.find(t.png)
		downs.append(Vector4(v.x,v.y,v.z,slot))
		inks.append(Vector4(col.r,col.g,col.b,t.opacity))
	material.set_shader_parameter("count",designs.size())
	if images:
		material.set_shader_parameter("pictures",PNG.atlas(images))
		material.set_shader_parameter("columns",float(mini(images.size(),16)))
	if designs:
		if designs.size()>8:
			var packed=PackedVector4Array()
			for i in designs.size():
				packed.append(centers[i])
				packed.append(rights[i])
				packed.append(downs[i])
				packed.append(inks[i])
			var rows=ceili(designs.size()/64.)
			packed.resize(256*rows)
			var img=Image.create_from_data(256,rows,false,Image.FORMAT_RGBAF,packed.to_byte_array())
			material.set_shader_parameter("placements",ImageTexture.create_from_image(img))
			return
		for a in [centers,rights,downs,inks]:a.resize(8)
		material.set_shader_parameter("center",centers)
		material.set_shader_parameter("across",rights)
		material.set_shader_parameter("down",downs)
		material.set_shader_parameter("ink",inks)

static func tint(mat,d):
	mat.set_shader_parameter("skin",Color(d.skin))
	mat.set_shader_parameter("hair",Color(d.hair))
	mat.set_shader_parameter("body_hair",Color(d.body_hair if d.get("body_hair","") else d.hair))
	for key in DETAILS+["pattern"]:mat.set_shader_parameter(key,float(d[key]))
	var own=looks(d)
	for key in OPTIONAL:mat.set_shader_parameter(key,float(own[key]))
	mat.set_shader_parameter("iris",Color(own.eyes))
	mat.set_shader_parameter("brow",own.brow)
	# Muscle shows on a lean body and hides under a comfortable one.
	mat.set_shader_parameter("tone",clampf(.62+.42*d.muscle-.34*d.build,.18,1.35))
	ink(mat,d.tattoos)

static func band(y,c,r):
	return 1.-smoothstep(0.,r,absf(y-c))

# Move upper arms and fitted sleeves together. Taper towards the fixed elbow.
static func shoulder_shift(y,d):
	if d.model!="leo":return .015*d.shoulders*band(y,1.42,.18)
	var spread=.015*d.shoulders+.010*d.muscle+.007*d.build
	return spread*smoothstep(1.16,1.38,y)*(1.-smoothstep(1.46,1.56,y))

# The same smooth volumes are evaluated on every LOD in neutral metres.
static func shape(p,d):
	var x=absf(p.x)
	var y=p.y
	var z=p.z
	if y>1.55:
		var front=smoothstep(.025,.083,z)
		p.x*=1.+d.jaw*.155*band(y,1.602,.059)+d.cheeks*.075*band(y,1.646,.046)
		p.x+=signf(p.x)*.006*d.eye_spacing*band(x,.034,.034)*band(y,1.676,.028)*front
		p.z+=d.nose*.009*front*band(x,0,.023)*band(y,1.646,.037)
		return p
	var build=d.build
	var strength=d.muscle
	var shoulder=band(y,1.42,.18)
	# On both adult templates the neutral hip ends before 184 mm and
	# the inner forearm starts beyond 218 mm. Keep this gap down to
	# the fingertips, blending into the shoulder only above the elbow.
	var arm=lerpf(smoothstep(.185,.215,x),smoothstep(.168,.23,x),smoothstep(1.16,1.3,y))
	var leg=(1.-smoothstep(.76,.985,y))*(1.-arm)
	var flesh=build*.12+strength*.08
	var thigh=band(y,.72,.28)
	var calf=band(y,.34,.19)
	var waist=band(y,1.119,.224)
	var pelvis=band(y,.949,.19)
	var torso=(1.-arm)*(1.-leg)
	var bicep=band(y,1.294,.19)*smoothstep(1.16,1.25,y)
	var change=torso*(waist*(d.waist*.16+build*.2)+pelvis*(d.hips*.105+build*.1)+shoulder*(d.shoulders*.085+strength*.06+build*.055))
	var limb=arm*bicep*(flesh+strength*.12)+leg*(thigh+calf*.6)*flesh
	var axis=.10 if y<1. else (.188 if d.model=="mara" else .212)+(1.44-y)*.23
	p.x+=signf(p.x)*(x*change+(x-axis)*limb+.015*d.shoulders*arm*shoulder)
	p.z*=1.+change+limb+torso*(waist*build*.125+strength*.07*band(y,1.33,.12))
	if d.model=="leo":
		if y>1.16:
			# Carry the deltoid outward with the upper rib cage, avoiding
			# a pinch where the torso and upper-arm masks meet.
			var cap=band(y,1.407,.163)*smoothstep(.14,.23,x)
			var lateral=minf(x/.17,1.)*shoulder_shift(y,d)
			var arm_size=(x-axis)*limb*.82+.004*strength*cap
			var midriff=x*torso*waist*(d.waist*.16+build*.2)
			var target=signf(p.x)*(x+lateral+arm_size+midriff)
			p.x=lerpf(p.x,target,smoothstep(1.16,1.26,y))
			# Vary depth across a broad shelf, leaving a sternum channel.
			var outer=smoothstep(.08,.175,x)
			var bottom=1.289+.048*outer
			var pec=smoothstep(bottom-.036,bottom+.044,y)*(1.-smoothstep(1.38,1.478,y))
			pec*=smoothstep(.018,.086,z)*(1.-smoothstep(.127,.189,x))
			var relief=.016*d.chest+.004*strength
			p.z+=pec*relief*(.56+.44*smoothstep(0.,.036,x))
			p.z+=z*cap*(.075*strength+.04*build)
			p.y+=.006*strength*cap*smoothstep(1.36,1.48,y)
	else:
		var center=1.-smoothstep(.135,.19,x)
		p.z+=.052*d.chest*center*smoothstep(.014,.11,z)*band(y,1.326,.139)
	if z<-.025 and x<.185 and y>.76 and y<1.11:
		# Broad paired gluteal volumes flow from the sacrum into the thighs.
		# Separate the two lobes even at the low end of the size control.
		var back=smoothstep(.025,.097,-z)*(1.-smoothstep(.13,.185,x))
		var lobe=band(x,.066,.109)
		var fullness=band(y,.926,.104 if y<.926 else .178)
		var crease=band(x,0.,.026+.022*smoothstep(.89,1.015,y))*band(y,.913,.132)
		var fold=band(y,.839+.018*smoothstep(.082,.155,x),.036)*band(x,.073,.094)
		var depth=(.016+.029*d.butt)*fullness*(.50+.50*lobe)
		depth+=.009*band(y,.982,.12)*band(x,.044,.113)
		depth-=(.028+.009*d.butt)*crease+(.004+.002*d.butt)*fold
		p.z-=back*depth
	# Extend the forefoot along +Z. Leave heel, ankle, width and sole intact.
	if y<.15:
		p.z+=d.feet*.035*smoothstep(.04,.195,z)*(1.-smoothstep(.09,.15,y))
	elif y<.94 and x>.215:
		var hand=d.hands*.14*(1.-smoothstep(.825,.94,y))
		var wrist=.302 if d.model=="mara" else .326
		p.x+=(p.x-signf(p.x)*wrist)*hand
		p.z+=(z-.036)*hand
		p.y+=(y-.89)*hand
	return p

# Rebuild surface lighting from the deformed triangles. Blend
# into the authored normals at the edges of the edited area.
static func body_normals(points,normals,ids,scale_m,upper):
	var sums=PackedVector3Array()
	sums.resize(points.size())
	for k in range(0,ids.size(),3):
		var a=ids[k]
		var p=points[a]/scale_m
		if not (upper and p.y>1.115 and p.y<1.59):
			if p.y<.64 or p.y>1.26 or p.z>.08 or absf(p.x)>.25:continue
		var b=ids[k+1]
		var c=ids[k+2]
		var n=(points[c]-points[a]).cross(points[b]-points[a])
		sums[a]+=n
		sums[b]+=n
		sums[c]+=n
	for j in points.size():
		if sums[j]==Vector3.ZERO:continue
		var p=points[j]/scale_m
		var blend=smoothstep(.004,.072,-p.z)*smoothstep(.72,.83,p.y)*(1.-smoothstep(1.045,1.145,p.y))
		if upper:blend=maxf(blend,smoothstep(1.16,1.275,p.y)*(1.-smoothstep(1.48,1.55,p.y)))
		if blend>0:normals[j]=normals[j].lerp(sums[j].normalized(),blend).normalized()
	return normals

static func deform(src,d,scale_m,level):
	var parts=surfaces(src)
	return cast(parts,mould(parts,d,scale_m),d,scale_m,level)

# The neutral body as plain arrays, read off the mesh once.
static var plain={}
static func surfaces(src)->Array:
	if plain.has(src):return plain[src]
	var out=[]
	for i in src.get_surface_count():
		out.append({"arrays":src.surface_get_arrays(i),"face":src.surface_get_material(i).resource_name.begins_with("Portrait")})
	plain[src]=out
	return out

# Everybody's shape, worked out point by point. Touches nothing but its own arrays, so it can be
# done on any thread, and prepare() does.
static func mould(parts:Array,d,scale_m)->Array:
	var out=[]
	var base=Color("b87550" if d.model=="mara" else "e1a077")
	var hair=Color("402633" if d.model=="mara" else "70402e")
	for part in parts:
		var arrays=part.arrays.duplicate()
		var face=part.face
		var points=arrays[Mesh.ARRAY_VERTEX].duplicate()
		var normals=arrays[Mesh.ARRAY_NORMAL].duplicate()
		var xy=PackedVector2Array()
		xy.resize(points.size())
		var uv=arrays[Mesh.ARRAY_TEX_UV].duplicate() if face else PackedVector2Array()
		var colors=arrays[Mesh.ARRAY_COLOR].duplicate() if not face else PackedColorArray()
		uv.resize(points.size())
		colors.resize(points.size())
		var red=base.srgb_to_linear().r
		var dark=hair.srgb_to_linear().r
		for j in points.size():
			var p=points[j]/scale_m
			xy[j]=Vector2(p.x,p.y)
			if face:colors[j]=Color(1,0,1,(p.z+.2)/.4)
			else:
				var c=colors[j]
				var tone=c.r/red
				if p.y>1.55 and tone<.48:tone=-c.r/dark
				uv[j]=Vector2(p.z,tone)
				# Blend front and side projections with the resting normal.
				# Animated normals would make fine hair slide during movement.
				var n=normals[j]
				colors[j]=Color(.5+.5*n.x*signf(p.x),smoothstep(-.32,.32,absf(n.x)-absf(n.z)),.5+.5*n.z,1.)
			points[j]=shape(p,d)*scale_m*d.height
		if not face:arrays[Mesh.ARRAY_NORMAL]=body_normals(points,normals,arrays[Mesh.ARRAY_INDEX],scale_m*d.height,d.model=="leo")
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_TEX_UV2]=xy
		arrays[Mesh.ARRAY_COLOR]=colors
		out.append(arrays)
	return out

# And made into something to look at.
static func cast(parts:Array,moulded:Array,d,scale_m,level):
	var mesh=ArrayMesh.new()
	var head=-1
	var base=Color("b87550" if d.model=="mara" else "e1a077")
	for i in parts.size():
		var face=parts[i].face
		var arrays=moulded[i]
		if not face and d.hairstyle!="Original":head=Cuts.replace_hair(arrays)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat=ShaderMaterial.new()
		mat.shader=SKIN
		mat.set_shader_parameter("face",face)
		mat.set_shader_parameter("base",base)
		mat.set_shader_parameter("flash",sheet())
		if not face:mat.set_shader_parameter("strands",BodyHair.sheet())
		mat.set_shader_parameter("broad",d.model=="leo")
		mat.set_shader_parameter("lattice",map("tile"))
		mat.set_shader_parameter("form",map(("face_" if face else "body_")+d.model+"_form"))
		if face:
			mat.set_shader_parameter("paint",map("face_"+d.model+"_paint"))
			mat.set_shader_parameter("years",map("age"))
		tint(mat,d)
		mesh.surface_set_material(i,mat)
	if head>=0:Cuts.new().append(mesh,d.hairstyle,head,scale_m*d.height,level)
	return mesh

# --- Several people at once, on whatever threads are going spare ---------------

static var forms={}      # model -> [scale, {level: surfaces}], for whoever has been seen already
static var waiting={}    # design -> {level: [task, where it leaves the answer]}

# The game is closing. Whatever is still being made is dropped, since nothing can close until it is.
static var closing:=false
static func drop_everything():
	closing=true
	for key in waiting:for row in waiting[key].values():WorkerThreadPool.wait_for_task_completion(row[0])
	waiting.clear()

# Get a start on some bodies that will be wanted shortly. apply() picks them up.
static func prepare(designs:Array):
	for d in designs:
		if not d or not forms.has(d.get("model","")):continue
		var key=JSON.stringify(d)
		if meshes.has(key) or waiting.has(key):continue
		var form=forms[d.model]
		waiting[key]={}
		for level in form[1]:
			var out=[null]
			var own=d.duplicate(true)
			var parts=form[1][level]
			var scale_m=form[0]
			waiting[key][level]=[WorkerThreadPool.add_task(func():
				if closing:return
				out[0]=mould(parts,own,scale_m)
				if level=="high":out.append(skin_of(out[0],scale_m*own.height))),out]

# Necks, wrists and ankles, as something jewellery can be laid on.
static func skin_of(moulded:Array,scale_m:float)->TriangleMesh:
	var faces=PackedVector3Array()
	for arrays in moulded:
		var points=arrays[Mesh.ARRAY_VERTEX]
		var ids=arrays[Mesh.ARRAY_INDEX]
		for i in range(0,ids.size(),3):
			var a=points[ids[i]]
			var y=a.y/scale_m
			if y>1.6 or y>1.04 and y<1.33 or y>.24 and y<.82 or y<1.04 and y>.24 and absf(a.x)<.2*scale_m:continue
			faces.append(a)
			faces.append(points[ids[i+1]])
			faces.append(points[ids[i+2]])
	var surface=TriangleMesh.new()
	surface.create_from_faces(faces)
	return surface
static var skins={}      # design -> that

# Nobody is holding things up.
static func prepared(d)->bool:
	var key=JSON.stringify(d)
	return not waiting.has(key) or waiting[key].values().all(func(row):return WorkerThreadPool.is_task_completed(row[0]))

# Scale joint offsets and their inverse binds together, so motion translation
# and hand contacts keep using the same world units as the original actors.
static func apply(stage,d,shared=false):
	var key=JSON.stringify(d)
	var info=stage.spec
	if not shared or not meshes.has(key):
		var result={}
		if shared and not forms.has(d.model):
			var parts={}
			for level in stage.templates:parts[level]=surfaces(stage.templates[level])
			forms[d.model]=[stage.original_scale,parts]
		if shared:prepare([d])
		for level in stage.templates:
			if shared and waiting.has(key) and waiting[key].has(level):
				var row=waiting[key][level]
				WorkerThreadPool.wait_for_task_completion(row[0])
				if row[1].size()>1:skins[key]=row[1][1]
				result[level]=cast(forms[d.model][1][level],row[1][0],d,stage.original_scale,level)
			else:result[level]=deform(stage.templates[level],d,stage.original_scale,level)
		waiting.erase(key)
		if shared:meshes[key]=result
		stage.detail_meshes=result
	else:stage.detail_meshes=meshes[key]
	var factor=d.height*stage.original_scale/info.scale
	for i in stage.rig.get_bone_count():
		var t=stage.rig.get_bone_rest(i)
		t.origin*=factor
		stage.rig.set_bone_rest(i,t)
	var skin=stage.body_mesh.skin
	for i in skin.get_bind_count():
		var t=skin.get_bind_pose(i)
		t.origin*=factor
		skin.set_bind_pose(i,t)
	info.height_m=stage.original_height*d.height
	info.scale=stage.original_scale*d.height
	stage.rig.reset_bone_poses()
	stage._update_detail(true)
