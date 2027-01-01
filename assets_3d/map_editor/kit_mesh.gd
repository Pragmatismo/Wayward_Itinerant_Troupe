extends RefCounted

static func build(parts:Array,texture:Texture2D=null)->ArrayMesh:
	var batches:={}
	var sheets:=[]
	for part in parts:
		if part[0] in ["quilt","cloth","broadcast","spa_water","mud","lash","bow","loft"]:
			sheets.append(part)
			continue
		var colour:String=part[1]
		var roughness:float=part[9] if part.size()>9 else .72
		var printed:bool=part[0] in ["print","floor_print","lettering","neon","net","fabric","jersey","printed_ball"]
		var batch_key:=colour+str(roughness)+(str(part[0]) if printed or part[0] in ["lamp","bulb"] else "")
		var marble:bool=part.size()>12 and part[12]=="marble"
		if marble:batch_key+="marble"
		var clipped:bool=part.size()>12 and part[12] is String and part[12]=="clipped"
		if clipped:batch_key+="clipped"
		var effect:String=part[12] if part.size()>12 and part[12] in ["chase","slide"] else ""
		var atlas:bool=printed and part.size()>13 and part[12]=="atlas"
		if atlas:batch_key+=str(part.slice(13))
		batch_key+=effect
		if part[0] in ["wall","gable"]:batch_key="wall"+str(part[12])
		if not batches.has(batch_key):
			var builder:=SurfaceTool.new()
			builder.begin(Mesh.PRIMITIVE_TRIANGLES)
			var mat:=StandardMaterial3D.new()
			mat.albedo_color=Color(colour)
			mat.roughness=roughness
			if printed:mat.albedo_texture=texture
			if part[0] in ["lamp","bulb"]:
				mat.emission_enabled=true
				mat.emission=Color(colour)
				mat.emission_energy_multiplier=.7
			if part[0] in ["fabric","jersey"]:
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold=.45
				mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			elif part[0] in ["lettering","neon","net"]:
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.cull_mode=BaseMaterial3D.CULL_DISABLED
				if part[0]=="neon":
					mat.emission_enabled=true
					mat.emission=Color.WHITE
					mat.emission_texture=texture
				elif part[0]=="lettering":
					mat.metallic=.34
					mat.roughness=.28
			elif colour=="d5e6e4":
				# A shop window, which is there to be seen through.
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a=.17
				mat.roughness=.08
			elif colour=="d5e6e4":
				# A shop window, which is there to be seen through.
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a=.17
				mat.roughness=.08
			elif colour=="9cbfc1":
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a=.43
				mat.roughness=.14
			elif colour in ["a3aba8","cba667"]:
				mat.metallic=.62
				mat.roughness=.36
			if atlas and texture:
				var rect=part[13]
				# Inset into each cell to keep linear filtering off adjacent frames.
				var pad=Vector3(1./texture.get_width(),1./texture.get_height(),0)
				mat.uv1_offset=Vector3(rect[0],rect[1],0)+pad
				mat.uv1_scale=Vector3(rect[2],rect[3],1)-2.*pad
				mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
				if part.size()>14 and part[14]=="screen":
					mat.set_meta("cell",Vector3(rect[2],rect[3],0))
			if part[0] in ["wall","gable"] and plaster(part[12]):builder.set_material(plaster(part[12]))
			elif clipped:
				var yew:=ShaderMaterial.new()
				yew.shader=preload("res://clipped.gdshader")
				yew.set_shader_parameter("leaf",Color(colour))
				builder.set_material(yew)
			elif marble:
				var stone:=ShaderMaterial.new()
				stone.shader=preload("res://marble.gdshader")
				builder.set_material(stone)
			else:builder.set_material(cabinet_material(part[1],effect) if effect else mat)
			batches[batch_key]=builder
		var shape:Mesh
		var dims:=Vector3(part[5],part[6],part[7])
		var tilt:float=deg_to_rad(part[10]) if part.size()>10 else 0.0
		var pitch:=deg_to_rad(part[11]) if part.size()>11 else 0.0
		match part[0]:
			"floor_print","print","lettering","neon","net":
				var quad:=QuadMesh.new()
				quad.size=Vector2.ONE
				shape=quad
				if part[0]=="floor_print":
					dims=Vector3(dims.x,dims.z,1)
					pitch=-PI/2
			"wall","gable":
				shape=slab(dims,Vector3(part[2],part[3],part[4]),0. if part[0]=="gable" else 1.)
				dims=Vector3.ONE
			"quarter":shape=quarter()
			"pillow":shape=preload("res://bedding.gd").pillow()
			"padded":
				shape=cushion(dims)
				dims=Vector3.ONE
			"round","cone":
				var cylinder:=CylinderMesh.new()
				cylinder.radial_segments=16
				cylinder.rings=0
				cylinder.top_radius=0.0 if part[0]=="cone" else .5
				cylinder.bottom_radius=.5
				cylinder.height=1
				shape=cylinder
			"leaf":
				shape=leaf_blade()
			"fabric","jersey":
				shape=textile(part[0]=="fabric")
				if part[0]=="fabric":
					dims=Vector3(dims.x,dims.z,dims.y)
					pitch=-PI/2
			"ball","printed_ball","crown","bulb":
				var sphere:=SphereMesh.new()
				sphere.radial_segments=24 if part[0]=="printed_ball" else 16
				sphere.rings=6
				if part[0]=="crown":
					sphere.radial_segments=8
					sphere.rings=3
				shape=sphere
			_:
				var box:=BoxMesh.new()
				box.size=Vector3.ONE
				shape=box
		var basis:=(Basis(Vector3.UP,deg_to_rad(part[8]))*Basis(Vector3.BACK,tilt)*Basis(Vector3.RIGHT,pitch)).scaled_local(dims)
		batches[batch_key].append_from(shape,0,Transform3D(basis,Vector3(part[2],part[3],part[4])))
	var mesh:=ArrayMesh.new()
	for builder in batches.values():builder.commit(mesh)
	for part in sheets:
		match part[0]:
			"quilt":preload("res://bedding.gd").add(mesh,part)
			"cloth":preload("res://cloth.gd").add(mesh,part,texture)
			"broadcast":preload("res://broadcast.gd").add(mesh,part,texture)
			"spa_water":preload("res://spa_water.gd").add(mesh,part)
			"mud":preload("res://mud.gd").add(mesh,part)
			"loft":preload("res://loft.gd").add(mesh,part)
			"lash","bow":preload("res://flex.gd").add(mesh,part)
	return mesh

# Which way round a box or a cylinder is. Prints and cloth are laid flat as well, above.
static func facing(part:Array)->Basis:
	var tilt:=deg_to_rad(part[10]) if part.size()>10 else 0.
	var pitch:=deg_to_rad(part[11]) if part.size()>11 else 0.
	return Basis(Vector3.UP,deg_to_rad(part[8]))*Basis(Vector3.BACK,tilt)*Basis(Vector3.RIGHT,pitch)

# The same finishes the walls of a room have. Studio has none, and shows the plain colour.
static func plaster(style:String)->Material:
	if not ResourceLoader.exists("res://wall_system.gd"):return null
	return load("res://wall_system.gd").material(style,true)

# A box measured in metres all over, so that a finish runs on from one to the next. On the upright
# sides v is how high it is in the model. On top it is how far forward. peak is how wide the top is:
# at nought it comes to a ridge along Z, for the end of a house.
static func slab(dims:Vector3,at:Vector3,peak:=1.)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n:Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
		if n==Vector3.UP and peak==0.:continue
		var u:=Vector3.RIGHT if absf(n.y)>.5 else Vector3.UP.cross(n)
		var v:=Vector3.BACK if absf(n.y)>.5 else Vector3.UP
		var corners:=[]
		for q:Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var c:Vector3=(n+u*q.x+v*q.y)*.5
			corners.append(Vector3(c.x*(peak if c.y>0. else 1.),c.y,c.z)*dims)
		if u.cross(v).dot(n)>0.:corners.reverse()
		var way:Vector3=Vector3(n.x*dims.y,dims.x*.5,0).normalized() if peak==0. and absf(n.x)>.5 else n
		for i in [0,1,2,0,2,3]:
			var p:Vector3=corners[i]
			st.set_normal(way)
			st.set_uv(Vector2(p.dot(u)+at.dot(u),p.dot(v)+(at.y if absf(n.y)<.5 else 0.)))
			st.add_vertex(p)
	return st.commit()

# Six rounded faces. Stretch the flat centre while retaining a uniform edge radius.
static func cushion(dims:Vector3)->Mesh:
	var cube:=BoxMesh.new()
	cube.size=Vector3.ONE
	cube.subdivide_width=4
	cube.subdivide_height=4
	cube.subdivide_depth=4
	var arrays:=cube.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var radius:=minf(.053,dims[dims.min_axis_index()]*.37)
	for i in vertices.size():
		var point:=vertices[i]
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
