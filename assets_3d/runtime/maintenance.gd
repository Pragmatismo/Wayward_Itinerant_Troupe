extends RefCounted
## Maintenance operations for any job. The graph controls order, repetition,
## delivery and the choice between taking a trolley and carrying dishes.
const Plan=preload("res://plan.gd")
const Idle=preload("res://runtime/staff_idle.gd")
const RADIUS=6.
const KITCHEN=["cook","carry_out","clear_old"]
const TOOLS=["repair","stow","away","errand"]
var g
var rounds={}

func enter(game):
	g=game
	for p in rounds.keys():cancel(p)

func cancel(p,completed=false):
	if not rounds.has(p):
		if is_instance_valid(p):p.work_gear=""
		return
	var r=rounds[p]
	release(r)
	if is_instance_valid(r.cart):r.cart.queue_free()
	rounds.erase(p)
	if not is_instance_valid(p):return
	if r.has("goods"):g.shop.put_down(p,r)
	if r.has("dish") or r.get("plates",[]):g.kitchen.round_over(p,r)
	if not completed or p.work_gear!="cleaning_cart":p.work_gear=""
	if r.get("verb","") in TOOLS:g.repairs.over(p,completed)
	if p.action.get("maintenance",false):p.action={}
	if p.mind.get("flow") and p.mind.flow.goal=="Maintain":p.mind.erase("flow")

func release(r):
	if r.target:r.target.claim=0
	r.target={}

func update():
	for p in rounds.keys():
		if not is_instance_valid(p) or p==g.player or p.orders!="Explore" or not g.orders.has_shift(p) or not p.mind.has("flow") or p.order:
			cancel(p)

func inside(p,at):
	var s=p.mind.shift
	return not s.area or (s.floor==g.map_id and Plan.level(g.world.plan,s.area,at)>0)

func available(row):
	return not row.get("claim",0) and row.get("blocked",0.)<=g.behaviour.elapsed

func dirty_bins(p):
	return g.mess.bins.filter(func(o):return is_instance_valid(o.node) and o.fill_stage>0 and available(o) and inside(p,o.at))

func candidates(p,verb):
	var m=g.mess
	var base=rounds.get(p,{}).get("base",p.here)
	var radius=rounds.get(p,{}).get("radius",RADIUS)
	var pool=[]
	match verb:
		"wash":pool=m.sinks.filter(func(o):return is_instance_valid(o.node) and not g.orders.busy(o))
		"empty":pool=dirty_bins(p).filter(func(o):return base.distance_to(o.at)<=radius)
		"station","collect","mop","dishes":
			var local=verb in ["collect","mop"]
			var list=m.near(m.buckets,base,radius) if local else m.items.values()
			for row in list:
				if not available(row) or not inside(p,row.at):continue
				if verb=="dishes" and row.kind not in m.DISHES:continue
				if verb=="mop" and row.kind not in m.WET:continue
				if verb=="collect" and row.kind in m.WET:continue
				pool.append(row)
			if verb=="station":pool.append_array(dirty_bins(p))
	return pool

func possible(p,verb,node={}):
	if verb in TOOLS:return g.repairs.possible(p,node)
	if verb=="television":return not g.telly.choice(p).is_empty()
	if verb=="dishes":
		return (p.mind.get("tray_count",0)>0 or not candidates(p,verb).is_empty()) and not candidates(p,"wash").is_empty()
	if verb=="station":return not candidates(p,verb).is_empty()
	if verb=="restock":return g.shop.can_restock(p)
	if verb in KITCHEN:return g.kitchen.round_possible(p,verb)
	if verb=="collect":return g.mess.items.values().any(func(row):return available(row) and row.kind not in g.mess.WET and inside(p,row.at))
	if verb in ["escort","check_in","checkout","chase"]:return false
	if verb=="conversation":return Idle.neighbour(g,p)!=null
	return true

func begin(p,node):
	var verb=node.arg
	if not p.mind.get("shift"):return false
	p.work_gear=""
	if not rounds.has(p):
		rounds[p]={"until":g.behaviour.elapsed+150.,"radius":RADIUS,"base":p.here,"cart":null,"target":{},"phase":"","tool":""}
	var r=rounds[p]
	if verb=="station":r.radius=clampf(node.get("radius",RADIUS),2.,20.)
	if verb in ["collect","mop","empty","dishes"] and g.behaviour.elapsed>=r.until:return false
	if verb=="return" and r.cart and g.behaviour.elapsed<r.until:
		for retry in ["collect","empty","mop"]:
			if candidates(p,retry) and begin(p,{"arg":retry}):
				r.repeat_return=true
				return true
	r.verb=verb
	r.phase=""
	if verb in TOOLS:
		r.node=node
		return g.repairs.begin(p,r)
	if verb=="television":return g.telly.begin(p,r)
	if verb=="restock":return g.shop.fetch(p,r)
	if verb in KITCHEN:return g.kitchen.round_begin(p,r)
	if verb=="collect" and node.has("radius") and not r.cart:r.radius=clampf(node.radius,2.,60.)
	if verb in Idle.VERBS:
		if g.delivery.waiting and Idle.request(g,p,"luggage","escort"):return false
		var seating=Idle.new()
		if seating.start(g,p,verb):
			r.phase="seated"
			return true
		if seating.reception:
			r.phase="desk_wait"
			r.retry=g.behaviour.elapsed+3.
			p.mind.why="Waiting for a free chair facing a lobby desk in the team zone"
			return true
		r.phase="idle"
		var at=g.delivery.idle_site(g,p)
		return walk(p,at,.55)
	if verb=="return":
		if not r.cart:return false
		r.phase="retrieve"
		return walk(p,r.base,.42)
	if verb=="patrol":
		for i in 16:
			var q=g.world.routes.safe(p.here+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(2.,6.))
			if not inside(p,q) or not p.go(q,.32,true):continue
			if Array(p.path).any(func(point):return not inside(p,point)):
				p.halt()
				continue
			p.work_gear="cleaning_cart"
			r.phase="patrol"
			return true
		return false
	if verb=="dishes" and not p.mind.get("tray_count",0) and not candidates(p,"wash"):return false
	if verb=="wash" and not p.mind.get("tray_count",0):return false
	var options=candidates(p,verb)
	if not options:return false
	# Only washing may use an out-of-team fixture. Favour an in-zone sink.
	var scored=[]
	var density={}
	for o in options:
		var cost=p.here.distance_to(o.at)
		if verb=="station":
			var cell=g.mess.cell(o.at)
			if not density.has(cell):
				density[cell]=mini(12,g.mess.near(g.mess.buckets,o.at,r.radius).size())
			cost-=density[cell]*1.5
		var area=p.mind.shift.area
		if area:cost-=2.*Plan.level(g.world.plan,area,o.at)
		if verb=="wash" and not inside(p,o.at):cost+=40
		if verb=="station" and o.get("fill_stage",100)<50:cost+=8.
		if verb=="station" and o.get("fill_stage",0)>=90:cost-=5.
		scored.append([cost,o])
	scored.sort_custom(func(a,b):return a[0]<b[0])
	for pair in scored:
		var target=pair[1]
		if verb=="wash" and not available(target):continue
		r.target=target
		target.claim=p.get_instance_id()
		if verb=="station":
			p.work_gear="cleaning_cart"
			r.phase="push"
			if walk(p,target.at,1.6):return true
		elif verb=="mop" and r.cart and r.tool!="floor_mop":
			r.phase="get_mop"
			if walk(p,r.base,.42):return true
		elif approach(p,r):return true
		target.blocked=g.behaviour.elapsed+25.
		release(r)
	return false

func walk(p,to,tolerance):
	return p.here.distance_to(to)<.35 or p.go(to,tolerance,true)

func approach(p,r):
	r.phase="approach"
	match r.verb:
		"empty","collect":r.tool="black_bag"
		"mop":r.tool="floor_mop"
		"wash","dishes":r.tool="dirty_tray" if p.mind.get("tray_count",0) else ""
	p.work_gear=r.tool
	var delta=r.target.at.direction_to(p.here)
	if not delta:delta=Vector2.DOWN
	var q=r.target.at+delta*.52
	if p.here.distance_to(r.target.at)<.75:return true
	if not p.go(q,1.05,true):return false
	# A wall can separate two nearby rooms. Do not follow a huge detour
	# away from a parked trolley for an apparently local item.
	if r.cart:
		for point in p.path:
			if point.distance_to(r.base)>r.radius+1.5:
				p.halt()
				return false
	return true

# Check the wall layer once on arrival rather than reaching through a
# partition for a nearby glass or a bin in the next cubicle.
func clear_reach(p,row):
	var start=p.position+Vector3.UP*.7
	var end=Vector3(row.at.x,start.y,row.at.y)
	if start.distance_to(end)<.05:return true
	var ray=PhysicsRayQueryParameters3D.create(start,end,4)
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func play(p,r):
	var row=r.target
	var clip="pick_litter"
	match r.verb:
		"empty":clip="empty_bin"
		"wash":clip="wash_tray"
		"mop":clip="mop_spill"
		_:
			if row.height>.2:clip="clear_high" if row.height>1.4 else "clear_surface"
			if r.verb=="dishes":clip="tray_"+clip
	var data=g.clip(p.styles,"prop",clip)
	if not data:return false
	var delta=row.at-p.here
	if delta:p.rotation.y=atan2(delta.x,delta.y)
	p.action=data.duplicate()
	p.action.maintenance=true
	p.clock=0.
	r.phase="animate"
	return true

func commit(p,r):
	var row=r.target
	var title=""
	match r.verb:
		"empty":
			g.mess.clear_bin(row)
			title="Bins emptied"
		"wash":
			p.mind.tray_count=0
			title="Trays washed"
		_:
			if r.verb=="dishes":p.mind.tray_count=p.mind.get("tray_count",0)+1
			title={"Dirty plate":"Plates cleared","Pint":"Glasses cleared","Wine":"Glasses cleared","Spill":"Spills mopped","Footprints":"Footprints mopped"}.get(row.kind,"Litter collected")
			g.mess.remove(row)
	g.shifts.record(g,p,"Routine",title)
	g.behaviour.log_event(p,title)

# Re-enter after navigation or a motion has finished. Null means still busy.
func resume(p):
	if not rounds.has(p):return false
	var r=rounds[p]
	var ok=false
	if r.verb in TOOLS:return g.repairs.step(p,r)
	if r.verb=="television":return g.telly.step(p,r)
	if r.verb=="restock":return g.shop.fetching(p,r)
	if r.verb in KITCHEN:return g.kitchen.round_step(p,r)
	if r.target and (not is_instance_valid(r.target.node) or r.target.node.is_queued_for_deletion()):
		release(r)
		return false
	match r.phase:
		"desk_wait":
			if g.behaviour.elapsed>=r.retry:
				r.retry=g.behaviour.elapsed+3.
				if Idle.new().start(g,p,r.verb):r.phase="seated"
			return null
		"idle":
			if g.delivery.waiting:return true
			if r.verb!="loiter":
				r.phase="seated"
				return null if Idle.new().sit_on_floor(g,p,r.verb) else false
			r.phase="break"
			r.until=g.minutes+30.
			g.shifts.record(g,p,"Idle","Loiter")
			return null
		"break":
			if g.minutes<r.until and not g.delivery.waiting and not p.mind.needs:return null
			ok=true
		"seated":
			ok=true
		"patrol":
			ok=true
			g.shifts.record(g,p,"Idle","Patrols")
		"push":
			if p.here.distance_to(r.target.at)<1.85:
				r.base=p.here
				r.cart=g.mess.mesh(g.world,"cleaning_cart",g.world.ground(p.here)+p.basis.z*.885)
				r.cart.rotation.y=p.rotation.y
				ok=true
		"retrieve":
			ok=p.here.distance_to(r.base)<.85
			r.cart.queue_free()
			r.cart=null
		"get_mop":
			if p.here.distance_to(r.base)<.85 and approach(p,r):return null
		"approach":
			if p.here.distance_to(r.target.at)<1.55 and clear_reach(p,r.target) and play(p,r):return null
		"animate":
			if r.verb in ["collect","dishes","mop"]:
				for nearby in g.mess.near(g.mess.buckets,p.here,1.45):
					if not available(nearby) or not inside(p,nearby.at):continue
					if r.cart and nearby.at.distance_to(r.base)>r.radius:continue
					if (nearby.kind in g.mess.WET)!=(r.verb=="mop"):continue
					if r.verb=="dishes" and nearby.kind not in g.mess.DISHES:continue
					if clear_reach(p,nearby):commit(p,{"target":nearby,"verb":r.verb})
			commit(p,r)
			ok=true
	if not ok and r.target:r.target.blocked=g.behaviour.elapsed+20.
	release(r)
	if r.get("repeat_return",false):
		r.repeat_return=false
		return null if begin(p,{"arg":"return"}) else false
	p.work_gear="cleaning_cart" if ok and r.phase in ["patrol","retrieve"] else ""
	return ok
