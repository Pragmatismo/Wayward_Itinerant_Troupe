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
		if g.people.any(func(a):return a.identity.get("resident")==key):continue
		var r=doc.people[f.id]
		var design=r.appearance.duplicate(true)
		if not g.behaviour.People.A.valid(design):
			push_warning("Invalid map character "+r.name)
			continue
		var at=Plan.points(f)[0]
		var p=g.spawn_actor({"resident":key,"name":r.name,"model":design.model,"appearance":design,"style":"default","role_spawn":true},at)
		if not p:continue
		p.rotation_degrees.y=f.get("rotation",0)
		var role="staff/"+r.job if r.staff and r.job else ("staff" if r.staff else "guest")
		g.behaviour.assign(p,role,"",f.id)
		p.identity.personal_items=r.get("personal",{})
		var wardrobe=g.outfits
		var selected={}
		for slot in wardrobe.catalogue:
			if wardrobe.catalogue[slot].any(func(item):return item[2]==r.wear.get(slot)):selected[slot]=r.wear[slot]
		var look=wardrobe.book.resolve_recipe(Jobs.Rules.recipe(selected),wardrobe.library.items,wardrobe.attached_ids,wardrobe.jewel_ids)
		if look:
			p.identity.role_look=look
			p.identity.everyday=look
			wardrobe.dress(p,look)
			p.mind.look="Map wardrobe"
		if not r.staff or not definitions.has(r.job):continue
		var job=Jobs.resolve(definitions,definitions[r.job])
		if not job:continue
		var area=""
		for name in doc.get("overlays",{}):
			if r.team and doc.overlays[name].get("team_id")==r.team:area=name
		p.mind.shift={"job":job,"team":r.team,"area":area,"home":at,"next":0.,"task":"","sites":{}}
		p.role=job.name
		p.label.text=r.name+" · "+job.name
		for parent in Jobs.lineage(definitions,definitions[r.job]):
			p.mind.spec.groups.append("staff/"+parent)
		p.mind.why="On duty · "+area
		p.cooldown=.1
	g.chosen=previous

func strength(g,p,o):
	if not p.mind.get("shift"):return 1
	var s=p.mind.shift
	if not s.area:return 1
	if p.floor_id!=g.map_id:return 0
	if not s.sites.has(o.f.id):
		s.sites[o.f.id]=Plan.level(g.world.plan,s.area,o.at)
	return s.sites[o.f.id]

func styles(p):
	var s=p.mind.shift
	return Jobs.styles_for(s.job,s.task)

func work(g,p):
	var s=p.mind.shift
	var b=g.behaviour
	for t in g.orders.tickets.values():
		if not t.server and t.buyer!=p and strength(g,p,t.counter) and g.orders.provider(p,t.rule):
			p.mind.why="Ready for "+t.buyer.identity.name
			p.cooldown=.7
			return
	var lane="Idle"
	if b.elapsed>=s.next:
		lane="Routine"
		s.next=b.elapsed+randf_range(s.job.interval[0],s.job.interval[1])
	var options=[]
	for id in s.job.tasks:
		var cfg=s.job.tasks[id]
		if not cfg.enabled or cfg.lane!=lane or not b.paths.library.has(id):continue
		var chain=b.paths.library[id]
		var first=chain.nodes[chain.start]
		if first.op in ["Use","Find"] and first.get("models",""):
			var models=first.models.split(",")
			if not g.active_objects.any(func(o):return o.f.model in models and strength(g,p,o)>0 and not g.orders.busy(o) and b.paths.matches_condition(o,first)):continue
		options.append(id)
	s.task=Jobs.choose(s.job,lane,options)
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
