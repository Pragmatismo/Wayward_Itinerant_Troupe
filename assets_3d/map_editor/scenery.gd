extends RefCounted
## Each edge fans out at 45 degrees to meet its neighbours. +X follows the
## boundary clockwise, -Z points outwards. Only the boundary has collision.
const W=preload("res://world_data.gd")
const Cat=preload("res://catalog.gd")
const Fence=preload("res://wall_kit/boundaries.gd")
const Jetty=preload("res://jetty.gd")
const OUT=[Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]
var rng:=RandomNumberGenerator.new()
var surface:SurfaceTool
var root:Node3D
var span:float
var trees:={}
var corridors:Array[Vector2]=[]
var sea_at:=-.15
var mouths:=[]            # where painted water goes off this edge: [from, to, how high it is, the bottom of it]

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
	r=minf(r,clearance(x)-.25)
	if r<.2:return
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

# The sea is as high as any water painted along that edge, so a harbour runs out into it.
static func sea(water:Dictionary,r:Rect2,side:int)->float:
	var level:=-INF
	for u in int(W.length(r,side)):
		var c:=Vector2i((W.point(r,side,u+.5)-OUT[side]*.5).floor())
		level=maxf(level,water.get("%d,%d"%[c.x,c.y],-INF))
	return level if level>-INF else -.15

func ocean(view,density:float,level:float):
	var bed:=level-.09
	var low:=level<-.3
	if not low:strip(0,0,.85,bed,Color("ddc593"))
	strip(0. if low else .85,bed,7,bed,Color("2b6f86") if low else Color("3ca7ad"))
	strip(7,bed,300,bed,Color("205777"))
	# Lower than the land either side of it, which ends in a cliff.
	if low:
		for x in [0.,span]:
			var out:=-300. if x==0. else 300.
			var was:=Vector3(x,-.008,0)
			for i in range(1,25):
				var t:=pow(i/24.,2.2)
				var now:=Vector3(x+out*t,-.008,-300.*t)
				triangle(was,now,Vector3(was.x,bed-.1,was.z),Color("8b8069").darkened(rng.randf()*.2))
				triangle(now,Vector3(now.x,bed-.1,now.z),Vector3(was.x,bed-.1,was.z),Color("8b8069").darkened(rng.randf()*.2))
				was=now
				# Rocks along the top of it, bigger further out.
				if t<.004:continue
				var r:=1.6+t*34.
				mound(now.x+out*.004,-now.z+r*.35,r,r*rng.randf_range(.6,1.5),Color("7d7a70").darkened(rng.randf()*.25),bed)
	var water:=SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var near_:=0. if low else .6
	var a:=Vector3(-near_,level,-near_)
	var b:=Vector3(span+near_,level,-near_)
	var c:=Vector3(span+300,level,-300)
	var e:=Vector3(-300,level,-300)
	for p in [a,c,b,a,e,c]:
		water.set_normal(Vector3.UP)
		water.set_uv(Vector2(p.x,p.z)*.45)
		water.set_uv2(Vector2(minf(-p.z*.13,2.) if near_ else 2.,0))
		water.add_vertex(p)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://water.gdshader")
	mat.set_shader_parameter("natural",true)
	view.terrain.water_surfaces.append(mat)
	var node:=MeshInstance3D.new()
	node.mesh=water.commit()
	node.material_override=mat
	root.add_child(node)
	boats(density,32.,level+.33)

func boats(density:float,near_distance:float,afloat:=.18):
	for i in mini(14,ceili((span+30)*density/25.)):
		var d:=rng.randf_range(near_distance,near_distance+46.)
		var x:=rng.randf_range(-d*.68,span+d*.68)
		if clearance(x)<2.5:continue
		var p:=Vector3(x,afloat,-d)
		triangle(p+Vector3(-2,0,0),p+Vector3(2,0,0),p-Vector3.UP*.55,Color("733d31"))
		triangle(p,p+Vector3(-1.5,0,0),p+Vector3.UP*4.,Color("fff3ce"))
		triangle(p+Vector3.RIGHT*.1,p+Vector3(1.15,0,0),p+Vector3(.1,3,0),Color("e27747"))
		mound(x*1.4,130,17,rng.randf_range(4,11),Color("547979"))

# A river does not stop because the map does.
func find_mouths(ground,water:Dictionary,start:Vector2,along:Vector2,out:Vector2):
	mouths.clear()
	for u in int(span):
		var c:=Vector2i((start+along*(u+.5)-out*.5).floor())
		var level=water.get("%d,%d"%[c.x,c.y])
		if level==null:continue
		if mouths and mouths[-1][1]==u and is_equal_approx(mouths[-1][2],level):mouths[-1][1]=u+1
		else:mouths.append([u,u+1,level])
	mouths=mouths.filter(func(m):return m[1]-m[0]>2)
	for m in mouths:
		m.append(range(m[0],m[1]+1).map(func(u):return ground.height(ground.heights,start+along*u)).min())

func in_mouth(u:int)->bool:return mouths.any(func(m):return u>=m[0] and u<m[1])

static func bend(d:float)->float:return sin(d*.035)*d*.07

func river(view,tint:Color,out:Vector2):
	var far:=[0.,2.,6.,12.,20.,32.,48.,70.,100.,150.,210.,300.]
	for i in far.size()-1:
		var d:float=far[i]
		var e:float=far[i+1]
		var last:=[-d,-e]
		for m in mouths+[[span+d,span+e]]:
			var near_:Array=[m[0]+bend(d),m[0]+bend(e),m[1]+bend(d),m[1]+bend(e)] if m.size()>2 else [m[0],m[1],0.,0.]
			triangle(Vector3(last[0],-.008,-d),Vector3(near_[0],-.008,-d),Vector3(near_[1],-.008,-e),tint)
			triangle(Vector3(last[0],-.008,-d),Vector3(near_[1],-.008,-e),Vector3(last[1],-.008,-e),tint)
			if m.size()<3:continue
			var low:float=minf(m[3],m[2]-.3)
			var mud:=Color("6f6a4c").darkened(rng.randf()*.1)
			for k in [[near_[0],near_[1],4.],[near_[2],near_[3],-4.]]:
				triangle(Vector3(k[0],-.008,-d),Vector3(k[1],-.008,-e),Vector3(k[1]+k[2],low,-e),mud)
				triangle(Vector3(k[0],-.008,-d),Vector3(k[1]+k[2],low,-e),Vector3(k[0]+k[2],low,-d),mud)
			triangle(Vector3(near_[0],low,-d),Vector3(near_[2],low,-d),Vector3(near_[3],low,-e),tint.darkened(.12))
			triangle(Vector3(near_[0],low,-d),Vector3(near_[3],low,-e),Vector3(near_[1],low,-e),tint.darkened(.12))
			last=[near_[2],near_[3]]
	for m in mouths:
		var water:=SurfaceTool.new()
		water.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in far.size()-1:
			var d:float=far[i]
			var e:float=far[i+1]
			# Shallow down the sides, as it is on this side of the line.
			var wide:float=m[1]-m[0]
			for row in [[0.,.25,0.,1.],[.25,.75,1.,1.],[.75,1.,1.,0.]]:
				var a:=Vector3(m[0]+wide*row[0]+bend(d),m[2],-d)
				var b:=Vector3(m[0]+wide*row[1]+bend(d),m[2],-d)
				var c:=Vector3(m[0]+wide*row[1]+bend(e),m[2],-e)
				var f:=Vector3(m[0]+wide*row[0]+bend(e),m[2],-e)
				for v in [[a,row[2]],[c,row[3]],[b,row[3]],[a,row[2]],[f,row[2]],[c,row[3]]]:
					water.set_normal(Vector3.UP)
					water.set_uv(Vector2(v[0].x,v[0].z)*.42)
					water.set_uv2(Vector2(maxf(.02,(m[2]-m[3])*v[1]),0))
					water.add_vertex(v[0])
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://water.gdshader")
		mat.set_shader_parameter("natural",true)
		# In from the west or the north, and out the other way. water/reach.gd has it going the same way.
		mat.set_shader_parameter("current",Vector2(0,-.5 if out.x>0. or out.x==0. and out.y>0. else .5))
		view.terrain.water_surfaces.append(mat)
		var node:=MeshInstance3D.new()
		node.mesh=water.commit()
		node.material_override=mat
		root.add_child(node)

# Where the ground is not level with what is outside it, a bank down to that or up to it.
func bank(view,start:Vector2,along:Vector2,outside:float,tint:Color):
	for u in int(span):
		var a:float=view.terrain.height(view.terrain.heights,start+along*u)
		var b:float=view.terrain.height(view.terrain.heights,start+along*(u+1))
		if in_mouth(u) or absf(a-outside)<.05 and absf(b-outside)<.05:continue
		var shade:=tint.darkened(rng.randf()*.16)
		triangle(Vector3(u,a,0),Vector3(u+1,b,0),Vector3(u+1,outside,-.02),shade)
		triangle(Vector3(u,a,0),Vector3(u+1,outside,-.02),Vector3(u,outside,-.02),shade)

func landscape(view,e:Dictionary,side:int):
	var density:float=e.density*.01
	var kind:String=e.landscape
	if kind=="Empty":return
	if kind=="Beach":
		if not view.terrain.surf:
			view.terrain.surf=preload("res://surf.gd").new()
			view.add_child(view.terrain.surf)
		view.terrain.surf.attach(view,root,side,int(span),e.barrier=="Invisible")
		# Sand fans close the two wedges beyond the playable strip.
		for sign_x in [-1.,1.]:
			var x:=0. if sign_x<0 else span
			var a:=Vector3(x,0,0)
			for d in [3.,19.,300.]:
				var b:=Vector3(x,view.terrain.surf.bed(d),-d)
				var c:Vector3=b+Vector3.RIGHT*sign_x*d
				triangle(a,b,c,Color("b29b77"))
				if a.z<0:triangle(a,c,a-Vector3.RIGHT*sign_x*a.z,Color("b29b77"))
				a=b
		boats(density,57.)
		return
	if kind=="Ocean":
		ocean(view,density,sea_at)
		return
	var tint:=Color({"Mountains":"827f68","Forest":"49693d","Savanna":"c2a65f","Grassland":"89a452"}[kind])
	if mouths:river(view,tint,OUT[side])
	else:strip(0,-.008,300,-.008,tint)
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
		if clearance(x)<2.:continue
		var variant:="Date palm" if kind=="Forest" and i%2==0 else ("Umbrella pine" if kind=="Savanna" else "Olive")
		var id:="resort_tree|"+variant+"|Default"
		if not trees.has(id):trees[id]=[]
		var rotation:=Basis(Vector3.UP,rng.randf()*TAU)
		trees[id].append(Transform3D(rotation.scaled(Vector3.ONE*rng.randf_range(.85,1.65)),Vector3(x,-.03,-d)))
		if kind=="Forest":
			mound(x,1.35,1.45,rng.randf_range(1.4,2.6),Color("527f39"))

# How high the fence round the edge of the world is.
const RAILS:={"Wooden":1.26,"Chain-link":2.45}
func rail(start:float,end:float,kind:String):
	if kind=="Invisible" or end<=start:return
	var wire:=kind=="Chain-link"
	var height:float=RAILS[kind]
	var color:=Color("576373") if wire else Color("975d38")
	var count:=ceili((end-start)/2.4)
	for i in count+1:
		var x:=lerpf(start,end,float(i)/count)
		plank(x-.065,x+.065,0,(2.55 if wire else 1.35),color.darkened(.25))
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

# A stretched plane with repeating UVs keeps the same metre scale as painted tiles.
func lane(x:float,width:float,id:String):
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(width,300)
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=Cat.tile_texture(id)
	mat.uv1_scale=Vector3(width,300,1)
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mesh.material=mat
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position=Vector3(x,.002,-150)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

func continuation(g:Dictionary,x:float):
	var finish:String=g.get("route","Off")
	if finish=="Off":return
	if g.kind=="Foot":
		lane(x,1,W.PATHS[finish])
		return
	var prefix:String=W.ROADS[finish]+"_"
	var mark:String=g.get("mark","Dashed" if g.kind=="Double road" else "Plain")
	if mark=="Plain":
		lane(x,W.width(g),prefix+"plain")
	else:
		var flank:float=W.half(g)-.5
		for sign_x in [-1,1]:lane(x+sign_x*(flank+1.)*.5,flank,prefix+"plain")
		lane(x,1,prefix+W.MARKS[mark])

func entrance(g:Dictionary,x:float,barrier:String):
	var half:=W.half(g)
	var arch:bool=g.get("kind","Arch")=="Arch"
	var closure:String=g.get("closure","Open")
	var timber:=Color("694336")
	var steel:=Color("475864")
	var paint:=timber if arch or barrier=="Wooden" else steel
	var h:=2.52 if arch else (1.12 if closure=="Barrier" else 1.65)
	for u in [x-half,x+half]:
		plank(u-.075,u+.075,0,h,paint)
		plank(u-.09,u+.09,h,h+.05,paint.lightened(.25))
	if arch:
		plank(x-1.1,x+1.1,2.25,2.52,Color("ba8147"))
	elif closure=="Gate":
		var leaves:=1 if g.kind=="Foot" else 2
		var width:=2.*half/leaves
		for j in leaves:
			var a:=x-half+j*width+.075
			var b:=a+width-.15
			for y in [.18,1.32]:plank(a,b,y,y+.1,paint)
			for post in [a,b-.06]:plank(post,post+.06,.08,1.48,paint)
			if barrier=="Chain-link":
				Fence.panel(root,"Clean",a+.06,.28,b-a-.12,1.04)
			else:
				var n:=ceili((b-a)/.15)
				for k in n:
					var u:=lerpf(a,b,(k+.5)/n)
					plank(u-.045,u+.045,.1,1.53,paint.lightened(.12))
	elif closure=="Barrier":
		var count:=W.width(g)*4
		for j in count:
			var u:=x-half+j*.25
			plank(u,u+.25,.86,1.,Color("e54c37") if j%2==0 else Color("fff6de"))
		plank(x-half-.14,x-half+.14,0,1.12,Color("eeac32"))
	continuation(g,x)

func clearance(x:float)->float:
	var gap:=INF
	for route in corridors:gap=minf(gap,absf(x-route.x)-route.y)
	return gap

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
		var open:bool=e.landscape=="Beach" and e.barrier=="Invisible"
		if open:mid+=out*preload("res://surf.gd").LIMIT
		var jetty:={}
		for j in view.terrain.jetties:
			if j.side==i:jetty=j
		if jetty and not open:
			# Leave a way through to it.
			var x:float=(jetty.foot-start).dot(along)
			for part in [[-.1,x-Jetty.HALF],[x+Jetty.HALF,span+.1]]:
				var centre:Vector2=start+along*(part[0]+part[1])*.5
				view.collision(Vector3(part[1]-part[0],20020,.12),Vector3(centre.x,0,centre.y),root.rotation.y)
				if e.barrier!="Invisible" and not view.editing:view.get_child(-1).set_meta("fence",e.barrier)
			Jetty.fences(view,jetty,root.rotation.y)
		else:
			view.collision(Vector3(span+.2,20020,.12),Vector3(mid.x,0,mid.y),root.rotation.y)
			if e.barrier!="Invisible" and not view.editing:view.get_child(-1).set_meta("fence",e.barrier)
		rng.seed=int(e.seed)*11+i
		surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		trees.clear()
		corridors.clear()
		var gates:=[]
		for gate in w.gates:
			if gate.edge!=i:continue
			var x:float=span-gate.offset if i in [0,3] else gate.offset
			gates.append({"x":x,"gate":gate})
			if gate.get("route","Off")!="Off":corridors.append(Vector2(x,W.half(gate)))
		if jetty:
			var x:float=(jetty.foot-start).dot(along)
			gates.append({"x":x,"jetty":true})
			corridors.append(Vector2(x,Jetty.HEAD.x))
			Jetty.build(view,jetty)
		sea_at=sea(view.terrain.water,r,i)
		find_mouths(view.terrain,view.terrain.water if e.landscape not in ["Empty","Ocean","Beach"] else {},start,along,out)
		for m in mouths:corridors.append(Vector2((m[0]+m[1])*.5,(m[1]-m[0])*.5+1.5))
		landscape(view,e,i)
		if e.landscape!="Beach" and view.terrain.heights:bank(view,start,along,sea_at-.09 if e.landscape=="Ocean" and sea_at<-.3 else -.008,Color("8b8880") if e.landscape=="Ocean" else Color("7d735c"))
		gates.sort_custom(func(a,b):return a.x<b.x)
		var last:=0.
		for entry in gates:
			var half:float=Jetty.HALF+.1 if entry.has("jetty") else W.half(entry.gate)
			rail(last,entry.x-half,e.barrier)
			if entry.has("gate"):entrance(entry.gate,entry.x,e.barrier)
			last=entry.x+half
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
