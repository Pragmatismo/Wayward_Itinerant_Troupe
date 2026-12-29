extends RefCounted
## Steps, ladders and diving boards at the edge of a pool. Each becomes an
## ordinary swimming lane with its own way in and out: the object's own clips
## carry the person between the deck and the water, and swimming.gd does the rest.
const Layers=preload("res://layers.gd")
const Graph=preload("res://interactions.gd")
const Ensemble=preload("res://ensemble.gd")
const Motion=preload("res://motion.gd")
const Plan=preload("res://plan.gd")
const HIP=.936

# What somebody does to get in and out of the water. Any object whose
# interaction has a standing and an in_water node can be added here.
const WAYS={"pool_steps":["climb_in","climb_out"],"diving_board":["dive","swim_back"]}

var ens
var stand:Node3D
var game
var pawn
var lane={}
var beat={}
var clip={}
var anchor:Transform3D
var from:Transform3D
var gap=Vector3.ZERO
var frame=0.
var into=false
var washed=-1.

static var docs={}
static func doc_for(world,o):
	if not WAYS.has(o.f.get("model","")) or not world.animated.has(o.f.model):return {}
	if not docs.has(o.f.model):
		var data=JSON.parse_string(Layers.text(Graph.root.path_join("default/object/%s.caj"%o.f.model)))
		docs[o.f.model]=data if data is Dictionary and not Graph.validate(data) else {}
	return docs[o.f.model]

static func spot(world,o,data,node)->Vector3:
	var slot=Graph.slots_for(data,o.f.variant).values()[0].guest
	var root=Graph.beat(data,"nodes",node,o.f.variant).roles.guest.root[0]
	return o.node.transform*Ensemble.transform(slot)*Vector3(root[4],root[5],root[6])

# Called with the ordinary lanes. Gear standing over too little water, or with
# nowhere to stand on the deck, is only an ornament.
static func lanes(world,deep:Callable)->Array:
	var out=[]
	for o in world.objects.values():
		var data=doc_for(world,o)
		if not data:continue
		var wet=spot(world,o,data,"in_water")
		var enter=Vector2(wet.x,wet.z)
		var pool=world.terrain.pool_at(enter)
		if not pool or not deep.call(pool) or absf(pool.rim-o.node.position.y)>.16:continue
		var poly=PackedVector2Array(Plan.points(pool))
		if Plan.inner_distance(poly,enter)<.4:continue
		var dry=spot(world,o,data,"standing")
		var deck=world.routes.safe(Vector2(dry.x,dry.z))
		if deck.distance_to(Vector2(dry.x,dry.z))>.7:continue
		var ahead=o.node.transform.basis.z
		var n=Vector2(ahead.x,ahead.z).normalized()
		var end=enter
		for k in range(1,33):
			var q=enter+n*(k*.25)
			if not Geometry2D.is_point_in_polygon(q,poly) or Plan.inner_distance(poly,q)<.94:break
			end=q
		out.append({"pool":pool,"deck":deck,"end":end,"enter":enter,"gear":o,"way":WAYS[o.f.model]})
	return out

static func at(g,o):
	for way in g.lanes:
		if way.has("gear") and is_same(way.gear,o):return way
	return {}

static func board(way):return way.has("gear") and way.gear.f.model=="diving_board"

# One at a time, please.
static func vacant(g,way,p):
	if way.get("user",p)!=p:return false
	for a in g.people:
		if a!=p and a.swim.phase=="approach" and is_same(a.swim.lane,way):return false
	return true

# Most people use the steps if there are some. Fewer fancy the board.
static func fancy(g,p,route):
	if p==g.player or route.has("gear") or route.pool.get("natural",false):return route
	var ways=g.lanes.filter(func(w):return w.has("gear") and w.pool==route.pool and vacant(g,w,p))
	ways.shuffle()
	for w in ways:
		if randf()<(.35 if board(w) else .5):return w
	return route

func begin(p,way,getting_in):
	pawn=p
	game=p.game
	lane=way
	into=getting_in
	lane.user=p
	var o=way.gear
	var data=doc_for(game.world,o)
	var id=way.way[0 if into else 1]
	beat=Graph.beat(data,"actions",id,o.f.variant)
	clip=Graph.clip(data,"actions",id,"guest",o.f.variant)
	anchor=o.node.transform*Ensemble.transform(Graph.slots_for(data,o.f.variant).values()[0].guest)
	frame=0.
	washed=-1.
	from=root(0.)
	gap=p.position-from.origin
	p.velocity=Vector3.ZERO
	p.pending_pose=null
	p.hand.hide()
	p.collision_layer=0
	if beat.get("parts",{}):
		ens=Ensemble.new()
		ens.doc=data
		ens.variant=o.f.variant
		# The clip moves the fixture itself, so a stand holds its place.
		stand=Node3D.new()
		stand.transform=o.node.transform
		game.world.add_child(stand)
		for child in [ens.fixture,ens.markers,ens.spawned]:stand.add_child(child)
		ens.model(o.f.state)
		o.node.hide()
	if into:game.usage.touched(p,o)
	sample()

func root(t)->Transform3D:
	var v=Motion.sample(clip,"root",t)
	return anchor*Transform3D(Basis.from_euler(Vector3(v[0],v[1],v[2])*PI/180),Vector3(v[3],v[4],v[5]))

func sample():
	# The person travels with the clip, so the camera and everybody else's
	# personal space follow them along the board.
	var hips=root(frame)*Vector3(0,HIP,0)
	pawn.transform=Transform3D(anchor.basis,Vector3(hips.x,anchor.origin.y,hips.z))
	var pos=Motion.sample(clip,"root",frame)
	var delta=Vector3(pos[3],pos[4],pos[5])*(1.-pawn.body.spec.scale)
	pawn.body.origin.transform=pawn.transform.affine_inverse()*anchor.translated_local(delta)
	pawn.body.origin.position+=pawn.transform.basis.inverse()*gap*(1.-smoothstep(0.,.35*beat.frames,frame))
	pawn.body.pose(clip,frame,delta)
	if ens:
		for id in ens.parts:
			var v=Ensemble.part_sample(beat.parts.get(id,[]),frame)
			var rot=Basis.from_euler(Vector3(v[3],v[4],v[5])*PI/180)
			var pivot=ens.pivots[id]
			ens.parts[id].transform=Transform3D(rot,pivot-rot*pivot+Ensemble.vec(v))
	if washed>=0.:
		pawn.swim.droplets(pawn,10.+washed*24.)
		pawn.swim.spray.position=Vector3(0,lane.pool.rim-.1-pawn.position.y,0)

# True once they are where they were going.
func tick(dt)->bool:
	frame+=dt*24.
	if beat.has("splash") and frame>=beat.splash:washed=maxf(0.,washed+dt)
	if frame<beat.frames-1:
		sample()
		return false
	settle(into)
	return true

# Interrupted half way: carry on to whichever end is nearer.
func abandon():
	if pawn:settle(into==(frame>beat.frames*.5))

func settle(water):
	var p=pawn
	pawn=null
	lane.erase("user")
	if ens:
		stand.queue_free()
		ens=null
		if is_instance_valid(lane.gear.node):lane.gear.node.show()
	p.collision_layer=2
	p.body.origin.transform=Transform3D.IDENTITY
	if p.swim.spray:p.swim.spray.hide()
	p.rotation=Vector3(0,lane.gear.node.rotation.y+(0. if water else PI),0)
	p.position=Vector3(lane.enter.x,lane.pool.rim-1.32,lane.enter.y) if water else game.world.ground(lane.deck)+Vector3.UP*.02
	p.velocity=Vector3.ZERO
	p.animate(0.,0.)
