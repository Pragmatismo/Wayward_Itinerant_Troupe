extends CharacterBody3D
## The monkey you are. This is how it gets about on its feet. tricks.gd is what it does with its
## hands, fright.gd is what it does without being asked, and eye.gd is how you see it.
## The numbers at the top are the feel of it. Metres and seconds.
const Creature=preload("res://runtime/animals/creature.gd")
const Tricks=preload("res://tricks.gd")
const Fright=preload("res://fright.gd")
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
const WIDE:=.115
const TALL:=.36
const GRAB:=.5          # helps itself to anything this near
const PEOPLE:=2          # the layer they are on
var g
var body:=Creature.new()
var tricks:=Tricks.new()
var scare:=Fright.new()
var kind:="macaque"
var got:={}              # what it has on, as it was before: id -> {"asset","variant","state"}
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
var climbed:=0.          # a step just taken, for the body to catch up with
var tilt:=Vector3.UP
var lean:=0.
var safe:=Vector3.ZERO
var wet:=false
var standing:=false
var jumps:=0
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
	body.play("stand")
	shadow()
	position=g.world.ground(at)+Vector3.UP*.05
	rotation.y=facing
	safe=position
	shown=global_transform
	tricks.setup(self)
	scare.setup(self)

# --- What a hunter needs to know. See runtime/animals/hunter.gd.

func heart()->Vector3:return tricks.heart()
func resting()->bool:return standing or tricks.doing in ["scramble","rail","swing"]
func clear(from:Vector3,to:Vector3)->bool:return tricks.ray(from,to).is_empty()
func watching(a)->bool:return g.cam.is_position_in_frustum(a.global_position+Vector3.UP*.15) and clear(g.cam.global_position,a.global_position+Vector3.UP*.25)
func frighten(a):scare.frighten(a)
func tumble(a,way:Vector3)->bool:return scare.tumble(a,way)
func net(k)->bool:return scare.net(k)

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
	if scare.stage=="netted":
		scare.bagged(dt)
		body.advance(dt)
		return
	push=push.limit_length()
	var will:=scare.tick(dt,push,run,grab,scramble)
	push=will[0]
	run=will[1]
	grab=will[2]
	scramble=will[3]
	if scare.butter<=0.:help_yourself()
	if tricks.tick(dt,push,run,grab,scramble):
		body.gaze=body.gaze.lerp(Vector2.ZERO,minf(1.,dt*5.))
		body.advance(dt)
		cast()
		return
	var floor_:=standing
	if floor_:off=0.
	var want:=push.limit_length()*(RUN if run else WALK)*scare.haste()*(.5 if wet else 1.)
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

# Anything it can put on, it does, on the way past.
func help_yourself():
	var heart:=tricks.heart()
	for id in g.solid.made:
		var o=g.world.objects.get(id)
		if o==null or not Creature.clothes().has(o.f.get("model","")) or o.node.global_position.distance_to(heart)>GRAB:continue
		if body.wear(o.f.model,true):
			got[o.f.model]={"asset":o.f.model,"variant":o.f.get("variant",""),"state":o.f.get("state",""),"at":o.node.global_position}
			g.world.remove_prop(o)
			g.solid.forget(id)
			idle=""
			return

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
	var roll:float=-scare.turned if scare.stage=="tumble" else tricks.somersault(dt)
	var lying:=Basis.from_euler(Vector3(atan2(n.z,n.y)+(0. if floor_ else clampf(-velocity.y*.022,-.12,.34)),0.,-atan2(n.x,n.y)+lean))
	if roll:lying=Basis(Vector3.RIGHT,-roll)
	var middle:=Vector3.UP*.2 if roll else Vector3.ZERO
	show_at(global_transform*Transform3D(lying,Vector3(0,climbed,0)+middle-lying*middle),dt)
	var real:=Vector2(get_real_velocity().x,get_real_velocity().z).length() if is_on_floor() and not wet else pace
	still=0. if real>.12 or not floor_ or want else still+dt
	if scare.stage=="tumble":body.play("tuck",1.,.06)
	elif scare.helpless():pass
	elif not floor_:
		if roll:body.play("tuck",1.,.08)
		elif body.clip!="rise" or velocity.y<-.6:body.play("fall",1.,.16)
	elif landed<.16 and real<2.6:pass
	elif real>.12:
		idle=""
		var clip:="bolt" if scare.stage and real>2.9 else "run" if real>2.9 else "trot" if real>.75 else "walk"
		body.play(clip,clampf(real/Creature.moves("macaque")[clip].pace,.5,2.3),.12)
	elif still>.3 and body.unsettled() or body.clip=="shades_on" and not body.ended:
		# Now, how do I look?
		body.play("shades_on",1.,.2)
		if body.clip=="shades_on" and body.clock>=Creature.moves("macaque").shades_on.on:body.settle()
	elif still>7. or still>2.2 and idle=="" and body.worn:
		# Left to itself.
		if idle=="" or fmod(still,9.)<dt:
			idle=["cool","cool","sit","look_out"].pick_random() if body.worn and idle else "cool" if body.worn else ["sit","scratch","look_out","sit"].pick_random()
			body.play(idle,1.,.45)
	elif body.clip!="land" or body.ended:body.play("stand",1.,.16)
	body.gaze=body.gaze.lerp(g.eye.glance(self) if still>.5 else Vector2(clampf(round_*.1,-.7,.7),0.),minf(1.,dt*5.))
	body.advance(dt)
	cast()
