extends RefCounted
## Food somebody has cooked. The cook works through a dish with whatever is in their zone and
## leaves the plates on a prep bench. Waiters carry them out to the buffet, bar staff take one
## when there is an order, and guests help themselves. Every plate is a real one, on a real spot.
##
## What can be cooked, with what, and where plates go are in kitchen.json.
const Layers=preload("res://layers.gd")
const Plan=preload("res://plan.gd")
const Attach=preload("res://attachments.gd")
const Props=preload("res://prop_library.gd")
# What the clips were drawn with: a plate either side of whoever is standing there.
const SPOT=.15
const LIFTS=["collect","collect_two","take_plate"]
const PUTS=["plate_up","put_out","top_up"]
var g
var rules:={}
var shelves:={}
# Plates by fixture, for every floor that has been seen.
var kept:={}
var used:={}
var wait:=0.
var count:={"cooked":0,"dishes":{},"carried":0,"bar":0,"served":0,"eaten":0,"thrown":0}

func setup(game):
	g=game
	var data=JSON.parse_string(Layers.text(g.base+"/kitchen.json"))
	rules=data if data is Dictionary else {}

func say(p,kind:String,dish:=""):
	var list:Array=rules.get("talk",{}).get(kind,[])
	if not list or randf()<.35:return
	var text:String=list.pick_random().replace("{dish}",dish)
	g.speech.say(p,text[0].to_upper()+text.substr(1),2.6)

# --- Places for plates ------------------------------------------------------

func floor_changed():
	shelves.clear()
	for o in g.active_objects:
		var rule:Dictionary=rules.get("surfaces",{}).get(o.f.get("model",""),{})
		if not rule:continue
		var id:String=o.f.id
		if not kept.has(id):kept[id]=[]
		var s:={"o":o,"role":rule.role,"holds":int(rule.get("holds",0)),"plates":kept[id],"spots":[]}
		if rule.has("spots"):
			for at in rule.spots.get(o.f.get("variant",""),rule.spots.get(o.f.get("state",""),[])):
				var spot:=Vector3(at[0],rule.height,at[1])
				if clear(o,spot):s.spots.append(spot)
		s.plates=s.plates.filter(func(p):return s.holds>0 or p.spot in s.spots)
		kept[id]=s.plates
		shelves[id]=s
		for plate in s.plates:
			plate.erase("held")
			show(s,plate)
		flag(s)

# Somebody may have stood a crate of vegetables there already.
func clear(o,spot:Vector3)->bool:
	var at:Vector3=o.node.transform*spot
	for other in g.world.objects.values():
		if not other.prop or absf(other.node.position.y-at.y)>.12:continue
		var box:AABB=other.node.get_aabb()
		var reach:=maxf(box.size.x,box.size.z)*.5
		if Vector2(other.node.position.x-at.x,other.node.position.z-at.z).length()<reach+.12:return false
	return true

func show(s:Dictionary,plate:Dictionary):
	if s.holds>0:return
	if is_instance_valid(plate.get("node")):plate.node.queue_free()
	plate.node=g.mess.mesh(g.world,"plated_meal|"+plate.variant+"|Default",s.o.node.transform*plate.spot)
	plate.node.rotation.y=s.o.node.rotation.y

func flag(s:Dictionary):
	if not s.o.has("work_flags"):s.o.work_flags={}
	s.o.work_flags.cooked=not loose(s).is_empty()

# Plates nobody has their hand on.
func loose(s:Dictionary)->Array:return s.plates.filter(func(p):return not p.has("held"))
func hot(plate:Dictionary)->bool:return not plate.get("plain",false) and g.minutes-plate.made<float(rules.get("hot_minutes",150))
func stale(plate:Dictionary)->bool:return g.minutes-plate.made>float(rules.get("keep_minutes",360))
func free_spots(s:Dictionary)->Array:
	return s.spots.filter(func(at):return not s.plates.any(func(p):return p.spot==at) and not s.get("saved",{}).values().has(at))
func room(s:Dictionary)->int:return s.holds-s.plates.size() if s.holds>0 else free_spots(s).size()

func add(s:Dictionary,plate:Dictionary):
	s.plates.append(plate)
	show(s,plate)
	flag(s)

func lose(s:Dictionary,plate:Dictionary):
	s.plates.erase(plate)
	if is_instance_valid(plate.get("node")):plate.node.queue_free()
	plate.erase("node")
	plate.erase("held")
	flag(s)

# Is there a cooked meal here for anybody who is hungry?
func serves(o)->bool:
	var s:Dictionary=shelves.get(o.f.id,{})
	return s and s.role=="buffet" and s.holds==0 and loose(s).any(func(p):return not stale(p))
func treat(o)->float:
	var s:Dictionary=shelves.get(o.f.id,{})
	return 5. if s and s.role=="buffet" and loose(s).any(func(p):return hot(p)) else 0.

# A helping of whatever has been put in the bain-marie, best first. Otherwise what the pans say.
func helping(o)->Dictionary:
	var s:Dictionary=shelves.get(o.f.id,{})
	if s and s.holds>0:
		var list:=loose(s)
		if list:
			list.sort_custom(hotter)
			var plate:Dictionary=list[0]
			lose(s,plate)
			return plate
	var list:Array=rules.get("house",{}).get(o.f.get("model",""),{}).get(o.f.get("state",""),[])
	return {"variant":list.pick_random()} if list else {}

# --- Hands on plates --------------------------------------------------------

# Where a spot is for somebody standing at one of the fixture's places.
static func seen_from(s:Dictionary,slot:Transform3D,spot:Vector3)->Vector3:return slot.affine_inverse()*spot
func place_of(session)->Transform3D:return g.Session.Ensemble.transform(session.doc.slots[session.slot][session.doc.roles[0]])

# Move one thing in a clip from where it was drawn to where it really is. Whatever is close to
# that spot moves with it, so the hand still arrives with the plate.
static func slide(prop:Dictionary,from:Vector3,to:Vector3):
	for row in prop["keys"]:
		if row[1]!="stage" or row[3]<-5.:continue
		var at:=Vector3(row[2],row[3],row[4])
		var w:=clampf(1.-at.distance_to(from)/.5,0.,1.)
		at+=(to-from)*smoothstep(0.,1.,w)
		row[2]=at.x
		row[3]=at.y
		row[4]=at.z

static func own(doc:Dictionary)->Dictionary:
	var out:=doc.duplicate(true)
	for a in out.actions.values():
		if a.get("asks",false):
			for key in ["gives","consumes"]:a.erase(key)
	return out

# Called as an action is about to start. False if there turns out to be nothing there.
func ready(s,key:String)->bool:
	if key not in LIFTS and key not in PUTS and key!="dish_up":return true
	if not s.obj or not s.obj.get("f",{}).has("id") or not shelves.has(s.obj.f.id):return true
	var shelf:Dictionary=shelves[s.obj.f.id]
	var p=s.leader
	s.doc=own(s.doc)
	s.ensemble.doc=s.doc
	var props:Array=s.doc.actions[key].get("props",{}).get("guest",[])
	var meals:=props.filter(func(x):return x.asset=="plated_meal")
	var slot:=place_of(s)
	if key=="dish_up":
		s.plates=[helping(s.obj)] if not s.plates else s.plates
		if s.plates[0].is_empty():s.plates=[]
		else:for x in meals:x.variant=s.plates[0].variant
		return true
	if key in LIFTS:
		var want:=2 if key=="collect_two" else 1
		var list:Array=s.plates if s.plates else near(shelf,slot).slice(0,want)
		if list.size()<want:return false
		list.sort_custom(func(a,b):return seen_from(shelf,slot,a.spot).x<seen_from(shelf,slot,b.spot).x)
		s.plates=list
		for i in list.size():
			var drawn:=drawn_at(meals[i])
			meals[i].variant=list[i].variant
			slide(meals[i],drawn,seen_from(shelf,slot,list[i].spot))
			list[i].held=p
			if is_instance_valid(list[i].get("node")):list[i].node.hide()
		flag(shelf)
		return true
	# Putting down. One spot each, saved until the plate is on it.
	var hands:Array=p.bag.filter(func(x):return x.asset=="plated_meal") if key!="plate_up" else [{}]
	if shelf.holds>0:
		for i in mini(meals.size(),hands.size()):meals[i].variant=hands[i].variant
		if hands.size()<2:drop_second(s.doc.actions[key])
		return true
	var spots:=free_spots(shelf)
	var saved:Dictionary=shelf.get("saved",{}).get(p,{}) if shelf.get("saved",{}).get(p) is Dictionary else {}
	spots.sort_custom(func(a,b):return absf(seen_from(shelf,slot,a).x)<absf(seen_from(shelf,slot,b).x))
	spots=spots.slice(0,mini(hands.size(),meals.size() if key!="plate_up" else 1))
	if spots.is_empty():return false
	spots.sort_custom(func(a,b):return seen_from(shelf,slot,a).x<seen_from(shelf,slot,b).x)
	s.spots=spots
	if key!="plate_up" and spots.size()<2:drop_second(s.doc.actions[key])
	for i in spots.size():
		slide(meals[i],drawn_at(meals[i],true),seen_from(shelf,slot,spots[i]))
		if key!="plate_up":meals[i].variant=hands[i].variant
	return true

static func drop_second(action:Dictionary):
	var props:Array=action.props.guest
	var plates:=props.filter(func(x):return x.asset in ["plated_meal","dining_plate"])
	for i in plates.size():if plates[i]["keys"].any(func(row):return row[9]>0) and not plates[i]["keys"].any(func(row):return row[8]>0):props.erase(plates[i])

# Where a clip picks its plate up, or where it leaves it.
static func drawn_at(prop:Dictionary,last:=false)->Vector3:
	var rows:Array=prop["keys"].filter(func(r):return r[3]>-5.)
	var r:Array=rows[-1] if last else rows[0]
	return Vector3(r[2],r[3],r[4])

# Hot before cold, and whatever has been waiting longest first.
func hotter(a:Dictionary,b:Dictionary)->bool:return a.made<b.made if hot(a)==hot(b) else hot(a)

# The plates somebody standing there can reach.
func near(shelf:Dictionary,slot:Transform3D)->Array:
	var list:=loose(shelf).filter(func(p):return shelf.holds>0 or absf(seen_from(shelf,slot,p.spot).x)<.5)
	list.sort_custom(hotter)
	return list

func completed(p,s,key:String):
	if not s.obj or not s.obj.get("f",{}).has("id"):return
	var shelf:Dictionary=shelves.get(s.obj.f.id,{})
	if shelf and key in LIFTS and s.plates:
		var taken:Array=s.plates
		s.plates=[]
		for plate in taken:lose(shelf,plate)
		if key=="take_plate" or not g.maintenance.rounds.has(p):
			hold(p,taken[0])
			if key=="take_plate":
				p.mind.plate=stamp(taken[0])
				count.served+=1
		else:
			for plate in taken:hold(p,plate)
			g.maintenance.rounds[p].plates=taken
	elif shelf and key in ["put_out","top_up"] and g.maintenance.rounds.has(p):
		var r:Dictionary=g.maintenance.rounds[p]
		var out:Array=r.get("plates",[])
		for i in out.size():
			p.take("plated_meal")
			if shelf.holds>0:out[i].spot=Vector3.ZERO
			elif i<s.spots.size():out[i].spot=s.spots[i]
			else:continue
			add(shelf,out[i])
			count.carried+=1
		r.plates=[]
	if g.maintenance.rounds.has(p):
		var r:Dictionary=g.maintenance.rounds[p]
		if r.has("dish") and key==r.get("last",""):cooked_step(p,r,s,key)

# Somebody was called away with a hand on it.
func let_go(s):
	for plate in s.plates:
		plate.erase("held")
		if is_instance_valid(plate.get("node")):plate.node.show()
	if s.plates and s.obj and shelves.has(s.obj.get("f",{}).get("id","")):flag(shelves[s.obj.f.id])
	s.plates=[]

func hold(p,plate:Dictionary):p.receive("plated_meal",plate.variant)
func stamp(plate:Dictionary)->Dictionary:return {"variant":plate.variant,"dish":plate.get("dish",""),"good":plate.has("made") and hot(plate),"who":plate.get("who",""),"id":plate.get("id","")}

# --- Eating it --------------------------------------------------------------

# From a hatch, a counter or a waiter's hands.
func dished(buyer,plate:Dictionary):
	if not buyer.mind or not plate:return
	buyer.mind.plate=stamp(plate)
	if plate.has("made"):count.served+=1

func ate(p):
	if not p.mind.has("plate"):return
	var plate:Dictionary=p.mind.plate
	p.mind.erase("plate")
	if not plate.good:return
	count.eaten+=1
	var about:={"topic":"food","dish":plate.dish,"food":plate.dish.trim_prefix("a ")}
	if plate.who:about.who=plate.who
	g.feelings.moment(p,"positive","enjoyed %s, properly cooked"%plate.dish,"",about)

# --- Cooking ----------------------------------------------------------------

func inside(p,o)->bool:return g.shifts.strength(g,p,o)>0
func mine(p,role:String)->Array:return shelves.values().filter(func(s):return s.role==role and is_instance_valid(s.o.node) and inside(p,s.o))

# Everything in the zone that can do one step, least used first.
func stations(p,step:String)->Array:
	var out:=[]
	for way in rules.get("can",{}).get(step,[]):
		var keys:Array=Array(way[1].split(","))
		for o in g.active_objects:
			if o.f.get("model","")!=way[0] or not inside(p,o):continue
			var doc:Dictionary=g.graph_for(p,o)
			if doc and keys.all(func(k):return doc.actions.has(k)):out.append([o,keys])
		if out:break
	out.sort_custom(func(a,b):return used.get(a[0].f.id,-1.)+p.here.distance_to(a[0].at)*.4<used.get(b[0].f.id,-1.)+p.here.distance_to(b[0].at)*.4)
	return out

func now()->String:
	var t:=fposmod(g.minutes,1440.)
	return "morning" if t>=300. and t<660. else "afternoon" if t>=660. and t<1020. else "evening" if t>=1020. and t<1320. else "night"

func menu(p)->Array:
	var out:=[]
	for name in rules.get("dishes",{}):
		var d:Dictionary=rules.dishes[name]
		if d.has("when") and now() not in d.when.split(" "):continue
		if d.steps.all(func(step):return not stations(p,step).is_empty()):out.append(name)
	var proper:=out.filter(func(n):return not rules.dishes[n].get("last",false))
	return proper if proper else out

func can_cook(p)->bool:
	var benches:=mine(p,"pass")
	if not benches:return false
	var plates:=0
	var space:=0
	for s in benches:
		plates+=s.plates.size()
		space+=room(s)
	if space<2 or plates>=int(rules.get("enough",10)):return false
	# No sense in cooking for a hotel three times the size.
	var waiting:=0
	for s in shelves.values():waiting+=s.plates.filter(func(x):return hot(x)).size()
	var spare:Array=rules.get("spare",[8,.5])
	var guests:int=g.people.filter(func(a):return a.floor_id==g.map_id and a.mind and not a.mind.has("shift")).size()
	return waiting<spare[0]+spare[1]*guests and not menu(p).is_empty()

func cook(p,r:Dictionary)->bool:
	var list:=menu(p)
	if not list or not can_cook(p):return false
	# Not the same again, and not what is already sitting there.
	var score:={}
	for name in list:
		score[name]=randf()*2.-(3. if name==p.mind.get("last_dish","") else 0.)
		for s in shelves.values():score[name]-=.35*s.plates.filter(func(x):return x.get("dish","")==name).size()
	list.sort_custom(func(a,b):return score[a]>score[b])
	r.dish=list[0]
	p.mind.last_dish=r.dish
	var d:Dictionary=rules.dishes[r.dish]
	r.steps=[]
	for step in rules.get("before",{}):if randf()<rules.before[step] and stations(p,step):r.steps.append(step)
	for step in d.steps:
		for i in (int(d.makes) if step=="plate" else 1):r.steps.append(step)
	for step in rules.get("after",{}):if randf()<rules.after[step] and stations(p,step):r.steps.append(step)
	r.made=0
	r.tries=0
	r.pots=[]
	r.phase="cook"
	r.until=g.behaviour.elapsed+420.
	say(p,"start",r.dish)
	return next_step(p,r)!=false

# True or null once they are on their way. False when it cannot be done at all.
func next_step(p,r:Dictionary):
	while r.steps:
		var step:String=r.steps[0]
		var d:Dictionary=rules.dishes[r.dish]
		var list:=stations(p,step)
		if step=="unload" and r.has("oven"):list=list.filter(func(x):return x[0].f.id==r.oven)
		if step=="plate":list=list.filter(func(x):return room(shelves[x[0].f.id])>0)
		if not list:
			if step in d.steps and step!="plate":return false
			r.steps.pop_front()
			continue
		for way in list.slice(0,5):
			var o:Dictionary=way[0]
			var point:=""
			if step=="plate":point=beside(p,o,free_spots(shelves[o.f.id]))
			if not g.interact(p,o,point,true):continue
			var s=p.job
			s.doc=dressed(s.doc,d)
			s.ensemble.doc=s.doc
			s.scripted=true
			s.sequence=way[1].duplicate()
			s.lasting=way[1].map(func(k):
				var span:Array=s.doc.actions[k].get("repeat_seconds",[])
				return randf_range(span[0],span[1]) if span else 0.)
			r.last=way[1][-1]
			r.at=o.f.id
			r.ok=false
			p.mind.why={"wash":"Washing hands","fetch":"Fetching ingredients","unload":"Taking %s out","plate":"Plating up %s","clean":"Washing up"}.get(step,"Cooking %s").replace("%s",d.get("called",r.dish))
			return true
		# Somebody else is using it.
		r.tries+=1
		p.cooldown=1.
		return null if r.tries<40 else false
	return false

# The place at a bench that is nearest to somewhere to put a plate.
func beside(p,o,spots:Array)->String:
	var doc:Dictionary=g.graph_for(p,o)
	var best:=""
	var least:=INF
	for id in doc.slots:
		var slot:Transform3D=g.Session.Ensemble.transform(doc.slots[id][doc.roles[0]])
		for at in spots:
			var d:float=absf((slot.affine_inverse()*at).x)+p.here.distance_to(Vector2((o.node.transform*slot.origin).x,(o.node.transform*slot.origin).z))*.02
			if d<least:
				least=d
				best=id
	return best

# The right thing in the pan.
func dressed(doc:Dictionary,d:Dictionary)->Dictionary:
	var out:=own(doc)
	for a in out.actions.values():
		for x in a.get("props",{}).get("guest",[]):
			match x.asset:
				"plated_meal":x.variant=d.plate
				"frying_pan":x.variant=d.get("pan","Vegetables" if x.variant!="Empty" else "Empty")
				"roasting_tray":x.variant=d.get("tray",x.variant)
				"mixing_bowl":x.variant=d.get("bowl",x.variant)
				"groceries":x.variant=d.get("from",x.variant)
	return out

func cooked_step(p,r:Dictionary,s,key:String):
	var step:String=r.steps.pop_front() if r.steps else ""
	r.ok=true
	r.tries=0
	used[s.obj.f.id]=g.behaviour.elapsed
	var d:Dictionary=rules.dishes[r.dish]
	if step!="fetch":p.take("groceries")
	match step:
		"fetch":p.receive("groceries",d.get("from",""))
		"roast":r.oven=s.obj.f.id
		"simmer","fry","unload":
			if s.obj.f.model=="four_hob_range":leave_on_hob(r,s.obj,step,d)
			if step=="simmer":say(p,"taste")
		"plate":
			clear_hob(r)
			var shelf:Dictionary=shelves.get(s.obj.f.id,{})
			if shelf and s.spots:
				var who:Dictionary=g.register.of(p)
				add(shelf,{"variant":d.plate,"dish":r.dish,"made":g.minutes,"spot":s.spots[0],"plain":d.get("plain",false),"who":who.get("first",""),"id":who.get("id","")})
				r.made+=1
				count.cooked+=1
				if not r.steps or r.steps[0]!="plate":
					count.dishes[r.dish]=count.dishes.get(r.dish,0)+1
					g.shifts.record(g,p,"Routine","Dishes cooked")
					g.behaviour.log_event(p,"Cooked "+r.dish)
					say(p,"ready")

# It stays on the heat until it is wanted.
func leave_on_hob(r:Dictionary,o,step:String,d:Dictionary):
	var what:Array={"simmer":["stockpot|Default|Default",Vector3(-.215,.935,.186)],"fry":["frying_pan|"+d.get("pan","Vegetables")+"|Default",Vector3(.215,.935,.186)],"unload":["roasting_tray|"+d.get("tray","Roast")+"|Default",Vector3(0,.935,.15)]}[step]
	var node=g.mess.mesh(g.world,what[0],o.node.transform*what[1])
	node.rotation.y=o.node.rotation.y
	r.pots.append(node)
func clear_hob(r:Dictionary):
	for node in r.get("pots",[]):if is_instance_valid(node):node.queue_free()
	r.pots=[]

# Null while there is still something to do.
func cooking(p,r:Dictionary):
	if p.job or p.moving() or p.action:return null
	if not r.has("dish"):return false
	if not r.ok and r.has("last") and not r.get("asked",false):
		# Interrupted on the way there. Try again from the same step.
		r.tries+=3
	if not r.steps:
		var done:bool=r.made>0
		stop(p,r)
		return done
	if g.behaviour.elapsed>r.until or r.tries>40:
		stop(p,r)
		return false
	var on=next_step(p,r)
	if on==true or on==null:return null
	var some:bool=r.made>0
	stop(p,r)
	return some

func stop(p,r:Dictionary):
	clear_hob(r)
	if is_instance_valid(p):p.take("groceries")
	for key in ["dish","steps","oven","last"]:r.erase(key)

# --- Taking it out ----------------------------------------------------------

# Benches with something on them. Their own zone first, but the kitchen is often somebody else's.
func ready_benches(p)->Array:
	var out:=shelves.values().filter(func(s):return s.role=="pass" and is_instance_valid(s.o.node) and not g.orders.busy(s.o) and loose(s).any(func(x):return not stale(x)))
	out.sort_custom(func(a,b):return p.here.distance_to(a.o.at)-(12. if inside(p,a.o) else 0.)<p.here.distance_to(b.o.at)-(12. if inside(p,b.o) else 0.))
	return out
func buffets(p)->Array:
	var out:=mine(p,"buffet").filter(func(s):return room(s)>0 and g.graph_for(p,s.o).get("actions",{}).has("top_up" if s.holds>0 else "put_out"))
	out.sort_custom(func(a,b):return a.plates.size()<b.plates.size())
	return out
func can_carry(p)->bool:return not p.held and not ready_benches(p).is_empty() and not buffets(p).is_empty()

func carry(p,r:Dictionary)->bool:
	if not can_carry(p):return false
	r.goal=buffets(p)[0].o.f.id
	r.plates=[]
	r.tries=0
	r.phase="carry"
	for s in ready_benches(p).slice(0,4):
		var doc:Dictionary=g.graph_for(p,s.o)
		var point:=beside(p,s.o,loose(s).map(func(x):return x.spot))
		if not doc or not point:continue
		var slot:Transform3D=g.Session.Ensemble.transform(doc.slots[point][doc.roles[0]])
		var two:bool=near(s,slot).size()>1 and room(shelves[r.goal])>1
		if not g.interact(p,s.o,point,true):continue
		p.job.scripted=true
		p.job.sequence=["collect_two" if two else "collect"]
		p.mind.why="Collecting food from the kitchen"
		return true
	return false

func carrying(p,r:Dictionary):
	if p.job or p.moving() or p.action:return null
	if not r.has("goal"):return false
	if r.phase=="put" and not r.plates:
		r.erase("goal")
		g.shifts.record(g,p,"Routine","Plates put out")
		g.behaviour.log_event(p,"Took food out to the buffet")
		return true
	if not r.plates:
		r.erase("goal")
		return false
	r.tries+=1
	var list:=buffets(p)
	list.sort_custom(func(a,b):return int(a.o.f.id==r.goal)>int(b.o.f.id==r.goal))
	for s in list:
		if not g.interact(p,s.o,"",true):continue
		p.job.scripted=true
		p.job.sequence=["top_up" if s.holds>0 else "put_out"]
		p.mind.why="Taking food to · "+s.o.f.name
		r.phase="put"
		return null
	p.cooldown=1.
	if r.tries<45:return null
	put_down(p,r)
	return false

# Back on the nearest bench with a gap, or it was never there.
func put_down(p,r:Dictionary):
	for plate in r.get("plates",[]):
		if is_instance_valid(p):p.take("plated_meal")
		for s in shelves.values():
			if s.role!="pass" or room(s)<=0:continue
			plate.spot=free_spots(s)[0]
			add(s,plate)
			break
	r.erase("plates")
	r.erase("goal")

# Nobody wants last night's soup.
func can_clear(p)->bool:return not old_ones(p).is_empty() and not g.tidy.bins(p).is_empty() and not p.held
func old_ones(p)->Array:return shelves.values().filter(func(s):return is_instance_valid(s.o.node) and inside(p,s.o) and not g.orders.busy(s.o) and loose(s).any(func(x):return stale(x)))
func clear_old(p,r:Dictionary)->bool:
	if not can_clear(p):return false
	for s in old_ones(p):
		r.phase="old"
		r.plates=[]
		if s.holds>0:
			for plate in loose(s).filter(func(x):return stale(x)):lose(s,plate)
			return true
		var list:=loose(s).filter(func(x):return stale(x))
		var key:String="collect" if s.role=="pass" else "take_plate"
		if not g.graph_for(p,s.o).get("actions",{}).has(key):
			for plate in list:lose(s,plate)
			count.thrown+=list.size()
			return true
		if not g.interact(p,s.o,beside(p,s.o,[list[0].spot]),true):continue
		p.job.scripted=true
		p.job.sequence=[key]
		p.job.plates=[list[0]]
		p.mind.why="Clearing away cold food"
		return true
	return false
func clearing(p,r:Dictionary):
	if p.job or p.moving() or p.action:return null
	if r.get("plates",[]):
		r.erase("plates")
		p.take("plated_meal")
		p.mind.erase("plate")
		p.mind.clearing={"kind":"Dirty plate","until":g.behaviour.elapsed+120.,"tries":0,"bin":null}
		count.thrown+=1
	return true

# What a maintenance round is up to.
func round_step(p,r:Dictionary):
	match r.verb:
		"cook":return cooking(p,r)
		"carry_out":return carrying(p,r)
	return clearing(p,r)
func round_begin(p,r:Dictionary)->bool:
	match r.verb:
		"cook":return cook(p,r)
		"carry_out":return carry(p,r)
	return clear_old(p,r)
func round_possible(p,verb:String)->bool:
	match verb:
		"cook":return can_cook(p)
		"carry_out":return can_carry(p)
	return can_clear(p)
func round_over(p,r:Dictionary):
	if r.has("dish"):stop(p,r)
	if r.get("plates",[]):put_down(p,r)

func tick(dt:float):
	for p in g.maintenance.rounds:
		if is_instance_valid(p) and not p.job and g.maintenance.rounds[p].get("verb","") in ["cook","carry_out"]:p.cooldown=minf(p.cooldown,.3)
