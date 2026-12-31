extends RefCounted
## The hotel shop. Guests look round, take something to the till and pay for it. Whoever has
## the job sits behind the till, serves, and fetches more from the boxes. When they have to go
## they see everybody out and pull the shutters down, and they send them up when they are back.
##
## A shop is a zone painted for a job with a "checkout" task. What it sells, where the boxes
## are and what gets said are in shop.json. Nothing here knows about any one map.
##
## A market stall is a shop all by itself, shelf and till in one, for whoever has the job
## stalls in shop.json asks for. They take one each. When they have gone home it is packed up.
##
## The same shelves work anywhere else. Outside a shop people help themselves, unless the map
## says somebody has to be there.
const Layers=preload("res://layers.gd")
const Lib=preload("res://job_library.gd")
const Plan=preload("res://plan.gd")
const Pawn=preload("res://runtime/pawn.gd")
const Props=preload("res://prop_library.gd")
const Graph=preload("res://interactions.gd")
const GAP=.82          # between people in the queue
const HANDY=22.        # metres. Shelves outside a shop only tempt people this close
const PATIENCE=55.     # seconds at the front with nobody serving
const PULL=.62         # how fast a shutter moves with somebody's arms on it
var g
var rules:={}
var shops:=[]
# How many are left on each fixture, and which shops are shut, for as long as the game runs.
var stock:={}
var closed:={}
var wait:=0.
var due:={}
var loose:=[]
var seen_staff:=-1
var count:={"looked":0,"helped":0,"taken":0,"sold":0,"put_back":0,"restocked":0,"shut":0,"opened":0,"bought":{}}

func setup(game):
	g=game
	var data=JSON.parse_string(Layers.text(g.base+"/shop.json"))
	rules=data if data is Dictionary else {}

func line(kind:String)->String:
	var list:Array=rules.get("talk",{}).get(kind,[])
	return list.pick_random() if list else ""

func say(p,kind:String,seconds:=2.4):
	var text:=line(kind)
	if text and is_instance_valid(p):g.speech.say(p,text,seconds)

# --- What and where ---------------------------------------------------------

func sells(o)->bool:return not goods(o).is_empty()
func goods(o)->Array:return rules.get("goods",{}).get(o.f.get("model",""),{}).get(o.f.get("variant",""),[])
func listed(kind:String,o)->bool:return o.f.get("variant","") in rules.get(kind,{}).get(o.f.get("model",""),[])

static func minds(job:Dictionary)->bool:
	for cfg in job.get("tasks",{}).values():
		if cfg.get("request","")=="checkout" and cfg.get("enabled",false) and cfg.get("weight",0)>0:return true
	return false
func keeper(p)->bool:return p.mind and p.mind.has("employment") and minds(p.mind.employment.job)
# Which job a thing like this needs, if it is a stall.
func stall(o)->Dictionary:return rules.get("stalls",{}).get(o.f.get("model",""),{})
func on_duty(p)->bool:return keeper(p) and p.mind.has("shift") and p.floor_id==g.map_id and p!=g.player and p.orders=="Explore"

func floor_changed():
	shops.clear()
	loose.clear()
	if not rules or not g.world:return
	for key in g.world.plan.get("overlays",{}):
		var layer:Dictionary=g.world.plan.overlays[key]
		var id:String=layer.get("job","")
		if id and g.shifts.definitions.has(id) and minds(Lib.resolve(g.shifts.definitions,g.shifts.definitions[id])) and not rules.get("stalls",{}).values().any(func(st):return st.job==id):make(key)
	set_out()
	loose=g.active_objects.filter(func(o):return sells(o) and not shop_with(o))

# Every stall that has somebody to run it, now or later in the day. The rest are only tables.
func set_out():
	var hands:Array=g.register.records.values().filter(func(r):return r.kind=="staff" and r.where!="left").map(func(r):return r.job)
	for o in g.active_objects:
		var st:=stall(o)
		if st.is_empty() or st.job not in hands or shop_with(o) and shop_with(o).has("stall"):continue
		# It may have been part of a shop before anybody was given it.
		for s in shops:s.goods.erase(o.f.id)
		var s:={"area":"@"+o.f.id,"key":g.map_id+"/"+o.f.id,"stall":o,"job":st.job,"who":null,"idle":0.,"tills":[],"goods":{o.f.id:o},"boxes":[],"shutters":[],"room":{},
			"closing":false,"closed":true,"hand":null,"phase":"","step":0,"since":0.,"rest":0.,"tries":0,"order":[]}
		s.tills.append(till(o,st.get("front",.75)))
		shops.append(s)
		loose.erase(o)
		dress(s,false)

# Set out or packed away, for a stall that has it both ways.
func dress(s:Dictionary,open:bool):
	s.closed=not open
	var o:Dictionary=s.stall
	var st:=stall(o)
	var want:String=st.get("open" if open else "shut","")
	if want in g.World.Cat.entries[o.f.model].variants[o.f.variant] and o.f.get("state","")!=want:g.world.change(o,want)

# Their own, or the nearest that nobody has.
func pitch(p)->Dictionary:
	var best:={}
	var least:=INF
	for s in shops:
		if not s.has("stall") or s.job!=p.mind.employment.job.id:continue
		if is_same(s.who,p):return s
		if s.who!=null and is_instance_valid(s.who) and s.who.floor_id==g.map_id and s.who.mind.has("employment"):continue
		var area:String=p.mind.employment.area
		if area and Plan.level(g.world.plan,area,s.stall.at)<=0:continue
		var d:float=p.here.distance_to(s.stall.at)
		if d<least:
			least=d
			best=s
	if best:best.who=p
	return best

# --- Helping yourself -------------------------------------------------------

func opened(asset:String)->Dictionary:return rules.get("opened",{}).get(asset,{})
# What a shelf could do for somebody, whoever is or is not minding it.
func needs(o)->Array:
	var out:=[]
	for w in goods(o):
		var need:String=opened(w[0]).get("need","")
		if need and need not in out:out.append(need)
	return out

func mode(o)->String:
	var set_to:String=o.f.get("service_mode","")
	return set_to if set_to else "staffed" if shop_with(o) else "self"

# Somebody whose patch this is, and who deals with customers.
func minded(o)->bool:
	return g.local_cast().any(func(p):return p.mind and g.orders.has_shift(p) and g.shifts.strength(g,p,o)>0 and p.mind.shift.job.tasks.values().any(func(t):return t.enabled and t.lane=="Reactive"))

# Can people simply take it? With a till and somebody on it, optional means pay.
func untended(o)->bool:
	var s:=shop_with(o)
	match mode(o):
		"self":return true
		"optional":return not s or staff(s).is_empty()
	return not s and minded(o)

func choices(p,o,need:String)->Array:
	var working:bool=p.mind and p.mind.has("shift")
	return goods(o).filter(func(w):
		var r:=opened(w[0])
		return r.get("need","")==need and not (working and r.get("strong",false)))

func offers(p,o,need:String)->bool:
	return need!="" and left(o)>0 and not choices(p,o,need).is_empty() and not shut(o) and untended(o)

# Straight to the shelf, because they are hungry or thirsty.
func help(p,o,need:String)->bool:
	if not offers(p,o,need):return false
	var what:Array=choices(p,o,need).pick_random()
	if p.held:p.equip({})
	if not g.interact(p,o,"",true):return false
	script(p,with(p.job.doc,what),["take"])
	p.mind.shopping={"shop":{},"looked":1,"more":0,"what":[],"pick":what,"from":o,"free":true,"till":null,"ready":false,"since":0.,"until":g.behaviour.elapsed+60.}
	return true

func helped(p):
	var c:Dictionary=p.mind.shopping
	p.mind.erase("shopping")
	p.mind.shopped=g.behaviour.elapsed+randf_range(240.,600.)
	count.helped+=1
	g.behaviour.log_event(p,"Helped themselves to "+named(c.what))
	g.romance.together.supper.double(p,c.what[0],c.what[1])
	if not open(p,c.what):
		p.mind.bag={"asset":c.what[0],"until":g.behaviour.elapsed+randf_range(45.,110.)}

# They mean to have this now. What they do about it is up to behaviour.gd.
func open(p,what:Array)->bool:
	var r:=opened(what[0])
	var m:Dictionary=p.mind
	if not r or p==g.player or m.meal or m.drink:return false
	if r.need=="hunger":m.meal=what[0]
	else:
		m.drink=what[0]
		m.sip={"asset":what[0],"variant":what[1]}
		m.tried_seat=false
	return true

# Drinking out of whatever is in their hand. The clip belongs to a bottle or a glass, so
# move it by the difference in height and the rim still meets the lips.
static var tops:={}
static func top(it:Dictionary)->float:
	var key:=[it.asset,it.variant,it.state]
	if not tops.has(key):tops[key]=Props.mesh(it).get_aabb().end.y
	return tops[key]
func sip(p,held:Dictionary)->Dictionary:
	var r:=opened(held.get("asset",""))
	if not r.has("like"):return {}
	var clip:Dictionary=g.clip(p.styles,"prop",r.like)
	if not clip:return {}
	clip=clip.duplicate(true)
	var prop:Dictionary=clip.props[0]
	var more:=top(held)-top(prop)
	for k in ["asset","variant","state"]:prop[k]=held[k]
	for row in prop["keys"]:
		var tilt:=deg_to_rad(row[5])
		var raised:=clampf(absf(row[5])/20.,0.,1.)
		row[3]-=more*cos(tilt)*raised
		row[4]-=more*sin(tilt)*raised
	clip.drinks=true
	return clip

func make(area:String)->Dictionary:
	var s:={"area":area,"key":g.map_id+"/"+area,"tills":[],"goods":{},"boxes":[],"shutters":[],"room":{},
		"closing":false,"closed":false,"hand":null,"phase":"","step":0,"since":0.,"rest":0.,"tries":0,"order":[]}
	var inside:=func(at):return not area or Plan.level(g.world.plan,area,at)>0
	for o in g.active_objects:
		if listed("till",o) and inside.call(o.at):s.tills.append(till(o))
	if s.tills:s.room=room(s.tills[0].front)
	for o in g.active_objects:
		if listed("boxes",o) and inside.call(o.at):s.boxes.append(o)
		elif sells(o) and (inside.call(o.at) or in_room(s,standing(o))) and not shops.any(func(other):return other.goods.has(o.f.id)):s.goods[o.f.id]=o
	if s.tills:
		for d in g.world.doors:
			if d.has("shutter"):
				var way:=opening(s,d,inside)
				if way:s.shutters.append(way)
	shops.append(s)
	if closed.has(s.key):
		s.closed=true
		for w in s.shutters:lock(w,true)
	return s

func standing(o)->Vector2:
	var at:Vector3=o.node.transform*Vector3(0,0,.75)
	return Vector2(at.x,at.z)

func till(o,ahead:=.75)->Dictionary:
	var out:Vector3=o.node.basis.z.normalized()
	var way:=Vector2(out.x,out.z)
	var front:Vector2=o.at+way*ahead
	return {"o":o,"front":front,"way":way,"queue":[],"keeper":null,"line":queue_line(front,way)}

# Straight back from the counter for as long as there is floor, and then round the shelves.
func queue_line(front:Vector2,way:Vector2)->Array:
	var out:=[front]
	var R=g.world.routes
	for i in 7:
		var last:Vector2=out[-1]
		var best=null
		for turn in [0.,.4,-.4,.8,-.8,1.2,-1.2,PI*.5,-PI*.5]:
			var q:Vector2=last+way.rotated(turn)*GAP
			var c:Vector2i=R.nearest(q,.16)
			if c==R.INVALID or R.walled(last,q) or out.any(func(p):return p.distance_to(q)<GAP*.85):continue
			best=q
			way=way.rotated(turn)
			break
		if best==null:break
		out.append(best)
	return out

# The floor somebody can reach from the till without going through a door. Empty when that
# is half the hotel, because then nobody can be shut in it.
func room(from:Vector2)->Dictionary:
	var R=g.world.routes
	var start:Vector2i=R.nearest(from,1.)
	if start==R.INVALID:return {}
	var edge:={}
	for d in g.world.doors:
		var e:=ends(d)
		if (e[0]+e[1]).distance_to(from*2.)>80.:continue
		for c in R.cells_by(e[0],e[1],.24):edge[c]=true
	var seen:={start:true}
	var list:=[start]
	while list:
		var c:Vector2i=list.pop_back()
		for step in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			var q:Vector2i=c+step
			if seen.has(q) or edge.has(q) or not R.squeeze.is_in_boundsv(q) or R.squeeze.is_point_solid(q):continue
			seen[q]=true
			list.append(q)
		if seen.size()>12000:return {}
	return seen

func in_room(s:Dictionary,at:Vector2)->bool:
	if s.room.is_empty():return false
	var c:=Vector2i((at*5.).floor())
	if s.room.has(c):return true
	for x in range(-2,3):
		for y in range(-2,3):
			if s.room.has(c+Vector2i(x,y)):return true
	return false

func ends(d)->Array:
	var at:Vector3=d.frame.global_position
	var half:Vector3=d.frame.global_basis.x.normalized()*d.width*.5
	return [Vector2(at.x-half.x,at.z-half.z),Vector2(at.x+half.x,at.z+half.z)]

# A shutter belongs to the shop if the zone, or the room the till is in, comes up to it.
func opening(s:Dictionary,d,inside:Callable)->Dictionary:
	var e:=ends(d)
	var mid:Vector2=(e[0]+e[1])*.5
	var out:Vector2=(e[1]-e[0]).normalized().orthogonal()
	var a:=in_room(s,mid+out*.75)
	var b:=in_room(s,mid-out*.75)
	if not a and not b and (s.room or not [.6,1.2].any(func(k):return s.area!="" and (inside.call(mid+out*k) or inside.call(mid-out*k)))):return {}
	if a and b:return {}
	# Out is away from the till.
	if a or not b and (mid+out).distance_to(s.tills[0].o.at)<(mid-out).distance_to(s.tills[0].o.at):out=-out
	return {"d":d,"mid":mid,"out":out,"a":e[0],"b":e[1]}

func shop_of(p)->Dictionary:
	if not keeper(p) or p.floor_id!=g.map_id:return {}
	if rules.get("stalls",{}).values().any(func(st):return st.job==p.mind.employment.job.id):return pitch(p)
	var area:String=p.mind.employment.area
	for s in shops:if s.area==area:return s
	# Somebody given the job without a zone minds whatever there is.
	if not area and p.mind.employment.floor==g.map_id:return make("")
	return {}
func shop_with(o)->Dictionary:
	for s in shops:if s.goods.has(o.f.id):return s
	return {}
func shut(o)->bool:
	if stall(o) and o.f.get("state","")!="" and o.f.state==stall(o).get("shut"):return true
	for s in shops:
		if (s.closed or s.closing) and s.goods.has(o.f.id):return true
	return false
func staff(s:Dictionary,but=null)->Array:
	return g.local_cast().filter(func(p):return p!=but and on_duty(p) and not p.mind.has("leads") and not p.mind.has("wanted") and p.mind.get("pending_duty",true) and is_same(shop_of(p),s))

# --- Stock ------------------------------------------------------------------

func holds()->int:return int(rules.get("holds",9))
func left(o)->int:
	if not stock.has(o.f.id):stock[o.f.id]={"Empty":0,"Low":int(holds()/3.)}.get(o.f.get("state",""),holds())
	return stock[o.f.id]
func put(o,n:int):
	stock[o.f.id]=clampi(n,0,holds())
	var states:Array=g.World.Cat.entries[o.f.model].variants[o.f.variant].keys()
	var want:String="Empty" if stock[o.f.id]==0 else "Low" if stock[o.f.id]<=holds()/3. else states[0]
	if want in states and o.f.get("state","")!=want:g.world.change(o,want)

# --- Things in a clip -------------------------------------------------------

static func item(what:Array)->Dictionary:
	var kit:Dictionary=Props.assets.get(what[0],{})
	if not kit or not kit.variants.has(what[1]):return {}
	var states:Array=kit.variants[what[1]].keys()
	return {"asset":what[0],"variant":what[1],"state":"Folded" if "Folded" in states else states[0],"loose":states[0]}

# The same clip with this in it instead. Nothing changes hands until the shop says so.
static func with(doc:Dictionary,what:Array)->Dictionary:
	var it:=item(what)
	var out:=doc.duplicate(true)
	if not it:return out
	var sets:=[out.actions]
	for v in out.variants.values():sets.append(v.get("actions",{}))
	for actions in sets:
		for id in actions:
			var a:Dictionary=actions[id]
			var own:bool=id in ["inspect","hold_up"] or a.has("gives") or a.has("consumes") or a.get("asks",false) or "Empty" in a.get("excluded_states",[])
			for key in ["gives","consumes","requires"]:a.erase(key)
			if not own:continue
			for p in a.get("props",{}).get("guest",[]):
				if p.asset=="gift_bag":continue
				p.asset=it.asset
				p.variant=it.variant
				p.state=it.loose if p.has("cloth") else it.state
	return out
static func kind(what:Array)->String:
	var it:=item(what)
	if it.is_empty():return ""
	var k:String=Pawn.carry_kind(it)
	return k.trim_prefix("shop_") if k.begins_with("shop_") else "small"
func named(what:Array)->String:
	return rules.get("names",{}).get(what[0],what[1])

func script(p,doc:Dictionary,steps:Array,lasting:=[]):
	var s=p.job
	s.doc=doc
	s.ensemble.doc=doc
	s.scripted=true
	s.sequence=steps
	s.lasting=lasting

# --- Customers --------------------------------------------------------------

# Anywhere along it, but the middle of a stall is for whoever is paying.
func beside(p,o)->bool:
	if stall(o).is_empty():return g.interact(p,o,"",true)
	var spots:Array=g.graph_for(p,o).get("slots",{}).keys().filter(func(id):return id!="front")
	spots.shuffle()
	return spots.any(func(id):return g.interact(p,o,id,true))

# Off to look at one fixture. True if they are on their way.
func visit(p,o,trip:={})->bool:
	var s:=shop_with(o)
	if s and (s.closed or s.closing):return false
	if p.held or not beside(p,o):return false
	var what:Array=goods(o).pick_random()
	var doc:=with(p.job.doc,what)
	var steps:=[]
	var lasting:=[]
	var looks:Array=["browse","look_low"].filter(func(k):return doc.actions.has(k))
	if looks:
		var look:String=looks[1] if looks.size()>1 and randf()<.35 else looks[0]
		var span:Array=doc.actions[look].get("repeat_seconds",[6,12])
		steps.append(look)
		lasting.append(randf_range(span[0],span[1]))
	var any:=left(o)>0
	for key in ["inspect","hold_up"]:
		if doc.actions.has(key) and any and randf()<.7:
			steps.append(key)
			lasting.append(0.)
	# Nobody picks anything up to buy when there is nobody to buy it from.
	var own:=untended(o)
	var buying:bool=any and (own or s and not staff(s).is_empty()) and g.behaviour.elapsed>=p.mind.get("shopped",0.) and randf()<.5+(p.mind.get("traits",{}).get("fun",50)-50)*.003+trip.get("looked",0)*.15
	if buying:
		steps.append("take")
		lasting.append(0.)
	script(p,doc,steps,lasting)
	if not trip:trip={"shop":s,"looked":0,"more":randi_range(0,2),"what":[],"from":null,"till":null,"ready":false,"since":0.}
	trip.looked+=1
	trip.from=o
	trip.pick=what
	trip.free=own
	trip.until=g.behaviour.elapsed+260.
	p.mind.shopping=trip
	p.mind.why="Browsing · "+o.f.name
	count.looked+=1
	return true

func completed(p,s,key:String):
	if not s.obj or not s.obj.get("f",{}).has("id"):return
	if key=="take" and p.mind.has("shopping") and not p.mind.shopping.what:
		var c:Dictionary=p.mind.shopping
		c.what=c.pick
		var it:=item(c.what)
		p.receive(it.asset,it.variant,it.state)
		put(s.obj,left(s.obj)-1)
		count.taken+=1
		if c.get("free",false):helped(p)
		else:g.behaviour.log_event(p,"Picked out "+named(c.what))
	elif key.begins_with("pay_") and p.mind.has("shopping"):paid(p)
	elif key.begins_with("serve"):g.shifts.record(g,p,"Reactive","Customers served")
	elif g.maintenance.rounds.has(p) and g.maintenance.rounds[p].has("goods"):
		var r:Dictionary=g.maintenance.rounds[p]
		if key.begins_with("take_"):
			var it:=item(r.goods)
			p.receive(it.asset,it.variant,it.state)
			r.got=true
		elif key=="restock":
			p.take(r.goods[0])
			r.got=false
			r.done=true
			put(s.obj,left(s.obj)+int(rules.get("trip",6)))
			count.restocked+=1
			g.shifts.record(g,p,"Routine","Shelves filled")
			g.behaviour.log_event(p,"Put out "+named(r.goods))

func paid(p):
	var c:Dictionary=p.mind.shopping
	p.mind.erase("shopping")
	leave_queue(p)
	p.mind.shopped=g.behaviour.elapsed+randf_range(240.,600.)
	var it:=item(c.what)
	# It is all in the bag, unless it would not go in one.
	var carried:String="gift_bag"
	if kind(c.what)=="ball":carried=it.asset
	else:
		p.take(it.asset)
		p.receive("gift_bag")
	p.mind.bag={"asset":carried,"until":g.behaviour.elapsed+randf_range(45.,110.),"what":c.what}
	count.sold+=1
	count.bought[it.asset]=count.bought.get(it.asset,0)+1
	var r:Dictionary=g.register.of(p)
	var place:="at the market" if c.shop.has("stall") else "in the shop"
	if r:g.register.log_event(r,"Bought %s %s"%[named(c.what),place])
	g.behaviour.log_event(p,"Bought "+named(c.what))
	g.feelings.moment(p,"positive","bought %s %s"%[named(c.what),place],"gifts")
	say(p,"thanks",1.8)

# Something in their hands that they have not paid for yet.
func holding_up(p)->bool:return p.mind.has("shopping") and not p.mind.shopping.what.is_empty()
# In the queue with somebody in front. A good time to talk.
func waiting(p)->bool:return holding_up(p) and p.mind.shopping.till!=null and p.mind.shopping.till.queue.find(p)>0 and not p.moving()

func leave_queue(p):
	for s in shops:
		for t in s.tills:t.queue.erase(p)

# Never mind. Back on the shelf it goes.
func put_back(p,why:=""):
	var c:Dictionary=p.mind.shopping
	p.mind.erase("shopping")
	leave_queue(p)
	if not c.what:return
	p.take(c.what[0])
	if c.from and is_instance_valid(c.from.node) and g.world.objects.has(c.from.f.id):put(c.from,left(c.from)+1)
	count.put_back+=1
	p.mind.shopped=g.behaviour.elapsed+90.
	g.behaviour.log_event(p,"Put %s back"%named(c.what)+(" · "+why if why else ""))
	if why:g.feelings.moment(p,"negative",why,"gifts")

func drop(p):
	if not p.mind:return
	if p.mind.has("shopping"):put_back(p)
	p.mind.erase("bag")

func step(p)->bool:
	if p.mind.has("shopping"):return shopper(p)
	if on_duty(p):return minding(p)
	return false

# A cold beer in easy reach is hard to walk past.
func nip(p,now:float)->bool:
	if loose.is_empty():return false
	var m:Dictionary=p.mind
	if not m.has("nip"):m.nip=now+randf_range(5.,90.)
	if now<m.nip:return false
	var handy:Array=loose.filter(func(o):return o.at.distance_to(p.here)<HANDY and left(o)>0 and untended(o) and m.avoid.get(o.f.id,0.)<now and not g.orders.busy(o))
	if handy.is_empty():return false
	m.nip=now+randf_range(120.,360.)*(1.3-m.get("traits",{}).get("fun",50)*.006)
	handy.shuffle()
	for o in handy.slice(0,3):if visit(p,o):return true
	return false

# Now and then somebody just fancies a look round the shop.
func drawn(p)->bool:
	var m:Dictionary=p.mind
	if m.has("shift") or p.held or m.needs:return false
	var now:float=g.behaviour.elapsed
	if nip(p,now):return true
	if not m.has("window"):m.window=now+randf_range(30.,500.)
	if now<m.window:return false
	var open:Array=shops.filter(func(s):return s.goods and not s.closed and not s.closing and staff(s))
	# A whole market is more of a draw than one shop.
	m.window=now+randf_range(260.,900.)*(1.3-m.get("traits",{}).get("fun",50)*.006)/clampf(sqrt(open.size()),1.,3.5)
	if g.feelings.weary(m)>.6:return false
	if not open:return false
	open.sort_custom(func(a,b):return a.tills and b.tills and a.tills[0].o.at.distance_to(p.here)<b.tills[0].o.at.distance_to(p.here))
	var s:Dictionary=open[mini(int(randf()*randf()*open.size()),open.size()-1)]
	var list:Array=s.goods.values().filter(func(o):return g.schedule.welcome(p,o) and not g.orders.busy(o))
	list.shuffle()
	for o in list.slice(0,4):if visit(p,o):return true
	return false

func shopper(p)->bool:
	var c:Dictionary=p.mind.shopping
	var s:Dictionary=c.shop
	var now:float=g.behaviour.elapsed
	if not c.what:
		var m:Dictionary=p.mind
		if c.more<=0 or m.needs or s.is_empty() or s.closing or s.closed or g.talk.outings.busy(p) or now>c.until:
			m.erase("shopping")
			return false
		c.more-=1
		var others:Array=s.goods.values().filter(func(o):return o.f.id!=c.from.f.id and m.avoid.get(o.f.id,0.)<now and g.schedule.welcome(p,o) and not g.orders.busy(o))
		others.sort_custom(func(a,b):return a.at.distance_to(p.here)<b.at.distance_to(p.here))
		others=others.slice(0,6)
		others.shuffle()
		for o in others.slice(0,3):if visit(p,o,c):return true
		m.erase("shopping")
		# Along to the next stall.
		if s.has("stall") and randf()<.8:
			var next:Array=shops.filter(func(o):return o.has("stall") and not is_same(o,s) and not o.closed and o.stall.at.distance_to(p.here)<14. and m.avoid.get(o.stall.f.id,0.)<now)
			next.shuffle()
			for other in next.slice(0,3):
				if visit(p,other.stall):
					m.avoid[s.stall.f.id]=now+80.
					return true
		return false
	if s.closing or s.closed or now>c.until or s.tills.is_empty():
		put_back(p,"the shop shut before they could pay" if s.closing or s.closed else "")
		return false
	if c.till==null:
		var open:Array=s.tills.filter(func(t):return attended(t))
		c.till=(open if open else s.tills).reduce(func(a,b):return a if a.queue.size()<=b.queue.size() else b)
		c.till.queue.append(p)
	var t:Dictionary=c.till
	var i:int=t.queue.find(p)
	if i<0:
		c.till=null
		return true
	p.cooldown=.25
	p.mind.why="Waiting to pay" if i==0 else "In the queue at the shop"
	var spot:Vector2=t.line[mini(i,t.line.size()-1)]
	if p.here.distance_to(spot)>.4:
		c.ready=false
		# Only so many people fit. The rest hang about at the end.
		if i>=t.line.size() and p.here.distance_to(spot)<1.6:return true
		if not p.go(spot,.3,true) and not p.go(spot,.9):
			c.lost=c.get("lost",0)+1
			if c.lost>8:
				put_back(p,"could not get to the till")
				return false
		return true
	var look:Vector2=(t.o.at if i==0 else t.queue[i-1].here)-p.here
	if look:p.rotation.y=atan2(look.x,look.y)
	if i>0:return true
	if not c.ready:
		c.ready=true
		c.since=now
	if p.chat:p.chat.excuse("due",p)
	if now-c.since>PATIENCE*.4 and not c.get("called",false):
		c.called=true
		if not attended(t):say(p,"nobody")
	if now-c.since>PATIENCE and not attended(t) or now-c.since>PATIENCE*3.:
		put_back(p,"nobody on the till in the shop")
		return false
	return true

# --- The till ---------------------------------------------------------------

func attended(t:Dictionary)->bool:
	var k=t.keeper
	return is_instance_valid(k) and k.job!=null and is_same(k.job.obj.node,t.o.node) and not k.job.leaving
func till_for(p)->Dictionary:
	if not on_duty(p):return {}
	var s:=shop_of(p)
	if not s or s.closed and not s.has("stall") or s.closing:return {}
	var free:Array=s.tills.filter(func(t):return not attended(t) or t.keeper==p)
	free.sort_custom(func(a,b):return a.queue.size()>b.queue.size())
	return free[0] if free else {}
func front(t:Dictionary):
	return t.queue[0] if t.queue and is_instance_valid(t.queue[0]) and t.queue[0].mind.has("shopping") else null
func paying(t:Dictionary)->bool:
	var q=front(t)
	return q!=null and q.job!=null and is_same(q.job.obj.node,t.o.node)
func ready(t:Dictionary)->bool:
	var q=front(t)
	return q!=null and q.mind.shopping.ready and not q.job and not q.moving()
# Should they stay put for now?
func busy(t:Dictionary,p)->bool:
	if paying(t):return true
	if not ready(t):return false
	for need in p.mind.needs:if g.behaviour.elapsed-p.mind.needs[need]>60.:return false
	return true
func serving(p)->bool:
	for s in shops:for t in s.tills:if t.keeper==p and paying(t):return true
	return false
# Somebody in the queue and nobody in the chair.
func called(p)->bool:
	if not on_duty(p):return false
	var s:=shop_of(p)
	return s and s.tills.any(func(t):return t.queue and not attended(t))

# Both start together, one each side of the counter. The name of the assistant's half.
func ring_up(t:Dictionary,p)->String:
	if not ready(t):return ""
	var q=front(t)
	if q.chat:
		q.chat.excuse("due",q)
		return ""
	var c:Dictionary=q.mind.shopping
	if not g.interact(q,t.o,"front",true):
		c.ready=false
		return ""
	script(q,with(q.job.doc,c.what),["pay_"+kind(c.what)])
	say(p,c.what[0] if randf()<.6 else "hello",3.)
	return "serve_large" if kind(c.what)=="ball" else "serve"

# --- Filling the shelves ----------------------------------------------------

func can_restock(p)->bool:
	var s:=shop_of(p)
	return s and not s.closed and not s.closing and s.boxes and s.goods and not called(p) and not s.tills.any(func(t):return t.queue)

func fetch(p,r:Dictionary)->bool:
	var s:=shop_of(p)
	if not s:return false
	var list:Array=s.goods.values().filter(func(o):return g.graph_for(p,o).get("actions",{}).has("restock"))
	if not list:return false
	# Whatever is emptiest, more or less.
	var score:={}
	for o in list:score[o.f.id]=left(o)+randf()*2.5
	list.sort_custom(func(a,b):return score[a.f.id]<score[b.f.id])
	r.shelf=list[0]
	r.goods=goods(r.shelf).pick_random()
	r.got=false
	r.done=false
	r.tries=0
	var racks:Array=s.boxes.duplicate()
	racks.shuffle()
	for rack in racks.slice(0,5):
		if not g.graph_for(p,rack) or not g.interact(p,rack,"",true):continue
		script(p,with(p.job.doc,r.goods),["take_"+kind(r.goods)])
		r.phase="boxes"
		p.mind.why="Looking for more "+named(r.goods).trim_prefix("a ").trim_prefix("an ")
		return true
	r.erase("goods")
	return false

# Null while they are still at it.
func fetching(p,r:Dictionary):
	if p.job or p.moving():return null
	if not r.has("goods"):return false
	if r.done:
		r.erase("goods")
		return true
	if not r.got or not g.world.objects.has(r.shelf.f.id):
		put_down(p,r)
		return false
	r.tries+=1
	if r.tries>40:
		put_down(p,r)
		return false
	r.phase="shelf"
	p.mind.why="Filling · "+r.shelf.f.name
	if g.interact(p,r.shelf,"",true):script(p,with(p.job.doc,r.goods),["restock"])
	else:p.cooldown=1.
	return null

func put_down(p,r:Dictionary):
	if r.get("got",false):p.take(r.goods[0])
	r.erase("goods")

# --- Shutting up shop -------------------------------------------------------

func leaving(p)->bool:
	var m:Dictionary=p.mind
	return not m.needs.is_empty() or m.get("meal","")!="" or m.get("drink","")!="" or not m.get("pending_duty",true) or m.has("wanted")

# Is there anything to shut before this person can go?
func holding(p)->Dictionary:
	if not on_duty(p):return {}
	var s:=shop_of(p)
	if not s or not s.shutters or s.closed or g.behaviour.elapsed<s.rest or staff(s,p):return {}
	return s
func locking(p)->bool:
	if not keeper(p):return false
	for s in shops:if is_same(s.hand,p):return true
	if holding(p):return true
	# Between one go at the shutters and the next.
	var s:=shop_of(p) if on_duty(p) else {}
	return s and not s.has("stall") and s.tries%3>0 and not s.closed and staff(s,p).is_empty()
# Minutes of warning they need before an event, on top of everybody else's.
func notice(p)->float:return 0. if holding(p).is_empty() else 26.

func minding(p)->bool:
	for s in shops:
		if is_same(s.hand,p):return shutters(p,s)
	if p.mind.has("flow") or p.mind.has("clearing"):return false
	var s:=shop_of(p)
	if not s or not s.shutters:return false
	if s.closed:
		if leaving(p) or (s.hand!=null and is_instance_valid(s.hand)):return false
		begin(p,s,"open")
	elif leaving(p) and holding(p):begin(p,s,"clear")
	else:return false
	return shutters(p,s)

func begin(p,s:Dictionary,phase:String):
	s.hand=p
	s.phase=phase
	s.step=0
	s.since=g.behaviour.elapsed
	s.closing=phase=="clear"
	s.order=[]
	g.maintenance.cancel(p)
	if phase=="clear" and others(s,p):say(p,"closing",3.4)

func let_go(s:Dictionary,why:=""):
	if s.hand and is_instance_valid(s.hand) and why:g.behaviour.log_event(s.hand,why)
	s.hand=null
	s.phase=""
	s.closing=false

func others(s:Dictionary,p)->Array:
	return g.local_cast().filter(func(q):return q!=p and q!=g.player and q.visible and in_room(s,q.here))

# One moment of it. True while they are busy with the shutters.
func shutters(p,s:Dictionary)->bool:
	var now:float=g.behaviour.elapsed
	p.cooldown=.2
	if s.phase=="clear":
		p.mind.why="Seeing everybody out"
		var inside:=others(s,p)
		for q in inside:usher(q,s)
		if inside:
			if now-s.since>70.:
				# They are not going to shut anybody in.
				give_up(s)
				let_go(s,"Left the shop open · somebody would not leave")
				return false
			return true
		s.phase="close"
		s.since=now
	if s.phase in ["close","open"]:
		var on:bool=s.phase=="open"
		var list:Array=s.shutters.filter(func(w):return w.d.open!=on)
		if not list:
			finish(p,s,on)
			return true
		if now-s.since>50.:
			give_up(s)
			let_go(s,"Could not get to the shutter")
			return false
		# The last one goes down from the outside. The rest are done from wherever is nearest.
		var w:Dictionary=list[0]
		var sites:=[w.mid+w.out*.72]
		if on or list.size()>1:sites.append(w.mid-w.out*.72)
		var at:Vector2=sites.reduce(func(a,b):return a if p.here.distance_to(a)<=p.here.distance_to(b) else b)
		p.mind.why="Opening the shop" if on else "Shutting the shop"
		# Near enough will do if they have been trying for a while.
		var near:float=.4 if now-s.since<8. else .95
		if p.here.distance_to(at)>near or near>.4 and not on and list.size()==1 and in_room(s,p.here):
			# People will stand about in doorways.
			for q in sites:if g.local_cast().any(func(a):return a!=p and a.here.distance_to(q)<.6):g.spacing.make_room(g,q,[p])
			for q in sites:if p.go(q,.35,true):return true
			for q in sites:if p.go(q,.8):return true
			return true
		if not on and blocked(w,p):
			stand_clear(w,p)
			return true
		if not on and others(s,p):
			s.phase="clear"
			return true
		var face:Vector2=w.mid-p.here
		p.rotation.y=atan2(face.x,face.y)
		var clip:Dictionary=g.clip(p.styles,"prop","shutter_up" if on else "shutter_down")
		p.halt()
		if clip:
			p.action=clip.duplicate()
			p.clock=0.
		s.work={"w":w,"on":on,"at":now+(.95 if on else 1.15)}
		s.phase="pull"
		s.then="open" if on else "close"
		return true
	if s.phase=="pull":
		if p.action or s.has("work"):return true
		s.phase=s.then
		s.since=now
		return true
	return false

func under(w:Dictionary,q)->bool:return q.visible and Geometry2D.get_closest_point_to_segment(q.here,w.a,w.b).distance_to(q.here)<.5
func blocked(w:Dictionary,p)->bool:return g.local_cast().any(func(q):return q!=p and under(w,q))

# Anybody loitering under the shutter takes a step outside, wherever along it they are.
func stand_clear(w:Dictionary,p):
	for q in g.local_cast():
		if q==p or q==g.player or not under(w,q) or q.job or q.action or q.moving() or q.space.aside!=null:continue
		for turn in [0.,.6,-.6,1.1,-1.1]:
			var at:Vector2=q.here+w.out.rotated(turn)*1.1
			if g.world.routes.nearest(at,.16)==g.world.routes.INVALID or g.world.routes.walled(q.here,at) or not g.spacing.vacant(g,at,[q]):continue
			q.space.aside=at
			break

# Have another go in a moment, but not all night.
func give_up(s:Dictionary):
	s.tries+=1
	s.rest=g.behaviour.elapsed+(8. if s.tries%3 else 90.)

func usher(q,s:Dictionary):
	if q.asleep or q.action:return
	if q.job:
		if q.job.leader==q and not q.job.leaving and q.job.automatic:q.job.cancel()
		return
	if q.order or q.moving() and not in_room(s,q.path[-1]) or q.mind.get("visit"):return
	if q.chat:
		q.chat.excuse("due",q)
		return
	if g.behaviour.elapsed<q.mind.get("ushered",0.):return
	q.mind.ushered=g.behaviour.elapsed+2.5
	if q.mind.has("shopping"):put_back(q,"the shop shut before they could pay")
	var w:Dictionary=s.shutters.reduce(func(a,b):return a if q.here.distance_to(a.mid)<=q.here.distance_to(b.mid) else b)
	for i in 6:
		var at:Vector2=w.mid+w.out.rotated(randf_range(-1.,1.))*randf_range(2.2,5.)
		if not in_room(s,at) and q.go(at,1.):break
	q.mind.why="The shop is closing"
	q.cooldown=2.

func lock(w:Dictionary,on:bool):
	w.d.locked=on
	g.world.routes.lock(w.d.id,w.a,w.b,on)
	if not on:return
	# Anybody who was about to walk through it thinks again.
	for q in g.local_cast():
		if q==g.player or not q.moving():continue
		var last:Vector2=q.here
		for i in range(q.step,q.path.size()):
			if Geometry2D.segment_intersects_segment(last,q.path[i],w.a,w.b)!=null:
				if q.job and q.job.phase=="approach":q.job.finish()
				else:q.halt()
				break
			last=q.path[i]

func finish(p,s:Dictionary,on:bool):
	s.closed=not on
	s.tries=0
	s.rest=0.
	if on:closed.erase(s.key)
	else:closed[s.key]=true
	count["opened" if on else "shut"]+=1
	let_go(s,"Opened the shop" if on else "Shut the shop")
	if on:say(p,"open")

# Out it all comes when they turn up, and away it goes when they have been gone a while.
func trade(s:Dictionary):
	var here_:=attended(s.tills[0])
	if here_:
		s.idle=0.
		if s.closed:
			dress(s,true)
			say(s.tills[0].keeper,"open")
		elif staff(s) and not s.tills[0].queue and randf()<.012:cry(s.tills[0],s.tills[0].keeper)
	elif not s.closed:
		s.idle+=.5
		# Off for five minutes is one thing. Off home is another.
		if staff(s).is_empty() and s.idle>12.:dress(s,false)

# What they are shouting about.
func cry(t:Dictionary,p):
	var o:Dictionary=t.o
	var kind_:String=str(o.f.get("variant","")).to_lower()
	say(p,"call "+kind_ if rules.get("talk",{}).has("call "+kind_) else "call",3.2)

# --- Every so often ---------------------------------------------------------

func tick(dt:float):
	for s in shops:
		if s.has("work") and g.behaviour.elapsed>=s.work.at:
			var w:Dictionary=s.work.w
			# Somebody nipped in, or is standing right under it.
			if not s.work.on and s.hand!=null and is_instance_valid(s.hand) and (others(s,s.hand) or blocked(w,s.hand)):
				s.erase("work")
				s.then="clear"
				continue
			w.d.pull=PULL
			g.world.toggle(w.d,s.work.on)
			lock(w,not s.work.on)
			s.erase("work")
	for p in g.maintenance.rounds:
		if g.maintenance.rounds[p].has("goods") and is_instance_valid(p) and not p.job:p.cooldown=minf(p.cooldown,.3)
	wait-=dt
	if wait>0.:return
	wait=.5
	if rules.get("stalls",{}) and g.register.revision!=seen_staff:
		seen_staff=g.register.revision
		set_out()
	for s in shops:
		if s.has("stall"):trade(s)
		for t in s.tills:
			t.queue=t.queue.filter(func(p):return is_instance_valid(p) and p.floor_id==g.map_id and p.mind.has("shopping") and is_same(p.mind.shopping.till,t))
		# Whoever was seeing to the shutters has been called away.
		if s.hand!=null and (not is_instance_valid(s.hand) or not on_duty(s.hand)) and not s.has("work"):let_go(s)
		if s.closed and not s.has("stall"):
			# The player has let themselves in, or there is nobody left to open it.
			var up:Array=s.shutters.filter(func(w):return w.d.open)
			if up and s.hand==null:
				for w in up:lock(w,false)
				s.closed=false
				closed.erase(s.key)
			elif s.hand==null and not g.register.records.values().any(func(r):return r.kind=="staff" and r.where!="left" and g.shifts.definitions.has(r.job) and minds(Lib.resolve(g.shifts.definitions,g.shifts.definitions[r.job]))):
				for w in s.shutters:
					lock(w,false)
					g.world.toggle(w.d,true)
				s.closed=false
				closed.erase(s.key)
	# Nobody looks after a shelf on the beach, but it does get filled.
	for o in loose+shops.filter(func(s):return s.has("stall")).map(func(s):return s.stall):
		if left(o)>=holds():due.erase(o.f.id)
		elif g.minutes>=due.get(o.f.id,INF):
			put(o,left(o)+1)
			due.erase(o.f.id)
		elif not due.has(o.f.id):due[o.f.id]=g.minutes+rules.get("refill",30)
	for p in g.local_cast():
		if not p.mind:continue
		if p.mind.has("bag") and g.behaviour.elapsed>p.mind.bag.until and not p.job:
			var bag:Dictionary=p.mind.bag
			p.take(bag.asset)
			p.mind.erase("bag")
			# Some things never make it home.
			if bag.has("what") and p!=g.player and p.orders=="Explore" and not p.mind.has("shift") and not p.held and randf()<opened(bag.what[0]).get("open",0.) and open(p,bag.what):p.receive(bag.what[0],bag.what[1])
		# Somebody who wandered off with it, one way or another.
		if p.mind.has("shopping") and (p==g.player or p.orders!="Explore"):drop(p)
