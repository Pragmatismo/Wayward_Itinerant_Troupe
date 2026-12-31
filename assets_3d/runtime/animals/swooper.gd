extends RefCounted
## What a bird does about something with something worth having. Up it goes, once round with a lot of
## shouting, and down. If it lands on it, whatever it hit is knocked sideways, and as likely as not
## the bird leaves with a hat. It takes that home, drops it by the nest, and loses interest.
## The numbers are under swoops in its species file. See guides/animals.md.
##
## What it goes for is in animals.gd quarry, the same list a cat has. On top of what hunter.gd asks:
##   tempting(animal)       what there is to have, 0 to 1. 0 is nothing it can see
##   under(sky)             whether there is anything over its head
##   warned(animal,left)    one is overhead, and this long from coming down
##   struck(animal,way,wants)   hit. Gives back what it let go of, nothing if nothing, and null
##                          if it was not there after all
const LOOK:=.25
const LONGEST:=16.       # and then it has forgotten what it was doing
const AT_ONCE:=2         # how many can be at it together, over the whole map
const HEIGHT:=.12        # each metre up makes anything easier to spot
static var shade_:ShaderMaterial
var a
var g
var d:={}
var prey=null
var doing:=""
var since:=0.
var whole:=0.
var look:=0.
var bored:=0.            # not interested before this
var goes:=0
var speed:=0.
var angle:=0.
var side:=1.
var aim:=Vector3.ZERO
var way:=Vector3.FORWARD
var fixed:=false         # too late to change its mind
var mark:=MeshInstance3D.new()
var home=null            # where it is taking it
var count:={"noticed":0,"swoop":0,"hit":0,"took":0,"missed":0,"gulped":0,"gave_up":0}

func setup(animal):
	a=animal
	g=a.g
	d=a.def.swoops.merged(a.herd.temper.get(a.kind,{}).get("swoops",{}),true)
	bored=g.behaviour.elapsed+randf_range(3.,12.)

func gap()->float:return Vector2(prey.here.x-a.here.x,prey.here.y-a.here.y).length()
func over()->float:return prey.global_position.y-g.world.ground(prey.here).y
func free_()->bool:return a.herd.list.filter(func(o):return o!=a and o.hunt!=null and o.hunt!=self and o.hunting() and o.flies()).size()<int(d.get("at_once",AT_ONCE))

# Every moment. True while it is at it, and then nothing else is on its mind.
func tick(dt:float)->bool:
	if doing=="":
		if a.herd.quarry.is_empty():return false
		look-=dt
		if look>0.:return false
		look=LOOK
		return notice()
	since+=dt
	whole+=dt
	if doing not in ["away","home_down"] and (not is_instance_valid(prey) or prey not in a.herd.quarry or a.going or a.chaser!=null):
		stop(4.)
		return false
	call(doing,dt)
	return doing!=""

func notice()->bool:
	if a.going or a.chaser!=null or a.alarm>.7 or a.body.clip=="sleep" or not a.holding().is_empty():return false
	for q in a.herd.quarry:
		if not is_instance_valid(q) or q.kind not in d.what:continue
		var far:float=q.here.distance_to(a.here)
		if far>d.sees:continue
		var worth:float=q.tempting(a)
		# Something walking past with its supper, and it need not even get up.
		if d.has("gulps") and worth>0. and far<d.gulps and not a.aloft() and absf(q.global_position.y-a.global_position.y)<1. and g.behaviour.elapsed>bored-20.:
			prey=q
			start("gulp")
			return true
		if g.behaviour.elapsed<bored or not free_() or not open(q):continue
		var up:float=maxf(0.,q.global_position.y-g.world.ground(q.here).y)
		if randf()<(d.eager+d.tempted*worth*.22)*(1.+up*HEIGHT)*LOOK:
			prey=q
			count.noticed+=1
			goes=0
			start("rise")
			return true
	return false

func open(q)->bool:return not q.wet and not q.under(d.climb+2.)

func start(what:String):
	doing=what
	since=0.
	if a.now.get("do","")!="hunt":
		whole=0.
		a.drop_it()
		a.clear()
	a.now={"do":"hunt","daring":true}
	match what:
		"rise":
			speed=1.5
			angle=atan2(a.here.x-prey.here.x,a.here.y-prey.here.y)
			side=1. if randf()<.5 else -1.
			a.body.play("leap",1.,.08,true)
		"circle":shout()
		"stoop":
			count.swoop+=1
			fixed=false
			shout()
			a.body.play("stoop",1.,.15)
		"gulp":a.body.play("gulp",1.,.08,true)
		"pull_up":a.body.play("strike",1.,.05,true)
	mark.visible=what=="stoop"

func shout():
	a.words_left=0.
	a.say("cross")

func stop(sulk:float):
	doing=""
	prey=null
	bored=g.behaviour.elapsed+sulk*randf_range(.7,1.4)
	mark.hide()
	a.clear()
	a.cooldown=.2
	a.alarm=0.
	if a.aloft():a.fly_to(a.herd.landing(a,a.here,true))

func forget():
	if is_instance_valid(mark):mark.queue_free()

# --- Up, round and down -----------------------------------------------------

# Flies at a place in the air. How it turns is how it banks.
func fly_at(to:Vector3,top:float,dt:float,most:=2.6):
	var by:Vector3=to-a.global_position
	var flat:=Vector2(by.x,by.z)
	speed=move_toward(speed,top,dt*8.)
	var turn:=wrapf(atan2(flat.x,flat.y)-a.rotation.y,-PI,PI) if flat.length()>.05 else 0.
	var bit:=clampf(turn,-most*dt,most*dt)
	a.rotation.y+=bit
	a.body.rotation.z=lerpf(a.body.rotation.z,clampf(-bit/maxf(dt,.001)*.33,-.8,.8),minf(1.,dt*4.))
	var rise:=clampf(by.y*1.6,-4.,3.8)
	a.global_position+=Vector3(sin(a.rotation.y),0,cos(a.rotation.y))*speed*(1. if absf(turn)<1.5 else .5)*dt+Vector3.UP*rise*dt
	a.body.rotation.x=lerpf(a.body.rotation.x,clampf(-rise*.09,-.35,.35),minf(1.,dt*4.))
	if a.body.clip in ["leap","strike"] and not a.body.ended:return
	a.body.play("glide" if rise<.3 and int(g.behaviour.elapsed/1.9)%2 else "fly",clampf(1.+rise*.13,.8,1.6),.2)

func ring()->Vector3:
	return prey.global_position+Vector3(sin(angle)*d.round,d.climb,cos(angle)*d.round)

func rise(dt:float):
	angle+=side*dt*.6
	fly_at(ring(),a.def.fly,dt,3.2)
	if since>1. and not open(prey) or gap()>d.sees*1.3 or since>7.:return give_up()
	if a.global_position.y>prey.global_position.y+d.climb*.75 and gap()<d.round*1.7:start("circle")

func circle(dt:float):
	angle+=side*dt*a.def.fly/d.round*.95
	fly_at(ring(),a.def.fly,dt,3.4)
	var left:float=d.warn-since
	prey.warned(a,left)
	if since>.9 and fmod(since,1.1)<dt:shout()
	if not open(prey):
		if since>d.warn+2.5:give_up()
		return
	if left<=0. and (absf(wrapf(atan2(prey.here.x-a.here.x,prey.here.y-a.here.y)-a.rotation.y,-PI,PI))<1.9 or since>d.warn+1.5):start("stoop")

# It leans towards where the other one is going until it is too late to lean. Turn then.
func stoop(dt:float):
	var from:Vector3=a.global_position
	var flat:=Vector3(prey.velocity.x,0,prey.velocity.z)
	var far:=from.distance_to(prey.heart())
	speed=move_toward(speed,d.stoop,dt*16.)
	if not fixed:
		aim=prey.heart()+flat*clampf(far/maxf(4.,speed),0.,.8)*.85
		var want:=(aim-from).normalized()
		way=want if since<.05 else way.slerp(want,minf(1.,dt*(d.turns+4.*maxf(0.,1.-since*1.5)))) if way.dot(want)>-.98 else want
		if far<d.commit:fixed=true
		if since>.35 and prey.under(1.6) and far>1.4:
			mark.hide()
			return start("pull_up")
	var step:=way*speed*dt
	# Whatever is in the way is in the way.
	if since>.2 and not prey.clear(from,from+way*(speed*dt+.55)) and far>.9:
		count.missed+=1
		return start("pull_up")
	a.global_position=from+step
	a.rotation.y=lerp_angle(a.rotation.y,atan2(way.x,way.z),minf(1.,dt*12.))
	a.body.rotation.z=lerpf(a.body.rotation.z,0.,minf(1.,dt*6.))
	a.body.rotation.x=lerpf(a.body.rotation.x,clampf(asin(clampf(-way.y,-1.,1.)),-.3,1.1),minf(1.,dt*8.))
	a.body.play("stoop",1.,.1)
	show_mark(clampf(1.-far/12.,0.,1.))
	# Past it counts too: the nearest it came on the way.
	var near:=Geometry3D.get_closest_point_to_segment(prey.heart(),from,a.global_position)
	if near.distance_to(prey.heart())<d.wide:return hit()
	if (prey.heart()-a.global_position).dot(way)<-.3 or a.global_position.y<g.world.ground(a.here).y+.35 or since>3.5:
		count.missed+=1
		start("pull_up")

func hit():
	var got=prey.struck(a,way,randf()*100.<d.grips)
	if got==null:
		count.missed+=1
		return start("pull_up")
	count.hit+=1
	if got:
		count.took+=1
		a.take(a.herd.likeness(got),got.merged({"fresh":true}))
		home=nest()
		start("pull_up")
		doing="away"
	else:start("pull_up")

# Up and out of it, the way it was going, and perhaps round again.
func pull_up(dt:float):
	var out:Vector3=a.global_position+Vector3(way.x,0,way.z).normalized()*5.
	out.y=maxf(a.global_position.y+3.,prey.global_position.y+d.climb*.8)
	fly_at(out,a.def.fly*1.1,dt,1.4)
	if since<1.1:return
	goes+=1
	if goes<d.tries and open(prey) and whole<LONGEST and gap()<d.sees and prey.tempting(a)>0.:
		angle=atan2(a.here.x-prey.here.x,a.here.y-prey.here.y)
		return start("circle")
	stop(d.sulk)

func give_up():
	count.gave_up+=1
	shout()
	stop(d.sulk*.4)

# --- With something ---------------------------------------------------------

# Its own, or the nearest nest if anybody has put one on the map, or else somewhere high.
func nest():
	var all:Array=g.world.objects.values().filter(func(o):return o.f.get("model","")=="gull_nest" and is_instance_valid(o.node))
	all.sort_custom(func(p,q):return p.at.distance_to(a.here)<q.at.distance_to(a.here))
	if a.home.has("node") and is_instance_valid(a.home.node):return a.herd.doorstep(a.home.node)
	if all:return a.herd.doorstep(all[0].node)
	return a.herd.landing(a,a.here+Vector2(way.x,way.z).normalized()*14.,true)

func away(dt:float):
	var up:=Vector3(home.x,maxf(home.y+1.2,a.global_position.y if since<1.2 else 0.),home.z)
	if since<1.2:up=a.global_position+Vector3(way.x,0,way.z).normalized()*4.+Vector3.UP*2.5
	fly_at(up,a.def.fly*.92,dt,2.2)
	var flat:=Vector2(home.x-a.global_position.x,home.z-a.global_position.z).length()
	if since>1.2 and flat<1.3:
		doing="home_down"
		since=0.
	elif since>14.:let_fall()

# Down on to the nest with it. Food goes down in one. Anything else is left there, for whoever
# can get up and fetch it.
func home_down(dt:float):
	a.body.play("hover",1.,.12)
	a.body.rotation.x=lerpf(a.body.rotation.x,0.,minf(1.,dt*8.))
	a.body.rotation.z=lerpf(a.body.rotation.z,0.,minf(1.,dt*8.))
	a.global_position=a.global_position.lerp(home,minf(1.,dt*3.6))
	if a.global_position.distance_to(home)>.08 and since<4.:return
	let_fall()

func let_fall():
	var what:Dictionary=a.holding()
	if what:
		a.herd.carried.erase(a)
		a.empty_hands()
		a.body.swell=0.
		if a.herd.edible(what.asset,a):a.say("fed")
		else:a.herd.lay(what,a.global_position+Vector3(.12,.02,.12),false)
	bored=g.behaviour.elapsed+d.sulk
	doing=""
	prey=null
	a.clear()
	a.body.rotation=Vector3.ZERO
	a.body.play("call",1.,.2)
	a.rest("sit" if not a.aloft() or a.body.has_clip("sit") else "stand",randf_range(12.,30.),{"up":true})

# In one, without getting up.
func gulp(dt:float):
	a.face(prey.here-a.here,dt,10.)
	if since>9./24. and since-dt<=9./24.:
		if gap()<d.gulps+.35:
			var got=prey.struck(a,Vector3(prey.here.x-a.here.x,0,prey.here.y-a.here.y).normalized()*.3,true)
			if got:
				count.gulped+=1
				a.herd.carried[a]=got.merged({"fresh":true})
				a.body.swell=1.
	if not a.body.ended and since<2.4:return
	if a.holding():
		# And off with it.
		home=nest()
		way=Vector3(a.here.x-prey.here.x,0,a.here.y-prey.here.y).normalized()
		speed=1.5
		since=0.
		a.body.play("leap",1.,.1,true)
		doing="away"
	else:stop(d.sulk*.3)

# --- Where it is coming down ------------------------------------------------

# A shadow that closes in on whoever is about to get it.
func show_mark(near:float):
	if not mark.is_inside_tree():
		var quad:=PlaneMesh.new()
		quad.size=Vector2.ONE*2.
		mark.mesh=quad
		if shade_==null:
			shade_=ShaderMaterial.new()
			var s:=Shader.new()
			s.code="shader_type spatial;render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;instance uniform float near=0.;void fragment(){float r=length(UV-.5)*2.;ALBEDO=vec3(.05,.04,.08);ALPHA=(smoothstep(1.,.55,r)*.5+smoothstep(.08,.0,abs(r-.86))*.5)*(.25+.65*near);}"
			shade_.shader=s
		mark.material_override=shade_
		mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(mark)
	mark.show()
	mark.scale=Vector3.ONE*lerpf(1.5,.42,near)
	mark.global_position=prey.global_position+Vector3.UP*.04
	mark.set_instance_shader_parameter("near",near)
