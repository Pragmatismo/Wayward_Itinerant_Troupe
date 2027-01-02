extends RefCounted
## People are furniture too, only less reliable. Up them, sit on their shoulders, spring off, or
## straight between their legs. tricks.gd asks this first, because they are usually in the way of
## whatever is behind them. What they make of it is in folk.gd. Metres and seconds.
const REACH:=.40         # past its own nose, to get hold of somebody
const UP:=2.8            # how fast it goes up one
const HURRY:=3.9         # and running
const ROUND:=3.          # radians a second, round to the other side
const OUT:=.27           # from the middle of them to the middle of it
const PERCH:=Vector2(-.165,.125)   # up from the top of their neck, and back
const BLIND:=.04         # and with its paws over their eyes
const SPRING:=6.9        # upwards, off somebody's shoulders
const SHOVE:=5.7         # and off their back
const AHEAD:=1.0         # sees a pair of legs this far off
const LANE:=.38          # and this far to one side
const GHOST:=.45         # does not bump into them for this long afterwards
var m
var g
var who=null
var side:=Vector3.BACK   # from them to it
var high:=0.
var riding:=false
var peeping:=0.
var sat:=0.
var ghost:=0.
var from:=Vector3.ZERO
var to:=Vector3.ZERO
var fwd:=Vector3.ZERO
var long:=.2
var pace:=0.
var count:={"up":0,"ride":0,"spring":0,"legs":0,"shaken":0}

func setup(monkey):
	m=monkey
	g=m.g

static func head(p)->Vector3:
	var rig:Skeleton3D=p.body.rig
	return rig.global_transform*rig.get_bone_global_pose(rig.find_bone("head")).origin

# Which way up somebody's neck is, in the world.
static func leaning(p)->Basis:
	var rig:Skeleton3D=p.body.rig
	var i:=rig.find_bone("neck")
	return (rig.global_basis*rig.get_bone_global_pose(i).basis*rig.get_bone_global_rest(i).basis.inverse()).orthonormalized()

func there(p)->bool:return is_instance_valid(p) and p.visible and p.floor_id==g.map_id and not p.asleep and not p.swim.phase

# Lying on something, or up to the neck. Not for climbing, but they have still got their glasses on.
func bathing(p)->bool:return is_instance_valid(p) and p.visible and p.swim.dip and (p.swim.dip.doing=="ride" or p.swim.dip.head_up())

# Whoever is nearest in that direction.
func ahead(d:Vector3,reach:float,wide:float):
	var best=null
	var most:=reach
	for p in g.local_cast():
		if not there(p):continue
		var by:Vector3=p.global_position-m.position
		if by.y>1. or by.y<-1.5:continue
		by.y=0.
		var far:=by.dot(d)
		if far<-.05 or far>most or absf(by.dot(d.cross(Vector3.UP)))>wide:continue
		most=far
		best=p
	return best

func up(push:Vector2,run:bool)->bool:
	for d in m.tricks.ways(push):
		var p=ahead(d,OUT+m.WIDE+REACH+m.pace*.04,.34)
		if p==null or ghost>0.:continue
		var at:Vector3=p.global_position
		if not m.tricks.ray(m.tricks.heart(),at+Vector3.UP*clampf(m.position.y-at.y+.25,.3,1.4)).is_empty():continue
		who=p
		side=Vector3(m.position.x-at.x,0,m.position.z-at.z)
		side=side.normalized() if side.length()>.02 else -d
		high=clampf(m.position.y-at.y,.05,1.3)
		riding=false
		sat=0.
		count.up+=1
		m.tricks.hold={}
		m.tricks.begin("person")
		if g.folk:g.folk.climbed(p)
		return true
	return false

func climb(dt:float,push:Vector2,run:bool,scramble:bool):
	if not there(who):return m.tricks.done(Vector3.UP)
	if m.asked>0.:return spring(push,run)
	if not scramble:
		return m.tricks.done(side*1.6+Vector3.UP*(1.5 if riding else .5))
	var at:Vector3=who.global_position
	var top:=head(who)
	var p:=Vector3(push.x,0,push.y)
	if riding:
		sat+=dt
		var facing:float=who.rotation.y
		var ahead_:=Vector3(sin(facing),0,cos(facing))
		# Behind and over the top of their head, whichever way they bend. Further off for a big hat.
		var lean:=leaning(who)
		var k=g.posse.keepers.get(who)
		var blind:bool=k!=null and k.doing=="blinded"
		# Further up, to get both arms round the front.
		peeping=move_toward(peeping,1. if blind else 0.,dt*6.)
		m.position=top+lean*Vector3(0,lerpf(PERCH.x,BLIND,peeping),lerpf(-PERCH.y,-.055,peeping)-(.035 if who.outfit and who.outfit.get("outer",{}).has("head") else 0.))
		m.velocity=Vector3.ZERO
		side=-ahead_
		m.rotation.y=lerp_angle(m.rotation.y,facing,minf(1.,dt*16.))
		m.body.play("blindfold" if blind else "ride",1.4,.12)
		m.show_at(Transform3D(lean,m.position),dt)
		return
	var out:=p.dot(side)
	var across:=p.dot(side.cross(Vector3.UP))
	if absf(across)>.45:side=side.rotated(Vector3.UP,-across*ROUND*dt).normalized()
	var want:=(HURRY if run else UP)*(1. if out<.5 else -1.)
	high+=want*dt
	if high<0.:return m.tricks.done(side)
	if at.y+high>top.y-.36:
		riding=true
		count.ride+=1
		if g.menu:g.menu.tell("spring","Space to spring off, whichever way you are pushing",3.5,2)
		if g.folk:g.folk.ridden(who)
		return
	m.position=at+side*OUT+Vector3.UP*high
	m.velocity=Vector3.UP*want
	m.rotation.y=atan2(-side.x,-side.z)
	m.body.play("scramble",clampf(want/m.Creature.moves("macaque").scramble.pace,-2.,2.6),.07)
	m.show_at(Transform3D(Basis(side.cross(Vector3.UP),side,Vector3.UP),at+side*(OUT-m.WIDE)+Vector3.UP*(high+.19)),dt)

# Off them and away, landing at a run.
func spring(push:Vector2,run:bool):
	var d:=Vector3(push.x,0,push.y)
	if d.length()<.2:
		var look:=Vector2(0,-1).rotated(-g.eye.yaw)
		d=Vector3(look.x,0,look.y) if riding else side
	d=d.normalized()
	count.spring+=1
	var up_:=SPRING if riding else SHOVE
	var p=who
	m.tricks.done(d*(m.RUN*1.12 if run else 3.4)+Vector3.UP*up_)
	m.rotation.y=atan2(d.x,d.z)
	m.held=true
	m.leap()
	if g.folk:g.folk.sprung(p)

# Thrown off.
func shake(way:Vector3):
	if who==null:return
	count.shaken+=1
	m.tricks.done(way)
	m.tricks.shy=.5
	m.leap(false)

# --- Between their legs -----------------------------------------------------

func between(d:Vector3)->bool:
	if not m.standing or ghost>0.:return false
	var p=ahead(d,AHEAD+m.pace*.05,LANE)
	if p==null or p.job:return false
	var middle:Vector3=p.global_position
	if absf(middle.y-m.position.y)>.3 or middle.distance_to(m.position)<.25:return false
	var end:=middle+d*.72
	end.y=m.position.y
	var low:=Vector3.UP*.13
	if not m.tricks.ray(m.position+low,Vector3(middle.x,m.position.y,middle.z)+low).is_empty() or not m.tricks.ray(Vector3(middle.x,m.position.y,middle.z)+low,end+low).is_empty() or not m.tricks.fits(end):return false
	who=p
	from=m.position
	to=end
	fwd=(to-from).normalized()
	pace=maxf(m.pace,m.RUN)*1.08
	long=from.distance_to(to)/pace
	count.legs+=1
	m.tricks.hold={}
	m.tricks.spent=true
	m.tricks.begin("legs")
	if g.folk:g.folk.between(p)
	return true

func through(_dt:float):
	var t:=clampf(m.tricks.since/long,0.,1.)
	var at:=from.lerp(to,t)
	at.y=maxf(g.world.ground(Vector2(at.x,at.z)).y,lerpf(from.y,to.y,t)-.05)
	m.position=at
	m.velocity=fwd*pace
	m.rotation.y=atan2(fwd.x,fwd.z)
	m.body.play("slide",1.6,.06)
	m.show_at(Transform3D(Basis(Vector3.UP,m.rotation.y),m.position),_dt)
	if t>=1.:
		m.tricks.done(fwd*pace)
		m.standing=true
		m.off=0.

# Whichever way it ended.
func left():
	who=null
	riding=false
	ghost=GHOST
