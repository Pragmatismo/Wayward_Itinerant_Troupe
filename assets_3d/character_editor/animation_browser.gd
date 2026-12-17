extends Window
const Graph=preload("res://interactions.gd")
const Props=preload("res://prop_library.gd")
var ui
var section: String
var styles:=LineEdit.new()
var filter:=OptionButton.new()
var search:=LineEdit.new()
var list:=ItemList.new()
var name_box:=LineEdit.new()
var info:=Label.new()
var entries:=[]
var icons:={}
var tabs:=TabBar.new()
var open_button:=Button.new()
var copy_button:=Button.new()

func build(studio):
	ui=studio
	title="Animation library"
	exclusive=true
	transient=true
	size=Vector2i(760,610)
	close_requested.connect(hide)
	var col:=VBoxContainer.new()
	add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for category in ["Basic","Prop","Object"]:
		tabs.add_tab(category)
	col.add_child(tabs)
	tabs.tab_changed.connect(func(i):section=["basic","prop","object"][i];refresh())
	var row=ui._row(col)
	ui._label(row,"Styles in priority order")
	styles.text="default"
	styles.placeholder_text="drunk, greaser, default"
	styles.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(styles)
	styles.text_changed.connect(func(_v):refresh())
	var folders:=MenuButton.new()
	folders.text="Choose style"
	folders.about_to_popup.connect(func():
		var popup=folders.get_popup()
		popup.clear()
		for folder in DirAccess.get_directories_at(Graph.root):
			if Graph.valid_id(folder):
				popup.add_item(folder))
	folders.get_popup().index_pressed.connect(func(i):
		styles.text=folders.get_popup().get_item_text(i)
		refresh())
	row.add_child(folders)
	row=ui._row(col)
	row.add_child(search)
	search.placeholder_text="Search by name, ID, category or tag"
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	search.text_changed.connect(func(_v):refresh())
	for label in ["All","Custom","Inherited","Missing"]:
		filter.add_item(label)
	filter.item_selected.connect(func(_v):refresh())
	row.add_child(filter)
	list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	list.fixed_icon_size=Vector2i(38,38)
	col.add_child(list)
	list.item_selected.connect(select)
	list.item_activated.connect(func(i):select(i);choose(false))
	row=ui._row(col)
	row.add_child(name_box)
	name_box.placeholder_text="Animation ID"
	name_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name_box.text_changed.connect(func(_v):update_buttons())
	ui._button(row,"Open",choose.bind(false),open_button)
	ui._button(row,"Customise",choose.bind(true),copy_button)
	ui._button(row,"Close",hide)
	col.add_child(info)
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func browse(index):
	Graph.scan()
	filter.select(0)
	search.clear()
	section=["basic","prop","object"][index]
	tabs.current_tab=index
	refresh()
	popup_centered_clamped()

func order() -> Array:
	var result:=[]
	for word in styles.text.split(","):
		var id=word.strip_edges()
		if not Graph.valid_id(id):
			return []
		if not result.has(id):
			result.append(id)
	return result

func refresh():
	list.clear()
	entries.clear()
	name_box.clear()
	name_box.editable=section=="basic"
	var chain:=order()
	if chain.is_empty():
		update_buttons()
		return
	var items:Dictionary={}
	if section=="basic":
		for style in chain+["default"]:
			var dir=Graph.root.path_join(style+"/basic")
			if DirAccess.dir_exists_absolute(dir):
				for file in DirAccess.get_files_at(dir):
					if file.ends_with(".caj"):
						items[file.get_basename()]={"title":file.get_basename().capitalize()}
	else:
		items=Graph.objects if section=="object" else Props.assets
	var labels:=[]
	for id in items:
		var kit=items[id]
		if not search.text.is_empty() and not search.text.to_lower() in (id+" "+kit.title+" "+kit.get("category","")+" "+str(kit.get("tags",[]))).to_lower():
			continue
		var file:=Graph.resolve(chain,section,id)
		var source=file.get_base_dir().get_base_dir().get_file() if file else ""
		var kind=3 if not source else (1 if source==chain[0] else 2)
		if filter.selected in [0,kind]:
			labels.append([kit.title,id,kind,source])
	labels.sort_custom(func(a,b):return a[2]<b[2] if a[2]!=b[2] else a[0]<b[0])
	for row in labels:
		var id=row[1]
		var thumbs=items[id].get("icons",{})
		if not icons.has(id) and not thumbs.is_empty():
			var img:=Image.new()
			if img.load_png_from_buffer(Marshalls.base64_to_raw(thumbs.values()[0]))==OK:
				icons[id]=ImageTexture.create_from_image(img)
		var i=list.add_item(row[0]+"   ·   "+(row[3] if row[3] else "No animation"),icons.get(id))
		list.set_item_tooltip(i,id)
		list.set_item_custom_fg_color(i,[Color.WHITE,Color("79e3c6"),Color("acbbcd"),Color("899aa6")][row[2]])
		entries.append(id)
	if entries.size():
		list.select(0)
		select(0)
	else:
		update_buttons()

func select(i):
	name_box.text=entries[i]
	update_buttons()

func update_buttons():
	var chain:=order()
	var id=name_box.text
	var valid=not chain.is_empty() and Graph.valid_id(id)
	var path:=Graph.resolve(chain,section,id)
	open_button.disabled=not valid
	open_button.text="Open" if path else "Create"
	copy_button.disabled=not valid or not path or path.get_base_dir().get_base_dir().get_file()==chain[0]
	info.text="First style is the destination. Use Customise to copy an inherited file. Default is always the last fallback." if valid else "Enter lowercase IDs using letters, numbers and underscores."

func choose(copy:bool):
	var chain:=order()
	var id=name_box.text
	if chain.is_empty() or not Graph.valid_id(id):
		return
	var src=Graph.resolve(chain,section,id)
	var dst=Graph.root.path_join(chain[0]+"/"+section+"/"+id+".caj")
	if copy and FileAccess.file_exists(dst):
		return
	var data
	if src:
		data=JSON.parse_string(FileAccess.get_file_as_string(src))
	elif section=="object":
		data=Graph.fresh(id)
	else:
		data=Graph.Motion.empty()
		data.name=id.capitalize()
		if section=="prop":
			for choice in Props.choices:
				if choice[1]==id:
					data.props=[Graph.Motion.Attachments.create(choice)]
					break
	var problem=Graph.validate(data,false) if section=="object" else Graph.Motion.validate(data)
	if problem or (section=="object" and data.asset!=id):
		info.text=problem if problem else "Wrong object ID"
		return
	hide()
	ui._guard(func():
		var path=dst if copy or not src else src
		if path!=src:
			if FileAccess.file_exists(path) or not ui.write_data(path,(Graph.encode(data)+"\n" if section=="object" else Graph.Motion.encode(data))):
				ui._message("Cannot create "+path)
				return
		ui.leave_object()
		if section=="object":
			ui.interactions.open(data,path)
		else:
			ui._replace(data)
			ui.motion_path=path
			ui._message(path.trim_prefix(Graph.root+"/")))
