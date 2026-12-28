extends PanelContainer
## Individual items and outfit recipes are independent of the preview character.
const Layers=preload("res://layers.gd")
const Stage=preload("res://stage.gd")
const J=preload("res://jewellery.gd")
const Motion=preload("res://motion.gd")
const MODES=["Relaxed","Arms out","Show wrists","Catwalk"]
const ACCENT=Color("79e3c6")
var ui
const Settings=preload("res://piece_settings.gd")
var panels=[Settings.new(),Settings.new(),Settings.new()]
var current_page=0
var reverting=false
var outfits=preload("res://outfit_panel.gd").new()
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
var inspector=VBoxContainer.new()
var heading:Label
var status:Label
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
	ui._label(bar,"WAYWARD   /   CLOTHING",ACCENT,18).size_flags_horizontal=SIZE_EXPAND_FILL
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
	grid.add_theme_constant_override("v_separation",1)
	right.add_child(grid)
	for key in J.SLOTS:
		var b=ui._button(grid,"",request_slot.bind(key))
		b.size_flags_horizontal=SIZE_EXPAND_FILL
		b.custom_minimum_size.y=45
		b.add_theme_font_size_override("font_size",14)
		b.add_theme_color_override("font_pressed_color",ACCENT)
		b.toggle_mode=true
		b.button_group=slots.ears.button_group if slots else ButtonGroup.new()
		slots[key]=b
	var line=ui._row(right)
	heading=ui._label(line,"",ACCENT)
	heading.size_flags_horizontal=SIZE_EXPAND_FILL
	clear_button=ui._button(line,"Remove",func():guard(equip.bind("")))
	list.custom_minimum_size.y=90
	list.auto_height=false
	list.max_columns=2
	list.fixed_column_width=202
	list.add_theme_font_size_override("font_size",15)
	list.item_selected.connect(choose)
	panels[0].sort_bar(right)
	right.add_child(list)
	right.add_child(inspector)
	panels[0].setup(self,0,inspector)
	status=ui._label(right,"",ACCENT,14)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	discard.title="Unsaved item changes"
	discard.ok_button_text="Discard"
	discard.add_button("Overwrite",false,"overwrite")
	discard.add_button("Save as new variant",false,"copy")
	discard.canceled.connect(func():
		clothing.slots[clothing.selected].button_pressed=true
		attached.buttons[attached.selected].button_pressed=true
		if current_page==1:clothing.sync_selection()
		if current_page==2:attached.sync_selection())
	discard.confirmed.connect(func():
		panels[current_page].restore()
		pending.call())
	discard.custom_action.connect(func(id):
		if panels[current_page].save(id=="copy"):
			discard.hide()
			pending.call()
		else:discard.dialog_text="Save failed. Check the item name and local storage.")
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
	panels[1].setup(self,1,clothing.browse)
	panels[2].setup(self,2,attached)
	tabs.tab_changed.connect(change_page)
	walk=ui.designer.walk

func change_page(i):
	if reverting:return
	if i!=current_page and (panels[current_page].dirty or clothing.draft):
		reverting=true
		tabs.current_tab=current_page
		reverting=false
		guard(func():tabs.current_tab=i)
		return
	current_page=i
	frame_view(close_up.button_pressed)

func read_catalogue():
	originals.clear()
	catalogue.clear()
	var path=ui.library+"/clothing/jewellery.json"
	var data=JSON.parse_string(Layers.text(path))
	if not data is Array:return
	for piece in data:
		originals[piece.id]=piece
		catalogue[piece.id]=outfits.book.jewellery(piece,folder)

	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".json"):continue
			var item=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file)))
			if item is Dictionary and item.get("shape","") in originals and item.get("id")==file.get_basename():
				catalogue[item.id]=item

func store_jewel(value,copy):
	value.shape=value.get("shape",value.id)
	if copy:value.id="custom_"+Crypto.new().generate_random_bytes(10).hex_encode()
	var file=ProjectSettings.globalize_path(folder.path_join(value.id+".json"))
	if not ui.write_data(file,JSON.stringify(value)):return false
	catalogue[value.id]=value
	worn[selected]=value.id
	select_slot(selected)
	return true

func guard(action):
	if clothing.draft:
		clothing.guard(guard.bind(action))
		return
	if panels[current_page].dirty:
		slots[selected].button_pressed=true
		sync_list()
		pending=action
		discard.dialog_text="Save changes to this item?"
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
	outfits.book.read(ui.library,"user://wardrobe")
	clothing.open()
	attached.load_local()
	attached.pick(attached.selected)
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
	if panels[current_page].dirty:panels[current_page].apply()
	set_mode(poses.selected)

func request_slot(key):
	if key!=selected:guard(select_slot.bind(key))

func select_slot(key):
	selected=key
	list.clear()
	for item in panels[0].ordered(catalogue.values()):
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
		if catalogue[id].get("shape",id).ends_with("_watch"):
			var other="wrist_R" if selected=="wrist_L" else "wrist_L"
			if catalogue.get(worn.get(other,""),{}).get("shape",worn.get(other,"")).ends_with("_watch"):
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
	draft=item.duplicate(true)
	panels[0].select_piece(item)
	inspector.visible=not draft.is_empty()
	refresh_buttons()
	redraw_piece()

func refresh_buttons():
	for key in slots:
		var caption=catalogue.get(worn.get(key,""),{}).get("name","—")
		slots[key].text=J.SLOTS[key]+"\n"+caption
	slots[selected].button_pressed=true
	clear_button.disabled=draft.is_empty()
	heading.text=J.SLOTS[selected]+("   /   "+draft.name if draft else "")
	status.text="Select a piece to try it on." if not draft else "Save changes the item locally. Fittings are temporary."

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
		preview.yaw=clothing.canvas.page_yaw() if clothing.draft else 0.
		preview.pitch=.04
	elif zoom:
		preview.target=fittings.focus(selected)
		preview.yaw=-1.22 if selected.ends_with("_R") else 1.22 if selected.ends_with("_L") else .27
		preview.pitch=.06
		preview.distance={"face":.52,"ears":.54,"low":.51,"high":.43,"wrist":.32,"ring":.20,"ankle":.36}[selected.get_slice("_",0)]*preview.spec.scale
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
