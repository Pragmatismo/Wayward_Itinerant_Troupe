extends Node3D
## One animal. It has a short list of things to do next, a picture of who is about, and a nose
## for trouble. Everything it decides comes from the numbers in its species file.
const Creature=preload("res://runtime/animals/creature.gd")
const Hunter=preload("res://runtime/animals/hunter.gd")
const Swooper=preload("res://runtime/animals/swooper.gd")
const Tracker=preload("res://runtime/animals/tracker.gd")
const Winder=preload("res://runtime/animals/winder.gd")
const Herder=preload("res://runtime/animals/herder.gd")
const Paddler=preload("res://runtime/animals/paddler.gd")
const Lurker=preload("res://runtime/animals/lurker.gd")
const Serpent=preload("res://runtime/animals/serpent.gd")
const Dance=preload("res://runtime/animals/dance.gd")
const WARY=.62           # share of its comfortable distance at which it stops staring and goes
const TRAVEL=["walk","trot","run","skitter","fly","glide","hover","climb","leap"]
var herd                 # animals.gd
var g
var id:=""
var def:={}
var kind:=""
var title:=""            # its own name, if it has one
var traits:={}
var body:=Creature.new()
var todo:=[]             # what it is in the middle of, first thing first
var now:={}
var home:={}             # {"at","area","node"}: where a pet or a resident lives
var pen=null             # what it is shut up in. See cages.gd
var loose:=-INF          # hotel minute it got out of it
var idle_left:=0.
var visitor:=false
var leaves:=INF          # hotel minutes
var going:=false         # on its way out, for good
var alarm:=0.
var scared_of=null
var lost:=0              # times it has failed to find the way out
var pest:=0.             # how much of a nuisance it has made of itself
var hunger:=.4
var cooldown:=0.
var senses:=0.
var met:={}               # person -> when it last went over for a look
var looking:=0.          # seconds left of whoever it is looking at
var chaser=null          # somebody sent to see it off
var tired:=0.
var hunt=null            # hunter.gd or swooper.gd, if it is that sort of animal
var heard_of:=""         # the clip it was in the middle of a moment ago
var told:=-INF           # when it last gave somebody away
var watchful:=0.
var words:=""
var words_left:=0.
var tag:=Label3D.new()
var here:Vector2:
	get:return Vector2(global_position.x,global_position.z)

func trait_(key:String)->float:return traits.get(key,def.get(key,0.))
func flies()->bool:return def.has("fly")
func climbs()->bool:return def.has("climbs")
func hunting()->bool:return hunt!=null and hunt.doing!=""
func busy()->bool:return now.get("do","") in ["go","climb","hop","fly"]
func name_()->String:return title if title else def.shown_as
func size_()->float:return def.get("size",1.)*traits.get("size",1.)

func setup(owner_,species:String,coat:="",called:="")->bool:
	herd=owner_
	g=herd.g
	def=herd.species[species]
	kind=species
	title=called
	id="%s%d"%[species,herd.serial]
	herd.serial+=1
	for key in ["cute","majestic","scary","timid","friendly","mischief"]:traits[key]=clampf(def.get(key,0)+randfn(0.,def.get("vary",10)*.6),-100.,100.)
	traits.size=randf_range(.92,1.08)
	# Some have no legs to put one in front of another.
	if def.get("limbless",false):body=Serpent.new()
	add_child(body)
	body.scale=Vector3.ONE*size_()
	if not body.setup(def.body,coat if coat else def.get("coats",Creature.model(def.body).coats).pick_random()):return false
	if def.has("hunts") or def.has("swoops") or def.has("tracks") or def.has("winds") or def.has("works") or def.has("paddles") or def.has("lurks"):
		hunt=Hunter.new() if def.has("hunts") else Paddler.new() if def.has("paddles") else Lurker.new() if def.has("lurks") else Winder.new() if def.has("winds") else Herder.new() if def.has("works") else Swooper.new() if def.has("swoops") else Tracker.new()
		hunt.setup(self)
	add_child(tag)
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.pixel_size=.0026
	tag.font_size=44
	tag.outline_size=12
	tag.modulate=Color("fff4d6")
	tag.outline_modulate=Color("142639")
	tag.position.y=def.get("tall",.62 if def.family!="birds" else .5)
	tag.hide()
	body.play("stand")
	body.advance(0.)
	return true

# Makes whatever noise goes with a clip, without doing the clip. about is what set it off.
func noise(clip:String,about=null):
	var d:Dictionary=def.get("sounds",{}).get(clip,{})
	if d:herd.noises.make(self,d,about)

func say(mood:String):
	var lines:Array=def.get("calls",{}).get(mood,[])
	if lines.is_empty() or words_left>0.:return
	tag.text=lines.pick_random()
	words_left=1.9

# --- What it makes of people ------------------------------------------------

# How near somebody can be before it minds. Sitting still for a while makes all the difference,
# and so does having been good to it before.
func room_for(p)->float:
	if p==chaser:return 7.5
	var still:float=herd.still.get(p,{}).get("for",0.)
	var pace:float=herd.still.get(p,{}).get("pace",0.)
	var far:float=.35+maxf(0.,trait_("timid"))*.068
	far*=1.-clampf(trait_("friendly"),0.,100.)*.0062
	if pace>2.3:far*=1.75
	elif pace>=.25 and pace<.95:far*=.75        # somebody coming up nice and slowly
	elif pace<.25:far*=maxf(.10,exp(-still/38.))
	return far*(1.-.85*herd.trust(self,p))

func look_about():
	var worst=null
	var most:=0.
	for p in herd.about(global_position,8.):
		var d:float=p.here.distance_to(here)
		var up:=absf(p.position.y-global_position.y)
		var r:=room_for(p)
		if up>1.2:r*=.45
		if d>=r:
			# Nobody has done anything, so perhaps they are all right.
			if d<3.6 and alarm<.1:herd.warm(self,p,.0011+.0011*float(herd.still.get(p,{}).get("for",0.)>25.))
			continue
		var v:float=1.-d/r
		if v>most:
			most=v
			worst=p
	if g.traffic and not g.traffic.danger(here,1.4).is_empty() and now.get("do","")!="fly":
		return flee(null)
	if worst==null and def.has("fears") and now.get("do","")!="fly":
		var it=herd.company.dreaded(self)
		if it!=null:return flee(it)
	if worst==null:
		alarm=maxf(0.,alarm-.06)
		return
	# Nothing puts it off its lunch.
	if (now if now else todo[0] if todo else {}).get("daring",false):return
	alarm=minf(1.,alarm+most*.5+.1)
	if now.get("scared",false) and now.do in ["go","fly","climb","hop"]:return
	if now.get("bold",false) and worst!=chaser and most<.8:return
	if most>1.-WARY or worst==chaser or herd.still.get(worst,{}).get("pace",0.)>2.3:flee(worst)
	elif not busy() and not now.get("wary",false):
		# Or makes itself look a great deal bigger.
		if def.has("bluff") and not aloft() and randf()<def.bluff:
			clear()
			herd.company.show(self,worst,true)
			return
		# Keeps an eye on them and edges off.
		var away:Vector2=(here-worst.here).normalized()
		var to:Vector2=herd.stand(self,here+away.rotated(randf_range(-.7,.7))*randf_range(1.2,2.6))
		clear()
		walk_to(to,false,{"wary":true})
		regard(worst)

# Has a look at somebody, and then gets on with things.
func glance(p,seconds:float):
	herd.watching[self]=p
	looking=seconds

func regard(p):
	glance(p,randf_range(2.,5.))

func flee(from):
	scared_of=from
	alarm=1.
	pest=maxf(0.,pest-.05)
	drop_it()
	clear()
	var away:=Vector2.RIGHT.rotated(randf()*TAU)
	if from!=null:away=(here-from.here).normalized() if here!=from.here else away
	if from==chaser and from!=null or herd.still.get(from,{}).get("pace",0.)>2.3:herd.scorn(self,from,.12 if from==chaser else .05)
	if randf()<.45:say("cross")
	if randf()<def.get("screams",0.):noise("call",from)
	if flies():
		var spot=herd.landing(self,here+away*randf_range(12.,22.),true)
		return fly_to(spot,{"scared":true})
	# Up something, if there is something and it is not already on it.
	if climbs() and from!=chaser and randf()<.6:
		var up=herd.perch(self,9.,away)
		if up:return climb_onto(up,true)
	var best=null
	var most:=-INF
	for i in 14:
		var to:Vector2=here+away.rotated(randf_range(-1.25,1.25))*randf_range(4.5,10.)
		var q:Vector2=herd.stand(self,to)
		if q.distance_to(here)<2.:continue
		var v:float=0.
		for p in herd.about(Vector3(q.x,global_position.y,q.y),6.):v-=(6.-p.here.distance_to(q))*(2.5 if p==from else 1.)
		v+=(q-here).normalized().dot(away)*4.+randf()
		if v>most:
			most=v
			best=q
	if best!=null:walk_to(best,true,{"scared":true})

# --- Things to do, one after another -----------------------------------------

func clear():
	todo.clear()
	now={}

func next(step:Dictionary):todo.append(step)

func walk_to(to:Vector2,run:=false,more:={})->bool:
	var path:PackedVector2Array=herd.way(self,here,to)
	if path.is_empty():return false
	todo.append({"do":"go","path":path,"at":0,"run":run}.merged(more))
	return true

func rest(clip:String,seconds:float,more:={}):todo.append({"do":"rest","clip":clip if body.has_clip(clip) else "stand","left":seconds}.merged(more))
# The same, from somewhere it has not got to yet.
func walk_to_from(from:Vector2,to:Vector2,run:=false,more:={})->bool:
	var path:PackedVector2Array=herd.way(self,from,to)
	if path.is_empty():return false
	todo.append({"do":"go","path":path,"at":0,"run":run}.merged(more))
	return true

func act(clip:String,then:=Callable(),more:={}):todo.append({"do":"act","clip":clip,"then":then}.merged(more))
func call_(then:Callable,more:={}):todo.append({"do":"then","then":then}.merged(more))

func hop(to:Vector3,more:={}):todo.append({"do":"hop","to":to}.merged(more))

func fly_to(to,more:={}):
	if to==null:return
	var from:=global_position
	# Under a roof it is a matter of doorways.
	var inside:Array=herd.airway(self,from,to)
	if inside:
		todo.append({"do":"fly","points":inside,"to":to,"speed":0.,"tight":true}.merged(more))
		return
	var gap:=Vector2(to.x-from.x,to.z-from.z)
	var high:float=maxf(from.y,to.y)+clampf(gap.length()*.28,2.2,8.)
	var side:=gap.orthogonal().normalized()*randf_range(-.35,.35)*gap.length()
	var points:=[]
	if gap.length()>7.:points.append(Vector3(from.x+gap.x*.35+side.x,high,from.z+gap.y*.35+side.y))
	for q in more.get("by",[]):points.append(q)
	if gap.length()>4.:points.append(Vector3(from.x+gap.x*.8,lerpf(high,to.y,.45),from.z+gap.y*.8))
	todo.append({"do":"fly","points":points,"to":to,"speed":0.}.merged(more))

func climb_onto(spot:Dictionary,run:=false):
	var foot:Vector2=herd.stand(self,spot.foot)
	var more:={"scared":true} if run else {}
	if flies():return fly_to(spot.top,more)
	if foot.distance_to(here)>.4 and not walk_to(foot,run,more):return
	hop(spot.top,more)
	todo.append({"do":"rest","clip":(["roost"] if body.has_clip("roost") else ["sit","look_out","lie","stand"]).filter(func(c):return body.has_clip(c)).pick_random(),"left":randf_range(14.,50.) if not run else randf_range(8.,20.),"up":true})
	call_(get_down)

func aloft()->bool:return global_position.y-g.world.ground(here).y>.28

func get_down():
	if not aloft():return
	var q:Vector2=herd.stand(self,here+Vector2.RIGHT.rotated(randf()*TAU)*.7)
	if flies() and global_position.y-g.world.ground(here).y>1.2:fly_to(herd.landing(self,here+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(3.,8.)))
	elif flies():
		todo.push_front({"do":"hop","to":g.world.ground(q)})
	else:todo.push_front({"do":"hop","to":g.world.ground(q)})

# --- Every moment -----------------------------------------------------------

func tick(dt:float,draw:bool):
	words_left=maxf(0.,words_left-dt)
	tag.visible=words_left>0.
	senses-=dt
	if def.has("tells") and herd.quarry and hunt==null:watch(dt)
	hunger=minf(1.,hunger+dt*.0012)
	tired=maxf(0.,tired-dt*.4) if chaser==null else tired+dt
	# In a cage there is not a great deal to decide.
	if pen!=null:herd.cages.inside(self,dt)
	var hunting_:bool=pen!=null or hunt!=null and hunt.tick(dt)
	if hunting_:pass
	elif senses<=0.:
		senses=.22+randf()*.08
		if not going or not now.get("last",false):look_about()
	if hunting_:pass
	elif now.is_empty():
		if todo:start(todo.pop_front())
		else:
			cooldown-=dt
			if cooldown<=0.:
				cooldown=.4
				if herd.may_think():herd.decide(self)
			if now.is_empty() and todo.is_empty() and (body.ended or body.clip in TRAVEL):body.play("stand",1.,.3)
	if now and not hunting_:carry_on(dt)
	looking-=dt
	if looking<=0.:herd.watching.erase(self)
	var who=herd.watching.get(self)
	body.gaze=Vector2.ZERO
	if is_instance_valid(who):
		var to:Vector3=body.to_local(who.heart() if who is Node3D and who.has_method("heart") else (who.global_position if who is Node3D else who)+Vector3.UP*1.4)
		var turn:=atan2(to.x,to.z)
		if absf(turn)<1.9:body.gaze=Vector2(clampf(turn,-1.25,1.25),clampf(atan2(to.y-.35,Vector2(to.x,to.z).length()),-.5,.7))
	else:herd.watching.erase(self)
	var was:=body.clock
	var clip:=body.clip
	body.advance(dt,draw)
	if def.has("sounds"):herd.noises.follow(self,was if clip==heard_of else -.01,body.clock)
	heard_of=clip

func start(step:Dictionary):
	now=step
	match step.do:
		"rest":
			if step.has("dance"):Dance.step(body,step.clip,g.behaviour.elapsed*Dance.BPM/60.)
			else:body.play(step.clip,1.,.45)
		"act":body.play(step.clip,1.,.16,true)
		"hop":
			step.from=global_position
			step.t=0.
			var far:float=step.from.distance_to(step.to)
			step.long=clampf(.32+far*.13,.4,.95)
			step.high=maxf(0.,step.to.y-step.from.y)*.12+clampf(far*.16,.12,.5)
			body.play("leap",22./24./step.long if not flies() else 1.2,.1,true)
		"fly":
			step.speed=1.5
			body.play("leap",1.,.08,true)
			if is_equal_approx(step.to.y,g.world.ground(Vector2(step.to.x,step.to.z)).y) and not step.has("last"):step.to=g.world.ground(Vector2(step.to.x,step.to.z))
		"climb":body.play("climb",1.,.2)

# Anything in the quarry that comes too near. See tells in guides/animals.md.
func watch(dt:float):
	watchful-=dt
	if watchful>0.:return
	watchful=.18
	var d:Dictionary=def.tells.merged(herd.temper.get(kind,{}).get("tells",{}),true)
	if g.behaviour.elapsed-told<d.get("every",16.) or going or now.get("do","") in ["fly","hop","climb"]:return
	var dozing:=body.clip=="sleep"
	for q in herd.quarry:
		if not is_instance_valid(q) or q.kind not in d.what:continue
		# Slowly, it might not mind.
		var pace:=Vector2(q.velocity.x,q.velocity.z).length()
		var near:float=d.near*(.55 if pace<1.2 else 1. if pace<4. else 1.5)*(.4 if dozing else 1.)
		if q.global_position.distance_to(global_position)>near or not q.clear(global_position+Vector3.UP*.6*size_(),q.heart()):continue
		told=g.behaviour.elapsed
		if pen!=null:
			body.play("call",1.,.12,true)
			idle_left=3.
			noise("call",q)
			words_left=0.
			say("told")
			return
		herd.company.tell(self,q)
		return

func done():now={}

func face(way:Vector2,dt:float,quick:=9.):
	if way.length_squared()<1e-6:return
	# Anything the size of a sofa takes its time about turning round.
	if def.has("turns"):rotation.y=rotate_toward(rotation.y,atan2(way.x,way.y),dt*def.turns*(1.6 if now.get("run",false) else 1.))
	else:rotation.y=lerp_angle(rotation.y,atan2(way.x,way.y),minf(1.,dt*quick))

func carry_on(dt:float):
	match now.do:
		"go":go(dt)
		"rest":
			now.left-=dt
			if now.has("look") and is_instance_valid(now.look):face(now.look.here-here,dt,4.)
			if now.has("towards"):face(now.towards-here,dt,4.)
			# Side on, to have its back stroked.
			if now.has("side") and is_instance_valid(now.side):face(-Vector2(now.side.here-here).orthogonal(),dt,6.)
			if now.left<=0.:done()
		"act":
			var release:float=herd.moves(def.body).get(now.clip,{}).get("release",-1.)
			if release>=0. and not now.get("let",false) and body.clock>=release:
				now.let=true
				if now.has("release"):now.release.call()
			if body.ended:
				var then:Callable=now.then
				done()
				if then.is_valid():then.call()
		"then":
			var then:Callable=now.then
			done()
			then.call()
		"hop":
			now.t=minf(1.,now.t+dt/now.long)
			var at:Vector3=now.from.lerp(now.to,now.t)
			at.y=lerpf(now.from.y,now.to.y,smoothstep(0.,1.,now.t))+sin(now.t*PI)*now.high
			face(Vector2(now.to.x-now.from.x,now.to.z-now.from.z),dt,14.)
			global_position=at
			if flies() and now.t>.25 and now.t<.8:body.play("hover",1.,.08)
			if now.t>=1.:done()
		"climb":
			# Belly to the wire, straight up or straight down.
			var gap:float=now.to-global_position.y
			var step:float=def.climbs*dt
			body.rotation.x=lerpf(body.rotation.x,-PI*.46,minf(1.,dt*10.))
			body.position.y=.10
			face(now.way,dt,14.)
			global_position.y=move_toward(global_position.y,now.to,step)
			body.play("climb",1. if gap>=0. else -1.,.2)
			if absf(gap)<=step:
				body.rotation.x=0.
				body.position.y=0.
				done()
		"fly":fly(dt)

func go(dt:float):
	var path:PackedVector2Array=now.path
	var speed:float=(def.run if now.run else def.walk)*size_()*(1.+.25*alarm*float(now.run))
	if now.has("speed"):speed=now.speed
	if def.has("wide"):
		# Somebody in the way. It can wait.
		if not now.has("excuse") and herd.hemmed(self):
			now.waited=now.get("waited",0.)+dt
			body.play("stand",1.,.4)
			if now.waited>3.:done()
			return
		# Round first, and then along.
		if now.at<path.size() and path[now.at].distance_to(here)>.05:speed*=clampf(cos(angle_difference(rotation.y,atan2(path[now.at].x-here.x,path[now.at].y-here.y)))*1.25-.25,.0,1.)
		now.pace=move_toward(now.get("pace",0.),speed,dt*2.2)
		speed=now.pace
	if not now.run and herd.blocked(self,path,now.at):
		clear()
		if randf()<.5:say("hello")
		return
	var left:=speed*dt
	var before:=here
	while left>0. and now.at<path.size():
		var gap:Vector2=path[now.at]-here
		if gap.length()<=left:
			left-=gap.length()
			global_position.x=path[now.at].x
			global_position.z=path[now.at].y
			now.at+=1
		else:
			global_position.x+=gap.normalized().x*left
			global_position.z+=gap.normalized().y*left
			left=0.
	global_position.y=lerpf(global_position.y,g.world.ground(here).y,minf(1.,dt*16.))
	face((path[mini(path.size()-1,now.at+1)]-here) if now.at<path.size() else here-before,dt,11.)
	var gaits:Array=def.get("gaits",[.95,1.7])
	var clip:String="run" if speed>gaits[1] and body.has_clip("run") else "trot" if speed>gaits[0] and body.has_clip("trot") else now.get("clip","walk")
	if now.get("clip","")=="run":clip="run"
	body.play(clip,clampf(speed/maxf(.05,herd.moves(def.body)[clip].get("pace",1.)*size_()),.5 if not def.has("wide") else .2,2.2),.16 if not def.has("wide") else .35)
	if now.at>=path.size():
		var last:bool=now.get("last",false)
		done()
		if last:herd.gone(self)

# Banks into its turns, flaps to climb and glides when it can.
func fly(dt:float):
	var landing:bool=now.points.is_empty()
	var goal:Vector3=now.to if landing else now.points[0]
	var gap:=goal-global_position
	var flat:=Vector2(gap.x,gap.z)
	var tight:bool=now.get("tight",false)
	if not landing and flat.length()<(2.4 if not tight else .7):
		now.points.pop_front()
		return
	if landing and gap.length()<1.6 and not now.has("last"):
		# Feet down, wings up, and a bit of a flap about it.
		body.play("hover",1.,.12)
		global_position+=gap*minf(1.,dt*3.4)
		body.rotation.z=lerpf(body.rotation.z,0.,minf(1.,dt*8.))
		face(flat,dt,4.)
		if gap.length()<.06:
			global_position=goal
			body.rotation.z=0.
			body.rotation.x=0.
			done()
			body.play("stand",1.,.2)
		return
	var top:float=def.fly*(1.25 if now.get("scared",false) else 1.)*(.72 if tight else 1.)
	now.speed=move_toward(now.speed,minf(top,1.6+gap.length()*1.5) if landing else top,dt*7.)
	var want:=atan2(flat.x,flat.y)
	var turn:=wrapf(want-rotation.y,-PI,PI)
	var most:float=(7. if tight else 2.3 if flat.length()>3. else 5.)*dt
	var by:=clampf(turn,-most,most)
	rotation.y+=by
	body.rotation.z=lerpf(body.rotation.z,clampf(-by/maxf(dt,.001)*.33,-.75,.75),minf(1.,dt*4.))
	var ahead:=Vector3(sin(rotation.y),0,cos(rotation.y))
	var rise:=clampf(gap.y/maxf(.6,flat.length())*now.speed*1.2,-3.6,3.2)
	global_position+=ahead*now.speed*dt*(1. if absf(turn)<(.5 if tight else 1.4) else .55 if absf(turn)<1.4 else .12)+Vector3.UP*rise*dt
	body.rotation.x=lerpf(body.rotation.x,clampf(-rise*.10,-.4,.4),minf(1.,dt*4.))
	if body.clip=="leap" and not body.ended:pass
	elif rise<-.25 or now.get("soar",false) and absf(rise)<.8 and fmod(body.clock+now.speed,3.)>.0 and int(g.behaviour.elapsed/2.6+hash(id)%5)%3>0:body.play("glide",1.,.3)
	else:body.play("fly",clampf(1.+rise*.13,.8,1.5),.14)
	if landing and now.has("last") and flat.length()<2.:herd.gone(self)

# --- Things in the hand, or the beak ----------------------------------------

func take(node:Node3D,what:Dictionary):
	# Monkeys have a way of carrying most things.
	if def.family=="monkeys" and body.carry(what,node.global_transform if node.is_inside_tree() else Transform3D(global_basis,body.joint("hand_R"))):
		node.queue_free()
		herd.carried[self]=what
		return
	var jaw:Array=def.get("jaw",[0,-.012,.04])
	var hand:="hand_R" if def.family=="monkeys" else "beak" if def.family=="birds" else "jaw"
	body.hold(node,hand,Transform3D(Basis(),{"hand_R":Vector3(0,-.03,.045),"beak":Vector3(0,-.012,.05),"jaw":Vector3(jaw[0],jaw[1],jaw[2])}[hand]))
	node.scale=Vector3.ONE/size_()
	herd.carried[self]=what

func empty_hands():
	for slot in body.loads.keys():body.let_go(slot)
	var n=body.drop()
	if n:n.queue_free()

func holding()->Dictionary:return herd.carried.get(self,{})

# Lets go of it where it stands.
func drop_it():
	var what:=holding()
	if what.is_empty():return
	herd.carried.erase(self)
	empty_hands()
	if what.get("kept",{}):herd.put_back(what.kept,global_position)
	if not what.get("gone",false):herd.put_back(what,global_position)

# That is the last of whatever it was eating. It keeps its hat on.
func finish():
	var what:=holding()
	if what.is_empty():return
	var kept:Dictionary=what.get("kept",{})
	herd.carried.erase(self)
	for slot in body.loads.keys():if not kept or not is_same(body.loads[slot].what,kept):body.let_go(slot)
	if kept:herd.carried[self]=kept
	var n=body.drop()
	if n:n.queue_free()
