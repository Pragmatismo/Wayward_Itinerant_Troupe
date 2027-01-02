extends RefCounted
## Rings on the water, and whatever the current is carrying off: leaves, petals, and half a dandelion. Also
## dragonflies, wherever there is something with reeds or lily in its tags. Everything is three batches, so a hundred of each costs about as much as one rubber duck.
const MOST:=120
const LEAVES:=70
const COLOURS:=["8a9b45","c7a24a","6f8f3e","f1ecd8","e9b9c8","b57a3a"]
var g
var node:MultiMeshInstance3D
var litter:MultiMeshInstance3D
var rings:=[]            # {"at","t","life","from","to","strong"}
var leaves:=[]           # {"at","turn","w","big"}
var step_:=0
var wings:MultiMeshInstance3D
var flies:=[]            # {"home","at","to","face","wait","n"}

func clear():
	for n in [node,litter,wings]:if is_instance_valid(n):n.queue_free()
	node=null
	litter=null
	wings=null
	flies.clear()
	rings.clear()
	leaves.clear()

func batch(mesh:Mesh,n:int,mat:Material)->MultiMeshInstance3D:
	var out:=MultiMeshInstance3D.new()
	out.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.material_override=mat
	out.multimesh=MultiMesh.new()
	out.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	out.multimesh.use_colors=true
	out.multimesh.mesh=mesh
	out.multimesh.instance_count=n
	out.multimesh.visible_instance_count=0
	out.custom_aabb=AABB(Vector3(-500,-50,-500),Vector3(1000,100,1000))
	g.world.add_child(out)
	return out

func enter(game,waters:Array):
	clear()
	g=game
	if waters.is_empty():return
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.render_priority=2
	node=batch(hoop(),MOST,mat)
	var green:=StandardMaterial3D.new()
	green.vertex_color_use_as_albedo=true
	green.cull_mode=BaseMaterial3D.CULL_DISABLED
	litter=batch(leaf(),LEAVES,green)
	# As many as there is room for, and more where there are trees to come off.
	var all:=0
	for w in waters:all+=w.cells.size()
	for w in waters:
		for i in mini(LEAVES-leaves.size(),ceili(LEAVES*w.cells.size()/float(maxi(all,2600)))):
			leaves.append({"at":w.middle(w.cells.pick_random()),"turn":randf()*TAU,"w":w,"big":randf_range(.7,1.5)})
			litter.multimesh.set_instance_color(leaves.size()-1,Color(COLOURS.pick_random()))

	dragonflies(green)

func dragonflies(mat:Material):
	var Cat=preload("res://catalog.gd")
	for o in g.world.objects.values():
		if flies.size()>=26:break
		var tags:Array=Cat.entries.get(o.f.get("model",""),{}).get("tags",[])
		if not ("reeds" in tags or "lily" in tags) or not is_instance_valid(o.node):continue
		for i in 1+hash(o.f.id)%2:
			var home:Vector3=o.node.global_position+Vector3(0,.75+i*.35,0)
			flies.append({"home":home,"at":home,"to":home,"face":randf()*TAU,"wait":randf()*3.,"n":flies.size()})
	if flies.is_empty():return
	wings=batch(dragon(),flies.size(),mat)
	for i in flies.size():wings.multimesh.set_instance_color(i,Color(["2f8fc8","38a86a","c8443a","3a5fc0"][i%4]))

static func dragon()->Mesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad:=func(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color):
		for v in [a,b,c,a,c,d]:
			s.set_normal(Vector3.UP)
			s.set_color(tint)
			s.add_vertex(v)
	# A long thin tail, flat and then on its side, and somewhere to keep the eyes.
	quad.call(Vector3(-.004,0,-.060),Vector3(.004,0,-.060),Vector3(.006,0,.022),Vector3(-.006,0,.022),Color.WHITE)
	quad.call(Vector3(0,-.004,-.060),Vector3(0,.004,-.060),Vector3(0,.007,.022),Vector3(0,-.007,.022),Color.WHITE)
	quad.call(Vector3(-.009,.002,.018),Vector3(.009,.002,.018),Vector3(.008,.002,.032),Vector3(-.008,.002,.032),Color(.3,.3,.3))
	for q in [-1.,1.]:
		quad.call(Vector3(0,.006,.012),Vector3(q*.052,.014,.020),Vector3(q*.056,.014,.008),Vector3(0,.006,.002),Color(3.,3.,3.))
		quad.call(Vector3(0,.006,-.002),Vector3(q*.046,.012,-.006),Vector3(q*.048,.012,-.020),Vector3(0,.006,-.012),Color(3.,3.,3.))
	return s.commit()

# Hangs about, and then is somewhere else.
func dart(dt:float):
	if wings==null:return
	var mm:MultiMesh=wings.multimesh
	var eye:Vector3=g.cam.global_position
	for f in flies:
		if f.home.distance_to(eye)>30.:
			mm.set_instance_transform(f.n,Transform3D(Basis.from_scale(Vector3.ONE*.001),f.home))
			continue
		f.wait-=dt
		if f.wait<=0.:
			f.wait=randf_range(.5,2.8)
			f.to=f.home+Vector3(randf_range(-1.6,1.6),randf_range(-.35,.35),randf_range(-1.6,1.6))
			if randf()<.3:f.to=f.home
		var gap:Vector3=f.to-f.at
		f.at+=gap*minf(1.,dt*6.)
		if gap.length()>.1:f.face=lerp_angle(f.face,atan2(gap.x,gap.z),minf(1.,dt*12.))
		var beat:=1. if (Engine.get_physics_frames()+f.n)%2==0 else .72
		mm.set_instance_transform(f.n,Transform3D(Basis(Vector3.UP,f.face)*Basis.from_scale(Vector3(beat,1,1)*1.25),f.at+Vector3.UP*sin(f.wait*9.)*.008))
	mm.visible_instance_count=flies.size()

static func hoop()->Mesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		var a:=Vector3(cos(i*TAU/28.),0,sin(i*TAU/28.))
		var b:=Vector3(cos((i+1)*TAU/28.),0,sin((i+1)*TAU/28.))
		# Bright in the middle of the ring and nothing at either side of it.
		for pair in [[.80,0.,.93,1.],[.93,1.,1.,0.]]:
			for v in [[a,pair[0],pair[1]],[b,pair[2],pair[3]],[a,pair[2],pair[3]],[a,pair[0],pair[1]],[b,pair[0],pair[1]],[b,pair[2],pair[3]]]:
				s.set_color(Color(1,1,1,v[2]))
				s.add_vertex(v[0]*v[1])
	return s.commit()

static func leaf()->Mesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p:=[Vector3(0,.004,-.055),Vector3(.022,.010,-.01),Vector3(0,.002,.055),Vector3(-.022,.010,-.01)]
	for i in [0,1,2,0,2,3]:
		s.set_normal(Vector3.UP)
		s.set_color(Color.WHITE)
		s.add_vertex(p[i])
	return s.commit()

# One ring, going out. strong is how white it is to begin with.
func ring(at:Vector3,from:=.1,to:=.7,life:=1.4,strong:=.5):
	if node==null or g.cam.global_position.distance_to(at)>42.:return
	if rings.size()>=MOST:rings.pop_front()
	rings.append({"at":at+Vector3.UP*.014,"t":0.,"life":life,"from":from,"to":to,"strong":strong})

func tick(dt:float):
	if node==null:return
	dart(dt)
	var mm:MultiMesh=node.multimesh
	var n:=0
	var i:=0
	while i<rings.size():
		var r:Dictionary=rings[i]
		r.t+=dt
		if r.t>=r.life:
			rings.remove_at(i)
			continue
		i+=1
		var k:float=r.t/r.life
		var big:float=lerpf(r.from,r.to,1.-(1.-k)*(1.-k))
		mm.set_instance_transform(n,Transform3D(Basis.from_scale(Vector3(big,1,big)),r.at))
		mm.set_instance_color(n,Color(.92,1,1,r.strong*(1.-k)*(1.-k)))
		n+=1
	mm.visible_instance_count=n
	# A third of the leaves each time. Nobody is counting.
	step_=(step_+1)%3
	for j in range(step_,leaves.size(),3):
		var l:Dictionary=leaves[j]
		var to:Vector2=l.at+(l.w.going(l.at)*1.05+Vector2(sin(j*1.7+l.at.x),cos(j*2.3+l.at.y))*.02)*dt*3.
		if l.w.room(l.at)<.6:to+=l.w.off(l.at)*.05*dt*3.
		if l.w.has(to) and l.w.going(to)!=Vector2.ZERO or l.w.has(to) and not l.w.moves:l.at=to
		elif l.w.moves and l.w.upstream:l.at=l.w.middle(l.w.upstream.pick_random())
		l.turn+=sin(j+l.at.x*.8)*.25*dt*3.
		litter.multimesh.set_instance_transform(j,Transform3D(Basis(Vector3.UP,l.turn).scaled(Vector3.ONE*l.big),Vector3(l.at.x,l.w.level+.006,l.at.y)))
	litter.multimesh.visible_instance_count=leaves.size()
