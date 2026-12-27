extends RefCounted
## Player-only shuttle. The vehicle retains its physical collider throughout.
## Update the static route grid only on departure and parking.
# How each one sits, handles and is spoken of. size is the space it needs to move.
const KINDS={
	"golf_buggy":{"name":"golf buggy","size":Vector3(1.49,1.8,3.28),"seat":Vector3(-.29,0,.32),"forward":6.,"back":2.8,"pull":3.,"turn":1.45,"grip":.52},
	# Its own clips lift the driver on and off, and their hands follow the wheel.
	"ride_on_mower":{"name":"lawn mower","size":Vector3(1.38,1.8,1.62),"seat":Vector3.ZERO,"forward":2.9,"back":1.4,"pull":2.2,"turn":1.7,"grip":1.05,"wheel":"wheel"}}
const Graph=preload("res://interactions.gd")
const Ensemble=preload("res://ensemble.gd")
var kind={}
# Climbing on or off, driving, or empty when somebody just sits in it.
var ride={}
var steering=0.
var vehicle={}
var speed=0.
var seated={}
var old_view=1
var old_zoom=12.
var old_yaw=0.
var old_pitch=0.
var query=PhysicsShapeQueryParameters3D.new()

func nearby(g):
	var best={}
	var distance=2.4
	for o in g.world.objects.values():
		if not KINDS.has(o.f.get("model","")):continue
		var d=o.node.position.distance_to(g.player.position)
		if d<distance:
			best=o
			distance=d
	return best

func routes(g):
	var world=g.world
	world.routes=world.routes.get_script().new()
	world.routes.build(world.plan,world.obstacles)

func enter(g,o):
	var p=g.player
	if vehicle or not o or not o.has("parking") or o!=nearby(g) or KINDS[o.f.model].has("wheel") and not g.clip(p.styles,"object",o.f.model) or p.job or p.action or p.order or p.swim.phase or p.swim.immersed(p):return false
	if absf(g.world.ground(o.at).y-o.node.position.y)>.15:return false
	vehicle=o
	kind=KINDS[o.f.model]
	old_view=g.mode
	old_zoom=g.zoom
	old_yaw=g.yaw
	old_pitch=g.pitch
	g.world.obstacles.erase(o.parking)
	routes(g)
	p.halt()
	p.reset_space()
	p.pending_pose=null
	p.hand.hide()
	p.collision_layer=0
	if kind.has("wheel"):
		mount(g,o)
		return true
	seated=g.Motion.empty()
	for side in ["L","R"]:
		seated.tracks["thigh_"+side]=[[0,-86,0,0]]
		seated.tracks["shin_"+side]=[[0,68,0,0]]
		seated.tracks["foot_"+side]=[[0,18,0,0]]
		seated.tracks["upper_arm_"+side]=[[0,-30,0,0]]
		seated.tracks["forearm_"+side]=[[0,-58,0,0]]
	p.body.pose(seated,0)
	var hip=p.body.rig.to_global(p.body.rig.get_bone_global_pose(p.body.rig.find_bone("hips")).origin)
	p.body.origin.position=Vector3(0,.89,0)-p.to_local(hip)
	seat(p)
	behind(g)
	return true

func behind(g):
	query.shape=BoxShape3D.new()
	query.shape.size=kind.size
	query.collision_mask=7
	query.exclude=[g.player.get_rid(),vehicle.body.get_rid()]
	g.zoom=7. if kind.size.z>2. else 5.
	g.set_view(2)
	g.pitch=-.39
	g.note(kind.name.capitalize()+" · W/S drive and reverse · A/D steer · Space brake · F exit")

func seat(p):
	p.transform=vehicle.node.transform*Transform3D(Basis.IDENTITY,kind.seat)

# --- Vehicles with their own way on and off ----------------------------------

func mount(g,o):
	var ens=Ensemble.new()
	ens.doc=g.clip(g.player.styles,"object",o.f.model)
	ens.variant=o.f.variant
	for child in [ens.fixture,ens.markers,ens.spawned]:o.node.add_child(child)
	ens.model(o.f.state)
	# Hide only the parked mesh. The moving copy hangs from the same node.
	ride={"ens":ens,"mesh":o.node.mesh,"key":"","frame":0.,"slot":Graph.slots_for(ens.doc,ens.variant).values()[0].guest,"game":g}
	o.node.mesh=null
	steering=0.
	var stand=o.node.transform*Ensemble.transform(ride.slot)
	ride.gap=stand.affine_inverse()*g.player.position
	play("get_on")

func play(key):
	ride.key=key
	ride.frame=0.
	ride.beat=Graph.beat(ride.ens.doc,"actions",key,ride.ens.variant)
	ride.clip=Graph.clip(ride.ens.doc,"actions",key,"guest",ride.ens.variant)
	pose()

func pose():
	var p=ride.game.player
	p.transform=vehicle.node.transform
	ride.ens.anchors["guest"]=Ensemble.transform(ride.slot)
	var shift=ride.ens.place(p.body,"guest",ride.clip,ride.frame)
	if ride.key=="get_on":p.body.origin.position+=ride.ens.anchors.guest.basis*ride.gap*(1.-smoothstep(0.,16.,ride.frame))
	p.pending_pose=null
	p.body.pose(ride.clip,ride.frame,shift)
	for id in ride.ens.parts:
		var v=Ensemble.part_sample(ride.beat.get("parts",{}).get(id,[]),ride.frame)
		var rot=Basis.from_euler(Vector3(v[3],v[4],v[5])*PI/180)
		var pivot=ride.ens.pivots[id]
		ride.ens.parts[id].transform=Transform3D(rot,pivot-rot*pivot+Ensemble.vec(v))

# Hands and wheel come from the frame of the steering clip that matches the turn.
func hold(steer,dt):
	steering=move_toward(steering,steer,dt*3.2)
	# The clip turns left up to frame 24 and right up to frame 60.
	ride.frame=lerpf(38.4,24.,-steering) if steering<=0. else lerpf(38.4,60.,steering)
	pose()

# Climbing on and off. True while the driver has their hands full.
func busy(dt)->bool:
	if not ride or ride.key=="drive":return false
	ride.frame+=dt*24.
	if ride.frame<ride.beat.frames-1:
		pose()
		return true
	if ride.key=="get_on":
		play("drive")
		behind(ride.game)
	else:
		var g=ride.game
		dismount()
		off(g)
	return true

func dismount():
	for child in [ride.ens.fixture,ride.ens.markers,ride.ens.spawned]:child.queue_free()
	vehicle.node.mesh=ride.mesh
	ride={}

func can_drive(g,tr):
	var world=g.world
	var half=kind.size*.5
	for x in [-half.x,0.,half.x]:
		for z in [-half.z,0.,half.z]:
			var point=tr*Vector3(x,0,z)
			var at=Vector2(point.x,point.z)
			if world.world_box.has_area() and not world.world_box.has_point(at):return false
			if world.terrain.pool_at(at) or world.terrain.zone(at)>0:return false
			if absf(world.ground(at).y-point.y)>.17:return false
	query.transform=tr*Transform3D(Basis.IDENTITY,Vector3(0,1.1,0))
	return world.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func drive(g,dt,throttle,steer,brake):
	if busy(dt):return
	speed=move_toward(speed,0. if brake else throttle*(kind.forward if throttle>0 else kind.back),dt*(10. if brake else (kind.pull if throttle else 2.4)))
	if ride:hold(steer,dt)
	if not speed:return
	var tr=vehicle.node.transform
	var angle=-steer*clampf(speed*kind.grip,-kind.turn,kind.turn)*dt
	tr.basis=Basis(Vector3.UP,angle)*tr.basis
	tr.origin+=tr.basis.z*speed*dt
	var at=Vector2(tr.origin.x,tr.origin.z)
	tr.origin=g.world.ground(at)
	if not can_drive(g,tr):
		speed=0.
		return
	vehicle.at=at
	vehicle.node.transform=tr
	vehicle.body.transform=tr*vehicle.collider_offset
	if ride:g.player.transform=tr
	else:seat(g.player)
	if g.mode in [2,3]:g.yaw+=angle

var exit_at
func leave(g,at_once=false):
	if not vehicle:return false
	if ride and ride.key!="drive" and not at_once:return false
	speed=0.
	var p=g.player
	var site=null
	var world=g.world
	# Its own side first, then anywhere there is room.
	var side=kind.size.x*.5+.435
	var end=kind.size.z*.5+.51
	var ways=[Vector3(-side,0,.32),Vector3(side,0,.32),Vector3(-side,0,-.85),Vector3(side,0,-.85),Vector3(0,0,-end),Vector3(0,0,end)]
	if ride:ways=[Vector3(ride.slot[0],0,ride.slot[2])]+ways
	for offset in ways:
		var pt=vehicle.node.transform*offset
		var q=Vector2(pt.x,pt.z)
		var cell=world.routes.nearest(q,.28)
		if cell==world.routes.INVALID:continue
		var at=world.routes.grid.get_point_position(cell)
		if not g.available_ground(at) or not g.spacing.vacant(g,at,[p]):continue
		var ray=PhysicsRayQueryParameters3D.create(p.position+Vector3.UP,world.ground(at)+Vector3.UP,7,[vehicle.body.get_rid(),p.get_rid()])
		if world.get_world_3d().direct_space_state.intersect_ray(ray):continue
		site=at
		break
	if site==null:
		g.note("No clear exit · move the "+kind.name+" to open ground")
		return false
	exit_at=site
	if ride and not at_once and site.distance_to(Vector2((vehicle.node.transform*Ensemble.transform(ride.slot)).origin.x,(vehicle.node.transform*Ensemble.transform(ride.slot)).origin.z))<.45:
		play("get_off")
		return true
	if ride:dismount()
	off(g)
	return true

func off(g):
	var p=g.player
	var world=g.world
	var site=exit_at
	vehicle.parking.center=Vector2(vehicle.body.position.x,vehicle.body.position.z)
	vehicle.parking.yaw=vehicle.node.rotation.y
	world.obstacles.append(vehicle.parking)
	vehicle={}
	routes(g)
	p.collision_layer=2
	p.body.origin.position=Vector3.ZERO
	p.position=world.ground(site)+Vector3.UP*.05
	p.halt()
	if kind.has("wheel"):p.rotation.y=p.rotation.y-PI*.5
	p.animate(0.,0.)
	g.zoom=old_zoom
	g.set_view(old_view)
	g.yaw=old_yaw
	g.pitch=old_pitch
	g.spacing.refresh=0.
	g.note("Parked the "+kind.name)
