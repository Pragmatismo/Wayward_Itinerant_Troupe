extends PanelContainer
## Fittings are session-only. Save writes a reusable item's settings, never a person.
const Stage=preload("res://stage.gd")
const J=preload("res://jewellery.gd")
const Motion=preload("res://motion.gd")
const MODES=["Relaxed","Arms out","Show wrists","Catwalk"]
const ACCENT=Color("79e3c6")
var ui
var tabs=TabContainer.new()
var attached=preload("res://attached_clothing.gd").new()
var clothing=preload("res://clothing.gd").new()
var preview=Stage.new()
var fittings=J.new()
var people=OptionButton.new()
var poses=OptionButton.new()
var cycle=Button.new()
var close_up=Button.new()
var list=ItemList.new()
var slots={}
var sliders={}
var swatches={}
var inspector=VBoxContainer.new()
var heading:Label
var status:Label
var save_button:Button
var revert_button:Button
var clear_button:Button
var discard=ConfirmationDialog.new()
var pending:Callable
var folder="user://wardrobe/jewellery"
var originals={}
var catalogue={}
var selected="ears"
var worn={"ears":"large_hoops","low":"pendant","wrist_L":"leather_watch"}
var draft={}
var draft_person={}
var walk={}
var elapsed=0.
var returned_to_designer=false

func build(studio):
	ui=studio
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel=StyleBoxFlat.new()
	panel.bg_color=Color("172129")
	panel.set_content_margin_all(14)
	add_theme_stylebox_override("panel",panel)
	var page=VBoxContainer.new()
	add_child(page)
	var bar=ui._row(page)
	ui._label(bar,"WAYWARD   /   WARDROBE",ACCENT,18).size_flags_horizontal=SIZE_EXPAND_FILL
	ui._button(bar,"Back",func():guard(close))
	var layout=ui._row(page)
	layout.size_flags_vertical=SIZE_EXPAND_FILL
	var left=VBoxContainer.new()
	left.size_flags_horizontal=SIZE_EXPAND_FILL
	layout.add_child(left)
	var controls=ui._row(left)
	ui._label(controls,"Model")
	people.fit_to_longest_item=false
	people.clip_text=true
	people.size_flags_horizontal=SIZE_EXPAND_FILL
	controls.add_child(people)
	people.item_selected.connect(change_body)
	ui._label(controls,"Pose")
	cycle.custom_minimum_size.x=128
	cycle.tooltip_text="Click to cycle through poses and the catwalk"
	ui._button(controls,MODES[0],func():set_mode((poses.selected+1)%MODES.size()),cycle)
	poses.fit_to_longest_item=false
	for caption in MODES:poses.add_item(caption)
	poses.text=""
	poses.item_selected.connect(set_mode)
	controls.add_child(poses)
	preview.size_flags_vertical=SIZE_EXPAND_FILL
	preview.min_distance=.12
	left.add_child(preview)
	var views=ui._row(left)
	for i in 4:
		ui._button(views,["Front","Side","Back","¾"][i],view.bind([0.,PI*.5,PI,.68][i]))
	close_up.toggle_mode=true
	close_up.text="Follow slot"
	close_up.toggled.connect(frame_view)
	views.add_child(close_up)
	ui._label(views,"Right drag to orbit   ·   Wheel to zoom",ui.MUTED,13)
	tabs.custom_minimum_size.x=468
	layout.add_child(tabs)
	var scroll=ScrollContainer.new()
	scroll.name="Jewellery"
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var right=VBoxContainer.new()
	right.size_flags_horizontal=SIZE_EXPAND_FILL
	scroll.add_child(right)
	var grid=GridContainer.new()
	grid.columns=3
	right.add_child(grid)
	for key in J.SLOTS:
		var b=ui._button(grid,"",request_slot.bind(key))
		b.size_flags_horizontal=SIZE_EXPAND_FILL
		b.custom_minimum_size.y=49
		b.add_theme_font_size_override("font_size",14)
		b.add_theme_color_override("font_pressed_color",ACCENT)
		b.toggle_mode=true
		b.button_group=slots.ears.button_group if slots else ButtonGroup.new()
		slots[key]=b
	var line=ui._row(right)
	heading=ui._label(line,"",ACCENT)
	heading.size_flags_horizontal=SIZE_EXPAND_FILL
	clear_button=ui._button(line,"Remove",func():guard(equip.bind("")))
	list.custom_minimum_size.y=128
	list.auto_height=false
	list.max_columns=2
	list.fixed_column_width=202
	list.add_theme_font_size_override("font_size",15)
	list.item_selected.connect(choose)
	right.add_child(list)
	right.add_child(inspector)
	var colours=ui._row(inspector)
	for key in ["metal","accent"]:
		ui._label(colours,"Main" if key=="metal" else "Accent")
		var swatch=ColorPickerButton.new()
		swatch.edit_alpha=false
		swatch.size_flags_horizontal=SIZE_EXPAND_FILL
		swatch.custom_minimum_size.y=30
		swatch.color_changed.connect(func(c):edit(key,c.to_html(false)))
		colours.add_child(swatch)
		swatches[key]=swatch
	for key in J.CONTROLS:
		var info=J.CONTROLS[key]
		var row=ui._row(inspector)
		var label=ui._label(row,"Feminine" if key=="style" else info[0],Color("c9d6da"),14)
		label.custom_minimum_size.x=112
		label.tooltip_text=info[3]
		var slider=HSlider.new()
		slider.size_flags_horizontal=SIZE_EXPAND_FILL
		slider.custom_minimum_size.y=24
		slider.min_value=info[1]
		slider.max_value=info[2]
		slider.step=.01
		slider.tooltip_text=info[3]
		slider.value_changed.connect(func(v):edit(key,snappedf(v,.01)))
		row.add_child(slider)
		if key=="style":ui._label(row,"Masculine",Color("c9d6da"),14)
		var value=ui._label(row,"",ACCENT,14)
		value.custom_minimum_size.x=46
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		sliders[key]=[slider,value]
		if key=="condition":inspector.add_child(HSeparator.new())
	var actions=ui._row(inspector)
	ui._button(actions,"Original",func():load_settings(originals[draft.id]))
	revert_button=ui._button(actions,"Revert",func():load_settings(catalogue[draft.id]))
	save_button=ui._button(actions,"Save item",save_item)
	save_button.size_flags_horizontal=SIZE_EXPAND_FILL
	save_button.tooltip_text="Save these defaults locally for this piece on all characters"
	status=ui._label(right,"",ACCENT,14)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	discard.title="Unsaved jewellery changes"
	discard.ok_button_text="Discard"
	discard.confirmed.connect(func():
		load_settings(catalogue[draft.id])
		pending.call())
	add_child(discard)
	var garments_page=ScrollContainer.new()
	garments_page.name="Base Layer"
	garments_page.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(garments_page)
	garments_page.add_child(clothing)
	clothing.build(self)
	var outer=ScrollContainer.new()
	outer.name="Attached Clothing"
	outer.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(outer)
	outer.add_child(attached)
	attached.build(self)
	tabs.tab_changed.connect(func(_i):frame_view(close_up.button_pressed))
	walk=ui.designer.walk

func read_catalogue():
	originals.clear()
	catalogue.clear()
	var path=ui.library+"/clothing/jewellery.json"
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Array:return
	for piece in data:
		originals[piece.id]=piece
		var item=piece.duplicate()
		var local=folder.path_join(piece.id+".json")
		if FileAccess.file_exists(local):
			var changes=JSON.parse_string(FileAccess.get_file_as_string(local))
			if changes is Dictionary:
				for key in J.CONTROLS:
					if Motion.number(changes.get(key)):
						item[key]=clampf(changes[key],J.CONTROLS[key][1],J.CONTROLS[key][2])
				for key in swatches:
					if changes.get(key) is String and changes[key].is_valid_html_color():
						item[key]=Color(changes[key]).to_html(false)
		catalogue[item.id]=item

func save_item():
	if not draft:return
	var path=ProjectSettings.globalize_path(folder)
	var file=path.path_join(draft.id+".json")
	var changes={}
	for key in sliders.keys()+swatches.keys():changes[key]=draft[key]
	if DirAccess.make_dir_recursive_absolute(path)!=OK:
		status.text="Cannot create local jewellery folder."
		return
	var out=FileAccess.open(file+".tmp",FileAccess.WRITE)
	if not out:
		status.text="Cannot write jewellery settings."
		return
	out.store_string(JSON.stringify(changes,"  ")+"\n")
	out.flush()
	var ok=out.get_error()==OK
	out.close()
	if not ok or DirAccess.rename_absolute(file+".tmp",file)!=OK:
		status.text="Save failed. Previous settings kept."
		return
	catalogue[draft.id]=draft.duplicate()
	refresh_buttons()
	status.text="Saved "+draft.name+" locally for all models."

func dirty():
	return not draft.is_empty() and draft!=catalogue[draft.id]

func guard(action):
	if clothing.draft:
		clothing.guard(guard.bind(action))
		return
	if dirty():
		slots[selected].button_pressed=true
		sync_list()
		pending=action
		discard.dialog_text="Discard changes to "+draft.name+"?"
		discard.popup_centered()
	else:action.call()

func open():
	ui._playing(false)
	returned_to_designer=ui.designer.visible
	draft_person={}
	if returned_to_designer:
		draft_person=ui.designer.d.duplicate(true)
		ui.designer.hide()
	people.clear()
	for i in ui.body.item_count:people.add_item(ui.body.get_item_text(i))
	if draft_person:people.add_item("Current design")
	read_catalogue()
	clothing.open()
	show()
	if not catalogue:
		status.text="Missing clothing/jewellery.json"
		return
	preview.viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	preview.set_detail("high")
	change_body(people.item_count-1 if draft_person else ui.body.selected)
	select_slot(selected)

func close():
	hide()
	preview.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if returned_to_designer:ui.designer.show()
	draft_person={}

func change_body(i):
	people.select(i)
	var data=draft_person if i>=ui.body.item_count else ui.design_at(i)
	var model=data.model if data else ["mara","leo"][i]
	# Even default models need the neutral coordinates written by Appearance.
	if not data:data=Stage.Appearance.preset(model)
	var unsaved=i>=ui.body.item_count
	var error=preview.load_body(ui.library+"/characters/"+model+".json",{} if unsaved else data)
	if error:
		status.text=error
		return
	if unsaved:Stage.Appearance.apply(preview,data)
	fittings.fit(preview,data)
	for key in worn:
		var item=catalogue.get(worn[key],{})
		if draft and draft.id==worn[key]:item=draft
		fittings.wear(key,item)
	attached.fit(data)
	clothing.fit()
	set_mode(poses.selected)

func request_slot(key):
	if key!=selected:guard(select_slot.bind(key))

func select_slot(key):
	selected=key
	list.clear()
	for item in catalogue.values():
		if item.slot==key.get_slice("_",0):
			var i=list.add_item(item.name)
			list.set_item_metadata(i,item.id)
			list.set_item_tooltip(i,item.name)
	equip(worn.get(selected,""))

func choose(i):
	var id=list.get_item_metadata(i)
	if id!=worn.get(selected,""):guard(equip.bind(id))

func equip(id):
	if id=="":
		worn.erase(selected)
		fittings.wear(selected,{})
	else:
		if id.ends_with("_watch"):
			var other="wrist_R" if selected=="wrist_L" else "wrist_L"
			if worn.get(other,"").ends_with("_watch"):
				worn.erase(other)
				fittings.wear(other,{})
		worn[selected]=id
	sync_list()
	load_settings(catalogue.get(id,{}))
	if close_up.button_pressed:frame_view(true)

func sync_list():
	list.deselect_all()
	for i in list.item_count:
		if list.get_item_metadata(i)==worn.get(selected,""):
			list.select(i)
			list.ensure_current_is_visible()

func load_settings(item):
	draft=item.duplicate()
	inspector.visible=not draft.is_empty()
	for key in sliders:
		if draft:
			sliders[key][0].set_value_no_signal(draft[key])
			sliders[key][1].text="%.2f"%draft[key]
	for key in swatches:
		if draft:swatches[key].color=Color(draft[key])
	refresh_buttons()
	redraw_piece()

func refresh_buttons():
	for key in slots:
		var caption=catalogue.get(worn.get(key,""),{}).get("name","—")
		slots[key].text=J.SLOTS[key]+"\n"+caption
	slots[selected].button_pressed=true
	clear_button.disabled=draft.is_empty()
	save_button.disabled=not dirty()
	revert_button.disabled=not dirty()
	heading.text=J.SLOTS[selected]+("   /   "+draft.name if draft else "")
	status.text="Select a piece to try it on." if not draft else "Save changes the item locally. Fittings are temporary."
	if dirty():status.text="Unsaved changes to "+draft.name

func edit(key,v):
	draft[key]=v
	if sliders.has(key):sliders[key][1].text="%.2f"%v
	refresh_buttons()
	if not key in ["style","smartness","frequency"]:redraw_piece()

func redraw_piece():
	for key in worn:
		if draft and worn[key]==draft.id:fittings.wear(key,draft)

func view(angle):
	close_up.set_pressed_no_signal(false)
	preview.view(angle)
	frame_view(false)

func frame_view(zoom):
	if not preview.rig:return
	if zoom and tabs.current_tab!=0:
		var panel=attached if tabs.current_tab==2 else clothing
		preview.target=panel.focus()
		preview.distance=panel.distance()
		preview.yaw=PI*clothing.canvas.side if clothing.draft else 0.
		preview.pitch=.04
	elif zoom:
		preview.target=fittings.focus(selected)
		preview.yaw=-1.22 if selected.ends_with("_R") else 1.22 if selected.ends_with("_L") else .27
		preview.pitch=.06
		preview.distance={"ears":.54,"low":.51,"high":.43,"wrist":.32,"ring":.20,"ankle":.36}[selected.get_slice("_",0)]*preview.spec.scale
	else:
		preview.target=Vector3.UP*preview.spec.height_m*.50
		preview.distance=preview.spec.height_m*1.82
		preview.pitch=.05
		if poses.selected==3:preview.distance+=1.22*preview.spec.scale
	preview._update_camera()

func set_mode(i):
	clothing.painter.invalidate()
	poses.select(i)
	poses.text=""
	cycle.text=MODES[i]
	elapsed=0.
	preview.origin.transform=Transform3D.IDENTITY
	if i==3:
		advance(0.)
	else:
		var pose=Motion.empty()
		for side in ["L","R"]:
			var s=1 if side=="L" else -1
			pose.tracks["upper_arm_"+side]=[[0,[0,0,-24][i],0,s*[-4,48,14][i]]]
			pose.tracks["forearm_"+side]=[[0,[-5,-6,-52][i],s*[0,0,50][i],s*[0,0,-12][i]]]
		preview.pose(pose,0)
		fittings.follow()
	frame_view(close_up.button_pressed)

func advance(dt):
	if clothing.painter.active:return
	clothing.painter.dirty=true
	elapsed=fmod(elapsed+dt,6.)
	var t=fmod(elapsed,3.)
	var side=1. if elapsed<3. else -1.
	var turn=smoothstep(2.,3.,t)
	var angle=(0. if side>0 else PI)+PI*turn
	var z=1.08*(minf(t,2.)-1.)*side
	preview.origin.position=Vector3(0,0,z*preview.spec.scale)
	preview.origin.rotation.y=angle
	preview.pose(walk,fmod(elapsed*walk.fps,walk.frames))
	fittings.follow()
	if close_up.button_pressed:
		match tabs.current_tab:
			0:preview.target=fittings.focus(selected)
			1:preview.target=clothing.focus()
			2:preview.target=attached.focus()
		preview._update_camera()

func _process(dt):
	if visible and poses.selected==3 and preview.rig:advance(dt)
