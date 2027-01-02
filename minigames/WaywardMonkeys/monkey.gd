extends CharacterBody3D
## The monkey you are. This is how it gets about on its feet. tricks.gd is what it does with its
## hands, fright.gd is what it does without being asked, and eye.gd is how you see it.
## The numbers at the top are the feel of it. Metres and seconds.
const Creature=preload("res://runtime/animals/creature.gd")
const Tricks=preload("res://tricks.gd")
const Fright=preload("res://fright.gd")
const People=preload("res://people.gd")
const Beasts=preload("res://beasts.gd")
const Rafting=preload("res://rafting.gd")
const Loot=preload("res://loot.gd")
const Jig=preload("res://jig.gd")
const WALK:=1.65
const RUN:=4.9
const PICK_UP:=26.       # how fast it gets going
const STOP:=30.
const TURN:=13.
const JUMP:=1.25         # how high, holding the button
const RISE:=15.          # gravity on the way up
const FALL:=23.          # and on the way down, which is most of what makes a jump feel crisp
const LET_GO:=.42        # what is left of a jump when the button is let go early
const STEER:=11.         # changing direction in the air
const DRAG:=5.          # slowing down in the air when nothing is pressed
const LATE:=.11          # still counts as a jump this long after running off an edge
const EARLY:=.14         # and this long before landing
const STEP:=.21          # goes up this without being asked
const TOP:=24.
const SPRING:=.62        # how much of a fall something stretched tight gives back
const SPRUNG:=4.4        # and what holding the jump button adds to it
const HIGHEST:=8.7       # a second, and no more than that however long it goes on
const THROWN:=.55        # a sloping one throws it outwards
const WIDE:=.115
const TALL:=.36
const STATUE:=36.        # the frame of taking a bow that looks best in stone
const PEOPLE:=2          # the layer they are on
var g
var body:=Creature.new()
var tricks:=Tricks.new()
var scare:=Fright.new()
var people:=People.new()
var beasts:=Beasts.new()
var rafting:=Rafting.new()
var loot:=Loot.new()
var jig:=Jig.new()
var kind:="macaque"
var shape:=CapsuleShape3D.new()
var squat:=CapsuleShape3D.new()   # and flat out
var solid_:=CollisionShape3D.new()
var shown:=Transform3D()  # where its body was drawn last
var catching_up:=Transform3D()   # from one way of moving into another
var easing:=0.
var was:=""
var asked:=0.
var off:=9.              # seconds since it was last standing on something
var jumping:=false
var held:=false
var hard:=0.             # how fast it was falling
var landed:=9.
var still:=0.
var idle:=""
var glad:=false           # nothing left to do but be pleased about it
var climbed:=0.          # a step just taken, for the body to catch up with
var tilt:=Vector3.UP
var lean:=0.
var safe:=Vector3.ZERO
var roomy:=Vector3.ZERO  # and the last place with some space round it
var anchor:=Vector3.ZERO # where it was when it last got anywhere
var jammed:=0.           # seconds of trying and getting nowhere
var flaps:=0             # times it has changed its mind there
var doing_:=""
var again:=0             # and lately, so that each time it goes further
var popped:=-INF
var outside:=Vector3.ZERO # where it was when it was last not in the middle of anything
var sunk:=0              # how many looks running it has been
var peek:=0.
var freed:=0             # times it has had to be let out
var wet:=false
var posing:=0.           # how long it has been a statue
var standing:=false
var jumps:=0
var bounces:=0
var shade:=MeshInstance3D.new()   # where it is going to come down
var here:Vector2:
	get:return Vector2(global_position.x,global_position.z)
var pace:float:
	get:return Vector2(velocity.x,velocity.z).length()

func setup(game,at:Vector2,facing:float):
	g=game
	collision_layer=0
	collision_mask=g.Solid.MASK|PEOPLE
	floor_max_angle=deg_to_rad(50.)
	floor_snap_length=.14
	safe_margin=.008
	shape.radius=WIDE
	shape.height=TALL
	squat.radius=WIDE
	squat.height=Tricks.FLAT
	add_child(solid_)
	tall(true)
	add_child(body)
	body.setup("macaque","Brown")
	body.ground=0.
	body.play("stand")
	shadow()
	position=(g.home() if g.has_method("home") else g.world.ground(at))+Vector3.UP*.05
	rotation.y=facing
	safe=position
	roomy=position
	outside=position
	anchor=position
	shown=global_transform
	tricks.setup(self)
	scare.setup(self)
	people.setup(self)
	beasts.setup(self)
	rafting.setup(self)
	loot.setup(self)
	jig.setup(self)

# --- What a hunter needs to know. See runtime/animals/hunter.gd.

func heart()->Vector3:return tricks.heart()
func resting()->bool:return standing or tricks.doing in ["scramble","rail","swing","person","beast","vine"]
# What it is sitting on, if that is somebody's back, and whether it has had enough for now.
func mount():return beasts.who
func spared()->bool:return scare.spare>0. or scare.lucky>0.
# Under something, and keeping still. It stops them seeing it. It does not stop them smelling it.
func hidden()->bool:return pace<.35 and standing and not tricks.ray(heart()+Vector3.UP*.1,heart()+Vector3.UP*.95).is_empty()
func clear(from:Vector3,to:Vector3)->bool:return tricks.ray(from,to).is_empty()
func watching(a)->bool:return g.cam.is_position_in_frustum(a.global_position+Vector3.UP*.15) and clear(g.cam.global_position,a.global_position+Vector3.UP*.25)
func frighten(a):scare.frighten(a)
func tumble(a,way:Vector3)->bool:return scare.tumble(a,way)
func net(k)->bool:return scare.net(k)

# And what a snake does. See runtime/animals/winder.gd.
func wrapped(a)->bool:return scare.wrap(a)
func loose()->bool:return scare.stage!="wrapped"
func touch(from:Vector3,to:Vector3)->Dictionary:return tricks.ray(from,to)

# And what a bird does. See runtime/animals/swooper.gd.
func under(sky:float)->bool:return not tricks.ray(heart(),heart()+Vector3.UP*sky).is_empty()
func tempting(a)->float:
	if scare.lucky>0. or scare.helpless() or g.posse and g.posse.at_home():return 0.
	var most:=0.
	for slot in loot.order:
		var what:Dictionary=body.loads[slot].what
		most=maxf(most,1. if g.animals.edible(what.asset,a) else .9 if slot=="head" else .55)
	return most
func warned(_a,_left:float):
	if g.menu:g.menu.tell("gull","A bird has its eye on you! Get under something, or turn when it dives",3.5,3)
func struck(a,way:Vector3,wants:bool):return scare.struck(a,way,wants)

# And what something under the water does. See runtime/animals/lurker.gd.
func soaked()->bool:return wet and not spared() and not scare.helpless() and g.world.terrain.depth(here)>.75
func standing_on()->Dictionary:return {} if scare.lucky>0. else rafting.on_()
func bitten(a,way:Vector3)->bool:return scare.bitten(a,way)
func heaved(up:float):
	if not standing:return
	velocity.y=up
	standing=false
	jumping=false
	off=LATE
	body.play("rise",1.1,.05,true)
func lurked(_a,what:String):
	if g.menu:g.menu.tell("pike",{"coming":"Something large has heard you. OUT of the water!","waiting":"It knows where you are. Do not stand about","bump":"It is underneath. Jump!"}[what],3.2,3)

func tall(yes:bool):
	solid_.shape=shape if yes else squat
	solid_.position.y=solid_.shape.height*.5

# The jump button, down and up.
func ask():
	asked=EARLY
	held=true

func let_go():
	held=false
	if jumping and velocity.y>0.:velocity.y*=LET_GO
	jumping=false

# Off into the air, however that came about.
func leap(up:=true):
	jumping=up
	held=held and up
	if up:velocity.y=maxf(velocity.y,sqrt(2.*RISE*JUMP)*(1. if held else .75))
	standing=false
	asked=0.
	off=LATE
	jumps+=1
	body.play("rise",1.1,.06,true)

func tick(dt:float,push:Vector2,run:bool,grab:=false,scramble:=false):
	asked-=dt
	off+=dt
	landed+=dt
	people.ghost-=dt
	collision_mask=g.Solid.MASK|(PEOPLE if people.ghost<=0. else 0)
	if scare.stage in ["netted","held","wrapped"]:
		if scare.stage=="netted":scare.bagged(dt)
		elif scare.stage=="wrapped":scare.hugged(dt)
		else:scare.dangled(dt)
		body.advance(dt)
		return
	push=push.limit_length()
	var will:=scare.tick(dt,push,run,grab,scramble)
	push=will[0]
	run=will[1]
	grab=will[2]
	scramble=will[3]
	loot.tick(dt)
	jig.tick(dt,push!=Vector2.ZERO or asked>0. or grab or scramble)
	buried(dt)
	wedged(dt,push,push!=Vector2.ZERO or asked>0. or grab or scramble)
	if tricks.tick(dt,push,run,grab,scramble):
		body.gaze=body.gaze.lerp(Vector2.ZERO,minf(1.,dt*5.))
		body.advance(dt)
		cast()
		return
	var floor_:=standing
	if floor_:off=0.
	var want:=push.limit_length()*(RUN if run else WALK)*scare.haste()*loot.burden()*(.5 if wet else 1.)
	var flat:=Vector2(velocity.x,velocity.z)
	if floor_ or wet:flat=flat.move_toward(want,dt*(PICK_UP if want else 5. if scare.helpless() else STOP))
	elif want:flat=flat.move_toward(want.normalized()*maxf(want.length(),flat.length()),dt*STEER)
	else:flat=flat.move_toward(Vector2.ZERO,dt*DRAG)
	velocity.x=flat.x
	velocity.z=flat.y
	if asked>0. and (off<LATE and not jumping or wet):
		velocity.y=sqrt(2.*RISE*JUMP)*(.6 if wet else 1.)
		if not held:velocity.y*=LET_GO
		jumping=true
		floor_=false
		asked=0.
		off=LATE
		jumps+=1
		body.play("rise",1.1,.06,true)
	elif not floor_:
		velocity.y=maxf(-TOP,velocity.y-dt*(RISE if velocity.y>0. else FALL))
		if velocity.y<0.:
			jumping=false
			hard=-velocity.y
	if floor_ and flat.length()>.05:step_up(Vector3(flat.x,0,flat.y)*dt)
	floor_snap_length=0. if velocity.y>0. else .14
	move_and_slide()
	standing=is_on_floor()
	if standing and not floor_ and hard>2. and bounce():return pose(dt,want)
	water()
	if standing:
		if not floor_ and off>=LATE:
			landed=0. if hard>1.5 else 9.
			if landed==0.:body.play("land",1.,.04,true)
		hard=0.
		jumping=false
		if not wet:safe=position
	# Through a gap in something, or off the edge of the world.
	if position.y<bottom()-.35:
		position=safe+Vector3.UP*.1
		velocity=Vector3.ZERO
	pose(dt,want)

# Off an awning, or anything else made of canvas, and up again.
func bounce()->bool:
	for i in get_slide_collision_count():
		var c:=get_slide_collision(i)
		var on=c.get_collider()
		if not is_instance_valid(on) or not on.has_meta("canvas") or c.get_normal().y<.5:continue
		var up:=hard*SPRING+(SPRUNG if held or asked>0. else 0.)
		if up<2.4:return false
		up=minf(up*rafting.spring(on,hard),HIGHEST)
		var out:=c.get_normal()
		velocity=Vector3(velocity.x+out.x*up*THROWN,up,velocity.z+out.z*up*THROWN)
		hard=0.
		bounces+=1
		standing=false
		jumping=true
		asked=0.
		off=LATE
		body.play("rise",1.1,.03,true)
		return true
	return false

# --- Stuck ------------------------------------------------------------------

# Through the side of something that is only a front, such as a house, and in the middle of it.
# A swing or a climb may clip the edge of one for a moment. Longer than that, and it is back
# where it last was outside.
func buried(dt:float):
	peek-=dt
	if peek>0.:return
	peek=.1
	if not g.solid.within(heart()):
		sunk=0
		if tricks.doing in ["","scramble","rail"] and tricks.fits(position):outside=position
		return
	sunk+=1
	if sunk<4:return
	sunk=0
	freed+=1
	if tricks.doing:tricks.done()
	tricks.shy=.5
	if g.solid.within(outside+Vector3.UP*.2):outside=roomy if not g.solid.within(roomy+Vector3.UP*.2) else g.home()+Vector3.UP*.05
	position=outside
	anchor=position
	velocity=Vector3.ZERO
	standing=false
	jumping=false

const JAMMED:=.35        # this long with no way out and it is let out
const POCKET:=1.2        # and this long in somewhere it fits but cannot leave

# Between two branches, or inside something it should never have got into. Leaning on a wall is
# not stuck, and nor is hanging on.
func wedged(dt:float,push:Vector2,trying:bool):
	if tricks.doing!=doing_:
		doing_=tricks.doing
		flaps+=1
	if position.distance_to(anchor)>.16:
		anchor=position
		jammed=0.
		flaps=0
		if standing and not wet and tricks.doing=="" and space(position)>=5:roomy=position
		return
	# Falling, and not getting any lower. Or in the middle of something.
	var falling:bool=not standing and not wet and tricks.doing=="" and velocity.y<-3.
	var inside:bool=(trying and tricks.doing=="" or push!=Vector2.ZERO and tricks.doing=="slide") and not tricks.fits(position)
	if falling or inside:jammed+=dt
	elif trying and flaps>=6:jammed+=dt*.5
	elif trying and tricks.doing=="" and velocity.length()<.4:jammed+=dt*JAMMED/POCKET
	else:jammed=maxf(0.,jammed-dt)
	if jammed<JAMMED:return
	jammed=0.
	if not falling and not inside and flaps<6 and space(position)>0:return
	pop(push)

# How many ways out there are, of eight, for a body this size.
func space(p:Vector3)->int:
	var n:=0
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=shape
	q.collision_mask=g.Solid.MASK
	q.transform=Transform3D(Basis(),p+Vector3.UP*(TALL*.5+.05))
	for i in 8:
		q.motion=Vector3(cos(i*TAU/8.),.35,sin(i*TAU/8.))*.35
		n+=int(get_world_3d().direct_space_state.cast_motion(q)[0]>.95)
	return n

# Out, to the nearest place with room to move, the way it is pushing for choice. Never through a wall.
func pop(push:Vector2):
	var from:=heart()
	var way:=push.angle() if push else randf()*TAU
	var to:=Vector3.INF
	again=again+1 if g.behaviour.elapsed-popped<4. else 0
	popped=g.behaviour.elapsed
	for far in [.12,.25,.4,.55,.75,1.,1.3,1.7,2.2].slice(again*3):
		for y in [0.,.18,-.18,.42,-.42,.8,-.8]:
			for i in 12:
				var a:float=way+ceilf(i*.5)*(1. if i%2 else -1.)*TAU/12.
				var p:=position+Vector3(cos(a)*far,y,sin(a)*far)
				if p.y<g.world.ground(Vector2(p.x,p.z)).y-.01 and not beneath() or not tricks.fits(p):continue
				if space(p)<5 or not tricks.place_ray(from,p+Vector3.UP*.2).is_empty():continue
				to=p
				break
			if to.is_finite():break
		if to.is_finite():break
	if not to.is_finite():to=roomy+Vector3.UP*.05
	freed+=1
	var out:=Vector3(to.x-position.x,0,to.z-position.z).normalized()
	if tricks.doing:tricks.done()
	tricks.shy=.5
	position=to
	anchor=to
	flaps=0
	velocity=out*2.4+Vector3.UP*2.2
	standing=false
	jumping=false
	# Slides out, and does not just turn up there.
	was="freed"

# Kerbs, stairs and the feet of things.
func step_up(ahead:Vector3):
	var reach:=ahead.normalized()*maxf(ahead.length(),.05)
	if not test_move(global_transform,reach):return
	var up:=Vector3.UP*STEP
	if test_move(global_transform,up):return
	var high:=global_transform.translated(up)
	if test_move(high,reach):return
	var hit:=KinematicCollision3D.new()
	if not test_move(high.translated(reach),-up,hit) or hit.get_normal().y<.7:return
	var rise:=STEP+hit.get_travel().y
	if rise<.012:return
	position.y+=rise+.004
	climbed-=rise

# The surface of any water here and how deep it is, or null.
func pond():
	var land=g.world.terrain
	var pool:Dictionary=land.pool_at(here)
	if pool:return [pool.rim-.1,pool.basin_depth-.1] if pool.get("filled",true) else null
	if beneath():
		var sea:float=land.surf.depth(here) if land.surf else 0.
		return [land.surf.level(here),sea] if sea>0. else null
	var level=land.water_level(here)
	return [level,land.depth(here)] if level!=null and land.depth(here)>0. else null

# To everybody else the deck of a jetty is the ground, wherever they are.
func beneath()->bool:return not g.world.terrain.jetty_at(here).is_empty() and position.y<g.world.ground(here).y-.12

func bottom()->float:
	var p=pond()
	if p:return p[0]-p[1]
	return g.world.terrain.height(g.world.terrain.heights,here) if beneath() else g.world.ground(here).y

# It can swim. It would rather not.
func water():
	var p=pond()
	wet=false
	if p==null:return
	# The sea bed is only there to be looked at.
	if position.y<p[0]-p[1] and velocity.y<=0.:
		position.y=p[0]-p[1]
		velocity.y=0.
		standing=true
	var level:float=p[0]
	wet=p[1]>.22 and position.y<level-.13
	if not wet:return
	standing=false
	position.y=lerpf(position.y,level-.20,.3)
	velocity.y=0.
	off=0.

# Straight down onto whatever is there. Half of jumping is knowing where you are.
func shadow():
	var ink:=Gradient.new()
	ink.colors=PackedColorArray([Color(0,0,0,.5),Color(0,0,0,.34),Color(0,0,0,0)])
	ink.offsets=PackedFloat32Array([0.,.45,1.])
	var round_:=GradientTexture2D.new()
	round_.gradient=ink
	round_.fill=GradientTexture2D.FILL_RADIAL
	round_.fill_from=Vector2(.5,.5)
	round_.fill_to=Vector2(1.,.5)
	var m:=StandardMaterial3D.new()
	m.albedo_texture=round_
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var flat:=PlaneMesh.new()
	flat.size=Vector2(.36,.58)
	flat.material=m
	shade.mesh=flat
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)
	shade.top_level=true

func cast():
	var ray:=PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.15,global_position+Vector3.DOWN*9.,g.Solid.MASK)
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	shade.visible=not hit.is_empty() and not wet
	if not shade.visible:return
	var n:Vector3=hit.normal if hit.normal.y>.3 else Vector3.UP
	var ahead:=(global_basis.z-n*global_basis.z.dot(n)).normalized()
	var big:=1.-clampf((global_position.y-hit.position.y)*.16,0.,.5)
	shade.global_transform=Transform3D(Basis(n.cross(ahead),n,ahead).scaled_local(Vector3(big,1.,big)),hit.position+n*.012)

# Draws the body somewhere, easing over whenever it changes what it is doing.
func show_at(where:Transform3D,dt:float):
	body.ground=bottom()
	if tricks.doing!=was:
		was=tricks.doing
		catching_up=where.affine_inverse()*shown
		easing=1.
	easing=maxf(0.,easing-dt/.16)
	var left:=easing*easing*(3.-2.*easing)
	shown=(where*Transform3D().interpolate_with(catching_up.orthonormalized(),left)).orthonormalized() if left>0. else where
	body.global_transform=shown

func pose(dt:float,want:Vector2):
	var floor_:=standing or wet
	var flat:=Vector2(velocity.x,velocity.z)
	var before:=rotation.y
	if want.length()>.1 and flat.length()>.1:rotation.y=lerp_angle(rotation.y,atan2(flat.x,flat.y),minf(1.,dt*(TURN if floor_ else TURN*.6)))
	var round_:=wrapf(rotation.y-before,-PI,PI)/maxf(dt,.001)
	# Lie along the slope, and into the corners.
	tilt=tilt.lerp(get_floor_normal() if is_on_floor() else Vector3.UP,minf(1.,dt*10.)).normalized()
	var n:=tilt.rotated(Vector3.UP,-rotation.y)
	lean=lerpf(lean,clampf(-round_*pace*.011,-.32,.32) if floor_ else 0.,minf(1.,dt*8.))
	climbed=move_toward(climbed,0.,dt*(1.2+absf(climbed)*9.))
	var roll:float=-scare.turned if scare.stage in ["tumble","thrown"] else tricks.somersault(dt)
	var lying:=Basis.from_euler(Vector3(atan2(n.z,n.y)+(0. if floor_ else clampf(-velocity.y*.022,-.12,.34)),0.,-atan2(n.x,n.y)+lean))
	if roll:lying=Basis(Vector3.RIGHT,-roll)
	var middle:=Vector3.UP*.2 if roll else Vector3.ZERO
	show_at(global_transform*Transform3D(lying,Vector3(0,climbed,0)+middle-lying*middle),dt)
	var real:=Vector2(get_real_velocity().x,get_real_velocity().z).length() if is_on_floor() and not wet else pace
	posing=posing+dt if posing>0. and g.folk and g.folk.statue() else .001 if g.folk and g.folk.statue() else 0.
	still=0. if real>.12 or not floor_ or want or jig.on else still+dt
	if jig.on:posing=0.
	if scare.stage in ["tumble","thrown"]:body.play("tuck",1.,.06)
	elif scare.helpless():pass
	elif not floor_:
		if roll:body.play("tuck",1.,.08)
		elif body.clip!="rise" or velocity.y<-.6:body.play("fall",1.,.16)
	elif landed<.16 and real<2.6:pass
	elif jig.on:jig.pose(dt)
	elif glad and real<1.:body.play("cheer",1.17,.15)
	elif posing>0.:
		# One arm out, and not so much as a blink.
		body.play("ta_da",1.,.25)
		body.clock=minf(body.clock,STATUE)
	elif real>.12:
		idle=""
		var clip:="bolt" if scare.stage and real>2.9 else "run" if real>2.9 else "trot" if real>.75 else "walk"
		body.play(clip,clampf(real/Creature.moves("macaque")[clip].pace,.5,2.3),.12)
	elif still>.3 and body.unsettled() or body.clip=="shades_on" and not body.ended:
		# Now, how do I look?
		body.play("shades_on",1.,.2)
		if body.clip=="shades_on" and body.clock>=Creature.moves("macaque").shades_on.on:body.settle()
	elif still>7. or still>2.2 and idle=="" and body.loads:
		# Left to itself, with whatever it has.
		if idle=="" or fmod(still,9.)<dt:
			var fun:Array=body.amusements()
			if idle:fun+=["sit","look_out"]
			idle=(fun[0] if idle=="" else fun.pick_random()) if body.loads and fun else ["sit","scratch","look_out","sit"].pick_random()
			body.play(idle,1.,.45)
	elif body.clip!="land" or body.ended:body.play("stand",1.,.16)
	body.gaze=body.gaze.lerp(g.eye.glance(self) if still>.5 else Vector2(clampf(round_*.1,-.7,.7),0.),minf(1.,dt*5.))
	body.advance(dt)
	cast()
