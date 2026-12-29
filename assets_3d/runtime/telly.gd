extends RefCounted
## Televisions, and who can see them. A television is anything tagged as one that can be Off.
const Session=preload("res://runtime/session.gd")
const Cat=preload("res://catalog.gd")
var g
var sets:=[]
var fresh:=-INF
var wait:=0.
var count:={"on":0,"off":0,"watched":0}

func enter(game):
	g=game
	sets.clear()
	fresh=-INF

func all()->Array:
	if fresh<g.behaviour.elapsed-8. or fresh>g.behaviour.elapsed:
		fresh=g.behaviour.elapsed
		sets=g.world.objects.values().filter(func(o):
			var kit:Dictionary=Cat.entries.get(o.f.get("model",""),{})
			return "television" in kit.get("tags",[]) and kit.get("variants",{}).get(o.f.get("variant",""),{}).has("Off"))
	return sets.filter(func(o):return is_instance_valid(o.node))

static func on(tv)->bool:return tv.f.get("state","Off")!="Off"
static func flat(v:Vector3)->Vector2:return Vector2(v.x,v.z)
static func ahead(tr:Transform3D)->Vector2:return flat(tr.basis.z).normalized()

# 0 for somebody who cannot see it, up to about 3 for straight in front.
func view(tv,at:Vector2,way:Vector2)->float:
	var screen:=flat(tv.node.global_position)
	var gap:=screen-at
	var far:=gap.length()
	if far<.8 or far>2.8+tv.node.mesh.get_aabb().size.x*3.4:return 0.
	var front:=ahead(tv.node.global_transform).dot(-gap/far)
	var facing:=way.dot(gap/far)
	if front<.42 or facing<.5:return 0.
	var from:=Vector3(at.x,g.world.ground(at).y+1.15,at.y)
	var ray:=PhysicsRayQueryParameters3D.create(from,tv.node.global_position+tv.node.global_basis.z*.35+Vector3.UP*.3,4)
	if not g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return 0.
	return facing*2.+front-far*.12

# What somebody in this seat would be looking at.
func showing(s):
	var tr:Transform3D=s.anchors.values()[0]
	var best=null
	var most:=0.
	for tv in all():
		if not on(tv):continue
		var v:=view(tv,flat(tr.origin),ahead(tr))
		if v>most:
			most=v
			best=tv
	return best

# The best free seat in front of a set they may use.
func choice(p)->Dictionary:
	var best:={}
	var most:=0.
	for tv in all():
		if g.shifts.strength(g,p,tv)<=0 or p.mind.avoid.get(tv.f.id,0.)>g.behaviour.elapsed:continue
		var near:=flat(tv.node.global_position)
		for o in g.active_objects:
			if o.at.distance_to(near)>7. or g.shifts.strength(g,p,o)<=0 or p.mind.avoid.get(o.f.id,0.)>g.behaviour.elapsed:continue
			var doc:Dictionary=g.graph_for(p,o)
			if not doc or not doc.nodes.has("seated") or not doc.actions.has("watch_tv"):continue
			for slot in doc.slots:
				if g.sessions.any(func(s):return s.obj.node==o.node and (s.slot==slot or doc.occupancy!="single") and s.leader!=p):continue
				var tr:Transform3D=Session.anchor(o,doc,slot,doc.roles[0])
				var v:=view(tv,flat(tr.origin),ahead(tr))
				if v<=0.:continue
				v+=(.6 if on(tv) else 0.)-p.here.distance_to(o.at)*.03+(.4 if "sofa" in o.f.model or "armchair" in o.f.model else 0.)
				if v>most:
					most=v
					best={"tv":tv,"seat":o,"slot":slot,"anchor":tr}
	return best

func audience(tv,but=null)->bool:
	return g.sessions.any(func(s):return s.leader!=but and s.phase!="approach" and s.beat and s.beat.get("needs_tv",false) and is_same(showing(s),tv))

func turn(tv,value:String):
	if g.world.change(tv,value):count["off" if value=="Off" else "on"]+=1

# --- A sit down in front of it ----------------------------------------------
# On, sit, watch, get up, off. Each is a separate thing they walk over and do.

func begin(p,r:Dictionary)->bool:
	r.view=choice(p)
	r.needs=p.mind.needs.keys()
	if r.view.is_empty():return false
	if on(r.view.tv):return sit(p,r)
	return press(p,r,"turn_on","switch_on") or sit(p,r)

func press(p,r:Dictionary,action:String,phase:String)->bool:
	var doc:Dictionary=g.graph_for(p,r.view.tv)
	if not doc or not doc.actions.has(action) or not g.interact(p,r.view.tv,"",true):return false
	p.job.scripted=true
	p.job.sequence=[action]
	r.phase=phase
	p.mind.why=doc.actions[action].label
	return true

func sit(p,r:Dictionary)->bool:
	r.phase="watching"
	if not g.interact(p,r.view.seat,r.view.slot,true):return false
	# Out of reach of the button, so there must be a remote down the side of the cushion.
	var viewer:=Viewer.new()
	viewer.tv=r.view.tv
	viewer.old_needs=p.mind.needs.keys()
	viewer.routine_due=p.mind.shift.next if p.mind.has("shift") else INF
	p.job.staff_idle=viewer
	p.mind.why="Watching television"
	return true

func step(p,r:Dictionary):
	match r.phase:
		"switch_on":return null if sit(p,r) else false
		"watching":
			var tv=r.view.tv
			if not is_instance_valid(tv.node) or not on(tv) or audience(tv,p):return true
			# Some calls cannot wait for the switch.
			if p.mind.needs.keys().any(func(n):return n not in r.needs):return true
			if press(p,r,"turn_off","switch_off"):return null
			turn(tv,"Off")
			return true
		"switch_off":
			# Could not get to it.
			if on(r.view.tv):turn(r.view.tv,"Off")
			return true
	return false

# Eyes on the screen, for anybody watching.
func tick(dt:float):
	wait-=dt
	if wait>0.:return
	wait=.4
	for s in g.sessions:
		if s.phase!="actions" or not s.beat.get("needs_tv",false) or not s.leader.mind:continue
		var tv=showing(s)
		if tv==null:
			s.repeat_left=0.
			continue
		s.leader.mind.gaze={"at":flat(tv.node.global_position),"until":g.minutes+1.}

class Viewer extends "res://runtime/staff_idle.gd":
	var tv
	var seen:=0
	# Hungry already, and nowhere here to eat. They may as well see the end of this.
	var old_needs:=[]
	func decide(s):
		var g=s.game
		if closing or s.key==s.doc.start and seen>0:
			s.cancel()
			return
		if s.key==s.doc.start:
			seen=1
			if not s.choose("sit"):s.finish()
			return
		if not is_instance_valid(tv.node):
			s.cancel()
			return
		if g.telly.showing(s)==null:
			# Somebody has turned it off, or the button was out of reach.
			if seen>1:
				s.cancel()
				return
			g.telly.turn(tv,"News")
		var verb:String=["watch_tv","watch_tv","watch_tv","laugh_at_tv","tell_the_tv"].pick_random()
		if seen<2 or verb==previous:verb="watch_tv"
		if seen<2:g.telly.count.watched+=1
		seen+=1
		previous=verb
		var span:Array=s.doc.actions[verb].get("repeat_seconds",[])
		if not s.choose(verb,randf_range(span[0],span[1]) if span else 0.):s.cancel()
		s.leader.mind.why="Watching television"
	func update(s)->bool:
		if s.leaving:return false
		var g=s.game
		var p=s.leader
		if not g.orders.has_shift(p) or p.mind.has("pending_duty") or p==g.player or p.orders!="Explore" or not p.mind.has("flow") or p.mind.needs.keys().any(func(n):return n not in old_needs) or g.behaviour.elapsed>=routine_due:closing=true
		if closing and s.phase=="approach":
			s.finish()
			return true
		if closing and s.phase=="actions" and s.beat.get("needs_tv",false):
			s.repeat_left=0.
			s.rate=3. if s.frame<s.beat.get("loop_end",s.beat.frames-1) else 1.
		return false
