extends VBoxContainer
const Cat=preload("res://catalog.gd")
const Lib=preload("res://brochure/activity_library.gd")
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
var layout:=Button.new()
var tiled:=false
var size_index:=0
var wall_only:=false
var mounts:=OptionButton.new()
var grid:=HFlowContainer.new()
var grid_scroll:=ScrollContainer.new()
var rebuilding:=false
# Grouped by what an object is, or by the need it helps to meet.
var grouping:=Button.new()
var by_need:=false
var filters:=[]

func _ready():
	search.placeholder_text="Search, #include, -exclude"
	search.tooltip_text="Match names and variants. Use #indoor or -outdoor to filter tags."
	add_child(search)
	var bar:=HBoxContainer.new()
	add_child(bar)
	category.fit_to_longest_item=false
	category.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bar.add_child(grouping)
	bar.add_child(category)
	bar.add_child(layout)
	layout.text="☰ S"
	layout.tooltip_text="Click to cycle grid sizes. Right-click for the small list."
	layout.pressed.connect(func():set_view((size_index+1)%3 if tiled else 0))
	layout.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
			layout.accept_event()
			set_view(-1))
	grouping.tooltip_text="Switch between grouping by type and by what guests want"
	grouping.pressed.connect(func():
		by_need=not by_need
		list_categories()
		populate())
	add_child(mounts)
	for title in ["All placements","Freestanding","Wall-mounted"]:mounts.add_item(title)
	mounts.item_selected.connect(func(_i):populate())
	add_child(grid_scroll)
	grid_scroll.custom_minimum_size.y=190
	grid_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid_scroll.add_child(grid)
	Lib.read(ProjectSettings.globalize_path("res://").path_join("..").simplify_path())
	list_categories()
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

# After changing project.
func reread():
	Lib.read(ProjectSettings.globalize_path("res://").path_join("..").simplify_path(),true)
	list_categories()
	populate()

func list_categories():
	grouping.text="By need" if by_need else "By type"
	category.clear()
	filters=["",""]
	if by_need:
		category.add_item("All needs")
		category.add_item("Recent")
		for need in Lib.ORDER+["basics","work"]:
			category.add_item(Lib.tree.needs.get(need,Lib.tree.get(need,{})).title)
			filters.append(need)
			for id in Lib.activities:
				if Lib.activities[id].need!=need:continue
				category.add_item("    "+Lib.activities[id].name)
				filters.append(need+"/"+id)
		category.add_item("Not sorted yet")
		filters.append("none")
		return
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
	for name in categories:
		category.add_item(name)
		filters.append(name)

# [heading, key, object ids]. Grouping by type keeps one plain list.
func sections()->Array:
	var ids:=Cat.options("object")+Cat.options("edge")+Cat.options("wall")
	var want:String=filters[category.selected]
	if not by_need or category.selected==1:
		if want:ids=ids.filter(func(id):return Cat.entries[id].category==want or Cat.entries[id].category.begins_with(want+"/"))
		return [["","",ids]]
	var result:=[]
	for need in Lib.ORDER+["basics","work"]:
		for id in Lib.activities:
			var a:Dictionary=Lib.activities[id]
			if a.need!=need or want not in ["",need,need+"/"+id]:continue
			var members:=ids.filter(func(k):return Lib.objects.get(k,{}).has(id))
			var order:=["active","ancillary","passive"]
			members.sort_custom(func(x,y):
				var i:=order.find(Lib.objects[x][id].part)
				var j:=order.find(Lib.objects[y][id].part)
				return i<j if i!=j else Cat.entries[x].title<Cat.entries[y].title)
			var heading:String=a.name if want else Lib.tree.needs.get(need,Lib.tree.get(need,{})).title+"  ›  "+a.name
			result.append([heading,id,members,"Still needs "+a.waiting if a.has("waiting") else a.get("sell","")])
	if want in ["","none"]:result.append(["Not sorted yet","none",ids.filter(func(k):return not Lib.objects.has(k)),"Label these in activities/objects.json"])
	return result

func set_view(index:int):
	tiled=index>=0
	size_index=maxi(0,index)
	layout.text=["▦ S","▦ M","▦ L"][size_index] if tiled else "☰ S"
	populate()

func decorate(item:TreeItem,id:String,v:String):
	var key:=id+"|"+v
	if not Cat.entries[id].get("icons",{}).has(v):
		var actual:="staff_media_desk" if id=="staff_desk" and v=="Staff media desk" else id
		var path:="res://object_icons/"+actual+".png"
		if ResourceLoader.exists(path):
			item.set_icon(0,load(path))
			item.set_icon_max_width(0,32)
		return
	if not icons.has(key):
		var image:=Image.new()
		if image.load_png_from_buffer(Marshalls.base64_to_raw(Cat.entries[id].icons[v]))!=OK:return
		icons[key]=ImageTexture.create_from_image(image)
	item.set_icon(0,icons[key])
	item.set_icon_max_width(0,32)

func populate():
	rebuilding=true
	tree.clear()
	var root:=tree.create_item()
	for section in sections():
		var parent:=root
		if section[0]:
			parent=tree.create_item(root)
			parent.set_text(0,section[0])
			parent.set_metadata(0,["#"+section[1]])
			parent.set_selectable(0,false)
			parent.set_tooltip_text(0,section[3])
			parent.set_custom_color(0,Color("ffd23a"))
		fill(parent,section[2],section[1])
		if section[0]:
			if parent.get_child_count()==0:parent.free()
			else:parent.collapsed=search.text.is_empty() and not expanded.get("#"+section[1],category.selected>1)
	grid_scroll.visible=tiled
	tree.visible=not tiled
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	if tiled:show_tiles(root)
	rebuilding=false

func show_tiles(parent:TreeItem):
	for row in parent.get_children():
		if str(row.get_metadata(0)[0]).begins_with("#"):
			var heading:=Label.new()
			heading.text=row.get_text(0)
			heading.modulate=Color("ffd23a")
			heading.clip_text=true
			heading.tooltip_text=row.get_tooltip_text(0)
			heading.mouse_filter=Control.MOUSE_FILTER_PASS
			heading.custom_minimum_size.x=maxf(210.,size.x-24.)
			grid.add_child(heading)
			show_tiles(row)
		elif row.get_child_count()==0:grid_item(row)
		else:
			for child in row.get_children():grid_item(child)

const PARTS={"active":"","ancillary":"  ·  helps","passive":"  ·  sets the scene"}
func fill(root:TreeItem,ids:Array,activity:=""):
	for id in ids:
		var s:Dictionary=Cat.entries[id]
		if id=="staff_media_desk":continue
		if (wall_only or mounts.selected==2) and s.placement!="wall":continue
		if not wall_only and mounts.selected==1 and s.placement=="wall":continue
		if category.selected==1 and not recent.any(func(pair):return pair[0]==id):continue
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
		group.set_text(0,s.title+(PARTS[Lib.objects[id][activity].part] if Lib.objects.get(id,{}).has(activity) else ""))
		group.set_metadata(0,[id,variants[0]])
		if variants.size()>1:
			for v in matches:
				var child:=tree.create_item(group)
				decorate(child,id,v)
				child.set_text(0,v)
				child.set_metadata(0,[id,v])
			group.collapsed=search.text.is_empty() and not expanded.get(id,false)

func grid_item(row:TreeItem):
	var icon:=Button.new()
	grid.add_child(icon)
	var pixels:int=[38,57,80][size_index]
	icon.custom_minimum_size=Vector2(pixels,pixels)
	icon.expand_icon=true
	icon.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	icon.icon=row.get_icon(0)
	var pair:Array=row.get_metadata(0)
	icon.tooltip_text=row.get_text(0)
	if row.get_parent()!=tree.get_root() and not str(row.get_parent().get_metadata(0)[0]).begins_with("#"):
		icon.tooltip_text=row.get_parent().get_text(0)+" · "+row.get_text(0)
	icon.pressed.connect(func():choose(pair))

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
