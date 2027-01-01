extends RefCounted
const Jobs=preload("res://job_library.gd")
const Plan=preload("res://plan.gd")
var definitions={}

func enter(g):
	var doc=g.world.plan
	if not doc.get("people",{}):return
	if not definitions:definitions=Jobs.scan(g.base+"/jobs")
	var previous=g.chosen
	for f in doc.features:
		if f.kind!="Person" or not doc.people.has(f.id):continue
		var key=doc.id+"/"+f.id
		if g.people.any(func(a):return a.identity.get("resident")==key) or g.register.away(key):continue
		var r=g.characters.record(doc.people[f.id])
		var design=r.appearance.duplicate(true)
		if not g.behaviour.People.A.valid(design):
			push_warning("Invalid map character "+r.name)
			continue
		var at=Plan.points(f)[0]
		var p=g.spawn_actor({"resident":key,"name":r.name,"model":design.model,"appearance":design,"style":"default","role_spawn":true},at)
		if not p:continue
		p.rotation_degrees.y=f.get("rotation",0)
		g.behaviour.assign(p,r.job if r.staff else "",r.team,f.id,null,r)
		# How they get to work and what they run, from the People tab.
		var own=g.register.of(p)
		for key2 in ["vehicle","room","event"]:
			if own and r.get(key2):own[key2]=r[key2]
		if own and r.job=="run_event" and g.events.stage.zone_of(r.team):own.zone=g.events.stage.zone_of(r.team)
		# Not needed yet, so not here yet.
		if own and own.job=="run_event" and not g.commute.needed(own,30.):g.register.send_away(p)
	g.chosen=previous

func resolve(g,items):
	var w=g.outfits
	var selected={}
	for slot in w.catalogue:
		if w.catalogue[slot].any(func(item):return item[2]==items.get(slot)):selected[slot]=items[slot]
	return w.book.resolve_recipe(Jobs.Rules.recipe(selected),w.library.items,w.attached_ids,w.jewel_ids)

func employ(g,p,id,team,record):
	var m=p.mind
	if definitions.has(id):
		var job=Jobs.resolve(definitions,definitions[id])
		var area=""
		var doc=g.world.plan
		for key in doc.get("overlays",{}):
			var layer=doc.overlays[key]
			if team and layer.get("team_id")==team and layer.job==id:area=key
		if job and (not team or area):
			var selected=Jobs.Rules.choose(g.outfits.catalogue,job.uniform,p.identity.model)
			var wear=record.get("wear",Jobs.outfit(p.identity.personal_items,job.uniform,selected))
			m.employment={"job":job,"team":team,"area":area,"floor":g.map_id,"home":p.here,"next":0.,"task":"","sites":{},"uniform":resolve(g,wear)}
	if id and not m.has("employment"):
		g.note("Unavailable job or team · "+id)
		m.spec=g.behaviour.profile(false)
		m.zone=g.behaviour.zone(m.spec)
	duty(g,p,m.has("employment"))

func duty(g,p,on):
	var m=p.mind
	if p.job or p.order or p.action or p.swim.phase or m.visit:
		m.pending_duty=on
		g.note("Duty will change after this activity")
		return
	if not on and m.has("shift") and g.shop.locking(p):
		m.pending_duty=on
		return
	g.maintenance.cancel(p)
	g.pastimes.stop(p)
	m.erase("pending_duty")
	m.erase("shift")
	m.erase("flow")
	m.plan.clear()
	m.avoid.clear()
	p.direct("Explore")
	p.before_swim={}
	p.styles=[]
	p.role="Guest"
	var look=p.identity.everyday
	m.look="Personal wardrobe"
	if m.has("employment"):
		var work=m.employment
		p.role=work.job.name+" · off duty"
		if on:
			m.shift=work
			work.next=0.
			work.task=""
			p.role=work.job.name
			p.styles=work.job.styles.duplicate()
			p.styles.erase("default")
			look=work.uniform
			m.look="Work wardrobe"
	for style in p.identity.appearance.get("animation_styles",[])+["default"]:
		if style not in p.styles:p.styles.append(style)
	p.refresh()
	p.identity.role_look=look
	p.preview=g.outfits.preview_for(p)
	g.outfits.dress(p,look)
	p.label.text=p.identity.name+" · "+p.role
	m.spec.role=p.role
	m.why="On duty · "+m.shift.area if m.has("shift") else "Free time"
	p.cooldown=.1
	g.changed()

func strength(g,p,o):
	if not p.mind.get("shift"):return 1
	var s=p.mind.shift
	if not s.area:return 1
	if s.floor!=g.map_id:return 0
	if p.floor_id!=g.map_id:return 0
	if not s.sites.has(o.f.id):
		s.sites[o.f.id]=Plan.level(g.world.plan,s.area,o.at)
	return s.sites[o.f.id]

func styles(p):
	var s=p.mind.shift
	return Jobs.styles_for(s.job,s.task)

func reset_node(g,job,id):
	var cfg=job.tasks[id]
	if cfg.lane!="Routine" or not cfg.enabled or cfg.weight<=0:return {}
	var chain=g.behaviour.paths.library.get(id)
	if not chain:return {}
	var node=chain.nodes[chain.start]
	if node.op!="Use" or node.get("condition")!="dirty" or node.get("clear_flag")!="dirty":return {}
	return node

func matches_reset(node,o):
	return o.f.model in node.get("models","").split(",") and node.get("weights",{}).get(o.f.model,100)>0

func reset_task(g,p,o):
	var job=p.mind.shift.job
	for id in job.tasks:
		var node=reset_node(g,job,id)
		if node and matches_reset(node,o):return id
	return ""

func work(g,p):
	var s=p.mind.shift
	var b=g.behaviour
	for t in g.orders.tickets.values():
		if not t.server and t.buyer!=p and not t.failed_servers.has(p) and strength(g,p,t.counter) and g.orders.provider(p,t.rule):
			p.mind.why="Ready for "+t.buyer.identity.name
			p.cooldown=.7
			return
	# Somebody is standing at the till.
	if g.shop.called(p):s.next=maxf(s.next,b.elapsed+6.)
	# Finish a turnover before spending time on optional preparation.
	for id in s.job.tasks:
		var node=reset_node(g,s.job,id)
		if not node:continue
		if g.active_objects.any(func(o):return o.get("work_flags",{}).get("dirty",false) and matches_reset(node,o) and strength(g,p,o)>0 and not g.orders.busy(o)):
			if b.paths.run(b,p,id):
				s.task=id
				s.next=b.elapsed+randf_range(s.job.interval[0],s.job.interval[1])
				return
	# Collect dirty service ware between orders, even during a routine cooldown.
	if g.mess.items or p.mind.get("tray_count",0):
		for id in s.job.tasks:
			var cfg=s.job.tasks[id]
			if not cfg.enabled or cfg.lane!="Routine" or cfg.weight<=0:continue
			var graph=b.paths.library.get(id)
			if not graph or graph.nodes[graph.start].get("arg")!="dishes":continue
			if g.maintenance.possible(p,"dishes") and b.paths.run(b,p,id):
				s.task=id
				return
	var lane="Idle"
	if b.elapsed>=s.next:
		lane="Routine"
		s.next=b.elapsed+randf_range(s.job.interval[0],s.job.interval[1])
	var options=[]
	for current in (["Routine","Idle"] if lane=="Routine" else ["Idle"]):
		for id in s.job.tasks:
			var cfg=s.job.tasks[id]
			if not cfg.enabled or cfg.lane!=current or cfg.weight<=0 or not b.paths.library.has(id):continue
			var chain=b.paths.library[id]
			var first=chain.nodes[chain.start]
			if first.op=="Maintain" and not g.maintenance.possible(p,first.arg,first):continue
			if first.op in ["Use","Find"] and first.get("models",""):
				var models=first.models.split(",")
				# Something to look at need not be anything that can be used.
				if not (g.active_objects if first.op=="Use" else g.world.objects.values()).any(func(o):return o.f.model in models and strength(g,p,o)>0 and not g.orders.busy(o) and b.paths.matches_condition(o,first)):continue
			options.append(id)
		s.task=Jobs.choose(s.job,current,options)
		if s.task and b.paths.run(b,p,s.task):
			p.mind.why=b.paths.library[s.task].name
			return
	if p.here.distance_to(s.home)>1.:p.go(s.home,.6,true)
	p.mind.why="On duty · "+s.area
	p.cooldown=3.

# Keep the current day plus the five-hour window across midnight.
var events=[]
var last_time=-1.

func sync_time(now):
	if now<last_time:events.clear()
	last_time=now
	var cutoff=minf(floor(now/1440.)*1440.,now-300.)
	while events and events.front().time<cutoff:events.pop_front()

func team_key(p):
	var shift=p.mind.get("shift",{})
	if shift:return [p.floor_id,shift.team,shift.job.id]
	return [p.floor_id,"",p.role]

func record(g,p,lane,title):
	sync_time(g.minutes)
	events.append({"time":g.minutes,"team":team_key(p),"lane":lane,"title":title})
