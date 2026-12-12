extends RefCounted

const KINDS = ["Region", "Floor", "Wall", "Object", "Person", "Portal"]
const COLORS = {"Region":"62bdb0","Floor":"cab58e","Wall":"eac495","Object":"a5a3e1","Person":"f69f80","Portal":"74afd8"}

static func uid() -> String:
	return Crypto.new().generate_random_bytes(10).hex_encode()

static func blank() -> Dictionary:
	return {"format":"wayward-plan", "version":2, "floor_tiles":{}, "id":uid(), "features":[]}

static func point_array(points: PackedVector2Array) -> Array:
	var result := []
	for p in points:
		result.append([p.x, p.y])
	return result

static func points(item: Dictionary) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in item.points:
		result.append(Vector2(p[0],p[1]))
	return result

static func feature(kind: String, coords: PackedVector2Array) -> Dictionary:
	var f := {"id":uid(), "kind":kind, "name":kind, "points":point_array(coords), "notes":""}
	match kind:
		"Wall": f.merge({"width":0.2, "height":2.0})
		"Object": f.merge({"width":1.0, "depth":1.0, "height":1.0})
		"Person": f.merge({"width":0.52, "depth":0.32, "height":1.75})
		"Portal": f.merge({"target_map":"", "target_point":""})
	return f

static func area(p: PackedVector2Array) -> float:
	var total := 0.0
	for i in p.size():
		total += p[i].cross(p[(i+1)%p.size()])
	return absf(total)/2

static func polygon_ok(p: PackedVector2Array) -> bool:
	if p.size()<3 or area(p)<0.001:
		return false
	for i in p.size():
		var a := p[i]
		var b := p[(i+1)%p.size()]
		if a.is_equal_approx(b):
			return false
		for j in range(i+2,p.size()):
			if i==0 and j==p.size()-1:
				continue
			var c := p[j]
			var d := p[(j+1)%p.size()]
			if Geometry2D.segment_intersects_segment(a,b,c,d)!=null or Geometry2D.get_closest_point_to_segment(c,a,b).distance_to(c)<0.0001 or Geometry2D.get_closest_point_to_segment(a,c,d).distance_to(a)<0.0001:
				return false
	return true

static func number(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(v)

static func valid(doc: Variant) -> bool:
	if not doc is Dictionary or doc.get("format")!="wayward-plan" or (doc.get("version")!=1 and doc.get("version")!=2) or not doc.get("id") is String or not doc.get("features") is Array:
		return false
	if doc.version==2:
		if not doc.get("floor_tiles") is Dictionary: return false
		for key in doc.floor_tiles:
			if not key is String or not doc.floor_tiles[key] is String: return false
			var pair:PackedStringArray=key.split(",")
			if pair.size()!=2 or not pair[0].is_valid_int() or not pair[1].is_valid_int(): return false
	var ids := {}
	for f in doc.features:
		if not f is Dictionary or not f.get("kind") in KINDS or not f.get("points") is Array:
			return false
		for key in ["name","id","notes"]:
			if not f.get(key) is String:
				return false
		if f.id.is_empty() or ids.has(f.id):
			return false
		ids[f.id]=true
		for xy in f.points:
			if not xy is Array or xy.size()!=2 or not number(xy[0]) or not number(xy[1]):
				return false
		if doc.version==2 and f.kind=="Floor": return false
		for key in ["model","colour","wall_type","asset"]:
			if f.has(key) and not f[key] is String: return false
		for key in ["rotation","elevation"]:
			if f.has(key) and not number(f[key]): return false
		if f.has("finishes"):
			if f.kind!="Wall" or not f.finishes is Array or f.finishes.is_empty() or f.finishes.size()>4096:return false
			for id in f.finishes:
				if not id is String:return false
		var p := points(f)
		if f.kind in ["Region","Floor"]:
			if not polygon_ok(p): return false
		elif f.kind=="Wall":
			if p.size()!=2 or p[0].distance_to(p[1])<0.001: return false
		elif p.size()!=1: return false
		var template := feature(f.kind,p)
		for key in template:
			if template[key] is float and (not number(f.get(key)) or f[key]<=0 or f[key]>10000):
				return false
			if template[key] is String and not f.get(key) is String:
				return false
	return true

static func footprint(f: Dictionary) -> Rect2:
	var p := points(f)
	if f.kind in ["Person","Object"]:
		var dims := Vector2(f.width,f.depth)
		return Rect2(p[0]-dims/2,dims)
	var rect := Rect2(p[0],Vector2.ZERO)
	for v in p:
		rect=rect.expand(v)
	return rect.grow(f.width/2 if f.kind=="Wall" else 0.0)

const REGION_PALETTE = ["63bdaf","e2a16b","a99bdc","83b36d","d27f98","76abc9","d3c96e","b98d72"]

static func choose_colour(features: Array, location: Vector2) -> String:
	var ranks := {}
	for c in REGION_PALETTE: ranks[c]=INF
	for f in features:
		if f.kind!="Region": continue
		var c: String=f.get("colour",REGION_PALETTE[0])
		if ranks.has(c): ranks[c]=minf(ranks[c],location.distance_squared_to(footprint(f).get_center()))
	var best: String=REGION_PALETTE[0]
	for c in REGION_PALETTE:
		if ranks[c]>ranks[best]: best=c
	return best

static func inner_distance(p: PackedVector2Array, at: Vector2) -> float:
	var distance:=INF
	for i in p.size():
		distance=minf(distance,at.distance_to(Geometry2D.get_closest_point_to_segment(at,p[i],p[(i+1)%p.size()])))
	return distance

## World-space anchor and clearance, shared by the canvas and the brief.
static func label_site(p: PackedVector2Array) -> Vector3:
	var twice_area:=0.0
	var centroid:=Vector2.ZERO
	for i in p.size():
		var a:=p[i]
		var b:=p[(i+1)%p.size()]
		var cross:=a.cross(b)
		centroid+=(a+b)*cross
		twice_area+=cross
	if absf(twice_area)>.00001: centroid/=3*twice_area
	var best:=centroid
	var clearance:=inner_distance(p,best) if Geometry2D.is_point_in_polygon(best,p) else -1.0
	var triangles:=Geometry2D.triangulate_polygon(p)
	for i in range(0,triangles.size(),3):
		var a:=p[triangles[i]]
		var b:=p[triangles[i+1]]
		var c:=p[triangles[i+2]]
		var sides:=Vector3(b.distance_to(c),c.distance_to(a),a.distance_to(b))
		var candidate:=(a*sides.x+b*sides.y+c*sides.z)/(sides.x+sides.y+sides.z)
		var d:=inner_distance(p,candidate)
		if d>clearance*1.25:
			best=candidate
			clearance=d
	return Vector3(best.x,best.y,maxf(0,clearance))

static func cell_key(cell: Vector2i) -> String: return "%d,%d"%[cell.x,cell.y]
static func cell_at(key: String) -> Vector2i:
	var xy:=key.split(",")
	return Vector2i(int(xy[0]),int(xy[1]))

static func bounds(doc: Dictionary, fallback:=Vector2.ZERO) -> Rect2:
	var found:=false
	var r:=Rect2(fallback,Vector2.ZERO)
	for f in doc.features:
		r=r.merge(footprint(f)) if found else footprint(f)
		found=true
	for key in doc.floor_tiles:
		var tile:=Rect2(Vector2(cell_at(key)),Vector2.ONE)
		r=r.merge(tile) if found else tile
		found=true
	return r

static func upgrade(old: Dictionary) -> Dictionary:
	if old.version==2: return old
	var doc:=old.duplicate(true)
	doc.version=2
	doc.floor_tiles={}
	doc.features=[]
	for f in old.features:
		if f.kind=="Floor":
			var box:=footprint(f)
			if box.get_area()>1000000: return {}
			var polygon:=points(f)
			for z in range(floori(box.position.y),ceili(box.end.y)):
				for x in range(floori(box.position.x),ceili(box.end.x)):
					if Geometry2D.is_point_in_polygon(Vector2(x+.5,z+.5),polygon):
						doc.floor_tiles[cell_key(Vector2i(x,z))]="ground_cement"
			continue
		var item:Dictionary=f.duplicate(true)
		if item.kind=="Object":
			var request:String=item.get("asset","")
			if request!="" and request!=item.name: item.notes=(item.notes+"\n"+request).strip_edges()
			item.erase("asset")
		if item.kind=="Region": item.colour=choose_colour(doc.features,footprint(item).get_center())
		doc.features.append(item)
	return doc
