extends RefCounted
## One person, from the edge of the bank until they are back on it. They get in the way they get into
## most things, do two or three of whatever they came for, and get out again. afloat.gd has the water, the
## things that float on it and the lines are in people/voices/river.txt.
##
## Every clip for this takes the surface of the water to be 1.22 m above their feet. doing is the name
## of one of the functions here. Metres and seconds.
const TOP:=1.22
const FPS:=24.
const CRUISE:=.72        # swimming about, in no hurry
const HURRY:=1.25
const HEAVY:=11.
const DEEP:=1.05         # deep enough not to stand up in
const SOFT:=3            # this many landings on their stomach in a row, and over they go
const ROPE:=7.           # as far as anybody will walk for a go on a rope
# What they can come for, and how often each comes up when it is left to them.
const WANTS:={"about":30.,"back":22.,"ring":46.,"bed":40.,"sticks":26.,"handstand":16.,"splash":30.,"jump":26.,"swing":34.,"chat":18.}
const RIDES:={"ring":[["ring_loll",7.,18.,40.],["ring_twirl",4.,8.,16.],["ring_wave",2.,3.,10.],["ring_paddle",3.,7.,18.]],
	"bed":[["bed_sun",9.,22.,40.],["bed_front",8.,18.,30.],["bed_paddle",4.,8.,18.]],
	"raft":[["raft_lounge",9.,22.,40.],["raft_cheers",3.,5.,14.]]}
var a                    # afloat.gd
var g
var p
var lane:={}
var w                    # reach.gd
var wants:=[]
var doing:=""
var since:=0.
var at:=Vector2.ZERO
var y:=0.                # of their feet
var vel:=Vector3.ZERO
var speed:=0.
var to:=Vector2.ZERO
var then:=""             # what to do when they get there
var stroke:="swim"
var clip:={}
var key:=""
var clock:=0.
var rate:=1.
var old:=[]
var easing:=0.
var easeover:=.2
var f:={}                # the float they are on, or making for
var seat:=0
var left:=0              # things still to do
var hold:=0.             # seconds left of this one
var sore:=0              # times landed on lately
var sore_at:=-INF
var entry:="wade"
var vine:={}
var swing:=0.
var sticks:=[]           # {"node","at","by"}, for whoever is playing
var stick=null           # the one they are after
var held:MeshInstance3D
var found:=0
var ending:=false
var last:=""
var patience:=0.

static func can(af,lane_:Dictionary,want:String)->bool:
	match want:
		"ring","bed":return not af.places(lane_.end,26.,["ring"] if want=="ring" else ["bed","raft"]).is_empty()
		"swing":return not rope(af,lane_.deck).is_empty()
		"jump":return leap_ok(af,lane_)
	return WANTS.has(want)

# Somewhere with a rope hanging over it, that nobody is on.
static func rope(af,from:Vector2)->Dictionary:
	for v in af.vines.list:
		if v.held!=null or not af.Cat.entries[v.o.f.model].get("people",false):continue
		if stand_for(af,v).distance_to(from)<ROPE:return v
	return {}

# Where anybody stands to take hold of it: on the bank, in the way it faces backwards.
static func stand_for(af,v:Dictionary)->Vector2:
	if not v.has("stand"):v.stand=standing_room(af,v)
	return v.stand

static func standing_room(af,v:Dictionary)->Vector2:
	var ahead:Vector3=v.turn.z
	var top:=Vector2(v.top.x,v.top.z)
	var way:=Vector2(ahead.x,ahead.z).normalized()
	for i in range(3,15):
		var q:=top-way*i*.3
		if af.g.world.terrain.depth(q)<=0. and af.g.world.routes.safe(q).distance_to(q)<.35:return q
	return Vector2.INF

static func leap_ok(af,l:Dictionary)->bool:
	if not l.has("leap"):l.leap=drops_away(af,l)
	return l.leap

static func drops_away(af,l:Dictionary)->bool:
	var way:Vector2=(l.end-l.deck).normalized()
	var ground=af.g.world
	if ground.terrain.depth(l.deck)>.2:return false
	return [1.9,2.4,2.9].any(func(d):return ground.terrain.depth(l.deck+way*d)>1.15)

func setup(af,who,lane_:Dictionary,list:Array):
	a=af
	g=af.g
	p=who
	lane=lane_
	w=a.water(lane.end)
	wants=list
	left=randi_range(2,4)

# --- On the edge ------------------------------------------------------------

# They have walked there.
func begin():
	at=p.here
	y=p.position.y
	p.swim.wet=false
	p.hand.hide()
	p.velocity=Vector3.ZERO
	p.collision_layer=0
	var t:Dictionary=p.mind.get("traits",{}) if p.mind else {}
	var bold:float=(t.get("adventure",50)+t.get("fun",50)+t.get("energy",50))/150.
	if "swing" in wants:
		vine=rope(a,lane.deck)
		if vine:
			vine.held=p
			to=stand_for(a,vine)
			then="grab_rope"
			return start("walk")
	entry="wade"
	if leap_ok(a,lane) and (randf()<bold*.9 or "jump" in wants):
		entry=["jump_bomb","jump_bomb","jump_nose","jump_star","jump_flop"].pick_random() if randf()<.85 or bold<.4 else "jump_dive"
	if entry=="wade":
		start("wade")
	else:start("run_up")

# Been in for some time.
func plunge():
	p.hand.hide()
	p.velocity=Vector3.ZERO
	p.collision_layer=0
	entry=""
	wet()
	at=w.somewhere(lane.end,0.,7.,1.)
	y=afloat_()
	var list:Array=a.places(at,30.,[])
	if list and randf()<.72:
		f=list.slice(0,6).pick_random()[0]
		for row in list:if is_same(row[0],f):seat=row[1]
		f.riders[seat]=p
		hold=randf_range(20.,80.)
		part=0.
		start("ride")
	else:
		stroke="swim"
		hold=randf_range(4.,16.)
		to=w.somewhere(at,2.,7.,1.)
		start("roam")
	p.position=Vector3(at.x,y,at.y)

func way()->Vector2:return (lane.end-lane.deck).normalized()
func depth(q:Vector2)->float:return g.world.terrain.depth(q)
func bed(q:Vector2)->float:return g.world.ground(q).y
func size()->float:return p.body.spec.scale
func afloat_()->float:return w.level-TOP*size()

# Along the bank, to the rope.
func walk(dt:float):
	if since>14.:return start("wade")
	if go(to,1.5,dt):
		call(then)
		return
	y=bed(at)
	play("walk",speed/1.55)

func run_up(dt:float):
	speed=move_toward(speed,3.6,dt*9.)
	turn(way(),dt,12.)
	at+=way()*speed*dt
	y=bed(at)
	play("run",clampf(speed/3.6,.5,1.2))
	if depth(at+way()*.25)>.12 or since>1.6:leap(way()*2.7+Vector2.ZERO,3.7 if entry!="jump_dive" else 2.9)

func leap(flat:Vector2,up:float):
	a.count.jumped+=1
	vel=Vector3(flat.x,up,flat.y)
	play(entry,1.,.12)
	if randf()<.8:say("jump")
	start("air")

func air(dt:float):
	vel.y-=HEAVY*dt
	at+=Vector2(vel.x,vel.z)*dt
	y+=vel.y*dt
	turn(Vector2(vel.x,vel.z),dt,10.)
	if y>w.level-.35*size():return
	a.splash(Vector3(at.x,w.level,at.y),{"jump_bomb":2.2,"jump_flop":2.4,"jump_dive":.9}.get(entry,1.5))
	if entry=="jump_bomb":
		for q in near(3.4):if q.swim.dip.doing in ["tread","chat_","ride"] and randf()<.6:q.swim.dip.say("splashed")
	hat_off()
	if depth(at)<1.:
		y=bed(at)
		return start("wade")
	vel=Vector3(vel.x*.35,clampf(vel.y*.55,-4.2,-2.4),vel.z*.35)
	start("sink")

# Down, and up again in a stream of bubbles.
func sink(dt:float):
	wet()
	vel=vel.lerp(Vector3.ZERO,minf(1.,dt*3.2))
	vel.y+=(afloat_()-y)*9.*dt
	at+=Vector2(vel.x,vel.z)*dt
	y=maxf(y+vel.y*dt,bed(at)-.9)
	if since>.28 and key!="wet_up":play("wet_up",1.,.25)
	if since<1.5:return
	y=afloat_()
	a.splash(Vector3(at.x,w.level,at.y),.6)
	if randf()<.55:say("flop" if entry=="jump_flop" else "up")
	entry=""
	start("surface")

# A hat does not go under with whoever is in it. It stays on top, and sees the world.
func hat_off():
	if not p.outfit or not p.outfit.get("outer",{}).has("head"):return
	for row in g.animals.hats.wearing(p):
		if row.what.slot!="head":continue
		g.animals.hats.undress(p,row.what)
		var o=g.animals.lay(row.what,Vector3(at.x,w.level,at.y),false)
		if o:a.wash(o)
		if randf()<.6:say("hat")

# Water out of the eyes.
func surface(dt:float):
	wet()
	bob(dt)
	if over():next()

# In by inches.
func wade(dt:float):
	var deep:=depth(at)
	var out:=ending
	var goal:Vector2=lane.deck if out else lane.end
	if not out and deep>DEEP or not out and since>25.:
		if deep>DEEP:
			wet()
			a.splash(Vector3(at.x,w.level,at.y),.7)
			return next()
	if out and deep>DEEP and since<20.:return start("swim_out")
	if out and at.distance_to(lane.deck)<.14 or out and since>25.:return out_()
	var slow:float=.95-.45*clampf(deep,0.,1.)
	if not out and deep>.55 and key!="wade_cold" and randf()<dt*1.4:
		if randf()<.5:say("cold")
	move(goal,slow+(.25 if out else 0.),dt)
	y=lerpf(y,bed(at),minf(1.,dt*9.))
	p.swim.wet=deep>.75
	play("wade_cold" if not out and deep>.5 else "wade" if deep>.12 else "walk",clampf(speed/.9,.5,1.2))

func out_():
	var back=p
	over_()
	back.halt()
	back.cooldown=randf_range(1.5,4.)

# --- On a rope --------------------------------------------------------------

const GRIP:=2.15         # of their feet, below their hands
func grab_rope():
	turn(Vector2(vine.turn.z.x,vine.turn.z.z),1.,99.)
	swing=-.1
	play("rope_reach",1.,.2)
	start("rope_back")

func hands_at()->Vector3:return vine.top+vine.d*(vine.long-.25)

# A few steps back with it, and off.
func rope_back(dt:float):
	var ahead:Vector3=vine.turn.z
	var flat:=Vector2(ahead.x,ahead.z).normalized()
	var far:float=-asin(clampf((Vector2(vine.top.x,vine.top.z)-to).dot(flat)/vine.long,0.,.9))
	swing=lerpf(swing,far,minf(1.,dt*2.2))
	point_rope(0.)
	y=bed(at)
	if since<1.3:return
	if randf()<.9:say("swing")
	vel=Vector3(1.6/vine.long,0,0)   # radians a second
	a.count.swung+=1
	play("rope_hang",1.,.15)
	start("rope_off")

func point_rope(going:float):
	var ahead:Vector3=vine.turn.z
	a.vines.point(vine,Vector3.DOWN*cos(swing)+ahead*sin(swing),(Vector3.UP*sin(swing)+ahead*cos(swing))*going)

func rope_off(dt:float):
	vel.x+=-sin(swing)*13./vine.long*dt
	swing+=vel.x*dt
	point_rope(vel.x)
	var h:=hands_at()
	at=Vector2(h.x,h.z)
	y=h.y-GRIP*size()
	var over_it:=depth(at)>1.15
	if swing>.35 and over_it and (vel.x<1.1 or swing>.72) or since>4.:
		var ahead:Vector3=vine.turn.z
		var fast:float=vel.x*vine.long
		var go_:=ahead*cos(swing)*fast*1.05+Vector3.UP*(sin(swing)*fast+1.)
		vine.held=null
		vine={}
		if not over_it:return start("wade")
		entry=["jump_bomb","jump_star","jump_star","jump_flop"].pick_random()
		vel=go_
		play(entry,1.,.15)
		a.count.jumped+=1
		start("air")

# --- In the water -----------------------------------------------------------

func wet():p.swim.wet=true

func bob(dt:float):
	if at.is_finite():at+=w.going(at)*.6*dt
	y=lerpf(y,afloat_(),minf(1.,dt*5.))
	apart(dt)

# Not through one another, nor anything that is floating there, nor the bank.
func apart(dt:float):
	var by:=Vector2.ZERO
	for q in near(1.):if q!=p:by+=(at-q.here)*(1.-at.distance_to(q.here))
	for x in a.floats:
		if is_same(x,f):continue
		var far:float=a.wide(x)+.35
		if x.at.distance_to(at)<far:by+=(at-x.at).normalized()*(far-x.at.distance_to(at))*2.
	if w.has(at) and w.room(at)<.8:by+=w.off(at)*.5
	var next_:=at+by*dt*1.8
	if w.has(next_) and depth(next_)>DEEP*.9:at=next_

func near(far:float)->Array:return g.people.filter(func(q):return q!=p and q.visible and q.swim.dip and q.swim.phase=="play" and q.here.distance_to(p.here)<far)

# What now?
func next():
	wet()
	f={}
	if ending or left<=0 or wants.is_empty():return leave()
	left-=1
	var odds:={}
	for k in wants:odds[k]=WANTS.get(k,10.)*(.25 if k==last else 1.)
	if near(5.).is_empty():
		odds.erase("splash")
		odds.erase("chat")
	odds.erase("jump" if last!="jump" and left<2 else "")
	if rope(a,lane.deck).is_empty():odds.erase("swing")
	for k in ["ring","bed"]:if odds.has(k) and not can(a,{"end":at,"deck":lane.deck},k):odds.erase(k)
	if odds.is_empty():odds={"about":1.}
	var pick:String=g.animals.weighted(odds)
	last=pick
	match pick:
		"about":
			hold=randf_range(9.,20.)
			stroke=["swim","wet_doggy","wet_crawl","wet_backstroke"].pick_random()
			head_for(w.somewhere(at,3.,9.,1.),"roam")
		"back":head_for(w.somewhere(at,1.,4.,1.2),"lie_back")
		"handstand":head_for(w.somewhere(at,.5,2.5,1.),"handstand")
		"splash","chat":
			var q=near(5.).pick_random()
			var by:Vector2=(at-q.here).normalized() if at!=q.here else Vector2.RIGHT
			head_for(q.here+by*1.25,"splash_" if pick=="splash" else "chat_")
		"ring","bed":
			var list:Array=a.places(at,26.,["ring"] if pick=="ring" else ["bed","raft"])
			list=(list.filter(func(x):return w.clear(at,x[0].at))+list).slice(0,3)
			var got:Array=list.pick_random()
			f=got[0]
			seat=got[1]
			f.riders[seat]=p
			patience=18.
			start("chase_float")
		"sticks":
			if shared().is_empty():head_for(w.somewhere(at,1.,3.,1.5),"throw_sticks")
			else:after_stick()
		"jump","swing":
			# Out, round and in again.
			if pick=="swing":wants.erase("swing")
			again=pick
			leave()
var again:=""

func head_for(q:Vector2,what:String):
	to=q
	then=what
	if stroke=="" or what!="roam":stroke=["swim","swim","wet_doggy"].pick_random()
	start("swim_to")

func swim_to(dt:float):
	if since>22. or paddle(to,CRUISE,dt):
		if then in ["splash_","chat_","lie_back"]:hold=randf_range(6.,14.)
		start(then)

# One length of it. True when they are there, or as near as they are going to get.
func paddle(q:Vector2,fast:float,dt:float)->bool:
	var gap:=q-at
	if gap.length()<.25:return true
	if q.distance_to(course_to)>.4:
		course_to=q
		course=[] if w.clear(at,q) else w.path(at,q)
	while course and (at.distance_to(course[0])<.35 or course.size()>1 and w.clear(at,course[1])):course.pop_front()
	var ahead:Vector2=(course[0]-at).normalized() if course else gap.normalized()
	# Round the end of things.
	if not w.clear(at,at+ahead*minf(1.2,gap.length())):
		for i in range(1,7):
			var tried:=false
			for s in [1.,-1.]:
				var d:=ahead.rotated(i*.38*s)
				if w.clear(at,at+d*1.2):
					ahead=d
					tried=true
					break
			if tried:break
	speed=move_toward(speed,fast*clampf(gap.length()*1.2,.3,1.),dt*1.4)
	turn(ahead if stroke!="wet_backstroke" else ahead,dt,2.6)
	var go_=at+(facing()*speed+w.going(at)*.35)*dt
	if w.has(go_):at=go_
	else:
		speed*=.5
		at+=w.off(at)*dt*.4
	y=lerpf(y,afloat_(),minf(1.,dt*5.))
	apart(dt)
	play(stroke if speed>.18 else "tread",clampf(speed/CRUISE,.6,1.4))
	return false

var course:=[]           # the way round, if they cannot see it from here
var course_to:=Vector2.INF

func roam(dt:float):
	hold-=dt
	if hold<=0.:return next()
	if paddle(to,CRUISE,dt) or randf()<dt*.02:
		to=w.somewhere(at,3.,9.,1.)
		if randf()<.35:
			hold=minf(hold,randf_range(2.,5.))
			start("tread")

func tread(dt:float):
	bob(dt)
	hold-=dt
	play("tread" if fmod(since,7.)<5. else "wet_wave")
	if p.chat and not p.chat.over:return
	if hold<=0.:next()

func lie_back(dt:float):
	bob(dt)
	hold-=dt
	play("wet_back",1.,.5)
	p.rotation.y+=sin(since*.4)*.05*dt
	if since<dt*1.5 and randf()<.4:say("bliss")
	if hold<=0.:next()

func handstand(dt:float):
	bob(dt)
	if key!="wet_handstand":
		hat_off()
		play("wet_handstand",1.,.2)
		a.splash(Vector3(at.x,w.level,at.y),.5)
	if over():
		a.splash(Vector3(at.x,w.level,at.y),.7)
		if randf()<.6:say("ta_da")
		for q in near(6.):if q.swim.dip.doing in ["ride","tread"] and randf()<.3:q.swim.dip.say("applause")
		next()

func chat_(dt:float):
	bob(dt)
	hold-=dt
	var who:=near(3.)
	if who:turn(who[0].here-at,dt,3.)
	play("wet_chat" if int(since/5.)%2==0 else "tread")
	if since<dt*1.5:say("chat")
	elif who and randf()<dt*.16:(who.pick_random().swim.dip if randf()<.6 else self).say("chat")
	if hold<=0. or who.is_empty() and since>3.:next()

# Revenge is a dish best served all over somebody.
func splash_(dt:float):
	bob(dt)
	hold-=dt
	var who:=near(3.2)
	if who.is_empty():return next()
	turn(who[0].here-at,dt,6.)
	if key!="wet_splash" or over():
		play("wet_splash",randf_range(.95,1.2),.1)
		clock=0.
		struck_=false
		if randf()<.35:say("splash")
	if not struck_ and clock>clip.get("hits",[9])[0]:
		struck_=true
		a.splash(Vector3(at.x,w.level,at.y)+Vector3(facing().x,0,facing().y)*.8,.9)
		var d=who[0].swim.dip
		if randf()<.35:d.say("splashed")
		if d.doing in ["tread","chat_","roam","lie_back"] and randf()<.55:
			d.hold=randf_range(5.,9.)
			d.start("splash_")
	if hold<=0.:next()
var struck_:=false

# --- Diving sticks ----------------------------------------------------------

func shared()->Array:
	for q in [p]+near(9.):
		var s:Array=q.swim.dip.sticks.filter(func(x):return x.by==null)
		if s:return s
	return []

func throw_sticks(dt:float):
	bob(dt)
	if key!="wet_throw":
		play("wet_throw",1.,.2)
		struck_=false
		say("sticks")
	if not struck_ and clock>20.:
		struck_=true
		for i in 3:
			var q:Vector2=w.somewhere(at+facing()*1.6,.4,2.2,1.)
			var node:MeshInstance3D=g.animals.likeness({"asset":"diving_stick","variant":["Red","Yellow","Blue"][i],"state":""})
			var s:={"node":node,"at":q,"by":null,"down":false}
			sticks.append(s)
			var from:Vector3=p.global_position+Vector3.UP*(TOP+.35)*size()+Vector3(facing().x,0,facing().y)*.3
			g.animals.toss(node,from,Vector3(q.x,w.level,q.y),.9+i*.2,func():
				a.splash(Vector3(q.x,w.level,q.y),.35)
				if s not in sticks:return
				var on_bed:MeshInstance3D=g.animals.likeness({"asset":"diving_stick","variant":["Red","Yellow","Blue"][i],"state":""})
				g.world.add_child(on_bed)
				on_bed.global_position=Vector3(q.x,g.world.ground(q).y,q.y)
				s.node=on_bed
				s.down=true)
	if over():after_stick()

func after_stick():
	var list:=shared().filter(func(s):return s.down)
	if list.is_empty():
		for s in sticks:if s.by==null and not s.down:
			hold=1.
			return start("tread") if sore<9 else next()
		if found>0:say("sticks_won")
		found=0
		return next()
	list.sort_custom(func(x,z):return x.at.distance_squared_to(at)<z.at.distance_squared_to(at))
	stick=list[0]
	stick.by=p
	stroke="wet_crawl"
	to=stick.at
	then="dive_for"
	start("swim_to")

func dive_for(dt:float):
	if stick==null:return next()
	if key!="wet_dive":
		hat_off()
		play("wet_dive",1.,.18)
		a.splash(Vector3(at.x,w.level,at.y),.5)
		struck_=false
	at=at.lerp(stick.at,minf(1.,dt*2.))
	y=lerpf(y,afloat_(),minf(1.,dt*5.))
	if not struck_ and clock>clip.get("grabs",58):
		struck_=true
		if is_instance_valid(stick.node):stick.node.queue_free()
		for q in [p]+near(99.):q.swim.dip.sticks.erase(stick)
		found+=1
		a.count.sticks+=1
		held=g.animals.likeness({"asset":"diving_stick","variant":"Red","state":""})
		g.world.add_child(held)
	if over():
		a.splash(Vector3(at.x,w.level,at.y),.5)
		drop()
		stick=null
		if randf()<.5:say("stick")
		after_stick()

func drop():
	if is_instance_valid(held):held.queue_free()
	held=null

# --- On something that floats --------------------------------------------------

func chase_float(dt:float):
	patience-=dt
	if patience<=0. or not f or f.riders[seat]!=p:
		let_go()
		return next()
	var s:=place()
	var out:Vector3=(Vector3(at.x,0,at.y)-Vector3(f.at.x,0,f.at.y)).normalized()
	var by:Vector2=f.at+Vector2(out.x,out.z)*(a.wide(f)+.18)
	stroke="swim"
	if paddle(by,HURRY,dt) or at.distance_to(f.at)<a.wide(f)+.42:
		from=p.global_position
		play(how()+"_on" if how()!="raft" else "bed_on",1.,.2)
		turn(f.at-at,1.,99.)
		a.splash(Vector3(at.x,w.level,at.y),.5)
		start("climb_on")
	if s==Transform3D():pass
var from:=Vector3.ZERO

func how()->String:return f.d.get("how","ring")

# Where they go on it, with the water at their 1.22.
func place()->Transform3D:
	var row:Array=f.d.seats[seat]
	var t:Transform3D=f.o.node.global_transform*Transform3D(Basis(Vector3.UP,deg_to_rad(row[3])),Vector3(row[0],row[1],row[2]))
	return t*Transform3D(Basis(),Vector3(0,-TOP*size(),0))

func climb_on(dt:float):
	var t:=smoothstep(.15,.95,clampf(clock/maxf(1.,clip.get("frames",40)-1.),0.,1.))
	var goal:=place()
	p.global_transform=Transform3D(p.global_basis.orthonormalized().slerp(goal.basis.orthonormalized(),minf(1.,dt*3.+t*.1)),from.lerp(goal.origin,t))
	at=p.here
	y=p.position.y
	if over():
		a.count.rides+=1
		hold=randf_range(28.,75.)
		part=0.
		start("ride")
		if randf()<.4:say("bliss")
var part:=0.
var lounging:=""

func ride(dt:float):
	hold-=dt
	part-=dt
	var t:=place()
	p.global_transform=t
	at=p.here
	y=p.position.y
	p.swim.wet=false
	if lounging.ends_with("_oof"):
		if not over():return
		part=0.
	if part<=0.:
		var rows:Array=RIDES[how()]
		var odds:={}
		for i in rows.size():odds[str(i)]=rows[i][3]*(.15 if rows[i][0]==lounging else 1.)
		if f.at.distance_to(f.home)>a.TETHER*1.3:
			for i in rows.size():if rows[i][0].ends_with("_paddle"):odds[str(i)]=200.
		var r:Array=rows[int(g.animals.weighted(odds))]
		lounging=r[0]
		part=randf_range(r[1],r[2])
		play(lounging,randf_range(.9,1.1),.7)
	if randf()<dt*.012:say("bliss")
	if p.mind and p.mind.get("needs",[]) and randf()<dt*.3:hold=0.
	if hold<=0. or ending:
		slip_off()

# What their paddling does to it.
func pull()->Vector2:
	if doing!="ride" or not lounging.ends_with("_paddle"):return Vector2.ZERO
	return (f.home-f.at).limit_length(1.)*.42+Vector2(facing().x,facing().y)*.05

func slip_off():
	var side:Vector2=w.off(f.at)
	if side==Vector2.ZERO:side=Vector2.RIGHT.rotated(randf()*TAU)
	let_go()
	p.global_transform=Transform3D(Basis(Vector3.UP,p.global_basis.get_euler().y),p.global_position)
	y=p.position.y
	vel=Vector3(side.x*.9,-.6,side.y*.9)
	a.splash(Vector3(at.x,w.level,at.y),.9)
	entry="off"
	start("sink")

func let_go():
	if f and seat<f.riders.size() and f.riders[seat]==p:f.riders[seat]=null
	f={}

# Something has come down on them from above. It had fur.
func landed_on(hard:float):
	if doing not in ["ride","climb_on"]:return
	sore=sore+1 if g.behaviour.elapsed-sore_at<9. else 1
	sore_at=g.behaviour.elapsed
	if sore>=SOFT or hard>8. and randf()<.4:
		a.count.tipped+=1
		say("tipped")
		f.tipping+=Vector2.RIGHT.rotated(randf()*TAU)*3.
		sore=0
		hold=0.
		return slip_off()
	say("landed")
	lounging=how()+"_oof" if how()!="raft" else "bed_oof"
	play(lounging,1.,.06)
	clock=0.
	part=9.

# And this one was a foot, on the top of the head.
func pushed_under():
	if not head_up():return
	vel=Vector3(0,-3.,0)
	entry="dunk"
	dunked=g.behaviour.elapsed
	hat_off()
	play("wet_dunk",1.,.06)
	a.splash(Vector3(at.x,w.level,at.y),1.1)
	start("under")
var dunked:=-INF

func under(dt:float):
	vel.y+=(afloat_()-y)*11.*dt-vel.y*2.6*dt
	y+=vel.y*dt
	if over():
		y=afloat_()
		say("dunked")
		if randf()<.5 or left<1:hold=randf_range(2.,5.)
		else:hold=1.
		start("tread")

# Something down there has had a look at their toes.
func nibbled():
	if doing=="ride":return say("bumped")
	if not head_up():return
	say("nibbled")
	a.splash(Vector3(at.x,w.level,at.y),.8)
	if ending:return leave()
	var near_:Array=a.places(at,11.,[]).filter(func(x):return w.clear(at,x[0].at))
	if near_:
		let_go()
		f=near_[0][0]
		seat=near_[0][1]
		f.riders[seat]=p
		patience=16.
		start("chase_float")
	elif randf()<.6:leave()
var wake_:=0.

func head_up()->bool:return p.swim.phase=="play" and p.swim.wet and doing in ["swim_to","roam","tread","chat_","splash_","surface","lie_back","chase_float"]
func crown()->Vector3:
	var rig:Skeleton3D=p.body.rig
	return rig.global_transform*rig.get_bone_global_pose(rig.find_bone("head")).origin+Vector3.UP*.17*size()

# --- Out --------------------------------------------------------------------

func leave():
	ending=true
	if doing in ["ride","climb_on"]:return slip_off()
	if doing in ["swim_out","wade","air","sink","rope_off","rope_back","under","run_up","walk"]:return
	# Whichever way out is nearest.
	var best:Dictionary=lane
	if again=="":
		# In sight, for choice. The far side of an island is a long way round.
		var far:=func(l)->float:return l.end.distance_to(at)+(0. if w.clear(at,l.end) else 9.)
		for from_ in g.lanes:
			var l:Dictionary=a.bank(from_)
			if l.pool.get("natural",false) and not l.pool.has("beach") and w.has(l.end) and depth(l.deck)<.3 and far.call(l)+(4. if is_same(best,lane) else 0.)<far.call(best) and g.spacing.vacant(g,l.deck,[p]):best=l
	lane=best
	p.swim.lane=lane
	stroke="swim"
	closing=false
	start("swim_out")

func swim_out(dt:float):
	if since>60.:return start("wade")
	if not closing:
		closing=at.distance_to(lane.end)<.8 or at.distance_to(lane.deck)<minf(4.5,lane.end.distance_to(lane.deck)+.3) or paddle(lane.end,CRUISE*1.1,dt)
		return
	if depth(at)<DEEP*.95:return start("wade")
	# The last bit is straight in, under whatever is growing there.
	speed=move_toward(speed,CRUISE,dt*1.4)
	at=at.move_toward(lane.deck,speed*dt)
	turn(lane.deck-at,dt,4.)
	y=lerpf(y,afloat_(),minf(1.,dt*5.))
	play("swim")
	if at.distance_to(lane.deck)<.14:start("wade")
var closing:=false

# In it already, however that came about, and wanting to be out.
func fetch():
	at=p.here
	y=p.position.y
	p.velocity=Vector3.ZERO
	p.collision_layer=0
	leave()

# Called in by somebody, and not going round again.
func come_in():
	again=""
	leave()

# --- Every step ---------------------------------------------------------------

func start(what:String):
	doing=what
	since=0.

func drive(dt:float)->bool:
	if doing=="":begin()
	if p==null:return true
	since+=dt
	call(doing,dt)
	if p==null:return true
	if doing=="wade" and ending and again!="" and depth(at)<.1:
		# Round again. This time with more of a run at it.
		ending=false
		wants=wants.filter(func(k):return k!="jump") if again=="jump" else wants
		entry=["jump_bomb","jump_star","jump_flop","jump_nose"].pick_random()
		if again=="swing":
			vine=rope(a,lane.deck)
			if vine:
				vine.held=p
				to=stand_for(a,vine)
				then="grab_rope"
				start("walk")
				again=""
				return true
		again=""
		to=lane.deck
		then="again_"
		start("walk")
	if doing not in ["ride","climb_on"]:
		p.position=Vector3(at.x,y,at.y)
		wake_-=dt
		if wake_<=0. and p.swim.wet and y>w.level-TOP*size()-.3:
			wake_=.42 if speed>.3 and doing in ["swim_to","roam","chase_float","swim_out"] else 1.5
			a.ripples.ring(Vector3(at.x,w.level,at.y),.18,.62+speed*.35,1.5,.34)
	draw(dt)
	return true

func again_():
	if leap_ok(a,lane):start("run_up")
	else:start("wade")

func facing()->Vector2:return Vector2(sin(p.rotation.y),cos(p.rotation.y))
func turn(d:Vector2,dt:float,quick:float):
	if d.length()>.01:p.rotation.y=lerp_angle(p.rotation.y,atan2(d.x,d.y),minf(1.,dt*quick))

func move(q:Vector2,fast:float,dt:float):
	speed=move_toward(speed,fast,dt*3.)
	turn(q-at,dt,7.)
	at=at.move_toward(q,speed*dt)

func go(q:Vector2,fast:float,dt:float)->bool:
	move(q,fast,dt)
	return at.distance_to(q)<.06

func play(what:String,rate_:=1.,ease_:=.3):
	rate=rate_
	if key==what:return
	var c:Dictionary=p.motions[what] if p.motions.has(what) else g.clip(p.styles,"prop",what)
	if c.is_empty():return
	old.clear()
	var rig:Skeleton3D=p.body.rig
	for i in rig.get_bone_count():old.append([rig.get_bone_pose_rotation(i),rig.get_bone_pose_position(i)])
	easing=ease_
	easeover=maxf(ease_,.01)
	key=what
	clip=c
	clock=0.

func over()->bool:return clip.is_empty() or not clip.get("loop",false) and clock>=clip.frames-1.

func draw(dt:float):
	if clip.is_empty():return
	clock+=dt*clip.get("fps",FPS)*rate
	if g.cam.global_position.distance_squared_to(p.global_position)>3600. and not held:return
	p.pending_pose=null
	p.body.origin.transform=Transform3D.IDENTITY
	p.body.pose(clip,fmod(clock,clip.frames) if clip.get("loop",false) else minf(clock,clip.frames-1.))
	if easing>0.:
		easing-=dt
		var k:=clampf(easing/easeover,0.,1.)
		k=k*k*(3.-2.*k)
		var rig:Skeleton3D=p.body.rig
		for i in old.size():
			rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(old[i][0],k))
			rig.set_bone_pose_position(i,rig.get_bone_pose_position(i).lerp(old[i][1],k))
	if is_instance_valid(held):
		var rig:Skeleton3D=p.body.rig
		held.global_transform=rig.global_transform*rig.get_bone_global_pose(rig.find_bone("hand_R"))*Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(0,-.06,-.05))

func say(what:String):
	if p==null or p.chat!=null and not p.chat.over:return
	var line:String=a.line(what,p)
	if line:g.speech.say(p,line,2.4)

# Somebody else wants them, or they have gone.
func over_():
	if p==null:return
	let_go()
	if vine:vine.held=null
	vine={}
	drop()
	for s in sticks:if is_instance_valid(s.node) and s.node.is_inside_tree():s.node.queue_free()
	sticks.clear()
	if is_instance_valid(p):
		p.collision_layer=2
		p.transform=Transform3D(Basis(Vector3.UP,p.global_basis.get_euler().y),p.position)
		p.body.origin.transform=Transform3D.IDENTITY
		p.gait=""
		p.swim.dip=null
	p=null
