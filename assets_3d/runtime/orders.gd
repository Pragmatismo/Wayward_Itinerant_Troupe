extends RefCounted
## One customer per counter section. Arrival reserves the section, then
## reserves a worker only when a route to the preparation side is available.
var g
var rules={}
var tickets={}
var override_modes={}
var next_dispatch=0.
var revision=0
var appointments=preload("res://runtime/appointments.gd").new()
const LABELS={"self":"Self-service","staffed":"Staffed","optional":"Optional staff"}

func setup(game):
	g=game
	appointments.g=game
	rules=g.behaviour.data.get("counters",{})
	for model in rules:rules[model].model=model

func reset():
	for t in incoming.values():cancel(t)
	for t in tickets.values():cancel(t)
	next_dispatch=0.

func mode(o):
	var model=o.f.get("model","")
	if not rules.has(model):return "self"
	return override_modes.get(model,o.f.get("service_mode",rules[model].mode))

func tasks(p,rule):
	var result={}
	if not rule or not has_shift(p) or not p.mind.get("pending_duty",true):return result
	var job=p.mind.shift.job
	for id in job.tasks:
		var cfg=job.tasks[id]
		if not cfg.enabled or cfg.lane!="Reactive" or cfg.weight<=0:continue
		if cfg.get("request","")!=rule.request:continue
		var chain=g.behaviour.paths.library.get(id)
		if not chain:continue
		result[id]=chain
	return result

func provider(p,rule):
	return not tasks(p,rule).is_empty()

# Somebody running the quiz cannot also be fetching the crisps.
func has_shift(p):
	return p.mind.has("shift") and not p.mind.has("leads") and not p.mind.has("wanted")

func working(p,rule):
	return p.floor_id==g.map_id and provider(p,rule) and (p==g.player or p.orders=="Explore")

func busy(o):
	return tickets.has(o.f.id) or g.sessions.any(func(s):return s.obj.node==o.node)

func wants_staff(p,o,need=""):
	if mode(o)=="self" or g.mischief.bold(p,"help:"+o.f.id):return false
	if mode(o)=="staffed":return true
	return g.people.any(func(a):return a!=p and working(a,menu(o,need)) and g.shifts.strength(g,a,o)>0)

func customer_site(o):
	if not rules.has(o.f.model) or mode(o)=="self":return o.at
	var q=o.node.transform*Vector3(0,0,.88*rules[o.f.model].side)
	return Vector2(q.x,q.z)

func menu(o,need):
	var base=rules[o.f.model]
	if not need or need==base.need:return base
	if mode(o)=="self" or not base.get("menu",{}).has(need):return {}
	var rule=base.duplicate()
	rule.extra=true
	rule.merge(base.menu[need],true)
	rule.need=need
	return rule

# A kitchen with several dishes makes a fresh one up for each customer. Counters that each do their
# own food say which under serves, by variant.
func plate(rule,o):
	var dishes=rule.get("dishes",{})
	if not dishes or rule.has("variant"):return rule
	rule=rule.duplicate()
	rule.variant=rule.get("serves",{}).get(o.f.get("variant",""),dishes.keys()).pick_random()
	rule.item=dishes[rule.variant]
	return rule

# Show the meal somebody actually chose, whichever one the clip was made with.
static func dish(doc,asset,variant):
	doc=doc.duplicate(true)
	for action in doc.actions.values():
		for prop in action.get("props",{}).get("guest",[]):
			if prop.asset==asset:prop.variant=variant
	return doc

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
	if not wants_staff(p,o,need):return false if rule.has("extra") else self_serve(p,o)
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
		if not rule.has("extra") and mode(o)=="optional":return self_serve(p,o)
		if p==g.player:g.note("No clear route to the customer side")
		return false
	rule=plate(rule,o)
	var t={"buyer":p,"counter":o,"rule":rule,"goal":goal,"phase":"Approaching",
		"left":8. if local_only else 90.,"retry":0.,"server":null,"failed_servers":{}}
	p.order=t
	t.request_id=issue(rule.get("request",rule.item),p.identity.name,o.at,goal)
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
	p.job.menu=plate(rules[o.f.model],o)
	if p.job.menu.has("dishes"):p.job.doc=dish(p.job.doc,p.job.menu.prop,p.job.menu.variant)
	record(p,"Self-service · "+p.job.menu.item)
	return true

func record(p,text):
	if p.mind:
		p.mind.why=text
		g.behaviour.log_event(p,text)
	if p==g.player:g.note(text)

func waiting(t):
	return t.phase=="Waiting" and is_same(tickets.get(t.counter.f.id),t)

func can_serve(p,t):
	return waiting(t) and p!=t.buyer and not t.failed_servers.has(p) and working(p,t.rule) and g.shifts.strength(g,p,t.counter)>0

func serve(p,t):
	if not can_serve(p,t) or not g.available_for_activity(p):return false
	var shift=p.mind.shift
	if p.mind.has("flow") and shift.job.tasks.get(shift.task,{}).get("interrupt")=="task":return false
	var choices=tasks(p,t.rule)
	var task=g.shifts.Jobs.choose(shift.job,"Reactive",choices,t.rule.request)
	if not task:return false
	t.task=task
	t.server=p
	t.flow=g.behaviour.paths.Chain.new()
	t.flow.start(g.behaviour.paths.library,choices[task])
	if not start_step(t):
		t.server=null
		return false
	if g.maintenance.rounds.has(p):g.maintenance.cancel(p)
	p.mind.erase("flow")
	record(t.buyer,"Being served by "+p.identity.name)
	return true

func start_step(t):
	var p=t.server
	var f=t.flow
	while f.at:
		var n=f.step(p.mind.traits,g.weather,p.mind.needs,p.stock())
		if not n:continue
		if n.op=="Use" and launch(t,n):return true
		f.advance(false)
	return false

func launch(t,n):
	var p=t.server
	var chain=t.flow.doc
	if not n.get("models","") or not n.get("arg",""):return false
	var sites=[t.counter]
	if n.models.begins_with("$"):
		sites=[g.world.objects.get(t.flow.memory.get(n.models.substr(1),""))]
		if not sites[0]:return false
	elif t.counter.f.model not in n.models.split(","):
		sites=g.active_objects.filter(func(o):return o.f.model in n.models.split(",") and not busy(o))
		sites.sort_custom(func(a,b):return p.here.distance_squared_to(a.at)<p.here.distance_squared_to(b.at))
	var old=p.styles
	p.styles=g.shifts.Jobs.styles_for(p.mind.shift.job,t.task)+[chain.get("style","")]+old
	for o in sites:
		if not g.behaviour.paths.matches_condition(o,n):continue
		var actions=Array(n.arg.replace(" ","").split(",",false))
		var doc=g.graph_for(p,o)
		if not doc or not actions or not actions.all(func(k):return doc.actions.has(k)):continue
		if not g.interact(p,o,"",true,t):continue
		p.job.scripted=true
		p.job.sequence=actions
		t.flow.memory[n.get("remember","last")]=o.f.id
		t.flow.memory.last=o.f.id
		t.delivery=o==t.counter and p.job.sequence.back() in g.behaviour.data.services[t.rule.model][t.rule.need]
		if t.delivery and t.rule.need=="thirst":
			for i in t.buyer.mind.get("round",0):p.job.sequence.append(p.job.sequence.back())
		if (o!=t.counter or t.rule.has("dishes")) and t.rule.has("variant"):p.job.doc=dish(p.job.doc,t.rule.prop,t.rule.variant)
		p.styles=old
		t.left=120.
		t.phase=n.title
		progress(t.request_id,n.title,p)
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

# A walk to a routine fixture can yield to a request before the action starts.
# Never interrupt a performance, another order or a finish-the-task chain.
func approaching_chore(p):
	var s=p.job
	if not s or not s.automatic or s.phase!="approach" or s.ticket or s.purchase or s.actors.size()!=1:return false
	if p.order or p.action or p.swim.phase or not p.mind.has("flow"):return false
	var shift=p.mind.shift
	if p.mind.flow.doc.id!=shift.task:return false
	var task=shift.job.tasks.get(shift.task,{})
	return task.get("lane") in ["Routine","Idle"] and task.get("interrupt")!="task"

func dispatch(t):
	var staff=[]
	var approaching=[]
	for a in g.people:
		if a==t.buyer or a==g.player or not working(a,t.rule) or not g.shifts.strength(g,a,t.counter):continue
		if a.mind and (a.mind.meal or a.mind.drink or a.mind.visit or a.before_swim):continue
		if g.available_for_activity(a):staff.append(a)
		elif approaching_chore(a) and can_serve(a,t):approaching.append(a)
	var nearest=func(a,b):return a.here.distance_to(t.counter.at)<b.here.distance_to(t.counter.at)
	staff.sort_custom(nearest)
	for a in staff:
		if serve(a,t):return
	if approaching:
		approaching.sort_custom(nearest)
		var worker=approaching.front()
		worker.job.finish()
		if serve(worker,t):return
	t.retry=1.

func release(t,done=false):
	progress(t.request_id,"Delivered" if done else "Cancelled",t.server,true)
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
		if t.has("request_id"):progress(t.request_id,"Cancelled",null,true)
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
	if timeout and not t.rule.has("extra") and mode(t.counter)=="optional" and self_serve(p,t.counter):return
	if p.mind:
		p.mind.avoid[t.counter.f.id]=g.behaviour.elapsed+45.
		if timeout:
			p.mind.service_mood=-3
			g.feelings.moment(p,"negative","waited too long at the "+t.counter.f.name,"",{"topic":"wait","place":t.counter.f.name.to_lower()})
			p.mind.service_until=g.behaviour.elapsed+90.
			for other in g.behaviour.services[t.rule.need]:
				if other.f.model==t.counter.f.model:p.mind.avoid[other.f.id]=g.behaviour.elapsed+45.
	record(p,"Waited too long · trying elsewhere" if timeout else "Order cancelled")

# Whoever this is has gone. Nothing here may go on waiting for them.
func forget(p):
	if incoming.has(p):cancel(incoming[p])
	incoming.erase(p)
	for t in tickets.values():
		if is_same(t.server,p):interrupted(t)
		if is_same(t.buyer,p):release(t)
	p.order={}

func interrupted(t):
	if not is_same(tickets.get(t.counter.f.id),t):return
	clear_carry(t)
	t.failed_servers[t.server]=true
	t.server=null
	t.phase="Waiting"
	progress(t.request_id,"Waiting")
	t.left=minf(t.left,10.)
	t.retry=1.
	revision+=1
	g.changed()

func complete(s):
	var t=s.ticket
	var buyer=s.leader
	var rule=t.rule if t else s.menu if s.menu else rules[s.obj.f.model]
	if t:
		if not is_same(tickets.get(t.counter.f.id),t):return
		if not t.delivery:
			if s.plates:
				# Somebody has already cooked this one.
				t.plate=s.plates[0]
				s.plates=[]
				g.kitchen.lose(g.kitchen.shelves[s.obj.f.id],t.plate)
				g.kitchen.count.bar+=1
				t.rule=t.rule.duplicate()
				t.rule.variant=t.plate.variant
				rule=t.rule
			if s.obj!=t.counter and (rule.prop in s.beat.get("gives",[]) or t.has("plate")) and not t.get("carry"):
				s.leader.receive(rule.prop,rule.get("variant",""))
				t.carry=s.leader.held
			t.flow.advance(true)
			s.ticket={}
			s.finish()
			if not start_step(t):cancel(t,true)
			return
		buyer=t.buyer
		t.flow.advance(true)
		if t.flow.at and s.leader!=g.player:
			s.leader.mind.shift.task=t.task
			s.leader.mind.flow=t.flow
		release(t,true)
		record(s.leader,"Served "+buyer.identity.name)
		var title=g.behaviour.paths.library.get(t.get("task",""),{}).get("name","Serve "+rule.item)
		g.shifts.record(g,s.leader,"Reactive",title)
		if buyer!=s.leader:g.usage.served(buyer,t.counter)
		if buyer.mind:
			buyer.mind.service_mood=3
			g.reviews.served(buyer,s.leader)
			buyer.mind.service_until=g.behaviour.elapsed+90.
	# Whatever was dished up, or whatever is in the pans.
	var plate=t.plate if t and t.has("plate") else s.plates[0] if s.plates else {}
	s.plates=[]
	if not plate and rule.prop=="plated_meal" and not rule.has("variant"):plate=g.kitchen.helping(s.obj)
	if plate:
		rule=rule.duplicate()
		rule.variant=plate.variant
		g.kitchen.dished(buyer,plate)
	buyer.receive(rule.prop,rule.get("variant",""))
	g.romance.together.supper.double(buyer,rule.prop,rule.dishes.keys().pick_random() if rule.has("dishes") else rule.get("variant",""))
	if buyer.mind:
		if rule.need=="thirst":buyer.mind.drink=rule.prop
		else:
			buyer.mind.meal=rule.prop
			if rule.has("extra") or rule.has("dishes"):buyer.mind.bar_meal=true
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
				if g.player and can_serve(g.player,t):g.note(p.identity.name+" wants "+t.rule.item+" · E to serve")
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

# Travellers own a destination, never an interaction slot. Stop short of the
# serving pose so even personal-space checks leave it available to others.
const FINAL_STEPS=5
const LOCAL_STEPS=30
var incoming={}
var arrival=0

func route_to(p,o,need=""):
	if rules.has(o.f.model) and wants_staff(p,o,need):
		for z in [.88,1.36,1.7]:
			var q=o.node.transform*Vector3(0,0,z*rules[o.f.model].side)
			var path=g.world.routes.route(p.here,Vector2(q.x,q.z),.32,p.staff_avoidance())
			if path:return path
		if mode(o)=="staffed":return []
	var doc=g.graph_for(p,o)
	if not doc:return []
	var a=g.Session.anchor(o,doc,doc.slots.keys()[0],doc.roles[0]).origin
	return g.world.routes.route(p.here,Vector2(a.x,a.z),.85,p.staff_avoidance())

# Estimate workload in simulation seconds. Several counters may share one
# worker. A traveller contributes less than a customer already in line.
func self_seconds(p,o,steps):
	var doc=g.graph_for(p,o)
	var seconds=0.
	for step in steps:
		if not doc or not doc.actions.has(step):return 3.
		var beat=g.Graph.beat(doc,"actions",step,o.f.variant)
		seconds+=float(beat.frames)/beat.get("fps",24)
	return maxf(1.,seconds)

func service_delay(p,o,need,workers,occupied,steps=[]):
	var staffed=not workers.is_empty()
	var seconds=menu(o,need).get("service_seconds",4.) if staffed else self_seconds(p,o,steps)
	var local=seconds*.6 if occupied else 0.
	var shared=0.
	for list in [tickets,incoming]:
		for t in list.values():
			if t.buyer==p:continue
			var weight=1. if t.get("turn",0) or t.has("server") else .45
			if t.counter.f.id==o.f.id and not t.has("server"):local+=seconds*weight
			if not staffed or not t.rule.has("request"):continue
			if t.get("server"):
				if t.server not in workers:continue
				weight=.65
			elif not workers.any(func(a):return g.shifts.strength(g,a,t.counter)>0 and provider(a,t.rule)):continue
			shared+=weight*t.rule.get("service_seconds",4.)
	return seconds+maxf(local,shared/maxi(1,workers.size()))

# Scores use walking metres. Refine only contenders whose straight-line
# estimate can still beat the best reachable route. Reuse the winning path.
func best_route(p,targets,need):
	var best={}
	var score=INF
	for item in targets:
		if item.distance>=score:break
		var path=route_to(p,item.o,need)
		if not path:
			p.mind.avoid[item.o.f.id]=g.behaviour.elapsed+18.
			continue
		var length=0.
		for i in range(1,path.size()):length+=path[i-1].distance_to(path[i])
		var cost=item.distance+maxf(0.,length-p.here.distance_to(customer_site(item.o)))
		if cost<score:
			score=cost
			best={"o":item.o,"path":path,"cost":cost}
	return best

func approach(p,o,need="",path=null):
	if not g.available_for_activity(p):return false
	if path==null:path=route_to(p,o,need)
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
		var path=route_to(p,o,need)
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
		var path=route_to(p,o,t.need)
		if path and path.size()<=FINAL_STEPS+4:
			p.order={}
			var accepted=false
			if rules.has(o.f.model):
				accepted=start_counter(p,o,true,t.need)
			else:
				# Only looking, but hungry, and there is a hot dinner in front of them.
				if not t.need and p.mind and p.mind.needs.has("hunger") and g.kitchen.serves(o):t.need="hunger"
				var steps=g.behaviour.sequence_for(p,o,t.need) if t.need else []
				if steps and g.shop.sells(o):accepted=g.shop.help(p,o,t.need)
				elif (not t.need or steps) and g.interact(p,o,"",true):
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
		if t.has("appointment"):
			appointments.tick(t,dt)
			continue
		if t.left<=0 or p.floor_id!=g.map_id or p.orders!="Explore" or p==g.player or p.job or p.action or p.swim.phase:
			cancel(t)
		elif not p.moving() and t.retry<=0:arrive(t)


# Session ledger shared by counter service and point-to-point deliveries.
# Keep scalar snapshots only so history cannot keep departed actors alive.
var serial=0
var ledger={}
func issue(kind,who,from,to,count=1):
	serial+=1
	ledger[serial]={"id":serial,"kind":kind,"requester":who,"pickup":from,"destination":to,"count":count,"worker":"","created":g.behaviour.elapsed,"state":"Waiting","closed":-1.}
	revision+=1
	return serial

func progress(id,state,worker=null,closed=false):
	if not ledger.has(id):return
	var entry=ledger[id]
	entry.state=state
	if worker:entry.worker=worker.identity.name
	if closed:
		entry.closed=g.behaviour.elapsed
		if ledger.size()>128:
			for key in ledger:
				if ledger[key].closed>=0:
					ledger.erase(key)
					break
	revision+=1
