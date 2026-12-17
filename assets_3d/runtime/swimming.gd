extends RefCounted
## Walking routes stop at the deck. Only a deliberate swim uses the last
## stretch across the rim, with an unobstructed return along the same line.
const Plan=preload("res://plan.gd")
var lane={}
var phase=""
var waiting=false
var retry=0.
var splash=0.
var pause=0.
var elapsed=0.
var wet=false
var spray:MultiMeshInstance3D

static func deep(pool):
	return pool and pool.filled and pool.basin_depth>1.38

static func lanes(world):
	var result=[]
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
	return result

func clear():
	if spray:spray.hide()
	phase=""
	waiting=false
	retry=0.
	lane={}
	splash=0.
	pause=0.
	elapsed=0.

func immersed(p):
	var pool=p.game.world.terrain.pool_at(p.here)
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
	if p.game.avoidance and not p.game.spacing.vacant(p.game,route.deck,[p]):
		route=exit_lane(p,route.pool)
		if not route:return false
	if not p.go(route.deck,.23,true):return false
	lane=route
	phase="approach"
	elapsed=0.
	return true

# Takeovers and manual steering may leave someone away from the entry line.
func exit_lane(p,pool=null,skip=null):
	if not pool:pool=p.game.world.terrain.pool_at(p.here)
	var best=null
	for candidate in p.game.lanes:
		if candidate.pool!=pool or is_same(candidate,skip):continue
		if p.game.avoidance and not p.game.spacing.vacant(p.game,candidate.deck,[p]):continue
		if not best or candidate.deck.distance_to(p.here)<best.deck.distance_to(p.here):best=candidate
	return best

func reroute(p,blocked=false):
	var best=exit_lane(p,null,lane if blocked else null)
	waiting=not best
	retry=.45
	if best:lane=best

func leave(p):
	if not immersed(p):return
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
		phase="out"
	if phase=="out" and p.here.distance_to(lane.end)<.18:
		phase="play"
		pause=randf_range(3.,6.)
		play(p)
	if phase=="play":
		pause-=dt
		if pause>0:return Vector2.ZERO
		phase="back"
	if not p.game.avoidance:waiting=false
	if phase=="back" and p.game.avoidance:
		retry-=dt
		if retry<=0:
			retry=.45
			if waiting or not p.game.spacing.vacant(p.game,lane.deck,[p]):reroute(p)
		if waiting:return Vector2.ZERO
	if phase=="back" and p.here.distance_to(lane.deck)<.14:
		p.halt()
		p.cooldown=randf_range(2.,6.)
		return Vector2.ZERO
	var target=lane.end if phase=="out" else lane.deck
	return p.here.direction_to(target)

func gait(p,dt,speed):
	var now=immersed(p)
	if now!=wet:
		wet=now
		if p==p.game.player:p.game.changed()
	if not wet:
		splash=0.
		return ""
	splash=maxf(0.,splash-dt)
	if splash>0:return "splash"
	return "swim" if speed>.12 else "tread"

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
	var time=(frame-(39 if frame>=39 else 10))/24.
	for i in spray.multimesh.instance_count:
		var sign_x=1 if i%2 else -1
		var t=maxf(0.,time-(i%6)*.016)
		var height=(2.25+(i*3%11)*.14)*t-4.9*t*t
		var at=Vector3(sign_x*(.19+t*(.08+(i%7)*.12)),height,.32+t*(.39+(i%5)*.18))
		var size=(.023+.006*(i%4))*clampf(height*20,0,1)
		spray.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(size,size*1.47,size)),at))
