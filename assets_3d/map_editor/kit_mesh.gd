extends RefCounted

static func build(parts:Array)->ArrayMesh:
	var batches:={}
	for part in parts:
		var colour:String=part[1]
		if not batches.has(colour):
			var builder:=SurfaceTool.new()
			builder.begin(Mesh.PRIMITIVE_TRIANGLES)
			var mat:=StandardMaterial3D.new()
			mat.albedo_color=Color(colour)
			mat.roughness=.72
			if colour=="9cbfc1":
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a=.43
				mat.roughness=.14
			elif colour in ["a3aba8","cba667"]:
				mat.metallic=.62
				mat.roughness=.36
			builder.set_material(mat)
			batches[colour]=builder
		var shape:PrimitiveMesh
		match part[0]:
			"round":
				var cylinder:=CylinderMesh.new()
				cylinder.radial_segments=16
				cylinder.rings=0
				cylinder.top_radius=.5
				cylinder.bottom_radius=.5
				cylinder.height=1
				shape=cylinder
			"ball":
				var sphere:=SphereMesh.new()
				sphere.radial_segments=16
				sphere.rings=6
				shape=sphere
			_:
				var box:=BoxMesh.new()
				box.size=Vector3.ONE
				shape=box
		var basis:=Basis(Vector3.UP,deg_to_rad(part[8])).scaled_local(Vector3(part[5],part[6],part[7]))
		batches[colour].append_from(shape,0,Transform3D(basis,Vector3(part[2],part[3],part[4])))
	var mesh:=ArrayMesh.new()
	for builder in batches.values():builder.commit(mesh)
	return mesh
