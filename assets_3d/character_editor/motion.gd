extends RefCounted
## Standalone pose sampler. Input rotations use the same neutral axes on both sides.
const Attachments = preload("res://attachments.gd")
const RIG = "wayward_adult_v1"
const FORMAT = "wayward-motion-1"
const BONES = ["root", "hips", "spine", "chest", "neck", "head",
	"upper_arm_L", "forearm_L", "hand_L", "upper_arm_R", "forearm_R", "hand_R",
	"thigh_L", "shin_L", "foot_L", "toe_L", "thigh_R", "shin_R", "foot_R", "toe_R",
	"fingers_L","tips_L","fingers_R","tips_R"]

static func empty() -> Dictionary:
	return {"name":"Untitled", "format":FORMAT, "rig":RIG, "fps":24, "frames":24,
		"loop":true, "tracks":{}}

static func number(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(v)

static func validate(data: Variant) -> String:
	if not data is Dictionary or data.get("format") != FORMAT or data.get("rig") != RIG:
		return "Expected a %s file for %s." % [FORMAT, RIG]
	if not data.get("name") is String or not data.get("loop") is bool or not data.get("tracks") is Dictionary:
		return "Missing or invalid name, loop or tracks."
	for field in ["frames", "fps"]:
		var v = data.get(field)
		if not number(v) or v < 1 or v > (120 if field == "fps" else 3600) or int(v) != v:
			return "Invalid %s." % field
	for bone in data.tracks:
		var rows = data.tracks[bone]
		if bone not in BONES or not rows is Array or rows.is_empty():
			return "Unknown joint or empty track: %s" % bone
		var previous := -1
		for row in rows:
			if not row is Array or (row.size() != 4 and not (bone in ["hips","root"] and row.size() == 7)):
				return "Invalid key length on %s." % bone
			for j in row.size():
				if not number(row[j]) or (j > 0 and abs(row[j]) > (180 if j < 4 else 10)):
					return "Invalid value on %s." % bone
			if row[0] <= previous or row[0] >= data.frames or int(row[0]) != row[0]:
				return "Keys must increase within the clip on %s." % bone
			previous = int(row[0])
	return Attachments.validate(data)

static func set_key(clip: Dictionary, bone: String, frame: int, values: Array) -> void:
	var rows: Array = clip.tracks.get(bone, [])
	var i := 0
	while i < rows.size() and rows[i][0] < frame:
		i += 1
	if i < rows.size() and rows[i][0] == frame:
		rows.remove_at(i)
	if not values.is_empty():
		rows.insert(i, [frame] + values)
	if rows.is_empty():
		clip.tracks.erase(bone)
	else:
		clip.tracks[bone] = rows

static func component(row: Array, axis: int) -> float:
	return row[axis] if axis < row.size() else 0.0

static func sample(clip: Dictionary, bone: String, time: float) -> Array:
	var rows: Array = clip.tracks.get(bone, [])
	var result := [0.0,0.0,0.0,0.0,0.0,0.0]
	if rows.is_empty():
		return result
	var t := fposmod(time,clip.frames) if clip.loop else clampf(time,rows[0][0],rows[-1][0])
	var lo := 0
	var hi := rows.size()
	while lo < hi:
		var mid := (lo + hi) >> 1
		if rows[mid][0] <= t:
			lo = mid + 1
		else:
			hi = mid
	var a: Array = rows[lo-1]
	var b: Array = rows[lo % rows.size()]
	var span := float(b[0]-a[0])
	if span <= 0:
		span += clip.frames
	var weight := fposmod(t-a[0],clip.frames) / span
	for i in 3:
		var x:float=a[i+1]
		result[i] = wrapf(x + wrapf(b[i+1]-x,-180,180)*weight,-180,180)
	# Most tracks have rotation only. A single missing translation key
	# still interpolates to zero, as in the editable clip format.
	if a.size()>4 or b.size()>4:
		for i in range(3,6):
			result[i] = lerpf(component(a,i+1),component(b,i+1),weight)
	return result

# Runtime actors have fixed proportions after loading. Editors can still
# change bone rests between samples and use the uncached path.
class Binding:
	var names:=PackedStringArray()
	var axes:Array[Basis]=[]
	var inverses:Array[Basis]=[]
	var rests:Array[Transform3D]=[]
	var neutral:Array[Quaternion]=[]

	func _init(sk:Skeleton3D):
		for i in sk.get_bone_count():
			var parent:=sk.get_bone_parent(i)
			var axis:=Basis.IDENTITY if parent<0 else sk.get_bone_global_rest(parent).basis.orthonormalized()
			var rest:=sk.get_bone_rest(i)
			names.append(sk.get_bone_name(i))
			axes.append(axis)
			inverses.append(axis.inverse())
			rests.append(rest)
			neutral.append((axis.inverse()*axis*rest.basis).orthonormalized().get_rotation_quaternion())

static func apply(sk: Skeleton3D, clip: Dictionary, frame: float, body_scale: float, binding:Binding=null) -> void:
	for i in sk.get_bone_count():
		var name:=binding.names[i] if binding else String(sk.get_bone_name(i))
		var rest:=binding.rests[i] if binding else sk.get_bone_rest(i)
		if binding and not clip.tracks.has(name):
			# Reset missing tracks too. A held prop or contact can drive them.
			sk.set_bone_pose_rotation(i,binding.neutral[i])
			sk.set_bone_pose_position(i,rest.origin)
			continue
		var v:=sample(clip,name,frame)
		var delta:=Basis.from_euler(Vector3(v[0],v[1],v[2])*PI/180.0)
		var axes:Basis
		if binding:axes=binding.axes[i]
		else:
			var parent:=sk.get_bone_parent(i)
			axes=Basis.IDENTITY if parent<0 else sk.get_bone_global_rest(parent).basis.orthonormalized()
		var inv:=binding.inverses[i] if binding else axes.inverse()
		var basis:=inv*delta*axes*rest.basis
		sk.set_bone_pose_rotation(i,basis.orthonormalized().get_rotation_quaternion())
		sk.set_bone_pose_position(i,rest.origin+inv*Vector3(v[3],v[4],v[5])*body_scale)

# Keep each key on one line for reviewing changes side by side.
static func _row(values: Array) -> String:
	var parts := PackedStringArray()
	for n in values:
		parts.append(str(int(n)) if number(n) and int(n)==n else JSON.stringify(n))
	return "["+", ".join(parts)+"]"

static func _keys(rows: Array, pad: String) -> String:
	var keys := PackedStringArray()
	for row in rows:
		keys.append(_row(row))
	var indent := "\n"+pad+"  "
	return "["+indent+(","+indent).join(keys)+"\n"+pad+"]"

static func encode(clip: Dictionary) -> String:
	var fields := PackedStringArray()
	for k in clip:
		if k not in ["tracks","props"]:
			var value = int(clip[k]) if k in ["fps","frames"] else clip[k]
			fields.append(JSON.stringify(k)+": "+JSON.stringify(value))
	var tracks := PackedStringArray()
	for bone in BONES:
		if clip.tracks.has(bone):
			tracks.append(JSON.stringify(bone)+": "+_keys(clip.tracks[bone],"    "))
	fields.append('"tracks": {\n    '+",\n    ".join(tracks)+"\n  }")
	if clip.has("props"):
		var objects := PackedStringArray()
		for prop in clip.props:
			var parts := PackedStringArray()
			for k in prop:
				var v = prop[k]
				var text := JSON.stringify(v)
				if k=="keys":
					text = _keys(v,"      ")
				elif k in ["grip_R","grip_L"]:
					text = _row(v)
				parts.append(JSON.stringify(k)+": "+text)
			objects.append("{\n      "+",\n      ".join(parts)+"\n    }")
		fields.append('"props": [\n    '+",\n    ".join(objects)+"\n  ]")
	return "{\n  "+",\n  ".join(fields)+"\n}\n"
