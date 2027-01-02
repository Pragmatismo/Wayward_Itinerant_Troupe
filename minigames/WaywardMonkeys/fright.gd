extends RefCounted
## What instinct does. Something with claws has hissed at the monkey, and until it is a safe
## distance away, or up out of reach, it runs by itself. You can still have a say in which way.
## If it is caught it goes head over heels and drops whatever it had.
## A snake is worse. It only has to be there. Whatever was in the mouth or under an arm goes up in
## the air, it runs further, and it listens to you a good deal less.
## What does the frightening is in runtime/animals/hunter.gd. Metres and seconds.
##
## stage is "" when there is nothing the matter.
const World=preload("res://world_data.gd")
const JUMP:=.32          # straight up in the air first
const BOLT:=1.4          # times as fast as it can usually run
const SAY:=.95           # how much it listens to you, when 1.1 is how much it wants to be away
const LOOK:=1.9          # how far ahead it looks for a way through
const TREES:=4.5         # notices something to climb this far off, if you are pushing towards it
const ENOUGH:=.35        # and it has to have been safe for this long
const LONGEST:=9.
const ROLL:=.7           # head over heels
const DAZE:=.95          # and which way up is it
const SPARE:=3.2         # after that it is left alone for a bit
const BUTTER:=3.         # and cannot pick anything up
const FLINCH:=.55        # a scare from a person is over this quickly
const HEIGHT:=.3         # safe this far above anything the other one could jump on
var m
var g
var by=null              # what it is running from
var stage:=""
var since:=0.
var total:=0.
var calm:=0.
var spare:=0.
var butter:=0.
var pushed:=Vector2.ZERO
var presses:=0.
var lucky:=0.            # nobody can catch it for this long
var heading:=Vector2.ZERO
var think:=0.
var stuck:=0.
var best_up:=0.          # the highest it has got up this one
var turned:=0.           # radians rolled
var hold_on:=false       # up a tree, and staying there until told otherwise
var fear:=0.             # 0 to 1, for how red everything is
var veil:=ColorRect.new()
var tag:=Label3D.new()
var words:=0.
var keeper=null          # who has it in their net
var flung:=false         # by something with a neck, and hard enough to take somebody with it
var count:={"frights":0,"tumbles":0,"dropped":0,"netted":0}

func setup(monkey):
	m=monkey
	g=m.g
	var s:=Shader.new()
	s.code="shader_type canvas_item;uniform float fear=0.;void fragment(){vec2 q=(UV-.5)*vec2(1.,.92);float v=smoothstep(.16,.74,length(q));COLOR=vec4(.78,.04,.02,fear*(.05+.46*v));}"
	var mat:=ShaderMaterial.new()
	mat.shader=s
	veil.material=mat
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.hide()
	g.screen.add_child(veil)
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.pixel_size=.0022
	tag.font_size=44
	tag.outline_size=12
	tag.modulate=Color("fff4d6")
	tag.outline_modulate=Color("5a1512")
	tag.position.y=.66
	tag.hide()
	m.add_child(tag)

func say():
	var lines:Array=g.animals.species.get(m.kind,{}).get("calls",{}).get("cross",[])
	if lines.is_empty():return
	tag.text=lines.pick_random()
	words=1.3

func ground(q:Vector2)->float:return g.world.ground(q).y
func under(a)->float:return a.hunt.low(a.here) if a.hunt!=null and a.hunt.has_method("low") else ground(a.here)
func hunter()->Dictionary:return by.def.get("hunts",by.def.get("winds",{})) if is_instance_valid(by) else {}
func dread()->float:return hunter().get("fear",1.)
func far()->float:return m.here.distance_to(by.here) if is_instance_valid(by) else INF
func up_high(a)->bool:return m.position.y-under(a)>a.def.get("winds",{}).get("up",a.def.jumps)+HEIGHT

func to(what:String):
	stage=what
	since=0.

func frighten(a):
	if stage and stage not in ["bolt","flinch"] or lucky>0.:return
	by=a
	if stage=="bolt":
		total=minf(total,LONGEST*.4)
		return
	# It can come up after you.
	var up_there:bool=a.hunt!=null and a.hunt.doing=="scale"
	if up_high(a) and not up_there:return
	count.frights+=1
	total=0.
	calm=0.
	hold_on=false
	say()
	var away:Vector2=(m.here-a.here).normalized() if m.here.distance_to(a.here)>.05 else Vector2(sin(m.rotation.y),cos(m.rotation.y))
	heading=away
	to("fright")
	if m.tricks.doing:m.tricks.done()
	var k:=dread()
	m.velocity=Vector3(away.x*1.6,2.7*sqrt(k) if not m.wet else 0.,away.y*1.6)*Vector3(1.+float(up_there)*1.4,1,1.+float(up_there)*1.4)
	if k>1.:
		shriek()
		throw_up(away)
	m.jumping=false
	m.standing=false
	m.body.play("fright",1.6,.04,true)

# With its mouth open and both arms in the air, it is not holding anything.
func throw_up(away:Vector2):
	for slot in ["mouth","arm"]:
		if slot in m.loot.order:
			m.loot.put_down(slot,Vector3(away.x,0,away.y).rotated(Vector3.UP,randf_range(-.9,.9))*.6)
			count.dropped+=1

func shriek():
	g.animals.heard(m,18.)
	var loud:float=g.talk.settings.values.animals
	var it=g.animals.noises.stream(["shriek_1","shriek_2"].pick_random())
	if it==null or loud<=0.:return
	var p:=AudioStreamPlayer.new()
	p.stream=it
	p.volume_db=linear_to_db(loud*.8)
	p.pitch_scale=randf_range(.94,1.08)
	m.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

# Caught by something long. True if it counts.
func wrap(a)->bool:
	if spare>0. or lucky>0. or stage in ["tumble","netted","held","thrown","wrapped"]:return false
	by=a
	presses=0.
	count.hugged=count.get("hugged",0)+1
	if m.tricks.doing:m.tricks.done()
	hold_on=false
	m.velocity=Vector3.ZERO
	m.standing=false
	m.jumping=false
	total=0.
	say()
	shriek()
	to("wrapped")
	drop_everything(Vector3(sin(a.rotation.y),0,cos(a.rotation.y)))
	if g.menu:g.menu.tell("hug","Space, and keep at it, to get out. It only wants to be warm",4.,3)
	return true

# It is not being hurt. It is being held, which is a different thing and also not wanted.
func hugged(dt:float):
	since+=dt
	words-=dt
	tag.visible=words>0.
	fear=move_toward(fear,.55,dt*2.)
	veil.visible=fear>.01
	veil.material.set_shader_parameter("fear",fear)
	if m.asked>0.:
		m.asked=0.
		presses+=1.
	presses=maxf(0.,presses-dt*.8)
	m.velocity=Vector3.ZERO
	m.position.y=move_toward(m.position.y,maxf(ground(m.here),m.position.y-.5),dt*.6) if m.position.y-ground(m.here)<.6 else m.position.y
	m.body.play("squeezed",1.2+presses*.18,.12)
	m.show_at(Transform3D(Basis(Vector3.UP,m.rotation.y)*Basis(Vector3.BACK,sin(since*13.)*.05*minf(1.,presses)),m.position),dt)
	m.shade.hide()
	if since>1. and words<-1.4 and randf()<dt*1.5:say()
	if not is_instance_valid(by) or not by.hunting() or presses>=float(hunter().get("squeeze",7.)):
		# Out of the top, like soap.
		var away:=Vector2.RIGHT.rotated(randf()*TAU) if not is_instance_valid(by) else Vector2(sin(m.rotation.y+PI),cos(m.rotation.y+PI)).rotated(randf_range(-.7,.7))
		thrown(Vector3(away.x*3.4,4.3,away.y*3.4))
		spare=SPARE
		butter=.5
		lucky=2.6

# Landed on. True if it counts.
func tumble(a,way:Vector3)->bool:
	if spare>0. or lucky>0. or stage in ["tumble","netted","held","thrown","wrapped"]:return false
	by=a
	count.tumbles+=1
	var middle:Vector3=m.tricks.heart()
	if m.tricks.doing:m.tricks.done()
	if not m.tricks.fits(m.position):m.tricks.settle(middle)
	m.velocity=way*4.3+Vector3.UP*2.6
	m.rotation.y=atan2(way.x,way.z)
	m.standing=false
	m.jumping=false
	turned=0.
	total=0.
	spare=ROLL+DAZE+SPARE
	hold_on=false
	say()
	to("tumble")
	drop_everything(way)
	return true

# Hit by something coming down out of the sky. Off its feet, and off whatever it was standing on.
# Gives back what it lost if the bird has hold of something, and null if it does not count.
func struck(a,way:Vector3,wants:bool):
	if spare>0. or lucky>0. or stage in ["tumble","netted","held","thrown","wrapped"]:return null
	count.struck=count.get("struck",0)+1
	var flat:=Vector3(way.x,0,way.z)
	flat=flat.normalized() if flat.length()>.05 else Vector3(sin(m.rotation.y),0,cos(m.rotation.y))
	var got:={}
	if m.loot.order:
		# Supper first, then a hat, then whatever comes away.
		var slots:Array=m.loot.order.duplicate()
		var rank:=func(s):return 0 if g.animals.edible(m.body.loads[s].what.asset,a) else 1 if s=="head" else 2+slots.find(s)
		slots.sort_custom(func(p,q):return rank.call(p)<rank.call(q))
		if wants:got=m.loot.let_go(slots[0])
		elif randf()<.5:m.loot.put_down(slots[0],flat*.8)
	var middle:Vector3=m.tricks.heart()
	if m.tricks.doing:m.tricks.done()
	if not m.tricks.fits(m.position):m.tricks.settle(middle)
	thrown(flat*float(a.def.get("swoops",{}).get("shove",4.))+Vector3.UP*2.3)
	spare=SPARE
	butter=.6
	return got

# From below, with teeth in. Straight up out of the water, towards the nearest thing that floats if there
# is one, and everything it had goes in.
func bitten(a,way:Vector3)->bool:
	if spare>0. or lucky>0. or stage in ["tumble","netted","held","thrown","wrapped"]:return false
	count.bitten=count.get("bitten",0)+1
	var d:Dictionary=a.def.lurks
	var flat:=Vector3(way.x,0,way.z).normalized()*float(d.shove)
	var best:=6.
	for f in g.afloat.floats:
		var gap:Vector2=f.at-m.here
		if gap.length()>1.6 and gap.length()<best:
			best=gap.length()
			flat=Vector3(gap.x,0,gap.y)/.92
	if m.tricks.doing:m.tricks.done()
	m.position.y+=.25
	m.wet=false
	drop_everything(-way)
	shriek()
	thrown(flat+Vector3.UP*float(d.up))
	spare=SPARE
	butter=1.2
	return true

# Sent flying by a broom. Whatever came off their stall they have back, and something else may
# come loose. True if it counts.
func batted(k,way:Vector2)->bool:
	if spare>0. or lucky>0. or stage in ["tumble","netted","held","thrown","wrapped"]:return false
	count.batted=count.get("batted",0)+1
	var own:Dictionary=k.posse.stall(k)
	for slot in m.loot.order.duplicate():
		if own and m.body.loads[slot].what.get("shop","")==own.f.id:m.loot.let_go(slot)
	if m.loot.order and randf()<.3:m.loot.put_down(m.loot.order[-1],Vector3(way.x,0,way.y)*.7)
	var middle:Vector3=m.tricks.heart()
	if m.tricks.doing:m.tricks.done()
	if not m.tricks.fits(m.position):m.tricks.settle(middle)
	thrown(Vector3(way.x*5.4,2.9,way.y*5.4))
	butter=.5
	return true

# In somebody's net. True if it counts.
func net(k)->bool:
	if stage in ["netted","held","wrapped"] or lucky>0.:return false
	keeper=k
	count.netted+=1
	if m.tricks.doing:m.tricks.done()
	hold_on=false
	m.velocity=Vector3.ZERO
	m.standing=false
	m.jumping=false
	say()
	to("netted")
	return true

# Going wherever the net goes, and not quietly.
func bagged(dt:float):
	since+=dt
	words-=dt
	tag.visible=words>0.
	fear=move_toward(fear,.16,dt*1.6)
	veil.visible=fear>.01
	veil.material.set_shader_parameter("fear",fear)
	if keeper.bag==null:return
	m.position=m.position.lerp(keeper.bag.inside()-Vector3.UP*.17,minf(1.,dt*26.))
	m.velocity=Vector3.ZERO
	var kick:=maxf(.25,1.-since*.16)
	m.rotation.y+=sin(since*7.)*3.2*kick*dt
	m.body.play("tuck" if fmod(since,1.7)<.9 else "fright",1.5,.12)
	var lying:=Basis.from_euler(Vector3(.55+sin(since*11.)*.30*kick,0,sin(since*8.3)*.45*kick))
	var middle:=Vector3.UP*.17
	m.show_at(m.global_transform*Transform3D(lying,middle-lying*middle),dt)
	m.shade.hide()
	if since>1.2 and words<-1.2 and randf()<dt*1.5:say()

# Out of the bag, and somewhere else.
func let_out():
	keeper=null
	fear=0.
	lucky=2.
	spare=0.
	butter=0.
	relax()

# A fright, but only a small one: somebody has screamed or stamped at it. from has here.
func flinch(from):
	if stage or lucky>0. or m.tricks.doing in ["swing","person","legs","vine"]:return
	var away:Vector2=m.here-from.here() if from is Object and from.has_method("here") else m.here-from.here
	pushed=away.normalized() if away.length()>.05 else -Vector2(sin(m.rotation.y),cos(m.rotation.y))
	count.flinches=count.get("flinches",0)+1
	if m.standing and m.tricks.doing=="":m.velocity=Vector3(pushed.x*2.4,2.2,pushed.y*2.4)
	if randf()<.5:say()
	to("flinch")

# Picked up, by somebody with bare hands.
# mild is for no longer than it takes to throw it.
func hold(k,mild:=false)->bool:
	if stage in ["netted","held","thrown","wrapped"] or lucky>0.:return false
	keeper=k
	presses=0.
	if g.menu and not mild:g.menu.tell("wriggle","Space, and keep at it, to wriggle free",3.5,3)
	if m.tricks.doing:m.tricks.done()
	hold_on=false
	m.velocity=Vector3.ZERO
	say()
	to("held")
	return true

# At arm's length, going wherever they are going. The jump button wriggles.
func dangled(dt:float):
	since+=dt
	words-=dt
	tag.visible=words>0.
	fear=move_toward(fear,0.,dt*2.)
	veil.visible=fear>.01
	veil.material.set_shader_parameter("fear",fear)
	if not is_instance_valid(keeper.p) or not keeper.busy():return thrown(Vector3.UP*2.)
	if m.asked>0.:
		m.asked=0.
		presses+=1.
	presses=maxf(0.,presses-dt*.9)
	if presses>=keeper.FREE:
		var k=keeper
		thrown(Vector3(randf_range(-2.,2.),3.6,randf_range(-2.,2.)))
		k.slipped()
		relax()
		return
	var facing:float=keeper.p.rotation.y
	m.velocity=Vector3.ZERO
	m.position=m.position.lerp(keeper.paws()+Vector3(sin(facing),0,cos(facing))*.03-Vector3.UP*.30,minf(1.,dt*24.))
	m.rotation.y=lerp_angle(m.rotation.y,facing,minf(1.,dt*12.))
	m.body.play("dangle",1.+presses*.18,.14)
	m.show_at(Transform3D(Basis(Vector3.UP,m.rotation.y),m.position),dt)
	m.shade.hide()

# Let go of, with a bit of a swing.
func thrown(v:Vector3):
	keeper=null
	m.velocity=v
	m.standing=false
	m.jumping=false
	m.off=9.
	m.people.ghost=.8
	turned=0.
	lucky=1.6
	flung=false
	say()
	to("thrown")

func drop_everything(way:Vector3):
	butter=ROLL+DAZE+BUTTER
	count.dropped+=m.loot.scatter_all(way)

# Is it anybody's idea but its own just now?
func helpless()->bool:return stage in ["fright","tumble","dazed","netted","held","thrown","wrapped"]
func haste()->float:return BOLT*(1.+(dread()-1.)*.16) if stage=="bolt" else 1.

# What you asked for goes in, and what it is going to do about it comes out.
func tick(dt:float,push:Vector2,run:bool,grab:bool,scramble:bool)->Array:
	since+=dt
	spare-=dt
	butter-=dt
	lucky-=dt
	words-=dt
	tag.visible=words>0.
	fear=move_toward(fear,.16 if stage=="flinch" else 0. if stage=="thrown" else 1. if stage else 0.,dt*(6. if stage else 1.6))
	veil.visible=fear>.01
	if veil.visible:veil.material.set_shader_parameter("fear",fear*(.86+.14*sin(g.behaviour.elapsed*13.))*(1. if stage in ["","flinch"] else minf(1.5,dread())))
	if stage and stage not in ["flinch","thrown"] and not is_instance_valid(by):relax()
	match stage:
		"":
			# Safe up there, and it does not have to be told to hold on.
			if hold_on:
				hold_on=m.tricks.doing=="scramble" and not scramble and not grab and m.asked<=0.
				if hold_on:return [push,run,false,true]
			return [push,run,grab,scramble]
		"flinch":
			if since>FLINCH:relax()
			var way:=pushed*maxf(0.,1.-since/FLINCH)*1.3+push
			return [way.limit_length(),true,grab,scramble]
		"thrown":
			m.asked=0.
			if flung and g.posse.bowled(m.velocity):
				flung=false
				m.velocity=Vector3(m.velocity.x*.7,maxf(m.velocity.y,3.2),m.velocity.z*.7)
			turned=minf(TAU,turned+dt*TAU/.7)
			if since>.15 and (m.standing or m.wet or m.tricks.doing) or since>2.2:relax()
			return [push*.3,false,false,false]
		"fright":
			m.asked=0.
			if since>JUMP and m.standing or since>.8:to("bolt")
			return [Vector2.ZERO,false,false,false]
		"tumble":
			m.asked=0.
			turned=minf(TAU*2.,turned+dt*TAU*2./ROLL)
			if since>ROLL and (m.standing or m.wet or since>1.6):
				to("dazed")
				m.body.play("dazed",30./24./DAZE,.12,true)
			return [Vector2.ZERO,false,false,false]
		"dazed":
			m.asked=0.
			if since>DAZE:
				if hunter() and far()<hunter().get("safe",7.):to("bolt")
				else:relax()
			return [Vector2.ZERO,false,false,false]
	return bolt(dt,push,grab)

func relax():
	hold_on=m.tricks.doing=="scramble"
	to("")
	by=null

func bolt(dt:float,push:Vector2,grab:bool)->Array:
	total+=dt
	var safe:float=hunter().get("safe",7.)
	# Nobody runs for ever from something that is not coming.
	if total>4. and not by.hunting():safe*=.6
	var up:=up_high(by)
	var climbing:bool=m.tricks.doing=="scramble"
	if far()>safe or up and (m.standing or climbing or m.tricks.doing=="rail"):calm+=dt
	else:calm=0.
	if calm>ENOUGH or total>LONGEST*dread():
		relax()
		return [push,true,false,climbing]
	if climbing:
		# Up, and up a bit more, and then hold tight.
		var wall:Vector3=m.tricks.wall
		var into:=-Vector2(wall.x,wall.z).normalized()
		# No further up this one. Off, and try something else.
		stuck=0. if m.position.y>best_up+.02 or up else stuck+dt
		best_up=maxf(best_up,m.position.y)
		if stuck>.7:
			stuck=0.
			m.tricks.shy=.6
			m.tricks.kick(heading.rotated(randf_range(-.8,.8)))
			return [heading,true,false,false]
		return [into*(0. if up and m.position.y-under(by)>by.def.jumps+HEIGHT*3. else 1.),true,false,true]
	# On top of something the other one cannot get up. This will do nicely.
	if up and (m.standing or m.tricks.doing in ["pull_up","rail"]):return [Vector2.ZERO,false,false,false]
	best_up=m.position.y
	stuck=stuck+dt if m.pace<.7 else 0.
	if stuck>.3:
		stuck=0.
		if m.tricks.doing=="rail":
			m.tricks.done(Vector3(heading.x,0,heading.y)*3.)
			m.tricks.shy=.4
		elif m.standing:m.ask()
	think-=dt
	if think<=0.:
		think=.07
		var up_it=tree(push)
		if up_it!=null:heading=up_it
		else:choose(push)
	return [heading,true,grab,not grab]

# The way to something to climb, if that is roughly where you are pushing.
func tree(push:Vector2):
	if push.length()<.3:return null
	var from:Vector3=m.position+Vector3.UP*.3
	for turn in [0.,.12,-.12,.25,-.25,.4,-.4,.55,-.55]:
		var d:=push.normalized().rotated(turn)
		var hit:Dictionary=m.tricks.ray(from,from+Vector3(d.x,0,d.y)*TREES)
		if hit.is_empty() or absf(hit.normal.y)>.5 or m.tricks.holds.grip(hit)!=m.tricks.holds.EASY:continue
		var o=g.world.objects.get(hit.collider.get_meta("thing","")) if hit.collider.has_meta("thing") else null
		# Not past the end of its nose to get there.
		var way:Vector2=(Vector2(hit.position.x,hit.position.z)-m.here).normalized()
		if far()<1.6 and way.dot((by.here-m.here).normalized())>.5:continue
		return way if o==null else (way+(o.at-m.here).normalized()).normalized()
	return null

# Away from it, round whatever is in the way, and rather more your way if you are pushing.
func choose(push:Vector2):
	var away:Vector2=(m.here-by.here).normalized() if far()>.05 else heading
	var box:Rect2=World.box(g.world.plan.world) if World.active(g.world.plan) else Rect2(m.here-Vector2.ONE*99.,Vector2.ONE*198.)
	var best:=heading
	var most:=-INF
	for i in 24:
		var d:=Vector2.RIGHT.rotated(i*TAU/24.)
		var v:=d.dot(away)*1.1+d.dot(push)*SAY/dread()+d.dot(heading)*.35
		var room:=ahead(d)
		# Straight at something means up it.
		v-=(1.-room)*(.35 if push.length()>.3 and d.dot(push.normalized())>.85 and climbable(d) else 1.7)
		var q:Vector2=m.here+d*1.6
		if not box.has_point(q):v-=1.4
		elif not g.world.terrain.pool_at(q).is_empty() or g.world.terrain.zone(q)!=0:v-=.7
		if v>most:
			most=v
			best=d
	heading=heading.slerp(best,.6).normalized() if heading.dot(best)>-.9 else best

# How far it could go that way, 1 being as far as it cares to look.
func ahead(d:Vector2)->float:
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=m.squat
	q.transform=Transform3D(Basis(),m.position+Vector3.UP*.34)
	q.motion=Vector3(d.x,0,d.y)*LOOK
	q.collision_mask=g.Solid.MASK
	return g.get_world_3d().direct_space_state.cast_motion(q)[0]

func climbable(d:Vector2)->bool:
	var hit:Dictionary=m.tricks.ray(m.position+Vector3.UP*.3,m.position+Vector3.UP*.3+Vector3(d.x,0,d.y)*(LOOK+.2))
	return not hit.is_empty() and m.tricks.holds.grip(hit)!=m.tricks.holds.NONE
