extends RefCounted
const Graph=preload("res://interactions.gd")
const Ensemble=preload("res://ensemble.gd")
const Forms=preload("res://interaction_forms.gd")
var scene:=Ensemble.new()
var ui
var doc:Dictionary={}
var original:Dictionary={}
var path:=""
var kind:="nodes"
var key:=""
var testing:=false
var switching:=false
var bar:=HBoxContainer.new()
var editbar:=HBoxContainer.new()
var testbar:=HBoxContainer.new()
var panel:=VBoxContainer.new()
var graph:=GraphEdit.new()
var choice:=OptionButton.new()
var variant:=OptionButton.new()
var role:=OptionButton.new()
var slot:=OptionButton.new()
var states:=OptionButton.new()
var repeat_section:=CheckBox.new()
var ignore:=CheckBox.new()
var caption:=Label.new()
var log_box:=Label.new()
var title:=Label.new()
var inventory:={}
var state:=""
var active:=""
var log_lines:=[]
var last_event:=-1
var returning:=false
var spawned_before:=[]
var forms
var current:Dictionary={}
var time_rate:=1.0

func build(studio,page,content):
	ui=studio
	scene.setup(ui)
	forms=Forms.new(self)
	page.add_child(bar)
	page.move_child(bar,1)
	bar.hide()
	bar.add_child(title)
	title.custom_minimum_size.x=145
	title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bar.add_child(editbar)
	bar.add_child(testbar)
	for box in [variant,slot,role,choice]:
		editbar.add_child(box)
		box.fit_to_longest_item=false
		box.custom_minimum_size.x=180 if box==choice else 120
		box.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	variant.tooltip_text="Object variant"
	slot.tooltip_text="Interaction point"
	role.tooltip_text="Participant to edit"
	choice.tooltip_text="Node idle or transition"
	variant.item_selected.connect(func(i):change_variant(variant.get_item_text(i)))
	slot.item_selected.connect(func(i):flush();scene.slot=slot.get_item_text(i);select_track(kind,key))
	role.item_selected.connect(func(i):
		flush()
		scene.reset()
		scene.role=doc.roles[i]
		select_track(kind,key,ui.time))
	choice.item_selected.connect(func(i):
		flush()
		var pair=choice.get_item_metadata(i)
		select_track(pair[0],pair[1]))
	var tools:=MenuButton.new()
	tools.text="Edit…"
	editbar.add_child(tools)
	for label in Forms.MENU:
		tools.get_popup().add_item(label)
	tools.get_popup().index_pressed.connect(forms.open)
	ui._button(editbar,"Undo",func():ui._restore(ui.history,ui.future))
	ui._button(editbar,"Redo",func():ui._restore(ui.future,ui.history))
	ui._button(editbar,"Save",save)
	ui._button(editbar,"Graph / Test",enter_test)
	ui._button(testbar,"+ Position",func():prompt(active,"",Vector2.INF,"",true))
	ui._button(testbar,"Save",save)
	ui._button(testbar,"Edit animation",leave_test)
	ui._button(testbar,"Interrupt",interrupt)
	ui._button(testbar,"Reset",start_test)
	ui._button(testbar,"Inventory",forms.inventory)
	repeat_section.text="Loop"
	repeat_section.tooltip_text="Repeat between action markers. Untick to play the ending."
	testbar.add_child(repeat_section)
	testbar.add_child(ignore)
	ignore.text="Ignore requirements"
	ignore.toggled.connect(func(_v):highlight())
	testbar.add_child(states)
	states.item_selected.connect(func(i):
		state=states.get_item_text(i)
		ui._refresh_pose()
		highlight())
	content.add_child(panel)
	panel.custom_minimum_size.x=540
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_child(caption)
	caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	panel.add_child(graph)
	graph.size_flags_vertical=Control.SIZE_EXPAND_FILL
	graph.minimap_enabled=false
	graph.show_grid=false
	graph.right_disconnects=false
	graph.snapping_enabled=false
	graph.connection_request.connect(func(a,i,b,_j):connect_ports(a,i,b,Vector2.INF))
	graph.connection_to_empty.connect(func(a,i,p):connect_ports(a,i,"",(p+graph.scroll_offset)/graph.zoom))
	graph.add_child(arrows)
	arrows.mouse_filter=Control.MOUSE_FILTER_IGNORE
	arrows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arrows.draw.connect(paint_arrows)
	panel.add_child(log_box)
	log_box.custom_minimum_size.y=82
	log_box.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	log_box.max_lines_visible=4
	panel.hide()
	testbar.hide()

func open(data:Dictionary,file:String):
	Graph.scan()
	doc=data
	original=data.duplicate(true)
	path=file
	scene.doc=doc
	scene.models={}
	scene.role=doc.roles[0]
	scene.models[scene.role]=ui.body.selected
	scene.slot=doc.slots.keys()[0]
	ui.header.hide()
	bar.show()
	ui.frames.editable=false
	ui.fps.editable=false
	ui.loop.disabled=true
	scene.markers.show()
	scene.variant=""
	for v in Graph.objects[doc.asset].variants:
		if doc.variants.get(v,{}).get("enabled",true):
			scene.variant=v
			break
	state=values_for_state()[0]
	inventory={}
	ui.stage.view(.69)
	ui.stage.distance=4.6 if doc.asset=="golf_kiosk" else 3.8
	ui.stage.pitch=.24
	ui.stage.target=Vector3(0,.91,.34)
	ui.stage._update_camera()
	select_track("nodes",doc.start)

func close():
	if doc.is_empty():
		return
	if testing:
		test_ui(false)
	scene.reset()
	scene.doc={}
	doc={}
	current={}
	bar.hide()
	ui.header.show()
	ui.frames.editable=true
	ui.fps.editable=true
	ui.loop.disabled=false

func beat(type,id):
	return Graph.beat(doc,type,id,scene.variant)

func values_for_state():
	return Graph.objects[doc.asset].variants[scene.variant].keys()

func change_variant(v):
	flush()
	if not doc.variants.get(v,{}).get("enabled",true):
		variant.select(Graph.objects[doc.asset].variants.keys().find(scene.variant))
		ui._message("Disabled variant • Edit → Variants")
		return
	scene.variant=v
	state=values_for_state()[0]
	select_track(kind,key)

func populate(box,values,selected):
	box.clear()
	for v in values:
		box.add_item(v)
	box.select(values.find(selected))

func refresh_bar():
	populate(variant,Graph.objects[doc.asset].variants.keys(),scene.variant)
	populate(slot,Graph.slots_for(doc,scene.variant).keys(),scene.slot)
	populate(role,doc.roles,scene.role)
	populate(states,values_for_state(),state)
	choice.clear()
	for section in ["nodes","actions"]:
		for id in doc[section]:
			var custom=doc.variants.get(scene.variant,{}).get(section,{}).has(id)
			choice.add_item(("* " if custom else "")+("Pose · " if section=="nodes" else "→ ")+id.capitalize())
			choice.set_item_metadata(choice.item_count-1,[section,id])
			if section==kind and id==key:
				choice.select(choice.item_count-1)

func select_track(type,id,at:=0.0):
	switching=true
	kind=type
	key=id
	current=beat(kind,key)
	ui._playing(false)
	ui.clip=Graph.clip(doc,kind,key,scene.role,scene.variant)
	ui.saved=ui.clip.duplicate(true)
	ui.time=clampf(at,0,ui.clip.frames-1)
	ui.props.index=0
	ui.history.clear()
	ui.future.clear()
	ui.prop_toggle.set_pressed_no_signal(false)
	ui._switch(false)
	if not scene.models.has(scene.role):
		scene.models[scene.role]=doc.roles.find(scene.role)%2
	if ui.body.selected!=scene.models[scene.role]:
		ui._change_body(scene.models[scene.role])
	var points=Graph.slots_for(doc,scene.variant)
	if not points.has(scene.slot):scene.slot=points.keys()[0]
	scene.prepare(kind,key)
	refresh_bar()
	switching=false
	ui._refresh()
	last_event=-1
	if testing:
		ui._playing(true)
		highlight()

func flush():
	if not testing and not switching and not doc.is_empty() and ui.clip!=ui.saved:
		Graph.store_clip(current,scene.role,ui.clip)
		ui.saved=ui.clip.duplicate(true)

func dirty() -> bool:
	return not doc.is_empty() and (doc!=original or ui.clip!=ui.saved)

func refresh():
	if switching or doc.is_empty():
		return
	var visual=state if testing else current.get("state",state)
	var pose_beat=current
	if kind=="actions":
		if ui.time>=ui.clip.frames-1 and not returning and current.has("result"):
			pose_beat={}
			visual=current.get("result",visual)
			# A person still in bed keeps the covers of the position they reach.
			var next=Graph.beat(doc,"nodes",current.to,scene.variant)
			if next.has("bedding"):
				pose_beat=next
				visual=next.get("model_state",visual)
		else:
			visual=current.get("model_state",visual)
	scene.sample(pose_beat,ui.time,visual)

func update_title():
	if not doc.is_empty():
		title.text=("* " if dirty() else "")+doc.get("studio_title",doc.asset.capitalize())+" / "+path.get_base_dir().get_base_dir().get_file()
		title.tooltip_text=path

func save():
	flush()
	var error:=Graph.validate(doc,false)
	if error:
		ui._message(error)
		return
	if ui.write_data(path,Graph.encode(doc)+"\n"):
		original=doc.duplicate(true)
		ui._refresh()
		var warning:=Graph.validate(doc)
		var message="Saved "+path.get_file() if not warning else "Draft saved • "+warning
		ui._message(message)
		if testing:record(message)
	else:
		ui._message("Could not save "+path)

func test_ui(on):
	testing=on
	ui.edit_pose.visible=on
	panel.visible=on
	testbar.visible=on
	editbar.visible=not on
	scene.markers.visible=not on
	ui.left.visible=not on
	ui.inspector.visible=not on
	ui.props.hide()
	ui.prop_toggle.visible=not on
	ui.timeline.visible=not on
	ui.marks.visible=not on
	ui.scrub.visible=not on
	ui.stage.mouse_filter=Control.MOUSE_FILTER_STOP
	if on:
		time_rate=ui.speed
		ui.speed=1
	else:
		ui.speed=time_rate

func enter_test():
	flush()
	var error=Graph.validate(doc,false)
	if error:
		ui._message(error)
		return
	test_ui(true)
	draw_graph()
	graph.zoom=.87
	graph.scroll_offset=Vector2.ZERO
	start_test()

func start_test():
	inventory={}
	scene.clear(scene.spawned)
	log_lines=[]
	state=values_for_state()[0]
	returning=false
	idle(doc.start)
	record("Drag a port to another position or empty space. Use + Action for a loop.")

func leave_test():
	scene.clear(scene.spawned)
	test_ui(false)
	returning=false
	select_track(kind,key)

func idle(id):
	active=id
	select_track("nodes",id)

func choose(id):
	if not testing or kind!="nodes":
		return
	var edge=beat("actions",id)
	if edge.from!=active or Graph.blocked(edge,state,inventory,ignore.button_pressed):
		return
	spawned_before=scene.spawned.get_children()
	select_track("actions",id)
	events_until(0)

func record(line):
	log_lines.append(line)
	if log_lines.size()>4:
		log_lines.pop_front()
	log_box.text="\n".join(log_lines)

func events_until(t):
	if kind!="actions" or returning:
		return
	for e in current.get("events",[]):
		if e.frame<=last_event or e.frame>t:
			continue
		record("%d   %s   %s   %s"%[e.frame,e.type,e.id,e.get("value","")])
		if e.type=="spawn_prop":
			scene.spawn(e.id,e.position)
		if e.type=="remove_prop":
			for prop in scene.spawned.get_children():
				if prop.get_meta("id")==e.id and prop.visible:
					prop.hide()
					break
	last_event=int(t)

func adjust(id,n):
	inventory[id]=maxi(0,inventory.get(id,0)+n)
	if not inventory[id]:
		inventory.erase(id)

func advance(delta):
	arrows.queue_redraw()
	if kind=="nodes":
		ui.time=fposmod(ui.time+delta*ui.clip.fps,ui.clip.frames)
		refresh()
		return
	ui.time+=delta*ui.clip.fps*(2 if returning else 1)
	if not returning and repeat_section.button_pressed and current.has("loop_end") and ui.time>=current.loop_end:
		ui.time=current.loop_start+fposmod(ui.time-current.loop_start,current.loop_end-current.loop_start)
	events_until(ui.time)
	refresh()
	if ui.time<ui.clip.frames:
		return
	var destination=current.to
	if not returning:
		for id in current.get("consumes",[]):
			adjust(id,-1)
		for id in current.get("gives",[]):
			adjust(id,1)
		for e in current.get("events",[]):
			if e.type in ["give","take"]:
				adjust(e.id,1 if e.type=="give" else -1)
		for item in scene.spawned.get_children():
			if not item.visible:
				item.free()
		state=current.get("result",state)
		record(current.label+" • "+state+" • "+str(inventory))
	idle(destination)
	if returning:
		escape()

func interrupt():
	if kind=="actions":
		for item in scene.spawned.get_children():
			if not item in spawned_before:
				item.free()
			else:
				item.show()
		idle(active)
	escape()

func escape():
	var route=Graph.route(doc,scene.variant,active,doc.start,true)
	returning=not route.is_empty()
	if returning:
		choose(route[0])
	else:
		idle(doc.start)
		record("Returned to start • temporary changes cleared")

var boxes:={}
var buttons:={}
var links=[]
var arrows=Control.new()

func draw_graph():
	graph.clear_connections()
	for box in boxes.values():
		graph.remove_child(box)
		box.queue_free()
	boxes.clear()
	buttons.clear()
	links.clear()
	var y=[28.,28.]
	var index=0
	for id in doc.nodes:
		var box=GraphNode.new()
		box.name="pose_"+id
		box.title=doc.nodes[id].get("label",id.capitalize())
		var col=index%2
		var pos=doc.nodes[id].get("layout",[24+col*296,y[col]])
		box.position_offset=Vector2(pos[0],pos[1])
		box.custom_minimum_size.x=234
		graph.add_child(box)
		boxes[id]=box
		box.dragged.connect(func(_old,new):
			doc.nodes[id].layout=[roundi(new.x),roundi(new.y)]
			update_title())
		var row=ui._row(box)
		ui._button(row,"Preview",func():returning=false;idle(id))
		ui._button(row,"+ Action",prompt.bind(id,id))
		box.set_slot(0,true,0,Color("7dc7fe"),true,0,Color("78dfc0"))
		var count=0
		for k in doc.actions:
			var a=beat("actions",k)
			if a.from!=id:continue
			count+=1
			var line=ui._row(box)
			var button=ui._button(line,a.label+(" ↻" if a.to==id else ""),choose.bind(k))
			button.clip_text=true
			button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			buttons[k]=button
			ui._button(line,"…",prompt.bind(id,a.to,Vector2.INF,k)).tooltip_text="Rename action"
			ui._button(line,"✎",edit_track.bind("actions",k)).tooltip_text="Edit animation"
			box.set_slot(line.get_index(),false,0,Color.WHITE,true,0,Color("78dfc0"))
			line.set_meta("edge",k)
		y[col]+=119+count*40
		index+=1
	var pairs={}
	for k in doc.actions:
		var edge=beat("actions",k)
		if edge.from==edge.to:continue
		var ids=[edge.from,edge.to]
		ids.sort()
		var pair="|".join(ids)
		if pairs.has(pair):
			if pairs[pair].src!=edge.from:pairs[pair].both=true
			continue
		var src=boxes[edge.from]
		var dst=boxes[edge.to]
		var port=buttons[k].get_parent().get_index()
		graph.connect_node(src.name,port,dst.name,0)
		var link={"src":edge.from,"dst":edge.to,"port":port,"both":false}
		pairs[pair]=link
		links.append(link)
	arrows.move_to_front()
	arrows.queue_redraw()

func paint_arrows():
	for link in links:
		var a=boxes[link.src]
		var b=boxes[link.dst]
		var start=a.position+a.get_output_port_position(link.port)*graph.zoom
		var end=b.position+b.get_input_port_position(0)*graph.zoom
		var points=graph.get_connection_line(start,end)
		if points.size()<2:continue
		var mid=points.size()/2
		var dir=points[mid-1].direction_to(points[mid])
		var center=(points[mid]+points[mid-1])*.5
		for sign_ in ([1,-1] if link.both else [1]):
			var tip=center+dir*sign_*9
			var tail=tip-dir*sign_*9
			var side=dir.orthogonal()*5
			arrows.draw_colored_polygon(PackedVector2Array([tip,tail+side,tail-side]),Color("c0fff3"))

func connect_ports(src,port,dst,where):
	var a=String(src).trim_prefix("pose_")
	var b=String(dst).trim_prefix("pose_")
	var k=boxes[a].get_child(port).get_meta("edge","")
	prompt(a,b,where,k,true)

func prompt(src,dst,where=Vector2.INF,k="",link=false):
	var dialog=ConfirmationDialog.new()
	dialog.title="New position" if not dst else ("Edit action" if k else "New action")
	var col=VBoxContainer.new()
	dialog.add_child(col)
	var name_field=LineEdit.new()
	if not dst:
		ui._label(col,"Position name")
	col.add_child(name_field)
	name_field.visible=not dst
	ui._label(col,"Action from "+src.capitalize())
	var label=LineEdit.new()
	col.add_child(label)
	if k:label.text=beat("actions",k).label
	var back=CheckBox.new()
	back.text="Add return action · Revert"
	back.button_pressed=true
	back.visible=link and dst!=src
	col.add_child(back)
	var hint=ui._label(col,"",Color.SALMON)
	graph.add_child(dialog)
	dialog.get_ok_button().text="Apply"
	dialog.dialog_hide_on_ok=false
	dialog.canceled.connect(dialog.queue_free)
	dialog.confirmed.connect(func():
		if not label.text.strip_edges() or (not dst and not name_field.text.strip_edges()):
			hint.text="Please fill in the names."
			return
		create_link(src,dst,name_field.text.strip_edges(),label.text.strip_edges(),where,k,link,back.visible and back.button_pressed)
		dialog.queue_free())
	dialog.popup_centered(Vector2i(350,220))
	(name_field if not dst else label).grab_focus()

func unique_id(table,label):
	var base=label.to_snake_case().validate_node_name().replace(" ","_")
	if not Graph.valid_id(base):base="entry"
	var id=base
	var n=2
	while table.has(id):
		id=base+"_"+str(n)
		n+=1
	return id

func create_link(src,dst,name_,label,where,k,link,back):
	if not dst:
		dst=unique_id(doc.nodes,name_)
		if where==Vector2.INF:where=boxes[src].position_offset+Vector2(290,50)
		var node={"frames":48,"label":name_,"roles":{},"layout":[where.x,where.y]}
		for who in doc.roles:
			var clip=Graph.clip(doc,"nodes",src,who,scene.variant)
			var tracks={}
			for bone in clip.tracks:
				var pose=Graph.Motion.sample(clip,bone,0)
				pose.resize(6 if bone in ["root","hips"] else 3)
				tracks[bone]=[[0]+pose]
			node.roles[who]=tracks
			if clip.get("props",[]):
				if not node.has("props"):node.props={}
				for prop in clip.props:
					prop.keys.resize(1)
					prop.keys[0][0]=0
				node.props[who]=clip.props
		doc.nodes[dst]=node
	if not k:
		k=unique_id(doc.actions,label)
		doc.actions[k]={"from":src,"to":dst,"frames":24,"roles":{}}
	var edge=beat("actions",k)
	if not edge.has("props") and doc.nodes[src].has("props"):
		edge.props=doc.nodes[src].props.duplicate(true)
		for props in edge.props.values():
			for prop in props:
				prop.keys.resize(1)
				prop.keys[0][0]=0
	edge.label=label
	if link:edge.to=dst
	if back and src!=dst and not doc.actions.values().any(func(a):return a.from==dst and a.to==src):
		var reverse={"from":dst,"to":src,"frames":24,"roles":{},"label":"Revert"}
		if doc.nodes[dst].has("props"):reverse.props=doc.nodes[dst].props.duplicate(true)
		doc.actions[unique_id(doc.actions,"revert_"+dst)]=reverse
	returning=false
	draw_graph()
	idle(src)
	update_title()

func edit_track(type,id):
	leave_test()
	select_track(type,id)

func highlight():
	if not testing:
		return
	caption.text=active.capitalize()+"   •   "+("Returning" if returning else (current.label if kind=="actions" else "Choose an action"))+"   •   "+state
	states.disabled=kind=="actions"
	for node in boxes:
		var reachable=doc.actions.keys().any(func(id):
			var a=beat("actions",id)
			return a.from==active and a.to==node and not Graph.blocked(a,state,inventory,ignore.button_pressed))
		var tint=Color("276d57") if node==active else (Color("285882") if reachable else Color("3c4855"))
		for area in ["titlebar","titlebar_selected"]:
			var style:=StyleBoxFlat.new()
			style.bg_color=tint
			style.content_margin_left=8
			boxes[node].add_theme_stylebox_override(area,style)
	for id in buttons:
		var a=beat("actions",id)
		var issue=Graph.blocked(a,state,inventory,ignore.button_pressed)
		if not Graph.offered(a,scene.variant):issue="Only for "+", ".join(a.only)
		var btn=buttons[id]
		btn.disabled=kind!="nodes" or active!=a.from or not issue.is_empty()
		btn.tooltip_text=a.label+" → "+a.to.capitalize()+"  "+issue
		btn.add_theme_color_override("font_disabled_color",Color("ffae59") if kind=="actions" and key==id else (Color("f58b84") if issue else Color("93a1b0")))
