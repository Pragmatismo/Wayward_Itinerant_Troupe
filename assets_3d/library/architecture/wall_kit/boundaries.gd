extends RefCounted
const Kit=preload("catalog.gd")
const Wire=preload("chain.gdshader")
const Leaves=preload("hedge.gdshader")

static func family(build:String)->String:
	var kind:=build.get_slice(" · ",0)
	return kind if Kit.FINISHES.has(kind) else ""

static func hedge(style:String,face:bool)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Leaves
	mat.set_shader_parameter("leaf",Color(Kit.COLOURS[style]))
	mat.set_shader_parameter("variety",Kit.FINISHES.Hedge.find(style))
	mat.set_shader_parameter("face",face)
	return mat

# All fence parts are in the local XY plane, with the first post at X=0.
static func panel(parent:Node3D,style:String,x:float,y:float,w:float,h:float):
	if w<=0 or h<=0:return
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(w,h)
	var mat:=ShaderMaterial.new()
	mat.shader=Wire
	mat.set_shader_parameter("extent",mesh.size)
	mat.set_shader_parameter("wire",Color(Kit.COLOURS[style]))
	mat.set_shader_parameter("weathered",style=="Dirty")
	mesh.material=mat
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.position=Vector3(x+w*.5,y+h*.5,0)
	parent.add_child(part)

static func bar(parent:Node3D,mat:Material,x:float,y:float,w:float,h:float,d:float):
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(w,h,d)
	mesh.material=mat
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position=Vector3(x,y,0)
	parent.add_child(node)

static func fence(view,f:Dictionary,p:PackedVector2Array):
	var root:=Node3D.new()
	root.position=Vector3(p[0].x,0,p[0].y)
	root.rotation.y=-p[0].direction_to(p[1]).angle()
	view.add_child(root)
	var finish:String=f.finish
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(Kit.COLOURS[finish])
	mat.metallic=.48 if finish=="Clean" else .08
	var length:=p[0].distance_to(p[1])
	var h:float=f.height
	var dim:Array=Kit.ITEMS["Chain-link gate"]
	var gates:Array=f.inserts.duplicate()
	gates.sort_custom(func(a,b):return a.u<b.u)
	var start:=0.
	for i in range(gates.size()+1):
		var end:float=gates[i].u-dim[1]/2 if i<gates.size() else length
		var span:=end-start
		if span>.001:
			var count:=ceili(span/2.6)
			for j in range(count+1):
				var x:=start+span*j/count
				bar(root,mat,x,h*.5,.064,h,.064)
				bar(root,mat,x,h,.083,.035,.083)
			panel(root,finish,start,.036,span,h-.072)
			for y in [.034,h-.034]:bar(root,mat,start+span/2,y,span,.046,.046)
			view.collision(Vector3(span,h,f.width),root.to_global(Vector3(start+span/2,h*.5,0)),root.rotation.y)
		if i==gates.size():break
		var it:Dictionary=gates[i]
		var frame:=Node3D.new()
		frame.position.x=it.u
		frame.rotation.y=PI if it.side=="B" else 0.
		frame.set_meta("fitting_id",it.id)
		root.add_child(frame)
		var leaf:=Node3D.new()
		leaf.name="Leaf"
		var w:float=dim[1]-.118
		var height:float=dim[2]-.073
		leaf.position.x=-w/2
		frame.add_child(leaf)
		panel(leaf,finish,.02,.06,w-.04,height-.08)
		for x in [.02,w-.02]:bar(leaf,mat,x,height*.5+.02,.04,height-.04,.04)
		for y in [.057,1.03,height-.02]:bar(leaf,mat,w/2,y,w,.04,.04)
		bar(leaf,mat,w-.085,1.08,.13,.038,.13)
		if h>dim[2]:
			panel(frame,finish,-dim[1]/2,dim[2],dim[1],h-dim[2])
			for y in [dim[2],h-.034]:bar(frame,mat,0,y,dim[1],.046,.046)
			view.collision(Vector3(dim[1],h-dim[2],f.width),frame.to_global(Vector3(0,(h+dim[2])/2,0)),root.rotation.y)
		view.register_door(frame,it,dim)
		start=end+dim[1]

static func foliage(view,f:Dictionary,p:PackedVector2Array):
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(f.id)
	var length:=p[0].distance_to(p[1])
	var dir:=p[0].direction_to(p[1])
	var normal:=Vector2(-dir.y,dir.x)
	var mesh:=SphereMesh.new()
	mesh.radial_segments=6
	mesh.rings=2
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mesh.material=mat
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=mesh
	batch.instance_count=mini(8192,ceili(length*18.))
	for i in batch.instance_count:
		var top:=i%3==0
		var side:=1. if i%2==0 else -1.
		var at:=p[0]+dir*rng.randf_range(.06,.94)*length
		at+=normal*f.width*(rng.randf_range(-.49,.49) if top else side*.5)
		var y:float=f.height if top else f.height*rng.randf_range(.19,.98)
		var basis:=Basis(Vector3.UP,-dir.angle())*Basis(Vector3.BACK,rng.randf_range(-.9,.9))
		var size:=.16 if f.finish=="Tropical" else .11
		batch.set_instance_transform(i,Transform3D(basis.scaled_local(Vector3(size,.056,.08)),Vector3(at.x,y,at.y)))
		var color:=Color(Kit.COLOURS[f.finish]).lightened(rng.randf_range(0,.17))
		if f.finish=="Flowering" and i%6==1:color=Color("fa8493")
		batch.set_instance_color(i,color)
	var node:=MultiMeshInstance3D.new()
	node.multimesh=batch
	view.add_child(node)

static func laminate(hex:String)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(hex)
	return mat

# Metal shoes support the raised panels without obstructing the door opening.
static func cubicle_supports(view,f:Dictionary,p:PackedVector2Array):
	var root:=Node3D.new()
	root.position=Vector3(p[0].x,0,p[0].y)
	root.rotation.y=-p[0].direction_to(p[1]).angle()
	view.add_child(root)
	var steel:=laminate("a3aba8")
	var length:=p[0].distance_to(p[1])
	bar(root,steel,length/2,f.height-.014,length,.029,f.width+.012)
	var count:=maxi(1,ceili(length/1.4))
	var positions:=[length*.5] if length<.22 else []
	if positions.is_empty():
		for i in range(count+1):positions.append(lerpf(.075,length-.075,float(i)/count))
	for it in f.inserts:
		if it.asset!="Cubicle door":continue
		var half:float=Kit.ITEMS[it.asset][1]*.5
		for i in range(positions.size()-1,-1,-1):
			if absf(positions[i]-it.u)<half+.11:positions.remove_at(i)
		for side in [-1,1]:positions.append(it.u+side*(half-.026))
	for x in positions:
		bar(root,steel,x,.074,.032,.148,.032)
		bar(root,steel,x,.008,.068,.016,.068)

static func cubicle_door()->Node3D:
	var frame:=Node3D.new()
	var dim:Array=Kit.ITEMS["Cubicle door"]
	var w:float=dim[1]-.118
	var h:float=dim[2]
	var trim:=laminate("344e54")
	var steel:=laminate("b9c5c4")
	for side in [-1,1]:
		bar(frame,trim,side*(dim[1]/2-.025),h/2,.05,h,.224)
	bar(frame,trim,0,h-.028,dim[1],.056,.228)
	var leaf:=Node3D.new()
	leaf.name="Leaf"
	leaf.position.x=-w/2
	frame.add_child(leaf)
	bar(leaf,laminate("418580"),w/2,h/2-.030,w,h-.073,.034)
	for y in [.27,h-.31]:bar(leaf,steel,.005,y,.039,.112,.058)
	bar(leaf,steel,w-.078,.91,.071,.126,.049)
	bar(leaf,trim,w-.078,.91,.044,.045,.079)
	bar(leaf,laminate("e7bd61"),w-.078,.91,.016,.032,.081)
	return frame

# Posts and horizontal slats, with a flat rail along the top. At bar height the
# rail widens into a ledge for a drink.
static func screen(view,f:Dictionary,p:PackedVector2Array):
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(f.id)
	var length:=p[0].distance_to(p[1])
	var h:float=f.height
	var tint:=Color(Kit.COLOURS[f.finish])
	var boxes:=[]
	var bays:=maxi(1,ceili(length/2.))
	for i in bays+1:
		boxes.append([Vector3(clampf(length*i/bays,.045,maxf(.045,length-.045)),(h-.03)*.5,0),Vector3(.09,h-.03,.09),tint.darkened(.22)])
	var rows:=maxi(1,floori((h-.16)/.15))
	var tall:=(h-.12)/rows
	for i in bays:
		# Boards run from post to post, on alternate faces of neighbouring rows.
		for j in rows:
			var shade:=tint.darkened(rng.randf_range(0.,.13)) if rng.randf()<.6 else tint.lightened(rng.randf_range(0.,.09))
			boxes.append([Vector3(length*(i+.5)/bays,.08+tall*(j+.5),.018 if j%2 else -.018),Vector3(length/bays-.02,tall-.022,.024),shade])
	var ledge:=.27 if h<=1.2 else .13
	boxes.append([Vector3(length*.5,h-.015,0),Vector3(length+.02,.03,ledge),tint.darkened(.10)])
	var mesh:=BoxMesh.new()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.86
	mesh.material=mat
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=mesh
	batch.instance_count=boxes.size()
	for i in boxes.size():
		batch.set_instance_transform(i,Transform3D(Basis.from_scale(boxes[i][1]),boxes[i][0]))
		batch.set_instance_color(i,boxes[i][2])
	var node:=MultiMeshInstance3D.new()
	node.multimesh=batch
	node.position=Vector3(p[0].x,0,p[0].y)
	node.rotation.y=-p[0].direction_to(p[1]).angle()
	view.add_child(node)
	view.collision(Vector3(length,h,f.width),node.to_global(Vector3(length/2,h/2,0)),node.rotation.y)

# Reuse the one-metre modules, distributing any remainder evenly along the run.
static func pickets(view,f:Dictionary,p:PackedVector2Array):
	var length:=p[0].distance_to(p[1])
	var count:=maxi(1,roundi(length))
	var span:=length/count
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=preload("res://catalog.gd").mesh("fence_ivory" if f.finish=="Ivory pickets" else "fence_cedar")
	batch.instance_count=count
	var basis:=Basis.from_scale(Vector3(span,f.height,f.width/.2))
	for i in count:
		batch.set_instance_transform(i,Transform3D(basis,Vector3((i+.5)*span,0,0)))
	var node:=MultiMeshInstance3D.new()
	node.multimesh=batch
	node.position=Vector3(p[0].x,0,p[0].y)
	node.rotation.y=-p[0].direction_to(p[1]).angle()
	view.add_child(node)
	view.collision(Vector3(length,f.height,f.width),node.to_global(Vector3(length/2,f.height/2,0)),node.rotation.y)
