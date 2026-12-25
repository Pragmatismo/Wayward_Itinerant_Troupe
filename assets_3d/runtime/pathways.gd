extends RefCounted
const Chain=preload("res://chain.gd")
var library={}
var automatic=false

func pick(b,p):
	var m=p.mind
	if m.drink or m.meal or p.before_swim or b.elapsed<m.get("next_chain",0):return false
	var need="entertainment"
	if m.needs:need=m.needs.keys()[0]
	elif b.g.orders.has_shift(p):return false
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

func targets(b,p,n,f):
	var models=Array(n.get("models","").replace(" ","").split(",",false))
	var pool=b.g.active_objects if n.op=="Use" and not f.doc.get("style","") else b.g.world.objects.values()
	var choices=[]
	for o in pool:
		var model=o.f.get("model","")
		if not model:continue
		var kit=b.g.World.Cat.entries.get(model,{})
		var match_item=model in models or o.f.id in models
		for k in models:
			if k.begins_with("$") and f.memory.get(k.substr(1))==o.f.id:match_item=true
			if k.begins_with("#") and k.substr(1) in kit.get("tags",[]):match_item=true
			if k.begins_with("/") and kit.get("category","").begins_with(k.substr(1)):match_item=true
		if not match_item or n.get("weights",{}).get(model,100)<=0:continue
		if not matches_condition(o,n) or not b.g.schedule.welcome(p,o):continue
		if p.mind.has("shift") and not b.g.shifts.strength(b.g,p,o):continue
		choices.append(o)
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
		ranked.append([score,o])
	ranked.sort_custom(func(a,c):return a[0]<c[0])
	return ranked.map(func(pair):return pair[1])

func tick(b,p):
	var m=p.mind
	var f=m.flow
	var g=b.g
	p.cooldown=.1
	if f.waiting:
		if b.elapsed<f.until:return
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
		var step=f.doc.nodes[f.at]
		if ok and step.op=="Use":
			var item=g.world.objects.get(f.memory.get("last"))
			if item:
				for key in ["set_flag","clear_flag"]:
					if step.get(key,""):
						if not item.has("work_flags"):item.work_flags={}
						item.work_flags[step[key]]=key=="set_flag"
		f.advance(ok)
	for i in 12:
		if not f.at:
			g.maintenance.cancel(p,true)
			m.erase("flow")
			m.why="Chain failed" if f.failed else "Chain finished"
			b.log_event(p,m.why)
			p.cooldown=2.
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
							p.job.sequence=Array(arg.replace(" ","").split(",",false))
							if p.job.sequence:f.goal=p.job.sequence.back()
						launched=true
					f.memory[n.get("remember","last")]=o.f.id
					success=true
					f.memory.last=o.f.id
					break
			"Move":
				var o=g.world.objects.get(f.memory.get(arg if arg else "last"))
				if o:
					f.memory.destination=o.at
					launched=p.go(o.at,2.) or p.here.distance_to(o.at)<3.
			"Activity":
				var clip=g.clip(p.styles,"object",arg)
				if clip:
					var keys=clip.actions.keys().filter(func(k):return clip.actions[k].from==clip.start)
					if keys:launched=g.activity(p,arg,keys.pick_random(),true)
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
