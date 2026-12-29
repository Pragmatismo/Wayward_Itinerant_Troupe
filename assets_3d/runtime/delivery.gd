extends RefCounted
const Auto=preload("res://runtime/taxi_model.gd")
const Plan=preload("res://plan.gd")
const Roads=preload("res://runtime/events/roads.gd")
var g
var car
var route
var stop
var next
var parked=false
var rolling=0.   # how fast it is going
var held=0.      # how long somebody has been standing in front of it
var ticket=0
var worker
var guests=[]
var party={}
var cart
var lift={}
var phase=""
var left=0.
var timeout=0.
var home
var cases=[]
var waiting=false

# Parties with nobody to carry their bags. They find the lift by themselves.
var own={}
var strollers=[]

func has_stop(game):
	g=game
	# Leave the directions alone while a taxi is following them.
	if not is_instance_valid(car):
		route=Plan.taxi_points(g.world.plan)
		stop=int(g.world.plan.get("taxi",{}).get("stop",-1)) if route else -1
	return stop>0 and stop<route.size()-1

# The same route with the open road at both ends, for anything that uses the taxi stop.
func long_way()->Dictionary:
	var before:=Roads.approach(g.world.plan,route[0],Roads.FAR.car)
	var after:=Roads.departure(g.world.plan,route[-1],Roads.FAR.car)
	var length:=func(points):
		var far:=0.
		for i in range(1,points.size()):far+=points[i].distance_to(points[i-1])
		return far
	return {"path":before+route+after,"stop":stop+before.size(),"enter":length.call(before+PackedVector2Array([route[0]])),"leave":length.call(PackedVector2Array([route[-1]])+after)}

# How far down the road the taxi starts. Points before this one and after `last` are outside.
var first=0
var last=0
func hit_the_road():
	var run:=long_way()
	first=run.stop-stop
	last=first+route.size()-1
	route=run.path
	stop=run.stop
	car=Auto.build(g.world)
	car.position=g.world.ground(route[0])
	next=1
	parked=false
	rolling=6.
	held=0.

func staffed(game):
	g=game
	return g.local_cast().any(func(p):return p.mind and task(p))

func drop(game,booked):
	g=game
	if is_instance_valid(car) or not has_stop(g) or g.trips.at_stop():return false
	own={"party":booked,"left":4.5,"out":false}
	hit_the_road()
	return true

func self_service(dt):
	if own and parked:
		own.left-=dt
		if own.left<2. and not own.out:
			own.out=true
			var saved=g.chosen
			var walkers=[]
			g.register.arrive(own.party)
			for i in own.party.members.size():
				var at=doorstep(i,g.world.portals.get(g.config.get("lift",""),g.world.routes.safe(route[stop])))
				var guest=g.behaviour.spawn("","","",Vector2(at.x,at.z),own.party.members[i])
				if guest:
					guest.direct("Delivery")
					guest.mind.why="Carrying their own bags"
					walkers.append(guest)
			g.chosen=saved
			g.register.settle(own.party)
			strollers.append({"guests":walkers,"since":0.})
		if own.left<=0.:
			parked=false
			own={}
	var lift_at=g.world.portals.get(g.config.get("lift","")) if strollers else null
	for walk in strollers:
		walk.since+=dt
		for p in walk.guests.duplicate():
			if not is_instance_valid(p) or p==g.player or p.orders!="Delivery" or p.asleep:walk.guests.erase(p)
			elif lift_at==null:
				p.direct("Explore")
				walk.guests.erase(p)
			elif p.here.distance_to(lift_at)<2.2 or walk.since>200.:
				walk.guests.erase(p)
				g.register.upstairs(p)
			elif not p.moving():p.go(lift_at,.8)
	strollers=strollers.filter(func(walk):return walk.guests)

# Everybody out of sight before the floor changes.
func leave_floor():
	cancel()
	if own:
		g.register.settle(own.party)
		own={}
		if is_instance_valid(car):car.queue_free()
		car=null
	for walk in strollers:
		for p in walk.guests:
			if is_instance_valid(p) and p!=g.player:g.register.upstairs(p)
	strollers=[]

func dispatch(game,booked={}):
	g=game
	if ticket or is_instance_valid(car) or g.trips.at_stop():
		if not booked:g.note("An arrival is already in progress")
		return false
	route=Plan.taxi_points(g.world.plan)
	stop=int(g.world.plan.get("taxi",{}).get("stop",-1)) if route else -1
	if stop<=0 or stop>=route.size()-1:
		if not booked:g.note("Draw a taxi route and stop in Portals first")
		return false
	var dest=find_worker()
	if not dest:
		if not booked:g.note("Need an on-duty luggage handler with a reachable lift in their team zone")
		return false
	party=booked if booked else g.register.book(g.behaviour.sources.get(g.behaviour.default_group(),{}),randi_range(1,4))
	ticket=g.orders.issue("luggage","Taxi party",route[stop],dest.at,party.members.size())
	hit_the_road()
	waiting=true
	set_phase("Taxi approaching")
	assign_porter()
	g.note("Taxi called · %d guests"%g.orders.ledger[ticket].count)
	return true

func task(p):
	return g.maintenance.Idle.request(g,p,"luggage","escort")

func find_worker(free=false):
	var best={}
	var cost=INF
	for p in g.local_cast():
		var id=task(p)
		if not id:continue
		if free:
			if p.job or p.order or p.action or p.mind.visit:continue
			if p.mind.has("flow") and g.maintenance.rounds.get(p,{}).get("phase","") not in ["idle","break","seated"]:continue
		var pickup=g.world.routes.safe(route[stop])
		if not g.world.routes.route(p.here,pickup,1.):continue
		for door in g.world.doors:
			if not door.get("sliding",false):continue
			var pos=door.frame.global_position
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
	var pace:=clampf(delta.length()*2.,1.6,6.)
	if next<=first:
		# Slows down for the gate, wherever it is up to.
		var left_:float=delta.length()
		for i in range(next,first):left_+=route[i].distance_to(route[i+1])
		pace=minf(11.,sqrt(36.+6.*maxf(0.,left_-6.)))
	elif next>last:pace=minf(11.,6.+car.position.distance_to(g.world.ground(route[last]))*.25)
	# Brakes for people, though not for ever.
	if g.commute.blocked({"node":car,"top":6.,"at":0.}):
		held+=dt
		if held<9.:pace=0.
	else:held=0.
	rolling=move_toward(rolling,pace,dt*(12. if pace<rolling else 4.))
	car.position=car.position.move_toward(goal,dt*rolling)
	if car.position.distance_to(goal)>.01:return
	if next==stop:
		parked=true
		arrival_time=g.clock_text()
		if own:
			next+=1
			return
		if not worker:set_phase("Waiting at taxi")
		else:
			# A short last segment or bend can leave the actual boot off
			# the predicted approach line. Adjust only once, when parked.
			var rear=car.position-car.basis.z*3.5
			var at=g.world.routes.safe(Vector2(rear.x,rear.z))
			if worker.path.is_empty() or worker.path[-1].distance_to(at)>.75:
				worker.go(at,1.)
			set_phase("Meet taxi")
		for i in g.orders.ledger[ticket].count:
			var bag=g.mess.mesh(car,"suitcase",Vector3((i-1.5)*.36,.68,-1.94))
			bag.scale=Vector3.ONE*.68
			cases.append(bag)
	next+=1
	if next==route.size():
		car.queue_free()
		car=null

func assign_porter():
	left=.25
	var job=find_worker(true)
	if job:take(job)

func take(job):
	worker=job.actor
	g.maintenance.cancel(worker)
	home=idle_site(g,worker)
	lift=job.door
	worker.mind.shift.task=job.task
	g.orders.ledger[ticket].destination=job.at
	worker.direct("Delivery")
	cart=g.mess.mesh(worker,"bellhop_trolley",Vector3(0,0,.88))
	cart.rotation.y=PI/2
	push()
	var at=wayside()
	if parked:
		var rear=car.position-car.basis.z*3.5
		at=g.world.routes.safe(Vector2(rear.x,rear.z))
	if not worker.go(at,1.):return cancel()
	waiting=false
	set_phase("Meet taxi")

# Beside the stop and off the road, on the side they are coming from.
func wayside()->Vector2:
	var heading:Vector2=route[stop-1].direction_to(route[stop])
	var best=null
	var least:=INF
	for side in [1.,-1.]:
		for out in [2.3,2.8,3.3]:
			for back in [2.6,1.4,0.,-1.4]:
				var q:Vector2=route[stop]+heading.orthogonal()*side*out-heading*back
				if q.distance_to(route[stop])>4.6 or g.world.routes.nearest(q,.18)==g.world.routes.INVALID:continue
				var clear:=INF
				for i in range(1,route.size()):clear=minf(clear,q.distance_to(Geometry2D.get_closest_point_to_segment(q,route[i-1],route[i])))
				if clear<1.9:continue
				var cost:float=worker.here.distance_to(q)+out+absf(back-1.4)*.3
				if cost<least and g.world.routes.route(worker.here,q,.4):
					least=cost
					best=q
	return best if best!=null else g.world.routes.safe(route[stop]-heading*3.5)

# Out on the side they are heading for, so that nobody walks through the back seat.
func doorstep(i:int,goal:Vector2)->Vector3:
	var toward:=signf(car.basis.x.dot(Vector3(goal.x,0,goal.y)-car.position))
	for side in [toward if toward else 1.,-toward if toward else -1.]:
		var at:Vector3=car.position+car.basis.x*side*(1.75+.55*(i%2))+car.basis.z*(1.1-floori(i/2.)*1.3-(i%2)*.5)
		if g.world.routes.nearest(Vector2(at.x,at.z),.3)!=g.world.routes.INVALID:return at
	return car.position+car.basis.x*1.75

# Nobody has come. They get their own bags out, and the taxi has other fares to see to.
func give_up():
	g.orders.progress(ticket,"Carried their own bags",null,true)
	for bag in cases:if is_instance_valid(bag):bag.queue_free()
	cases.clear()
	own={"party":party,"left":4.5,"out":false}
	party={}
	ticket=0
	waiting=false
	phase=""

func push():
	worker.work_clip=g.clip(worker.styles,"prop","carry_cleaning_cart").duplicate()
	worker.work_clip.erase("props")

func unload():
	var saved=g.chosen
	for i in cases.size():
		var at=doorstep(i,lift.at if lift.has("at") else g.orders.ledger[ticket].destination)
		var guest=g.behaviour.spawn("","","",Vector2(at.x,at.z),party.members[i] if i<party.members.size() else null)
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
	if party:
		# Once they have seen the hotel they stay, even if the porter never comes.
		if guests:g.register.settle(party)
		else:g.register.cancel(party)
	for p in guests:
		if not is_instance_valid(p):continue
		g.register.upstairs(p)
	guests.clear()
	party={}

func cancel(done=false):
	if not ticket and not is_instance_valid(car):return
	release_desk()
	if ticket:g.orders.progress(ticket,"Delivered" if done else "Cancelled",worker,true)
	if is_instance_valid(worker):
		worker.show()
		worker.collision_layer=2
		worker.work_clip={}
		if worker.orders=="Delivery":worker.direct("Explore")
	if lift and is_instance_valid(lift.frame):g.world.toggle(lift,false)
	if is_instance_valid(cart):cart.queue_free()
	if is_instance_valid(car) and not done and not own:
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
	if own or strollers:self_service(dt)
	if not ticket:return
	left-=dt
	timeout-=dt
	if check_ticket and timeout<60.:
		g.note("Desk unreachable · continuing to lift")
		return to_lift()
	if timeout<0:
		g.note("Arrival timed out · check paths to the taxi and elevator")
		return cancel()
	if waiting and left<=0:assign_porter()
	if waiting and parked and not worker and timeout<200.:return give_up()
	if not worker:return
	if worker==g.player or worker.orders!="Delivery" or not worker.mind.has("shift"):return cancel()
	var dest=g.orders.ledger[ticket].destination
	match phase:
		"Meet taxi":
			if parked and car.get_node("Boot").rotation.x>1.1 and not worker.moving():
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
				set_phase("Find reception")
				if not reception_stop():to_lift()
		"Find reception":
			if left<=0 and not reception_stop():to_lift()
		"Escort to reception","Approach desk","Check in":
			check_in()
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

# One party speaks through one representative. Only the temporary party
# belongs to the delivery. The register retains no actors or reservations.
var arrivals=[]
var arrival_time=""
var clerk
var counter
var lobby
var check_ticket=0
var dialogue_step=0
var desks=[]

# Match chairs before seating as well as when routing an actual arrival.
func desk_for(chair,forward,check_route=false):
	var facing=Vector2(forward.x,forward.z).normalized()
	var best={}
	var nearest=INF
	for o in desks:
		var normal=Vector2(o.node.basis.z.x,o.node.basis.z.z).normalized()
		if normal.dot(facing)<0:normal=-normal
		if normal.dot(facing)<.5:continue
		var distance=(o.at-chair).dot(normal)
		if distance<.4 or distance>2.1:continue
		var side=normal.orthogonal()
		var offset=(chair-o.at).dot(side)
		if absf(offset)>2. or chair.distance_to(o.at)>=nearest:continue
		var at=o.at+side*clampf(offset,-1.4,1.4)+normal*1.12
		var queue=at+normal*1.85
		if not check_route:return {"lobby":queue,"counter":at}
		var path=g.world.routes.route(worker.here,queue,.75)
		if not path or not g.world.routes.route(path[-1],at,.52):continue
		if not g.world.routes.route(path[-1],g.orders.ledger[ticket].destination,.5):continue
		best={"lobby":queue,"counter":at}
		nearest=chair.distance_to(o.at)
	return best

func reception_stop():
	if not guests:return false
	var staffed=false
	var approaching=false
	for p in g.local_cast():
		if not g.maintenance.Idle.request(g,p,"check_in","check_in"):continue
		staffed=true
		if not p.job or not p.job.staff_idle or not p.job.staff_idle.reception:continue
		if not p.job.exits:
			approaching=true
			continue
		var desk=desk_for(p.job.obj.at,p.basis.z,true)
		if not desk or not worker.go(desk.lobby,.75,true):continue
		clerk=p
		counter=desk.counter
		lobby=desk.lobby
		check_ticket=g.orders.issue("check_in",guests.front().identity.name,lobby,counter,guests.size())
		g.orders.progress(check_ticket,"Party approaching",clerk)
		set_phase("Escort to reception")
		return true
	if approaching and timeout>225.:
		left=.5
		return true
	if staffed:g.note("No reachable staffed lobby desk · continuing to lift")
	return false

func release_desk(room=0):
	if not check_ticket:return
	if guests:g.speech.hush(guests.front())
	g.speech.hush(clerk)
	if is_instance_valid(clerk) and clerk.job and clerk.job.staff_idle:
		clerk.job.staff_idle.serving=false
	g.orders.progress(check_ticket,"Room %d"%room if room else "Cancelled",clerk if is_instance_valid(clerk) else null,true)
	check_ticket=0
	clerk=null

func to_lift():
	release_desk()
	for guest in guests:
		guest.action={}
		guest.direct("Follow",worker)
	push()
	if not worker.go(g.orders.ledger[ticket].destination,.5):return cancel()
	set_phase("Escort party")

func check_in():
	var speaker=guests.front()
	if not is_instance_valid(clerk) or not clerk.job or not clerk.job.staff_idle or clerk.job.staff_idle.closing:
		return to_lift()
	var idle=clerk.job.staff_idle
	match phase:
		"Escort to reception":
			if worker.moving():return
			if worker.here.distance_to(lobby)>1.1:return to_lift()
			worker.work_clip={}
			if guests.any(func(p):return p.here.distance_to(lobby)>3.5):return
			speaker.direct("Delivery")
			if not speaker.go(counter,.52,true):return to_lift()
			idle.serving=true
			g.orders.progress(check_ticket,"At desk",clerk)
			set_phase("Approach desk")
		"Approach desk":
			if speaker.moving():return
			if speaker.here.distance_to(counter)>.85:return to_lift()
			speaker.rotation.y=PI/2-speaker.here.angle_to_point(clerk.job.obj.at)
			if clerk.job.key!="check_in":return
			var talk=g.Motion.empty()
			talk.frames=145
			talk.loop=false
			talk.tracks={"head":[[0,0,0,0],[28,8,3,0],[54,-3,-4,0],[81,5,3,2],[101,0,0,0],[118,9,0,0],[144,0,0,0]],
				"upper_arm_R":[[0,0,0,4],[26,-31,0,8],[62,-15,0,12],[89,-28,0,8],[117,0,0,4]],
				"forearm_R":[[0,0,0,0],[26,-52,-9,0],[56,-82,-12,0],[92,-44,0,0],[120,0,0,0]]}
			speaker.action=talk
			speaker.clock=0.
			speaker.mind.why="Checking in"
			set_phase("Check in")
			dialogue_step=0
			g.speech.say(speaker,"please",1.8,"keys")
		"Check in":
			if g.speech.lines.has(speaker) or g.speech.lines.has(clerk):return
			match dialogue_step:
				0:
					g.register.arrive(party)
					var room=party.keys[0]
					arrivals.append({"time":arrival_time,"room":room,"count":guests.size(),"party":party.id})
					g.shifts.record(g,clerk,"Reactive","Parties checked in")
					g.speech.say(clerk,"Certainly!",2.6,"","Room %d"%room)
					g.orders.progress(check_ticket,"Room %d"%room,clerk)
					dialogue_step=1
				1:
					g.speech.say(speaker,"Thank You!",1.8)
					dialogue_step=2
				2:
					release_desk(arrivals.back().room)
					to_lift()
