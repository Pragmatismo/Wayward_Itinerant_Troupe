extends RefCounted
const Library = preload("res://prop_library.gd")
const ANCHORS = ["hand_R","hand_L","stage","mouth","chest","back","hip_R","hip_L","head","root","foot_R","foot_L","wrist_R","wrist_L","waist"]
const SOCKETS = {
	"mouth":["head",0,.038,.108], "head":["head",0,.235,0],
	"chest":["chest",0,.09,.144], "back":["chest",0,.09,-.132],
	"hip_R":["hips",-.18,0,0], "hip_L":["hips",.18,0,0], "root":["root",0,0,0],
	# Soles, wrists and belt line. Shoes, watches and belts sit here upright.
	"foot_R":["foot_R",0,-.099,.057], "foot_L":["foot_L",0,-.099,.057],
	"wrist_R":["hand_R",0,.030,0], "wrist_L":["hand_L",0,.030,0], "waist":["hips",0,.075,0]
}

static func validate(clip: Dictionary) -> String:
	var props = clip.get("props",[])
	if not props is Array:
		return "Expected an array of props."
	if not props.is_empty():
		Library.scan()
	for p in props:
		if not p is Dictionary or not Library.assets.has(p.get("asset")):
			return "Unknown prop asset."
		if p.has("cloth"):
			var part=Library.assets[p.asset].variants.get(p.get("variant"),{})
			if not part.values().any(func(parts):return parts.any(func(q):return q[0]=="cloth")):return "This variant has no cloth: "+p.asset
			var fault=preload("res://cloth.gd").check(p.cloth,clip.frames)
			if fault:return fault
		if p.has("flex"):
			const Flex=preload("res://flex.gd")
			var fault=Flex.check(Flex.part_of(Library.assets[p.asset],str(p.get("variant"))),p.flex,clip.frames)
			if fault:return fault+" "+p.asset
		if not p.get("fixture_height",false) is bool:return "Invalid fixture height flag."
		if not p.get("drape",false) is bool or (p.get("drape",false) and (p.asset!="towel" or p.get("variant")!="Beach")):
			return "Draping is supported only on the beach towel."
		var variants: Dictionary = Library.assets[p.asset].variants
		if not variants.has(p.get("variant")) or not variants[p.variant].has(p.get("state")):
			return "Unknown variant or state for "+p.asset
		for side in ["R","L"]:
			var grip = p.get("grip_"+side)
			if not grip is Array or grip.size()!=6:
				return "Missing grip on "+p.asset
			for i in 6:
				if not valid_number(grip[i],10 if i<3 else 180):
					return "Invalid grip on "+p.asset
		if not p.get("keys") is Array or p["keys"].is_empty():
			return "Expected attachment keys on "+p.asset
		var last := -1
		for key in p["keys"]:
			if not key is Array or key.size()!=10 or not key[1] in ANCHORS:
				return "Invalid attachment key on "+p.asset
			for i in 10:
				if i == 1:
					continue
				var limit := 3600 if i==0 else (10 if i<5 else (180 if i<8 else 1))
				if not valid_number(key[i],limit) or (i>=8 and key[i]<0):
					return "Invalid prop value on "+p.asset
			if key[0]!=int(key[0]) or key[0]<=last or key[0]>=clip.frames:
				return "Prop frames must increase within the clip."
			last = int(key[0])
	return ""

static func valid_number(n: Variant, limit: int) -> bool:
	return (n is float or n is int) and is_finite(n) and abs(n)<=limit

static func create(choice: Array) -> Dictionary:
	var p := {"asset":choice[1],"variant":choice[2],"state":choice[3],
		"keys":[[0,"hand_R",0,0,0,0,0,0,0,0]]}
	for side in ["R","L"]:
		# A kit may say where and how it is held.
		var grip: Array = Library.assets.get(p.asset,{}).get("grip",[0,.04,0,0,0,0]).duplicate()
		match p.asset:
			"beer_bottle": grip = [0,.091,0,0,0,0]
			"golf_putter": grip = [-.037,.773 if side=="R" else .87,0,0,0,0]
			"towel":
				if p.variant=="Beach":
					grip = [-.29 if side=="R" else .29,.005,-.92,90,0,0]
		p["grip_"+side] = grip
	return p

static func sample(rows: Array, clip: Dictionary, t: float) -> Array:
	var at := 0
	while at<rows.size() and rows[at][0]<=t:
		at += 1
	var a: Array = rows[at-1] if at>0 or clip.loop else rows[0]
	var b: Array = rows[at%rows.size()] if at<rows.size() or clip.loop else rows[-1]
	var out := a.duplicate()
	out[0] = floori(t)
	# A change of parent is a cut. Never interpolate unrelated coordinates.
	if a[1]!=b[1] or a[0]==b[0]:
		return out
	var w := fposmod(t-a[0],clip.frames)/fposmod(b[0]-a[0],clip.frames)
	for i in range(2,10):
		out[i] = wrapf(a[i]+wrapf(b[i]-a[i],-180,180)*w,-180,180) if i in [5,6,7] else lerpf(a[i],b[i],w)
	return out

static func transform_of(values: Array) -> Transform3D:
	var rot := Vector3(values[3],values[4],values[5])*PI/180
	return Transform3D(Basis.from_euler(rot),Vector3(values[0],values[1],values[2]))

static func palm(side: String, size: float) -> Transform3D:
	var sign_x := 1 if side=="L" else -1
	return Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(-sign_x*.041,-.091,.016)*size)

static func joint(sk: Skeleton3D, bone: String) -> Transform3D:
	var i := sk.find_bone(bone)
	var t := sk.get_bone_global_pose(i)
	t.basis = (t.basis*sk.get_bone_global_rest(i).basis.inverse()).orthonormalized()
	return t

static func socket(sk: Skeleton3D, name: String, size: float) -> Transform3D:
	if name=="stage":
		return Transform3D.IDENTITY
	if name.begins_with("hand_"):
		return joint(sk,name)*palm(name.right(1),size)
	var s: Array = SOCKETS[name]
	return joint(sk,s[0]).translated_local(Vector3(s[1],s[2],s[3])*size)

static func base(sk: Skeleton3D, p: Dictionary, anchor: String, size: float) -> Transform3D:
	var t := socket(sk,anchor,size)
	if anchor.begins_with("hand_"):
		t *= transform_of(p["grip_"+anchor.right(1)]).affine_inverse()
	return t

# Rotate in skeleton space, preserving the joint's local rest translation and bone length.
static func turn(sk: Skeleton3D, bone: String, target: Basis, weight: float) -> void:
	var i := sk.find_bone(bone)
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis
	var q := (parent.inverse()*target).orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(i,sk.get_bone_pose_rotation(i).slerp(q,weight))

static func aim(sk: Skeleton3D, bone: String, child: String, point: Vector3, weight: float) -> void:
	var t := sk.get_bone_global_pose(sk.find_bone(bone))
	var from := sk.get_bone_global_pose(sk.find_bone(child)).origin-t.origin
	var to := point-t.origin
	if to.length_squared()>1e-9:
		turn(sk,bone,Basis(Quaternion(from.normalized(),to.normalized()))*t.basis,weight)

static func reach(sk: Skeleton3D, side: String, goal: Transform3D, w: float) -> void:
	var upper := "upper_arm_"+side
	var fore := "forearm_"+side
	var hand := "hand_"+side
	var start := joint(sk,upper).origin
	var elbow := joint(sk,fore).origin
	var a := start.distance_to(elbow)
	var b := elbow.distance_to(joint(sk,hand).origin)
	var delta := goal.origin-start
	var dir := delta.normalized() if delta.length()>.0001 else Vector3.DOWN
	var d := clampf(delta.length(),absf(a-b)+.0001,a+b-.0001)
	var along := (a*a-b*b+d*d)/(2*d)
	var pole := joint(sk,"chest").basis*Vector3(.72 if side=="L" else -.72,-1,-.55)
	var bend := pole.slide(dir).normalized()
	aim(sk,upper,fore,start+dir*along+bend*sqrt(maxf(0,a*a-along*along)),w)
	aim(sk,fore,hand,goal.origin,w)
	turn(sk,hand,goal.basis*sk.get_bone_global_rest(sk.find_bone(hand)).basis,w)

static func curl(sk: Skeleton3D, side: String, weight: float) -> void:
	for part in ["fingers_","tips_"]:
		var i := sk.find_bone(part+side)
		var parent := sk.get_bone_parent(i)
		var angle := deg_to_rad(59 if part=="fingers_" else 78)*(-1 if side=="L" else 1)
		var basis := joint(sk,sk.get_bone_name(parent)).basis*Basis(Vector3.BACK,angle)*sk.get_bone_global_rest(i).basis
		turn(sk,part+side,basis,weight)

static func apply(sk: Skeleton3D, p: Dictionary, key: Array, size: float) -> Transform3D:
	var t := base(sk,p,key[1],size)*transform_of(key.slice(2,8))
	for side in ["R","L"]:
		var w: float = key[8 if side=="R" else 9]
		if key[1]=="hand_"+side:
			curl(sk,side,1)
		elif w>0:
			var goal := t*transform_of(p["grip_"+side])*palm(side,size).affine_inverse()
			reach(sk,side,goal,w)
			curl(sk,side,w)
	return t
