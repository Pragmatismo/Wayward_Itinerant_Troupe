extends RefCounted
const J=preload("res://jewellery.gd")
const G=preload("res://garment.gd")
const Party=preload("res://partywear.gd")
const SLOTS={
	"tops":["Top",0,1],"full":["One-piece",0,2],"bottoms":["Bottoms",0,3],"feet":["Socks",0,5],
	"ears":["Earrings",1,0],"high":["High neck",3,0],"face":["Face",1,1],"low":["Low neck",3,1],
	"wrist_R":["Wrist",1,2],"wrist_L":["Wrist",3,2],"ring_R":["Ring",1,3],"ring_L":["Ring",3,3],
	"ankle_R":["Ankle",1,5],"ankle_L":["Ankle",3,5],
	"head":["Head",4,0],"body":["Body",4,1],"legs":["Legs",4,3],"boots":["Feet",4,5]}
const CHANCES={"body":35,"head":30,"legs":50,"full":35,"boots":75,"feet":70}

static func catalogue(g,attached,jewellery):
	var all={}
	for key in SLOTS:all[key]=[]
	for item in g.items.values():
		all[item.slot].append([item.family,g.families[item.family].name,item.id,item.name,item.get("metal",item.get("design",["","eeeeee"])[1])])
	for item in attached:
		for i in item.variants.size():
			var v=item.variants[i]
			all["boots" if item.slot=="feet" else item.slot].append([item.id,item.name,item.id+"/"+str(i),v[0],v[1]])
	for key in J.SLOTS:
		for item in jewellery.values():
			if key.get_slice("_",0)!=item.slot:continue
			var group="Watches" if item.get("shape",item.id).ends_with("_watch") else ("Bracelets" if item.slot=="wrist" else J.SLOTS[key])
			if key=="face":group="Sunglasses" if item.get("shape",item.id).begins_with("sun_") else "Glasses"
			# Chains of office and the like are not given out with the spectacles.
			if item.get("shape",item.id) in Party.PIECES:group="Regalia"
			all[key].append([group,group,item.id,item.name,item.metal])
	return all

static func allows(access,key,item):
	var rule=access.get(key,{})
	return rule.get("items",{}).get(item[2],rule.get("groups",{}).get(item[0],false))

static func weighted(weights):
	var total=0.
	for weight in weights.values():total+=weight
	if total<=0:return ""
	var ticket=minf(randf(),.99999999)*total
	for key in weights:
		ticket-=weights[key]
		if ticket<0:return key
	return weights.keys().back()

static func probability_value(rule,area,field,key,model):
	var frame=rule.get("overrides",{}).get(model,{})
	if field=="chance":return frame.get(field,rule.get(field,CHANCES.get(area,100)))
	return frame.get(field,{}).get(key,rule.get(field,{}).get(key,100))

static func choose(all,access,model=""):
	var result={}
	for key in all:
		var rule=access.get(key,{})
		var chance=probability_value(rule,key,"chance","",model)
		if chance<=0 or (chance<100 and randf()*100.>=chance):continue
		var groups={}
		var weights={}
		for item in all[key]:
			if not allows(access,key,item):continue
			var weight=probability_value(rule,key,"item_weights",item[2],model)
			var category=probability_value(rule,key,"group_weights",item[0],model)
			if weight<=0 or category<=0:continue
			if not groups.has(item[0]):groups[item[0]]={}
			groups[item[0]][item[2]]=weight
			weights[item[0]]=category
		if weights:result[key]=weighted(groups[weighted(weights)])
	# A long attached nightshirt supplies its own skirt and sleep top.
	if result.get("body","").begins_with("nightshirt/"):
		for key in ["tops","bottoms","full","legs"]:result.erase(key)
	# A one-piece occupies both base slots.
	if result.has("full"):
		result.erase("tops")
		result.erase("bottoms")
	return result

static func recipe(selection):
	var outfit={"base":{},"outer":{},"extras":{}}
	for k in selection:
		var id=selection[k]
		if k in G.SLOTS:outfit.base[k]=id
		elif k in J.SLOTS:outfit.extras[k]=id
		else:outfit.outer["feet" if k=="boots" else k]=[id.get_slice("/",0),int(id.get_slice("/",1))]
	return outfit
