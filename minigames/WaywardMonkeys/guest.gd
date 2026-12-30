extends "res://keeper.gd"
## Somebody without a net who has decided to do something about a monkey. The running about and
## the posing come from keeper.gd. folk.gd says who and why. The clips are made by
## assets_3d/source/generators/monkey_people.py.
const HANDS:=.46         # near enough to be grabbed
const SHAKE:=2.6         # how long somebody puts up with one on their head
const FREE:=6.           # presses of the jump button to wriggle out
const CLIPS:={"aww":["monkey_aww"],"photo":["take_a_photo"],"freeze":["monkey_freeze"],"laugh":["belly_laugh","point_out"],
	"shoo":["shoo_away","monkey_tell_off"],"scream":["monkey_scream"],"between":["monkey_between"]}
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

func hold(_dt:float):pass
func m_():return posse.m

func begin(id:String,more:={})->bool:
	if busy():
		# Being robbed or climbed on comes before anything else.
		if id not in ["robbed","climbed"] or doing in ["march","toss_"]:return false
		if doing=="climbed":return false
	elif not take_over():return false
	kind=id
	tries=0
	rest=0.
	speed=0.
	match id:
		"robbed":
			what=more.what
			until=g.behaviour.elapsed+folk.rules.get("chase",{}).get("robbed",9.)
			d={"run":randf_range(3.55,4.05)}
			play("monkey_where",2.4,.12)
			start("pat")
		"grab":
			until=g.behaviour.elapsed+folk.rules.get("chase",{}).get("grab",4.5)
			d={"run":3.3}
			folk.say(p,"grab",1.8)
			start("after")
		"climbed":
			likes=folk.nature(p) in ["aww","laugh","photo"]
			rode=0.
			folk.say(p,"welcome" if likes else "climbed",2.)
			play("monkey_welcome" if likes else "monkey_on_me",1.,.12)
			start("climbed")
		_:
			if not CLIPS.has(id):return give_way()
			folk.say(p,id,2.4)
			play(CLIPS[id].pick_random(),1.,.14)
			start("fuss")
	p.mind.why={"robbed":"After a monkey","grab":"After a monkey","climbed":"Has a monkey on them"}.get(id,"Watching a monkey")
	return true

func give_way()->bool:
	hand_back()
	return false

# --- Making a fuss ----------------------------------------------------------

func fuss(dt:float):
	slow(dt)
	if kind!="between":face(m_().here-p.here,dt,8.)
	if kind in ["scream","shoo"] and not let and since>.35:
		let=true
		if gap()<3.2:m_().scare.flinch(self)
	if over():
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
	clip.rate=clampf(speed/(3.8 if what_=="run" else 1.55),.5,1.5) if what_!="idle" else 1.

func play(id:String,rate:=1.,ease_:=.14):
	if id in ["run","walk","idle"]:
		if key==id:return
		posse.clips[id]=p.motions[id]
	super(id,rate,ease_)

# --- Going after it ---------------------------------------------------------

func pat(dt:float):
	slow(dt)
	face(m_().here-p.here,dt,8.)
	if since>.5:start("after")

func has_it()->bool:return kind!="robbed" or m_().loot.holding().any(func(w):return is_same(w,what))

func after(dt:float):
	var m=m_()
	if m.scare.stage in ["netted","held","thrown"] or posse.winner!=null:return hand_back()
	if not has_it():
		# It has dropped it. That will do.
		folk.say(p,"dropped",2.2)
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
	else:run_to(m.here if shut<.5 else last,d.run,dt)
	pace_()
	if rest>0. or shut>.2 or far>1.7:return
	var high:=height()
	if high>2.2 or ahead().dot((m.here-p.here).normalized())<.5 and far>.6:return
	play("monkey_lunge" if high<1.1 else "monkey_reach_up",1.25,.08)
	aimed=false
	start("reach")

func reach(dt:float):
	var m=m_()
	var hits:Array=clip.hits
	if clock<hits[0]:
		face(m.here+Vector2(m.velocity.x,m.velocity.z)*.18-p.here,dt,12.)
		go(ahead()*clampf(gap()-.7,0.,2.6),dt)
	else:go(ahead()*(1.2 if clock<hits[1] and gap()>.8 else 0.),dt)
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
	if kind=="robbed":
		if has_it():
			for slot in m.loot.order.duplicate():
				if is_same(m.body.loads[slot].what,what):m.loot.let_go(slot)
			folk.returned(what)
		folk.say(p,"got it back",2.6,what)
		m.scare.flinch(self)
		# Some of them have had quite enough.
		if folk.nature(p)!="grab":
			play("fist_pump",1.,.2)
			kind="fuss"
			return start("fuss")
	if not m.scare.hold(self):return start("after")
	folk.count.grabbed+=1
	folk.say(p,"held",2.4)
	# Anything of anybody's stays here.
	for slot in m.loot.order.duplicate():
		if folk.Creature.minded(m.body.loads[slot].what.asset)>.3:m.loot.give_back(m.loot.let_go(slot))
	out()
	play("monkey_hold",1.,.16)
	start("march")

# --- Seeing it out ----------------------------------------------------------

# The nearest open window, or a door. Out of doors, just over there will do.
func out():
	window={}
	var indoors:bool=g.world.daylight.sheltered(p.global_position+Vector3.UP*.5)
	var best:=INF
	if indoors:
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
		var a:=randf()*TAU
		spot=g.world.routes.safe(p.here+Vector2(sin(a),cos(a))*2.5)
		way=Vector3(sin(a),0,cos(a))

# Where a monkey is, held out in front.
func paws()->Vector3:
	var rig:Skeleton3D=p.body.rig
	return (rig.global_transform*rig.get_bone_global_pose(rig.find_bone("hand_L")).origin+rig.global_transform*rig.get_bone_global_pose(rig.find_bone("hand_R")).origin)*.5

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
	if m.people.who!=p:
		if since>.3:dismount()
		return
	if likes:
		speed=move_toward(speed,0.,dt*STOP)
		go(Vector2.ZERO,dt)
		if rode>9.:likes=false
		return
	if key!="monkey_on_me":play("monkey_on_me",1.,.2)
	# Round and round.
	speed=move_toward(speed,1.1,dt*4.)
	p.rotation.y+=dt*2.1*signf(sin(rode*1.3)+.2)
	go(ahead()*speed,dt)
	if rode>SHAKE and m.people.riding:
		var a:=randf()*TAU
		m.people.shake(Vector3(sin(a)*3.2,3.4,cos(a)*3.2))
		m.scare.flinch(self)
		folk.say(p,"shaken",2.)
		dismount()

func dismount():
	if doing!="climbed":return
	speed=1.4 if not likes else 0.
	play("monkey_gone",1.15,.12)
	kind="fuss"
	start("fuss")
