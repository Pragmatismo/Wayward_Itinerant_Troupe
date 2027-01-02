extends RefCounted
## Something that lives at the bottom of the deep part and comes up for anything that splashes. The
## numbers are under lurks in its species file, and it keeps to the stretch of water its home is in.
##
## What it goes for is in animals.gd quarry, like anything else that hunts:
##   soaked()               in the water, and out of its depth
##   standing_on()          the float it is on, as in water/afloat.gd, or nothing
##   lurked(animal,what)    it has been noticed: coming, waiting or bump
##   bitten(animal,way)     caught. False if it was not there after all
##   heaved(up)             what it was standing on has gone up
## It also takes an interest in people's feet.
const LOOK:=.25
var who                  # animal.gd
var h                    # animals.gd
var w:={}
var r                    # water/reach.gd
var doing:=""            # only while it is after something
var prey=null
var since:=0.
var goal:=Vector2.INF
var pace:=0.
var under:=1.            # how far down it is
var bend:=0.
var look:=0.
var noticing:=0.
var bored:=0.
var stood:=0.            # how long something has been standing about on top of the water
var nip:=20.
var left:=0.
var bit:=false
var trail:=0.
var course:=[]
var count:={"noticed":0,"bit":0,"missed":0,"bumped":0,"nipped":0}

func setup(animal):
	who=animal
	h=who.herd
	w=who.def.lurks
	under=w.deep
	nip=randf_range(w.nips[0],w.nips[1])

func stop(rest:=0.):
	doing=""
	prey=null
	noticing=0.
	stood=0.
	goal=Vector2.INF
	bored=h.g.behaviour.elapsed+rest
func low(_at:Vector2)->float:return r.level if r else 0.
func water():return h.g.afloat
func home()->Vector2:return who.home.get("at",who.here)

func start(what:String):
	doing=what
	since=0.
	course=[]

# Somewhere with room for a large fish to turn round in.
func deep_end()->Vector2:
	for i in 40:
		var q:Vector2=r.middle(r.cells.pick_random())
		if r.room(q)>=1.5 and h.g.world.terrain.depth(q)>1.1 and q.distance_to(home())<float(w.get("range",24.)) and r.clear(who.here,q):return q
	return r.middle(r.cells.pick_random())

func tick(dt:float)->bool:
	if r==null:
		r=water().water(home(),true)
		if r==null or r.cells.is_empty():return false
		var at:Vector2=r.nearest(home(),1.)
		who.global_position=Vector3(at.x,r.level-under,at.y)
	since+=dt
	if doing!="" and not is_instance_valid(prey):stop(4.)
	if doing=="":cruise(dt)
	else:call(doing,dt)
	var bed:float=h.g.world.ground(who.here).y
	who.global_position.y=maxf(r.level-under,bed+.12)
	# A line across the water, when it is near enough the top to make one.
	trail-=dt
	if under<.34 and pace>.5 and trail<=0.:
		trail=.13
		water().ripples.ring(Vector3(who.here.x,r.level,who.here.y)-who.global_basis.z*.2,.10,.55+pace*.14,1.3,.55)
	return true

func sink(to:float,dt:float,quick:=.9):under=move_toward(under,to,dt*quick)

# --- Nothing to do ------------------------------------------------------------

func cruise(dt:float):
	sink(w.deep,dt,.35)
	if goal.is_finite():
		if swim(goal,who.def.walk,dt):
			goal=Vector2.INF
			left=randf_range(2.,9.)
	else:
		pace=move_toward(pace,0.,dt*.3)
		who.body.play("stand",1.,.5)
		left-=dt
		if left<=0.:goal=deep_end()
	look-=dt
	if look>0.:return
	look=LOOK
	feet()
	if h.g.behaviour.elapsed<bored:return
	var near=null
	for q in h.quarry:
		if not is_instance_valid(q) or q.kind not in w.what or not q.has_method("soaked"):continue
		if q.here.distance_to(who.here)>w.sees or q.here.distance_to(home())>w.get("range",24.)+6.:continue
		if q.soaked() and r.has(q.here):near=q
		elif not q.standing_on().is_empty() and is_same(q.standing_on().w,r) and not q.standing_on().d.get("moored",false):
			stood+=LOOK
			if stood>w.bumps:
				stood=0.
				prey=q
				return start("bump")
	if near==null:
		noticing=maxf(0.,noticing-LOOK*.5)
		if h.quarry.all(func(q):return not q.has_method("standing_on") or q.standing_on().is_empty()):stood=maxf(0.,stood-LOOK)
		return
	noticing+=LOOK
	if noticing<w.notices:return
	prey=near
	noticing=0.
	count.noticed+=1
	prey.lurked(who,"coming")
	h.noises.play(["blub"],who.global_position,1.,30.)
	start("coming")

# --- Something splashed --------------------------------------------------------

func coming(dt:float):
	sink(.10,dt,.5)
	if not prey.soaked():
		if since>.4:return start("waiting")
	var fast:float=who.def.run*clampf(.35+since/maxf(.1,w.quickens)*.65,0.,1.)
	var far:float=who.here.distance_to(prey.here)
	swim(prey.here,fast,dt)
	if far<w.snaps:
		bit=false
		who.body.play("snap",1.,.05,true)
		return start("snap")
	if since>16.:stop(w.full*.5)

func snap(dt:float):
	sink(-.10 if since<.3 else .5,dt,2.2)
	if not bit and since>.11:
		bit=true
		var way:Vector3=Vector3(prey.here.x-who.here.x,0,prey.here.y-who.here.y)
		water().splash(Vector3(who.here.x,r.level,who.here.y)+who.global_basis.z*.5,1.9)
		if prey.soaked() and way.length()<w.snaps*1.45 and prey.bitten(who,way.normalized()):
			count.bit+=1
			water().remark(who.here,"pike")
			who.say("fed")
		else:count.missed+=1
	if since<1.05:return
	var got:bool=count.bit>0 and bit
	stop(w.full if got else w.full*.45)
	goal=deep_end()

# It has got out. Round and round, in case it has not thought this through.
func waiting(dt:float):
	sink(.16,dt,.4)
	var f:Dictionary=prey.standing_on()
	var at:Vector2=f.at if not f.is_empty() else prey.here
	if since<dt*1.5:prey.lurked(who,"waiting")
	if prey.soaked():return start("coming")
	if not r.has(at) or since>w.waits:
		if r.has(at) and not f.is_empty() and not f.d.get("moored",false):return start("bump")
		return stop(3.)
	var a:float=since*1.15+hash(who.id)%7
	var out:float=1.25+(f.d.get("wide",1.)*.5 if not f.is_empty() else 0.)
	var q:=at+Vector2(cos(a),sin(a))*out
	swim(q if r.has(q) else at,1.5,dt)

# From underneath, with its nose.
func bump(dt:float):
	var f:Dictionary=prey.standing_on()
	if f.is_empty() or f.d.get("moored",false):return start("coming") if prey.soaked() else stop(3.)
	if since<dt*1.5:prey.lurked(who,"bump")
	sink(.75,dt,1.4)
	if who.here.distance_to(f.at)>.35 and since<7.:
		swim(f.at,2.,dt)
		return
	count.bumped+=1
	under=.3
	f.fall+=2.1/maxf(.6,f.d.get("heavy",1.))
	f.tipping+=Vector2.RIGHT.rotated(randf()*TAU)*2.4
	water().splash(Vector3(f.at.x,r.level,f.at.y),1.5)
	for p in f.riders:if p!=null and is_instance_valid(p) and p.swim.dip:p.swim.dip.nibbled()
	prey.heaved(5.4/maxf(1.,f.d.get("heavy",1.)*.55))
	who.body.play("snap",1.,.05,true)
	stop(w.full*.6)
	goal=deep_end()

# --- Somebody's feet ------------------------------------------------------------

func feet():
	nip-=LOOK
	if nip>0.:return
	nip=randf_range(w.nips[0],w.nips[1])
	var near:Array=h.g.people.filter(func(p):return p.visible and p.swim.dip and p.swim.dip.head_up() and p.here.distance_to(who.here)<9. and r.has(p.here))
	if near.is_empty():return
	near.sort_custom(func(a,b):return a.here.distance_squared_to(who.here)<b.here.distance_squared_to(who.here))
	count.nipped+=1
	goal=near[0].here
	near[0].swim.dip.nibbled()

# --- Getting about ---------------------------------------------------------------

func swim(to:Vector2,fast:float,dt:float)->bool:
	var gap:Vector2=to-who.here
	if gap.length()<.25:return true
	# Round the end of things.
	if not r.clear(who.here,to):
		if course.is_empty() or course[-1].distance_to(to)>1.5:course=r.path(who.here,to)
		while course and (who.here.distance_to(course[0])<.45 or course.size()>1 and r.clear(who.here,course[1])):course.pop_front()
		if course:gap=course[0]-who.here
	else:course=[]
	var face:=atan2(gap.x,gap.y)
	var off:=absf(angle_difference(who.rotation.y,face))
	who.rotation.y=rotate_toward(who.rotation.y,face,dt*w.turns*(1.+pace*.35))
	pace=move_toward(pace,fast*clampf(1.25-off*.55,.2,1.),dt*(4.5 if fast>1. else .6))
	var q:Vector2=who.here+Vector2(who.global_basis.z.x,who.global_basis.z.z).normalized()*pace*dt
	if r.has(q):who.global_position=Vector3(q.x,who.global_position.y,q.y)
	else:
		pace*=.6
		q=who.here+r.off(who.here)*dt*.6
		who.global_position=Vector3(q.x,who.global_position.y,q.y)
	var id:="run" if pace>1.1 else "walk"
	if who.body.clip!="snap" or who.body.ended:who.body.play(id,clampf(pace/maxf(.05,h.moves(who.def.body)[id].get("pace",1.)*who.size_()),.5,1.8),.25)
	return false
