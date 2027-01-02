extends RefCounted
## One stretch of water: everywhere that can be got to without touching the bottom, how far each part
## of it is from the side, and which way it is going. Nothing on the map says it is a river. Water that
## goes off the edge of the world in two places has to be on its way from one to the other, so it is.
## Everything that floats or swims for itself shares these.
const Plan=preload("res://plan.gd")
const CELL:=.5
const MOST:=14000
const FLOW:=.34          # metres a second, out in the middle of a river
const AROUND:=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
var world
var level:=0.
var open:={}             # Vector2i -> how many cells from the side
var cells:=[]
var flow:={}             # Vector2i -> Vector2, only in a river
var flat:=[]             # what stands in it
var moves:=false
var upstream:=[]         # the cells it comes in by
var grid:AStarGrid2D     # made the first time anybody cannot see where they are going

static func cell(q:Vector2)->Vector2i:return Vector2i((q/CELL).floor())
static func middle(c:Vector2i)->Vector2:return (Vector2(c)+Vector2.ONE*.5)*CELL

func wet(q:Vector2,deep:float)->bool:
	var l=world.terrain.water_level(q)
	return l!=null and absf(l-level)<.02 and world.terrain.depth(q)>=deep

# From anywhere near the middle of it. skip is what will not be staying where it is.
func survey(w,at:Vector2,deep:float,skip:Callable)->bool:
	world=w
	var l=null
	var first=null
	for r in 9:
		for x in range(-r,r+1):
			for z in range(-r,r+1):
				if first!=null or maxi(absi(x),absi(z))!=r:continue
				var q:=middle(cell(at)+Vector2i(x,z))
				l=world.terrain.water_level(q)
				if l!=null and world.terrain.depth(q)>=deep:first=cell(at)+Vector2i(x,z)
		if first!=null:break
	if first==null:return false
	level=world.terrain.water_level(middle(first))
	for o in world.objects.values():
		if not is_instance_valid(o.node) or o.node.mesh==null or skip.call(o):continue
		for box in footprints(o):if box[0]>level-.9 and box[1]<level+.5 and box[0]>level+.10:flat.append(box[2])
	var taken:={}
	for r in flat:
		for x in range(floori(r.position.x/CELL),ceili(r.end.x/CELL)+1):
			for z in range(floori(r.position.y/CELL),ceili(r.end.y/CELL)+1):if r.has_point(middle(Vector2i(x,z))):taken[Vector2i(x,z)]=true
	var free:=func(c:Vector2i)->bool:return not taken.has(c) and wet(middle(c),deep)
	if not free.call(first):
		for r in range(1,9):
			for x in range(-r,r+1):
				for z in range(-r,r+1):if not free.call(first) and free.call(first+Vector2i(x,z)):first+=Vector2i(x,z)
	if not free.call(first):return false
	var edge:=[first]
	open[first]=0
	var i:=0
	while i<edge.size() and open.size()<MOST:
		var c:Vector2i=edge[i]
		i+=1
		cells.append(c)
		for d in AROUND:
			if open.has(c+d) or not free.call(c+d):continue
			open[c+d]=0
			edge.append(c+d)
	sides()
	current()
	return true

# Only where it is in the water. A bough over the top of it is nobody's business, and nor is a trunk on the bank.
func footprints(o)->Array:
	var kit:Dictionary=world.Cat.entries.get(o.f.get("model",""),{})
	var boxes=kit.get("walk_boxes",[])
	if boxes is Dictionary:boxes=boxes.get(o.f.get("variant",""),[])
	var out:=[]
	if boxes:
		for b in boxes:
			var box:AABB=o.node.global_transform*AABB(Vector3(b[0]-b[2]*.5,-.6,b[1]-b[3]*.5),Vector3(b[2],b[4]+.6,b[3]))
			out.append([box.end.y,box.position.y,Rect2(box.position.x,box.position.z,box.size.x,box.size.z).grow(.16)])
		return out
	var box:AABB=o.node.global_transform*o.node.mesh.get_aabb()
	return [[box.end.y,box.position.y,Rect2(box.position.x,box.position.z,box.size.x,box.size.z).grow(.16)]]

func sides():
	var ring:=[]
	for c in cells:
		if AROUND.any(func(d):return not open.has(c+d)):
			open[c]=1
			ring.append(c)
	var i:=0
	while i<ring.size():
		var c:Vector2i=ring[i]
		i+=1
		for d in AROUND:
			if open.get(c+d,-1)==0:
				open[c+d]=open[c]+1
				ring.append(c+d)

# In at one side of the world and out at another.
func current():
	if not Plan.WorldData.active(world.plan):return
	var box:Rect2=Plan.WorldData.box(world.plan.world)
	var mouths:=[]
	var seen:={}
	for c in cells:
		var q:=middle(c)
		if seen.has(c) or minf(minf(q.x-box.position.x,box.end.x-q.x),minf(q.y-box.position.y,box.end.y-q.y))>1.:continue
		var mouth:=[c]
		seen[c]=true
		var i:=0
		while i<mouth.size():
			for x in range(-1,2):
				for z in range(-1,2):
					var n:Vector2i=mouth[i]+Vector2i(x,z)
					var p:=middle(n)
					if seen.has(n) or not open.has(n) or minf(minf(p.x-box.position.x,box.end.x-p.x),minf(p.y-box.position.y,box.end.y-p.y))>1.:continue
					seen[n]=true
					mouth.append(n)
			i+=1
		if mouth.size()>3:mouths.append(mouth)
	if mouths.size()<2:return
	mouths.sort_custom(func(a,b):return a.size()>b.size())
	# The sun comes up at one end of it. That will do for where it starts.
	var ends:=[mouths[0],mouths[1]]
	ends.sort_custom(func(a,b):return middle(a[a.size()/2]).x+middle(a[a.size()/2]).y*.01<middle(b[b.size()/2]).x+middle(b[b.size()/2]).y*.01)
	moves=true
	upstream=ends[0].filter(func(c):return open[c]>2)
	var far:={}
	var queue:Array=ends[1].duplicate()
	for c in queue:far[c]=0
	var i:=0
	while i<queue.size():
		var c:Vector2i=queue[i]
		i+=1
		for d in AROUND:
			if open.has(c+d) and not far.has(c+d):
				far[c+d]=far[c]+1
				queue.append(c+d)
	for c in cells:
		if not far.has(c):continue
		var way:=Vector2.ZERO
		for x in range(-3,4):
			for z in range(-3,4):
				var n:Vector2i=c+Vector2i(x,z)
				if far.has(n):way+=Vector2(x,z)*float(far[c]-far[n])
		way=way.normalized()
		# Along the side of it and not into it.
		var side:=off(middle(c)) if open[c]<7 else Vector2.ZERO
		if way.dot(side)<.12:way=(way-side*(way.dot(side)-.12)).normalized()
		flow[c]=way*FLOW*smoothstep(0.,6.,float(open[c]))

	# A bend is a bend and not a corner.
	for turn in 2:
		var soft:={}
		for c in flow:
			var sum:=Vector2.ZERO
			for x in range(-2,3):for z in range(-2,3):sum+=flow.get(c+Vector2i(x,z),Vector2.ZERO)
			soft[c]=sum.normalized()*flow[c].length()
		flow=soft

func has(q:Vector2)->bool:return open.has(cell(q))
func room(q:Vector2)->float:return open.get(cell(q),0)*CELL
func going(q:Vector2)->Vector2:return flow.get(cell(q),Vector2.ZERO)

# Round whatever is in the way.
func path(a:Vector2,b:Vector2)->Array:
	if grid==null:
		var box:=Rect2i(cells[0],Vector2i.ONE)
		for c in cells:box=box.expand(c)
		grid=AStarGrid2D.new()
		grid.region=box.grow(1)
		grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		grid.fill_solid_region(grid.region,true)
		for c in cells:
			grid.set_point_solid(c,false)
			# Not along the edge of it, given the choice.
			if open[c]<3:grid.set_point_weight_scale(c,3.)
	var from:=cell(nearest(a,0.) if not has(a) else a)
	var to:=cell(nearest(b,0.) if not has(b) else b)
	if not open.has(from) or not open.has(to):return []
	return Array(grid.get_id_path(from,to)).map(func(c):return middle(c))

# The nearest place with that much room round it.
func nearest(q:Vector2,wide:float)->Vector2:
	if has(q) and room(q)>=wide:return q
	var best:=q
	var least:=INF
	for c in cells:
		var d:=middle(c).distance_squared_to(q)
		if d<least and open[c]*CELL>=wide:
			least=d
			best=middle(c)
	return best

# Away from the nearest side.
func off(q:Vector2)->Vector2:
	var way:=Vector2.ZERO
	var c:=cell(q)
	for x in range(-2,3):for z in range(-2,3):way+=Vector2(x,z)*float(open.get(c+Vector2i(x,z),0))
	return way.normalized()

func clear(a:Vector2,b:Vector2,wide:=0)->bool:
	var n:=ceili(a.distance_to(b)/(CELL*.25))
	return range(1,n+1).all(func(i):return open.get(cell(a.lerp(b,i/float(n))),0)>wide)

# Somewhere to be, this far from there, with room all round it.
func somewhere(from:Vector2,near:float,far:float,room_:=.5)->Vector2:
	for i in 30:
		var q:=from+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(near,far)
		if room(q)>=room_ and clear(from,q):return q
	return from

# The way it is going, for the shader: two numbers to a cell, in world metres.
func picture()->Array:
	var box:=Rect2i(cells[0],Vector2i.ONE)
	for c in cells:box=box.expand(c)
	box=box.grow(3)
	var im:=Image.create(box.size.x,box.size.y,false,Image.FORMAT_RGF)
	for c in flow:im.set_pixelv(c-box.position,Color(flow[c].x,flow[c].y,0))
	return [ImageTexture.create_from_image(im),Vector2(box.position)*CELL,Vector2(box.size)*CELL]
