extends RefCounted
## The needs tree, every activity and the part each object plays in them.
## Files live in assets_3d/activities. See guides/guests.md.
const ORDER=["excitement","relaxation","wellness","connection","discovery","indulgence"]
static var root:=""
static var tree:={}
static var activities:={}
static var objects:={}
static var jobs:={}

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
	jobs={}
	for file in DirAccess.get_files_at(base.path_join("jobs")):
		if file.get_extension()=="json":
			var job:=load_json(base.path_join("jobs").path_join(file))
			jobs[job.get("id","")]=job.get("parent","")

static func load_json(path:String)->Dictionary:
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:return data
	push_warning("Could not read "+path)
	return {}

static func scan(need:String,branch:String):
	var folder:=root.path_join(need).path_join(branch)
	for sub in DirAccess.get_directories_at(folder):scan(need,branch.path_join(sub))
	for file in DirAccess.get_files_at(folder):
		if file.get_extension()!="json":continue
		var a:=load_json(folder.path_join(file))
		a.id=file.get_basename()
		a.need=need
		a.path=branch
		a.branch=branch.get_slice("/",0)
		activities[a.id]=a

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
	return a.get("place",tree.needs[a.need].branches.get(a.branch,{}).get("place",a.name))

# Rows for the object library: [need, heading] pairs an object belongs under.
static func headings(model:String)->Array:
	var rows:=[]
	for id in objects.get(model,{}):
		var a:Dictionary=activities[id]
		var top:Dictionary=tree.needs.get(a.need,tree.get(a.need,{}))
		rows.append({"need":a.need,"group":top.title,"activity":a.name,"id":id,"part":objects[model][id].part})
	return rows
