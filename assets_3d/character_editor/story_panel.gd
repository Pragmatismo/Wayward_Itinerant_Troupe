extends RefCounted
## Everything about a unique person that is not how they look: which state is being edited,
## the facts, the story, private notes, who they know and what they say. It all goes in
## their one file. Anything left empty is made up by the game, the same way each time.
const Layers=preload("res://layers.gd")
const SAYS={"":"Made up","she":"She","he":"He","they":"They"}
const STATUS={"":"Made up","single":"Single","seeing":"Seeing somebody","married":"Married","married_away":"Married, came alone","divorced":"Divorced","widowed":"Widowed"}
const WORDS=["friend","best friend","sister","brother","mum","dad","daughter","son","cousin","wife","husband","girlfriend","boyfriend","partner","ex","colleague","boss","neighbour","rival"]
const EXAMPLE="# hello\nA: You must be new. I'm never wrong about shoes.\n+B: Is it that obvious?\n-B: I've been here nine years.\n\n"
var w              # designer.gd
var bar
var picker=OptionButton.new()
var what=LineEdit.new()
var starts=CheckButton.new()
var remove:Button
var namer=ConfirmationDialog.new()
var field=LineEdit.new()
var facts={}
var story=TextEdit.new()
var notes=TextEdit.new()
var lines=TextEdit.new()
var report=Label.new()
var kinds=OptionButton.new()
var circle=VBoxContainer.new()
var pages=[]
var quiet=false
var Book

func ids(kind:String)->Array:
	var out=[]
	for raw in Layers.text(w.ui.library+"/people/voices/dating.txt").split("\n"):
		if raw.begins_with("# "+kind+"/"):out.append(raw.get_slice("/",1).strip_edges())
	out.sort()
	return out

func bar_for(owner,parent):
	w=owner
	bar=VBoxContainer.new()
	parent.add_child(bar)
	var row=w.row(bar)
	w.label(row,"STATE")
	row.add_child(picker)
	picker.fit_to_longest_item=false
	picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	picker.tooltip_text="Another version of the same person. Only what is different is kept, so everything else follows their usual self."
	picker.item_selected.connect(func(i):w.switch_state(picker.get_item_metadata(i)))
	w.button(row,"+ New state",func():
		field.text=""
		namer.popup_centered())
	remove=w.button(row,"Delete state",func():w.drop_state())
	row.add_child(starts)
	starts.text="Starts like this"
	starts.toggled.connect(func(on):
		if quiet:return
		if on:w.base.state=w.state
		else:w.base.erase("state")
		w.dirty=true)
	bar.add_child(what)
	what.placeholder_text="What happened, and when (a note for you)"
	what.text_changed.connect(func(t):
		w.what=t
		w.dirty=true)
	w.add_child(namer)
	namer.title="New state"
	namer.ok_button_text="Add"
	field.placeholder_text="Pink hair"
	field.max_length=40
	field.custom_minimum_size.x=300
	namer.add_child(field)
	namer.register_text_enter(field)
	namer.confirmed.connect(func():w.add_state(field.text.strip_edges()))

func build():
	facts_page()
	var page=add_page("Story")
	w.label(page,"THEIR STORY  ·  Guests' filofaxes show this in place of one the game makes up")
	text(page,story,"story",300)
	w.label(page,"NOTES  ·  Only for you. Never shown in the game")
	text(page,notes,"notes",260)
	page=add_page("Relationships")
	w.label(page,"PEOPLE THEY KNOW")
	w.ui._label(page,"It only needs saying once. If the other person's file says something different, each has their own view.",w.ui.MUTED,13).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	page.add_child(circle)
	w.button(page,"+ Somebody",func():
		var mine=links()
		for id in others():
			if mine.has(id):continue
			mine[id]={"says":"friend","bond":70}
			w.dirty=true
			relate()
			return
		w.status.text="There is nobody else to add yet.")
	page=add_page("Dialogue")
	w.label(page,"THINGS ONLY THEY SAY")
	var help=w.ui._label(page,"A is always them and B is whoever they are talking to. + if B agrees, - if not. A blank line starts another. Anything under “# anything” can turn up at any time. The full guide is at the top of people/voices/talk.txt.",w.ui.MUTED,13)
	help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var row=w.row(page)
	row.add_child(kinds)
	kinds.fit_to_longest_item=false
	kinds.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	kinds.add_item("anything")
	for file in ["talk","love"]:
		for raw in Layers.text(w.ui.library+"/people/voices/"+file+".txt").split("\n"):
			if raw.begins_with("# ") and not raw.begins_with("# write") and raw!="# so" and raw!="# names" and not raw.begins_with("# answer"):kinds.add_item(raw.substr(2).strip_edges())
	w.button(row,"Add a heading",func():
		var head="# "+kinds.get_item_text(kinds.selected)
		lines.text=lines.text.strip_edges(false,true)+("\n\n" if lines.text.strip_edges() else "")+head+"\nA: \n+B: \n-B: \n"
		lines.text_changed.emit()
		lines.grab_focus())
	text(page,lines,"lines",430)
	lines.placeholder_text=EXAMPLE
	page.add_child(report)
	report.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	lines.text_changed.connect(check)

func add_page(title):
	var page=w.page(title)
	pages.append(w.tabs.get_tab_count()-1)
	return page

func text(parent,box:TextEdit,key:String,tall:int):
	box.custom_minimum_size.y=tall
	box.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	box.size_flags_vertical=Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	box.text_changed.connect(func():
		if quiet:return
		w.d[key]=box.text
		w.dirty=true)

# --- Facts ------------------------------------------------------------------

func facts_page():
	var page=add_page("About")
	w.ui._label(page,"Leave anything as it is and the game decides.",w.ui.MUTED,13)
	var age=SpinBox.new()
	age.max_value=95
	age.min_value=20
	age.tooltip_text="20 means the game goes by how old they look"
	line(page,"Age",age)
	facts.age=age
	age.suffix="· made up"
	age.value_changed.connect(func(v):
		age.suffix="" if v>20 else "· made up"
		put("age",int(v) if v>20 else null))
	choice(page,"says","Called",SAYS.keys(),SAYS.values())
	var home=LineEdit.new()
	home.placeholder_text="Made up"
	line(page,"Comes from",home)
	facts.home=home
	home.text_changed.connect(func(t):put("home",t.strip_edges()))
	var jobs=JSON.parse_string(Layers.text(w.ui.library+"/people/jobs.json")).jobs
	choice(page,"job","Does for a living",[""]+jobs.keys(),["Made up"]+jobs.values().map(func(j):return j.a))
	choice(page,"status","Love life",STATUS.keys(),STATUS.values())
	w.label(page,"LIKES AND DISLIKES")
	for kind in ["love","hate"]:
		var list=ids(kind)
		for i in (3 if kind=="love" else 1):
			choice(page,kind+"s/"+str(i),"Loves" if kind=="love" else "Can't stand",[""]+list,["Made up"]+list.map(func(id):return id.capitalize()))
	w.ui._label(page,"How they behave is under Personality.",w.ui.MUTED,13)

func line(parent,caption,control):
	var r=w.row(parent)
	w.ui._label(r,caption,Color("c9d6da"),14).custom_minimum_size.x=150
	control.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	r.add_child(control)

func choice(parent,key,caption,keys,names):
	var o=OptionButton.new()
	o.fit_to_longest_item=false
	for n in names:o.add_item(n)
	o.set_meta("keys",keys)
	line(parent,caption,o)
	facts[key]=o
	o.item_selected.connect(func(i):
		if "/" in key:put_list(key.get_slice("/",0))
		else:put(key,keys[i]))

func put(key,value):
	if quiet:return
	if not w.d.get("about") is Dictionary:w.d.about={}
	if value==null or value is String and value=="":w.d.about.erase(key)
	else:w.d.about[key]=value
	w.dirty=true

func put_list(key):
	var out=[]
	for i in 3:
		var o=facts.get(key+"/"+str(i))
		if o and o.selected>0 and o.get_meta("keys")[o.selected] not in out:out.append(o.get_meta("keys")[o.selected])
	put(key,out if out else null)

# --- Who they know ----------------------------------------------------------

func links()->Dictionary:
	if not w.d.get("links") is Dictionary:w.d.links={}
	return w.d.links

func others()->Dictionary:
	var out={}
	for i in w.ui.saved_paths.size():
		if w.ui.saved_paths[i]!=w.current_path:out[w.ui.saved_paths[i].get_file().get_basename()]=w.ui.saved_people[i].name
	return out

func relate():
	for c in circle.get_children():
		circle.remove_child(c)
		c.queue_free()
	var all=others()
	var mine=links()
	for id in mine:
		var box=VBoxContainer.new()
		circle.add_child(box)
		var r=w.row(box)
		var who=OptionButton.new()
		who.fit_to_longest_item=false
		who.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var keys=all.keys()
		if id not in keys:keys.push_front(id)
		for k in keys:who.add_item(all.get(k,k+" (missing)"))
		who.select(keys.find(id))
		r.add_child(who)
		who.item_selected.connect(func(i):
			if mine.has(keys[i]):
				relate.call_deferred()
				return
			mine[keys[i]]=mine[id]
			mine.erase(id)
			w.dirty=true
			relate.call_deferred())
		w.ui._label(r,"is their",w.ui.MUTED,14)
		var word=OptionButton.new()
		var words=WORDS.duplicate()
		if mine[id].get("says","friend") not in words:words.append(mine[id].says)
		for k in words:word.add_item(k)
		word.select(words.find(mine[id].get("says","friend")))
		r.add_child(word)
		word.item_selected.connect(func(i):
			mine[id].says=words[i]
			w.dirty=true)
		w.button(r,"Remove",func():
			mine.erase(id)
			w.dirty=true
			relate.call_deferred())
		r=w.row(box)
		w.ui._label(r,"Can't bear them",w.ui.MUTED,13)
		var bond=HSlider.new()
		bond.max_value=99
		bond.value=mine[id].get("bond",70)
		bond.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		r.add_child(bond)
		w.ui._label(r,"Devoted",w.ui.MUTED,13)
		bond.value_changed.connect(func(v):
			mine[id].bond=int(v)
			w.dirty=true)
		var why=LineEdit.new()
		why.placeholder_text="A note for you. Owes them money, for instance"
		why.text=mine[id].get("notes","")
		box.add_child(why)
		why.text_changed.connect(func(t):
			mine[id].notes=t
			w.dirty=true)
		box.add_child(HSeparator.new())

# --- What they say ----------------------------------------------------------

func check():
	if not Book:
		Book=GDScript.new()
		Book.source_code=Layers.text(w.ui.library+"/runtime/talk/phrasebook.gd")
		if Book.reload()!=OK:return
	var book=Book.new()
	book.parse(lines.text)
	var known=[]
	for i in kinds.item_count:known.append(kinds.get_item_text(i))
	var odd=book.problems.duplicate()
	for k in book.kinds:if k not in known:odd.append("“%s” is not a kind of conversation"%k)
	report.text="\n".join(odd.slice(0,4)) if odd else ("" if not lines.text.strip_edges() else count(book.kinds.values().reduce(func(n,k):return n+k.size(),0)))
	report.modulate=Color("ffb958") if odd else w.ACCENT

static func count(n:int)->String:return "%d thing%s to say"%[n,"" if n==1 else "s"]

# --- Showing somebody -------------------------------------------------------

func show(unique:bool):
	bar.visible=unique
	for i in pages:w.tabs.set_tab_hidden(i,not unique)
	if not unique:
		if w.tabs.current_tab in pages:w.tabs.current_tab=0
		return
	quiet=true
	picker.clear()
	for s in [""]+w.base.get("states",{}).keys():
		picker.add_item(s if s else "Usual self")
		picker.set_item_metadata(picker.item_count-1,s)
		if s==w.state:picker.select(picker.item_count-1)
	remove.visible=w.state!=""
	what.visible=w.state!=""
	what.text=w.what
	starts.visible=w.state!=""
	starts.button_pressed=w.base.get("state","")==w.state and w.state!=""
	var about=w.d.get("about",{})
	facts.age.value=about.get("age",20)
	facts.home.text=about.get("home","")
	for key in facts:
		var o=facts[key]
		if not o is OptionButton:continue
		var value=about.get(key,"")
		if "/" in key:
			var list=about.get(key.get_slice("/",0),[])
			value=list[int(key.get_slice("/",1))] if int(key.get_slice("/",1))<list.size() else ""
		o.select(maxi(0,o.get_meta("keys").find(value)))
	for pair in [[story,"story"],[notes,"notes"],[lines,"lines"]]:
		if pair[0].text!=str(w.d.get(pair[1],"")):pair[0].text=str(w.d.get(pair[1],""))
	quiet=false
	relate()
	check()
