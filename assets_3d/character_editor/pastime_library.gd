extends "res://job_library.gd"
## A pastime is a job for somebody on holiday: what to wear, where to be, what to do there and
## roughly how long for. The rules are looser than work. See guides/pastimes.md.
const PARTS=["Arrive","Main","Easy","Leave"]
const OWN=["description","icon","wear","minutes","when","fair","most","suits","place","ground","at_least","styles","keep_on","share","brings"]
const LISTS=["tasks","things","uniform","equipment"]
const WEAR={"":"Whatever they have on","swimming":"Swimwear","relaxing":"Something comfortable","formal":"Something smart","sports":"Sports kit","wet-weather":"Rainwear","sleeping":"Nightwear"}
const TIMES=["morning","midday","afternoon","evening","night"]

static func blank(d:Dictionary)->Dictionary:
	return {"id":d.id,"name":d.get("name","New pastime"),"description":"","icon":"compass","need":"pastime","wear":"","minutes":[45,120],"when":"","fair":false,"most":4,
		"suits":{},"place":[],"ground":"","at_least":1,"styles":[],"keep_on":false,"share":70,"brings":[],"tasks":{},"things":{},"uniform":{},"equipment":{},"staff":false,"interval":[2,8]}

# With everything it takes from its parents filled in.
static func whole(book:Dictionary,d:Dictionary)->Dictionary:
	var out:=blank(d)
	var ids=lineage(book,d)
	if not ids:return {}
	for id in ids:
		var source:Dictionary=d if id==d.id else book[id]
		for key in OWN:if source.has(key):out[key]=source[key]
		for key in LISTS:out[key].merge(source.get(key,{}),true)
	return out.duplicate(true)

# Which tasks could come next in this part of it. A task can belong to more than one part.
static func possible(p:Dictionary,part:String,chains:Dictionary)->Dictionary:
	var out:={}
	for id in p.tasks:
		var t:Dictionary=p.tasks[id]
		if t.get("enabled",true) and part in t.get("lane","Main").split(" ") and t.get("weight",100)>0 and chains.has(id):out[id]=float(t.get("weight",100))
	return out

# Every model it has something to do with, and why: {model: [chain names or activity ids]}.
# labels is activities/objects.json as activity_library.gd reads it.
static func fittings(p:Dictionary,chains:Dictionary,items:Dictionary,labels:Dictionary)->Dictionary:
	var out:={}
	for id in p.things:
		if p.things[id]<=0:continue
		if labels.has(id) or items.has(id) and not labels.is_empty() and labels.get(id) is Dictionary:
			include(out,id,"use")
			continue
		for model in labels:
			if labels[model].get(id,{}).get("part","")=="active":include(out,model,id)
	for id in p.tasks:
		if p.tasks[id].get("enabled",true) and p.tasks[id].get("weight",100)>0:reach(out,id,chains,items,labels,[])
	for id in p.equipment:if p.equipment[id]:include(out,id,"pinned")
	return out

static func reach(out:Dictionary,id:String,chains:Dictionary,items:Dictionary,labels:Dictionary,seen:Array):
	if id in seen or not chains.has(id):return
	seen.append(id)
	var chain:Dictionary=chains[id]
	for n in chain.nodes.values():
		if n.op=="Call":reach(out,n.arg,chains,items,labels,seen)
		if n.op not in ["Find","Use","Service"]:continue
		for key in n.get("models","").replace(" ","").split(",",false):
			if key[0]=="$":continue
			if key[0]=="@":
				for model in labels:if labels[model].get(key.substr(1),{}).get("part","")=="active":include(out,model,chain.name)
			elif key[0]=="#":
				for model in items:if key.substr(1) in items[model].get("tags",[]):include(out,model,chain.name)
			elif key[0]=="/":
				for model in items:if items[model].get("category","").begins_with(key.substr(1)):include(out,model,chain.name)
			else:include(out,key,chain.name)

static func include(out:Dictionary,model:String,why:String):
	if not out.has(model):out[model]=[]
	if why not in out[model]:out[model].append(why)
