extends RefCounted
## Day trips. Now and then a boat comes to the jetty or a minibus to the taxi stop, takes a
## handful of guests away for the day and brings them back with something to talk about.
## What there is to do is drawn from trips/day_trips.json. The place itself never appears.
##
## An outing: {day, id, by, starts, ends, going, stage, ...}
## Stages: "" -> gather -> board -> off -> out -> back -> landed, or "called off".
const Layers=preload("res://layers.gd")
const Roads=preload("res://runtime/events/roads.gd")
const Maker=preload("res://runtime/guests/maker.gd")
const Words=preload("res://runtime/talk/words.gd")
const Lib=preload("res://brochure/activity_library.gd")
const DAY=1440.
const WAYS=["boat","bus"]
const OFTEN={"Never":0.,"Now and then":.3,"Often":.6,"Every day":1.}
const SIGN_UP=95.       # minutes before it leaves
const EARLY=17.         # when the boat or bus comes into view
const GRACE=14.         # how long it waits for stragglers
const MOST=8            # and never more than this share of the guests:
const SHARE=.18
const REST=2            # days before anybody goes on another
const SEA=-.15
const FAR=230.
const PACE=1.45         # along the jetty, metres a second
const FEELS={"glorious":["strong positive",-.16],"good":["positive",-.14],"odd":["positive",-.18],"dreadful":["negative",-.26]}
var g
var all:={}             # id -> trip
var problems:=[]
var often:="Now and then"
var plans:={}           # day -> the outings on it
var carried:={}         # who -> the outing that has hold of them
var recent:=[]          # so the same trip does not come round twice running
var dice:=randi()
var wait:=0.
var count:={"trips":0,"went":0,"missed":0,"told":0}

func setup(game):
	g=game
	reload()

func reload():
	all.clear()
	problems.clear()
	var doc=JSON.parse_string(Layers.text(g.base.path_join("trips/day_trips.json")))
	if not doc is Dictionary or not doc.get("trips") is Dictionary:
		problems.append("trips/day_trips.json could not be read")
	else:
		for id in doc.trips:
			var why:=check(doc.trips[id])
			if why:problems.append("%s: %s"%[id,why])
			else:all[id]=doc.trips[id].merged({"id":id})
	for line in problems:push_warning("Day trips · "+line)

static func check(t)->String:
	if not t is Dictionary:return "should be a block in curly brackets"
	for key in ["name","did","icon","about"]:
		if not t.get(key) is String or not t[key]:return "needs "+key
	if not t.get("by") is Array or t.by.is_empty() or t.by.any(func(w):return w not in WAYS):return "by should be boat, bus or both"
	if not t.get("stories") is Array or t.stories.is_empty():return "needs at least one story"
	if not Words.all.has(t.icon):return "nobody has drawn "+t.icon
	for s in t.get("stickers",[]):
		if not Words.all.has(s):return "nobody has drawn "+str(s)
	return ""

# --- What is running --------------------------------------------------------

func today()->int:return floori(g.minutes/DAY)
func jetty()->Dictionary:return g.world.terrain.jetties[0] if g.world and g.world.terrain.jetties else {}
func upstairs()->bool:return not g.config.maps[g.map_id].get("staff_only",false)

var known_ways:=[]
# Only looks while the ground floor is the one on show, and remembers.
func ways()->Array:
	if upstairs() and g.world:
		known_ways=[]
		if jetty():known_ways.append("boat")
		if g.delivery.has_stop(g):known_ways.append("bus")
	return known_ways

func on(day:int)->Array:
	if not plans.has(day):
		plans[day]=[]
		var luck:=RandomNumberGenerator.new()
		luck.seed=hash([dice,day])
		for by in ways():
			if luck.randf()<OFTEN[often]:put_on(day,by)
	return plans[day]

# Adds one, or says why not by handing back nothing.
func put_on(day:int,by:="",id:="")->Dictionary:
	var free:Array=ways().filter(func(w):return (by=="" or w==by) and not on_quietly(day).any(func(o):return o.by==w and o.stage!="called off"))
	if free.is_empty():return {}
	by=free.pick_random()
	if not id:id=draw(by)
	if not id or not all.has(id):return {}
	var hours:Array=all[id].get("hours",[600,960])
	var o:={"day":day,"id":id,"by":by,"starts":hours[0],"ends":hours[1],"going":[],"stage":"","on":[],"seats":{}}
	plans[day].append(o)
	touch()
	return o

func on_quietly(day:int)->Array:
	if not plans.has(day):plans[day]=[]
	return plans[day]

func draw(by:String)->String:
	var pool:Array=all.keys().filter(func(id):return by in all[id].by)
	var fresh:=pool.filter(func(id):return id not in recent)
	if fresh:pool=fresh
	if pool.is_empty():return ""
	var id:String=pool.pick_random()
	recent.append(id)
	while recent.size()>mini(8,all.size()/3):recent.pop_front()
	return id

# Something else instead, if nobody has set off yet.
func swap(o:Dictionary):
	if o.stage!="":return
	var id:=draw(o.by)
	if not id:return
	o.id=id
	for r in goers(o):
		var e:=page(r,o)
		if e:write_in(r,o,e)
	touch()

func cancel(o:Dictionary,why:=""):
	if o.stage in ["off","out","back"]:return
	for r in goers(o):let_go(r,o,why if why else "cancelled")
	o.stage="called off"
	o.why=why
	free_node(o)
	if not why:plans[o.day].erase(o)
	touch()

func set_often(word:String):
	often=word
	for day in plans.keys():
		if day>today():plans.erase(day)
	touch()

func touch():
	g.schedule.touch()

func trip(o:Dictionary)->Dictionary:return all.get(o.id,{})
func title(o:Dictionary)->String:return trip(o).get("name","Day trip")
func start_of(o:Dictionary)->float:return o.day*DAY+o.starts
func end_of(o:Dictionary)->float:return o.day*DAY+o.ends
func goers(o:Dictionary)->Array:return o.going.map(func(id):return g.register.records.get(id,{})).filter(func(r):return not r.is_empty())
func under_way(o:Dictionary)->bool:return o.stage in ["gather","board","off","out","back"]

# Are they booked on something then?
func booked(r:Dictionary,at:float)->bool:
	for o in plans.get(floori(at/DAY),[]):
		if r.id in o.going and o.stage not in ["called off","landed"] and at>start_of(o)-50. and at<end_of(o)+20.:return true
	return false

func going(r:Dictionary)->Dictionary:
	for o in plans.get(today(),[]):
		if r.get("id","") in o.going and o.stage not in ["called off","landed"]:return o
	return {}

func at_stop()->bool:return plans.get(today(),[]).any(func(o):return o.by=="bus" and is_instance_valid(o.get("node")))
func vehicles()->Array:return plans.get(today(),[]).filter(func(o):return o.by=="bus" and is_instance_valid(o.get("node"))).map(func(o):return o.node)
# Waiting for it, or on it. Nobody else gets to borrow them.
func has(p)->bool:return carried.has(p) or p.mind!=null and p.mind.has("trip")
func waiting(p)->bool:return p.mind!=null and p.mind.has("trip") and p.mind.trip.get("there",false) and not carried.has(p)

# --- Who fancies it ---------------------------------------------------------

func most(o:Dictionary)->int:
	var here:=0
	for r in g.register.records.values():here+=int(r.kind=="guest" and r.where in ["here","upstairs","asleep"])
	return mini(MOST,roundi(here*SHARE))

func can_go(r:Dictionary,o:Dictionary)->bool:
	if r.kind!="guest" or r.where not in ["here","upstairs","asleep"] or r.get("traits",{}).is_empty():return false
	var p=g.register.actor(r)
	if p==g.player:return false
	var group:Dictionary=g.register.party(r)
	if group.get("status","")!="Here" or group.get("leaves",0.)<end_of(o)+90.:return false
	if r.get("trips",[]).any(func(t):return o.day-t.day<REST) or booked(r,start_of(o)+30.):return false
	var mind:Dictionary=p.mind if p else r.get("saved",{}).get("mind",{})
	return r.where=="asleep" or mind.get("energy",1.)>.3

func fancy(r:Dictionary,o:Dictionary)->float:
	var t:Dictionary=r.traits
	var v:float=(t.get("adventure",50)-50.)*.008+(t.get("energy",50)-50.)*.003
	for key in trip(o).get("likes",{}):v+=(t.get(key,50)-50.)*.012*trip(o).likes[key]
	if "excursions" in r.get("loves",[]):v+=.7
	if "excursions" in r.get("hates",[]):v-=1.2
	v+=Words.opinion(r,trip(o).icon)*.25
	return v+randf_range(-.5,.5)

func sign_up(o:Dictionary):
	o.asked=true
	var limit:=most(o)
	var pool:Array=g.register.records.values().filter(func(r):return can_go(r,o))
	if limit<2 or pool.size()<2:return cancel(o,"nobody")
	var target:=randi_range(mini(3,limit),limit)
	var keen:={}
	for r in pool:keen[r.id]=fancy(r,o)
	pool.sort_custom(func(a,b):return keen[a.id]>keen[b.id])
	for r in pool:
		if o.going.size()>=target or keen[r.id]<-.15 and o.going.size()>=2:break
		if r.id in o.going:continue
		o.going.append(r.id)
		# Hardly anybody goes on their own if they brought somebody.
		for l in r.get("links",[]):
			var them:Dictionary=g.register.records.get(l.id,{})
			if o.going.size()>=limit or not them or them.id in o.going or not can_go(them,o):continue
			if randf()<(.92 if l.says in g.talk.PAIRS else .7)+minf(0.,keen.get(them.id,0.))*.5:o.going.append(them.id)
	for r in goers(o):
		# Whatever else they had in mind for the day can wait.
		for e in g.planner.diary(r):
			if e.state=="" and e.at>start_of(o)-45. and e.at<end_of(o)+15.:
				if e.why=="meal":e.state="blank"
				else:g.planner.miss(r,e,"trip")
		write_in(r,o)
	g.note("%s at %s · %d going"%[title(o),Lib.clock(o.starts),o.going.size()])
	touch()

func page(r:Dictionary,o:Dictionary)->Dictionary:
	for e in g.planner.diary(r):
		if e.why=="trip" and e.day==o.day and e.by==o.by:return e
	return {}

func write_in(r:Dictionary,o:Dictionary,e:={}):
	if e.is_empty():
		e=g.planner.enter(r,start_of(o),"excursions",true,"trip")
		e.why="trip"
		e.day=o.day
		e.by=o.by
	e.icon=trip(o).icon
	e.at=start_of(o)
	e.words=g.planner.line("trip",r,{"name":title(o)},{"plan":[trip(o).icon]})
	e.went=o.going.filter(func(id):return id!=r.id and not g.talk.tie(r,id).is_empty())
	g.planner.touch(r)

# Not coming after all.
func let_go(r:Dictionary,o:Dictionary,why:String):
	o.going.erase(r.id)
	var e:=page(r,o)
	if e and e.state=="":
		if why=="crossed":g.planner.cross_out(r,e)
		else:
			e.state="missed"
			var list:String="missed/"+("boat" if why=="late" else "rain" if why=="storm" else "any")
			e.note=g.planner.line(list,r,{},{"rain":["storm"],"plan":[trip(o).icon]})
			g.planner.touch(r)
	var p=g.register.actor(r)
	if p==null:return
	carried.erase(p)
	if p.mind.has("trip"):
		p.mind.erase("trip")
		if p!=g.player:p.direct("Explore")
	if why in ["late","storm"]:g.feelings.moment(p,"negative","missed the "+o.by if why=="late" else "too rough to sail","excursions",{"topic":"boat"})

# --- Every moment -----------------------------------------------------------

func tick(dt:float):
	for o in plans.get(today(),[]):
		if is_instance_valid(o.get("node")):sail(o,dt)
	for p in carried.keys():
		if not is_instance_valid(p):carried.erase(p)
	wait-=dt
	if wait>0.:return
	wait=.4
	var day:=today()
	for old in plans.keys():
		if old<day:
			for o in plans[old]:
				if o.stage in ["off","out","back"]:land_unseen(o)
			plans.erase(old)
	for o in on(day).duplicate():step(o)

func step(o:Dictionary):
	var now:float=g.minutes
	var starts:=start_of(o)
	for r in goers(o):
		var e:=page(r,o)
		if o.stage in ["","gather"] and e and e.state=="crossed":let_go(r,o,"crossed")
	match o.stage:
		"":
			if o.get("asked",false)==false:
				if now>starts-25.:
					# Too late to round anybody up. It never came.
					o.stage="called off"
					o.why="late"
					touch()
				elif now>starts-SIGN_UP:sign_up(o)
				return
			if o.going.size()<1:return cancel(o,"nobody")
			if now>starts-75.:
				o.stage="gather"
				touch()
		"gather":
			if o.by=="boat" and g.weather>=4 and now>starts-25.:
				g.note("Too rough. %s is off"%title(o))
				return cancel(o,"storm")
			if o.going.is_empty():return cancel(o,"nobody")
			if not upstairs():
				if now>starts:set_off_unseen(o)
				return
			round_up(o)
			if now>starts-EARLY and not is_instance_valid(o.get("node")):arrive(o)
			if o.get("moored",false) and now>=starts-4.:
				o.stage="board"
				touch()
		"board":
			if not upstairs():return set_off_unseen(o)
			round_up(o)
			board(o)
		"out","off":
			if o.stage=="off" and is_instance_valid(o.get("node")):return
			o.stage="out"
			if not upstairs():
				if now>end_of(o):land_unseen(o)
			elif now>end_of(o)-10.:come_back(o)
		"back":
			if not upstairs():land_unseen(o)
			elif o.get("moored",false):get_off(o)

# --- Getting there ----------------------------------------------------------

func meeting(o:Dictionary)->Vector2:
	if o.by=="boat":
		var j:=jetty()
		return j.foot-j.out*3.4
	return g.delivery.route[g.delivery.stop]+kerb(o)*3.4 if g.delivery.route else Vector2.INF

# Which side of the bus the door is.
func kerb(_o:Dictionary)->Vector2:
	var stop:int=g.delivery.stop
	var way:Vector2=(g.delivery.route[stop]-g.delivery.route[stop-1]).normalized()
	return way.orthogonal()

func round_up(o:Dictionary):
	var spot:=meeting(o)
	if spot==Vector2.INF:return cancel(o,"nobody")
	var lift=g.world.portals.get(g.config.get("lift",""))
	for r in goers(o):
		var p=g.register.actor(r)
		var from:Vector2=p.here if p else lift if lift!=null else spot
		# Walking takes as long as it takes. Leave in good time, plus a bit for shoes.
		var need:=from.distance_to(spot)*1.3/1.55/2.5+16.
		if g.minutes<start_of(o)-need:continue
		if p==null:
			if lift!=null and r.where in ["upstairs","asleep"]:
				if r.where=="asleep":g.rest.wake(r)
				else:g.register.come_down(r)
				return
			continue
		if carried.has(p) or p==g.player:continue
		if not p.mind.has("trip"):
			var late:bool=g.minutes>start_of(o)-need+10.
			if not loose(p,late):continue
			if p.before_swim:g.behaviour.change_back(p)
			p.mind.plan.clear()
			p.mind.needs.clear()
			p.mind.trip={"tries":0,"there":false}
			p.mind.why="Off to "+("the jetty" if o.by=="boat" else "the minibus")
			p.direct("Delivery")
			g.behaviour.log_event(p,"Set off for "+title(o).to_lower())
		var t:Dictionary=p.mind.trip
		if t.there:
			look_out(p,o)
			continue
		if p.orders!="Delivery":p.direct("Delivery")
		if p.here.distance_to(spot)<3.1 and not p.moving():
			t.there=true
			p.mind.why="Waiting for the "+("boat" if o.by=="boat" else "minibus")
			p.direct("Explore")
			p.cooldown=1.
		elif not p.moving():
			t.tries+=1
			var n:int=o.going.find(r.id)
			var side:Vector2=(spot-(jetty().foot if o.by=="boat" else g.delivery.route[g.delivery.stop])).normalized()
			var place:Vector2=spot+side*(int(n/4.)*1.1)+side.orthogonal()*((n%4)-1.5)*1.05
			if t.tries>14:p.position=g.world.ground(g.world.routes.safe(place))+Vector3.UP*.05
			else:p.go(place,1.2)

# Can they drop what they are doing? They are polite about it until it is nearly time.
func loose(p,late:bool)->bool:
	if p.asleep:
		g.rest.rouse(p)
		return false
	if p.mind.has("bedtime"):p.mind.erase("bedtime")
	if g.events.has(p):
		if late and g.events.of(p):g.events.of(p).drop(p,"")
		return false
	if g.talk.outings.has(p):g.talk.outings.drop(p,g.talk.outings.of(p))
	if g.romance.has(p):g.romance.drop(p)
	if p.chat:
		p.chat.excuse("due",p)
		if late and p.chat:p.chat.leave(p)
		return false
	if p.job:
		if not p.job.leaving:p.job.cancel()
		return false
	if p.swim.phase or p.swim.wet:
		if p.swim.phase=="play":p.swim.leave(p)
		return false
	if p.order:
		if late:g.orders.cancel(p.order)
		return false
	if p.mind.visit or p.action or p.mind.has("flow"):return late and not p.action and not p.mind.has("flow")
	p.mind.drink=""
	p.mind.meal=""
	return true

func look_out(p,o:Dictionary):
	p.cooldown=maxf(p.cooldown,.6)
	if p.moving() or p.chat or p.job or p.action:return
	var at:Vector2=Vector2(o.node.position.x,o.node.position.z) if is_instance_valid(o.get("node")) else meeting(o)+(jetty().out*30. if o.by=="boat" else -kerb(o)*4.)
	var way:Vector2=at-p.here
	p.rotation.y=lerp_angle(p.rotation.y,atan2(way.x,way.y),.2)

# --- The boat and the bus ---------------------------------------------------

func kit(o:Dictionary)->Dictionary:return g.World.Cat.entries.get("launch" if o.by=="boat" else "minibus",{})

func build(o:Dictionary)->Node3D:
	if not o.has("colour"):o.colour=kit(o).variants.keys().pick_random()
	return g.commute.build({"id":"trip","vehicle":kit(o).id+"/"+o.colour})

# In towards the end of the jetty and alongside, then away again without turning round.
func lanes(o:Dictionary)->Array:
	if o.by=="bus":
		var run:Dictionary=g.delivery.long_way()
		return [run]
	var j:=jetty()
	var w:Vector2=j.along
	var out:Vector2=j.out
	var end:Vector2=j.foot+out*(j.long+1.52)
	var before:PackedVector2Array=[j.foot+out*FAR-w*70.,j.foot+out*70.-w*46.,j.foot+out*(j.long+9.)-w*23.,end-w*9.,end-w*4.,end]
	var after:PackedVector2Array=[end,end+w*5.,end+w*10.+out*1.5,j.foot+out*(j.long+16.)+w*28.,j.foot+out*80.+w*52.,j.foot+out*FAR+w*74.]
	return [Roads.round_off(before),Roads.round_off(after)]

func launch(o:Dictionary,path:PackedVector2Array):
	o.path=path
	o.at=0.
	o.long=g.commute.length(path)
	o.speed=0.
	o.held=0.
	o.top=kit(o).vehicle.speed
	o.moored=false
	o.node.position=g.world.ground(path[0])
	g.commute.face(o,1.)

func arrive(o:Dictionary):
	if o.by=="bus":
		if not g.delivery.has_stop(g):return cancel(o,"nobody")
		# One thing at the kerb at a time.
		if g.commute.rank_busy():return
	o.node=build(o)
	var lane:=lanes(o)
	if o.by=="bus":
		launch(o,lane[0].path)
		o.enter=lane[0].enter
		o.leave=o.long-lane[0].leave
		o.end=0.
		for i in range(1,lane[0].stop+1):o.end+=lane[0].path[i].distance_to(lane[0].path[i-1])
	else:
		launch(o,lane[0])
		o.enter=o.long-34.
		o.leave=INF
		o.end=o.long
		add_wake(o)

func set_off(o:Dictionary):
	o.stage="off"
	if o.by=="boat":
		launch(o,lanes(o)[1])
		o.leave=30.
		o.enter=0.
	o.moored=false
	o.end=o.long
	count.trips+=1
	touch()

func sail(o:Dictionary,dt:float):
	if not o.get("moored",false):
		if o.by=="boat":o.water=true
		if g.commute.drive(o,dt,o.end):
			if o.stage=="off":return over_the_horizon(o)
			o.moored=true
			o.speed=0.
	if o.by=="boat":float_about(o)
	for p in carried.keys():
		if is_same(carried[p],o):ride(p,o,dt)

# Up and down with the swell, and a little to one side.
func float_about(o:Dictionary):
	var n:Node3D=o.node
	var clock:float=g.behaviour.elapsed
	var lift:=0.
	var surf=g.world.terrain.surf
	if surf and surf.shores:
		var at:=Vector2(n.position.x,n.position.z)
		for s in surf.shores:
			if s.side==jetty().side:lift=surf.amplitude*surf.crest(s,at)*.55
	n.position.y=jetty().base+SEA+lift
	n.rotation.z=sin(clock*.9)*.022+lift*.05
	n.rotation.x=sin(clock*.63+1.)*.012-clampf(o.speed,0.,9.)*.004
	if is_instance_valid(o.get("wake")):
		o.wake.scale=Vector3(.75+o.speed*.03,1.,clampf(o.speed*.16,.02,1.5))
		o.wake.position.y=.06-lift*.2
		o.wake.visible=o.speed>.5

func add_wake(o:Dictionary):
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Two arms of foam and a churned patch behind the stern, all fading at the edges.
	for arm in [[-1.,[[.95,1.4,.3,.0],[1.5,-3.,.5,.5],[2.3,-7.,.6,.28],[3.1,-11.,.7,0.]]],[1.,[[.95,1.4,.3,.0],[1.5,-3.,.5,.5],[2.3,-7.,.6,.28],[3.1,-11.,.7,0.]]],[0.,[[0.,-2.4,.5,.55],[0.,-5.,.75,.34],[0.,-9.,.9,0.]]]]:
		var rows:Array=arm[1]
		for k in range(1,rows.size()):
			for half in [-1.,1.]:
				var q:=[]
				for row in [rows[k-1],rows[k]]:
					q.append([Vector3(arm[0]*row[0],0,row[1]),row[3]])
					q.append([Vector3(arm[0]*row[0]+half*row[2],0,row[1]),0.])
				for v in [q[0],q[1],q[2],q[2],q[1],q[3]]:
					st.set_normal(Vector3.UP)
					st.set_color(Color(.93,.97,.95,v[1]))
					st.add_vertex(v[0])
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.9
	st.set_material(mat)
	var wake:=MeshInstance3D.new()
	wake.mesh=st.commit()
	wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.node.add_child(wake)
	o.wake=wake

# --- Getting on -------------------------------------------------------------

func door(o:Dictionary)->Vector2:
	var at:Array=kit(o).vehicle.door
	var q:Vector3=o.node.to_global(Vector3(at[0]+.35,0,at[1]))
	return Vector2(q.x,q.z)

func board(o:Dictionary):
	var there:=[]
	var coming:=false
	for r in goers(o):
		if r.id in o.on:continue
		var p=g.register.actor(r)
		if p and p.mind.has("trip") and not carried.has(p):
			if p.mind.trip.there:there.append(p)
			else:coming=true
		elif p and carried.has(p):coming=true
		elif p==null or not p.mind.has("trip"):coming=true
	var now:float=g.minutes
	# One at a time, with somebody going back for a hat.
	if there and g.behaviour.elapsed>o.get("next",0.):
		var p=there[0]
		if p.chat:p.chat.leave(p)
		if p.job and not p.job.leaving:p.job.cancel()
		if not p.job and not p.action:
			o.next=g.behaviour.elapsed+randf_range(1.5,2.6)
			pick_up(p,o)
	var late:=now>start_of(o)+GRACE
	if late:
		for r in goers(o):
			var p=g.register.actor(r)
			if r.id not in o.on and not (p and carried.has(p)):
				let_go(r,o,"late")
				count.missed+=1
	var waiting_for:Array=goers(o).filter(func(r):return r.id not in o.on)
	if o.on.is_empty() and waiting_for.is_empty():
		# It came for nobody. Off it goes.
		o.empty=true
		return set_off(o)
	if waiting_for.is_empty() and now>=start_of(o) and not coming:set_off(o)

func pick_up(p,o:Dictionary):
	carried[p]=o
	p.halt()
	p.reset_space()
	p.gesture={}
	p.collision_layer=0
	p.direct("Delivery")
	p.mind.why="Getting on the "+("boat" if o.by=="boat" else "minibus")
	p.mind.trip.walk=[p.here,0.]
	p.mind.trip.path=gangway(o,p.here)

# Where their feet go between the meeting place and the boat.
func gangway(o:Dictionary,from:Vector2)->Array:
	if o.by=="bus":return [from,door(o)]
	var j:=jetty()
	return [from,j.foot-j.out*1.9,j.foot+j.out*(j.long-1.4),j.foot+j.out*(j.long-.35)-j.along*.2]

func ride(p,o:Dictionary,dt:float):
	if not is_instance_valid(p):return
	var t:Dictionary=p.mind.trip
	if t.has("path"):return walk_on(p,o,t,dt)
	if o.by=="boat":sit(p,o)

func walk_on(p,o:Dictionary,t:Dictionary,dt:float):
	var step_:=PACE*dt
	# Do not tread on the person in front.
	for q in carried:
		if q!=p and is_instance_valid(q) and is_same(carried[q],o) and q.mind.trip.has("path"):
			var gap:Vector2=q.here-p.here
			if gap.length()<1. and t.path.size()>1 and gap.dot(t.path[1]-p.here)>.05:step_*=.15
	var here:Vector2=p.here
	while t.path.size()>1 and step_>0.:
		var to:Vector2=t.path[1]
		if here.distance_to(to)<=step_:
			step_-=here.distance_to(to)
			here=to
			t.path.remove_at(0)
		else:
			here=here.move_toward(to,step_)
			step_=0.
	var moved:Vector2=here-p.here
	p.position=g.world.ground(here)
	if moved.length()>.0005:p.rotation.y=lerp_angle(p.rotation.y,atan2(moved.x,moved.y),minf(1.,dt*9.))
	p.velocity=Vector3.ZERO
	p.animate(dt,moved.length()/maxf(.0001,dt))
	if t.path.size()>1:return
	t.erase("path")
	if t.get("ashore",false):return set_down(p,o)
	var r:Dictionary=g.register.of(p)
	if r.id not in o.on:o.on.append(r.id)
	if o.by=="bus":put_away(p,o)
	else:
		seat_for(r,o)
		sit(p,o)

func seat_for(r:Dictionary,o:Dictionary)->int:
	if not o.seats.has(r.id):
		var n:=0
		while n in o.seats.values():n+=1
		o.seats[r.id]=n
	return o.seats[r.id]

func sit(p,o:Dictionary):
	var spots:Array=kit(o).vehicle.seats
	var s:Array=spots[seat_for(g.register.of(p),o)%spots.size()]
	p.transform=o.node.transform*Transform3D(Basis(Vector3.UP,deg_to_rad(s[3])),Vector3(s[0],0,s[2]))
	var pose:Dictionary=g.clip(p.styles,"prop",kit(o).vehicle.pose)
	if pose.is_empty():return
	p.hand.hide()
	p.body.origin.position=Vector3.ZERO
	p.body.pose(pose,0.)
	var rig=p.body.rig
	var hip:Vector3=p.to_local(rig.to_global(rig.get_bone_global_pose(rig.find_bone("hips")).origin))
	p.body.origin.position=Vector3(0,s[1],0)-hip
	p.mind.why="Sitting in the boat"

func put_away(p,o:Dictionary):
	var r:Dictionary=g.register.of(p)
	carried.erase(p)
	p.mind.erase("trip")
	p.direct("Explore")
	p.body.origin.position=Vector3.ZERO
	g.register.pack(p)
	r.where="out"
	r.trip=o.id
	g.register.log_event(r,"Went out for the day · "+title(o).to_lower())
	g.register.take_out(p)
	g.register.touch()

func over_the_horizon(o:Dictionary):
	for p in carried.keys():
		if is_same(carried[p],o):put_away(p,o)
	free_node(o)
	o.stage="out" if not o.get("empty",false) else "landed"
	if o.stage=="out":decide_day(o)
	touch()

func free_node(o:Dictionary):
	if is_instance_valid(o.get("node")):o.node.queue_free()
	o.erase("node")
	o.erase("wake")

# --- What sort of day they had ----------------------------------------------

func decide_day(o:Dictionary):
	count.went+=o.on.size()
	var wet:bool=g.weather>0
	o.went=Maker.weighted({"glorious":.24,"good":.44,"odd":.2,"dreadful":.12+(.1 if wet else 0.)})
	# Some things happened to everybody, so the same sticker turns up in more than one story.
	var pool:Array=trip(o).get("stickers",[]).duplicate()
	for i in 2:pool.append(Words.kinds.odd.pick_random())
	o.things=pool

func story_for(r:Dictionary,o:Dictionary)->Dictionary:
	var t:=trip(o)
	var how:String=o.get("went","good")
	# Not everybody was on the same trip, as such.
	if randf()<.25:how=["glorious","good","odd","dreadful"].pick_random()
	if "excursions" in r.get("hates",[]) and randf()<.6:how="dreadful"
	var lines:Array=t.bad if how=="dreadful" and t.get("bad",[]) else t.stories
	var fresh:Array=lines.filter(func(l):return l not in o.get("used",[]))
	if fresh.is_empty():fresh=lines
	var line:String=fresh.pick_random()
	if not o.has("used"):o.used=[]
	o.used.append(line)
	return {"day":o.day,"at":g.minutes,"id":o.id,"name":t.name,"did":t.did,"icon":t.icon,"how":how,"line":line,"thing":o.things.pick_random(),"n":randi_range(2,4),"told":0,"with":o.on.filter(func(id):return id!=r.id)}

# --- Coming home ------------------------------------------------------------

func come_back(o:Dictionary):
	if not is_instance_valid(o.get("node")):
		arrive(o)
		if not is_instance_valid(o.get("node")):return
		o.stage="back"
		o.off=[]
		if o.by=="boat":
			for r in goers(o):
				if r.id in o.on:bring(r,o)
		touch()

func bring(r:Dictionary,o:Dictionary):
	if r.where!="out" or not r.has("saved"):return
	var chosen=g.chosen
	var p=g.spawn_actor(r.saved.identity,meeting(o))
	g.chosen=chosen
	if p==null:
		home(r,o,null)
		r.where="upstairs"
		r.back=g.minutes+2.
		return
	g.behaviour.assign(p)
	p.mind.merge(r.saved.mind,true)
	r.erase("saved")
	r.where="here"
	p.mind.trip={"there":true,"tries":0}
	p.mind.needs.clear()
	p.direct("Delivery")
	p.collision_layer=0
	carried[p]=o
	home(r,o,p)
	if o.by=="boat":sit(p,o)

# Everything that changed while they were away.
func home(r:Dictionary,o:Dictionary,p):
	r.erase("trip")
	var tale:=story_for(r,o)
	if not r.has("trips"):r.trips=[]
	r.trips.append(tale)
	var feel:Array=FEELS[tale.how]
	if p:
		p.mind.energy=clampf(p.mind.energy+feel[1],.16,1.)
		g.feelings.moment(p,feel[0],title(o).to_lower(),"excursions",{"topic":"trip"})
	elif r.has("saved"):r.saved.mind.energy=clampf(r.saved.mind.get("energy",.7)+feel[1],.16,1.)
	var e:=page(r,o)
	if e:
		e.state="done"
		e.note=g.planner.line("done/"+feel[0],r)
		g.planner.touch(r)
	g.talk.note(r,"place",g.talk.scribble(tale.line.replace("{n}",str(tale.n)),{},{"1":[tale.thing]}))
	g.register.log_event(r,"Back from "+title(o).to_lower())
	# A day in a boat makes friends of strangers, or not.
	for id in o.on:
		var them:Dictionary=g.register.records.get(id,{})
		if id==r.id or not them:continue
		var l:Dictionary=g.talk.tie(r,id)
		if l.is_empty():
			if randf()<.6:
				g.talk.introduce(r,them)
				l=g.talk.tie(r,id)
				if l:l.where=title(o).to_lower()
		if l:
			l.bond=clampf(l.bond+(7. if tale.how!="dreadful" else 2.)+g.talk.warmth(r,them)*3.,1.,99.)
			l.seen=g.minutes

func get_off(o:Dictionary):
	if g.behaviour.elapsed<o.get("next",0.):return
	for r in goers(o):
		if r.id not in o.on or r.id in o.off:continue
		o.next=g.behaviour.elapsed+randf_range(1.2,2.2)
		o.off.append(r.id)
		if o.by=="bus":bring(r,o)
		var p=g.register.actor(r)
		if p==null:return
		p.body.origin.position=Vector3.ZERO
		p.rotation=Vector3(0,p.rotation.y,0)
		var t:Dictionary=p.mind.trip
		t.ashore=true
		if o.by=="bus":
			var at:=door(o)
			p.position=g.world.ground(at)
			t.path=[at,at+kerb(o)*randf_range(1.4,2.4)]
		else:
			var j:=jetty()
			var way:=gangway(o,meeting(o)+j.along*randf_range(-1.4,1.4))
			way.reverse()
			p.position=g.world.ground(way[0])
			t.path=way
		p.mind.why="Back from "+title(o).to_lower()
		return
	# Everybody is ashore and nobody is still on the boards.
	if carried.values().any(func(x):return is_same(x,o)):return
	o.stage="landed"
	leave_empty(o)
	touch()

func set_down(p,_o:Dictionary):
	carried.erase(p)
	p.mind.erase("trip")
	p.collision_layer=2
	p.velocity=Vector3.ZERO
	p.position=g.world.ground(p.here)+Vector3.UP*.05
	p.halt()
	p.direct("Explore")
	p.cooldown=randf_range(1.,4.)
	g.spacing.refresh=0.

# It goes home too, with nobody on it.
func leave_empty(o:Dictionary):
	if not is_instance_valid(o.get("node")):return
	var ghost:=o
	ghost.empty=true
	ghost.stage="off"
	if o.by=="boat":
		launch(o,lanes(o)[1])
		o.leave=30.
		o.enter=0.
	o.moored=false
	o.end=o.long

# --- When nobody is watching ------------------------------------------------

func set_off_unseen(o:Dictionary):
	for r in goers(o):
		var p=g.register.actor(r)
		if p==g.player:continue
		if p:
			carried.erase(p)
			p.mind.erase("trip")
			g.register.pack(p)
			g.register.take_out(p)
		if not r.has("saved"):
			o.going.erase(r.id)
			continue
		r.erase("wakes")
		r.where="out"
		r.trip=o.id
		if r.id not in o.on:o.on.append(r.id)
	free_node(o)
	o.stage="out"
	count.trips+=1
	decide_day(o)
	touch()

func land_unseen(o:Dictionary):
	for r in goers(o):
		if r.where!="out":continue
		home(r,o,null)
		r.where="upstairs"
		r.back=g.minutes+randf_range(3.,40.)
	free_node(o)
	o.stage="landed"
	touch()

# The world is about to be swept away. Everybody ends up wherever they were heading.
func leave_floor():
	for o in plans.get(today(),[]):
		match o.stage:
			"gather":
				for r in goers(o):
					var p=g.register.actor(r)
					if p and p.mind.has("trip"):
						p.mind.erase("trip")
						p.direct("Explore")
			"board":set_off_unseen(o)
			"off":
				for p in carried.keys():
					if is_same(carried[p],o):put_away(p,o)
				if o.get("empty",false):o.stage="landed"
				else:
					o.stage="out"
					decide_day(o)
			"back":
				for p in carried.keys():
					if is_instance_valid(p) and is_same(carried[p],o):set_down(p,o)
				land_unseen(o)
		o.erase("node")
		o.erase("wake")
		o.moored=false
	carried.clear()

# --- In words ---------------------------------------------------------------

# Something worth telling, if they went anywhere lately.
func tale(r:Dictionary)->Dictionary:
	if r.get("trips",[]).is_empty():return {}
	var t:Dictionary=r.trips[-1]
	return t if g.minutes-t.at<4.*DAY and t.told<14 else {}

# Just back, and hardly told anybody yet.
func bursting(r:Dictionary)->bool:
	var t:=tale(r)
	return not t.is_empty() and t.told<5 and g.minutes-t.at<1.5*DAY

func shared(a:Dictionary,b:Dictionary)->bool:
	var x:=tale(a)
	return not x.is_empty() and b.id in x.with

# The number creeps up. Nobody lies, exactly.
func tell(r:Dictionary)->String:
	var t:=tale(r)
	if t.is_empty():return ""
	var words:String=t.line.replace("{n}",str(t.n))
	t.told+=1
	t.n=ceili(t.n*randf_range(1.05,1.6))+randi_range(0,1)
	count.told+=1
	return words.replace("[1]","[%s]"%t.thing)

func words_for(o:Dictionary)->String:
	var n:int=o.going.size()
	match o.stage:
		"":return "%d going"%n if o.get("asked",false) else ""
		"gather":return "%d getting their things"%n
		"board":return "%d of %d aboard"%[o.on.size(),n]
		"off","out":return "%d out for the day"%o.on.size() if not o.get("empty",false) else "Back"
		"back":return "Just getting back"
		"landed":return "Back"
		"called off":return {"nobody":"Nobody fancied it","storm":"Too rough to sail","late":"Missed it today"}.get(o.get("why",""),"Called off")
	return ""

func whereabouts(r:Dictionary)->Array:
	for o in plans.get(today(),[]):
		if r.id in o.going:return ["Out for the day · "+title(o).to_lower(),"Back about "+Lib.clock(o.ends)]
	return ["Out for the day",""]
