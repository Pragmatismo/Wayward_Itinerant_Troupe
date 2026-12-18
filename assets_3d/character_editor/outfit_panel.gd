extends VBoxContainer
var wardrobe
var book=preload("res://looks.gd").new()
var titles=OptionButton.new()
var title=LineEdit.new()
var pieces=OptionButton.new()
var switches={}
var status=Label.new()
var replace=ConfirmationDialog.new()

func caption(text):
	var label=Label.new()
	label.text=text
	label.modulate=Color("79e3c6")
	add_child(label)

func action(parent,text,callback):
	var button=Button.new()
	button.text=text
	button.pressed.connect(callback)
	parent.add_child(button)

func build(w):
	wardrobe=w
	size_flags_horizontal=SIZE_EXPAND_FILL
	add_theme_constant_override("separation",10)
	caption("Named outfits")
	var row=HBoxContainer.new()
	add_child(row)
	titles.size_flags_horizontal=SIZE_EXPAND_FILL
	titles.fit_to_longest_item=false
	row.add_child(titles)
	action(row,"Wear",func():w.guard(apply_look))
	row=HBoxContainer.new()
	add_child(row)
	title.placeholder_text="Name this combination…"
	title.max_length=48
	title.size_flags_horizontal=SIZE_EXPAND_FILL
	row.add_child(title)
	action(row,"Save current",request_save)
	add_child(replace)
	replace.confirmed.connect(save_look)
	add_child(HSeparator.new())
	caption("When can this garment be worn?")
	pieces.fit_to_longest_item=false
	add_child(pieces)
	pieces.item_selected.connect(show_flags)
	var grid=GridContainer.new()
	grid.columns=2
	add_child(grid)
	for flag in book.TAGS:
		var box=CheckBox.new()
		box.text=flag.capitalize()
		box.size_flags_horizontal=SIZE_EXPAND_FILL
		grid.add_child(box)
		switches[flag]=box
		box.toggled.connect(set_flag.bind(flag))
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(status)
	status.text="Select a garment to edit its suitability. Changes save locally for all characters."

func open():
	book.read(wardrobe.ui.library,"user://wardrobe")
	refresh_names("")
	refresh_items()

func refresh_names(selected):
	titles.clear()
	for key in book.presets:
		titles.add_item(key)
		if selected==key:titles.select(titles.item_count-1)

func refresh_items():
	var g=wardrobe.clothing.garments
	pieces.clear()
	for item in g.items.values():
		pieces.add_item(g.families[item.family].name+" · "+item.name)
		pieces.set_item_metadata(pieces.item_count-1,[item.id,item.family])
		if item.id==g.worn.get(wardrobe.clothing.selected):pieces.select(pieces.item_count-1)
	for item in wardrobe.attached.catalogue:
		for i in item.variants.size():
			pieces.add_item(item.name+" · "+item.variants[i][0])
			pieces.set_item_metadata(pieces.item_count-1,[item.id+"/"+str(i),item.id])
	if pieces.item_count:show_flags(pieces.selected)

func show_flags(i):
	var data=pieces.get_item_metadata(i)
	var tags=book.flags(data[0],data[1])
	for key in switches:switches[key].set_pressed_no_signal(key in tags)

func set_flag(_on,_key):
	var data=pieces.get_item_metadata(pieces.selected)
	book.tags[data[0]]=book.TAGS.filter(func(k):return switches[k].button_pressed)
	status.text="Saved suitability for "+pieces.text if book.write() else "Could not save suitability."

func request_save():
	var key=title.text.strip_edges()
	if not key:
		status.text="Enter an outfit name first."
	elif wardrobe.clothing.draft or wardrobe.dirty():
		status.text="Finish editing the garment or jewellery first."
	elif book.presets.has(key):
		replace.dialog_text="Replace “"+key+"” locally?"
		replace.popup_centered()
	else:save_look()

func save_look():
	var key=title.text.strip_edges()
	var recipe={"base":wardrobe.clothing.garments.worn.duplicate(),"extras":wardrobe.worn.duplicate(),"outer":{}}
	for slot in wardrobe.attached.worn:
		var item=wardrobe.attached.worn[slot]
		recipe.outer[slot]=[item.item.id,item.variant]
	book.local[key]=recipe
	if book.write():
		book.presets[key]=recipe
		refresh_names(key)
		status.text="Saved “"+key+"” locally. Reload outfits in Sunward to use it."
	else:status.text="Could not write outfits.json."

func apply_look():
	var w=wardrobe
	var outer={}
	for item in w.attached.catalogue:outer[item.id]=item
	var look=book.resolve(titles.text,w.clothing.garments.items,outer,w.catalogue)
	if not look:
		status.text="Missing garment or accessory. Outfit unchanged."
		return
	w.clothing.garments.worn=look.base
	w.attached.worn.clear()
	for slot in look.outer:
		w.attached.worn[slot]={"item":look.outer[slot][0],"variant":look.outer[slot][1]}
	w.worn=book.presets[titles.text].get("extras",{}).duplicate()
	w.draft={}
	w.change_body(w.people.selected)
	w.select_slot(w.selected)
	w.clothing.pick(w.clothing.selected)
	w.attached.pick(w.attached.selected)
	title.text=titles.text
	status.text="Wearing "+titles.text
