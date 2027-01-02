extends RefCounted
## Water coming out of something, and the hose it came down. For hoser.gd and taps.gd. Metres.
const DROPS:=34
static var glass:StandardMaterial3D
var g
var water:MultiMeshInstance3D
var line:MeshInstance3D

func _init(game):g=game

func off():if is_instance_valid(water):water.hide()
func roll_up():if is_instance_valid(line):line.hide()
func clear():
	if is_instance_valid(water):water.queue_free()
	if is_instance_valid(line):line.queue_free()
	water=null
	line=null

# A string of drops, going up a little and coming down.
func squirt(from:Vector3,to:Vector3):
	if water==null:
		water=MultiMeshInstance3D.new()
		water.top_level=true
		water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var drop:=SphereMesh.new()
		drop.radius=.5
		drop.height=1.
		drop.radial_segments=7
		drop.rings=4
		if glass==null:
			glass=StandardMaterial3D.new()
			glass.albedo_color=Color(.72,.88,.97,.72)
			glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.roughness=.12
			glass.metallic_specular=.8
		drop.material=glass
		water.multimesh=MultiMesh.new()
		water.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		water.multimesh.mesh=drop
		water.multimesh.instance_count=DROPS+10
		g.add_child(water)
	water.show()
	var long:=from.distance_to(to)
	var way:=(to-from).normalized()
	var look:=Basis.looking_at(way,Vector3.UP if absf(way.y)<.95 else Vector3.RIGHT)
	var t:float=g.behaviour.elapsed*9.
	for i in DROPS:
		var u:=fposmod(float(i)/DROPS+t/maxf(1.,long),1.)
		var at:=from.lerp(to,u)+Vector3.UP*long*.10*u*(1.-u)*2.
		var fat:=lerpf(.035,.11,u)
		at+=look.x*sin(i*2.4+t)*fat*.5*u+look.y*cos(i*1.9+t)*fat*.5*u
		water.multimesh.set_instance_transform(i,Transform3D(look.scaled_local(Vector3(fat,fat,fat*2.6)),at))
	# And everywhere, once it gets there.
	for i in 10:
		var u:=fposmod(t*.35+i*.1,1.)
		var out:=Vector3(sin(i*2.4),1.1,cos(i*2.4))*.42*u-Vector3.UP*.9*u*u
		water.multimesh.set_instance_transform(DROPS+i,Transform3D(Basis().scaled(Vector3.ONE*.06*(1.-u)),to+out))

# Across the grass in a wiggle and up at the end. Gives back where it lies.
func lay(tap:Vector3,hand:Vector3,wild:=0.)->Array:
	if line==null:
		line=MeshInstance3D.new()
		line.top_level=true
		line.mesh=ImmediateMesh.new()
		var green:=StandardMaterial3D.new()
		green.albedo_color=Color("4f7f55")
		green.roughness=.6
		line.material_override=green
		g.add_child(line)
	line.show()
	var im:ImmediateMesh=line.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var a:=Vector2(tap.x,tap.z)
	var b:=Vector2(hand.x,hand.z)
	var side:=(b-a).normalized().orthogonal()
	var n:=maxi(6,ceili(a.distance_to(b)/(.6 if wild<=0. else .12)))
	var pts:=[]
	var t:float=g.behaviour.elapsed*11.
	for i in n+1:
		var u:=float(i)/n
		var q:=a.lerp(b,u)+side*(sin(u*PI*3.)*.35*sin(u*PI)+(sin(u*9.-t)*wild*sin(u*PI) if wild>0. else 0.))
		# Full of water, and up on its hind legs.
		var up=.03 if wild<=0. else .03+(hand.y-g.world.ground(b).y-.03)*smoothstep(.45,1.,u)
		pts.append(g.world.ground(q)+Vector3.UP*up)
	if wild<=0.:pts.append(hand)
	for i in pts.size()-1:
		var across:Vector3=(pts[i+1]-pts[i]).normalized().cross(Vector3.UP).normalized()*.020
		var top:=Vector3.UP*.020
		for face_ in [[-across,top],[top,across]]:
			var q0:Vector3=pts[i]+face_[0]
			var q1:Vector3=pts[i]+face_[1]
			var r0:Vector3=pts[i+1]+face_[0]
			var r1:Vector3=pts[i+1]+face_[1]
			im.surface_set_normal((face_[0]+face_[1]).normalized())
			for v in [q0,r0,q1,q1,r0,r1]:im.surface_add_vertex(v)
	im.surface_end()
	return pts
