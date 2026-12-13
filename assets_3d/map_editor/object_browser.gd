extends VBoxContainer
const Cat=preload("res://catalog.gd")
signal picked(id:String,variant:String,state:String)
var search:=LineEdit.new()
var category:=OptionButton.new()
var tree:=Tree.new()
var brush:=Label.new()
var states:=HBoxContainer.new()
var icons:={}
var expanded:={}
var recent:=[]
var current:={}
var tiled:=false
var size_index:=0
var wall_only:=false
var mounts:=OptionButton.new()
var grid:=HFlowContainer.new()
var grid_scroll:=ScrollContainer.new()
var rebuilding:=false

func _ready():
	search.placeholder_text="Search, #include, -exclude"
	search.tooltip_text="Match names and variants. Use #indoor or -outdoor to filter tags."
	add_child(search)
	var bar:=HBoxContainer.new()
	add_child(bar)
	category.fit_to_longest_item=false
	category.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bar.add_child(category)
	var layout:=Button.new()
	layout.text="▦"
	layout.tooltip_text="Switch between grid and list"
	bar.add_child(layout)
	layout.pressed.connect(func():tiled=not tiled;layout.text="☰" if tiled else "▦";populate())
	var scale_button:=Button.new()
	scale_button.text="S"
	scale_button.tooltip_text="Cycle icon size"
	bar.add_child(scale_button)
	scale_button.pressed.connect(func():size_index=(size_index+1)%3;scale_button.text=["S","M","L"][size_index];populate())
	add_child(mounts)
	for title in ["All placements","Freestanding","Wall-mounted"]:mounts.add_item(title)
	mounts.item_selected.connect(func(_i):populate())
	add_child(grid_scroll)
	grid_scroll.custom_minimum_size.y=190
	grid_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid_scroll.add_child(grid)
	category.add_item("All categories")
	category.add_item("Recent")
	var categories:=[]
	for id in Cat.options("object")+Cat.options("edge")+Cat.options("wall"):
		var name:String=Cat.entries[id].category
		var prefix:=""
		for level in name.split("/"):
			prefix=level if prefix=="" else prefix+"/"+level
			if prefix not in categories:categories.append(prefix)
	categories.sort()
	for name in categories:category.add_item(name)
	add_child(tree)
	tree.hide_root=true
	tree.custom_minimum_size.y=190
	add_child(brush)
	brush.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(states)
	search.text_changed.connect(func(_q):populate())
	category.item_selected.connect(func(_i):populate())
	tree.item_collapsed.connect(func(item):
		if not rebuilding:expanded[item.get_metadata(0)[0]]=not item.collapsed)
	tree.item_selected.connect(func():
		var item:=tree.get_selected()
		if item:choose.call_deferred(item.get_metadata(0)))
	populate()

func decorate(item:TreeItem,id:String,v:String):
	var key:=id+"|"+v
	if not Cat.entries[id].get("icons",{}).has(v):
		var actual:="staff_media_desk" if id=="staff_desk" and v=="Staff media desk" else id
		var path:="res://object_icons/"+actual+".png"
		if ResourceLoader.exists(path):
			item.set_icon(0,load(path))
			item.set_icon_max_width(0,[32,48,72][size_index])
		return
	if not icons.has(key):
		var image:=Image.new()
		if image.load_png_from_buffer(Marshalls.base64_to_raw(Cat.entries[id].icons[v]))!=OK:return
		icons[key]=ImageTexture.create_from_image(image)
	item.set_icon(0,icons[key])
	item.set_icon_max_width(0,[32,48,72][size_index])

func populate():
	rebuilding=true
	tree.clear()
	var root:=tree.create_item()
	var ids:=Cat.options("object")+Cat.options("edge")+Cat.options("wall")
	for id in ids:
		var s:Dictionary=Cat.entries[id]
		if id=="staff_media_desk":continue
		if (wall_only or mounts.selected==2) and s.placement!="wall":continue
		if not wall_only and mounts.selected==1 and s.placement=="wall":continue
		if category.selected==1 and not recent.any(func(pair):return pair[0]==id):continue
		if category.selected>1 and s.category!=category.get_item_text(category.selected) and not s.category.begins_with(category.get_item_text(category.selected)+"/"):continue
		var tags:Array=s.get("tags",["outdoor"] if s.placement=="edge" else ["indoor"])
		var variants:Array=s.get("variants",{"Default":{}}).keys()
		if id=="staff_desk":variants=["Laminate","Staff media desk"]
		var matches:=[]
		for v in variants:
			var ok:=true
			for word in search.text.to_lower().split(" ",false):
				if word.begins_with("-"):ok=ok and word.substr(1) not in tags
				elif word.begins_with("#"):ok=ok and word.substr(1) in tags
				else:ok=ok and word in (s.title+" "+v+" "+s.category+" "+" ".join(tags)).to_lower()
			if ok:matches.append(v)
		if matches.is_empty():continue
		var group:=tree.create_item(root)
		if category.selected==1:
			group.free()
			for entry in recent:
				if entry[0]!=id or entry[1] not in matches:continue
				var row:=tree.create_item(root)
				var caption:String=s.title
				for value in entry.slice(1):
					if value!="Default":caption+=" · "+value
				row.set_text(0,caption)
				row.set_metadata(0,entry)
				decorate(row,id,entry[1])
			continue
		decorate(group,id,variants[0])
		group.set_text(0,s.title)
		group.set_metadata(0,[id,variants[0]])
		if variants.size()>1:
			for v in matches:
				var child:=tree.create_item(group)
				decorate(child,id,v)
				child.set_text(0,v)
				child.set_metadata(0,[id,v])
			group.collapsed=search.text.is_empty() and not expanded.get(id,false)
	grid_scroll.visible=tiled
	tree.visible=not tiled
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	if tiled:
		for row in root.get_children():
			grid_item(row)
			if not row.collapsed:
				for child in row.get_children():
					if child.get_metadata(0)!=row.get_metadata(0):grid_item(child)
	rebuilding=false

func grid_item(row:TreeItem):
	var cell:=VBoxContainer.new()
	grid.add_child(cell)
	var icon:=Button.new()
	cell.add_child(icon)
	var pixels:int=[38,57,80][size_index]
	icon.custom_minimum_size=Vector2(pixels,pixels)
	icon.expand_icon=true
	icon.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	icon.icon=row.get_icon(0)
	icon.tooltip_text=row.get_text(0)
	var pair:Array=row.get_metadata(0)
	icon.pressed.connect(func():choose(pair))
	if row.get_child_count():
		var expand:=Button.new()
		expand.text="▸" if row.collapsed else "▾"
		expand.tooltip_text="Show or hide variants"
		cell.add_child(expand)
		expand.pressed.connect(func():expanded[pair[0]]=row.collapsed;populate())

func restore_choice(id:String):
	# The shared browser may have switched to a floor object since the last wall pick.
	for choice in recent:
		if choice[0]==id:
			choose(choice)
			return
	choose([id,"Default"])

func choose(pair:Array,state:=""):
	var id:String=pair[0]
	var spec:Dictionary=Cat.entries[id]
	var v:String=pair[1]
	if spec.has("variants") and not spec.variants.has(v):
		v=spec.variants.keys()[0]
	if pair.size()==3:state=pair[2]
	pair=[id,v]
	current={"model":id,"variant":v,"state":state}
	for c in states.get_children():
		states.remove_child(c)
		c.queue_free()
	var options:Array=spec.variants[v].keys() if spec.has("variants") else ["Default"]
	if id=="hooks":options=["Empty","Occupied"]
	if state not in options:state=options[0]
	current.state=state
	brush.text="Placing · "+spec.title+(" · "+v if v!="Default" else "")
	if id=="wardrobe":
		var fields:=state.split(" ")
		var door:=Button.new()
		var contents:=Button.new()
		door.text=fields[0]
		contents.text=fields[1].capitalize()
		states.add_child(door)
		states.add_child(contents)
		door.pressed.connect(func():choose(pair,("Closed" if fields[0]=="Open" else "Open")+" "+fields[1]))
		contents.pressed.connect(func():choose(pair,fields[0]+(" tidy" if fields[1]=="messy" else " messy")))
	elif options.size()>1:
		var cycle:=Button.new()
		cycle.text="Starting state · "+state+"  ›"
		states.add_child(cycle)
		cycle.pressed.connect(func():choose(pair,options[(options.find(state)+1)%options.size()]))
	var choice:=[id,v,state]
	recent.erase(choice)
	recent.push_front(choice)
	if recent.size()>30:recent.pop_back()
	var actual:="staff_media_desk" if id=="staff_desk" and v=="Staff media desk" else id
	current.model=actual
	picked.emit(actual,v,state)

func _unhandled_key_input(event):
	if not is_visible_in_tree() or search.has_focus() or get_viewport().gui_get_focus_owner() is LineEdit:return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_BRACKETRIGHT and states.get_child_count()>0:
		states.get_child(0).pressed.emit()
		get_viewport().set_input_as_handled()
