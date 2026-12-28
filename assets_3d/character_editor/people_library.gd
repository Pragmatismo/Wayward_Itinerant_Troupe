extends RefCounted
const Layers=preload("res://layers.gd")
const A=preload("res://appearance.gd")
const T=preload("res://temperament.gd")
const Regions=preload("res://tattoo_regions.gd")
const HAIR_PALETTES={
	"Fixed":[],
	"Natural":["211b17","38281d","543123","835135","a36c40","a54928","ceb174","ebce93"],
	"Grey and white":["655f59","777777","a3a09b","c7c5bf","ebe6df","f8f7f2"],
	"Alt":["143c94","006d78","278d61","54208f","a639bb","cb1f64"],
	"Glam":["fff2cf","e6dcda","ebc6b0","e6b875","ce907a","f7e0ee"]}
const KINDS=["Unique","Group"]

static func templates(root):
	var result=[]
	for kind in ["Group"]:
		var dir=root.path_join("characters/"+kind.to_lower()+"s")
		if not Layers.has_dir(dir):continue
		for filename in Layers.files(dir):
			if filename.get_extension()!="json":continue
			var path=dir.path_join(filename)
			var data=JSON.parse_string(Layers.text(path))
			if valid_template(data,kind):
				result.append([Layers.at(path),data])
	return result

# --- One person, one file ---------------------------------------------------
# A unique character is their looks with everything else about them alongside. None of it
# has to be there. The game makes up whatever is missing, the same way each time.
#   about    {age, says, home, job, status, loves, hates}
#   story    what guests read in the filofax    notes   for you, never shown
#   lines    things only they say, written like people/voices/talk.txt, where A is them
#   links    {"jin": {"says": "sister", "bond": 80}}
#   states   {"Pink hair": {"hair": "e05fa0", ...}}, only what is different
#   state    the one to start in, if not their usual self
const DEEP=["about","personality","links"]

static func uniques(root)->Dictionary:
	var paths=[]
	var out={}
	var list=A.collection(root,paths)
	for i in list.size():out[paths[i].get_file().get_basename()]={"doc":list[i],"path":paths[i],"local":Layers.project!="" and paths[i].begins_with(Layers.project+"/")}
	return out

# Which file somebody lives in, by id. The project's own version hides the library's.
static func home(root,id)->String:return A.person_path(root,id)

static func as_state(doc:Dictionary,state:="")->Dictionary:
	var out=doc.duplicate(true)
	var changes=doc.get("states",{}).get(state,{}) if state else {}
	out.erase("states")
	out.erase("state")
	for key in changes:
		if key=="what":continue
		if key in DEEP and changes[key] is Dictionary:
			if not out.get(key) is Dictionary:out[key]={}
			for k in changes[key]:
				if changes[key][k]==null:out[key].erase(k)
				else:out[key][k]=changes[key][k]
		elif changes[key]==null:out.erase(key)
		else:out[key]=changes[key].duplicate(true) if changes[key] is Dictionary or changes[key] is Array else changes[key]
	return out

# What has to be written down to get from one to the other.
static func changes(from:Dictionary,to:Dictionary)->Dictionary:
	var out={}
	for key in to:
		if key in ["states","state","person","as","name","version"] or same(from.get(key),to[key]):continue
		if key in DEEP and to[key] is Dictionary:
			var was=from.get(key,{})
			var part={}
			for k in to[key]:if not same(was.get(k,50 if key=="personality" else null),to[key][k]):part[k]=to[key][k]
			for k in was:if not to[key].has(k):part[k]=null
			if part:out[key]=part
		else:out[key]=to[key].duplicate(true) if to[key] is Dictionary or to[key] is Array else to[key]
	for key in from:if key not in ["states","state","person","as","name","version"] and not to.has(key):out[key]=null
	return out

# 1 and 1.0 are the same once they have been through a file.
static func same(a,b)->bool:return JSON.stringify(JSON.parse_string(JSON.stringify(a)),"",true)==JSON.stringify(JSON.parse_string(JSON.stringify(b)),"",true)

# What has nothing to do with how they look.
static func looks_only(doc:Dictionary)->Dictionary:
	var out=as_state(doc)
	for key in ["about","story","notes","lines","links","wardrobe","person","as"]:out.erase(key)
	return out

# Changes when their wardrobe does.
static func look(b:Dictionary)->String:return JSON.stringify(JSON.parse_string(JSON.stringify(b.get("wardrobe",{}))),"",true).md5_text()

# Always these clothes, in place of a wardrobe to choose from.
static func only(clothes_on:Dictionary)->Dictionary:
	var out={}
	for slot in clothes_on:out[slot]={"chance":100,"groups":{},"items":{clothes_on[slot]:true}}
	return out

# Clothes for a person who is picked by name. The same ones every time, until their wardrobe changes.
static func clothes(rules,catalogue,body:Dictionary,id:String)->Dictionary:
	var keep=randi()
	seed(hash(id+body.get("as","")+JSON.stringify(body.get("wardrobe",{}),"",true)))
	var out=rules.choose(catalogue,body.wardrobe,body.model) if body.get("wardrobe",{}) else {"tops":"tee_plain","bottoms":"shorts_plain"}
	seed(keep)
	return out

static func valid_template(spec,kind):
	if not spec is Dictionary or spec.get("kind")!=kind or not A.valid(spec.get("body")):return false
	if not spec.get("ranges") is Dictionary or not spec.get("shuffle",[]) is Array:return false
	if not spec.get("trait_ranges",{}) is Dictionary:return false
	for limits in spec.get("trait_ranges",{}).values():
		if not limits is Array or limits.size()!=2:return false
		for v in limits:
			if typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(v) or v<0 or v>100:return false
		if limits[0]>limits[1]:return false
	if spec.has("frames"):
		if not spec.frames is Dictionary:return false
		for model in FRAMES:
			var frame=spec.frames.get(model)
			if not frame is Dictionary:return false
			for field in ["values","ranges","palette","styles","random"]:
				if not frame.get(field) is Dictionary:return false
			if not valid_ranges(frame.ranges):return false
			var check=spec.body.duplicate()
			for key in KEYS+["skin","pattern","hair","hairstyle"]:
				if not frame.values.has(key):return false
				check[key]=frame.values[key]
			if not A.valid(check):return false
			for key in ["skin","pattern"]:
				if not frame.random.get(key) is bool:return false
			if not frame.get("body_palette",{}) is Dictionary:return false
			for values in [frame.palette,frame.styles,frame.get("body_palette",{})]:
				for v in values.values():
					if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v) or v<0 or v>100:return false
	return valid_ranges(spec.ranges)

static func valid_ranges(ranges):
	for key in ranges:
		if key not in KEYS:return false
		var pair=ranges[key]
		if not pair is Array or pair.size()!=2:return false
		for v in pair:
			if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v):return false
		if pair[0]>pair[1]:return false
		var lo=.96 if key=="height" else (0. if key in A.DETAILS else -1.)
		var hi=1.04 if key=="height" else A.maximum(key)
		if pair[0]<lo or pair[1]>hi:return false
	return true

const FRAMES=["mara","leo"]
const KEYS=A.CONTROLS+A.DETAILS+["height"]
static func profiles(spec):
	if spec.has("frames"):
		var saved=spec.frames.duplicate(true)
		for frame in saved.values():
			if not frame.has("body_palette"):frame.body_palette=T.WEIGHTS.duplicate()
			for key in T.HAIR:
				if not frame.body_palette.has(key):frame.body_palette[key]=0
			for name in HAIR_PALETTES:
				if name!="Fixed" and not frame.palette.has(name):frame.palette[name]=0
			for name in A.Cuts.STYLES:
				if not frame.styles.has(name):frame.styles[name]=0
		return saved
	var flags=spec.get("shuffle",[])
	var mode=spec.get("hair_mode","Natural" if "hair" in flags else "Fixed")
	var frame={"body_palette":T.WEIGHTS.duplicate(),"values":{},"ranges":spec.ranges.duplicate(true),"palette":{},"styles":{},"random":{}}
	for key in KEYS+["hair","hairstyle","skin","pattern"]:frame.values[key]=spec.body[key]
	for key in ["skin","pattern"]:frame.random[key]=key in flags
	for key in HAIR_PALETTES:
		if key!="Fixed":frame.palette[key]=100 if key==mode else 0
	for key in A.Cuts.STYLES:frame.styles[key]=100 if "hairstyle" in flags else 0
	return {"mara":frame,"leo":frame.duplicate(true)}

static func sample(spec,root="",regions=null,forced=""):
	var d=spec.body.duplicate(true)
	var random=A.random_adult()
	if forced in FRAMES:d.model=forced
	elif "model" in spec.get("shuffle",[]):d.model=random.model
	var frame=spec.frames[d.model] if spec.has("frames") else profiles(spec)[d.model]
	for key in KEYS+["hair","hairstyle","skin","pattern"]:d[key]=frame.values[key]
	for key in ["skin","pattern"]:
		if frame.random.get(key,false):d[key]=random[key]
	for key in frame.ranges:
		if key not in KEYS:continue
		var pair=frame.ranges[key]
		d[key]=randf_range(pair[0],pair[1])
	var picker=preload("res://wardrobe_rules.gd")
	T.roll(d,T.ranges(spec))
	d.body_hair=T.shade(picker.weighted(frame.get("body_palette",T.WEIGHTS)))
	var palette=picker.weighted(frame.palette)
	if palette:d.hair=HAIR_PALETTES[palette].pick_random()
	var cut=picker.weighted(frame.styles)
	if cut:d.hairstyle=cut
	if root and (regions or spec.has("tattoo_rules")):
		if not regions:
			regions=Regions.new()
			regions.configure(spec.tattoo_rules)
		d.tattoos=regions.roll(root,d.model)
	return d
