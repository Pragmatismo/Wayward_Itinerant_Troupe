extends Control

const Layers = preload("res://layers.gd")
const Motion = preload("res://motion.gd")
const Stage = preload("res://stage.gd")
const TEAL = Color("79e3c6")
const MUTED = Color("9baeba")
var library := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
var stage := Stage.new()
var clip := Motion.empty()
var saved := {}
var history := []
var future := []
var time := 0.0
var playing := false
var speed := 1.0
var body := OptionButton.new()
var designer=preload("res://designer.gd").new()
var wardrobe=preload("res://wardrobe.gd").new()
var saved_people=[]
var saved_paths=[]
var detail_mode := OptionButton.new()
var detail_info := Label.new()
var joint_list := ItemList.new()
var joint_title := Label.new()
var values: Array[SpinBox] = []
var offset_panel := VBoxContainer.new()
var scrub := HSlider.new()
var marks := Control.new()
var frame := SpinBox.new()
var frames := SpinBox.new()
var fps := SpinBox.new()
var loop := CheckButton.new()
var play := Button.new()
var erase := Button.new()
var undo := Button.new()
var redo := Button.new()
var title := LineEdit.new()
var note := Label.new()
var status := Label.new()
var chooser := FileDialog.new()
var discard := ConfirmationDialog.new()
var pending: Callable
var props := preload("res://prop_panel.gd").new()
var inspector := VBoxContainer.new()
const Graph = preload("res://interactions.gd")
var interactions = preload("res://object_workspace.gd").new()
var browser = preload("res://animation_browser.gd").new()
var header:HBoxContainer
var left:VBoxContainer
var timeline:HBoxContainer
var motion_path:=""
var resume_after_save=false
var prop_toggle := Button.new()

var jobs
var pathways
var landing=preload("res://landing.gd").new()
var editor=MarginContainer.new()
var demo={}
var edit_pose=Button.new()
var source_button=Button.new()
var source_path=""

# Another project may have its own people, animations, jobs and models.
func use_project(folder:String):
	if folder==Layers.project:return
	var own:=Layers.holds.has("library")
	Layers.use(folder)
	Layers.remember(folder)
	if own or Layers.holds.has("library"):
		props_reset()
	for page in [jobs,pathways]:if is_instance_valid(page):page.queue_free()
	jobs=null
	pathways=null
	reload_people()

func props_reset():
	for cache in [Graph.Props.assets,Graph.Props.choices,Graph.Props.pictures]:cache.clear()
	Graph.objects.clear()
	Graph.scan()

func _ready() -> void:
	# Tests bring their own library.
	if library==Layers.root():
		var kept:=Layers.remembered()
		Layers.use("" if kept=="-" else kept)
	get_tree().auto_accept_quit = false
	var bg := ColorRect.new()
	bg.color = Color("172129")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var margin = editor
	add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left","top","right","bottom"]:
		margin.add_theme_constant_override("margin_"+side,16)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation",9)
	margin.add_child(page)
	var nav=_row(page)
	_button(nav,"‹ Back",func():_guard(home))
	_button(nav,"Select Action",func():browser.browse(browser.tabs.current_tab))
	_label(nav,"ANIMATION STUDIO",TEAL)
	_button(nav,"Edit source clip",func():_guard(edit_source),source_button)
	source_button.hide()
	_header(page)
	var content := _row(page)
	content.size_flags_vertical = SIZE_EXPAND_FILL
	_body_controls(content)
	_view_controls(content)
	_inspector(content)
	content.add_child(props)
	props.hide()
	props.build(self)
	_timeline(page)
	browser.hide()
	add_child(browser)
	browser.build(self)
	interactions.build(self,page,content)
	designer.hide()
	add_child(designer)
	designer.build(self)
	wardrobe.hide()
	add_child(wardrobe)
	wardrobe.build(self)
	reload_people()
	add_child(chooser)
	chooser.access = FileDialog.ACCESS_FILESYSTEM
	chooser.filters = PackedStringArray(["*.caj ; Character Animation JSON","*.json ; Motion JSON"])
	chooser.file_selected.connect(_file_selected)
	add_child(discard)
	discard.title = "Unsaved motion"
	discard.dialog_text = "You have unsaved changes"
	discard.ok_button_text = "Save"
	discard.cancel_button_text="Cancel"
	discard.add_button("Discard",false,"discard")
	discard.custom_action.connect(func(_id):
		discard.hide()
		pending.call())
	discard.confirmed.connect(func():
		if not interactions.doc.is_empty():
			interactions.save()
			if not interactions.dirty():pending.call()
		elif motion_path:
			if save_motion(motion_path):pending.call()
		else:
			resume_after_save=true
			_browse(true))
	chooser.canceled.connect(func():resume_after_save=false)
	_change_body(0)
	if load_motion(Graph.resolve([],"basic","walk")):
		_playing(true)
	editor.hide()
	add_child(landing)
	landing.build(self)
	move_child(landing,2)

func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",9)
	parent.add_child(row)
	return row

func _label(parent: Node, caption: String, colour := MUTED, px := 15) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_color_override("font_color",colour)
	label.add_theme_font_size_override("font_size",px)
	parent.add_child(label)
	return label

func _button(parent: Node, caption: String, action: Callable, b := Button.new()) -> Button:
	b.text = caption
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size.y = 32
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _spin(parent: Node, box: SpinBox, low: float, high: float, step: float, handler: Callable) -> void:
	box.min_value = low
	box.max_value = high
	box.step = step
	box.custom_minimum_size.x = 85
	box.value_changed.connect(handler)
	parent.add_child(box)

func _header(page: VBoxContainer) -> void:
	var row := _row(page)
	_label(row,"WAYWARD",TEAL,18)
	header=row
	_button(row,"New",func(): _guard(_new))
	_button(row,"Open…",func(): _guard(_browse.bind(false)))
	_button(row,"Save as…",_browse.bind(true))
	_button(row,"Undo",_restore.bind(history,future),undo)
	_button(row,"Redo",_restore.bind(future,history),redo)
	_label(row,"   Clip")
	row.add_child(title)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.max_length = 120
	title.text_submitted.connect(func(_s): title.release_focus())
	title.focus_exited.connect(_rename)

func _body_controls(parent: HBoxContainer) -> void:
	var col := VBoxContainer.new()
	parent.add_child(col)
	left=col
	col.custom_minimum_size.x = 210

	body.add_item("Female")
	body.add_item("Male")
	body.item_selected.connect(_change_body)
	body.fit_to_longest_item=false
	body.clip_text=true
	col.add_child(body)
	body.hide()
	col.add_child(note)
	note.add_theme_color_override("font_color",MUTED)
	var detail_row := _row(col)
	_label(detail_row,"Detail")
	for mode in Stage.DETAIL_MODES:
		detail_mode.add_item("Automatic" if mode=="auto" else mode.capitalize())
	detail_mode.size_flags_horizontal = SIZE_EXPAND_FILL
	detail_mode.tooltip_text = "Automatic uses High up close, Medium around 3–15 m and Low beyond 15 m."
	detail_mode.item_selected.connect(func(i): stage.set_detail(Stage.DETAIL_MODES[i]))
	detail_row.add_child(detail_mode)
	col.add_child(detail_info)
	detail_info.add_theme_color_override("font_color",MUTED)
	detail_info.add_theme_font_size_override("font_size",14)
	stage.detail_changed.connect(func(level,triangles):
		detail_info.text = "%s   ·   %d triangles" % [level.capitalize(),triangles])
	_label(col,"JOINTS",TEAL)
	col.add_child(joint_list)
	joint_list.size_flags_vertical = SIZE_EXPAND_FILL
	for bone in Motion.BONES:
		joint_list.add_item(bone)
	joint_list.select(1)
	joint_list.item_selected.connect(func(i): _select(Motion.BONES[i]))
	joint_list.item_clicked.connect(func(i,_pos,_button):
		if props.visible:
			_select(Motion.BONES[i]))

func _view_controls(parent: HBoxContainer) -> void:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(col)
	var bar := _row(col)
	for i in 4:
		_button(bar,["Front","Side","Back","¾"][i],stage.view.bind([0.0,PI/2,PI,.65][i]))
	_button(bar,"Face",stage.face_view)
	var show_rig := CheckButton.new()
	show_rig.text = "Rig"
	bar.add_child(show_rig)
	show_rig.toggled.connect(func(on): stage.overlay.visible = on)
	prop_toggle.toggle_mode = true
	prop_toggle.text = "Props"
	prop_toggle.tooltip_text = "Switch between prop and joint keys. Turn Rig on for socket markers."
	prop_toggle.toggled.connect(_switch)
	bar.add_child(prop_toggle)
	col.add_child(stage)
	_button(stage,"Edit pose",func():interactions.edit_track(interactions.kind,interactions.key),edit_pose)
	edit_pose.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	edit_pose.position=stage.size-Vector2(140,52)
	edit_pose.size=Vector2(124,38)
	edit_pose.hide()
	stage.size_flags_vertical = SIZE_EXPAND_FILL
	stage.resized.connect(func():edit_pose.position=stage.size-Vector2(140,52))
	stage.picked.connect(_select)
	_label(col,"Right drag to orbit    ·    Middle drag to pan    ·    Scroll to zoom",MUTED,14)

func _inspector(parent: HBoxContainer) -> void:
	var col := inspector
	col.custom_minimum_size.x = 246
	col.add_theme_constant_override("separation",4)
	parent.add_child(col)
	_label(col,"POSE",TEAL)
	joint_title.add_theme_font_size_override("font_size",22)
	col.add_child(joint_title)
	_label(col,"Rotation  /  degrees")
	for i in 6:
		if i == 3:
			col.add_child(offset_panel)
			_label(offset_panel,"Offset  /  metres")
		var row := _row(col if i < 3 else offset_panel)
		_label(row,["X","Y","Z"][i%3],[Color("f79e87"),TEAL,Color("85bffc")][i%3],18)
		var box := SpinBox.new()
		var limit := 180 if i < 3 else 10
		_spin(row,box,-limit,limit,.1 if i < 3 else .001,_edit.bind(i))
		box.size_flags_horizontal = SIZE_EXPAND_FILL
		box.get_line_edit().focus_entered.connect(_pause)
		values.append(box)
	_button(col,"Set joint key",_key.bind(false))
	_button(col,"Delete joint key",_key.bind(true),erase)
	_button(col,"Key neutral pose for joint",_neutral)
	_label(col,"Changes set a key automatically.",MUTED,14)
	_label(col,"CLIP",TEAL)
	var settings := _row(col)
	_label(settings,"Frames")
	_spin(settings,frames,1,3600,1,_setting.bind("frames"))
	var rate := _row(col)
	_label(rate,"FPS       ")
	_spin(rate,fps,1,120,1,_setting.bind("fps"))
	loop.text = "Loop"
	loop.toggled.connect(_setting.bind("loop"))
	col.add_child(loop)

func _timeline(page: VBoxContainer) -> void:
	var row := _row(page)
	timeline=row
	play.custom_minimum_size.x = 85
	_button(row,"Play",_toggle,play)
	_button(row,"‹ Key",_jump.bind(-1))
	_button(row,"Key ›",_jump.bind(1))
	_label(row,"Frame")
	_spin(row,frame,0,23,1,_seek)
	frame.get_line_edit().focus_entered.connect(_pause)
	var rates := OptionButton.new()
	for x in ["¼ speed","½ speed","1× speed","2× speed"]:
		rates.add_item(x)
	rates.select(2)
	rates.item_selected.connect(func(i): speed = [.25,.5,1.,2.][i])
	row.add_child(rates)
	row.add_child(status)
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status.size_flags_horizontal = SIZE_EXPAND_FILL
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.add_theme_color_override("font_color",TEAL)
	page.add_child(marks)
	marks.custom_minimum_size.y = 12
	marks.draw.connect(_draw_keys)
	page.add_child(scrub)
	scrub.step = 1
	scrub.value_changed.connect(_seek)
	scrub.drag_started.connect(_pause)

func _example(path: String, with_props: bool) -> void:
	if load_motion(path):
		prop_toggle.button_pressed = with_props
		stage.view(.84)
		stage.pitch = .21
		if path.ends_with("/towel.caj"):
			stage.target = Vector3(0,.7,-.32)
			stage.yaw = -1.19
			stage.distance = 4.25
			stage.pitch = .31
		elif path.ends_with("/beer.json"):
			stage.yaw = -.9
			stage.target.y = 1.31
			stage.distance = 2.05
			stage.pitch = .06
		stage._update_camera()
		_playing(true)

func _switch(on: bool) -> void:
	props.visible = on
	inspector.visible = not on and not interactions.testing
	stage.show_sockets = on
	props.refresh()
	marks.queue_redraw()
	stage.overlay.queue_redraw()

func _rows() -> Array:
	return props.keys() if props.visible else clip.tracks.get(stage.selected,[])

func _draw_keys() -> void:
	if not interactions.doc.is_empty():
		var beat=interactions.current
		var ticks=beat.get("parts",{}).values()+beat.get("contacts",{}).get(interactions.scene.role,{}).values()
		for rows in ticks:
			for row in rows:
				var px:float=8+(marks.size.x-16)*row[0]/maxf(1,clip.frames-1)
				marks.draw_line(Vector2(px,0),Vector2(px,5),Color("a4baff"),3)
		for event in beat.get("events",[]):
			var px:float=8+(marks.size.x-16)*event.frame/maxf(1,clip.frames-1)
			marks.draw_line(Vector2(px,6),Vector2(px,12),Color("ff9983"),3)
	for key in _rows():
		var x: float = 8 + (marks.size.x-16)*key[0]/maxf(1,clip.frames-1)
		var ink := Color("ffb958") if key[0] == frame.value else TEAL
		marks.draw_colored_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+6,6),Vector2(x,12),Vector2(x-6,6)]),ink)

func reload_people():
	# A collection change can shift every saved role. Match by source file,
	# since names can be duplicated and filenames need not match them.
	var selected=body.selected
	var paths=[]
	var people=Stage.Appearance.collection(library,paths)
	var remap={0:0,1:1}
	for i in saved_paths.size():
		var j=paths.find(saved_paths[i])
		remap[i+2]=j+2 if j>=0 else int(saved_people[i].model=="leo")
	var scene=interactions.scene
	for role in scene.models:
		scene.models[role]=remap.get(scene.models[role],0)
	for role in scene.partners:
		var partner=scene.partners[role]
		var choice=scene.models[role]
		if partner.get_meta("choice",-1)>=2 and choice<2:
			partner.load_body(library.path_join("characters/"+["mara","leo"][choice]+".json"))
		partner.set_meta("choice",choice)
	saved_paths=paths
	saved_people=people
	if landing.ui and FileAccess.file_exists(library+"/characters/mara.json") and FileAccess.file_exists(library+"/characters/leo.json"):landing.rebuild()
	while body.item_count>2:body.remove_item(body.item_count-1)
	for d in saved_people:body.add_item("• "+d.name)
	var current=remap.get(selected,0)
	if selected>=2 and current<2:_change_body(current)
	else:
		body.select(current)
		if not interactions.doc.is_empty():interactions.refresh()

func design_at(i):
	if demo and i==int(demo.model=="leo"):return demo
	return saved_people[i-2] if i>=2 and i<saved_people.size()+2 else {}

func _change_body(i: int) -> void:
	var design=design_at(i)
	var model=design.model if design else ["mara","leo"][i]
	var problem := stage.load_body(library.path_join("characters/"+model+".json"),design)
	if problem:
		_message(problem)
		return
	body.select(i)
	if landing.visible and landing.ui and i>=2:
		for index in landing.entries.size():
			if is_same(landing.entries[index][1],design) and landing.entries[index][0].begins_with("Unique"):
				landing.select(index)
				break
	for j in range(1,Stage.DETAIL_MODES.size()):
		detail_mode.set_item_disabled(j,not stage.detail_meshes.has(Stage.DETAIL_MODES[j]))
	note.text = "%.2f m    ·    %d joints" % [stage.spec.height_m,stage.rig.get_bone_count()]
	if interactions.doc.is_empty():
		stage.pose(clip,time)
	else:
		interactions.scene.models[interactions.scene.role]=body.selected
		interactions.refresh()
	props.sync()

func _select(joint: String) -> void:
	if interactions.testing:
		return
	_pause()
	prop_toggle.button_pressed = false
	stage.selected = joint
	joint_list.select(Motion.BONES.find(joint))
	joint_list.ensure_current_is_visible()
	_refresh_pose()

func _process(delta: float) -> void:
	if landing.visible or (is_instance_valid(jobs) and jobs.visible):return
	if interactions.testing:
		interactions.advance(delta)
		return
	if playing:
		time += delta * clip.fps * speed
		if time >= clip.frames:
			time = fposmod(time,clip.frames) if clip.loop else clip.frames - 1
			if not clip.loop:
				_playing(false)
		_refresh_pose()

func _playing(on: bool) -> void:
	playing = on
	play.text = "Pause" if playing else "Play"

func _pause() -> void:
	_playing(false)
	time = floor(time)
	_refresh_pose()

func _toggle() -> void:
	if playing:
		_pause()
	else:
		if not clip.loop and time >= clip.frames-1:
			time = 0
		_playing(true)

func _seek(t: float) -> void:
	time = clampf(t,0,clip.frames-1)
	_pause()

func _jump(direction: int) -> void:
	var rows := _rows()
	if rows.is_empty():
		return
	var keys := rows.duplicate()
	if direction < 0:
		keys.reverse()
	for key in keys:
		if direction*(key[0]-floor(time)) > 0:
			_seek(key[0])
			return
	_seek(keys[0][0])

func _refresh_pose() -> void:
	if interactions.doc.is_empty():
		stage.pose(clip,time)
	else:
		interactions.scene.models[interactions.scene.role]=body.selected
		interactions.refresh()
	props.sync()
	var bone := stage.selected
	joint_title.text = bone
	offset_panel.visible = bone in ["hips","root"]
	var sample := Motion.sample(clip,bone,time)
	for i in values.size():
		values[i].set_value_no_signal(sample[i])
	scrub.set_value_no_signal(floor(time))
	frame.set_value_no_signal(floor(time))
	erase.disabled = not clip.tracks.get(bone,[]).any(func(k): return k[0] == floor(time))
	marks.queue_redraw()

func _refresh() -> void:
	props.refresh()
	title.text = clip.name
	for box in [frame,scrub]:
		box.set_block_signals(true)
		box.max_value = clip.frames-1
		box.set_block_signals(false)
	frames.set_value_no_signal(clip.frames)
	fps.set_value_no_signal(clip.fps)
	loop.set_pressed_no_signal(clip.loop)
	undo.disabled = history.is_empty()
	redo.disabled = future.is_empty()
	var dirty := clip != saved or interactions.dirty()
	get_window().title = clip.name + (" *" if dirty else "") + " — Wayward Character Studio"
	_message(("%s    ·    " % ("Unsaved" if dirty else clip.name))+"%.2f s    ·    %d tracks" % [float(clip.frames)/clip.fps,clip.tracks.size()])
	_refresh_pose()
	interactions.update_title()

func _message(s: String) -> void:
	status.text = s
	status.tooltip_text = s

func _snapshot() -> Array:
	return [clip.duplicate(true),floor(time),stage.selected,props.visible,props.index]

func _remember() -> void:
	history.append(_snapshot())
	if history.size() > 80:
		history.pop_front()
	future.clear()

func _restore(source: Array, destination: Array) -> void:
	if source.is_empty():
		return
	destination.append(_snapshot())
	_playing(false)
	var old: Array = source.pop_back()
	clip = old[0]
	time = old[1]
	stage.selected = old[2]
	joint_list.select(Motion.BONES.find(old[2]))
	props.index = old[4]
	prop_toggle.set_pressed_no_signal(old[3])
	_switch(old[3])
	_refresh()

func _edit(value: float, axis: int) -> void:
	_pause()
	var v := Motion.sample(clip,stage.selected,time)
	v[axis] = value
	_write_key(v)

func _key(remove: bool) -> void:
	_pause()
	_write_key([] if remove else Motion.sample(clip,stage.selected,time))

func _neutral() -> void:
	_pause()
	_write_key([0,0,0,0,0,0])

func _write_key(v: Array) -> void:
	var linked=not interactions.doc.is_empty() and interactions.kind=="actions"
	if linked and (time==0 or time==clip.frames-1):
		_refresh_pose()
		_message("Linked endpoint • edit frame 0 of the corresponding pose.")
		return
	_remember()
	if not v.is_empty():
		v.resize(6 if stage.selected in ["root","hips"] else 3)
		for i in v.size():
			v[i] = snappedf(v[i],.001)
	Motion.set_key(clip,stage.selected,int(time),v)
	if linked:
		var temp=interactions.current.duplicate(true)
		Graph.store_clip(temp,interactions.scene.role,clip)
		if temp.roles.get(interactions.scene.role,{}).has(stage.selected):
			for t in [0,int(clip.frames)-1]:
				var pose=Graph.clip(interactions.doc,"nodes",temp.from if t==0 else temp.to,interactions.scene.role,interactions.scene.variant)
				var values_at=Motion.sample(pose,stage.selected,0)
				values_at.resize(6 if stage.selected in ["hips","root"] else 3)
				Motion.set_key(clip,stage.selected,t,values_at)
	_refresh()

func _setting(value: Variant, field: String) -> void:
	if field == "frames":
		for rows in clip.tracks.values()+clip.get("props",[]).map(func(p): return p["keys"]):
			if rows[-1][0] >= value:
				frames.set_value_no_signal(clip.frames)
				_message("Delete later keys before shortening the clip.")
				return
	_remember()
	clip[field] = value if field == "loop" else int(value)
	time = minf(time,clip.frames-1)
	_refresh()

func _rename() -> void:
	var new_title := title.text.strip_edges()
	if not new_title:
		title.text = clip.name
	elif new_title != clip.name:
		_remember()
		clip.name = new_title
		_refresh()

func leave_object():
	source_button.hide()
	interactions.close()

func back_to_walk():
	leave_object()
	load_motion(Graph.resolve([],"basic","walk"))
	_playing(true)

func _guard(action: Callable) -> void:
	if interactions.doc.is_empty():
		_rename()
	if clip != saved or interactions.dirty():
		pending = action
		discard.popup_centered()
	else:
		action.call()

func _new() -> void:
	_replace(Motion.empty())

func _replace(data: Dictionary) -> void:
	motion_path=""
	_playing(false)
	time = 0
	clip = data
	props.index = 0
	stage.view(.52)
	prop_toggle.set_pressed_no_signal(clip.has("props"))
	_switch(clip.has("props"))
	saved = data.duplicate(true)
	history.clear()
	future.clear()
	_refresh()

func load_motion(path: String) -> bool:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		_message("Line %d: %s" % [parser.get_error_line(),parser.get_error_message()])
		return false
	if parser.data is Dictionary and parser.data.get("format")==Graph.FORMAT:
		var error:=Graph.validate(parser.data,false)
		if error:
			_message(error)
			return false
		leave_object()
		interactions.open(parser.data,path)
		return true
	var issue := Motion.validate(parser.data)
	if issue:
		_message(issue)
		return false
	_replace(parser.data)
	motion_path=path
	return true

func save_motion(path: String) -> bool:
	if FileAccess.file_exists(path):
		var existing=JSON.parse_string(FileAccess.get_file_as_string(path))
		if existing is Dictionary and existing.get("format")==Graph.FORMAT:
			_message("Choose a different filename. This file holds an interaction graph.")
			return false
	_rename()
	if not write_data(path,Motion.encode(clip)):
		return false
	motion_path=path
	saved = clip.duplicate(true)
	_refresh()
	_message("Saved " + path)
	return true

func write_data(path:String,data:String) -> bool:
	path=Layers.place(path)
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK:
		_message("Could not create folder")
		return false
	var temp := path + ".tmp-" + str(Time.get_ticks_usec())
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file:
		_message("Could not open " + path)
		return false
	file.store_string(data)
	file.flush()
	var ok := file.get_error() == OK and file.get_position() == data.to_utf8_buffer().size()
	file.close()
	if not ok or DirAccess.rename_absolute(temp,path) != OK:
		DirAccess.remove_absolute(temp)
		_message("Write failed: " + path)
		return false
	Layers.use(Layers.project)
	return true

func _browse(writing: bool) -> void:
	_pause()
	_rename()
	chooser.file_mode = FileDialog.FILE_MODE_SAVE_FILE if writing else FileDialog.FILE_MODE_OPEN_FILE
	chooser.current_dir = motion_path.get_base_dir() if motion_path else Graph.root.path_join("default/basic")
	chooser.current_file = (motion_path.get_file() if motion_path else clip.name.validate_filename().to_snake_case()+".caj") if writing else ""
	chooser.popup_centered_ratio(.76)

func _file_selected(path: String) -> void:
	if chooser.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		var resume=resume_after_save
		resume_after_save=false
		if save_motion(path) and resume:pending.call()
	else:
		load_motion(path)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		if is_instance_valid(pathways):pathways.guard(jobs.guard.bind(_quit_studio) if is_instance_valid(jobs) else _quit_studio)
		elif is_instance_valid(jobs):jobs.guard(_quit_studio)
		elif wardrobe.visible:wardrobe.guard(_quit_studio)
		else:_quit_studio()

func _quit_studio():
	if wardrobe.visible:wardrobe.close()
	if designer.dirty:designer.guard(_guard.bind(get_tree().quit))
	else:_guard(get_tree().quit)

func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(jobs) and jobs.visible:
		if event.is_pressed() and event.keycode==KEY_ESCAPE:jobs.guard(jobs.close)
		return
	if is_instance_valid(pathways):
		if event.is_pressed() and event.keycode==KEY_ESCAPE:pathways.guard(pathways.close)
		return
	if wardrobe.visible:
		if wardrobe.clothing.draft and event.is_pressed() and event.ctrl_pressed and event.keycode in [KEY_Z,KEY_Y] and not get_viewport().gui_get_focus_owner() is LineEdit:
			wardrobe.clothing.history(event.keycode==KEY_Y or event.shift_pressed)
		if event.is_pressed() and event.keycode==KEY_ESCAPE:
			if wardrobe.clothing.draft:wardrobe.clothing.cancel()
			else:wardrobe.guard(wardrobe.close)
		return
	if designer.visible:
		if event.is_pressed() and event.keycode==KEY_ESCAPE:designer.guard(designer.close)
		return
	if interactions.testing or landing.visible:
		return
	if event.is_pressed() and not event.is_echo() and not get_viewport().gui_get_focus_owner() is LineEdit:
		match event.keycode:
			KEY_SPACE: _toggle()
			KEY_Z:
				if event.ctrl_pressed:
					_restore(history,future)
			KEY_Y:
				if event.ctrl_pressed:
					_restore(future,history)
			KEY_LEFT: _seek(time-1)
			KEY_RIGHT: _seek(time+1)

func home():
	leave_object()
	demo={}
	_replace(Motion.empty())
	editor.hide()
	if is_instance_valid(jobs):jobs.resume()
	else:landing.show()
	get_window().title="Wayward · Character Studio"

func edit_source():
	leave_object()
	load_motion(source_path)

func motion_node(data):
	var node={"frames":data.frames,"fps":data.fps,"roles":{}}
	Graph.store_clip(node,"guest",data)
	return node

func action_graph(section,id):
	Graph.scan()
	var chain=browser.order()
	var file=Graph.root.path_join(chain[0]+"/studio/"+("movement" if section=="basic" else "prop_"+id)+".caj")
	var d=Graph.fresh("activity_dance")
	d.slots.front.guest=[0,0,0,0]
	var source=Graph.resolve(chain,section,id)
	var data=JSON.parse_string(FileAccess.get_file_as_string(source))
	if FileAccess.file_exists(file):
		d=JSON.parse_string(FileAccess.get_file_as_string(file))
		var error=Graph.validate(d,false)
		if error:
			_message(error)
			return
	elif section=="basic":
		d.nodes["standing"]=motion_node(JSON.parse_string(FileAccess.get_file_as_string(Graph.resolve(chain,"basic","idle"))))
		for k in ["walk","run"]:
			d.nodes[k]=motion_node(JSON.parse_string(FileAccess.get_file_as_string(Graph.resolve(chain,"basic",k))))
			pair(d,"standing",k,k.capitalize(),"Stop")
		var dance=JSON.parse_string(FileAccess.get_file_as_string(Graph.resolve(chain,"object","activity_dance")))
		d.nodes["dancing"]=dance.nodes[dance.start]
		pair(d,"standing","dancing","Start dancing","Stop dancing")
		for k in dance.actions:
			var edge=dance.actions[k]
			edge.from="dancing"
			edge.to="dancing"
			d.actions[k]=edge
	else:
		var holding=motion_node(data)
		holding.label="Holding "+id.capitalize()
		for rows in holding.roles.get("guest",{}).values():
			rows.resize(1)
			rows[0][0]=0
		for prop in holding.get("props",{}).get("guest",[]):
			prop.keys.resize(1)
			prop.keys[0][0]=0
		d.nodes["standing"]=holding
		var use=motion_node(data)
		use.merge({"from":"standing","to":"standing","label":data.name})
		Graph.store_clip(use,"guest",data)
		if not data.loop:
			var end=motion_node(data)
			end.label="Finished"
			for rows in end.roles.get("guest",{}).values():
				rows[0]=rows[-1].duplicate()
				rows.resize(1)
				rows[0][0]=0
			for prop in end.get("props",{}).get("guest",[]):
				prop.keys=[prop.keys[-1].duplicate()]
				prop.keys[0][0]=0
			d.nodes["finished"]=end
			use.to="finished"
			d.actions["reset"]={"frames":24,"roles":{},"from":"finished","to":"standing","label":"Revert"}
		d.actions["use_prop"]=use
	var target="standing" if id=="idle" or section=="prop" else id
	if not d.nodes.has(target):
		d.nodes[target]=motion_node(data)
		pair(d,"standing",target,data.name,"Return")
	d.studio_title=landing.cycle.text if section=="basic" else id.capitalize()
	source_button.show()
	source_path=source
	source_button.text="Edit source clip · "+id.capitalize()
	source_button.tooltip_text=source
	interactions.open(d,file)
	interactions.enter_test()
	if interactions.testing:interactions.idle(target)

func pair(d,a,b,label,back):
	d.actions["start_"+b]={"frames":18,"roles":{},"from":a,"to":b,"label":label}
	d.actions["stop_"+b]={"frames":18,"roles":{},"from":b,"to":a,"label":back}
