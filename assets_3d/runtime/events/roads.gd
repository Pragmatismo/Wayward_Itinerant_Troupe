extends RefCounted
## Where wheels can go. Roads and painted parking become a coarse grid, and each patch
## of paint is divided into spaces that a car or a bike can actually get into.
const Plan=preload("res://plan.gd")
const LAYERS={"car":"Car park","bike":"Bike park"}
const FAR={"car":170.,"motorbike":150.,"bike":80.}   # how far down the road they come into view
const SIZE={"car":Vector2(2.7,5.2),"bike":Vector2(.85,2.)}
var g
var grid:=AStarGrid2D.new()
var paths:=AStarGrid2D.new() # the same, with footpaths, for anything on two thin wheels
var bays:={"car":[],"bike":[]}
var gate:=Vector2.INF
var ready:=false

func build(game):
	g=game
	ready=false
	bays={"car":[],"bike":[]}
	gate=Vector2.INF
	var doc:Dictionary=g.world.plan
	var box:Rect2=Plan.bounds(doc)
	if not box.has_area() or box.get_area()>90000.:return
	var region:=Rect2i(Vector2i(box.position.floor()),Vector2i(box.size.ceil()))
	var parks:Dictionary={}
	for kind in LAYERS:
		for key in doc.get("overlays",{}).get(LAYERS[kind],{}).get("floor_tiles",{}):parks[key]=kind
	for a in [grid,paths]:
		a.region=region
		a.cell_size=Vector2.ONE
		a.offset=Vector2.ONE*.5
		a.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		a.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		a.update()
		a.fill_solid_region(region,true)
	for key in doc.floor_tiles.keys()+parks.keys():
		var c:=Plan.cell_at(key)
		if not region.has_point(c):continue
		var kind:String=str(doc.floor_tiles.get(key,"")).get_slice("_",0)
		var road:bool=kind=="road" or parks.get(key,"")=="car"
		if road and room(Vector2(c)+Vector2.ONE*.5,.7):grid.set_point_solid(c,false)
		if (road or kind=="path" or parks.get(key,"")=="bike") and room(Vector2(c)+Vector2.ONE*.5,.3):paths.set_point_solid(c,false)
	# Down the middle rather than along the kerb.
	for a in [grid,paths]:
		for y in range(region.position.y,region.end.y):
			for x in range(region.position.x,region.end.x):
				var c:=Vector2i(x,y)
				if a.is_point_solid(c):continue
				var edges:=0
				for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					if not a.is_in_boundsv(c+d) or a.is_point_solid(c+d):edges+=1
				if edges:a.set_point_weight_scale(c,1.+edges*1.3)
	var route:PackedVector2Array=Plan.taxi_points(doc)
	if route:gate=route[0]
	elif doc.get("world",{}).get("gates",[]):
		for each in doc.world.gates:
			if "road" in str(each.get("kind","")).to_lower() and g.world.portals.has(each.name):gate=g.world.portals[each.name]
	if gate==Vector2.INF:return
	ready=true
	for kind in LAYERS:mark(kind,doc.get("overlays",{}).get(LAYERS[kind],{}).get("floor_tiles",{}))

# Nothing solid within this much of a point.
func room(at:Vector2,reach:float)->bool:
	for o in g.world.obstacles:
		if o.has("swing"):continue
		var half:Vector2=o.size*.5
		var gap:Vector2=(at-o.center).rotated(o.yaw).abs()-half
		if gap.max(Vector2.ZERO).length()<reach:return false
	return true

func nearest(a:AStarGrid2D,at:Vector2,reach:=5)->Vector2i:
	var c:=Vector2i(at.floor())
	var best:=Vector2i(2147483647,0)
	var far:=INF
	for y in range(-reach,reach+1):
		for x in range(-reach,reach+1):
			var q:=c+Vector2i(x,y)
			if not a.is_in_boundsv(q) or a.is_point_solid(q):continue
			var d:float=(Vector2(q)+Vector2.ONE*.5).distance_squared_to(at)
			if d<far:
				far=d
				best=q
	return best

# --- Spaces -----------------------------------------------------------------

# Lines up as many as will fit. Each patch of paint chooses for itself which way round.
func mark(kind:String,tiles:Dictionary):
	var left:={}
	for key in tiles:left[Plan.cell_at(key)]=true
	while left:
		var patch:={}
		var edge:=[left.keys()[0]]
		while edge:
			var c:Vector2i=edge.pop_back()
			if not left.erase(c):continue
			patch[c]=true
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:edge.append(c+d)
		var best:=[]
		for across in [true,false]:
			for flip in [1.,-1.]:
				for nudge in [0.,.5]:
					var list:=line_up(kind,patch,across,flip,nudge)
					if list.size()>best.size():best=list
		bays[kind].append_array(best)
	for i in bays[kind].size():bays[kind][i].id="%s%d"%[kind,i]

func line_up(kind:String,patch:Dictionary,across:bool,flip:float,nudge:float)->Array:
	var size:Vector2=SIZE[kind]
	var box:=Rect2(Vector2(patch.keys()[0]),Vector2.ONE)
	for c in patch:box=box.merge(Rect2(Vector2(c),Vector2.ONE))
	# Bays point along +Y of this frame, or +X if they run across.
	var way:=Vector2(flip,0) if across else Vector2(0,flip)
	var side:=way.orthogonal().abs()
	var out:=[]
	var a:AStarGrid2D=grid if kind=="car" else paths
	var long:float=box.size.x if across else box.size.y
	var wide:float=box.size.y if across else box.size.x
	# Two rows back to back if there is the depth for it, with room to turn in between.
	for row in maxi(1,int(long/(size.y+(5. if kind=="car" else 1.4)))+1):
		for i in int(wide/size.x):
			var along:=size.y*.5+row*(size.y+(5. if kind=="car" else 1.4))
			var start:Vector2=box.position if flip>0 else (Vector2(box.end.x,box.position.y) if across else Vector2(box.position.x,box.end.y))
			var at:=start+way*along+side*(nudge*(wide-int(wide/size.x)*size.x)+size.x*(i+.5))
			if not covered(patch,at,way,size):continue
			if not room(at,.35):continue
			# In from the front or from the back, whichever has road.
			for nose in [way,-way]:
				var mouth:Vector2=at-nose*(size.y*.5+(2.6 if kind=="car" else .9))
				var cell:=nearest(a,mouth,1)
				if cell.x==2147483647:continue
				if out.any(func(b):return b.at.distance_to(mouth)<size.x*.5+1. and kind=="car"):continue
				if a.get_id_path(nearest(a,gate),cell).is_empty():continue
				out.append({"at":at,"way":nose,"mouth":mouth,"kind":kind,"who":""})
				break
	return out

func covered(patch:Dictionary,at:Vector2,way:Vector2,size:Vector2)->bool:
	var side:=way.orthogonal()
	for i in [-.46,-.15,.15,.46]:
		for j in [-.47,-.25,0.,.25,.47]:
			if not patch.has(Vector2i((at+side*size.x*i+way*size.y*j).floor())):return false
	return true

func space_for(kind:String)->Dictionary:
	var open:Array=bays["car" if kind=="car" else "bike"].filter(func(b):return b.who=="")
	# Bikes will squeeze in anywhere. Motorbikes prefer a proper space, but will take the bike rack.
	if open.is_empty() and kind!="car":open=bays.car.filter(func(b):return b.who=="")
	return open.pick_random() if open else {}

# --- Beyond the gate --------------------------------------------------------

# Outwards, and how far left of the middle to keep, if the road carries on past this gate.
static func beyond(doc:Dictionary,at:Vector2)->Dictionary:
	if not Plan.WorldData.active(doc):return {}
	var box:Rect2=Plan.WorldData.box(doc.world)
	for each in doc.world.gates:
		if each.get("route","Off")=="Off" or each.get("kind","")=="Foot":continue
		if Plan.WorldData.point(box,int(each.edge),each.offset).distance_to(at)>4.5:continue
		return {"out":[Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN][int(each.edge)],"lane":maxf(0.,Plan.WorldData.width(each)*.5-1.75)}
	return {}

# The stretch from a long way off up to the gate, keeping left.
static func approach(doc:Dictionary,at:Vector2,far:float)->PackedVector2Array:
	var road:=beyond(doc,at)
	if road.is_empty():return []
	var side:Vector2=(-road.out).orthogonal()*road.lane
	return [at+road.out*far+side,at+road.out*18.+side,at+road.out*9.+side*.8]

static func departure(doc:Dictionary,at:Vector2,far:float)->PackedVector2Array:
	var road:=beyond(doc,at)
	if road.is_empty():return []
	var side:Vector2=road.out.orthogonal()*road.lane
	return [at+road.out*9.+side*.8,at+road.out*18.+side,at+road.out*far+side]

# --- Driving ----------------------------------------------------------------

func way_out(bay:Dictionary,kind:String)->PackedVector2Array:
	var out:=way_in(bay,kind)
	out.reverse()
	out.append_array(departure(g.world.plan,gate,FAR.get(kind,150.)))
	return out

func way_in(bay:Dictionary,kind:String)->PackedVector2Array:
	var a:AStarGrid2D=grid if kind!="bike" else paths
	var out:PackedVector2Array=[gate]
	var points:=a.get_point_path(nearest(a,gate),nearest(a,bay.mouth,2))
	if points.is_empty():return []
	out.append_array(smooth(a,points))
	out.append(bay.mouth)
	out=round_off(out)
	out.append(bay.at-bay.way*.2)
	out.append(bay.at)
	return out

# Straight lines where there is road all the way.
func smooth(a:AStarGrid2D,points:PackedVector2Array)->PackedVector2Array:
	var out:PackedVector2Array=[points[0]]
	var from:=0
	while from<points.size()-1:
		var to:=from+1
		for i in range(mini(points.size()-1,from+34),from,-1):
			if straight(a,points[from],points[i]):
				to=i
				break
		out.append(points[to])
		from=to
	return out

func straight(a:AStarGrid2D,p:Vector2,q:Vector2)->bool:
	var side:=(q-p).normalized().orthogonal()*.75
	for i in range(0,ceili(p.distance_to(q)/.5)+1):
		var at:=p.lerp(q,minf(1.,i*.5/maxf(.01,p.distance_to(q))))
		for s in [-1.,0.,1.]:
			var c:=Vector2i((at+side*s).floor())
			if not a.is_in_boundsv(c) or a.is_point_solid(c):return false
	return true

static func round_off(points:PackedVector2Array)->PackedVector2Array:
	for pass_ in 3:
		if points.size()<3:return points
		var out:PackedVector2Array=[points[0]]
		for i in range(1,points.size()-1):
			var before:=points[i].distance_to(points[i-1])
			var after:=points[i].distance_to(points[i+1])
			var cut:=minf(3.2/(pass_*2.+1.),minf(before,after)*.4)
			out.append(points[i].move_toward(points[i-1],cut))
			out.append(points[i].move_toward(points[i+1],cut))
		out.append(points[-1])
		points=out
	return points
