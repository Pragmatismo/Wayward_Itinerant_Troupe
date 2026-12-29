extends RefCounted
## The needs tree, every activity and the part each object plays in them.
## Files live in assets_3d/activities. See guides/guests.md.
const Layers=preload("res://layers.gd")
const ORDER=["excitement","relaxation","wellness","connection","discovery","indulgence"]
static var root:=""
static var tree:={}
static var activities:={}
static var objects:={}
static var jobs:={}
# Counters somebody can stand behind, and what the shop sells.
static var counters:={}
static var shop:={}
# Opening times by place name, filled from the hotel schedule. Empty means the usual hours.
static var hours:={}
# True while a running hotel is in charge of them.
static var live:=false

# base is the assets_3d folder. Reads once unless asked to refresh.
static func read(base:String,again:=false):
	if not tree.is_empty() and not again:return
	root=base.path_join("activities")
	tree=load_json(root.path_join("needs.json"))
	activities={}
	for need in tree.get("needs",{}).keys()+["basics","work"]:scan(need,"")
	objects={}
	var table:=load_json(root.path_join("objects.json"))
	for model in table:
		var parts:={}
		for id in table[model]:
			if not activities.has(id):
				push_warning("objects.json: %s names unknown activity %s"%[model,id])
				continue
			var words:PackedStringArray=str(table[model][id]).split(" ")
			parts[id]={"part":words[0],"strength":float(words[1]) if words.size()>1 else 3.}
		objects[model]=parts
	counters=load_json(base.path_join("services.json")).get("counters",{})
	shop=load_json(base.path_join("shop.json"))
	jobs={}
	for file in Layers.files(base.path_join("jobs")):
		if file.get_extension()=="json":
			var job:=load_json(base.path_join("jobs").path_join(file))
			jobs[job.get("id","")]=job.get("parent","")

static func shelf(model:String)->bool:return shop.get("goods",{}).has(model)
static func staffable(model:String)->bool:return counters.has(model) or shelf(model)
# Is there anything on it to eat or drink?
static func edible(model:String,variant:String)->bool:
	return shop.get("goods",{}).get(model,{}).get(variant,[]).any(func(w):return shop.get("opened",{}).has(w[0]))

static func load_json(path:String)->Dictionary:
	var data=JSON.parse_string(Layers.text(path))
	if data is Dictionary:return data
	push_warning("Could not read "+path)
	return {}

static func scan(need:String,branch:String):
	var folder:=root.path_join(need).path_join(branch)
	for sub in Layers.dirs(folder):scan(need,branch.path_join(sub))
	for file in Layers.files(folder):
		if file.get_extension()!="json":continue
		var a:=load_json(folder.path_join(file))
		a.id=file.get_basename()
		a.need=need
		a.path=branch
		a.branch=branch.get_slice("/",0)
		activities[a.id]=a

# How a quarter of an hour of something leaves people. Words, so a new activity
# only has to pick two. Its need answers for it until then.
const ENERGY:=["very tiring","tiring","no effect","restful","very restful"]
const MOOD:=["strong negative","negative","no effect","positive","strong positive"]
static func feels(id:String)->Vector2i:
	var a:Dictionary=activities.get(id,{})
	var words:Dictionary=a.get("feels",tree.get("needs",{}).get(a.get("need",""),{}).get("feels",{}))
	return Vector2i(maxi(0,ENERGY.find(words.get("energy","no effect")))-2,maxi(0,MOOD.find(words.get("mood","no effect")))-2)

# --- Opening times, in minutes after midnight ---------------------------------

static func minutes(text)->int:
	if not text is String:return int(text)
	var bits:PackedStringArray=text.split(":")
	return int(bits[0])*60+(int(bits[1]) if bits.size()>1 else 0)

static func clock(at:float)->String:
	var m:=posmod(roundi(at),1440)
	var h:=m/60
	return "%d%s%s"%[(h+11)%12+1,":%02d"%(m%60) if m%60 else "","am" if h<12 else "pm"]

# [opens, closes], or nothing for a place that never shuts.
static func times(id:String)->Array:
	var row:Dictionary=hours.get(place_name(id),{})
	if row.get("always",activities[id].get("open","")=="always"):return []
	var usual:Dictionary=tree.get("hours",{})
	return [minutes(row.get("opens",usual.get("opens","7:00"))),minutes(row.get("closes",usual.get("closes","23:00")))]

static func times_text(id:String)->String:
	var t:=times(id)
	return "Open %s to %s"%[clock(t[0]),clock(t[1])] if t else "Always open"

static func is_need(id:String)->bool:
	return activities[id].need in ORDER

# A cleaner_classic can do whatever asks for a cleaner.
static func job_fits(job:String,wanted:String)->bool:
	for i in 12:
		if job==wanted:return true
		if job.is_empty():return false
		job=jobs.get(job,"")
	return false

static func place_name(id:String)->String:
	var a:Dictionary=activities[id]
	return a.get("place",tree.needs.get(a.need,{}).get("branches",{}).get(a.branch,{}).get("place",a.name))

# Rows for the object library: [need, heading] pairs an object belongs under.
static func headings(model:String)->Array:
	var rows:=[]
	for id in objects.get(model,{}):
		var a:Dictionary=activities[id]
		var top:Dictionary=tree.needs.get(a.need,tree.get(a.need,{}))
		rows.append({"need":a.need,"group":top.title,"activity":a.name,"id":id,"part":objects[model][id].part})
	return rows
