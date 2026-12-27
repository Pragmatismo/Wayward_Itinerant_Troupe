extends RefCounted
## Getting to work. Some people drive, cycle or ride in, park, and walk to where they are
## needed. Some come by taxi. Some have a room downstairs and take the lift. When they
## are done they do it all backwards.
const Roads=preload("res://runtime/events/roads.gd")
const Taxi=preload("res://runtime/taxi_model.gd")
const Maker=preload("res://runtime/guests/maker.gd")
const KitMesh=preload("res://kit_mesh.gd")
const HEAD_START=50.     # minutes before an event that its leader sets off
const LAST_CALL=1350.    # nobody visiting stops on past half ten
var g
var roads=Roads.new()
var trips:=[]
var parked:={}        # record id -> {node, body, bay, model, cells}
var riding:={}        # who -> the trip they are on
var hellos:={}        # who -> who they are saying hello to
var wait:=0.
var fresh:=true
var shapes:={}         # model/variant -> the body and each thing on it that turns
var count:={"in":0,"out":0,"taxi":0,"lift":0,"hello":0}

func setup(game):g=game

# --- What people travel on --------------------------------------------------

static func types(entries:Dictionary)->Dictionary:
	var out:={}
	for id in entries:
		if entries[id].get("vehicle",{}).get("kind","") in ["car","bike","motorbike"]:out[id]=entries[id]
	return out

func ride(r:Dictionary)->Dictionary:
	var id:String=str(r.get("vehicle","")).get_slice("/",0)
	return g.World.Cat.entries.get(id,{}) if id else {}

func kind(r:Dictionary)->String:
	var kit:=ride(r)
	return kit.vehicle.kind if kit.has("vehicle") else ""

# Something that looks like them.
func suits(r:Dictionary)->String:
	var t:Dictionary=r.get("traits",{})
	var table:={}
	var kits:=types(g.World.Cat.entries)
	for id in kits:
		var v:=1.
		for key in kits[id].vehicle.get("suits",{}):v+=(t.get(key,50)-50.)/50.*kits[id].vehicle.suits[key]
		table[id]=maxf(.05,v)
	if table.is_empty():return "taxi"
	var id:String=Maker.weighted(table)
	return id+"/"+kits[id].variants.keys()[hash(r.id)%kits[id].variants.size()]

# People with their own way of getting here, rather than living in.
func looks_after(r:Dictionary)->bool:
	return r.get("kind","")=="staff" and (r.get("visitor",false) or r.get("vehicle","")!="" or r.get("job","")=="run_event")

func goes_home(r:Dictionary)->bool:return looks_after(r) and not r.get("room","")

func busy(p)->bool:
	return riding.has(p) or hellos.has(p) or trips.any(func(t):return t.get("p")==p)

# How they get here, for people who like to know.
func way_words(r:Dictionary)->String:
	if kind(r):return ride(r).title+", "+str(r.vehicle).get_slice("/",1).to_lower()
	if r.get("room",""):return "Room "+r.room
	return "Comes by taxi" if looks_after(r) else "Lives in"

func trip_of(r:Dictionary)->Dictionary:
	for t in trips:
		if t.r==r:return t
	return {}

# --- Every moment -----------------------------------------------------------

func floor_changed():
	trips.clear()
	riding.clear()
	hellos.clear()
	parked.clear()
	fresh=true
	if not g.config.maps[g.map_id].get("staff_only",false):roads.build(g)
	else:roads.ready=false

# Everybody on the move gets where they were going before the floor changes.
func leave_floor():
	for t in trips.duplicate():
		var p=t.get("p")
		if p and is_instance_valid(p):
			dismount(p)
			if t.out:g.register.send_away(p)
			else:p.direct("Explore")
	trips.clear()
	riding.clear()
	hellos.clear()

func tick(dt:float):
	for t in trips.duplicate():move(t,dt)
	for p in hellos.keys():greet(p)
	wait-=dt
	if wait>0.:return
	wait=.5
	if g.config.maps[g.map_id].get("staff_only",false):return
	for r in g.register.records.values():
		if not looks_after(r) or trip_of(r):continue
		var p=g.register.actor(r)
		if p and p.floor_id==g.map_id and p!=g.player:
			# Already here when the day began, so the car must be outside.
			if fresh and kind(r) and not parked.has(r.id) and needed(r,60.):put_away(r)
			if needed(r,50.):r.erase("stay")
			elif not stopping(r,p):go_home(r,p)
		elif r.where=="away" and p==null and not g.schedule.away(r,g.schedule.today()) and needed(r,22.+hash(r.id)%14 if r.job!="run_event" else 14.):fetch(r)
	fresh=false

# At work now, or due before long.
func needed(r:Dictionary,ahead:float)->bool:
	for day in [g.schedule.today()-1,g.schedule.today(),g.schedule.today()+1]:
		for span in g.schedule.shift_of(r,day):
			if g.minutes>=day*1440.+span[0]-ahead and g.minutes<day*1440.+span[1]:return true
	return false

# --- Coming in --------------------------------------------------------------

func fetch(r:Dictionary):
	if r.where!="away" or trip_of(r):return
	var what:=kind(r)
	if what and roads.ready:
		var bay:=roads.space_for(what)
		var path:=roads.way_in(bay,what) if bay else PackedVector2Array()
		if path.size()>2:
			bay.who=r.id
			var road:PackedVector2Array=roads.approach(g.world.plan,roads.gate,roads.FAR.get(what,150.))
			var t:=begin(r,build(r),road+path,false)
			t.enter=length(road+PackedVector2Array([path[0]])) if road else 0.
			t.bay=bay
			if what!="car":
				var p=arrive(r,roads.gate)
				if p:mount(p,t)
			count["in"]+=1
			return
	if not r.get("room","") and g.delivery.has_stop(g):
		if rank_busy():return
		hire(r,false)
		count.taxi+=1
		return
	count.lift+=1
	var p=arrive(r,g.world.portals.get(g.config.get("lift",""),Vector2(g.spawn_point.x,g.spawn_point.z)))
	if p:welcome(p)

# Is there something at the taxi stop, or on its way there?
func rank_busy()->bool:return is_instance_valid(g.delivery.car) or trips.any(func(t):return t.taxi) or g.trips.at_stop()

func hire(r:Dictionary,out:bool)->Dictionary:
	var run:Dictionary=g.delivery.long_way()
	var t:=begin(r,Taxi.build(g.world),run.path,out)
	t.taxi=true
	t.top=6.
	t.stop=run.stop
	t.enter=run.enter
	t.leave=t.long-run.leave
	return t

func begin(r:Dictionary,node:Node3D,path:PackedVector2Array,out:bool)->Dictionary:
	var kit:=ride(r)
	var t:={"r":r,"node":node,"path":path,"at":0.,"out":out,"taxi":false,"stop":-1,"held":0.,"speed":0.,"pause":0.,"top":kit.get("vehicle",{}).get("speed",6.),"long":length(path),"enter":0.,"leave":INF}
	node.position=g.world.ground(path[0])
	trips.append(t)
	face(t,1.)
	return t

func build(r:Dictionary)->Node3D:
	var kit:=ride(r)
	var variant:String=str(r.vehicle).get_slice("/",1)
	if not kit.variants.has(variant):variant=kit.variants.keys()[0]
	var node:=MeshInstance3D.new()
	var whole:Array=kit.variants[variant].values()[0]
	var key:String=kit.id+"/"+variant
	if not shapes.has(key):
		var still:=[]
		var moving:=[]
		for turn in kit.vehicle.get("turns",[]):moving.append(KitMesh.build(whole.slice(int(turn.from),int(turn.to))))
		for i in whole.size():
			if not kit.vehicle.get("turns",[]).any(func(turn):return i>=int(turn.from) and i<int(turn.to)):still.append(whole[i])
		var box:AABB=KitMesh.build(still).get_aabb()
		for m in moving:box=box.merge(m.get_aabb())
		shapes[key]={"body":KitMesh.build(still),"moving":moving,"size":box.size}
	node.mesh=shapes[key].body
	node.set_meta("size",shapes[key].size)
	# Wheels and pedals hang off their own hubs.
	var hubs:=[]
	for i in shapes[key].moving.size():
		var turn:Dictionary=kit.vehicle.turns[i]
		var hub:=Node3D.new()
		hub.position=Vector3(turn.at[0],turn.at[1],turn.at[2])
		var part:=MeshInstance3D.new()
		part.mesh=shapes[key].moving[i]
		part.position=-hub.position
		hub.add_child(part)
		node.add_child(hub)
		hubs.append([hub,0. if turn.get("gear",false) else turn.r])
	node.set_meta("hubs",hubs)
	g.world.add_child(node)
	return node

func roll(t:Dictionary,far:float):
	for hub in t.node.get_meta("hubs",[]):
		if hub[1]:hub[0].rotation.x=fmod(hub[0].rotation.x+far/hub[1],TAU)
		elif t.has("turn"):hub[0].rotation.x=t.turn/t.pose.frames*TAU

static func length(path:PackedVector2Array)->float:
	var out:=0.
	for i in range(1,path.size()):out+=path[i].distance_to(path[i-1])
	return out

static func along(path:PackedVector2Array,far:float)->Vector2:
	for i in range(1,path.size()):
		var gap:=path[i].distance_to(path[i-1])
		if far<=gap:return path[i-1].lerp(path[i],far/maxf(.001,gap))
		far-=gap
	return path[-1]

func face(t:Dictionary,share:float):
	var ahead:=along(t.path,minf(t.long,t.at+1.4))-along(t.path,maxf(0.,t.at-.9))
	if t.get("reverse",0.)>t.at:ahead=-(along(t.path,t.reverse*.5)-t.path[0])
	if ahead.length()>.05:t.node.rotation.y=lerp_angle(t.node.rotation.y,atan2(ahead.x,ahead.y),share)

func move(t:Dictionary,dt:float):
	if not is_instance_valid(t.node) and not t.get("walking",false):
		trips.erase(t)
		return
	if t.get("walking",false):return to_the_car(t)
	if t.pause>0.:
		t.pause-=dt
		if t.pause<=0.:step_out(t)
		return
	if not drive(t,dt,stop_point(t)):return
	if t.taxi and not t.get("dropped",false):
		t.dropped=true
		t.pause=2.4
	elif t.out or t.taxi:gone(t)
	else:park(t)

# Rolls along for a moment. Says when it has got as far as `end`.
func drive(t:Dictionary,dt:float,end:float)->bool:
	# How sharp the next bit is, and how much is left.
	var now:=along(t.path,t.at)
	var near:=along(t.path,minf(t.long,t.at+1.6))-now
	var next:=along(t.path,minf(t.long,t.at+4.6))-along(t.path,minf(t.long,t.at+3.))
	var bend:=absf(near.angle_to(next)) if near and next else 0.
	var limit:float=lerpf(t.top,1.9,clampf(bend/.8,0.,1.))
	# They put their foot down outside, and slow down again in good time for the gate.
	if t.at<t.enter:limit=minf(t.top*1.9,sqrt(t.top*t.top+6.*maxf(0.,t.enter-6.-t.at)))
	elif t.at>t.leave:limit=t.top*1.9
	limit=minf(limit,.5+sqrt(maxf(0.,end-t.at)*3.2))
	if t.get("reverse",0.)>t.at:limit=1.3
	if not t.has("water") and blocked(t):
		t.held+=dt
		if t.held<9.:limit=0.
	else:t.held=0.
	t.speed=move_toward(t.speed,limit,dt*(5. if limit<t.speed else 2.4))
	var before:float=t.at
	t.at=minf(end,t.at+t.speed*dt)
	roll(t,(t.at-before)*(-1. if t.get("reverse",0.)>t.at else 1.))
	var at:=along(t.path,t.at)
	t.node.position=g.world.ground(at)
	face(t,minf(1.,dt*(9. if t.top<5. else 6.)))
	if t.has("p") and riding.has(t.p):sit(t,dt)
	return t.at>=end-.02

func stop_point(t:Dictionary)->float:
	if t.taxi and not t.get("dropped",false):
		var far:=0.
		for i in range(1,t.stop+1):far+=t.path[i].distance_to(t.path[i-1])
		return far
	return t.long

# Somebody in the way, or something in front.
func blocked(t:Dictionary)->bool:
	var at:=Vector2(t.node.position.x,t.node.position.z)
	var way:=Vector2(t.node.basis.z.x,t.node.basis.z.z).normalized()*(-1. if t.get("reverse",0.)>t.at else 1.)
	var nose:=2.3 if t.top>=5. else 1.
	for p in g.local_cast():
		if riding.has(p) or not p.visible or g.trips.carried.has(p):continue
		var gap:Vector2=p.here-at
		if way.dot(gap)>0. and way.dot(gap)<nose+2.2 and absf(way.cross(gap))<(1.15 if nose>2. else .6):return true
	var others:=trips.filter(func(o):return o!=t and is_instance_valid(o.node) and not o.get("walking",false)).map(func(o):return o.node)
	if is_instance_valid(g.delivery.car):others.append(g.delivery.car)
	others.append_array(g.trips.vehicles().filter(func(n):return n!=t.node))
	for node in others:
		var gap:=Vector2(node.position.x,node.position.z)-at
		if way.dot(gap)>.5 and way.dot(gap)<nose+4.4 and absf(way.cross(gap))<1.9:return true
	return false

# Turning up as a person rather than a row in the register.
func arrive(r:Dictionary,at:Vector2):
	var chosen=g.chosen
	var p
	if r.has("saved"):
		g.register.return_to_work(r,"Arrived for work",at)
		p=g.register.actor(r)
	else:
		p=g.behaviour.spawn("",r.job,"",at,r)
	g.chosen=chosen
	if p==null:return null
	r.where="here"
	if p.mind.has("employment"):p.mind.employment.home=Vector2(g.spawn_point.x,g.spawn_point.z)
	p.mind.why="Just arrived"
	return p

func step_out(t:Dictionary):
	if t.out:
		# The fare is in.
		return
	var side:Vector3=t.node.basis.x*1.5
	var at:=Vector2(t.node.position.x+side.x,t.node.position.z+side.z)
	var p=arrive(t.r,g.world.routes.safe(at))
	if p:welcome(p)

func park(t:Dictionary):
	trips.erase(t)
	var r:Dictionary=t.r
	settle(r,t.node,t.bay)
	var p=t.get("p")
	if p==null:p=arrive(r,door(r,t.bay))
	else:
		dismount(p)
		p.position=g.world.ground(door(r,t.bay))+Vector3.UP*.05
	if p:welcome(p)

# Where they get out, on whichever side has room.
func door(r:Dictionary,bay:Dictionary)->Vector2:
	var side:Vector2=bay.way.orthogonal()
	var out:=1.35 if kind(r)=="car" else .65
	for q in [bay.at+side*out,bay.at-side*out,bay.at-bay.way*3.2]:
		if g.spacing.walkable(g.world.routes,q):return q
	return g.world.routes.safe(bay.at+side*out)

func settle(r:Dictionary,node:Node3D,bay:Dictionary):
	bay.who=r.id
	node.position=g.world.ground(bay.at)
	node.rotation.y=atan2(bay.way.x,bay.way.y)
	var box:Vector3=node.get_meta("size")
	var body:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(box.x*.94,box.y,box.z*.96)
	shape.position.y=box.y*.5
	body.add_child(shape)
	node.add_child(body)
	# Walk round it, not through it.
	var cells:=[]
	var a:AStarGrid2D=g.world.routes.grid
	var n:int=g.world.routes.N
	var half:=Vector2(box.x,box.z)*.5+Vector2.ONE*.16
	for y in range(floori((bay.at.y-3.)*n),ceili((bay.at.y+3.)*n)):
		for x in range(floori((bay.at.x-3.)*n),ceili((bay.at.x+3.)*n)):
			var c:=Vector2i(x,y)
			if not a.is_in_boundsv(c) or a.is_point_solid(c):continue
			var gap:Vector2=a.get_point_position(c)-bay.at
			if absf(gap.dot(bay.way.orthogonal()))<half.x and absf(gap.dot(bay.way))<half.y:
				a.set_point_solid(c)
				g.world.routes.squeeze.set_point_solid(c)
				cells.append(c)
	parked[r.id]={"node":node,"body":body,"bay":bay,"cells":cells}

func lift_out(id:String)->Dictionary:
	var spot:Dictionary=parked.get(id,{})
	if spot.is_empty():return {}
	parked.erase(id)
	for c in spot.cells:
		g.world.routes.grid.set_point_solid(c,false)
		g.world.routes.squeeze.set_point_solid(c,false)
	spot.body.queue_free()
	return spot

func put_away(r:Dictionary):
	if not roads.ready:return
	var bay:=roads.space_for(kind(r))
	if bay:settle(r,build(r),bay)

# --- On two wheels ----------------------------------------------------------

func mount(p,t:Dictionary):
	t.p=p
	riding[p]=t
	p.halt()
	p.reset_space()
	p.pending_pose=null
	p.gesture={}
	p.hand.hide()
	p.collision_layer=0
	p.direct("Delivery")
	p.mind.why="On the way in" if not t.out else "Going home"
	t.pose=g.clip(p.styles,"prop",ride(t.r).vehicle.get("pose","ride_upright"))
	t.turn=0.
	sit(t,0.)

func sit(t:Dictionary,dt:float):
	var p=t.p
	if not is_instance_valid(p):return
	var seat:Array=ride(t.r).vehicle.get("seat",[0,.95,-.2])
	p.transform=t.node.transform
	if t.pose.is_empty():return
	# Five metres to a turn of the pedals.
	t.turn=fmod(t.turn+t.speed*dt*t.pose.frames/5.,t.pose.frames)
	p.body.origin.position=Vector3.ZERO
	p.body.pose(t.pose,t.turn)
	var rig=p.body.rig
	var hip:Vector3=p.to_local(rig.to_global(rig.get_bone_global_pose(rig.find_bone("hips")).origin))
	p.body.origin.position=Vector3(seat[0],seat[1],seat[2])-hip

func dismount(p):
	if not riding.erase(p):return
	if not is_instance_valid(p):return
	p.collision_layer=2
	p.body.origin.position=Vector3.ZERO
	p.rotation=Vector3(0,p.rotation.y,0)
	p.halt()
	p.animate(0.,0.)
	p.direct("Explore")
	g.spacing.refresh=0.

# --- Hello ------------------------------------------------------------------

# There is usually time to say hello to somebody they know, or ought to.
func welcome(p):
	p.direct("Explore")
	var r:Dictionary=g.register.of(p)
	var table:={}
	for q in g.local_cast():
		if q==p or q==g.player or not q.mind or not q.mind.has("shift") or not g.register.of(q) or g.events.has(q) or busy(q):continue
		var l:Dictionary=g.talk.tie(r,g.register.of(q).id)
		var gap:float=p.here.distance_to(q.here)
		if gap>75.:continue
		table[q]=(.5+l.get("bond",0.)/20.)*(2. if g.talk.ready(q)=="staff" else .4)/(1.+gap*.04)
	if table.is_empty() or randf()>(.85 if r.get("met",[]) else .6):return
	hellos[p]={"who":Maker.weighted(table),"until":g.minutes+16.,"asked":false}

# Keeps them from wandering off to do something else.
func holds(p)->bool:
	if not hellos.has(p) and not riding.has(p):return false
	p.cooldown=.5
	return true

func greet(p):
	var h:Dictionary=hellos[p]
	var q=h.who
	if not is_instance_valid(p) or not is_instance_valid(q) or g.minutes>h.until or not q.visible or q.floor_id!=g.map_id or p.asleep:
		hellos.erase(p)
		return
	if h.asked:
		if p.chat==null:hellos.erase(p)
		return
	if p.moving() or p.job or p.action:return
	if p.here.distance_to(q.here)<2.7:
		var how:String=g.talk.ready(q)
		p.mind.why="Saying hello to "+g.register.of(q).first
		if how in ["staff","standing","seated"] and p.chat==null and g.talk.settings.values.on:
			h.asked=true
			count.hello+=1
			g.talk.start(p,q,{p:"staff" if p.mind.has("shift") else "standing",q:how})
			return
		if h.get("waved",false):return
		h.waved=true
		h.until=minf(h.until,g.minutes+5.)
		p.gesture=g.talk.gestures.clips.nod
		return
	h.tries=h.get("tries",0)+1
	p.mind.why="Going to say hello to "+g.register.of(q).first
	if h.tries>8 or not p.go(q.here+(p.here-q.here).normalized()*1.3,1.2):hellos.erase(p)

# --- Going home -------------------------------------------------------------

# Usually one in five stops on afterwards. A good class, good company or a wet ride home helps.
func fancy(r:Dictionary,p,came:int)->float:
	var now:=fposmod(g.minutes,1440.)
	if not goes_home(r) or p.mind.energy<.3 or now>=LAST_CALL-45. or now<300.:return 0.
	var t:Dictionary=r.get("traits",{})
	var v:float=.2+(p.mind.mood-60.)*.005+(t.get("sociability",50)-50.)*.002+(t.get("fun",50)-50.)*.0015
	v+=.06 if came>=5 else -.08 if came<=1 else 0.
	var friends:int=(r.get("links",[])+r.get("met",[])).filter(func(l):return l.bond>50. and g.register.records.get(l.id,{}).get("where","")=="here").size()
	v+=minf(.15,friends*.05)
	if g.weather and kind(r) in ["bike","motorbike"]:v+=.12
	return clampf(v,.02,.75)

func maybe_stay(r:Dictionary,p,came:int)->bool:
	if randf()>=fancy(r,p,came):return false
	r.stay=minf(g.minutes+randf_range(60.,180.),floorf(g.minutes/1440.)*1440.+LAST_CALL)
	g.register.log_event(r,"Stopped on for a while afterwards")
	return true

# Still enjoying themselves? Worn out or fed up, they go early.
func stopping(r:Dictionary,p)->bool:
	if not r.has("stay"):return false
	if g.minutes<r.stay and p.mind.energy>.2 and p.mind.mood>30.:return true
	r.erase("stay")
	return false

func go_home(r:Dictionary,p):
	if g.events.has(p) or hellos.has(p) or p.chat or p.job or p.order or p.action or p.asleep or p.swim.phase or p.mind.visit or p.mind.has("flow") or p.orders!="Explore" or p.mind.has("bedtime") or p.mind.has("pending_duty"):return
	if p.mind.has("shift"):
		if g.schedule.due(r):return
		return
	if not r.has("off"):
		# Coats on, one last look round.
		r.off=g.minutes+randf_range(2.,9.)
		return
	if g.minutes<r.off:return
	r.erase("off")
	if p.before_swim:g.behaviour.change_back(p)
	p.mind.plan=[]
	p.direct("Delivery")
	p.mind.why="Going home"
	g.behaviour.log_event(p,"Going home")
	var t:={"r":r,"p":p,"out":true,"walking":true,"taxi":false,"node":null,"since":g.minutes,"tries":0}
	if parked.has(r.id):
		t.node=parked[r.id].node
		t.goal=door(r,parked[r.id].bay)
	elif not r.get("room","") and g.delivery.has_stop(g):
		t.goal=g.world.routes.safe(g.delivery.route[g.delivery.stop]+Vector2(2.2,0))
		t.hail=true
	else:t.goal=g.world.portals.get(g.config.get("lift",""),p.here)
	trips.append(t)

func to_the_car(t:Dictionary):
	var p=t.p
	if not is_instance_valid(p) or p==g.player or p.orders!="Delivery":
		trips.erase(t)
		return
	if p.here.distance_to(t.goal)>1.7 and g.minutes-t.since<70.:
		if not p.moving():
			t.tries+=1
			if t.tries>30:p.position=g.world.ground(t.goal)
			else:p.go(t.goal,1.1)
		return
	var r:Dictionary=t.r
	if t.get("hail",false):
		if not t.has("cab"):
			if rank_busy():return
			p.halt()
			p.mind.why="Waiting for a taxi"
			t.cab=hire(r,true)
			return
		if not t.cab.get("dropped",false):return
		trips.erase(t)
		g.register.send_away(p)
		count.out+=1
		return
	trips.erase(t)
	var spot:=lift_out(r.id)
	if spot.is_empty():
		g.register.send_away(p)
		return
	var path:=roads.way_out(spot.bay,kind(r))
	var out:=begin(r,spot.node,path,true)
	var road:PackedVector2Array=roads.departure(g.world.plan,roads.gate,roads.FAR.get(kind(r),150.))
	if road:out.leave=out.long-length(road)
	spot.node.rotation.y=atan2(spot.bay.way.x,spot.bay.way.y)
	out.reverse=spot.bay.at.distance_to(spot.bay.mouth)
	spot.bay.who=""
	count.out+=1
	if kind(r)=="car":g.register.send_away(p)
	else:mount(p,out)

func gone(t:Dictionary):
	trips.erase(t)
	var p=t.get("p")
	if p and is_instance_valid(p) and riding.has(p):
		riding.erase(p)
		g.register.send_away(p)
	t.node.queue_free()
