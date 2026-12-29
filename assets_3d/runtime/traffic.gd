extends RefCounted
## People keep out of the way of anything on wheels. They wait for it to go by, run if they are in
## front of it, and dive for it if there is no time to run. Then they say something about it.
const REACH=1.8        # how many seconds ahead of a vehicle people get out of its way
const ROOM=.45         # clear of the paintwork
const RUN=3.6
const LEAP=5.2
const SLOW=.6          # anything slower than this is as good as parked
const SHOUTS=["Watch where you're going!","Oi! Eyes on the road!","Are you trying to kill me?","I'm walking here!","You nearly had my leg off!","Slow down!","This is a holiday, not a rally!","Mind the pedestrians!"]
const MUTTERS=["Blimey!","Whoa!","Coming through, are we?","Steady on!","Some people!"]
var g
var list:=[]           # {node, at, way, speed, half}
var was:={}            # node -> where it was a moment ago
var out:={}            # person -> how they are getting clear of it
var calm:={}           # person -> when they may make a fuss again
var count:={"ran":0,"dived":0,"waited":0}

func enter(game):
	g=game
	list.clear()
	was.clear()
	out.clear()
	calm.clear()

static func flat(v:Vector3)->Vector2:return Vector2(v.x,v.z)

# Everything on wheels here, and how it is moving. Boats look after themselves.
func watch(dt:float):
	if dt<=0.:return
	var seen:=[]
	if is_instance_valid(g.delivery.car):seen.append([g.delivery.car,Vector2(1.9,4.7)])
	for t in g.commute.trips:
		if is_instance_valid(t.node) and not t.get("walking",false) and not t.has("water"):
			var size:Vector3=t.node.get_meta("size",Vector3(1.9,1.5,4.7))
			seen.append([t.node,Vector2(size.x,size.z)])
	for n in g.trips.vehicles():seen.append([n,Vector2(2.1,6.)])
	if g.buggy.vehicle:seen.append([g.buggy.vehicle.node,Vector2(g.buggy.kind.size.x,g.buggy.kind.size.z)])
	list.clear()
	var now:={}
	for x in seen:
		var at:=flat(x[0].global_position)
		now[x[0]]=at
		if not was.has(x[0]):continue
		var step:Vector2=at-was[x[0]]
		var speed:=step.length()/dt
		# Being put somewhere is not driving there.
		if speed<SLOW or speed>25.:continue
		list.append({"node":x[0],"at":at,"way":step.normalized(),"speed":speed,"half":x[1]*.5})
	was=now
	for p in out.keys():
		if not is_instance_valid(p):out.erase(p)
	for p in calm.keys():
		if not is_instance_valid(p):calm.erase(p)

# Is this spot about to be driven over? How long there is, or INF.
static func due(v:Dictionary,q:Vector2,ahead:=REACH)->float:
	var gap:Vector2=q-v.at
	var along:float=v.way.dot(gap)
	if along<-v.half.y or absf(v.way.cross(gap))>v.half.x+ROOM:return INF
	var time:float=maxf(0.,along-v.half.y)/v.speed
	return time if time<ahead else INF

func danger(q:Vector2,ahead:=REACH)->Dictionary:
	var worst:={}
	var least:=INF
	for v in list:
		var t:=due(v,q,ahead)
		if t<least:
			least=t
			worst=v
	return worst

# Somewhere beside its path, on whichever side is nearer and has room.
func beside(p,v:Dictionary):
	var gap:Vector2=p.here-v.at
	var across:Vector2=v.way.orthogonal()
	var over:float=across.dot(gap)
	var side:=1. if over>=0. else -1.
	for s in [side,-side]:
		var far:float=v.half.x+ROOM+.35-over*s
		for lean in [0.,.7,-.7]:
			var to:Vector2=p.here+across*s*far+v.way*lean
			if g.spacing.clear_line(g.world.routes,p.here,to) and g.available_ground(to):return to
	return null

# Takes over somebody's legs for a moment. True while it has them.
func dodge(p,dt:float)->bool:
	if out.has(p):return carry_on(p,out[p],dt)
	if round_it(p,dt):return true
	if list.is_empty() or p==g.player or p.job and p.job.phase!="approach" or p.action or p.swim.phase or p.swim.wet or p.asleep or p.collision_layer==0:return false
	var v:=danger(p.here)
	if v.is_empty():
		if not p.moving():return false
		# About to walk out in front of it. Let it go first.
		var next:Vector2=p.path[p.step]-p.here
		if next.length()<.01:return false
		var ahead:Vector2=p.here+next.normalized()*.8
		if danger(p.here+next.normalized()*.4).is_empty() and danger(ahead).is_empty():return false
		count.waited+=dt
		p.stuck=0.
		p.velocity=Vector3.ZERO
		p.animate(dt,0.)
		return true
	var to=beside(p,v)
	if to==null:return false
	var need:float=p.here.distance_to(to)/RUN+.15
	var left:=due(v,p.here)
	# Not everybody is looking. They find out later than they would like.
	if left>need*1.2 and (hash([p.get_instance_id(),v.node.get_instance_id()])+floori(g.behaviour.elapsed/20.))%4==0:return false
	var busy:bool=p==g.delivery.worker or p.work_gear!="" or not p.held.is_empty()
	var dive:bool=left<need and not busy
	out[p]={"to":to,"dive":dive,"since":0.,"path":p.path[-1] if p.moving() else null,"node":v.node}
	p.stuck=0.
	if dive:
		p.action=g.clip(p.styles,"prop","dive_aside").duplicate()
		p.clock=0.
		p.hand.hide()
		count.dived+=1
	else:count.ran+=1
	complain(p,v,dive)
	return carry_on(p,out[p],dt)

# A taxi at the kerb is not on the walking grid, so go round it rather than through the boot.
func round_it(p,dt:float)->bool:
	var car=g.delivery.car
	if not is_instance_valid(car) or p==g.player or p.job or p.action or p.swim.phase or p.collision_layer==0:return false
	var q:Vector3=car.to_local(p.position)
	var edge:=Vector2(1.22,2.62)
	if absf(q.x)>=edge.x or absf(q.z)>=edge.y or absf(q.y)>1.5:return false
	var deep:=Vector2(edge.x-absf(q.x),edge.y-absf(q.z))
	var side:=Vector2(signf(q.x) if q.x else 1.,signf(q.z) if q.z else 1.)
	var push:=Vector2(side.x*minf(deep.x,.06),0.) if deep.x<deep.y else Vector2(0.,side.y*minf(deep.y,.06))
	var walk:=Vector2.ZERO
	if p.moving():
		var goal:Vector3=car.to_local(g.world.ground(p.path[mini(p.path.size()-1,p.step+12)]))
		var to:=Vector2(goal.x,goal.z)
		if deep.x<deep.y:
			# Along the side, to whichever end is the shorter way round.
			var ends:=[edge.y,-edge.y]
			ends.sort_custom(func(a,b):return absf(q.z-a)+to.distance_to(Vector2(q.x,a))<absf(q.z-b)+to.distance_to(Vector2(q.x,b)))
			if signf(goal.x)!=side.x or absf(goal.x)<edge.x:walk.y=signf(ends[0]-q.z)
			else:return false
		else:
			var ends:=[edge.x,-edge.x]
			ends.sort_custom(func(a,b):return absf(q.x-a)+to.distance_to(Vector2(a,q.z))<absf(q.x-b)+to.distance_to(Vector2(b,q.z)))
			if signf(goal.z)!=side.y or absf(goal.z)<edge.y:walk.x=signf(ends[0]-q.x)
			else:return false
	var step:=push*minf(1.,dt*20.)+walk*1.5*dt
	var move:Vector3=car.global_basis.x*step.x+car.global_basis.z*step.y
	p.velocity=Vector3.ZERO
	p.move_and_collide(Vector3(move.x,0.,move.z))
	p.settled_at=Vector3.INF
	p.stuck=0.
	p.space.detour=.7
	if walk:p.rotation.y=lerp_angle(p.rotation.y,atan2(move.x,move.z),minf(1.,dt*12.))
	p.animate(dt,1.5 if walk else 0.)
	return true

func carry_on(p,o:Dictionary,dt:float)->bool:
	o.since+=dt
	var gap:Vector2=o.to-p.here
	var moving:bool=gap.length()>.08 and o.since<(.75 if o.dive else 1.6)
	p.velocity=Vector3.ZERO
	p.stuck=0.
	if moving:
		p.rotation.y=lerp_angle(p.rotation.y,atan2(gap.x,gap.y),1. if o.dive else minf(1.,dt*16.))
		var step:=gap.limit_length((LEAP if o.dive else RUN)*dt)
		p.move_and_collide(Vector3(step.x,0.,step.y))
		p.position.y=g.world.ground(p.here).y+.01
		p.settled_at=Vector3.INF
	if o.dive:
		if p.action.is_empty():
			finish(p,o)
			return false
		p.animate(dt,0.)
		return true
	p.animate(dt,RUN if moving else 0.)
	if moving:return true
	finish(p,o)
	return false

# Now, where were they?
func finish(p,o:Dictionary):
	out.erase(p)
	if o.path!=null and p.moving() and p.path[-1]==o.path:
		var again:PackedVector2Array=g.world.routes.route(p.here,o.path,.35,p.staff_avoidance())
		if again:
			p.halt()
			p.path=again

func complain(p,v:Dictionary,dive:bool):
	if calm.get(p,-INF)>g.behaviour.elapsed:return
	calm[p]=g.behaviour.elapsed+(25. if dive else 12.)
	if dive or randf()<.35:g.speech.say(p,(SHOUTS if dive or g.buggy.vehicle and v.node==g.buggy.vehicle.node else MUTTERS).pick_random(),2.6)
	if not dive or not p.mind:return
	var what:="a taxi" if v.node==g.delivery.car else str(g.buggy.kind.name).insert(0,"a ") if g.buggy.vehicle and v.node==g.buggy.vehicle.node else "the traffic"
	g.behaviour.log_event(p,"Dived out of the way of "+what)
	g.feelings.moment(p,"negative","nearly run over by "+what)
