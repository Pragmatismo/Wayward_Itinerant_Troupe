extends RefCounted
## A service where the buyer and the worker share one object session.
## Use the ordinary arrivals queue until both places can be reserved.
var g

func configured(rule):
	for p in g.local_cast():
		if not p.mind.has("employment"):continue
		for cfg in p.mind.employment.job.tasks.values():
			if cfg.lane=="Reactive" and cfg.get("request")==rule.request:return true
	return false

func choices(p,o,rule):
	var matches={}
	if p==g.player or p.orders!="Explore" or not g.orders.has_shift(p) or p.floor_id!=g.map_id or not g.shifts.strength(g,p,o):return matches
	var tasks=g.orders.tasks(p,rule)
	for id in tasks:
		var chain=tasks[id]
		var node=chain.nodes[chain.start]
		if node.op!="Use" or o.f.model not in node.get("models","").split(","):continue
		if node.get("weights",{}).get(o.f.model,100)<=0 or not g.behaviour.paths.matches_condition(o,node):continue
		matches[id]=node
	return matches

func request(p,o,data,point,auto):
	var rule=data.service_request
	if not g.local_cast().any(func(a):return a!=p and not choices(a,o,rule).is_empty()):
		if not auto:g.note(rule.item+" service unavailable here")
		return false
	var target=g.Session.anchor(o,data,point,data.roles[0]).origin
	var path=g.world.routes.route(p.here,Vector2(target.x,target.z),.62,p.staff_avoidance())
	if not path:return false
	var t={"buyer":p,"counter":o,"point":point,"rule":rule,"appointment":true,"auto":auto,
		"phase":"Walking to","turn":0,"left":maxf(90.,path.size()*.45),"retry":0.}
	g.orders.incoming[p]=t
	p.order=t
	g.orders.walk(t,path)
	return true

func valid_sequence(graph,steps,variant):
	var at=graph.start
	for id in steps:
		if not graph.actions.has(id):return false
		var edge=g.Graph.beat(graph,"actions",id,variant)
		if edge.from!=at:return false
		at=edge.to
	return at==graph.start and graph.service_request.used_after in steps

func tick(t,dt):
	var p=t.buyer
	var o=t.counter
	if t.left<=0 or p.floor_id!=g.map_id or p.job or p.action or p.swim.phase or (p!=g.player and p.orders!="Explore"):
		g.orders.cancel(t)
		return
	if p.moving() or t.retry>0:return
	t.retry=.45
	if not t.turn:
		if p.here.distance_to(t.goal)>1.75:
			g.orders.cancel(t)
			return
		g.orders.arrival+=1
		t.turn=g.orders.arrival
		t.left=100.
		t.phase="Queued"
		t.since=g.behaviour.elapsed
		t.request_id=g.orders.issue(t.rule.request,p.identity.name,p.here,o.at)
		g.orders.record(p,"Waiting for "+t.rule.item)
		if g.avoidance and p.here.distance_to(t.goal)<.7:
			g.behaviour.facilities.resting_spot(p,p.here,t.goal)
			if p.moving():return
	if p.here.distance_to(t.goal)>4.:
		g.orders.cancel(t)
		return
	if g.orders.busy(o) or g.orders.incoming.values().any(func(a):return a.turn and a.turn<t.turn and a.counter.f.id==o.f.id):return
	var staff=g.local_cast().filter(func(a):return a!=p and not choices(a,o,t.rule).is_empty())
	if not staff:
		g.orders.cancel(t)
		return
	staff.sort_custom(func(a,b):return a.here.distance_squared_to(o.at)<b.here.distance_squared_to(o.at))
	var seated=null
	for worker in staff:
		if o.get("work_flags",{}).get("dirty",false) and g.shifts.reset_task(g,worker,o):
			if worker.job and worker.job.staff_idle:worker.job.staff_idle.closing=true
			return
		if worker.job and worker.job.staff_idle:
			if not seated:seated=worker
			continue
		if not g.available_for_activity(worker) or worker.mind.visit or worker.mind.meal or worker.mind.drink:continue
		var shift=worker.mind.shift
		if worker.mind.has("flow") and shift.job.tasks.get(shift.task,{}).get("interrupt")=="task":continue
		var options=choices(worker,o,t.rule)
		var id=g.shifts.Jobs.choose(shift.job,"Reactive",options,t.rule.request)
		if not id:continue
		var steps=Array(options[id].arg.replace(" ","").split(",",false))
		var graph=g.graph_for(p,o)
		if not valid_sequence(graph,steps,o.f.variant):continue
		var tr=g.Session.anchor(o,graph,t.point,t.rule.role)
		if not g.world.routes.route(worker.here,Vector2(tr.origin.x,tr.origin.z),.85):continue
		t.server=worker
		t.steps=steps
		t.title=options[id].title
		p.order={}
		if not g.interact(p,o,t.point,true,{},t):
			p.order=t
			continue
		g.orders.incoming.erase(p)
		g.maintenance.cancel(worker)
		worker.mind.erase("flow")
		shift.task=id
		g.orders.record(worker,t.title+" · "+p.identity.name)
		g.orders.record(p,t.title+" · "+worker.identity.name)
		g.orders.progress(t.request_id,t.title,worker)
		return
	if seated:seated.job.staff_idle.closing=true

func complete(s):
	var t=s.appointment
	var staff=t.server
	if t.get("used",false):
		if not s.obj.has("work_flags"):s.obj.work_flags={}
		s.obj.work_flags.dirty=true
		if staff.mind.has("shift"):
			staff.mind.shift.next=0.
			staff.cooldown=.1
	var done=t.get("completed",false)
	g.orders.progress(t.request_id,"Completed" if done else "Cancelled",staff,true)
	if done:g.shifts.record(g,staff,"Reactive",t.title)
