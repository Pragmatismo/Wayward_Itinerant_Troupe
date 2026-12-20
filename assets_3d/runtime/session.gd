extends Node3D
## One reservation and one animation clock for the whole cast.
const Graph=preload("res://interactions.gd")
const Ensemble=preload("res://ensemble.gd")
var ensemble=Ensemble.new()
var game
var obj
var doc
var variant
var slot
var actors={}
var anchors={}
var exits={}
var entry_offsets={}
var phase="approach"
var key
var beat
var tracks={}
var contacts={}
var frame=0.
var next_event=0
var leaving=false
var queue=[]
var elapsed=0.
var approach_limit=90.
var clearance_wait=0.
var yield_delay=0.
var pending=[]
var requested=""
var automatic=false
var repeat_left=0.
var pause=0.
var sequence=[]
var scripted=false
var ticket={}
var purchase=false
var decisions=0
var animate_fixture=false
var leader
var saved_look={}

# Wardrobe changes are scoped to the customer, after every actor arrives.
func enter_wardrobe():
	if not leader.outfit:return
	var b=game.behaviour
	if b.undress.has(doc.asset):
		saved_look=leader.outfit
		game.outfits.undress(leader)
	elif b.preferred.has(doc.asset):
		if automatic and leader!=game.player:
			b.change_for_pool(leader)
		elif not leader.before_swim:
			var suit=b.swimwear(leader)
			if suit:
				saved_look=leader.outfit
				game.outfits.dress(leader,suit)

static func anchor(o,data,s,role):
	var offset=data.variants.get(o.f.variant,{}).get("offset",[0,0,0,0])
	return o.node.transform*Ensemble.transform(offset)*Ensemble.transform(data.slots[s][role])

# A dining chair may be tucked against a counter. Try its other side
# before marking the seat unreachable. Never extend ordinary walk range.
static func seat_path(routes,start,item,data,point,avoidance=0.):
	var role=data.roles[0]
	var tr=anchor(item,data,point,role)
	var goal=Vector2(tr.origin.x,tr.origin.z)
	var path=routes.route(start,goal,.85,avoidance)
	if path:return path
	var seat=Graph.beat(data,"nodes","seated",item.f.variant)
	var root=seat.roles.get(role,{}).get("root",[])
	if not root or root[0].size()!=7:return path
	root=root[0]
	var center=tr*Vector3(root[4],0,root[6])
	return routes.route(start,Vector2(center.x,center.z),.9,avoidance)

func setup(runtime,item,data,point,cast,approach):
	game=runtime
	obj=item
	doc=data
	leader=cast[0]
	variant=item.f.variant
	slot=point
	fit_pint()
	transform=obj.node.transform
	ensemble.doc=doc
	ensemble.variant=variant
	# Shared seating uses the map mesh once, even with every seat occupied.
	for section in ["nodes","actions"]:
		for id in doc[section]:
			var b=Graph.beat(doc,section,id,variant)
			if b.has("model_state") or not b.get("parts",{}).is_empty():animate_fixture=true
	for child in [ensemble.fixture,ensemble.markers,ensemble.spawned]:add_child(child)
	if game.avoidance and not requested and not doc.get("seat_entry",false):
		var mobile=game.local_cast().filter(func(a):return not a.job and not a.action and not a.swim.phase)
		for role in doc.roles:
			var at=anchor(obj,doc,slot,role).origin
			if not game.spacing.vacant(game,Vector2(at.x,at.z),cast+mobile,.2):
				if not automatic:game.note("Someone is using that space")
				finish()
				return false
	for role in doc.roles:
		var pawn=cast[doc.roles.find(role)]
		var tr=anchor(obj,doc,slot,role)
		var goal=Vector2(tr.origin.x,tr.origin.z)
		if doc.get("grounded",false):tr.origin.y=game.world.ground(goal).y
		if requested and pawn==leader:
			pawn.halt()
		elif approach:
			pawn.halt()
			pawn.path=approach
		elif not pawn.go(goal,.85,true):
			if not automatic:game.note("No route to "+role+" at "+item.f.name)
			finish()
			return false
		pawn.job=self
		pawn.action={}
		actors[role]=pawn
		anchors[role]=tr
		ensemble.anchors[role]=Transform3D.IDENTITY
	return true

func begin(kind,id):
	phase=kind
	key=id
	frame=0.
	next_event=0
	beat=Graph.beat(doc,kind,key,variant)
	contacts=beat.get("contacts",{}).duplicate(true)
	for role in contacts:
		for rows in contacts[role].values():
			for row in rows:
				var p=transform*Vector3(row[1],row[2],row[3])
				row[1]=p.x
				row[2]=p.y
				row[3]=p.z
	for role in actors:
		tracks[role]=Graph.clip(doc,phase,key,role,variant)
		# The actor stands on the floor, but a glass or plate must still
		# meet the fixture when mounted above or below its nominal height.
		if doc.get("grounded",false):
			var dy=anchor(obj,doc,slot,role).origin.y-anchors[role].origin.y
			for prop in tracks[role].get("props",[]):
				if prop.get("fixture_height",false):
					for row in prop["keys"]:
						if row[1]=="stage":row[3]+=dy
	if animate_fixture:ensemble.model(beat.get("model_state",obj.f.state))
	sample()
	if not automatic or game.player in actors.values():game.changed()

func options():
	var out={}
	if phase=="nodes" and not leaving:
		for id in doc.actions:
			var edge=Graph.beat(doc,"actions",id,variant)
			if edge.from==key:out[id]=[edge.label,Graph.blocked(edge,obj.f.state,leader.stock(),false)]
	return out

func repeatable(id):
	var a=Graph.beat(doc,"actions",id,variant)
	if a.from!=a.to or a.has("result"):return false
	for field in ["consumes","gives","events"]:
		if a.get(field,[]):return false
	return true

func choose(id,duration:=0.):
	var actions=options()
	if not actions.has(id) or actions[id][1]:return false
	repeat_left=duration if repeatable(id) else 0.
	begin("actions",id)
	return true

func cancel():
	if phase=="approach" or leaving:
		finish()
		return
	leaving=true
	repeat_left=0.
	if phase=="actions":
		pending.clear()
		ensemble.clear(ensemble.spawned)
		begin("nodes",beat.from)
	exit_step()

func exit_step():
	queue=Graph.route(doc,variant,key,doc.start,true)
	if queue.is_empty():finish()
	else:begin("actions",queue[0])

func sample():
	if beat.has("spray") or is_instance_valid(ensemble.spray):ensemble.shower(beat,frame)
	for role in actors:
		var body=actors[role].body
		var shift=ensemble.place(body,role,tracks[role],frame)
		if entry_offsets.has(role):
			# Blend from actual standing clearance to the authored seated pose.
			var weight=1. if phase=="nodes" and key==doc.start else 0.
			if phase=="actions":
				var t=frame/(beat.frames-1)
				if beat.from==doc.start:weight=1.-smoothstep(0.,.78,t)
				elif beat.to==doc.start:weight=smoothstep(.22,1.,t)
			body.origin.position+=entry_offsets[role]*weight
		actors[role].pending_pose=null
		body.pose(tracks[role],frame,shift)
		if contacts.has(role):ensemble.contact(body,contacts[role],frame)
	for id in ensemble.parts:
		var v=Ensemble.part_sample(beat.get("parts",{}).get(id,[]),frame)
		var rot=Basis.from_euler(Vector3(v[3],v[4],v[5])*PI/180)
		var pivot=ensemble.pivots[id]
		ensemble.parts[id].transform=Transform3D(rot,pivot-rot*pivot+Ensemble.vec(v))

func event(e):
	game.note(e.type.capitalize()+" · "+e.id)
	match e.type:
		"give","take","set_state":pending.append(e)
		"spawn_prop":
			ensemble.spawn(e.id,e.position)
		"remove_prop":
			for node in ensemble.spawned.get_children():
				if node.get_meta("id")==e.id:
					node.free()
					break
	game.cue.emit(e)

func tick(dt):
	if phase=="approach":
		elapsed+=dt
		yield_delay-=dt
		for pawn in actors.values():
			if elapsed>approach_limit:
				finish()
				return
			if pawn.moving():
				if game.avoidance and yield_delay<=0 and not requested and not doc.get("seat_entry",false) and pawn.here.distance_to(pawn.path[-1])<1.7:
					yield_delay=.25
					game.spacing.make_room(game,pawn.path[-1],actors.values())
				return
		for role in actors:
			var pawn=actors[role]
			if game.avoidance and not doc.get("seat_entry",false):
				var target=anchors[role].origin
				if not game.spacing.vacant(game,Vector2(target.x,target.z),actors.values(),.24):
					clearance_wait+=dt
					if yield_delay<=0:
						yield_delay=.25
						game.spacing.make_room(game,Vector2(target.x,target.z),actors.values())
					if clearance_wait>6.:finish()
					return
			if doc.get("seat_entry",false):
				if pawn.path.is_empty() or pawn.here.distance_to(pawn.path[-1])>.18:
					finish()
					return
				entry_offsets[role]=anchors[role].affine_inverse()*pawn.position
			elif pawn.position.distance_to(anchors[role].origin)>1.05:
				if not automatic:game.note("Approach blocked")
				finish()
				return
		for role in actors:
			var pawn=actors[role]
			exits[role]=pawn.transform
			pawn.transform=anchors[role]
			pawn.hand.hide()
			pawn.halt()
		if game.avoidance:game.spacing.refresh=0.
		enter_wardrobe()
		if animate_fixture:obj.node.hide()
		begin("nodes",doc.start)
		if requested:
			decisions=1
			var duration=0.
			if doc.asset=="activity_dance" or requested=="duet":duration=randf_range(8.,18.) if automatic else INF
			if not choose(requested,duration):finish()
		return
	if automatic and phase=="nodes" and not leaving:
		pause-=dt
		if pause<=0:
			decide()
			return
	if repeat_left>0:repeat_left=maxf(0.,repeat_left-dt)
	frame+=dt*beat.get("fps",24)*(2 if leaving else 1)
	if phase=="nodes":frame=fmod(frame,beat.frames)
	else:
		var events=beat.get("events",[])
		while next_event<events.size() and events[next_event].frame<=frame:
			event(events[next_event])
			next_event+=1
		if frame>=beat.frames-1 and repeat_left>0:
			frame=fmod(frame,beat.frames-1)
		elif frame>=beat.frames-1:
			for e in pending:
				match e.type:
					"give":leader.receive(e.id)
					"take":leader.take(e.id)
					"set_state":
						if game.world.objects.has(e.id):game.world.change(game.world.objects[e.id],e.value)
			pending.clear()
			for id in beat.get("consumes",[]):leader.take(id)
			if ticket and sequence and not leaving:
				begin("nodes",beat.to)
				return
			if ticket or purchase:
				if not leaving:game.orders.complete(self)
				finish()
				return
			for id in beat.get("gives",[]):
				if not automatic or not leader.stock().has(id):leader.receive(id)
			if beat.has("result"):game.world.change(obj,beat.result)
			if not leaving and leader.mind:game.behaviour.completed(leader,self,key)
			begin("nodes",beat.to)
			if requested and key==doc.start:
				finish()
				return
			if requested and key in ["resting","face_down"]:pause=randf_range(14.,38.)
			if leaving:exit_step()
			return
	sample()

func finish():
	if is_queued_for_deletion():return
	if saved_look:
		game.outfits.dress(leader,saved_look)
		saved_look={}
	if automatic and phase=="approach" and leader.mind and obj.f.has("id"):
		leader.mind.avoid[obj.f.id]=game.behaviour.elapsed+30.
	if ticket:game.orders.interrupted(ticket)
	if animate_fixture:obj.node.show()
	for role in actors:
		var p=actors[role]
		p.cooldown=randf_range(2.,6.)
		p.job=null
		p.halt()
		if exits.has(role):
			p.transform=exits[role]
			if game.avoidance:
				var site=game.spacing.nearby(game,p.here,p)
				if site!=p.here:p.position=game.world.ground(site)
		p.body.origin.transform=Transform3D.IDENTITY
		p.animate(0.,0.)
	game.spacing.refresh=0.
	game.sessions.erase(self)
	game.changed()
	hide()
	queue_free()

func decide():
	if scripted:
		pause=.4
		if sequence.is_empty() or not choose(sequence.pop_front()):cancel()
		return
	pause=randf_range(1.,4.)
	var opts=options()
	var ids=opts.keys().filter(func(id):return not opts[id][1])
	if not ids or decisions>=3 or (decisions>0 and key==doc.start):
		cancel()
		return
	# Try the activity before choosing an immediate exit from the seat or machine.
	if decisions==1 and ids.size()>1:
		var activities=ids.filter(func(id):return Graph.beat(doc,"actions",id,variant).to!=doc.start)
		if activities:ids=activities
	var id=ids.pick_random()
	decisions+=1
	var duration=0.
	if doc.asset=="massage_couch" and repeatable(id):
		duration=game.massage_duration
		decisions=3
	elif repeatable(id):duration=randf_range(5.,12.)
	choose(id,duration)

# Keep the shared seat graph unchanged for guests carrying bottles.
func fit_pint():
	if leader.held.get("asset")!="beer_pint" or not doc.actions.has("drink"):return
	var edge=Graph.beat(doc,"actions","drink",variant)
	if edge.get("consumes",[])!=["beer_bottle"]:return
	var clip=game.clip(leader.styles,"prop","beer_pint")
	if not clip:return
	doc=doc.duplicate(true)
	edge=Graph.beat(doc,"actions","drink",variant)
	edge.label="Drink pint"
	edge.requires=["beer_pint"]
	edge.consumes=["beer_pint"]
	var glass=clip.props[0].duplicate(true)
	for row in glass.keys:row[0]=roundi(row[0]*(edge.frames-1)/(clip.frames-1))
	glass.keys[0][8]=0
	glass.keys[-1][8]=0
	edge.props[doc.roles[0]]=[glass]
