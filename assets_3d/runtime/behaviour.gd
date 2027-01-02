extends RefCounted
## Studio templates supply people. Games supply schedules and activity effects. The sandbox
## keeps one short queue per actor. Only the current step reserves a fixture.
const Layers=preload("res://layers.gd")
const People=preload("res://people_library.gd")
var sources={}
var paths=preload("res://runtime/pathways.gd").new()

func reload_sources():
	g.shifts.definitions=g.shifts.Jobs.scan(g.base+"/jobs")
	paths.reload(g.base)
	sources.clear()
	for entry in People.templates(g.base):
		var spec=entry[1]
		if spec.kind!="Group":continue
		spec.frames=People.profiles(spec)
		if spec.has("tattoo_rules"):
			spec.regions=People.Regions.new()
			spec.regions.configure(spec.tattoo_rules)
		sources["Group · "+spec.body.name]=spec
	g.characters.reload()
	for id in g.characters.docs:
		var body=g.characters.body(id)
		sources["Unique · "+body.name]={"kind":"Unique","body":body}

const Appearance=preload("res://appearance.gd")
const Districts=preload("res://runtime/districts.gd")
const NEEDS=["hunger","thirst","toilet"]
var g
var data={}
var zones={}
var facilities=preload("res://runtime/facilities.gd").new()
var services={}
var tiles=[]
var elapsed=0.
var queue=[]
var poolside=[]
var outside={}
var fun={}
var compatible={}
var preferred={}
var undress={}
var sleepwear={}
var painted={}
var nearby={}
var census_until=-1.
var regions=[]
const Plan=preload("res://plan.gd")

func place(at):
	var sites=Plan.regions_at(regions,at)
	return sites[0].name if sites else ""

func levels(at):
	var doc=g.world.plan
	return Vector4i(Plan.level(doc,"Staff",at),Plan.level(doc,"Pleasant",at),
		Plan.level(doc,"Fun",at),Plan.level(doc,"Crowd",at))

# Refresh only when a painted Crowd location is evaluated. Count other
# occupants within four metres, saturating at six to bound the feedback.
func crowd(p,at):
	if elapsed>=census_until:
		nearby.clear()
		for actor in g.local_cast():
			var cell=Vector2i((actor.here/4.).floor())
			if not nearby.has(cell):nearby[cell]=[]
			nearby[cell].append(actor)
		census_until=elapsed+.5
	var total=0
	var center=Vector2i((at/4.).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			for other in nearby.get(center+Vector2i(x,y),[]):
				if is_instance_valid(other) and other!=p and at.distance_squared_to(other.here)<16.:
					total+=1
					if total==6:return 1.
	return total/6.

func influence(p,at,reason="fun",o={}):
	var keep=facilities.clearance(at) if reason!="need" else 0
	if not g.world.plan.get("overlays",{}):return -12.*keep
	var v=painted[o.f.id] if o and painted.has(o.f.id) else levels(at)
	var m=p.mind
	var penalty=0. if not m or m.zone.staff else [0.,3.,8.,16.][v.x]*m.rules*.01
	penalty+=12.*keep
	var beauty=[0.,1.,2.,4.][v.y]
	var fun_value=[0.,1.,3.,5.][v.z]
	var traits=m.get("traits",{})
	beauty*=traits.get("pleasant",50)*.04-1.
	fun_value*=traits.get("fun",50)*.04-1.
	var social=v.w*1.65*crowd(p,at) if v.w else 0.
	match reason:
		"need":return -penalty
		"seat":return beauty+fun_value*.25+social-penalty
		"walk":return beauty+fun_value*.65+social-penalty
	return beauty*.55+fun_value+social-penalty


func exposed(at,model=""):
	if g.world.daylight.sheltered(g.world.ground(at)):return false
	var plan=g.world.plan
	if plan.get("ceilings",{}) or plan.get("ceiling_parts",{}):return true
	# Unroofed prototype maps often include both indoor and outdoor floors.
	if model in ["pool","sun_lounger","garden_bench","garden_chair","court_bench","outdoor_chair","picnic_table","tennis_net","golf_hole","golf_kiosk","sitting_shed","tree_hammock","beach_kitchen","diving_board"]:return true
	if g.world.world_box.has_point(at) and not plan.floor_tiles.has(g.World.Plan.cell_key(Vector2i(at.floor()))):return true
	var tile=plan.floor_tiles.get(g.World.Plan.cell_key(Vector2i(at.floor())),"")
	return tile.get_slice("_",0) in ["lawn","grass","tennis","patio","road","path","garden","beach","sand","paving"]

func weather_bad():return g.weather>=2

func sunshine():
	var t=fposmod(g.minutes,1440.)
	return not g.weather and t>=420 and t<1080

func appeal(o):
	var value=3. if fun.has(o.f.model) else 0.
	if outside.get(o.f.id,false):
		if g.weather:value-=1.6*g.weather
		elif sunshine():
			value+=4.
			if preferred.has(o.f.model):value+=2.
	return value

func pool_choice(p,continuing=false,last_pool=null,requested=false):
	var best={}
	var score=-INF
	var open_lanes=g.lanes if requested else g.lanes.filter(g.schedule.pool_open)
	# It is shut, but it is only water.
	if not requested and g.lanes:
		var way=g.lanes.pick_random()
		if not g.schedule.pool_open(way) and g.mischief.fancies(p,way):return way if randf()<.4 else {}
	if not open_lanes:return best
	for i in mini(8,open_lanes.size()):
		var lane=open_lanes.pick_random()
		var value=randf()+(.7 if last_pool!=null and lane.pool!=last_pool else 0.)
		value+=influence(p,lane.deck)*.12
		if g.weather and lane.get("open_air",true):value-=g.weather
		if value>score:
			score=value
			best=lane
	if requested:return best
	if not best:return {}
	var chance=.12
	if best.get("open_air",true) and sunshine():chance=.23
	if continuing:chance=.55
	if best.get("open_air",true):chance*=pow(.55,g.weather)
	return best if randf()<chance else {}

func swimwear(p):
	var suit=g.outfits.personal(p.identity.appearance,true) if p.identity.get("personal",false) else {}
	return suit

# Anyone without permitted nightwear sleeps in their current clothes.
func nightwear(p):
	var body=p.identity.get("appearance",{})
	return g.outfits.filtered(body,"sleeping") if body.has("wardrobe") else {}

func change_for_pool(p):
	if p.before_swim or not p.outfit or p.mind and p.mind.get("changed",{}).get("tag","")=="swimming":return
	var suit=swimwear(p)
	if not suit:return
	p.before_swim=p.outfit
	g.outfits.dress(p,suit)
	if p.mind:log_event(p,"Changed into swimwear")

func change_back(p,surely=false):
	if p.mind:
		if surely:g.pastimes.stop(p)
		elif g.pastimes.dressed(p):return
		elif p.mind.has("changed") and not p.mind.changed.get("keep",false):g.pastimes.changing.home(p)
	if p.before_swim:
		g.outfits.dress(p,p.before_swim)
		p.before_swim={}
		if p.mind:
			p.mind.dry=0.
			log_event(p,"Changed back")


func setup(game):
	g=game
	facilities.g=g
	data=JSON.parse_string(Layers.text(g.base+"/"+g.config.get("behaviour","behaviour.json")))
	data.merge(JSON.parse_string(Layers.text(g.base+"/services.json")),true)
	g.outfits.reload_looks(g.base)
	reload_sources()
	for id in data.get("fun",[]):fun[id]=true
	for id in data.get("swim_friendly",[]):compatible[id]=true
	for id in data.get("swim_preferred",[]):preferred[id]=true
	for id in data.get("undress",[]):undress[id]=true
	for id in data.get("sleepwear",[]):sleepwear[id]=true

func profile(employee):
	return {"role":"Employee" if employee else "Guest","groups":["staff"] if employee else [],"leisure":"holiday"}

func default_group():
	var preferred="Group · "+g.config.get("player_group","")
	if sources.has(preferred):return preferred
	for key in sources:
		if sources[key].kind=="Group":return key
	return ""

func zone(spec):
	var key=JSON.stringify(spec.groups)
	if not zones.has(key):
		var district=Districts.new()
		district.build(g.world,spec.groups,spec)
		for o in g.active_objects:
			if district.likes(o.at):district.local_items.append(o.f.id)
		zones[key]=district
	return zones[key]

func floor_changed():
	g.mischief.floor_changed()
	painted.clear()
	nearby.clear()
	census_until=-1.
	regions=g.world.plan.features.filter(func(f):return f.kind=="Region")
	if g.world.plan.get("overlays",{}):
		for o in g.active_objects:
			if not g.orders.rules.has(o.f.model):painted[o.f.id]=levels(o.at)
	zones.clear()
	queue.clear()
	outside.clear()
	poolside.clear()
	for lane in g.lanes:lane.open_air=exposed(lane.deck,"pool")
	for o in g.active_objects:
		outside[o.f.id]=exposed(o.at,o.f.model)
		if preferred.has(o.f.model):poolside.append(o)
	if not data:return
	tiles=g.world.plan.floor_tiles.keys()
	services={"hunger":[],"thirst":[],"toilet":[],"eat":[]}
	for o in g.world.objects.values():
		var model=o.f.get("model","")
		if data.services.has(model) and not outside.has(o.f.id):outside[o.f.id]=exposed(o.at,model)
		for need in data.services.get(model,{}):services[need].append(o)
		if model in ["restaurant_chair","bar_table"]:services.eat.append(o)
		if model and g.shop.sells(o):
			for need in g.shop.needs(o):services[need].append(o)
	for p in g.people:
		if not p.mind:change_back(p)
		else:
			cancel(p)
			g.tidy.drop(p)
			g.shop.drop(p)
			p.mind.erase("flow")
			p.mind.erase("table_order")
			p.mind.erase("round")
			p.mind.erase("return_table")
			p.mind.erase("last_pool")
			p.mind.erase("just_swam")
			p.mind.plan.clear()
			p.mind.avoid.clear()
			if p.floor_id==g.map_id:p.mind.zone=zone(p.mind.spec)

func enqueue(source,count,job="",team=""):
	for i in count:queue.append([source,job,team])

# Give it a record from the register to bring in somebody already booked.
func spawn(source="",job="",team="",requested=null,record=null):
	if not source:source=default_group()
	var design=sources.get(source,{})
	if source and not design:
		g.note("Person or group no longer available")
		return null
	var unique=design.get("kind")=="Unique"
	if unique:
		for existing in g.people:
			if existing.identity.get("source")==source or existing.identity.get("appearance",{}).get("name")==design.body.name:
				if existing.visible:g.chosen=existing
				g.note(design.body.name+" already exists")
				return null
	var spec=profile(job!="")
	var district=zone(spec)
	var body
	if unique:body=design.body.duplicate(true)
	else:
		if not record:record=g.register.next(source,design,job)
		body=record.appearance
	var traits=body.get("personality",{}) if body else {}
	var rules=clampf(traits.get("rules",randf_range(40.,100.)),0.,100.)
	var at=requested
	for i in (80 if requested==null else 0):
		var q=district.sample(tiles,i<60)
		if not tiles and not district.anchors and g.world.world_box.has_area():
			q=g.world.world_box.position+g.world.world_box.size*Vector2(randf(),randf())
		var site=g.world.routes.safe(q)
		if site.distance_to(q)>2.:continue
		if i<60 and not district.staff and Plan.level(g.world.plan,"Staff",site) and randf()<rules*.01:continue
		if i<60 and district.anchors and not district.likes(site):continue
		if not g.available_ground(site):continue
		if g.avoidance and not g.spacing.vacant(g,site,[]):continue
		# Some corners of a map look like floor but have no way out.
		if i<70 and g.player and g.world.routes.route(site,Vector2(g.spawn_point.x,g.spawn_point.z),1.25).is_empty():continue
		at=site
		break
	if at==null:
		g.note("No accessible starting point for "+source)
		if record and not unique:g.register.missed(source,record)
		return null
	var name=body.name if unique else record.name
	if g.people.any(func(a):return a.identity.name==name):name+=" "+str(g.people.size()+1)
	var p=g.spawn_actor({"role_spawn":true,"source":source,"name":name,"model":body.model,"appearance":body,"style":"default"},at)
	if not p:return null
	if record:g.register.meet(record,p)
	assign(p,job,team,"",rules)
	return p

func assign(p,job="",team="",id="",rules=null,record={}):
	var previous=p.mind
	if previous:cancel(p)
	g.register.adopt(p,job)
	var spec=profile(job!="")
	var district=zone(spec)
	p.role=spec.role
	p.label.text=p.identity.name+" · "+p.role
	p.direct("Explore")
	var body=p.identity.get("appearance",{})
	var traits=body.get("personality",{})
	if traits.has("rules"):rules=traits.rules
	if rules==null:rules=clampf(p.mind.get("rules",randf_range(40.,100.)),0.,100.)
	p.mind={"traits":traits,"rules":rules,"id":id,"spec":spec,"zone":district,"energy":g.feelings.morning(traits),"mood":g.feelings.normal(traits)+8.,"enjoying":.5,"marks":[],"familiar":{},
		"needs":{},"drinks":0,"drink":"","meal":"","history":[],"plan":[],"avoid":{},"why":"Settling in",
		"visit":{},"day":-1,"events":[],"dry":0.,"service_mood":0,"service_until":0.,"look":""}
	if previous:
		for key in ["needs","day","events","history","drinks","energy","mood","enjoying","marks","familiar","rules","id"]:
			p.mind[key]=previous[key]
	if not p.identity.has("personal_items"):
		p.identity.personal_items=record.get("personal",g.outfits.Rules.choose(g.outfits.catalogue,body.get("wardrobe",{}),p.identity.model))
	p.identity.personal=true
	p.identity.everyday=g.shifts.resolve(g,p.identity.personal_items)
	g.shifts.employ(g,p,job,team,record)
	calendar(p)

func log_event(p,text):
	var past=p.mind.history
	past.push_front(g.clock_text()+"  "+text)
	if past.size()>8:past.pop_back()

func flag(p,key):
	if not key in NEEDS or p.mind.needs.has(key):return
	# Nobody asks for one where there is none to be had. They go indoors, and nothing is said.
	if key=="toilet" and services.toilet.is_empty():return
	p.mind.needs[key]=elapsed
	log_event(p,key.capitalize()+" started")

func clear(p,key):
	if p.mind.needs.erase(key):
		log_event(p,key.capitalize()+" satisfied")
		if key=="hunger":
			p.mind.fed=g.minutes
			g.kitchen.ate(p)
			g.planner.ate(p)

func calendar(p):
	var m=p.mind
	var day=floori(g.minutes/1440.)
	if day>m.day:
		m.events.clear()
		m.day=day
		for event in data.schedule:
			var start=day*1440.+event[1]
			var end=day*1440.+event[2]
			# Whoever turns up halfway through breakfast has as likely as not had some.
			var at:=randf_range(start,end)
			if at>g.minutes:m.events.append([event[0],at])
		m.events.sort_custom(func(a,b):return a[1]<b[1])
	while m.events and g.minutes>=m.events[0][1]:
		flag(p,m.events.pop_front()[0])

func cancel(p):
	var m=p.mind
	m.visit={}
	change_back(p)
	m.dry=0.

func update(p,dt):
	var m=p.mind
	if m.has("pending_duty") and not (p.job or p.order or p.action or p.swim.phase or m.visit):
		g.shifts.duty(g,p,m.pending_duty)
	calendar(p)
	if p==g.player or p.orders!="Explore":
		# Not while something else has hold of them. They can change when it is over.
		if p.driver==null and (m.visit or (p.before_swim and not p.job)):cancel(p)
		return
	if p.before_swim and not p.swim.phase and p.swim.immersed(p):
		p.swim.leave(p)
		return
	if m.visit:
		var visit=m.visit
		if visit.has("phase"):
			facilities.update(p,dt)
			return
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
				finish_meal(p)
				p.cooldown=1.

# What is left of it. Nothing at all, of an apple.
func leave_behind(p,meal:String,site={}):
	var what:String=g.shop.opened(meal).get("leaves","Dirty plate")
	if what:g.mess.consume(p,what,site)

func finish_meal(p):
	if not p.mind.meal or not p.take(p.mind.meal):
		p.mind.meal=""
		return
	leave_behind(p,p.mind.meal)
	p.mind.meal=""
	p.mind.erase("bar_meal")
	clear(p,"hunger")

func drank(p,kind="",site={}):
	var m=p.mind
	var look={}
	if not kind:
		kind=g.shop.opened(m.drink).get("leaves","Pint")
		if kind=="Bottle":look=m.get("sip",{})
	g.mess.consume(p,kind,site,look)
	m.erase("sip")
	m.drink=""
	m.tried_seat=false
	clear(p,"thirst")
	m.drinks+=1
	if m.drinks==3:
		m.drinks=0
		flag(p,"toilet")

func completed(p,s,key):
	var flow=p.mind.get("flow")
	if flow and flow.waiting and not flow.done and flow.goal in ["Use","Activity",key]:
		flow.done=true
		var step=flow.doc.nodes[flow.at]
		if step.op in ["Use","Activity"] and p.mind.has("shift"):
			var shift=p.mind.get("shift",{})
			var lane="Routine"
			if shift:lane=shift.job.tasks.get(shift.task,{}).get("lane",lane)
			g.shifts.record(g,p,lane,step.get("title",key.capitalize()))
	g.shop.completed(p,s,key)
	g.kitchen.completed(p,s,key)
	# Effects happen at the end of the actual action, never on reservation.
	var m=p.mind
	var model=s.doc.asset
	log_event(p,s.beat.get("label",key.capitalize()))
	if key in ["victory","defeat","admire"] and not g.talk.outings.has(p):g.romance.watched(p,key!="defeat")
	if key=="victory":g.feelings.moment(p,"strong positive","won on "+s.obj.f.name,"",{"topic":"won"})
	elif key=="defeat":g.feelings.moment(p,"negative","lost on "+s.obj.f.name)
	if key in data.exercise.get(model,[]):flag(p,"thirst")
	if key=="dine" or (key=="eat" and (model in ["restaurant_chair","bar_table"] or m.meal)):
		leave_behind(p,"snack" if "snack" in s.beat.get("consumes",[]) else m.meal,s.obj)
		m.erase("bar_meal")
		m.meal=""
		clear(p,"hunger")
	var source=data.services.get(model,{})
	if model in g.orders.rules and key in source.get("thirst",[]):
		m.drink=g.orders.menu(s.obj,"thirst").get("prop","")
	elif key in source.get("thirst",[]) and g.romance.together.supper.keep(p,s):pass
	elif key in source.get("thirst",[]) and "drink_can" in s.beat.get("gives",[]) and p==g.player:pass
	elif key in source.get("thirst",[]) and "drink_can" in s.beat.get("gives",[]) and g.shop.open(p,["drink_can","Default"]):
		if not p.stock().has("drink_can"):p.receive("drink_can")
	elif key in source.get("thirst",[]) or key=="drink":
		for prop in s.beat.get("gives",[]):p.take(prop)
		drank(p,"Can" if model in ["vending_drinks","small_fridge"] else "",s.obj)
	if key in source.get("hunger",[]) and model in data.get("eaten_there",[]):
		# Standing up, with a napkin.
		clear(p,"hunger")
	elif key in source.get("hunger",[]) and key!="load" and m.needs.has("hunger") and not m.meal:
		m.meal="plated_meal" if key=="take_plate" or "plated_meal" in s.beat.get("gives",[]) else "snack"
		if not p.stock().has(m.meal):p.receive(m.meal)
		g.romance.together.supper.double(p,m.meal,p.held.get("variant",""))
		m.why="Collected food · finding a seat"

func plan_fun(p):
	var m=p.mind
	var origin=p.here if not m.plan else m.plan[-1].at
	var holiday=not m.has("shift")
	var roll=randf()
	var previous=m.plan.back() if m.plan else {}
	var continuing=previous.get("beach",false) if previous else not p.before_swim.is_empty()
	var last_pool=m.get("last_pool")
	for future in m.plan:
		if future.kind=="swim":last_pool=future.lane.pool
	if holiday and elapsed>=m.get("pool_retry",0.):
		var after_swim=previous.get("kind")=="swim" if previous else m.get("just_swam",false)
		var lane=pool_choice(p,continuing and not after_swim,last_pool)
		# A swim is a lot to ask of somebody on their last legs.
		if lane and randf()>g.feelings.weary(m)*1.6:
			return {"kind":"swim","label":"Swim","at":lane.deck,"lane":lane,"beach":true}
	var remain=continuing and randf()<.76/(1.+g.weather)
	var outdoors=exposed(origin)
	if holiday and not remain and facilities.clearance(origin)<2 and roll<clampf(.14+influence(p,origin)*.012,.01,.3) and (not outdoors or randf()<1./(1.+g.weather*2.)):
		var id=g.Graph.ACTIVITIES.keys().pick_random()
		if id!="activity_sunbathe" and randf()<g.feelings.weary(m)*1.5:id=""
		if id and (id!="activity_sunbathe" or (outdoors and sunshine())):
			return {"kind":"activity","label":g.Graph.ACTIVITIES[id],"at":origin,"id":id,"beach":preferred.has(id)}
	var best={}
	var score=-INF
	var prefer=m.zone.anchors and randf()<.83
	# Nobody minds sitting near somebody they came with.
	var mates=g.talk.whereabouts(p) if holiday else {}
	var wander=(not remain and roll>(.95 if holiday else .82)) or (prefer and not m.zone.local_items)
	for i in (18 if not mates else 24):
		var o={}
		var at
		var cheek=0.
		if wander or not g.active_objects:
			at=m.zone.sample(tiles,true) if prefer and i<14 else origin+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(2.,7.)
			if not g.world.world_box.has_point(at) and not g.world.plan.floor_tiles.has(g.World.Plan.cell_key(Vector2i(at.floor()))):continue
		else:
			o=g.world.objects[m.zone.local_items.pick_random()] if prefer and i<14 else g.active_objects.pick_random()
			if remain and poolside and i<5 and not prefer:o=poolside.pick_random()
			if i>=18:o=mates.close.pick_random()
			var graph=g.graph_for(p,o)
			if m.avoid.get(o.f.id,0.)>elapsed or graph.get("story",false) or graph.is_empty() and not g.orders.rules.has(o.f.model):continue
			var temptation=g.mischief.price(p,o) if holiday else 0. if g.schedule.welcome(p,o) else null
			if temptation==null:continue
			cheek=temptation
			if g.orders.rules.has(o.f.model):
				var rule=g.orders.rules[o.f.model]
				if g.orders.provider(p,rule) or rule.need!="thirst" or g.orders.busy(o):continue
				if g.orders.mode(o)=="staffed" and not g.people.any(func(a):return g.orders.working(a,rule) and g.shifts.strength(g,a,o)>0):continue
			at=o.at
		if not o and not g.available_ground(at):continue
		var value=randf()*12.-minf(30.,origin.distance_to(at))*(.1 if holiday else .22)+g.feelings.effort(p,0.,origin.distance_to(at))
		if o:
			value+=appeal(o)+cheek
			if remain and compatible.has(o.f.model):value+=7.
			if g.orders.busy(o):value-=8.
			if o.f.id==m.get("last_item"):value-=7.
		elif g.weather and exposed(at):value-=1.6*g.weather
		var reason="walk"
		if o:
			reason="seat" if o.f.model.contains("bench") or o.f.model.contains("chair") or o.f.model.contains("sofa") or o.f.model in ["tree_hammock"] or o.f.model.begins_with("sun_lounger") else "fun"
		var site=g.orders.customer_site(o) if o else at
		if facilities.clearance(site)>=2:continue
		value+=influence(p,site,reason,o)
		if m.zone.likes(at):value+=12.
		if o:value+=g.feelings.pull(p,o.f.model)
		if mates:value+=g.talk.togetherness(mates,at)
		if o and m.plan.any(func(step):return step.get("id")==o.f.id):continue
		if value>score:
			score=value
			best={"kind":"object","id":o.f.id,"at":at,"label":o.f.name,"beach":preferred.has(o.f.model) or (continuing and compatible.has(o.f.model))} if o else {"kind":"walk","at":at,"label":"Go for a walk"}
	return best

# How a plan would feel, from -2 very tiring to 2 very restful.
func strain(step):
	match step.kind:
		"swim":return -1
		"activity":return 2 if step.id=="activity_sunbathe" else -2
		"object":
			var o=g.world.objects.get(step.id)
			var id=g.feelings.activity_of(o.f.model) if o else ""
			var v=int(g.feelings.Lib.feels(id).x) if id else 0
			return 1 if v==0 and o and g.talk.SEATS.any(func(w):return o.f.model.contains(w)) else v
	return 0

func sequence_for(p,o,need):
	if need=="eat":
		# In uniform a bar table is for wiping. Find something to sit on.
		var seat=g.graph_for(p,o)
		return ["sit","eat","stand"] if seat and seat.nodes.has("seated") else []
	if g.shop.sells(o):return ["take"] if g.shop.offers(p,o,need) else []
	if g.orders.rules.has(o.f.model):
		var rule=g.orders.menu(o,need)
		if not rule:return []
		if rule.has("extra"):return data.services[o.f.model][need].duplicate()
	if need=="toilet":return []
	var doc=g.graph_for(p,o)
	if not doc:return []
	if need=="hunger" and g.kitchen.serves(o) and doc.actions.has("take_plate"):return ["take_plate"]
	var keys=data.services[o.f.model][need]
	if o.f.model=="microwave":return keys.duplicate()
	for key in keys:
		if not doc.actions.has(key) or key=="take_plate":continue
		var beat=g.Graph.beat(doc,"actions",key,o.f.variant)
		if not g.Graph.blocked(beat,o.f.state,p.stock(),false):return [key]
	return []

func candidates(p,need):
	var m=p.mind
	var targets=[]
	var mates=g.talk.whereabouts(p) if need=="eat" and not m.has("shift") else {}
	for o in services[need]:
		if need=="eat" and o.f.model=="bar_table" and not m.get("bar_meal"):continue
		if m.avoid.get(o.f.id,0.)>elapsed:continue
		if g.shop.sells(o) and not g.shop.offers(p,o,need):continue
		var shut=not g.schedule.welcome(p,o)
		var help=false
		var occupied=g.orders.busy(o)
		if occupied and o.f.model!="bar_table" and need not in ["hunger","thirst"]:continue
		var workers=[]
		if g.orders.mode(o)!="self":
			var offer=g.orders.menu(o,need)
			if not offer:continue
			workers=g.people.filter(func(a):return a!=p and g.orders.working(a,offer) and g.shifts.strength(g,a,o)>0)
			if g.orders.mode(o)=="staffed" and (not workers or g.orders.provider(p,offer) or shut):
				# Nobody about. There is nothing to stop them, apart from everything.
				if offer.has("extra") or not g.mischief.would_help(p,o):continue
				help=true
		elif shut and need in ["hunger","thirst"] and g.mischief.would_help(p,o):help=true
		if shut and not help:continue
		if need=="toilet" and g.people.any(func(a):return a.floor_id==g.map_id and a.mind and a.mind.visit.get("id")==o.f.id):continue
		var steps=sequence_for(p,o,need)
		if need!="toilet" and not steps:continue
		var site=g.orders.customer_site(o)
		var cost=p.here.distance_to(site)*(1.+g.feelings.weary(m)*.9)
		if need=="toilet":cost+=crowd(p,site)*1.5
		var preference=influence(p,site,"seat" if need=="eat" else "need",o)
		# People who came together eat together if there is a chair.
		if mates:preference+=g.talk.togetherness(mates,site)*.8
		cost=maxf(0.,cost-preference)
		if g.weather and outside.get(o.f.id,false):cost+=g.weather*2.
		if need in ["hunger","thirst"]:
			cost+=1.55*g.orders.service_delay(p,o,need,workers,occupied,steps)
			cost+=randf_range(0.,5.)
		elif occupied:cost+=5.
		if help:cost+=9.
		# A whole bottle of rum is not most people's idea of a drink of something.
		if g.shop.sells(o):cost+=12.*(1.-g.shop.opened(g.shop.choices(p,o,need)[0][0]).get("open",1.))
		if need=="hunger":cost=maxf(0.,cost-g.kitchen.treat(o))
		targets.append({"o":o,"distance":cost,"steps":steps,"help":help})
	if need=="eat" and m.get("bar_meal"):
		targets.sort_custom(func(a,b):return table_cost(p,a)<table_cost(p,b))
	else:targets.sort_custom(func(a,b):return a.distance<b.distance)
	return targets

func table_cost(p,item):
	if item.o.f.id==p.mind.get("return_table"):return -1.
	return item.distance+(0. if item.o.f.model=="bar_table" else 1000.)

func service(p,need,targets):
	var m=p.mind
	if need=="toilet":return facilities.request(p,need,targets)
	if need in ["hunger","thirst"]:
		var best=g.orders.best_route(p,targets,need)
		if not best:return false
		m.why=need.capitalize()+" · "+best.o.f.name
		if targets.any(func(item):return item.help and item.o==best.o):g.mischief.dare(p,"help:"+best.o.f.id,20.)
		return g.orders.approach(p,best.o,need,best.path)
	for item in targets:
		var o=item.o
		if g.interact(p,o,"",true):
			var job=p.job
			m.why=need.capitalize()+" · "+o.f.name
			job.scripted=true
			job.sequence=item.steps
			if need=="eat" and o.f.model=="bar_table":
				job.sequence=["sit","dine","stand"]
				if p.held.get("asset")==m.meal and p.held.get("variant"):job.doc=g.orders.dish(job.doc,m.meal,p.held.variant)
			elif need=="eat" and m.meal!="snack":
				# Reuse the seated bite, consuming the actual meal on success.
				job.doc=job.doc.duplicate(true)
				job.doc.actions.eat.requires=[m.meal]
				job.doc.actions.eat.consumes=[m.meal]
			return true
		m.avoid[o.f.id]=elapsed+18.
	if need=="eat":
		m.visit={"at":p.here,"left":4.,"timeout":12.,"need":"eat"}
		m.why="No available seat · eating here"
		g.feelings.moment(p,"negative","nowhere to sit, so ate standing up","",{"topic":"standing"})
		return true
	return false

func dry_off(p):
	if not p.before_swim:return false
	var m=p.mind
	if not m.dry:m.dry=elapsed+4.
	if elapsed<m.dry:
		m.why="Drying off"
		p.cooldown=m.dry-elapsed
		return true
	change_back(p)
	return false

func decide(p):
	if g.events.holds(p) or g.commute.holds(p) or g.trips.has(p) or g.mischief.busy(p) or g.romance.holds(p):return
	if g.downpour.step(p):return
	if g.tidy.step(p) or g.shop.step(p) or g.animals.step(p) or g.airing.step(p):return
	if p.mind.has("flow"):
		paths.tick(self,p)
		return
	var m=p.mind
	p.cooldown=randf_range(1.,3.)
	if p.swim.immersed(p) or p.swim.offshore(p):
		p.swim.leave(p)
		return
	if m.has("shift") and ((not m.drink and not m.meal and not m.needs) or g.maintenance.Idle.request(g,p,"check_in","check_in")):
		g.shifts.work(g,p)
		return
	p.work_gear=""
	if m.has("table_order"):
		var need=m.table_order
		m.erase("table_order")
		var counters=candidates(p,need).filter(func(item):return item.o.f.model=="bar_counter")
		if service(p,need,counters):return
		m.erase("return_table")
		m.erase("round")
	if not m.has("shift") and paths.automatic and (m.needs or not g.talk.outings.busy(p)) and paths.pick(self,p):return
	if m.drink:
		var glass=m.drink
		for prop in p.bag:
			if prop.asset==glass:
				p.equip(prop)
				if m.get("tried_seat",false) or not sit_for_drink(p):p.use()
				m.tried_seat=true
				m.why="Enjoying a pint" if glass=="beer_pint" else "Enjoying "+g.shop.named([glass,prop.variant])
				return
		m.drink=""
	if m.meal and not p.stock().has(m.meal):m.meal=""
	if m.meal:
		if dry_off(p):return
		m.why="Eating the meal just collected"
		service(p,"eat",candidates(p,"eat"))
		return
	for i in range(0 if m.has("shift") or g.talk.outings.busy(p) or g.pastimes.has(p) or g.pastimes.changing.has(p) else 3-m.plan.size()):
		var step=plan_fun(p)
		if step:m.plan.append(step)
	# Out of breath. Something with a seat goes to the front of the queue.
	if m.plan and not m.has("shift") and g.feelings.weary(m)>.2 and strain(m.plan[0])<=0:
		var easy=m.plan.filter(func(step):return strain(step)>0)
		if not easy:
			for i in 3:
				var step=plan_fun(p)
				if step and strain(step)>0:
					easy=[step]
					break
		if easy:
			m.plan.erase(easy[0])
			m.plan.push_front(easy[0])
			if m.plan.size()>3:m.plan.pop_back()
	var reason=""
	var needs=m.needs.keys()
	needs.sort_custom(func(a,b):return m.needs[a]<m.needs[b])
	for need in needs:
		# People in love go together.
		if g.romance.together.supper.errand(p,need):return
		var targets=candidates(p,need)
		if not targets:
			if need=="toilet" and services[need]:
				if dry_off(p):return
				if facilities.request(p,need,targets):return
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
		if not compatible.has(targets[0].o.f.model) and dry_off(p):return
		m.why=need.capitalize()+" · "+targets[0].o.f.name
		if service(p,need,targets):return
		reason="Retrying "+need+" after a blocked route"
	if m.has("shift"):
		g.shifts.work(g,p)
		return
	if not m.has("shift") and not m.needs and g.talk.outings.busy(p):
		if dry_off(p):return
		if g.talk.outings.lead(p):return
	if g.pastimes.step(p):return
	if not reason and (g.romance.seek(p) or g.events.drawn(p) or g.pastimes.drawn(p) or g.talk.outings.drawn(p) or g.shop.drawn(p) or g.talk.seek(p)):return
	# Nobody sets off for tennis on their last legs.
	if m.energy<.2:m.plan=m.plan.filter(func(step):return step.kind!="swim" and step.get("id")!="activity_dance")
	m.why=reason if reason else "Free time · "+m.spec.leisure
	if not m.plan:
		change_back(p)
		return
	var next=m.plan[0]
	if not next.get("beach",next.kind=="swim") and dry_off(p):return
	m.dry=0.
	var step=m.plan.pop_front()
	m.just_swam=false
	match step.kind:
		"object":
			m.last_item=step.id
			var o=g.world.objects.get(step.id)
			if o and not g.mischief.go_ahead(p,o):m.avoid[step.id]=elapsed+30.
			elif o and not g.schedule.welcome(p,o):m.why=step.label+" is closed"
			elif o and g.shop.sells(o):
				if not g.shop.visit(p,o):m.avoid[step.id]=elapsed+12.
			elif o and g.orders.rules.has(o.f.model):
				if not g.orders.request(p,o):m.avoid[step.id]=elapsed+12.
			elif o and data.services.has(o.f.model) and not data.services[o.f.model].has("toilet"):
				if not g.orders.approach(p,o):m.avoid[step.id]=elapsed+12.
			elif o and not g.interact(p,o,"",true):
				m.avoid[step.id]=elapsed+12.
				m.why="Busy or unreachable · "+step.label
		"activity":
			if step.id=="activity_sunbathe" and (not sunshine() or not exposed(p.here)):return
			var doc=g.clip(p.styles,"object",step.id)
			if doc:
				var keys=doc.actions.keys().filter(func(k):return doc.actions[k].from==doc.start)
				if keys:g.activity(p,step.id,keys.pick_random(),true)
		"swim":
			if not g.mischief.go_ahead(p,step.lane):m.pool_retry=elapsed+60.
			elif g.afloat.swim(p,step.lane):
				change_for_pool(p)
				m.last_pool=step.lane.pool
				m.just_swam=true
			else:
				m.why="Pool entry busy or unreachable"
				m.plan.clear()
				m.pool_retry=elapsed+15.
		"walk":
			if p.go(step.at):log_event(p,step.label)

func mood(m):
	var value=roundi(m.mood)
	if elapsed<m.service_until:value+=m.service_mood
	for key in m.needs:value-=mini(26,8+int((elapsed-m.needs[key])/4.))
	return clampi(value,0,100)

func sit_for_drink(p):
	var options=[]
	for o in g.active_objects:
		if o.f.model not in ["bar_chair","bar_stool","bar_table","picnic_table"] or not g.schedule.welcome(p,o):continue
		if p.here.distance_to(o.at)<9. or o.f.id==p.mind.get("return_table"):
			options.append([p.here.distance_to(o.at)-influence(p,o.at,"seat",o)+randf()*5.,o])
	for option in options:
		if option[1].f.model=="bar_table":option[0]-=30.
		if option[1].f.id==p.mind.get("return_table"):option[0]-=100.
	options.sort_custom(func(a,b):return a[0]<b[0])
	for entry in options.slice(0,5):
		var seat=entry[1]
		if g.interact(p,seat,"",true):
			p.job.scripted=true
			p.job.sequence=["sit","drink","stand"]
			return true
	return false
