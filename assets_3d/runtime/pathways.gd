extends RefCounted
const Chain=preload("res://chain.gd")
var library={}
var automatic=false

func pick(b,p):
	var m=p.mind
	if m.drink or m.meal or p.before_swim or b.elapsed<m.get("next_chain",0):return false
	var need="entertainment"
	if m.needs:need=m.needs.keys()[0]
	elif p.mind.has("shift"):return false
	elif randf()>.18:return false
	var options=library.keys().filter(func(key):return library[key].need==need)
	if not options:return false
	m.next_chain=b.elapsed+45.
	return run(b,p,options.pick_random())


func reload(root):
	library=Chain.scan(root+"/behaviours",{})

func run(b,p,id):
	if not library.has(id) or p.mind.has("flow") or p==b.g.player or not p.mind or p.job or p.order or p.action or p.swim.phase or p.mind.visit:
		b.g.note("Select a free NPC with a role")
		return false
	var flow=Chain.new()
	flow.start(library,library[id])
	p.mind.flow=flow
	p.direct("Explore")
	p.cooldown=0.
	b.log_event(p,"Started "+flow.doc.name)
	return true

func matches_condition(o,n):
	var flag=n.get("condition","")
	return not flag or o.get("work_flags",{}).get(flag,str(o.f.get("state","")).to_snake_case()==flag)

# Would this step take this object? $ is one from earlier, # a tag, / a folder and @ an activity.
const Labels=preload("res://brochure/activity_library.gd")
func fits(n,o,memory={})->bool:
	var model=o.f.get("model","")
	if not model or n.get("weights",{}).get(model,100)<=0:return false
	for k in Array(n.get("models","").replace(" ","").split(",",false)):
		if k==model or k==o.f.id:return true
		match k[0]:
			"$":if memory.get(k.substr(1))==o.f.id:return true
			"#":if k.substr(1) in Cat.entries.get(model,{}).get("tags",[]):return true
			"/":if Cat.entries.get(model,{}).get("category","").begins_with(k.substr(1)):return true
			"@":if Labels.objects.get(model,{}).get(k.substr(1),{}).get("part","")=="active":return true
	return false
const Cat=preload("res://catalog.gd")
const Graph=preload("res://interactions.gd")

# "sit,read|knit*2-3,stand" as single actions. A bar offers a choice and a star repeats it.
# Whatever is needed to get from one to the next is filled in, and with home the way out as well.
static func unfold(doc:Dictionary,variant:String,arg:String,state:="",stock:={},home:=false)->Array:
	var out:=[]
	var at:String=doc.start
	for word in arg.replace(" ","").split(",",false):
		var times:PackedStringArray=word.get_slice("*",1).split("-") if "*" in word else PackedStringArray(["1"])
		for i in randi_range(int(times[0]),int(times[-1])):
			var able:=Array(word.get_slice("*",0).split("|")).filter(func(k):return doc.actions.has(k) and Graph.offered(Graph.beat(doc,"actions",k,variant),variant))
			if able.is_empty():return []
			# Of a choice, what can be done from here comes first.
			var here:=able.filter(func(k):return Graph.beat(doc,"actions",k,variant).from==at)
			if able.size()>1:
				if here:able=here
				var free:=able.filter(func(k):return not Graph.blocked(Graph.beat(doc,"actions",k,variant),state,stock,false))
				if free:able=free
				if able.size()>1 and out:able.erase(out.back())
			var key:String=able.pick_random()
			var step:=Graph.beat(doc,"actions",key,variant)
			if step.from!=at:
				var way:=Graph.route(doc,variant,at,step.from,true)
				if way.is_empty():return []
				out.append_array(way)
			out.append(key)
			at=step.to
	if home and at!=doc.start:out.append_array(Graph.route(doc,variant,at,doc.start,true))
	return out

# How long each of them goes on, for the ones that can.
static func spans(doc:Dictionary,variant:String,steps:Array)->Array:
	return steps.map(func(k):
		var span:Array=Graph.beat(doc,"actions",k,variant).get("repeat_seconds",[])
		return randf_range(span[0],span[1]) if span else 0.)

func targets(b,p,n,f):
	var pool=b.g.active_objects if n.op=="Use" and not f.doc.get("style","") else b.g.world.objects.values()
	var choices=[]
	for o in pool:
		var model=o.f.get("model","")
		if not model:continue
		if not fits(n,o,f.memory):continue
		if not matches_condition(o,n) or not b.g.schedule.welcome(p,o):continue
		if p.mind.has("shift") and not b.g.shifts.strength(b.g,p,o):continue
		choices.append(o)
	# Somebody at a pastime stays with it, unless what they want is only to be had elsewhere.
	if b.g.pastimes.at_it(p):
		var near=choices.filter(func(o):return b.g.pastimes.strength(p,o)>0)
		choices=near if near else choices.filter(func(o):return o.at.distance_to(p.here)<30.)
	if n.get("ordered",false):
		choices.sort_custom(func(a,c):return str(a.f.get("variant","")).naturalnocasecmp_to(str(c.f.get("variant","")))<0)
		var i=f.visits[f.doc.id+"/"+f.at]-1
		return choices.slice(i,i+1)
	var ranked=[]
	for o in choices:
		var score=p.here.distance_to(o.at)-b.influence(p,o.at)+randf_range(0.,6.)
		score-=8.*log(n.get("weights",{}).get(o.f.model,100)*.01)
		if b.outside.get(o.f.id,false):score+=b.g.weather*2
		if o.f.id==f.memory.get("last"):score+=12
		if p.mind.has("shift"):score-=6.*b.g.shifts.strength(b.g,p,o)
		elif b.g.pastimes.at_it(p):score-=3.*b.g.pastimes.strength(p,o)
		ranked.append([score,o])
	ranked.sort_custom(func(a,c):return a[0]<c[0])
	return ranked.map(func(pair):return pair[1])

func tick(b,p):
	var m=p.mind
	var f=m.flow
	var g=b.g
	p.cooldown=.1
	if f.waiting and f.goal=="Beckon":
		# Waiting for somebody to come over and join in.
		if b.elapsed<f.until:
			p.cooldown=f.until-b.elapsed
			return
		var arg:String=f.doc.nodes[f.at].arg
		var with=g.pastimes.mate(p)
		if with!=null and g.pastimes.scene(p,arg,[p,with]):f.goal=p.job.sequence.back()
		elif with==null and b.elapsed<f.memory.patience and g.pastimes.beckon(p)!=null:f.until=b.elapsed+.8
		else:f.advance(false)
		if f.waiting:return
	elif f.waiting:
		if b.elapsed<f.until:
			# Nothing to think about till then. Leave the turn to somebody else.
			p.cooldown=f.until-b.elapsed
			return
		var ok=f.done
		if f.goal=="Maintain":
			var result=g.maintenance.resume(p)
			if result==null:return
			ok=result
		match f.goal:
			"hunger":ok=m.meal!=""
			"thirst","toilet":ok=not m.needs.has(f.goal)
			"eat":ok=not m.meal and not m.needs.has("hunger")
			"Move":ok=p.here.distance_to(f.memory.destination)<3.
			"Stroll":
				if g.pastimes.strolling(p,f):return
				ok=true
			"Offer":
				if g.rounds.carry_on(p,f):return
				ok=true
		var step=f.doc.nodes[f.at]
		if ok and step.op=="Use":
			var item=g.world.objects.get(f.memory.get("last"))
			if item:
				for key in ["set_flag","clear_flag"]:
					if step.get(key,""):
						if not item.has("work_flags"):item.work_flags={}
						item.work_flags[step[key]]=key=="set_flag"
		f.advance(ok)
		if g.pastimes.of(p).has("call"):
			# Leave off here. They are wanted.
			m.erase("flow")
			return
	for i in 12:
		if not f.at:
			g.maintenance.cancel(p,true)
			m.erase("flow")
			m.why="Chain failed" if f.failed else "Chain finished"
			b.log_event(p,m.why)
			p.cooldown=2.
			if g.pastimes.at_it(p):
				# Straight on to the next thing, with a moment to look round first.
				m.why=g.pastimes.of(p).party.def.name
				p.cooldown=randf_range(.3,1.6)
			return
		var current=f.doc.nodes[f.at]
		if current.get("interrupt",false) and m.needs:
			g.maintenance.cancel(p)
			m.erase("flow")
			b.log_event(p,"Stopped for a need")
			return
		var n=f.step(m.traits,g.weather,m.needs,p.stock())
		m.why=f.note
		b.log_event(p,f.note)
		if not n:continue
		var arg=n.get("arg","")
		f.done=false
		f.goal=n.op
		f.until=0.
		var launched=false
		var success=false
		match n.op:
			"Maintain":launched=g.maintenance.begin(p,n)
			"Wait":
				f.until=b.elapsed+randf_range(n.get("seconds",3),maxf(n.get("seconds",3),n.get("longest",0)))
				f.done=true
				launched=true
			"Service":
				if arg in ["eat","hunger","thirst","toilet"]:
					if arg!="eat":b.flag(p,arg)
					var choices=b.candidates(p,arg)
					if n.get("models",""):
						var models=n.models.replace(" ","").split(",")
						choices=choices.filter(func(item):return item.o.f.model in models and n.get("weights",{}).get(item.o.f.model,100)>0)
						for item in choices:item.distance-=8.*log(n.get("weights",{}).get(item.o.f.model,100)*.01)
						choices.sort_custom(func(a,c):return a.distance<c.distance)
					f.goal=arg
					if arg!="eat" or m.meal:launched=b.service(p,arg,choices)
			"Find","Use":
				for o in targets(b,p,n,f):
					if n.op=="Use":
						var previous=p.styles
						if f.doc.get("style",""):p.styles=[f.doc.style]+previous
						if m.has("shift"):p.styles=g.shifts.styles(p)+p.styles
						var started=g.interact(p,o,"",true)
						p.styles=previous
						if not started:continue
						if p.job and arg.strip_edges():
							p.job.scripted=true
							p.job.sequence=unfold(p.job.doc,p.job.variant,arg,o.f.get("state",""),p.stock(),g.pastimes.has(p))
							p.job.lasting=spans(p.job.doc,p.job.variant,p.job.sequence) if g.pastimes.has(p) else []
							if p.job.sequence:f.goal=p.job.sequence.back()
							# This one does not have any of that. Let them do whatever it does have.
							elif g.pastimes.has(p):p.job.scripted=false
						launched=true
					f.memory[n.get("remember","last")]=o.f.id
					success=true
					f.memory.last=o.f.id
					f.memory.look=o.at
					break
			"Move":
				var o=g.world.objects.get(f.memory.get(arg if arg else "last"))
				if o:
					f.memory.destination=o.at
					launched=p.go(o.at,2.) or p.here.distance_to(o.at)<3.
			"Activity" when arg.contains(" "):
				launched=g.pastimes.scene(p,arg,[p])
				if launched:f.goal=p.job.sequence.back()
			"Activity":
				var clip=g.clip(p.styles,"object",arg)
				if clip:
					var keys=clip.actions.keys().filter(func(k):return clip.actions[k].from==clip.start)
					if keys:launched=g.activity(p,arg,keys.pick_random(),true)
			"Act":
				var clip=g.clip(([f.doc.style] if f.doc.get("style","") else [])+p.styles,"prop",Array(arg.get_slice(" ",0).split("|")).pick_random())
				if clip and not p.held:
					g.pastimes.face(p,arg.get_slice(" ",1),f)
					p.halt()
					p.action=clip.duplicate(true)
					p.clock=0.
					f.done=true
					launched=true
			"Stroll":launched=g.pastimes.stroll(p,f)
			"Creature":
				launched=g.animals.play(p,arg.get_slice(" ",0),arg.get_slice(" ",1).split("|",false) if arg.contains(" ") else PackedStringArray())
				f.done=launched
			"Offer":launched=g.rounds.start(p,f)
			"Spot":
				launched=g.pastimes.at_spot(p,arg)
				if launched:f.goal=p.job.sequence.back()
			"Share":
				var with=g.pastimes.mate(p)
				if with==null and g.pastimes.beckon(p)!=null:
					f.goal="Beckon"
					f.memory.patience=b.elapsed+30.
					m.why="Calling somebody over"
					launched=true
				else:
					launched=with!=null and g.pastimes.scene(p,arg,[p,with])
					if launched:f.goal=p.job.sequence.back()
			"Place":
				var made=g.pastimes.put(p,arg)
				if made:
					f.memory[n.get("remember","last")]=made.f.id
					f.memory.last=made.f.id
					f.memory.look=made.at
					success=true
			"Swim" when g.pastimes.has(p):
				launched=g.pastimes.swim(p,arg)
				f.done=launched
			"Swim":
				var lane=b.pool_choice(p,false,null,true)
				if lane and p.swim.start(p,lane):
					b.change_for_pool(p)
					launched=true
					f.done=true
			"Duty":
				launched=g.orders.has_shift(p)
				f.done=launched
			"Change":
				var key=arg.get_slice(" ",1)
				match arg.get_slice(" ",0):
					"clear":b.clear(p,key)
					"flag":b.flag(p,key)
					"drop":
						for prop in p.bag:
							if prop.asset==key:
								g.world.drop(prop,g.world.ground(p.here+Vector2(randf_range(-.3,.3),.4)))
								p.take(key)
								break
					"take":p.take(key)
					"give":
						if g.Props.assets.has(key):p.receive(key)
						else:
							f.advance(false)
							continue
					"dress":b.change_back(p)
					_:
						f.advance(false)
						continue
				f.advance(true)
				continue
		if launched:
			f.waiting=true
			return
		f.advance(success)
