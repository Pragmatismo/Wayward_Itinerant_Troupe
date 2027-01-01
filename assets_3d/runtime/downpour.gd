extends RefCounted
## What people do when it really comes down. Anybody caught outside with nothing better to do drops
## what they were doing and runs for the nearest thing with a roof on. They stand there and look at
## it until it eases off. Now and then somebody turns out to have brought an umbrella, and carries on.
## Staff carry on without one. Anything on the map with a shelter in its kit will do, or a ceiling.
const HARD:=3            # Heavy rain, and worse
const FAR:=46.           # nobody looks for a roof further off than this
const HURRY:=2.3         # times as fast as a stroll
const BROUGHT:=.16       # how many of them thought of an umbrella
const APART:=.62
const KINDS:=["Black","Black","Navy and white","Racing green","Borrowed from the hotel"]
var g
var raining:=false
var since:=0.
var wait:=0.
var spots:={}            # person -> where they are going to stand
var count:={"ran":0,"umbrellas":0}

func hard()->bool:return g.weather>=HARD

# With nothing overhead. A map with no ceilings on it at all is outside, except under something.
func open(q:Vector2)->bool:
	if g.world.daylight.sheltered(g.world.ground(q)+Vector3.UP*.1):return false
	return g.world.plan.get("world",{}).get("enabled",false) or g.behaviour.exposed(q)

# The nearest place under cover with nobody in it, or INF.
func cover(from:Vector2,who=null,taken:=true)->Vector2:
	var turn:=randf()*TAU
	var r:=1.
	while r<FAR:
		var n:=maxi(10,ceili(r*2.4))
		for i in n:
			var q:=from+Vector2.RIGHT.rotated(turn+TAU*i/n)*r
			if not g.world.daylight.sheltered(g.world.ground(q)+Vector3.UP*.1):continue
			# Right in, and not under the drips.
			var inward:Vector2=q+(q-from).normalized()*randf_range(.35,1.9)
			if g.world.daylight.sheltered(g.world.ground(inward)+Vector3.UP*.1):q=inward
			if not g.spacing.walkable(g.world.routes,q) or not g.available_ground(q):continue
			if taken and spots.values().any(func(s):return s.distance_squared_to(q)<APART*APART):continue
			if who and not g.spacing.vacant(g,q,[who]):continue
			return q
		r*=1.16
	return Vector2.INF

func may(p)->bool:
	return p!=g.player and p.mind and p.visible and p.floor_id==g.map_id and p.driver==null and not p.asleep and not p.swim.phase and not p.mind.has("shift") and p.orders=="Explore" and not p.order and not g.commute.holds(p) and not g.trips.has(p) and not g.romance.holds(p) and not g.pastimes.changing.has(p) and not p.mind.get("visit",{})

func tick(dt:float):
	wait-=dt
	if wait>0.:return
	wait=.3
	if hard()!=raining:
		raining=hard()
		since=g.behaviour.elapsed
		if not raining:return clear_up()
	if not raining:return
	for p in g.local_cast():
		if p.mind and not p.mind.has("rain") and may(p) and open(p.here):
			# It takes some people longer to believe it.
			p.mind.rain={"from":g.behaviour.elapsed+randf_range(.1,2.4)}
		if p.mind and p.mind.has("rain") and p.mind.rain.has("from") and g.behaviour.elapsed>p.mind.rain.from:off(p)

# Whatever they were in the middle of, they are not any more.
func off(p):
	if not may(p):
		p.mind.erase("rain")
		return
	var s:Dictionary=g.pastimes.of(p)
	if s:g.pastimes.leaving(s.party,"storm",[p])
	if p.chat!=null:p.chat.leave(p)
	p.mind.erase("flow")
	p.mind.plan.clear()
	if p.job:
		if not p.job.automatic or p.job.leaving:return
		p.job.cancel()
		if p.job:return
	if s and g.pastimes.has(p):g.pastimes.release(p,"storm")
	p.mind.rain={}
	if randf()<BROUGHT and not p.held:
		var v:String=KINDS.pick_random()
		var u:Dictionary=preload("res://attachments.gd").create(["umbrella","umbrella",v,"Open"])
		p.bag.append(u)
		p.equip(u)
		p.mind.rain.umbrella=u
		count.umbrellas+=1
		return
	p.action={}
	run(p)

func run(p)->bool:
	var q:=cover(p.here,p)
	# Room for a little one.
	if not q.is_finite():q=cover(p.here,null,false)
	if not q.is_finite():return false
	spots[p]=q
	p.stride=HURRY*randf_range(.85,1.15)
	p.mind.why="Running for cover"
	p.cooldown=.5
	count.ran+=1
	return p.go(q,.5)

# While it lasts. True if that is what they are doing.
func step(p)->bool:
	if not raining or not hard() or not p.mind.has("rain") or not p.mind.rain.is_empty():return false
	if not spots.has(p):return run(p)
	if open(p.here):
		if p.moving():return true
		p.cooldown=.4
		p.stride=maxf(p.stride,HURRY*.85)
		p.mind.why="Running for cover"
		if p.here.distance_to(spots[p])<.5 or not p.go(spots[p],.35):spots.erase(p)
		return true
	p.stride=1.
	var m:Dictionary=p.mind
	# Whatever there is to eat and drink in here will do very nicely.
	if m.needs and randf()<.5:
		for need in m.needs:
			var near:Array=g.behaviour.candidates(p,need).filter(func(c):return c.distance<9. and not open(c.o.at))
			if near and g.behaviour.service(p,need,near):return true
	m.why="Waiting for it to stop"
	p.cooldown=randf_range(1.5,5.)
	if randf()<.4 and g.talk.seek(p):return true
	if randf()<.3:
		# Out at the weather, which is the thing to look at.
		var out:Vector2=(p.here-middle(p)).normalized()
		p.rotation.y=atan2(out.x,out.y)
	return true

func middle(p)->Vector2:
	var sum:=Vector2.ZERO
	var n:=0
	for i in 12:
		var q:Vector2=p.here+Vector2.RIGHT.rotated(TAU*i/12)*1.6
		if g.world.daylight.sheltered(g.world.ground(q)+Vector3.UP*.1):
			sum+=q
			n+=1
	return sum/n if n else p.here-Vector2.RIGHT

func clear_up():
	for p in g.people:
		if not is_instance_valid(p) or not p.mind or not p.mind.has("rain"):continue
		var u:Dictionary=p.mind.rain.get("umbrella",{})
		if u and is_same(p.held,u):p.remove_held()
		elif u:p.bag=p.bag.filter(func(b):return not is_same(b,u))
		p.stride=1.
		p.mind.erase("rain")
		p.cooldown=randf_range(.5,4.)
	spots.clear()
