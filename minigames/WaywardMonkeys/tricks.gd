extends RefCounted
## Everything the monkey does with its hands. One button is for going over things: up the side,
## onto the top, onto a bar to stand on it. The other is for going under them: a grab, a swing
## and away the other side without losing any speed, or flat out along the floor where it is low.
## At a walk the same grab hangs on instead. Anything thin can be run along by landing on it.
## monkey.gd is feet on the ground. Where there is to hold on comes from runtime/holds.gd.
## Metres and seconds.
##
## doing is "" when none of this is happening.

# --- Scrambling (hold scramble)
const UP_IT:=2.5         # how fast it goes up
const HURRY:=3.3         # and with run held
const OVER:=.36          # how near a wall has to be
const BREATH:=1.75       # seconds up something rough before it starts to slip
const KICK:=3.6          # jumping off a wall, outwards
const KICK_UP:=5.0       # and upwards
const NEARLY:=1.15       # springs over the top of something from this far below it
const DUCK:=1.4          # how fast it pushes itself back down off a ceiling
# --- Pulling itself up
const HIGHEST:=1.02      # the highest edge it can get over, from its feet
const PULL:=.24
const VAULT:=2.1         # the hop off a bar it is only passing over
const KEEP:=.96          # what is left of a run after going over something
# --- Under and away (grab, running)
const QUICK:=2.4         # any slower than this and it hangs on instead
const AHEAD:=.62         # how far in front of its hands it can reach
const HASTE:=.055        # and seconds further when it is going fast
const WHIP:=6.6          # radians a second, at least
const FAR_ON:=.95        # lets go by itself this far through, in radians
const FAR_UNDER:=.5      # or this far when there is something overhead
const DASH:=1.28         # how much faster it comes out of a good one
const HOP:=3.9           # and how much higher
const LONGEST:=7.2
const LANES:=[0.,.1,-.1,.2,-.2,.31,-.31,.42,-.42]   # to one side, if there is a leg in the way
const SLIDE:=.42         # seconds flat out on the floor, or as long as it is too low to stand
const FLAT:=.235         # how tall it is then
# --- Hanging on and swinging (grab, not running)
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
var quick:=false         # under and away, not hanging about
var limit:=0.            # where a quick one ends
var hop:=false           # a jump asked for while it was climbing over
var entry:=0.            # how fast it came in
var bulge:=Vector3.ZERO  # how far out it has to swing on the way up
var spent:=false         # one press is one grab
var came:=Vector3.ZERO    # where it last had its feet to itself
var shy:=0.              # leaves everything alone for this long
var count:={"scramble":0,"pull":0,"swing":0,"rail":0,"kick":0,"under":0,"slide":0,"person":0,"legs":0,"beast":0,"vine":0}

func setup(monkey):
	m=monkey
	g=m.g
	holds=g.solid.holds

func flat_out()->Vector3:return Vector3(m.velocity.x,0,m.velocity.z)

func ray(a:Vector3,b:Vector3)->Dictionary:
	return g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,g.Solid.MASK))

# Nothing between the monkey and somewhere it wants to hold on.
func clear(p:Vector3)->bool:
	var chest:Vector3=m.position+Vector3.UP*.3
	return ray(chest,p.move_toward(chest,.05)+Vector3.UP*.03).is_empty()

func begin(what:String):
	if doing=="":came=m.position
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
	if doing in ["person","legs"]:m.people.left()
	if doing=="beast":m.beasts.left()
	if doing=="vine":m.rafting.left()
	if doing=="slide":m.tall(true)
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
	if not grab:spent=false
	if m.standing:breath=minf(BREATH,breath+dt*6.)
	shy-=dt
	var place:Vector3=m.position
	var middle:=heart()
	var was:=doing
	var face:=wall
	match doing:
		"scramble":climb(dt,push,run,scramble)
		"pull_up":pull(dt,push,run)
		"swing":
			if quick:whip(dt,push,grab)
			else:swing(dt,push,run,grab,scramble)
		"rail":rail(dt,push,run,scramble)
		"slide":skid(dt,push,grab)
		"person":m.people.climb(dt,push,run,scramble)
		"legs":m.people.through(dt)
		"beast":m.beasts.climb(dt,push,run,scramble)
		"vine":m.rafting.climb(dt,push,run,grab,scramble)
	if was and was!="slide":
		blocked(place,middle,was,face)
		if doing=="" and not fits(m.position):settle(middle)
	if doing:return true
	if shy>0. or not start(push,run,grab,scramble):return false
	blocked(place,middle,"")
	return true

# Let go of with no room for it there. Somewhere next to that, on the same side of everything.
func settle(middle:Vector3):
	for far in [0.,.03,.07,.12,.2,.3,.42]:
		for y in [.06,.14,-.08,.26,-.2]:
			for i in (8 if far else 1):
				var p:Vector3=m.position+Vector3(sin(i*TAU/8)*far,y,cos(i*TAU/8)*far)
				if fits(p) and ray(middle,p+Vector3.UP*.2).is_empty():
					m.position=p
					return
	m.position=came
	m.velocity=Vector3.ZERO

# Whatever it is doing, never through a wall. It lets go instead.
func blocked(place:Vector3,middle:Vector3,was:String,face:=Vector3.ZERO):
	var now:=heart()
	if middle.distance_to(now)<.0005:return
	var hit:=place_ray(middle,now)
	# Nor into the side of something that is only a front.
	if hit.is_empty() and was=="swing" and g.solid.within(now,.05) and not g.solid.within(middle,.05):hit={"normal":(middle-now).normalized()}
	if hit.is_empty() or was=="scramble" and doing==was and round_corner(middle,face,now,wall):return
	# Upside down, its feet may be anywhere.
	m.position=middle-Vector3.UP*.2 if was=="swing" else place
	if doing:done(hit.normal*1.4)
	else:m.velocity=hit.normal*1.4
	m.standing=false
	shy=.35

# Is there anything here to get hold of?
func start(push:Vector2,run:bool,grab:bool,scramble:bool)->bool:
	if (grab and not spent or scramble and not m.standing) and m.rafting.catch(push):return true
	if scramble and (m.people.up(push,run) or m.beasts.up(push,run) or wall_near(push)):return true
	if grab and not m.wet:
		var d:=flat_out()
		if run and d.length()>QUICK:
			if not spent and m.people.between(d.normalized()):return true
			if not spent and under(d.normalized()) or duck(d.normalized()):return true
			slip(d.normalized())
		elif not spent and catch():return true
	if (spent or not grab) and not m.standing and not m.wet and m.velocity.y<1.2 and land():return true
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
	if m.asked>0.:return kick(push,run)
	if not scramble:
		last=null
		return done(wall*.5)
	var held:=[at,wall,kind]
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
		var mid:=at+wall*.085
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
			elif hit.normal.y<-.5:
				if into>.05 and lip(flat):return
				# A ceiling. Down it comes again.
				step=Vector3.ZERO
				move=-up*DUCK
			else:
				step-=step.project(hit.normal)
				move-=move.project(hit.normal)*.8
	if into>.05 and not tired and not further(up) and over(-flat):return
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
	if kind==holds.ROUGH and into>.1:better(side)
	# Round the edge of a window frame there may be nothing but the wall it is set in. It stays put.
	if g.solid.within(at+wall*m.WIDE,.02):
		if g.solid.within(held[0]+held[1]*m.WIDE,.02):
			last=null
			shy=.3
			return done(held[1]*.8)
		at=held[0]
		wall=held[1]
		kind=held[2]
		move=Vector3.ZERO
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

# Good climbing goes on above, so whatever sticks out beside it is no reason to stop.
func further(up:Vector3)->bool:
	if kind!=holds.EASY:return false
	var hit:=ray(at+up*.6+wall*.12,at+up*.6-wall*.15)
	return not hit.is_empty() and holds.grip(hit)==holds.EASY

# Something sticks out overhead. Up and round the edge of it, if there is a top to it: a ledge,
# the eaves of a house. out is away from the wall.
func lip(out:Vector3)->bool:
	for r in holds.near(at+Vector3.UP*.32+out*.2,.55):
		var h:Dictionary=r[1]
		var y:float=r[2].y-m.position.y
		if h.rail or Vector3(h.out.x,0,h.out.z).normalized().dot(out)<.7 or y<.2 or y>HIGHEST:continue
		var clear_:Vector3=r[2]+out*.16
		if ray(at+out*.1,clear_-Vector3.UP*.1) or ray(clear_-Vector3.UP*.1,clear_+Vector3.UP*.3):continue
		for far in [.2,.13,.07,.03]:
			var a:Vector3=r[2]-out*far
			var hit:=ray(a+Vector3.UP*.34,a-Vector3.UP*.1)
			if not hit or hit.normal.y<.6 or not fits(hit.position):continue
			var way_out:=maxf(0.,(clear_-at).dot(out))
			up_to(hit.position,-out,0.)
			bulge=out*way_out
			next={}
			return true
	return false

# A drainpipe or a creeper within arm's length is worth reaching for.
func better(side:Vector3):
	for s in [.13,-.13,.25,-.25]:
		var hit:=ray(at+side*s+wall*.28,at+side*s-wall*.12)
		if hit and hit.normal.dot(wall)>.7 and holds.grip(hit)==holds.EASY:
			at=hit.position
			wall=hit.normal
			kind=holds.EASY
			return

# Off the wall, away from it unless told otherwise. Pushing at something it could nearly see over
# the top of, it goes over the top. With run held it lands running.
func kick(push:Vector2,run:=false):
	var flat:=Vector3(wall.x,0,wall.z).normalized()
	var p:=Vector3(push.x,0,push.y)
	if p.dot(flat)<-.5:
		var a:Vector3=m.position-flat*.34+Vector3.UP*(NEARLY+.05)
		var top:=ray(a,a+Vector3.DOWN*NEARLY) if ray(m.position+flat*.02+Vector3.UP*.2,m.position+flat*.02+Vector3.UP*(NEARLY+.3)).is_empty() else {}
		if top and top.normal.y>.7 and fits(top.position):
			count.kick+=1
			last=null
			done(-flat*1.2+Vector3.UP*sqrt(2.*m.RISE*(top.position.y-m.position.y+.22)))
			m.held=true
			m.leap()
			return
	var out:=flat*KICK
	p-=flat*minf(0.,p.dot(flat))
	out+=p*2.4
	if run:out=(flat*.6+p).normalized()*m.RUN
	count.kick+=1
	last=null
	done(out+Vector3.UP*KICK_UP)
	m.leap()

# Is there a top to this, near enough to get over? d is towards it.
func over(d:Vector3)->bool:
	var pace:=maxf(0.,flat_out().dot(d))
	# Whatever is overhead is the end of it.
	var chest:Vector3=m.position+Vector3.UP*.18
	var lid:=ray(chest,chest+Vector3.UP*(HIGHEST+.2))
	var high:=minf(HIGHEST,lid.position.y-m.position.y-.12 if lid else INF)
	if high<.2:return false
	var best={}
	for far in [.17,.25,.33,.42,.52]:
		if far>.34 and pace<QUICK:break
		var a:Vector3=m.position+d*far+Vector3.UP*(high+.02)
		# Nothing between here and there.
		if ray(Vector3(m.position.x,a.y,m.position.z),a):break
		var hit:=ray(a,a+Vector3.DOWN*(high-.13))
		if hit and hit.normal.y>.7:
			best=hit
			break
	next={}
	if best.is_empty() or not fits(best.position):
		# Too thin to stand on, but not too thin for a monkey.
		best={}
		for r in holds.near(m.position+d*(.2+pace*.03)+Vector3.UP*.5,.62,true):
			var y:float=r[2].y-m.position.y
			var in_front:float=(r[2]-m.position).dot(d)
			if r[1]==last and let<.5 or y<(.16 if m.standing else -.05) or y>high or in_front<(.02 if m.standing else -.2) or not clear(r[2]) or not perch(r[2]):continue
			next=r[1]
			best={"position":r[2]}
			break
		if next.is_empty():return false
	elif best.position.y-m.position.y<.17:return false
	up_to(best.position,d,pace)
	return true

func up_to(where:Vector3,d:Vector3,pace:float):
	from=m.position
	to=where+Vector3.UP*.01
	fwd=d
	begin("pull_up")
	hop=false
	bulge=Vector3.ZERO
	entry=pace

# Room to stand on top of something thin.
func perch(p:Vector3)->bool:return ray(p+Vector3.UP*.05,p+Vector3.UP*.4).is_empty() and not g.solid.within(p+Vector3.UP*.1,.02)

func place_ray(a:Vector3,b:Vector3)->Dictionary:
	return g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,g.Solid.PLACE))

# Climbing round an outside corner cuts it a little. That is not the same as going through a wall.
func round_corner(a:Vector3,out:Vector3,b:Vector3,then:Vector3)->bool:
	var wide:=[a,a+out*.16,b+then*.16,b]
	return range(3).all(func(i):return place_ray(wide[i],wide[i+1]).is_empty())

func fits(p:Vector3)->bool:
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=m.shape
	q.transform=Transform3D(Basis(),p+Vector3.UP*(m.TALL*.5+.03))
	q.collision_mask=g.Solid.MASK
	return g.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty() and not g.solid.within(p+Vector3.UP*.2,.02)

func pull(dt:float,push:Vector2,run:bool):
	if m.asked>0.:hop=true
	var long:=PULL*clampf((to.y-from.y)/.6,.6,1.35)*(.8 if entry>QUICK else 1.5 if bulge else 1.)
	var t:=clampf(since/long,0.,1.)
	# Up first, and then over.
	var y:=lerpf(from.y,to.y+sin(t*PI)*.05,1.-pow(1.-t,3.))
	var f:=smoothstep(.2,1.,t)
	m.position=Vector3(lerpf(from.x,to.x,f),y,lerpf(from.z,to.z,f))+bulge*sin(t*PI)
	m.rotation.y=lerp_angle(m.rotation.y,atan2(fwd.x,fwd.z),minf(1.,dt*18.))
	m.body.play("pull_up",0.,.06)
	m.body.clock=t*10.
	m.show_at(Transform3D(Basis(Vector3.UP,m.rotation.y),m.position),dt)
	if t<1.:return
	var on:=next
	var p:=Vector3(push.x,0,push.y)
	hold={}
	last=null
	# Asked to jump on the way over: off the top, and away.
	if hop:
		done((p if p.length()>.2 else fwd).normalized()*maxf(entry,m.RUN if run else 2.6)+Vector3.UP*.1)
		m.held=true
		m.leap()
		return
	# Straight on over at whatever speed it came.
	var v:=p*maxf(entry*KEEP,m.RUN*.75 if run else m.WALK) if p.length()>.2 else fwd*entry*.4
	if on and run and v.length()>QUICK and absf(v.normalized().dot((on.b-on.a).normalized()))<ALONG:
		# Across it at a run: one foot on it and over.
		hold=on
		done(v+Vector3.UP*VAULT)
		m.leap(false)
		return
	if on:
		doing=""
		ride(on,on.a.distance_to(to),v)
		return
	done(v)
	m.standing=true
	m.off=0.

# --- Under and away ---------------------------------------------------------

# Something in front with a way through underneath. d is the way it is going, and it goes on
# going that way.
func under(d:Vector3)->bool:
	var pace:=flat_out().length()
	var reach:=AHEAD+pace*HASTE
	var best=null
	var most:=INF
	for r in holds.near(hands()+d*reach*.5,reach):
		var h:Dictionary=r[1]
		if h==last and let<.5:continue
		var along:Vector3=(h.b-h.a)
		var long:=along.length()
		along/=long
		var across:=Vector3(along.z,0,-along.x).normalized()
		# It has to cross it, not run along it.
		if absf(d.dot(across))<.42:continue
		# Where it will cross.
		var s:float=(h.a-m.position).dot(across)/d.dot(across)
		var x:float=(m.position+d*s-h.a).dot(Vector3(along.x,0,along.z).normalized())
		if s<-.08 or s>reach or x<-.25 or x>long+.25:continue
		var y:float=h.a.y+along.y*x-m.position.y
		# Already over it is not too late: down behind it and round.
		if y<(.42 if m.standing else -.55) or y>.52+REACH or s>most-.02 or y<.04 and s>.3:continue
		# The straightest way that goes somewhere, or failing that the straightest.
		var second=null
		for side in LANES:
			var w:=clampf(x+side,.05,maxf(.05,long-.05))
			if side!=0. and absf(w-x-side)>.02:continue
			var q:Vector3=h.a+along*w
			if not clear(q):continue
			var way_through=path(q,h,d)
			if way_through==null:continue
			if second==null or way_through[3]:second=[h,w,way_through]
			if way_through[3]:break
		if second:
			most=s
			best=second
	if best==null:return false
	hold=best[0]
	u=best[1]
	way=(hold.b-hold.a).normalized()
	fwd=d
	limit=best[2][0]
	low=best[2][1]
	angle=best[2][2]
	entry=pace
	spin=maxf(WHIP,pace/PIVOT)
	slide=0.
	begin("swing")
	quick=true
	count.under+=1
	spent=true
	return true

# [where it lets go, how much it has to tuck its legs up, where it starts, whether it is a clear run after that], or null if there is no way.
func path(q:Vector3,h:Dictionary,d:Vector3):
	var by:Vector3=q+(h.out*.05 if h.out else Vector3.ZERO)-Vector3.UP*.02
	var floor_:=ray(by-Vector3.UP*.16,by+Vector3.DOWN*1.6)
	var room:float=by.y-floor_.position.y if floor_ else 9.
	if room<.56:return null
	var tuck:=clampf((.95-room)/.35,0.,1.)
	var overhead:=not ray(q+d*.3-Vector3.UP*.1,q+d*.3+Vector3.UP*.9).is_empty() or not ray(q+d*.12-Vector3.UP*.1,q+d*.12+Vector3.UP*.9).is_empty()
	var end:=FAR_UNDER if overhead else FAR_ON
	var rel:Vector3=m.position+Vector3.UP*.14-q
	var a:=clampf(atan2(minf(-.02,rel.dot(d)),-rel.y),-2.3 if h.rail else -1.35,0.)
	var first:=a
	while a<end:
		var b:=minf(end,a+.3)
		for long in [.3,PIVOT-tuck*.24]:
			if ray(by+arc(d,a)*long,by+arc(d,b)*long):return null
		a=b
	# And somewhere to go when it gets there.
	var out:=by+arc(d,end)*.5
	if ray(out,out+d*.34):return null
	return [end,tuck,first,ray(out-Vector3.UP*.1,out-Vector3.UP*.1+d*1.3).is_empty()]

static func arc(d:Vector3,a:float)->Vector3:return -Vector3.UP*cos(a)+d*sin(a)

func whip(dt:float,push:Vector2,grab:bool):
	spin=maxf(3.,spin-HEAVY*.45/PIVOT*sin(angle)*dt)
	angle=minf(limit,angle+spin*dt)
	hung(dt)
	if angle>=limit or not grab or m.asked>0.:away_with_it(push)

func away_with_it(push:Vector2):
	var jump:bool=m.asked>0.
	var top:Vector3=hold.a+way*u
	# All of it if it holds on to the end, less if it lets go early.
	var good:=clampf((angle+.35)/(limit+.35),0.,1.)
	var open:=limit>FAR_UNDER+.01
	var on:=clampf(maxf(entry,m.RUN)*lerpf(1.,DASH if open else 1.08,good),0.,LONGEST)
	var up:=lerpf(.3,HOP,good*good) if open else 0.
	if jump and open:up+=1.3
	# A little steering on the way out.
	var p:=Vector3(push.x,0,push.y)
	var d:=fwd
	if p.length()>.3 and p.normalized().dot(fwd)>.3:d=fwd.slerp(p.normalized(),.35).normalized()
	var spot:=top+arc(fwd,angle)*.46-Vector3.UP*.18
	for try_ in [spot,spot-Vector3.UP*.1,spot-Vector3.UP*.2,spot+fwd*.1-Vector3.UP*.1,top-Vector3.UP*.6,top-Vector3.UP*.7]:
		spot=try_
		if fits(spot):break
	if g.solid.within(spot+Vector3.UP*.2,.02):spot=m.position
	m.position=spot
	var high:=up>3.4
	var tight:=not fits(spot)
	quick=false
	done(d*on+Vector3.UP*up)
	if tight:
		flat_on(d,on)
		return
	m.leap(false)
	if high:
		flip=-TAU
		turned=0.

# Past a table leg rather than into it.
func slip(d:Vector3):
	if not m.standing or fits_along(d*.55,false):return
	var side:=d.cross(Vector3.UP)
	for lane in LANES.slice(1):
		if not fits_along(side*lane,false) or not fits_along(d*.7,false,side*lane):continue
		m.position+=side*clampf(lane,-.075,.075)
		return

# Too low to swing under, but not too low to go under.
func duck(d:Vector3)->bool:
	if m.position.y-m.bottom()>.12 and not m.standing:return false
	if m.velocity.y>.5 or fits_along(d*.5,false):return false
	var side:=d.cross(Vector3.UP)
	for lane in LANES:
		if fits_along(side*lane,true) and fits_along(d*.85,true,side*lane):
			m.position+=side*lane
			spent=true
			flat_on(d,maxf(flat_out().length(),m.RUN))
			return true
	return false

# Could it go this way, standing up or flat out?
func fits_along(by:Vector3,down:bool,start_:=Vector3.ZERO)->bool:
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=m.squat if down else m.shape
	q.transform=Transform3D(Basis(),m.position+start_+Vector3.UP*((FLAT if down else m.TALL)*.5+.03))
	q.motion=by
	q.collision_mask=g.Solid.MASK
	var space:PhysicsDirectSpaceState3D=g.get_world_3d().direct_space_state
	if space.intersect_shape(q,1):return false
	return by==Vector3.ZERO or space.cast_motion(q)[0]>.98

func flat_on(d:Vector3,pace:float):
	hold={}
	begin("slide")
	m.tall(false)
	fwd=d
	speed=pace

func skid(dt:float,push:Vector2,grab:bool):
	var p:=Vector3(push.x,0,push.y)
	var room:=fits(m.position)
	if m.asked>0. and room:
		done(fwd*speed)
		m.leap()
		return
	speed=move_toward(speed,1.5,dt*(3. if since<SLIDE else 9.))
	if speed<2. and p.length()>.2:fwd=fwd.slerp(p.normalized(),minf(1.,dt*8.)).normalized() if fwd.dot(p)>-.8 else p.normalized()
	var v:=fwd*(speed if speed>2. or p.length()>.2 else 0.)
	m.velocity=Vector3(v.x,maxf(-9.,m.velocity.y-m.FALL*dt),v.z)
	m.floor_snap_length=.14
	m.move_and_slide()
	var real:=Vector2(m.get_real_velocity().x,m.get_real_velocity().z).length()
	if real<speed*.4:speed=maxf(1.5,real)
	if m.position.y<m.bottom():m.position.y=m.bottom()
	m.rotation.y=lerp_angle(m.rotation.y,atan2(fwd.x,fwd.z),minf(1.,dt*16.))
	m.body.play("slide",clampf(real/2.6,.0,2.),.08)
	m.show_at(Transform3D(Basis(Vector3.UP,m.rotation.y),m.position),dt)
	if room and (since>SLIDE or since>.12 and not grab or speed<=1.5):
		var on:bool=m.is_on_floor()
		done(fwd*real)
		m.standing=on
		m.off=0. if on else 9.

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
		var below:Vector3=p+(h.out*.12 if h.out else Vector3.ZERO)-Vector3.UP*.03
		if ray(below-Vector3.UP*.15,below+Vector3.DOWN*.66):continue
		# A fence is not something to dangle in the middle of.
		var aside:Vector3=(h.b-h.a).cross(Vector3.UP).normalized()*.3
		if h.rail and [.2,.45].any(func(y):return not ray(p-Vector3.UP*y+aside,p-Vector3.UP*y-aside).is_empty()):continue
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
	var floor_:=ray(p0+(hold.out*.12 if hold.out else Vector3.ZERO)-Vector3.UP*.18,p0+Vector3.DOWN*1.6)
	low=clampf((.95-(p0.y-floor_.position.y))/.35,0.,1.) if floor_ else 0.
	begin("swing")
	quick=false
	spent=true
	return true

func swing(dt:float,push:Vector2,run:bool,grab:bool,scramble:bool):
	var p:=Vector3(push.x,0,push.y)
	if not grab or m.asked>0.:return fling(p,m.asked>0.)
	if scramble and on_top():return
	# Away it goes, from hanging.
	if run and p.length()>.3 and since>.12:
		var d:=p.normalized()
		var over_:=Vector3(way.z,0,-way.x).normalized()
		if absf(d.dot(over_))>.42:
			var through=path(hold.a+way*u,hold,d)
			if through!=null:
				fwd=d
				limit=through[0]
				low=through[1]
				angle=minf(angle if fwd.dot(d)>0. else -angle,0.)
				spin=WHIP
				entry=m.RUN*.85
				quick=true
				count.under+=1
				return hung(dt)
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
	hung(dt)

# Pulls itself up from hanging, to stand on it.
func on_top()->bool:
	var top:Vector3=hold.a+way*u
	var h:=hold
	var d:=fwd
	if h.rail:
		if not perch(top):return false
		next=h
	else:
		d=-h.out
		var hit:Dictionary={}
		for far in [.14,.2,.3]:
			var a:Vector3=top+d*far
			hit=ray(a+Vector3.UP*.3,a-Vector3.UP*.1)
			if hit and hit.normal.y>.6 and fits(hit.position) and not ray(top+h.out*.06,top+h.out*.06+Vector3.UP*.35):break
			hit={}
		if not hit:return false
		next={}
		top=hit.position
	m.position=m.shown.origin
	hold={}
	up_to(top,d,0.)
	return true

func hung(dt:float):
	var top:Vector3=hold.a+way*u
	var y:=-arc(fwd,angle)
	var z:=fwd*cos(angle)+Vector3.UP*sin(angle)
	var basis:=Basis(y.cross(z),y,z)
	var root:=top-basis*HANG
	m.velocity=z*spin*PIVOT+way*slide
	m.position=root
	m.rotation.y=atan2(fwd.x,fwd.z)
	if absf(spin)<.5 and absf(angle)<.12 and absf(slide)<.1:m.body.play("hang",1.,.3)
	else:
		m.body.play("swing",0.,.06 if quick else .14)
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
	if v.length()>1. and absf(speed)>ALONG*v.length():speed=signf(speed)*lerpf(absf(speed),v.length(),.7)
	away=0.
	begin("rail")

func rail(dt:float,push:Vector2,run:bool,scramble:bool):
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
		# Holding on to go over things holds on to this too, unless it is only passing over.
		away=0. if scramble and not run else away+dt
		speed=move_toward(speed,0.,dt*6.)
		if away>TURN_OFF:
			done(p*(m.RUN*.9 if run else m.WALK*1.1))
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
		# Up whatever it is, if that is what is wanted.
		if scramble and on*ahead.dot(way)>.3 and absf(bump.normal.y)<.6 and holds.grip(bump)!=holds.NONE:
			m.position=spot
			done()
			wall_near(push)
			return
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
		"slide","legs":return m.position+Vector3.UP*.12
		"vine":return m.position+Vector3.UP*.19
	return m.position+Vector3.UP*(.2+m.climbed)

# Where to look at it from.
func focus()->Vector3:
	match doing:
		"scramble":return at+wall*.1+Vector3.UP*.08
		"swing":return m.shown*Vector3(0,.42,0) if quick else hold.a+way*u-Vector3.UP*.42
		"slide":return m.position+Vector3.UP*.26
	return m.position+Vector3.UP*.36
