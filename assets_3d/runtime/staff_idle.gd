extends RefCounted
## A chair session holds a single seat through successive desk activities.
## All tasks use the chair's own entry, resting pose and exit.
const VERBS=["solitaire","magazine","loiter","nails","telephone","conversation","stretch","watch","notes","lean","polish","call"]
var first=""
var until=0.
var reception=false
var serving=false
var floor_seat=false
var routine_due=INF
var closing=false
var previous=""
var partner
# The till they are sitting behind, if this is the shop.
var till={}

# A customer comes first.
func engaged()->bool:return serving or not till.is_empty() and not till.queue.is_empty()

static func request(g,p,kind,verb):
	if not g.orders.has_shift(p) or p==g.player or p.orders!="Explore" or not p.mind.get("pending_duty",true):return ""
	var job=p.mind.shift.job
	var valid=[]
	for id in job.tasks:
		var cfg=job.tasks[id]
		if cfg.lane!="Reactive" or not cfg.enabled or cfg.weight<=0 or cfg.get("request")!=kind:continue
		var chain=g.behaviour.paths.library.get(id)
		if chain and chain.nodes[chain.start].get("arg") == verb:valid.append(id)
	return g.shifts.Jobs.choose(job,"Reactive",valid,kind) if valid else ""

static func neighbour(g,p):
	var best=null
	var distance=3.
	for other in g.local_cast():
		if other==p or not other.visible or other.moving():continue
		var d=other.here.distance_to(p.here)
		if d<distance:
			best=other
			distance=d
	return best

func start(g,p,verb):
	reception=request(g,p,"check_in","check_in")!=""
	first=verb
	till=g.shop.till_for(p)
	if till and g.interact(p,till.o,"",true):
		till.keeper=p
		bind(g,p)
		return true
	till={}
	var seats=[]
	var area=p.mind.shift.area
	for o in g.active_objects:
		if "chair" not in o.f.model or o.f.model=="salon_chair":continue
		var level=g.shifts.strength(g,p,o)
		if not level:continue
		if not area and p.here.distance_to(o.at)>6.:continue
		if g.sessions.any(func(s):return s.obj.node==o.node):continue
		var data=g.graph_for(p,o)
		if not data or not data.actions.has("sit") or not data.nodes.has("seated"):continue
		var anchor=g.Session.anchor(o,data,data.slots.keys()[0],data.roles[0])
		var desk=g.delivery.desk_for(o.at,anchor.basis.z)
		if reception and not desk:continue
		# Leave desk chairs for the front desk if teams overlap.
		if desk and not reception and g.local_cast().any(func(a):return a!=p and request(g,a,"check_in","check_in") and g.shifts.strength(g,a,o)):continue
		seats.append([o.at.distance_to(p.mind.shift.home)-level*20,o,level])
	seats.sort_custom(func(a,b):return a[2]>b[2] if reception and a[2]!=b[2] else a[0]<b[0])
	for pair in seats:
		if g.interact(p,pair[1],"",true):
			bind(g,p)
			return true
	return false

func bind(g,p):
	var s=p.job
	s.staff_idle=self
	var shift=p.mind.shift
	if shift.job.tasks.values().any(func(cfg):return cfg.lane=="Routine" and cfg.enabled and cfg.weight>0):
		routine_due=shift.next
	s.doc=s.doc.duplicate(true)
	# Nobody plays patience standing up.
	var actions=g.clip(p.styles,"object","staff_chair").get("actions",{}) if not s.doc.get("upright",false) else {}
	for id in actions:
		if actions[id].get("staff_idle",false) and not s.doc.actions.has(id):
			s.doc.actions[id]=actions[id]
	# An armchair has its own way of reading a magazine. It is still a break, and breaks end
	# when there is work to do.
	for id in VERBS:
		if s.doc.actions.has(id):s.doc.actions[id].staff_idle=true
	s.ensemble.doc=s.doc

# A porter without an available chair lowers to the floor before taking
# out the cards. Keep their feet ahead of them, knees slightly bent.
func sit_on_floor(g,p,verb):
	first=verb
	floor_seat=true
	var data=g.clip(p.styles,"object","staff_chair").duplicate(true)
	if not data:return false
	data.seat_entry=false
	data.asset="floor_break"
	data.slots={"here":{"guest":[0,0,0,0]}}
	var tracks=data.nodes.seated.roles.guest
	tracks.root=[[0,0,0,0,0,-.81,0]]
	for side in ["L","R"]:
		var sign_=1 if side=="L" else -1
		tracks["thigh_"+side]=[[0,-116,0,sign_*18]]
		tracks["shin_"+side]=[[0,56,0,0]]
		tracks["foot_"+side]=[[0,20,0,0]]
	var sit=data.actions.sit
	sit.frames=56
	sit.roles.guest={"root":[[12,0,0,0,0,-.05,.01],[31,0,0,0,0,-.47,-.09],[47,0,0,0,0,-.78,-.04]],"chest":[[29,25,0,0],[45,14,0,0]]}
	for side in ["L","R"]:
		sit.roles.guest["thigh_"+side]=[[14,-32,0,0],[35,-114,0,0],[45,-131,0,0]]
		sit.roles.guest["shin_"+side]=[[14,45,0,0],[35,132,0,0],[45,98,0,0]]
	data.actions.stand=g.Graph.reverse(sit)
	var s=g.Session.new()
	g.add_child(s)
	s.transform=p.transform
	for angle in [0.,PI*.5,-PI*.5,PI]:
		var tr=p.transform.rotated_local(Vector3.UP,angle)
		if g.clear_patch(tr,.94,.39,.16) and (not g.avoidance or g.spacing.clear_patch(g,tr,[p],.94,.29)):
			s.transform=tr
			break
	data.personal_space={"length":.85,"radius":.31,"step_over":true}
	s.automatic=true
	var item={"node":s,"f":{"variant":"Default","state":"Default","name":"Floor break"}}
	if not s.setup(g,item,data,"here",[p],[]):return false
	g.sessions.append(s)
	bind(g,p)
	return true

func next_activity(s):
	var g=s.game
	var p=s.leader
	var shift=p.mind.shift
	var choices=[]
	for id in shift.job.tasks:
		var cfg=shift.job.tasks[id]
		if cfg.lane!="Idle" or not cfg.enabled or cfg.weight<=0:continue
		var d=g.behaviour.paths.library.get(id)
		if not d:continue
		var verb=d.nodes[d.start].get("arg")
		if verb not in VERBS or verb==previous:continue
		if verb=="conversation" and not neighbour(g,p):continue
		choices.append(id)
	if not choices:return previous
	shift.task=g.shifts.Jobs.choose(shift.job,"Idle",choices)
	var chain=g.behaviour.paths.library[shift.task]
	return chain.nodes[chain.start].arg

func decide(s):
	var p=s.leader
	var g=s.game
	if closing or (s.key==s.doc.start and previous):
		s.cancel()
		return
	if s.key==s.doc.start:
		if not s.choose("sit"):s.finish()
		return
	var verb=first
	first=""
	if till:
		var call:String=g.shop.ring_up(till,p)
		if call:
			s.choose(call)
			p.mind.why="Serving"
			return
	if verb in ["lean","polish","call"] and not till:verb="watch"
	if serving:
		verb="check_in"
	elif not verb:
		verb=next_activity(s)
	if verb=="loiter" or not s.doc.actions.has(verb):verb="watch"
	partner=neighbour(g,p) if verb=="conversation" else null
	if verb=="conversation" and not partner:verb="watch"
	if not s.choose(verb,INF):
		s.cancel()
		return
	previous=verb
	if verb=="call":g.shop.cry(till,p)
	var title=s.beat.label
	if partner:
		title+=" · "+partner.identity.name
		var side=signf(p.to_local(partner.position).x)
		for row in s.tracks.guest.tracks.head:row[2]=absf(row[2])*side
		for row in s.tracks.guest.tracks.chest:row[2]=absf(row[2])*side
	p.mind.why=title
	g.behaviour.log_event(p,title)
	if not serving:g.shifts.record(g,p,"Idle",title)
	until=g.minutes+([30,45,60,90,120,180].pick_random() if verb in ["magazine","solitaire"] else [30,45,60].pick_random())

func update(s):
	if s.leaving:return false
	var p=s.leader
	var g=s.game
	# Nobody walks off with a customer standing there, unless it really cannot wait.
	if till and g.shop.busy(till,p) and g.orders.has_shift(p) and p!=g.player and p.orders=="Explore" and p.mind.has("flow"):
		if s.phase=="actions" and s.beat.get("staff_idle",false):
			s.repeat_left=0.
			s.rate=4. if s.frame<s.beat.get("loop_end",s.beat.frames-1) else 1.
		return false
	if not g.orders.has_shift(p) or p.mind.has("pending_duty") or p==g.player or p.orders!="Explore" or not p.mind.has("flow"):
		closing=true
	elif not reception and (p.mind.needs or (g.delivery.waiting and request(g,p,"luggage","escort"))):
		closing=true
	elif g.behaviour.elapsed>=routine_due:
		closing=true
	if closing and s.phase=="approach":
		s.finish()
		return true
	if s.phase!="actions" or not s.beat.get("staff_idle",false):return false
	var interrupt=closing or (serving!=(s.key=="check_in"))
	if s.key=="conversation" and (not is_instance_valid(partner) or p.here.distance_to(partner.here)>3.5):interrupt=true
	if interrupt or (not serving and g.minutes>=until):
		s.repeat_left=0.
		# On a request, blend swiftly through the rest of the page turn
		# into the authored exit. Never jump to a different hand pose.
		s.rate=4. if interrupt and s.frame<s.beat.get("loop_end",s.beat.frames-1) else 1.
	return false
