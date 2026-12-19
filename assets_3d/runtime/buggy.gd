extends RefCounted
## Player-only shuttle. The vehicle retains its physical collider throughout.
## Update the static route grid only on departure and parking.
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
		if o.f.get("model")!="golf_buggy":continue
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
	if vehicle or not o or not o.has("parking") or o!=nearby(g) or p.job or p.action or p.order or p.swim.phase or p.swim.immersed(p):return false
	if absf(g.world.ground(o.at).y-o.node.position.y)>.15:return false
	vehicle=o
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
	query.shape=BoxShape3D.new()
	query.shape.size=Vector3(1.49,1.8,3.28)
	query.collision_mask=7
	query.exclude=[p.get_rid(),o.body.get_rid()]
	seat(p)
	g.zoom=7.
	g.set_view(2)
	g.pitch=-.39
	g.note("Golf buggy · W/S drive and reverse · A/D steer · Space brake · F exit")
	return true

func seat(p):
	p.transform=vehicle.node.transform*Transform3D(Basis.IDENTITY,Vector3(-.29,0,.32))

func can_drive(g,tr):
	var world=g.world
	for x in [-.73,0.,.73]:
		for z in [-1.62,0.,1.62]:
			var point=tr*Vector3(x,0,z)
			var at=Vector2(point.x,point.z)
			if world.world_box.has_area() and not world.world_box.has_point(at):return false
			if world.terrain.pool_at(at) or world.terrain.zone(at)>0:return false
			if absf(world.ground(at).y-point.y)>.17:return false
	query.transform=tr*Transform3D(Basis.IDENTITY,Vector3(0,1.1,0))
	return world.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func drive(g,dt,throttle,steer,brake):
	speed=move_toward(speed,0. if brake else throttle*(6. if throttle>0 else 2.8),dt*(10. if brake else (3. if throttle else 2.4)))
	if not speed:return
	var tr=vehicle.node.transform
	var angle=-steer*clampf(speed*.52,-1.45,1.45)*dt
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
	seat(g.player)
	if g.mode in [2,3]:g.yaw+=angle

func leave(g):
	if not vehicle:return false
	speed=0.
	var p=g.player
	var site=null
	var world=g.world
	for offset in [Vector3(-1.18,0,.32),Vector3(1.18,0,.32),Vector3(-1.18,0,-.85),Vector3(1.18,0,-.85),Vector3(0,0,-2.15),Vector3(0,0,2.15)]:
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
		g.note("No clear exit · move the buggy to open ground")
		return false
	vehicle.parking.center=Vector2(vehicle.body.position.x,vehicle.body.position.z)
	vehicle.parking.yaw=vehicle.node.rotation.y
	world.obstacles.append(vehicle.parking)
	vehicle={}
	routes(g)
	p.collision_layer=2
	p.body.origin.position=Vector3.ZERO
	p.position=world.ground(site)+Vector3.UP*.05
	p.halt()
	p.animate(0.,0.)
	g.zoom=old_zoom
	g.set_view(old_view)
	g.yaw=old_yaw
	g.pitch=old_pitch
	g.spacing.refresh=0.
	g.note("Parked golf buggy")
	return true
