extends RefCounted
## What an animal does about something it would like to catch. Whatever comes too near is hissed
## at, and then dashed after and pounced on. Whatever is further off may be crept up on first.
## The numbers are under hunts in its species file. See guides/animals.md.
##
## What it hunts is in animals.gd quarry. Each has kind, here, global_position, velocity and wet, and
##   heart()             its middle
##   resting()           on something, and not only in the air for a moment
##   clear(from,to)      nothing solid between two points
##   watching(animal)    whether it can see it coming
##   frighten(animal)    this one has hissed at it, or is coming for it
##   tumble(animal,way)  this one has landed on it. False if it does not count
const BEFORE:=.6         # seconds of hissing first
const WIND_UP:=.95
const PATIENCE:=13.      # all of it together, and then that is enough
const FREEZE:=2.4        # keeps still this long when it is being looked at
var a
var g
var d:={}
var mild:={}             # how it is anywhere else
var fierce:={}           # and on its own ground
var prey=null
var doing:=""
var since:=0.
var look:=0.
var unseen:=0.
var whole:=0.            # since it first took an interest
var frozen:=0.
var bored:=-INF          # not interested before this
var goes:=0
var speed:=0.
var dozing:=false
var keen:=true           # to go after it as well as hiss
var path:=PackedVector2Array()
var plan:=0.
var from:=Vector3.ZERO
var to:=Vector3.ZERO
var t:=0.
var long:=.4
var high:=.3
var count:={"hiss":0,"stalk":0,"dash":0,"pounce":0,"caught":0,"treed":0}

func setup(animal):
	a=animal
	g=a.g
	mild=a.def.hunts
	fierce=mild.merged(a.herd.temper.get(a.kind,{}).get("hunts",{}),true)
	d=mild

# --- What it can tell -------------------------------------------------------

# Round the place it calls home, if it has one and minds about it.
func own(q:Vector2)->bool:return a.home.has("at") and q.distance_to(a.home.at)<fierce.get("territory",0.)

func gap()->float:return prey.here.distance_to(a.here)
# The floor it is on.
func low(at:Vector2)->float:return g.world.ground(at).y
func stand(at:Vector2)->Vector2:return a.herd.stand(a,at)
func eye()->Vector3:return a.global_position+Vector3.UP*.26
func sees(q)->bool:return q.clear(eye(),q.heart())

# Up something, or in the water. Cats do neither of those in a hurry.
func out_of_reach(q)->bool:return q.wet or q.resting() and q.global_position.y-g.world.ground(a.here).y>a.def.jumps

# Every moment. True while it is hunting, and then nothing else is on its mind.
func tick(dt:float)->bool:
	if doing=="":
		if a.herd.quarry.is_empty():return false
		look-=dt
		if look>0.:return false
		look=.12
		return notice()
	if not is_instance_valid(prey) or prey not in a.herd.quarry or a.going or a.chaser!=null:
		stop(0.)
		return false
	# Off its patch, and that is all it wanted.
	if is_same(d,fierce) and not own(prey.here) and gap()>d.hiss and doing in ["stalk","dash","skid","treed"]:
		d=mild
		start("puffed")
	since+=dt
	whole+=dt
	look-=dt
	if whole>PATIENCE and doing in ["hiss","dash","treed","skid"]:start("puffed")
	if look<=0.:
		look=.12
		unseen=0. if sees(prey) else unseen+.12
	a.glance(prey,1.)
	call(doing,dt)
	return doing!=""

func notice()->bool:
	if a.going or a.chaser!=null or a.alarm>.6 or a.now.get("do","") in ["hop","climb","fly"]:return false
	dozing=a.body.clip=="sleep"
	for q in a.herd.quarry:
		if not is_instance_valid(q) or q.kind not in mild.what:continue
		d=fierce if own(q.here) else mild
		var far:float=q.here.distance_to(a.here)
		if far>d.sees:continue
		# Fast asleep, you can get past if you do not run.
		var near:float=d.hiss*(1. if not dozing or Vector2(q.velocity.x,q.velocity.z).length()>2.3 else .35)
		if far<near and not out_of_reach(q) and absf(q.global_position.y-a.global_position.y)<a.def.jumps+.3 and (far<.6 or sees(q)):
			prey=q
			start("hiss")
			return true
		if dozing or g.behaviour.elapsed<bored or out_of_reach(q) or a.aloft() or not sees(q):continue
		if randf()<d.eager*.12:
			prey=q
			start("stalk")
			return true
	return false

func start(what:String):
	doing=what
	since=0.
	unseen=0.
	if a.now.get("do","")!="hunt":
		whole=0.
		a.drop_it()
		a.clear()
	a.now={"do":"hunt","daring":true}
	match what:
		"hiss":
			count.hiss+=1
			keen=randf()*100.<d.chase
			shout()
			a.body.play("hiss",1.,.09)
			prey.frighten(a)
		"stalk":
			count.stalk+=1
			frozen=0.
		"wiggle":a.body.play("wiggle",1.,.2)
		"dash":
			count.dash+=1
			speed=maxf(speed,2.)
			plan=0.
			if gap()<d.safe:prey.frighten(a)
		"treed":
			count.treed+=1
			plan=0.
			speed=a.def.run*.6
		"won":a.body.play("skid",1.,.08,true)
		"puffed":a.body.play("sit",1.,.4)

func shout():
	a.words_left=0.
	a.say("cross")

# Enough of that. sulk is how long before it could be bothered again.
func stop(sulk:float):
	doing=""
	prey=null
	speed=0.
	bored=g.behaviour.elapsed+sulk
	a.clear()
	a.cooldown=.3
	a.alarm=0.
	wedged()

# It may have ended up under something, where only a cat would fit.
func wedged():
	if g.world.routes.nearest(a.here,.35)==g.world.routes.INVALID:a.next({"do":"go","path":PackedVector2Array([a.herd.stand(a,a.here)]),"at":0,"run":false})

# --- One thing after another ------------------------------------------------

func hiss(dt:float):
	a.face(prey.here-a.here,dt,14.)
	if since<BEFORE:return
	if dozing or not keen or a.aloft() or g.behaviour.elapsed<bored or out_of_reach(prey) or unseen>.6:
		# It has made its point.
		if since>3. or gap()>d.safe*.8:stop(maxf(0.,bored-g.behaviour.elapsed))
		elif a.body.clip!="hiss":a.body.play("hiss",1.,.1)
		return
	goes=0
	start("dash")

func stalk(dt:float):
	var far:=gap()
	if unseen>3. or since>18. or far>d.sees*1.25:return stop(8.)
	if out_of_reach(prey):return start("treed") if far<4. else stop(8.)
	if far<d.hiss:return start("hiss")
	if far<d.spring:
		whole=0.
		return start("wiggle")
	a.face(prey.here-a.here,dt,6.)
	# Nobody here but us bushes.
	if frozen<FREEZE and prey.watching(a):
		frozen+=dt
		a.body.play("lurk",1.,.2)
		return
	frozen=maxf(0.,frozen-dt*.4)
	if not run_to(prey.here,d.creep,dt):return stop(8.)
	a.body.play("creep",clampf(d.creep/a.herd.moves(a.def.body).creep.pace,.5,2.4),.2)

func wiggle(dt:float):
	a.face(prey.here-a.here,dt,9.)
	var far:=gap()
	if far>d.safe or out_of_reach(prey) or unseen>1.:return start("stalk")
	if far<d.hiss*.75:return start("hiss")
	if since>WIND_UP:
		goes=0
		start("dash")

func dash(dt:float):
	if out_of_reach(prey):return start("treed")
	var far:=gap()
	if since>d.burst or unseen>1.2 or far>d.safe*1.6:return start("puffed")
	speed=move_toward(speed,d.dash,dt*24.)
	var flat:=Vector2(prey.velocity.x,prey.velocity.z)
	if not run_to(prey.here+flat*.12,speed,dt):return start("treed")
	a.body.play("dash",clampf(speed/a.herd.moves(a.def.body).dash.pace,.5,1.5),.08)
	var ahead:=Vector2(sin(a.rotation.y),cos(a.rotation.y))
	if since>.12 and far<d.pounce and ahead.dot((prey.here-a.here).normalized())>.8 and unseen==0.:spring(flat)

# Where it is going to be, if it carries on as it is. Once it is in the air it cannot change its mind.
func spring(flat:Vector2):
	long=clampf(.27+(gap()+flat.length()*.3)*.035,.3,.46)
	var at:Vector2=prey.here+flat*long+Vector2.RIGHT.rotated(randf()*TAU)*randf()*d.aim
	var by:Vector2=(at-a.here).limit_length(d.leap)
	from=a.global_position
	# As far as whatever is in the way.
	for i in 6:
		var q:Vector2=a.here+by
		if dry(q) and prey.clear(eye(),g.world.ground(q)+Vector3.UP*.2):break
		by*=.78
	to=g.world.ground(a.here+by)
	high=maxf(.28,prey.global_position.y-from.y+.12)
	t=0.
	count.pounce+=1
	start("pounce")
	a.body.play("pounce",16./24./long,.05,true)

func pounce(dt:float):
	t=minf(1.,t+dt/long)
	a.global_position=from.lerp(to,t)+Vector3.UP*sin(t*PI)*high
	a.face(Vector2(to.x-from.x,to.z-from.z),dt,20.)
	if t>.3 and (a.global_position+Vector3.UP*.17).distance_to(prey.heart())<.40:
		var way:=Vector3(to.x-from.x,0,to.z-from.z).normalized()
		if prey.tumble(a,way):
			count.caught+=1
			a.global_position.y=lerpf(a.global_position.y,to.y,.5)
			speed=2.2
			return start("won")
	if t>=1.:
		goes+=1
		speed=minf(3.4,from.distance_to(to)/long*.6)
		a.body.play("skid",1.,.05,true)
		start("skid")

func skid(dt:float):
	glide(dt,8.)
	if since<.42:return
	if out_of_reach(prey) and gap()<5.:start("treed")
	elif goes<d.tries and gap()<d.safe and unseen<.6:start("dash")
	elif a.body.ended:start("puffed")

# Slides on the way it was going.
func glide(dt:float,grip:float):
	speed=move_toward(speed,0.,dt*grip)
	var by:=Vector2(sin(a.rotation.y),cos(a.rotation.y))*speed*dt
	if by and dry(a.here+by*3.) and prey.clear(eye(),eye()+Vector3(by.x,0,by.y)*8.):
		a.global_position.x+=by.x
		a.global_position.z+=by.y
	settle(dt)

func settle(dt:float):a.global_position.y=lerpf(a.global_position.y,low(a.here),minf(1.,dt*16.))

# Naturally that was exactly what it meant to do. Now for a wash.
func won(dt:float):
	glide(dt,9.)
	if since<.8:return
	if since<2.:a.body.play("sit",1.,.3)
	else:a.body.play("groom",1.,.3)
	if since>8.:stop(d.sulk)

func puffed(dt:float):
	glide(dt,9.)
	if since>1.4:a.body.play("groom",1.,.3)
	if since>5.:stop(d.sulk*.6)

# Sits underneath and takes it personally.
func treed(dt:float):
	if not out_of_reach(prey):
		if gap()<d.hiss*1.4 and since>.8:return start("hiss")
		if since>1.:return stop(4.)
	if since>11. or gap()>d.sees:return stop(d.sulk*.5)
	if gap()>1.3 and since<4. and speed>0.:
		if run_to(prey.here,speed,dt):
			a.body.play("run",clampf(speed/a.herd.moves(a.def.body).run.pace,.5,2.),.12)
			return
		speed=0.
	settle(dt)
	a.face(prey.here-a.here,dt,6.)
	var beat:=fmod(since,4.6)
	if beat>3.4 and beat<4.3:
		if a.body.clip!="hiss":shout()
		a.body.play("hiss",1.,.15)
	else:a.body.play("sit",1.,.3)

# --- Getting there ----------------------------------------------------------

func dry(q:Vector2)->bool:return g.world.terrain.pool_at(q).is_empty() and g.world.terrain.zone(q)==0 and a.herd.allowed(a,q)

# Straight there if there is a way for a cat, under tables and all. Otherwise round like anybody else.
func run_to(at:Vector2,fast:float,dt:float)->bool:
	plan-=dt
	if plan<=0.:
		plan=.16
		var low:Vector3=a.global_position+Vector3.UP*.13
		var end:=Vector3(at.x,g.world.ground(at).y+.13,at.y)
		var side:=(end-low).cross(Vector3.UP).normalized()*.07
		if prey.clear(low+side,end+side) and prey.clear(low-side,end-side):path=PackedVector2Array([at])
		elif path.size()<2 or path[-1].distance_to(at)>1.:
			path=a.herd.way(a,a.here,at)
			plan=.3
		if path.is_empty():return false
		if a.herd.blocked(a,path,0):return false
	elif path.size()==1:path[0]=at
	var left:=fast*dt
	while left>0. and path:
		var by:Vector2=path[0]-a.here
		if by.length()<=left:
			left-=by.length()
			if path.size()==1:break
			path.remove_at(0)
			continue
		var next:Vector2=a.here+by.normalized()*left
		if not dry(next+by.normalized()*.2):return false
		a.global_position.x=next.x
		a.global_position.z=next.y
		a.face(by,dt,16.)
		break
	settle(dt)
	return true
