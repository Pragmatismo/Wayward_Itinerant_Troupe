extends RefCounted
## One customer per counter section. A request reserves the section, then
## reserves a worker only when a route to the preparation side is available.
var g
var rules={}
var tickets={}
var override_modes={}
var next_dispatch=0.
var revision=0
var staffed_roles={}
const LABELS={"self":"Self-service","staffed":"Staffed","optional":"Optional staff"}

func setup(game):
	g=game
	rules=g.behaviour.data.get("counters",{})
	for rule in rules.values():staffed_roles[rule.workers]=true

func reset():
	for t in tickets.values():cancel(t)
	next_dispatch=0.

func mode(o):
	var model=o.f.get("model","")
	if not rules.has(model):return "self"
	return override_modes.get(model,o.f.get("service_mode",rules[model].mode))

func provider(p,rule):
	if p.mind:return g.World.Plan.grants(rule.workers,p.mind.spec.groups)
	return p.role.to_lower()==rule.workers.get_slice("/",1)

func has_shift(p):
	return p.mind and staffed_roles.has(p.mind.spec.role)

func working(p,rule):
	return p.floor_id==g.map_id and provider(p,rule) and (p==g.player or p.orders=="Explore")

func busy(o):
	return tickets.has(o.f.id) or g.sessions.any(func(s):return s.obj.node==o.node)

func wants_staff(p,o):
	if mode(o)=="self":return false
	if mode(o)=="staffed":return true
	return g.people.any(func(a):return a!=p and working(a,rules[o.f.model]))

func customer_access(zone,o):
	# When a service counter straddles a staff-only area, evaluate the
	# public side independently. The route verifies the final position.
	if mode(o)=="self":return zone.allows(o.at)
	for z in [.88,1.36,1.7]:
		var q=o.node.transform*Vector3(0,0,z*rules[o.f.model].side)
		if zone.allows(Vector2(q.x,q.z)):return true
	return false

func request(p,o):
	var rule=rules[o.f.model]
	if p.district() and not customer_access(p.district(),o):return false
	if busy(o) or not g.available_for_activity(p) or not g.behaviour.sequence_for(p,o,rule.need):
		if p==g.player:g.note("This counter is busy or unavailable")
		return false
	if not wants_staff(p,o):return self_serve(p,o)
	# The customer waits opposite the authored serving pose. Try a little
	# further out where stools occupy the front edge of a counter.
	var goal=null
	for z in [.88,1.36,1.7]:
		var q=o.node.transform*Vector3(0,0,z*rule.side)
		var at=Vector2(q.x,q.z)
		if p.district() and not p.district().allows(at):continue
		if g.avoidance and not g.spacing.vacant(g,at,[p]):continue
		if p.go(at,.32,true):
			goal=p.path[-1]
			break
	if goal==null:
		if mode(o)=="optional":return self_serve(p,o)
		if p==g.player:g.note("No clear route to the customer side")
		return false
	var t={"buyer":p,"counter":o,"rule":rule,"goal":goal,"phase":"Approaching",
		"left":90.,"retry":0.,"server":null}
	p.order=t
	tickets[o.f.id]=t
	record(p,"Ordering "+rule.item)
	revision+=1
	g.changed()
	return true

func self_serve(p,o):
	var steps=g.behaviour.sequence_for(p,o,rules[o.f.model].need)
	if not steps or not g.interact(p,o,"",true):return false
	p.job.sequence=steps
	p.job.scripted=true
	p.job.purchase=true
	record(p,"Self-service · "+rules[o.f.model].item)
	return true

func record(p,text):
	if p.mind:
		p.mind.why=text
		g.behaviour.log_event(p,text)
	if p==g.player:g.note(text)

func waiting(t):
	return t.phase=="Waiting" and is_same(tickets.get(t.counter.f.id),t)

func serve(p,t):
	if not waiting(t) or p==t.buyer or not provider(p,t.rule) or not g.available_for_activity(p):return false
	var steps=g.behaviour.sequence_for(p,t.counter,t.rule.need)
	if not steps or not g.interact(p,t.counter,"",true,t):
		if p==g.player:g.note("Cannot reach the serving position")
		return false
	t.server=p
	t.phase="Serving"
	p.job.scripted=true
	p.job.sequence=steps
	record(p,"Serving "+t.buyer.identity.name+" · "+t.rule.item)
	record(t.buyer,"Being served by "+p.identity.name)
	revision+=1
	g.changed()
	return true

func dispatch(t):
	var staff=[]
	for a in g.people:
		if a==t.buyer or a==g.player or not working(a,t.rule):continue
		if not g.available_for_activity(a):continue
		if a.mind and (a.mind.meal or a.mind.drink or a.mind.visit or a.mind.swimwear):continue
		staff.append(a)
	staff.sort_custom(func(a,b):return a.here.distance_to(t.counter.at)<b.here.distance_to(t.counter.at))
	for a in staff:
		if serve(a,t):return
	t.retry=1.

func release(t):
	tickets.erase(t.counter.f.id)
	t.buyer.order={}
	t.buyer.cooldown=.35
	revision+=1
	g.changed()

func cancel(t,timeout=false):
	if not is_same(tickets.get(t.counter.f.id),t):return
	var p=t.buyer
	release(t)
	if t.server and t.server.job and is_same(t.server.job.ticket,t):t.server.job.finish()
	if p.moving():p.halt()
	if timeout and mode(t.counter)=="optional" and self_serve(p,t.counter):return
	if p.mind:
		p.mind.avoid[t.counter.f.id]=g.behaviour.elapsed+45.
		if timeout:
			p.mind.service_mood=-3
			p.mind.service_until=g.behaviour.elapsed+90.
			for other in g.behaviour.services[t.rule.need]:
				if other.f.model==t.counter.f.model:p.mind.avoid[other.f.id]=g.behaviour.elapsed+45.
	record(p,"Waited too long · trying elsewhere" if timeout else "Order cancelled")

func interrupted(t):
	if not is_same(tickets.get(t.counter.f.id),t):return
	t.server=null
	t.phase="Waiting"
	t.retry=1.
	revision+=1
	g.changed()

func complete(s):
	var t=s.ticket
	var buyer=s.leader
	var rule=rules[s.obj.f.model]
	if t:
		if not is_same(tickets.get(s.obj.f.id),t):return
		buyer=t.buyer
		release(t)
		record(s.leader,"Served "+buyer.identity.name)
		if buyer.mind:
			buyer.mind.service_mood=3
			buyer.mind.service_until=g.behaviour.elapsed+90.
	buyer.receive(rule.prop)
	if buyer.mind:
		if rule.need=="thirst":buyer.mind.drink=rule.prop
		else:buyer.mind.meal=rule.prop
	var help=" · U to drink" if rule.need=="thirst" else " · I to eat"
	record(buyer,"Received "+rule.item+(help if buyer==g.player else ""))

func tick(dt):
	if not tickets:return
	next_dispatch-=dt
	var scan=next_dispatch<=0
	if scan:next_dispatch=.35
	for t in tickets.values():
		var p=t.buyer
		t.left-=dt
		t.retry-=dt
		if p.floor_id!=g.map_id or (p!=g.player and p.orders!="Explore") or p.action or p.swim.phase:
			cancel(t)
			continue
		if t.phase=="Approaching":
			if t.left<=0:cancel(t)
			elif not p.moving():
				if p.here.distance_to(t.goal)>.3:
					cancel(t)
					continue
				p.rotation.y=PI/2-p.here.angle_to_point(t.counter.at)
				t.phase="Waiting"
				t.left=10. if mode(t.counter)=="optional" else 35.
				record(p,"Waiting for "+t.rule.item)
				if working(g.player,t.rule):g.note(p.identity.name+" wants "+t.rule.item+" · E to serve")
				revision+=1
				g.changed()
			continue
		if p.here.distance_to(t.goal)>.55:
			cancel(t)
		elif t.left<=0 and (not t.server or not t.server.job or t.server.job.phase=="approach"):
			cancel(t,true)
		elif scan and waiting(t) and t.retry<=0:dispatch(t)

func set_mode(model,value):
	if value:override_modes[model]=value
	else:override_modes.erase(model)
	for t in tickets.values():
		if t.counter.f.model==model:cancel(t)
	revision+=1
	g.changed()

func offer(p,o):
	if tickets.has(o.f.id):
		var t=tickets[o.f.id]
		if waiting(t) and provider(p,t.rule):return serve(p,t)
		g.note("Counter reserved for "+t.buyer.identity.name)
		return false
	return request(p,o)

# Give counter staff short, interruptible movements between service points.
# A scheduled need can still take them away for a break.
func on_duty(p):
	for t in tickets.values():
		if provider(p,t.rule) and not t.server:
			p.mind.why="Ready for "+t.buyer.identity.name
			return true
	for model in rules:
		var rule=rules[model]
		if not provider(p,rule):continue
		var stations=[]
		for o in g.behaviour.services[rule.need]:
			if o.f.model==model and mode(o)!="self" and not busy(o):stations.append(o)
		if not stations:continue
		stations.shuffle()
		stations.sort_custom(func(a,b):return p.mind.zone.likes(a.at) and not p.mind.zone.likes(b.at))
		for o in stations:
			var doc=g.graph_for(p,o)
			if not doc:continue
			var a=g.Session.anchor(o,doc,doc.slots.keys()[0],doc.roles[0]).origin
			var q=Vector2(a.x,a.z)
			if not p.mind.zone.allows(q):continue
			if p.here.distance_to(q)<.42 or p.go(q,.55,true):
				p.mind.why="On duty · "+o.f.name
				p.cooldown=randf_range(4.,9.)
				return true
	return false
