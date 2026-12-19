extends VBoxContainer
const Regions=preload("res://tattoo_regions.gd")
var zones=Regions.new()
var presets=OptionButton.new()
var overlay=CheckBox.new()
var erase=Button.new()
var brush=HSlider.new()
var fields={}
var sets={}
var editor
var summary:Label

func build(owner_ui):
	editor=owner_ui
	add_theme_constant_override("separation",12)
	var ui=editor.ui
	ui._label(self,"ALLOWED AREAS",ui.TEAL)
	var row=ui._row(self)
	for name in Regions.PRESETS:presets.add_item(name)
	presets.add_item("Painted")
	presets.set_item_disabled(Regions.PRESETS.size(),true)
	presets.item_selected.connect(func(i):
		zones.fill(i)
		editor.dirty=true
		overlay.button_pressed=true
		editor.refresh_ink())
	row.add_child(presets)
	overlay.text="Show green areas"
	overlay.button_pressed=true
	overlay.toggled.connect(func(_on):editor.refresh_ink())
	row.add_child(overlay)
	row=ui._row(self)
	var paint=ui._button(row,"Paint",func():overlay.button_pressed=true)
	ui._button(row,"Erase",func():overlay.button_pressed=true,erase)
	var group=ButtonGroup.new()
	for b in [paint,erase]:
		b.toggle_mode=true
		b.button_group=group
	paint.button_pressed=true
	ui._label(row,"Brush radius")
	brush.min_value=1
	brush.max_value=14
	brush.value=5
	brush.size_flags_horizontal=SIZE_EXPAND_FILL
	row.add_child(brush)
	var radius=ui._label(row,"5 cm")
	brush.value_changed.connect(func(v):radius.text="%d cm"%v)
	ui._label(self,"TATTOO SETS",ui.TEAL)
	row=ui._row(self)
	for key in ["mono","colour"]:
		var box=CheckBox.new()
		box.text="Mono" if key=="mono" else "Full colour"
		row.add_child(box)
		sets[key]=box
		box.toggled.connect(func(on):
			zones.options[key]=on
			editor.dirty=true)
	for key in ["chance","maximum","more"]:
		row=ui._row(self)
		var label=ui._label(row,{"chance":"Chance of tattoos","maximum":"Maximum tattoos","more":"Chance of another"}[key])
		label.custom_minimum_size.x=180
		var value=SpinBox.new()
		value.max_value=100
		if key=="maximum":
			value.min_value=1
			value.allow_greater=true
		else:
			value.suffix="%"
			var slider=HSlider.new()
			slider.size_flags_horizontal=SIZE_EXPAND_FILL
			row.add_child(slider)
			slider.share(value)
		row.add_child(value)
		fields[key]=value
		value.value_changed.connect(func(v):
			zones.options[key]=int(v)
			editor.dirty=true)
	ui._label(self,"Each extra tattoo gets another roll until the maximum or available space runs out.",ui.MUTED,14).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	summary=ui._label(self,"",ui.TEAL)

func load_rules(settings):
	zones.configure(settings)
	presets.select(Regions.PRESETS.size() if zones.preset<0 else zones.preset)
	for key in fields:fields[key].set_value_no_signal(zones.options[key])
	for key in sets:sets[key].set_pressed_no_signal(zones.options[key])

func stroke(at):
	overlay.button_pressed=true
	zones.paint(at,int(brush.value),not erase.button_pressed)
	presets.select(Regions.PRESETS.size())
	editor.dirty=true
