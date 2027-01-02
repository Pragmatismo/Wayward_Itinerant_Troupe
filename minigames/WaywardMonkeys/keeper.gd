extends RefCounted
## One person who is after the monkey with a net. They run it down, swing at where it is about to
## be and look foolish when they miss. Who does this, and where, is in posse.gd. Their numbers are
## in chasers.json. The clips are made by assets_3d/source/generators/catch_net.py.
##
## doing is "" when they are getting on with their day, and otherwise one of the functions here.
## Metres and seconds. While it is not "" nothing else in the game moves them.
const FPS:=24.
const FREE:=6.           # presses of the jump button to wriggle out of somebody's hands
const PICK_UP:=9.        # how fast they get going
const STOP:=16.
const TURN:=9.
const ARMS:=1.62         # the hoop comes down this far in front of them
const NET:=.40           # near enough to the middle of the hoop to be in it
const FEET:=.95          # nearer than this, they mop round their own feet with it
const THROW:=1.2         # this much faster still, for the last bit
const TALLEST:=2.5       # nobody can reach any higher, even jumping
# How each swing goes: the clip, when it stops following you, how far the hoop is from them, and
# how much further they can throw themselves.
const SWINGS:={
	"slam":{"clip":"net_slam","aim":11,"reach":1.60,"lunge":1.1},
	"scoop":{"clip":"net_scoop","aim":9,"reach":1.58,"lunge":1.2},
	"swipe":{"clip":"net_swipe","aim":9,"reach":1.55,"lunge":1.0},
	"high":{"clip":"net_high","aim":9,"reach":1.25,"lunge":.8},
	"feet":{"clip":"net_feet","aim":3,"reach":.76,"lunge":.45},
	"dive":{"clip":"net_dive","aim":7,"reach":1.92,"lunge":2.1}}
const Net=preload("res://net.gd")
var g
var posse
var p                    # the person
var d:={}                # what chasers.json says about them, and under what
var rule:=""
var doing:=""
var since:=0.
var clip:={}
var key:=""
var clock:=0.
var old:=[]              # how they were standing when the last clip ended
var easing:=0.
var speed:=0.
# Long legs. In a straight line people get faster and faster, and end up faster than any monkey.
# What they cannot do at that speed is turn, or keep it up.
var gait:=0.             # 0 to 1, how far into their stride they are
var wind:=1.             # and how much puff is left
var carried:=0.          # how fast they were going when they made a grab for it
var facing:=Vector2.DOWN
var path:=PackedVector2Array()
var step:=0
var plan:=0.
var rest:=0.             # before the next swing
var swing:=""
var lunge:=0.
var aimed:=false
var hoop_was:=Vector3.INF
var bag                  # net.gd
var shut:=0.             # nothing seen of it for this long
var last:=Vector2.ZERO   # where it was seen last
var beats:=0             # places looked in since
var stuck:=0.
var talk:=0.
var bored:=-INF         # not interested again before this
var doubt:=0.            # has it seen something? 0 to 1
var misses:=0
var freeze:=1.          # before they do anything about one on their head
var pole:=Transform3D()
var target:MeshInstance3D  # where it is about to come down
var fury:=0.             # seconds left of being danced at
var calm:={}             # and what they are like otherwise
var stamped:=-INF
var steam
var armed:=true          # with whatever tool says, until it goes flying
var groping:=0.          # seconds of being blind
var count:={"down":0,"grab":0,"swing":0,"miss":0,"clonk":0,"got":0,"stop":0}

func setup(who,p_,data:Dictionary,id:String):
	posse=who
	g=who.g
	p=p_
	d=data
	rule=id

func here()->Vector2:return p.here
func quarry():return posse.m
func gap()->float:return p.here.distance_to(quarry().here)
func height()->float:return quarry().heart().y-low(p.here)

# The floor they are on, and how they get about on it. warden.gd is on another one.
func low(at:Vector2)->float:return g.world.ground(at).y
func room(at:Vector2)->Vector2:return g.world.routes.safe(at)
func way_to(at:Vector2)->PackedVector2Array:
	var routes=g.world.routes
	if p.here.distance_to(at)<9. and g.spacing.clear_line(routes,p.here,at):return PackedVector2Array([at])
	var out:PackedVector2Array=routes.route(p.here,at,1.4)
	return out if out else routes.route(p.here,routes.safe(at),2.)
func doors():g.world.open_route(p.here,path,step)
func eye()->Vector3:return p.global_position+Vector3.UP*1.55
func busy()->bool:return doing!=""

func sees()->bool:
	# It only looks like a statue.
	if g.folk and quarry().posing>0. and gap()>1.9 and g.folk.decked()<3:return false
	return posse.clear(eye(),quarry().heart())

func say(kind:String,seconds:=1.8):
	var list:Array=d.get("says",{}).get(kind,[])
	if list.is_empty():return
	g.speech.say(p,list.pick_random(),seconds)
	talk=randf_range(2.6,5.)

# --- Starting and stopping --------------------------------------------------

# Whatever they were doing, they are not doing it now.
func take_over()->bool:
	if p.floor_id!=g.map_id or not p.visible or p.asleep or p.swim.phase or g.commute.holds(p) or g.trips.has(p):return false
	leave_job()
	if p.job:return false
	if p.order:g.orders.cancel(p.order)
	if p.chat!=null:p.chat.leave(p)
	g.maintenance.cancel(p)
	g.airing.drop(p)
	p.mind.erase("flow")
	p.mind.erase("chasing")
	p.action={}
	p.gesture={}
	p.direct("Delivery")
	p.driver=self
	p.hand.hide()
	return true

# Up off the sunbed in whatever they had on. They change later, like anybody else.
func leave_job():
	if not p.job:return
	var had:Dictionary=p.job.saved_look if p.job.leader==p and not g.behaviour.undress.has(p.job.doc.asset) else {}
	if had:p.job.saved_look={}
	p.job.finish()
	if had and not p.before_swim:p.before_swim=had

func hand_back():
	doing=""
	cool(99.)
	put_down()
	if not is_instance_valid(p):return
	p.driver=null
	p.gait=""
	p.body.origin.position=Vector3.ZERO
	p.velocity=Vector3.ZERO
	if p.orders=="Delivery":p.direct("Explore")
	p.cooldown=.6
	p.mind.why="Getting back to work"
	p.animate(0.,0.)

func put_down():
	if is_instance_valid(bag):bag.queue_free()
	bag=null
	if is_instance_valid(target):target.queue_free()
	target=null

func start(what:String):
	doing=what
	since=0.

# And it is on their head.
func mount():
	if doing in ["triumph","mounted","blinded","toppled"]:return
	# Some have to put something down first.
	if not busy() and not take_over() and not take_over():return
	if d.get("blinded",false) and armed and not posse.winner:return cover_eyes()
	say("start",1.4)
	put_down()
	play("monkey_shock",1.,.1)
	freeze=randf_range(.8,1.2)
	start("mounted")

func mounted(dt:float):
	if clear_head(dt,false):return
	play("net_grab",1.4,.15)
	start("grab")

# --- Getting one off their head ---------------------------------------------

# Where a monkey is, held out in front.
func paws()->Vector3:
	var rig:Skeleton3D=p.body.rig
	return (rig.global_transform*rig.get_bone_global_pose(rig.find_bone("hand_L")).origin+rig.global_transform*rig.get_bone_global_pose(rig.find_bone("hand_R")).origin)*.5

# It wriggled out.
func slipped():
	play("net_grab",1.4,.15)
	start("grab")

# It sinks in, up go the hands, and then either off with it or, to keep, down in front of them.
# True until that is over, whichever way. Gone before the hands get there and they have nothing.
func clear_head(dt:float,keep:bool)->bool:
	var m=quarry()
	slow(dt)
	if key not in ["monkey_unseat","monkey_off"]:
		if m.people.who!=p:return false
		if since<freeze:
			if key!="monkey_shock":play("monkey_shock",1.,.1)
			return true
		play("monkey_unseat" if keep else "monkey_off",1.,.10)
		return true
	var got:bool=m.scare.stage=="held" and m.scare.keeper==self
	if m.people.who==p and clock>=clip.hits[0]:got=m.scare.hold(self,true)
	if got and clip.has("release") and clock>=clip.release:
		var way:=ahead().rotated(randf_range(-.35,.35))
		m.scare.thrown(Vector3(way.x*4.4,2.5,way.y*4.4))
		threw()
	elif not got and m.people.who!=p and clock<clip.hits[0]:return false
	if over() and m.people.who==p:
		# Slippery. And again.
		freeze=.25
		since=0.
		play("monkey_shock",1.,.1)
	return not over()

func threw():pass

# --- Going over --------------------------------------------------------------------

# Two paws over both eyes. Whatever they do about it with what is in their hand, it does not help.
func cover_eyes():
	put_down()
	say("blind",2.)
	play("net_blind",1.2,.12)
	groping=randf_range(1.5,2.3)
	p.mind.why="Cannot see a thing"
	if g.menu:g.menu.tell("blind","Hold on! It cannot see where it is going",3.,3)
	start("blinded")

func blinded(dt:float):
	if quarry().people.who!=p:
		# That is better. Where is it?
		play("net_grab",1.5,.15)
		return start("grab")
	speed=move_toward(speed,1.7,dt*3.)
	p.rotation.y+=sin(since*5.3)*2.6*dt
	var way:=ahead()
	# Not into the lake.
	if g.world.terrain.depth(p.here+way*.9)>.1:p.rotation.y+=dt*9.
	go(way*speed,dt)
	if since>groping:
		var at:=ahead()
		quarry().scare.thrown(Vector3(at.x*4.6,3.1,at.y*4.6))
		quarry().scare.lucky=3.4
		topple(at,"blind")

# Flat on their face, that way, and whatever they had goes further. True if it counts.
func topple(way:Vector2,how_:="")->bool:
	if doing in ["toppled","triumph","put_back"] or posse.winner==self or not busy() and not take_over():return false
	count.down+=1
	put_down()
	speed=0.
	p.rotation.y=atan2(way.x,way.y)
	p.mind.why="Face down"
	say(how_ if d.get("says",{}).has(how_) else "down",2.)
	play("topple",1.,.08)
	start("toppled")
	return true

func toppled(dt:float):
	go(ahead()*(2.1 if clock>5. and clock<20. else 0.),dt)
	if armed and d.has("tool") and clock>=clip.get("release",5):fling_tool()
	if not over():return
	misses+=1
	rest=.5
	if posse.winner!=null:hand_back()
	elif armed:start("chase")
	else:start("fetch")

func fling_tool():
	var kit:Dictionary=g.World.Cat.entries.get(d.tool,{})
	if kit.is_empty():return
	armed=false
	p.body.without=[d.tool]
	var what:={"asset":d.tool,"variant":kit.variants.keys()[0],"state":""}
	var at:Vector3=g.world.ground(g.world.routes.safe(p.here+ahead().rotated(randf_range(-.35,.35))*randf_range(2.6,3.4)))
	g.animals.toss(g.animals.likeness(what),p.global_position+Vector3.UP*1.4,at,1.1,func():
		var o=quarry().loot.place(what,at,randf()*360.,false)
		# Nobody else's business.
		if o:o.f.belongs=p)
	if g.menu and quarry().loot.fits(what):g.menu.tell("dropped_it","%s has dropped it! Get there first"%p.identity.name.get_slice(" ",0),3.5,3)

# Theirs, or near enough, on the ground somewhere.
func lying():
	if not d.has("tool"):return null
	var best=null
	var most:=18.
	for o in g.world.objects.values():
		if not o.prop or o.f.get("model","")!=d.tool or not is_instance_valid(o.node) or o.f.id in quarry().loot.hoard or o.f.id in quarry().loot.laid:continue
		var far:float=p.here.distance_to(o.at)
		if far<most:
			most=far
			best=o
	return best
func robbed_of_it()->bool:return d.has("tool") and quarry().loot.holding().any(func(w):return w.asset==d.tool)

func fetch(dt:float):
	if key=="snatch_up":
		slow(dt)
		if not armed and clock>=clip.hits[0]:
			var o=lying()
			if o==null or o.at.distance_to(p.here)>1.1:return start("bereft")
			g.world.remove_prop(o)
			if g.solid.made.has(o.f.id):g.solid.forget(o.f.id)
			armed=true
			p.body.without=[]
			say("armed",1.8)
		if over():
			play("net_ready",1.,.2)
			start("chase")
		return
	var o=lying()
	# In the air still.
	if o==null and since<1.:return stand(dt)
	if o==null or since>12.:return start("bereft")
	if p.here.distance_to(o.at)<.55:return play("snatch_up",1.3,.1)
	if not run_to(o.at,d.run*.9,dt):
		if p.here.distance_to(o.at)<1.1:play("snatch_up",1.3,.1)
		else:start("bereft")
		return
	barehanded()

# Nothing to do it with. They can still say what they think, from a safe distance.
func bereft(dt:float):
	if lying()!=null:return start("fetch")
	var m=quarry()
	if talk<=0.:say("unarmed",2.2)
	if since>9. or posse.over(self) and not robbed_of_it() or shut>4. or gap()>16.:
		bored=g.behaviour.elapsed+d.get("sulk",12.)*1.5
		return hand_back()
	if gap()>2.8:
		run_to(m.here,d.run*.85,dt)
		return barehanded()
	slow(dt)
	face(m.here-p.here,dt,7.)
	if speed<.3:play("monkey_tell_off",1.,.2)

func stand(dt:float):
	slow(dt)
	play("idle",1.,.2)

func barehanded():
	play("run" if speed>2. else "walk" if speed>.25 else "idle",1.)
	if key=="run":clip.rate=clampf(speed/3.8,.6,1.75)
	elif key=="walk":clip.rate=clampf(speed/1.5,.6,1.6)

# There is a monkey.
func alert()->bool:
	if not armed:
		if busy():return false
		if lying()==null and not robbed_of_it() or not take_over():return false
		last=quarry().here
		p.mind.why="Wants it back"
		start("fetch" if lying()!=null else "bereft")
		return true
	if busy():
		if doing in ["stay_out","away","search","called"]:
			start("chase")
			shut=0.
			last=quarry().here
			return true
		return false
	if not take_over():return false
	count.grab+=1
	misses=0
	shut=0.
	beats=0
	last=quarry().here
	p.mind.why="Monkey!"
	g.behaviour.log_event(p,"Went after a monkey")
	say("start",1.6)
	play("net_grab",d.get("startled",1.25),0.)
	start("grab")
	return true

# Somebody else is shouting about one.
func called(at:Vector2)->bool:
	if not armed or busy() or not take_over():return false
	last=at
	beats=0
	misses=0
	p.mind.why="Somebody shouted monkey"
	say("called",2.)
	play("net_grab",1.2,0.)
	start("grab")
	shut=9.
	return true

# --- What they look like ----------------------------------------------------

# With something shorter than a net it all goes differently: clips says what to do instead of each
# net_ one, and swings what is not the same about a swing.
func look_of(what:String)->Dictionary:return posse.clip(p,d.get("clips",{}).get(what,what))
func how(what:String)->Dictionary:return SWINGS[what].merged(d.get("swings",{}).get(what,{}),true)

func play(what:String,rate:=1.,ease_:=.14):
	if key==what and clip.get("loop",false):return
	if clip and ease_>0.:
		old.clear()
		var rig:Skeleton3D=p.body.rig
		for i in rig.get_bone_count():old.append([rig.get_bone_pose_rotation(i),rig.get_bone_pose_position(i)])
		easing=ease_
	key=what
	clip=look_of(what).duplicate()
	clip.rate=rate
	clip.ease=maxf(ease_,.01)
	clock=0.

func over()->bool:return clip.is_empty() or not clip.get("loop",false) and clock>=clip.frames-1.

func draw(dt:float):
	if clip.is_empty():return
	clock+=dt*clip.fps*clip.rate
	var f:float=fmod(clock,clip.frames) if clip.get("loop",false) else minf(clock,clip.frames-1.)
	p.pending_pose=null
	p.body.pose(clip,f)
	if easing>0.:
		easing-=dt
		var w:=clampf(easing/clip.ease,0.,1.)
		w=w*w*(3.-2.*w)
		var rig:Skeleton3D=p.body.rig
		for i in old.size():
			rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(old[i][0],w))
			rig.set_bone_pose_position(i,rig.get_bone_pose_position(i).lerp(old[i][1],w))
	hold(dt)

func hold(dt:float):
	if p.body.items.is_empty() or not key.begins_with("net_"):return
	pole=p.body.items[0].global_transform
	# Not out from behind their back yet, or put away again.
	if pole.origin.y<p.global_position.y-3.:return put_down()
	if d.has("tool"):return
	if bag==null:
		bag=Net.new()
		g.add_child(bag)
		bag.setup(g)
	bag.follow(pole,dt)

# The shadow of a net, growing. Half a second is plenty if you are looking down.
func shadow(at:Vector2,how:float):
	if target==null:
		target=MeshInstance3D.new()
		var ring:=TorusMesh.new()
		ring.inner_radius=.27
		ring.outer_radius=.33
		ring.rings=28
		ring.ring_segments=4
		var ink:=StandardMaterial3D.new()
		ink.albedo_color=Color(.30,.04,.02,.75)
		ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material=ink
		target.mesh=ring
		target.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(target)
	target.show()
	target.scale=Vector3(1.9-.9*how,.05,1.9-.9*how)
	target.global_position=Vector3(at.x,low(at)+.02,at.y)

func hoop()->Vector3:return pole*Vector3(0,d.get("tip",Net.MIDDLE),0)

# --- Every step, instead of whatever else they would be doing ------------------

func drive(_who,dt:float)->bool:
	cool(dt)
	if doing=="":return false
	since+=dt
	rest-=dt
	if target!=null:target.hide()
	talk-=dt
	shut=0. if sees() else shut+dt
	if shut==0.:last=quarry().here
	call(doing,dt)
	if doing=="":return true
	if g.cam.global_position.distance_squared_to(p.global_position)<2500.:draw(dt)
	else:clock+=dt*clip.get("fps",FPS)*clip.get("rate",1.)
	return true

# Along the ground, sliding along whatever is in the way.
func go(v:Vector2,dt:float):
	p.velocity=Vector3(v.x,p.velocity.y-18.*dt,v.y)
	p.move_and_slide()
	if p.is_on_floor():p.velocity.y=0.
	p.settled_at=Vector3.INF
	var real:=Vector2(p.get_real_velocity().x,p.get_real_velocity().z).length()
	stuck=stuck+dt if v.length()>1. and real<v.length()*.25 else maxf(0.,stuck-dt*2.)

func face(way:Vector2,dt:float,how:=TURN):
	if way.length()<.01:return
	facing=way.normalized()
	p.rotation.y=lerp_angle(p.rotation.y,atan2(way.x,way.y),minf(1.,dt*how))

func ahead()->Vector2:return Vector2(sin(p.rotation.y),cos(p.rotation.y))

func slow(dt:float):
	speed=move_toward(speed,0.,dt*STOP)
	go(ahead()*speed,dt)

# Straight there if there is nothing in the way, and otherwise by the route anybody would take.
func run_to(at:Vector2,fast:float,dt:float,hot:=false)->bool:
	plan-=dt
	if plan<=0. or step>=path.size():
		plan=.22
		path=way_to(at)
		if path.size()>1:plan=.4
		step=0
	while step<path.size() and p.here.distance_to(path[step])<.16:step+=1
	if step>=path.size():
		speed=move_toward(speed,0.,dt*STOP)
		go(ahead()*speed,dt)
		return false
	doors()
	var way:Vector2=path[step]-p.here
	if hot:fast=stretch(way,fast,dt)
	else:gait=maxf(0.,gait-dt*2.)
	# Flat out, they go where they are facing, and come round in a curve.
	face(way,dt,lerpf(12.,float(d.get("turns",3.2)),gait))
	speed=move_toward(speed,fast,dt*(PICK_UP if speed>fast else lerpf(PICK_UP,3.2,gait)))
	go((way.normalized().lerp(ahead(),gait)).normalized()*speed,dt)
	if stuck>.7:
		stuck=0.
		plan=0.
		# Wedged. Edge back to somewhere there is room.
		var q:=room(p.here)
		if q.distance_to(p.here)<1.2:p.position=Vector3(q.x,low(q)+.02,q.y)
	return true

# How fast they can go now, given which way they have to go next.
func stretch(way:Vector2,fast:float,dt:float)->float:
	var top:=maxf(fast,float(d.get("sprint",0.)))
	if top<=fast:return fast
	var straight:=ahead().dot(way.normalized())
	if wind<=0. or straight<.90 or stuck>.1:gait=maxf(0.,gait-dt*(2.2 if straight>.6 else 5.))
	elif speed>fast*.85:gait=minf(1.,gait+dt/float(d.get("gathers",1.)))
	wind=clampf(wind-dt*gait/float(d.get("wind",4.)),-.35,1.) if gait>.5 else minf(1.,wind+dt*.16)
	# Hands on knees, nearly.
	return lerpf(fast*(.82 if wind<=0. else 1.),top,gait)

func stride():
	if speed>2.:play("net_run",1.)
	elif speed>.25:play("net_walk",1.)
	else:play("net_ready",1.)
	if key=="net_run":clip.rate=clampf(speed/3.8,.6,1.75)
	elif key=="net_walk":clip.rate=clampf(speed/1.5,.6,1.6)

# --- One thing after another ------------------------------------------------

func grab(dt:float):
	slow(dt)
	face(quarry().here-p.here if shut<5. else last-p.here,dt,8.)
	if over():start("chase" if shut<5. else "called_")

func chase(dt:float):
	if posse.over(self):return stop_here()
	if shut>d.get("loses",2.6):
		beats=0
		return start("search")
	var m=quarry()
	var high:=height()
	var far:=gap()
	if high>TALLEST and far<2.2 and m.resting():return start("treed")
	if talk<=0.:say("chase")
	# Not right on top of it, or there is no room to swing.
	var close:float=.9 if high<1.6 else .7
	# Under their feet. They do not need room for that one.
	if far<FEET and high<.75 and rest<=0. and shut<.3:return wind_up("feet")
	if far<close:
		speed=move_toward(speed,0.,dt*STOP)
		face(m.here-p.here,dt)
		go(-ahead()*.6,dt)
	else:run_to(m.here if shut<.5 else last,d.run,dt,far>1.2)
	stride()
	if rest>0. or shut>.15 or m.wet and far>2.4:return
	var in_front:=ahead().dot((m.here-p.here).normalized())
	if in_front<.6:return
	var what:=choose(far,high)
	if what:wind_up(what)

# Which swing would get it from here, if any.
func choose(far:float,high:float)->String:
	if high>TALLEST:return ""
	var can:=[]
	if high>1.35:can=["high"]
	elif high>.6:can=["swipe","slam","swipe"]
	else:can=["scoop","slam","scoop"]
	var what:String=can.pick_random()
	var s:Dictionary=how(what)
	var m=quarry()
	var flat:=Vector2(m.velocity.x,m.velocity.z)
	if gait>.4 and m.pace>2.:
		# At a run it is a matter of timing. Not until this one would get there.
		if high<.8 and can_reach("dive",flat) and not can_reach(what,flat) and randf()<d.get("dives",0.)*.0008:return "dive"
		return what if can_reach(what,flat) else ""
	# Where it will be by then.
	var then:float=p.here.distance_to(m.here+flat*.45)
	if then<s.reach+s.lunge*.8 and far<3.4:return what
	# Everything they have, but only once they have worked up to it, or it has stopped.
	if high<.8 and far>1.9 and then<3.3 and speed>2.5 and (gait>.6 or m.pace<2.) and randf()<d.get("dives",0.)*.02:return "dive"
	return ""

# Would the hoop and the monkey be in the same place at the end of it, going as they both are?
func can_reach(what:String,flat:Vector2)->bool:
	var s:Dictionary=how(what)
	var fps:float=FPS*d.get("quick",1.)
	var pace_:=speed*gait
	var meet:float=(20. if what=="dive" else look_of(s.clip).hits[0]+2.)/fps
	var off:float=s.aim/fps
	return p.here.distance_to(quarry().here+flat*meet)<s.reach+pace_*.95*off+(pace_+THROW)*(meet-off)+.05

func wind_up(what:String):
	swing=what
	aimed=false
	carried=speed*gait
	hoop_was=Vector3.INF
	count.swing+=1
	play(how(what).clip,d.get("quick",1.),.10)
	if what=="dive" or randf()<.4:say("swing",1.1)
	start("strike")

func strike(dt:float):
	var s:Dictionary=how(swing)
	var m=quarry()
	var hits:Array=clip.hits
	# On the run it all has to come together a good deal sooner.
	var ends:float=20. if swing=="dive" and carried>2. else hits[0]+2. if carried>2. else hits[1]-(8. if swing=="dive" else 3.)
	if not aimed:
		# Still following it round.
		var left:float=(hits[0]+2.-clock)/(clip.fps*clip.rate)
		var flat:=Vector2(m.velocity.x,m.velocity.z)
		var at:Vector2=m.here+flat*maxf(0.,left)*(1. if carried>2. else float(d.get("lead",.8)))
		face(at-p.here,dt,11. if swing!="feet" else 22.)
		speed=move_toward(speed,maxf(1.6,carried*.95),dt*STOP)
		go(ahead()*speed,dt)
		if clock>=s.aim:
			aimed=true
			var room:float=p.here.distance_to(at)-s.reach
			lunge=clampf(room,-.75 if swing!="feet" else -.45,s.lunge if carried<=2. else (carried+THROW)*(ends-s.aim)/(clip.fps*clip.rate))
			gait=0.
	elif clock<ends:
		# And now they are committed.
		var time:float=(ends-s.aim)/(clip.fps*clip.rate)
		go(ahead()*lunge/time,dt)
	else:
		# And however long it takes to stop.
		speed=0.
		carried=move_toward(carried,0.,dt*16.)
		go(ahead()*carried,dt)
	if swing in ["slam","dive"] and clock<hits[0]+2.:
		var out:float=s.reach
		shadow(p.here+ahead()*(out+(maxf(0.,p.here.distance_to(m.here)-out) if not aimed else maxf(0.,lunge*(1.-clampf((clock-s.aim)/6.,0.,1.))))),clampf(clock/(hits[0]+2.),0.,1.))
	if clock>=hits[0] and clock<=hits[1]:
		if feel():return
	if over():
		count.miss+=1
		misses+=1
		rest=randf_range(.15,.55)
		speed=0.
		if randf()<d.get("peers",.35) and gap()>1.6:
			play("net_empty",1.25,.2)
			say("miss")
			start("empty")
		else:start("chase")

# Is it in there? The hoop is wherever the last pose left it, so what you see is what you get.
func feel()->bool:
	var now:=hoop()
	var from:=hoop_was if hoop_was.is_finite() else now
	hoop_was=now
	if now.distance_to(from)>1.5:from=now
	var m=quarry()
	var heart:Vector3=m.heart()
	var bag_:=now-pole.basis.orthonormalized().z*.16
	for q in [Geometry3D.get_closest_point_to_segment(heart,from,now),Geometry3D.get_closest_point_to_segment(heart,now,bag_)]:
		if d.has("tool"):
			if q.distance_to(heart)<NET+.06 and posse.clear(heart,q) and not posse.walled(p.global_position+Vector3.UP*.9,heart) and m.scare.batted(self,ahead()):
				if d.get("scatters",false):m.scare.drop_everything(Vector3(ahead().x,0,ahead().y))
				return swept()
		elif q.distance_to(heart)<NET and posse.clear(heart,q) and not posse.walled(p.global_position+Vector3.UP*.9,heart) and m.net(self):
			count.got+=1
			posse.got(self)
			return true
	# A table does not go into a net.
	if from!=now and now.y>low(Vector2(now.x,now.z))+.22:
		var hit:Dictionary=posse.ray(from,now)
		if hit and absf(hit.normal.dot((now-from).normalized()))>.5:
			count.clonk+=1
			g.speech.say(p,["CLONK","CLANG","DONK"].pick_random(),1.)
			start("clonk")
			return true
	return false

# With a broom there is nothing to put it in. It goes a good way, though, and what was theirs is
# theirs again.
func swept()->bool:
	count.got+=1
	misses=0
	rest=.9
	say("hit",1.8)
	start("follow_through")
	return true

func follow_through(dt:float):
	slow(dt)
	if since<.7 and not over():return
	if posse.over(self):stop_here()
	else:start("chase")

# Rings right up to the elbows.
func clonk(dt:float):
	clip.rate=0.
	speed=0.
	go(-ahead()*(.8 if since<.12 else 0.),dt)
	p.body.origin.position.x=sin(since*90.)*.012*maxf(0.,1.-since*2.)
	if since>.5:
		p.body.origin.position=Vector3.ZERO
		rest=.4
		misses+=1
		play("net_ready",1.,.35)
		start("chase")

func empty(dt:float):
	slow(dt)
	if posse.over(self):return stop_here()
	if over() or gap()<1.5 and since>.8:start("chase")

# It is up there, and they are down here.
func treed(dt:float):
	if posse.over(self):return stop_here()
	var m=quarry()
	slow(dt)
	face(m.here-p.here,dt,6.)
	if gap()>2.6 or height()<TALLEST-.1:return start("chase")
	if talk<=0.:say("treed",2.2)
	if key not in ["net_poke","net_shake","net_ready"] or over():play(["net_poke","net_poke","net_shake"].pick_random())
	# It is not coming down, and there is dinner to think about.
	if since>d.get("waits",14.):
		say("bored",2.4)
		give_up()

func search(dt:float):
	if posse.over(self):return stop_here()
	if shut<.1 and gap()<d.get("sees",12.):
		say("found",1.2)
		return start("chase")
	if key=="net_search" and not over():
		slow(dt)
		return
	if key=="net_search":
		beats+=1
		if beats>=int(d.get("looks",1)):
			say("lost",2.4)
			return give_up()
		# Somewhere near by that they have not looked.
		for i in 12:
			var q:=room(last+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(2.5,7.))
			if posse.allowed(self,q):
				last=q
				break
		play("net_ready",1.,.2)
	if since>12. or p.here.distance_to(last)<.7 or not run_to(last,d.run*(.9 if beats==0 else .5),dt):
		since=0.
		play("net_search",1.15,.2)
		return
	stride()

# On the way to where the shouting is.
func called_(dt:float):
	if posse.over(self):return stop_here()
	if shut<.1 and gap()<d.get("sees",12.):
		say("start",1.6)
		return start("chase")
	if since>30. or p.here.distance_to(last)<1.2 or not run_to(last,d.run*.95,dt):
		beats=0
		return start("search")
	stride()

# As far as they go. And stay out!
func stop_here():
	count.stop+=1
	say("out",2.6)
	play("net_shake",1.1,.2)
	start("stay_out")

func give_up():
	bored=g.behaviour.elapsed+d.get("sulk",12.)
	play("net_away",1.1,.2)
	start("away")

func stay_out(dt:float):
	slow(dt)
	face(quarry().here-p.here,dt,7.)
	if not posse.over(self) and shut<1.:return start("chase")
	if over():
		play("net_away",1.1,.2)
		start("away")

func away(dt:float):
	slow(dt)
	if over():hand_back()

# Look at that. Look at it! It is in the net!
func triumph(dt:float):
	slow(dt)
	if bag!=null:bag.full=move_toward(bag.full,1.,dt*7.)

# Here is where it lives, and here is where it stays.
func tip_out(at:Vector2):
	p.position=g.world.ground(at)+Vector3.UP*.02
	facing=(quarry().here-at).normalized()
	p.rotation.y=atan2(facing.x,facing.y)
	put_down()
	speed=0.
	bored=g.behaviour.elapsed+d.get("sulk",12.)
	play("net_shake",1.,0.)
	start("put_back")

func put_back(dt:float):
	slow(dt)
	if key=="net_shake" and since>1.2 and talk<9.:
		say("out",2.4)
		talk=99.
	if over():
		talk=0.
		play("net_away",1.1,.2)
		start("away")

# Somebody else got it.
# --- It is dancing at them ---------------------------------------------------

const TEMPER:=9.         # seconds of it
const STAMPS:=20.        # and no more often than that do they stop to have it
# Anybody who is after it, and can see that. Faster, longer and wilder, until they have calmed down.
# True if that is news to them.
func enrage()->bool:
	if doing not in ["chase","after","treed","search","called_","stay_out"] or shut>.3:return false
	if fury>0.:
		fury=TEMPER
		return false
	fury=TEMPER
	calm=d
	d=d.merged(enraged(),true)
	wind=1.
	rest=0.
	steam=puffs()
	p.body.rig.add_child(steam)
	if since_stamp()>STAMPS and gap()>1.8:
		stamped=g.behaviour.elapsed
		g.speech.say(p,d.get("says",{}).get("danced",posse.rules.get("words",{}).get("danced",["Right!"])).pick_random(),2.2)
		tantrum()
		start("seething")
	return true

func since_stamp()->float:return g.behaviour.elapsed-stamped
func enraged()->Dictionary:return {"run":float(d.get("run",4.))*1.1,"sprint":float(d.get("sprint",5.8))*1.08,"wind":float(d.get("wind",4.))*1.7,"gathers":float(d.get("gathers",1.))*.8,"quick":float(d.get("quick",1.))*1.1,"lead":float(d.get("lead",.8))*1.45,"dives":float(d.get("dives",0.))*1.6,"waits":float(d.get("waits",14.))*1.6,"loses":float(d.get("loses",3.))*1.5}

# A foot is stamped. Then back to it.
func seething(dt:float):
	slow(dt)
	face(quarry().here-p.here,dt,9.)
	if since>.85 or gap()<1.2:resume()
func resume():start("chase")
func tantrum():play("net_shake",1.6,.10)

func cool(dt:float):
	if fury<=0.:return
	fury-=dt
	if fury>0. and doing:return
	fury=0.
	d=calm
	if is_instance_valid(steam):steam.queue_free()

# Out of both ears.
func puffs()->Node3D:
	var both:=BoneAttachment3D.new()
	both.bone_name="head"
	for side in [-1.,1.]:
		var s:=CPUParticles3D.new()
		var ball:=SphereMesh.new()
		ball.radius=.035
		ball.height=.07
		ball.radial_segments=8
		ball.rings=4
		var white:=StandardMaterial3D.new()
		white.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		white.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		white.vertex_color_use_as_albedo=true
		ball.material=white
		s.mesh=ball
		s.amount=9
		s.lifetime=.55
		s.direction=Vector3(side,.35,0)
		s.spread=14.
		s.initial_velocity_min=.9
		s.initial_velocity_max=1.3
		s.damping_min=1.5
		s.damping_max=2.
		s.gravity=Vector3(0,1.,0)
		var grows:=Curve.new()
		grows.add_point(Vector2(0,.4))
		grows.add_point(Vector2(1,1.5))
		s.scale_amount_curve=grows
		var fades:=Gradient.new()
		fades.colors=PackedColorArray([Color(1,1,1,.85),Color(1,1,1,0)])
		s.color_ramp=fades
		s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		both.add_child(s)
		s.position=Vector3(side*.10,.09,0)
	return both

func applaud(dt:float):
	slow(dt)
	face(quarry().here-p.here,dt,5.)
	if since<.1:play("net_ready",1.,.2)
