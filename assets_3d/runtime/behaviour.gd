extends RefCounted
## Sunward supplies the role tree, schedules and activity effects. The sandbox
## keeps one short queue per actor. Only the current step reserves a fixture.
const Appearance=preload("res://appearance.gd")
const Districts=preload("res://runtime/districts.gd")
const NEEDS=["hunger","thirst","toilet"]
var g
var data={}
var zones={}
var services={}
var tiles=[]
var elapsed=0.
var queue=[]

func setup(game):
	g=game
	if not g.config.has("behaviour"):return
	data=JSON.parse_string(FileAccess.get_file_as_string("res://"+g.config.behaviour))
	g.outfits.reload_looks(g.base)

func profile(role,id=""):
	var result={}
	var prefix=""
	for part in role.split("/"):
		prefix+=("/" if prefix else "")+part
		result.merge(data.roles.get(prefix,{}),true)
	result.merge(data.people.get(id,{}),true)
	result.role=role
	result.groups=[role]+result.get("groups",[])
	if id:result.groups.append("@"+id)
	return result

func zone(spec):
	var key=JSON.stringify(spec.groups)
	if not zones.has(key):
		var district=Districts.new()
		district.build(g.world,spec.groups,spec)
		for o in g.active_objects:
			if district.allows(o.at) and district.likes(o.at):district.local_items.append(o.f.id)
		zones[key]=district
	return zones[key]

func floor_changed():
	zones.clear()
	queue.clear()
	if not data:return
	tiles=g.world.plan.floor_tiles.keys()
	services={"hunger":[],"thirst":[],"toilet":[],"eat":[]}
	for o in g.world.objects.values():
		var model=o.f.get("model","")
		for need in data.services.get(model,{}):services[need].append(o)
		if model=="restaurant_chair":services.eat.append(o)
	for p in g.people:
		if p.mind:
			cancel(p)
			p.mind.plan.clear()
			p.mind.avoid.clear()
			if p.floor_id==g.map_id:p.mind.zone=zone(p.mind.spec)

func enqueue(role,count,id="",outfit=""):
	for i in count:queue.append([role,id,outfit])

func spawn(role,id="",outfit=""):
	if id:
		for p in g.people:
			if p.mind.get("id","")==id:
				if p.visible:g.chosen=p
				g.note(p.identity.name+" already exists")
				return null
	var spec=profile(role,id)
	var district=zone(spec)
	var at=null
	for i in 80:
		var q=district.sample(tiles,i<60)
		var site=g.world.routes.safe(q)
		if site.distance_to(q)>2. or not district.allows(site):continue
		if i<60 and (district.preferred or district.anchors) and not district.likes(site):continue
		if not g.available_ground(site):continue
		if g.avoidance and not g.spacing.vacant(g,site,[]):continue
		at=site
		break
	if at==null:
		g.note("No accessible starting point for "+role)
		return null
	var body
	if id:
		for record in g.roster:
			if record.name==spec.body:body=record.appearance
		if not body:
			g.note("Missing base character "+spec.body)
			return null
	else:body=Appearance.random_adult()
	var name=spec.get("name",data.names.pick_random()+" "+data.surnames.pick_random())
	if g.people.any(func(a):return a.identity.name==name):name+=" "+str(g.people.size()+1)
	var p=g.spawn_actor({"role_spawn":true,"name":name,"model":body.model,"appearance":body,"style":spec.get("style","default")},at)
	if not p:return null
	assign(p,role,outfit,id)
	return p

func assign(p,role,outfit="",id=""):
	var spec=profile(role,id)
	var district=zone(spec)
	p.styles=[spec.get("style","default")]
	p.refresh()
	p.role=spec.label
	p.label.text=p.identity.name+" · "+p.role
	p.direct("Explore")
	p.mind={"id":id,"spec":spec,"zone":district,"energy":spec.get("energy",randf_range(.25,.9)),
		"needs":{},"drinks":0,"drink":"","meal":"","history":[],"plan":[],"avoid":{},"why":"Settling in",
		"visit":{},"day":-1,"events":[],"swimwear":{},"dry":0.,"enjoyment":0,"service_mood":0,"service_until":0.,"look":""}
	if not outfit and spec.get("outfits",[]):outfit=spec.outfits.pick_random()
	var look=g.outfits.named(outfit) if outfit else {}
	if not look:
		if outfit:g.note("Missing outfit "+outfit+" · using role clothing")
		outfit=spec.clothes
		look=g.outfits.suitable(outfit)
	p.mind.look=outfit
	if look:g.outfits.dress(p,look)
	elif p.outfit:g.outfits.undress(p)
	calendar(p)

func log_event(p,text):
	var past=p.mind.history
	past.push_front(g.clock_text()+"  "+text)
	if past.size()>8:past.pop_back()

func flag(p,key):
	if not key in NEEDS or p.mind.needs.has(key):return
	p.mind.needs[key]=elapsed
	log_event(p,key.capitalize()+" started")

func clear(p,key):
	if p.mind.needs.erase(key):log_event(p,key.capitalize()+" satisfied")

func calendar(p):
	var m=p.mind
	var day=floori(g.minutes/1440.)
	if day>m.day:
		m.events.clear()
		m.day=day
		for event in data.schedule:
			if event[0]=="hunger" and not m.spec.get("meals",true):continue
			var start=day*1440.+event[1]
			var end=day*1440.+event[2]
			if end>g.minutes:m.events.append([event[0],randf_range(maxf(g.minutes,start),end)])
		m.events.sort_custom(func(a,b):return a[1]<b[1])
	while m.events and g.minutes>=m.events[0][1]:
		flag(p,m.events.pop_front()[0])

func cancel(p):
	var m=p.mind
	m.visit={}
	if m.swimwear:
		g.outfits.dress(p,m.swimwear)
		m.swimwear={}
		m.dry=0.

func update(p,dt):
	var m=p.mind
	calendar(p)
	if p==g.player or p.orders!="Explore":
		if m.visit or m.swimwear:cancel(p)
		return
	if m.swimwear and not p.swim.phase and p.swim.immersed(p):
		p.swim.leave(p)
		return
	if m.swimwear and not p.swim.phase:
		if not m.dry:
			m.dry=elapsed+4.
			m.why="Drying off after swimming"
			p.cooldown=4.2
		elif elapsed>=m.dry:
			cancel(p)
			log_event(p,"Changed back")
	if m.visit:
		var visit=m.visit
		visit.timeout-=dt
		if visit.timeout<=0 or p.job or p.action or p.swim.phase:
			m.visit={}
		elif not p.moving():
			if p.here.distance_to(visit.at)>.38:
				m.visit={}
				return
			visit.left-=dt
			if visit.left<=0:
				m.visit={}
				if visit.need=="toilet":clear(p,"toilet")
				else:finish_meal(p)
				p.cooldown=1.

func finish_meal(p):
	if not p.mind.meal or not p.take(p.mind.meal):
		p.mind.meal=""
		return
	p.mind.meal=""
	clear(p,"hunger")

func drank(p):
	var m=p.mind
	m.drink=""
	m.tried_seat=false
	clear(p,"thirst")
	m.drinks+=1
	if m.drinks==3:
		m.drinks=0
		flag(p,"toilet")

func completed(p,s,key):
	# Effects happen at the end of the actual action, never on reservation.
	var m=p.mind
	var model=s.doc.asset
	log_event(p,s.beat.get("label",key.capitalize()))
	m.enjoyment=mini(10,m.enjoyment+1)
	if key in data.exercise.get(model,[]):flag(p,"thirst")
	if key=="eat" and model=="restaurant_chair":
		m.meal=""
		clear(p,"hunger")
	var source=data.services.get(model,{})
	if model=="bar_counter" and key=="serve":
		m.drink="beer_pint"
	elif key in source.get("thirst",[]) or key=="drink":
		for prop in s.beat.get("gives",[]):p.take(prop)
		drank(p)
	if key in source.get("hunger",[]) and key!="load" and m.needs.has("hunger") and not m.meal:
		m.meal="plated_meal" if "plated_meal" in s.beat.get("gives",[]) else "snack"
		if not p.stock().has(m.meal):p.receive(m.meal)
		m.why="Collected food · finding a seat"

func plan_fun(p):
	var m=p.mind
	var origin=p.here if not m.plan else m.plan[-1].at
	var holiday=m.spec.leisure=="holiday"
	var roll=randf()
	if holiday and roll<.1 and g.lanes:
		var lane=g.lanes.pick_random()
		if m.zone.allows(lane.deck) and m.zone.allows(lane.end):
			return {"kind":"swim","label":"Change and swim","at":lane.deck,"lane":lane}
	if holiday and roll<.24 and m.zone.allows(origin):
		var id=g.Graph.ACTIVITIES.keys().pick_random()
		return {"kind":"activity","label":g.Graph.ACTIVITIES[id],"at":origin,"id":id}
	var best={}
	var score=-INF
	var prefer=(m.zone.preferred or m.zone.anchors) and randf()<.83
	var wander=roll>.78 or (prefer and not m.zone.local_items)
	for i in 18:
		var o={}
		var at
		if wander or not g.active_objects:
			at=m.zone.sample(tiles,prefer and i<14)
		else:
			o=g.world.objects[m.zone.local_items.pick_random()] if prefer and i<14 else g.active_objects.pick_random()
			if m.avoid.get(o.f.id,0.)>elapsed:continue
			if g.orders.rules.has(o.f.model):
				var rule=g.orders.rules[o.f.model]
				if g.orders.provider(p,rule) or rule.need!="thirst" or g.orders.busy(o):continue
				if g.orders.mode(o)=="staffed" and not g.people.any(func(a):return g.orders.working(a,rule)):continue
			at=o.at
		if not m.zone.allows(at) or (not o and not g.available_ground(at)):continue
		var value=randf()*12.-minf(30.,origin.distance_to(at))*.22
		if m.zone.likes(at):value+=12.
		if o and o.f.model in m.spec.get("favourites",[]):value+=5.
		if o and data.exercise.has(o.f.model):value+=(m.energy-.5)*7.
		if o and m.plan.any(func(step):return step.get("id")==o.f.id):continue
		if value>score:
			score=value
			best={"kind":"object","id":o.f.id,"at":at,"label":o.f.name} if o else {"kind":"walk","at":at,"label":"Go for a walk"}
	return best

func sequence_for(p,o,need):
	if need=="eat":return ["sit","eat","stand"]
	if need=="toilet":return []
	var doc=g.graph_for(p,o)
	if not doc:return []
	var keys=data.services[o.f.model][need]
	if o.f.model=="microwave":return keys.duplicate()
	for key in keys:
		if not doc.actions.has(key):continue
		var beat=g.Graph.beat(doc,"actions",key,o.f.variant)
		if not g.Graph.blocked(beat,o.f.state,p.stock(),false):return [key]
	return []

func candidates(p,need):
	var m=p.mind
	var targets=[]
	for o in services[need]:
		if m.avoid.get(o.f.id,0.)>elapsed or not g.orders.customer_access(m.zone,o):continue
		if g.orders.busy(o):continue
		if g.orders.mode(o)=="staffed" and g.orders.provider(p,g.orders.rules[o.f.model]):continue
		if need=="toilet" and g.people.any(func(a):return a.mind and a.mind.visit.get("id")==o.f.id):continue
		var steps=sequence_for(p,o,need)
		if need!="toilet" and not steps:continue
		var cost=p.here.distance_to(o.at)
		if g.orders.rules.has(o.f.model) and g.orders.mode(o)!="self":
			var rule=g.orders.rules[o.f.model]
			if g.people.any(func(a):return g.orders.working(a,rule)):cost=maxf(0.,cost-4.)
			elif g.orders.mode(o)=="staffed":cost+=18.
		targets.append({"o":o,"distance":cost,"steps":steps})
	targets.sort_custom(func(a,b):return a.distance<b.distance)
	return targets

func service(p,need,targets):
	var m=p.mind
	for item in targets.slice(0,4):
		var o=item.o
		if need=="toilet":
			var front=o.node.transform*Vector3(0,0,.68)
			var at=Vector2(front.x,front.z)
			if m.zone.allows(at) and p.go(at,.55,true):
				m.visit={"id":o.f.id,"at":p.path[-1],"left":4.,"timeout":90.,"need":need}
				return true
		elif g.orders.rules.has(o.f.model):
			if g.orders.request(p,o):return true
		elif g.interact(p,o,"",true):
			var job=p.job
			m.why=need.capitalize()+" · "+o.f.name
			job.scripted=true
			job.sequence=item.steps
			if need=="eat" and m.meal!="snack":
				# Reuse the seated bite, consuming the actual meal on success.
				job.doc=job.doc.duplicate(true)
				job.doc.actions.eat.requires=[m.meal]
				job.doc.actions.eat.consumes=[m.meal]
			return true
		m.avoid[o.f.id]=elapsed+18.
	if need=="eat":
		m.visit={"at":p.here,"left":4.,"timeout":12.,"need":"eat"}
		m.why="No available seat · eating here"
		return true
	return false

func decide(p):
	var m=p.mind
	p.cooldown=randf_range(1.,3.)
	if p.swim.immersed(p):
		p.swim.leave(p)
		return
	if m.drink:
		var glass=m.drink
		for prop in p.bag:
			if prop.asset==glass:
				p.equip(prop)
				if m.get("tried_seat",false) or not sit_for_drink(p):p.use()
				m.tried_seat=true
				m.why="Enjoying a pint"
				return
		m.drink=""
	if m.meal and not p.stock().has(m.meal):m.meal=""
	if m.meal:
		m.why="Eating the meal just collected"
		service(p,"eat",candidates(p,"eat"))
		return
	if not m.needs and g.orders.has_shift(p) and g.orders.on_duty(p):
		m.plan.clear()
		return
	for i in range(3-m.plan.size()):
		var step=plan_fun(p)
		if step:m.plan.append(step)
	var reason=""
	var needs=m.needs.keys()
	needs.sort_custom(func(a,b):return m.needs[a]<m.needs[b])
	for need in needs:
		var targets=candidates(p,need)
		if not targets:
			reason="Waiting for accessible "+need+" service"
			continue
		var age=elapsed-m.needs[need]
		var distance=targets[0].distance
		# A short diversion is cheap early on. Never repeatedly postpone.
		if m.plan and age<35. and distance>5.+age*.85:
			var via=targets[0].o.at
			m.plan.sort_custom(func(a,b):return a.at.distance_to(via)<b.at.distance_to(via))
			if m.plan[0].at.distance_to(via)<distance:
				reason="On the way to "+targets[0].o.f.name
				break
		m.why=need.capitalize()+" · "+targets[0].o.f.name
		if service(p,need,targets):return
		reason="Retrying "+need+" after a blocked route"
	m.why=reason if reason else "Free time · "+m.spec.leisure
	if not m.plan:return
	var step=m.plan.pop_front()
	match step.kind:
		"object":
			var o=g.world.objects.get(step.id)
			if o and g.orders.rules.has(o.f.model):
				if not g.orders.request(p,o):m.avoid[step.id]=elapsed+12.
			elif o and not g.interact(p,o,"",true):
				m.avoid[step.id]=elapsed+12.
				m.why="Busy or unreachable · "+step.label
		"activity":
			if not m.zone.allows(p.here):return
			var doc=g.clip(p.styles,"object",step.id)
			if doc:
				var keys=doc.actions.keys().filter(func(k):return doc.actions[k].from==doc.start)
				if keys:g.activity(p,step.id,keys.pick_random(),true)
		"swim":
			var suit=g.outfits.suitable("swimming")
			if suit and p.swim.start(p,step.lane):
				m.swimwear=p.outfit if p.outfit else {"base":{},"outer":{},"extras":{}}
				g.outfits.dress(p,suit)
				log_event(p,"Changed for a swim")
		"walk":
			if p.go(step.at):log_event(p,step.label)

func mood(m):
	var value=80+m.enjoyment
	if elapsed<m.service_until:value+=m.service_mood
	for key in m.needs:value-=mini(26,8+int((elapsed-m.needs[key])/4.))
	return clampi(value,0,100)

func sit_for_drink(p):
	var options=[]
	for o in g.active_objects:
		if o.f.model not in ["bar_chair","bar_stool","bar_table"]:continue
		if p.here.distance_to(o.at)<9. and p.mind.zone.allows(o.at):options.append(o)
	options.sort_custom(func(a,b):return p.here.distance_to(a.at)<p.here.distance_to(b.at))
	for seat in options.slice(0,5):
		if g.interact(p,seat,"",true):
			p.job.scripted=true
			p.job.sequence=["sit","drink","stand"]
			return true
	return false
