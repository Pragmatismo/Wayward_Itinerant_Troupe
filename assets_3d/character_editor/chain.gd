extends RefCounted
const Layers=preload("res://layers.gd")
const MAINTENANCE=["station","collect","empty","mop","return","patrol","dishes","wash","escort","solitaire","magazine","loiter","check_in","nails","telephone","conversation","stretch","watch","notes","checkout","restock","lean","polish","cook","carry_out","clear_old","repair","stow","away","errand","television","chase"]
const OPS=["Service","Maintain","Use","Find","Move","Activity","Act","Stroll","Creature","Spot","Share","Place","Swim","Duty","Offer","Wait","Chance","Check","Change","Call","Finish"]
# Where a Stroll can go. A number after it is how many legs. @ and an activity goes up to
# something that belongs to it, to have a look.
# What to do with an animal. After it, which kinds will do, with | between them.
const CREATURE=["stroke","fetch","feed","photo","look"]
const WALKS=["shore","flowers","zone","spot","music","floor","people"]
var book={}
var doc={}
var at=""
var stack=[]
var visits={}
var memory={}
var budget=256
var note=""
var failed=false
var waiting=false
var until=0.
var goal=""
var done=false

static func scan(folder,files={}):
	if not Layers.has_dir(folder):return files
	for sub in Layers.dirs(folder):
		if not sub.begins_with("."):scan(folder.path_join(sub),files)
	for name in Layers.files(folder):
		if name.get_extension()!="beh":continue
		var path=folder.path_join(name)
		var d=JSON.parse_string(Layers.text(path))
		if d is Dictionary and not error(d):
			d._path=path
			files[d.id]=d
	return files

static func error(d):
	for k in ["id","name","need","start"]:
		if not d.get(k) is String or not d[k].strip_edges():return "Missing "+k
	if not d.get("nodes") is Dictionary or not d.nodes.has(d.start):return "Choose a start step"
	if d.nodes.size()>256:return "Too many steps"
	var finish=false
	for key in d.nodes:
		var n=d.nodes[key]
		if not n is Dictionary or n.get("op") not in OPS:return "Unknown step "+key
		if not n.get("title") is String or not n.get("arg","") is String:return "Invalid title or argument"
		for field in ["x","y","chance","rain","bias","min","max","seconds","longest","radius"]:
			if typeof(n.get(field,0)) not in [TYPE_INT,TYPE_FLOAT]:return "Invalid "+field
		if n.op=="Maintain" and n.get("arg","") not in MAINTENANCE:return "Choose a maintenance action"
		if n.op=="Service" and n.get("arg","") not in ["hunger","thirst","eat","toilet"]:return "Choose a valid service"
		if n.op=="Stroll" and n.get("arg","").get_slice(" ",0) not in WALKS and not n.get("arg","").begins_with("@"):return "Choose where to stroll"
		if n.op=="Creature" and n.get("arg","").get_slice(" ",0) not in CREATURE:return "Choose what to do with it"
		if n.op in ["Call","Activity","Change","Act","Spot","Share","Place","Offer"] and not n.get("arg",""):return "Set the argument for "+n.title
		if n.op=="Finish":finish=true
		elif not n.get("yes",""):return "Connect "+key
		for pin in ["yes","no"]:
			if n.get(pin,"") and not d.nodes.has(n[pin]):return "Missing destination at "+key
	return "" if finish else "Add a Finish step"

func start(library,entry):
	book=library
	doc=entry
	at=doc.start

func advance(ok):
	waiting=false
	var n=doc.nodes[at]
	var target=n.get("yes" if ok else "no","")
	if not target:
		if stack:
			var parent=stack.pop_back()
			doc=parent[0]
			at=parent[1]
			advance(ok)
		else:
			failed=not ok
			at=""
	else:at=target

# External actions pause here until the sandbox confirms completion.
func step(traits,rain,flags,stock):
	if not at:return {}
	budget-=1
	if budget<0:
		at=""
		failed=true
		note="Step limit reached"
		return {}
	var n=doc.nodes[at]
	var id=doc.id+"/"+at
	visits[id]=visits.get(id,0)+1
	var count=visits[id]
	var arg=n.get("arg","")
	note=n.get("title",n.op)
	match n.op:
		"Finish":advance(true)
		"Call":
			if not book.has(arg) or stack.size()>=8:advance(false)
			else:
				stack.append([doc,at])
				doc=book[arg]
				at=doc.start
		"Chance":
			var odds=clampf(n.get("chance",50)+rain*n.get("rain",0)+(traits.get(arg,50)-50)*n.get("bias",0),0,100)
			var roll=randi_range(1,100)
			var yes=count<=n.get("min",0) or (count<=n.get("max",20) and roll<=odds)
			if count<=n.get("min",0):note+=" · minimum · yes"
			elif count>n.get("max",20):note+=" · limit · no"
			else:note+=" · %d%% rolled %d · %s"%[odds,roll,"yes" if yes else "no"]
			advance(yes)
		"Check":
			var yes=rain>0 if arg=="rain" else (flags.has(arg) or stock.has(arg) or traits.get(arg,-1)>=n.get("chance",50))
			advance(yes)
		_:return n
	return {}
