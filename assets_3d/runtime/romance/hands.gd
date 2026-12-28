extends RefCounted
## Walking along hand in hand. One of them knows the way and the other keeps to their
## side, dropping behind and letting go where it is too narrow for two. Sitting people
## with their arms free can reach across as well.
const Touch=preload("res://runtime/romance/touch.gd")
const APART=.47
var g
var links:=[]      # {a, b, side, w, seat, still}
var wait:=0.

func reset():
	for l in links.duplicate():release(l)

func of(p)->Dictionary:
	for l in links:if l.a==p or l.b==p:return l
	return {}

func linked(p,q)->bool:
	for l in links:if l.a==p and l.b==q or l.a==q and l.b==p:return true
	return false

func led(p)->bool:
	for l in links:if l.b==p:return not l.seat
	return false

func release(l:Dictionary):
	links.erase(l)

func part(p):
	var l:=of(p)
	if l:release(l)

static func loose(p)->bool:return is_instance_valid(p) and p.visible and not p.asleep and not p.job and not p.action and not p.order and not p.swim.phase and not p.swim.wet and not p.swim.wading

# Talking only takes the other hand, and nobody waves their arms about while walking.
static func spare(p)->bool:return not p.gesture or p.gait!="idle" or p.gesture.get("name","")=="Talking"

# Take hands. a leads the way.
func take(a,b,seat:=false):
	part(a)
	part(b)
	var left:=Vector2(cos(a.rotation.y),-sin(a.rotation.y))
	var side:=1. if (b.here-a.here).dot(left)>=0. else -1.
	# Whatever is in somebody's right hand stays there.
	if not seat:
		if a.held and side<0. and not b.held:side=1.
		elif b.held and side>0. and not a.held:side=-1.
		b.halt()
	links.append({"a":a,"b":b,"side":side,"w":0.,"seat":seat,"still":0.})

# Where the other one ought to be: alongside if there is room, behind if not.
func beside(l:Dictionary)->Array:
	var a=l.a
	var yaw:float=a.rotation.y
	var left:=Vector2(cos(yaw),-sin(yaw))
	for side in [l.side]:
		var q:Vector2=a.here+left*side*APART
		if g.spacing.walkable(g.world.routes,q) and g.available_ground(q) and g.world.terrain.zone(q)==0 and absf(g.world.ground(q).y-a.position.y)<.35:return [q,true]
	return [a.here-Vector2(sin(yaw),cos(yaw))*.62,false]

# Stands in for walking somewhere by themselves.
func walk(p,dt:float):
	var l:=of(p)
	var a=l.a
	var spot:=beside(l)
	var want:Vector2=spot[0]
	var gap:float=p.here.distance_to(want)
	var pace:=clampf(gap*4.5,0.,2.5) if gap>.015 else 0.
	var q:Vector2=p.here.move_toward(want,pace*dt)
	if not g.spacing.walkable(g.world.routes,q) and g.spacing.walkable(g.world.routes,p.here):q=p.here
	var way:Vector2=q-p.here
	var speed:float=way.length()/maxf(dt,.0001)
	if speed>.35 and gap>.35:p.rotation.y=lerp_angle(p.rotation.y,atan2(way.x,way.y),minf(1.,dt*9.))
	else:p.rotation.y=lerp_angle(p.rotation.y,a.rotation.y,minf(1.,dt*8.))
	p.position=g.world.ground(q)+Vector3.UP*.01
	p.velocity=Vector3.ZERO
	p.settled_at=Vector3.INF
	p.stuck=0.
	p.animate(dt,speed)
	# In step, on opposite feet.
	if p.gait=="walk" and a.gait=="walk" and p.motions.walk:p.clock=fmod(a.clock+p.motions.walk.frames*.5,p.motions.walk.frames)
	l.beside=spot[1]

func tick(dt:float):
	for l in links.duplicate():
		if not is_instance_valid(l.a) or not is_instance_valid(l.b):
			links.erase(l)
			continue
		var ok:bool
		if l.seat:ok=l.a.job and l.b.job and not l.a.job.leaving and not l.b.job.leaving and l.a.job.phase=="nodes" and l.b.job.phase=="nodes"
		else:
			ok=loose(l.a) and loose(l.b)
			l.still=0. if l.a.moving() else l.still+dt
		if not ok or l.a.here.distance_to(l.b.here)>4. or not l.seat and l.still>22.:
			release(l)
			continue
		var near:bool=l.seat or l.get("beside",false) and l.a.here.distance_to(l.b.here)<.74 and absf(angle_difference(l.a.rotation.y,l.b.rotation.y))<.75 and spare(l.a) and spare(l.b)
		l.w=move_toward(l.w,1. if near else 0.,dt*2.6)

# After everybody has been posed for this frame.
func finish():
	for l in links:
		if l.w<=0. or not is_instance_valid(l.a) or not is_instance_valid(l.b) or not l.a.visible or not l.b.visible:continue
		if l.seat:
			var way:Vector3=l.a.body.rig.global_basis.inverse()*(l.b.global_position-l.a.global_position)
			var near:Vector3=l.b.body.rig.global_basis.inverse()*(l.a.global_position-l.b.global_position)
			Touch.join(l.a,"L" if way.x>0. else "R",l.b,"L" if near.x>0. else "R",l.w,.03)
		else:Touch.join(l.a,"L" if l.side>0. else "R",l.b,"R" if l.side>0. else "L",smoothstep(0.,1.,l.w))
