extends RefCounted
## Everything that is put on: classes, quizzes, dances and the bagpipes. The hotel
## schedule says what, when and in which room. A file in assets_3d/events says how it
## goes. Somebody from the hotel can run one, or somebody can come in to do it.
const Layers=preload("res://layers.gd")
const Lesson=preload("res://runtime/events/lesson.gd")
const Stage=preload("res://runtime/events/stage.gd")
const Lib=preload("res://brochure/activity_library.gd")
const Words=preload("res://runtime/talk/words.gd")
const Plan=preload("res://plan.gd")
const Maker=preload("res://runtime/guests/maker.gd")
const BEFORE=50.    # Minutes ahead that a room is looked over and a leader sent for.
# Rooms nobody would put a class in unless told to.
const DULL=["kitchen","store","office","toilet","lift","elevator","stairs","freezer","cupboard","laundry","staff"]
var g
var stage=Stage.new()
var defs:={}
var common:={}
var live:=[]
var said:={}        # line -> how often, so nothing wears out
var kept:={}        # model/variant clips without their props
var taken:={}       # equipment set aside for a class
var history:=[]
var regulars:={}    # event -> the same visitor each week
var wait:=0.
var racket_at:=0.
var problems:=[]

func setup(game):
	g=game
	stage.setup(g)
	reload()
	for e in g.schedule.events:dress(e)

# Reads every file again. Anything wrong is said out loud rather than quietly skipped.
func reload():
	defs.clear()
	problems.clear()
	var folder:String=g.base.path_join("events")
	for file in Layers.files(folder):
		if file.get_extension()!="json":continue
		var d=JSON.parse_string(Layers.text(folder.path_join(file)))
		if not d is Dictionary:
			problems.append(file+" is not valid JSON")
			continue
		if file=="common.json":
			common=d
			continue
		d.id=file.get_basename()
		var wrong:=check(d)
		if wrong:problems.append(file+": "+wrong)
		else:defs[d.id]=d
	for text in problems:push_warning("events/"+text)

static func check(d:Dictionary)->String:
	for key in ["name","icon","activity","people","spots","during"]:
		if not d.has(key):return "needs \"%s\""%key
	if not Lib.activities.has(d.activity):return "unknown activity "+str(d.activity)
	if not d.people is Array or d.people.size()!=2:return "people should be [fewest, most]"
	if not ["seats","mat","floor"].any(func(k):return d.spots.has(k)):return "spots needs seats, mat or floor"
	var fault:=[""]
	var look:=func(node,again):
		if node is Array:
			for n in node:again.call(n,again)
			return
		if not node is Dictionary:
			fault[0]="a step should be in { }"
			return
		for key in ["in order","one of"]:
			if node.has(key):return again.call(node[key],again)
		for key in ["times","chance"]:
			if node.has(key):
				if not node.has("do"):fault[0]=key+" needs a \"do\""
				else:again.call(node.do,again)
				return
		if not ["say","show","try","walk","wait","question","answers","scores","clap"].any(func(k):return node.has(k)):fault[0]="no such step: "+JSON.stringify(node)
		if node.has("say") and not d.get("lines",{}).has(node.say):fault[0]="no lines called "+str(node.say)
	for part in ["start","during","finish"]:look.call(d.get(part,[]),look)
	if fault[0]=="" and JSON.stringify(d.during).contains("\"question\"") and d.get("questions",[]).is_empty():return "asks questions but has none"
	return fault[0]

# --- What is on -------------------------------------------------------------

# Fill in the gaps in a line on the schedule.
func dress(e:Dictionary):
	if not e.has("event") or not defs.has(e.event):
		e.erase("event")
		return
	var d:Dictionary=defs[e.event]
	e.activity=d.activity
	if not e.get("name"):e.name=d.name
	for key in ["place","leader"]:
		if not e.has(key):e[key]=""

func usual_room(d:Dictionary)->String:
	var list:=stage.rooms()
	for word in d.get("rooms",[]):
		for name in list:
			if word.to_lower() in Array(name.to_lower().replace("-"," ").split(" ")):return name
	var open:=list.filter(func(n):return not DULL.any(func(w):return n.to_lower().contains(w)))
	var best:=""
	var top:=0
	for name in open:
		var area:=stage.room(name)
		var n:=0
		if d.spots.has("seats"):n=g.active_objects.filter(func(o):return o.f.model in d.spots.seats and stage.inside(area,o.at)).size()
		else:n=mini(60,stage.samples(area,60).size())
		if n>top:
			top=n
			best=name
	return best

# Somebody books a class at a moment's notice.
func book(id:String,place:="",at:=-1.,leader:="",day:=-1)->Dictionary:
	var d:Dictionary=defs[id]
	if day<0:day=g.schedule.today()
	if at<0.:at=ceilf((fposmod(g.minutes,1440.)+45.)/15.)*15.
	var e:={"name":d.name,"event":id,"activity":d.activity,"place":place,"leader":leader,"starts":int(at),"ends":mini(1439,int(at+d.get("minutes",60))),"days":[],"date":day}
	dress(e)
	g.schedule.events.append(e)
	g.schedule.touch()
	g.talk.survey=-1.
	return e

# Somebody has altered the booking. If nobody has started yet, get ready all over again.
func changed(e:Dictionary):
	dress(e)
	var ev=running(e)
	if ev and not ev.started():
		ev.finish("")
		e.ran=-1
	elif ev==null:e.erase("ran")
	g.talk.survey=-1.
	g.schedule.touch()

func cancel(e:Dictionary):
	for ev in live.duplicate():
		if is_same(ev.entry,e):ev.finish("cancelled")
	g.schedule.events.erase(e)
	g.schedule.touch()

func today()->Array:
	return g.schedule.events.filter(func(e):return e.has("event") and g.schedule.on_day(e,g.schedule.today()))

# The one somebody has in their planner, if this is that.
func about(id:String,at:float)->Dictionary:
	for e in g.schedule.events:
		if e.has("event") and e.activity==id and g.schedule.on_day(e,floori(at/1440.)) and fposmod(at,1440.)>=e.starts-46. and fposmod(at,1440.)<e.ends-15.:return e
	return {}

func running(e:Dictionary):
	for ev in live:
		if is_same(ev.entry,e):return ev
	return null

func tick(dt:float):
	for ev in live.duplicate():ev.tick(dt)
	wait-=dt
	if wait>0.:return
	wait=.5
	if g.config.maps[g.map_id].get("staff_only",false):return
	var day:int=g.schedule.today()
	var now:float=fposmod(g.minutes,1440.)
	for e in g.schedule.events.filter(func(e):return e.get("date",day)<day):cancel(e)
	for e in today():
		if e.get("ran",-1)==day or now<e.starts-BEFORE or now>e.ends-15.:continue
		if g.behaviour.regions.is_empty() and not e.place:continue
		e.ran=day
		open(e,day*1440.+e.starts)
	for ev in live.duplicate():
		if ev.entry not in g.schedule.events:ev.finish("cancelled")
		elif not ev.started():
			ev.starts=floorf(ev.starts/1440.)*1440.+ev.entry.starts
			ev.ends=ev.starts+ev.entry.ends-ev.entry.starts
		# A class will not stand about in the rain. A piper might.
		if not ev.over and ev.outdoors and g.weather>=2 and not ev.def.get("stubborn",false) and ev.stage in ["gather","run"]:
			ev.speak("rained off")
			ev.finish("rained off")
	reserve()

# Where it says on the schedule, or where its leader works, or the best room for it.
func where(e:Dictionary)->String:
	if e.place:return e.place
	for r in g.register.records.values():
		if r.get("zone","") and (r.id==e.leader or not e.leader and r.get("event","")==e.event) and stage.room(r.zone):return r.zone
	return usual_room(defs[e.event])

func open(e:Dictionary,at:float):
	var d:Dictionary=defs[e.event]
	var place:=where(e)
	var area:=stage.room(place)
	var ev=Lesson.new()
	ev.setup(self,e,at)
	if area:
		ev.area=area
		ev.stand=stage.find(area,d.spots,int(d.people[1]))
	if ev.stand.is_empty():
		g.note("No room for %s in %s"%[e.name,place if place else "any named region"])
		history.push_front({"at":at,"event":e.event,"name":e.name,"place":place,"why":"no room","people":0})
		return null
	ev.outdoors=g.behaviour.exposed(ev.stand.at)
	live.append(ev)
	g.talk.chats.append(ev.voice)
	return ev

func ended(ev):
	var who=g.register.actor(ev.record) if ev.record else null
	if who and who.mind:who.mind.erase("wanted")
	live.erase(ev)
	history.push_front({"at":ev.starts,"event":ev.def.id,"name":ev.title(),"place":ev.room(),"why":ev.why,"people":ev.count.most,"leader":ev.record.get("id",""),"count":ev.count})
	if history.size()>60:history.pop_back()
	if ev.record:
		if ev.why:g.register.log_event(ev.record,"%s: %s"%[ev.title(),ev.why])
		else:g.register.log_event(ev.record,"Ran %s for %d"%[ev.title(),ev.count.most])

func reset():
	for ev in live.duplicate():
		ev.items.clear()
		ev.finish("")
	taken.clear()

# --- Who runs it ------------------------------------------------------------

func candidates(ev)->Array:
	var list:=[]
	var staff:Array=g.register.records.values().filter(func(r):return r.kind=="staff" and r.where!="left" and not g.schedule.away(r,g.schedule.today()))
	if ev.entry.leader and g.register.records.has(ev.entry.leader):return [g.register.records[ev.entry.leader]]
	for r in staff:
		if r.job=="run_event" and r.get("event","")==ev.def.id:list.append(r)
	if list:return list
	if ev.def.get("leader",{}).get("from","outside")=="hotel":
		for job in ev.def.leader.get("jobs",[]):
			for r in staff:
				if Lib.job_fits(r.job,job) and r.id not in ev.busy and g.register.actor(r) and g.register.actor(r)!=g.player:list.append(r)
	# Better the one with colleagues than the only person who can pour a drink.
	if list:
		var cover:=func(r):return staff.filter(func(q):return q.job==r.job and g.register.actor(q) and g.register.actor(q).mind.has("shift")).size()
		var most:int=list.map(cover).max()
		return [list.filter(func(r):return cover.call(r)==most).front()]
	return [visitor(ev.def)]

# Somebody new, who will be the same person next week.
func visitor(d:Dictionary)->Dictionary:
	if regulars.has(d.id) and g.register.records.has(regulars[d.id]):return g.register.records[regulars[d.id]]
	var design:Dictionary=g.behaviour.sources.get(g.behaviour.default_group(),{})
	var r:Dictionary=g.register.maker.employ(design,"run_event")
	r.event=d.id
	r.visitor=true
	r.where="away"
	r.vehicle=g.commute.suits(r)
	g.register.maker.brief(r)
	g.register.records[r.id]=r
	regulars[d.id]=r.id
	g.register.touch()
	return r

# The person, once they are here with nothing in their hands.
func leader_for(ev):
	if ev.record.is_empty():ev.record=candidates(ev)[0]
	var r:Dictionary=ev.record
	var p=g.register.actor(r)
	if p==null:
		if r.where=="away" and g.minutes>=ev.starts-g.commute.HEAD_START:g.commute.fetch(r)
		return null
	if p==g.player or p.floor_id!=g.map_id or g.commute.busy(p):return null
	if p.mind.has("leads") or p.asleep or p.orders!="Explore" or p.swim.phase or p in g.delivery.guests or p==g.delivery.worker:return null
	# Hotel staff finish what they are doing and come over in good time.
	if g.minutes<ev.starts-(g.commute.HEAD_START if r.job=="run_event" else 13.+g.shop.notice(p)):return null
	# No new orders from now on. If they still cannot get away, ask somebody else.
	if p.mind.has("shift"):p.mind.wanted=true
	if p.order or p.action or p.mind.visit or p.held or p.mind.get("tray_count",0) or p.job and p.job.ticket:
		if g.minutes>ev.starts+6. and not ev.entry.leader and r.job!="run_event" and candidates(ev)[0].id!=r.id:
			p.mind.erase("wanted")
			ev.busy.append(r.id)
			ev.record={}
		return null
	if p.job:
		if p.job.ticket or p.job.purchase or p.job.appointment or g.shop.serving(p):return null
		p.job.cancel()
		return null
	# The shop gets shut first, and nobody gets shut in it.
	if g.shop.locking(p):return null
	p.mind.erase("wanted")
	return p

# When somebody who runs events needs to be here.
func hours(r:Dictionary,day:int)->Array:
	var out:=[]
	for e in g.schedule.events:
		if not e.has("event") or not g.schedule.on_day(e,day):continue
		var theirs:bool=e.leader==r.id or not e.leader and r.get("event","")==e.event
		if theirs:out.append([e.starts-35,e.ends+12])
	out.sort_custom(func(a,b):return a[0]<b[0])
	return out

# --- Who turns up -----------------------------------------------------------

func of(p):return p.mind.get("event") if p.mind else null
func has(p)->bool:return p.mind!=null and (p.mind.has("event") or p.mind.has("leads"))

# Nothing else gets decided for somebody while they are taking part.
func holds(p)->bool:
	if not has(p):return false
	var ev=p.mind.get("leads",p.mind.get("event"))
	if ev==null or ev.over or ev not in live or not (p==ev.leader or p in ev.people):
		p.mind.erase("leads")
		p.mind.erase("event")
		return false
	if not ev.holds(p):return false
	p.cooldown=.6
	return true

# Could they put everything down and go?
func loose(p)->bool:
	if p==g.player:return not p.job and not p.action and not p.order and not p.swim.phase
	if p.action or p.order or p.asleep or p.orders!="Explore" or p.mind.needs or p.mind.visit or p.mind.meal or p.mind.drink or p.mind.has("flow"):return false
	if p.chat:
		if p.chat.stage!="off":
			if p.chat.people.size()>2:p.chat.leave(p)
			else:p.chat.excuse("due",p)
		return false
	if p.swim.phase or p.swim.wet or p.before_swim:
		if p.swim.phase=="play":p.swim.leave(p)
		elif not p.swim.phase and not p.job and not p.swim.wet:g.behaviour.change_back(p)
		return false
	if p.job:
		if p.job.automatic and p.job.leader==p and not p.job.leaving and not p.job.ticket and not p.job.purchase and not p.job.appointment:p.job.cancel()
		return false
	return true

func join(p,ev)->bool:
	if not ev.open() or has(p) or p==ev.leader:return false
	if g.talk.outings.has(p):g.talk.outings.drop(p,g.talk.outings.of(p))
	if g.romance.has(p):g.romance.drop(p)
	g.talk.outings.watching.erase(p)
	ev.join(p)
	return true

# Somebody at a loose end hears there is something on.
func drawn(p)->bool:
	if p==g.player or p.mind.has("shift") or p.mind.energy<.25 or p.mind.get("passed",-INF)>g.minutes-9.:return false
	for ev in live:
		if not ev.open() or g.planner.soon(g.register.of(p),40.):continue
		p.mind.passed=g.minutes
		if keen(p,ev)*clampf(1.25-p.here.distance_to(ev.stand.at)/70.,.25,1.)*(.55 if ev.started() else 1.)>randf():return join(p,ev)
	return false

# 0 is not on your life.
func keen(p,ev)->float:
	var r:Dictionary=g.register.of(p)
	if ev.activity() in r.get("hates",[]) or r.is_empty():return 0.
	var v:float=.2+g.feelings.taste(p,ev.activity())*.3+g.talk.whim_today(p,ev.def.id)*.13+(p.mind.mood-55.)*.002
	if g.planner.wants(r,ev.activity()):v+=.25
	for q in ev.people:
		if g.talk.tie(r,g.register.of(q).id).get("bond",0.)>=45:v+=.18
	# Half full looks better than empty.
	v+=minf(.15,ev.people.size()*.025)
	v-=g.feelings.weary(p.mind)*maxf(0.,-Lib.feels(ev.activity()).x)*.25
	return clampf(v*clampf(g.planner.amount()+.3,.3,1.3),0.,.9)

# --- Bothering everybody else -----------------------------------------------

# Bagpipes carry. Most people have a view.
func racket(ev):
	if g.behaviour.elapsed<racket_at:return
	racket_at=g.behaviour.elapsed+randf_range(5.,10.)
	var n:Dictionary=ev.def.get("noise",{})
	if n.is_empty():return
	var near:Array=g.local_cast().filter(func(p):return p!=g.player and not has(p) and p.mind and p.mind.has("mood") and not p.asleep and p.visible and p.here.distance_to(ev.stand.at)<n.get("reach",16.) and g.register.of(p))
	near.shuffle()
	# They notice again every so often, and mention it less often than that.
	var fresh:Array=near.filter(func(p):return ev.heard.get(p,-INF)<g.minutes-14.).slice(0,2)
	for p in fresh:
		ev.heard[p]=g.minutes
		var r:Dictionary=g.register.of(p)
		var t:Dictionary=r.get("traits",{})
		var aloud:bool=p==fresh[0] and not ev.piped.has(p)
		if aloud:ev.piped[p]=true
		if p.job==null or p.job.phase=="nodes":p.mind.gaze={"at":ev.stand.at,"until":g.minutes+randf_range(2.,5.)}
		if p.mind.has("shift"):continue
		var other=near.filter(func(q):return q!=p and q.here.distance_to(p.here)<3.4 and g.talk.tie(r,g.register.of(q).id).get("says","") in g.talk.PAIRS)
		var sunny:float=t.get("fun",50)*.6+t.get("adventure",50)*.4-t.get("temper",50)*.4
		if other:
			g.feelings.moment(p,"negative","%s, just when it was getting romantic"%n.get("what","the noise"),ev.activity(),{"topic":"noise","what":n.get("what","a noise")})
			if aloud:ev.remark(p,"lovebirds",{"B":g.register.of(other[0]).first})
		elif sunny>42. and randf()<.6:
			g.feelings.moment(p,"positive",n.get("what","the noise")+", of all things",ev.activity(),{"topic":"noise","what":n.get("what","a noise")})
			if aloud:ev.remark(p,"rather like it")
		else:
			g.feelings.moment(p,"negative",n.get("what","the noise"),ev.activity(),{"topic":"noise","what":n.get("what","a noise")})
			if aloud:ev.remark(p,"bystander")
			# Some of them have had enough of this bench.
			if p.job and p.job.automatic and not p.job.leaving and p.job.leader==p and p.job.phase=="nodes" and not p.job.ticket and not p.chat and randf()<.4:p.job.cancel()

# --- Things -----------------------------------------------------------------

# Set the room's own equipment aside, so nobody unrolls a mat in the middle of it all.
func reserve():
	taken.clear()
	for ev in live:
		if not ev.def.spots.has("mat") or g.minutes<ev.starts-EARLY_CLEAR:continue
		for o in g.active_objects:
			if o.f.model==ev.def.spots.mat and stage.inside(ev.area,o.at):taken[o.f.id]=ev
const EARLY_CLEAR=8.

func aside(id:String)->bool:return taken.has(id)

func seat_free(p,place:Dictionary)->bool:
	if not is_instance_valid(place.obj.node) or g.orders.tickets.has(place.obj.f.id):return false
	return not g.sessions.any(func(s):return s.obj.node==place.obj.node and s.slot==place.slot and s.leader!=p)

# Put something down that is only here for the event. Nothing is written to the map.
func put(model:String,at:Vector2,yaw:float,variant:="",lift:=0.)->Dictionary:
	var kit:Dictionary=g.World.Cat.entries.get(model,{})
	if kit.is_empty():return {}
	if not variant or not kit.variants.has(variant):variant=kit.variants.keys()[0]
	var f:={"id":Plan.uid(),"kind":"Object","name":kit.title,"notes":"","model":model,"variant":variant,"state":kit.variants[variant].keys()[0],
		"points":[[at.x,at.y]],"rotation":rad_to_deg(yaw),"elevation":g.world.ground(at).y+lift,"width":.7,"depth":1.85,"height":.02}
	g.world.place(f)
	var o:Dictionary=g.world.objects[f.id]
	o.borrowed=true
	return o

func exists(o)->bool:return o is Dictionary and o.has("f") and g.world.objects.has(o.f.id) and is_instance_valid(o.node)

func take_away(o):
	if not exists(o):return
	for s in g.sessions.duplicate():
		if s.obj.get("node")==o.node:s.finish()
	g.world.objects.erase(o.f.id)
	o.node.queue_free()
	if is_instance_valid(o.get("body")):o.body.queue_free()

# "juggle_one" is something held, "dance:twist" is a step from the dance floor and
# "yoga_mat:squat" borrows a move without the mat.
func clip(p,move:String)->Dictionary:
	if not move:return {}
	var key:=move+"/"+str(p.styles)
	if kept.has(key):return kept[key]
	var c:={}
	if move.contains(":"):
		var from:=move.get_slice(":",0)
		if from=="dance":from="activity_dance"
		var doc=g.clip(p.styles,"object",from)
		var id:=move.get_slice(":",1)
		if doc and doc.actions.has(id):
			c=g.Graph.clip(doc,"actions",id,doc.roles[0],doc.variants.keys()[0] if doc.variants else "Default").duplicate(true)
			c.loop=true
	else:
		c=g.clip(p.styles,"prop",move)
		if c:c=c.duplicate(true)
	kept[key]=c
	return c

# The movement on its own, without whatever it was made for.
func bare(move:String,p)->Dictionary:
	var key:="bare/"+move+str(p.styles)
	if not kept.has(key):
		var c:Dictionary=clip(p,move).duplicate(true)
		c.erase("props")
		c.loop=false
		kept[key]=c
	return kept[key]
