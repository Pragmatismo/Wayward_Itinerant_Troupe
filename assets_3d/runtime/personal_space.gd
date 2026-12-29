extends RefCounted
## Local steering only. No pedestrian is ever entered in the route grid.
const CELL=2.4
const SQUEEZE=2.
const BARGE=5.
var buckets={}
var refresh=0.

class State:
	var near=[]
	var radius=.35
	var center=Vector2.ZERO
	var blocked=0.
	var passing=""
	var burst=0.
	var side=1.
	var detour=0.
	var shove=Vector2.ZERO
	var recoil=0.
	var aside=null
	var cooldown=0.
	var decision=0.
	var steering=Vector2.ZERO
	var heading=Vector2.ZERO

	func reset():
		aside=null
		blocked=0.
		passing=""
		burst=0.
		detour=0.
		decision=0.
		side=1.

static func flat(v):
	return Vector2(v.x,v.z)

static func fixed(p):
	return p.mind.get("visit",{}).get("phase")=="use" or p.action or (p.job and p.job.phase!="approach")

# "occupancy" already means exclusive/shared equipment in CAJ.
static func profile(p):
	if p.action:return p.action.get("personal_space",{})
	var s=p.job
	if not s:return {}
	if s.phase!="approach":
		if s.beat.has("personal_space"):return s.beat.personal_space
		if s.phase=="actions":
			var start=s.doc.nodes[s.beat.from].get("personal_space",{})
			var end=s.doc.nodes[s.beat.to].get("personal_space",{})
			if start.get("step_over",false) and end.get("step_over",false):return start
			if s.beat.from==s.beat.to and start:return start
	return s.doc.get("personal_space",{})

static func center(p):
	if fixed(p):
		return flat(p.body.rig.to_global(p.Attach.joint(p.body.rig,"hips").origin))
	return p.here

static func radius(p):
	if p.swim.wet:return .45
	if not fixed(p):return .30 if p.moving() or p.velocity.length_squared()>.1 else .35
	var cfg=profile(p)
	if cfg.get("step_over",false) or (cfg.has("step_over_frame") and p.clock>=cfg.step_over_frame):return 0.
	var seated=p.job and p.job.doc.get("seat_entry",false)
	return clampf(cfg.get("radius",.25 if seated else .36),0.,.85)

# Reservations are derived from live jobs/orders. Cancel, takeover and travel
# therefore cannot leave a stale reservation. Only queried at planning time.
func vacant(game,q,ignore,r=.29):
	if game.pastimes.parties and game.pastimes.claimed(q,ignore,r):return false
	for a in game.people:
		if a.floor_id!=game.map_id or a in ignore:continue
		var cfg=profile(a)
		var size=maxf(.25,cfg.placement if cfg.has("placement") else radius(a))
		if center(a).distance_squared_to(q)<(r+size)*(r+size):return false
		if a.space.aside!=null and a.space.aside.distance_to(q)<r+.3:return false
		if a.moving() and a.path[-1].distance_squared_to(q)<(r+.28)*(r+.28):return false
		if a.swim.phase=="back" and a.swim.lane.deck.distance_to(q)<r+.3:return false
		if a.job:
			var s=a.job
			var role=s.actors.find_key(a)
			var anchor=s.anchors[role]
			if s.phase=="approach" and flat(anchor.origin).distance_to(q)<r+size:return false
			if s.exits.has(role) and flat(s.exits[role].origin).distance_to(q)<r+.24:return false
			var length=cfg.get("length",0.)
			if length>0:
				var end=flat(anchor*Vector3(0,0,length))
				if Geometry2D.get_closest_point_to_segment(q,flat(anchor.origin),end).distance_to(q)<r+size:return false
	return true

func clear_patch(game,tr,cast,length,r):
	for i in range(ceili(length/.32)+1):
		if not vacant(game,flat(tr*Vector3(0,0,minf(i*.32,length))),cast,r):return false
	return true

static func walkable(routes,q):
	var c=Vector2i((q*routes.N).floor())
	return routes.grid.is_in_boundsv(c) and not routes.grid.is_point_solid(c)

static func clear_line(routes,a,b):
	var n=maxi(1,ceili(a.distance_to(b)/.1))
	for i in range(1,n+1):
		if not walkable(routes,a.lerp(b,float(i)/n)):return false
	return true

func nearby(game,q,p,force_move=false):
	if not force_move and vacant(game,q,[p]):return q
	for ring in [ .65,1.,1.4,1.9 ]:
		for i in 12:
			var at=q+Vector2.RIGHT.rotated(i*TAU/12)*ring
			if clear_line(game.world.routes,q,at) and vacant(game,at,[p]):return at
	return q

# A guest may still be standing at a fixture after using it. Give them
# a short walk to a free spot when the next customer actually arrives.
func make_room(game,q,cast):
	for a in game.people:
		if a==game.player or fixed(a) or a.floor_id!=game.map_id or a in cast or a.job or a.action or a.swim.phase or a.moving():continue
		if a.here.distance_to(q)>.6 or a.swim.wet or a.space.aside!=null:continue
		var at=nearby(game,a.here,a,true)
		if at.distance_to(q)>.6:a.space.aside=at

func tick(cast,dt):
	refresh-=dt
	if refresh>0:return
	refresh=.1
	buckets.clear()
	for p in cast:
		var s=p.space
		s.center=center(p)
		s.radius=radius(p)
		s.near.clear()
		s.decision=0.
		if s.radius<=0:continue
		var key=Vector2i((s.center/CELL).floor())
		if not buckets.has(key):buckets[key]=[]
		buckets[key].append(p)
	for p in cast:
		if fixed(p):continue
		var key=Vector2i((p.here/CELL).floor())
		for y in range(-1,2):
			for x in range(-1,2):
				var cell=key+Vector2i(x,y)
				if not buckets.has(cell):continue
				for a in buckets[cell]:
					if a==p or (p.job and p.job==a.job) or p.game.romance.hands.linked(p,a):continue
					if p.job and a.job and a.job.obj.node==p.job.obj.node and p.job.doc.get("seat_entry",false):continue
					if a.space.center.distance_squared_to(p.here)<CELL*CELL:p.space.near.append(a)

# A* emits points at 20 cm intervals. Rejoin ahead of a detour instead
# of turning back to touch each skipped point. Never cut across solid cells.
func rejoin(p):
	for i in range(mini(p.path.size()-1,p.step+8),p.step,-1):
		if p.here.distance_squared_to(p.path[i])>1.65:continue
		if clear_line(p.game.world.routes,p.here,p.path[i]):
			p.step=i
			return

static func offset(p,a):
	return (a.space.center if fixed(a) else a.here)-p.here

func room(p,dir,reach,scale):
	for a in p.space.near:
		var delta=offset(p,a)
		var along=dir.dot(delta)
		if along<=0:continue
		var r=(p.space.radius+a.space.radius)*scale
		if (delta-dir*minf(along,reach)).length_squared()<r*r:return false
	return true

func side_clear(p,dir):
	var q=p.here+dir*.38
	if p.swim.wet and p.game.world.terrain.zone(p.here)==2:return p.game.world.terrain.zone(q)==2
	if p.swim.wet:return p.game.world.terrain.pool_at(q)==p.game.world.terrain.pool_at(p.here)
	return clear_line(p.game.world.routes,p.here,q)

# Replace this choice with a character trait when games supply temperament.
func impatient(_p):
	return randf()<.5

func nudge(a,shift):
	if a==a.game.player or fixed(a) or a.swim.wet or a.mind.get("visit",{}).get("phase")=="exit":return
	for delta in [shift,-shift,shift*.5,-shift*.5]:
		var q=a.here+delta
		if not clear_line(a.game.world.routes,a.here,q) or not a.game.available_ground(q):continue
		if not vacant(a.game,q,[a],.08):continue
		a.move_and_collide(Vector3(delta.x,0,delta.y))
		a.space.detour=.7
		return

func shove(p,dir):
	for a in p.space.near:
		if fixed(a) or a.space.cooldown>0 or a.swim.wet:continue
		var d=offset(p,a)
		if d.length()>.79 or d.dot(dir)<-.08:continue
		var side=dir.orthogonal()
		if side.dot(d)<0:side=-side
		var shift=side*.23+dir*.11
		if not clear_line(p.game.world.routes,a.here,a.here+shift):shift=dir*.08
		nudge(a,shift*(1.6 if p.stuck>=8. else 1.))
		a.space.shove=shift
		a.space.recoil=.52
		a.space.cooldown=.85

func react(p,dt):
	var s=p.space
	s.cooldown=maxf(0,s.cooldown-dt)
	if s.recoil<=0:return
	# Add a short visual recoil on top of the collision-checked step.
	s.recoil=maxf(0,s.recoil-dt)
	var t=1.-s.recoil/.52
	var wave=smoothstep(0,.22,t)*(1.-smoothstep(.22,1.,t))
	var shift=s.shove.rotated(p.rotation.y)*wave
	p.body.origin.position.x=shift.x
	p.body.origin.position.z=shift.y
	p.body.origin.rotation.z=-shift.x*.48

func separate(p):
	var away=Vector2.ZERO
	for a in p.space.near:
		var d=offset(p,a)
		var gap=.48-d.length()
		if gap<=0 or a.space.burst>0:continue
		var dir=-d.normalized() if d else Vector2.RIGHT*(1 if p.get_instance_id()>a.get_instance_id() else -1)
		away+=dir*minf(.78,gap*4)
	if away and side_clear(p,away.normalized()):return away.limit_length(.8)
	return Vector2.ZERO

func steer(p,v,dt):
	var s=p.space
	if fixed(p):return v
	if p.stuck>=11.:return v
	if v and p.mind.get("visit",{}).get("phase")=="exit":
		shove(p,v.normalized())
		return v
	s.detour=maxf(0.,s.detour-dt)
	if s.aside!=null:
		if v or p.here.distance_to(s.aside)<.07 or not clear_line(p.game.world.routes,p.here,s.aside):
			s.aside=null
		else:return p.here.direction_to(s.aside)*1.1
	if not s.near:
		s.decision=0.
		s.blocked=0.
		s.passing=""
		s.burst=0.
		return v
	if not v:
		if s.blocked>0 or s.detour>0:s.reset()
		return Vector2.ZERO if p.swim.phase or p.action else separate(p)
	var dir=v.normalized()
	s.decision-=dt
	if s.burst>0:
		s.burst-=dt
		shove(p,dir)
		if s.burst<=0:s.reset()
		return dir*maxf(2.85,v.length()*1.25)
	if s.decision>0 and dir.dot(s.heading)>.96:
		if s.blocked>0:s.blocked+=dt
		return s.steering*v.length()
	s.decision=.09
	s.heading=dir
	s.steering=dir
	var reach=1.05
	if p.moving():reach=minf(reach,p.here.distance_to(p.path[-1]))
	if room(p,dir,reach,1.):
		s.blocked=0.
		s.passing=""
		s.side=1.
		return v
	if s.blocked==0:s.passing="impatient" if impatient(p) else "polite"
	s.blocked+=dt
	s.detour=.75
	var squeeze=s.blocked>=SQUEEZE
	if s.blocked>=BARGE or (squeeze and s.passing=="impatient"):
		s.burst=.52
		shove(p,dir)
		return dir*maxf(2.85,v.length()*1.25)
	var scale=.54 if squeeze else 1.
	for angle in [0.,.46,.88,1.32,1.62]:
		for side in [s.side,-s.side]:
			var test=dir.rotated(angle*side)
			if not room(p,test,reach,scale):continue
			if angle and not side_clear(p,test):continue
			s.side=side
			s.steering=test*(.48 if squeeze else .94)
			return s.steering*v.length()
	# Close the gap in a narrow corridor before waiting. A walker should
	# not stop a full look-ahead distance away from a queue.
	if room(p,dir,.13,scale):
		s.steering=dir*(.48 if squeeze else .72)
	else:s.steering=Vector2.ZERO
	return s.steering*v.length()
