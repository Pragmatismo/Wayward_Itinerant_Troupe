extends RefCounted
const Auto=preload("res://runtime/taxi_model.gd")
const Plan=preload("res://plan.gd")
var g
var car
var route
var stop
var next
var parked=false
var ticket=0
var worker
var guests=[]
var cart
var lift={}
var phase=""
var left=0.
var timeout=0.
var home
var cases=[]
var waiting=false

func dispatch(game):
	g=game
	if ticket or is_instance_valid(car):return g.note("An arrival is already in progress")
	route=Plan.taxi_points(g.world.plan)
	stop=int(g.world.plan.get("taxi",{}).get("stop",-1)) if route else -1
	if stop<=0 or stop>=route.size()-1:return g.note("Draw a taxi route and stop in Portals first")
	var dest=find_worker()
	if not dest:return g.note("Need an on-duty luggage handler with a reachable lift in their team zone")
	ticket=g.orders.issue("luggage","Taxi party",route[stop],dest.at,randi_range(1,4))
	car=Auto.build(g.world)
	car.position=g.world.ground(route[0])
	next=1
	parked=false
	waiting=false
	set_phase("Taxi approaching")
	g.note("Taxi called · %d guests"%g.orders.ledger[ticket].count)

func task(p):
	if not p.mind.has("shift") or p==g.player or p.orders!="Explore":return ""
	for id in p.mind.shift.job.tasks:
		var cfg=p.mind.shift.job.tasks[id]
		if cfg.lane!="Reactive" or not cfg.enabled or not cfg.weight or cfg.get("request")!="luggage":continue
		var chain=g.behaviour.paths.library.get(id)
		if chain and chain.nodes[chain.start].get("arg")=="escort":return id
	return ""

func find_worker(free=false):
	var best={}
	var cost=INF
	for p in g.local_cast():
		var id=task(p)
		if not id or (free and (p.job or p.order or p.action or p.mind.visit or p.mind.has("flow"))):continue
		var pickup=g.world.routes.safe(route[stop])
		if not g.world.routes.route(p.here,pickup,1.):continue
		for door in g.world.doors:
			if not door.get("sliding",false):continue
			var pos=door.frame.position
			var at=Vector2(pos.x,pos.z)
			var normal=Vector2(door.frame.basis.z.x,door.frame.basis.z.z)
			for q in [at,at+normal*.65,at-normal*.65]:
				if not g.maintenance.inside(p,q):continue
				var score=p.here.distance_to(pickup)+pickup.distance_to(q)
				if score>=cost or not g.world.routes.route(pickup,q,.45):continue
				best={"actor":p,"door":door,"at":q,"task":id}
				cost=score
	return best

func set_phase(text,seconds=0.):
	phase=text
	left=seconds
	timeout=240.
	g.orders.progress(ticket,text,worker)
	if worker:
		worker.mind.why=text
		g.behaviour.log_event(worker,text)

func drive(dt):
	if not is_instance_valid(car):return
	var lid=car.get_node("Boot")
	lid.rotation.x=move_toward(lid.rotation.x,1.35 if parked else 0.,dt*2.)
	if parked or lid.rotation.x>.1:return
	var goal=g.world.ground(route[next])
	var delta=goal-car.position
	if delta.length()>.001:
		var angle=atan2(delta.x,delta.z)
		car.rotation.y=angle if next==1 else lerp_angle(car.rotation.y,angle,minf(1.,dt*7.))
	car.position=car.position.move_toward(goal,dt*clampf(delta.length()*2.,1.6,6.))
	if car.position.distance_to(goal)>.01:return
	if next==stop:
		parked=true
		waiting=true
		set_phase("Waiting at taxi")
		for i in g.orders.ledger[ticket].count:
			var bag=g.mess.mesh(car,"suitcase",Vector3((i-1.5)*.36,.68,-1.94))
			bag.scale=Vector3.ONE*.68
			cases.append(bag)
	next+=1
	if next==route.size():
		car.queue_free()
		car=null

func take(job):
	worker=job.actor
	home=idle_site(g,worker)
	lift=job.door
	worker.mind.shift.task=job.task
	g.orders.ledger[ticket].destination=job.at
	worker.direct("Delivery")
	cart=g.mess.mesh(worker,"bellhop_trolley",Vector3(0,0,.88))
	cart.rotation.y=PI/2
	push()
	var rear=car.position-car.basis.z*3.5
	var at=g.world.routes.safe(Vector2(rear.x,rear.z))
	if not worker.go(at,1.):return cancel()
	waiting=false
	set_phase("Meet taxi")

func push():
	worker.work_clip=g.clip(worker.styles,"prop","carry_cleaning_cart").duplicate()
	worker.work_clip.erase("props")

func unload():
	var saved=g.chosen
	for i in cases.size():
		var at=car.position+car.basis.x*(1.6 if i%2 else -1.6)+car.basis.z*(i*.6-1.)
		var guest=g.behaviour.spawn("","","",Vector2(at.x,at.z))
		if not guest:continue
		guest.direct("Follow",worker)
		guests.append(guest)
	g.chosen=saved
	worker.work_clip={}
	worker.action=g.clip(worker.styles,"prop","clear_surface").duplicate()
	worker.action.erase("props")
	worker.clock=0.
	set_phase("Unload luggage",3.)

func finish_party():
	for p in guests:
		if not is_instance_valid(p):continue
		if g.chosen==p:g.chosen=null
		if g.watching==p:g.watching=null
		g.outfits.pending.erase(p)
		g.people.erase(p)
		g.ui.roster_labels.erase(p)
		if g.ui.inspecting==p:g.ui.inspecting=null
		p.floor_id=""
		p.hide()
		p.queue_free()
	guests.clear()
	g.spacing.refresh=0.
	g.changed()

func cancel(done=false):
	if not ticket and not is_instance_valid(car):return
	if ticket:g.orders.progress(ticket,"Delivered" if done else "Cancelled",worker,true)
	if is_instance_valid(worker):
		worker.show()
		worker.collision_layer=2
		worker.work_clip={}
		if worker.orders=="Delivery":worker.direct("Explore")
	if lift and is_instance_valid(lift.frame):g.world.toggle(lift,false)
	if is_instance_valid(cart):cart.queue_free()
	if is_instance_valid(car) and not done:
		car.queue_free()
		car=null
	finish_party()
	cases.clear()
	lift={}
	worker=null
	ticket=0
	waiting=false
	phase=""

func tick(dt):
	drive(dt)
	if not ticket:return
	left-=dt
	timeout-=dt
	if timeout<0:
		g.note("Arrival timed out · check paths to the taxi and elevator")
		return cancel()
	if waiting and left<=0:
		left=1.
		var job=find_worker(true)
		if job:take(job)
	if not worker:return
	if worker==g.player or worker.orders!="Delivery" or not worker.mind.has("shift"):return cancel()
	var dest=g.orders.ledger[ticket].destination
	match phase:
		"Meet taxi":
			if not worker.moving():
				if worker.here.distance_to(route[stop])>5.:return cancel()
				worker.rotation.y=worker.here.angle_to_point(route[stop])*-1.+PI/2
				unload()
		"Unload luggage":
			for i in cases.size():
				if left<2.5-i*.55 and cases[i].get_parent()==car:
					cases[i].reparent(cart,false)
					cases[i].position=Vector3((i%2-.5)*.36,.24,(floori(i/2.)-.5)*.25)
			if left<=0:
				parked=false
				push()
				if not worker.go(dest,.5):return cancel()
				set_phase("Escort party")
		"Escort party":
			if worker.here.distance_to(dest)<2.5:g.world.toggle(lift,true)
			if not worker.moving():
				if worker.here.distance_to(dest)>1.2:return cancel()
				for p in guests:
					p.direct("Delivery")
					p.go(dest,.6)
				set_phase("Board lift",1.)
		"Board lift":
			for p in guests:
				if p.here.distance_to(dest)>2.2:
					if not p.moving() and left<=0:p.go(dest,.8);left=1.
					return
			if left>0:return
			finish_party()
			worker.hide()
			worker.collision_layer=0
			g.world.toggle(lift,false)
			set_phase("Upstairs",5.)
		"Upstairs":
			if left>0:return
			for bag in cases:bag.queue_free()
			cases.clear()
			g.world.toggle(lift,true)
			worker.show()
			worker.collision_layer=2
			worker.go(home,.8)
			set_phase("Return to lobby")
		"Return to lobby":
			if lift.open and worker.here.distance_to(dest)>2.:g.world.toggle(lift,false)
			if not worker.moving():
				if worker.here.distance_to(home)>1.6 and left<=0.:
					left=2.
					worker.go(home,.8)
					return
				if worker.here.distance_to(home)>1.6:return
				g.shifts.record(g,worker,"Reactive","Luggage delivered")
				cancel(true)

static func idle_site(game,p):
	var s=p.mind.shift
	if s.get("idle_site")!=null:return s.idle_site
	var doc=game.world.plan
	var cells=doc.get("overlays",{}).get("Staff",{}).get("floor_tiles",{})
	var best=s.home
	var score=-INF
	for key in cells:
		var q=Vector2(Plan.cell_at(key))+Vector2(.5,.5)
		var level=Plan.level(doc,s.area,q) if s.area else 1
		if not level or not Plan.level(doc,"Staff",q):continue
		var weight=level*25.-q.distance_to(s.home)+randf()*5.
		if weight>score and game.world.routes.nearest(q,.18)!=game.world.routes.INVALID:
			best=q
			score=weight
	s.idle_site=best if game.world.routes.route(p.here,best,.5) else s.home
	return s.idle_site
