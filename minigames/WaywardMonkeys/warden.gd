extends "res://keeper.gd"
## Somebody whose job is upstairs, and has nothing to do with monkeys. They go up and down up there
## with a net all day after something else, which is never far behind them. A monkey is a nuisance
## they were not sent for, and they go after it anyway, as far as the top of the stairs.
##
## Under upstairs in chasers.json: walks is how fast they go about it, and stray is what they are
## looking for, as a species, a coat and a name. Where they go is worked out from decks in the kits.
## On a map with no upstairs they are like anybody else with a net. See runtime/upstairs.gd.
const Upstairs=preload("res://runtime/upstairs.gd")
const Stray=preload("res://runtime/animals/stray.gd")
const LEFT:=.9           # somewhere else for this long, and it is not upstairs any more
var up=null
var stray=null
var tried:=false
var gone:=9.
var goal:=Vector2.INF
var behind:=4.           # until the next look over the shoulder
var turned:=false

# --- Up there ---------------------------------------------------------------

# Up the back stairs as soon as they can be got hold of, and there all day.
func settle():
	if not tried:
		tried=true
		up=Upstairs.new()
		if not up.build(g.world,p.here):up=null
	if up==null or doing!="":return
	if not take_over():return
	var q:Vector2=up.safe(p.here)
	p.position=up.at(q)
	p.velocity=Vector3.ZERO
	rounds_again()
	look_for()

func look_for():
	var s:Dictionary=d.get("upstairs",{}).get("stray",{})
	if s.is_empty() or is_instance_valid(stray):return
	var from:Vector2=p.here
	for i in 30:
		var q:Vector2=up.anywhere()
		if q.distance_to(p.here)>3. and q.distance_to(p.here)<7.:
			from=q
			break
	stray=g.animals.add(s.species,from,s.get("coat",""),s.get("name",""))
	if stray==null:return
	stray.hunt=Stray.new()
	stray.hunt.up=up
	stray.hunt.who=self
	stray.hunt.setup(stray)
	stray.global_position=up.at(from)
	# All of it up there, and not hanging down over the side.
	if stray.body.has_method("coil"):stray.body.coil(stray.global_position)
	# Nobody downstairs knows a thing about it.
	for k in ["scary","cute","majestic"]:stray.traits[k]=0.

func busy()->bool:return doing not in ["","rounds"]
func beyond()->bool:return up!=null and gone>LEFT
func rounds_again():
	goal=Vector2.INF
	behind=randf_range(3.,7.)
	talk=maxf(talk,2.)
	p.mind.why="After a snake"
	start("rounds")
	play("net_ready",1.,.3)

func hand_back():
	if up==null:return super()
	put_down()
	rounds_again()

# Home time, for good.
func retire():
	if is_instance_valid(stray) and stray in g.animals.list:
		g.animals.list.erase(stray)
		stray.queue_free()
	stray=null
	if p.driver==self:super.hand_back()

func drive(who,dt:float)->bool:
	if up!=null:
		gone=0. if up.on(quarry().global_position) or not quarry().standing and gone<=0. and up.on(quarry().global_position+Vector3.UP*.5) else gone+dt
	return super(who,dt)

# --- Getting about ----------------------------------------------------------

func low(at:Vector2)->float:return up.y if up else super(at)
func room(at:Vector2)->Vector2:return up.safe(at) if up else super(at)
func way_to(at:Vector2)->PackedVector2Array:return up.route(p.here,at) if up else super(at)
func doors():if up==null:super()

# There is a rail. It is no good to them over that.
func go(v:Vector2,dt:float):
	if up==null:return super(v,dt)
	var from:Vector2=p.here
	var to:=from+v*dt
	if not up.has(to):
		if up.has(Vector2(to.x,from.y)):to.y=from.y
		elif up.has(Vector2(from.x,to.y)):to.x=from.x
		elif not up.has(from):to=from.move_toward(up.safe(from),maxf(.5,v.length())*dt)
		else:to=from
	p.position=up.at(to)
	p.velocity=Vector3(v.x,0,v.y)
	p.settled_at=Vector3.INF
	stuck=stuck+dt if v.length()>1. and to.distance_to(from)<v.length()*dt*.25 else maxf(0.,stuck-dt*2.)

func tip_out(at:Vector2):
	if up==null:return super(at)
	# Only the monkey went down.
	put_down()
	speed=0.
	bored=g.behaviour.elapsed+d.get("sulk",12.)
	play("net_shake",1.,0.)
	start("put_back")

# --- What they were sent for ------------------------------------------------

func rounds(dt:float):
	if talk<=0. and gap()<17.:
		say("rounds",3.4)
		talk=randf_range(9.,17.)
	behind-=dt
	match key:
		"net_search","net_poke":
			slow(dt)
			if over():
				play("net_ready",1.,.3)
				goal=Vector2.INF
			return
	if turned:
		# It was right there.
		slow(dt)
		face(-facing_was,dt,7.)
		stride()
		if behind>0.:return
		turned=false
		behind=randf_range(7.,16.)
	if not goal.is_finite():
		for i in 12:
			goal=up.anywhere()
			if goal.distance_to(p.here)>5. and goal.distance_to(p.here)<20.:break
		plan=0.
	if behind<=0. and speed>.5:
		turned=true
		facing_was=ahead()
		behind=randf_range(1.4,2.4)
		if gap()<12. and randf()<.6:
			say("behind",1.8)
			talk=6.
		return
	if p.here.distance_to(goal)<.5 or not run_to(goal,d.get("upstairs",{}).get("walks",1.1),dt):
		play(["net_search","net_search","net_poke"].pick_random(),1.,.3)
		return
	stride()
var facing_was:=Vector2.DOWN
