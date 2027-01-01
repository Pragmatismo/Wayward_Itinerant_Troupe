extends RefCounted
## The story, as files. worlds/<world>/world.json has who is in it, the music and what gets said
## at any party. worlds/<world>/stages has one file for each stage, played in the order of their
## names. worlds/<world>/party.map is where the party is, and opens in the map editor.
## A world with "after" in it comes after the one that names. Also how well you have done so far.
const WORLDS:="res://worlds"
const MEDALS:=["diamond","gold","silver","bronze"]
const FILE:="user://masquerade.cfg"
const Creature=preload("res://runtime/animals/creature.gd")
var id:=""
var world:={}
var stages:=[]
var best:={}              # "world/stage" -> seconds
var keep:=true

static func names()->Array:
	var out:=[]
	var left:={}
	for dir in DirAccess.get_directories_at(WORLDS):if FileAccess.file_exists("%s/%s/world.json"%[WORLDS,dir]):left[dir]=json("%s/%s/world.json"%[WORLDS,dir])
	while left:
		var now:=left.keys().filter(func(id):return not left.has(left[id].get("after","")))
		if now.is_empty():now=left.keys()
		for id in now:
			out.append(id)
			left.erase(id)
	return out

# What each world is called, in order.
static func titles()->Array:return names().map(func(id):return [id,json("%s/%s/world.json"%[WORLDS,id]).title])

# Where it was last time.
static func last()->String:
	var file:=ConfigFile.new()
	var all:=names()
	var id:String=file.get_value("front","world","") if file.load(FILE)==OK else ""
	return id if id in all else all[0]

func remember():
	if not keep:return
	var file:=ConfigFile.new()
	file.load(FILE)
	file.set_value("front","world",id)
	file.save(FILE)

static func json(path:String)->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary:return d
	push_error(path+" cannot be read")
	return {}

func open(name:String):
	id=name
	keep="--check" not in OS.get_cmdline_user_args()
	world=json("%s/%s/world.json"%[WORLDS,id])
	stages.clear()
	for file in DirAccess.get_files_at("%s/%s/stages"%[WORLDS,id]):
		if file.get_extension()!="json":continue
		var s:=json("%s/%s/stages/%s"%[WORLDS,id,file])
		s.id=file.get_basename()
		stages.append(s)
	stages.sort_custom(func(a,b):return a.id.naturalnocasecmp_to(b.id)<0)
	var file:=ConfigFile.new()
	if keep and file.load(FILE)==OK and file.has_section("best"):for key in file.get_section_keys("best"):best[key]=float(file.get_value("best",key))

func folder(name:String)->String:return "%s/%s/%s"%[WORLDS,id,name]

# The place to run about in for this stage: what the world always has, and what this stage changes.
func level(n:int)->Dictionary:
	var l:Dictionary=world.get("level",{}).duplicate(true)
	l.merge(stages[n].get("level",{}),true)
	l.title=stages[n].title
	l.stage=n
	l.put=stages[n].get("put",[])
	var most:={}
	for s in stages:
		for h in s.get("level",{}).get("hire",world.get("level",{}).get("hire",[])):
			if not most.has(h.job) or h.get("count",1)>most[h.job].get("count",1):most[h.job]=h
	l.everybody=most.values()
	return l

func party(scene:Dictionary)->Dictionary:
	var n:int=clampi(scene.get("stage",0),0,stages.size()-1)
	return {"title":world.title,"project":world.level.project,"map":"party","file":folder("party.map"),"script":"res://party.gd","people":false,"time":stages[n].get("party",18.),"start":[2,0],"scene":scene}

# --- What counts ------------------------------------------------------------

# {"slot":"head"}, {"asset":["lipstick"]}, {"tag":"food"}, {"variant":["Top hat"]} or {"whose":"Ted Furrow"}, all of what is there.
static func suits(want:Dictionary,what:Dictionary)->bool:
	if want.has("asset") and what.asset not in want.asset:return false
	if want.has("variant") and what.get("variant","") not in want.variant:return false
	# Off somebody in particular.
	if want.has("whose") and (not is_instance_valid(what.get("of")) or what.of.identity.name!=want.whose):return false
	if want.has("slot"):
		var way:=Creature.way(what)
		if way.is_empty() or way.slot!=want.slot:return false
	if want.has("tag") and want.tag not in Creature.tags(what.asset):return false
	return true

static func named(text:String)->Dictionary:
	var b:=text.split("|")
	return {"asset":b[0],"variant":b[1] if b.size()>1 else "","state":b[2] if b.size()>2 else ""}

# --- How well it went -------------------------------------------------------

func medal(n:int,seconds:float)->String:
	var times:Dictionary=stages[n].get("medals",{})
	for m in MEDALS:if times.has(m) and seconds<=float(times[m]):return m
	return ""

# 3 for the best there is, down to 0 for turning up.
static func joy(m:String)->int:return {"diamond":3,"gold":3,"silver":2,"bronze":1}.get(m,0)

func done(n:int)->bool:return best.has(id+"/"+stages[n].id)
func time(n:int)->float:return best.get(id+"/"+stages[n].id,INF)
func reached()->int:
	for n in stages.size():if not done(n):return n
	return stages.size()

# True if that is the best so far.
func record(n:int,seconds:float)->bool:
	var key:String=id+"/"+stages[n].id
	if seconds>=best.get(key,INF):return false
	best[key]=seconds
	if keep:
		var file:=ConfigFile.new()
		file.load(FILE)
		file.set_value("best",key,seconds)
		file.save(FILE)
	return true

static func clock(seconds:float)->String:
	return "%d:%04.1f"%[int(seconds/60.),fmod(floorf(seconds*10.)/10.,60.)]
static func about(seconds:float)->String:return "%d:%02d"%[int(seconds)/60,int(seconds)%60]
