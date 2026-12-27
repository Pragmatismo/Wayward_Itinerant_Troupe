extends RefCounted
## Live visits own both tickets and reservations. No second registry to clean up.
var g
var serial=0
var timer=0.
var failures=0
var recoveries=0
var reroutes=0
var completed={}

func clearance(q):
	var level=g.World.Plan.level(g.world.plan,"Keep Clear",q)
	for d in g.world.door_cells.get(g.world.door_cell(q),[]):
		var local=d.frame.to_local(Vector3(q.x,0,q.y))
		if absf(local.x)<d.width*.5+.26 and absf(local.z)<.88:return 3
	return level

func resting_spot(p,origin,keep_away=null):
	for ring in [.8,1.4,2.,3.,4.]:
		for i in 12:
			var q=origin+Vector2.RIGHT.rotated(i*TAU/12)*ring
			if keep_away!=null and q.distance_to(keep_away)<.85:continue
			if not g.spacing.walkable(g.world.routes,q) or not g.available_ground(q) or clearance(q)>=2:continue
			if not g.spacing.vacant(g,q,[p]):continue
			if g.spacing.clear_line(g.world.routes,p.here,q) and p.go(q,.2,true):return true
	return false

func tick(cast,dt):
	timer-=dt
	if timer>0:return
	timer=.25
	for d in g.world.doors:
		if not d.has("auto_close"):continue
		if occupied(d,cast):d.auto_close=1.2
		else:
			d.auto_close-=.25
			if d.auto_close<=0:g.world.toggle(d,false)
	for p in cast:
		if p==g.player or p.orders!="Explore" or p.moving() or p.order or p.mind.get("visit") or not g.available_for_activity(p):continue
		if clearance(p.here)==3:resting_spot(p,p.here)

func occupied(d,cast,owner=null,push=false):
	var busy=false
	for a in cast:
		var q=d.frame.to_local(a.position)
		if absf(q.x)>d.width*.5+.25:continue
		var z=-q.z if d.get("reverse_swing",false) else q.z
		if z<-.26 or z>(.26 if d.get("sliding",false) or d.has("shutter") else d.panels[0].width+.25):continue
		busy=true
		if not owner or a==owner or a==g.player or a.job or a.action or a.swim.phase or a.order or a.mind.get("visit",{}).get("phase") in ["use","exit"]:continue
		if push:
			var side=d.frame.basis.x
			g.spacing.nudge(a,Vector2(side.x,side.z)*signf(q.x+.001)*.34)
		elif not a.moving():resting_spot(a,a.here)
	return busy

func cubicle(o):
	if o.f.model=="wall_urinal":return {}
	for d in g.world.door_cells.get(g.world.door_cell(o.at),[]):
		if not d.get("cubicle",false):continue
		var q=o.node.to_local(d.frame.global_position)
		if q.z>0 and q.z<1.9 and absf(q.x)<.54:return d
	return {}

func first(p,need,ticket):
	for a in g.local_cast():
		var v=a.mind.get("visit",{})
		if v.get("phase")=="queue" and v.need==need and v.ticket<ticket:return false
	return true

func reserve(p,need,targets):
	for item in targets:
		var o=item.o
		var front=o.node.transform*Vector3(0,0,.62)
		var at=Vector2(front.x,front.z)
		if not p.go(at,.44,true):
			failures+=1
			p.mind.avoid[o.f.id]=g.behaviour.elapsed+16.
			continue
		p.mind.visit={"phase":"approach","need":need,"id":o.f.id,"at":p.path[-1],
			"door":cubicle(o),"left":4.,"timeout":maxf(25.,p.path.size()*.42+16.),"retry":0.}
		p.mind.why="Heading to "+o.f.name
		return true
	return false

func request(p,need,targets):
	serial+=1
	if first(p,need,serial) and reserve(p,need,targets):return true
	p.mind.visit={"phase":"queue","need":need,"ticket":serial,"since":g.behaviour.elapsed,"timeout":60.,"retry":.4}
	p.mind.why="Waiting for a free "+need
	resting_spot(p,p.here)
	return true

func update(p,dt):
	var m=p.mind
	var v=m.visit
	v.timeout-=dt
	v.retry-=dt
	if v.timeout<=0 or p.job or p.action or p.swim.phase or p.order:
		if v.timeout<=0:
			if v.has("id"):m.avoid[v.id]=g.behaviour.elapsed+15.
			p.halt()
			failures+=1
		m.visit={}
		return
	if v.phase=="queue":
		if v.retry<=0:
			if not p.moving() and clearance(p.here)>=2:resting_spot(p,p.here)
			v.retry=.6
			if first(p,v.need,v.ticket):
				var targets=g.behaviour.candidates(p,v.need)
				if (targets and not reserve(p,v.need,targets)) or (not targets and m.avoid):
					serial+=1
					v.ticket=serial
		return
	if p.moving():return
	if v.phase=="exit":
		if p.here.distance_to(v.at)<.55:
			if v.retry<=0:
				v.retry=.6
				resting_spot(p,p.here)
			return
		m.visit={}
		m.why="Leaving the facilities"
		return
	var o=g.world.objects[v.id]
	if v.phase=="approach":
		if p.here.distance_to(v.at)>.38:
			m.visit={}
			return
		v.phase="use"
		g.usage.count(p,g.usage.items[v.id] if g.usage.items.has(v.id) else g.usage.add_object(o))
		m.why="Using "+o.f.name
		var dir=o.at-p.here
		p.rotation.y=atan2(dir.x,dir.y)
	var d=v.door
	if d and d.open and v.retry<=0:
		v.retry=.3
		if not occupied(d,g.local_cast(),p,v.left<3.):g.world.toggle(d,false)
	v.left-=dt
	if v.left>0:return
	g.behaviour.clear(p,v.need)
	completed[o.f.model]=completed.get(o.f.model,0)+1
	v.phase="exit"
	v.timeout=18.
	m.why="Clearing the exit"
	var goal=o.node.transform*Vector3(0,0,1.52)
	if d:
		g.world.toggle(d,true)
		d.auto_close=1.2
		goal=d.frame.global_position+(d.frame.global_position-o.node.position).normalized()*.78
	if not p.go(Vector2(goal.x,goal.z),.44,true):resting_spot(p,p.here)
