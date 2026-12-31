extends Node3D
## One monkey at the party. party.gd says what it does, and it does it in time.
const Creature=preload("res://runtime/animals/creature.gd")
const Dance=preload("res://runtime/animals/dance.gd")
const Saga=preload("res://saga.gd")
var party
var body:=Creature.new()
var part:=""             # who it is: hero, rival, lady, drum, seat, hang or crowd
var spot:=Vector3.ZERO   # where it belongs
var home_turn:=0.
var to:=Vector3.INF
var gait:=""
var then:=Callable()
var turn:=0.             # which way it wants to face
var how:=1
var clip:=""
var due:=0.              # beat on which it thinks of something else
var last:=""
var look=null            # somebody, or somewhere
var speaking:=0.
var hopping:={}
var mate=null            # who it is dancing with
var lift:=0.             # what it is standing on

func setup(owner_,which:String,coat:String,at:Vector3,facing:float):
	party=owner_
	part=which
	spot=at
	position=at
	turn=facing
	home_turn=facing
	rotation.y=facing
	add_child(body)
	body.setup("macaque",coat)
	body.skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Nobody is quite the same size, or quite on the ball.
	if which in ["crowd","seat","hang","drum"]:body.scale=Vector3.ONE*randf_range(.90,1.04)
	do("stand")

func wear(things:Array):
	for slot in body.loads.keys():body.let_go(slot)
	for t in things:add(t if t is Dictionary else Saga.named(t))

func add(what:Dictionary)->bool:return body.carry(what)!=""

func do(id:String,ease_:=.16):
	clip=id
	if not body.has_clip(id):return
	if body.moves("macaque")[id].has("beats") and body.moves("macaque")[id].loop:Dance.step(body,id,party.tunes.beat,party.tunes.bpm,ease_)
	else:body.play(id,party.tunes.bpm/Dance.PLAIN if body.moves("macaque")[id].has("beats") else 1.,ease_,true)

# On foot, to somewhere, at whatever that walk goes at.
func go(at:Vector3,walk:String,after:=Callable()):
	to=at
	gait=walk
	then=after
	do(walk)
	var way:=at-position
	turn=atan2(way.x,way.z)

func walking()->bool:return to.is_finite()

# How many beats that will take.
func stroll(from:Vector3,at:Vector3,walk:String)->float:
	return Vector2(at.x-from.x,at.z-from.z).length()/pace(walk)*party.tunes.bpm/60.
func pace(walk:String)->float:
	var m:Dictionary=body.moves("macaque")[walk]
	return m.pace*(party.tunes.bpm/Dance.PLAIN if m.has("beats") else 1.)

# Up on to something, or down off it.
func hop(at:Vector3,beats:float,high:float,after:=Callable()):
	hopping={"from":position,"to":at,"t":0.,"long":party.tunes.seconds(beats),"high":high}
	then=after
	body.play("rise",1.4,.08,true)

func say(seconds:float):speaking=seconds

func tick(dt:float):
	if hopping:
		hopping.t=minf(1.,hopping.t+dt/hopping.long)
		var t:float=hopping.t
		position=hopping.from.lerp(hopping.to,t)+Vector3.UP*4.*t*(1.-t)*hopping.high
		if t>.55 and body.clip=="rise":body.play("fall",1.,.10)
		if t>=1.:
			hopping={}
			arrived()
	elif to.is_finite():
		var way:=Vector3(to.x-position.x,0,to.z-position.z)
		var step:=pace(gait)*dt
		if way.length()<=step:
			position=Vector3(to.x,position.y,to.z)
			to=Vector3.INF
			arrived()
		else:position+=way.normalized()*step
	rotation.y=lerp_angle(rotation.y,turn,minf(1.,dt*9.))
	body.gaze=Vector2.ZERO
	if look!=null:
		var at:Vector3=look.global_position+Vector3.UP*.42 if look is Node3D else look
		var q:Vector3=body.to_local(at)
		var round_:=atan2(q.x,q.z)
		if absf(round_)<2.1:body.gaze=Vector2(clampf(round_,-1.15,1.15),clampf(atan2(q.y-.42,Vector2(q.x,q.z).length()),-.5,.6))
	speaking=maxf(0.,speaking-dt)
	body.chatter=minf(1.,speaking*4.)
	body.ground=party.floor_
	body.advance(dt)

func arrived():
	var next:=then
	then=Callable()
	if next.is_valid():next.call()

# The next thing it feels like doing, with this much in it.
func improvise():
	var moves:Dictionary=body.moves("macaque")
	match part:
		"drum":do("dance_drum")
		"seat":do(["perch","perch","adore","perch_wild"][how] if randf()<.7 else "perch" if how<2 else "perch_wild")
		"hang":do("dance_branch")
		_:
			var level:=how if randf()<.75 else maxi(1,how-1)
			var list:Array=Dance.known(moves,maxi(1,level)).filter(func(id):return id!=last and (id not in ["dance_worm","dance_drum","dance_bob"]))
			last=list.pick_random()
			do(last,.14)
	due=party.tunes.beat+(4. if clip in ["dance_flip","dance_cartwheel","dance_spin"] else 8.)
