extends Window
## Apply edits to a private draft. The active graph only changes on successful validation.
const Graph=preload("res://interactions.gd")
const MENU=["New position","New transition","Transition / timing","Reverse transition","Roles and points","Variants","Moving part key","Timed events","Remove selected","Validate paths","Hand target"]
var owner_ui
var draft:Dictionary
var col:VBoxContainer
var error:Label
var kind:String
var key:String
var role:String
var slot:String
var v:String
var b:Dictionary
var at:int

func _init(controller):
	owner_ui=controller
	hide()
	transient=true
	exclusive=true
	close_requested.connect(hide)
	controller.ui.add_child(self)

func begin(heading):
	title=heading
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var margin:=MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,16)
	var outer:=VBoxContainer.new()
	margin.add_child(outer)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	col=VBoxContainer.new()
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",8)
	scroll.add_child(col)
	error=Label.new()
	outer.add_child(error)
	error.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	error.modulate=Color("ffb372")
	popup_centered_clamped(Vector2i(610,548))

func row(caption):
	var line:=HBoxContainer.new()
	col.add_child(line)
	var label:=Label.new()
	label.text=caption
	label.custom_minimum_size.x=172
	line.add_child(label)
	return line

func field(caption,value):
	var f:=LineEdit.new()
	row(caption).add_child(f)
	f.text=value
	f.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return f

func menu(caption,options,selected=""):
	var m:=OptionButton.new()
	row(caption).add_child(m)
	for option in options:
		m.add_item(option)
	m.select(maxi(0,options.find(selected)))
	m.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return m

func numbers(caption,list,step=.001):
	var line=row(caption)
	var fields:=[]
	for x in list:
		var f:=SpinBox.new()
		f.min_value=-3600
		f.max_value=3600
		f.step=step
		f.value=x
		f.custom_minimum_size.x=93
		line.add_child(f)
		fields.append(f)
	return fields

func read(fields):
	return fields.map(func(box):return box.value)

func action(label,fn):
	var btn:=Button.new()
	col.add_child(btn)
	btn.text=label
	btn.pressed.connect(fn)

func note(text):
	var l:=Label.new()
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.text=text
	l.modulate=Color("8ee1ca")
	col.add_child(l)

func apply():
	var problem:=Graph.validate(draft,false)
	if problem:
		error.text=problem
		return
	var w=owner_ui
	w.scene.reset()
	w.doc=draft
	w.scene.doc=draft
	w.scene.role=role
	w.scene.slot=slot
	w.select_track(kind,key,at)
	hide()

func open(i):
	var w=owner_ui
	w.ui._pause()
	w.flush()
	draft=w.doc.duplicate(true)
	role=w.scene.role
	slot=w.scene.slot
	v=w.scene.variant
	key=w.key
	kind=w.kind
	at=int(w.ui.time)
	b=Graph.beat(draft,kind,key,v)
	begin(MENU[i])
	match i:
		0,1,3: create(i)
		2: settings()
		4: actors()
		5: variants()
		6: part()
		7: events()
		8:
			note("Remove "+key+" and its variant overrides? Delete linked transitions before removing a position.")
			action("Remove",func():
				if kind=="nodes" and key==draft.start:
					error.text="Cannot remove the starting pose."
					return
				for a in draft.actions.values():
					if kind=="nodes" and key in [a.from,a.to]:
						error.text="Delete linked transitions first."
						return
				draft[kind].erase(key)
				for config in draft.variants.values():
					config.get(kind,{}).erase(key)
				kind="nodes"
				key=draft.start
				apply())
		10: hand_target()
		9:
			var issue:=Graph.validate(draft)
			note(issue if issue else "All enabled variants have valid tracks and return paths.")

func create(i):
	if i==3 and kind!="actions":
		note("Select a transition first.")
		return
	var id=field("New ID",key+"_back" if i==3 else "")
	note("Lowercase IDs with underscores. New positions copy the current pose. Transition endpoints follow frame zero of each position.")
	var src=menu("From",draft.nodes.keys(),key)
	var dest=menu("To",draft.nodes.keys())
	src.get_parent().visible=i==1
	dest.get_parent().visible=i==1
	if i==3:
		note("Review reversed object movement and grips. Events and inventory effects are omitted.")
	action("Create",func():
		var target="nodes" if i==0 else "actions"
		if not Graph.valid_id(id.text) or draft[target].has(id.text):
			error.text="Use a new lowercase ID."
			return
		var data={"frames":48,"roles":{}}
		if i==0:
			for who in draft.roles:
				var motion=Graph.clip(draft,kind,key,who,v)
				var tracks={}
				for bone in motion.tracks:
					var pose=Graph.Motion.sample(motion,bone,at)
					pose.resize(6 if bone in ["hips","root"] else 3)
					tracks[bone]=[[0]+pose]
				data.roles[who]=tracks
		elif i==1:
			data.merge({"from":src.text,"to":dest.text,"label":id.text.capitalize()})
		else:
			data=Graph.reverse(b)
		kind=target
		key=id.text
		at=0
		draft[kind][key]=data
		apply())

func settings():
	var frames=numbers("Frames / FPS",[b.frames,b.get("fps",24)],1)
	if kind=="actions":
		var markers=numbers("Loop start / end",[b.get("loop_start",0),b.get("loop_end",0)],1)
		note("For repeated actions, play the intro and ending once. Set both to 0 to repeat the entire action.")
		var label=field("Menu text",b.label)
		var src=menu("From",draft.nodes.keys(),b.from)
		var dest=menu("To",draft.nodes.keys(),b.to)
		var states=["—"]+owner_ui.values_for_state()
		var boxes={}
		for name in ["state","model_state","result"]:
			boxes[name]=menu({"state":"Required state","model_state":"During movement","result":"Completed state"}[name],states,b.get(name,"—"))
		note("Inventory • comma-separated prop IDs. Repeat an ID for quantity.")
		var lists={}
		for name in ["requires","consumes","gives"]:
			lists[name]=field(name.capitalize(),", ".join(b.get(name,[])))
		action("Apply",func():
			if markers[0].value or markers[1].value:
				b.loop_start=int(markers[0].value)
				b.loop_end=int(markers[1].value)
			else:
				b.erase("loop_start")
				b.erase("loop_end")
			b.from=src.text
			b.to=dest.text
			b.label=label.text
			for name in boxes:
				b.erase(name)
				if boxes[name].selected:
					b[name]=boxes[name].text
			for name in lists:
				b[name]=[]
				for token in lists[name].text.split(",",false):
					b[name].append(token.strip_edges())
			timing(frames))
	else:
		note("The idle loops. Edit its first frame to update every connected transition.")
		action("Apply",func():timing(frames))
		action("Use this position as the start",func():draft.start=key;apply())

func timing(boxes):
	b.frames=int(boxes[0].value)
	b.fps=int(boxes[1].value)
	apply()

func actors():
	var points=Graph.slots_for(draft,v)
	var all_points=draft.slots.values()
	for config in draft.variants.values():
		if config.has("slots"):all_points.append_array(config.slots.values())
	if draft.variants.get(v,{}).has("slots"):note("Editing separate points for "+v)
	var occupancy=menu("Occupancy",["single","multiple","exclusive"],draft.occupancy)
	note("Point "+slot+" • "+role+"  /  XYZ in metres, yaw in degrees. The marker faces local +Z. Use the root joint to move from this point.")
	var fields=numbers("X / Y / Z",points[slot][role].slice(0,3))
	var yaw=numbers("Heading",[points[slot][role][3]])
	action("Update placement",func():
		draft.occupancy=occupancy.text
		points[slot][role]=read(fields)+read(yaw)
		apply())
	var id=field("New ID","")
	action("Add participant",func():
		if not Graph.valid_id(id.text) or draft.roles.has(id.text):
			error.text="Use a new role ID."
			return
		role=id.text
		draft.roles.append(role)
		for point in all_points:
			point[role]=[1,0,0,-90]
		apply())
	action("Duplicate point with all participants",func():
		if not Graph.valid_id(id.text) or points.has(id.text):
			error.text="Use a new point ID."
			return
		points[id.text]=points[slot].duplicate(true)
		slot=id.text
		apply())
	if points.size()>1:
		action("Remove point "+slot,func():
			points.erase(slot)
			slot=points.keys()[0]
			apply())
	if draft.roles.size()>1:
		action("Remove "+role+" and their tracks",func():
			draft.roles.erase(role)
			for point in all_points:
				point.erase(role)
			for data in [draft]+draft.variants.values():
				for type in ["nodes","actions"]:
					for item in data.get(type,{}).values():
						item.roles.erase(role)
						item.get("props",{}).erase(role)
						item.get("contacts",{}).erase(role)
			role=draft.roles[0]
			apply())

func variants():
	var flags={}
	for name in Graph.objects[draft.asset].variants:
		var toggle:=CheckBox.new()
		toggle.text=name
		toggle.button_pressed=draft.variants.get(name,{}).get("enabled",true)
		col.add_child(toggle)
		flags[name]=toggle
	note("Switch to another enabled variant before disabling the current one. Offset all points for "+v+".")
	var config=draft.variants.get(v,{})
	var pos=config.get("offset",[0,0,0,0])
	var xyz=numbers("X / Y / Z",pos.slice(0,3))
	var yaw=numbers("Yaw",[pos[3]])
	action("Apply variants",func():
		if not flags[v].button_pressed:
			error.text="Current variant must stay enabled."
			return
		for name in flags:
			if not draft.variants.has(name):
				draft.variants[name]={}
			draft.variants[name].enabled=flags[name].button_pressed
		draft.variants[v].offset=read(xyz)+read(yaw)
		apply())
	var custom=config.get(kind,{}).has(key)
	action(("Remove override for " if custom else "Make separate copy of ")+key+" • "+v,func():
		if not config.has(kind):
			config[kind]={}
		if custom:
			config[kind].erase(key)
		else:
			config[kind][key]=b.duplicate(true)
		draft.variants[v]=config
		apply())

func part():
	note("Frame %d • offset relative to the named pivot. The whole object uses its origin."%at)
	var which=menu("Part",["object"]+Graph.objects[draft.asset].get("moving_parts",{}).keys())
	var xyz=numbers("X / Y / Z",[0,0,0])
	var rot=numbers("Pitch / yaw / roll",[0,0,0])
	var status:=Label.new()
	col.add_child(status)
	var show_values=func(_i):
		var rows=b.get("parts",{}).get(which.text,[])
		status.text="Keys   "+str(rows.map(func(r):return r[0]))
		var values=owner_ui.scene.part_sample(rows,at)
		for i in 6:
			(xyz+rot)[i].value=values[i]
	which.item_selected.connect(show_values)
	show_values.call(0)
	for keep in [true,false]:
		action("Set key" if keep else "Remove key",func():
			if not b.has("parts"):
				b.parts={}
			var rows=b.parts.get(which.text,[]).filter(func(r):return r[0]!=at)
			if keep:
				rows.append([at]+read(xyz)+read(rot))
			rows.sort_custom(func(a,c):return a[0]<c[0])
			if rows.is_empty():
				b.parts.erase(which.text)
			else:
				b.parts[which.text]=rows
			apply())

func events():
	if kind!="actions":
		note("Choose a transition to add events.")
		return
	if not b.has("events"):
		b.events=[]
	note("Frame %d • use a sound, music, destination, prop or linked target ID. Set state uses the target ID and the value below."%at)
	var type=menu("Event",Graph.EVENTS)
	var target=field("ID","")
	var value=field("State value","")
	var xyz=numbers("Spawn X / Y / Z",[0,0,0])
	action("Add at frame "+str(at),func():
		var e={"frame":at,"type":type.text,"id":target.text}
		if e.type=="spawn_prop":
			e.position=read(xyz)
		if e.type=="set_state":
			e.value=value.text
		if not Graph.valid_event(e,b.frames):
			error.text="Check the event ID, prop or state value."
			return
		b.events.append(e)
		b.events.sort_custom(func(a,c):return a.frame<c.frame)
		apply())
	for e in b.events:
		action("Remove   %d   %s   %s"%[e.frame,e.type,e.id],func():b.events.erase(e);apply())

func hand_target():
	note("Frame %d • %s • palm target in object coordinates. Blend from zero to one for full reach. Keys override the hand after prop posing."%[at,role])
	var hand=menu("Hand",["R","L"])
	var xyz=numbers("X / Y / Z",[0,0,0])
	var weight=numbers("Reach",[1])[0]
	weight.min_value=0
	weight.max_value=1
	var status:=Label.new()
	col.add_child(status)
	var show_key=func(_i):
		var side=hand.text
		var rows=b.get("contacts",{}).get(role,{}).get(side,[])
		var rig=owner_ui.ui.stage.rig
		var grip=rig.to_global(Graph.Motion.Attachments.socket(rig,"hand_"+side,owner_ui.ui.stage.spec.scale).origin)
		for i in 3:
			xyz[i].value=grip[i]
		weight.value=1
		for r in rows:
			if r[0]==at:
				for i in 3:
					xyz[i].value=r[i+1]
				weight.value=r[4]
		status.text="Keys   "+str(rows.map(func(r):return r[0]))
	hand.item_selected.connect(show_key)
	show_key.call(0)
	for keep in [true,false]:
		action("Set target" if keep else "Remove target",func():
			if not b.has("contacts"):
				b.contacts={}
			if not b.contacts.has(role):
				b.contacts[role]={}
			var rows=b.contacts[role].get(hand.text,[]).filter(func(r):return r[0]!=at)
			if keep:
				rows.append([at]+read(xyz)+[weight.value])
			rows.sort_custom(func(a,c):return a[0]<c[0])
			if rows.is_empty():
				b.contacts[role].erase(hand.text)
			else:
				b.contacts[role][hand.text]=rows
			apply())

func inventory():
	begin("Test inventory")
	var w=owner_ui
	var ids=Graph.Props.assets.keys()
	ids.sort()
	var id=menu("Item",ids)
	var status:=Label.new()
	col.add_child(status)
	status.text=str(w.inventory)
	for n in [1,-1]:
		action("Add one" if n>0 else "Remove one",func():
			w.adjust(id.text,n)
			status.text=str(w.inventory)
			w.highlight())
	action("Done",hide)
