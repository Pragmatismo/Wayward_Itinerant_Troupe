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
