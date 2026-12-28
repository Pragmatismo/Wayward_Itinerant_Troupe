extends RefCounted
## One hotel and its floors. brochure.json beside the maps keeps the wording and
## picture angle people chose. Maps themselves are never changed.
const Layers=preload("res://layers.gd")
const Plan=preload("res://plan.gd")
const Lib=preload("res://brochure/activity_library.gd")
var folder:=""
var title:=""
var floors:=[]
var start:=0
var saved:={}

static func read_map(path:String)->Dictionary:
	var doc=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not Plan.valid(doc):return {}
	Plan.normalize_positions(doc)
	return doc

# game.json already lists which maps belong together.
static func from_game(path:String):
	var config:=Layers.config(path.get_base_dir())
	if config.is_empty() or config.maps.is_empty():return null
	var d=new()
	d.folder=path.get_base_dir()
	d.title=str(config.get("title","Hotel")).capitalize()
	for id in config.maps:
		var info:Dictionary=config.maps[id]
		if id==config.get("start",""):d.start=d.floors.size()
		d.floors.append({"id":id,"name":info.name,"file":info.path,"doc":read_map(info.path),"staff_only":info.get("staff_only",false)})
	d.floors=d.floors.filter(func(f):return not f.doc.is_empty())
	if not Lib.live:
		var times:String=d.folder.path_join(config.get("schedule","schedule.json"))
		var plan=JSON.parse_string(FileAccess.get_file_as_string(times)) if FileAccess.file_exists(times) else {}
		Lib.hours=plan.get("places",{}) if plan is Dictionary else {}
	d.load_words()
	return d

# Works for a map on its own, or finds the hotel it belongs to. doc may be unsaved.
static func from_map(path:String,doc:Dictionary):
	var d=null
	if path:
		var home:=Layers.owner(path)
		if home:d=from_game(home.path_join("game.json"))
		if d:
			for f in d.floors:
				if f.file==ProjectSettings.globalize_path(path).simplify_path():
					f.doc=doc
					return d
	if not Lib.live:Lib.hours={}
	d=new()
	d.folder=path.get_base_dir() if path else ""
	var name:=path.get_file().get_basename().replace("_"," ").capitalize() if path else "New map"
	d.title=name
	d.floors=[{"id":path.get_file().get_basename() if path else "map","name":name,"file":path.get_file(),"doc":doc,"staff_only":false}]
	d.load_words()
	return d

func load_words():
	var path:=folder.path_join("brochure.json")
	if folder and FileAccess.file_exists(path):
		var data=JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:saved=data

# floor is an index, or -1 for the whole hotel.
func key(floor:int)->String:return "hotel" if floor<0 else str(floors[floor].id)

func words(floor:int)->Dictionary:
	var row:Dictionary=saved.get(key(floor),{}).duplicate(true)
	if not row.has("title"):row.title=title if floor<0 or floors.size()==1 else floors[floor].name
	return row

func report(floor:int)->Dictionary:
	var survey=load("res://brochure/survey.gd").new()
	return survey.hotel(floors if floor<0 else [floors[floor]])

func photo_floor(floor:int)->int:return start if floor<0 else floor

# Saves the wording, a small summary other games can read, and the page itself.
func store(floor:int,row:Dictionary,result:Dictionary,page:Image)->String:
	row=row.duplicate(true)
	row.ratings={}
	row.offers={}
	for need in result.needs:
		row.ratings[need]=result.needs[need].stars
		row.offers[need]=result.needs[need].offers.map(func(o):return o.id)
	row.basics=result.basics
	saved[key(floor)]=row
	var file:=FileAccess.open(folder.path_join("brochure.json"),FileAccess.WRITE)
	if not file:return ""
	file.store_string(JSON.stringify(saved,"  ")+"\n")
	file.close()
	var target:=folder.path_join("brochure.png" if floor<0 else "brochure_%s.png"%key(floor))
	return target if page.save_png(target)==OK else ""
