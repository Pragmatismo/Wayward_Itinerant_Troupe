extends RefCounted
## What an area is for. Areas come in five kinds: everyday ones, one for each job, one for each
## pastime, one for each animal that could live there and your own. A job or a pastime knows which pieces it has something to do with, so
## those are ringed on the map and the panel says what people could do there and what is missing.
const Plan=preload("res://plan.gd")
const Layers=preload("res://layers.gd")
const Cat=preload("res://catalog.gd")
const Lib=preload("res://brochure/activity_library.gd")
const KINDS=["Everyday","Job","Pastime","Animal","My own"]
const TITLES=["Everyday areas","Job areas","Pastime areas","Animal areas","My own layers"]
const IN:=Color("#8cf0a4")
const OUT:=Color("#ffd166")
var files
var chains:={}
var pastimes:={}
var animals:={}
var known:={}          # "Pastime/beach_time" -> {model: [why]}
var tasks:={}          # the same -> [[name, [models that would do]]]
var marks:=[]
var stale:=true

func ready(app)->bool:
	if not app.roster.prepare():return false
	if files==null:reload(app)
	return true

func reload(app):
	files=load("res://pastime_library.gd")
	chains=load("res://chain.gd").scan(app.roster.root+"/behaviours",{})
	Cat.read_library()
	Lib.read(app.roster.root)
	pastimes.clear()
	var book:Dictionary=files.scan(app.roster.root+"/pastimes")
	for id in book:
		var d:Dictionary=files.whole(book,book[id])
		if d:pastimes[id]=d
	animals=read_animals()
	known.clear()
	tasks.clear()

static func read_animals()->Dictionary:
	var out:={}
	var folder:=Layers.root().path_join("animals")
	for file in Layers.files(folder):
		var d=Layers.json(folder.path_join(file)) if file.get_extension()=="json" else null
		if d is Dictionary and d.has("body"):out[file.get_basename()]=d
	return out

# Which kind of area a layer is, and what it is for.
static func kind_of(doc:Dictionary,key:String)->Array:
	if key in Plan.CORE:return ["Everyday",key]
	var layer:Dictionary=doc.get("overlays",{}).get(key,{})
	if layer.has("team_id"):return ["Job",layer.job]
	if layer.has("pastime"):return ["Pastime",layer.pastime]
	if layer.has("animal"):return ["Animal",layer.animal]
	return ["My own",key]

static func areas(doc:Dictionary,kind:String,id:String)->Array:
	return doc.get("overlays",{}).keys().filter(func(k):return kind_of(doc,k)==[kind,id])

func names(app,kind:String)->Array:
	var out:=[]
	if kind=="Job":for id in app.roster.jobs:out.append([app.roster.jobs[id].get("name",id),id])
	elif kind=="Animal":for id in animals:out.append([animals[id].plural,id])
	else:for id in pastimes:out.append([pastimes[id].name,id])
	out.sort_custom(func(a,b):return a[0].naturalnocasecmp_to(b[0])<0)
	return out

func title(app,kind:String,id:String)->String:
	if kind=="Animal":return animals.get(id,{}).get("plural",id.capitalize())
	return pastimes.get(id,{}).get("name",id.capitalize()) if kind=="Pastime" else app.roster.jobs.get(id,{}).get("name",id.capitalize())

func about(app,kind:String,id:String)->String:
	if kind=="Animal":return animals.get(id,{}).get("about","")
	return pastimes.get(id,{}).get("description","") if kind=="Pastime" else app.roster.jobs.get(id,{}).get("description","")

# Every piece it has something to do with, and why.
func fittings(app,kind:String,id:String)->Dictionary:
	var at:=kind+"/"+id
	if known.has(at):return known[at]
	var out:={}
	var list:=[]
	var wanted:={}
	if kind=="Pastime" and pastimes.has(id):
		out=files.fittings(pastimes[id],chains,Cat.entries,Lib.objects)
		wanted=pastimes[id].tasks
	elif kind=="Job" and app.roster.jobs.has(id):
		var job:Dictionary=app.roster.roles.resolve(app.roster.jobs,app.roster.jobs[id])
		out=app.roster.roles.inspect(job,chains,Cat.entries).items
		wanted=job.tasks
	for a in pastimes.get(id,{}).get("things",{}) if kind=="Pastime" else {}:
		if pastimes[id].things[a]<=0:continue
		var models:=out.keys().filter(func(m):return m==a or a in out[m])
		if models:list.append([Lib.activities[a].name if Lib.activities.has(a) else named(a).capitalize(),models])
	for key in wanted:
		if not wanted[key].get("enabled",true) or not chains.has(key):continue
		for n in chains[key].nodes.values():
			if n.op not in ["Use","Find"] or n.get("models","").begins_with("$"):continue
			var one:={}
			files.reach(one,"_",{"_":{"name":"","nodes":{"a":n}}},Cat.entries,Lib.objects,[])
			if one:list.append([chains[key].name,one.keys()])
			break
	known[at]=out
	tasks[at]=list
	return out

# Work out what is where. Only when something has changed.
func survey(app,key:String,kind:String,id:String)->Dictionary:
	var doc:Dictionary=app.board.doc
	var fits:=fittings(app,kind,id)
	var painted:bool=not doc.get("overlays",{}).get(key,{}).get("floor_tiles",{}).is_empty()
	var inside:={}
	marks=[]
	for f in doc.features:
		var model:String=f.get("model","") if f.kind=="Object" else "@pool" if f.kind=="Pool" else ""
		if not model or not fits.has(model):continue
		var box:Rect2=Plan.footprint(f)
		var at:Vector2=box.get_center()
		var level:=Plan.level(doc,key,at)
		# A wide thing counts if any of it is in.
		if not level:for corner in [box.position,box.end,Vector2(box.position.x,box.end.y),Vector2(box.end.x,box.position.y)]:level=maxi(level,Plan.level(doc,key,corner))
		if level or not painted:inside[model]=inside.get(model,0)+1
		marks.append({"at":at,"r":clampf(box.size.length()*.42,.42,3.),"level":level,"high":f.get("elevation",0.),"name":f.name})
	for cell in doc.get("floor_tiles",{}):
		var tile:String=doc.floor_tiles[cell]
		if fits.has(tile) and (not painted or Plan.level(doc,key,Vector2(Plan.cell_at(cell))+Vector2(.5,.5))):inside[tile]=inside.get(tile,0)+1
	if fits.has("@sea") and Plan.WorldData.active(doc) and doc.world.edges.any(func(e):return e.landscape=="Beach"):inside["@sea"]=1
	stale=false
	var can:=[]
	var missing:=[]
	for row in tasks.get(kind+"/"+id,[]):
		if row[1].any(func(m):return inside.has(m)):can.append(row[0])
		else:missing.append([row[0],row[1]])
	return {"painted":painted,"inside":inside,"can":can,"missing":missing}

static func named(model:String)->String:
	return {"@sea":"the sea","@pool":"a swimming pool"}.get(model,Cat.entries.get(model,{}).get("title",model.capitalize()).to_lower())

func report(app,panel:Container,key:String,kind:String,id:String):
	var s:=survey(app,key,kind,id)
	var note=func(text:String,size:=13,ink:=Color.WHITE)->Label:
		var l=app.label(panel,text,size)
		l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		if ink!=Color.WHITE:l.modulate=ink
		return l
	var all:int=s.can.size()+s.missing.size()
	if all:
		var bar:=ProgressBar.new()
		bar.max_value=all
		bar.value=s.can.size()
		bar.show_percentage=false
		bar.custom_minimum_size.y=9
		panel.add_child(bar)
		note.call("%d of %d things to do %s"%[s.can.size(),all,"in this area" if s.painted else "on this map"])
	var pieces:Array=s.inside.keys()
	pieces.sort_custom(func(a,b):return s.inside[a]>s.inside[b])
	if pieces:note.call(("In this area: " if s.painted else "On this map: ")+", ".join(pieces.slice(0,9).map(func(m):return named(m) if m[0]=="@" else ("%d m² of " if m.contains("dance_") or m.begins_with("beach_") else "%d × ")%s.inside[m]+named(m)))+(" and more" if pieces.size()>9 else ""))
	else:note.call("Nothing in this area is any use for it yet." if s.painted else "Nothing on this map is any use for it yet.",13,OUT)
	if s.can:note.call("✓ "+"\n✓ ".join(s.can),12,IN)
	if s.missing:note.call("\n".join(s.missing.map(func(row):return "– %s · %s"%[row[0]," or ".join(row[1].slice(0,2).map(named))+(" and so on" if row[1].size()>2 else "")])),12,OUT)
	note.call("Ringed green: pieces it uses in the area. Yellow: pieces it could use outside it.",12)

func draw(app,node:Control,project:Callable,key:String,kind:String,id:String):
	if stale:survey(app,key,kind,id)
	for m in marks:
		var ring:=PackedVector2Array()
		for i in 25:ring.append(project.call(m.at+Vector2.RIGHT.rotated(i*TAU/24)*m.r,m.high+.04))
		if m.level>0:
			if Geometry2D.triangulate_polygon(ring.slice(0,24)).size():node.draw_colored_polygon(ring.slice(0,24),Color(IN,.10+.07*m.level))
			node.draw_polyline(ring,IN,1.5+m.level*.7,true)
		else:for i in range(0,24,3):node.draw_polyline(ring.slice(i,i+3),Color(OUT,.9),2.,true)
