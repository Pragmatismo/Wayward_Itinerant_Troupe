extends RefCounted
## People who go about with a toolbox. It is one real box: in their hand, open beside them while
## they tinker, or on the floor where they last put it down. Between jobs they go back to the
## staff quarters by lift, or stay put if this map is where they live.
const VERBS=["repair","stow","away","errand"]
const GEAR="tool_case"
const SCENE="activity_repair"
const Session=preload("res://runtime/session.gd")
const Cat=preload("res://catalog.gd")
var g
var plan:={}            # what gets done to things, from repairs.json
var count:={"repairs":0,"things":{},"away":0,"back":0,"put_down":0,"picked_up":0}
var homeward:={}        # off duty and on the way to the lift, and since when
var leaving:=[]         # in the lift, to be put away once nobody is looking at them
var wait:=0.

func enter(game):
	g=game
	homeward.clear()
	leaving.clear()
	if plan.is_empty():plan=JSON.parse_string(FileAccess.get_file_as_string(g.base+"/repairs.json"))

func here_to_stay()->bool:return g.config.maps[g.map_id].get("staff_only",false)
func lift():return g.world.portals.get(g.config.get("lift",""))
func box(p)->Dictionary:
	if not p.mind.has("toolbox"):p.mind.toolbox={"held":false,"node":null}
	return p.mind.toolbox
static func lives_below(p)->bool:return p.mind.has("employment") and p.mind.employment.job.get("quarters","")=="staff"

func possible(p,node:Dictionary)->bool:
	match node.arg:
		"repair":return not machines(p,node).is_empty()
		"stow":return box(p).held
		"away":return lift()!=null and not here_to_stay()
		"errand":return lift()!=null and here_to_stay()
	return false

# --- One step of a chain ----------------------------------------------------

func begin(p,r:Dictionary)->bool:
	if not possible(p,r.node):return false
	match r.verb:
		"repair":
			r.erase("site")
			for o in machines(p,r.node):
				var tr=site(p,o)
				if tr==null:continue
				r.site=tr
				r.machine=o
				break
			if not r.has("site"):return false
		"stow":
			# No sense in putting it down just to pick it up for the lift.
			if lives_below(p) and lift()!=null and not here_to_stay():return false
	return fetch(p,r)

# The box comes too. It may already be in hand.
func fetch(p,r:Dictionary)->bool:
	var b:=box(p)
	if b.held:
		p.work_gear=GEAR
		return go(p,r)
	r.phase="fetch"
	if not is_instance_valid(b.node):
		# Not seen it since this morning. It was by their feet all along.
		b.node=null
		return lift_box(p,r)
	r.spot=beside(p,b.node)
	return p.here.distance_to(r.spot.at)<.12 or p.go(r.spot.at,.2,true)

# Where to stand so that the box is where the motion expects it.
const REACH=Vector2(-.47,.22)
func beside(p,node)->Dictionary:
	var at:=Vector2(node.position.x,node.position.z)
	var best:={"at":at,"yaw":node.rotation.y-PI*.5}
	var least:=INF
	for i in 12:
		var yaw:=TAU*i/12
		var q:=at-turn(REACH,yaw)
		if not g.spacing.walkable(g.world.routes,q) or g.world.routes.walled(at,q):continue
		if p.here.distance_to(q)<least:
			least=p.here.distance_to(q)
			best={"at":q,"yaw":yaw}
	return best

static func turn(v:Vector2,yaw:float)->Vector2:return Vector2(v.x*cos(yaw)+v.y*sin(yaw),v.y*cos(yaw)-v.x*sin(yaw))

func play(p,name:String)->bool:
	var clip:Dictionary=g.clip(p.styles,"prop",name)
	if clip.is_empty():return false
	p.halt()
	p.work_gear=""
	p.action=clip.duplicate()
	p.action.maintenance=true
	p.clock=0.
	return true

func lift_box(p,r:Dictionary)->bool:
	r.phase="lift_box"
	return play(p,"pick_up_tool_case")

func go(p,r:Dictionary)->bool:
	match r.verb:
		"repair":
			var o:Dictionary=r.machine
			if not is_instance_valid(o.node):return false
			r.phase="tinker"
			r.done=false
			p.mind.why="Off to look at the "+o.f.name.to_lower()
			return g.pastimes.scene(p,SCENE+" "+",".join(steps(o,r.site)),[p],r.site)
		"stow":
			r.phase="stow"
			r.spot=resting_place(p)
			return p.here.distance_to(r.spot)<.4 or p.go(r.spot,.6,true)
	r.phase="lift"
	p.mind.why=r.node.title
	return p.here.distance_to(lift())<2. or p.go(lift(),1.2,true)

# Called when they have stopped moving and finished whatever they were doing.
func step(p,r:Dictionary):
	var b:=box(p)
	match r.phase:
		"fetch":
			if p.moving():return null
			if not is_instance_valid(b.node):return null if lift_box(p,r) else false
			if p.here.distance_to(r.spot.at)>.75:return false
			p.position=g.world.ground(r.spot.at)
			p.rotation.y=r.spot.yaw
			b.node.queue_free()
			b.node=null
			return null if lift_box(p,r) else false
		"lift_box":
			b.held=true
			count.picked_up+=1
			p.work_gear=GEAR
			return null if go(p,r) else false
		"tinker":
			p.work_gear=GEAR
			if not r.done:
				p.mind.avoid[r.machine.f.id]=g.behaviour.elapsed+90.
				return false
			count.repairs+=1
			var model:String=r.machine.f.model
			count.things[model]=count.things.get(model,0)+1
			g.register.of(p).get_or_add("fixed",{})[r.machine.f.id]=g.minutes
			var title:="Had a look at the "+str(r.machine.f.name).to_lower()
			g.behaviour.log_event(p,title)
			g.shifts.record(g,p,"Routine",title)
			return true
		"stow":
			if p.moving():return null
			r.phase="put_down"
			return null if play(p,"put_down_tool_case") else false
		"put_down":
			put_down(p)
			return true
		"lift":
			if p.moving():return null
			if p.here.distance_to(lift())>2.4:return false
			r.phase="gone"
			leaving.append([p,r.node])
			return null
		"gone":return null
	return false

# Between one thing and the next they hang on to it. Otherwise it goes on the floor.
func over(p,completed:bool):
	if completed and box(p).held:p.work_gear=GEAR

func put_down(p):
	var b:=box(p)
	if not b.held:return
	b.held=false
	p.work_gear=""
	if is_instance_valid(b.node):b.node.queue_free()
	var at:Vector2=p.here+turn(REACH,p.rotation.y)
	if g.world.routes.walled(p.here,at):at=p.here
	b.node=g.mess.mesh(g.world,GEAR,g.world.ground(at))
	b.node.rotation.y=p.rotation.y+PI*.5
	count.put_down+=1

# --- What to look at --------------------------------------------------------

func machines(p,node:Dictionary)->Array:
	var fixed:Dictionary=g.register.of(p).get("fixed",{})
	var list:=[]
	for o in g.world.objects.values():
		if not is_instance_valid(o.node) or not g.behaviour.paths.fits(node,o) or g.shifts.strength(g,p,o)<=0:continue
		if p.mind.avoid.get(o.f.id,0.)>g.behaviour.elapsed or g.orders.busy(o) or g.buggy.vehicle and g.buggy.vehicle==o.node:continue
		var ago:float=clampf((g.minutes-fixed.get(o.f.id,-INF))/480.,0.,1.)
		var v:float=node.get("weights",{}).get(o.f.model,100)*.01*randf_range(.3,1.)*(.05+ago)
		list.append([v/(1.+p.here.distance_to(o.at)*.012),o])
	list.sort_custom(func(a,b):return a[0]>b[0])
	return list.slice(0,8).map(func(x):return x[1])

func shape(o)->AABB:return o.node.mesh.get_aabb() if o.node.mesh else AABB(Vector3(-.4,0,-.4),Vector3(.8,1,.8))
func reach()->float:return g.clip([],"object",SCENE).get("face",.5)

# Somewhere to kneel, looking at one side of it. The front is best, and vehicles have no front to speak of.
func site(p,o):
	var a:=shape(o)
	var face:=reach()
	var c:=a.get_center()
	var kit:Dictionary=Cat.entries.get(o.f.model,{})
	var wheels:bool=str(kit.get("category","")).begins_with("vehicles")
	var flat:=a.end.y<.15
	var spots:=[]
	for side in ([[0,0.]] if kit.get("placement","")=="wall" else [[0,0.],[1,PI*.5],[2,PI],[3,-PI*.5]]):
		var yaw:float=side[1]
		var out:=Vector2(sin(yaw),cos(yaw))
		var half:float=(a.size.z if side[0]%2==0 else a.size.x)*.5
		var wide:float=(a.size.x if side[0]%2==0 else a.size.z)*.5
		var base:=Vector2(c.x,c.z)+out*((0. if flat else half)+(face if not flat else face-.15))
		for slide in ([.62,-.62] if wheels and side[0]%2 else [0.,.3,-.3]):
			var q:Vector2=base+out.orthogonal()*slide*wide
			var at:Vector3=o.node.global_transform*Vector3(q.x,0,q.y)
			spots.append([(0. if side[0]==0 or wheels else 6.)+absf(slide)*.8+randf()*(4. if wheels else .3),Vector2(at.x,at.z),o.node.global_rotation.y+yaw+PI])
	spots.sort_custom(func(x,y):return x[0]<y[0])
	var middle:Vector3=o.node.global_transform*Vector3(c.x,0,c.z)
	for s in spots:
		var q:Vector2=s[1]
		if not g.spacing.walkable(g.world.routes,q) or g.world.routes.walled(q,Vector2(middle.x,middle.z)) or not g.spacing.vacant(g,q,[p]):continue
		if g.world.routes.walled(q,q+turn(REACH,s[2])) or absf(g.world.ground(q).y-middle.y)>.4 and kit.get("placement","")!="wall":continue
		if g.world.routes.route(p.here,q,.3,0.).is_empty() and p.here.distance_to(q)>.6:continue
		return Transform3D(Basis(Vector3.UP,s[2]),g.world.ground(q))
	return null

# How high up the work is, going by the size of the thing.
func levels(o,tr:Transform3D)->Array:
	var a:=shape(o)
	var foot:float=o.node.global_position.y-tr.origin.y
	var top:=foot+a.end.y
	if foot+a.position.y>.6:return ["high"]
	if top<.15:return ["floor"]
	if top<1.35 or str(Cat.entries.get(o.f.model,{}).get("category","")).begins_with("vehicles"):return ["low"]
	return ["low","high"]

func steps(o,tr:Transform3D)->Array:
	var tags:Array=Cat.entries.get(o.f.model,{}).get("tags",[])
	var out:=["set_down"]
	for level in levels(o,tr):
		var able:Array=plan[level].any.duplicate()
		for tag in plan[level]:
			if tag in tags:able.append_array(plan[level][tag])
		able.shuffle()
		var picked:=[]
		for id in able:
			if id not in picked:picked.append(id)
		out.append_array(picked.slice(0,randi_range(2,4)))
	if randf()<.6:out.append("wipe_hands")
	return out

# By the television if there is one to sit at, else wherever they started the day.
func resting_place(p)->Vector2:
	var seat:Dictionary=g.telly.choice(p)
	var home:Vector2=p.mind.shift.home if p.mind.has("shift") else p.here
	if seat:
		var tr:Transform3D=seat.anchor
		for side in [1.05,-1.05,1.5,-1.5]:
			var at:=tr*Vector3(side,0,-.1)
			var q:=Vector2(at.x,at.z)
			if g.spacing.walkable(g.world.routes,q) and not g.world.routes.walled(q,Vector2(tr.origin.x,tr.origin.z)):return q
		home=Vector2(tr.origin.x,tr.origin.z)
	return g.world.routes.safe(home)

# --- Up and down in the lift ------------------------------------------------

func send(p,node:Dictionary,on:=true):
	if not is_instance_valid(p) or p==g.player:return
	var b:=box(p)
	var tools:bool=b.held
	if is_instance_valid(b.node):b.node.queue_free()
	var r:Dictionary=g.register.pack(p)
	if r.is_empty():return
	r.where="below"
	r.tools=tools
	r.back=g.minutes+(randf_range(node.get("min",25.),maxf(node.get("min",25.),node.get("max",75.))) if on else 5.)
	r.doing="Off duty in the staff quarters" if not on else "Seeing to something upstairs" if here_to_stay() else "Down in the workshop"
	g.register.log_event(r,"Took the lift with a toolbox" if tools else "Took the lift")
	g.register.take_out(p)
	g.register.touch()
	count.away+=1

func come_back(r:Dictionary):
	var tools:bool=r.get("tools",false)
	g.register.return_to_work(r,"Out of the lift with a toolbox" if tools or not here_to_stay() else "Back at work")
	var p=g.register.actor(r)
	if not p:
		r.back=g.minutes+5.
		return
	r.erase("tools")
	r.erase("doing")
	box(p).held=true
	if p.mind.has("shift"):
		p.work_gear=GEAR
		p.mind.shift.next=0.
	p.cooldown=.2
	count.back+=1

func tick(dt:float):
	while leaving:
		var entry:Array=leaving.pop_front()
		if is_instance_valid(entry[0]) and g.maintenance.rounds.has(entry[0]):send(entry[0],entry[1])
	for p in g.maintenance.rounds:
		var r:Dictionary=g.maintenance.rounds[p]
		if not is_instance_valid(p) or r.get("verb","") not in VERBS:continue
		if p.job:
			if p.job.doc.get("asset","")==SCENE and p.job.phase!="approach" and not r.get("done",false):
				r.done=true
				p.mind.why="Tinkering with the "+str(r.machine.f.name).to_lower()
		else:p.cooldown=minf(p.cooldown,.3)
	wait-=dt
	if wait>0.:return
	wait=.5
	for r in g.register.records.values():
		if r.where!="below" or g.minutes<r.back or not r.has("saved") or r.saved.work.floor!=g.map_id:continue
		if g.schedule.away(r,g.schedule.today()):r.where="away"
		elif g.schedule.due(r):come_back(r)
		else:r.back=g.minutes+5.
	for p in g.local_cast().duplicate():
		if p.mind and p.mind.has("employment"):watch(p)

# A box in the hand of somebody with other things on their mind goes on the floor.
func watch(p):
	if not lives_below(p) and not p.mind.has("toolbox"):return
	var free:bool=not (p.job or p.action or p.order or p.swim.phase or p.mind.visit or p.asleep or p.chat)
	if homeward.has(p):
		if p.mind.has("shift") or p==g.player or p.orders!="Delivery" or lift()==null:homeward.erase(p)
		elif p.here.distance_to(lift())<2.2 or g.behaviour.elapsed-homeward[p]>150.:
			homeward.erase(p)
			send(p,{},false)
		elif not p.moving():p.go(lift(),.9)
		return
	if box(p).held and free and not g.maintenance.rounds.has(p) and (p==g.player or p.orders!="Explore" or p.mind.needs or not p.mind.has("shift") or p.mind.has("flow") and p.mind.flow.doc.need!="maintenance_work"):put_down(p)
	# Home is downstairs, not the bar.
	if lives_below(p) and not p.mind.has("shift") and not p.mind.get("pending_duty",false) and free and p!=g.player and p.orders=="Explore" and not here_to_stay() and lift()!=null and not p.mind.has("flow") and not p.mind.needs and not p.mind.drink and not p.mind.meal and not g.schedule.due(g.register.of(p)) and not g.events.has(p) and not g.commute.busy(p):
		homeward[p]=g.behaviour.elapsed
		p.direct("Delivery")
		p.mind.why="Off back downstairs"
		p.go(lift(),.9)
