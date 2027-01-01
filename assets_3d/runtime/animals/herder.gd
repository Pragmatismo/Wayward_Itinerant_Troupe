extends "res://runtime/animals/tracker.gd"
## Dogs that work together. One of them sees something that does not belong and the rest know about
## it. They do not all run at it. They go round, lie down in a half ring behind it with the way out
## left open, and stare. Go the way they want and they only follow. Go any other way, or stand
## there thinking about it, and whichever is nearest comes in and bowls you along.
## The numbers are under works in the species file. See guides/animals.md.
##
## The way out is animals.way_out, if the game has somewhere for it to go, and otherwise straight on
## from wherever the dogs live. What they are after answers the same questions as in hunter.gd.
const WIDE:=1.9          # radians either side of straight behind, with three or more of them
const OUTRUN:=.75        # further round than this and it goes wide first, not across the middle
const CLEAR:=.5          # lands this far past a fence
var turn:=0.             # seconds since any of them last went in
var still:=0.            # how long it has not been going the right way
var jump:={}
var order:=0.
var peek:=0.
var direct:=false
var fences:=[]
var looked:=-1

func setup(animal):
	a=animal
	g=a.g
	mild=a.def.works
	fierce=mild
	d=mild.merged(a.herd.temper.get(a.kind,{}).get("works",{}),true)
	count={"trails":0,"found":0,"gather":0,"in":0,"caught":0,"treed":0,"bribed":0,"lost":0,"leapt":0,"moved":0,"off":0}

# --- The rest of them -------------------------------------------------------

func pack()->Array:return a.herd.list.filter(func(b):return b.kind==a.kind and b.hunt!=null and b.pen==null and not b.going)
func working()->Array:
	var out:=pack().filter(func(b):return b.hunt.doing in ["gather","hold","in","back","found","treed"])
	out.sort_custom(func(p,q):return p.id<q.id)
	return out

func out_()->Vector2:
	var to:Vector2=a.herd.way_out
	if not to.is_finite():to=prey.here+(prey.here-a.home.get("at",a.here)).normalized()*20. if a.home.has("at") else prey.here+Vector2.DOWN*20.
	return (to-prey.here).normalized() if to.distance_to(prey.here)>.1 else Vector2.DOWN

func going_()->Vector2:return Vector2(prey.velocity.x,prey.velocity.z)

# Where this one ought to be. They share the half ring out by who is nearest which end of it.
func post()->Vector2:
	var all:=working()
	var behind:=(-out_()).angle()
	var bearing:=func(b):return wrapf((b.here-prey.here).angle()-behind,-PI,PI)
	all.sort_custom(func(p,q):return bearing.call(p)<bearing.call(q))
	var n:=all.size()
	var i:=all.find(a)
	var wide:=WIDE if n>2 else .9
	var at:=behind+(lerpf(-wide,wide,i/float(n-1)) if n>1 else 0.)
	var near:float=lerpf(d.ring,d.close,clampf(still/d.patience,0.,1.))
	# All the way round something that is up on something.
	if out_of_reach(prey):
		at=behind+TAU*i/maxi(1,n)
		near=d.ring*.8
	var mine:float=(a.here-prey.here).angle()
	var round_:=wrapf(at-mine,-PI,PI)
	if absf(round_)>OUTRUN and gap()<d.ring*2.:
		at=mine+signf(round_)*OUTRUN
		near=maxf(near,d.ring)+.9
	return prey.here+going_()*.35+Vector2.from_angle(at)*near

func over_()->bool:
	if a.herd.way_out.is_finite() and prey.here.distance_to(a.herd.way_out)<d.done:return true
	return whole>d.longest or gap()>d.sees*3.

# --- One thing after another ------------------------------------------------

func tick(dt:float)->bool:
	turn+=dt
	if jump:
		fly(dt)
		return true
	return super(dt)

func notice()->bool:
	if a.going or a.chaser!=null or a.alarm>.6 or a.now.get("do","") in ["hop","climb","fly"] or a.aloft():return false
	if food():return doing!=""
	if g.behaviour.elapsed<maxf(bored,full):return false
	var dozing_:bool=a.body.clip=="sleep"
	for q in a.herd.quarry:
		if not is_instance_valid(q) or q.kind not in d.what or a.herd.way_out.is_finite() and q.here.distance_to(a.herd.way_out)<d.done+2.:continue
		prey=q
		var far:float=gap()
		var ahead:=Vector2(sin(a.rotation.y),cos(a.rotation.y)).dot((q.here-a.here).normalized())
		var pace:=going_().length()
		if far<d.sees*(.35 if dozing_ else 1.)*(.6 if pace<2. else 1.) and (ahead>-.2 or far<2.5) and not hidden() and sees(q) and randf()<d.eager:
			start("found")
			return true
	prey=null
	return false

func start(what:String):
	super(what)
	match what:
		"found":
			# One word, and that is everybody.
			for b in pack():
				if b==a or b.hunt.doing!="" or g.behaviour.elapsed<b.hunt.full or b.here.distance_to(a.here)>d.tells:continue
				b.hunt.prey=prey
				b.hunt.start("gather")
		"gather":
			count.gather+=1
			speed=maxf(speed,2.)
			plan=0.
		"hold":a.body.play("eye",1.,.2)
		"in":
			count["in"]+=1
			speed=maxf(speed,3.)
			plan=0.
			for b in working():b.hunt.turn=0.
		"back":
			speed=2.
			plan=0.
		"off":
			count.off+=1
			a.body.play("sit",1.,.3)

func found(dt:float):
	settle(dt)
	a.face(prey.here-a.here,dt,14.)
	if since>.55:start("gather")

func chase(_dt:float):start("gather")

func measure(dt:float):
	var v:Vector2=going_()
	# The right way, and not hanging about.
	if v.dot(out_())>.9:still=maxf(0.,still-dt*2.5)
	elif prey.resting() or v.length()>.5:still+=dt*(1.6 if v.dot(out_())<-.6 else 1.)
	orders(dt)

func gather(dt:float):
	measure(dt)
	if over_():return start("off")
	if out_of_reach(prey) and since>.4:return start("treed")
	var at:Vector2=post()
	var far:float=a.here.distance_to(at)
	if far<.55:return start("hold")
	if wanted():return start("in")
	speed=move_toward(speed,clampf(far*2.6,2.2,d.dash),dt*12.)
	var was:Vector2=a.here
	if not run_to(stand(at) if far>1.5 else at,speed,dt):
		stuck+=dt
		if stuck>.8:
			stuck=0.
			start("hold")
		return
	stuck=0.
	var pace:float=a.here.distance_to(was)/maxf(dt,.001)
	a.body.play("dash" if pace>4.4 else "run" if pace>2.6 else "trot",clampf(pace/a.herd.moves(a.def.body)["dash" if pace>4.4 else "run" if pace>2.6 else "trot"].pace,.5,1.7),.12)

# Flat to the grass, and not so much as a blink.
func hold(dt:float):
	measure(dt)
	settle(dt)
	a.face(prey.here-a.here,dt,10.)
	if over_():return start("off")
	if out_of_reach(prey) and since>.5:return start("treed")
	if wanted():return start("in")
	var at:Vector2=post()
	var far:float=a.here.distance_to(at)
	if far>1.5:return start("gather")
	if far>.35:
		# A paw at a time.
		if run_to(at,d.creep,dt):a.body.play("stalk",clampf(d.creep/a.herd.moves(a.def.body).stalk.pace,.6,2.),.2)
		a.face(prey.here-a.here,dt,20.)
	else:a.body.play("eye",1.,.25)

# Is it this one's turn, and is there any need?
func wanted()->bool:
	if out_of_reach(prey) or hidden() and gap()>1.3 or turn<d.every or unseen>.8 or prey.has_method("spared") and prey.spared():return false
	var all:=working()
	if all.any(func(b):return b!=a and b.hunt.doing=="in"):return false
	var v:Vector2=going_()
	var wrong:=v.length()>1.2 and v.normalized().dot(out_())<.15
	if not wrong and still<d.patience:return false
	# Whoever it is running at, or whoever is nearest.
	var ahead:Vector2=prey.here+v*.45
	for b in all:if b!=a and b.here.distance_to(ahead)<a.here.distance_to(ahead)-.01 and b.hunt.doing in ["gather","hold","back"]:return false
	return gap()<d.ring*2.2

# "in" cannot be the name of anything here.
func call_in(dt:float):
	if out_of_reach(prey) or since>d.burst or over_():return start("back")
	speed=move_toward(speed,d.dash,dt*16.)
	if not run_to(prey.here+going_()*.12,speed,dt):
		stuck+=dt
		if stuck>.4:return start("back")
	else:stuck=0.
	a.body.play("dash",clampf(speed/a.herd.moves(a.def.body).dash.pace,.5,1.7),.1)
	if gap()<d.grab and absf(prey.global_position.y-a.global_position.y)<.6:
		# That way.
		var way:Vector2=(out_()+(prey.here-a.here).normalized()*.5).normalized()
		if prey.tumble(a,Vector3(way.x,0,way.y)):count.caught+=1
		a.body.play("nip",1.,.06,true)
		still=0.
		for b in working():b.hunt.still=0.
		start("back")

func back(dt:float):
	settle(dt)
	a.face(prey.here-a.here,dt,10.)
	if since>.7:start("gather")

# Up on something. All round it, and if what it is up on has legs, it can be made to use them.
func treed(dt:float):
	orders(dt)
	if over_() or since>d.stays:return start("off")
	if not out_of_reach(prey) and since>.4:return start("gather")
	var beast=a.herd.under(prey)
	if beast!=null and working().front()==a and beast.pen==null:
		if beast.now.get("do","")!="go":
			beast.clear()
			# That way, or as near that way as there is room for.
			for i in 7:
				var to:Vector2=beast.here+out_().rotated(randf_range(-.4,.4)*(1.+i))*randf_range(4.,9.)
				if not a.herd.allowed(beast,to) or not a.herd.roomy(beast,to) or a.herd.taken(beast,to):continue
				if beast.walk_to(to,randf()<d.get("hurries",.35),{"daring":true}):
					count.moved+=1
					break
			if beast.todo.is_empty():beast.rest("look_out",2.)
		var heel:Vector2=beast.here-Vector2(sin(beast.rotation.y),cos(beast.rotation.y))*(float(beast.def.get("wide",.5))+1.)
		if a.here.distance_to(heel)>.5 and run_to(heel,clampf(a.here.distance_to(heel)*2.,1.2,d.dash),dt):
			a.body.play("run" if a.here.distance_to(heel)>1.6 else "trot",1.,.15)
			return
		settle(dt)
		a.face(beast.here-a.here,dt,8.)
		a.body.play("bark" if fmod(since,3.)<1.4 else "stalk",1.,.2)
		return
	var at:Vector2=post()
	if a.here.distance_to(at)>.7 and run_to(at,clampf(a.here.distance_to(at)*2.4,1.5,d.dash),dt):
		a.body.play("run",1.,.14)
		return
	settle(dt)
	a.face(prey.here-a.here,dt,6.)
	a.body.play("bay" if fmod(since+(hash(a.id)%10)*.4,6.)<1.9 and gap()<2.2 else "eye",1.,.25)

func off(dt:float):
	settle(dt)
	if since<1.2:a.face(prey.here-a.here,dt,6.)
	if since>1.6:a.body.play("wag",1.,.3)
	if since>3.4:stop(d.sulk)

func stop(sulk:float):
	still=0.
	jump={}
	super(sulk)

# --- Somebody in a hat ------------------------------------------------------

# Whoever they belong to has a word for it, if they are near enough to see.
func orders(dt:float):
	var say:Dictionary=d.get("orders",{})
	if say.is_empty() or working().front()!=a:return
	order-=dt
	if order>0.:return
	order=randf_range(3.2,6.)
	for p in a.herd.about(a.global_position,say.get("far",40.)):
		if p==g.player or p.asleep or not p.mind or not p.mind.has("shift") or p.mind.shift.job.id not in say.by:continue
		var dog=working().pick_random()
		var kind:String="up" if doing=="treed" else "right" if still<.3 else "wrong"
		g.speech.say(p,str(say[kind].pick_random()).replace("{name}",dog.title if dog.title else "lad"),2.)
		if a.def.get("sounds",{}).has("whistle"):a.herd.noises.make(p,a.def.sounds.whistle)
		return

# --- Over the fence -----------------------------------------------------------

# Anything with leap in its kit, as a line along it and how high.
func lines()->Array:
	if looked!=g.world.objects.size():
		looked=g.world.objects.size()
		fences.clear()
		for o in g.world.objects.values():
			var high:float=a.herd.Cat.entries.get(o.f.get("model",""),{}).get("leap",0.)
			if high<=0. or not is_instance_valid(o.node) or not o.node.mesh:continue
			var box:AABB=o.node.mesh.get_aabb()
			if minf(box.size.x,box.size.z)>.7:continue
			var p:Vector3=box.get_center()
			var by:=Vector3.RIGHT*box.size.x*.5 if box.size.x>box.size.z else Vector3.BACK*box.size.z*.5
			var u:Vector3=o.node.global_transform*(p-by)
			var v:Vector3=o.node.global_transform*(p+by)
			fences.append([Vector2(u.x,u.z),Vector2(v.x,v.z),high])
	return fences

# Straight there, with nothing in the way but fences. How far to the first of them and how high, or null.
func straight(to:Vector2):
	var routes=g.world.routes
	var long:float=a.here.distance_to(to)
	var way:Vector2=(to-a.here)/maxf(long,.001)
	var first:=[]
	for i in range(1,ceili(long/.2)+1):
		var q:Vector2=a.here+way*minf(long,i*.2)
		var c:=Vector2i((q*routes.N).floor())
		if not routes.grid.is_in_boundsv(c):return null
		if not routes.grid.is_point_solid(c):continue
		var hit:=[]
		for f in lines():
			if Geometry2D.get_closest_point_to_segment(q,f[0],f[1]).distance_to(q)<.42:
				hit=f
				break
		if hit.is_empty():return null
		if first.is_empty():first=[i*.2,hit[2]]
	return first

func run_to(at:Vector2,fast:float,dt:float)->bool:
	if not a.def.get("vaults",false):return super(at,fast,dt)
	peek-=dt
	if peek<=0.:
		peek=.05
		var it=straight(at)
		if it==null:
			if direct:plan=0.
			direct=false
			return super(at,fast,dt)
		direct=true
		plan=.3
		path=PackedVector2Array([at])
		if it and it[0]<.5+fast*.06:
			# Out the other side, wherever that is.
			var way:Vector2=(at-a.here).normalized()
			var far:float=it[0]+.3
			while far<3. and g.world.routes.nearest(a.here+way*far,.12)==g.world.routes.INVALID:far+=.15
			jump={"from":a.global_position,"to":g.world.ground(a.here+way*(far+CLEAR)),"t":0.,"high":it[1]+.18}
			jump.long=clampf(jump.from.distance_to(jump.to)/maxf(fast,4.2),.34,.7)
			count.leapt+=1
			a.body.play("leap",20./24./jump.long,.05,true)
			return true
	return super(at,fast,dt)

func fly(dt:float):
	jump.t=minf(1.,jump.t+dt/jump.long)
	var at:Vector3=jump.from.lerp(jump.to,jump.t)
	at.y+=sin(jump.t*PI)*jump.high
	a.face(Vector2(jump.to.x-jump.from.x,jump.to.z-jump.from.z),dt,18.)
	a.global_position=at
	if jump.t>=1.:
		jump={}
		peek=0.
