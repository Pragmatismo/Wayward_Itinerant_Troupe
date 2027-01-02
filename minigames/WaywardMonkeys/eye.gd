extends RefCounted
## The camera, low and behind. It keeps out of walls, and drifts round behind a monkey that is
## going somewhere unless it has just been told where to look.
const FAR:=1.75
const HIGH:=.36          # looks at this height above the feet
const WIDE:=62.
const FAST:=71.
const ROUND:=.13         # keeps this far from things
const MOUSE:=.0026
const STICK:=Vector2(3.1,2.1)
const SEES:=16|32        # solid.gd's THINGS and PLACE. It looks straight past a rope
var g
var yaw:=0.
var pitch:=-.22
var far:=FAR
var out:=FAR             # how far it is just now
var at:=Vector3.ZERO
var told:=9.             # seconds since somebody moved it
var ball:=SphereShape3D.new()

func setup(game):
	g=game
	ball.radius=ROUND
	yaw=g.monkey.rotation.y+PI
	at=g.monkey.position+Vector3.UP*HIGH
	follow(1.)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func input(e):
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:turn(-e.relative*MOUSE)
	elif e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:far=maxf(1.1,far*.9)
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:far=minf(5.,far/.9)

func turn(by:Vector2):
	yaw=wrapf(yaw+by.x,-PI,PI)
	pitch=clampf(pitch+by.y,-1.25,.45)
	told=0.

func steer(dt:float):
	told+=dt
	var stick:Vector2=g.Controls.look()
	if stick:turn(-stick*stick.length()*STICK*dt)
	var m=g.monkey
	# A good look at how it all ended.
	if m.scare.stage in ["netted","held","wrapped"]:
		yaw=wrapf(yaw+dt*.35,-PI,PI)
		pitch=lerpf(pitch,-.12,minf(1.,dt*2.))
		return
	# Running for its life, it looks where it is going whether you like it or not.
	if m.scare.stage=="bolt":
		if told>.3 and m.pace>1.:
			var round_:=wrapf(atan2(m.velocity.x,m.velocity.z)+PI-yaw,-PI,PI)
			yaw=wrapf(yaw+clampf(round_*7.,-4.6,4.6)*dt,-PI,PI)
		return
	if told<1.1 or m.pace<.8 or m.tricks.doing=="scramble" or m.tricks.doing in ["swing","vine"]:return
	# Not when it is coming straight at the camera, or it would chase its own tail.
	var off:=wrapf(atan2(m.velocity.x,m.velocity.z)+PI-yaw,-PI,PI)
	if absf(off)>2.2:return
	yaw=wrapf(yaw+off*minf(1.,dt*(.5+m.pace*.32)*minf(1.,(told-1.1)*1.5)),-PI,PI)

func follow(dt:float):
	var m=g.monkey
	var want:Vector3=m.tricks.focus() if m.tricks.doing else m.position+Vector3(0,HIGH+m.climbed,0)
	# Close behind along the ground, a little lazier up and down.
	at.x=lerpf(at.x,want.x,minf(1.,dt*18.))
	at.z=lerpf(at.z,want.z,minf(1.,dt*18.))
	at.y=lerpf(at.y,want.y,minf(1.,dt*(9. if absf(want.y-at.y)<.9 else 20.)))
	var space:PhysicsDirectSpaceState3D=g.get_world_3d().direct_space_state
	# Never lag behind through a wall.
	var heart:Vector3=m.tricks.heart()
	var between:=space.intersect_ray(PhysicsRayQueryParameters3D.create(heart,at+heart.direction_to(at)*.09,g.Solid.MASK)) if heart.distance_to(at)>.02 else {}
	if between:at=between.position.move_toward(heart,.09)
	var way:=Basis.from_euler(Vector3(pitch,yaw,0))
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=ball
	query.transform=Transform3D(Basis(),at)
	query.collision_mask=SEES
	var most:=far if m.scare.stage not in ["netted","held","wrapped"] else maxf(far,2.7)
	query.motion=way.z*most
	var room:float=most*space.cast_motion(query)[0]
	# The ball does not notice what it is already touching, so feel with a finger as well.
	var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at,at+way.z*(most+.1),SEES))
	if hit:room=minf(room,at.distance_to(hit.position)-.08)
	room=maxf(room,minf(.05,at.distance_to(hit.position)*.5) if hit else .28)
	out=lerpf(out,room,1. if dt>=1. else minf(1.,dt*(22. if room<out else 4.)))
	g.cam.position=at+way.z*minf(out,room)
	g.cam.basis=way
	g.cam.fov=lerpf(g.cam.fov,lerpf(WIDE,FAST,clampf((m.pace-2.)/2.6,0.,1.))+6.*m.scare.fear,minf(1.,dt*5.))

# Which way the monkey would turn its head to see what you are looking at.
func glance(m)->Vector2:
	var side:=wrapf(yaw+PI-m.rotation.y,-PI,PI)
	return Vector2(clampf(side,-1.1,1.1),clampf(pitch+.2,-.4,.5)) if absf(side)<1.9 else Vector2.ZERO
