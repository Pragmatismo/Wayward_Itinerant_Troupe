extends RefCounted
## Per-map transient litter. Only the small records survive travel. No colliders,
## scripts or navigation obstacles are attached to the visible instances.
const Cat=preload("res://catalog.gd")
const DISHES=["Pint","Wine","Dirty plate"]
const WET=["Spill","Footprints","Food"]
const BINS={"wastebasket":8,"pedal_bin":16,"outdoor_bin":30}
const HEAP={"wastebasket":.33,"pedal_bin":.66,"outdoor_bin":.80}
const WASH=["washup_sink","hood_dishwasher","sink"]
# Height and clear half extents in local metres. Large objects can opt in
# with a discard_surface triple in their kit.
const SURFACES={"bar_table":[.775,.28,.25],"restaurant_table_2":[.77,.28,.27],
	"restaurant_table_4":[.77,.59,.27],"arcade_jim":[1.842,.21,.18],"arcade_redline":[1.84,.21,.18],
	"garden_table":[.765,.21,.21],"picnic_table":[.78,.77,.24]}
const CELL=5.
var revision=0
var g
var state
var items={}
var buckets={}
var surfaces={}
var bins=[]
var sinks=[]
var clock=0.

func cell(at):
	return Vector2i((at/CELL).floor())

func index(table,at,entry):
	var key=cell(at)
	if not table.has(key):table[key]=[]
	table[key].append(entry)

func near(table,at,r):
	var low=cell(at-Vector2.ONE*r)
	var high=cell(at+Vector2.ONE*r)
	var results=[]
	for x in range(low.x,high.x+1):
		for y in range(low.y,high.y+1):
			for row in table.get(Vector2i(x,y),[]):
				if row.at.distance_squared_to(at)<=r*r:results.append(row)
	return results

func enter(game):
	revision+=1
	g=game
	var changes=g.world.changes
	if not changes.has("mess"):changes.mess={"loose":{},"fill":{}}
	state=changes.mess
	items.clear()
	buckets.clear()
	surfaces.clear()
	bins.clear()
	sinks.clear()
	for o in g.world.objects.values():
		var model=o.f.get("model","")
		if model in WASH:sinks.append(o)
		if model in BINS:
			bins.append(o)
			if not state.fill.has(o.f.id):state.fill[o.f.id]=BINS[model] if o.f.get("state")=="Full" else 0
			fill(o,0)
		var shelf=Cat.entries.get(model,{}).get("discard_surface",SURFACES.get(model,[]))
		if shelf:
			o.shelf=shelf
			index(surfaces,o.at,o)
	for id in state.loose:display(id)

func mesh(parent,key,pos):
	var n=MeshInstance3D.new()
	n.mesh=Cat.mesh(key)
	n.position=pos
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func display(id):
	var data=state.loose[id]
	# An empty bottle keeps its own label.
	var look=data.get("look",{})
	var node=mesh(g.world,"%s|%s|Default"%([look.asset,look.variant] if look else ["leftovers",data.kind]),data.pos)
	node.rotation.y=data.yaw
	var row={"id":id,"kind":data.kind,"at":Vector2(data.pos.x,data.pos.z),"node":node,"height":data.height,"blocked":0.,"claim":0}
	items[id]=row
	index(buckets,row.at,row)
	return row

func add(kind,pos,height=0.,look={},yaw=null):
	revision+=1
	var id=g.World.Plan.uid()
	state.loose[id]={"kind":kind,"pos":pos,"height":height,"yaw":randf()*TAU if yaw==null else yaw,"born":g.behaviour.elapsed}
	if look:state.loose[id].look=look
	return display(id)

func remove(row):
	revision+=1
	state.loose.erase(row.id)
	items.erase(row.id)
	var k=cell(row.at)
	buckets[k].erase(row)
	if not buckets[k]:buckets.erase(k)
	row.node.queue_free()

func stage(amount,capacity):
	var percent=amount*100./capacity
	for step in [1000,500,200,150,101,90,50,1]:
		if percent>=step:return step
	return 0

func fill(o,amount):
	var id=o.f.id
	var cap=BINS[o.f.model]
	state.fill[id]=maxi(0,state.fill.get(id,0)+amount)
	var level=stage(state.fill[id],cap)
	if level==o.get("fill_stage",-1):return
	o.fill_stage=level
	revision+=1
	if o.f.model=="wastebasket":g.world.change(o,"Full" if level>=90 else "Empty")
	if o.get("heap"):o.heap.queue_free()
	o.erase("heap")
	if not level:return
	var h=HEAP[o.f.model]
	var factor={1:.31,50:.53,90:.81,101:1.1,150:1.55,200:2.25,500:4.,1000:6.}[level]
	o.heap=mesh(o.node,"waste_heap",Vector3.UP*(h*minf(1.,factor) if o.f.model=="wastebasket" else h))
	o.heap.scale=Vector3.ONE*factor

func clear_bin(o):
	fill(o,-state.fill[o.f.id])

func drop_floor(kind,at,look={}):
	var q=g.world.routes.safe(at)
	if q.distance_to(at)>.95 or g.world.terrain.zone(q)>0 or g.world.terrain.pool_at(q):return
	if kind=="Footprints" and not g.world.daylight.sheltered(g.world.ground(q)):return
	if kind=="Footprints" and near(buckets,q,1.).any(func(row):return row.kind==kind):return
	add(kind,g.world.ground(q)+Vector3.UP*.008,0.,look)

func discard(p,kind,source={},look={}):
	var at=p.here
	if not source.get("shelf") and randf()<.24:
		for o in bins:
			if is_instance_valid(o.node) and o.at.distance_to(at)<1.5:
				fill(o,1)
				return
	var sites=near(surfaces,at,1.85)
	sites.sort_custom(func(a,b):return a.at.distance_squared_to(at)<b.at.distance_squared_to(at))
	if source.has("shelf"):sites.push_front(source)
	for o in sites:
		if not is_instance_valid(o.node):continue
		var shelf=o.shelf
		for i in 6:
			var pos=o.node.transform*Vector3(randf_range(-shelf[1],shelf[1]),shelf[0]+.003,randf_range(-shelf[2],shelf[2]))
			if near(buckets,Vector2(pos.x,pos.z),.23):continue
			add(kind,pos,shelf[0],look)
			stained(o)
			return
	drop_floor(kind,at+Vector2.RIGHT.rotated(randf()*TAU)*.28,look)

# It will want a wipe.
func stained(o):
	if not o.has("work_flags"):o.work_flags={}
	o.work_flags.used=true

func consume(p,kind,source={},look={}):
	# Somebody has eaten here, whether or not they clear up after themselves.
	var tables=near(surfaces,p.here,1.4).filter(func(o):return is_instance_valid(o.node))
	if tables:
		tables.sort_custom(func(a,b):return a.at.distance_squared_to(p.here)<b.at.distance_squared_to(p.here))
		stained(tables[0])
	if g.tidy.takes(p,kind,look):return
	discard(p,kind,source,look)
	if randf()<.09:drop_floor("Food" if kind in ["Wrapper","Dirty plate"] else "Spill",p.here)

func tick(cast,dt):
	clock-=dt
	if clock>0:return
	clock=1.
	for p in cast:
		if not p.mind or p.mind.has("shift") or p==g.player:continue
		if p.swim.wet or p.swim.wading:
			p.mind.wet_steps=10
			continue
		if not p.moving() or p.job or p.swim.phase:continue
		if p.mind.get("wet_steps",0)>0:
			p.mind.wet_steps-=1
			if randf()<.12:drop_floor("Footprints",p.here)
		if randf()<.0025:discard(p,["Wrapper","Can","Newspaper"].pick_random())
