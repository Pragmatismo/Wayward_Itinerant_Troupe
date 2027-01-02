extends "res://keeper.gd"
## Somebody without a net who has decided to do something about a monkey. The running about and
## the posing come from keeper.gd. folk.gd says who and why. The clips are made by
## assets_3d/source/generators/monkey_people.py.
const HANDS:=.46         # near enough to be grabbed
const NUT:=20.4          # the frame it leaves their hand
const CLIPS:={"aww":["monkey_aww"],"photo":["take_a_photo"],"freeze":["monkey_freeze"],"laugh":["belly_laugh","point_out"],
	"shoo":["shoo_away","monkey_tell_off"],"scream":["monkey_scream"],"between":["monkey_between"],"peanut":["throw_a_peanut"],"soaked":["soaked"]}
var folk
var kind:=""
var what:={}             # what it took
var until:=0.
var tries:=0
var window={}            # the way out for monkeys
var spot:=Vector2.ZERO
var way:=Vector3.ZERO
var let:=false
var likes:=false
var rode:=0.
var robbed:=false        # while it was up there
var wait_:=0.            # they do not all set off at once
var whose=null           # who they are helping

func hold(_dt:float):pass
func m_():return posse.m

func begin(id:String,more:={})->bool:
	cool(99.)
	if busy():
		# Being robbed or climbed on comes before anything else.
		if id not in ["robbed","climbed","soaked"] or doing in ["march","toss_"]:return false
		if doing=="climbed":
			# First things first. It is still up there.
			if id=="robbed":
				what=more.what
				robbed=true
			return id=="robbed"
	elif not take_over():return false
	var after_it:bool=doing!="" and kind=="robbed" and has_it()
	kind=id
	wait_=more.get("wait",0.)
	tries=0
	rest=0.
	speed=0.
	match id:
		"robbed":
			what=more.what
			until=g.behaviour.elapsed+folk.rules.get("chase",{}).get("robbed",9.)
			d=legs(3.55,4.05)
			play("monkey_where",2.4,.12)
			start("pat")
		"help":
			what=more.what
			whose=more.whose
			until=g.behaviour.elapsed+folk.rules.get("chase",{}).get("help",7.)
			d=legs(3.3,4.)
			if randf()<.75:folk.say(p,"help",2.,what)
			play("point_out",1.6,.12)
			start("pat")
		"grab":
			until=g.behaviour.elapsed+folk.rules.get("chase",{}).get("grab",4.5)
			d=legs(3.3,3.5)
			folk.say(p,"grab",1.8)
			start("after")
		"climbed":
			likes=folk.fond(p)
			rode=0.
			robbed=after_it
			freeze=randf_range(.95,1.6)
			folk.say(p,"welcome" if likes else "climbed",2.)
			play("monkey_welcome" if likes else "monkey_shock",1.,.12)
			start("climbed")
		_:
			if not CLIPS.has(id):return give_way()
			folk.say(p,id,2.4)
			play(CLIPS[id].pick_random(),1.,.14)
			start("fuss")
	p.mind.why={"robbed":"After a monkey","help":"Helping to catch a monkey","grab":"After a monkey","climbed":"Has a monkey on them"}.get(id,"Watching a monkey")
	return true

# They were only standing there smiling at it.
func another(id:String)->bool:
	if doing!="fuss" or kind=="scream":return false
	kind=id
	let=false
	folk.say(p,id,2.2)
	play(CLIPS[id].pick_random(),1.,.14)
	start("fuss")
	return true

func give_way()->bool:
	hand_back()
	return false

# What they were like at school sports day. The lively ones can really go.
func legs(slow_:float,fast:float)->Dictionary:
	var r:Dictionary=folk.rules.get("sprint",{})
	var t:Dictionary=p.mind.get("traits",{}) if p.mind else {}
	var fit:=clampf(float(t.get("energy",50))*.01+randf_range(-.15,.15),0.,1.)
	gait=0.
	wind=1.
	return {"run":lerpf(slow_,fast,fit),"sprint":lerpf(r.get("slowest",5.),r.get("fastest",6.2),fit),"wind":lerpf(2.6,5.5,fit),"gathers":r.get("gathers",1.),"turns":r.get("turns",3.2)}

# --- Making a fuss ----------------------------------------------------------

func fuss(dt:float):
	slow(dt)
	if kind not in ["between","soaked"]:face(m_().here-p.here,dt,8.)
	if kind in ["scream","shoo"] and not let and since>.35:
		let=true
		if gap()<3.2:m_().scare.flinch(self)
	if kind=="peanut" and not let and clock>=NUT:
		let=true
		if m_().jig.ready():m_().jig.tossed(p.position+p.basis.z*.4+Vector3.UP*1.25,p)
	if over() or kind=="peanut" and clock>NUT+26.:
		let=false
		if kind=="scream":
			# And off.
			var away:Vector2=(p.here-m_().here).normalized()
			spot=g.world.routes.safe(p.here+away.rotated(randf_range(-.5,.5))*randf_range(4.,7.))
			d={"run":3.4}
			return start("flee")
		hand_back()

func flee(dt:float):
	if since>3.5 or p.here.distance_to(spot)<.5 or not run_to(spot,d.run,dt):return hand_back()
	pace_()

# Legs, going at whatever speed they are going.
func pace_():
	var what_:="run" if speed>2.2 else "walk" if speed>.2 else "idle"
	if key!=what_:
		play(what_,1.,.14)
	clip.rate=clampf(speed/(3.8 if what_=="run" else 1.55),.5,1.75) if what_!="idle" else 1.

func play(id:String,rate:=1.,ease_:=.14):
	if key==id and id in ["run","walk","idle"]:return
	super(id,rate,ease_)

# --- Going after it ---------------------------------------------------------

func pat(dt:float):
	slow(dt)
	face(m_().here-p.here,dt,8.)
	if since>.5+wait_:start("after")

func resume():start("after")
func tantrum():play("monkey_tell_off",1.9,.10)
func enraged()->Dictionary:
	until+=7.
	return {"run":d.run*1.08,"sprint":d.sprint*1.06,"wind":d.wind*1.5}

func has_it()->bool:return kind not in ["robbed","help"] or m_().loot.holding().any(func(w):return is_same(w,what))

func after(dt:float):
	var m=m_()
	if m.scare.stage in ["netted","held","thrown"] or posse.winner!=null:return hand_back()
	if not has_it():
		# It has dropped it. That will do.
		if kind!="help":folk.say(p,"dropped",2.2)
		return hand_back()
	if g.behaviour.elapsed>until or posse.at_home() or shut>3. or height()>2.6 and gap()<2.5 and since>2.:
		folk.say(p,"gave up "+kind,2.4,what)
		play("monkey_tell_off",1.,.2)
		kind="fuss"
		return start("fuss")
	if talk<=0.:
		folk.say(p,"chasing "+kind,1.6,what)
		talk=randf_range(2.2,4.)
	var far:=gap()
	if far<.55:
		speed=move_toward(speed,0.,dt*STOP)
		face(m.here-p.here,dt)
		go(Vector2.ZERO,dt)
	else:run_to(m.here if shut<.5 else last,d.run,dt,true)
	pace_()
	if rest>0. or shut>.2 or far>1.7:return
	var high:=height()
	if high>2.2 or ahead().dot((m.here-p.here).normalized())<.5 and far>.6:return
	play("monkey_lunge" if high<.5 else "monkey_reach_over" if high<1.32 else "monkey_reach_up",1.25,.08)
	aimed=false
	carried=speed*gait
	start("reach")

func reach(dt:float):
	var m=m_()
	var hits:Array=clip.hits
	if clock<hits[0]:
		face(m.here+Vector2(m.velocity.x,m.velocity.z)*.18-p.here,dt,12.)
		go(ahead()*clampf((gap()-.78)*6.,0.,maxf(2.8,carried+.6)),dt)
	else:
		# Still going, for as long as their legs can keep up with the rest of them.
		gait=0.
		carried=move_toward(carried,0.,dt*7.)
		go(ahead()*(maxf(1.2,carried) if clock<hits[1] and gap()>.7 else carried*.5),dt)
	if clock>=hits[0] and clock<=hits[1]:
		var rig:Skeleton3D=p.body.rig
		var a:Vector3=rig.global_transform*rig.get_bone_global_pose(rig.find_bone("hand_L")).origin
		var b:Vector3=rig.global_transform*rig.get_bone_global_pose(rig.find_bone("hand_R")).origin
		var near:float=((a+b)*.5).distance_to(m.heart())
		if near<HANDS and not posse.walled(eye(),m.heart()) and m.scare.lucky<=0. and m.scare.stage in ["","flinch","bolt","dazed"]:
			return got_hold()
	if over():
		tries+=1
		rest=randf_range(.3,.8)
		start("after")

func got_hold():
	var m=m_()
	if kind in ["robbed","help"]:
		if has_it():
			for slot in m.loot.order.duplicate():
				if is_same(m.body.loads[slot].what,what):m.loot.let_go(slot)
			folk.returned(what)
		folk.say(p,"got it back" if kind=="robbed" else "helped",2.6,what)
		m.scare.flinch(self)
		# Some of them have had quite enough.
		if folk.nature(p)!="grab":
			play("fist_pump",1.,.2)
			kind="fuss"
			return start("fuss")
	if not m.scare.hold(self):return start("after")
	keep()
	play("monkey_hold",1.,.16)
	start("march")

# --- Seeing it out ----------------------------------------------------------

# It is in their hands. Anything of anybody's stays here.
func keep():
	var m=m_()
	folk.count.grabbed+=1
	folk.say(p,"held",2.4)
	for slot in m.loot.order.duplicate():
		if folk.Creature.minded(m.body.loads[slot].what.asset)>.3:m.loot.give_back(m.loot.let_go(slot))
	out()

# Out of doors already? Under the sky, or on the outside of the nearest door.
func open_air()->bool:
	var sky=g.world.daylight
	if not sky.sheltered(p.global_position+Vector3.UP*.5) or not sky.sheltered(m_().global_position+Vector3.UP*.1):return true
	for q in g.world.openings+g.world.doors:
		var by:Vector3=q.frame.to_local(p.global_position)
		if absf(by.z)>1.4 or absf(by.x)>1.6:continue
		var inside:int=g.airing.side(q)
		if inside and signf(by.z)!=float(inside):return true
	return false

# The nearest open window, or a door. Out of doors, just over there will do, and never back in.
func out():
	window={}
	var best:=INF
	if not open_air():
		for q in g.world.openings+g.world.doors:
			var glass:bool=q.has("panes")
			if glass and (q.amount<.6 or not g.airing.fresh.has(q.id)) or not glass and (not q.has("panels") or q.get("cubicle",false) or q.get("sliding",false) or q.get("locked",false)):continue
			var inside:int=g.airing.side(q)
			if inside==0:continue
			var at:Vector3=q.frame.to_global(Vector3(0,0,inside*(.72 if glass else .95)))
			var stand:=Vector2(at.x,at.z)
			var far:float=p.here.distance_to(stand)*(1. if glass else 1.6)
			if far>=best or far>20.:continue
			var way_:PackedVector2Array=g.world.routes.route(p.here,stand,.7)
			if way_.is_empty() or way_[-1].distance_to(stand)>.75:continue
			best=far
			window=q
			spot=way_[-1]
			var thru:Vector3=q.frame.to_global(Vector3(0,0,-inside*1.))-q.frame.global_position
			way=Vector3(thru.x,0,thru.z).normalized()
	if not window:
		var sky=g.world.daylight
		var most:=-INF
		for i in 16:
			var d_:=Vector2.RIGHT.rotated(TAU*i/16.+randf()*.3)
			var v:=randf()*.6
			for far in [1.4,2.8,4.2]:
				var q:Vector2=p.here+d_*far
				if not sky.sheltered(g.world.ground(q)+Vector3.UP*.5):v+=1.
				if g.world.routes.walled(p.here,q):v-=1.5
				if not g.world.terrain.pool_at(q).is_empty():v-=.4
			if v>most:
				most=v
				way=Vector3(d_.x,0,d_.y)
		spot=g.world.routes.safe(p.here+Vector2(way.x,way.z)*1.6)
		if g.world.routes.walled(p.here,spot) or sky.sheltered(g.world.ground(spot)+Vector3.UP*.5):spot=p.here

func march(dt:float):
	if m_().scare.keeper!=self:return slipped()
	if talk<=0.:
		folk.say(p,"marching",2.2)
		talk=randf_range(3.,5.)
	var there:bool=p.here.distance_to(spot)<.22 or since>9. or not run_to(spot,1.7,dt)
	play("monkey_carry" if speed>.3 else "monkey_hold",1.,.16)
	if not there:return
	face(Vector2(way.x,way.z),dt,9.)
	speed=0.
	if ahead().dot(Vector2(way.x,way.z))>.97:
		if window and window.has("panels") and not window.open:g.world.toggle(window,true)
		play("monkey_toss",1.,.12)
		let=false
		folk.say(p,"out you go",2.4)
		start("toss_")

func toss_(dt:float):
	go(Vector2.ZERO,dt)
	face(Vector2(way.x,way.z),dt,12.)
	if not let and clock>=clip.release:
		let=true
		if m_().scare.keeper==self:
			folk.count.thrown+=1
			m_().scare.thrown(aim_out())
	if over():
		let=false
		hand_back()

# Just enough to clear the sill, and no more.
func aim_out()->Vector3:
	var m=m_()
	var fast:=4.6
	if not window:return way*3.+Vector3.UP*2.6
	var sill:float=window.frame.global_position.y
	var gap_:float=absf((window.frame.global_position-m.position).dot(way))
	var t:=gap_/fast
	var target:float=sill+.20 if window.has("panes") else m.position.y
	# Through the middle of it.
	var side_:=way.cross(Vector3.UP)
	m.position+=side_*(window.frame.global_position-m.position).dot(side_)
	return way*fast+Vector3.UP*clampf((target-m.position.y)/maxf(t,.05)+.5*m.RISE*t,.8,5.)

func slipped():
	folk.count.wriggled+=1
	folk.say(p,"slipped",2.2)
	play("monkey_gone",1.2,.15)
	kind="fuss"
	start("fuss")

# --- With one on their head -------------------------------------------------

func climbed(dt:float):
	rode+=dt
	var m=m_()
	if likes:
		if m.people.who!=p:
			if since>.3:dismount()
			return
		slow(dt)
		# Not for ever, and not after that.
		if rode>9. or robbed:
			likes=false
			since=0.
			folk.say(p,"enough",2.)
		return
	if clear_head(dt,folk.nature(p)=="grab"):return
	if m.scare.stage=="held" and m.scare.keeper==self:
		keep()
		play("monkey_hold",1.,.16)
		return start("march")
	dismount()

func threw():
	folk.count.pushed+=1
	folk.say(p,"shaken",2.)
	# And they will have that back.
	var m=m_()
	for slot in m.loot.order.duplicate():
		var had:Dictionary=m.body.loads[slot].what
		if is_same(had.get("owner"),p):m.loot.give_back(m.loot.let_go(slot))

# It has gone, one way or another.
func dismount():
	if doing!="climbed":return
	if robbed:
		robbed=false
		if m_().loot.holding().any(func(w):return is_same(w,what)):
			doing="fuss"
			begin("robbed",{"what":what})
			return
	speed=0.
	play("monkey_gone",1.15,.12)
	kind="fuss"
	start("fuss")
