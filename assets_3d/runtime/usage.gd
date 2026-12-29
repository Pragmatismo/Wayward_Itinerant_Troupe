extends RefCounted
## What gets used, by whom and when. Every seat, machine, toilet and pool on the floor is
## listed from the start, so the ones nobody has touched show up as well.
## Uses count when somebody is actually in place, not when they set off.
const DAY=1440.
const Lib=preload("res://brochure/activity_library.gd")
const NOBODY="Nobody yet"
# Blue for never, then pale to dark, so busier always looks heavier.
const NEVER=Color("2f8cff")
const HEAT=[Color("ffe98a"),Color("ffb13d"),Color("ee5f2a"),Color("a3123c")]
var g
var items:={}       # key -> item
var floors:={}      # map id -> keys, in the order they are on the map
var crowd:={}       # day -> {"stay","here","n"}, by the hour
var visitors:={}    # everybody who has been a guest since the start
var busy:={}        # key -> how many are on it now
var since:=-1.      # when counting began
var revision:=0
var last_count:=-INF
var overlay

func setup(game):
	g=game
	since=g.minutes
	overlay=preload("res://runtime/usage_map.gd").new()
	overlay.setup(self)

static func blank_day()->Dictionary:
	var hours:=[]
	hours.resize(24)
	hours.fill(0)
	return {"guest":hours.duplicate(),"staff":hours.duplicate(),"who":{},"minutes":0.}

func today()->int:return floori(g.minutes/DAY)

func add(key:String,name:String,type:String,type_name:String,at,thing)->Dictionary:
	if not floors.has(g.map_id):floors[g.map_id]=[]
	if key not in floors[g.map_id]:floors[g.map_id].append(key)
	if not items.has(key):items[key]={"key":key,"days":{},"who":{},"guest":0,"staff":0,"minutes":0.,"last":-1.,"by":"","number":0}
	var it:Dictionary=items[key]
	it.merge({"name":name,"type":type,"type_name":type_name,"at":at,"thing":thing,"map":g.map_id,"place":g.behaviour.place(at) if at is Vector2 else "","need":need_of(type)},true)
	revision+=1
	return it

static func need_of(type:String)->String:
	var parts:Dictionary=Lib.objects.get(type,{})
	var best:="other"
	var most:=0.
	for id in parts:
		var weight:float=parts[id].strength*(3. if parts[id].part=="active" else 1.)
		if weight>most:
			most=weight
			best=Lib.activities[id].need
	return best

func title(type:String,fallback:String)->String:
	return g.World.Cat.entries.get(type,{}).get("title",fallback)

func add_object(o)->Dictionary:
	return add(o.f.id,o.f.name,o.f.get("model",""),title(o.f.get("model",""),o.f.name),o.at,o)

# Everything here that somebody could use.
func floor_changed():
	busy.clear()
	floors[g.map_id]=[]
	var seen:={}
	for o in g.active_objects:
		# Some things only work as part of something else, like the dryer over a salon chair.
		var clip:Dictionary=g.clip([],"object",o.f.model)
		if clip and not clip.variants.get(o.f.variant,{}).get("enabled",true):continue
		add_object(o)
		seen[o.f.id]=true
	for o in g.behaviour.services.get("toilet",[]):if not seen.has(o.f.id):add_object(o)
	for lane in g.lanes:
		if not seen.has(lane.pool.id):add_pool(lane.pool,lane.deck)
		seen[lane.pool.id]=true
	for id in g.Graph.ACTIVITIES:add(id+"@"+g.map_id,g.Graph.ACTIVITIES[id],id,g.Graph.ACTIVITIES[id],null,null)
	for id in g.Graph.PASTIMES:add(id+"@"+g.map_id,g.Graph.PASTIMES[id],id,g.Graph.PASTIMES[id],null,null)
	for id in g.Graph.WORK:add(id+"@"+g.map_id,g.Graph.WORK[id],id,g.Graph.WORK[id],null,null)
	for id in ["activity_romance","activity_towels","activity_sharing"]:add(id+"@"+g.map_id,g.Graph.TOGETHER[id],id,g.Graph.TOGETHER[id],null,null)
	# Six identical chairs in one room want telling apart.
	var same:={}
	for key in floors[g.map_id]:
		var it:Dictionary=items[key]
		var group:=str(it.name,"/",it.place)
		if not same.has(group):same[group]=[]
		same[group].append(it)
	for group in same.values():
		for i in group.size():group[i].number=i+1 if group.size()>1 else 0
	overlay.floor_changed()

func add_pool(pool,at)->Dictionary:
	return add(pool.id,pool.name,"swimming","Swimming",at,{"pool":pool,"at":at})

# --- Counting ---------------------------------------------------------------

func who(p)->String:
	if p==g.player:return ""
	var kind:String=g.register.of(p).get("kind","staff" if p.mind and p.mind.has("shift") else "")
	return "guest" if kind=="guest" else "staff" if kind else ""

func count(p,it:Dictionary):
	var kind:=who(p)
	if not kind:return
	var day:=today()
	if not it.days.has(day):it.days[day]=blank_day()
	it.days[day][kind][int(fposmod(g.minutes,DAY)/60.)]+=1
	it[kind]+=1
	if kind=="guest":
		var r:Dictionary=g.register.of(p)
		it.days[day].who[r.id]=true
		it.who[r.id]=true
		it.last=g.minutes
		it.by=r.name
	revision+=1

func key_of(o)->String:return o.f.get("id","")

func item_of(session)->Dictionary:
	var id:=key_of(session.obj)
	if id:return items[id] if items.has(id) else add_object(session.obj)
	return items.get(session.doc.asset+"@"+g.map_id,{})

# Everybody is in position. Called once per session.
func started(session):
	var it:=item_of(session)
	if it.is_empty():return
	session.used_from=g.minutes
	for p in session.actors.values():count(p,it)
	busy[it.key]=busy.get(it.key,0)+1

func ended(session):
	if session.used_from<0.:return
	var it:=item_of(session)
	leave(it,session.used_from,session.actors.values())
	session.used_from=-1.

# Being served at a counter is using it, though the customer never takes the controls.
func served(buyer,o):
	if o.f.has("id"):count(buyer,items[o.f.id] if items.has(o.f.id) else add_object(o))

func swam(p,pool):
	var it:Dictionary=items[pool.id] if items.has(pool.id) else add_pool(pool,p.here)
	count(p,it)
	busy[it.key]=busy.get(it.key,0)+1

# Steps and diving boards are over in a moment and have no session of their own.
func touched(p,o):
	if key_of(o):count(p,items[o.f.id] if items.has(o.f.id) else add_object(o))

func dried(p,pool,from:float):leave(items.get(pool.id,{}),from,[p])

func leave(it:Dictionary,from:float,cast:Array):
	if it.is_empty():return
	busy[it.key]=maxi(0,busy.get(it.key,0)-1)
	if not cast.any(func(p):return is_instance_valid(p) and who(p)=="guest"):return
	var spent:=clampf(g.minutes-from,0.,DAY)
	it.minutes+=spent
	var day:=floori(from/DAY)
	if it.days.has(day):it.days[day].minutes+=spent
	revision+=1

# How many guests there are, every ten minutes, averaged over the hour.
func tick(_dt):
	if absf(g.minutes-last_count)<10.:return
	last_count=g.minutes
	var here:=0
	var stay:=0
	for r in g.register.records.values():
		if r.kind!="guest":continue
		var p=g.register.actor(r)
		if p==g.player or not (p or r.where in ["upstairs","asleep","out"]):continue
		stay+=1
		visitors[r.id]=true
		if p and p.floor_id==g.map_id and not p.asleep:here+=1
	var day:=today()
	var hour:=int(fposmod(g.minutes,DAY)/60.)
	if not crowd.has(day):
		crowd[day]={"stay":[],"here":[],"n":[]}
		for id in crowd[day]:
			crowd[day][id].resize(24)
			crowd[day][id].fill(0)
	crowd[day].stay[hour]+=stay
	crowd[day].here[hour]+=here
	crowd[day].n[hour]+=1
	revision+=1

# --- Adding up --------------------------------------------------------------

func here()->Array:return floors.get(g.map_id,[]).map(func(key):return items[key])

# One row for each kind of thing, or for each thing. Several rows can be added together.
func rows(each:bool)->Array:
	var out:=[]
	var by_type:={}
	for it in here():
		if each:
			out.append({"id":it.key,"name":it.name+(" %d"%it.number if it.number else ""),"place":it.place,"need":it.need,"items":[it]})
			continue
		if not by_type.has(it.type):
			by_type[it.type]={"id":it.type,"name":it.type_name,"place":"","need":it.need,"items":[]}
			out.append(by_type[it.type])
		by_type[it.type].items.append(it)
	if not each:
		for row in out:
			if row.items.size()>1:row.place="%d of them"%row.items.size()
			else:row.place=row.items[0].place
	return out

# day -1 is everything so far.
func total(list:Array,day:=-1,staff:=false)->int:
	var n:=0
	for it in list:
		if day<0:n+=it.guest+(it.staff if staff else 0)
		elif it.days.has(day):
			for h in 24:n+=it.days[day].guest[h]+(it.days[day].staff[h] if staff else 0)
	return n

func hours(list:Array,day:int,staff:=false)->Array:
	var out:Array=blank_day().guest
	for it in list:
		if not it.days.has(day):continue
		for h in 24:out[h]+=it.days[day].guest[h]+(it.days[day].staff[h] if staff else 0)
	return out

func people(list:Array,day:=-1)->int:
	var all:={}
	for it in list:
		if day<0:all.merge(it.who)
		elif it.days.has(day):all.merge(it.days[day].who)
	return all.size()

func minutes(list:Array,day:=-1)->float:
	var sum:=0.
	for it in list:sum+=it.minutes if day<0 else it.days.get(day,{}).get("minutes",0.)
	return sum

func using(list:Array)->int:
	var n:=0
	for it in list:n+=busy.get(it.key,0)
	return n

func latest(list:Array)->Dictionary:
	var best:={}
	for it in list:if it.last>=0. and (best.is_empty() or it.last>best.last):best=it
	return best

# Average guests in an hour, or -1 when nobody was counting.
func guests(day:int,hour:int,kind:="stay")->float:
	if not crowd.has(day) or not crowd[day].n[hour]:return -1.
	return float(crowd[day][kind][hour])/crowd[day].n[hour]

func guests_in_day(day:int,kind:="stay")->float:
	var sum:=0.
	var n:=0
	for h in 24:
		if guests(day,h,kind)<0.:continue
		sum+=guests(day,h,kind)
		n+=1
	return sum/n if n else -1.

# Four bands that suit the busiest thing. A bar stool can have fifty times the uses of a jukebox.
static func bands(most:int)->Array:
	var tops:=[]
	for i in 4:tops.append(maxi(i+1,roundi(pow(maxi(1,most),(i+1)*.25))))
	return tops

static func colour(n:int,tops:Array)->Color:
	if n<=0:return NEVER
	for i in 4:if n<=tops[i]:return HEAT[i]
	return HEAT[3]

# --- Why nobody has ----------------------------------------------------------

# Only asked about one thing at a time, because it works out real walking routes.
func reason(it:Dictionary)->String:
	var o=it.thing
	if o==null:return "Nobody has done this here."
	if o.has("pool"):return "There is a way in. Nobody has fancied a swim."
	if not is_instance_valid(o.node):return ""
	var from:=Vector2(g.spawn_point.x,g.spawn_point.z)
	if it.type in ["toilet","public_wc"]:
		var front:Vector3=o.node.transform*Vector3(0,0,.62)
		return "People can get to it. Nobody has needed it." if g.world.routes.route(from,Vector2(front.x,front.z),.44) else "Nobody can walk to it. Something is in the way."
	var data:Dictionary=g.graph_for(g.player,o)
	if data.is_empty():return "There is no animation for this version of it, so nobody can use it."
	var open:=false
	for slot in data.slots:
		if data.get("seat_entry",false):open=not g.Session.seat_path(g.world.routes,from,o,data,slot).is_empty()
		else:
			var to:Vector3=g.Session.anchor(o,data,slot,data.roles[0]).origin
			open=not g.world.routes.approach(from,Vector2(to.x,to.z),o.at).is_empty()
		if open:break
	if not open:return "Nobody can walk to it. Something is in the way."
	if it.staff:return "Only staff have used it."
	if data.has("service_request"):return "People can get to it, but it takes a member of staff who does that job."
	if it.need=="work":return "People can get to it, but it is for staff."
	return "People can get to it. Nobody has fancied it yet."
