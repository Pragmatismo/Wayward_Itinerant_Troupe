extends RefCounted
## Everybody the hotel knows about, whether or not they are walking around.
## People come and go. Their record stays. Nothing here is written to disk yet.
const Maker=preload("res://runtime/guests/maker.gd")
const FIRST_DAY=867974400 # Day 1 is Friday 4 July 1997, near enough.
const FLOORS=6
const DOORS=24
var g
var maker=Maker.new()
var records:={}
var parties:={}
var actors:={}
var rooms:={}
var expected:={}
var coming:=0
var revision:=0
var wait:=0.
signal changed

func setup(game):
	g=game
	maker.setup(g.base)

func touch():
	revision+=1
	changed.emit()

static func date(minutes:float,year:=false)->String:
	var d:=Time.get_datetime_dict_from_unix_time(FIRST_DAY+floori(minutes/1440.)*86400)
	var text:String="%s %d %s"%[["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"][d.weekday],d.day,["January","February","March","April","May","June","July","August","September","October","November","December"][d.month-1]]
	return text+" %d"%d.year if year else text

func of(p)->Dictionary:
	if not is_instance_valid(p) or not p.identity:return {}
	return records.get(p.identity.get("guest",""),{})

func actor(r:Dictionary):
	var p=actors.get(r.get("id",""))
	return p if is_instance_valid(p) and not p.is_queued_for_deletion() else null

func party(r:Dictionary)->Dictionary:return parties.get(r.get("party",""),{})
func room(r:Dictionary)->int:
	var p:=party(r)
	return p.keys[p.rooms[r.id]] if p and p.get("keys") else 0

func log_event(r:Dictionary,text:String):
	r.events.append({"at":g.minutes,"text":text})

# --- Bookings ---------------------------------------------------------------

func file(p:Dictionary)->Dictionary:
	parties[p.id]=p
	p.booked=g.minutes
	p.status="Expected"
	# Long weekends start on a Friday and working weeks on a Monday.
	match posmod(floori(p.get("due",g.minutes)/1440.)+5,7):
		5:p.nights=Maker.weighted({3:56,4:12,7:32})
		1:p.nights=Maker.weighted({3:8,4:62,7:30})
	for r in p.members:
		records[r.id]=r
		r.where="expected"
	keys(p)
	touch()
	return p

func book(design:Dictionary,limit:int)->Dictionary:
	return file(maker.party(design,clampi(limit,1,4)))

# The travel company decides which floor you deserve.
func keys(p:Dictionary):
	var span:Array=maker.companies[p.company].floors
	var free:=[]
	for floor_number in range(1,FLOORS+1):
		for door in range(1,DOORS+1):
			var n:=floor_number*100+door
			if not rooms.has(n):free.append(n)
	var wanted:=free.filter(func(n):return n/100>=span[0] and n/100<=span[1])
	wanted.shuffle()
	p.keys=[]
	for first in wanted+free:
		var row:=range(first,first+p.room_count)
		if row.all(func(n):return n in free):
			p.keys=row
			break
	while p.keys.size()<p.room_count:p.keys.append(FLOORS*100+100+rooms.size()+p.keys.size())
	for n in p.keys:rooms[n]=p.id

func arrive(p:Dictionary):
	if p.status=="Here":return
	p.status="Here"
	p.arrived=g.minutes
	p.leaves=(floorf(g.minutes/1440.)+p.nights)*1440.+randf_range(540.,660.)
	for r in p.members:
		log_event(r,"Checked in to room %d"%room(r))
	touch()

# The taxi party has reached the lift. Anyone who could not get out of the cab follows.
func settle(p:Dictionary):
	arrive(p)
	for r in p.members:
		if r.where=="expected":
			r.where="upstairs"
			r.back=g.minutes+randf_range(14.,50.)

func release(p:Dictionary):
	for n in p.keys:rooms.erase(n)

# A taxi that never came. Nobody was here, so nobody is missed.
func cancel(p:Dictionary):
	if not p or p.status!="Expected":return
	release(p)
	for r in p.members:
		records.erase(r.id)
		maker.taken.erase(r.name)
	parties.erase(p.id)
	touch()

# --- Turning up -------------------------------------------------------------

# Hands out one person at a time, but invents them a whole party at once.
func next(source:String,design:Dictionary,job:="")->Dictionary:
	if job:
		var r:Dictionary=maker.employ(design,job)
		maker.brief(r)
		records[r.id]=r
		r.where="here"
		touch()
		return r
	var line:Array=expected.get(source,[]).filter(func(r):return r.where=="expected" and records.has(r.id))
	if line.is_empty():
		var room_for:=1+maxi(0,coming-1)
		for entry in g.behaviour.queue:
			if not entry[1] and (entry[0] if entry[0] else g.behaviour.default_group())==source:room_for+=1
		var p:=book(design,room_for)
		arrive(p)
		line=p.members.duplicate()
	coming=maxi(0,coming-1)
	expected[source]=line
	return line.pop_front()

# There was nowhere to stand. Put them back at the front of the line.
func missed(source:String,r:Dictionary):
	if r.kind=="guest":expected[source]=[r]+expected.get(source,[]).filter(func(m):return m!=r)
	else:records.erase(r.id)

func meet(r:Dictionary,p):
	p.identity.guest=r.id
	actors[r.id]=p
	r.where="here"
	touch()

# Saved characters, map staff and anyone given a new job. Runs whenever work is assigned.
func adopt(p,job:=""):
	var body:Dictionary=p.identity.get("appearance",{})
	if not body:return
	var r:=of(p)
	if r.is_empty():
		# Somebody in particular is the same person every time the game starts.
		var key:String=str(body.get("person","")) if body.get("person","") else str(p.identity.get("resident",""))
		var luck:=randi()
		var used:=[maker.voice.used,maker.voice.recent]
		if key:
			seed(hash(key))
			maker.voice.used={}
			maker.voice.recent=[]
		r=maker.enrol(body,p.identity.name,job)
		if job:
			maker.brief(r)
			records[r.id]=r
		else:
			var alone:=maker.alone(r)
			if key:seed(luck)
			arrive(file(alone))
		if key:
			maker.voice.used=used[0]
			maker.voice.recent=used[1]
			seed(luck)
		g.characters.know(r,body)
	elif (r.job if r.kind=="staff" else "")!=job:
		if job:
			if r.kind=="guest":r.trade=r.job
			r.kind="staff"
			r.job=job
			maker.brief(r)
			log_event(r,"Started work as "+maker.card(job).a)
		else:
			r.kind="guest"
			r.job=r.get("trade","out_of_work")
			if party(r):maker.finish(r)
			else:arrive(file(maker.alone(r)))
	meet(r,p)

# The same person, not quite as they were.
func renew(r:Dictionary,body:Dictionary,what:String):
	if r.kind=="guest" and body.get("about",{}).get("job"):r.job=body.about.job
	for key in ["age","home","status"]:if body.get("about",{}).get(key):r[key]=body.about[key]
	for key in body.get("personality",{}):r.traits[key]=body.personality[key]
	maker.own(r,body)
	maker.finish(r)
	log_event(r,what)
	touch()

# --- Up and down ------------------------------------------------------------

func take_out(p):
	# Whoever they were with ought to know.
	g.romance.gone(p)
	if p.chat:p.chat.leave(p)
	if p.job:p.job.finish()
	g.orders.forget(p)
	if g.chosen==p:g.chosen=null
	if g.watching==p:g.watching=null
	g.outfits.pending.erase(p)
	g.people.erase(p)
	if g.ui:
		g.ui.roster_labels.erase(p)
		if g.ui.inspecting==p:g.ui.inspecting=null
	p.floor_id=""
	p.hide()
	p.queue_free()
	g.spacing.refresh=0.
	g.changed()

# The room is not built yet, so upstairs means out of sight with everything remembered.
func upstairs(p):
	var r:=pack(p)
	if r:
		r.where="upstairs"
		r.back=g.minutes+randf_range(14.,50.)
		log_event(r,"Went up to room %d"%room(r))
	take_out(p)
	touch()

# Puts somebody away with everything they know.
func pack(p)->Dictionary:
	var r:=of(p)
	if p.job:p.job.finish()
	if p.order:g.orders.cancel(p.order)
	if r:
		g.behaviour.change_back(p,true)
		r.saved={"identity":p.identity,"mind":{}}
		for key in ["needs","day","events","history","drinks","energy","mood","enjoying","marks","familiar","rules"]:r.saved.mind[key]=p.mind[key]
		r.saved.since=g.behaviour.elapsed
		r.saved.at=g.minutes
		if p.mind.has("employment"):
			var work:Dictionary=p.mind.employment
			r.saved.work={"job":work.job.id,"team":work.team,"floor":work.floor,"id":p.mind.id}
			r.erase("rota")
		actors.erase(r.id)
	return r

# --- Staff who are not here -------------------------------------------------

func away(resident:String)->bool:
	return records.values().any(func(r):return r.has("saved") and r.saved.identity.get("resident")==resident)

func send_away(p):
	var r:=pack(p)
	r.where="away"
	take_out(p)
	touch()

func return_to_work(r:Dictionary,why:="Back at work",at=null):
	var work:Dictionary=r.saved.work
	if g.map_id!=work.floor:return
	var chosen=g.chosen
	if at==null:at=g.world.portals.get(g.config.get("lift",""),Vector2(g.spawn_point.x,g.spawn_point.z))
	var p=g.spawn_actor(r.saved.identity,at)
	g.chosen=chosen
	if not p:return
	g.behaviour.assign(p,work.job,work.team,work.id,null,g.characters.record(g.world.plan.get("people",{}).get(work.id,{})))
	p.mind.merge(r.saved.mind,true)
	p.mind.needs.clear()
	g.feelings.rested(p,g.minutes-r.saved.at,g.rest.RATE)
	r.erase("saved")
	r.erase("absent")
	if r.erase("wakes"):g.behaviour.log_event(p,why)
	else:log_event(r,why)

func come_down(r:Dictionary,at=null):
	if not r.has("saved"):
		g.behaviour.spawn("","","",g.world.portals[g.config.lift],r)
		return
	var chosen=g.chosen
	var p=g.spawn_actor(r.saved.identity,at if at!=null else g.world.portals[g.config.lift])
	g.chosen=chosen
	if not p:return
	g.behaviour.assign(p)
	p.mind.merge(r.saved.mind,true)
	# Time spent upstairs does not make anybody hungrier. They have biscuits.
	for key in p.mind.needs:p.mind.needs[key]+=g.behaviour.elapsed-r.saved.since
	g.feelings.rested(p,g.minutes-r.saved.at,(g.rest.NAP if r.get("nap",false) else g.rest.RATE) if r.erase("wakes") else g.feelings.IDLE)
	r.erase("saved")
	if at==null:g.behaviour.log_event(p,"Came down from room %d"%room(r))

func goodbye(p,r:Dictionary):
	g.romance.parted(r)
	g.reviews.leaving(r)
	if is_instance_valid(p):take_out(p)
	actors.erase(r.id)
	r.where="left"
	r.erase("saved")
	log_event(r,"Checked out")
	var group:=party(r)
	if group and group.members.all(func(m):return m.where in ["left","expected"]):
		group.status="Left"
		release(group)
	touch()

func tick(dt:float):
	wait-=dt
	if wait>0. or not g.config.has("lift"):return
	wait=.5
	var lift=g.world.portals.get(g.config.lift)
	var public:bool=not g.config.maps[g.map_id].get("staff_only",false)
	for r in records.values():
		if r.where=="upstairs" and g.minutes>=r.back and lift!=null and public:
			var group:=party(r)
			if group.get("leaves",INF)<=g.minutes:goodbye(null,r)
			elif r.has("saved") and g.rest.drowsy(r.saved.mind):
				r.where="asleep"
				r.nap=false
				r.wakes=(floorf(g.minutes/1440.)+(1. if g.rest.clock()>720. else 0.))*1440.+randf_range(390.,560.)
				log_event(r,"Went to bed")
			else:come_down(r)
			break
	for group in parties.values():
		if group.status!="Here" or group.leaves>g.minutes:continue
		if group.members.any(func(r):return actor(r)==g.player):
			group.leaves+=1440.
			continue
		for r in group.members:
			if r.where!="out":leave(r,lift)

# Finish what you are doing, find the lift, go home.
func leave(r:Dictionary,lift):
	var p=actor(r)
	if not p:
		if r.where!="left":goodbye(null,r)
		return
	if p.floor_id!=g.map_id or lift==null:return goodbye(p,r)
	if p.job or p.order or p.action or p.asleep or p.swim.phase or p.mind.visit or p in g.delivery.guests:return
	p.mind.erase("bedtime")
	if not r.has("leaving"):
		r.leaving=g.behaviour.elapsed
		g.behaviour.change_back(p,true)
		p.direct("Delivery")
		p.mind.why="Going home"
		p.go(lift,.6)
	elif p.here.distance_to(lift)<2.2 or g.behaviour.elapsed-r.leaving>120.:goodbye(p,r)
	elif not p.moving():p.go(lift,.9)

# --- In words ---------------------------------------------------------------

const LOOKS={"she":["she","her","she's","is","goes","has"],"he":["he","his","he's","is","goes","has"],"they":["they","their","they're","are","go","have"]}
static func nights(n:int)->String:return "%s nights"%{3:"three",4:"four",7:"seven"}.get(n,str(n))
static func and_list(list:Array)->String:
	if list.size()<2:return "".join(list)
	return ", ".join(list.slice(0,-1))+" and "+str(list[-1])

func hotel()->String:return g.config.get("hotel","the "+str(g.config.title).capitalize()+" Hotel")

# Third person, with the useful parts in bold.
func situation(r:Dictionary)->String:
	var w:Array=LOOKS[r.says]
	var out:=""
	var p=actor(r)
	if r.kind=="staff":
		var name:String=g.shifts.definitions.get(r.job,{}).get("name","").to_lower()
		out="[b]%s[/b] works at %s"%[r.first,hotel()]
		if r.job=="run_event":out="[b]%s[/b] runs [b]%s[/b] at %s"%[r.first,g.events.defs.get(r.get("event",""),{}).get("name","events").to_lower(),hotel()]
		elif name:out+=" as a [b]%s[/b]"%name
		var work:Dictionary=p.mind.get("employment",{}) if p else {}
		if work.get("area"):out+=", as part of the [b]%s[/b]"%str(work.area).to_upper()
		out+="."
		if p:out+=" %s %s."%[w[2].capitalize(),"on duty now" if p.mind.has("shift") else "off duty"]
	else:
		var group:=party(r)
		out="[b]%s[/b] %s [b]room %d[/b] at %s."%[r.first,{"expected":"has booked","left":"stayed in"}.get(r.where,"is a guest in"),room(r),hotel()]
		out+=" %s [b]%s[/b], %s."%[{"left":"The stay was","expected":"That's"}.get(r.where,w[2].capitalize()+" here for"),nights(group.nights),maker.reasons[group.reason].why]
		if r.links:out+=" %s came with %s."%[w[0].capitalize(),and_list(r.links.map(func(l):return "%s %s [b]%s[/b]"%[w[1],l.says,l.first]))]
		if r.where in ["here","upstairs","asleep","out"]:out+=" %s home on [b]%s[/b]."%[w[0].capitalize()+" "+w[4],date(group.leaves)]
	return out
