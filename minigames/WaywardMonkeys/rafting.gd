extends RefCounted
## Across a river without getting wet: on rubber rings, on air beds, on rafts, on whoever is on those, on
## the heads of whoever is not, and by whatever is hanging down. What floats and who is in the water is
## runtime/water, and this is the monkey's side of it. Metres and seconds.
##
## A vine is held on to with either button. Under only hangs on. Over goes up it. Pushing swings it, the
## jump button leaves with something extra, and letting go goes wherever it was going already.
const REACH:=.52         # from its hands to the vine
const HANDS:=.44         # how high those are
const HEAVY:=12.5
const PUMP:=7.5          # what pushing adds, with the swing
const START:=3.4         # and when it has nearly stopped
const FASTEST:=8.2
const WIDEST:=1.25       # radians from straight down
const CLIMB:=1.7
const FLING:=1.12        # how much of it goes with it on letting go
const LIFT:=1.5
const LEAP:=4.9          # for jumping off instead
const KEEP:=.8           # of how fast what it is standing on was going
var m
var g
var under_=null          # the block it is standing on
var was_at:=Transform3D()
var pushed:=Vector3.ZERO
var falling:=0.
var was_standing:=false
var vine:={}
var down:=1.             # how far down it
var go:=Vector3.ZERO     # how fast, across the way it hangs
var facing:=Vector3.FORWARD
var last:={}             # not the same one again at once
var let:=9.
var count:={"on":0,"bounced":0,"heads":0,"vines":0,"flung":0}

func setup(monkey):
	m=monkey
	g=m.g

# --- Every step, before the monkey does anything ------------------------------

func tick(dt:float):
	let+=dt
	wading(dt)
	if g.afloat.floats.is_empty() and g.afloat.vines.list.is_empty():return
	g.afloat.follow(m.here)
	if is_instance_valid(under_) and m.standing:
		var by:Transform3D=under_.global_transform*was_at.affine_inverse()
		var from:Vector3=m.position
		m.position=by*from
		m.rotation.y+=by.basis.get_euler().y
		m.anchor+=m.position-from
		pushed=pushed.lerp((m.position-from)/maxf(dt,.0001),minf(1.,dt*8.))
	var block=below()
	if was_standing and not m.standing and is_instance_valid(under_) and m.velocity.y>1. and m.tricks.doing=="":m.velocity+=Vector3(pushed.x,0,pushed.z)*KEEP
	was_standing=m.standing and block!=null
	if block!=under_:
		if block!=null:
			pushed=Vector3.ZERO
			count.on+=1
			# Down onto something that does not give, or not hard enough for it to.
			if falling>1.:land(block,falling)
			if g.menu:g.menu.tell("float","It gives. Hold jump as you land to go up again, and mind who is on it",4.,2)
		under_=block
	if is_instance_valid(under_):was_at=under_.global_transform
	falling=m.hard

# Ripples, and how wet it is.
func wading(dt:float):
	wake-=dt
	if not m.wet or wake>0.:return
	wake=.3 if m.pace>.4 else 1.1
	var level=g.world.terrain.water_level(m.here)
	if level!=null:g.afloat.ripples.ring(Vector3(m.position.x,level,m.position.z),.10,.38+m.pace*.12,1.1,.5)
var wake:=0.

# The float it is on, if it is on one.
func on_()->Dictionary:return under_.get_meta("float") if is_instance_valid(under_) and m.standing and under_.has_meta("float") else {}

func below():
	if not m.standing:return null
	for by in [Vector3.ZERO,Vector3(.08,0,0),Vector3(-.08,0,0),Vector3(0,0,.08),Vector3(0,0,-.08)]:
		var hit:Dictionary=m.tricks.ray(m.position+by+Vector3.UP*.2,m.position+by-Vector3.UP*.16)
		if hit:return hit.collider if hit.collider.has_meta("float") or hit.collider.has_meta("swimmer") else null
	return null

func land(block,hard:float):
	if block.has_meta("float"):g.afloat.struck(block.get_meta("float"),m.position,hard)
	elif block.has_meta("swimmer"):
		count.heads+=1
		g.afloat.dunk(block.get_meta("swimmer"))

# Off something stretched tight. What there is of it to give back.
func spring(block,hard:float)->float:
	if not block.has_meta("float") and not block.has_meta("swimmer"):return 1.
	land(block,hard)
	falling=0.
	count.bounced+=1
	return float(block.get_meta("float").d.get("bounce",1.)) if block.has_meta("float") else .95

# --- Vines --------------------------------------------------------------------

func hands()->Vector3:return m.position+Vector3.UP*HANDS

func catch(push:Vector2)->bool:
	if m.wet or g.afloat.vines.list.is_empty():return false
	var ahead:Vector3=Vector3(m.velocity.x,0,m.velocity.z)*.04
	for row in g.afloat.vines.near(hands()+ahead,REACH):
		var v:Dictionary=row[1]
		if v.held!=null or is_same(v,last) and let<.55:continue
		if m.standing and row[2]>v.long-.02 and v.top.y-v.long>m.position.y+.75:continue
		var at:Vector3=v.top+v.d*row[2]
		if not m.tricks.ray(m.heart(),at).is_empty():continue
		vine=v
		v.held=m
		down=clampf(row[2],.45,v.long-.06)
		go=m.velocity+v.v*down
		go-=v.d*go.dot(v.d)
		go=go.limit_length(FASTEST)
		var flat:=Vector3(m.velocity.x,0,m.velocity.z)
		if flat.length()<.5:flat=Vector3(push.x,0,push.y) if push else Vector3(sin(m.rotation.y),0,cos(m.rotation.y))
		facing=flat.normalized()
		count.vines+=1
		m.tricks.begin("vine")
		if g.menu:g.menu.tell("vine","Push to swing, hold Over to go up, and let go at the far end. Or jump",4.5,2)
		return true
	return false

func climb(dt:float,push:Vector2,run:bool,grab:bool,scramble:bool):
	var t=m.tricks
	if not grab and not scramble or not is_instance_valid(vine.o.node):return off(false)
	if m.asked>0.:return off(true)
	var p:=Vector3(push.x,0,push.y)
	var d:Vector3=vine.d
	var along:=p-d*p.dot(d)
	# Up it, or a little way down by hanging on with both hands and pushing nowhere.
	if scramble:down=maxf(.42,down-CLIMB*(1.35 if run else 1.)*dt)
	go+=(Vector3.DOWN-d*Vector3.DOWN.dot(d))*HEAVY*dt
	if along.length()>.2:
		var with_:=go.dot(along.normalized())
		if go.length()<1.1:go+=along*START*dt
		elif with_>-.3:go+=along*PUMP*maxf(.25,-d.y)*dt*(.35 if go.length()>5.5 else 1.)
		else:go+=along*1.6*dt
	go*=exp(-dt*.10)
	go=go.limit_length(FASTEST)
	var before:=d
	d=(d*down+go*dt).normalized()
	if d.angle_to(Vector3.DOWN)>WIDEST:
		d=before
		go*=-.2
	# Not through a trunk, or anybody's parasol.
	var grip:Vector3=vine.top+d*down
	var hit:Dictionary=t.ray(vine.top+before*down,grip+(grip-(vine.top+before*down)).normalized()*.16) if go.length()>.05 else {}
	if hit:
		go=go.bounce(hit.normal)*.45
		d=before
		grip=vine.top+d*down
	go-=d*go.dot(d)
	g.afloat.vines.point(vine,d)
	var flat:=Vector3(go.x,0,go.z)
	var want:=p if p.length()>.3 else flat if flat.length()>.9 and flat.normalized().dot(facing)>-.2 else Vector3.ZERO
	if want:facing=facing.slerp(want.normalized(),minf(1.,dt*7.)).normalized() if facing.dot(want.normalized())>-.98 else facing.rotated(Vector3.UP,.3)
	var up:=-d
	var back:=-(facing-up*facing.dot(up)).normalized()
	m.position=grip+back*m.WIDE-Vector3.UP*.19
	m.velocity=go
	m.rotation.y=atan2(facing.x,facing.z)
	if scramble and down>.43:m.body.play("scramble",1.3,.08)
	else:m.body.play("cling",1.,.14)
	m.show_at(Transform3D(Basis(back.cross(up),back,up),grip),dt)

func off(jump:bool):
	var v:=vine
	var carry:Vector3=go*FLING
	# Going up already is worth having. Coming down is not anybody's fault.
	carry.y=maxf(carry.y,0.)*.9+(LEAP if jump else LIFT if carry.length()>2. else 0.)
	count.flung+=1
	m.tricks.done(carry)
	last=v
	let=0.
	m.asked=0.
	if jump:
		m.jumping=true
		m.off=9.
		m.jumps+=1
		m.body.play("rise",1.1,.06,true)

# However that came about.
func left():
	if vine.is_empty():return
	if is_same(vine.held,m):vine.held=null
	g.afloat.vines.point(vine,vine.d,go/maxf(.4,down)*.8)
	vine={}
