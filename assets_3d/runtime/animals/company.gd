extends RefCounted
## What animals do about one another and about people they like: following somebody round, a romp,
## seeing off the birds, begging, a ball to fetch, a bowl, a toy, and showing off a tail.
## Each of these is a habit, and any species file can have any of them it has the clips for.
const MINE=["follow","romp","zoom","chase","beg","show","bowl","toy","roll"]
const THROWS=["Go on, then!","Fetch!","Where's it gone?","Off you go!"]
const GOOD=["Good dog!","Who's clever?","Give. Give. Thank you.","Oh, that's wet."]
var h                    # animals.gd
var g
var balls:=[]            # {"who","by","node","asset","goes","until"}
var count:={"followed":0,"romps":0,"chased":0,"shows":0,"begged":0,"fetched":0,"bowls":0,"toys":0,"feathers":0,"told":0}

func setup(herd):
	h=herd
	g=h.g

func clear():
	for b in balls:if is_instance_valid(b.node):b.node.queue_free()
	balls.clear()

# How likely it is just now, as a multiple of usual. Nothing if there is nobody to do it with.
func odds(id:String,a)->float:
	match id:
		"follow":return 1. if friend(a) else 0.
		"romp":return 1. if kin(a,12.) else 0.
		"chase":return 1. if bird(a) else 0.
		"beg":return 3. if eater(a) else 0.
		"show":return .5+float(not h.about(a.global_position,12.).is_empty())+2.*float(fancied(a)!=null) if not a.aloft() else 0.
		"bowl":return .2+a.hunger*2. if bowl(a) else 0.
		"toy":return 1. if a.holding().is_empty() and toy(a) else 0.
	return 1.

func do(id:String,a):
	match id:
		"follow":
			count.followed+=1
			var p=friend(a)
			if p:heel(a,p,g.behaviour.elapsed+randf_range(25.,80.))
		"romp":romp(a,kin(a,12.))
		"zoom":zoom(a,a.here,randi_range(4,7))
		"chase":chase(a,bird(a))
		"beg":beg(a,eater(a))
		"show":show(a)
		"bowl":dine(a,bowl(a))
		"toy":play_with(a,toy(a))
		"roll":
			a.act("roll_over")
			a.rest("flop",randf_range(3.,8.))

# --- Whoever is about ---------------------------------------------------------

# Whoever it thinks most of. Anybody will do, if nobody has been nice to it yet.
func friend(a):
	var best=null
	var most:=.1
	for p in h.about(a.global_position,18.):
		if p.asleep or p==a.scared_of and a.alarm>0. or not h.allowed(a,p.here) or p.swim.phase:continue
		var v:float=h.trust(a,p)*2.+.6-p.here.distance_to(a.here)*.035+float(p.moving())*.2+(hash([a.id,p.get_instance_id()])%100)*.004
		# One at somebody's heels is company. Five is a procession, which is also all right.
		v-=.12*h.list.filter(func(b):return b!=a and b.has_meta("heel") and b.get_meta("heel")==p).size()
		if v>most:
			most=v
			best=p
	return best

func loose(b)->bool:return is_instance_valid(b) and not b.going and not b.hunting() and b.alarm<.2 and b.now.get("do","") in ["","rest"] and not b.now.get("bold",false) and b.body.clip!="sleep" and not b.aloft()

func kin(a,far:float):
	var best=null
	for b in h.list:
		if b==a or b.kind!=a.kind or not loose(b) or b.here.distance_to(a.here)>far:continue
		if best==null or b.here.distance_to(a.here)<best.here.distance_to(a.here):best=b
	return best

func bird(a):
	var best=null
	for b in h.list:
		if b==a or b.going or b.aloft() or b.now.get("do","")=="fly" or b.here.distance_to(a.here)>11. or not h.allowed(a,b.here):continue
		if not (b.def.family in a.def.get("chases",[]) or b.kind in a.def.get("chases",[])):continue
		if best==null or b.here.distance_to(a.here)<best.here.distance_to(a.here):best=b
	return best

func eater(a):
	for p in h.about(a.global_position,13.):
		if p.held and h.edible(p.held.asset,a) and not p.job and not p.asleep and h.allowed(a,p.here):return p
	return null

# Somebody worth getting it out for.
func fancied(a):
	for b in h.list:if b!=a and b.kind in a.def.get("fancies",[]) and b.here.distance_to(a.here)<13. and not b.going and b.now.get("do","")!="fly":return b
	return null

func bowl(a)->Dictionary:
	var best:={}
	for o in g.world.objects.values():
		var f:Dictionary=h.Cat.entries.get(o.f.get("model",""),{}).get("feeds",{})
		if f.is_empty() or not is_instance_valid(o.node) or not a.body.has_clip(f.get(o.f.get("state",""),"-")) or o.at.distance_to(a.here)>20. or not h.allowed(a,o.at) or absf(o.node.global_position.y-g.world.ground(o.at).y)>.2:continue
		if best.is_empty() or o.at.distance_to(a.here)<best.o.at.distance_to(a.here):best={"o":o,"clip":f[o.f.state]}
	return best

func toy(a):
	for o in g.world.objects.values():
		if o.prop and o.f.model in a.def.get("toys",[]) and is_instance_valid(o.node) and o.at.distance_to(a.here)<14. and h.allowed(a,o.at) and o.node.global_position.y-g.world.ground(o.at).y<a.def.jumps:return o
	return null

# --- Out and about ------------------------------------------------------------

# A few steps at a time, so that it always knows where they have got to.
func heel(a,p,until:float):
	if not is_instance_valid(p) or g.behaviour.elapsed>until or p.asleep or p.floor_id!=g.map_id or not h.allowed(a,p.here) or p.here.distance_to(a.here)>24.:
		a.remove_meta("heel")
		return
	a.set_meta("heel",p)
	a.glance(p,1.5)
	var d:float=p.here.distance_to(a.here)
	if d<1.7:
		if p.moving():a.rest("wag" if randf()<.2 else "stand",.35,{"bold":true,"look":p})
		else:
			h.warm(a,p,.004)
			a.rest(["sit","sit","lie","stand","wag"].pick_random(),randf_range(1.5,4.5),{"look":p,"bold":true})
	else:
		var back:Vector2=-Vector2(sin(p.rotation.y),cos(p.rotation.y)) if p.moving() else (a.here-p.here).normalized()
		var side:=(hash(a.id)%5-2)*.42
		var to:Vector2=h.stand(a,p.here+back.rotated(side)*(1.05+.12*(hash(a.id)%4)))
		var path:PackedVector2Array=h.way(a,a.here,to)
		if path.is_empty():
			a.remove_meta("heel")
			return
		var short:=PackedVector2Array()
		var long:=0.
		var from:Vector2=a.here
		for q in path:
			short.append(q)
			long+=from.distance_to(q)
			from=q
			if long>2.2:break
		a.next({"do":"go","path":short,"at":0,"run":d>5.,"speed":clampf(d*.85,a.def.walk,a.def.run)*a.size_(),"bold":true})
	a.call_(heel.bind(a,p,until),{"bold":true})

# Flat out, for no reason, in no direction.
func zoom(a,from:Vector2,legs:int,wait:=0.)->Array:
	var at:=[]
	if wait:a.rest("play",wait)
	for i in legs:
		var to:Vector2=h.stand(a,from+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(2.5,5.5))
		if to.distance_to(from)>1. and a.walk_to_from(from,to,true):
			at.append(to)
			from=to
	a.rest(["sit","play","lie"].pick_random(),randf_range(3.,7.))
	if randf()<.6:a.say("happy")
	return at

func romp(a,b):
	if b==null:return
	count.romps+=1
	b.glance(a,6.)
	if a.here.distance_to(b.here)>1.2:a.walk_to(h.stand(a,b.here+(a.here-b.here).normalized()*.8),true)
	a.call_(func():
		if not loose(b) or b.here.distance_to(a.here)>2.6:return
		b.clear()
		for x in [[a,b],[b,a]]:x[0].rest("play",1.7,{"look":x[1]})
		# Off it goes, and the other one after it.
		var legs:=zoom(b,b.here,randi_range(3,6))
		var from:Vector2=a.here
		a.rest("bark",.5,{"look":b})
		for to in legs:
			if a.walk_to_from(from,to,true):from=to
		a.rest(["play","sit"].pick_random(),randf_range(2.,5.),{"look":b}))

# Nobody has ever caught one. It is not certain that anybody wants to.
func chase(a,b):
	if b==null:return
	count.chased+=1
	a.glance(b,6.)
	a.rest("bark",1.3,{"look":b})
	a.call_(func():
		if not is_instance_valid(b) or b not in h.list:return
		a.walk_to(h.stand(a,b.here),true)
		a.rest("bark",1.4,{"look":b})
		closing(a,b,g.behaviour.elapsed+5.))

func closing(a,b,until:float):
	h.later.append([g.behaviour.elapsed+.12,func():
		if not is_instance_valid(a) or not is_instance_valid(b) or b not in h.list or a.now.get("do","")!="go" or g.behaviour.elapsed>until:return
		if a.here.distance_to(b.here)>2.6:return closing(a,b,until)
		# Not everything runs.
		if b.def.family=="four legs" or b.body.has_clip("fan") and randf()<.3:
			b.clear()
			if b.body.has_clip("hiss"):
				b.say("cross")
				b.rest("hiss",2.6,{"look":a,"daring":true})
			elif b.body.has_clip("fan"):show(b,a)
			else:return
			a.clear()
			a.noise("whine")
			a.walk_to(h.stand(a,a.here+(a.here-b.here).normalized()*randf_range(4.,7.)),true)
			a.rest("sulk",randf_range(4.,9.))
		else:b.flee(null)])

# Has not eaten for days, or since breakfast.
func beg(a,p):
	if p==null:return
	count.begged+=1
	var to:Vector2=h.stand(a,p.here+(a.here-p.here).normalized()*.95)
	if to.distance_to(a.here)>.4 and not a.walk_to(to,true,{"bold":true}):return
	a.rest("beg" if a.body.has_clip("beg") else "sit",randf_range(5.,10.),{"look":p,"bold":true})
	a.glance(p,8.)
	a.call_(func():
		if not is_instance_valid(p) or p==g.player:return
		var kind_:float=p.mind.get("traits",{}).get("pleasant",50) if p.mind else 50.
		if randf()*100.<kind_*.9 and p.here.distance_to(a.here)<2.5 and h.feed(p,a):return
		a.rest("sulk",randf_range(3.,7.),{"look":p}))

func dine(a,b:Dictionary):
	if b.is_empty():return
	var to:Vector2=h.stand(a,b.o.at+(a.here-b.o.at).normalized()*.42)
	if to.distance_to(a.here)>.3 and not a.walk_to(to,a.hunger>.8):return
	a.rest(b.clip,randf_range(3.5,7.),{"towards":b.o.at})
	a.call_(func():
		count.bowls+=1
		if b.clip=="eat":a.hunger=0.)

func play_with(a,o):
	if o==null:return
	var beside:Vector2=h.stand(a,o.at+(a.here-o.at).normalized()*.3)
	if beside.distance_to(a.here)>.3 and not a.walk_to(beside,true):return
	a.call_(func():
		if not g.world.objects.has(o.f.id) or not a.holding().is_empty() or a.here.distance_to(o.at)>1.4:return
		count.toys+=1
		var what:Dictionary=h.thing(o)
		g.world.remove_prop(o)
		a.take(h.likeness(what),what)
		a.walk_to(h.stand(a,(a.home.at if a.home.has("at") and randf()<.5 else a.here)+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(1.,4.)),true)
		a.rest("chew",randf_range(8.,20.))
		a.call_(a.drop_it))

# --- A tail to be looked at -----------------------------------------------------

func show(a,to=null,quick:=false):
	if not a.body.has_clip("fan"):return
	count.shows+=1
	if to==null:to=fancied(a)
	if to==null:
		for p in h.about(a.global_position,11.):if to==null or p.here.distance_to(a.here)<to.here.distance_to(a.here):to=p
	var more:={"bold":true,"look":to} if to!=null else {"bold":true}
	if to!=null:a.rest("stand",.5,more)
	a.act("fan_open",Callable(),more)
	a.call_(admired.bind(a),more)
	for i in (1 if quick else randi_range(3,6)):
		var clip:String=["fan","fan","fan_turn","fan_rattle","fan_bow","fan_call"].pick_random()
		a.rest(clip,{"fan":randf_range(3.,7.),"fan_turn":3.,"fan_rattle":2.,"fan_bow":2.5,"fan_call":4.}[clip],more if clip!="fan_turn" else {"bold":true})
	a.act("fan_shut",Callable(),{"bold":true})

# People stop. The one it was meant for has generally found something on the ground.
func admired(a):
	for b in h.list:
		if b.kind in a.def.get("fancies",[]) and b.here.distance_to(a.here)<9. and loose(b):
			b.clear()
			b.rest("admire" if randf()<.4 and b.body.has_clip("admire") else "peck",randf_range(4.,9.),{"look":a})
	for p in h.about(a.global_position,13.):
		if p==g.player or p.asleep or not p.mind or g.world.routes.walled(p.here,a.here):continue
		p.mind.gaze={"at":a.here,"until":g.minutes+3.}
		if h.idle(p) and not p.mind.has("creature") and h.feel(p,a)[0]>0. and randf()<.45:
			h.remember(p,a,"saw")
			p.mind.creature={"who":a,"want":"photo" if randf()<.6 else "look","until":g.behaviour.elapsed+40.,"stage":"go","tries":0}

# One comes out now and then, and somebody will be glad of it.
func shed(a):
	var d:Dictionary=a.def.get("sheds",{})
	if d.is_empty() or randf()>d.get("chance",.2) or not h.Cat.entries.has(d.asset) or a.aloft():return
	if g.world.objects.values().filter(func(o):return o.prop and o.f.model==d.asset).size()>=d.get("most",3):return
	var back:Vector2=-Vector2(sin(a.rotation.y),cos(a.rotation.y))
	if h.lay({"asset":d.asset,"variant":a.body.coat,"state":""},g.world.ground(h.stand(a,a.here+back*.7)),false):count.feathers+=1

# What it does about something that has no business there. Everybody will know.
func tell(a,q):
	count.told+=1
	a.drop_it()
	a.clear()
	var more:={"look":q,"bold":true,"daring":true}
	a.noise("call",q)
	if a.aloft() or not a.body.has_clip("fan"):
		a.rest("call",4.,more)
		return
	a.act("fan_open",Callable(),more)
	a.rest("fan_call",4.,more)
	a.rest("fan_rattle",2.,more)
	a.act("fan_shut",Callable(),more)

# --- Fetch ------------------------------------------------------------------

func playing(a)->bool:return balls.any(func(b):return b.who==a)

func fetch(p,a,goes:=0)->bool:
	if not is_instance_valid(a) or playing(a) or a.aloft() or a.hunting():return false
	var asset:String=a.def.get("fetches","")
	if not h.Cat.entries.has(asset):return false
	# Somewhere it can get to, and get back from.
	var to=null
	var ahead:=Vector2(sin(p.rotation.y),cos(p.rotation.y))
	for i in 8:
		var q:Vector2=h.stand(a,p.here+ahead.rotated(randf_range(-.5,.5)*(1.+i*.5))*randf_range(4.,8.5))
		if q.distance_to(p.here)>2.5 and not g.world.routes.walled(p.here,q) and h.way(a,a.here,q):
			to=q
			break
	if to==null:return false
	p.rotation.y=atan2(to.x-p.here.x,to.y-p.here.y)
	if not h.gesture(p,"throw_a_peanut"):return false
	var b:={"who":a,"by":p,"node":null,"asset":asset,"goes":goes,"until":g.behaviour.elapsed+30.}
	balls.append(b)
	if randf()<.6:g.speech.say(p,THROWS.pick_random(),1.8)
	a.clear()
	a.rest("play",.8,{"look":p,"bold":true})
	h.later.append([g.behaviour.elapsed+.85,func():
		if b not in balls or not is_instance_valid(p) or not is_instance_valid(a):return end(b)
		h.toss(h.picture(asset),p.position+p.basis.z*.4+Vector3.UP*1.3,g.world.ground(to),1.6,func():
			if b not in balls:return
			b.node=h.picture(asset)
			g.world.add_child(b.node)
			b.node.position=g.world.ground(to))
		a.clear()
		if not a.walk_to(to,true,{"bold":true}):return end(b)
		a.call_(seize.bind(b),{"bold":true})])
	return true

func seize(b:Dictionary):
	var a=b.who
	if b not in balls:return
	if not is_instance_valid(b.node):
		# Got there first.
		a.rest("play",.3,{"bold":true})
		return a.call_(seize.bind(b),{"bold":true})
	a.drop_it()
	b.node.queue_free()
	b.node=null
	a.take(h.picture(b.asset),{"asset":b.asset,"gone":true})
	back(b)

func back(b:Dictionary):
	var a=b.who
	if b not in balls:return
	if not is_instance_valid(b.by) or not a.walk_to(h.stand(a,b.by.here+(a.here-b.by.here).normalized()*.9),true,{"bold":true,"speed":2.3*a.size_()}):return end(b)
	a.call_(func():
		if b not in balls:return
		if not is_instance_valid(b.by):return end(b)
		if b.by.here.distance_to(a.here)>1.9:return back(b)
		count.fetched+=1
		h.warm(a,b.by,.10)
		var p=b.by
		var goes:int=b.goes+1
		end(b)
		a.rest("wag",1.6,{"look":p,"bold":true})
		if p==g.player or not p.mind:return
		if randf()<.5:g.speech.say(p,GOOD.pick_random(),2.)
		g.feelings.moment(p,"positive","played with "+a.name_(),"",h.topic(a))
		h.remember(p,a,"played")
		if goes<5 and randf()<.65:h.later.append([g.behaviour.elapsed+1.4,func():if is_instance_valid(p) and h.idle(p):fetch(p,a,goes)])
		elif a.def.get("stroke",false):h.later.append([g.behaviour.elapsed+1.2,func():if is_instance_valid(p) and h.idle(p):h.stroke(p,a)]),{"bold":true})

func end(b:Dictionary):
	balls.erase(b)
	if is_instance_valid(b.node):b.node.queue_free()
	if is_instance_valid(b.who) and b.who.holding().get("asset","")==b.asset and b.who.holding().get("gone",false):b.who.drop_it()

func tick():
	for b in balls.duplicate():
		if g.behaviour.elapsed>b.until or not is_instance_valid(b.who) or b.who not in h.list:end(b)
