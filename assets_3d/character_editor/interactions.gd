extends RefCounted
## Object-local motion graphs. No file paths, game scripts or engine nodes in a graph.
const Layers=preload("res://layers.gd")
const Motion = preload("res://motion.gd")
const Props = preload("res://prop_library.gd")
const FORMAT = "wayward-interaction-1"
const EVENTS = ["sound","music","set_state","location","spawn_prop","remove_prop","give","take"]
const EXAMPLES = ["basic/walk","prop/beer_bottle","prop/golf_putter","prop/towel"]
# Empty scene anchors keep free activities editable alongside fixture graphs.
const ACTIVITIES = {"activity_dance":"Solo dancing","activity_social":"Partner activities","activity_sunbathe":"Sunbathing"}
# Things two particular people do together. Nobody is ever picked for these at random.
const TOGETHER = {"activity_romance":"Being in love","activity_cuddle":"Sitting close","activity_towels":"Two towels","activity_sharing":"Sharing food"}
# Scenes that belong to a pastime. Its chains ask for them by name.
const PASTIMES = {"activity_beach_spot":"Their towel","activity_beach_games":"Beach games","activity_poolside":"The edge of the pool","activity_calm":"A quiet sit","activity_groove":"Own moves","activity_groove_pair":"Dancing together","activity_bar_fun":"Good company","activity_garden_pair":"In the garden together", "activity_garden_manners":"Being introduced","activity_waltz":"Waltzing","activity_shopping":"Out at the shops"}
# Scenes that belong to a job.
const WORK = {"activity_repair":"Tinkering"}
static var objects := {}
static var root := ProjectSettings.globalize_path("res://../animations").simplify_path()

static func scan() -> void:
	Props.scan()
	if objects.is_empty():
		_scan(ProjectSettings.globalize_path("res://../library").simplify_path())
		# A prop may also offer things to do where it lies, such as a laundry bag.
		for id in Props.assets:
			if Props.assets[id].get("interactive",false):objects[id]=Props.assets[id]

	var scenes := ACTIVITIES.merged(TOGETHER).merged(PASTIMES).merged(WORK)
	for id in scenes:
		if not objects.has(id):
			objects[id]={"id":id,"title":scenes[id],"variants":{"Default":{"Default":[]}}}

static func _scan(dir:String) -> void:
	for sub in Layers.dirs(dir):
		if sub!="props" and not sub.begins_with("."):
			_scan(dir.path_join(sub))
	for file in Layers.files(dir):
		if file.get_extension() not in ["kit","json"]:
			continue
		var path := dir.path_join(file)
		var d = JSON.parse_string(Layers.text(path))
		if not d is Dictionary or d.get("placement") not in ["object","wall"]:
			continue
		if file.ends_with(".json"):
			d = {"id":d.id,"title":d.display_name,"model":path.get_basename()+".glb","variants":{"Default":{"Default":[]}}}
		objects[d.id] = d

static func valid_id(value) -> bool:
	return value is String and value.is_valid_identifier() and value==value.to_lower()

static func resolve(styles:Array, section:String, id:String) -> String:
	if not valid_id(id) or section not in ["basic","prop","object"]:
		return ""
	for style in styles+["default"]:
		if valid_id(style):
			var path := root.path_join(style+"/"+section+"/"+id+".caj")
			if Layers.has(path):
				return Layers.at(path)
	return ""

# Compact numeric rows keep long tracks readable and localise diffs.
static func encode(value, pad:="") -> String:
	if value is Dictionary and not value.is_empty():
		var lines:=PackedStringArray()
		for key in value:
			lines.append(pad+"  "+JSON.stringify(key)+": "+encode(value[key],pad+"  "))
		return "{\n"+",\n".join(lines)+"\n"+pad+"}"
	if value is Array and not value.is_empty() and value[0] is Array:
		return Motion._keys(value,pad)
	if Motion.number(value) and int(value)==value:
		return str(int(value))
	return JSON.stringify(value,"",false)

static func fresh(id:String) -> Dictionary:
	return {"format":FORMAT,"asset":id,"roles":["guest"],"slots":{"front":{"guest":[0,0,1,180]}},
		"occupancy":"exclusive","start":"standing","nodes":{"standing":{"frames":48,"roles":{}}},
		"actions":{},"variants":{}}

static func slots_for(doc:Dictionary, variant:String) -> Dictionary:
	return doc.variants.get(variant,{}).get("slots",doc.slots)

static func beat(doc:Dictionary, kind:String, key:String, variant:String) -> Dictionary:
	return doc.variants.get(variant,{}).get(kind,{}).get(key,doc[kind][key])

# Nodes own the boundary poses. Edges only store intermediate joint keys.
static func clip(doc:Dictionary, kind:String, key:String, role:String, variant:String) -> Dictionary:
	var b := beat(doc,kind,key,variant)
	var result := Motion.empty()
	result.name = key.capitalize()
	result.frames = b.frames
	result.fps = b.get("fps",24)
	result.loop = kind=="nodes"
	result.tracks = b.roles.get(role,{}).duplicate(true)
	if b.get("props",{}).has(role):
		result.props = b.props[role].duplicate(true)
		# A prop marked "match" follows the object's finish, such as mud of the same colour.
		for item in result.props:
			if item.get("match",false) and Props.assets.get(item.asset,{}).get("variants",{}).has(variant):item.variant=variant
	if not result.loop:
		var first := clip(doc,"nodes",b.from,role,variant)
		var last := clip(doc,"nodes",b.to,role,variant)
		for joint in Motion.BONES:
			if not (result.tracks.has(joint) or first.tracks.has(joint) or last.tracks.has(joint)):
				continue
			for t in [0,int(b.frames)-1]:
				var v := Motion.sample(first if t==0 else last,joint,0)
				v.resize(6 if joint in ["root","hips"] else 3)
				Motion.set_key(result,joint,t,v)
	return result

static func store_clip(b:Dictionary, role:String, motion:Dictionary) -> void:
	var tracks:Dictionary = motion.tracks.duplicate(true)
	if b.has("from"):
		for joint in tracks.keys():
			tracks[joint] = tracks[joint].filter(func(row): return row[0]>0 and row[0]<b.frames-1)
			if tracks[joint].is_empty():
				tracks.erase(joint)
	if tracks.is_empty():
		b.roles.erase(role)
	else:
		b.roles[role] = tracks
	if not motion.get("props",[]).is_empty():
		if not b.has("props"):
			b.props = {}
		b.props[role] = motion.props.duplicate(true)
	elif b.has("props"):
		b.props.erase(role)
		if b.props.is_empty():
			b.erase("props")

static func reverse(edge:Dictionary) -> Dictionary:
	var b := edge.duplicate(true)
	if b.has("loop_start"):
		b.loop_start=b.frames-1-edge.loop_end
		b.loop_end=b.frames-1-edge.loop_start
	b.from = edge.to
	b.to = edge.from
	b.label = "Return to "+b.to.capitalize()
	for key in ["requires","consumes","gives","events","exit"]:
		b.erase(key)
	for key in ["state","result"]:
		b.erase(key)
	if edge.has("result"):
		b.state = edge.result
	if edge.has("state"):
		b.result = edge.state
	var lines:Array = b.get("parts",{}).values()
	if b.has("screen"):lines.append(b.screen)
	for tracks in b.roles.values():
		lines.append_array(tracks.values())
	for props in b.get("props",{}).values():
		for prop in props:
			lines.append(prop["keys"])
	for hands in b.get("contacts",{}).values():
		lines.append_array(hands.values())
	for line in lines:
		line.reverse()
		for row in line:
			row[0] = b.frames-1-row[0]
	return b

static func counts(items:Array) -> Dictionary:
	var tally := {}
	for id in items:
		tally[id] = tally.get(id,0)+1
	return tally

static func blocked(edge:Dictionary, state:String, inventory:Dictionary, ignore:bool) -> String:
	if state in edge.get("excluded_states",[]):return "Unavailable when "+state
	if edge.get("state",state)!=state:
		return "Needs "+edge.state
	if not ignore:
		for field in ["requires","consumes"]:
			var tally := counts(edge.get(field,[]))
			for id in tally:
				if inventory.get(id,0)<tally[id]:
					return "Needs "+id.capitalize()
	return ""

# Breadth-first search, excluding transactions and permanent effects on interruption.
static func offered(edge:Dictionary, variant:String) -> bool:
	return not edge.has("only") or variant in edge.only

# Keep the cast that turned up. Without an optional role its tracks go,
# along with every action that needs it.
static func staffed(doc:Dictionary, count:int) -> Dictionary:
	if count>=doc.roles.size():return doc
	var out:=doc.duplicate(true)
	var away:Array=out.roles.slice(count)
	out.roles=out.roles.slice(0,count)
	for id in out.actions.keys():
		if out.actions[id].get("needs",[]).any(func(role):return role in away):out.actions.erase(id)
	var sets:=[out]
	sets.append_array(out.variants.values())
	for part in sets:
		for section in ["nodes","actions"]:
			for b in part.get(section,{}).values():
				for role in away:
					b.roles.erase(role)
					for field in ["props","contacts"]:
						if b.has(field):b[field].erase(role)
	return out

static func route(doc:Dictionary, variant:String, start:String, target:String, safe:=false) -> Array:
	var queue := [[start,[]]]
	var seen := {}
	while not queue.is_empty():
		var pair = queue.pop_front()
		if pair[0]==target:
			return pair[1]
		if seen.has(pair[0]):
			continue
		seen[pair[0]]=true
		for key in doc.actions:
			var a := beat(doc,"actions",key,variant)
			if a.from!=pair[0] or not offered(a,variant):
				continue
			if safe and (a.has("result") or a.has("state") or not a.get("events",[]).is_empty() or not a.get("consumes",[]).is_empty() or not a.get("gives",[]).is_empty() or not a.get("requires",[]).is_empty()):
				continue
			queue.append([a.to,pair[1]+[key]])
	return []

static func numbers(row,n:int) -> bool:
	return row is Array and row.size()==n and row.all(Motion.number)

static func valid_event(e,frames:int) -> bool:
	if not e is Dictionary or not Motion.number(e.get("frame")) or int(e.frame)!=e.frame or e.frame<0 or e.frame>=frames or e.get("type") not in EVENTS:
		return false
	if not e.get("id") is String or e.id.strip_edges().is_empty():
		return false
	if e.type in ["spawn_prop","give","take"] and not Props.assets.has(e.id):
		return false
	if e.type=="spawn_prop" and not numbers(e.get("position"),3):
		return false
	if e.type=="set_state" and (not e.get("value") is String or e.value.is_empty()):
		return false
	return true

static func validate(d, strict:=true) -> String:
	scan()
	if not d is Dictionary or d.get("format")!=FORMAT or not objects.has(d.get("asset")):
		return "Unknown interaction format or object."
	for k in ["slots","nodes","actions","variants"]:
		if not d.get(k) is Dictionary:
			return "Expected "+k
	if not d.get("roles") is Array or d.roles.is_empty() or d.slots.is_empty() or not d.nodes.has(d.get("start")):
		return "Need roles, slots and a starting node."
	if d.has("service_request"):
		var request=d.service_request
		if not request is Dictionary or not valid_id(request.get("request")) or not request.get("item") is String:
			return "Invalid appointment request."
		if d.roles.size()!=2 or d.roles[1]!=request.get("role") or not d.actions.has(request.get("used_after")):
			return "Check the provider role and first action of the appointment."
	if d.get("occupancy") not in ["single","multiple","exclusive"]:
		return "Invalid occupancy."
	for role in d.roles:
		if not valid_id(role) or d.roles.count(role)>1:
			return "Invalid or repeated role."
	for slot in d.slots:
		if not valid_id(slot) or not d.slots[slot] is Dictionary:
			return "Invalid slot."
		for role in d.roles:
			if not numbers(d.slots[slot].get(role),4):
				return "Missing XYZ and yaw for "+role
	if not d.get("seat_entry",false) is bool or not d.get("grounded",false) is bool:
		return "Invalid placement flags."
	var extras=d.get("optional_roles",[])
	if not extras is Array or extras.any(func(role):return role not in d.roles.slice(1)):
		return "Optional roles must be listed after the first role."
	if not d.get("story",false) is bool:
		return "Invalid story flag."
	if d.get("seat_entry",false) and (d.roles.size()-extras.size()!=1 or not d.nodes.has("seated")):
		return "Seat entry needs a single required role and seated node."
	var kit:Dictionary = objects[d.asset]
	var enabled := 0
	# Validate the originals too, even when all current variants override them.
	for section in ["nodes","actions"]:
		for id in d[section]:
			if not valid_id(id):
				return "Invalid ID in "+section
			var issue:=check_beat(d,d[section][id],section,kit,"",false)
			if issue:
				return id+" • "+issue
	var used:={}
	if not kit.get("moving_parts",{}) is Dictionary:
		return "Invalid moving parts."
	for name in kit.get("moving_parts",{}):
		var part=kit.moving_parts[name]
		if not valid_id(name) or name=="object" or not part is Dictionary or not numbers(part.get("pivot"),3) or not part.get("indices") is Array or part.indices.is_empty():
			return "Malformed moving part."
		for index in part.indices:
			if not Motion.number(index) or int(index)!=index or index<0 or used.has(int(index)):
				return "Invalid or overlapping part indices."
			used[int(index)]=true
			for states in kit.variants.values():
				for parts in states.values():
					if index>=parts.size():
						return "Part index out of bounds."
	for v in d.variants:
		if not kit.variants.has(v) or not d.variants[v] is Dictionary:
			return "Unknown variant "+v
		var config:Dictionary=d.variants[v]
		if config.has("slots"):
			if not config.slots is Dictionary or config.slots.is_empty():return "Empty slot override"
			for slot in config.slots:
				if not valid_id(slot) or not config.slots[slot] is Dictionary:return "Invalid slot override"
				for role in d.roles:
					if not numbers(config.slots[slot].get(role),4):return "Invalid slot for "+role
		if not numbers(config.get("offset",[0,0,0,0]),4) or not config.get("enabled",true) is bool:
			return "Invalid variant offset or flag."
		for kind in ["nodes","actions"]:
			if not config.get(kind,{}) is Dictionary:
				return "Invalid overrides."
			for key in config.get(kind,{}):
				if not d[kind].has(key):
					return "Unknown override "+key
	for v in kit.variants:
		var on:bool = d.variants.get(v,{}).get("enabled",true)
		enabled += int(on)
		for kind in ["nodes","actions"]:
			for key in d[kind]:
				if not valid_id(key) or not d[kind][key] is Dictionary:
					return "Invalid name or definition in "+kind
				var b = d.variants.get(v,{}).get(kind,{}).get(key,d[kind][key])
				var issue := check_beat(d,b,kind,kit,v,on)
				if issue:
					return key+" / "+v+" • "+issue
		if strict and on:
			for key in d.nodes:
				if key!=d.start and (route(d,v,d.start,key).is_empty() or route(d,v,key,d.start).is_empty()):
					return key+" needs paths from and back to "+d.start
	return "" if enabled else "Enable at least one variant."

static func check_beat(d,b,kind,kit,v,on) -> String:
	if not b is Dictionary or not b.get("roles") is Dictionary or not b.get("props",{}) is Dictionary or not b.get("parts",{}) is Dictionary:
		return "Malformed tracks."
	if not Motion.number(b.get("frames")) or b.frames<2:
		return "Need at least two frames."
	if b.has("loop_start") or b.has("loop_end"):
		if kind!="actions" or b.get("from")!=b.get("to") or not numbers([b.get("loop_start"),b.get("loop_end")],2):
			return "Loop markers need a return to the same position and two frame numbers."
		if b.loop_start<0 or b.loop_start>=b.loop_end or b.loop_end>=b.frames or int(b.loop_start)!=b.loop_start or int(b.loop_end)!=b.loop_end:
			return "Loop start must come before loop end, both within the action."
		if b.get("events",[]) or b.get("consumes",[]) or b.get("gives",[]) or b.has("result"):
			return "Keep timed events, inventory and state changes outside repeating actions."
	if b.has("rocks") and (not numbers(b.rocks,4) or b.rocks[1]<=b.rocks[0] or b.rocks[2]<=0):
		return "rocks is from, to, how many frames there and back, and how many degrees."
	if b.has("screen"):
		if not b.screen is Array:return "Expected a screen track."
		var last=-1
		for row in b.screen:
			if not numbers(row,2) or row[0]<=last or row[0]>=b.frames or row[1]<0 or int(row[1])!=row[1]:return "Invalid screen key."
			last=row[0]
	if b.has("repeat_seconds") or b.has("replay_chance"):
		var span=b.get("repeat_seconds")
		var chance=b.get("replay_chance",0)
		if not b.has("loop_start") or not numbers(span,2) or span[0]<=0 or span[1]<span[0] or not Motion.number(chance) or chance<0 or chance>1:
			return "Expected loop markers, a positive duration range and replay chance from zero to one."
	if b.has("bedding"):
		if not b.bedding is Array or b.bedding.is_empty() or b.bedding[0] is Array==false or b.bedding[0][0]!=0:return "A bedding track starts at frame zero."
		var before=-1
		for row in b.bedding:
			if not numbers(row,5) or int(row[0])!=row[0] or row[0]<=before or row[0]>=b.frames or row[1]<0 or row[2]<0 or row[3]<0 or row[3]>1:return "Invalid bedding key."
			before=row[0]
		if on and not kit.variants[v].values().all(func(parts):return parts.any(func(p):return p[0]=="quilt")):return "Bedding needs a kit with a quilt."
	if b.has("mud"):
		var fault:String=preload("res://mud.gd").check(b.mud,b.frames,d.roles)
		if fault:return fault
	if b.has("spray"):
		if not numbers(b.spray,5) or b.spray[0]<0 or b.spray[1]<b.spray[0] or b.spray[1]>=b.frames:
			return "Invalid shower spray interval or position."
	if kind=="actions":
		if not d.nodes.has(b.get("from")) or not d.nodes.has(b.get("to")) or not b.get("label") is String:
			return "Missing endpoints or label."
	elif b.has("from"):
		return "A node cannot have endpoints."
	if not b.get("excluded_states",[]) is Array:return "Invalid state exclusions"
	if not b.get("needs",[]) is Array or b.get("needs",[]).any(func(role):return role not in d.get("optional_roles",[])):
		return "An action can only need optional roles."
	if b.has("only") and (not b.only is Array or b.only.is_empty() or b.only.any(func(id):return not kit.variants.has(id))):
		return "Unknown variant in only."
	for state in b.get("excluded_states",[]):
		if on and not kit.variants[v].has(state):return "Unknown excluded state"
	for k in ["state","result","model_state"]:
		if on and b.has(k) and not kit.variants[v].has(b[k]):
			return "Unknown object state."
	for k in ["requires","gives","consumes"]:
		if not b.get(k,[]) is Array:
			return "Invalid "+k
		for id in b.get(k,[]):
			if not Props.assets.has(id):
				return "Unknown inventory item "+str(id)
	if not b.get("events",[]) is Array or (kind=="nodes" and not b.get("events",[]).is_empty()):
		return "Only transitions can trigger events."
	for e in b.get("events",[]):
		if not valid_event(e,b.frames):
			return "Invalid event or frame."
	for role in b.roles.keys()+b.get("props",{}).keys():
		if not d.roles.has(role):
			return "Unknown role."
	for role in d.roles:
		var motion := Motion.empty()
		motion.frames=b.frames
		motion.fps=b.get("fps",24)
		motion.tracks=b.roles.get(role,{})
		motion.props=b.get("props",{}).get(role,[])
		var problem := Motion.validate(motion)
		if problem:
			return problem
		if kind=="actions":
			for line in motion.tracks.values():
				if line[0][0]==0 or line[-1][0]==b.frames-1:
					return "Edit endpoints on their nodes."
	if not b.get("contacts",{}) is Dictionary:
		return "Invalid contacts."
	for role in b.get("contacts",{}):
		if role not in d.roles or not b.contacts[role] is Dictionary:
			return "Invalid hand role."
		for hand in b.contacts[role]:
			var line=b.contacts[role][hand]
			if hand not in ["L","R"] or not line is Array or line.is_empty():
				return "Invalid hand track."
			var prior=-1
			for r in line:
				if not numbers(r,5) or int(r[0])!=r[0] or r[0]<=prior or r[0]>=b.frames or r[4]<0 or r[4]>1:
					return "Invalid hand key."
				prior=r[0]
	for part in b.get("parts",{}):
		if part!="object" and not kit.get("moving_parts",{}).has(part):
			return "Unknown moving part "+part
		var rows=b.parts[part]
		if not rows is Array or rows.is_empty():
			return "Empty part track."
		var prev := -1
		for row in rows:
			if not numbers(row,7) or int(row[0])!=row[0] or row[0]<=prev or row[0]>=b.frames:
				return "Invalid part key."
			prev=int(row[0])
	return ""
