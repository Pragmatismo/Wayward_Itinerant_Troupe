extends "res://jobs.gd"
## The Pastimes page. A pastime is a job for somebody on holiday, so this is the Jobs page with
## other questions on it: when, how long, who for and what there is to do. See guides/pastimes.md.
const Files=preload("res://pastime_library.gd")
const Layers=preload("res://layers.gd")
# The map editor's own lists of activities and stickers.
var Icons=load(ProjectSettings.globalize_path("res://../map_editor/brochure/art.gd").simplify_path())
var Lib=load(ProjectSettings.globalize_path("res://../map_editor/brochure/activity_library.gd").simplify_path())
const TRAITS=preload("res://temperament.gd").TRAITS
const PART={"Arrive":"Once each, first. The slider is how likely.","Main":"The point of being there","Easy":"In between, and when they are tired","Leave":"Once each, on the way out"}

func _init():
	WORD="pastime"
	HOME="pastimes"
	FIRST="beach_time"
	PAGES=["Pastime","Things to do","Equipment","Costume"]
	LISTS=Files.LISTS

func build(owner_ui):
	Lib.read(owner_ui.library)
	Icons.base=owner_ui.library
	super.build(owner_ui)

func effective():return Files.whole(book,doc)

func linked(job):
	var out={"items":Files.fittings(job,chains,items,Lib.objects),"warnings":[],"paths":{}}
	for id in job.tasks:if not chains.has(id):out.warnings.append("Missing chain · "+id)
	return out

func problem(job):
	if job.minutes[0]>=job.minutes[1]:return "The long visit has to be longer than the short one"
	if not job.place:return "Say what makes a place for it, or nobody will know where to go without paint"
	if Lib.activities.has(doc.id) and not Lib.activities[doc.id].get("pastime",false):return "There is already an activity called "+doc.id
	return ""

# Somebody with a wardrobe of their own, to see what they would turn up in.
func model():
	for i in ui.landing.entries.size():
		if ui.landing.design.get("wardrobe",{}):break
		ui.landing.select((maxi(ui.landing.picker.selected,0)+1)%ui.landing.entries.size())
	super.model()

func uniform_selection(selection):
	var tag=effective().get("wear","")
	var pool={}
	var book_of=ui.landing.outfit.outfits.book
	for slot in access.data:pool[slot]=access.data[slot].filter(func(item):return not tag or tag in book_of.flags(item[2],item[0]))
	var worn={}
	for attempt in 8:
		worn=Jobs.Rules.choose(pool,d.get("wardrobe",{}),d.model)
		if worn.has("full") or worn.has("bottoms") and (tag=="swimming" or worn.has("tops")):break
	# Nothing of their own for it. Lend them something.
	if not worn.has("full"):
		for slot in ["bottoms","tops"]:
			if worn.has(slot) or slot=="tops" and tag=="swimming" and d.model=="leo":continue
			var from=pool[slot] if pool[slot] else access.data[slot].filter(func(item):return "swimming" not in book_of.flags(item[2],item[0]))
			if from:worn[slot]=from.pick_random()[2]
	return Jobs.outfit(worn,access.rules,selection)

func about(page,text):
	var l=ui._label(page,text,ui.MUTED,13)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

func details(page,job):
	# --- A picture, and what they wear.
	var line=setting(page,"icon","Sticker")
	var picture=TextureRect.new()
	picture.custom_minimum_size=Vector2(38,38)
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.texture=Icons.sticker(job.icon,64)
	line.add_child(picture)
	var stickers=Array(Layers.files(ui.library+"/stickers")).filter(func(f):return f.get_extension()=="svg").map(func(f):return f.get_basename())
	var sticker=options(line,stickers,stickers.find(job.icon),func(i):
		doc.icon=stickers[i]
		picture.texture=Icons.sticker(stickers[i],64))
	sticker.size_flags_horizontal=SIZE_EXPAND_FILL
	line=setting(page,"wear","What they wear")
	var wear=Files.WEAR.keys()
	options(line,Files.WEAR.values(),wear.find(job.wear),func(i):
		doc.wear=wear[i]
		refresh_uniform())
	var keep=CheckBox.new()
	keep.text="Stay in it afterwards"
	keep.button_pressed=job.keep_on
	keep.toggled.connect(func(v):doc.keep_on=v)
	line.add_child(keep)
	if job.uniform:ui._label(line,"There is an exact costume as well, and that wins",ui.TEAL,13)
	# --- When, and roughly how long.
	line=setting(page,"minutes","Short and long visits")
	for i in 2:
		var box=number(line,job.minutes[i],720,func(v):
			job.minutes[i]=v
			doc.minutes=job.minutes)
		box.step=5
		ui._label(line,"to" if i==0 else "hotel minutes, more or less")
	line=setting(page,"when","Starts in the")
	for part in Files.TIMES:
		var check=CheckBox.new()
		check.text=part
		check.button_pressed=part in job.when.split(" ",false)
		line.add_child(check)
		check.toggled.connect(func(v):
			var list=Array(job.when.split(" ",false)).filter(func(k):return k!=part)
			if v:list.append(part)
			job.when=" ".join(Files.TIMES.filter(func(k):return k in list))
			doc.when=job.when)
	ui._label(line,"None ticked is any time",ui.MUTED,13)
	line=setting(page,"fair","Weather")
	var fair=CheckBox.new()
	fair.text="Not worth starting in the rain"
	fair.button_pressed=job.fair
	fair.toggled.connect(func(v):doc.fair=v)
	line.add_child(fair)
	# --- Who.
	line=setting(page,"most","Biggest group")
	number(line,job.most,20,func(v):doc.most=int(v))
	line=setting(page,"share","Friends come along")
	number(line,job.share,100,func(v):doc.share=v).suffix="%"
	line=setting(page,"suits","Suits people who are")
	about(line,"Slide towards the sort of person who would choose it.").size_flags_horizontal=SIZE_EXPAND_FILL
	var grid=GridContainer.new()
	grid.columns=6
	page.add_child(grid)
	for key in TRAITS:
		ui._label(grid,TRAITS[key][1],ui.MUTED,13).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		var slider=HSlider.new()
		slider.min_value=-1.
		slider.max_value=1.
		slider.step=.1
		slider.value=job.suits.get(key,0.)
		slider.custom_minimum_size.x=120
		slider.tooltip_text=TRAITS[key][0]
		grid.add_child(slider)
		ui._label(grid,TRAITS[key][2],ui.MUTED,13)
		slider.value_changed.connect(func(v):
			if absf(v)<.05:job.suits.erase(key)
			else:job.suits[key]=snappedf(v,.1)
			doc.suits=job.suits)
	# --- Where, when nothing is painted.
	line=setting(page,"place","A place for it has")
	field(line,", ".join(job.place),func(v):doc.place=Array(v.replace(" ","").split(",",false)))
	pick(line,"Add…",func(id):
		doc.place=job.place+[id]
		show_page(0))
	line=setting(page,"at_least","At least this many")
	number(line,job.at_least,50,func(v):doc.at_least=int(v))
	about(line,"With nothing painted, it happens wherever this many are close together. An area in the map editor takes over from this.").size_flags_horizontal=SIZE_EXPAND_FILL
	field(setting(page,"styles","Animation order"),", ".join(job.styles),func(v):doc.styles=Array(v.replace(" ","").split(",",false)))

# Any activity or model.
func pick(parent,title,chosen):
	var ids=Lib.activities.keys().filter(func(id):return not Lib.activities[id].get("pastime",false))
	ids.sort_custom(func(a,b):return Lib.activities[a].name.naturalnocasecmp_to(Lib.activities[b].name)<0)
	var models=Lib.objects.keys().filter(func(id):return items.has(id))
	models.sort_custom(func(a,b):return items[a].title.naturalnocasecmp_to(items[b].title)<0)
	var box=options(parent,[title]+ids.map(func(id):return Lib.activities[id].name+"  ·  activity")+models.map(func(id):return items[id].title),0,func(i):if i:chosen.call((ids+models)[i-1]))
	box.fit_to_longest_item=false
	box.custom_minimum_size.x=150
	return box

func label_of(id):
	return Lib.activities[id].name if Lib.activities.has(id) else items.get(id,{}).get("title",id)

func responsibilities(page,job):
	var bar=ui._row(page)
	ui._label(bar,"Add something to do",ui.TEAL)
	var choices=chains.keys().filter(func(id):return not job.tasks.has(id) and chains[id].need==job.need)
	choices.sort_custom(func(a,b):return chains[a].name.naturalnocasecmp_to(chains[b].name)<0)
	var target=options(bar,choices.map(func(id):return chains[id].name),0 if choices else -1,func(_i):pass)
	target.size_flags_horizontal=SIZE_EXPAND_FILL
	target.fit_to_longest_item=false
	ui._button(bar,"Add",func():
		if target.selected<0:return
		doc.tasks[choices[target.selected]]={"enabled":true,"lane":"Main","weight":60}
		show_page(1))
	ui._button(bar,"New chain",open_chain.bind(""))
	for part in Files.PARTS:
		page.add_child(HSeparator.new())
		var row=ui._row(page)
		ui._label(row,part.to_upper(),ui.TEAL,17)
		ui._label(row,PART[part],ui.MUTED,13).size_flags_horizontal=SIZE_EXPAND_FILL
		ui._button(row,"Test roll",roll.bind(part))
		for id in job.tasks:
			var spec=job.tasks[id]
			if Array(spec.get("lane","Main").split(" ")).find(part)!=0:continue
			task_row(page,job,id,spec)
	# --- Things they use without needing a chain for it.
	page.add_child(HSeparator.new())
	var row=ui._row(page)
	ui._label(row,"AND THEY USE",ui.TEAL,17)
	ui._label(row,"Whatever there is of these in the area, in the usual way",ui.MUTED,13).size_flags_horizontal=SIZE_EXPAND_FILL
	pick(row,"Add…",func(id):
		doc.things[id]=50
		show_page(1))
	for id in job.things:
		var line=ui._row(page)
		var name_label=ui._label(line,label_of(id),Color.WHITE if doc.things.has(id) else Color("b5ddff"),14)
		name_label.size_flags_horizontal=SIZE_EXPAND_FILL
		weigh(line,job.things[id],func(v):doc.things[id]=v)
		ui._button(line,"Remove",func():
			# Something a parent has can only be turned down.
			if doc.get("parent",""):doc.things[id]=0
			else:doc.things.erase(id)
			show_page(1))

func weigh(line,value,changed):
	var slider=HSlider.new()
	slider.custom_minimum_size.x=95
	slider.value=value
	line.add_child(slider)
	var label=ui._label(line,str(int(value)),ui.TEAL)
	label.custom_minimum_size.x=32
	slider.value_changed.connect(func(v):
		label.text=str(int(v))
		changed.call(v))

func task_row(page,job,id,spec):
	var line=ui._row(page)
	var check=CheckBox.new()
	check.text=chains.get(id,{}).get("name","Missing · "+id)
	check.tooltip_text=id+(" · Its own" if doc.tasks.has(id) else " · From its parent")
	if not doc.tasks.has(id):check.modulate=Color("b5ddff")
	check.size_flags_horizontal=SIZE_EXPAND_FILL
	check.clip_text=true
	check.custom_minimum_size.x=155
	check.button_pressed=spec.get("enabled",true)
	check.toggled.connect(func(v):set_task(id,spec,"enabled",v))
	line.add_child(check)
	weigh(line,spec.get("weight",100),func(v):set_task(id,spec,"weight",v))
	for part in Files.PARTS:
		var on=Button.new()
		on.toggle_mode=true
		on.text=part[0]
		on.tooltip_text=part+" · "+PART[part]
		on.custom_minimum_size.x=30
		on.button_pressed=part in spec.get("lane","Main").split(" ")
		line.add_child(on)
		on.toggled.connect(func(v):
			var list=Array(spec.get("lane","Main").split(" ",false)).filter(func(k):return k!=part)
			if v:list.append(part)
			if not list:list=[part]
			set_task(id,spec,"lane"," ".join(Files.PARTS.filter(func(k):return k in list)))
			show_page.call_deferred(1))
	ui._button(line,"Graph",open_chain.bind(id)).disabled=not chains.has(id)
	var parent=Files.whole(book,book[doc.parent]) if book.has(doc.get("parent","")) else {}
	ui._button(line,"Reset" if parent and parent.tasks.has(id) else "Remove",func():
		doc.tasks.erase(id)
		show_page(1))

func roll(category):
	var table=Files.possible(effective(),category,chains)
	var id=""
	var left=randf()*table.values().reduce(func(a,b):return a+b,0.) if table else 0.
	for key in table:
		left-=table[key]
		if left<=0. and not id:id=key
	status.text=category+"  ·  "+chains.get(id,{}).get("name","Nothing to do")
	if not id:return
	var flow=Chain.new()
	flow.start(chains,chains[id])
	var route=[]
	while flow.at:
		var n=flow.step(d.get("personality",{}),0,{},{})
		if n:
			route.append(n.title)
			flow.advance(true)
	status.text+="    /    "+"   →   ".join(route)
	status.tooltip_text=status.text

func open_chain(id):
	super.open_chain(id)
	if not id:ui.pathways.doc.need="pastime"
