extends RefCounted

static func build(parts:Array,texture:Texture2D=null)->ArrayMesh:
	var batches:={}
	for part in parts:
		var colour:String=part[1]
		var roughness:float=part[9] if part.size()>9 else .72
		var printed:bool=part[0] in ["print","floor_print","lettering","neon","net"]
		var batch_key:=colour+str(roughness)+(str(part[0]) if printed else "")
		if not batches.has(batch_key):
			var builder:=SurfaceTool.new()
			builder.begin(Mesh.PRIMITIVE_TRIANGLES)
			var mat:=StandardMaterial3D.new()
			mat.albedo_color=Color(colour)
			mat.roughness=roughness
			if printed:mat.albedo_texture=texture
			if part[0] in ["lettering","neon","net"]:
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.cull_mode=BaseMaterial3D.CULL_DISABLED
				if part[0]=="neon":
					mat.emission_enabled=true
					mat.emission=Color.WHITE
					mat.emission_texture=texture
				elif part[0]=="lettering":
					mat.metallic=.34
					mat.roughness=.28
			elif colour=="9cbfc1":
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a=.43
				mat.roughness=.14
			elif colour in ["a3aba8","cba667"]:
				mat.metallic=.62
				mat.roughness=.36
			builder.set_material(mat)
			batches[batch_key]=builder
		var shape:Mesh
		var dims:=Vector3(part[5],part[6],part[7])
		var tilt:float=deg_to_rad(part[10]) if part.size()>10 else 0.0
		var pitch:=0.0
		match part[0]:
			"floor_print","print","lettering","neon","net":
				var quad:=QuadMesh.new()
				quad.size=Vector2.ONE
				shape=quad
				if part[0]=="floor_print":
					dims=Vector3(dims.x,dims.z,1)
					pitch=-PI/2
			"padded":
				shape=cushion(dims)
				dims=Vector3.ONE
			"round":
				var cylinder:=CylinderMesh.new()
				cylinder.radial_segments=16
				cylinder.rings=0
				cylinder.top_radius=.5
				cylinder.bottom_radius=.5
				cylinder.height=1
				shape=cylinder
			"leaf":
				shape=leaf_blade()
			"ball":
				var sphere:=SphereMesh.new()
				sphere.radial_segments=16
				sphere.rings=6
				shape=sphere
			_:
				var box:=BoxMesh.new()
				box.size=Vector3.ONE
				shape=box
		var basis:=(Basis(Vector3.UP,deg_to_rad(part[8]))*Basis(Vector3.BACK,tilt)*Basis(Vector3.RIGHT,pitch)).scaled_local(dims)
		batches[batch_key].append_from(shape,0,Transform3D(basis,Vector3(part[2],part[3],part[4])))
	var mesh:=ArrayMesh.new()
	for builder in batches.values():builder.commit(mesh)
	return mesh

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
