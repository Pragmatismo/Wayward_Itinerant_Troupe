extends RefCounted
## A job owns work rules. People keep their appearance, personality and personal clothes.
const Layers=preload("res://layers.gd")
const Graph=preload("res://interactions.gd")
const Rules=preload("res://wardrobe_rules.gd")
const LANES=["Reactive","Routine","Idle"]
const FIELDS=["need","interval","staff","styles","description","quarters"]
const MAPS=["tasks","uniform","equipment"]
const FLAGS=["dirty","empty_glasses","low_stock","empty","broken","occupied","untidy"]

static func scan(root):
	var jobs={}
	if not Layers.has_dir(root):return jobs
	for file in Layers.files(root):
		if file.get_extension()!="json":continue
		var d=JSON.parse_string(Layers.text(root.path_join(file)))
		if d is Dictionary and d.get("id")==file.get_basename() and Graph.valid_id(d.id) and d.get("name") is String:
			jobs[d.id]=d
	return jobs

static func lineage(book,d):
	var ids=[]
	while d:
		if d.id in ids:return []
		ids.push_front(d.id)
		var parent=d.get("parent","")
		if not parent:return ids
		d=book.get(parent,{})
	return []

static func resolve(book,d):
	var result={"id":d.id,"name":d.name,"need":"work","interval":[45,90],"staff":true,"description":"","styles":[],"tasks":{},"uniform":{},"equipment":{}}
	var ids=lineage(book,d)
	if not ids:return {}
	for id in ids:
		var source=d if id==d.id else book[id]
		for key in FIELDS:
			if source.has(key):result[key]=source[key]
		for key in MAPS:result[key].merge(source.get(key,{}),true)
	return result.duplicate(true)

static func outfit(personal,uniform,selection):
	var worn=personal.duplicate()
	for key in uniform:
		var mode=uniform[key].get("mode","replace")
		if mode=="keep":continue
		if mode=="remove":
			worn.erase(key)
			continue
		if not selection.has(key):
			if mode=="replace":worn.erase(key)
			continue
		if key=="full":
			worn.erase("tops")
			worn.erase("bottoms")
		elif key in ["tops","bottoms"]:worn.erase("full")
		worn[key]=selection[key]
	return worn

static func styles_for(job,id):
	var style=job.tasks.get(id,{}).get("style","")
	return [style]+job.styles if style else job.styles

static func choose(job,lane,available,request=""):
	var weights={}
	var priority=-1
	for id in job.tasks:
		var cfg=job.tasks[id]
		if id not in available or not cfg.enabled or cfg.lane!=lane or cfg.weight<=0:continue
		if lane=="Reactive":
			if request and cfg.get("request","") not in ["",request]:continue
			if cfg.priority<priority:continue
			if cfg.priority>priority:
				weights.clear()
				priority=cfg.priority
		weights[id]=cfg.weight
	return Rules.weighted(weights)

static func inspect(job,chains,items):
	var result={"items":{},"warnings":[],"paths":{}}
	var pending=[]
	for id in job.tasks:
		if job.tasks[id].enabled:pending.append(id)
	for id in chains:
		if chains[id].need==job.need and not job.tasks.has(id):pending.append(id)
	var seen={}
	while pending:
		var id=pending.pop_back()
		if seen.has(id):continue
		seen[id]=true
		if not chains.has(id):
			result.warnings.append("Missing chain · "+id)
			continue
		var chain=chains[id]
		var remembered={}
		for node in chain.nodes.values():
			if node.has("remember"):remembered[node.remember]=node.get("models","")
		for node in chain.nodes.values():
			if node.op=="Call":pending.append(node.arg)
			if node.op=="Maintain" and node.arg in ["magazine","solitaire","nails","conversation","watch","stretch","telephone","notes","check_in"]:
				include_item(result,"staff_chair",chain.name)
				result.paths.staff_chair=Graph.resolve(styles_for(job,id),"object","staff_chair")
				if node.arg=="check_in":include_item(result,"lobby_desk",chain.name)
			if node.op=="Maintain" and node.arg in ["checkout","lean","polish"]:
				include_item(result,"shop_counter",chain.name)
				result.paths.shop_counter=Graph.resolve(styles_for(job,id),"object","shop_counter")
			if node.op=="Maintain" and node.arg in ["cook","carry_out"]:
				for model in ["prep_bench","four_hob_range"] if node.arg=="cook" else ["prep_bench","buffet_table","bain_marie"]:
					include_item(result,model,chain.name)
					result.paths[model]=Graph.resolve(styles_for(job,id),"object",model)
			if node.op=="Maintain" and node.arg in ["repair","stow","away","errand"]:include_item(result,"tool_case",chain.name)
			if node.op=="Maintain" and node.arg=="television":
				for model in ["staff_crt","hotel_tv"]:include_item(result,model,chain.name)
			if node.op=="Maintain" and node.arg=="restock":include_item(result,"kitchen_rack",chain.name)
			if node.op not in ["Find","Use","Service"]:continue
			var targets=node.get("models","")
			if targets.begins_with("$"):targets=remembered.get(targets.substr(1),"")
			for key in targets.replace(" ","").split(",",false):
				if key.begins_with("$"):continue
				var candidates=[key]
				if key.begins_with("#") or key.begins_with("/"):
					candidates=items.keys().filter(func(k):return (key.substr(1) in items[k].get("tags",[]) if key[0]=="#" else items[k].get("category","").begins_with(key.substr(1))))
					if not candidates:result.warnings.append("No matches · "+key)
				for model in candidates:
					if node.get("weights",{}).get(model,100)<=0:continue
					include_item(result,model,chain.name)
					if node.op!="Use":continue
					var path=Graph.resolve(styles_for(job,id)+[chain.get("style","")],"object",model)
					if path:result.paths[model]=path
					var graph=JSON.parse_string(Layers.text(path)) if path else {}
					if not graph:
						result.warnings.append("Missing animation · "+model)
						continue
					for action in node.get("arg","").replace(" ","").split(",",false):
						if not graph.actions.has(action):
							result.warnings.append("Missing action · "+model+" / "+action)
							continue
						var beat=graph.actions[action]
						for props in beat.get("props",{}).values():
							for prop in props:include_item(result,prop.asset,chain.name)
	for id in job.equipment:
		if job.equipment[id] and not result.items.has(id):result.items[id]=[]
	for id in result.items:
		if not items.has(id):result.warnings.append("Missing item · "+id)
	return result

static func include_item(result,id,title):
	if not result.items.has(id):result.items[id]=[]
	if title not in result.items[id]:result.items[id].append(title)
