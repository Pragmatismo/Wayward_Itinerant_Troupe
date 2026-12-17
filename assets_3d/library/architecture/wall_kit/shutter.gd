extends RefCounted
## The curtain slides behind a fixed head box. Keep each slat at its
## original pitch until its upper edge reaches the slot in the housing.
const GUIDE=.059
const HOOD=.18

static func material(hex:String,metal:=.36)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(hex)
	mat.metallic=metal
	mat.roughness=.39
	return mat

static func piece(parent:Node3D,mat:Material,x:float,y:float,w:float,h:float,d:float,z:=0.):
	var box:=BoxMesh.new()
	box.size=Vector3(w,h,d)
	box.material=mat
	var mesh:=MeshInstance3D.new()
	mesh.mesh=box
	mesh.position=Vector3(x,y+h/2,z)
	parent.add_child(mesh)

static func build(dim:Array)->Node3D:
	var shop:bool=dim[0]=="shop_shutter"
	var w:float=dim[1]
	var h:float=dim[2]-HOOD
	var span:=w-2*GUIDE
	var trim:=material("244744" if shop else "374554")
	var paint:=material("6a9a97" if shop else "abb6bc")
	var accent:=material("cba667" if shop else "ad4936")
	var rubber:=material("202d32",.05)
	var frame:=Node3D.new()
	for side in [-1,1]:
		piece(frame,trim,side*(w-GUIDE)/2,0,GUIDE,h,.218)
	piece(frame,trim,0,h,w,HOOD,.3)
	piece(frame,accent,0,h+.025,w-.024,.023,.307)
	var leaf:=Node3D.new()
	leaf.name="Curtain"
	frame.add_child(leaf)
	piece(leaf,rubber,0,0,span,.052,.072)
	var count:=27 if shop else 10
	var pitch:=(h-.052)/count
	for i in count:
		var y:=.052+i*pitch
		piece(leaf,trim,0,y,span,.009,.046)
		if not shop and i==6:
			var pane:=material("98c3cd",.05)
			pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			pane.albedo_color.a=.38
			piece(leaf,paint,0,y+.009,span,.045,.061)
			piece(leaf,paint,0,y+pitch-.045,span,.045,.061)
			for j in 4:
				var x:=(j-1.5)*span/4
				piece(leaf,pane,x,y+.054,span/4-.16,pitch-.099,.008)
				for side in [-1,1]:
					piece(leaf,trim,x+side*(span/8-.04),y+.054,.08,pitch-.099,.061)
		else:
			piece(leaf,paint,0,y+.009,span,pitch-.009,.058)
			if not shop:piece(leaf,trim,0,y+.024,span,.013,.063)
	for side in [-1,1]:
		for x in [-.12,.12]:piece(leaf,trim,x,.117,.029,.049,.064,.055*side)
		piece(leaf,accent,0,.13,.27,.023,.022,.092*side)
		piece(leaf,rubber,0,.192,.042,.035,.012,.034*side)
	return frame

static func register(frame:Node3D,it:Dictionary,dim:Array)->Dictionary:
	var pieces=[]
	for part in frame.get_node("Curtain").get_children():
		pieces.append([part,part.position.y-part.mesh.size.y/2,part.mesh.size.y])
	var body:=AnimatableBody3D.new()
	body.sync_to_physics=false
	body.set_meta("door_frame",frame)
	var shape:=BoxShape3D.new()
	shape.size=Vector3(dim[1]-2*GUIDE,dim[2]-HOOD,.068)
	var col:=CollisionShape3D.new()
	col.shape=shape
	body.add_child(col)
	frame.add_child(body)
	return {"frame":frame,"width":dim[1],"height":dim[2],"open":it.open,"amount":float(it.open),
		"sliding":true,"shutter":pieces,"body":body,"shape":shape}

static func pose(door:Dictionary,amount:float):
	var top:float=door.height-HOOD
	var rise:=top*amount
	for row in door.shutter:
		var part:MeshInstance3D=row[0]
		var y:float=row[1]+rise
		var height:=minf(row[2],top-y)
		part.visible=height>.0001
		if part.visible:
			part.scale.y=height/row[2]
			part.position.y=y+height*.5
	# Park the last few millimetres inside the hood at full travel.
	var remaining:=maxf(top-rise,.006)
	door.shape.size.y=remaining
	door.body.position.y=rise+remaining*.5
