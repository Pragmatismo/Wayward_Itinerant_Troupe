extends VBoxContainer
const MODES=["Fixed colour","Any","Pastel","Metallic","Earth tone"]
const TAGS=["swimming","sleeping","wet-weather","relaxing","formal"]
const METALS=["c0c7d0","cb9841","bd714e","776b64","edd291"]
const EARTH=["845a41","b38b62","687046","a15639","554637","ceb897"]
var w
var page
var data={}
var original={}
var target={}
var source:Image
var preview_image:Image
var palette_key=[]
var buttons={}
var dirty=false
var controls={}
var name_box:LineEdit

func setup(owner_ui,i,parent):
	w=owner_ui
	page=i
	parent.add_child(self)
	hide()

func select_piece(item):
	target=item
	dirty=false
	source=null
	preview_image=null
	palette_key=[]
	data={}
	visible=not item.is_empty()
	if not visible:return
	var book=w.outfits.book
	match page:
		0:data=item.duplicate(true)
		1:
			data=item.duplicate(true)
			var v=data.get("design",["","ffffff","222222"])
			data.merge({"metal":v[1],"accent":v[2],"length":1.})
		2:
			var v=item.item.variants[item.variant]
			data=item.item.get("settings",{}).get(str(item.variant),{}).duplicate(true)
			data.merge({"name":v[0],"metal":v[1],"accent":v[2],"style":0.,"length":1.,"roughness":.54 if item.item.id=="wellies" else .87,"metallic":0.})
	var id=item.item.id+"/"+str(item.variant) if page==2 else item.id
	var family=item.item.id if page==2 else item.get("family",id)
	data.merge({"tags":book.flags(id,family).filter(func(tag):return tag in TAGS),"ranges":{},"modes":{},"linked":{"metal":true,"accent":true}})
	original=data.duplicate(true)
	build()

func build():
	for child in get_children():
		remove_child(child)
		child.queue_free()
	buttons.clear()
	controls.clear()
	var row=w.ui._row(self)
	name_box=LineEdit.new()
	name_box.text=data.name
	name_box.max_length=40
	name_box.size_flags_horizontal=SIZE_EXPAND_FILL
	name_box.text_changed.connect(func(v):data.name=v;dirty=true)
	row.add_child(name_box)
	w.ui._button(row,"Reroll",roll)
	if page!=0:w.ui._button(row,"Edit Design",func():w.clothing.start(true) if page==1 else w.clothing.start_outer())
	row=w.ui._row(self)
	for k in ["metal","accent"]:
		var menu=MenuButton.new()
		menu.size_flags_horizontal=SIZE_EXPAND_FILL
		row.add_child(menu)
		buttons[k]=menu
		var popup=menu.get_popup()
		for i in MODES.size():popup.add_icon_item(swatch(i,Color(data[k])),MODES[i])
		var picker=ColorPickerButton.new()
		row.add_child(picker)
		picker.hide()
		picker.edit_alpha=false
		picker.color=Color(data[k])
		picker.color_changed.connect(func(c):
			data[k]=c.to_html(false)
			update_colour(k)
			apply())
		popup.index_pressed.connect(func(i):
			data.modes[k]=i
			if i==0:
				picker.color=Color(data[k])
				picker.get_popup().popup_centered()
			else:data[k]=shade(i).to_html(false)
			update_colour(k)
			apply())
		update_colour(k)
	if page==0:
		for k in ["size","polish","condition","colour"]:
			var spec=w.J.CONTROLS[k]
			control(k,spec[0],spec[1],spec[2])
	elif page==2:
		control("length","Height" if target.item.slot=="head" else "Length",.8,1.25)
		control("roughness","Roughness",0.,1.)
		control("metallic","Metallic",0.,1.)
	else:
		if data.family in ["socks","shorts","tee","yoga"]:control("length","Length",.65,1.1)
		control("condition","Condition",0.,1.)
		control("colour","Colourfulness",0.,1.)
	var grid=GridContainer.new()
	grid.columns=3
	add_child(grid)
	for tag in TAGS:
		var box=CheckBox.new()
		box.text="Rain" if tag=="wet-weather" else tag.capitalize()
		box.button_pressed=tag in data.tags
		grid.add_child(box)
		box.toggled.connect(func(on):
			if on:data.tags.append(tag)
			else:data.tags.erase(tag)
			dirty=true)
	control("style","Feminine",-1.,1.)
	row=w.ui._row(self)
	w.ui._button(row,"Discard",restore)
	w.ui._button(row,"Overwrite",save.bind(false))
	w.ui._button(row,"Save as new variant",save.bind(true))

func shade(mode,t= -1.):
	var h=randf() if t<0 else t
	if mode>=3:
		var palette=METALS if mode==3 else EARTH
		return Color(palette[int(h*palette.size())%palette.size()])
	return Color.from_hsv(h,.29 if mode==2 else .79,.99 if mode==2 else .91)

func swatch(mode,c):
	var img=Image.create(36,18,false,Image.FORMAT_RGBA8)
	for i in 36:img.fill_rect(Rect2i(i,0,1,18),c if not mode else shade(mode,i/36.))
	return ImageTexture.create_from_image(img)

func update_colour(k):
	var mode=int(data.modes.get(k,0))
	buttons[k].get_popup().set_item_icon(0,swatch(0,Color(data[k])))
	buttons[k].text=("Main" if k=="metal" else "Accent")+" · "+("Fixed" if not mode else MODES[mode])
	buttons[k].icon=swatch(0,Color(data[k]))

func control(k,label,low,high):
	var row=w.ui._row(self)
	w.ui._label(row,label,Color("d6e7ed"),14).custom_minimum_size.x=94
	var limits=data.ranges.get(k,[data[k],data[k]])
	var boxes=[]
	for j in 2:
		var spin=SpinBox.new()
		spin.tooltip_text="Minimum or locked value" if not j else "Maximum"
		spin.min_value=low
		spin.max_value=high
		spin.step=.01
		spin.value=limits[j]
		spin.custom_minimum_size.x=82
		boxes.append(spin)
	controls[k]=boxes
	var slider=HSlider.new()
	slider.min_value=low
	slider.max_value=high
	slider.step=.01
	slider.value=data[k]
	slider.size_flags_horizontal=SIZE_EXPAND_FILL
	row.add_child(slider)
	row.add_child(boxes[0])
	slider.value_changed.connect(func(v):boxes[0].value=v)
	var ranged=data.ranges.has(k)
	if k=="style":w.ui._label(row,"Masculine",Color("d6e7ed"),14)
	else:
		var mode=OptionButton.new()
		mode.add_item("Locked")
		mode.add_item("Range")
		mode.select(int(ranged))
		row.add_child(boxes[1])
		row.add_child(mode)
		boxes[1].visible=ranged
		slider.visible=not ranged
		mode.item_selected.connect(func(i):
			boxes[1].visible=i==1
			slider.visible=i==0
			if i:data.ranges[k]=[boxes[0].value,maxf(boxes[1].value,boxes[0].value)]
			else:data.ranges.erase(k)
			slider.set_value_no_signal(boxes[0].value)
			boxes[1].set_value_no_signal(maxf(boxes[1].value,boxes[0].value))
			data[k]=boxes[0].value
			apply())
	if k=="style":boxes.pop_back().free()
	for j in boxes.size():
		boxes[j].value_changed.connect(func(v):
			if data.ranges.has(k):
				if boxes[1].value<boxes[0].value:boxes[1-j].set_value_no_signal(v)
				data.ranges[k]=[boxes[0].value,boxes[1].value]
			slider.set_value_no_signal(boxes[0].value)
			data[k]=v
			apply())

func roll():
	for k in data.ranges:
		var pair=data.ranges[k]
		data[k]=snappedf(randf_range(pair[0],pair[1]),.01)
	for k in data.modes:
		if data.modes[k]:data[k]=shade(int(data.modes[k])).to_html(false)
		update_colour(k)
	apply()

func art():
	if not source:
		if page==1:source=w.clothing.garments.art(target)
		else:source=w.attached.pieces[w.attached.selected].get_meta("pattern")
	var key_pair=[data.metal,data.accent]
	if preview_image and key_pair==palette_key:return preview_image.duplicate()
	palette_key=key_pair
	var img=source.duplicate()
	var colours={}
	for k in ["metal","accent"]:
		if data.linked[k] and data[k]!=original[k]:colours[Color(original[k]).to_rgba32()]=Color(data[k]).to_rgba32()
	if colours:
		var bytes=img.get_data()
		for i in range(0,bytes.size(),4):
			if bytes[i+3]==0:continue
			var key=bytes[i]<<24|bytes[i+1]<<16|bytes[i+2]<<8|255
			if colours.has(key):
				var c=colours[key]
				bytes[i]=(c>>24)&255
				bytes[i+1]=(c>>16)&255
				bytes[i+2]=(c>>8)&255
		img.set_data(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8,bytes)
	return img

func apply():
	dirty=true
	match page:
		0:
			w.draft=data.duplicate(true)
			w.redraw_piece()
		1:
			preview_image=art()
			w.clothing.garments.layer(data,ImageTexture.create_from_image(preview_image))
		2:
			preview_image=art()
			w.attached.preview_settings(data,preview_image)

func restore():
	dirty=false
	if page==0:w.load_settings(target)
	elif page==1:
		w.clothing.preview()
		select_piece(target)
	else:
		w.attached.rebuild(w.attached.selected)
		select_piece(target)

func save(copy):
	var value=data.duplicate(true)
	value.name=value.name.strip_edges()
	if not value.name:return false
	if copy and value.name==original.name:value.name+=" copy"
	var ok=false
	if page==0:ok=w.store_jewel(value,copy)
	elif page==1:
		var g=w.clothing.garments
		var saved=g.save(value,art(),not copy)
		if saved:
			g.equip(saved)
			dirty=false
			w.clothing.pick(saved.slot)
			w.clothing.preview()
			ok=true
	else:ok=w.attached.store(value,art(),copy)
	if ok:dirty=false
	return ok

var order:OptionButton
var active_order=0
func sort_bar(parent):
	order=OptionButton.new()
	for label in ["Library order","Name   A – Z","Name   Z – A"]:order.add_item(label)
	parent.add_child(order)
	order.item_selected.connect(func(i):
		order.select(active_order)
		w.guard(refresh_order.bind(i)))

func refresh_order(i):
	active_order=i
	order.select(i)
	match page:
		0:w.select_slot(w.selected)
		1:w.clothing.pick(w.clothing.selected)
		2:w.attached.pick(w.attached.selected)

func ordered(items):
	if not order or not order.selected:return items
	items=items.duplicate()
	items.sort_custom(func(a,b):return a.name.naturalnocasecmp_to(b.name)<0)
	if order.selected==2:items.reverse()
	return items
