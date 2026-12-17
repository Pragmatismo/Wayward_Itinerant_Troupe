extends RefCounted
## Shared by Studio and the runtime. Recipes have no model paths or executable fields.
const SKIN=preload("res://skin.gdshader")
const SKINS=["f3ceb3","e6b28c","cc906a","b97a54","975b40","75452f","543328","412721"]
const HAIR=["241c1a","513329","885739","a84e30","cc9e59","e7ce96","88817d","ded8cc"]
const CONTROLS=["build","muscle","shoulders","waist","hips","jaw","nose","cheeks","eye_spacing"]
const DETAILS=["variation","freckles","marks"]
const STAMPS=["North star","Anchor","Heart","Crescent","Swallow","Fern"]
const ICONS=[
	'<path d="M50 4L59 37 94 50 59 59 50 96 41 59 6 50 41 37Z"/><circle cx="50" cy="50" r="28" fill="none" stroke-width="4"/>',
	'<g fill="none" stroke-width="7"><circle cx="50" cy="18" r="10"/><path d="M50 29V87M25 38H75M12 54Q14 78 50 88Q86 78 88 54M6 67L12 53 26 62M74 62L88 53 94 67"/></g>',
	'<path d="M50 89C42 79 5 57 6 32Q16 1 50 24Q84 1 94 32C95 57 58 79 50 89Z"/>',
	'<path d="M66 5A46 46 0 1 0 92 72A40 40 0 0 1 66 5Z"/><path d="M73 17L77 30 91 34 77 38 73 52 69 38 55 34 69 30Z"/>',
	'<path d="M4 13Q35 26 47 45L68 9 65 41Q73 35 82 41L96 43 77 49 56 64 65 90 43 71 21 92 35 62 15 49 32 50Z"/>',
	'<path d="M48 95Q54 35 48 10" stroke-width="4"/><path d="M50 77Q12 69 14 49Q38 53 50 77M50 67Q86 59 87 39Q62 44 50 67M50 53Q18 43 22 25Q40 30 50 53M50 44Q73 33 74 17Q57 22 50 44M50 32Q36 14 48 4Q59 14 50 32"/>'
]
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
	for key in CONTROLS:d[key]=0.
	return d

static func random_adult():
	var d=preset(["mara","leo"].pick_random())
	d.skin=SKINS.pick_random()
	d.hair=HAIR.pick_random()
	d.height=randf_range(.96,1.04)
	d.pattern=randi_range(1,9999)
	for key in CONTROLS:d[key]=clampf(randfn(0,.56),-1,1)
	for key in DETAILS:d[key]=randf_range(.32 if key=="variation" else .0,.96)
	return d

static func valid(d):
	if not d is Dictionary or d.get("version")!=1 or d.get("model") not in ["mara","leo"]:return false
	if not d.get("name") is String or d.name.strip_edges().is_empty() or d.name.length()>32:return false
	for key in ["skin","hair"]:
		if not d.get(key) is String or not d[key].is_valid_html_color():return false
	for key in CONTROLS+DETAILS+["height","pattern"]:
		if typeof(d.get(key)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(d[key]):return false
		if key in CONTROLS and abs(d[key])>1:return false
		if key in DETAILS and (d[key]<0 or d[key]>1):return false
	if d.height<.96 or d.height>1.04 or abs(d.pattern)>9999:return false
	if not d.get("tattoos") is Array or d.tattoos.size()>8:return false
	for t in d.tattoos:
		if not t is Dictionary or t.get("design") not in STAMPS:return false
		if not t.get("ink") is String or not t.ink.is_valid_html_color():return false
		for key in ["at","normal","up"]:
			if not t.get(key) is Array or t[key].size()!=3:return false
			for n in t[key]:
				if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or abs(n)>3:return false
		for key in ["size","angle","opacity"]:
			if typeof(t.get(key)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(t[key]):return false
		if t.size<.02 or t.size>.25 or abs(t.angle)>180 or t.opacity<0 or t.opacity>1:return false
	return true

static func collection(base):
	var out=[]
	var folder=base.path_join("characters/collection")
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".json"):continue
			var d=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file)))
			if valid(d):out.append(d)
			else:push_warning("Skipping invalid base character "+file)
	return out

static func vec(a):
	return Vector3(a[0],a[1],a[2])

static func ink(material,designs):
	var centers=PackedVector4Array()
	var rights=PackedVector4Array()
	var downs=PackedVector4Array()
	var inks=PackedVector4Array()
	for t in designs:
		var normal=vec(t.normal).normalized()
		var u=vec(t.up).cross(normal).normalized().rotated(normal,deg_to_rad(-t.angle))
		var v=u.cross(normal)
		var col=Color(t.ink).srgb_to_linear()
		centers.append(Vector4(t.at[0],t.at[1],t.at[2],t.size))
		rights.append(Vector4(u.x,u.y,u.z,clampf(t.size*.34,.016,.046)))
		downs.append(Vector4(v.x,v.y,v.z,STAMPS.find(t.design)))
		inks.append(Vector4(col.r,col.g,col.b,t.opacity))
	material.set_shader_parameter("count",designs.size())
	if designs:
		for a in [centers,rights,downs,inks]:a.resize(8)
		material.set_shader_parameter("center",centers)
		material.set_shader_parameter("across",rights)
		material.set_shader_parameter("down",downs)
		material.set_shader_parameter("ink",inks)

static func tint(mat,d):
	mat.set_shader_parameter("skin",Color(d.skin))
	mat.set_shader_parameter("hair",Color(d.hair))
	for key in DETAILS+["pattern"]:mat.set_shader_parameter(key,float(d[key]))
	ink(mat,d.tattoos)

static func band(y,c,r):
	return 1.-smoothstep(0.,r,absf(y-c))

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
	var arm=smoothstep(.168,.23,x)*smoothstep(.92,1.04,y)
	var leg=1.-smoothstep(.76,.985,y)
	var flesh=build*.12+strength*.08
	var thigh=band(y,.72,.28)
	var calf=band(y,.34,.19)
	var waist=band(y,1.119,.224)
	var pelvis=band(y,.949,.19)
	var torso=(1.-arm)*(1.-leg)
	var bicep=band(y,1.294,.19)
	var change=torso*(waist*(d.waist*.16+build*.2)+pelvis*(d.hips*.105+build*.1)+shoulder*(d.shoulders*.085+strength*.06+build*.055))
	var limb=arm*bicep*(flesh+strength*.12)+leg*(thigh+calf*.6)*flesh
	var axis=.10 if y<1. else (.188 if d.model=="mara" else .212)+(1.44-y)*.23
	p.x+=signf(p.x)*(x*change+(x-axis)*limb+.015*d.shoulders*arm*shoulder)
	p.z*=1.+change+limb+torso*(waist*build*.125+strength*.07*band(y,1.33,.12))
	return p

static func deform(src,d,scale_m):
	var mesh=ArrayMesh.new()
	var base=Color("b87550" if d.model=="mara" else "e1a077")
	var hair=Color("402633" if d.model=="mara" else "70402e")
	for i in src.get_surface_count():
		var arrays=src.surface_get_arrays(i)
		var points=arrays[Mesh.ARRAY_VERTEX]
		var xy=PackedVector2Array()
		xy.resize(points.size())
		var face=src.surface_get_material(i).resource_name.begins_with("Portrait")
		var uv=arrays[Mesh.ARRAY_TEX_UV] if face else PackedVector2Array()
		var colors=arrays[Mesh.ARRAY_COLOR] if not face else PackedColorArray()
		uv.resize(points.size())
		colors.resize(points.size())
		var red=base.srgb_to_linear().r
		var dark=hair.srgb_to_linear().r
		for j in points.size():
			var p=points[j]/scale_m
			xy[j]=Vector2(p.x,p.y)
			if face:colors[j]=Color(1,1,1,(p.z+.2)/.4)
			else:
				var c=colors[j]
				var tone=c.r/red
				if p.y>1.55 and tone<.48:tone=-c.r/dark
				uv[j]=Vector2(p.z,tone)
			points[j]=shape(p,d)*scale_m*d.height
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_TEX_UV2]=xy
		arrays[Mesh.ARRAY_COLOR]=colors
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat=ShaderMaterial.new()
		mat.shader=SKIN
		mat.set_shader_parameter("face",face)
		mat.set_shader_parameter("base",base)
		mat.set_shader_parameter("flash",sheet())
		if face:mat.set_shader_parameter("portrait",src.surface_get_material(i).albedo_texture)
		tint(mat,d)
		mesh.surface_set_material(i,mat)
	return mesh

# Scale joint offsets and their inverse binds together, so motion translation
# and hand contacts keep using the same world units as the original actors.
static func apply(stage,d,shared=false):
	var key=JSON.stringify(d)
	var info=stage.spec
	if not shared or not meshes.has(key):
		var result={}
		for level in stage.templates:
			result[level]=deform(stage.templates[level],d,stage.original_scale)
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
