extends RefCounted
const Plan=preload("res://plan.gd")
const LIMIT=65536

static func stroke(a: Vector2i,b: Vector2i,size: int) -> Dictionary:
	var result:={}
	var steps:=maxi(abs(b.x-a.x),abs(b.y-a.y))
	var offset:=floori(size/2.0)
	for i in range(steps+1):
		var p:=Vector2i(Vector2(a).lerp(Vector2(b),float(i)/maxi(1,steps)).round())
		for dz in size:
			for dx in size:
				result[Plan.cell_key(p+Vector2i(dx-offset,dz-offset))]=true
	return result

## Fill a connected same-material area. Empty ground must be enclosed.
static func flood(doc: Dictionary,start: Vector2i) -> Dictionary:
	var region:=PackedVector2Array()
	var min_area:=INF
	var walls:=[]
	var wall_bounds:=Rect2(Vector2(start),Vector2.ZERO)
	for f in doc.features:
		var p:=Plan.points(f)
		if f.kind=="Region" and Geometry2D.is_point_in_polygon(Vector2(start)+Vector2.ONE*.5,p) and Plan.area(p)<min_area:
			region=p
			min_area=Plan.area(p)
		elif f.kind=="Wall":
			walls.append(p)
			wall_bounds=wall_bounds.expand(p[0]).expand(p[1])
	var source:String=doc.floor_tiles.get(Plan.cell_key(start),"")
	if source.is_empty() and region.is_empty():
		if walls.is_empty() and doc.floor_tiles.is_empty():return {}
		for key in doc.floor_tiles:
			wall_bounds=wall_bounds.expand(Vector2(Plan.cell_at(key))+Vector2.ONE*.5)
	var seen:={Plan.cell_key(start):true}
	var queue: Array[Vector2i]=[start]
	var head:=0
	while head<queue.size():
		var cell:=queue[head]
		head+=1
		var centre:=Vector2(cell)+Vector2.ONE*.5
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var next:Vector2i=cell+delta
			var key:=Plan.cell_key(next)
			if seen.has(key) or doc.floor_tiles.get(key,"")!=source:continue
			var there:=centre+Vector2(delta)
			if not region.is_empty() and not Geometry2D.is_point_in_polygon(there,region):continue
			var blocked:=false
			for w in walls:
				if Geometry2D.segment_intersects_segment(centre,there,w[0],w[1])!=null:
					blocked=true
					break
			if blocked:continue
			if source.is_empty() and region.is_empty() and not wall_bounds.grow(.01).has_point(there):return {}
			seen[key]=true
			queue.append(next)
			if queue.size()>LIMIT:return {}
	return seen

# Sparse clockwise quarter turns keep material IDs and flood-fill boundaries independent.
static func apply_tiles(doc:Dictionary,cells:Dictionary,material:String,turns:=0):
	var angles:Dictionary=doc.get("floor_turns",{})
	for key in cells:
		if doc.has("floor_parts"):
			doc.floor_parts.erase(key)
			if doc.floor_parts.is_empty():doc.erase("floor_parts")
		if material=="erase":
			doc.floor_tiles.erase(key)
			angles.erase(key)
		else:
			doc.floor_tiles[key]=material
			if turns==0:angles.erase(key)
			else:angles[key]=turns
	if angles.is_empty():doc.erase("floor_turns")
	else:doc.floor_turns=angles
