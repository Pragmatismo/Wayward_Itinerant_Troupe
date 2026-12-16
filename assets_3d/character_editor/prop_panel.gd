extends ScrollContainer
## Uses the studio's shared clock, undo stack and clip. No independent playback state.
const Attach = preload("res://attachments.gd")
const Library = preload("res://prop_library.gd")
var ui
var index := 0
var browser := OptionButton.new()
var tracks := OptionButton.new()
var anchor := OptionButton.new()
var details := VBoxContainer.new()
var controls: Array[SpinBox] = []
var grips: Array[SpinBox] = []
var hand := OptionButton.new()
var erase := Button.new()
var drape := CheckButton.new()
var info := Label.new()
var limit := Label.new()

func build(studio: Control) -> void:
	ui = studio
	custom_minimum_size.x = 275
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	var col := VBoxContainer.new()
	add_child(col)
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	ui._label(col,"PROP LIBRARY",ui.TEAL)
	Library.scan()
	for choice in Library.choices:
		browser.add_item(choice[0])
	var row = ui._row(col)
	_choice(row,browser)
	ui._button(row,"Add",add)
	ui._label(col,"IN THIS CLIP",ui.TEAL)
	row = ui._row(col)
	_choice(row,tracks)
	tracks.item_selected.connect(func(i): index=i; ui._pause(); refresh())
	ui._button(row,"Remove",remove)
	col.add_child(info)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(details)
	row = ui._row(details)
	ui._label(row,"Attach to")
	for name in Attach.ANCHORS:
		anchor.add_item(name)
	_choice(row,anchor)
	anchor.item_selected.connect(reparent_key)
	ui._label(details,"Offset  ·  X / Y / Z metres")
	_triple(details,controls,false,edit)
	ui._label(details,"Rotation  ·  X / Y / Z degrees")
	_triple(details,controls,true,edit)
	row = ui._row(details)
	ui._button(row,"Set key",key_current)
	ui._button(row,"Delete key",delete_key,erase)
	ui._button(row,"Release",release)
	ui._label(details,"Hand reach  ·  0 free to 1 locked")
	row = ui._row(details)
	for side in ["R","L"]:
		ui._label(row,side)
		_number(row,controls,0,1,.05,edit)
	drape.text = "Drape from back edge"
	drape.toggled.connect(func(on):
		ui._remember()
		current().drape = on
		ui._refresh())
	details.add_child(drape)
	details.add_child(limit)
	limit.add_theme_color_override("font_color",Color("ffb958"))
	ui._label(details,"GRIP  /  ALL FRAMES",ui.TEAL)
	hand.add_item("Right hand")
	hand.add_item("Left hand")
	_choice(details,hand)
	hand.item_selected.connect(func(_i): sync())
	ui._label(details,"On prop  ·  X / Y / Z metres")
	_triple(details,grips,false,edit_grip)
	ui._label(details,"Orientation  ·  X / Y / Z degrees")
	_triple(details,grips,true,edit_grip)

func _choice(parent: Control, box: OptionButton) -> void:
	box.fit_to_longest_item = false
	box.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(box)

func _triple(parent: Control, group: Array, angle: bool, callback: Callable) -> void:
	var row = ui._row(parent)
	row.add_theme_constant_override("separation",2)
	for i in 3:
		var n := 180 if angle else 10
		_number(row,group,-n,n,.1 if angle else .001,callback)

func _number(row: Control, group: Array, low: float, high: float, step: float, callback: Callable) -> void:
	var spin := SpinBox.new()
	ui._spin(row,spin,low,high,step,callback.bind(group.size()))
	spin.custom_minimum_size.x = 77
	spin.size_flags_horizontal = SIZE_EXPAND_FILL
	spin.get_line_edit().focus_entered.connect(ui._pause)
	group.append(spin)

func current() -> Dictionary:
	var props: Array = ui.clip.get("props",[])
	return props[index] if index>=0 and index<props.size() else {}

func keys() -> Array:
	return current().get("keys",[])

func refresh() -> void:
	tracks.clear()
	for p in ui.clip.get("props",[]):
		tracks.add_item("%d  %s / %s" % [tracks.item_count+1,Library.assets[p.asset].title,p.variant])
	index = clampi(index,0,maxi(0,tracks.item_count-1))
	if tracks.item_count:
		tracks.select(index)
	details.visible = tracks.item_count>0
	info.text = "Add a prop to start at the right palm." if not tracks.item_count else "Release leaves the prop on stage."
	sync()

func sync() -> void:
	if not visible or current().is_empty():
		return
	var p := current()
	var k := Attach.sample(keys(),ui.clip,ui.time)
	anchor.select(Attach.ANCHORS.find(k[1]))
	for i in controls.size():
		controls[i].set_value_no_signal(k[i+2])
	controls[6].editable = k[1]!="hand_R"
	controls[7].editable = k[1]!="hand_L"
	erase.disabled = keys().size()<=1 or not keys().any(func(r): return r[0]==k[0])
	var values: Array = p[grip_name()]
	for i in grips.size():
		grips[i].set_value_no_signal(values[i])
	drape.visible = p.asset=="towel" and p.variant=="Beach"
	drape.set_pressed_no_signal(p.get("drape",false))
	limit.text = ""
	if index<ui.stage.items.size():
		for side in ["R","L"]:
			if k[8 if side=="R" else 9] >= .999:
				var goal: Transform3D = ui.stage.items[index].transform*Attach.transform_of(p["grip_"+side])
				var actual := Attach.socket(ui.stage.rig,"hand_"+side,ui.stage.spec.scale)
				if goal.origin.distance_to(actual.origin)>.01:
					limit.text += side + " out of reach  "

func add() -> void:
	if browser.selected<0:
		return
	ui._pause()
	ui._remember()
	if not ui.clip.has("props"):
		ui.clip.props = []
	index = ui.clip.props.size()
	ui.clip.props.append(Attach.create(Library.choices[browser.selected]))
	ui._refresh()

func remove() -> void:
	if current().is_empty():
		return
	ui._pause()
	ui._remember()
	ui.clip.props.remove_at(index)
	if ui.clip.props.is_empty():
		ui.clip.erase("props")
	ui._refresh()

func put(k: Array) -> void:
	for i in range(2,10):
		k[i] = snappedf(k[i],.001)
	ui._remember()
	var rows := keys()
	var i := 0
	while i<rows.size() and rows[i][0]<k[0]:
		i += 1
	if i<rows.size() and rows[i][0]==k[0]:
		rows.remove_at(i)
	rows.insert(i,k)
	ui._refresh()

func key_current() -> void:
	ui._pause()
	put(Attach.sample(keys(),ui.clip,ui.time))

func delete_key() -> void:
	ui._pause()
	for row in keys():
		if row[0]==ui.time and keys().size()>1:
			ui._remember()
			keys().erase(row)
			ui._refresh()
			return

func edit(value: float, axis: int) -> void:
	ui._pause()
	var k := Attach.sample(keys(),ui.clip,ui.time)
	k[axis+2] = value
	put(k)

func grip_name() -> String:
	return "grip_R" if hand.selected==0 else "grip_L"

func edit_grip(value: float, axis: int) -> void:
	ui._pause()
	ui._remember()
	current()[grip_name()][axis] = value
	ui._refresh()

func reparent_key(i: int) -> void:
	ui._pause()
	var k := Attach.sample(keys(),ui.clip,ui.time)
	k[1] = Attach.ANCHORS[i]
	for j in range(2,10):
		k[j] = 0
	put(k)

func release() -> void:
	ui._pause()
	var t: Transform3D = ui.stage.items[index].transform
	var a := t.basis.get_euler()*180/PI
	var pos := t.origin
	if pos.abs()[pos.abs().max_axis_index()]>10:
		ui._message("Release point beyond the 10 m stage limit.")
		return
	put([int(ui.time),"stage",pos.x,pos.y,pos.z,a.x,a.y,a.z,0,0])
