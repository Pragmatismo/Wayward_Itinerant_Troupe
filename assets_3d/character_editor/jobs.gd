extends VBoxContainer
const Jobs=preload("res://job_library.gd")
const Graph=Jobs.Graph
const Chain=preload("res://chain.gd")
const MODES=["keep","replace","optional","remove"]
# Pastimes are edited on the same page with other words.
var WORD="job"
var HOME="jobs"
var FIRST="bartender"
var PAGES=["Job","Responsibilities","Equipment","Uniform"]
var LISTS=Jobs.MAPS
var ui
var folder
var book={}
var chains={}
var items={}
var doc={}
var clean=""
var d={}
var scope=""
var preview=preload("res://stage.gd").new()
var access=preload("res://personal_wardrobe.gd").new()
var tabs=TabContainer.new()
var pages=[]
var picker=OptionButton.new()
var slot_bar=HBoxContainer.new()
var status=Label.new()
var dirty=false:
	set(value):
		if value:
			var key=access.area
			doc.uniform[key]=access.rules[key]
			if not doc.uniform[key].has("mode"):
				doc.uniform[key].mode="replace"
				if not doc.uniform[key].has("chance"):doc.uniform[key].chance=100
			slot_changed.call_deferred()
var icons={}
var walking=CheckButton.new()
var request=""
var clock=0.
var equipment_filter=""
var equipment_mode=0

func build(owner_ui):
	ui=owner_ui
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_theme_constant_override("separation",10)
	folder=ui.library+"/"+HOME
	book=Jobs.scan(folder)
	Graph.scan()
	items=Graph.objects.duplicate()
	items.merge(Graph.Props.assets)
	var top=ui._row(self)
	ui._label(top,"  "+HOME.to_upper(),ui.TEAL,22)
	top.add_child(picker)
	picker.size_flags_horizontal=SIZE_EXPAND_FILL
	picker.fit_to_longest_item=false
	picker.item_selected.connect(func(i):
		var id=picker.get_item_metadata(i)
		rebuild_picker()
		if book.has(id):guard(load_job.bind(book[id])))
	ui._button(top,"New",func():guard(create.bind(false)))
	ui._button(top,"New child",func():guard(create.bind(true))).tooltip_text="Inherit this saved "+WORD
	ui._button(top,"Save",save.bind(false))
	ui._button(top,"Save copy",save.bind(true))
	ui._button(top,"Back to Studio",func():guard(close))
	var body=ui._row(self)
	body.size_flags_vertical=SIZE_EXPAND_FILL
	var left=VBoxContainer.new()
	body.add_child(left)
	left.size_flags_horizontal=SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio=.38
	left.custom_minimum_size.x=252
	left.add_child(preview)
	preview.size_flags_vertical=SIZE_EXPAND_FILL
	var views=ui._row(left)
	for angle in [["Front",0.],["Side",PI/2],["Back",PI]]:
		ui._button(views,angle[0],preview.view.bind(angle[1]))
	walking.text="Walk"
	views.add_child(walking)
	walking.toggled.connect(func(on):
		if not on:
			preview.rig.reset_bone_poses()
			access.jewels.follow())
	var demo=ui._row(left)
	ui._button(demo,"Next person",func():
		ui.landing.select((ui.landing.picker.selected+1)%ui.landing.entries.size())
		model())
	ui._button(demo,"Try uniform",access.try_on)
	body.add_child(tabs)
	tabs.size_flags_horizontal=SIZE_EXPAND_FILL
	tabs.tab_changed.connect(show_page)
	for title in PAGES:
		var scroll=ScrollContainer.new()
		scroll.name=title
		tabs.add_child(scroll)
		var page=VBoxContainer.new()
		page.add_theme_constant_override("separation",10)
		page.size_flags_horizontal=SIZE_EXPAND_FILL
		page.size_flags_vertical=SIZE_EXPAND_FILL
		scroll.add_child(page)
		pages.append(page)
	pages[3].add_child(slot_bar)
	pages[3].add_child(access)
	access.size_flags_vertical=SIZE_EXPAND_FILL
	access.build(self)
	access.data=access.catalogue(ui.landing.outfit)
	add_child(status)
	status.clip_text=true
	status.modulate=ui.TEAL
	chains=Chain.scan(ui.library+"/behaviours",{})
	if book:load_job(book.get(FIRST,book.values()[0]))
	else:create(false)

func _process(delta):
	if visible and walking.button_pressed and preview.rig:
		var walk=ui.landing.walk
		clock=fmod(clock+delta*walk.fps,walk.frames)
		preview.pose(walk,clock)
		access.jewels.follow()

func resume():
	show()
	chains=Chain.scan(ui.library+"/behaviours",{})
	show_page(tabs.current_tab)

func close():
	access.clear()
	ui.jobs=null
	ui.landing.show()
	queue_free()

func guard(cb):
	if JSON.stringify(doc)==clean:
		cb.call()
		return
	var popup=ConfirmationDialog.new()
	add_child(popup)
	popup.dialog_text="You have unsaved changes"
	popup.ok_button_text="Save"
	popup.add_button("Discard",true,"discard")
	popup.confirmed.connect(func():
		if save(false):cb.call())
	popup.custom_action.connect(func(_a):
		popup.hide()
		cb.call())
	popup.visibility_changed.connect(func():
		if not popup.visible:popup.queue_free())
	popup.popup_centered()

func rebuild_picker():
	picker.clear()
	for id in book:
		picker.add_item(book[id].name)
		picker.set_item_metadata(picker.item_count-1,id)
		if id==doc.id:picker.select(picker.item_count-1)
	if not book.has(doc.id):
		picker.add_item("New "+WORD)
		picker.set_item_metadata(picker.item_count-1,doc.id)
		picker.select(picker.item_count-1)

func create(child):
	if child and not book.has(doc.id):
		status.text="Save the parent %s first"%WORD
		return
	load_job({"id":"_draft","name":"New "+WORD,"parent":doc.id if child else ""})
	clean=""

func load_job(data):
	doc=data.duplicate(true)
	for key in LISTS:
		if not doc.has(key):doc[key]={}
	clean=JSON.stringify(doc)
	rebuild_picker()
	status.text=""
	tabs.current_tab=0
	show_page(0)
	model()

func effective():
	return Jobs.resolve(book,doc)

# Everything it uses, and anything wrong with it.
func linked(job):
	return Jobs.inspect(job,chains,items)

# A last look before saving. Empty is fine.
func problem(job):
	if job.interval[0]>job.interval[1]:return "Minimum interval exceeds maximum"
	return ""

func save(copy):
	var job=effective()
	if not job or not doc.name.strip_edges() or not job.need.strip_edges():
		status.text="Check name, work need and parent hierarchy"
		return false
	var wrong=problem(job)
	if wrong:
		status.text=wrong
		return false
	for style in job.styles:
		if not Graph.valid_id(style):
			status.text="Use comma-separated style IDs"
			return false
	var output=doc.duplicate(true)
	if copy or doc.id=="_draft":
		var base=doc.name.to_snake_case().validate_node_name().to_lower()
		var key=""
		for c in base:
			if c in "abcdefghijklmnopqrstuvwxyz0123456789_":key+=c
		if not Graph.valid_id(key) or key=="_draft":key=WORD
		output.id=key
		var number=2
		while book.has(output.id) or FileAccess.file_exists(folder+"/"+output.id+".json"):
			output.id=key+"_"+str(number)
			number+=1
		if copy and book.has(doc.id) and doc.name==book[doc.id].name:output.name+=" copy"
	if not ui.write_data(folder+"/"+output.id+".json",JSON.stringify(output,"  ",false)+"\n"):return false
	doc=output
	book[doc.id]=doc.duplicate(true)
	clean=JSON.stringify(doc)
	rebuild_picker()
	show_page(tabs.current_tab)
	status.text="Saved  ·  "+doc.name
	return true

func model():
	access.clear()
	d=ui.landing.design.duplicate(true)
	preview.load_body(ui.library+"/characters/"+d.model+".json",d)
	preview.set_detail("high")
	preview.view(0)
	preview.overlay.hide()
	refresh_uniform()

func refresh_uniform():
	access.rules=effective().get("uniform",{}).duplicate(true)
	access.refresh()
	slot_changed()
	access.try_on()

func uniform_selection(selection):
	return Jobs.outfit(Jobs.Rules.choose(access.data,d.get("wardrobe",{}),d.model),access.rules,selection)

func wipe(node):
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()

func options(parent,labels,index,callback):
	var box=OptionButton.new()
	for title in labels:box.add_item(title)
	box.select(index)
	parent.add_child(box)
	box.item_selected.connect(callback)
	return box

func field(parent,text,callback):
	var edit=LineEdit.new()
	edit.text=text
	edit.size_flags_horizontal=SIZE_EXPAND_FILL
	edit.text_changed.connect(callback)
	parent.add_child(edit)
	return edit

func number(parent,value,maximum,callback):
	var box=SpinBox.new()
	box.max_value=maximum
	box.value=value
	box.value_changed.connect(callback)
	parent.add_child(box)
	return box

func slot_changed():
	wipe(slot_bar)
	var key=access.area
	var rule=access.rules.get(key,{})
	ui._label(slot_bar,Jobs.Rules.SLOTS[key][0]+"   ",ui.TEAL,17)
	options(slot_bar,["Personal clothes","Replace","Optional replacement","Remove"],MODES.find(rule.get("mode","replace" if rule else "keep")),func(i):
		if not access.rules.has(key):access.rules[key]={"groups":{},"items":{}}
		var next=access.rules[key]
		next.mode=MODES[i]
		next.chance=50 if i==2 else 100
		doc.uniform[key]=next
		refresh_uniform())
	if rule.get("mode")=="optional":
		var chance=number(slot_bar,rule.get("chance",50),100,func(v):
			rule.chance=v
			doc.uniform[key]=rule
			access.refresh())
		chance.suffix="%"
	ui._button(slot_bar,"Reset slot",func():
		doc.uniform.erase(key)
		refresh_uniform())
	ui._label(slot_bar,"Override" if doc.uniform.has(key) else "Inherited" if rule else "Personal",ui.MUTED,14)

func show_page(index):
	if not doc:return
	if index==3:
		refresh_uniform()
		return
	var page=pages[index]
	wipe(page)
	var job=effective()
	if index==0:general(page,job)
	elif not job:ui._label(page,"Repair the parent job first")
	elif index==1:responsibilities(page,job)
	else:equipment(page,job)

func setting(page,key,title):
	var line=ui._row(page)
	ui._label(line,title,ui.TEAL).custom_minimum_size.x=166
	ui._button(line,"Reset",func():
		doc.erase(key)
		show_page(0)).tooltip_text="Restore parent or default value"
	return line

func general(page,job):
	var line=ui._row(page)
	ui._label(line,WORD.capitalize()+" name",ui.TEAL)
	field(line,doc.name,func(text):doc.name=text)
	ui._label(line,doc.id)
	line=ui._row(page)
	ui._label(line,"Parent "+WORD,ui.TEAL)
	var ids=[""]
	var names=["None"]
	for key in book:
		var route=Jobs.lineage(book,book[key])
		if not route or doc.id in route:continue
		ids.append(key)
		names.append(book[key].name)
	options(line,names,ids.find(doc.get("parent","")),func(i):
		doc.parent=ids[i]
		show_page(0)
		refresh_uniform())
	if not job:
		ui._label(page,"Missing or circular parent. Choose a new parent.")
		return
	ui._label(line,"  →  ".join(Jobs.lineage(book,doc)),ui.MUTED)
	field(setting(page,"description","Description"),job.description,func(v):doc.description=v)
	details(page,job)

func details(page,job):
	var line
	field(setting(page,"need","Routine work need"),job.need,func(v):doc.need=v.strip_edges())
	line=setting(page,"interval","Work interval")
	for i in 2:
		number(line,job.interval[i],86400,func(v):
			job.interval[i]=v
			doc.interval=job.interval)
		ui._label(line,"to" if i==0 else "seconds")
	var check=CheckBox.new()
	check.text="Allow staff areas"
	check.button_pressed=job.staff
	check.toggled.connect(func(v):doc.staff=v)
	setting(page,"staff","Access").add_child(check)
	field(setting(page,"styles","Animation order"),", ".join(job.styles),func(v):doc.styles=Array(v.replace(" ","").split(",",false)))
	ui._label(page,"Style folders are tried left to right, then the default animation.")
	page.add_child(HSeparator.new())
	ui._label(page,"Overrides   ·   "+", ".join(Jobs.FIELDS.filter(func(k):return doc.has(k))),ui.TEAL)
	ui._label(page,"Changes to a task or uniform slot replace that entry only. Reset it to follow the parent again.")

func responsibilities(page,job):
	var bar=ui._row(page)
	ui._label(bar,"Add behaviour",ui.TEAL)
	var choices=chains.keys().filter(func(id):return not job.tasks.has(id))
	choices.sort_custom(func(a,b):
		if (chains[a].need==job.need)!=(chains[b].need==job.need):return chains[a].need==job.need
		return chains[a].name<chains[b].name)
	var target=options(bar,choices.map(func(id):return chains[id].name+"  ·  "+chains[id].need),0 if choices else -1,func(_i):pass)
	target.size_flags_horizontal=SIZE_EXPAND_FILL
	target.fit_to_longest_item=false
	var lane=options(bar,Jobs.LANES,1,func(_i):pass)
	ui._button(bar,"Add",func():
		if target.selected<0:return
		doc.tasks[choices[target.selected]]={"enabled":true,"lane":Jobs.LANES[lane.selected],"weight":100,"priority":50,"interrupt":"step"}
		show_page(1))
	ui._button(bar,"New chain",open_chain.bind(""))
	for category in Jobs.LANES:
		page.add_child(HSeparator.new())
		var row=ui._row(page)
		ui._label(row,category.to_upper(),ui.TEAL,17)
		ui._label(row,{"Reactive":"Guest requests first · highest priority wins","Routine":"Weighted chores between requests","Idle":"When no work is available"}[category])
		ui._button(row,"Test roll",roll.bind(category))
		if category=="Reactive":
			var requests=[""]
			for cfg in job.tasks.values():
				if cfg.lane=="Reactive" and cfg.get("request","") not in requests:requests.append(cfg.request)
			if not request in requests:request=""
			options(row,["Any request"]+requests.slice(1),requests.find(request),func(i):request=requests[i])
		for id in job.tasks:
			var spec=job.tasks[id]
			if spec.lane!=category:continue
			var line=ui._row(page)
			var check=CheckBox.new()
			check.text=chains.get(id,{}).get("name","Missing · "+id)
			check.tooltip_text=id+(" · Local" if doc.tasks.has(id) else " · Inherited")
			if not doc.tasks.has(id):check.modulate=Color("b5ddff")
			check.size_flags_horizontal=SIZE_EXPAND_FILL
			check.clip_text=true
			check.custom_minimum_size.x=155
			check.button_pressed=spec.enabled
			check.toggled.connect(func(v):set_task(id,spec,"enabled",v))
			line.add_child(check)
			var slider=HSlider.new()
			slider.custom_minimum_size.x=95
			line.add_child(slider)
			slider.value=spec.weight
			slider.tooltip_text="Relative weight within this section"
			var label=ui._label(line,str(int(slider.value))+"%",ui.TEAL)
			label.custom_minimum_size.x=45
			slider.value_changed.connect(func(v):
				label.text=str(int(v))+"%"
				set_task(id,spec,"weight",v))
			if category=="Reactive":
				var trigger=field(line,spec.get("request",""),func(v):set_task(id,spec,"request",v.strip_edges()))
				trigger.placeholder_text="Any request"
				trigger.tooltip_text="Guest request ID. Blank matches any request."
				trigger.custom_minimum_size.x=98
				trigger.text_submitted.connect(func(_v):show_page(1))
				ui._label(line,"Priority")
				number(line,spec.priority,100,func(v):set_task(id,spec,"priority",v))
			else:
				options(line,["Yield now","Finish step","Finish task"],["now","step","task"].find(spec.interrupt),func(i):set_task(id,spec,"interrupt",["now","step","task"][i])).tooltip_text="When a guest asks for help"
			ui._button(line,"Graph",open_chain.bind(id)).disabled=not chains.has(id)
			var settings=ui._button(line,"…",edit_task.bind(id,spec))
			settings.tooltip_text="Change section, request or animation style"
			ui._button(line,"Reset" if book.has(doc.get("parent","")) and Jobs.resolve(book,book[doc.parent]).tasks.has(id) else "Remove",func():
				doc.tasks.erase(id)
				show_page(1))

func edit_task(id,spec):
	var popup=ConfirmationDialog.new()
	add_child(popup)
	popup.title=chains.get(id,{}).get("name",id)
	var col=VBoxContainer.new()
	col.custom_minimum_size.x=410
	popup.add_child(col)
	ui._label(col,"Responsibility")
	var lane=options(col,Jobs.LANES,Jobs.LANES.find(spec.lane),func(_v):pass)
	ui._label(col,"Guest request ID · Reactive only")
	var trigger=field(col,spec.get("request",""),func(_v):pass)
	ui._label(col,"Animation folder · leave blank to follow job")
	var style=field(col,spec.get("style",""),func(_v):pass)
	popup.confirmed.connect(func():
		var key=style.text.strip_edges()
		if key and not Graph.valid_id(key):
			status.text="Invalid style ID. No changes applied."
			return
		spec.style=key
		spec.request=trigger.text.strip_edges()
		spec.lane=Jobs.LANES[lane.selected]
		doc.tasks[id]=spec
		show_page(1))
	popup.visibility_changed.connect(func():
		if not popup.visible:popup.queue_free())
	popup.popup_centered()

func set_task(id,spec,key,value):
	spec[key]=value
	doc.tasks[id]=spec

func roll(category):
	var id=Jobs.choose(effective(),category,chains,request)
	status.text=category+"  ·  "+chains.get(id,{}).get("name","No eligible tasks")
	if id:
		var flow=Chain.new()
		flow.start(chains,chains[id])
		var route=[]
		while flow.at:
			var n=flow.step(d.get("personality",{}),0,{}, {})
			if n:
				route.append(n.title)
				flow.advance(true)
		status.text+="    /    "+"   →   ".join(route)
		status.tooltip_text=status.text

func open_chain(id):
	hide()
	ui.landing.launch(4)
	var w=ui.pathways
	w.associated=linked(effective()).items.keys()
	w.job_styles=Jobs.styles_for(effective(),id)
	if id:w.load_doc(chains[id])
	else:
		w.create()
		w.doc.need=effective().need
		if w.job_styles:w.doc.style=w.job_styles[0]
		w.draw_graph()

func equipment(page,job):
	var report=linked(job)
	var line=ui._row(page)
	var search=field(line,equipment_filter,func(v):equipment_filter=v)
	search.placeholder_text="Search items, variants, categories, #include, -exclude"
	search.clear_button_enabled=true
	var count=ui._label(page,"",ui.TEAL)
	for warning in report.warnings:ui._label(page,warning,Color("ffbc88"))
	var scroll=ScrollContainer.new()
	scroll.size_flags_vertical=SIZE_EXPAND_FILL
	page.add_child(scroll)
	var rows=VBoxContainer.new()
	rows.size_flags_horizontal=SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var entries={}
	var update=func():
		var words=equipment_filter.to_lower().split(" ",false)
		var total=0
		for key in entries:
			var entry=entries[key]
			var used=job.equipment.get(key,false) or not report.items.get(key,[]).is_empty()
			var match_filter=equipment_mode==0 or (equipment_mode==1)==used
			for word in words:
				if word.begins_with("-"):match_filter=match_filter and word.substr(1) not in entry.tags
				elif word.begins_with("#"):match_filter=match_filter and word.substr(1) in entry.tags
				else:match_filter=match_filter and word in entry.text
			entry.row.visible=match_filter
			if match_filter:total+=1
		count.text="%d of %d items  ·  Used includes linked tasks and manually pinned items."%[total,entries.size()]
	var group=ButtonGroup.new()
	for i in 3:
		var button=ui._button(line,["All","Used","Unused"][i],func():
			equipment_mode=i
			scroll.scroll_vertical=0
			update.call())
		button.toggle_mode=true
		button.button_group=group
		button.button_pressed=i==equipment_mode
	var keys=items.keys().filter(func(id):return id not in Graph.ACTIVITIES)
	keys.sort_custom(func(a,b):return items[a].title.naturalnocasecmp_to(items[b].title)<0)
	for id in keys:
		var row=ui._row(rows)
		var item=items[id]
		var check=CheckBox.new()
		check.text=item.title
		check.tooltip_text=id
		if item.get("icons",{}):
			if not icons.has(id):
				var img=Image.new()
				if img.load_png_from_buffer(Marshalls.base64_to_raw(item.icons.values()[0]))==OK:
					img.resize(34,34,Image.INTERPOLATE_LANCZOS)
					icons[id]=ImageTexture.create_from_image(img)
			check.icon=icons.get(id)
		check.clip_text=true
		check.custom_minimum_size.x=212
		check.button_pressed=job.equipment.get(id,false)
		row.add_child(check)
		check.toggled.connect(func(v):
			doc.equipment[id]=v
			job.equipment[id]=v
			update.call())
		var links=report.items.get(id,[])
		var text=", ".join(links) if links else "No linked task"
		var label=ui._label(row,text,ui.TEAL if links else ui.MUTED,14)
		label.size_flags_horizontal=SIZE_EXPAND_FILL
		label.clip_text=true
		label.tooltip_text=text
		var path=report.paths.get(id,Graph.resolve(job.styles,"object",id))
		if Graph.Props.assets.has(id):ui._label(row,"Hand prop")
		elif path:ui._button(row,"Animation",open_graph.bind(path))
		else:ui._label(row,"No animation",Color("ffbc88"))
		ui._button(row,"Reset",func():
			doc.equipment.erase(id)
			show_page(2))
		var tags=item.get("tags",["indoor"])
		var terms=[id,item.title,item.get("category","")]+tags+item.get("variants",{}).keys()
		entries[id]={"row":row,"tags":tags,"text":" ".join(terms).to_lower()}
	search.text_changed.connect(func(_v):
		scroll.scroll_vertical=0
		update.call())
	update.call()

func open_graph(path):
	hide()
	ui.editor.show()
	ui.browser.styles.text=",".join(effective().styles)
	ui.demo=d
	ui._change_body(int(d.model=="leo"))
	ui.leave_object()
	ui.interactions.open(JSON.parse_string(FileAccess.get_file_as_string(path)),path)
	ui.interactions.enter_test()
