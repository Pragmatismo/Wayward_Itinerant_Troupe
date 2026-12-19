extends RefCounted
const A=preload("res://appearance.gd")
const Regions=preload("res://tattoo_regions.gd")
const HAIR_PALETTES={
	"Fixed":[],
	"Natural":["211b17","38281d","543123","835135","a36c40","a54928","ceb174","ebce93"],
	"Grey and white":["655f59","777777","a3a09b","c7c5bf","ebe6df","f8f7f2"],
	"Alt":["143c94","006d78","278d61","54208f","a639bb","cb1f64"],
	"Glam":["fff2cf","e6dcda","ebc6b0","e6b875","ce907a","f7e0ee"]}
const KINDS=["Unique","Group","Job"]

static func templates(root):
	var result=[]
	for kind in ["Group","Job"]:
		var dir=root.path_join("characters/"+kind.to_lower()+"s")
		if not DirAccess.dir_exists_absolute(dir):continue
		for filename in DirAccess.get_files_at(dir):
			if filename.get_extension()!="json":continue
			var path=dir.path_join(filename)
			var data=JSON.parse_string(FileAccess.get_file_as_string(path))
			if valid_template(data,kind):
				result.append([path,data])
	return result

static func valid_template(spec,kind):
	if not spec is Dictionary or spec.get("kind")!=kind or not A.valid(spec.get("body")):return false
	if not spec.get("ranges") is Dictionary or not spec.get("shuffle",[]) is Array:return false
	for key in spec.ranges:
		var pair=spec.ranges[key]
		if not pair is Array or pair.size()!=2:return false
		for v in pair:
			if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v):return false
		if pair[0]>pair[1]:return false
		var lo=.96 if key=="height" else (0. if key in A.DETAILS else -1.)
		var hi=1.04 if key=="height" else A.maximum(key)
		if pair[0]<lo or pair[1]>hi:return false
	return true

static func sample(spec,root="",regions=null):
	var d=spec.body.duplicate(true)
	var random=A.random_adult()
	for key in spec.get("shuffle",[]):
		if key in ["model","hairstyle","skin","hair","pattern"]:d[key]=random[key]
	for key in spec.ranges:
		if key not in A.CONTROLS+A.DETAILS+["height"]:continue
		var pair=spec.ranges[key]
		var lo=.96 if key=="height" else (0. if key in A.DETAILS else -1.)
		var hi=1.04 if key=="height" else A.maximum(key)
		d[key]=clampf(randf_range(pair[0],pair[1]),lo,hi)
	var mode=spec.get("hair_mode","Natural" if "hair" in spec.get("shuffle",[]) else "Fixed")
	var choices=HAIR_PALETTES.get(mode,[])
	if choices:d.hair=choices.pick_random()
	elif mode=="Fixed":d.hair=spec.body.hair
	if root and (regions or spec.has("tattoo_rules")):
		if not regions:
			regions=Regions.new()
			regions.configure(spec.tattoo_rules)
		d.tattoos=regions.roll(root,d.model)
	return d
