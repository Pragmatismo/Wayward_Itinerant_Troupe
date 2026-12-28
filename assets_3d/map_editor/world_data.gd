extends RefCounted
## Optional version-3 map field. Edge indices also index the coordinate array.
const Layers=preload("res://layers.gd")
const SIDES=["West","North","East","South"]
const LAND=["Empty","Ocean","Beach","Forest","Mountains","Grassland","Savanna"]
const FENCES=["Invisible","Wooden","Chain-link"]
const GROUND={"Soil":"garden_soil","Lawn":"lawn_spring","Sand":"beach_golden","Concrete":"plant_screed"}
const DEFAULT={"landscape":"Empty","barrier":"Invisible","density":50,"seed":1}
const MAX_AREA=150000
static var presets:={}
const WIDTHS={"Foot":1,"Small road":3,"Double road":7,"Arch":2}
const CLOSURES=["Open","Gate","Barrier"]
const PATHS={"Flagstone":"path_flagstone_straight","Brick":"path_brick_straight","Gravel":"path_gravel_straight"}
const ROADS={"Asphalt":"road_asphalt","Weathered":"road_weathered"}
const MARKS={"Plain":"plain","Dashed":"centre_dash","Solid":"white_line"}

static func width(gate:Dictionary)->int:
	return WIDTHS[gate.get("kind","Arch")]

static func half(gate:Dictionary)->float:
	return width(gate)*.5

static func fits(w:Dictionary,g:Dictionary,ignore:="")->bool:
	var h:=half(g)
	if g.offset<h or g.offset+h>length(box(w),int(g.edge)):return false
	for other in w.gates:
		if other.name!=ignore and other.edge==g.edge and absf(other.offset-g.offset)<h+half(other):return false
	return true

static func active(doc:Dictionary)->bool:
	return doc.has("world") and doc.world.enabled

static func box(w:Dictionary)->Rect2:
	var a:Array=w.bounds
	return Rect2(Vector2(a[0],a[1]),Vector2(a[2]-a[0],a[3]-a[1]))

static func point(r:Rect2,i:int,u:float)->Vector2:
	var at:=r.position
	if i>=2:at[i%2]=r.end[i%2]
	at[1-i%2]+=u
	return at

static func length(r:Rect2,i:int)->float:
	return r.size[1-i%2]

static func whole(x,limit:int)->bool:
	return (x is float or x is int) and absf(x)<=limit and floorf(x)==x

static func recipe(e)->bool:
	return e is Dictionary and e.get("landscape") in LAND and e.get("barrier") in FENCES and whole(e.get("density"),100) and e.density>=0 and whole(e.get("seed"),999999) and e.seed>=0

# The look of an edge without its jetty, which belongs to one place on one map.
static func plain(e:Dictionary)->Dictionary:
	var out:=e.duplicate()
	out.erase("jetty")
	out.erase("jetty_at")
	return out

static func read(path:String):
	var data=JSON.parse_string(Layers.text(path))
	if data is Dictionary:
		for title in data:
			if recipe(data[title]):presets[title]=data[title]

static func valid(w)->bool:
	if not w is Dictionary or not w.get("enabled") is bool or not w.get("ground") in GROUND:return false
	if not w.get("bounds") is Array or w.bounds.size()!=4 or not w.get("edges") is Array or w.edges.size()!=4:return false
	for v in w.bounds:
		if not whole(v,100000):return false
	var r:=box(w)
	if r.size.x<4 or r.size.y<4 or r.get_area()>MAX_AREA:return false
	for edge in w.edges:
		if not recipe(edge):return false
	for i in 4:
		var e:Dictionary=w.edges[i]
		if e.has("jetty") and not e.jetty is bool:return false
		if e.has("jetty_at") and (not (e.jetty_at is float or e.jetty_at is int) or e.jetty_at<0 or e.jetty_at>length(r,i)):return false
	if not w.get("gates") is Array:return false
	var names:={}
	var occupied:={}
	for gate in w.gates:
		if not gate is Dictionary or not whole(gate.get("edge"),3) or gate.edge<0:return false
		var kind=gate.get("kind","Arch")
		if kind not in WIDTHS or gate.get("closure","Open") not in CLOSURES:return false
		var finish=gate.get("route","Off")
		if finish!="Off" and (kind=="Arch" or finish not in (PATHS if kind=="Foot" else ROADS)):return false
		if gate.get("mark","Plain") not in MARKS:return false
		if not (gate.get("offset") is int or gate.get("offset") is float):return false
		var start:float=gate.offset-half(gate)
		if not whole(start,MAX_AREA) or start<0 or start+width(gate)>length(r,int(gate.edge)):return false
		for j in width(gate):
			var key:=Vector2i(int(gate.edge),int(start)+j)
			if occupied.has(key):return false
			occupied[key]=true
		for field in ["name","target_map","target_point"]:
			if not gate.get(field) is String:return false
		if gate.name.strip_edges()=="" or names.has(gate.name):return false
		names[gate.name]=true
	return true

static func confine(p:Vector3,r:Rect2)->Vector3:
	if r.has_area():
		p.x=clampf(p.x,r.position.x+.35,r.end.x-.35)
		p.z=clampf(p.z,r.position.y+.35,r.end.y-.35)
	return p
