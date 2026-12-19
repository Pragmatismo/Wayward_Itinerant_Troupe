extends RefCounted
## Each edge fans out at 45 degrees to meet its neighbours. +X follows the
## boundary clockwise, -Z points outwards. Only the boundary has collision.
const W=preload("res://world_data.gd")
const Cat=preload("res://catalog.gd")
const Fence=preload("res://wall_kit/boundaries.gd")
const OUT=[Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]
var rng:=RandomNumberGenerator.new()
var surface:SurfaceTool
var root:Node3D
var span:float
var trees:={}

func triangle(a:Vector3,b:Vector3,c:Vector3,tint:Color):
	var n:=(c-a).cross(b-a).normalized()
	surface.set_normal(n if n.y>=0 else -n)
	surface.set_color(tint)
	surface.add_vertex(a)
	surface.add_vertex(b if n.y>=0 else c)
	surface.add_vertex(c if n.y>=0 else b)

func strip(d:float,h:float,end:float,y:float,color:Color):
	var a:=Vector3(-d,h,-d)
	var b:=Vector3(span+d,h,-d)
	var c:=Vector3(span+end,y,-end)
	var e:=Vector3(-end,y,-end)
	triangle(a,b,c,color)
	triangle(a,c,e,color)

func mound(x:float,d:float,r:float,h:float,tint:Color,base:=-.3):
	var top:=Vector3(x+r*.14,h+base,-d)
	var ring:=[]
	for i in 8:
		var a:=TAU*i/8.
		ring.append(Vector3(x+cos(a)*r,base,-d+sin(a)*r*.7))
	for i in 8:
		triangle(ring[i-1],ring[i],top,tint.darkened(rng.randf_range(0,.18)))

func ridge(distance:float,size:float,height:float,color:Color):
	var x:=-distance+size
	while x<span+distance:
		mound(x,distance,size*rng.randf_range(1.1,1.8),rng.randf_range(.45,1.3)*height,color)
		x+=size

func ocean(view,density:float):
	strip(0,0,.85,-.24,Color("ddc593"))
	strip(.85,-.24,7,-.24,Color("3ca7ad"))
	strip(7,-.24,300,-.24,Color("205777"))
	var water:=SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a:=Vector3(-.6,-.15,-.6)
	var b:=Vector3(span+.6,-.15,-.6)
	var c:=Vector3(span+300,-.15,-300)
	var e:=Vector3(-300,-.15,-300)
	for p in [a,c,b,a,e,c]:
		water.set_normal(Vector3.UP)
		water.set_uv(Vector2(p.x,p.z)*.45)
		water.set_uv2(Vector2(minf(-p.z*.13,2.),0))
		water.add_vertex(p)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://water.gdshader")
	mat.set_shader_parameter("natural",true)
	view.terrain.water_surfaces.append(mat)
	var node:=MeshInstance3D.new()
	node.mesh=water.commit()
	node.material_override=mat
	root.add_child(node)
	for i in mini(14,ceili((span+30)*density/25.)):
		var d:=rng.randf_range(32.,78.)
		var x:=rng.randf_range(-d*.68,span+d*.68)
		var p:=Vector3(x,.18,-d)
		triangle(p+Vector3(-2,0,0),p+Vector3(2,0,0),p-Vector3.UP*.55,Color("733d31"))
		triangle(p,p+Vector3(-1.5,0,0),p+Vector3.UP*4.,Color("fff3ce"))
		triangle(p+Vector3.RIGHT*.1,p+Vector3(1.15,0,0),p+Vector3(.1,3,0),Color("e27747"))
		mound(x*1.4,130,17,rng.randf_range(4,11),Color("547979"))

func landscape(view,e:Dictionary):
	var density:float=e.density*.01
	var kind:String=e.landscape
	if kind=="Empty":return
	if kind=="Ocean":
		ocean(view,density)
		return
	var tint:=Color({"Mountains":"827f68","Forest":"49693d","Savanna":"c2a65f","Grassland":"89a452"}[kind])
	strip(0,-.008,300,-.008,tint)
	if kind=="Mountains":
		ridge(98,32,53,Color("8293a1"))
		ridge(46,15,24,Color("686f6b"))
		ridge(9,5,7+density*7,Color("777564"))
		ridge(2.2,1.4,2.3,Color("888473"))
		return
	ridge(91,30,11,tint.lerp(Color("8196a1"),.55))
	if kind=="Forest":
		ridge(24,8,13,Color("40675a"))
		ridge(10,4,7,Color("467349"))
	if density<=0:return
	var count:=mini(140,ceili((span+12)*density*(1.1 if kind=="Forest" else .22)))
	for i in count:
		var d:=rng.randf_range(2.4,10.) if kind=="Forest" else rng.randf_range(6,43)
		var x:=rng.randf_range(-d+2,span+d-2)
		var variant:="Date palm" if kind=="Forest" and i%2==0 else ("Umbrella pine" if kind=="Savanna" else "Olive")
		var id:="resort_tree|"+variant+"|Default"
		if not trees.has(id):trees[id]=[]
		var rotation:=Basis(Vector3.UP,rng.randf()*TAU)
		trees[id].append(Transform3D(rotation.scaled(Vector3.ONE*rng.randf_range(.85,1.65)),Vector3(x,-.03,-d)))
		if kind=="Forest":
			mound(x,1.35,1.45,rng.randf_range(1.4,2.6),Color("527f39"))

func rail(start:float,end:float,kind:String):
	if kind=="Invisible" or end<=start:return
	var wire:=kind=="Chain-link"
	var height:=2.45 if wire else 1.25
	var color:=Color("576373") if wire else Color("975d38")
	var count:=ceili((end-start)/2.4)
	for i in count+1:
		var x:=lerpf(start,end,float(i)/count)
		plank(x-.065,x+.065,0,height+.1,color.darkened(.25))
	if wire:
		Fence.panel(root,"Clean",start,0,end-start,height)
		plank(start,end,height-.06,height,color)
	else:
		for y in [.28,.7,1.12]:plank(start,end,y,y+.14,color)

func plank(left:float,right:float,low:float,high:float,color:Color):
	# Posts are thicker than the rails to keep overlaps off the same plane.
	var z:=.07 if right-left<.2 else .043
	var corners:=[Vector3(left,low,-z),Vector3(right,low,-z),Vector3(right,low,z),Vector3(left,low,z)]
	var rise:=Vector3.UP*(high-low)
	for i in 4:
		var a:Vector3=corners[i-1]
		var b:Vector3=corners[i]
		triangle(a,b,b+rise,color)
		triangle(a,b+rise,a+rise,color)
	triangle(corners[0]+rise,corners[1]+rise,corners[2]+rise,color.lightened(.12))
	triangle(corners[0]+rise,corners[2]+rise,corners[3]+rise,color.lightened(.12))

func build(view,w:Dictionary):
	var r:=W.box(w)
	for i in 4:
		var e:Dictionary=w.edges[i]
		var out:Vector2=OUT[i]
		var mid:=r.get_center()+out*r.size*.5
		span=W.length(r,i)
		# In plan coordinates +Z points south. Walk clockwise so the
		# local -Z of each scenery strip points out of the rectangle.
		var along:=Vector2(-out.y,out.x)
		var start:=mid-along*span*.5
		root=Node3D.new()
		root.name="Boundary"+W.SIDES[i]
		root.position=Vector3(start.x,0,start.y)
		root.basis=Basis(Vector3(along.x,0,along.y),Vector3.UP,Vector3(-out.x,0,-out.y))
		view.add_child(root)
		view.collision(Vector3(span+.2,20020,.12),Vector3(mid.x,0,mid.y),root.rotation.y)
		rng.seed=int(e.seed)*11+i
		surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		trees.clear()
		landscape(view,e)
		var gates:=[]
		for gate in w.gates:
			if gate.edge==i:gates.append(span-gate.offset if i in [0,3] else gate.offset)
		gates.sort()
		var last:=0.
		for x in gates:
			rail(last,x-.94,e.barrier)
			for u in [x-1.,x+1.]:plank(u-.075,u+.075,0,2.52,Color("694336"))
			plank(x-1.1,x+1.1,2.25,2.52,Color("ba8147"))
			last=x+.94
		rail(last,span,e.barrier)
		if e.landscape!="Empty" or e.barrier!="Invisible" or gates:
			var material:=StandardMaterial3D.new()
			material.vertex_color_use_as_albedo=true
			material.cull_mode=BaseMaterial3D.CULL_DISABLED
			var node:=MeshInstance3D.new()
			node.mesh=surface.commit()
			node.material_override=material
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(node)
		for id in trees:
			var batch:=MultiMesh.new()
			batch.transform_format=MultiMesh.TRANSFORM_3D
			batch.mesh=Cat.mesh(id)
			batch.instance_count=trees[id].size()
			for j in batch.instance_count:batch.set_instance_transform(j,trees[id][j])
			var grove:=MultiMeshInstance3D.new()
			grove.multimesh=batch
			grove.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(grove)
