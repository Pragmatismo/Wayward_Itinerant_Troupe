extends RefCounted
## Sitting close, on whatever two seats there are. The poses in activity_cuddle are
## laid over the bench, sofa or lounger the two of them are really on, so a new kind of
## seat needs nothing done to it.
const Graph=preload("res://interactions.gd")
const Attach=preload("res://attachments.gd")
const CLOSE=.40
# Lying back, arms rest on whoever they come to rather than on a lap. The guest's left arm
# still goes round the other one.
const REST={"guest":{"upper_arm_R":[[0,6,0,-5]],"forearm_R":[[0,-80,58,0]]},
	"partner":{"upper_arm_R":[[0,-8,0,-24]],"forearm_R":[[0,-74,26,0]],"upper_arm_L":[[0,6,0,5]],"forearm_L":[[0,-80,-58,0]]}}
const UPPER=["spine","chest","neck","head"]
const LOWER=["root","hips","thigh_L","thigh_R","shin_L","shin_R","foot_L","foot_R","toe_L","toe_R"]

# Adds the t_ nodes and actions to this person's own copy of the seat. side is "guest"
# for whoever has the other one on their left. slide is how far to move over, in the world.
static func dress(s,cuddle:Dictionary,side:String,base_key:String,slide:Vector3):
	var doc:Dictionary=s.doc.duplicate(true)
	var role:String=doc.roles[0]
	var base:Dictionary=Graph.beat(doc,"nodes",base_key,s.variant).roles.get(role,{})
	var plain:Dictionary=cuddle.nodes.seated.roles[side]
	var over:Vector3=s.anchors[role].basis.inverse()*slide
	var lying:=base_key!="seated"
	var space:Dictionary=Graph.beat(doc,"nodes",base_key,s.variant).get("personal_space",{})
	for id in cuddle.nodes:
		if id=="seated":continue
		var tracks:=lay(base,cuddle.nodes[id].roles[side],plain,true)
		if lying:tracks.merge(REST[side],true)
		if not tracks.has("root"):tracks.root=[[0,0,0,0,0,0,0]]
		var part:=1. if id=="cuddle" else .5
		for row in tracks.root:
			row[4]+=over.x*part
			row[6]+=over.z*part
		doc.nodes["t_"+id]={"frames":cuddle.nodes[id].frames,"roles":{role:tracks}}
		if space:doc.nodes["t_"+id].personal_space=space.duplicate()
	for id in cuddle.actions:
		var from:Dictionary=cuddle.actions[id]
		# Some of it takes a bottle, or a bowl of strawberries.
		if from.get("laid",false) and id not in doc.get("together",[]):continue
		var a:={"roles":{role:lay(base,from.roles[side],plain,false)},"story":true}
		if lying:
			for joint in REST[side]:a.roles[role].erase(joint)
		for key in ["label","frames","loop_start","loop_end","repeat_seconds","meet","kiss"]:
			if from.has(key):a[key]=from[key]
		for end in ["from","to"]:a[end]=base_key if from[end]=="seated" else "t_"+from[end]
		if from.get("props",{}).has(side):a.props={role:from.props[side].duplicate(true)}
		doc.actions["t_"+id]=a
	s.doc=doc
	s.ensemble.doc=doc

static func lay(base:Dictionary,over:Dictionary,plain:Dictionary,whole:bool)->Dictionary:
	var out:={}
	if whole:
		for joint in base:out[joint]=[[0]+base[joint][0].slice(1)]
	for joint in over:
		if joint in LOWER:continue
		var rows:=[]
		for row in over[joint]:
			var v:Array=row.duplicate()
			if joint in UPPER:
				for i in 3:
					v[i+1]+=(base[joint][0][i+1] if base.has(joint) else 0.)-(plain[joint][0][i+1] if plain.has(joint) else 0.)
			rows.append(v)
		out[joint]=rows
	return out

static func hips(p)->Vector3:return p.body.rig.global_transform*Attach.joint(p.body.rig,"hips").origin

# The same furniture from its other side, for whoever gets on second.
static func other_side(doc:Dictionary)->Dictionary:
	var out:=doc.duplicate(true)
	for key in out.actions.keys():
		if out.actions[key].has("props"):out.actions.erase(key)
	for place in [out]+out.variants.values():
		for kind in ["nodes","actions"]:
			for beat in place.get(kind,{}).values():
				for role in beat.roles:beat.roles[role]=mirror(beat.roles[role])
	for slot in out.slots.values():
		for role in slot:
			slot[role][0]*=-1.
			slot[role][3]*=-1.
	return out

static func mirror(tracks:Dictionary)->Dictionary:
	var out:={}
	for joint in tracks:
		var name:String=joint
		if joint.ends_with("_L"):name=joint.trim_suffix("_L")+"_R"
		elif joint.ends_with("_R"):name=joint.trim_suffix("_R")+"_L"
		out[name]=tracks[joint].map(func(r):
			var v:Array=r.duplicate()
			v[2]*=-1.
			v[3]*=-1.
			if v.size()>4:v[4]*=-1.
			return v)
	return out
