extends RefCounted
## Part of a map, cut out as it is loaded. The map itself is never touched, and whatever is done
## to it in the map editor is there the next time.
##
##   {"area":[72,6,106,56],                               x and z of two corners, whole metres
##    "edges":{"West":{"landscape":"Forest"}},            how the new edges look
##    "people":false,                                     leave the people behind
##    "add":[{"model":"hay_bales","at":[80,12],"turn":30}],   only here
##    "rooms":[{"name":"Kitchen","box":[74,20,82,27],"wall":"Tiles","outside":"Coastal limestone",
##              "floor":"kitchen_quarry","fittings":[["North","Garden casement",3.5,{"open":true}]]}],
##    "leave_out":["model or object id"]}
##
## A room is four walls and a ceiling. A fitting is the side, what it is, and how far along that
## side its middle is, from the west or north end. "share":["West"] leaves out a wall the room next
## door already has.
const Plan=preload("res://plan.gd")
const Cat=preload("res://catalog.gd")
const W=Plan.WorldData
const SEAM={"landscape":"Forest","barrier":"Wooden","density":70,"seed":7}

static func make(whole:Dictionary,cut:Dictionary)->Dictionary:
	if whole.is_empty():return whole
	var doc:=whole.duplicate(true)
	if cut.has("area"):trim(doc,Rect2(cut.area[0],cut.area[1],cut.area[2]-cut.area[0],cut.area[3]-cut.area[1]))
	for side in cut.get("edges",{}):
		if side in W.SIDES and doc.has("world"):doc.world.edges[W.SIDES.find(side)].merge(cut.edges[side],true)
	var gone:Array=cut.get("leave_out",[])
	if gone:doc.features=doc.features.filter(func(f):return f.get("model","") not in gone and f.id not in gone)
	if not cut.get("people",true):
		doc.features=doc.features.filter(func(f):return f.kind!="Person")
		doc.people={}
	for i in cut.get("rooms",[]).size():room(doc,cut.rooms[i],i)
	for i in cut.get("add",[]).size():
		var a:Dictionary=cut.add[i]
		if not Cat.entries.has(a.model):
			push_warning("There is no "+a.model)
			continue
		var looks:Dictionary=Cat.entries[a.model].get("variants",{"Default":{"Default":[]}})
		var variant:String=a.get("variant",looks.keys()[0])
		if not looks.has(variant):
			push_warning("%s does not come in %s"%[a.model,variant])
			variant=looks.keys()[0]
		doc.features.append({"kind":"Object","id":"added%d"%i,"model":a.model,"name":a.get("name",Cat.entries[a.model].title),"notes":"","points":[[float(a.at[0]),float(a.at[1])]],"rotation":float(a.get("turn",0)),"elevation":float(a.get("up",0)),"variant":variant,"state":a.get("state",looks[variant].keys()[0]),"width":1.,"depth":1.,"height":1.})
	if not Plan.valid(doc):
		push_error("That cut does not leave a map that works.")
		return {}
	return doc

static func room(doc:Dictionary,r:Dictionary,n:int):
	var a:=Vector2(r.box[0],r.box[1])
	var b:=Vector2(r.box[2],r.box[3])
	var region:=Plan.feature("Region",[a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)])
	region.merge({"id":"room%d"%n,"name":r.name},true)
	doc.features.append(region)
	for x in range(int(a.x),int(b.x)):
		for y in range(int(a.y),int(b.y)):
			var key:=Plan.cell_key(Vector2i(x,y))
			doc.get("natural_water",{}).erase(key)
			doc.floor_tiles[key]=r.get("floor","floor_tile_clean")
			if not doc.has("ceilings"):doc.ceilings={}
			doc.ceilings[key]=r.get("ceiling","Plaster@2650")
	# Laid flat, whatever the ground was doing.
	for x in range(int(a.x),int(b.x)+1):for y in range(int(a.y),int(b.y)+1):doc.get("heights",{}).erase(Plan.cell_key(Vector2i(x,y)))
	var sides:={"North":[a,Vector2(b.x,a.y),"A"],"South":[Vector2(a.x,b.y),b,"B"],"West":[a,Vector2(a.x,b.y),"B"],"East":[Vector2(b.x,a.y),b,"A"]}
	for side in sides:
		if side in r.get("share",[]):continue
		var w:=Plan.feature("Wall",[sides[side][0],sides[side][1]])
		w.id="room%d%s"%[n,side]
		for face in ["A","B"]:w.faces[face].base=r.get("wall","Unfinished") if face==sides[side][2] else r.get("outside",r.get("wall","Unfinished"))
		for i in r.get("fittings",[]).size():
			var it:Array=r.fittings[i]
			if it[0]!=side:continue
			var f:={"id":"room%dfit%d"%[n,i],"asset":it[1],"u":float(it[2]),"side":sides[side][2],"open":false,"flip":false,"y":Plan.Walls.ITEMS[it[1]][3]}
			if it.size()>3:f.merge(it[3],true)
			w.inserts.append(f)
		doc.features.append(w)

static func trim(doc:Dictionary,area:Rect2):
	# Only what fits. A map cannot have things hanging over its edge.
	doc.features=doc.features.filter(func(f):return area.grow(.001).encloses(Plan.footprint(f)))
	for layer in [doc]+doc.get("overlays",{}).values():
		for field in ["floor_tiles","floor_parts","floor_turns"]:crop(layer,field,area)
	for field in ["ceilings","ceiling_parts"]:crop(doc,field,area)
	# These are corners, not tiles. The ground settles back to level along a new edge.
	for field in ["natural_water","heights"]:crop(doc,field,area.grow(-1.),0.)
	doc.erase("taxi")
	if not W.active(doc):return
	# An edge that is still the edge of the map keeps its looks, and its gates.
	var old:=W.box(doc.world)
	doc.world.bounds=[area.position.x,area.position.y,area.end.x,area.end.y]
	var now:=W.box(doc.world)
	var kept:=[now.position.x==old.position.x,now.position.y==old.position.y,now.end.x==old.end.x,now.end.y==old.end.y]
	var gates:=[]
	for g in doc.world.gates:
		var i:=int(g.edge)
		var shift:float=(old.position-now.position)[1-i%2]
		g.offset+=shift
		if kept[i] and g.offset>W.half(g) and g.offset<W.length(now,i)-W.half(g):gates.append(g)
	doc.world.gates=gates
	for i in 4:
		var e:Dictionary=doc.world.edges[i]
		if not kept[i]:doc.world.edges[i]=SEAM.duplicate()
		elif e.has("jetty_at"):
			e.jetty_at+=(old.position-now.position)[1-i%2]
			if e.jetty_at<4. or e.jetty_at>W.length(now,i)-4.:doc.world.edges[i]=W.plain(e)

static func crop(d:Dictionary,field:String,area:Rect2,middle:=.5):
	if not d.get(field) is Dictionary:return
	for key in d[field].keys():
		if not area.grow(.001).has_point(Vector2(Plan.cell_at(key))+Vector2.ONE*middle):d[field].erase(key)
