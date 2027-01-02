extends RefCounted
## Anything with a back on it: horses, cows and sheep. Up the side of one, and then it is a floor
## that goes for walks. Nobody steers. What there is to stand on is in runtime/animals/backs.gd, and
## it goes wherever the animal's bones go, so a neck that is down for the grass is a way up.
## Something with toss in its file objects to being sat on the head of. Metres and seconds.
const REACH:=.42         # past its own nose, to get hold of one
const UP:=2.3
const HURRY:=3.2
const ALONG:=1.7         # and along the side of it
const NECK:=1.5          # up a neck
const LEAP:=5.6          # upwards, off the side of one
const KEEPS:=3.4         # seconds from leaving its nose until anybody can lay a hand on it
const SEAT:=.13          # above the bones of its head
const KEEP:=.9           # how much of its speed you have when you jump off
var m
var g
var who=null             # whoever it is on, in any way at all
var side:=1.
var along:=0.
var high:=0.
var neck:=-1.            # how far up it, 0 to 1, or not
var turned:=true         # whoever is pushing has let go since it came up the front, so back means back
var sat:=0.
var sliding:=-1.         # seconds since it started down somebody's nose, or not
var perched:=Vector3.ZERO # and where on its head it was when it did
var cross:=.7            # how long this one will put up with it
var pushed:=Vector3.ZERO # how fast what it is standing on is going
var under_=null          # the block it is standing on
var was_standing:=false
var bounced:=0
var ghost:=0.
var count:={"up":0,"on":0,"heads":0,"tossed":0,"bounced":0}

func setup(monkey):
	m=monkey
	g=m.g

func backs():return g.animals.backs

# --- Every step, before the monkey does anything ----------------------------

# Whatever it is standing on has moved, and it has gone too.
func tick(dt:float):
	backs().follow(m.here)
	ghost-=dt
	var had=who
	who=null
	if m.tricks.doing=="beast":
		who=had if is_instance_valid(had) else null
		return
	if is_instance_valid(under_) and (m.standing or m.tricks.doing=="pull_up"):
		var by:Transform3D=backs().by(under_)
		var from:Vector3=m.position
		if m.tricks.doing=="pull_up":
			m.tricks.from=by*m.tricks.from
			m.tricks.to=by*m.tricks.to
		m.position=by*from
		var round_:=by.basis.get_euler().y
		m.rotation.y+=round_
		m.anchor+=m.position-from
		pushed=pushed.lerp((m.position-from)/maxf(dt,.0001),minf(1.,dt*10.))
	var block=below()
	# Off it, and it was going somewhere.
	if was_standing and not m.standing and m.tricks.doing=="" and is_instance_valid(under_) and m.velocity.y>1.:
		m.velocity+=Vector3(pushed.x,0,pushed.z)*KEEP
		under_=null
	was_standing=m.standing and block!=null
	if block!=under_:
		if block!=null and under_==null:
			pushed=Vector3.ZERO
			count.on+=1
			if g.menu and not block.has_meta("canvas"):g.menu.tell("beast","It goes where it likes. Jump, when it is somewhere you like too",4.,2)
		under_=block
	if block!=null:who=block.get_meta("beast")
	if m.bounces!=bounced:
		bounced=m.bounces
		soft()
	sitting(dt)

func below():
	if m.tricks.doing=="pull_up":
		var hit:Dictionary=m.tricks.ray(m.tricks.to+Vector3.UP*.15,m.tricks.to-Vector3.UP*.25)
		return hit.collider if hit and hit.collider.has_meta("beast") else null
	if not m.standing:return null
	for by in [Vector3.ZERO,Vector3(.08,0,0),Vector3(-.08,0,0),Vector3(0,0,.08),Vector3(0,0,-.08)]:
		var hit:Dictionary=m.tricks.ray(m.position+by+Vector3.UP*.2,m.position+by-Vector3.UP*.16)
		if hit:return hit.collider if hit.collider.has_meta("beast") else null
	return null

# Came down on something like a cushion. It gives, and says so.
func soft():
	for a in backs().made:
		if not a.def.get("springy",false) or a.here.distance_to(m.here)>.8 or a.pen!=null:continue
		count.bounced+=1
		if a.body.has_clip("squash"):
			a.clear()
			a.act("squash")
			if randf()<.4:a.say("cross")
		return

# --- On its head --------------------------------------------------------------

# Nobody likes that.
func sitting(dt:float):
	var t:Dictionary=who.def.get("toss",{}) if who!=null else {}
	if t.is_empty() or under_==null or under_.get_meta("bone") not in t.on or who.body.clip==t.get("clip","toss"):
		sat=maxf(0.,sat-dt*.5)
		return
	annoyed(dt)

func annoyed(dt:float):
	var t:Dictionary=who.def.get("toss",{})
	if t.is_empty():return
	if sat<=0.:cross=randf_range(t.after[0],t.after[1])
	sat+=dt
	if sat<cross:return
	sat=0.
	var a=who
	a.clear()
	if t.has("nose"):
		# It has to be somewhere while this goes on, and that is on the end of its nose.
		perched=m.position
		if m.tricks.doing!="beast":take_hold(a)
		neck=1.
		sliding=0.
		m.scare.say()
	# Nobody is going to get in the way of this.
	m.scare.lucky=maxf(m.scare.lucky,4.)
	if a.pen!=null:
		a.body.play("toss",1.,.08,true)
		a.idle_left=2.5
		g.animals.later.append([g.behaviour.elapsed+g.animals.moves(a.def.body).toss.release/24.,fling.bind(a)])
	else:a.act("toss",Callable(),{"release":fling.bind(a)})

# Down the front of its face, a moment's reflection, and then the other direction.
func nose(dt:float):
	sliding+=dt
	var c:Dictionary=g.animals.moves(who.def.body).toss
	var clock:float=who.body.clock if who.body.clip=="toss" else 0.
	if sliding>4. or who.body.clip!="toss" and sliding>.5:return m.tricks.done(Vector3(sin(who.rotation.y),0,cos(who.rotation.y))*2.)
	var rig:Skeleton3D=who.body.rig
	var bone:=rig.find_bone("head")
	var at:Transform3D=rig.global_transform*rig.get_bone_global_pose(bone)*rig.get_bone_global_rest(bone).affine_inverse()
	var n:Array=who.def.toss.nose
	var end:Vector3=at*Vector3(n[0],n[1],n[2])
	var l:=line(who)
	var top:Vector3=l[2][0] if l else end
	var t:=smoothstep(3.,c.lands,clock)
	var down:=(end-top).normalized()
	var over:Vector3=(at.basis*Vector3.UP.lerp(Vector3.BACK,.5)).normalized()
	var up_:=Vector3.UP.slerp(over,.65*t) if t>0. else Vector3.UP
	var spot:Vector3=top.lerp(end,t)
	if clock<3.:spot=perched.lerp(spot,clampf(clock/3.,0.,1.))
	m.position=spot
	m.velocity=Vector3.ZERO
	var ahead:=Vector3(sin(who.rotation.y),0,cos(who.rotation.y))
	m.rotation.y=atan2(ahead.x,ahead.z)
	m.body.play("slide" if t>.02 and t<.98 else "sit",1.2,.12)
	var z:=(ahead-up_*ahead.dot(up_)).normalized()
	m.show_at(Transform3D(Basis(up_.cross(z).normalized(),up_,z),spot),dt)

# Up comes the head. Mostly forwards, and always a long way.
func fling(a):
	if who!=a or not is_instance_valid(a):return
	var t:Dictionary=a.def.toss
	sliding=-1.
	count.tossed+=1
	var ahead:=Vector3(sin(a.rotation.y),0,cos(a.rotation.y))
	var best:=ahead
	var most:=-INF
	for i in 7:
		var d:=ahead.rotated(Vector3.UP,deg_to_rad(randf_range(-t.wide,t.wide)))
		# Out into the open, if there is any.
		var from:Vector3=m.position+Vector3.UP*.7
		var hit:Dictionary=m.tricks.ray(from,from+d*6.+Vector3.UP*2.)
		var v:float=(6. if hit.is_empty() else from.distance_to(hit.position))+randf()*2.
		if v>most:
			most=v
			best=d
	if m.tricks.doing:m.tricks.done()
	ghost=.6
	under_=null
	was_standing=false
	m.position+=Vector3.UP*.15
	m.rotation.y=atan2(best.x,best.z)
	# Under a roof it goes flatter.
	var rise:=randf_range(t.up[0],t.up[1])
	if m.tricks.ray(m.position+Vector3.UP*.3,m.position+Vector3.UP*2.2+best*1.6):rise=minf(rise,3.4)
	m.scare.thrown(best*randf_range(t.out[0],t.out[1])+Vector3.UP*rise)
	# It keeps whatever it had, and has a moment to get up and go.
	m.scare.lucky=KEEPS
	m.scare.flung=true
	a.say("cross")
	if g.menu:g.menu.tell("toss","Not on the head. It is ticklish",3.5,2)

# --- Up the side of one -------------------------------------------------------

func there(a)->bool:return is_instance_valid(a) and a in g.animals.list and a.visible

func wide(a)->float:
	var w:=0.
	for row in a.def.back:w=maxf(w,row[3])
	return w*.5*a.size_()

# How far along it goes, and how high the top of it is there, in its own space.
func back_(a)->Array:
	var lo:=INF
	var hi:=-INF
	var top:=0.
	for row in a.def.back.slice(0,3 if a.def.back.size()>3 else 1):
		lo=minf(lo,minf(row[1][2],row[2][2]))
		hi=maxf(hi,maxf(row[1][2],row[2][2]))
		top=maxf(top,maxf(row[1][1],row[2][1])+row[4]*.5)
	return [lo*a.size_()+.16,hi*a.size_()-.16,top*a.size_()]

func local(a)->Vector3:return Basis(Vector3.UP,-a.rotation.y)*(m.position-a.global_position)
func world_(a,p:Vector3)->Vector3:return a.global_position+Basis(Vector3.UP,a.rotation.y)*p

# Straight up its face, for anybody who can jump that high. One looking out over a door has no side to go up.
const CHIN:=1.05         # this far below the top of its head is near enough
const NOSE:=.95          # and this far in front
func face_up(d:Vector3)->bool:
	for a in backs().made:
		if not there(a) or a.def.back.size()<=3 or not a.def.has("toss") or a.body.clip==a.def.toss.get("clip","toss") or local(a).z<back_(a)[1]:continue
		var l:=line(a)
		if l.is_empty():continue
		var top:Vector3=l[2][0]
		var by:Vector3=top-m.position
		var high_:float=top.y-m.heart().y
		if high_>CHIN or high_<-.3:continue
		by.y=0.
		if by.length()>NOSE or by.length()>.2 and d.dot(by.normalized())<.3 or not m.tricks.place_ray(m.heart(),top+Vector3.UP*.15).is_empty():continue
		neck=1.
		turned=false
		# That woke it up.
		if a.pen!=null:
			a.body.play("stand",1.,.25)
			a.idle_left=4.
		return take_hold(a)
	return false

func up(push:Vector2,run:bool)->bool:
	if ghost>0. or m.wet:return false
	for d in m.tricks.ways(push):
		if who==null and face_up(d):return true
		# Already on one, and there is a neck in front.
		if who!=null and under_!=null:
			var ahead:=Vector3(sin(who.rotation.y),0,cos(who.rotation.y))
			if who.def.back.size()>3 and d.dot(ahead)>.55 and local(who).z>back_(who)[1]-.45 and under_.get_meta("bone")!="head":
				neck=0.
				turned=true
				return take_hold(who)
			continue
		for a in backs().made:
			if not there(a) or a.def.get("springy",false):continue
			var by:=local(a)
			var b:=back_(a)
			if by.y>b[2]-.25 or by.y<-.6 or by.z<b[0]-.3 or by.z>b[1]+.3:continue
			var gap:float=absf(by.x)-wide(a)
			if gap>m.WIDE+REACH+m.pace*.04:continue
			var to:Vector3=Basis(Vector3.UP,a.rotation.y)*Vector3(-signf(by.x),0,0)
			if d.dot(to)<.35:continue
			if not m.tricks.place_ray(m.tricks.heart(),world_(a,Vector3(signf(by.x)*wide(a),by.y+.2,by.z))).is_empty():continue
			side=signf(by.x) if by.x!=0. else 1.
			along=clampf(by.z,b[0],b[1])
			high=clampf(by.y,.02,b[2]-.3)
			neck=-1.
			return take_hold(a)
	return false

func take_hold(a)->bool:
	who=a
	count.up+=1
	m.tricks.hold={}
	m.tricks.begin("beast")
	return true

func climb(dt:float,push:Vector2,run:bool,scramble:bool):
	if not there(who) or not who.def.has("back"):return m.tricks.done(Vector3.UP)
	var p:=Vector3(push.x,0,push.y)
	if sliding>=0.:return nose(dt)
	if neck>=0.:return mane(dt,p,run,scramble)
	var out:Vector3=Basis(Vector3.UP,who.rotation.y)*Vector3(side,0,0)
	var on:Vector3=Basis(Vector3.UP,who.rotation.y)*Vector3.BACK
	if m.asked>0.:
		ghost=.3
		var d:=p if p.length()>.2 and p.normalized().dot(out)>-.2 else out
		m.tricks.done(d.normalized()*(m.RUN if run else 3.)+Vector3.UP*LEAP*.8)
		m.held=true
		return m.leap()
	if not scramble:
		ghost=.25
		return m.tricks.done(out*1.2)
	var b:=back_(who)
	along=clampf(along+p.dot(on)*ALONG*dt,b[0],b[1])
	var want:=(HURRY if run else UP)*(1. if p.dot(out)<.5 else -1.)
	high+=want*dt
	if high<0.:return m.tricks.done(out*.6)
	var stand_off:float=wide(who)+m.WIDE-.02
	if high>b[2]-.34:
		# Over the top.
		var top:=world_(who,Vector3(side*.05,b[2]+.05,along))
		var hit:Dictionary=m.tricks.ray(top+Vector3.UP*.35,top-Vector3.UP*.5)
		if hit:top=hit.position
		m.position=world_(who,Vector3(side*stand_off,high,along))
		if hit and hit.collider.has_meta("beast"):
			under_=hit.collider
			pushed=Vector3.ZERO
		return m.tricks.up_to(top,-out,0.)
	m.position=world_(who,Vector3(side*stand_off,high,along))
	m.velocity=Vector3.UP*want
	m.rotation.y=atan2(-out.x,-out.z)
	m.body.play("scramble",clampf(want/m.Creature.moves("macaque").scramble.pace,-2.,2.6),.07)
	m.show_at(Transform3D(Basis(out.cross(Vector3.UP),out,Vector3.UP),world_(who,Vector3(side*(stand_off-m.WIDE),high+.19,along))),dt)

# Hand over hand up the back of its neck, and then a seat with a view.
func line(a)->Array:
	var rows:Array=a.def.back.slice(-3)
	var out:=[]
	for m_ in backs().made.get(a,[]).slice(-3):
		var half:Vector3=m_.body.get_child(0).shape.size*.5
		out.append([m_.body.global_transform*Vector3(0,half.y,-half.z),m_.body.global_transform*Vector3(0,half.y,half.z),m_.body.global_basis])
	return out if out.size()==rows.size() else []

func mane(dt:float,p:Vector3,run:bool,scramble:bool):
	var l:=line(who)
	if l.is_empty():return m.tricks.done(Vector3.UP)
	var ahead:=Vector3(sin(who.rotation.y),0,cos(who.rotation.y))
	if m.asked>0.:
		ghost=.3
		var d:=p.normalized() if p.length()>.2 else ahead
		m.tricks.done(d*(m.RUN if run else 3.4)+Vector3.UP*LEAP)
		m.rotation.y=atan2(d.x,d.z)
		m.held=true
		return m.leap()
	if not scramble:
		ghost=.25
		return m.tricks.done(-ahead*.8+Vector3.UP*.8)
	var long:float=l[0][0].distance_to(l[0][1])+l[1][0].distance_to(l[1][1])
	if p.length()<.2 or p.dot(ahead)>0.:turned=true
	if p.dot(ahead)<-.4 and turned:neck-=dt*NECK/long
	else:neck=minf(1.,neck+dt*NECK*(1.3 if run else 1.)/long)
	if neck<0.:return m.tricks.done(-ahead*1.4+Vector3.UP*.4)
	m.velocity=Vector3.ZERO
	m.rotation.y=lerp_angle(m.rotation.y,who.rotation.y,minf(1.,dt*16.))
	if neck>=1.:
		if sat<=0. and who.body.clip!="toss":count.heads+=1
		# Between the ears.
		var seat:Vector3=l[2][0]+Vector3.UP*.02
		m.position=seat
		m.body.play("sit",1.2,.16)
		m.show_at(Transform3D(Basis(Vector3.UP,who.rotation.y),seat),dt)
		# Up there it is between the two of them.
		m.scare.lucky=maxf(m.scare.lucky,.5)
		if who.body.clip!="toss":annoyed(dt)
		return
	var row:Array=l[0] if neck<.5 else l[1]
	var at:Vector3=row[0].lerp(row[1],neck*2. if neck<.5 else neck*2.-1.)
	var b:Basis=row[2]
	m.position=at
	m.body.play("scramble",1.3,.1)
	m.show_at(Transform3D(Basis(b.z.cross(b.y).normalized()*-1.,b.y,b.z).orthonormalized(),at+b.y*.01),dt)

func left():
	neck=-1.
	sliding=-1.
	sat=0.
