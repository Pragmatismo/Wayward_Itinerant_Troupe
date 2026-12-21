extends RefCounted
# Local +Z is forward. The lid pivots at the base of the rear glass.
static func part(root,pos,size,colour,wheel=false):
	var n=MeshInstance3D.new()
	if wheel:
		n.mesh=CylinderMesh.new()
		n.mesh.radial_segments=20
		n.mesh.top_radius=size.y*.5
		n.mesh.bottom_radius=size.y*.5
		n.mesh.height=size.x
		n.rotation.z=PI/2
	else:
		n.mesh=BoxMesh.new()
		n.mesh.size=size
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(colour)
	n.material_override=mat
	n.position=pos
	root.add_child(n)
	return n

static func build(parent):
	var n=Node3D.new()
	parent.add_child(n)
	var chrome="dfe3d8"
	var ink="18223a"
	var gold="ffb514"
	part(n,Vector3(0,.52,0),Vector3(1.78,.45,4.56),"008b98")
	part(n,Vector3(0,.79,.38),Vector3(1.8,.18,3.83),gold)
	part(n,Vector3(0,1.14,-.12),Vector3(1.57,.57,2.07),ink)
	part(n,Vector3(0,1.46,-.12),Vector3(1.62,.09,2.14),"e7345f")
	for side in [-1,1]:
		part(n,Vector3(0,1.13,-.12+side*1.25),Vector3(1.55,.71,.06),"325669").rotation.x=side*-.66
		part(n,Vector3(0,.38,side*2.32),Vector3(1.85,.14,.12),chrome)
		part(n,Vector3(0,.59,side*2.285),Vector3(.78,.22,.04),ink)
		part(n,Vector3(0,.51,side*2.316),Vector3(.39,.105,.03),gold)
		for x in [-1,1]:
			part(n,Vector3(x*.63,.65,side*2.3),Vector3(.42,.16,.05),"fff4bf" if side>0 else "ec2045")
		for z in [-1.48,1.46]:
			part(n,Vector3(side*.853,.33,z),Vector3(.22,.66,0),"141826",true)
			part(n,Vector3(side*.97,.33,z),Vector3(.03,.41,0),chrome,true)
			part(n,Vector3(side*.99,.33,z),Vector3(.03,.24,0),"ec3058",true)
		for z in [-1.14,-.18,.9]:part(n,Vector3(side*.79,1.14,z),Vector3(.06,.55,.066),gold)
		for z in [-.86,.12]:part(n,Vector3(side*.91,.81,z),Vector3(.04,.04,.18),chrome)
		part(n,Vector3(side*.896,.47,0),Vector3(.02,.035,4.55),chrome)
		for i in 11:
			part(n,Vector3(side*.903,.62,(i-5)*.18),Vector3(.02,.135,.135),["ff2671","ffde25","7d3cbc"][i%3]).rotation.x=.785
	part(n,Vector3(0,1.6,0),Vector3(.61,.2,.24),gold)
	for side in [-1,1]:
		var sign=Label3D.new()
		sign.text="TAXI"
		sign.font_size=38
		sign.pixel_size=.004
		sign.modulate=Color(ink)
		sign.outline_size=0
		sign.position=Vector3(0,1.6,side*.125)
		sign.rotation.y=PI if side<0 else 0.
		n.add_child(sign)
	var lid=Node3D.new()
	lid.name="Boot"
	lid.position=Vector3(0,.88,-1.53)
	n.add_child(lid)
	part(lid,Vector3(0,0,-.38),Vector3(1.8,.09,.79),gold)
	return n
