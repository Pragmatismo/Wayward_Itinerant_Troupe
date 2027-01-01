extends VBoxContainer
const Layers=preload("res://layers.gd")
const Chain=preload("res://chain.gd")
var ui
var associated=[]
var job_styles=[]
var graph=GraphEdit.new()
var library=ItemList.new()
var panel=VBoxContainer.new()
var search=LineEdit.new()
var status=Label.new()
var title=LineEdit.new()
var need=LineEdit.new()
var op=OptionButton.new()
var weather=OptionButton.new()
var book={}
var doc={}
var selected=""
var undo=[]
var redo=[]
var clean=""
var prompt=ConfirmationDialog.new()
var pending
var trace=RichTextLabel.new()
var objects={}
var folder=""
var simulation
var flags={}
var inventory={}
var failed_steps=CheckBox.new()

func build(owner_ui):
	ui=owner_ui
	folder=ui.library+"/behaviours"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var top=ui._row(self)
	ui._button(top,"‹ "+ui.jobs.HOME.capitalize() if is_instance_valid(ui.jobs) else "‹ Studio",func():guard(close))
	for pair in [["New",create],["Save",save.bind(false)],["Save copy",save.bind(true)],["Undo",history.bind(false)],["Redo",history.bind(true)]]:
		ui._button(top,pair[0],pair[1])
	title.size_flags_horizontal=SIZE_EXPAND_FILL
	top.add_child(title)
	ui._label(top,"Need")
	top.add_child(need)
	need.custom_minimum_size.x=145
	for pair in [[title,"name"],[need,"need"]]:
		var field=pair[0]
		var key=pair[1]
		field.text_changed.connect(func(v):
			record()
			doc[key]=v)
	var mid=ui._row(self)
	mid.size_flags_vertical=SIZE_EXPAND_FILL
	var left=VBoxContainer.new()
	mid.add_child(left)
	left.custom_minimum_size.x=204
	ui._label(left,"BEHAVIOUR LIBRARY",ui.TEAL)
	left.add_child(search)
	search.placeholder_text="Search name or need"
	search.text_changed.connect(func(_v):browse())
	left.add_child(library)
	library.size_flags_vertical=SIZE_EXPAND_FILL
	library.item_selected.connect(func(i):
		var id=library.get_item_metadata(i)
		if id:guard(load_doc.bind(book[id])))
	mid.add_child(graph)
	graph.size_flags_horizontal=SIZE_EXPAND_FILL
	graph.right_disconnects=true
	graph.connection_request.connect(link)
	graph.disconnection_request.connect(func(a,k,_b,_j):link(a,k,"",0))
	graph.node_selected.connect(func(node):inspect(str(node.name)))
	graph.node_deselected.connect(func(_node):about.call_deferred())
	graph.end_node_move.connect(moved)
	var side=VBoxContainer.new()
	side.custom_minimum_size.x=256
	mid.add_child(side)
	var line=ui._row(side)
	for k in Chain.OPS:op.add_item(k)
	line.add_child(op)
	op.size_flags_horizontal=SIZE_EXPAND_FILL
	ui._button(line,"+ Step",add_step)
	var scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=SIZE_EXPAND_FILL
	side.add_child(scroll)
	scroll.add_child(panel)
	panel.size_flags_horizontal=SIZE_EXPAND_FILL
	ui._label(side,"TEST  ·  ASSUMED OUTCOMES",ui.TEAL)
	for k in ["Clear","Light rain","Rain","Heavy rain","Storm","Heavy storm"]:weather.add_item(k)
	side.add_child(weather)
	failed_steps.text="Simulate unavailable targets"
	side.add_child(failed_steps)
	line=ui._row(side)
	ui._button(line,"Step",test.bind(0))
	ui._button(line,"Run",test.bind(1))
	ui._button(line,"×1,000",test.bind(1000))
	trace.custom_minimum_size.y=146
	trace.scroll_following=true
	side.add_child(trace)
	add_child(status)
	status.clip_text=true
	status.modulate=ui.TEAL
	add_child(prompt)
	prompt.dialog_text="Discard unsaved behaviour changes?"
	prompt.ok_button_text="Discard"
	prompt.confirmed.connect(func():pending.call())
	book=Chain.scan(folder,{})
	browse()
	if book:load_doc(book.values()[0])
	else:create()

func guard(cb):
	if clean==JSON.stringify(doc):cb.call()
	else:
		pending=cb
		prompt.popup_centered()

func close():
	if is_instance_valid(ui.jobs):ui.jobs.resume()
	else:ui.landing.show()
	queue_free()

func browse():
	library.clear()
	var groups={}
	for key in book:
		var d=book[key]
		if search.text and (d.name+" "+d.need).findn(search.text)<0:continue
		if not groups.has(d.need):groups[d.need]=[]
		groups[d.need].append(key)
	for group in groups:
		var i=library.add_item(group.to_upper())
		library.set_item_disabled(i,true)
		library.set_item_custom_fg_color(i,ui.TEAL)
		for key in groups[group]:
			i=library.add_item("   "+book[key].name)
			library.set_item_metadata(i,key)

func create():
	guard(load_doc.bind({"id":"new","name":"New behaviour","need":"entertainment","start":"s1","nodes":{"s1":{"title":"Finish","op":"Finish","x":70,"y":90}}}))

func load_doc(d):
	doc=d.duplicate(true)
	undo.clear()
	redo.clear()
	clean=JSON.stringify(doc)
	selected=doc.start
	graph.scroll_offset=Vector2.ZERO
	graph.zoom=.8
	trace.clear()
	draw_graph()
	about()

func save(copy):
	var err=Chain.error(doc)
	if err:
		status.text=err
		return false
	var d=doc.duplicate(true)
	var path=d.get("_path","")
	d.erase("_path")
	if copy or not path:
		var stem=d.name.to_snake_case().validate_filename()
		var group=d.need.to_snake_case().validate_filename()
		if group in ["",".",".."] or not stem:return false
		d.id=stem
		var i=2
		while book.has(d.id) or FileAccess.file_exists(folder+"/"+group+"/"+d.id+".beh"):
			d.id=stem+"_"+str(i)
			i+=1
		if copy:d.name+=" copy"
		path=folder+"/"+group+"/"+d.id+".beh"
	if not ui.write_data(path,JSON.stringify(d,"  ")+"\n"):return false
	d._path=path
	book[d.id]=d
	browse()
	load_doc(d)
	status.text="Saved "+path.get_file()
	return true

func record():
	simulation=null
	undo.append(doc.duplicate(true))
	if undo.size()>100:undo.pop_front()
	redo.clear()

func history(forward):
	var source=redo if forward else undo
	if not source:return
	var dest=undo if forward else redo
	dest.append(doc)
	doc=source.pop_back()
	draw_graph()

func moved():
	record()
	for id in doc.nodes:
		var pos=graph.get_node(id).position_offset
		doc.nodes[id].x=pos.x
		doc.nodes[id].y=pos.y

func link(a,k,b,_j):
	record()
	doc.nodes[str(a)]["yes" if k==0 else "no"]=str(b)
	draw_graph.call_deferred()

func add_step():
	record()
	var id="s"+str(Time.get_ticks_usec())
	var pos=(graph.scroll_offset+graph.size*.38)/graph.zoom
	selected=id
	doc.nodes[id]={"title":op.text,"op":op.text,"x":pos.x,"y":pos.y}
	draw_graph()

func remove_step():
	if selected==doc.start:
		status.text="Set another start step first"
		return
	record()
	doc.nodes.erase(selected)
	for n in doc.nodes.values():
		for k in ["yes","no"]:
			if n.get(k)==selected:n.erase(k)
	selected=doc.start
	draw_graph()

func draw_graph():
	simulation=null
	title.text=doc.name
	need.text=doc.need
	graph.clear_connections()
	for child in graph.get_children():
		if child is GraphNode:
			graph.remove_child(child)
			child.queue_free()
	for id in doc.nodes:
		var n=doc.nodes[id]
		var box=GraphNode.new()
		box.name=id
		box.title=("▶  " if doc.start==id else "")+n.title
		box.position_offset=Vector2(n.x,n.y)
		box.custom_minimum_size.x=210
		graph.add_child(box)
		var branch=n.op in ["Chance","Check"]
		ui._label(box,n.op+("  %d%%"%n.get("chance",50) if n.op=="Chance" else "")+("      Yes" if branch else ""),ui.TEAL)
		box.set_slot(0,true,0,Color.WHITE,n.op!="Finish",0,ui.TEAL)
		if n.op!="Finish":
			ui._label(box,"No" if branch else "On failure",Color("ffa18c")).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
			box.set_slot(1,false,0,Color.WHITE,true,0,Color("ffa18c"))
	for id in doc.nodes:
		for k in 2:
			var target=doc.nodes[id].get(["yes","no"][k],"")
			if target:graph.connect_node(id,k,target,0)
	inspect(selected if doc.nodes.has(selected) else doc.start)
	status.text="Drag outputs to inputs  ·  Green continues  ·  Coral branches or handles failure  ·  Right-click port to disconnect"

func field(n,key,caption,default_value):
	ui._label(panel,caption)
	var box=LineEdit.new()
	box.text=str(n.get(key,default_value))
	panel.add_child(box)
	box.text_changed.connect(func(v):
		record()
		n[key]=v if default_value is String else v.to_float()
		if key=="title":graph.get_node(selected).title=v
		if key=="chance" and n.op=="Chance":graph.get_node(selected).get_child(0).text="Chance  %d%%      Yes"%n[key])
	return box

# Scenes with no furniture, for one or for two.
func scenes(cast):
	var out=[]
	for file in Layers.files(ui.library+"/animations/default/object"):
		if not file.begins_with("activity_") or not file.ends_with(".caj"):continue
		var d=JSON.parse_string(Layers.text(ui.library+"/animations/default/object/"+file))
		if d is Dictionary and d.roles.size()==cast:out.append(file.get_basename())
	return out

func scene_actions(id):
	var d=JSON.parse_string(Layers.text(ui.library+"/animations/default/object/"+id+".caj"))
	return d.actions.keys() if d is Dictionary else []

# The part after the space.
func second(input,ids,title_text,many):
	var select=OptionButton.new()
	for key in [title_text]+ids:select.add_item(key)
	select.item_selected.connect(func(index):
		if not index:return
		var rest=input.text.get_slice(" ",1) if input.text.contains(" ") else ""
		input.text=input.text.get_slice(" ",0)+" "+(rest+"," if many and rest else "")+select.get_item_text(index)
		input.text_changed.emit(input.text)
		select.select(0))
	panel.add_child(select)

# What the whole chain is for, when nothing is selected.
func about():
	if doc.get("need","")!="pastime":return
	for c in panel.get_children():
		panel.remove_child(c)
		c.queue_free()
	ui._label(panel,"FOR A PASTIME",ui.TEAL)
	ui._label(panel,"Counts as")
	var box=LineEdit.new()
	box.text=doc.get("counts","")
	box.placeholder_text="Activity ID, such as sunbathing"
	panel.add_child(box)
	box.text_changed.connect(func(v):
		record()
		if v.strip_edges():doc.counts=v.strip_edges()
		else:doc.erase("counts"))
	var check=CheckBox.new()
	check.text="Company joins in"
	check.tooltip_text="The people they came with probably do it as well"
	check.button_pressed=doc.get("company",false)
	panel.add_child(check)
	check.toggled.connect(func(v):
		record()
		if v:doc.company=true
		else:doc.erase("company"))

func inspect(id):
	if not doc.nodes.has(id):return
	selected=id
	for c in panel.get_children():
		panel.remove_child(c)
		c.queue_free()
	var n=doc.nodes[id]
	field(n,"title","STEP  ·  "+n.op,"")
	var hints={"Maintain":"Maintenance action","Call":"Behaviour file ID","Change":"flag, clear, give, take, drop + ID or dress","Activity":"Scene, then what to do there","Act":"Clips, then which way to face","Stroll":"Where, or @ and an activity, and how many legs","Creature":"stroke, fetch, feed, photo or look, then which kinds (blank = any)","Spot":"What to do on their own towel","Share":"Scene for two, then what to do","Place":"What to put down","Swim":"sea, pool or dive (blank = any)","Use":"Action IDs in order (blank = auto)","Offer":"What is on the tray, the need it sees to and how many people","Find":"", "Move":"Remembered name (blank = last)","Service":"hunger / thirst / eat / toilet","Check":"Need, prop, trait or rain","Chance":"Trait ID (optional)"}
	if hints.get(n.op,""):field(n,"arg",hints[n.op],"")
	if n.op in ["Maintain","Service","Activity","Chance","Check","Use","Act","Stroll","Creature","Spot","Share","Place","Swim","Offer"]:
		var ids=[]
		match n.op:
			"Act":for file in Layers.files(ui.library+"/animations/default/prop"):if file.ends_with(".caj"):ids.append(file.get_basename())
			"Stroll":ids=Chain.WALKS.duplicate()
			"Creature":ids=Chain.CREATURE.duplicate()
			"Swim":ids=["sea","pool","dive"]
			"Offer":ids=["Champagne thirst 6","Canapés hunger 6","Tea thirst 5"]
			"Place":
				if not objects:scan_objects(ui.library+"/library")
				ids=["sandcastle"].filter(func(k):return objects.has(k))
			"Spot":ids=scene_actions("activity_beach_spot")
			"Share":ids=scenes(2)
			"Maintain":ids=Chain.MAINTENANCE
			"Service":ids=["hunger","thirst","eat","toilet"]
			"Chance","Check":
				ids=preload("res://temperament.gd").TRAITS.keys()
				if n.op=="Check":ids+=["rain","hunger","thirst","toilet"]
			"Activity":ids=scenes(1)
			"Use":
				var targets=n.get("models","")
				if targets.begins_with("$"):
					for step in doc.nodes.values():
						if step.get("remember","")==targets.substr(1):
							targets=step.get("models","")
							break
				for model in targets.split(","):
					if not model.is_valid_identifier():continue
					var path=preload("res://interactions.gd").resolve(job_styles+[doc.get("style","")],"object",model)
					if not FileAccess.file_exists(path):continue
					var data=JSON.parse_string(Layers.text(path))
					for action in data.actions:
						if action not in ids:ids.append(action)
		if ids:
			var input=panel.get_child(-1)
			var select=OptionButton.new()
			var lists=n.op in ["Use","Spot"]
			select.add_item("Append action…" if lists else "Add a clip…" if n.op=="Act" else "Choose value…")
			for key in ids:select.add_item(key)
			select.item_selected.connect(func(index):
				if not index:return
				var prefix=input.text+"," if lists and input.text else ""
				var facing=""
				if n.op=="Act" and input.text:
					# One of several, all facing the same way.
					prefix=input.text.get_slice(" ",0)+"|"
					facing=" "+input.text.get_slice(" ",1) if input.text.contains(" ") else ""
				input.text=prefix+select.get_item_text(index)+facing
				input.text_changed.emit(input.text)
				select.select(0)
				if n.op in ["Maintain","Activity","Share"]:inspect.call_deferred(id))
			panel.add_child(select)
			if n.op in ["Activity","Share"] and n.get("arg","").get_slice(" ",0) in ids:second(input,scene_actions(n.arg.get_slice(" ",0)),"Then…",true)
			if n.op=="Act":second(input,["look","sea","mate"],"Face…",false)
			if lists or n.op in ["Activity","Share"]:
				var help=ui._label(panel,"a|b is a choice and a*2-3 repeats it. Steps in between are filled in.",ui.MUTED,12)
				help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if n.op=="Maintain" and n.get("arg","") in ["away","errand"]:
		field(n,"min","Gone for at least (hotel minutes)",25)
		field(n,"max","and at most",75)
	if n.op=="Maintain" and n.get("arg","")=="station":
		field(n,"radius","Trolley radius (metres, 2–20)",6)
	if n.op=="Call":
		var picker=OptionButton.new()
		picker.add_item("Choose a chain…")
		for key in book:
			if key!=doc.id:picker.add_item(key)
		var target_field=panel.get_child(-1)
		picker.item_selected.connect(func(i):
			if i:
				target_field.text=picker.get_item_text(i)
				target_field.text_changed.emit(target_field.text))
		panel.add_child(picker)
	if n.op in ["Use","Find","Service"] or n.op=="Maintain" and n.get("arg","")=="repair":
		var edit=field(n,"models","Object IDs or $memory","")
		ui._button(panel,"Choose objects…",pick_objects.bind(edit))
	if n.op in ["Use","Find"]:
		field(n,"remember","Remember as","last")
		for key in (["condition","set_flag","clear_flag"] if n.op=="Use" else ["condition"]):
			var choices=[""]+preload("res://job_library.gd").FLAGS
			var menu=OptionButton.new()
			var title={"condition":"Requires","set_flag":"Set on success","clear_flag":"Clear on success"}[key]
			for flag in choices:menu.add_item(title+" · "+(flag.capitalize() if flag else "None"))
			menu.select(choices.find(n.get(key,"")))
			menu.item_selected.connect(func(i):
				record()
				n[key]=choices[i])
			panel.add_child(menu)
		var check=CheckBox.new()
		check.text="Sequence by variant"
		check.button_pressed=n.get("ordered",false)
		panel.add_child(check)
		check.toggled.connect(func(v):
			record()
			n.ordered=v)
	if n.op=="Chance":
		field(n,"chance","Base chance (%)",50)
		field(n,"rain","Change per rain level",0)
		field(n,"bias","Change per trait point above 50",0)
		field(n,"min","Guaranteed passes",0)
		field(n,"max","Maximum passes",20)
	if n.op=="Check":field(n,"chance","Trait threshold",50)
	if n.op=="Wait":
		field(n,"seconds","Minimum seconds",3)
		field(n,"longest","Maximum seconds",3)
	if n.op!="Finish":
		var allow=CheckBox.new()
		panel.add_child(allow)
		allow.text="Stop here if a need arises"
		allow.button_pressed=n.get("interrupt",false)
		allow.toggled.connect(func(v):
			record()
			n.interrupt=v)
	ui._button(panel,"Set as start",func():
		record()
		doc.start=id
		draw_graph())
	ui._button(panel,"Delete step",remove_step)

func scan_objects(path):
	for sub in Layers.dirs(path):scan_objects(path.path_join(sub))
	for file in Layers.files(path):
		if not file.ends_with(".kit"):continue
		var kit=JSON.parse_string(Layers.text(path.path_join(file)))
		if kit is Dictionary:objects[kit.id]=kit.get("category","")+" / "+kit.title

func pick_objects(edit):
	if not objects:scan_objects(ui.library+"/library")
	var popup=AcceptDialog.new()
	popup.title="Select objects"
	add_child(popup)
	var box=VBoxContainer.new()
	popup.add_child(box)
	var filter=LineEdit.new()
	filter.placeholder_text="Search by category, name or ID"
	box.add_child(filter)
	var scroll=ScrollContainer.new()
	box.add_child(scroll)
	scroll.size_flags_vertical=SIZE_EXPAND_FILL
	var rows=VBoxContainer.new()
	scroll.add_child(rows)
	var ids=Array(edit.text.replace(" ","").split(",",false))
	var n=doc.nodes[selected]
	var weights=n.get("weights",{}).duplicate()
	var sorted=objects.keys()
	sorted.sort_custom(func(a,b):
		if (a in associated)!=(b in associated):return a in associated
		return objects[a]<objects[b])
	for id in sorted:
		var b=CheckBox.new()
		b.text=objects[id]
		if id in associated:
			b.text="★ "+b.text
			b.modulate=ui.TEAL
		b.tooltip_text=id
		b.button_pressed=id in ids
		var line=ui._row(rows)
		line.add_child(b)
		b.custom_minimum_size.x=374
		b.clip_text=true
		var weight=SpinBox.new()
		line.add_child(weight)
		weight.suffix="%"
		weight.value=weights.get(id,100)
		weight.editable=b.button_pressed
		weight.value_changed.connect(func(v):
			if v==100:weights.erase(id)
			else:weights[id]=v)
		b.toggled.connect(func(on):
			weight.editable=on
			if on:ids.append(id)
			else:ids.erase(id))
	filter.text_changed.connect(func(q):
		for line in rows.get_children():
			var b=line.get_child(0)
			line.visible=(b.text+b.tooltip_text).findn(q)>=0)
	popup.confirmed.connect(func():
		edit.text=",".join(ids)
		edit.text_changed.emit(edit.text)
		n.weights=weights
		inspect.call_deferred(selected))
	popup.visibility_changed.connect(func():
		if not popup.visible:popup.queue_free())
	popup.popup_centered(Vector2i(560,550))

func test(count):
	var err=Chain.error(doc)
	if err:
		status.text=err
		return
	var successes=0
	var hits={}
	if count:simulation=null
	for i in maxi(count,1):
		if not simulation or not simulation.at:
			simulation=Chain.new()
			simulation.start(book,doc)
			flags={doc.need:true}
			inventory={}
			if count<2:trace.clear()
		while simulation.at:
			var n=simulation.step(ui.landing.design.get("personality",{}),weather.selected,flags,inventory)
			if n:
				hits[n.title]=hits.get(n.title,0)+1
				var arg=n.get("arg","")
				var ok=not failed_steps.button_pressed or n.op in ["Wait","Change"]
				# Simulate a finite patch of litter when testing without a live map.
				if ok and n.op=="Maintain" and arg in ["collect","empty","mop","dishes"]:
					var remaining=simulation.memory.get(arg,2)
					ok=remaining>0
					simulation.memory[arg]=remaining-1
				if n.op=="Change":
					var key=arg.get_slice(" ",1)
					match arg.get_slice(" ",0):
						"flag":flags[key]=true
						"clear":flags.erase(key)
						"give":inventory[key]=1
						"take","drop":inventory.erase(key)
				if ok and n.op=="Service" and arg!="hunger":flags.erase("hunger" if arg=="eat" else arg)
				simulation.advance(ok)
			if count<2:trace.append_text(simulation.note+"\n")
			if not count:break
		if not simulation.at and not simulation.failed:successes+=1
	if count>1:
		trace.text="%d / %d finished"%[successes,count]
		for label in hits:trace.text+="\n%s · %.2f per run"%[label,float(hits[label])/count]
	else:
		for node in graph.get_children():
			if node is GraphNode:node.selected=simulation.doc.id==doc.id and str(node.name)==simulation.at
		status.text=("Next · "+simulation.doc.name+" / "+simulation.at) if simulation.at else ("Failed" if simulation.failed else "Finished")
