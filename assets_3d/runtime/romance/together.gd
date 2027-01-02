extends RefCounted
## An hour of each other's company. One of them asks, they go hand in hand, and what
## happens there comes one small step at a time, depending on the place, on who is about
## and on the two of them. It stops as soon as either needs to be somewhere else.
const Session=preload("res://runtime/session.gd")
const Graph=preload("res://interactions.gd")
const Chat=preload("res://runtime/talk/chat.gd")
const Seats=preload("res://runtime/romance/seats.gd")
const Touch=preload("res://runtime/romance/touch.gd")
const Maker=preload("res://runtime/guests/maker.gd")
const Lib=preload("res://brochure/activity_library.gd")
const Supper=preload("res://runtime/romance/supper.gd")
enum {HOLD,PECK,CLOSE,KISS}
# What each step asks of the place. Anything not here is fine anywhere.
const NEEDS={"squeeze":PECK,"peck":PECK,"t_peck":PECK,"t_hand_kiss":PECK,"comfort":PECK,
	"t_snuggle":CLOSE,"t_crown_kiss":CLOSE,"draw_close":CLOSE,"foreheads":CLOSE,"slow_dance":PECK,
	"kiss":KISS,"beside_kiss":KISS,"t_kiss":KISS}
const WHY={"seat":"Sitting with ","view":"Looking at the view with ","dance":"Dancing with ","towels":"On the towels with ","loungers":"Lying in the sun with ","share":"Lying in the sun with ","side":"Side by side with ","stroll":"Walking with ","meal":"Getting something with "}
var g
var love
var all:=[]
var wait:=0.
var cheers:=[]
var cuddle:={}
var supper=Supper.new()

func reset():
	for o in all.duplicate():end(o,"")
	cheers.clear()

# --- Getting started --------------------------------------------------------

# Free, or doing something on their own that will keep.
func can(p)->bool:
	if not is_instance_valid(p) or not p.visible or p.asleep or love.has(p) or not g.talk.can_plan(p) or p.chat or p.order or p.action or p.swim.phase or p.swim.wet or p.held or p.mind.visit or g.trips.has(p) or p.mind.has("bedtime"):return false
	if p in g.delivery.guests or g.commute.busy(p) or g.mischief.busy(p):return false
	var s=p.job
	if s==null:return true
	return s.automatic and s.leader==p and not s.scripted and not s.leaving and not s.ticket and not s.appointment and not s.purchase and s.actors.size()==1 and (s.phase=="approach" or s.phase=="nodes" and s.decisions>0)

func begin(w:Dictionary,asker,kind:="",where:={})->bool:
	var plan:=where if where else choose(w,kind)
	if plan.is_empty():return false
	var other=w.b if w.a==asker else w.a
	var o:={"love":true,"pair":w,"people":[asker,other],"who":asker,"kind":plan.kind,"plan":plan,"at":plan.at,"stage":"meet","since":g.minutes,"mark":g.minutes,
		"next":0.,"beats":0,"most":randi_range(5,8)+int(love.heart(w)/22.),"queue":[],"cue":["love ask" if w.sweet else "getting closer"],"heat":0.,"sessions":[],"chat":null,"tries":0,"said":{}}
	if not w.sweet and love.ready_to_tell(w) and plan.kind in ["seat","view","stroll"] and love.setting.lovely(plan.at)>.25:o.tell=true
	for p in o.people:
		p.mind.together=o
		p.mind.plan=[]
		for key in ["hunt","awaited","resume"]:p.mind.erase(key)
		g.talk.outings.watching.erase(p)
		if p.job and not p.job.leaving:p.job.cancel()
		p.mind.why=WHY.get(o.kind,"With ")+name_of(other if p==asker else asker)
	if o.kind=="meal":supper.start(o)
	all.append(o)
	love.count.started+=1
	love.count.kinds[o.kind]=love.count.kinds.get(o.kind,0)+1
	return true

func name_of(p)->String:return g.register.of(p).get("first","")

# --- Where to go and what for -----------------------------------------------

func choose(w:Dictionary,kind:="")->Dictionary:
	var a=w.a
	var b=w.b
	var mid:Vector2=(a.here+b.here)*.5
	var options:=[]
	var t:Dictionary=g.register.of(a).get("traits",{})
	var u:Dictionary=g.register.of(b).get("traits",{})
	var fun:float=(t.get("fun",50)+u.get("fun",50))*.01
	var clock:=fposmod(g.minutes,1440.)
	var fine:bool=g.behaviour.sunshine()
	if kind in ["","seat"]:
		for s in seat_pairs(a,mid,34.).slice(0,3):options.append([3.5+s.score,s])
	if w.sweet and kind in ["","loungers","share"] and (fine or kind):
		var s:=lounge(a,mid,kind)
		if s:options.append([7.+randf()*4.,s])
	if kind in ["","view","stroll"]:
		var spots:=viewpoints(a,mid,3)
		if spots:
			options.append([4.+spots[0][0]*7.+(1.5 if clock>1020. else 0.)+randf()*3.5,{"kind":"view","at":spots[0][1],"legs":[]}])
			if spots.size()>1 and g.weather<2:options.append([3.5+spots[1][0]*7.+randf()*4.,{"kind":"stroll","at":spots[1][1],"legs":[spots[0][1]]}])
	if w.sweet and kind in ["","dance"]:
		var spot:=dance_floor(a,mid)
		if spot!=Vector2.INF:options.append([3.5+fun*2.+(3. if clock>1080. else 0.)+randf()*4.,{"kind":"dance","at":spot}])
	if w.sweet and kind in ["","towels"] and (fine or kind):
		var tr:=patch(a,mid)
		if tr.has("at"):options.append([6.5+randf()*4.,tr])
	if kind in ["","side"]:
		var s:=side_by_side(a,b,mid,kind!="")
		if s:options.append([6.+randf()*6.,s])
	if options.is_empty():return {}
	var m:Dictionary=love.memory(w)
	for x in options:
		x[0]-=m.get("lately",[]).count(x[1].kind)*3.
		x[0]-=mid.distance_to(x[1].at)*.09
	# The best idea usually wins, but not every time.
	var table:={}
	for i in options.size():table[i]=exp(clampf(options[i][0],-20.,40.)/1.7)
	return options[Maker.weighted(table)][1]

# Two free seats next to each other, facing the same way. The nicest first.
func seat_pairs(p,mid:Vector2,reach:float)->Array:
	var free:Array=g.talk.places.free_seats(p,mid,reach)
	var out:=[]
	for i in free.size():
		var s:Array=free[i]
		if s[0].f.model.contains("lounger") or not s[2].way or not s[1] or not p.game.graph_for(p,s[0]).nodes.has("seated"):continue
		for j in range(i+1,free.size()):
			var q:Array=free[j]
			var gap:Vector2=q[2].at-s[2].at
			if gap.length()>.86 or gap.length()<.38 or not q[2].way or s[2].way.dot(q[2].way)<.95 or absf(gap.normalized().dot(s[2].way))>.3:continue
			if absf(s[0].node.position.y-q[0].node.position.y)>.08:continue
			var same:bool=is_same(s[0].node,q[0].node)
			# A whole sofa to themselves is nicer than two stools at a full table.
			var room:=1. if same else .3
			# And somebody has already opened the champagne.
			if same and p.game.graph_for(p,s[0]).has("together"):room+=2.
			var at:Vector2=(s[2].at+q[2].at)*.5
			# In front of it, or behind if it is the sort of thing that is all in front.
			var by:Vector2=at+s[2].way*.95
			if g.world.routes.nearest(by,.9)==g.world.routes.INVALID:by=g.world.routes.safe(at-s[2].way*1.1)
			out.append({"kind":"seat","at":by,"middle":at,"seats":[s,q],"same":same,"score":love.setting.peace(at)*6.+room*2.+randf()*3.-minf(4.,love.setting.onlookers(at,[p]))*.7-(1.5 if g.weather and g.behaviour.exposed(at) else 0.)})
	out.sort_custom(func(x,y):return x.score>y.score)
	return out

# Two loungers side by side, or one if that is all there is. Some would rather share anyway.
func lounge(p,mid:Vector2,kind:="")->Dictionary:
	var free:Array=g.active_objects.filter(func(o):return o.f.model.contains("lounger") and o.at.distance_to(mid)<45. and not g.sessions.any(func(s):return s.obj.node==o.node) and g.schedule.welcome(p,o) and p.mind.avoid.get(o.f.id,0.)<g.behaviour.elapsed)
	if free.is_empty():return {}
	free.sort_custom(func(x,y):return x.at.distance_squared_to(mid)<y.at.distance_squared_to(mid))
	var two:=[]
	var near:=2.7
	for i in mini(14,free.size()):
		for j in free.size():
			if i==j:continue
			var gap:float=free[i].at.distance_to(free[j].at)
			if gap<near:
				near=gap
				two=[free[i],free[j]]
	if two and kind!="share" and (kind=="loungers" or randf()<.72):return {"kind":"loungers","at":(two[0].at+two[1].at)*.5,"items":two}
	for o in free.slice(0,6):
		# Getting on from both sides needs room on both sides.
		var doc:Dictionary=g.graph_for(p,o)
		if doc.is_empty():continue
		var here:Vector3=Session.anchor(o,doc,doc.slots.keys()[0],doc.roles[0]).origin
		var there:Vector3=Session.anchor(o,Seats.other_side(doc),doc.slots.keys()[0],doc.roles[0]).origin
		if [here,there].all(func(v):return g.world.routes.nearest(Vector2(v.x,v.z),.3)!=g.world.routes.INVALID):return {"kind":"share","at":o.at,"items":[o]}
	return {"kind":"loungers","at":(two[0].at+two[1].at)*.5,"items":two} if two else {}

# The loveliest places to stand within a short walk, as [how lovely, where].
func viewpoints(p,mid:Vector2,most:int)->Array:
	var out:=[]
	# Half the time beside something pretty, so a small garden is not missed.
	var pretty:Array=love.setting.nice.filter(func(n):return n[0].distance_to(mid)<30.)
	for i in 60:
		var at:Vector2=mid+Vector2.RIGHT.rotated(randf()*TAU)*sqrt(randf())*30.
		if i%2 and pretty:at=pretty.pick_random()[0]+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(1.2,4.)
		if not roomy(p,at,.75):continue
		var v:float=love.setting.peace(at)-minf(3.,love.setting.onlookers(at,[p]))*.06
		if v>.18 and out.all(func(x):return x[1].distance_to(at)>4. or x[0]>v+.02):out.append([v,at])
	out.sort_custom(func(x,y):return x[0]>y[0])
	return out.slice(0,most)

func roomy(p,at:Vector2,r:float)->bool:
	if g.behaviour.levels(at).x>0 or g.behaviour.facilities.clearance(at)>=1:return false
	for q in [at,at+Vector2(r,0),at-Vector2(r,0),at+Vector2(0,r),at-Vector2(0,r)]:
		if not g.spacing.walkable(g.world.routes,q) or not g.available_ground(q):return false
	return absf(g.world.ground(at+Vector2(r,0)).y-g.world.ground(at-Vector2(r,0)).y)<.12 and g.spacing.vacant(g,at,[p],.5)

# Beside the music if there is any. Otherwise anywhere peaceful of an evening.
func dance_floor(p,mid:Vector2)->Vector2:
	var clock:=fposmod(g.minutes,1440.)
	var music:Array=g.active_objects.filter(func(o):return o.f.model in ["jukebox","dj_console"] and o.at.distance_to(mid)<40. and g.schedule.welcome(p,o))
	music.shuffle()
	for o in music.slice(0,3):
		for i in 14:
			var at:Vector2=o.at+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(1.9,4.5)
			if roomy(p,at,.9) and not g.world.routes.walled(at,o.at):return at
	if clock>1080. or clock<120.:
		var spots:=viewpoints(p,mid,1)
		if spots and spots[0][0]>.42 and roomy(p,spots[0][1],.9):return spots[0][1]
	return Vector2.INF

# Room for two towels in the sun, feet towards the water if there is any.
func patch(p,mid:Vector2)->Dictionary:
	var spots:=[]
	for lane in g.lanes:
		if lane.deck.distance_to(mid)<60.:spots.append(lane.deck)
	spots.shuffle()
	for i in 26:
		var at:Vector2=spots[i%spots.size()]+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(1.8,5.) if spots and i<18 else mid+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(2.,20.)
		if not roomy(p,at,.9) or not g.behaviour.exposed(at):continue
		var look:Vector2=love.setting.outlook(at)
		if not look:look=Vector2.RIGHT.rotated(randf()*TAU)
		for turn in [0.,.5,-.5,PI]:
			var way:=look.rotated(turn)
			var tr:=Transform3D(Basis(Vector3.UP,atan2(way.x,way.y)),g.world.ground(at))
			if clear(tr,[p]):return {"kind":"towels","at":at,"tr":tr}
	return {}

func clear(tr:Transform3D,but:Array)->bool:
	for x in [-.85,-.43,0.,.43,.85]:
		for z in [0.,.6,1.2,1.8,2.3]:
			var v:=tr*Vector3(x,0,z)
			var q:=Vector2(v.x,v.z)
			if not g.spacing.walkable(g.world.routes,q) or not g.available_ground(q) or g.world.terrain.zone(q)>0 or absf(g.world.ground(q).y-tr.origin.y)>.014 or not g.spacing.vacant(g,q,but,.2):return false
	return true

# Two of the same thing close together, both free: couches, baths, machines, mats.
func side_by_side(a,b,mid:Vector2,asked:=false)->Dictionary:
	var out:=[]
	for id in g.talk.spots:
		if id in g.talk.outings.SIT or id in ["bar","bar_meals","coffee","buffet","food","toilets"]:continue
		var free:Array=g.talk.places_for(id,[a,b]).filter(func(o):
			var d=g.graph_for(a,o)
			return d and d.roles.size()-d.get("optional_roles",[]).size()-(1 if d.has("service_request") else 0)==1 and not d.get("story",false) and o.at.distance_to(mid)<70.)
		if free.size()<2:continue
		var best:=[]
		var gap:=4.2
		for i in free.size():
			for j in range(i+1,free.size()):
				var d:float=free[i].at.distance_to(free[j].at)
				if d<gap and free[i].f.model==free[j].f.model and not g.world.routes.walled(free[i].at,free[j].at):
					gap=d
					best=[free[i],free[j]]
		if best.is_empty() or not staff_for(best,[a,b]):continue
		var like:float=minf(g.talk.appetite(a,id),g.talk.appetite(b,id))
		if like>-.6 or asked:out.append([like+randf()*2.,{"kind":"side","at":(best[0].at+best[1].at)*.5,"items":best,"id":id}])
	if out.is_empty():return {}
	out.sort_custom(func(x,y):return x[0]>y[0])
	return out[0][1]

# A massage each at the same time takes two pairs of hands.
func staff_for(items:Array,but:Array)->bool:
	var ask:Dictionary=g.graph_for(but[0],items[0]).get("service_request",{})
	if ask.is_empty() or not g.orders.appointments.configured(ask):return true
	return g.local_cast().filter(func(p):return p not in but and items.any(func(o):return not g.orders.appointments.choices(p,o,ask).is_empty())).size()>=items.size()

# --- Every moment -----------------------------------------------------------

func tick(dt:float):
	for o in all:
		if o.has("face"):
			for p in o.face:turn(p,o.face[p],dt)
	wait-=dt
	if wait>0.:return
	wait=.3
	for c in cheers.duplicate():run_cheer(c)
	for o in all.duplicate():run(o)

func turn(p,yaw:float,dt:float):
	if is_instance_valid(p) and not p.job and not p.moving():p.rotation.y=lerp_angle(p.rotation.y,yaw,minf(1.,dt*6.))

static func yaw_of(way:Vector2)->float:return atan2(way.x,way.y)

# Anything that comes before love. There is not much.
func trouble(o:Dictionary)->String:
	for p in o.people:
		if not is_instance_valid(p) or p.is_queued_for_deletion() or not p.visible or p.asleep or p.floor_id!=g.map_id or not is_same(love.of(p),o):return "gone"
	for p in o.people:
		if p==g.player or p.orders!="Explore" or p.mind.has("bedtime") or p.mind.has("shift") or g.events.has(p) or g.trips.has(p):return "called away"
		if g.rest.drowsy(p.mind,true) and p.mind.energy<.12:return "tired"
		if o.stage=="break":continue
		for need in p.mind.needs:
			var age:float=g.behaviour.elapsed-p.mind.needs[need]
			# Nobody gets up in the middle of dinner unless they have to.
			if need=="toilet":
				if age>(75. if o.kind=="meal" and o.stage not in ["meet","greet"] else 14.):return need
			elif o.kind!="meal" and age>12.:return need
	if g.minutes-o.since>(260. if o.kind=="meal" else 170.):return "late"
	return ""

func run(o:Dictionary):
	var why:=trouble(o)
	if why=="toilet" and pop_off(o):return
	if why=="gone" or why and o.stage!="leave":return end(o,why)
	var a=o.people[0]
	var b=o.people[1]
	talk(o)
	match o.stage:
		"meet":
			if a.job or b.job or a.order or b.order or a.action or b.action or a.swim.phase or b.swim.phase:
				if g.minutes-o.mark>14.:end(o,"busy")
				return
			var gap:float=a.here.distance_to(b.here)
			if gap<1.9:
				a.halt()
				b.halt()
				if not o.has("greeted"):
					# Pleased to see each other, if it has been a while.
					o.greeted=true
					var m:Dictionary=love.memory(o.pair)
					if o.pair.sweet and g.minutes-m.get("seen",-INF)>150. and love.allowed(PECK,a,b) and randf()<.6:
						o.cue=["love hello"]
						if stand(o,"squeeze"):
							o.stage="greet"
							return
				set_off(o)
			else:
				# Towards each other, not one after the other.
				if not a.moving() and not a.go(b.here,1.3) or g.minutes-o.mark>40.:return end(o,"lost")
				if not b.moving() and gap>4.:b.go(a.here,1.3)
		"greet":
			if not busy(o):set_off(o)
		"go":
			var lead_=o.who
			if lead_.moving():
				# The other one may have been held up.
				if a.here.distance_to(b.here)>3.2 and not love.hands.linked(a,b) and not other(o,lead_).moving():other(o,lead_).go(lead_.here,1.2)
				return
			if other(o,lead_).moving():return
			if lead_.here.distance_to(o.at)>2.4:
				o.tries+=1
				if o.tries>3 or not lead_.go(o.at,1.4):return end(o,"lost")
				love.hands.take(lead_,other(o,lead_),false,close(o))
				return
			if o.kind=="stroll" and o.plan.legs:
				o.at=o.plan.legs.pop_front()
				o.tries=0
				if g.behaviour.elapsed>o.next:o.next=g.behaviour.elapsed+2.
				return
			arrive(o)
		"wait":
			# Getting into place.
			if settled(o):
				o.stage="be"
				o.next=g.behaviour.elapsed+randf_range(1.,3.)
				o.mark=g.minutes
				if o.kind in ["seat","share"]:dress(o)
			elif not busy(o) or g.minutes-o.mark>45.:end(o,"no room")
		"be":be(o)
		"fetch":supper.fetching(o)
		"give":supper.giving(o)
		"eat":supper.eating(o)
		"stand":supper.standing(o)
		"break":wait_for(o)
		"side":
			if o.people.all(func(p):return not p.job and not p.order and not p.moving()):
				if not o.has("quiet"):o.quiet=g.behaviour.elapsed+1.
				if g.behaviour.elapsed>o.quiet:
					o.cue=["love side"]
					o.beats=9
					o.erase("quiet")
					o.stage="after"
			else:o.erase("quiet")
		"after":
			if a.here.distance_to(b.here)>1.9 and not a.moving():
				if o.has("caught") or not a.go(b.here,1.2):return end(o,"done")
				o.caught=true
			elif not a.moving():
				if not o.has("thanked"):
					o.thanked=true
					if o.pair.sweet and love.allowed(PECK,a,b) and stand(o,"squeeze"):return
				if not busy(o):end(o,"done")
		"leave":
			if not busy(o) or g.minutes-o.mark>20.:end(o,"done")

func other(o:Dictionary,p):return o.people[1] if p==o.people[0] else o.people[0]
func busy(o:Dictionary)->bool:return o.people.any(func(p):return is_instance_valid(p) and (p.job or p.moving()))

func set_off(o:Dictionary):
	o.stage="go"
	o.tries=0
	var a=o.who
	if a.here.distance_to(o.at)>1.4 and not a.go(o.at,1.4):return end(o,"lost")
	if a.moving():love.hands.take(a,other(o,a),false,close(o))
	if o.pair.sweet:o.cue.append("love walk")

# Not everybody is ready to hold hands on a first walk.
static func close(o:Dictionary)->bool:return o.pair.sweet or o.pair.la.get("heart",0.)>52.

# --- Back in a minute -------------------------------------------------------

# One goes, the other stays put, and then they carry on. Not worth it for the last few seconds.
func pop_off(o:Dictionary)->bool:
	if o.stage in ["leave","side","after","break","fetch","give"] or o.get("popped",0)>=3:return false
	for p in o.people:
		if not p.mind.needs.has("toilet") or g.behaviour.elapsed-p.mind.needs.toilet<14.:continue
		o.popped=o.get("popped",0)+1
		o.gone=p
		o.stage="break"
		o.mark=g.minutes
		o.clock=g.behaviour.elapsed
		o.queue=[]
		love.hands.part(p)
		for q in o.people:
			q.halt()
			if q.job and not q.job.leaving:q.job.cancel()
		p.cooldown=.2
		o.cue.append(["love back",p])
		return true
	return false

func wait_for(o:Dictionary):
	var p=o.gone
	var q=other(o,p)
	var out:bool=p.mind.needs.has("toilet") or not p.mind.visit.is_empty()
	# No dithering.
	if p.mind.visit.is_empty():p.cooldown=minf(p.cooldown,.3)
	if out and g.behaviour.elapsed-o.clock<140.:
		if p.moving() and p.here.distance_to(q.here)<9.:o.face={q:yaw_of(p.here-q.here)}
		return
	if out:return end(o,"toilet")
	if p.job or q.job:return
	# Time spent in a queue does not count.
	o.since+=g.minutes-o.mark
	o.mark=g.minutes
	o.most+=2
	o.sessions=[]
	o.erase("face")
	o.stage="meet"

# --- Getting into place -----------------------------------------------------

func arrive(o:Dictionary):
	var a=o.people[0]
	var b=o.people[1]
	o.mark=g.minutes
	match o.kind:
		"seat":
			love.hands.part(a)
			# The taller one usually has the arm to spare, and sits so as to use it.
			var s:Array=o.plan.seats
			var way:Vector2=s[0][2].way
			var left:=Vector2(way.y,-way.x)
			var order:Array=s if (s[1][2].at-s[0][2].at).dot(left)>0. else [s[1],s[0]]
			var tall:=[a,b] if height(a)>=height(b) or randf()<.2 else [b,a]
			o.cast={"guest":tall[0],"partner":tall[1]}
			for i in 2:
				if not g.interact(tall[i],order[i][0],order[i][1],true):return retry(o)
				hold(tall[i].job,["sit"])
			o.sessions=[tall[0].job,tall[1].job]
			o.stage="wait"
		"loungers":
			love.hands.part(a)
			var near:=[a,b] if a.here.distance_to(o.plan.items[0].at)+b.here.distance_to(o.plan.items[1].at)<b.here.distance_to(o.plan.items[0].at)+a.here.distance_to(o.plan.items[1].at) else [b,a]
			for i in 2:
				if not g.interact(near[i],o.plan.items[i],"",true):return retry(o)
				hold(near[i].job,["sit","recline"])
			o.sessions=[near[0].job,near[1].job]
			o.stage="wait"
		"share":
			love.hands.part(a)
			var item:Dictionary=o.plan.items[0]
			var tall:=[a,b] if height(a)>=height(b) else [b,a]
			# The arm belongs to whoever gets on from the far side, with the other on their left.
			if not g.interact(tall[1],item,"",true):return retry(o)
			hold(tall[1].job,["sit","recline"])
			var doc:Dictionary=Seats.other_side(g.graph_for(tall[0],item))
			var s=Session.new()
			s.automatic=true
			g.add_child(s)
			if not s.setup(g,item,doc,doc.slots.keys()[0],[tall[0]],[]):return retry(o)
			g.sessions.append(s)
			hold(s,["sit","recline"])
			o.cast={"guest":tall[0],"partner":tall[1]}
			o.sessions=[s,tall[1].job]
			o.stage="wait"
		"side":
			love.hands.part(a)
			for i in 2:
				if not g.interact(o.people[i],o.plan.items[i],"",true) and not o.people[i].order:return retry(o)
			o.stage="side"
		"towels":
			love.hands.part(a)
			if not stand(o,"lay_towels","activity_towels",o.plan.tr):return retry(o)
			for p in o.people:g.behaviour.change_for_pool(p)
			o.stage="wait"
		"meal":supper.arrive(o)
		"dance":
			if not stand(o,"take_hands"):return retry(o)
			o.queue=["draw_close","slow_dance","part","twirl","draw_close","slow_dance","kiss","foreheads","slow_dance","part","let_go"]
			o.cue.append("love dance")
			o.stage="wait"
		_:
			var look:Vector2=love.setting.outlook(a.here)
			if not look:look=Vector2(sin(a.rotation.y),cos(a.rotation.y))
			o.look=look
			if not stand(o,"stand_beside","activity_romance",facing(a,look)):return retry(o)
			o.stage="wait"

static func height(p)->float:return p.body.spec.scale
static func hold(s,steps:Array):
	s.scripted=true
	s.steady=true
	s.sequence=steps

# Somebody got there first. Have a look round for somewhere else.
func retry(o:Dictionary):
	for p in o.people:
		if p.job:p.job.finish()
		if p.order:g.orders.cancel(p.order)
	o.again=o.get("again",0)+1
	var next:=choose(o.pair,"" if o.again<3 else "view")
	if o.again>3 or next.is_empty():return end(o,"no room")
	o.kind=next.kind
	o.plan=next
	o.at=next.at
	o.queue=[]
	o.sessions=[]
	set_off(o)

# Their right-hand side is where the other one stands, so they face along from there.
func facing(a,look:Vector2)->Transform3D:
	return Transform3D(Basis(Vector3.UP,atan2(-look.y,look.x)),g.world.ground(a.here))

# The two of them on their feet, or on their towels, as one session.
# A squeeze is over in a moment. Anything else stays until told otherwise.
# cast says who takes which part, and looks what each of them is holding.
func stand(o:Dictionary,first:String,id:="activity_romance",tr=null,cast:=[],looks:={})->bool:
	var a=cast[0] if cast else o.people[0]
	var b=cast[1] if cast else o.people[1]
	love.hands.part(a)
	a.halt()
	b.halt()
	var doc:Dictionary=g.clip(a.styles,"object",id)
	if doc.is_empty() or not doc.actions.has(first):return false
	if looks:
		doc=doc.duplicate(true)
		for role in looks:
			var props:Array=doc.actions[first].props.get(role,[])
			for i in mini(props.size(),looks[role].size()):props[i].variant=looks[role][i]
	if tr==null:
		var way:Vector2=(b.here-a.here).normalized() if a.here.distance_to(b.here)>.1 else Vector2(sin(a.rotation.y),cos(a.rotation.y))
		tr=Transform3D(Basis(Vector3.UP,yaw_of(way)),g.world.ground(a.here))
	# Somewhere for the second one to stand.
	if id in ["activity_romance","activity_sharing"]:
		var ok:=false
		for angle in [0.,.6,-.6,1.2,-1.2,PI]:
			var turned:Transform3D=tr.rotated_local(Vector3.UP,angle)
			var v:Vector3=turned*Vector3(0,0,.94)
			var q:=Vector2(v.x,v.z)
			if g.spacing.walkable(g.world.routes,q) and g.available_ground(q) and absf(g.world.ground(q).y-tr.origin.y)<.12 and g.spacing.vacant(g,q,[a,b],.2):
				tr=turned
				ok=true
				break
		if not ok:return false
	elif not clear(tr,[a,b]):return false
	var s=Session.new()
	g.add_child(s)
	s.transform=tr
	s.automatic=true
	s.scripted=true
	s.steady=first not in ["squeeze","comfort"] and not first.begins_with("pass_") and not first.begins_with("have_")
	s.gentle=s.steady
	s.requested=first
	var item:={"node":s,"at":Vector2(tr.origin.x,tr.origin.z),"f":{"variant":"Default","state":"Default","name":Graph.TOGETHER[id]}}
	if not s.setup(g,item,doc,"here",[a,b],[]):return false
	g.sessions.append(s)
	o.sessions=[s]
	return true

func settled(o:Dictionary)->bool:
	if o.sessions.is_empty():return false
	for s in o.sessions:
		if not is_instance_valid(s) or s not in g.sessions:return false
		if s.phase!="nodes" or s.key==s.doc.start or s.sequence:return false
	return true

func dress(o:Dictionary):
	if cuddle.is_empty():cuddle=g.clip([],"object","activity_cuddle")
	if cuddle.is_empty():return
	var g_=o.sessions[0]
	var p_=o.sessions[1]
	var x:Vector3=Seats.hips(g_.leader)
	var y:Vector3=Seats.hips(p_.leader)
	if o.kind=="seat":
		var gap:Vector3=y-x
		gap.y=0.
		var over:Vector3=gap*.5*(1.-Seats.CLOSE/maxf(.01,gap.length()))
		Seats.dress(g_,cuddle,"guest","seated",over)
		Seats.dress(p_,cuddle,"partner","seated",-over)
	else:
		# Both are in the middle of one lounger. Budge up.
		var left:Vector3=g_.obj.node.global_basis.x*.185
		Seats.dress(g_,cuddle,"guest","reclining",-left)
		Seats.dress(p_,cuddle,"partner","reclining",left)
		o.queue=["t_hold_hands","t_snuggle"]

# --- One thing at a time ----------------------------------------------------

func be(o:Dictionary):
	for s in o.sessions:
		if not is_instance_valid(s) or s not in g.sessions or s.leaving:return leave(o)
	mind_the_company(o)
	if o.sessions.any(func(s):return s.phase!="nodes") or g.behaviour.elapsed<o.next:return
	if o.sessions.size()>1 and o.sessions[0].key!=o.sessions[1].key and o.kind!="loungers":return leave(o)
	var key:=next_step(o)
	o.beats+=1
	match key:
		"":leave(o)
		"-":pass
		_:do(o,key)

# Is this the place for it? Nobody minds a couple holding each other to dance.
func fits(o:Dictionary,key:String)->bool:
	var level:int=NEEDS.get(key,HOLD)
	if o.kind=="dance" and level==CLOSE:level=PECK
	return love.allowed(level,o.people[0],o.people[1])

func do(o:Dictionary,key:String)->bool:
	var a=o.people[0]
	var b=o.people[1]
	if not fits(o,key):
		if NEEDS[key]==KISS and not o.said.has("shy") and love.setting.peace((a.here+b.here)*.5)>.4:
			o.said.shy=true
			o.cue.append("love shy")
		o.next=g.behaviour.elapsed+1.
		return false
	var s=o.sessions[0]
	if not s.doc.actions.has(key) or s.doc.actions[key].from!=s.key:return false
	var beat:Dictionary=Graph.beat(s.doc,"actions",key,s.variant)
	var span:Array=beat.get("repeat_seconds",[])
	var long:float=randf_range(span[0],span[1])*lerpf(.75,1.25,love.heart(o.pair)/100.) if span else 0.
	for x in o.sessions:
		if not x.doc.actions.has(key):return false
	for x in o.sessions:
		x.choose(key,long)
		x.repeat_left=long
	happened(o,key)
	return true

# What it meant to them, and what they say.
func happened(o:Dictionary,key:String):
	var a=o.people[0]
	var b=o.people[1]
	var bare:=key.trim_prefix("t_")
	match bare:
		"kiss","beside_kiss":
			love.count.kisses+=1
			o.cue.append("love kiss" if randf()<.7 or o.said.has("you") else "love you")
			for p in o.people:g.behaviour.log_event(p,"Kissed "+name_of(other(o,p)))
			warm(o,3.)
		"peck","hand_kiss","squeeze","crown_kiss":
			love.count.pecks+=1
			warm(o,1.5)
		"snuggle":o.cue.append("love close")
		"nestle","foreheads":
			if randf()<.5:o.cue.append("love close")
			warm(o,1.)
		"slow_dance":
			if not o.said.has("dance"):
				o.said.dance=true
				o.cue.append("love dance")
			warm(o,1.5)
		"lotion","lotion_other","back_rub","back_rub_other":
			# Whoever is doing the rubbing does the asking.
			o.cue.append(["love lotion",a if not bare.ends_with("_other") else b])
			warm(o,1.5)
		"share_snack","share_drink":
			o.cue.append("love share")
			treat(o,"snack" if bare=="share_snack" else "drink_can")
			warm(o,1.5)
		"chink","feed":
			o.cue.append("love share")
			warm(o,1.5)
			for p in o.people:
				var need:="thirst" if bare=="chink" else "hunger"
				if p.mind.needs.has(need):p.mind.needs[need]=minf(g.behaviour.elapsed,p.mind.needs[need]+20.)
		"point_out","stand_beside","take_in":
			if o.pair.sweet:o.cue.append("love view")

func warm(o:Dictionary,by:float):
	o.heat+=by
	for p in o.people:
		if p.mind.has("mood"):g.feelings.shift(p.mind,by*.5)

# A couple of things packed for the day. Anything really in somebody's bag goes first.
func treats(o:Dictionary)->String:
	for p in o.people:
		var stock:Dictionary=p.stock()
		if stock.has("snack"):return "share_snack"
		if stock.has("drink_can"):return "share_drink"
	var m:Dictionary=love.memory(o.pair)
	if m.get("packed_on",-1)!=floori(g.minutes/1440.):
		m.packed_on=floori(g.minutes/1440.)
		m.packed=randi_range(1,2)
	if m.packed<=0:return ""
	return "share_drink" if g.behaviour.sunshine() and randf()<.6 else "share_snack"

func treat(o:Dictionary,asset:String):
	var from:=false
	for p in o.people:
		if not from and p.stock().has(asset):from=p.take(asset)
	if not from:love.memory(o.pair).packed=love.memory(o.pair).get("packed",1)-1
	for p in o.people:
		var key:="hunger" if asset=="snack" else "thirst"
		if p.mind.needs.has(key):p.mind.needs[key]=minf(g.behaviour.elapsed,p.mind.needs[key]+30.)
	g.mess.consume(o.people[0],"Wrapper" if asset=="snack" else "Can")

# Somebody has come round the corner. Shy people let go. Others do not even look up.
func mind_the_company(o:Dictionary):
	for s in o.sessions:
		if s.phase!="actions" or s.repeat_left<=0. or s.beat.get("meet","")!="lips":continue
		if love.allowed(KISS,o.people[0],o.people[1],1.2):return
		love.count.shy+=1
		for x in o.sessions:x.repeat_left=0.
		if not o.said.has("shy"):
			o.said.shy=true
			o.cue=["love shy"]
		return

func next_step(o:Dictionary)->String:
	while o.queue:
		var key:String=o.queue.pop_front()
		if o.sessions[0].doc.actions.has(key) and o.sessions[0].doc.actions[key].from==o.sessions[0].key:
			if fits(o,key):return key
	if o.get("tell",false):return confess(o)
	if o.beats>=o.most or g.minutes-o.mark>75.:return ""
	var key:String=o.sessions[0].key
	match o.kind:
		"seat","share":return seat_step(o,key)
		"loungers":return lounger_step(o)
		"towels":return towel_step(o,key)
		"dance":return ""
	return view_step(o,key)

func rest(o:Dictionary,low:float,high:float)->String:
	o.next=g.behaviour.elapsed+randf_range(low,high)
	return "-"

func pick(o:Dictionary,table:Dictionary)->String:
	for key in table.keys():
		if key==o.get("last",""):table[key]*=.25
		if not fits(o,key):table.erase(key)
	var key:String=Maker.weighted(table) if table else "-"
	o.last=key
	return key

func seat_step(o:Dictionary,key:String)->String:
	if not o.sessions[0].doc.actions.has("t_hold_hands"):return rest(o,6.,14.)
	if not o.pair.sweet:
		# Getting to know each other. A hand, perhaps, if it is going well.
		if key!="t_hands" and o.beats>1 and o.pair.la.get("heart",0.)>50. and randf()<.45:return "t_hold_hands"
		return rest(o,5.,12.)
	match key:
		"t_hands":
			var k:=pick(o,{"t_feed":3. if o.sessions[0].doc.actions.has("t_feed") else .0,"t_snuggle":5.+o.heat,"t_peck":2.,"t_hand_kiss":1.,"t_let_go":.6 if treats(o) and not o.said.has("shared") else .01,"-":2.})
			return rest(o,5.,12.) if k=="-" else k
		"t_cuddle":
			var k:=pick(o,{"t_nestle":3.,"t_crown_kiss":1.4,"t_kiss":1.5+o.heat*.5,"-":1.2})
			if k=="-":
				# Company, perhaps. Sit up a bit.
				if not love.allowed(CLOSE,o.people[0],o.people[1],1.3):return "t_ease_off"
				return rest(o,4.,10.)
			return k
	# Here is to them, before anything else.
	if o.sessions[0].doc.actions.has("t_chink") and (not o.said.has("chink") or randf()<.3):
		o.said.chink=true
		return "t_chink"
	if not o.said.has("shared") and o.beats>1 and randf()<.6 and o.kind=="seat":
		var t:=treats(o)
		if t:
			o.said.shared=true
			return "t_"+t
	return "t_hold_hands" if randf()<.8 else rest(o,3.,8.)

func view_step(o:Dictionary,key:String)->String:
	match key:
		"beside":
			if not o.pair.sweet:return rest(o,6.,12.)
			if o.beats>1 and not o.said.has("you") and randf()<.45:
				o.said.you=true
				o.cue.append("love you")
				return rest(o,5.,7.)
			var k:=pick(o,{"beside_kiss":2.+o.heat*.8,"point_out":1.5,"-":2.5,"step_away":1.2 if o.beats>3 and o.heat>2. else .001})
			if k=="step_away":o.queue=["take_hands","peck","draw_close","kiss","foreheads","kiss","part","let_go"]
			return rest(o,6.,13.) if k=="-" else k
		"holding":return "let_go"
		"embrace":return "part"
	return ""

func towel_step(o:Dictionary,key:String)->String:
	if not o.said.has("lotion") and key=="resting" and o.beats<3:
		o.said.lotion=true
		var one:="" if randf()<.5 else "_other"
		var two:="_other" if one=="" else ""
		o.queue=["sit_up","take_in","roll_over"+one,"lotion"+one,"back_rub"+one,"roll_back"+one]
		if randf()<.65:o.queue+=["kiss","roll_over"+two,"lotion"+two,"back_rub"+two,"roll_back"+two]
		var t:=treats(o)
		if t:o.queue.append(t)
		o.queue+=["kiss","take_in","lie_back"]
		o.most=maxi(o.most,o.beats+o.queue.size()+4)
		return rest(o,3.,8.)
	match key:
		"resting":
			if not o.said.has("nap"):
				o.said.nap=true
				if love.hands.of(o.people[0]).is_empty():love.hands.take(o.people[0],o.people[1],true)
				o.cue.append("love towel")
				return rest(o,16.,38.)
			return ""
		"sitting":
			var k:=pick(o,{"take_in":2.,"kiss":2.+o.heat*.4,"lie_back":1.5})
			return "lie_back" if k=="-" else k
	return ""

func lounger_step(o:Dictionary)->String:
	if not o.said.has("hands"):
		o.said.hands=true
		if o.plan.items[0].at.distance_to(o.plan.items[1].at)<1.55:love.hands.take(o.people[0],o.people[1],true)
		o.cue.append("love towel")
	return rest(o,9.,18.)

func leave(o:Dictionary):
	o.stage="leave"
	o.mark=g.minutes
	o.done=true
	for s in o.sessions:
		if is_instance_valid(s) and s in g.sessions and not s.leaving:s.cancel()

# --- Saying so --------------------------------------------------------------

func confess(o:Dictionary)->String:
	if o.beats<2:return rest(o,4.,8.)
	if o.chat==null or o.chat not in g.talk.chats:
		o.erase("tell")
		return rest(o,2.,3.)
	if not o.has("told"):
		var yes:bool=love.answer(o.pair,o.who)
		o.told=yes
		o.cue=[]
		o.chat.line_up.clear()
		var beat:Dictionary=g.talk.book.pick("love tell",o.chat.tags_for(o.who,other(o,o.who)),[])
		if beat:o.chat.perform(beat,o.who,other(o,o.who),{"face":5 if yes else 1,"real":5. if yes else 1.8,"dice":0})
		return rest(o,2.,2.5)
	if o.chat.line_up:return rest(o,1.,1.5)
	o.erase("tell")
	if o.told:
		love.say_yes(o.pair)
		o.cue=["love told"]
		o.beats=0
		o.heat=3.
		o.queue=["step_away","take_hands","draw_close","kiss","foreheads","kiss","part","let_go"] if o.kind!="seat" else ["t_hold_hands","t_snuggle","t_kiss","t_nestle"]
		return rest(o,2.,3.)
	love.say_no(o.pair,o.who)
	return ""

# --- Talking ----------------------------------------------------------------

func talk(o:Dictionary):
	if not g.talk.settings.values.on:return
	var c=o.chat
	if c!=null and c not in g.talk.chats:
		c=null
		o.chat=null
	var a=o.people[0]
	var b=o.people[1]
	if c!=null or a.chat or b.chat or a.here.distance_to(b.here)>4.5 or o.stage in ["leave","side"] or a.order or b.order:return
	c=Chat.new()
	c.setup(g.talk,[o.who,other(o,o.who)],{a:"outing",b:"outing"})
	c.outing=o
	c.strangers=false
	c.stage="outing"
	c.settled=true
	g.talk.chats.append(c)
	o.chat=c

# Called when there is a gap in what they are saying.
func say(c):
	var o:Dictionary=c.outing
	var a=o.who if randf()<.6 or o.stage=="meet" else other(o,o.who)
	if a not in c.people or c.people.size()<2:return
	var b=c.others(a)[0]
	var here:Dictionary=c.tags_for(a,b)
	var kind:=""
	if o.cue:
		var next=o.cue.pop_front()
		kind=next if next is String else next[0]
		if next is Array and next[1] in c.people:
			a=next[1]
			b=c.others(a)[0]
			here=c.tags_for(a,b)
	elif not o.pair.sweet:kind="getting closer"
	else:
		match o.stage:
			"meet","greet":kind=""
			"go":kind="love walk"
			"be":kind={"seat":"love seat","share":"love towel","loungers":"love towel","towels":"love towel","dance":"love dance"}.get(o.kind,"love view")
			"after":kind="love side"
			"eat","stand":kind="love supper"
			"fetch","give","break":kind=""
	if kind=="love you":o.said.you=true
	if kind and g.talk.book.has(kind,here):c.play(kind,a,b)
	# Long, comfortable gaps.
	c.line_up.append({"rest":randf_range(2.,4.) if o.cue else randf_range(8.,20.)*(1.4-g.talk.gab(c.recs[a])*.6)})

# --- The end of it ----------------------------------------------------------

func end(o:Dictionary,why:String):
	if o.is_empty() or o not in all:return
	all.erase(o)
	o.ended=why
	love.count.why[why]=love.count.why.get(why,0)+1
	var w:Dictionary=o.pair
	var long:float=g.minutes-o.since
	var good:bool=o.get("done",false) or why=="done"
	for p in o.people:
		if not is_instance_valid(p):continue
		love.hands.part(p)
		if p.mind and is_same(p.mind.get("together"),o):
			p.mind.erase("together")
			p.cooldown=randf_range(.6,2.)
	if o.kind=="meal":supper.drop(o)
	for s in o.sessions:
		if is_instance_valid(s) and s in g.sessions and not s.leaving:s.cancel()
	var c=o.chat
	if c and c in g.talk.chats:
		c.outing=null
		c.closing=""
		c.over=true
	var m:Dictionary=love.memory(w)
	m.seen=g.minutes
	m.lately=([o.kind]+m.get("lately",[])).slice(0,3)
	m.rest=g.minutes+(randf_range(10.,38.) if good else randf_range(5.,16.))/maxf(.15,love.amount()*(.45+love.heart(w)/110.))
	# A bite to eat is not the end of the afternoon.
	if o.kind=="meal":m.rest=g.minutes+randf_range(2.,10.)
	if not good:return
	love.count.finished+=1
	for l in [w.la,w.lb]:l.dates=l.get("dates",0)+1
	love.closer(w,7.+o.heat*.6)
	if long<6.:return
	for p in o.people:
		if not is_instance_valid(p):continue
		var q=other(o,p)
		if not is_instance_valid(q):continue
		var where:String=g.behaviour.place(p.here)
		if o.kind=="meal":g.feelings.moment(p,"positive",("ate with " if o.plan.need=="hunger" else "a drink with ")+name_of(q),"",{"topic":"love","who":name_of(q),"id":g.register.of(q).get("id","")})
		elif w.sweet:g.feelings.moment(p,"positive","time alone with "+name_of(q),"",{"topic":"love","who":name_of(q),"id":g.register.of(q).get("id","")})
		else:g.feelings.moment(p,"positive","getting to know "+name_of(q),"",{"topic":"people","who":name_of(q)})
		if w.sweet and o.kind!="meal" and randf()<.3:g.talk.jot(g.register.of(p),"met","write love day",{"B":name_of(q),"place":where},{})

# --- Well done, my love -----------------------------------------------------

# A kiss and a squeeze as soon as they have put the mallet down.
func cheer(p,q,won:bool):
	if love.has(p) or love.has(q) or cheers.any(func(c):return c.p==p or c.q==p):return
	cheers.append({"p":p,"q":q,"won":won,"until":g.behaviour.elapsed+14.})

func run_cheer(c:Dictionary):
	var p=c.p
	var q=c.q
	if not is_instance_valid(p) or not is_instance_valid(q) or g.behaviour.elapsed>c.until or p.floor_id!=g.map_id or q.floor_id!=g.map_id:
		cheers.erase(c)
		return
	if c.has("session"):
		if not is_instance_valid(c.session) or c.session not in g.sessions:cheers.erase(c)
		return
	if q.job and q.job.automatic and q.job.phase=="nodes" and not q.job.leaving and not q.job.scripted:q.job.cancel()
	if p.job or q.job or p.order or q.order or p.action or q.action or p.swim.phase or q.swim.phase or p.orders!="Explore" or q.orders!="Explore":return
	if p.chat and not p.chat.outing or q.chat and not q.chat.outing:return
	if p.here.distance_to(q.here)>1.6:
		if not q.moving() and not q.go(p.here,1.2):cheers.erase(c)
		return
	if not love.allowed(PECK,p,q):
		cheers.erase(c)
		return
	var o:={"people":[q,p],"sessions":[]}
	if not stand(o,"squeeze" if c.won else "comfort"):
		cheers.erase(c)
		return
	c.session=o.sessions[0]
	c.until=g.behaviour.elapsed+30.
	love.count.cheered+=1
	love.count.pecks+=1
	var who:String=name_of(q)
	g.feelings.moment(p,"positive",who+" was proud of them" if c.won else who+" cheered them up","",{"topic":"love","who":who,"id":g.register.of(q).get("id","")})
	shout(p,q,"love win" if c.won else "love lose")

# Said out loud there and then, in whatever conversation is going or a quick new one.
func shout(p,q,kind:String):
	if not g.talk.settings.values.on:return
	var c=q.chat if q.chat and p.chat==q.chat else null
	if c==null:
		if p.chat or q.chat:return
		c=Chat.new()
		c.setup(g.talk,[q,p],{q:"outing",p:"outing"})
		c.outing={"love":true,"brief":true,"people":[q,p]}
		c.strangers=false
		c.stage="outing"
		c.settled=true
		g.talk.chats.append(c)
	c.line_up.clear()
	c.play(kind,q,p)
	c.wait=minf(c.wait,.4)

# --- Lips -------------------------------------------------------------------

# Two sessions on one sofa have to be brought together from outside.
func finish():
	for o in all:
		if o.sessions.size()<2 or o.stage!="be" or not is_instance_valid(o.sessions[0]) or not is_instance_valid(o.sessions[1]):continue
		var s=o.sessions[0]
		var t=o.sessions[1]
		if s.phase!="actions" or s.key!=t.key or not s.beat.has("kiss") or s.fresh==0 or t.fresh==0:continue
		Touch.meet(s.leader,t.leader,s.beat.get("meet","lips"),Touch.amount(s.beat.kiss,s.frame))
		s.fresh=0
		t.fresh=0
