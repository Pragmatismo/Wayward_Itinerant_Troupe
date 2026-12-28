extends RefCounted
## Who talks to whom, for how long, and what they remember of it afterwards.
## Friendships, grudges, in-jokes, promises and notes all live on the register, so
## they stay with somebody whether or not they are standing about.
const Words=preload("res://runtime/talk/words.gd")
const Book=preload("res://runtime/talk/phrasebook.gd")
const Chat=preload("res://runtime/talk/chat.gd")
const Settings=preload("res://runtime/talk/settings.gd")
const Gestures=preload("res://runtime/talk/gestures.gd")
const Maker=preload("res://runtime/guests/maker.gd")
const Lib=preload("res://brochure/activity_library.gd")
const PAIRS=["wife","husband","spouse","girlfriend","boyfriend","partner","sweetheart"]
const KIN=["mum","dad","parent","daughter","son","child","sister","brother","sibling"]
const Places=preload("res://runtime/talk/places.gd")
const SEATS=Places.SEATS
const JOKES=12
const NOTES=60
var g
var book
var settings=Settings.new()
var gestures=Gestures.new()
var places=Places.new()
var outings=preload("res://runtime/talk/outings.gd").new()
var chats:=[]
var recent:=[]
var serial:=1
var wait:=0.
var last:=-1.
var survey:=-1.
var local:=[]
var events:=[]
var spots:={}
var clicks:={}
var after:={}
var jokes:=0
# For tuning: how many went looking for company, and how many found it.
var tries:={"asked":0,"went":0,"met":0,"shifted":0,"stuck":0}
signal finished(chat)

func setup(game):
	g=game
	places.g=g
	outings.g=g
	outings.talk=self
	Words.read(g.base)
	open_book()

func reload():
	Words.read(g.base,true)
	open_book()

func open_book():
	book=Book.new(g.base.path_join("people/voices/talk.txt"))
	book.read(g.base.path_join("people/voices/love.txt"))
	for line in book.problems:push_warning("talk.txt "+line)

func floor_changed():
	outings.reset()
	for c in chats.duplicate():drop(c)
	survey=-1.

func drop(c):
	for p in c.people.duplicate():c.leave(p)
	chats.erase(c)

# --- What people are like together ------------------------------------------

# How talkative, from 0 to 1.
static func gab(r:Dictionary)->float:
	var t:Dictionary=r.get("traits",{})
	return clampf((t.get("sociability",50)*.75+t.get("fun",50)*.25)/100.+Words.whim(r,"gab")*.08,0.,1.)

# What a makes of b. Empty if they have never met.
static func tie(a:Dictionary,id:String)->Dictionary:
	for l in a.get("links",[]):
		if l.id==id:return l
	for l in a.get("met",[]):
		if l.id==id:return l
	return {}

func knows(a:Dictionary,b:Dictionary)->bool:return not tie(a,b.id).is_empty()

func click(a:Dictionary,b:Dictionary)->int:
	var key:=pair(a,b)
	if not clicks.has(key):clicks[key]=Maker.click(a,b) if a.get("traits",{}).size()>=10 and b.get("traits",{}).size()>=10 else 50
	return clicks[key]

static func pair(a:Dictionary,b:Dictionary)->String:return a.id+"+"+b.id if a.id<b.id else b.id+"+"+a.id

# -1 cannot stand them, 1 delighted to see them.
func warmth(a:Dictionary,b:Dictionary)->float:
	var l:=tie(a,b.id)
	if l and l.says!="just met":return clampf((click(a,b)-50)/90.+(l.bond-42.)/55.,-1.1,1.1)
	return clampf((click(a,b)-48)/34.,-1.1,1.)

func lately(a:Dictionary,b:Dictionary,minutes:float)->bool:return g.minutes-tie(a,b.id).get("seen",-INF)<minutes

# Free, near enough in age, and likely to get on.
func fancies(a:Dictionary,b:Dictionary)->bool:
	if tie(a,b.id).get("says","") in PAIRS:return true
	return g.romance.may(a,b) and not tie(a,b.id).has("no") and click(a,b)>=44

func introduce(a:Dictionary,b:Dictionary):
	if knows(a,b):return
	if not a.has("met"):a.met=[]
	a.met.append({"id":b.id,"name":b.name,"first":b.first,"says":"just met","click":click(a,b),"bond":26.,"at":g.minutes,"seen":g.minutes,"where":""})
	if a.met.size()>40:
		a.met.sort_custom(func(x,y):return x.bond>y.bond)
		a.met.pop_back()

# --- Where they are ---------------------------------------------------------

func look_about():
	survey=g.minutes
	events.clear()
	for e in g.schedule.events:
		if g.schedule.on_day(e,g.schedule.today()) and e.ends>fposmod(g.minutes,1440.):
			var icon:=Words.icon(e.activity)
			if e.has("event"):icon=g.events.defs.get(e.event,{}).get("icon",icon)
			if icon not in events:events.append(icon)
	spots.clear()
	for o in g.active_objects:
		var id:String=g.feelings.activity_of(o.f.model)
		if not id or not Lib.is_need(id) or id=="clinic":continue
		if not spots.has(id):spots[id]=[]
		spots[id].append(o)
	local=spots.keys().map(func(id):return Words.icon(id))
	if g.lanes:local.append("swim")

func surroundings(p,how:String)->Dictionary:
	var t:={}
	if how=="seated":t.seated=true
	else:t.standing=true
	if how=="water":t.pool=true
	if how=="queue":t.queue=true
	if outings.busy(p):t.watching=true
	var name:String=g.behaviour.place(p.here).to_lower()
	var model:String=p.job.doc.get("asset","") if p.job else ""
	if "bar" in name.split(" ") or model.begins_with("bar_"):t.bar=true
	if model in ["hot_tub","jacuzzi"] or model.contains("tub"):t.hottub=true
	if name.contains("pool") or model=="sun_lounger":t.pool=true
	if ["garden","lawn","terrace","park"].any(func(w):return name.contains(w)):t.garden=true
	if name.contains("fair") or name.contains("big top"):t.fair=true
	if name.contains("arcade") or name.contains("games"):t.games=true
	var out:bool=g.behaviour.exposed(p.here)
	if out and (t.has("garden") or g.behaviour.levels(p.here).y>=2 or g.world.terrain.surf):t.view=true
	var clock:=fposmod(g.minutes,1440.)
	if g.weather:t.rain=true
	elif g.behaviour.sunshine():
		t.sunny=true
		if clock>660. and clock<960.:t.hot=true
	if clock>=300. and clock<660.:t.morning=true
	elif clock>=1080. and clock<1320.:t.evening=true
	elif clock>=1320. or clock<300.:t.late=true
	if events:t.event=true
	return t

func sky()->String:
	var clock:=fposmod(g.minutes,1440.)
	if g.weather>=4:return "storm"
	if g.weather:return "rain"
	if clock<360. or clock>1230.:return "moon"
	return "cloud" if g.fair_bonus==0 else "sun"

# --- Who is free ------------------------------------------------------------

# How they could take part right now, or nothing if they are busy.
func ready(p)->String:
	if p.chat or p.asleep or not p.visible or p.floor_id!=g.map_id or not p.mind or not p.mind.has("mood") or g.register.of(p).is_empty():return ""
	if p.swim.phase=="play" and p.orders=="Explore":return "water"
	if p.swim.phase or p.swim.wet or p in g.delivery.guests or p==g.delivery.worker or p.mind.has("bedtime"):return ""
	if p!=g.player and p.orders!="Explore":return ""
	# People on an outing already have somebody to talk to.
	if outings.has(p) or g.events.has(p) or g.romance.has(p):return ""
	var m:Dictionary=p.mind
	# Nobody starts a story with their legs crossed, or on the way to bed.
	if p!=g.player and (m.needs.has("toilet") or g.rest.drowsy(m,true)):return ""
	if p.job:return at_ease(p)
	if p.action:return ""
	if p.order:return "queue" if p.order.get("phase","")=="Queued" else ""
	if m.visit:return "queue" if m.visit.get("phase","")=="queue" else ""
	if g.shop.holding_up(p):return "queue" if g.shop.waiting(p) else ""
	if p==g.player:return "standing"
	# Staff finish what they are in the middle of. A tray of glasses will not carry itself.
	if m.has("shift"):return "" if p.moving() or m.has("flow") or m.get("tray_count",0) or p.held or g.shop.called(p) else "staff"
	if m.meal or m.drink or m.has("flow"):return ""
	return "walking" if p.moving() else "standing"

func at_ease(p)->String:
	var s=p.job
	if s.phase=="approach" or s.leaving or s.leader!=p or s.ticket or s.purchase or s.appointment or s.actors.size()>1:return ""
	if s.staff_idle:return "" if s.staff_idle.closing or s.staff_idle.engaged() else "staff"
	if p.mind.has("shift") or not s.automatic and p!=g.player:return ""
	if s.key==s.doc.start:return ""
	var model:String=s.doc.get("asset","")
	return "seated" if SEATS.any(func(w):return model.contains(w)) or s.key in ["seated","resting"] else ""

# Still there, still able to talk.
func fit(p,c)->bool:
	if p.is_queued_for_deletion() or p.floor_id!=g.map_id or p.asleep or not p.visible or not p.mind:return false
	var how:String=c.mode[p]
	if how=="outing":
		if c.outing!=null and c.outing.get("love",false):return (c.outing.get("brief",false) or is_same(g.romance.of(p),c.outing)) and c.people.any(func(q):return q!=p and is_instance_valid(q) and q.here.distance_to(p.here)<7.)
		return c.outing!=null and is_same(outings.of(p),c.outing) and not outings.away(p) and c.people.any(func(q):return q!=p and is_instance_valid(q) and q.here.distance_to(p.here)<13.)
	if c.moves.has(p):return p==g.player or p.orders=="Explore"
	if p.swim.wet and how!="water":return false
	var reach:=9. if how in ["walking","water"] else 12. if c.moves else 7.5 if c.rows.is_empty() else 4.2
	if not c.people.any(func(q):return q!=p and is_instance_valid(q) and q.here.distance_to(p.here)<reach):return false
	match how:
		"seated":return p.job and p.job.phase!="approach" and not p.job.leaving
		"queue":return p.order.get("phase","")=="Queued" or p.mind.visit.get("phase","")=="queue" or g.shop.waiting(p)
		"walking":return true
		"water":return p.swim.phase!=""
		"staff":return p.mind.has("shift") and not p.order and not p.moving() and not g.shop.called(p) and not (p.job and (not p.job.staff_idle or p.job.staff_idle.closing or p.job.staff_idle.engaged()))
	return not p.job and not p.action and not p.order and not p.swim.phase and (p==g.player or p.orders=="Explore")

# Keeps somebody where they are until the talking is done.
func holds(p)->bool:
	if p.mind.has("awaited") and awaited(p):return true
	if p.chat!=null and p.chat.moves.has(p):return true
	return p.chat!=null and not p.chat.over and p.chat.mode.get(p,"") in ["standing","staff"]

# A friend has waved from across the garden and is on the way over.
func awaited(p)->bool:
	var a:Dictionary=p.mind.awaited
	if is_instance_valid(a.who) and g.minutes<a.until and is_same(a.who.mind.get("hunt",{}).get("who"),p) and not p.mind.has("bedtime"):return true
	p.mind.erase("awaited")
	return false

# A seated person finishes what they are eating or doing, then waits to get up.
func stays(p,s)->bool:
	if p.mind.has("awaited") and awaited(p) and s.key!=s.doc.start:return true
	if not p.chat or p.chat.over or p.chat.mode.get(p,"")!="seated" or s.key==s.doc.start:return false
	if s.doc.asset=="bar_table" and s.leader.mind and not s.scripted:return s.table_turns>=g.behaviour.data.get("table_visit",{}).get("turns",0)
	if s.scripted:return s.sequence.is_empty() or s.sequence[0]=="stand"
	return true

# --- Starting one -----------------------------------------------------------

func tick(dt:float):
	if not settings.values.on:
		for c in chats.duplicate():drop(c)
		return
	var pace:float=minf(1.,settings.values.fast/maxf(.01,g.speed))
	for c in chats.duplicate():
		# At high speed people say less rather than gabble.
		if pace<1. and c.stage=="talk" and c.line_up.is_empty() and c.wait<=0.:c.left-=(1.-pace)/pace
		c.tick(dt*pace)
	wait-=dt
	if wait>0.:return
	wait=.6
	if survey<0. or g.minutes-survey>30. or g.minutes<survey:look_about()
	var spent:=0. if last<0. else clampf(g.minutes-last,0.,10.)
	last=g.minutes
	for c in chats.duplicate():
		if c.stage!="event":manners(c)
	mingle(spent)

func urge(p)->float:
	var r:Dictionary=g.register.of(p)
	var m:Dictionary=p.mind
	var alone:=clampf((g.minutes-m.get("chatted",g.minutes-90.))/150.,.15,1.6)
	var v:float=.13*settings.values.chatty*(.35+gab(r)*1.5)*(.5+alone)
	# People are likelier to talk somewhere they are enjoying.
	v*=1.+clampf(g.feelings.around(p),-1.,1.)*.25
	if m.energy<.2:v*=.55
	if m.mood<46.:v*=1.3
	# It is no fun having been somewhere if nobody knows.
	if g.trips.bursting(r):v*=2.2
	return v

func mingle(spent:float):
	if chats.size()>=int(settings.values.most) or spent<=0.:return
	var pool:={}
	for p in g.local_cast():
		if p==g.player:continue
		var how:=ready(p)
		if how:pool[p]=how
	var order:=pool.keys()
	order.shuffle()
	for p in order:
		if chats.size()>=int(settings.values.most):return
		if p.chat:continue
		var mate=found(p,pool)
		if mate==null:
			if p.mind.get("talk_after",0.)>g.minutes or randf()>urge(p)*spent:continue
			if pool[p]=="staff" and randf()<.5:continue
			mate=company(p,pool)
		if mate!=null:start(p,mate,pool)
	for c in chats:
		if c.outing==null and not c.strangers and not c.over and c.stage=="talk" and c.people.size()<Chat.MOST:drop_in(c,pool)

# Where the people they came with, or have made friends with, are or are heading.
# Couples and families like to be close by, though not every single time.
func whereabouts(p)->Dictionary:
	if not settings.values.on or randf()<.25:return {}
	var r:Dictionary=g.register.of(p)
	var spots_:=[]
	for l in r.get("links",[])+r.get("met",[]):
		if l.bond<45:continue
		var q=g.register.actor(g.register.records.get(l.id,{}))
		if q==null or q==g.player or q.floor_id!=g.map_id or q.asleep or not q.visible:continue
		var at:Vector2=q.job.obj.at if q.job and q.job.obj.has("at") else q.swim.lane.deck if q.swim.lane and q.swim.phase else q.path[-1] if q.moving() else q.here
		spots_.append([at,clampf((l.bond-35.)/40.,.2,1.3)])
	if spots_.is_empty():return {}
	var close:Array=g.active_objects.filter(func(o):return spots_.any(func(s):return o.at.distance_squared_to(s[0])<14.))
	return {"at":spots_,"close":close} if close else {}

func togetherness(mates:Dictionary,at:Vector2)->float:
	var v:=0.
	for s in mates.at:v=maxf(v,s[1]*13.*clampf(1.25-at.distance_to(s[0])/5.,0.,1.))
	return v

# Somebody at a loose end goes looking for a friend, or for anybody with a spare seat
# beside them. Returns true once they are on their way.
func seek(p)->bool:
	if not settings.values.on or p.chat or p.swim.phase or p==g.player or g.register.of(p).is_empty():return false
	var m:Dictionary=p.mind
	if m.has("shift") or m.meal or m.drink or m.has("flow"):return false
	if m.has("hunt"):
		# Hang about for a bit if they are nearly here. Patient people hang about longer.
		var hunt:Dictionary=m.hunt
		if is_instance_valid(hunt.who) and hunt.close and g.minutes<hunt.until and p.here.distance_to(hunt.who.here)<14. and not hunt.who.chat:
			if not hunt.has("since"):hunt.since=g.minutes
			if g.minutes-hunt.since<8.+m.get("traits",{}).get("patience",50)*.24:
				m.why="Waiting for "+g.register.of(hunt.who).first
				p.cooldown=1.2
				return true
		m.erase("hunt")
		return false
	tries.asked+=1
	var r:Dictionary=g.register.of(p)
	var alone:=clampf((g.minutes-m.get("chatted",g.minutes-60.))/70.,0.,1.7)
	if randf()>(.16+gab(r)*.55+(.18 if r.links else 0.)+(.35 if g.trips.bursting(r) else 0.))*alone*minf(2.,settings.values.chatty):return false
	var table:={}
	for q in g.local_cast():
		if q==p or q==g.player or q.asleep or not q.visible or absf(q.position.y-p.position.y)>1.5:continue
		var them:Dictionary=g.register.of(q)
		if them.is_empty() or after.get(pair(r,them),0.)>g.minutes+15.:continue
		var l:=tie(r,them.id)
		var how:="seated" if q.chat and q.chat.mode.get(q,"")=="seated" and not q.chat.strangers else ready(q)
		# A friend on the way to a chair will be glad of the company when they get there.
		if l and not how and q.job and q.job.phase=="approach" and q.job.obj.has("at") and SEATS.any(func(w):return q.job.doc.get("asset","").contains(w)):how="seated"
		var close:bool=l and l.bond>=40
		if p.here.distance_to(q.here)>(75. if close else 30.):continue
		if how not in ["seated","standing"] and not (how=="staff" and randf()<.3) and not close:continue
		var weight:float=(gab(r)-.2)*.5 if l.is_empty() else l.bond/18.-1.
		if l.is_empty() and fancies(r,them):weight*=2.6
		if how=="standing" and not close:weight*=.35
		elif not how:weight*=.5
		weight*=clampf(1.15-p.here.distance_to(q.here)*((.011 if close else .026)+g.feelings.weary(m)*.05),.05,1.)
		if weight>0.:table[q]=weight
	if table.is_empty():return false
	var q=Maker.weighted(table)
	var them:Dictionary=g.register.of(q)
	var mates:bool=tie(r,them.id).get("bond",0.)>=40.
	m.hunt={"who":q,"until":g.minutes+50.,"close":mates}
	if mates and ready(q) in ["seated","standing","walking"]:
		q.mind.awaited={"who":p,"until":g.minutes+26.}
		if ready(q)=="walking":q.halt()
	if q.job and q.job.obj.has("at"):
		# A seat within earshot is best. Their own bench or table first.
		var seats:Array=g.active_objects.filter(func(o):
			var model:String=o.f.model
			return o.at.distance_to(q.job.obj.at)<3. and SEATS.any(func(w):return model.contains(w)) and not g.orders.rules.has(model) and m.avoid.get(o.f.id,0.)<g.behaviour.elapsed and g.schedule.welcome(p,o))
		# Then whichever lets them see each other. Still on the way to a chair? Use the chair.
		var them_at:Dictionary=places.seat(q.job.obj,q.job.doc,q.job.slot) if q.job.phase=="approach" else places.stance(q)
		var choice:=[]
		for s in places.free_seats(p,q.job.obj.at,3.5):
			if s[0] in seats:choice.append([places.comfort(s[2],them_at)+randf()*.15,s])
		choice.sort_custom(func(a,b):return a[0]>b[0])
		for x in choice.slice(0,5):
			if x[0]>.3 and g.interact(p,x[1][0],x[1][1],true):
				m.why="Joining "+them.first
				tries.went+=1
				return true
	# Swimming, or halfway up a ladder. Wait about nearby.
	var there:Vector2=q.here if ready(q) else q.swim.lane.deck if q.swim.phase and q.swim.lane else q.path[-1] if q.moving() else q.here
	var way:Vector2=(p.here-there).normalized()
	for turn in [0.,.7,-.7,1.6,-1.6]:
		var spot:Vector2=there+way.rotated(turn)*1.25
		if g.available_ground(spot) and p.go(spot,.5):
			m.why="Going over to "+them.first
			tries.went+=1
			return true
	m.erase("hunt")
	return false

# The person they came over to see, now that they are close enough.
func found(p,pool:Dictionary):
	var hunt:Dictionary=p.mind.get("hunt",{})
	if hunt.is_empty():return null
	if not is_instance_valid(hunt.who) or g.minutes>hunt.until:
		p.mind.erase("hunt")
		return null
	if not pool.has(hunt.who) or hunt.who.chat or pool[p]=="walking" or p.here.distance_to(hunt.who.here)>(6. if pool[p]=="standing" else 3.4):return null
	p.mind.erase("hunt")
	tries.met+=1
	return hunt.who

# The best person within earshot, or nobody.
func company(p,pool:Dictionary):
	var r:Dictionary=g.register.of(p)
	var table:={}
	for q in pool:
		if q==p or q.chat:continue
		var how:Array=[pool[p],pool[q]]
		var them:Dictionary=g.register.of(q)
		var known:=knows(r,them)
		if ("water" in how) and how!=["water","water"]:continue
		# Anybody already on their feet will wander over to a friend.
		var reach:=3.1 if how==["seated","seated"] else 2.2 if "walking" in how else 3.4 if "water" in how else 6. if known and pool[p]=="standing" else 3.2
		var gap:float=p.here.distance_to(q.here)
		if gap>reach or absf(p.position.y-q.position.y)>1.2:continue
		if after.get(pair(r,them),0.)>g.minutes:continue
		var l:=tie(r,them.id)
		if l.is_empty() and ("walking" in how or how==["staff","staff"] and randf()<.4):continue
		var weight:float=.4+gab(r)*1.1 if l.is_empty() else .3+l.bond/20.
		if l and l.bond<22:weight=.08
		if fancies(r,them) and l.get("says","") not in PAIRS:weight*=1.5
		if q.mind.get("talk_after",0.)>g.minutes:weight*=.4
		# Talking over a shoulder happens, but not often.
		if how==["seated","seated"]:weight*=.1+places.between(p,q)*.9
		table[q]=weight*(1.3-gap/reach*.5)
	return Maker.weighted(table) if table else null

func start(p,q,pool:Dictionary):
	var cast:=[p,q]
	var how:={p:pool[p],q:pool[q]}
	var r:Dictionary=g.register.of(p)
	var known:=knows(r,g.register.of(q))
	if known:
		for x in pool:
			if x.chat or x in cast or cast.size()>=Chat.MOST or pool[x] in ["walking","queue","staff","water"]:continue
			var them:Dictionary=g.register.of(x)
			if cast.any(func(c):return knows(g.register.of(c),them)) and cast.all(func(c):return c.here.distance_to(x.here)<3.):
				cast.append(x)
				how[x]=pool[x]
	var c:=Chat.new()
	# Passing somebody you like is worth stopping for. Sometimes.
	for x in cast:
		if how[x]=="walking" and known and how.values().any(func(h):return h in ["standing","seated"]) and randf()<.45:
			x.mind.resume=x.path[-1]
			x.halt()
			how[x]="standing"
	c.setup(self,cast,how)
	length(c)
	chats.append(c)
	step_up(c)
	return c

# How long it could go on. A queue is best of three, a table five, a hot tub nine.
func length(c):
	var ways:Array=c.mode.values()
	var long:float=settings.values.length
	var comfy:=ways.all(func(h):return h=="seated")
	if "walking" in ways:
		c.pace="quick"
		c.left=1.
	elif "water" in ways:
		c.pace="normal"
		c.left=float(randi_range(1,3))
	elif "staff" in ways:
		c.pace="quick" if not c.strangers else "normal"
		c.left=1. if randf()<.6 else 2.
	elif c.strangers:c.left=roundf((3. if not comfy else 9. if c.tags.has("hottub") or c.tags.has("pool") or c.people.any(func(p):return p.job.doc.get("asset","")=="sun_lounger") else 5.)*long)
	else:
		var roll:=randf()-(.18 if comfy else 0.)-(.1 if c.tags.has("view") else 0.)
		if roll<.12 and comfy:
			c.pace="slow"
			c.left=randf_range(7.,26.)*long
		elif roll<.55:c.left=roundf(randf_range(2.,5.)*long)
		else:
			c.pace="quick"
			c.left=1.
	c.left=maxf(1.,c.left)

# Close enough to hear each other without shouting.
func step_up(c):
	var a=c.people[0]
	var b=c.people[1]
	if c.mode[a]!="standing" or a==g.player:return
	var gap:Vector2=a.here-b.here
	if gap.length()<1.55:return
	var spot:Vector2=b.here+gap.normalized()*1.15
	if g.available_ground(spot) and a.go(spot,.4):c.wait=gap.length()/1.6

# --- Getting comfortable ----------------------------------------------------

func movable(c,p)->bool:
	if p==g.player or c.mode[p] not in ["seated","standing"] or p.held:return false
	var m:Dictionary=p.mind
	if m.meal or m.drink:return false
	return not p.job or p.job.automatic and not p.job.scripted and not p.job.leaving and p.job.phase=="nodes"

# After hello. If somebody has their back to the others or is too far off, they come round.
# Returns true if anybody is on the move.
func settle(c)->bool:
	# Let them finish sitting down first.
	if c.people.any(func(p):return p.job and not p.job.scripted and p.job.phase!="nodes"):
		c.settled=false
		return false
	var worst=null
	var low:=.6
	for p in c.people:
		if c.mode[p] not in ["seated","standing"]:return false
		# Standing people turn round by themselves, so only the distance matters.
		var v:=Places.among(turned(c,p),c.others(p))
		if v<low and movable(c,p):
			low=v
			worst=p
	if worst==null:return false
	if randf()<.1 and low>.25:return false
	var rest:Array=c.others(worst)
	var seat:Array=places.best_seat(worst,rest,low+.2)
	if seat:return set_off(c,{worst:{"seat":seat}})
	# Perhaps it is easier for the other one.
	if rest.size()==1 and movable(c,rest[0]):
		seat=places.best_seat(rest[0],[worst],low+.2)
		if seat:return set_off(c,{rest[0]:{"seat":seat}})
		var two:Array=places.best_pair(worst,rest[0]) if low<.35 else []
		if two:return set_off(c,{worst:{"seat":two[0]},rest[0]:{"seat":two[1]}})
	var ground:Vector2=places.best_ground(worst,rest,low+.2)
	if ground!=Vector2.INF:return set_off(c,{worst:{"ground":ground}})
	# Nowhere better. Nobody keeps this up for long.
	tries.stuck+=1
	if low<.3:c.left=minf(c.left,1.)
	return false

func turned(c,p)->Dictionary:
	var s:Dictionary=Places.stance(p)
	if c.mode[p]=="standing":s.way=Vector2.ZERO
	return s

func set_off(c,who:Dictionary)->bool:
	for p in who:
		c.moves[p]=who[p]
		c.moves[p].until=g.minutes+22.
		c.moves[p].step="up"
	tries.shifted+=1
	c.play("shift",who.keys()[0],c.others(who.keys()[0])[0])
	return true

# One step at a time: get up, go over, sit down.
func shift(c,p):
	var m:Dictionary=c.moves[p]
	if not is_instance_valid(p):
		c.moves.erase(p)
		return
	if g.minutes>m.until:return arrive(c,p)
	if m.step=="up":
		if p.job:
			if not p.job.leaving:p.job.cancel()
			return
		if p.action:return
		m.step="go"
		m.started=false
		if m.has("seat"):
			m.started=g.interact(p,m.seat[0],m.seat[1],true)
			if m.started:p.mind.why="Getting comfortable"
		if not m.started:
			m.erase("seat")
			var spot:Vector2=m.get("ground",Vector2.INF)
			if spot==Vector2.INF:spot=places.best_ground(p,c.others(p),0.)
			if spot==Vector2.INF or not p.go(spot,.5):return arrive(c,p)
	elif m.has("seat"):
		if not p.job or p.job.phase!="approach" and p.job.key!=p.job.doc.start and p.job.phase=="nodes":arrive(c,p)
	elif not p.moving():arrive(c,p)

func arrive(c,p):
	c.moves.erase(p)
	c.mode[p]="seated" if p.job and p.job.phase!="approach" else "standing"
	# Still walking to a chair after all that. Leave them to it.
	if p.job and p.job.phase=="approach":c.leave(p)

func stay_put(c):
	for p in c.moves.keys():
		if is_instance_valid(p):arrive(c,p)

# Heads turn towards whoever is talking, as far as a neck goes.
func glance(p):
	var c=p.chat
	var want:=0.
	if c and not c.over and not c.moves.has(p) and c.rows:
		var who=c.rows[-1].who
		if not is_instance_valid(who) or who==p or who not in c.people:who=c.others(p)[0] if c.people.size()>1 else null
		if who!=null and is_instance_valid(who):
			var s:Dictionary=Places.stance(p)
			if s.way:
				var to:Vector2=Places.stance(who).at-s.at
				# Rotation about up runs the other way from an angle on the floor plan.
				var angle:float=-s.way.angle_to(to)
				if absf(angle)<2.3:want=clampf(angle,-.95,.95)
	elif p.mind.has("gaze"):
		var gaze:Dictionary=p.mind.gaze
		var s:Dictionary=Places.stance(p)
		var angle:float=-s.way.angle_to(gaze.at-s.at) if s.way else 0.
		if absf(angle)<2.3:want=clampf(angle,-.95,.95)
		if g.minutes>gaze.until or p.asleep:p.mind.erase("gaze")
	p.look=lerpf(p.look,want,.09)
	if absf(p.look)<.01:return
	var rig=p.body.rig
	var h:int=rig.find_bone("head")
	var parent:Basis=(rig.global_basis*rig.get_bone_global_pose(rig.get_bone_parent(h)).basis).orthonormalized()
	var now:Basis=parent*Basis(rig.get_bone_pose_rotation(h))
	rig.set_bone_pose_rotation(h,(parent.inverse()*Basis(Vector3.UP,p.look)*now).get_rotation_quaternion())

# Somebody's friend turns up and pulls up a chair.
func drop_in(c,pool:Dictionary):
	for x in pool:
		if x.chat or pool[x] in ["walking","queue","staff","water"] or x.mind.get("talk_after",0.)>g.minutes:continue
		var r:Dictionary=g.register.of(x)
		if not c.people.any(func(p):return is_instance_valid(p) and knows(c.recs[p],r) and p.here.distance_to(x.here)<2.6) or randf()>.3:continue
		c.join(x,pool[x])
		for p in c.people:
			if p!=x:
				introduce(r,c.recs[p])
				introduce(c.recs[p],r)
		c.left+=1.
		c.settled=false
		return

# The player, or a test, picks two or more people and gets them talking.
func begin(cast:Array,kind:="",rounds:=0.):
	var how:={}
	for p in cast:
		if p.chat:drop(p.chat)
		how[p]=ready(p)
		if not how[p]:return null
		if how[p]=="walking":
			p.halt()
			how[p]="standing"
	var c:=Chat.new()
	c.setup(self,cast,how)
	length(c)
	if c.pace=="quick" and not "walking" in how.values():
		c.pace="normal"
		c.left=3.
	if rounds:c.left=rounds
	if kind=="decide":
		c.stage="talk"
		c.decide()
	elif kind:
		c.stage="talk"
		c.play(kind,cast[0],cast[1])
	chats.append(c)
	step_up(c)
	return c

# Things that cannot wait any longer.
func manners(c):
	if c.closing or c.over or c.outing!=null:return
	for p in c.people.duplicate():
		if p==g.player or c.mode[p] in ["walking","queue"]:continue
		var why:=""
		var m:Dictionary=p.mind
		for need in m.needs:
			if g.behaviour.elapsed-m.needs[need]>(16. if need=="toilet" else 40.):why={"hunger":"hungry","thirst":"thirsty"}.get(need,need)
		var r:Dictionary=c.recs[p]
		if r.kind=="staff" and not m.has("shift") and g.schedule.due(r):why="work"
		elif r.kind=="guest" and g.register.party(r).get("leaves",INF)<=g.minutes:why="home"
		if not why:continue
		if c.people.size()>2:c.leave(p)
		else:return c.excuse(why)

# --- Afterwards -------------------------------------------------------------

func enjoyed(c,p)->bool:
	var t:Dictionary=c.tally[c.recs[p].id]
	return t.rounds>0 and t.won*2>t.rounds

func finish(c,_why:String):
	if c not in chats:return
	chats.erase(c)
	recent.push_front({"names":c.recs.values().map(func(r):return r.first),"at":c.began,"lines":c.transcript})
	if recent.size()>30:recent.pop_back()
	var here:Array=c.recs.keys().filter(func(p):return is_instance_valid(p) and not p.is_queued_for_deletion())
	for p in here:
		for q in here:
			if p!=q:look_back(c,p,q)
	for p in here:
		var m:Dictionary=p.mind
		if m:
			m.chatted=g.minutes
			m.talk_after=g.minutes+randf_range(2.,9.)*(1.6-gab(c.recs[p]))
		if p.chat==c:c.leave(p)
		if m and m.has("resume"):
			if not p.job and not p.moving() and p.orders=="Explore" and not m.has("bedtime"):p.go(m.resume)
			m.erase("resume")
	finished.emit(c)

# What one of them takes away from it.
func look_back(c,p,q):
	var r:Dictionary=c.recs[p]
	var them:Dictionary=c.recs[q]
	var key:=pair(r,them)
	var fun:=enjoyed(c,p)
	var t:Dictionary=c.tally[r.id]
	after[key]=g.minutes+(2000. if c.cold else randf_range(14.,40.) if not c.strangers else randf_range(70.,160.))
	if c.cold:
		if p==c.people[0] if c.people else false:g.feelings.moment(p,"no effect","got nowhere with "+them.first)
		return
	var l:=tie(r,them.id)
	if l.is_empty():return
	l.seen=g.minutes
	g.planner.talked(r,them,fun,c.strangers)
	g.romance.after_talk(r,them,l,fun,t.score)
	if c.liked and t.score>0.:l.common=best(c.liked,1.)
	if c.loathed and randf()<.6:l.gripe=best(c.loathed,-1.)
	if not c.strangers:
		if t.rounds>=4 and fun and t.score/t.rounds>.7:g.feelings.moment(p,"positive","good natter with "+them.first,"",{"topic":"friend","who":them.first,"id":them.id} if l.has("at") and l.bond>=48 else {})
		elif t.rounds>=2 and t.score/t.rounds<-.9:g.feelings.moment(p,"negative","words with "+them.first,"",{"topic":"people","who":them.first,"id":them.id} if l.has("at") else {})
		title(l)
		return
	# New people. Each makes up their own mind, so it can go one way only.
	var place:String=g.behaviour.place(p.here)
	l.where=place
	l.bond=clampf(l.bond+t.score*1.6+(6. if fun else -5.)+(click(r,them)-50)*.12,3.,72.)
	title(l)
	var kind:="write met good" if fun else "write met bad" if t.score<-1. else "write met"
	if fun or t.score<-1. or randf()<.4:jot(r,"met",kind,{"B":them.first,"place":place},{"common":l.get("common",""),"gripe":l.get("gripe","")})
	if fun and t.rounds>=3:g.feelings.moment(p,"positive","met "+them.first,"",{"topic":"people","who":them.first,"id":them.id})
	elif t.score<-1.:g.feelings.moment(p,"negative","stuck talking to "+them.first,"",{"topic":"people","who":them.first,"id":them.id})
	g.behaviour.log_event(p,("Got on with " if fun else "Met ")+them.first)

static func best(found:Dictionary,way:float)->String:
	var out:=""
	for id in found:
		if not out or found[id]*way>found[out]*way:out=id
	return out

# Only people met here change what they are called. Family is family.
static func title(l:Dictionary):
	if not l.has("at") or l.get("sweet",false):return
	l.says="friend" if l.bond>=48 else "met here" if l.bond>=22 else "keeping clear of"

# --- In-jokes ---------------------------------------------------------------

func shared(a:Dictionary,b:Dictionary)->Dictionary:
	var both:Array=a.get("jokes",[]).filter(func(j):return not j.over and b.get("jokes",[]).any(func(k):return is_same(j,k)))
	return both.pick_random() if both else {}

func new_joke(c,a,b,stickers:Array):
	if stickers.is_empty():return
	jokes+=1
	var ra:Dictionary=c.recs[a]
	var joke:={"id":jokes,"stickers":stickers.slice(0,3),"by":ra.first,"by_id":ra.id,"at":g.minutes,"place":g.behaviour.place(a.here),"told":0,"over":false,"line":randi()}
	for p in c.people:
		var r:Dictionary=c.recs[p]
		if not r.has("jokes"):r.jokes=[]
		r.jokes.push_front(joke)
		if r.jokes.size()>JOKES:r.jokes.pop_back()
		g.feelings.moment(p,"positive","in stitches with "+(c.recs[b].first if p==a else ra.first),"",{"topic":"people","who":c.recs[b].first if p==a else ra.first} if c.get("strangers") else {})
		for q in c.people:
			var l:=tie(r,c.recs[q].id)
			if q!=p and l:l.bond=minf(99.,l.bond+3.)

func told(joke:Dictionary,tired:bool):
	joke.told+=1
	joke.last=g.minutes
	if tired and randf()<.45:joke.over=true

# --- Notes ------------------------------------------------------------------

func note(r:Dictionary,kind:String,bits:Array):
	if not r.has("notes"):r.notes=[]
	r.notes.push_front({"at":g.minutes,"kind":kind,"bits":bits})
	if r.notes.size()>NOTES:r.notes.pop_back()

# One of the scribbled lines at the bottom of talk.txt, with the gaps filled in.
func jot(r:Dictionary,kind:String,list:String,words:Dictionary,stickers:={}):
	var lines:Array=book.loose.get(list,[]).filter(func(line):
		return not (line.contains("{place}") and not words.get("place","")) and not book.slots.search_all(line).any(func(m):return stickers.has(m.get_string(1)) and not stickers[m.get_string(1)]))
	if lines.is_empty():return
	var bits:=scribble(lines.pick_random(),words,stickers)
	if bits:note(r,kind,bits)

func scribble(line:String,words:Dictionary,stickers:Dictionary)->Array:
	line=book.choose(line)
	for key in words:line=line.replace("{%s}"%key,str(words[key]))
	var bits:=[]
	var at:=0
	for m in book.slots.search_all(line):
		if m.get_start()>at:bits.append(line.substr(at,m.get_start()-at))
		var id:String=m.get_string(1)
		var these=stickers.get(id,id)
		for s in (these if these is Array else [these]):
			if Words.all.has(s):bits.append({"s":s})
		at=m.get_end()
	if at<line.length():bits.append(line.substr(at))
	return bits

# --- Making plans -----------------------------------------------------------

func can_plan(p)->bool:
	var m:Dictionary=p.mind
	return p!=g.player and not outings.has(p) and not g.romance.has(p) and not g.events.has(p) and g.register.of(p).kind=="guest" and not g.planner.soon(g.register.of(p),22.) and p.orders=="Explore" and not m.has("shift") and not m.needs and not m.meal and not m.drink and not m.has("flow") and m.energy>.22 and not m.has("tired") and not g.rest.drowsy(m,true)

# Everything open that all of them could do now.
func options(team:Array)->Array:
	var out:=[]
	for id in spots:
		if Lib.feels(id).x>0 and team.any(func(p):return g.feelings.doing(p)==id):continue
		if places_for(id,team).size()>=mini(2,team.size()):out.append(id)
	if g.weather<2 and g.lanes.any(func(l):return g.schedule.pool_open(l) and g.schedule.water(l)=="swimming"):out.append("swimming")
	return out

func places_for(id:String,team:Array)->Array:
	return spots.get(id,[]).filter(func(o):
		if not is_instance_valid(o.node) or g.orders.busy(o) or not team.all(func(p):return g.schedule.welcome(p,o)):return false
		if not g.orders.rules.has(o.f.model):
			# A couch is no use without somebody who works at that one.
			var ask:Dictionary=g.graph_for(team[0],o).get("service_request",{})
			return ask.is_empty() or not g.orders.appointments.configured(ask) or g.local_cast().any(func(a):return a not in team and not g.orders.appointments.choices(a,o,ask).is_empty())
		var rule=g.orders.rules[o.f.model]
		return g.orders.mode(o)!="staffed" or g.people.any(func(a):return g.orders.working(a,rule) and g.shifts.strength(g,a,o)>0))

func appetite(p,id:String)->float:
	return g.feelings.mood_step(p,id)*1.4+g.feelings.effort(p,Lib.feels(id).x)*.35+(1. if g.schedule.during(id) else 0.)

func favourite(p,ids:Array)->String:
	var out:=""
	var top:=-INF
	for id in ids:
		var v:=appetite(p,id)+randf()*2.2
		# Some things are better with company.
		if outings.SHOW.get(id,0.)>.5 or id in outings.SIT:v+=1.3
		if g.planner.wants(g.register.of(p),id):v+=1.2
		if v>top:
			top=v
			out=id
	return out

func keen(p,asker:Dictionary,id:String,extra:=0.)->Dictionary:
	var r:Dictionary=g.register.of(p)
	if id in r.hates and extra<1.:
		var never:=randf()<.6
		return {"dice":1 if never else randi_range(2,9),"real":.2,"face":0 if never else 1}
	return Chat.roll(r,appetite(p,id)*.42-.25+warmth(r,asker)*.45+extra+(.5 if id==r.secret else 0.),false)

func meeting_place()->String:
	for id in ["bar_tables","garden_seats","armchairs","bar"]:
		if spots.has(id):return id
	return spots.keys()[0] if spots else "bar"

func owed(r:Dictionary,ids:Array,options_:Array)->Dictionary:
	for x in r.get("promises",[]):
		if x.from in ids and x.id in options_ and g.minutes-x.at>45.:return x
	return {}

# Sends somebody off to do it. Walking there together comes with get-togethers.
func send(p,id:String,taken:Array):
	var step:={}
	if id in ["swimming","sea_swimming"]:
		var lanes:Array=g.lanes.filter(func(l):return g.schedule.pool_open(l) and g.schedule.water(l)==id)
		if lanes:
			var lane=lanes.pick_random()
			step={"kind":"swim","label":"Swim","at":lane.deck,"lane":lane,"beach":true}
	else:
		var free:=places_for(id,[p]).filter(func(o):return o.f.id not in taken)
		free.sort_custom(func(a,b):return a.at.distance_squared_to(p.here)<b.at.distance_squared_to(p.here))
		if free:
			var o=free[0]
			if o.f.width<2.2 and o.f.depth<2.2:taken.append(o.f.id)
			step={"kind":"object","id":o.f.id,"at":o.at,"label":o.f.name,"beach":g.behaviour.preferred.has(o.f.model)}
	if not step:return
	p.mind.plan=[step]
	p.mind.avoid.erase(step.get("id"))
	p.mind.erase("resume")
	if p.job and p.job.automatic and not p.job.leaving:p.job.cancel()
	p.cooldown=.3

# The same swimming pool for everybody, and otherwise as a group if there is somewhere to go.
func send_all(team:Array,id:String,who,faces:={}):
	if team.size()>1 and id not in ["swimming","sea_swimming"] and outings.begin(team,id,who,faces):return
	var taken:=[]
	for p in team:send(p,id,taken)

func names(team:Array,but)->String:return g.register.and_list(team.filter(func(p):return p!=but).map(func(p):return g.register.of(p).first))

func agreed(c,l:Dictionary):
	var icon:=[Words.icon(l.id)]
	var going:Array=l.team.filter(func(p):return is_instance_valid(p) and p in c.people)
	send_all(going,l.id,l.who,l.get("faces",{}))
	for p in going:
		var r:Dictionary=c.recs[p]
		jot(r,"plan","write plan",{"B":names(l.team,p),"time":Lib.clock(g.minutes)},{"plan":icon})
		g.behaviour.log_event(p,"Agreed on %s with %s"%[Lib.activities[l.id].name.to_lower(),names(l.team,p)])
	if l.get("paid"):
		var r:Dictionary=c.recs[l.who]
		r.promises.erase(l.paid)
		g.planner.paid(r,g.register.records.get(l.paid.from,{"id":""}),l.paid.id)
		jot(r,"plan","write paid",{"B":g.register.records.get(l.paid.from,{}).get("first","They")},{"plan":icon})
	if l.has("promise"):
		var to:Dictionary=c.recs[l.promise.to]
		var from:Dictionary=c.recs[l.who]
		if not to.has("promises"):to.promises=[]
		to.promises.append({"from":from.id,"id":l.promise.id,"at":g.minutes})
		if to.promises.size()>6:to.promises.pop_front()
		g.planner.promised(to,from,l.promise.id)
		var owe:=[Words.icon(l.promise.id)]
		jot(to,"promise","write owed",{"B":from.first},{"owed":owe,"plan":icon})
		jot(from,"promise","write owe",{"B":to.first},{"owed":owe,"plan":icon})

func parted(c,l:Dictionary):
	var everyone:=[]
	for side in [[l.one,l.id,l.two,l.other],[l.two,l.other,l.one,l.id]]:
		var going:Array=side[0].filter(func(p):return is_instance_valid(p) and p in c.people)
		everyone.append_array(going)
		if going:send_all(going,side[1],going[0])
		for p in going:
			jot(c.recs[p],"plan","write split",{"B":names(side[2],p)},{"plan":[Words.icon(side[1])],"owed":[Words.icon(side[3])],"meet":[Words.icon(l.meet)]})
			g.behaviour.log_event(p,"Off to do something separately")
	# And they do meet up again after.
	if everyone.size()>1:outings.make_date(everyone,l.meet,g.minutes+randf_range(45.,80.))

# Something to look forward to.
func agreed_later(c,l:Dictionary):
	var team:Array=l.team.filter(func(p):return is_instance_valid(p) and p in c.people)
	if team.size()<2:return
	outings.make_date(team,l.id,l.at)
	for p in team:
		jot(c.recs[p],"plan","write later",{"B":names(team,p),"time":Lib.clock(l.at)},{"plan":[Words.icon(l.id)]})
		g.behaviour.log_event(p,"Meeting %s at %s"%[names(team,p),Lib.clock(l.at)])

# How they feel about it today, which is not always how they felt yesterday.
func whim_today(p,id:String)->float:
	return (hash("%s/%s/%d"%[g.register.of(p).get("id",""),id,floori(g.minutes/1440.)])%2001)/1000.-1.

# --- Body language ----------------------------------------------------------

func act_out(c,l:Dictionary):
	var p=l.who
	if p.job:
		# A bar table already has its own way of talking.
		if p!=g.player and p.job.doc.get("asset","")=="bar_table" and p.job.phase=="nodes" and p.job.key=="seated" and randf()<.5:p.job.choose("chat")
		return
	if c.mode[p] in ["standing","staff","queue"] or c.mode[p]=="outing" and not p.moving():p.gesture=gestures.pick(l.bits,gab(c.recs[p]))
