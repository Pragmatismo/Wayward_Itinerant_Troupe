extends "res://runtime/animals/hunter.gd"
## Goes after things by smell. It does not need to see anything: it finds where something walked and
## goes along that, nose down, until it gets to the end of it. Then it tells everybody. The numbers
## are under tracks in its species file. See guides/animals.md.
##
## The quarry answers to the same things as in hunter.gd, but nobody is frightened of one, so there is
## no frighten. hidden() is whether it is under something and keeping still.
const NOTICE:=.9         # seconds of telling everybody before it sets off
const AFTER:=46.         # all of it together, and then it is time for a sit down
var on:=0                # how far along the trail it has got
var stuck:=0.
var full:=-INF           # not hungry, and so not interested, before this
var supper=null          # something to eat, on the ground
var lane:=0.             # a little to one side, so that several are not all in one place

func setup(animal):
	a=animal
	g=a.g
	mild=a.def.tracks
	fierce=mild
	d=mild.merged(a.herd.temper.get(a.kind,{}).get("tracks",{}),true)
	lane=(hash(a.id)%7-3)*.13
	count={"trails":0,"found":0,"chase":0,"caught":0,"treed":0,"bribed":0,"lost":0}

func tick(dt:float)->bool:
	if doing=="":
		if a.herd.quarry.is_empty():return false
		look-=dt
		if look>0.:return false
		look=.2
		return notice()
	if a.going or a.chaser!=null or doing!="treat" and (not is_instance_valid(prey) or prey not in a.herd.quarry):
		stop(0.)
		return false
	since+=dt
	whole+=dt
	look-=dt
	if look<=0.:
		look=.12
		if is_instance_valid(prey):unseen=0. if sees(prey) else unseen+.12
		if doing not in ["treat","won","puffed","off"] and food():return true
	if doing in ["chase","found","treed"]:a.glance(prey,1.)
	call("call_in" if doing=="in" else doing,dt)
	return doing!=""

# The end of the trail, or as much of it as there still is.
func been()->Array:return a.herd.scent.get(prey,[])

func notice()->bool:
	if a.going or a.chaser!=null or a.alarm>.6 or a.now.get("do","") in ["hop","climb","fly"] or a.aloft():return false
	if a.herd.quarry.is_empty() or food():return doing!=""
	if g.behaviour.elapsed<maxf(bored,full):return false
	var dozing_:bool=a.body.clip in ["sleep","sulk"]
	for q in a.herd.quarry:
		if not is_instance_valid(q) or q.kind not in d.what:continue
		prey=q
		var far:=gap()
		var ahead:=Vector2(sin(a.rotation.y),cos(a.rotation.y)).dot((q.here-a.here).normalized())
		if far<d.sees*(.3 if dozing_ else 1.) and (ahead>.1 or far<1.6) and not hidden() and sees(q):
			start("found")
			return true
		# Something went by here. It was not very long ago, and it was eating something.
		var t:=been()
		for i in range(t.size()-1,-1,-1):
			if t[i][0].distance_to(a.here)<d.nose*(.5 if dozing_ else 1.) and g.behaviour.elapsed-t[i][1]>1.5:
				if randf()<d.eager*.2:
					on=i
					start("trail")
					return true
				break
	prey=null
	return false

# Under a cloth nobody can see it. That is not the same as nobody knowing.
func hidden()->bool:return prey.has_method("hidden") and prey.hidden() and gap()>.9

func start(what:String):
	if doing=="" and what!="treat":whole=0.
	doing=what
	since=0.
	unseen=0.
	stuck=0.
	if a.now.get("do","")!="hunt":
		a.drop_it()
		a.clear()
	a.now={"do":"hunt","daring":true}
	match what:
		"trail":
			count.trails+=1
			a.say("scent")
		"found":
			count.found+=1
			a.body.play("bark",1.,.08,true)
			a.words_left=0.
			a.say("found")
		"chase":
			count.chase+=1
			speed=maxf(speed,1.5)
			plan=0.
		"treed":
			count.treed+=1
			speed=a.def.run*.6
			plan=0.
		"lost":
			count.lost+=1
			a.body.play("sniff",1.3,.2)
		"won":a.body.play("jump_up",1.,.1)
		"puffed":a.body.play("sit",1.,.35)

# --- One thing after another ------------------------------------------------

func trail(dt:float):
	var t:=been()
	if whole>AFTER or t.is_empty():return start("lost")
	if gap()<d.sees and not hidden() and unseen==0. and not out_of_reach(prey):return start("found")
	if out_of_reach(prey) and gap()<2.2:return start("treed")
	if hidden() and gap()<1.1:return start("found")
	# Points are dropped off the front as they go stale.
	while on<t.size() and t[on][0].distance_to(a.here)<.55:
		on+=1
		stuck=0.
	if on>=t.size():return start("treed" if gap()<3. and out_of_reach(prey) else "lost")
	var at:Vector2=t[on][0]
	var by:Vector2=(at-a.here).normalized().orthogonal()*lane
	stuck+=dt
	if stuck>2.5 or not run_to(at+by*minf(1.,at.distance_to(a.here)),d.trail,dt):
		stuck=0.
		on+=3
		if since>.5 and on>=t.size():return start("lost")
	a.body.play("track",clampf(d.trail/a.herd.moves(a.def.body).track.pace,.6,2.4),.18)

func lost(dt:float):
	settle(dt)
	if since<2.6:
		if gap()<d.sees*.8 and unseen==0. and not hidden() and not out_of_reach(prey):start("found")
		return
	stop(randf_range(3.,7.))

func found(dt:float):
	settle(dt)
	a.face(prey.here-a.here,dt,14.)
	if since<NOTICE:return
	start("treed" if out_of_reach(prey) else "chase")

func chase(dt:float):
	if out_of_reach(prey):return start("treed")
	var far:=gap()
	if whole>AFTER or since>d.burst or far>d.sees*2.2:return start("puffed")
	# Gone from sight, but not from anything that matters.
	if unseen>1.1:
		on=maxi(0,been().size()-4)
		return start("trail")
	speed=move_toward(speed,d.dash,dt*11.)
	var flat:=Vector2(prey.velocity.x,prey.velocity.z)
	var side:Vector2=(prey.here-a.here).normalized().orthogonal()*lane*clampf(far-.8,0.,1.6)
	if not run_to(prey.here+flat*.10+side,speed,dt):
		stuck+=dt
		if stuck>.6:return start("treed")
	else:stuck=0.
	a.body.play("dash",clampf(speed/a.herd.moves(a.def.body).dash.pace,.5,1.7),.1)
	if since>.25 and far<d.grab and absf(prey.global_position.y-a.global_position.y)<.5 and unseen==0.:
		var way:=Vector3(prey.here.x-a.here.x,0,prey.here.y-a.here.y).normalized()
		if prey.tumble(a,way):
			count.caught+=1
			speed=1.2
			start("won")

# It has no idea what it would have done next.
func won(dt:float):
	settle(dt)
	a.face(prey.here-a.here,dt,8.)
	if since>1.2 and gap()>1.2 and since<3.:
		run_to(prey.here,1.4,dt)
		a.body.play("trot",1.1,.15)
	elif since>1.2:a.body.play("wag" if since<3.4 else "sit",1.,.2)
	if since>5.:stop(d.sulk)

func puffed(dt:float):
	settle(dt)
	if since>3.5:stop(d.sulk*.4)

# At the bottom of whatever it is up. All round it, if there are enough of them.
func treed(dt:float):
	if not out_of_reach(prey) and since>.6:return start("chase" if unseen<.5 else "trail")
	if since>d.stays or gap()>d.sees*1.4:return stop(d.sulk*.5)
	var round_:=Vector2.RIGHT.rotated((hash(a.id)%12)*TAU/12.)*1.05
	if since<5. and speed>0. and a.here.distance_to(prey.here+round_)>.4:
		if run_to(prey.here+round_,speed,dt):
			a.body.play("run",clampf(speed/a.herd.moves(a.def.body).run.pace,.5,2.),.12)
			return
		speed=0.
	settle(dt)
	a.face(prey.here-a.here,dt,6.)
	var beat:=fmod(since+(hash(a.id)%10)*.31,5.2)
	a.body.play("bay" if beat<2.6 else "sit",1.,.25)

# --- And all of that is forgotten -------------------------------------------------

# Anything it eats, on the ground and in reach of its nose.
func food()->bool:
	if g.behaviour.elapsed<full:return false
	var best=null
	for o in g.world.objects.values():
		if not o.prop or o.at.distance_to(a.here)>d.supper or not is_instance_valid(o.node) or not a.herd.edible(o.f.model,a) or absf(o.node.global_position.y-g.world.ground(o.at).y)>a.def.jumps:continue
		# One each, if there is enough to go round.
		if a.herd.list.any(func(b):return b!=a and b.hunt!=null and b.hunt.get("supper")==o.f.id):continue
		if best==null or o.at.distance_to(a.here)<best.at.distance_to(a.here):best=o
	if best==null:return false
	supper=best.f.id
	if prey==null:prey=a.herd.quarry[0]
	start("treat")
	return true

func treat(dt:float):
	var o=g.world.objects.get(supper)
	if o==null or not is_instance_valid(o.node):
		# Another one had it.
		supper=null
		if a.body.clip=="eat":
			full=g.behaviour.elapsed+d.full
			a.say("fed")
			a.hunger=0.
			stop(d.full)
			a.act("roll_over") if randf()<.5 else a.rest("wag",2.)
			a.rest("lie",randf_range(6.,12.))
		else:stop(0.)
		return
	if since>12.:
		supper=null
		return stop(4.)
	if o.at.distance_to(a.here)>.42 and a.body.clip!="eat":
		if run_to(o.at,d.dash*.8,dt):
			a.body.play("run",1.3,.12)
			return
		supper=null
		return stop(3.)
	settle(dt)
	if a.body.clip!="eat":
		since=0.
		count.bribed+=1
		a.body.play("eat",1.,.15)
	a.face(o.at-a.here,dt,8.)
	if since>2.6:
		g.world.remove_prop(o)
		a.herd.count.fed+=1

func forget():supper=null
