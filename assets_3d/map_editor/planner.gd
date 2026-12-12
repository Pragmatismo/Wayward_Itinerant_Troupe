extends Control
const Plan = preload("res://plan.gd")
const Canvas = preload("res://canvas.gd")
const Brief = preload("res://brief.gd")
const Preview = preload("res://preview.gd")
const HELP = {
	"Select":"Drag a feature to move it. Drag a selected corner to reshape.",
	"Region":"Click corners. Click the first corner or press Enter to close.",
	"Floor":"Drag a rectangular patch, or click corners and press Enter.",
	"Wall":"Click the two ends of a wall. Leave a gap for an opening.",
	"Object":"Click to place an object footprint. Set its dimensions in Properties.",
	"Person":"Click to place a 1.75 m scale figure.",
	"Portal":"Click to place a portal. Enter its destination in Properties."
}
var board := Canvas.new()
var sheet := VBoxContainer.new()
var property_box := VBoxContainer.new()
var feature_list := ItemList.new()
var tools_row := HBoxContainer.new()
var status := Label.new()
var coords := Label.new()
var filename := Label.new()
var snap := OptionButton.new()
var undo_btn: Button
var redo_btn: Button
var previous := []
var future := []
var last := ""
var saved := ""
var path := ""
var dialog := FileDialog.new()
var confirm := ConfirmationDialog.new()
var pending := Callable()
var action := ""
var preview: Node3D
var preview_ui := HBoxContainer.new()

func label(parent: Control, value: String, font_size:=14) -> Label:
	var l := Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",font_size)
	parent.add_child(l)
	return l

func button(parent: Control, value: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text=value
	b.focus_mode=Control.FOCUS_CLICK
	parent.add_child(b)
	b.pressed.connect(cb)
	return b

func style(bg: String, radius: int=4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=Color(bg)
	s.set_corner_radius_all(radius)
	s.content_margin_left=9
	s.content_margin_right=9
	s.content_margin_top=6
	s.content_margin_bottom=6
	return s

func strip(parent: Control) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",style("#1d2d36",0))
	parent.add_child(panel)
	var row := HBoxContainer.new()
	panel.add_child(row)
	return row

func spacer(parent: Control):
	var c := Control.new()
	c.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(c)

func _ready():
	get_window().min_size=Vector2i(900,590)
	get_tree().auto_accept_quit=false
	var theme_new := Theme.new()
	theme_new.default_font_size=14
	for cls in ["Button","OptionButton"]:
		for pair in [["normal","#293d47"],["hover","#38505a"],["pressed","#24635f"]]:
			theme_new.set_stylebox(pair[0],cls,style(pair[1]))
	theme=theme_new
	add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.add_theme_constant_override("separation",0)
	var header := strip(sheet)
	label(header,"Wayward   /   Planning",19)
	spacer(header)
	header.add_child(filename)
	for part in [["New",request_new],["Open",request_open],["Save",save],["Save as",save_as],["Export brief",export_as]]:
		button(header,part[0],part[1])
	var toolbar := strip(sheet)
	tools_row.add_theme_constant_override("separation",2)
	toolbar.add_child(tools_row)
	for tool in ["Select"]+Plan.KINDS:
		var b := button(tools_row,tool,set_tool.bind(tool))
		b.toggle_mode=true
	spacer(toolbar)
	button(toolbar,"3D view",open_preview)
	var main := HSplitContainer.new()
	main.size_flags_vertical=Control.SIZE_EXPAND_FILL
	main.split_offset=920
	sheet.add_child(main)
	board.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	main.add_child(board)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x=236
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(scroll)
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,10)
	margin.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation",8)
	margin.add_child(side)
	label(side,"Map features",17)
	feature_list.custom_minimum_size.y=130
	side.add_child(feature_list)
	feature_list.item_selected.connect(func(i):
		set_tool("Select")
		board.choose(feature_list.get_item_metadata(i)))
	side.add_child(HSeparator.new())
	label(side,"Properties",17)
	side.add_child(property_box)
	var nav := strip(sheet)
	label(nav,"Snap")
	nav.add_child(snap)
	for title in ["Off","0.25 m","0.5 m","1 m","5 m"]: snap.add_item(title)
	snap.select(3)
	snap.item_selected.connect(func(i): board.step=[0,.25,.5,1,5][i])
	undo_btn=button(nav,"Undo",undo)
	redo_btn=button(nav,"Redo",redo)
	button(nav,"Fit",board.view_fit)
	button(nav,"−",func(): board.zoom_by(1/1.2,board.size/2))
	button(nav,"+",func(): board.zoom_by(1.2,board.size/2))
	spacer(nav)
	nav.add_child(coords)
	var foot := strip(sheet)
	foot.add_child(status)
	board.position_changed.connect(func(p): coords.text="X %.2f     Z %.2f m"%[p.x,p.y])
	board.message.connect(notice)
	board.selected.connect(refresh)
	board.edited.connect(changed)
	add_child(dialog)
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.file_selected.connect(file_chosen)
	add_child(confirm)
	confirm.confirmed.connect(func(): if pending.is_valid(): pending.call())
	add_child(preview_ui)
	preview_ui.position=Vector2(12,12)
	button(preview_ui,"← Planning",close_preview)
	button(preview_ui,"Orbit",func(): preview.walk(false))
	button(preview_ui,"Walk",func(): preview.walk(true))
	label(preview_ui,"  WASD move   •   RMB orbit   •   Wheel zoom   •   Esc return")
	preview_ui.hide()
	start_doc(Plan.blank(),"")
	set_tool("Region")

func notice(value: String): status.text=value

func set_tool(value: String):
	board.cancel()
	board.tool=value
	for b in tools_row.get_children(): b.set_pressed_no_signal(b.text==value)
	notice(HELP[value]+"    ·    MMB pan   /   Wheel zoom")
	board.grab_focus()

func start_doc(doc: Dictionary, new_path: String):
	board.cancel()
	board.doc=doc
	board.active=""
	path=new_path
	last=JSON.stringify(doc)
	saved=last
	previous.clear()
	future.clear()
	board.view_fit()
	refresh()

func changed():
	var current := JSON.stringify(board.doc)
	if current!=last:
		previous.append(last)
		if previous.size()>100: previous.pop_front()
		future.clear()
		last=current
	update_title()
	board.queue_redraw()

func update_title():
	var name_text := path.get_file() if not path.is_empty() else "Untitled map"
	filename.text=name_text+("  •  " if saved!=last else "   ")
	get_window().title="%s%s — Wayward Map Editor"%[name_text," *" if saved!=last else ""]
	undo_btn.disabled=previous.is_empty()
	redo_btn.disabled=future.is_empty()

func restore(state: String):
	board.cancel()
	board.doc=JSON.parse_string(state)
	last=state
	if board.item().is_empty(): board.active=""
	refresh()
	board.queue_redraw()

func undo():
	if previous.is_empty(): return
	future.append(last)
	restore(previous.pop_back())

func redo():
	if future.is_empty(): return
	previous.append(last)
	restore(future.pop_back())

func refresh():
	update_title()
	feature_list.clear()
	for f in board.doc.features:
		var i := feature_list.add_item("%s   ·   %s"%[f.name,f.kind])
		feature_list.set_item_metadata(i,f.id)
		if f.id==board.active:
			feature_list.select(i)
			feature_list.ensure_current_is_visible()
	for c in property_box.get_children():
		property_box.remove_child(c)
		c.queue_free()
	var f := board.item()
	if f.is_empty():
		label(property_box,"Select a feature to edit it.")
		return
	for key in ["name","width","depth","height","asset","target_map","target_point","notes"]:
		if not f.has(key): continue
		var title: String={"asset":"Requested asset","target_map":"Destination map","target_point":"Destination point"}.get(key,key.capitalize())
		if key in ["width","depth","height"]: title+=" (m)"
		label(property_box,title,12)
		var input := LineEdit.new()
		input.text=str(f[key])
		property_box.add_child(input)
		var apply := commit_field.bind(f,key,input)
		input.focus_exited.connect(apply)
		input.text_submitted.connect(func(_text): board.grab_focus())
	var pts := Plan.points(f)
	if f.kind in ["Region","Floor"]:
		label(property_box,"Area   %.2f m²"%Plan.area(pts))
	if f.kind=="Region":
		button(property_box,"Create matching floor",func(): board.add_feature("Floor",Plan.points(f)))
	if f.kind=="Wall":
		label(property_box,"Length   %.2f m"%pts[0].distance_to(pts[1]))
	var vertex_row := HBoxContainer.new()
	property_box.add_child(vertex_row)
	label(vertex_row,"Point" if pts.size()==1 else "Corner")
	var point_choice := OptionButton.new()
	vertex_row.add_child(point_choice)
	for i in pts.size(): point_choice.add_item(str(i+1))
	var fields := HBoxContainer.new()
	property_box.add_child(fields)
	var x_field := coordinate_field(fields,"X",pts[0].x)
	var z_field := coordinate_field(fields,"Z",pts[0].y)
	point_choice.item_selected.connect(func(i):
		x_field.text=str(pts[i].x)
		z_field.text=str(pts[i].y))
	button(property_box,"Set point position",func():
		if not x_field.text.is_valid_float() or not z_field.text.is_valid_float():
			notice("Enter two coordinates in metres.")
			return
		var point := Vector2(x_field.text.to_float(),z_field.text.to_float())
		if not point.is_finite(): return
		var revised := pts.duplicate()
		revised[point_choice.selected]=point
		if (f.kind in ["Region","Floor"] and not Plan.polygon_ok(revised)) or (f.kind=="Wall" and revised[0].distance_to(revised[1])<.001):
			notice("That position would collapse or cross the outline.")
			return
		f.points=Plan.point_array(revised)
		changed()
		refresh())
	button(property_box,"Delete feature",remove_selected)

func coordinate_field(parent: Control, axis: String, value: float) -> LineEdit:
	label(parent,axis,12)
	var field := LineEdit.new()
	field.custom_minimum_size.x=52
	field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	field.text=str(value)
	parent.add_child(field)
	return field

func commit_field(f: Dictionary,key: String,input: LineEdit):
	if f!=board.item(): return
	var value: Variant=input.text.strip_edges()
	if key in ["width","depth","height"]:
		if not value.is_valid_float() or not is_finite(value.to_float()) or value.to_float()<=0 or value.to_float()>10000:
			input.text=str(f[key])
			notice("Enter a dimension greater than zero and at most 10,000 m.")
			return
		value=value.to_float()
	if key=="name" and value=="": value=f.kind
	if f[key]==value: return
	f[key]=value
	if key=="name":
		input.text=value
		for i in feature_list.item_count:
			if feature_list.get_item_metadata(i)==f.id:
				feature_list.set_item_text(i,"%s   ·   %s"%[value,f.kind])
	changed()

func remove_selected():
	var f := board.item()
	if f.is_empty(): return
	board.doc.features.erase(f)
	board.choose("")
	changed()

func guard(cb: Callable):
	if last==saved:
		cb.call()
	else:
		pending=cb
		confirm.dialog_text="Discard unsaved changes to this map?"
		confirm.ok_button_text="Discard"
		confirm.popup_centered()

func request_new(): guard(func(): start_doc(Plan.blank(),""); set_tool("Region"))
func request_open(): guard(show_file.bind("open"))
func save_as(): show_file("save")
func export_as(): show_file("export")
func save():
	if path.is_empty(): save_as()
	else: write_map(path)

func show_file(which: String):
	action=which
	dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE if which=="open" else FileDialog.FILE_MODE_SAVE_FILE
	dialog.filters=PackedStringArray(["*.html ; Design brief"]) if which=="export" else PackedStringArray(["*.map ; Wayward map"])
	dialog.title={"open":"Open map","save":"Save map","export":"Export design brief"}[which]
	if not path.is_empty(): dialog.current_dir=path.get_base_dir()
	elif dialog.current_dir.begins_with("res:"): dialog.current_dir=OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if which!="open":
		var stem := "untitled" if path.is_empty() else path.get_file().get_basename()
		dialog.current_file=stem+(".html" if which=="export" else ".map")
	dialog.popup_centered_ratio(.75)

func file_chosen(target: String):
	match action:
		"open": load_map(target)
		"save": write_map(target if target.get_extension().to_lower()=="map" else target+".map")
		"export":
			if target.get_extension().to_lower()!="html": target+=".html"
			if write_file(target,Brief.make(board.doc,filename.text.strip_edges().trim_suffix("•").strip_edges())):
				notice("Exported design brief to "+target)

func load_map(source: String):
	var file := FileAccess.open(source,FileAccess.READ)
	if file==null:
		notice("Could not open "+source)
		return
	var parser := JSON.new()
	if parser.parse(file.get_as_text())!=OK or not Plan.valid(parser.data):
		notice("Could not open this file as a version 1 Wayward map.")
		return
	start_doc(parser.data,source)
	notice("Opened "+source.get_file())

func write_file(target: String, content: String) -> bool:
	var temp := target+"."+Plan.uid()+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if file==null:
		notice("Could not write to "+target)
		return false
	file.store_string(content)
	file.flush()
	var error := file.get_error()
	file.close()
	if error==OK: error=DirAccess.rename_absolute(temp,target)
	if error!=OK:
		DirAccess.remove_absolute(temp)
		notice("Save failed: "+error_string(error))
		return false
	return true

func write_map(target: String):
	if write_file(target,JSON.stringify(board.doc,"  ")+"\n"):
		path=target
		saved=last
		update_title()
		notice("Saved "+target.get_file())

func open_preview():
	board.cancel()
	preview=Preview.new()
	add_child(preview)
	var focus: Vector2=board.centre
	var f := board.item()
	if f.get("kind","") in ["Person","Portal"]: focus=Plan.points(f)[0]
	preview.build(board.doc,focus,board.size.y/board.zoom)
	sheet.hide()
	preview_ui.show()

func close_preview():
	if not is_instance_valid(preview): return
	preview.walk(false)
	remove_child(preview)
	preview.queue_free()
	preview=null
	preview_ui.hide()
	sheet.show()
	board.grab_focus()

func _input(e):
	if not e is InputEventKey or not e.pressed or e.echo: return
	if is_instance_valid(preview):
		if e.keycode==KEY_ESCAPE:
			close_preview()
			get_viewport().set_input_as_handled()
		return
	if dialog.visible or confirm.visible: return
	var editing := get_viewport().gui_get_focus_owner() is LineEdit
	var ctrl: bool=e.ctrl_pressed or e.meta_pressed
	if ctrl and e.keycode in [KEY_S,KEY_O,KEY_N]:
		board.grab_focus()
		match e.keycode:
			KEY_S:
				if e.shift_pressed: save_as()
				else: save()
			KEY_O: request_open()
			KEY_N: request_new()
	elif editing: return
	elif ctrl and e.keycode==KEY_Z:
		if e.shift_pressed: redo()
		else: undo()
	elif ctrl and e.keycode==KEY_Y: redo()
	elif e.keycode==KEY_DELETE: remove_selected()
	elif e.keycode==KEY_ESCAPE: board.cancel()
	elif e.keycode==KEY_ENTER: board.finish()
	else: return
	get_viewport().set_input_as_handled()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		var focus := get_viewport().gui_get_focus_owner()
		if focus: focus.release_focus()
		guard(func(): get_tree().quit())
