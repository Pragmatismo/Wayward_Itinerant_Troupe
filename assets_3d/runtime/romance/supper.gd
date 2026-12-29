extends RefCounted
## Eating and drinking as a couple. They go together, one of them queues while the other
## waits close by, and whoever goes always comes back with two. Then it is two seats at the
## same table, or standing face to face if it does not need one or there is none going.
## Part of being together, so together.gd owns the visit and this is what happens in it.
const Attach=preload("res://attachments.gd")
const Props=preload("res://prop_library.gd")
const FAR=45.        # Further off than this and they get their own.
const FED=150.       # Minutes before anybody can face another meal.
const REACH=34.
# Things that are drunk there and then. They take it in turns.
const ON_THE_SPOT=["water_cooler","coffee_machine","buffet_table"]
const SEATS={"plated_meal":["restaurant_chair","bar_table","picnic_table"],
	"snack":["restaurant_chair","bar_table","picnic_table","garden_bench"],
	"beer_pint":["bar_table","bar_chair","bar_stool"],
	"island_beer":["bar_table","bar_chair","bar_stool","picnic_table"],"island_spirits":["bar_table","bar_chair","bar_stool","picnic_table"]}
var g
var love
var team          # together.gd

# --- Wanting something ------------------------------------------------------

# Somebody is hungry or thirsty. True if their other half is coming too, or about to.
func errand(p,need:String)->bool:
	if love.amount()<=0. or p==g.player or need not in ["hunger","thirst"]:return false
	var w:Dictionary=love.pair_of(p)
	if w.is_empty() or not w.sweet or love.has(p) or not ready(p):return false
	var q=w.b if w.a==p else w.a
	if not is_instance_valid(q) or love.has(q) or q.here.distance_to(p.here)>FAR:return false
	if need=="hunger" and g.minutes-q.mind.get("fed",-INF)<FED:return false
	if not ready(q):
		# Just getting up. Worth waiting for, but not for ever.
		if not q.job or not q.job.leaving or p.mind.get("hang_on",0)>18:
			p.mind.erase("hang_on")
			return false
		p.mind.hang_on=p.mind.get("hang_on",0)+1
		p.cooldown=.5
		return true
	p.mind.erase("hang_on")
	var plan:=place(p,q,need)
	return not plan.is_empty() and team.begin(w,p,"meal",plan)

func ready(p)->bool:
	var m:Dictionary=p.mind
	if not p.visible or p.asleep or p.orders!="Explore" or p.order or p.action or p.swim.phase or p.swim.wet or p.held or m.visit or m.meal or m.drink or m.has("flow") or m.has("shift") or m.has("bedtime"):return false
	if g.talk.outings.has(p) or g.events.has(p) or g.trips.has(p) or g.commute.busy(p) or g.mischief.busy(p) or p in g.delivery.guests:return false
	if m.needs.has("toilet") and g.behaviour.elapsed-m.needs.toilet>8.:return false
	if p.chat and p.chat.people.size()>2:return false
	var s=p.job
	return s==null or s.automatic and s.leader==p and not s.scripted and not s.leaving and not s.ticket and not s.appointment and not s.purchase and s.actors.size()==1 and (s.phase=="approach" or s.phase=="nodes" and s.decisions>0)

# Where to get it, and somewhere just short of that for the other one to stand.
func place(p,q,need:String)->Dictionary:
	var list:Array=g.behaviour.candidates(p,need).filter(func(x):return not x.help)
	var best:Dictionary=g.orders.best_route(p,list,need)
	if best.is_empty():return {}
	var path:PackedVector2Array=best.path
	var at:Vector2=path[0]
	# Not in the kitchen, even if one of them has to go in there.
	for back in [10,13,8,16,20,26,33,42]:
		if back>=path.size():continue
		var spot:Vector2=path[path.size()-1-back]
		if g.behaviour.levels(spot).x==0 and g.behaviour.facilities.clearance(spot)<1 and g.spacing.vacant(g,spot,[p,q]):
			at=spot
			break
	return {"kind":"meal","need":need,"item":best.o,"at":at,"leg":"counter"}

# --- What becomes of it -----------------------------------------------------

# The counter has just handed something over. Make that two.
func double(p,asset:String,variant:=""):
	var o:Dictionary=love.of(p)
	if o.is_empty() or o.kind!="meal" or o.stage!="fetch" or o.get("both",false):return
	p.receive(asset,variant)
	o.extra=true

# A can from a machine is normally gone by the time they turn round. Not this one.
func keep(p,s)->bool:
	var o:Dictionary=love.of(p)
	if o.is_empty() or o.kind!="meal" or o.stage!="fetch" or "drink_can" not in s.beat.get("gives",[]):return false
	if not p.stock().has("drink_can"):p.receive("drink_can")
	o.cans[p]=true
	double(p,"drink_can")
	return true

func has_some(o:Dictionary,p)->bool:return p.mind.meal!="" or p.mind.drink!="" or o.cans.has(p)
func what(o:Dictionary,p)->String:return p.mind.meal if p.mind.meal else p.mind.drink if p.mind.drink else "drink_can" if o.cans.has(p) else ""

func start(o:Dictionary):
	o.cans={}
	o.goes=0
	for p in o.people:
		if not p.mind.needs.has(o.plan.need):p.mind.needs[o.plan.need]=g.behaviour.elapsed
	if o.pair.sweet:o.cue=["love hungry" if o.plan.need=="hunger" else "love thirsty"]

# They have walked there together, wherever there was.
func arrive(o:Dictionary):
	match o.plan.leg:
		"counter":fetch(o)
		"table":sit(o)
		_:stand(o)

func fetch(o:Dictionary):
	var p=o.who
	var q=team.other(o,p)
	love.hands.part(p)
	o.stage="fetch"
	o.clock=g.behaviour.elapsed
	o.both=false
	o.turn=0
	if not g.orders.approach(p,o.plan.item,o.plan.need):return again(o)
	# Another of the same right beside it that nobody has to serve. They can both go.
	if o.plan.item.f.model in ON_THE_SPOT or g.orders.mode(o.plan.item)!="self":return
	for x in g.behaviour.services[o.plan.need]:
		if x.f.id==o.plan.item.f.id or x.f.model!=o.plan.item.f.model or x.at.distance_to(o.plan.item.at)>3.5 or g.orders.busy(x) or not g.schedule.welcome(q,x):continue
		if g.orders.approach(q,x,o.plan.need):
			o.both=true
			return

func again(o:Dictionary):
	o.goes+=1
	var next:={} if o.goes>3 else place(o.who,team.other(o,o.who),o.plan.need)
	if next.is_empty():return team.end(o,o.plan.need)
	o.plan=next
	o.at=next.at
	team.set_off(o)

func busy(p)->bool:return p.order or p.job or p.action

func fetching(o:Dictionary):
	var p=o.who
	var q=team.other(o,p)
	if g.behaviour.elapsed-o.clock>150.:return team.end(o,o.plan.need)
	if busy(p) or o.both and busy(q):
		if not o.both and not busy(q):attend(o,p,q)
		return
	if o.plan.item.f.model in ON_THE_SPOT and not p.mind.needs.has(o.plan.need):
		# One each, one after the other.
		if q.mind.needs.has(o.plan.need) and o.turn==0 and g.orders.approach(q,o.plan.item,o.plan.need):
			o.turn=1
			o.who=q
			return
		o.done=true
		return team.end(o,"done")
	if not has_some(o,p):return again(o)
	if o.both:
		if not has_some(o,q):
			o.both=false
			return
		return after(o)
	give(o)

# Waiting, but not at a loose end: near enough to talk, out of the way, eyes on each other.
func attend(o:Dictionary,p,q):
	var far:float=q.here.distance_to(p.here)
	if q.moving():return
	var closer:Vector2=p.here+(q.here-p.here).normalized()*2.
	if far>4.2 and g.behaviour.levels(closer).x==0 and q.go(closer,1.2):return
	o.face={q:team.yaw_of(p.here-q.here)}

# --- Here you are -----------------------------------------------------------

func give(o:Dictionary):
	var p=o.who
	var q=team.other(o,p)
	o.stage="give"
	o.clock=g.behaviour.elapsed
	o.erase("face")
	if p.here.distance_to(q.here)>1.5:p.go(q.here,1.)

func giving(o:Dictionary):
	var p=o.who
	var q=team.other(o,p)
	if busy(p) or busy(q) or p.moving() and p.here.distance_to(q.here)>1.3:return
	if not o.has("handed"):
		o.handed=true
		o.cue.append("love give")
		if p.here.distance_to(q.here)<2.4 and team.stand(o,"pass_"+what(o,p),"activity_sharing",null,[p,q],looks([p,p],what(o,p))):return
	hand_over(o)
	after(o)

func hand_over(o:Dictionary):
	var p=o.who
	var q=team.other(o,p)
	if not o.get("extra",false):return
	o.extra=false
	var asset:=what(o,p)
	# The one in the right hand goes across. Their own is in the left.
	var item:Dictionary=p.held if p.held.get("asset","")==asset else {}
	if item.is_empty():
		for x in p.bag:if x.asset==asset:item=x
	if item.is_empty():return
	p.bag.erase(item)
	p.equip({})
	for x in p.bag:
		if x.asset==asset:
			p.equip(x)
			break
	q.receive(asset,item.variant,item.state)
	if o.cans.has(p):o.cans[q]=true
	elif p.mind.meal:
		q.mind.meal=p.mind.meal
		if p.mind.has("bar_meal"):q.mind.bar_meal=true
	else:
		q.mind.drink=p.mind.drink
		q.mind.sip={"asset":asset,"variant":item.variant}

# Which burger, for the clip to show. Two people, or one person with two.
func looks(who:Array,asset:String)->Dictionary:
	var out:={}
	for i in 2:
		var mine:Array=who[i].bag.filter(func(x):return x.asset==asset)
		if mine.is_empty():continue
		var held:Dictionary=who[i].held if who[i].held.get("asset","")==asset else mine[0]
		if who[0]==who[1]:
			var other:Array=mine.filter(func(x):return not is_same(x,held))
			out={"guest":[held.variant,other[0].variant if other else held.variant],"partner":[held.variant]}
		else:out[["guest","partner"][i]]=[held.variant]
	return out

# --- Somewhere to have it ---------------------------------------------------

func after(o:Dictionary):
	o.erase("face")
	var asset:=what(o,o.who)
	o.asset=asset
	var mid:Vector2=(o.people[0].here+o.people[1].here)*.5
	var two:=table(o.people[0],mid,asset)
	if two and o.get("sat",0)<4:
		o.plan.leg="table"
		o.plan.seats=two
		o.at=(two[0][2].at+two[1][2].at)*.5
		team.set_off(o)
	else:stand(o)

func table_by(at:Vector2):
	var best=null
	var near:=1.2
	for t in tables:
		var d:float=t.at.distance_to(at)-minf(t.f.width,t.f.depth)*.25
		if d<near:
			near=d
			best=t
	return best

# Two seats at one table. Across it is best and round the corner will do.
var tables:=[]
func table(p,mid:Vector2,asset:String)->Array:
	var models:Array=SEATS.get(asset,[])
	if models.is_empty():return []
	tables=g.world.objects.values().filter(func(o):return o.f.get("model","").contains("table") and o.at.distance_to(mid)<REACH+2.)
	var free:Array=g.talk.places.free_seats(p,mid,REACH).filter(func(s):return s[0].f.model in models and p.mind.avoid.get(s[0].f.id,0.)<g.behaviour.elapsed)
	var by:=free.map(func(s):return s[0] if s[0].f.model.contains("table") else table_by(s[2].at))
	var best:=[]
	var top:=-INF
	for i in free.size():
		if by[i]==null and asset!="snack":continue
		for j in range(i+1,free.size()):
			var gap:float=free[i][2].at.distance_to(free[j][2].at)
			if gap>2.5 or gap<.4 or by[j]!=by[i] and (by[i]==null or by[j]==null or not is_same(by[i].node,by[j].node)):continue
			var fit:float=g.talk.places.comfort(free[i][2],free[j][2])
			if fit<.35:continue
			var at:Vector2=(free[i][2].at+free[j][2].at)*.5
			var v:float=fit*4.+love.setting.peace(at)*2.-mid.distance_to(at)*.16-minf(4.,love.setting.onlookers(at,[p]))*.3-(4. if g.weather and g.behaviour.exposed(at) else 0.)
			if v>top:
				top=v
				best=[free[i],free[j]]
	return best

func sit(o:Dictionary):
	love.hands.part(o.people[0])
	o.sat=o.get("sat",0)+1
	var s:Array=o.plan.seats
	var a=o.people[0]
	var b=o.people[1]
	if a.here.distance_to(s[0][2].at)+b.here.distance_to(s[1][2].at)>b.here.distance_to(s[0][2].at)+a.here.distance_to(s[1][2].at):s=[s[1],s[0]]
	for i in 2:
		var p=o.people[i]
		if g.interact(p,s[i][0],s[i][1],true):
			lay(p,o.asset)
			team.hold(p.job,["sit"])
			continue
		p.mind.avoid[s[i][0].f.id]=g.behaviour.elapsed+25.
		for q in o.people:if q.job:q.job.finish()
		return after(o)
	o.sessions=[a.job,b.job]
	o.stage="eat"
	o.clock=g.behaviour.elapsed
	o.bites={a:0,b:0}
	o.pause={a:0.,b:0.}

# What the seat needs to know about this plate, and a way of making it last.
func lay(p,asset:String):
	var s=p.job
	var doc:Dictionary=s.doc.duplicate(true)
	var last:String={"beer_pint":"drink","island_beer":"drink","island_spirits":"drink"}.get(asset,"dine" if asset=="plated_meal" and doc.actions.has("dine") else "eat")
	if asset=="plated_meal" and last=="eat":
		var from:Dictionary=g.clip([],"object","bar_table")
		if from:
			# The plate goes where it would at any table, measured from the chair.
			var there:=seated(from,from.variants.keys()[0] if from.variants else "Default")
			var here:=seated(doc,s.variant)
			var dine:Dictionary=from.actions.dine.duplicate(true)
			for prop in dine.props.guest:for row in prop["keys"]:for k in 3:row[2+k]+=here[k]-there[k]
			doc.actions.dine=dine
			last="dine"
	if not doc.actions.has(last):return
	if last=="eat":
		doc.actions.eat.requires=[asset]
		doc.actions.eat.consumes=[asset]
	if p.held.get("asset","")==asset and p.held.get("variant",""):doc=g.orders.dish(doc,asset,p.held.variant)
	var slow:Dictionary=doc.actions[last].duplicate(true)
	for key in ["consumes","requires","gives","events"]:slow.erase(key)
	doc.actions.savour=slow
	s.doc=doc
	s.ensemble.doc=doc
	s.set_meta("last",last)

static func seated(doc:Dictionary,variant:String)->Array:
	var root:Array=preload("res://interactions.gd").beat(doc,"nodes","seated",variant).get("roles",{}).get("guest",{}).get("root",[])
	return [0.,0.,0.] if root.is_empty() or root[0].size()<7 else [root[0][4],root[0][5],root[0][6]]

# A few mouthfuls, a word, a few more. Nobody leaves until both have finished.
func eating(o:Dictionary):
	var now:float=g.behaviour.elapsed
	var done:=0
	var here:=0
	for p in o.people:
		var s=p.job
		if s==null or s not in o.sessions or s.leaving:
			# Somebody took the seat, or it was not to be.
			for q in o.people:if q.job and q.job in o.sessions and not q.job.leaving:q.job.cancel()
			if has_some(o,o.people[0]) or has_some(o,o.people[1]):
				o.stage="give"
				o.handed=true
				return
			return team.leave(o)
		if s.phase!="approach" and s.key=="seated":here+=1
	if now-o.clock>200.:return team.leave(o)
	for p in o.people:
		var s=p.job
		if not has_some(o,p):done+=1
		if s.phase!="nodes" or s.key!="seated" or now<o.pause[p]:continue
		if here<2 and o.bites[p]==0:continue
		if not has_some(o,p):continue
		var last:String=s.get_meta("last","")
		o.bites[p]+=1
		o.pause[p]=now+randf_range(1.,3.5)
		var ok:=false
		match o.bites[p]:
			1,3:ok=s.choose("savour",randf_range(6.,13.))
			2:ok=s.doc.actions.has("chat") and s.choose("chat")
			_:ok=s.choose(last)
		if not ok and o.bites[p]>5:
			finish_off(o,p)
	if done<2:
		o.erase("full")
		return
	if not o.has("full"):
		o.full=now+randf_range(4.,11.)
		o.cue.append("love supper")
	elif now>o.full and o.sessions.all(func(s):return s.phase=="nodes"):
		o.done=true
		satisfied(o)
		team.leave(o)

# --- On their feet ----------------------------------------------------------

func stand(o:Dictionary):
	o.plan.leg="stand"
	love.hands.part(o.people[0])
	o.stage="stand"
	o.clock=g.behaviour.elapsed
	o.sessions=[]
	var asset:=what(o,o.people[0])
	if asset=="" or not team.stand(o,"have_"+asset,"activity_sharing",null,o.people,looks(o.people,asset)):o.sessions=[]

func standing(o:Dictionary):
	if o.people.any(func(p):return p.moving()):return
	var s=o.sessions[0] if o.sessions else null
	if s!=null and is_instance_valid(s) and s in g.sessions:
		if s.phase=="approach":return
		if not o.has("drawn_out"):
			o.drawn_out=true
			s.repeat_left=randf_range(9.,20.)
		if s.phase!="nodes":return
	for p in o.people:finish_off(o,p)
	o.done=true
	satisfied(o)
	team.leave(o)

# Whatever is left, wherever they are.
func finish_off(o:Dictionary,p):
	if o.get("cans",{}).has(p):
		o.cans.erase(p)
		p.take("drink_can")
		g.behaviour.drank(p,"Can")
	elif p.mind.meal:g.behaviour.finish_meal(p)
	elif p.mind.drink:
		p.take(p.mind.drink)
		g.behaviour.drank(p)

func satisfied(o:Dictionary):
	for p in o.people:
		g.behaviour.clear(p,o.plan.need)
		if o.plan.need!="hunger":continue
		# That was lunch. Nobody has it twice because the other one was hungry first.
		p.mind.events=p.mind.events.filter(func(e):return e[0]!="hunger" or e[1]>g.minutes+200.)

# Called away in the middle of it.
func drop(o:Dictionary):
	for p in o.people:
		if not is_instance_valid(p) or not p.mind:continue
		if p.order:g.orders.cancel(p.order)
		if o.get("cans",{}).has(p):finish_off(o,p)
	if o.get("extra",false) and is_instance_valid(o.who):
		o.extra=false
		var asset:=what(o,o.who)
		if asset and o.who.stock().get(asset,0)>1:o.who.take(asset)
