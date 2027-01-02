extends RefCounted
## Walking routes stop at the deck. Only a deliberate swim uses the last
## stretch across the rim, with an unobstructed return along the same line.
const Plan=preload("res://plan.gd")
const Gear=preload("res://runtime/pool_gear.gd")
var lane={}
var phase=""
var waiting=false
var retry=0.
var splash=0.
var pause=0.
var elapsed=0.
var wet=false
var wading=false
var stomp=0.
var next_stomp=0.
var used_from=-1.
var swimmer
# Playing the clip of a ladder, steps or a diving board.
var gear
# A river or a lake, and everything there is to do in one. water/dip.gd has them from the bank until they are back on it.
var dip

var spray:MultiMeshInstance3D

static func deep(pool):
	return pool and (pool.get("natural",false) or (pool.filled and pool.basin_depth>1.38))

static func lanes(world):
	var result=Gear.lanes(world,deep)
	for basin in world.terrain.pools:
		var f=basin.feature
		if not deep(f):continue
		var poly=basin.polygon
		for i in poly.size():
			var a=poly[i-1]
			var b=poly[i]
			var n=a.direction_to(b).orthogonal()
			var count=clampi(floori(a.distance_to(b)/2.),1,16)
			for j in count:
				var edge=a.lerp(b,(j+.5)/count)
				if not Geometry2D.is_point_in_polygon(edge+n*.2,poly):n=-n
				var deck=world.routes.safe(edge-n*.56)
				if deck.distance_to(edge-n*.56)>.2 or absf(world.ground(deck).y-f.rim)>.14:continue
				var end=edge
				for k in range(1,65):
					var q=edge+n*(k*.25)
					if not Geometry2D.is_point_in_polygon(q,poly):break
					if k>=4 and Plan.inner_distance(poly,q)<.94:break
					end=q
				if edge.distance_to(end)>=2.:
					result.append({"pool":f,"deck":deck,"end":end})
	# Sample shoreline entries, retaining straight, obstacle-free return paths.
	var r=world.routes
	var claimed={}
	for cell in r.swim_cells:
		if cell.x%r.N!=2 and cell.y%r.N!=2:continue
		var level=r.swim_cells[cell]
		for step in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
			var shore=cell-step
			if not r.grid.is_in_boundsv(shore) or r.grid.is_point_solid(shore):continue
			var group=Vector2i((Vector2(cell)/(r.N*2.)).floor())
			if claimed.has(group):continue
			var deck=r.grid.get_point_position(shore)
			if absf(world.ground(deck).y-level)>.8:continue
			var count=0
			for k in range(1,21):
				if r.swim_cells.get(cell+step*k)!=level:break
				count=k
			if count<6:continue
			var end=r.grid.get_point_position(cell+step*(count-2))
			result.append({"pool":natural_pool(level),"deck":deck,"end":end})
			claimed[group]=true
			break
	# Only route to the last few dry cells. Each trip then uses the same
	# controlled outward / play / return phases as other natural water.
	if world.terrain.surf:
		for s in world.terrain.surf.shores:
			var n=clampi(floori(s.width/3.),1,48)
			var sea=natural_pool(world.terrain.surf.SEA)
			sea.id="beach_"+str(s.side)
			sea.name=Plan.WorldData.SIDES[s.side]+" beach"
			sea.beach=s.side
			sea.erase("bank")
			for j in n:
				var edge=s.start+s.along*(s.width*(j+.5)/n)
				if world.terrain.jetties.any(func(a):return a.side==s.side and absf((edge-a.foot).dot(a.along))<4.4):continue
				var cell=r.nearest(edge-s.out*.55,.22)
				if cell==r.INVALID or absf(world.ground(edge).y)>.25:continue
				var deck=r.grid.get_point_position(cell)
				if world.terrain.zone(deck) or world.terrain.pool_at(deck):continue
				if r.nearest(edge-s.out*.3,.16)==r.INVALID:continue
				var end=edge+s.out*(11.+j%5)
				result.append({"pool":sea,"deck":deck,"end":end})
	return result

static func natural_pool(level):
	return {"natural":true,"bank":true,"rim":level,"name":"Natural water","id":"water@"+str(level)}

func clear():
	if dip:dip.over_()
	if gear:
		var g=gear
		gear=null
		g.abandon()
	if used_from>=0. and lane:swimmer.game.usage.dried(swimmer,lane.pool,used_from)
	used_from=-1.
	if spray:spray.hide()
	phase=""
	waiting=false
	retry=0.
	lane={}
	splash=0.
	pause=0.
	stomp=0.
	elapsed=0.

func immersed(p):
	var terrain=p.game.world.terrain
	if terrain.zone(p.here)==2:return true
	var pool=terrain.pool_at(p.here)
	return deep(pool) and p.position.y<pool.rim-.95

func play(p):
	if p.job or p.action or not immersed(p):return false
	var clip=p.motions.splash
	if not clip:return false
	splash=float(clip.frames)/clip.fps
	p.clock=0.
	return true

func start(p,route):
	if phase or p.job or p.action or not deep(route.pool) or immersed(p):return false
	route=Gear.fancy(p.game,p,route)
	if route.has("gear") and not Gear.vacant(p.game,route,p):return false
	if p.game.avoidance and not p.game.spacing.vacant(p.game,route.deck,[p]):
		if route.pool.get("natural",false):return false
		route=exit_lane(p,route.pool)
		if not route:return false
	if not p.go(route.deck,.23,true):return false
	lane=route
	phase="approach"
	elapsed=0.
	return true

# Takeovers and manual steering may leave someone away from the entry line.
func exit_lane(p,pool=null,skip=null):
	var terrain=p.game.world.terrain
	if terrain.surf:
		var s=terrain.surf.shore_at(p.here)
		if s:
			var nearest=null
			for candidate in p.game.lanes:
				if candidate.pool.get("beach",-1)!=s.side:continue
				if p.game.avoidance and not p.game.spacing.vacant(p.game,candidate.deck,[p]):continue
				if not nearest or candidate.deck.distance_squared_to(p.here)<nearest.deck.distance_squared_to(p.here):nearest=candidate
			return nearest
	if not pool and terrain.zone(p.here)==2:
		# Search from the swimmer so disjoint ponds at one level cannot share exits.
		var r=p.game.world.routes
		var level=terrain.water[Plan.cell_key(Vector2i(p.here.floor()))]
		var start=Vector2i((p.here*r.N).floor())
		var closest=null
		var limit=160
		for i in 16:
			var dir=Vector2.RIGHT.rotated(i*TAU/16)
			for j in range(1,limit):
				var c=start+Vector2i((dir*j).round())
				if r.swim_cells.get(c)==level:continue
				if not r.grid.is_in_boundsv(c) or r.grid.is_point_solid(c):break
				var q=r.grid.get_point_position(c)
				if absf(p.game.world.ground(q).y-level)>.83:break
				if p.game.avoidance and not p.game.spacing.vacant(p.game,q,[p]):break
				closest={"pool":natural_pool(level),"deck":q,"end":p.here}
				limit=j
				break
		return closest
	if not pool:pool=terrain.pool_at(p.here)
	var best=null
	for candidate in p.game.lanes:
		if candidate.pool!=pool or is_same(candidate,skip) or Gear.board(candidate):continue
		if p.game.avoidance and not p.game.spacing.vacant(p.game,candidate.deck,[p]):continue
		if not best or out_cost(candidate,p.here)<out_cost(best,p.here):best=candidate
	return best

# Steps are worth a few strokes more than hauling yourself over the edge.
static func out_cost(way,at):return way.get("enter",way.deck).distance_to(at)-(3. if way.has("gear") else 0.)

func reroute(p,blocked=false):
	var best=exit_lane(p,null,lane if blocked else null)
	waiting=not best
	retry=.45
	if best:lane=best

func offshore(p):
	var surf=p.game.world.terrain.surf
	return surf and not surf.shore_at(p.here).is_empty() and p.game.world.terrain.jetty_at(p.here).is_empty()

func leave(p):
	if dip:
		if phase=="play":dip.come_in()
		else:p.halt()
		return
	if not immersed(p) and not offshore(p):return
	if p.game.afloat.fetch(p):return
	var best=exit_lane(p)
	if best:
		p.halt()
		lane=best
		phase="back"

func steer(p,dt):
	elapsed+=dt
	if not deep(lane.pool) or elapsed>95.:
		p.halt()
		return Vector2.ZERO
	if phase=="approach":
		if p.moving():return Vector2.ZERO
		if p.here.distance_to(lane.deck)>.25:
			clear()
			return Vector2.ZERO
		if lane.has("gear"):
			if not Gear.vacant(p.game,lane,p) or lane.get("user")!=null:
				waiting=elapsed<90.
				if not waiting:clear()
				return Vector2.ZERO
			waiting=false
			phase="in"
			elapsed=0.
			gear=Gear.new()
			gear.begin(p,lane,true)
		else:phase="play" if dip else "out"
		used_from=p.game.minutes
		p.game.usage.swam(p,lane.pool)
		swimmer=p
		if dip:return Vector2.ZERO
	if phase=="in":return Vector2.ZERO
	if phase=="out" and p.here.distance_to(lane.end)<.18:
		phase="play"
		pause=randf_range(3.,6.)
		play(p)
	if phase=="play":
		pause-=dt
		if p.chat and not p.chat.over:return Vector2.ZERO
		if pause>0:return Vector2.ZERO
		phase="back"
	if not p.game.avoidance:waiting=false
	if phase=="back" and p.game.avoidance:
		retry-=dt
		if retry<=0:
			retry=.45
			if waiting or not p.game.spacing.vacant(p.game,lane.deck,[p]):reroute(p)
		if waiting:return Vector2.ZERO
	if phase=="back" and lane.has("gear"):
		if p.here.distance_to(lane.enter)>.16:return p.here.direction_to(lane.enter)
		if lane.get("user")!=null:
			waiting=true
			return Vector2.ZERO
		phase="climb"
		gear=Gear.new()
		gear.begin(p,lane,false)
		return Vector2.ZERO
	if phase=="back" and p.here.distance_to(lane.deck)<.14 and (not lane.pool.get("natural",false) or p.game.world.terrain.zone(p.here)!=2):
		p.halt()
		p.cooldown=randf_range(2.,6.)
		return Vector2.ZERO
	var target=lane.end if phase=="out" else lane.deck
	return p.here.direction_to(target)

# The clip has them while they climb or dive. Walking and floating wait.
func carried(p,dt):
	if not gear:return false
	if gear.tick(dt):
		gear=null
		elapsed=0.
		if phase=="in":phase="out"
		else:
			p.halt()
			p.cooldown=randf_range(2.,6.)
	return true

func gait(p,dt,speed):
	var zone=p.game.world.terrain.zone(p.here)
	var shallow=zone==1
	if shallow!=wading:
		wading=shallow
		stomp=0.
		next_stomp=randf_range(3.,8.)
		if p==p.game.player:p.game.changed()
	if wading:
		stomp=maxf(0.,stomp-dt)
		next_stomp-=dt
		if speed>.09:stomp=0.
		elif next_stomp<=0 and p!=p.game.player and p.orders=="Explore" and not phase:
			kick(p)
	var now=zone==2 or (zone==0 and immersed(p))
	if now!=wet:
		wet=now
		if p==p.game.player:p.game.changed()
	if not wet:
		splash=0.
		return ""
	splash=maxf(0.,splash-dt)
	if splash>0:return "splash"
	return "swim" if speed>.12 else "tread"

func kick(p):
	if p.game.world.terrain.zone(p.here)!=1 or p.job or p.action or phase:return
	p.halt()
	stomp=1.
	next_stomp=randf_range(5.,12.)
	p.clock=0.

# Two arcs of droplets follow the upward strokes. Allocate one instanced
# mesh only on the first splash and use the same clock as the character.
func droplets(p,frame):
	if frame<10 or (frame>31 and frame<39) or frame>60:
		if spray:spray.hide()
		return
	if not spray:
		spray=MultiMeshInstance3D.new()
		spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bead=SphereMesh.new()
		bead.radial_segments=6
		bead.rings=3
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("bdefff")
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		bead.material=mat
		var mesh=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.mesh=bead
		mesh.instance_count=22
		spray.multimesh=mesh
		p.add_child(spray)
	spray.show()
	spray.position.y=p.body.origin.position.y+1.22*p.body.spec.scale
	if stomp>0:
		spray.position.y=p.game.world.terrain.depth(p.here)
		spray.position.x=-.12
		spray.position.z=.03
	else:
		spray.position.x=0.
		spray.position.z=0.
	var time=(frame-(39 if frame>=39 else 10))/24.
	for i in spray.multimesh.instance_count:
		var sign_x=1 if i%2 else -1
		var t=maxf(0.,time-(i%6)*.016)
		var height=(2.25+(i*3%11)*.14)*t-4.9*t*t
		var at=Vector3(sign_x*(.19+t*(.08+(i%7)*.12)),height,.32+t*(.39+(i%5)*.18))
		var size=(.023+.006*(i%4))*clampf(height*20,0,1)
		spray.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(size,size*1.47,size)),at))
