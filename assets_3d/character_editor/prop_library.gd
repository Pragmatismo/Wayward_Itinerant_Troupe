extends RefCounted
## Only resolve IDs found in the local catalogue. Animation files never supply paths.
const Layers=preload("res://layers.gd")
static var assets := {}
static var choices := []

static func scan() -> void:
	if not assets.is_empty():
		return
	var root := ProjectSettings.globalize_path("res://../library/props").simplify_path()
	for folder in Layers.dirs(root):
		var dir := root.path_join(folder)
		for file in Layers.files(dir):
			if file.get_extension() != "kit":
				continue
			var data = JSON.parse_string(Layers.text(dir.path_join(file)))
			if not data is Dictionary or not data.has("variants"):
				continue
			assets[data.id] = data
			for variant in data.variants:
				for state in data.variants[variant]:
					var label: String = data.title
					if variant != "Default":
						label += " / " + variant
					if state != "Default":
						label += " / " + state
					choices.append([label,data.id,variant,state])
	choices.sort_custom(func(a,b): return a[0].naturalnocasecmp_to(b[0]) < 0)

static func mesh(prop: Dictionary) -> ArrayMesh:
	var data: Dictionary = assets[prop.asset]
	return build(data,prop.variant,prop.state,data.variants[prop.variant][prop.state])

# The rigid pieces of a bending prop. Its limbs or lash are drawn separately.
static func rigid(prop: Dictionary) -> ArrayMesh:
	var data: Dictionary = assets[prop.asset]
	return build(data,prop.variant,prop.state,data.variants[prop.variant][prop.state].filter(func(p):return p[0] not in ["lash","bow"]))

static var pictures := {}
static func picture(data: Dictionary, variant:String, state:String) -> Texture2D:
	var key:String=data.id+"|"+variant+"|"+state
	if pictures.has(key):return pictures[key]
	var tex = data.get("texture")
	if tex is Dictionary:tex=tex.get(variant+"|"+state,tex.get(variant))
	var result:Texture2D
	if tex:
		var img := Image.new()
		var bytes := Marshalls.base64_to_raw(tex)
		if (img.load_png_from_buffer(bytes) if bytes[0]==137 else img.load_jpg_from_buffer(bytes))==OK:
			img.generate_mipmaps()
			result=ImageTexture.create_from_image(img)
	pictures[key]=result
	return result

static func build(data: Dictionary, variant:String, state:String, parts:Array) -> ArrayMesh:
	var tex = data.get("texture")
	if tex is Dictionary:
		tex = tex.get(variant+"|"+state,tex.get(variant))
	var texture: Texture2D
	if tex and parts.any(func(p):return p[0] in ["print","floor_print","fabric","printed_ball","jersey","lettering","neon","net","cloth","broadcast"]):
		var img := Image.new()
		var bytes := Marshalls.base64_to_raw(tex)
		var err := img.load_png_from_buffer(bytes) if bytes[0] == 137 else img.load_jpg_from_buffer(bytes)
		if err == OK:
			img.generate_mipmaps()
			texture = ImageTexture.create_from_image(img)
	var result := ArrayMesh.new()
	var batches := {}
	var sheets := []
	for p in parts:
		if p[0] in ["quilt","cloth","broadcast","spa_water","mud","lash","bow","loft"]:
			sheets.append(p)
			continue
		var dims := Vector3(p[5],p[6],p[7])
		var shape: Mesh
		var pitch := deg_to_rad(p[11]) if p.size()>11 else 0.0
		var tilt := deg_to_rad(p[10]) if p.size()>10 else 0.0
		match p[0]:
			"padded":
				shape = cushion(dims)
				dims = Vector3.ONE
			"leaf": shape = leaf_blade()
			"pillow": shape = preload("res://bedding.gd").pillow()
			"round","cone":
				var cylinder := CylinderMesh.new()
				cylinder.height = 1
				cylinder.radial_segments = 20
				if p[0]=="cone":cylinder.top_radius=0
				shape = cylinder
			"ball","printed_ball","crown","bulb","lamp": shape = SphereMesh.new()
			"quarter":shape=quarter()
			"print","floor_print","fabric","jersey","lettering","neon","net":
				shape = textile(p[0]=="fabric") if p[0] in ["fabric","jersey"] else QuadMesh.new()
				if p[0] in ["floor_print","fabric"]:
					dims = Vector3(dims.x,dims.z,dims.y if p[0]=="fabric" else 1)
					pitch = -PI/2
			_: shape = BoxMesh.new()
		var printed: bool = p[0] in ["print","floor_print","fabric","printed_ball","jersey","lettering","neon","net"]
		var key: String = p[1]+str(printed)+str(p.slice(9,10))+("lit" if p[0] in ["lamp","bulb","neon"] else "")
		var effect:String=p[12] if p.size()>12 and p[12] in ["chase","slide"] else ""
		var atlas:bool=printed and p.size()>13 and p[12]=="atlas"
		if atlas:key+=str(p.slice(13))
		key+=effect
		if not batches.has(key):
			var builder := SurfaceTool.new()
			builder.begin(Mesh.PRIMITIVE_TRIANGLES)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(p[1])
			mat.roughness = p[9] if p.size()>9 else .72
			if printed:
				mat.albedo_texture = texture
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			if p[0] in ["lamp","bulb","neon"]:
				mat.emission_enabled=true
				mat.emission=mat.albedo_color
				if printed:mat.emission_texture=texture
			if atlas and texture:
				var rect=p[13]
				# Inset into each cell to keep linear filtering off adjacent frames.
				var pad=Vector3(1./texture.get_width(),1./texture.get_height(),0)
				mat.uv1_offset=Vector3(rect[0],rect[1],0)+pad
				mat.uv1_scale=Vector3(rect[2],rect[3],1)-2.*pad
				mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
				if p.size()>14 and p[14]=="screen":
					mat.set_meta("cell",Vector3(rect[2],rect[3],0))
			if p[1]=="d5e6e4":
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a=.17
				mat.roughness=.08
			if p[1]=="9cbfc1":
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a=.43
			if p[1]=="a3aba8":
				mat.metallic = .6
			builder.set_material(cabinet_material(p[1],effect) if effect else mat)
			batches[key] = builder
		var basis := Basis(Vector3.UP,deg_to_rad(p[8]))*Basis(Vector3.BACK,tilt)*Basis(Vector3.RIGHT,pitch)
		batches[key].append_from(shape,0,Transform3D(basis.scaled_local(dims),Vector3(p[2],p[3],p[4])))
	for b in batches.values():
		b.commit(result)
	for p in sheets:
		match p[0]:
			"quilt":preload("res://bedding.gd").add(result,p)
			"cloth":preload("res://cloth.gd").add(result,p,texture)
			"broadcast":preload("res://broadcast.gd").add(result,p,texture)
			"spa_water":preload("res://spa_water.gd").add(result,p)
			"mud":preload("res://mud.gd").add(result,p)
			"loft":preload("res://loft.gd").add(result,p)
			"lash","bow":preload("res://flex.gd").add(result,p)
	return result

# Recipe primitives match the existing Wayward kit mesh convention.
static func cushion(dims:Vector3)->Mesh:
	var cube:=BoxMesh.new()
	cube.size=Vector3.ONE
	cube.subdivide_width=4
	cube.subdivide_height=4
	cube.subdivide_depth=4
	if dims.z>1.8 and dims.y<.02:
		cube.subdivide_depth=100
	var arrays:=cube.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var radius:=minf(.053,dims[dims.min_axis_index()]*.37)
	for i in vertices.size():
		var point:=vertices[i]
		if dims.z>1.8 and dims.y<.02:
			vertices[i] = point*dims
			continue
		var core:=point.clamp(-Vector3.ONE*.1,Vector3.ONE*.1)
		var normal:=(point-core).normalized()
		vertices[i]=core*10*(dims*.5-Vector3.ONE*radius)+normal*radius
		normals[i]=normal
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

# A reusable folded blade with a central ridge and tapered tip. Local Y runs
# from the stem to the tip. Both sides are visible from the walk camera.
static var blade:ArrayMesh
static func leaf_blade()->ArrayMesh:
	if blade:return blade
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var previous:=PackedVector3Array()
	for i in 7:
		var t:=i/6.0
		var arch:=sin(t*PI)
		var half_width:=maxf(.003,arch*.5)
		var row:=PackedVector3Array([
			Vector3(-.59*arch,t-.5,-half_width),
			Vector3(-.82*arch,t-.5,0),
			Vector3(-.59*arch,t-.5,half_width)])
		if i>0:
			for j in 2:
				var quad:=[previous[j],previous[j+1],row[j+1],row[j]]
				for index in [0,1,2,0,2,3,2,1,0,3,2,0]:
					tool.add_vertex(quad[index])
		previous=row
	tool.generate_normals()
	blade=tool.commit()
	return blade

# A cutout textile with shallow creases. Local Z is the full fold depth.
static func textile(flat:bool)->Mesh:
	var sheet:=QuadMesh.new()
	sheet.subdivide_width=24
	sheet.subdivide_depth=16
	var arrays:=sheet.get_mesh_arrays()
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		var p:=points[i]
		var phase:=p.x*38.+sin(p.y*8.)*.8
		p.z=.30*sin(phase)+.19*cos(phase*1.8+p.y*5.)
		var slope:=.30*cos(phase)-.342*sin(phase*1.8+p.y*5.)
		var gradient:=Vector2(38.*slope,6.4*cos(p.y*8.)*slope-.95*sin(phase*1.8+p.y*5.))
		if flat:
			gradient*=2.*signf(p.z)
			p.z=absf(p.z)*2.-.5
		normals[i]=Vector3(-gradient.x,-gradient.y,1).normalized()
		points[i]=p
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

# Closed 90-degree sector centred on the rear joint. +X and +Z are its two seams.
static func quarter()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bottom:=Vector3.DOWN*.5
	var top:=Vector3.UP*.5
	for i in 24:
		var a:=Vector3(cos(i*PI/48),0,sin(i*PI/48))
		var b:=Vector3(cos((i+1)*PI/48),0,sin((i+1)*PI/48))
		for v in [top,top+a,top+b,bottom,bottom+b,bottom+a]:
			st.set_normal(Vector3.UP if v.y>0 else Vector3.DOWN)
			st.add_vertex(v)
		for v in [bottom+a,bottom+b,top+b,bottom+a,top+b,top+a]:
			st.set_normal(Vector3(v.x,0,v.z))
			st.add_vertex(v)
	for side in [Vector3.RIGHT,Vector3.BACK]:
		var d:Vector3=side
		st.set_normal(Vector3.FORWARD if d==Vector3.RIGHT else Vector3.LEFT)
		var verts:=[bottom,bottom+d,top+d,bottom,top+d,top]
		if d==Vector3.BACK:verts.reverse()
		for v in verts:st.add_vertex(v)
	return st.commit()

# Shared time-driven cabinet effects. Every lamp on a ring shares a material per colour.
static var cabinet_shader:Shader
static func cabinet_material(colour:String,effect:String)->ShaderMaterial:
	if not cabinet_shader:
		cabinet_shader=Shader.new()
		cabinet_shader.code="""
shader_type spatial;
uniform vec4 tint : source_color;
uniform bool chase;
varying float sparkle;
void vertex(){
	sparkle=0.0;
	if(chase){
		float angle=atan(VERTEX.y-1.406,VERTEX.x);
		sparkle=pow(0.5+0.5*cos(2.0*angle-TIME*5.0),5.0);
	}else{
		VERTEX.z+=0.028*(1.0-cos(3.1*TIME));
	}
}
void fragment(){
	ALBEDO=tint.rgb*(chase ? 0.32+sparkle : 1.0);
	EMISSION=tint.rgb*sparkle*1.6;
}
"""
	var result:=ShaderMaterial.new()
	result.shader=cabinet_shader
	result.set_shader_parameter("tint",Color(colour))
	result.set_shader_parameter("chase",effect=="chase")
	return result
