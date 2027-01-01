extends RefCounted
## Something that lives on the water: where it can get to, where it is off to, and who is behind it.
## paddles in the species file has the numbers. The little ones go where the one in front has been.
## There are no rules about which water. It is whatever its house is standing in.
const Plan=preload("res://plan.gd")
const CELL:=.5
var who                  # animal.gd
var h                    # animals.gd
var w:={}
var doing:=""            # never after anybody
var open:={}             # Vector2i -> true, the water it can get to
var cells:=[]
var level:=0.
var ready_:=false
var mother=null          # the one in front, if it is small enough to have one
var place:=0             # and how many are in between
var wake:=PackedVector2Array()
var goal:=Vector2.INF
var clip:="stand"
var left:=0.
var pace:=0.
var fright:=0.
var round_:=false        # going the long way about it, until it gets there
var look_in:=0.
var count:={"swum":0.,"dabbled":0,"fled":0,"line":0.}

func setup(animal):
	who=animal
	h=who.herd
	w=who.def.paddles

func stop(_rest_:=0.):goal=Vector2.INF
func low(_at:Vector2)->float:return level
static func cell(q:Vector2)->Vector2i:return Vector2i((q/CELL).floor())
static func middle(c:Vector2i)->Vector2:return (Vector2(c)+Vector2.ONE*.5)*CELL

# Deep enough to float on, and nothing standing in it.
func wet(q:Vector2)->bool:return h.g.world.terrain.water_level(q)!=null and h.g.world.terrain.depth(q)>=w.get("deep",.2)

func survey():
	ready_=true
	var at:Vector2=who.home.get("at",who.here)
	var l=h.g.world.terrain.water_level(at)
	if l==null:return
	level=l
	var full:=[]
	for o in h.g.world.objects.values():
		if not is_instance_valid(o.node) or o.node.mesh==null or o.at.distance_to(at)>40.:continue
		var box:AABB=o.node.global_transform*o.node.mesh.get_aabb()
		if box.end.y>level+.12 and box.position.y<level+.5:full.append(Rect2(box.position.x,box.position.z,box.size.x,box.size.z).grow(.16))
	var free:=func(c:Vector2i)->bool:
		var q:=middle(c)
		return wet(q) and not full.any(func(r):return r.has_point(q))
	var first=null
	for r in 9:
		for x in range(-r,r+1):
			for z in range(-r,r+1):if first==null and free.call(cell(at)+Vector2i(x,z)):first=cell(at)+Vector2i(x,z)
		if first!=null:break
	if first==null:return
	var edge:=[first]
	open[first]=true
	while edge and open.size()<3000:
		var c:Vector2i=edge.pop_front()
		cells.append(c)
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			if open.has(c+d) or not free.call(c+d):continue
			open[c+d]=true
			edge.append(c+d)
	put(middle(cells[randi()%mini(cells.size(),30)]))

func put(q:Vector2):who.global_position=Vector3(q.x,level,q.y)

func clear(a:Vector2,b:Vector2)->bool:
	var n:=ceili(a.distance_to(b)/(CELL*.25))
	return range(1,n+1).all(func(i):return open.has(cell(a.lerp(b,i/float(n)))))

# Somebody it would sooner was further off. Ducks do not mind what goes on on the bank, much.
func alarming():
	for p in h.about(who.global_position,w.near*2.):
		if p.here.distance_to(who.here)<w.near*(1.6 if h.still.get(p,{}).get("pace",0.)>2.3 or wet(p.here) else 1.):return p
	for q in h.quarry:
		if is_instance_valid(q) and q.here.distance_to(who.here)<w.near*(1.8 if wet(q.here) else 1.) and absf(q.global_position.y-level)<1.5:return q
	return null

# The little ones get themselves into a line, biggest first.
func line_up():
	mother=null
	place=0
	if not w.has("follows"):return
	var best:=INF
	for a in h.list:
		if a.kind not in w.follows or a.hunt==null or not a.hunt.has_method("line_up") or not a.hunt.open.has(cell(a.here)):continue
		# Whoever looks most like their mother.
		var far:float=a.here.distance_to(who.here)+(40. if a.body.coat!=w.get("mother",a.body.coat) else 0.)
		if far<best:
			best=far
			mother=a
	if mother==null:return
	for a in h.list:
		if a==who:break
		if a.kind==who.kind and a.hunt!=null and a.hunt.mother==mother:place+=1

func choose():
	var night:bool=not h.awake(who)
	var odds:Dictionary=w.odds.duplicate()
	if night:odds={"sleep":60.,"stand":12.,"swim":4.}
	elif h.g.downpour.raining:odds["flap"]=odds.get("flap",0.)*4.   # lovely
	var pick:String=h.weighted(odds)
	if pick=="swim":
		for i in 12:
			var to:=middle(cells.pick_random())
			if to.distance_to(who.here)<1.5 or not clear(who.here,to):continue
			goal=to
			return
		pick="stand"
	if pick=="dabble":count.dabbled+=1
	settle(pick,who.def.takes.get(pick,[3.,9.]))

func settle(what:String,long:Array):
	clip=what
	left=randf_range(long[0],long[1])
	who.body.play(clip,1.,.25,true)

func flee(from):
	count.fled+=1
	fright=randf_range(1.2,2.)
	var away:Vector2=(who.here-from.here).normalized()
	var best:=-INF
	goal=Vector2.INF
	for i in 30:
		var to:=middle(cells.pick_random())
		if not clear(who.here,to):continue
		var v:float=(to-who.here).normalized().dot(away)*4.+minf(6.,to.distance_to(from.here))
		if v>best:
			best=v
			goal=to
	who.noise("call",from)
	who.say("cross")

func tick(dt:float)->bool:
	if not ready_:survey()
	# High and dry. It gets on with things like any other bird.
	if cells.is_empty():return false
	look_in-=dt
	fright=maxf(0.,fright-dt)
	if look_in<=0.:
		look_in=randf_range(.2,.35)
		if w.has("follows"):line_up()
		if fright<=0.:
			var it=alarming()
			if it!=null:flee(it)
	var fast:float=who.def.run*(2.1 if fright>0. and who.body.has_clip("skitter") else 1.4) if fright>0. else who.def.walk
	if mother!=null and is_instance_valid(mother) and fright<=0.:
		if follow(dt):return true
	if goal.is_finite():
		if swim(goal,fast,dt):
			goal=Vector2.INF
			settle("stand",[1.,4.])
	else:
		pace=move_toward(pace,0.,dt*.8)
		drift(dt)
		left-=dt
		if left<=0. or who.body.ended:choose()
	who.global_position.y=level
	return true

# Where she was a moment ago, and then where she was a moment before that.
func follow(dt:float)->bool:
	if round_ and goal.is_finite():return false
	round_=false
	var trail:PackedVector2Array=mother.hunt.wake
	var gap:float=w.get("gap",.3)*(place+1.3)
	var back:=ceili(gap/.1)
	if trail.size()<=back:
		# Left behind. Straight there, if there is a straight there.
		if mother.here.distance_to(who.here)<1.:return false
		if not clear(who.here,mother.here):return detour(mother.here)
		goal=Vector2.INF
		swim(mother.here,who.def.run,dt)
		who.global_position.y=level
		return true
	var to:Vector2=trail[trail.size()-1-back]
	var far:=to.distance_to(who.here)
	# She has stopped. So can they.
	if far<.12 and mother.hunt.pace<.05 or far<.7 and mother.hunt.pace<.05 and clip!="walk":return false
	if far>.6 and not clear(who.here,to):return detour(to)
	goal=Vector2.INF
	clip="walk"
	left=0.
	count.line+=dt
	swim(to,clampf(mother.hunt.pace+far*.9,.12,who.def.run*1.5),dt)
	who.global_position.y=level
	return true

# Something is in between. Off to one side first, to wherever both can be seen from.
func detour(to:Vector2)->bool:
	var best:=INF
	goal=Vector2.INF
	for i in 40:
		var q:=middle(cells.pick_random())
		var long:float=who.here.distance_to(q)+q.distance_to(to)
		if long<best and clear(who.here,q) and clear(q,to):
			best=long
			goal=q
			round_=true
	return false

func swim(to:Vector2,fast:float,dt:float)->bool:
	var gap:Vector2=to-who.here
	if gap.length()<.1:return true
	var off:=absf(angle_difference(who.rotation.y,atan2(gap.x,gap.y)))
	who.rotation.y=rotate_toward(who.rotation.y,atan2(gap.x,gap.y),dt*(w.turns*(3. if fright>0. else 1.)))
	pace=move_toward(pace,minf(fast,.1+gap.length()*1.4)*clampf(1.2-off*.7,.15,1.),dt*(6. if fright>0. else .9))
	var step:=minf(pace*dt,gap.length())
	var q:Vector2=who.here+gap.normalized()*step
	# Round the end of whatever it is, and not through it.
	if not open.has(cell(q)) and open.has(cell(who.here)):
		if mother==null:return true
		# Caught on a corner. Off it, and think again.
		q=who.here.move_toward(middle(cell(who.here)),maxf(step,.1*dt))
		goal=Vector2.INF
		round_=false
	put(q)
	count.swum+=step
	leave_wake()
	var id:="skitter" if fright>0. and who.body.has_clip("skitter") and pace>1.2 else "run" if pace>.75 else "walk"
	who.body.play(id,clampf(pace/maxf(.05,h.moves(who.def.body)[id].get("pace",1.)*who.size_()),.5,2.),.2)
	return false

func leave_wake():
	if wake.is_empty() or wake[-1].distance_to(who.here)>=.1:
		wake.append(who.here)
		if wake.size()>90:wake=wake.slice(wake.size()-60)

# Nobody has hold of it.
func drift(dt:float):
	var t:float=h.g.behaviour.elapsed*.21+hash(who.id)%50
	var q:Vector2=who.here+Vector2(sin(t),cos(t*1.3))*.03*dt
	if open.has(cell(q)):put(q)
	who.rotation.y+=sin(t*.7)*.05*dt
	# And not on top of one another.
	for a in h.list:
		if a==who or a.hunt==null or not "wake" in a.hunt:continue
		var by:Vector2=who.here-a.here
		if by.length()<.24 and by.length()>.001:
			q=who.here+by.normalized()*.25*dt
			if open.has(cell(q)):put(q)
