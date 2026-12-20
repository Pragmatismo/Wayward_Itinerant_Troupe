extends RefCounted
## One customer per counter section. Arrival reserves the section, then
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
	for t in incoming.values():cancel(t)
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
	return p.mind and (p.mind.has("shift") or staffed_roles.has(p.mind.spec.role))

func working(p,rule):
	return p.floor_id==g.map_id and provider(p,rule) and (p==g.player or p.orders=="Explore")

func busy(o):
	return tickets.has(o.f.id) or g.sessions.any(func(s):return s.obj.node==o.node)

func wants_staff(p,o):
	if mode(o)=="self":return false
	if mode(o)=="staffed":return true
	return g.people.any(func(a):return a!=p and working(a,rules[o.f.model]) and g.shifts.strength(g,a,o)>0)

func customer_site(o):
	if not rules.has(o.f.model) or mode(o)=="self":return o.at
	var q=o.node.transform*Vector3(0,0,.88*rules[o.f.model].side)
	return Vector2(q.x,q.z)

func menu(o,need):
	var base=rules[o.f.model]
	if not need or need==base.need:return base
	if mode(o)=="self" or not base.get("menu",{}).has(need):return {}
	var chain=g.behaviour.paths.library.get(base.menu[need].chain)
	if not chain:return {}
	for step in chain.nodes.values():
		if step.op=="Use" and step.get("models","")!=o.f.model and not g.active_objects.any(func(a):return a.f.model in step.get("models","").split(",")):return {}
	var rule=base.duplicate()
	rule.merge(base.menu[need],true)
	rule.need=need
	return rule

func request(p,o,need=""):
	var rule=menu(o,need)
	if not rule:return false
	if p!=g.player and p.orders=="Explore":
		need=rule.need
		if not g.behaviour.sequence_for(p,o,need):return false
		return approach(p,o,need)
	return start_counter(p,o,false,need)

func start_counter(p,o,local_only=false,need=""):
	var rule=menu(o,need)
	if not rule:return false
	if busy(o) or not g.available_for_activity(p) or not g.behaviour.sequence_for(p,o,rule.need):
		if p==g.player:g.note("This counter is busy or unavailable")
		return false
	if not wants_staff(p,o):return false if rule.has("chain") else self_serve(p,o)
	# The customer waits opposite the authored serving pose. Try a little
	# further out where stools occupy the front edge of a counter.
	var goal=null
	for z in [.88,1.36,1.7]:
		var q=o.node.transform*Vector3(0,0,z*rule.side)
		var at=Vector2(q.x,q.z)
		if g.avoidance and not g.spacing.vacant(g,at,[p]):continue
		if p.go(at,.32,true) and (not local_only or p.path.size()<=FINAL_STEPS+4):
			goal=p.path[-1]
			break
	if goal==null:
		if local_only:
			p.halt()
			return false
		if not rule.has("chain") and mode(o)=="optional":return self_serve(p,o)
		if p==g.player:g.note("No clear route to the customer side")
		return false
	var t={"buyer":p,"counter":o,"rule":rule,"goal":goal,"phase":"Approaching",
		"left":8. if local_only else 90.,"retry":0.,"server":null}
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
	if not g.shifts.strength(g,p,t.counter):return false
	var old=p.styles
	var task=""
	if p.mind.get("shift"):
		var shift=p.mind.shift
		task=g.shifts.Jobs.choose(shift.job,"Reactive",g.behaviour.paths.library,t.rule.get("request",""))
		if not task:return false
		if p.mind.has("flow") and shift.job.tasks.get(shift.task,{}).get("interrupt")=="task":return false
		p.styles=g.shifts.Jobs.styles_for(shift.job,task)+old
	if t.rule.has("chain"):
		p.styles=old
		t.task=task if task else t.rule.chain
		var chain=g.behaviour.paths.library.get(t.task)
		if not chain:return false
		t.server=p
		t.step=chain.start
		t.left=120.
		if not start_step(t):
			t.server=null
			return false
		p.mind.erase("flow")
		record(t.buyer,"Being served by "+p.identity.name)
		return true
	var steps=g.behaviour.sequence_for(p,t.counter,t.rule.need)
	if task and steps:
		var chain=g.behaviour.paths.library[task]
		var first=chain.nodes[chain.start]
		if first.op=="Use" and first.arg and first.arg!=steps[0] and g.graph_for(p,t.counter).actions.has(first.arg):
			steps.push_front(first.arg)
	var started=steps and g.interact(p,t.counter,"",true,t)
	p.styles=old
	if not started:
		if p==g.player:g.note("Cannot reach the serving position")
		return false
	if task:p.mind.erase("flow")
	if t.rule.need=="thirst" and t.buyer.mind.get("round",0)>0:
		for i in t.buyer.mind.round:steps.append(steps.back())
	t.task=task
	t.server=p
	t.phase="Serving"
	p.job.scripted=true
	p.job.sequence=steps
	record(p,"Serving "+t.buyer.identity.name+" · "+t.rule.item)
	record(t.buyer,"Being served by "+p.identity.name)
	revision+=1
	g.changed()
	return true

# Reactive Use chains keep the ticket at the original counter across trips.
func start_step(t):
	var chain=g.behaviour.paths.library[t.task]
	var n=chain.nodes[t.step]
	if n.op!="Use" or not n.get("models","") or not n.get("arg",""):return false
	var p=t.server
	var sites=[t.counter]
	if n.models!=t.counter.f.model:
		sites=g.active_objects.filter(func(o):return o.f.model in n.models.split(",") and not busy(o))
		sites.sort_custom(func(a,b):return p.here.distance_squared_to(a.at)<p.here.distance_squared_to(b.at))
	var old=p.styles
	p.styles=[chain.get("style","default")]+old
	for o in sites:
		if not g.interact(p,o,"",true,t):continue
		p.job.scripted=true
		p.job.sequence=Array(n.arg.split(",",false))
		if o!=t.counter:
			p.job.doc=p.job.doc.duplicate(true)
			for action in p.job.doc.actions.values():
				for prop in action.get("props",{}).get("guest",[]):
					if prop.asset==t.rule.prop:prop.variant=t.rule.variant
		p.styles=old
		t.phase=n.title
		record(p,n.title)
		revision+=1
		return true
	p.styles=old
	return false

func clear_carry(t):
	if t.get("carry"):
		var p=t.server
		if is_same(p.held,t.carry):p.remove_held()
		else:p.bag.erase(t.carry)
		t.carry={}

func dispatch(t):
	var staff=[]
	for a in g.people:
		if a==t.buyer or a==g.player or not working(a,t.rule) or not g.shifts.strength(g,a,t.counter):continue
		if not g.available_for_activity(a):continue
		if a.mind and (a.mind.meal or a.mind.drink or a.mind.visit or a.before_swim):continue
		staff.append(a)
	staff.sort_custom(func(a,b):return a.here.distance_to(t.counter.at)<b.here.distance_to(t.counter.at))
	for a in staff:
		if serve(a,t):return
	t.retry=1.

func release(t):
	clear_carry(t)
	tickets.erase(t.counter.f.id)
	t.buyer.order={}
	t.buyer.cooldown=.35
	revision+=1
	g.changed()

func cancel(t,timeout=false):
	if t.buyer.mind:
		t.buyer.mind.erase("round")
		t.buyer.mind.erase("return_table")
	if is_same(incoming.get(t.buyer),t):
		var actor=t.buyer
		incoming.erase(actor)
		actor.order={}
		if not actor.job and not actor.swim.phase:actor.halt()
		if actor.mind:
			actor.mind.avoid[t.counter.f.id]=g.behaviour.elapsed+12.
			actor.mind.why="Trying another service"
		return
	if not is_same(tickets.get(t.counter.f.id),t):return
	var p=t.buyer
	release(t)
	if t.server and t.server.job and is_same(t.server.job.ticket,t):t.server.job.finish()
	if p.moving():p.halt()
	if timeout and not t.rule.has("chain") and mode(t.counter)=="optional" and self_serve(p,t.counter):return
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
	clear_carry(t)
	t.server=null
	t.phase="Waiting"
	t.retry=1.
	revision+=1
	g.changed()

func complete(s):
	var t=s.ticket
	var buyer=s.leader
	var rule=t.rule if t else rules[s.obj.f.model]
	if t:
		if not is_same(tickets.get(t.counter.f.id),t):return
		if rule.has("chain"):
			var chain=g.behaviour.paths.library[t.task]
			t.step=chain.nodes[t.step].yes
			if chain.nodes[t.step].op!="Finish":
				if s.obj!=t.counter:
					s.leader.receive(rule.prop,rule.variant)
					t.carry=s.leader.held
				s.ticket={}
				s.finish()
				if not start_step(t):cancel(t,true)
				return
		buyer=t.buyer
		release(t)
		record(s.leader,"Served "+buyer.identity.name)
		var title=g.behaviour.paths.library.get(t.get("task",""),{}).get("name","Serve "+rule.item)
		g.shifts.record(g,s.leader,"Reactive",title)
		if buyer.mind:
			buyer.mind.service_mood=3
			buyer.mind.service_until=g.behaviour.elapsed+90.
	buyer.receive(rule.prop,rule.get("variant",""))
	if buyer.mind:
		if rule.need=="thirst":buyer.mind.drink=rule.prop
		else:
			buyer.mind.meal=rule.prop
			if rule.has("chain"):buyer.mind.bar_meal=true
	var help=" · U to drink" if rule.need=="thirst" else " · I to eat"
	record(buyer,"Received "+rule.item+(help if buyer==g.player else ""))

func tick(dt):
	if incoming:tick_incoming(dt)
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
	for t in tickets.values()+incoming.values():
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
			if p.here.distance_to(q)<.42 or p.go(q,.55,true):
				p.mind.why="On duty · "+o.f.name
				p.cooldown=randf_range(4.,9.)
				return true
	return false

# Travellers own a destination, never an interaction slot. Stop short of the
# serving pose so even personal-space checks leave it available to others.
const FINAL_STEPS=5
const LOCAL_STEPS=30
var incoming={}
var arrival=0

func route_to(p,o):
	if rules.has(o.f.model) and wants_staff(p,o):
		for z in [.88,1.36,1.7]:
			var q=o.node.transform*Vector3(0,0,z*rules[o.f.model].side)
			var path=g.world.routes.route(p.here,Vector2(q.x,q.z),.32,p.staff_avoidance())
			if path:return path
		if mode(o)=="staffed":return []
	var doc=g.graph_for(p,o)
	if not doc:return []
	var a=g.Session.anchor(o,doc,doc.slots.keys()[0],doc.roles[0]).origin
	return g.world.routes.route(p.here,Vector2(a.x,a.z),.85,p.staff_avoidance())

func approach(p,o,need=""):
	if not g.available_for_activity(p):return false
	var path=route_to(p,o)
	if not path:return false
	var t={"buyer":p,"counter":o,"need":need,"phase":"Walking to","left":maxf(90.,path.size()*.4),
		"rule":menu(o,need) if rules.has(o.f.model) else {"item":o.f.name},"retry":0.,"turn":0,"diverted":false}
	incoming[p]=t
	p.order=t
	walk(t,path)
	if not p.moving():arrive(t)
	return true

func walk(t,path):
	var p=t.buyer
	p.halt()
	t.goal=path[-1]
	path.resize(maxi(0,path.size()-FINAL_STEPS))
	p.path=path
	if p.mind:p.mind.why="Walking to "+t.counter.f.name

func alternative(t):
	var p=t.buyer
	var choices=[]
	var need=t.need
	if not need:
		for key in g.behaviour.data.services[t.counter.f.model]:
			if g.behaviour.sequence_for(p,t.counter,key):
				need=key
				break
	for o in g.behaviour.services.get(need,[]):
		if o.f.model!=t.counter.f.model or o.f.id==t.counter.f.id or busy(o):continue
		if p.here.distance_to(o.at)>7. or (p.mind and p.mind.avoid.get(o.f.id,0.)>g.behaviour.elapsed):continue
		if not g.behaviour.sequence_for(p,o,need):continue
		if incoming.values().any(func(a):return a.turn and a.counter.f.id==o.f.id):continue
		var path=route_to(p,o)
		if path and path.size()<=LOCAL_STEPS:choices.append([path,o])
	if not choices:return false
	choices.sort_custom(func(a,b):return a[0].size()<b[0].size())
	t.counter=choices[0][1]
	t.diverted=true
	t.phase="Walking to"
	t.turn=0
	walk(t,choices[0][0])
	return true

func arrive(t):
	var p=t.buyer
	var o=t.counter
	if not t.turn:
		if p.here.distance_to(t.goal)>1.65:
			cancel(t)
			return
		arrival+=1
		t.turn=arrival
		if not t.has("since"):
			t.since=g.behaviour.elapsed
			t.left=30.
	var ahead=incoming.values().any(func(a):return a.turn and a.turn<t.turn and a.counter.f.id==o.f.id)
	if not ahead and not busy(o):
		# Recheck the short final route in case of a detour or a staff change.
		var path=route_to(p,o)
		if path and path.size()<=FINAL_STEPS+4:
			p.order={}
			var accepted=false
			if rules.has(o.f.model):
				accepted=start_counter(p,o,true,t.need)
			else:
				var steps=g.behaviour.sequence_for(p,o,t.need) if t.need else []
				if (not t.need or steps) and g.interact(p,o,"",true):
					if steps:
						p.job.scripted=true
						p.job.sequence=steps
					accepted=true
			if accepted:
				incoming.erase(p)
				if p.job:p.job.approach_limit=8.
				if p.mind and not p.order:p.mind.why="Using "+o.f.name
				return
			p.order=t
		elif path and path.size()<=LOCAL_STEPS:
			t.turn=0
			t.phase="Walking to"
			walk(t,path)
			return
		else:
			cancel(t)
			return
	if not t.diverted and alternative(t):return
	if t.phase!="Queued":
		t.phase="Queued"
		if p.mind:p.mind.why="Queued for "+o.f.name
		if p.here.distance_to(t.goal)<.82 or g.behaviour.facilities.clearance(p.here)>=2 or not g.spacing.vacant(g,p.here,[p]):
			g.behaviour.facilities.resting_spot(p,p.here,t.goal)
	t.retry=.4

func tick_incoming(dt):
	for t in incoming.values():
		var p=t.buyer
		t.left-=dt
		t.retry-=dt
		if t.left<=0 or p.floor_id!=g.map_id or p.orders!="Explore" or p==g.player or p.job or p.action or p.swim.phase:
			cancel(t)
		elif not p.moving() and t.retry<=0:arrive(t)

