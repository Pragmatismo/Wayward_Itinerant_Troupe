extends "res://runtime/animals/hunter.gd"
## What a snake does about something warm. It lies where it is until something comes by, moves only
## while nobody is looking, draws itself up, and goes all at once. It does not want to eat it. It
## winds itself round it and is perfectly content. It can go up things too, though it takes its time.
## The numbers are under winds in its species file. See guides/animals.md.
##
## Besides what hunter.gd asks for, whatever it is after has
##   wrapped(snake)      it has been caught. False if it does not count
##   loose()             whether it has got away again
##   touch(from,to)      what is between two points, as a ray would find it
const TURNS:=2.3         # times round
const SNUG:=.115         # and how far out
const ROUND:=5.2         # radians a second while it does it
var scared:=-INF         # when it last frightened something
var angle:=0.
var start_:=0.
var axis:=Vector2.ZERO
var rise:=0.
var round_:=1.         # and which way
var foot:=Vector2.ZERO
var coming_down:=false
var caught_:=false

func setup(animal):
	a=animal
	g=a.g
	mild=a.def.winds
	fierce=mild.merged(a.herd.temper.get(a.kind,{}).get("winds",{}),true)
	mild=fierce
	d=mild
	count={"saw":0,"glide":0,"lunge":0,"caught":0,"climbed":0}

func out_of_reach(q)->bool:return q.wet or q.resting() and q.global_position.y-g.world.ground(a.here).y>.5

func tick(dt:float)->bool:
	if doing=="":
		if a.herd.quarry.is_empty() or a.pen!=null:return false
		look-=dt
		if look>0.:return false
		look=.12
		return notice()
	if not is_instance_valid(prey) or prey not in a.herd.quarry or a.going:
		unwind()
		stop(0.)
		return false
	since+=dt
	whole+=dt
	look-=dt
	if look<=0.:
		look=.12
		unseen=0. if sees(prey) else unseen+.12
	a.glance(prey,1.)
	call(doing,dt)
	return doing!=""

# It only has to be seen. Nothing about it has to do anything.
func startle(far:float,q):
	if far>d.near or g.behaviour.elapsed-scared<d.again or q.global_position.y-a.global_position.y>1.3:return
	if far>1.3 and not q.watching(a):return
	scared=g.behaviour.elapsed
	count.saw+=1
	q.frighten(a)

func notice()->bool:
	if a.going or a.chaser!=null or a.now.get("do","") in ["hop","climb","fly"]:return false
	for q in a.herd.quarry:
		if not is_instance_valid(q) or q.kind not in d.what:continue
		var far:float=q.here.distance_to(a.here)
		if far>d.sees or not sees(q):continue
		startle(far,q)
		if g.behaviour.elapsed<bored or a.aloft():continue
		if far<d.spring and not out_of_reach(q) or randf()<d.eager*.12:
			prey=q
			goes=0
			start("rear" if far<d.spring and not out_of_reach(q) else "glide_")
			return true
	return false

func start(what:String):
	doing=what
	since=0.
	if a.now.get("do","")!="hunt":
		whole=0.
		unseen=0.
		a.drop_it()
		a.clear()
	a.now={"do":"hunt","daring":true}
	match what:
		"glide_":
			count.glide+=1
			frozen=0.
		"rear":
			a.words_left=0.
			a.say("cross")
			a.body.play("rear",1.,.10,true)
		"miss":a.body.play("lie",1.,.5)
		"cosy":a.body.play("hug",1.,.3)

# Across the floor while nobody is looking, and not at all while somebody is.
func glide_(dt:float):
	var far:=gap()
	startle(far,prey)
	if unseen>4. or since>26. or far>d.sees*1.4:return stop(6.)
	if out_of_reach(prey):
		if far<3. and (prey.global_position.y-a.global_position.y)<4.5 and prey.resting():return begin_climb()
		return stop(6.)
	if far<d.spring:return start("rear")
	a.face(prey.here-a.here,dt,5.)
	if far>d.spring+.4 and frozen<5. and prey.watching(a):
		frozen+=dt
		a.body.play("look_out",1.,.5)
		return
	frozen=maxf(0.,frozen-dt*.5)
	if not run_to(prey.here,d.glide,dt):return stop(6.)
	a.body.play("walk",1.5,.3)

func rear(dt:float):
	a.face(prey.here-a.here,dt,10.)
	if since<d.rear:return
	if gap()>d.reach*1.25 or out_of_reach(prey) or unseen>.5:return start("glide_")
	# At where it is going to be. There is no changing its mind after that.
	var flat:=Vector2(prey.velocity.x,prey.velocity.z)
	var at:Vector2=prey.here+flat*.16+Vector2.RIGHT.rotated(randf()*TAU)*randf()*d.aim
	from=a.global_position
	to=g.world.ground(a.here+(at-a.here).limit_length(d.reach))+Vector3.UP*clampf(prey.global_position.y-g.world.ground(prey.here).y,0.,.35)
	t=0.
	long=maxf(.12,from.distance_to(to)/d.lunge)
	count.lunge+=1
	start("lunge")
	a.body.play("strike",12./24./long*.8,.03,true)

func lunge(dt:float):
	t=minf(1.,t+dt/long)
	a.global_position=from.lerp(to,t)+Vector3.UP*sin(t*PI)*.10
	if t>.35 and (a.global_position+Vector3.UP*.12).distance_to(prey.heart())<.42 and prey.wrapped(a):
		count.caught+=1
		caught_=true
		angle=atan2(a.global_position.x-prey.global_position.x,a.global_position.z-prey.global_position.z)
		start_=angle
		rise=a.global_position.y-prey.global_position.y
		a.body.play("hug",1.,.15)
		return start("wind")
	if t>=1.:
		goes+=1
		start("miss")

# A moment to take it in, full length on the floor.
func miss(dt:float):
	settle(dt)
	if since<1.5:return
	if goes<d.tries and gap()<d.sees*.6:start("glide_")
	else:stop(d.sulk*.5)

# Round and round and up, with the head coming out at the top.
func wind(dt:float):
	if prey.loose():return slip()
	angle+=dt*ROUND*1.5
	var k:=clampf((angle-start_)/(TURNS*TAU),0.,1.)
	round_it(k)
	if k>=1.:start("cosy")

func round_it(k:float):
	var out:=Vector3(sin(angle),0,cos(angle))
	a.body.up=(out+Vector3.UP*.25).normalized()
	a.global_position=prey.global_position+out*lerpf(SNUG+.03,SNUG,k)+Vector3.UP*lerpf(maxf(0.,rise),.40,k)
	a.rotation.y=angle+PI*.5

# Nose to nose. It has never been happier.
func cosy(dt:float):
	if prey.loose():return slip()
	var want:float=prey.rotation.y
	a.body.up=a.body.up.lerp(Vector3.UP,minf(1.,dt*3.)).normalized()
	var at:Vector3=prey.global_position+Vector3(sin(want),0,cos(want))*.20+Vector3.UP*.44
	a.global_position=a.global_position.lerp(at,minf(1.,dt*3.))
	a.rotation.y=lerp_angle(a.rotation.y,want+PI,minf(1.,dt*4.))
	if since>d.hugs:slip()

func slip():
	unwind()
	a.say("happy")
	start("content")

func unwind():
	caught_=false
	a.body.up=Vector3.UP

func content(dt:float):
	settle(dt)
	a.body.play("taste",1.,.5)
	if since>3.5:stop(d.sulk)

# --- Up something -----------------------------------------------------------

func begin_climb():
	axis=prey.here
	var side:Vector2=(a.here-axis).normalized()
	angle=atan2(side.x,side.y)
	var at=bark(angle,g.world.ground(a.here).y+.12)
	if at==null:return stop(6.)
	foot=Vector2(at.x,at.z)
	rise=0.
	round_=1.
	coming_down=false
	start("base")

# Over to the bottom of it.
func base(dt:float):
	if not prey.resting() or since>5.:return start("glide_")
	if a.here.distance_to(foot)>.5 and run_to(foot,d.glide,dt):
		a.body.play("walk",1.5,.3)
		return
	if a.here.distance_to(foot)>1.1:return stop(6.)
	count.climbed+=1
	start("scale")
	a.body.play("walk",1.2,.3)

# Where the outside of it is, that way and that high. Nothing if there is nothing there.
func bark(way_:float,y:float):
	var out:=Vector3(sin(way_),0,cos(way_))
	var mid:=Vector3(axis.x,y,axis.y)
	for far in [1.1,1.8,2.6]:
		var hit:Dictionary=prey.touch(mid+out*far,mid)
		if hit:return hit.position+out*.045
	return null

func scale(dt:float):
	a.glance(prey,1.)
	var low:float=g.world.ground(a.here).y
	if not coming_down and (not prey.resting() or prey.here.distance_to(axis)>.9 or prey.global_position.y-low<.45 or since>24.):coming_down=true
	var step:float=d.climbs*dt
	rise+=step*(-.9 if coming_down else .62)
	if coming_down and rise<=0.:
		unwind()
		return stop(8.)
	var y:float=low+maxf(.03,rise)
	var was:Vector3=a.global_position
	var at=bark(angle+step*2.2*round_,y)
	if at==null or Vector2(at.x-was.x,at.z-was.z).length()>.55 and since>1.:
		# Nothing to hold on that side, or something in the way. Back round the other.
		round_=-round_
		at=bark(angle,y)
		if at==null:at=Vector3(was.x,y,was.z)
	else:angle+=step*2.2*round_
	var out:Vector3=(at-Vector3(axis.x,at.y,axis.y)).normalized()
	a.body.up=a.body.up.lerp((out+Vector3.UP*.12).normalized(),minf(1.,dt*6.)).normalized()
	a.global_position=was.move_toward(at,maxf(step*2.2,was.distance_to(at)*minf(1.,dt*5.)))
	a.rotation.y=angle+PI*.5*round_
	a.body.play("walk",1.,.3)
	if not coming_down and prey.global_position.y-a.global_position.y<.55:
		# Hello.
		a.say("hello")
		scared=g.behaviour.elapsed
		count.saw+=1
		prey.frighten(a)
		start("summit")

func summit(_dt:float):
	a.body.play("hug",1.,.4)
	if since<5.:return
	coming_down=true
	doing="scale"
	since=0.

func stop(sulk:float):
	unwind()
	if a.global_position.y-g.world.ground(a.here).y>.3:a.global_position=g.world.ground(a.herd.stand(a,a.here))
	super(sulk)

func forget():unwind()
