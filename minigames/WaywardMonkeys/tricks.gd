extends RefCounted
## Everything the monkey does with its hands: scrambling up things, swinging from them, pulling
## itself over the top, and running along anything thin. monkey.gd is feet on the ground.
## Where there is to hold on comes from runtime/holds.gd. Metres and seconds.
##
## doing is "" when none of this is happening.

# --- Scrambling (hold scramble)
const UP_IT:=2.5         # how fast it goes up
const HURRY:=3.3         # and with run held
const OVER:=.36          # how near a wall has to be
const BREATH:=1.75       # seconds up something rough before it starts to slip
const KICK:=3.6          # jumping off a wall, outwards
const KICK_UP:=5.0       # and upwards
# --- Pulling itself up
const HIGHEST:=.86       # the highest edge it can get over, from its feet
const PULL:=.24
# --- Swinging (hold grab)
const REACH:=.7          # how near its hands have to be
const HANG:=Vector3(0,.74,.05)   # where its hands are, from its feet
const HEAVY:=17.         # what pulls a swing back down
const PUMP:=15.          # what pushing adds
const FLING:=1.2         # how much of the swing it takes with it on letting go
const LIFT:=2.3          # and how much it helps itself
const LEAP:=2.6          # more again for jumping off instead
const FASTEST:=11.       # radians a second
# --- Running along things
const SNAP:=.27          # how near it has to land
const ALONG:=.52         # and how nearly in line, 1 is exactly
const TURN_OFF:=.16      # seconds of steering away before it steps off
const GAP:=.26           # jumps this far to the next rail by itself
const PIVOT:=.74
var m
var g
var holds
var doing:=""
var since:=9.            # how long it has been doing it
var let:=9.              # how long since it let go of something
var last=null            # what that was
var hold:={}             # the rail or edge in hand
var u:=0.                # how far along it
var way:=Vector3.ZERO    # along it
var fwd:=Vector3.ZERO    # the way a swing is going
var angle:=0.
var spin:=0.
var slide:=0.
var speed:=0.
var away:=0.
var wall:=Vector3.ZERO   # out from the wall
var at:=Vector3.ZERO     # on the wall, level with its middle
var move:=Vector3.ZERO
var breath:=BREATH
var kind:=0
var from:=Vector3.ZERO
var to:=Vector3.ZERO
var next:={}             # a rail to land on when it gets to the top
var low:=0.
var flip:=0.             # turns left to do in the air
var turned:=0.
var count:={"scramble":0,"pull":0,"swing":0,"rail":0,"kick":0}

func setup(monkey):
	m=monkey
	g=m.g
	holds=g.solid.holds

func ray(a:Vector3,b:Vector3)->Dictionary:
	return g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,g.Solid.MASK))

# Nothing between the monkey and somewhere it wants to hold on.
func clear(p:Vector3)->bool:
	var chest:Vector3=m.position+Vector3.UP*.3
	return ray(chest,p.move_toward(chest,.05)+Vector3.UP*.03).is_empty()

func begin(what:String):
	doing=what
	since=0.
	flip=0.
	turned=0.
	count[what if what!="pull_up" else "pull"]+=1
	m.jumping=false
	m.standing=false
	m.still=0.
	m.asked=0.

func done(carry:=Vector3.ZERO):
	if hold.has("in") and doing=="rail":m.position+=hold.in*.22
	last=hold if hold else null
	doing=""
	let=0.
	hold={}
	m.velocity=carry
	m.off=9.
	m.hard=0.

# Called every step before the ordinary moving about. True if it is busy with this instead.
func tick(dt:float,push:Vector2,run:bool,grab:bool,scramble:bool)->bool:
	since+=dt
	let+=dt
	if m.standing:breath=minf(BREATH,breath+dt*6.)
	match doing:
		"scramble":climb(dt,push,run,scramble)
		"pull_up":pull(dt,push,run)
		"swing":swing(dt,push,grab)
		"rail":rail(dt,push,run)
	if doing:return true
	return start(push,grab,scramble)

# Is there anything here to get hold of?
func start(push:Vector2,grab:bool,scramble:bool)->bool:
	if grab and catch():return true
	if scramble and (wall_near(push)):return true
	if not m.standing and not m.wet and m.velocity.y<1.2 and land():return true
	return false

# --- Scrambling -------------------------------------------------------------

func ways(push:Vector2)->Array:
	var out:=[]
	var flat:=Vector3(m.velocity.x,0,m.velocity.z)
	if push.length()>.2:out.append(Vector3(push.x,0,push.y).normalized())
	if flat.length()>.6:out.append(flat.normalized())
	if out.is_empty():out.append(Vector3(sin(m.rotation.y),0,cos(m.rotation.y)))
	return out

func wall_near(push:Vector2)->bool:
	if let<.22 and doing=="" and last==null:return false
	for d in ways(push):
		if over(d):return true
		var far:=OVER+maxf(0.,Vector3(m.velocity.x,0,m.velocity.z).dot(d))*.03
		for h in [.20,.32,.09]:
			var hit:=ray(m.position+Vector3.UP*h,m.position+Vector3.UP*h+d*far)
			if not hit or absf(hit.normal.y)>.6 or hit.normal.dot(d)>-.25:continue
			var k:int=holds.grip(hit)
			if k==holds.NONE:continue
			hold={}
			kind=k
			wall=hit.normal
			at=hit.position+Vector3.UP*(.19-h)
			# What it was doing already goes into going up.
			var into:=maxf(0.,-Vector3(m.velocity.x,0,m.velocity.z).dot(wall))
			move=Vector3.UP*clampf(maxf(m.velocity.y,0.)*.8+into*.65,0.,4.8)
			begin("scramble")
			return true
	return false

func climb(dt:float,push:Vector2,run:bool,scramble:bool):
	if m.asked>0.:return kick(push)
	if not scramble:
		last=null
		return done(wall*.5)
	var up:=(Vector3.UP-wall*wall.y).normalized()
	var side:=up.cross(wall).normalized()
	var p:=Vector3(push.x,0,push.y)
	var flat:=Vector3(wall.x,0,wall.z).normalized()
	var into:=-p.dot(flat)
	var across:=p.dot(side)
	if absf(across)<.35*absf(into):across=0.
	var fast:=HURRY if run else UP_IT
	if kind==holds.ROUGH:
		breath-=dt*(1. if into>.1 else .55)
	elif breath<BREATH:breath=minf(BREATH,breath+dt)
	var tired:=breath<0.
	var want:=up*into*fast*(1. if into>0. else 1.25)+side*across*fast*.8
	if tired:want=Vector3.DOWN*(1.1-breath*1.6)+side*across
	move=move.move_toward(want,dt*(9. if move.length()>want.length() else 24.))
	var step:=move*dt
	# Something in the way: a corner, the ground, or the underneath of a roof.
	if step.length()>.0001:
		var mid:=at+wall*.06
		var room:=.2 if step.dot(up)>0. else .17 if step.dot(up)<-.0001 else .13
		var hit:=ray(mid,mid+step.normalized()*(room+step.length()))
		if hit:
			if hit.normal.y>.7:
				if since>.12 or into<0. or tired:
					m.position=Vector3(m.position.x,hit.position.y,m.position.z)
					last=null
					return done()
			elif absf(hit.normal.y)<.6 and holds.grip(hit)!=holds.NONE and absf(across)>.2:
				wall=hit.normal
				at=hit.position
				kind=holds.grip(hit)
				step=Vector3.ZERO
			else:
				step-=step.project(hit.normal)
				move-=move.project(hit.normal)*.8
	if into>.05 and not tired and over(-flat):return
	var new:=at+step
	var touch:=ray(new+wall*.2,new-wall*.22)
	if touch and absf(touch.normal.y)<.72 and holds.grip(touch)!=holds.NONE:
		at=touch.position
		kind=holds.grip(touch)
		wall=wall.slerp(touch.normal,minf(1.,dt*22.)).normalized() if wall.dot(touch.normal)>-.9 else touch.normal
	else:
		# Round an outside corner, if that is the way it was going.
		var turn:=step.dot(side)
		var round_:Dictionary=ray(new-wall*.12+side*signf(turn)*.12,new-wall*.12-side*signf(turn)*.2) if absf(turn)>.0001 else {}
		if round_ and absf(round_.normal.y)<.6 and holds.grip(round_)!=holds.NONE:
			wall=round_.normal
			at=round_.position
			kind=holds.grip(round_)
		else:
			move=move.move_toward(Vector3.ZERO,dt*40.)
			# Nothing under its hands any more.
			var still_:=ray(at+wall*.2,at-wall*.22)
			if not still_ or holds.grip(still_)==holds.NONE:
				last=null
				return done(move*.5+wall*.3)
	m.position=at+wall*m.WIDE-Vector3.UP*.19
	if m.position.y<m.bottom()-.03:
		m.position.y=m.bottom()+.02
		last=null
		return done()
	m.velocity=move
	m.rotation.y=atan2(-wall.x,-wall.z)
	var z:=(Vector3.UP-wall*wall.y).normalized()
	# Leans into where it is going.
	if across and move.length()>.3:z=z.rotated(wall,-clampf(move.dot(side)*.28,-.7,.7))
	var pace:float=move.length()
	var up_or_down:=-1. if move.dot(up)<-.2 else 1.
	if pace>.25 and not tired:m.body.play("scramble",up_or_down*clampf(pace/m.Creature.moves("macaque").scramble.pace,.6,2.6),.08)
	else:m.body.play("cling",1.,.14)
	m.show_at(Transform3D(Basis(wall.cross(z),wall,z),at),dt)

# Off the wall, away from it unless told otherwise.
func kick(push:Vector2):
	var flat:=Vector3(wall.x,0,wall.z).normalized()
	var p:=Vector3(push.x,0,push.y)
	var out:=flat*KICK
	p-=flat*minf(0.,p.dot(flat))
	out+=p*2.4
	count.kick+=1
	last=null
	done(out+Vector3.UP*KICK_UP)
	m.leap()

# Is there a top to this, near enough to get over? d is towards it.
func over(d:Vector3)->bool:
	var best={}
	for far in [.17,.25,.33]:
		var a:Vector3=m.position+d*far+Vector3.UP*(HIGHEST+.02)
		var hit:=ray(a,a+Vector3.DOWN*(HIGHEST-.13))
		if hit and hit.normal.y>.7:
			# Nothing between here and there.
			var eye:Vector3=m.position+Vector3.UP*(hit.position.y-m.position.y+.1)
			if ray(eye,Vector3(hit.position.x,eye.y,hit.position.z)):continue
			best=hit
			break
	next={}
	if best.is_empty() or not fits(best.position):
		# Too thin to stand on, but not too thin for a monkey.
		for r in holds.near(m.position+d*.2+Vector3.UP*.5,.5,true):
			var y:float=r[2].y-m.position.y
			if y<.16 or y>HIGHEST or (r[2]-m.position).dot(d)<.02 or not clear(r[2]):continue
			next=r[1]
			best={"position":r[2]}
			break
		if next.is_empty():return false
	elif best.position.y-m.position.y<.17:return false
	from=m.position
	to=best.position+Vector3.UP*.01
	fwd=d
	begin("pull_up")
	return true

func fits(p:Vector3)->bool:
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=m.shape
	q.transform=Transform3D(Basis(),p+Vector3.UP*(m.TALL*.5+.03))
	q.collision_mask=g.Solid.MASK
	return g.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func pull(dt:float,push:Vector2,run:bool):
	var t:=clampf(since/(PULL*clampf((to.y-from.y)/.6,.75,1.3)),0.,1.)
	# Up first, and then over.
	var y:=lerpf(from.y,to.y+sin(t*PI)*.05,1.-pow(1.-t,3.))
	var f:=smoothstep(.45,1.,t)
	m.position=Vector3(lerpf(from.x,to.x,f),y,lerpf(from.z,to.z,f))
	m.rotation.y=lerp_angle(m.rotation.y,atan2(fwd.x,fwd.z),minf(1.,dt*18.))
	m.body.play("pull_up",0.,.06)
	m.body.clock=t*10.
	m.show_at(Transform3D(Basis(Vector3.UP,m.rotation.y),m.position),dt)
	if t<1.:return
	var on:=next
	var p:=Vector3(push.x,0,push.y)
	hold={}
	last=null
	if on:
		doing=""
		ride(on,on.a.distance_to(to),p*(m.RUN if run else m.WALK))
		return
	done(p*(m.RUN*.75 if run else m.WALK))
	m.standing=true
	m.off=0.

# --- Swinging ---------------------------------------------------------------

func hands()->Vector3:return m.position+Vector3.UP*.52

func catch()->bool:
	var v:Vector3=m.velocity
	var flat:=Vector3(v.x,0,v.z)
	var best=null
	var most:=INF
	for r in holds.near(hands()+v*.035,REACH):
		var h:Dictionary=r[1]
		var p:Vector3=r[2]
		if last==h and let<.4 or p.y<m.position.y+(.34 if not m.standing else .5) or not clear(p):continue
		# Room underneath to swing in.
		var under:Vector3=p+(h.out*.12 if h.out else Vector3.ZERO)-Vector3.UP*.03
		if ray(under,under+Vector3.DOWN*.66):continue
		var ahead:float=(p-m.position).normalized().dot(flat.normalized()) if flat.length()>.5 else 0.
		var score:float=r[0]-ahead*.25
		if score<most:
			most=score
			best=r
	if best==null:return false
	hold=best[1]
	u=best[3]
	way=(hold.b-hold.a).normalized()
	var level_:=Vector3(way.x,0,way.z).normalized()
	fwd=level_.cross(Vector3.UP).normalized()
	var facing:=flat if flat.length()>.4 else Vector3(sin(m.rotation.y),0,cos(m.rotation.y))
	if fwd.dot(facing)<0.:fwd=-fwd
	# Any way at all from something round.
	if hold.get("ring") and facing.normalized().dot(fwd)>.35:fwd=facing.normalized()
	var p0:Vector3=best[2]
	var rel:Vector3=m.position+Vector3.UP*.12-p0
	angle=clampf(atan2(rel.dot(fwd),maxf(.05,-rel.y)),-1.25,1.25)
	var along:=fwd*cos(angle)+Vector3.UP*sin(angle)
	spin=clampf((flat.dot(fwd)*cos(angle)*1.05+minf(v.y,0.)*sin(angle)*.9+absf(minf(0.,v.y))*.25*signf(flat.dot(fwd)+.001))/PIVOT,-FASTEST,FASTEST)
	slide=0. if hold.get("ring") else flat.dot(way)
	var floor_:=ray(p0+(hold.out*.12 if hold.out else Vector3.ZERO)-Vector3.UP*.03,p0+Vector3.DOWN*1.6)
	low=clampf((.95-(p0.y-floor_.position.y))/.35,0.,1.) if floor_ else 0.
	begin("swing")
	return true

func swing(dt:float,push:Vector2,grab:bool):
	var p:=Vector3(push.x,0,push.y)
	if not grab or m.asked>0.:return fling(p,m.asked>0.)
	var on:=p.dot(fwd)
	var pump:=0.
	# Pushing helps while it is going that way, or has nearly stopped.
	if absf(on)>.25 and (spin*on>-.6):pump=on*PUMP*maxf(.15,cos(angle))*(1. if absf(spin)<7. else .2)
	spin+=(-HEAVY/PIVOT*sin(angle)+pump/PIVOT*.55)*dt
	spin=clampf(spin*(1.-.30*dt),-FASTEST,FASTEST)
	var before:=angle
	angle+=spin*dt
	if hold.rail:angle=wrapf(angle,-PI,PI) if absf(angle)>PI else angle
	else:
		# Further up on the open side than underneath.
		var most:=1.9 if fwd.dot(hold.out)*angle>0. else 1.12
		if absf(angle)>most:
			angle=most*signf(angle)
			spin=-.2*absf(spin)*signf(angle)
	# Along it, hand over hand.
	slide=move_toward(slide,p.dot(way)*1.5 if absf(p.dot(way))>.45 and not hold.get("ring") else 0.,dt*5.)
	u=clampf(u+slide*dt,.04,maxf(.04,hold.a.distance_to(hold.b)-.04))
	var top:Vector3=hold.a+way*u
	var out:Vector3=-Vector3.UP*cos(angle)+fwd*sin(angle)
	# Does it hit anything on the way?
	if bumps(top,before,angle):
		angle=before
		spin*=-.3
		out=-Vector3.UP*cos(angle)+fwd*sin(angle)
	var y:=-out
	var z:=fwd*cos(angle)+Vector3.UP*sin(angle)
	var basis:=Basis(y.cross(z),y,z)
	var root:=top-basis*HANG
	m.velocity=z*spin*PIVOT+way*slide
	m.position=root
	m.rotation.y=atan2(fwd.x,fwd.z)
	if absf(spin)<.5 and absf(angle)<.12 and absf(slide)<.1:m.body.play("hang",1.,.3)
	else:
		m.body.play("swing",0.,.14)
		m.body.clock=lerpf(clampf(10.+clampf(angle*.8+spin*.10,-1.,1.)*10.,0.,20.),18.,low)
	m.show_at(Transform3D(basis,root),dt)

func bumps(top:Vector3,a:float,b:float)->bool:
	var by:Vector3=top+(hold.out*.05 if hold.out else Vector3.ZERO)
	b+=signf(b-a)*.1
	for r in [.36,PIVOT-low*.22]:
		if ray(by+(-Vector3.UP*cos(a)+fwd*sin(a))*r,by+(-Vector3.UP*cos(b)+fwd*sin(b))*r):return true
	return false

func fling(p:Vector3,jump:bool):
	var z:=fwd*cos(angle)+Vector3.UP*sin(angle)
	var v:=z*spin*PIVOT*FLING+way*slide
	var going:=signf(spin) if absf(spin)>.8 else 0.
	v+=Vector3.UP*(LIFT*clampf(absf(spin)/5.,.25,1.)+(LEAP if jump else 0.))
	v+=fwd*going*(.8 if jump else .4)+p*(1.6 if going==0. else .5)
	v=Vector3(v.x,clampf(v.y,-3.,8.4),v.z)
	var fast:=absf(spin)>6.2
	var turn_way:=-signf(spin)
	m.position=hold.a+way*u+(-Vector3.UP*cos(angle)+fwd*sin(angle))*.5-Vector3.UP*.2
	if not fits(m.position):m.position=hold.a+way*u-Vector3.UP*PIVOT
	done(v)
	m.leap(false)
	if fast and v.y>2.2:
		flip=TAU*turn_way
		turned=0.

# Head over heels, while there is time.
func somersault(dt:float)->float:
	if flip==0.:return 0.
	turned=move_toward(turned,flip,dt*11.5)
	if is_equal_approx(turned,flip) or m.standing:
		flip=0.
		return 0.
	return turned

# --- Along the top of something thin ----------------------------------------

func land()->bool:
	if let<.16:return false
	var flat:=Vector3(m.velocity.x,0,m.velocity.z)
	for r in holds.near(m.position,.5,true):
		var h:Dictionary=r[1]
		var p:Vector3=r[2]
		if h==last and let<.45:continue
		var dy:float=m.position.y-p.y
		if dy<-.13 or dy>.10-m.velocity.y*.03:continue
		if Vector2(p.x-m.position.x,p.z-m.position.z).length()>SNAP:continue
		var along:Vector3=(h.b-h.a).normalized()
		if flat.length()>1. and absf(flat.normalized().dot(along))<ALONG or not clear(p):continue
		ride(h,r[3],flat)
		return true
	return false

func ride(h:Dictionary,where:float,v:Vector3):
	hold=h
	u=where
	way=(h.b-h.a).normalized()
	speed=v.dot(way)
	# Keeps the pace it landed with, whichever way it was mostly going.
	if v.length()>1.:speed=signf(speed)*lerpf(absf(speed),v.length(),.7)
	away=0.
	begin("rail")

func rail(dt:float,push:Vector2,run:bool):
	if m.asked>0.:
		var off:=Vector3(push.x,0,push.y)
		var v:=way*speed
		if off.length()>.3 and absf(off.normalized().dot(way))<.8:v=off.normalized()*maxf(absf(speed),m.WALK*1.4)
		done(v)
		m.leap()
		return
	var p:=Vector3(push.x,0,push.y)
	var on:=p.dot(way)
	if p.length()>.35 and absf(on)<.40*p.length():
		away+=dt
		speed=move_toward(speed,0.,dt*6.)
		if away>TURN_OFF:
			done(p*m.WALK*1.1)
			return
	else:
		away=0.
		var want:float=signf(on)*p.length()*(m.RUN if run else m.WALK) if p.length()>.2 else 0.
		speed=move_toward(speed,want,dt*(12. if want else 4.5))
	var long:float=hold.a.distance_to(hold.b)
	u+=speed*dt
	if u<0. or u>long:
		if not onward(clampf(u,0.,long),p):
			var v:=way*speed
			m.position=(hold.a if u<0. else hold.b)+way*signf(speed)*.05
			done(v)
			# Just long enough to jump off the end of it.
			m.off=0.
			return
	var spot:Vector3=hold.a+way*u
	var ahead:=way*(signf(speed) if absf(speed)>.05 else 0.)
	var bump:=ray(spot+Vector3.UP*.2,spot+Vector3.UP*.2+ahead*.2) if ahead else {}
	if bump and bump.normal.dot(ahead)<-.4:
		u-=speed*dt
		speed=0.
		spot=hold.a+way*u
	m.position=spot
	m.velocity=way*speed
	if absf(speed)>.25:m.rotation.y=lerp_angle(m.rotation.y,atan2(way.x*signf(speed),way.z*signf(speed)),minf(1.,dt*16.))
	else:
		# Standing still, it still points one way or the other.
		var f:=signf(Vector3(sin(m.rotation.y),0,cos(m.rotation.y)).dot(way)+.001)
		m.rotation.y=lerp_angle(m.rotation.y,atan2(way.x*f,way.z*f),minf(1.,dt*10.))
	if absf(speed)>.25:m.body.play("rail",clampf(absf(speed)/m.Creature.moves("macaque").rail.pace,.5,2.4),.12)
	else:m.body.play("balance",1.,.2)
	m.show_at(Transform3D(Basis(Vector3.UP,m.rotation.y),spot),dt)

# Off the end of one and straight on to the next, round a corner if need be.
func onward(where:float,p:Vector3)->bool:
	var end:Vector3=hold.a+way*where
	var going:=way*signf(speed)
	var best=null
	var most:=.15
	for r in holds.near(end,GAP,true):
		var h:Dictionary=r[1]
		if h==hold or absf(r[2].y-end.y)>.16:continue
		var w:Vector3=(h.b-h.a).normalized()
		for s in [1.,-1.]:
			var room:float=h.a.distance_to(h.b)-r[3] if s>0. else r[3]
			if room<.12:continue
			var score:float=(w*s).dot(going)+(w*s).dot(p)*.9
			if score>most:
				most=score
				best=[h,r[3],w,s]
	if best==null:return false
	hold=best[0]
	u=best[1]
	way=best[2]
	speed=absf(speed)*best[3]
	return true

# The middle of the monkey, wherever its feet are.
func heart()->Vector3:
	match doing:
		"scramble":return at+wall*.1
		"swing":return m.shown*Vector3(0,.36,0)
		"pull_up":return m.position+Vector3.UP*.3
	return m.position+Vector3.UP*(.2+m.climbed)

# Where to look at it from.
func focus()->Vector3:
	match doing:
		"scramble":return at+wall*.1+Vector3.UP*.08
		"swing":return hold.a+way*u-Vector3.UP*.42
	return m.position+Vector3.UP*.36
