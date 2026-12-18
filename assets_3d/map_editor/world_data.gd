extends RefCounted
## Optional version-3 map field. Edge indices also index the coordinate array.
const SIDES=["West","North","East","South"]
const LAND=["Empty","Ocean","Forest","Mountains","Grassland","Savanna"]
const FENCES=["Invisible","Wooden","Chain-link"]
const GROUND={"Soil":"garden_soil","Lawn":"lawn_spring","Sand":"beach_golden","Concrete":"plant_screed"}
const DEFAULT={"landscape":"Empty","barrier":"Invisible","density":50,"seed":1}
const MAX_AREA=150000
static var presets:={}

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

static func read(path:String):
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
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
	if not w.get("gates") is Array:return false
	var names:={}
	var occupied:={}
	for gate in w.gates:
		if not gate is Dictionary or not whole(gate.get("edge"),3) or gate.edge<0:return false
		if not whole(gate.get("offset"),MAX_AREA) or gate.offset<1 or gate.offset>=length(r,int(gate.edge)):return false
		var point_key:=Vector2i(int(gate.edge),int(gate.offset))
		if occupied.has(point_key):return false
		for delta in [-1,0,1]:occupied[point_key+Vector2i(0,delta)]=true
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
