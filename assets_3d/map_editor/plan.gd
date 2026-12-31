extends RefCounted

const WorldData=preload("res://world_data.gd")
const Walls=preload("res://wall_system.gd")
const KINDS = ["Region", "Tower", "Pool", "Floor", "Wall", "Object", "Person", "Portal"]
const LIGHTING=["Indoor","Daylight","Time of day"]
const FINISHES=["Plaster","Acoustic tiles","Timber"]

static func valid_finish(id:String)->bool:
	var pair:=id.split("@")
	return pair.size()==2 and pair[0] in FINISHES and pair[1].is_valid_int() and int(pair[1])>=1800 and int(pair[1])<=20000

const COLORS = {"Tower":"d98a5b","Pool":"31c5e6","Region":"62bdb0","Floor":"cab58e","Wall":"eac495","Object":"a5a3e1","Person":"f69f80","Portal":"74afd8"}

static func uid() -> String:
	return Crypto.new().generate_random_bytes(10).hex_encode()

static func blank() -> Dictionary:
	return {"format":"wayward-plan", "version":3, "lighting":"Time of day", "floor_tiles":{}, "id":uid(), "features":[]}

static func metres(value:float)->float:
	return round(value*1000.0)/1000.0

static func normalize_positions(doc:Dictionary):
	for feature in doc.features:
		if feature.kind=="Region":
			for field in ["access","transit","preferred"]:feature.erase(field)
		for point in feature.points:
			point[0]=metres(point[0])
			point[1]=metres(point[1])
		for key in ["width","height","depth","elevation"]:
			if feature.has(key):
				var rounded:=metres(feature[key])
				feature[key]=rounded if key=="elevation" else maxf(.001,rounded)
		for fitting in feature.get("inserts",[]):
			fitting.u=metres(fitting.u)
			fitting.y=metres(fitting.y)

static func point_array(points: PackedVector2Array) -> Array:
	var result := []
	for p in points:
		result.append([metres(p.x), metres(p.y)])
	return result

static func points(item: Dictionary) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in item.points:
		result.append(Vector2(p[0],p[1]))
	return result

static func feature(kind: String, coords: PackedVector2Array) -> Dictionary:
	var f := {"id":uid(), "kind":kind, "name":kind, "points":point_array(coords), "notes":""}
	match kind:
		"Pool": f.merge({"rim":0.0,"basin_depth":1.6,"flow":[0,0],"filled":true})
		"Tower": f.merge({"floors":8,"look":"Limestone, balconies"})
		"Wall":
			f.merge({"width":0.2, "height":Walls.HEIGHTS.Full})
			Walls.init_wall(f)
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

# Share the tile painter and diagonal wall clipping without mixing the saved layers.
static func ceiling_layer(doc:Dictionary)->Dictionary:
	return {"features":doc.features,"floor_tiles":doc.get("ceilings",{}),"floor_parts":doc.get("ceiling_parts",{})}

static func valid_tiles(doc:Dictionary,ceiling:=false)->bool:
	if not doc.get("floor_tiles") is Dictionary: return false
	for key in doc.floor_tiles:
		if not key is String or not doc.floor_tiles[key] is String: return false
		if ceiling and not valid_finish(doc.floor_tiles[key]):return false
		var pair:PackedStringArray=key.split(",")
		if pair.size()!=2 or not pair[0].is_valid_int() or not pair[1].is_valid_int(): return false
	var turns=doc.get("floor_turns",{})
	if not turns is Dictionary:return false
	for key in turns:
		if not doc.floor_tiles.has(key) or not number(turns[key]) or turns[key]!=int(turns[key]) or turns[key]<0 or turns[key]>3:return false
	var splits=doc.get("floor_parts",{})
	if not splits is Dictionary:return false
	for key in splits:
		if not doc.floor_tiles.has(key) or not splits[key] is Array:return false
		var total:=0.0
		for part in splits[key]:
			if not part is Dictionary or not part.get("id") is String or not part.get("points") is Array:return false
			if ceiling and part.id!="" and not valid_finish(part.id):return false
			if not number(part.get("turn")) or part.turn!=int(part.turn) or part.turn<0 or part.turn>3:return false
			for v in part.points:
				if not v is Array or v.size()!=2:return false
				for n in v:
					if not number(n) or n<0 or n>1:return false
			var poly:=points(part)
			if poly.size()<3 or area(poly)<=0 or Geometry2D.is_polygon_clockwise(poly):return false
			total+=area(poly)
		if absf(total-1)>.0001:return false
	return true

static func valid(doc: Variant) -> bool:
	if not doc is Dictionary or doc.get("format")!="wayward-plan" or doc.get("version")!=3 or not doc.get("id") is String or not doc.get("features") is Array:
		return false
	if doc.has("world") and not WorldData.valid(doc.world):return false
	if doc.get("lighting","Daylight") not in LIGHTING:return false
	for field in ["heights","natural_water"]:
		var samples=doc.get(field,{})
		if not samples is Dictionary:return false
		for key in samples:
			if not key is String or not number(samples[key]) or absf(samples[key])>10000:return false
			var pair:PackedStringArray=key.split(",")
			if pair.size()!=2 or not pair[0].is_valid_int() or not pair[1].is_valid_int():return false
	var photos=doc.get("photos",{})
	if not photos is Dictionary:return false
	for key in photos:
		if not photos[key] is String or photos[key].length()>800000 or photos[key].sha256_text()!=key:return false
	if not valid_tiles(doc):return false
	if not valid_tiles(ceiling_layer(doc),true):return false
	if not doc.get("overlays",{}) is Dictionary:return false
	var teams:={}
	for key in doc.get("overlays",{}):
		if not key is String or key.strip_edges()=="" or key.length()>48:return false
		var layer=doc.overlays[key]
		if not layer is Dictionary or not valid_tiles(layer):return false
		if layer.has("team_id"):
			if key in CORE or not layer.team_id is String or layer.team_id=="" or teams.has(layer.team_id):return false
			if not layer.get("job") is String or layer.job=="":return false
			teams[layer.team_id]=layer.job
		if layer.has("pastime") and (key in CORE or layer.has("team_id") or not layer.pastime is String or layer.pastime==""):return false
		if layer.has("animal"):
			if key in CORE or layer.has("team_id") or layer.has("pastime") or not layer.animal is String or layer.animal=="":return false
			if not number(layer.get("animals",3)) or layer.get("animals",3)<1 or layer.get("animals",3)>12:return false
		var strengths:=["1","2","3","-1","-2","-3"] if key=="Crowd" else ["1","2","3"]
		for v in layer.floor_tiles.values():
			if v not in strengths:return false
		for parts in layer.get("floor_parts",{}).values():
			for part in parts:
				if part.id!="" and part.id not in strengths:return false
	if not valid_visitors(doc.get("animals",{})):return false
	var roster=doc.get("people",{})
	if not roster is Dictionary:return false
	for id in roster:
		var p=roster[id]
		if not id is String or not id or not p is Dictionary:return false
		for field in ["name","source","job","team"]:
			if not p.get(field) is String:return false
		for field in ["vehicle","room","event"]:
			if not p.get(field,"") is String or p.get(field,"").length()>80:return false
		if not p.name.strip_edges() or not p.get("staff") is bool:return false
		if not p.staff and (p.job or p.team):return false
		if p.team and teams.get(p.team)!=p.job:return false
		if not p.get("appearance") is Dictionary or p.appearance.get("model") not in ["leo","mara"]:return false
		for field in ["personal","wear"]:
			if not p.get(field) is Dictionary:return false
			for value in p[field].values():
				if not value is String:return false
	var ids := {}
	for f in doc.features:
		if not f is Dictionary or not f.get("kind") in KINDS or not f.get("points") is Array:
			return false
		for key in ["name","id","notes"]:
			if not f.get(key) is String:
				return false
		if f.id.is_empty() or ids.has(f.id):
			return false
		if roster.has(f.id) and f.kind!="Person":return false
		ids[f.id]=true
		for xy in f.points:
			if not xy is Array or xy.size()!=2 or not number(xy[0]) or not number(xy[1]):
				return false
		if f.kind=="Floor": return false
		for key in ["model","colour"]:
			if f.has(key) and not f[key] is String: return false
		if f.has("service_mode") and not SERVICE_MODES.has(f.service_mode):return false
		for key in ["rotation","elevation"]:
			if f.has(key) and not number(f[key]): return false
		if f.kind=="Wall":
			if not f.get("cubicle",false) is bool:return false
			if f.get("cubicle",false) and (f.has("boundary") or not number(f.get("height")) or f.height<=.14):return false
			if f.has("boundary"):
				if not f.boundary is String or not Walls.Catalog.FINISHES.has(f.boundary):return false
				if f.get("finish") not in Walls.Catalog.FINISHES[f.boundary]:return false
			if not f.get("faces") is Dictionary or not f.get("inserts") is Array:return false
			for side in ["A","B"]:
				var face=f.faces.get(side)
				if not face is Dictionary or not Walls.STYLES.has(face.get("base")) or not face.get("blocks") is Dictionary:return false
				for key in face.blocks:
					if not key is String or not key.is_valid_int() or int(key)<0 or not Walls.STYLES.has(face.blocks[key]):return false
				if not face.get("parts",{}) is Dictionary:return false
				for key in face.get("parts",{}):
					if not key is String or not key.is_valid_int() or int(key)<0 or not face.parts[key] is Array or face.parts[key].is_empty():return false
					var reached:=0.
					for part in face.parts[key]:
						if not part is Array or part.size()!=3 or not number(part[0]) or not number(part[1]) or not Walls.STYLES.has(part[2]):return false
						if absf(part[0]-reached)>.0001 or part[1]<=part[0]:return false
						reached=part[1]
					if absf(reached-1)>.0001:return false
			for it in f.inserts:
				if not it is Dictionary or not it.get("id") is String or ids.has(it.id) or roster.has(it.id) or not Walls.ITEMS.has(it.get("asset")):return false
				if not number(it.get("u")) or not number(it.get("y")) or it.get("side") not in ["A","B"]:return false
				if it.has("photo") and (it.asset!="Picture frame" or not photos.has(it.photo)):return false
				if not it.get("flip") is bool or not it.get("open") is bool:return false
				if not it.get("reverse_swing",false) is bool:return false
				for field in ["variant","state"]:
					if it.has(field) and not it[field] is String:return false
				if (f.has("boundary") or it.asset=="Chain-link gate") and (it.asset!="Chain-link gate" or f.get("boundary")!="Chain-link"):return false
				if it.asset=="Cubicle door" and not f.get("cubicle",false):return false
				ids[it.id]=true
		var p := points(f)
		if f.kind=="Pool":
			if not number(f.get("rim")) or not number(f.get("basin_depth")) or f.basin_depth<.15 or not f.get("filled") is bool:return false
			if not f.get("flow") is Array or f.flow.size()!=2 or not number(f.flow[0]) or not number(f.flow[1]):return false
		if f.kind=="Tower" and (not number(f.get("floors")) or f.floors<1 or f.floors>60):return false
		if f.kind in ["Region","Floor","Pool","Tower"]:
			if not polygon_ok(p): return false
		elif f.kind=="Wall":
			if p.size()!=2 or p[0].distance_to(p[1])<0.001: return false
		elif p.size()!=1: return false
		if f.get("boundary")=="Chain-link" and not f.inserts.is_empty():
			if not number(f.get("height")) or not number(f.get("width")):return false
			for gate in f.inserts:
				if Walls.valid_insert(f,gate,[f])!="":return false
		var template := feature(f.kind,p)
		for key in template:
			if key=="rim" and absf(f.rim)<=10000:continue
			if template[key] is float and (not number(f.get(key)) or f[key]<=0 or f[key]>10000):
				return false
			if template[key] is String and not f.get(key) is String:
				return false
	if WorldData.active(doc) and (doc.features or doc.floor_tiles or doc.get("heights",{}) or doc.get("natural_water",{}) or doc.get("ceilings",{}) or doc.get("overlays",{})):
		if not WorldData.box(doc.world).encloses(content_bounds(doc)):return false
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
	if WorldData.active(doc):return WorldData.box(doc.world)
	return content_bounds(doc,fallback)

static func content_bounds(doc:Dictionary,fallback:=Vector2.ZERO)->Rect2:
	var found:=false
	var r:=Rect2(fallback,Vector2.ZERO)
	for f in doc.features:
		r=r.merge(footprint(f)) if found else footprint(f)
		found=true
	# The ground can be any height right up to the edge. The scenery makes up the difference.
	for key in doc.get("heights",{}):
		var vertex:=Rect2(Vector2(cell_at(key)),Vector2.ZERO)
		r=r.merge(vertex) if found else vertex
		found=true
	var keys:Array=doc.floor_tiles.keys()+doc.get("ceilings",{}).keys()+doc.get("natural_water",{}).keys()
	for layer in doc.get("overlays",{}).values():keys.append_array(layer.floor_tiles.keys())
	for key in keys:
		var tile:=Rect2(Vector2(cell_at(key)),Vector2.ONE)
		r=r.merge(tile) if found else tile
		found=true
	return r

# Comma-separated grants. A child role also matches its parent.
const SERVICE_MODES={"":"Game default","self":"Self-service","staffed":"Staffed","optional":"Optional staff"}
static func grants(value:String,groups:Array)->bool:
	for token in value.to_lower().split(",",false):
		var key:=token.strip_edges()
		if key=="*":return true
		if key.is_empty():continue
		for group in groups:
			var id:String=group.strip_edges().to_lower()
			if id==key or id.begins_with(key+"/"):return true
	return false

const PARKING=["Car park","Bike park"]
const CORE=["Staff","Pleasant","Fun","Crowd","Keep Clear","Private","Car park","Bike park"]
const LEVELS=["None","Low","Medium","High"]

static func layers(doc:Dictionary)->Array:
	var names:=CORE.duplicate()
	for key in doc.get("overlays",{}):
		if key not in names:names.append(key)
	return names

static func level(doc:Dictionary,key:String,at:Vector2)->int:
	var layer:Dictionary=doc.get("overlays",{}).get(key,{})
	if layer.is_empty():return 0
	var cell:=cell_key(Vector2i(at.floor()))
	if layer.get("floor_parts",{}).has(cell):
		for part in layer.floor_parts[cell]:
			if Geometry2D.is_point_in_polygon(at-at.floor(),points(part)):
				return int(part.id) if part.id else 0
		return 0
	return int(layer.floor_tiles.get(cell,"0"))

static func layer_colour(v:int)->Color:
	return Color(Color("329bff" if v<0 else "ff303b"),[0.,.21,.42,.66][absi(v)])

# Wild animals that call in, how often and over which edges.
const OFTEN=["never","rarely","sometimes","often"]
static func valid_visitors(d)->bool:
	if not d is Dictionary or not d.get("visitors",{}) is Dictionary:return false
	for id in d.get("visitors",{}):
		var v=d.visitors[id]
		if not id is String or not v is Dictionary or v.get("often","sometimes") not in OFTEN or not v.get("edges",[]) is Array:return false
		for i in v.get("edges",[]):
			if not number(i) or i!=int(i) or i<0 or i>3:return false
	return true

static func regions_at(features:Array,at:Vector2)->Array:
	var places:=[]
	for f in features:
		if f.kind=="Region" and Geometry2D.is_point_in_polygon(at,points(f)):places.append(f)
	places.sort_custom(func(a,b):return area(points(a))<area(points(b)))
	return places

static func road_gates(doc:Dictionary)->Dictionary:
	var sites={}
	if WorldData.active(doc):
		for gate in doc.world.gates:
			if gate.get("kind","") in ["Small road","Double road"]:
				sites[gate.name]=WorldData.point(WorldData.box(doc.world),int(gate.edge),gate.offset)
	return sites

static func taxi_points(doc:Dictionary)->PackedVector2Array:
	var r=doc.get("taxi",{})
	var gates=road_gates(doc)
	if not r is Dictionary or not gates.has(r.get("entry","")) or not gates.has(r.get("exit","")):return []
	if not r.get("points") is Array or r.points.size()<3:return []
	for p in r.points:
		if not p is Array or p.size()!=2 or not number(p[0]) or not number(p[1]):return []
	var path=points(r)
	path[0]=gates[r.entry]
	path[-1]=gates[r.exit]
	return path
