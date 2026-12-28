extends RefCounted
## Two people walking as one, side by side and hand in hand when they can be. One of them
## knows the way and the other has a place at their side. There is a bit of elastic between
## them: whoever is ahead eases off, whoever is behind steps out, and past a couple of
## metres the one in front stops, turns round and waits. Where it is too narrow for two
## they go in single file and come back together on the far side.
## Sitting people with their arms free can reach across as well.
const Touch=preload("res://runtime/romance/touch.gd")
const APART=.47
const LAG=2.       # Further ahead than this and they stop for the other one.
const TOGETHER=1.15 # Near enough to set off again.
const PATIENCE=9.  # Seconds before trying to carry on anyway.
const BRISK=2.25
const JOG=3.1
var g
var links:=[]      # {a, b, side, w, seat, hold, still, halted, waited, excused, lost, narrow, route, at, again}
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

# Go together. a leads the way. hold is whether they take hands as well.
func take(a,b,seat:=false,hold:=true):
	part(a)
	part(b)
	var way:=heading(a)
	var left:=Vector2(way.y,-way.x)
	var side:=1. if (b.here-a.here).dot(left)>=0. else -1.
	# Whatever is in somebody's right hand stays there.
	if not seat:
		if a.held and b.held:hold=false
		elif a.held and side<0.:side=1.
		elif b.held and side>0.:side=-1.
		b.halt()
	links.append({"a":a,"b":b,"side":side,"w":0.,"seat":seat,"hold":hold,"still":0.,"halted":false,"waited":0.,"excused":0.,"lost":0.,"narrow":0.,"route":PackedVector2Array(),"at":0,"again":0.})

# The way somebody is going, or facing if they have got there.
static func heading(p)->Vector2:
	if p.moving():
		var way:Vector2=p.path[p.step]-p.here
		if way.length()>.05:return way.normalized()
	return Vector2(sin(p.rotation.y),cos(p.rotation.y))

# How far ahead of the other one the leader has got, along the way they are going. Close
# to, that is a matter of which way they face. Further off it is whether the other one is
# somewhere along the route already, or still has it all to walk, corners and all.
static func lead(l:Dictionary)->float:
	var gap:float=l.a.here.distance_to(l.b.here)
	if gap<1.2 or not l.a.moving():return (l.a.here-l.b.here).dot(heading(l.a))
	for i in range(l.a.step+1,mini(l.a.path.size(),l.a.step+40)):
		if l.a.path[i].distance_squared_to(l.b.here)<.9:return -gap
	return gap

# How fast the one who knows the way should go, as a share of their usual pace. 0 is stop.
func pace(p)->float:
	for l in links:
		if l.a!=p or l.seat:continue
		if not is_instance_valid(l.b):return 1.
		return 0. if l.halted else clampf(1.1-maxf(0.,lead(l)-.3)*.42,.5,1.)
	return 1.

func company(p):
	var l:=of(p)
	return null if l.is_empty() else l.b if l.a==p else l.a

# Where the other one ought to be: alongside if there is room, behind if not.
func beside(l:Dictionary,dt:float)->Array:
	var a=l.a
	var way:Vector2=heading(a) if l.halted else Vector2(sin(a.rotation.y),cos(a.rotation.y))
	var left:=Vector2(way.y,-way.x)
	if room(a,a.here+left*l.side*APART):
		l.narrow=0.
		return [a.here+left*l.side*APART,true]
	# Something in the way for a while on this side and not on the other. Swap over.
	l.narrow+=dt
	if l.narrow>.7 and not a.held and not l.b.held and room(a,a.here-left*l.side*APART):
		l.side*=-1.
		l.w=0.
		l.narrow=0.
	return [a.here-way*.62,false]

func room(a,q:Vector2)->bool:
	return g.spacing.walkable(g.world.routes,q) and g.available_ground(q) and g.world.terrain.zone(q)==0 and absf(g.world.ground(q).y-a.position.y)<.35

# Stands in for walking somewhere by themselves.
func walk(p,dt:float):
	var l:=of(p)
	var a=l.a
	var routes=g.world.routes
	var spot:=beside(l,dt)
	var want:Vector2=spot[0]
	var gap:float=p.here.distance_to(want)
	var ahead:float=-lead(l)
	var q:Vector2=p.here
	var look:float=a.rotation.y
	if a.moving() and ahead>.4:
		# In front. Move across to their own side and let the other one draw level.
		var way:=heading(a)
		var across:Vector2=want-p.here
		across-=way*across.dot(way)
		q+=across.limit_length(1.1*dt)
		if ahead>.9:look=atan2(a.here.x-p.here.x,a.here.y-p.here.y)
	elif gap>1.1 or gap>.5 and not g.spacing.clear_line(routes,p.here,want):
		# Too far to drift across. Follow the same sort of route, and don't dawdle.
		l.again-=dt
		if l.again<=0. or l.at>=l.route.size():
			l.route=routes.route(p.here,want,.8,p.staff_avoidance())
			l.at=0
			l.again=.6
		while l.at<l.route.size() and p.here.distance_to(l.route[l.at])<.12:l.at+=1
		if l.at<l.route.size():
			g.world.open_route(p.here,l.route,l.at)
			q=p.here.move_toward(l.route[l.at],(JOG if gap>4. else BRISK)*dt)
		else:q=p.here.move_toward(want,BRISK*dt)
	elif gap>.015:
		l.route=PackedVector2Array()
		l.at=0
		q=p.here.move_toward(want,clampf(gap*4.5,0.,BRISK)*dt)
	if not g.spacing.walkable(routes,q) and g.spacing.walkable(routes,p.here):q=p.here
	l.lost=l.lost+dt if q==p.here and gap>1.1 and ahead<.4 else 0.
	var way:Vector2=q-p.here
	var speed:float=way.length()/maxf(dt,.0001)
	if speed>.35 and gap>.35 and ahead<=.4:look=atan2(way.x,way.y)
	p.rotation.y=lerp_angle(p.rotation.y,look,minf(1.,dt*8.5))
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
		var gap:float=l.a.here.distance_to(l.b.here)
		if l.seat:ok=gap<4. and l.a.job and l.b.job and not l.a.job.leaving and not l.b.job.leaving and l.a.job.phase=="nodes" and l.b.job.phase=="nodes"
		else:
			ok=loose(l.a) and loose(l.b) and l.a.floor_id==l.b.floor_id and gap<16. and l.lost<PATIENCE and l.still<22.
			l.still=0. if l.a.moving() else l.still+dt
			l.excused=maxf(0.,l.excused-dt)
			if l.halted:
				l.waited+=dt
				if gap<TOGETHER or not l.a.moving() or l.waited>PATIENCE:
					l.halted=false
					l.excused=4. if l.waited>PATIENCE else 0.
			elif l.a.moving() and gap>LAG and lead(l)>.4 and l.excused<=0.:
				l.halted=true
				l.waited=0.
		if not ok:
			release(l)
			continue
		var near:bool=l.seat or l.hold and l.get("beside",false) and gap<.74 and absf(angle_difference(l.a.rotation.y,l.b.rotation.y))<.75 and spare(l.a) and spare(l.b)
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
