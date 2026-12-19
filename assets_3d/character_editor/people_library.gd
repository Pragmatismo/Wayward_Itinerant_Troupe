extends RefCounted
const A=preload("res://appearance.gd")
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

static func sample(spec):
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
	return d
