extends RefCounted
## Partition only the cells touched by a trimmed stroke. Local coordinates keep
## the texture origin fixed and avoid precision loss far from the map origin.
const Plan=preload("res://plan.gd")
const Paint=preload("res://paint.gd")
const EPS=.00001
var doc:Dictionary
var walls:Array=[]
var cache:={}
var bounds:=Rect2()
var region:=PackedVector2Array()
var start:Vector2

func _init(map:Dictionary,origin:Vector2):
	doc=map
	start=origin
	bounds=Rect2(start,Vector2.ZERO)
	for f in doc.features:
		if f.kind=="Wall":
			var w:=Plan.points(f)
			walls.append(w)
			bounds=bounds.expand(w[0]).expand(w[1])
		elif f.kind=="Region":
			var p:=Plan.points(f)
			if Geometry2D.is_point_in_polygon(start,p) and (region.is_empty() or Plan.area(p)<Plan.area(region)):
				region=p

static func clip(poly:PackedVector2Array,a:Vector2,n:Vector2)->PackedVector2Array:
	var out:=PackedVector2Array()
	var prev:=poly[-1]
	var d:=n.dot(prev-a)
	for p in poly:
		var e:=n.dot(p-a)
		if (d>EPS and e< -EPS) or (d< -EPS and e>EPS):
			out.append(prev.lerp(p,d/(d-e)))
		if e>= -EPS:out.append(p)
		prev=p
		d=e
	return out

static func centre(poly:PackedVector2Array)->Vector2:
	var c:=Vector2.ZERO
	for p in poly:c+=p
	return c/poly.size()

static func crosses_cell(a:Vector2,b:Vector2)->bool:
	var lo:=0.0
	var hi:=1.0
	for k in 2:
		var step:=b[k]-a[k]
		if absf(step)<EPS:
			if a[k]<=EPS or a[k]>=1-EPS:return false
		else:
			var u:=(EPS-a[k])/step
			var v:=(1-EPS-a[k])/step
			lo=maxf(lo,minf(u,v))
			hi=minf(hi,maxf(u,v))
	return hi>lo

func pieces(cell:Vector2i)->Array:
	if cache.has(cell):return cache[cell]
	var key:=Plan.cell_key(cell)
	var list:=[]
	for piece in doc.get("floor_parts",{}).get(key,[]):
		list.append({"poly":Plan.points(piece),"id":piece.id,"turn":int(piece.turn)})
	if list.is_empty():
		list.append({"poly":PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),
			"id":doc.floor_tiles.get(key,""),"turn":int(doc.get("floor_turns",{}).get(key,0))})
	var base:=Vector2(cell)
	for wall in walls:
		var a:Vector2=wall[0]-base
		var b:Vector2=wall[1]-base
		# A wall ending on a corner must not cut through the next square.
		if not crosses_cell(a,b):continue
		var n:=(b-a).orthogonal().normalized()
		for i in list.size():
			var part:Dictionary=list[i]
			var left:=clip(part.poly,a,n)
			var right:=clip(part.poly,a,-n)
			if Plan.area(left)<.0000001 or Plan.area(right)<.0000001:continue
			part.poly=left
			list.append({"poly":right,"id":part.id,"turn":part.turn})
	for part in list:
		part.center=base+centre(part.poly)
		part.cell=cell
	cache[cell]=list
	return list

func start_piece()->Dictionary:
	for part in pieces(Vector2i(start.floor())):
		if Geometry2D.is_point_in_polygon(start-start.floor(),part.poly):return part
	return {}

func blocked(a:Vector2,b:Vector2)->bool:
	for w in walls:
		if Geometry2D.segment_intersects_segment(a,b,w[0],w[1])!=null:return true
	return false

# Connect through a shared edge of positive length, never just a corner.
func connected(a:Dictionary,b:Dictionary)->bool:
	if cache[a.cell].size()==1 and cache[b.cell].size()==1:
		return not blocked(a.center,b.center)
	var offset:=Vector2(Vector2i(b.cell)-Vector2i(a.cell))
	var p:PackedVector2Array=a.poly
	var q:PackedVector2Array=b.poly
	for i in p.size():
		var edge:=p[i]-p[i-1]
		var length:=edge.length()
		if length<EPS:continue
		var axis:=edge/length
		for j in q.size():
			var v:=q[j]+offset-p[i-1]
			var u:=q[j-1]+offset-p[i-1]
			if absf(axis.cross(v))>EPS or absf(axis.cross(u))>EPS:continue
			var lo:=maxf(0,axis.dot(v))
			var hi:=minf(length,axis.dot(u))
			if hi-lo<=EPS:continue
			var mid:=Vector2(a.cell)+p[i-1]+axis*((lo+hi)*.5)
			for w in walls:
				if Geometry2D.get_closest_point_to_segment(mid,w[0],w[1]).distance_to(mid)<EPS:return false
			return not blocked(a.center,mid) and not blocked(b.center,mid)
	return false

func fill(room:=false)->bool:
	var first:=start_piece()
	if first.is_empty():return false
	var empty:bool=room or (first.id=="" and region.is_empty())
	if empty:
		if not room:
			for key in doc.floor_tiles:bounds=bounds.expand(Vector2(Plan.cell_at(key))+Vector2.ONE*.5)
		bounds=bounds.grow(1)
	var queue:=[first]
	first.hit=true
	var head:=0
	while head<queue.size():
		var part:Dictionary=queue[head]
		head+=1
		for delta in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var cell:Vector2i=part.cell+delta
			var key:=Plan.cell_key(cell)
			if not room and not doc.get("floor_parts",{}).has(key) and doc.floor_tiles.get(key,"")!=first.id:continue
			for other in pieces(cell):
				if other.has("hit") or (not room and other.id!=first.id):continue
				if not region.is_empty() and not Geometry2D.is_point_in_polygon(other.center,region):continue
				if not connected(part,other):continue
				if empty and not bounds.has_point(other.center):return false
				other.hit=true
				queue.append(other)
				if queue.size()>Paint.LIMIT:return false
	return true

func apply(cells:Dictionary,mode:String,material:String,turns:int)->bool:
	if mode in ["Fill","Room"]:
		if mode=="Room":
			region.clear()
			if walls.is_empty():return false
		if not fill(mode=="Room"):return false
	elif mode=="Rotate":
		var part:=start_piece()
		if part.is_empty() or part.id=="":return false
		part.hit=true
		material=part.id
		turns=(part.turn+1)%4
	else:
		for key in cells:
			for part in pieces(Plan.cell_at(key)):
				if not blocked(start,part.center):part.hit=true
	var changed:=false
	for cell in cache:
		var touched:=false
		for part in cache[cell]:
			if part.has("hit"):
				part.id="" if material=="erase" else material
				part.turn=0 if part.id=="" else turns
				touched=true
		if touched:
			save_cell(Plan.cell_key(cell),cache[cell])
			changed=true
	return changed

func save_cell(key:String,list:Array):
	var base:Dictionary=list[0]
	var split:=false
	for part in list:
		if part.id!=base.id or part.turn!=base.turn:split=true
		if base.id=="":base=part
	Paint.apply_tiles(doc,{key:true},"erase" if base.id=="" else base.id,base.turn)
	if split:
		var records:=[]
		for part in list:
			var points:=[]
			for p in part.poly:points.append([p.x,p.y])
			records.append({"points":points,"id":part.id,"turn":part.turn})
		if not doc.has("floor_parts"):doc.floor_parts={}
		doc.floor_parts[key]=records
