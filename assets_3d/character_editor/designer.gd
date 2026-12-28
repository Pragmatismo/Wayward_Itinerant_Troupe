extends PanelContainer
const Layers=preload("res://layers.gd")
const Stage=preload("res://stage.gd")
const A=preload("res://appearance.gd")
const ACCENT=Color("79e3c6")
const People=preload("res://people_library.gd")
const Access=preload("res://personal_wardrobe.gd")
var tale=preload("res://story_panel.gd").new()
# The whole file, and which state of them d is showing.
var base={}
var state=""
var what=""
var project_label=Label.new()
var access=Access.new()
var kind="Unique"
var ranges={}
var shuffle=[]
var random_switches={}
var hair_panel=preload("res://hair_panel.gd").new()
var frames={}
var scope=""
var traits=preload("res://personality_panel.gd").new()
var selector=Button.new()
var model_choice="mara"
var manual_ink=VBoxContainer.new()
var random_ink=preload("res://region_panel.gd").new()
var chooser=ConfirmationDialog.new()
var chooser_tabs=TabContainer.new()
var collections=[]
var kind_label:Label
var reroll:Button
var to_project:Button
var current_path=""
var ui
var preview=Stage.new()
var collection=ItemList.new()
var tabs=TabContainer.new()
var title=LineEdit.new()
var family=OptionButton.new()
var hairstyle=OptionButton.new()
var cut_name:Button
var delete_button:Button
var delete_dialog=ConfirmationDialog.new()
var delete_path=""
var png_dialog=FileDialog.new()
var png_choice=ConfirmationDialog.new()
var local_folder=A.PNG.LOCAL
var png_pending={}
var custom_stamp={}
var status=Label.new()
var height_info=Label.new()
var designs=ItemList.new()
var placed=ItemList.new()
var ink_tools=VBoxContainer.new()
var ink_color=ColorPickerButton.new()
var skin_color=ColorPickerButton.new()
var hair_color=ColorPickerButton.new()
var eye_color=ColorPickerButton.new()
var looks_box=VBoxContainer.new()
var looks_bars={}
var d={}
var inputs={}
var placement={"size":.092,"angle":0.,"opacity":.85}
var pick_mesh=TriangleMesh.new()
var rest=PackedVector3Array()
var faces=PackedVector3Array()
var hair_faces=PackedByteArray()
var pending=0.
var walking=CheckButton.new()
var walk={}
var time=0.
var hover={}
var moving=-1
var last_saved=""
var selected_stamp=0
var dirty=false
var confirm=ConfirmationDialog.new()
var next_action:Callable

func row(parent):
	return ui._row(parent)

func button(parent,caption,cb):
	return ui._button(parent,caption,cb)

func label(parent,caption):
	return ui._label(parent,caption,ACCENT,14)

func page(caption):
	var scroll=ScrollContainer.new()
	scroll.name=caption
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var box=VBoxContainer.new()
	box.size_flags_horizontal=SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",6)
	scroll.add_child(box)
	return box

func slider(parent,key,caption,lo,hi,step):
	var line=row(parent)
	var text=ui._label(line,caption,Color("c9d6da"),14)
	text.custom_minimum_size.x=104
	var field=preload("res://clamp_slider.gd").new()
	field.size_flags_horizontal=SIZE_EXPAND_FILL
	line.add_child(field)
	field.setup(lo,hi,step,placement.get(key,lo),[],false)
	inputs[key]=[field.bar,field]
	field.edited.connect(func(v,limits):
		if placement.has(key):
			placement[key]=snappedf(v,step)
			refresh_ink()
		else:
			if limits:ranges[key]=limits
			else:ranges.erase(key)
			d[key]=clampf(v,lo,hi)
			if frames:
				for model in targets():
					var frame=frames[model]
					if limits:frame.ranges[key]=limits.duplicate()
					else:frame.ranges.erase(key)
					frame.values[key]=d[key]
				show_intervals(key)
			dirty=true
			if key in A.DETAILS:update_tints()
			else:pending=.13)

func random_option(parent,key):
	var box=CheckBox.new()
	box.text="Shuffle "+key
	box.tooltip_text="Randomise "+key+" on each roll"
	box.toggled.connect(func(on):
		if key!="model":
			for model in targets():frames[model].random[key]=on
		elif on:shuffle.append(key)
		else:
			shuffle.erase(key)
			model_choice=d.model
		dirty=true)
	parent.add_child(box)
	random_switches[key]=box

func palette(parent,key,colors,picker):
	label(parent,key.to_upper()+" COLOUR")
	var strip=row(parent)
	strip.add_theme_constant_override("separation",4)
	picker.edit_alpha=false
	picker.custom_minimum_size=Vector2(48,30)
	strip.add_child(picker)
	var change=func(c):
		picker.color=c
		if key=="ink":refresh_ink()
		else:
			store_value(key,c.to_html(false))
			if key=="skin" and frames:random_switches.skin.button_pressed=false
			if key=="hair" and frames:
				for name in People.HAIR_PALETTES:
					if name!="Fixed":hair_panel.set_weight(0,"palette",name)
			d[key]=c.to_html(false)
			dirty=true
			update_tints()
	picker.color_changed.connect(change)
	for code in colors:
		var b=Button.new()
		b.custom_minimum_size=Vector2(21 if colors.size()>8 else 25,28)
		b.tooltip_text="#"+code
		var tile=StyleBoxFlat.new()
		tile.bg_color=Color(code)
		tile.set_corner_radius_all(5)
		b.add_theme_stylebox_override("normal",tile)
		b.add_theme_stylebox_override("hover",tile)
		b.pressed.connect(change.bind(Color(code)))
		strip.add_child(b)

func build(studio):
	ui=studio
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel=StyleBoxFlat.new()
	panel.bg_color=Color("172129")
	panel.set_content_margin_all(14)
	add_theme_stylebox_override("panel",panel)
	var content=VBoxContainer.new()
	add_child(content)
	var top=row(content)
	label(top,"PEOPLE")
	button(top,"Open…",open_picker)
	var create=MenuButton.new()
	create.text="New  ▾"
	top.add_child(create)
	for k in People.KINDS:create.get_popup().add_item(k)
	create.get_popup().index_pressed.connect(func(i):guard(new_person.bind(People.KINDS[i])))
	kind_label=label(top,"Unique")
	top.add_child(project_label)
	project_label.modulate=ui.MUTED
	to_project=button(top,"Copy to project",func():save(true))
	to_project.tooltip_text="Makes this project its own copy. The one in the library stays as it is."
	title.placeholder_text="Character name"
	title.max_length=32
	title.size_flags_horizontal=SIZE_EXPAND_FILL
	title.text_changed.connect(func(_v):dirty=true)
	top.add_child(title)
	var center=CenterContainer.new()
	center.size_flags_horizontal=SIZE_EXPAND_FILL
	top.add_child(center)
	var tools=row(center)
	ui._button(tools,"Both",func():select_scope({"":"mara","mara":"leo","leo":""}[scope]),selector)
	selector.custom_minimum_size.x=92
	selector.tooltip_text="Cycle between Both, Female and Male"
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		selector.add_theme_color_override(state,Color("13232c"))
	reroll=button(tools,"Test roll",generate)
	reroll.icon=dice()
	var frame=StyleBoxFlat.new()
	frame.set_border_width_all(2)
	frame.border_color=ACCENT
	frame.bg_color=Color("204744")
	frame.set_corner_radius_all(7)
	frame.set_content_margin_all(8)
	reroll.add_theme_stylebox_override("normal",frame)
	var active=frame.duplicate()
	active.bg_color=Color("34645d")
	reroll.add_theme_stylebox_override("hover",active)
	button(top,"Save",save.bind(false))
	button(top,"Save copy",save)
	button(top,"Back to Studio",func():guard(close))
	var layout=row(content)
	layout.size_flags_vertical=SIZE_EXPAND_FILL
	chooser.title="Open a person or template"
	chooser.ok_button_text="Open"
	add_child(chooser)
	var holder=VBoxContainer.new()
	chooser.add_child(holder)
	holder.add_child(chooser_tabs)
	chooser_tabs.custom_minimum_size=Vector2(450,330)
	for key in People.KINDS:
		var items=collection if key=="Unique" else ItemList.new()
		items.name=key
		collections.append(items)
		chooser_tabs.add_child(items)
		items.item_activated.connect(func(_i):open_choice())
	chooser.confirmed.connect(open_choice)
	delete_button=button(holder,"Delete selected character…",request_delete)
	chooser_tabs.tab_changed.connect(func(i):delete_button.visible=i==0)
	delete_dialog.title="Delete base character?"
	delete_dialog.ok_button_text="Delete"
	delete_dialog.confirmed.connect(delete_selected)
	delete_dialog.canceled.connect(func():delete_path="")
	add_child(delete_dialog)
	var middle=VBoxContainer.new()
	middle.custom_minimum_size.x=352
	layout.add_child(middle)
	var views=row(middle)
	views.add_theme_constant_override("separation",2)
	for i in 4:button(views,["Front","Side","Back","¾"][i],preview.view.bind([0.,PI/2,PI,.68][i]))
	button(views,"Face",preview.face_view)
	walking.text="Walk"
	views.add_child(walking)
	walking.toggled.connect(func(on):
		if not on:
			preview.rig.reset_bone_poses()
			access.jewels.follow())
	middle.add_child(preview)
	preview.size_flags_vertical=SIZE_EXPAND_FILL
	preview.gui_input.connect(pick_input)
	preview.mouse_exited.connect(clear_hover)
	ui._label(middle,"Right drag orbit   ·   Middle pan   ·   Wheel zoom",Color("acc1c8"),13)
	var right=VBoxContainer.new()
	right.size_flags_horizontal=SIZE_EXPAND_FILL
	layout.add_child(right)
	middle.add_child(height_info)
	tale.bar_for(self,right)
	right.add_child(tabs)
	tabs.size_flags_vertical=SIZE_EXPAND_FILL
	var body=page("Body")
	family.add_item("Female")
	family.add_item("Male")
	family.item_selected.connect(func(i):
		d.model=["mara","leo"][i]
		model_choice=d.model
		dirty=true
		if frames:select_scope(scope)
		else:refresh_model())
	var model_row=row(body)
	family.size_flags_horizontal=SIZE_EXPAND_FILL
	model_row.add_child(family)
	random_option(model_row,"model")
	slider(body,"height","Height scale",.96,1.04,.005)
	label(body,"PROPORTIONS")
	for key in A.CONTROLS:
		if key=="jaw":label(body,"FACE")
		var caption={"chest":"Chest size","butt":"Butt size","hands":"Hand size","feet":"Foot length"}.get(key,key.capitalize())
		slider(body,key,caption,-1.,A.maximum(key),.01)
	var skin=page("Skin")
	palette(skin,"skin",A.SKINS,skin_color)
	var skin_options=row(skin)
	random_option(skin_options,"skin")
	random_option(skin_options,"pattern")
	label(skin,"SHADING AND MARKS")
	for key in ["variation","freckles","marks"]:slider(skin,key,"Moles" if key=="marks" else key.capitalize(),0.,1.,.01)
	skin.add_child(looks_box)
	build_looks()
	button(skin,"Shuffle markings",func():
		d.pattern=randi_range(1,9999)
		store_value("pattern",d.pattern)
		dirty=true
		update_tints())
	label(skin,"BODY HAIR  ·  DENSITY")
	for key in A.REGIONS:
		slider(skin,key,{"arm_hair":"Arms","leg_hair":"Legs","chest_hair":"Chest","belly_hair":"Belly","pubic_hair":"Pubic"}[key],0.,1.,.01)
	var hair=page("Hair")
	palette(hair,"hair",A.HAIR,hair_color)

	var cuts=row(hair)
	cut_name=button(cuts,"",func():choose_cut((hairstyle.selected+1)%A.Cuts.STYLES.size()))
	cut_name.tooltip_text="Next hairstyle"
	cut_name.size_flags_horizontal=SIZE_EXPAND_FILL
	for cut in A.Cuts.STYLES:hairstyle.add_item(cut)
	hairstyle.fit_to_longest_item=false
	hairstyle.clip_text=true
	hairstyle.custom_minimum_size.x=40
	hairstyle.tooltip_text="Choose hairstyle"
	hairstyle.item_selected.connect(choose_cut)
	cuts.add_child(hairstyle)
	cuts.name="FixedCut"
	hair.add_child(hair_panel)
	hair_panel.build(self)
	var ink_page=page("Tattoos")
	ink_page.add_child(manual_ink)
	ink_page.add_child(random_ink)
	random_ink.build(self)
	var tattoo=manual_ink
	label(tattoo,"CHOOSE A DESIGN")
	designs.custom_minimum_size.y=142
	designs.fixed_icon_size=Vector2i(34,34)
	designs.max_columns=2
	designs.fixed_column_width=136
	for i in A.STAMPS.size():
		var icon=AtlasTexture.new()
		icon.atlas=A.sheet()
		icon.region=Rect2(i*192,0,192,192)
		designs.add_item(A.STAMPS[i],icon)
	load_pngs(ui.library.path_join("characters/tattoos"))
	load_pngs(local_folder)
	designs.select(0)
	designs.item_selected.connect(select_stamp)
	tattoo.add_child(designs)
	button(tattoo,"Import PNG…",func():png_dialog.popup_centered_ratio(.8))
	png_dialog.access=FileDialog.ACCESS_FILESYSTEM
	png_dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	png_dialog.filters=PackedStringArray(["*.png ; Transparent PNG"])
	png_dialog.file_selected.connect(begin_png)
	add_child(png_dialog)
	png_choice.title="Import tattoo"
	png_choice.ok_button_text="Use once"
	png_choice.add_button("Add to collection",true,"keep")
	png_choice.confirmed.connect(accept_png.bind(false))
	png_choice.custom_action.connect(func(_id):accept_png(true))
	png_choice.canceled.connect(func():png_pending={})
	add_child(png_choice)
	ink_color.color=Color("182534")
	tattoo.add_child(ink_tools)
	palette(ink_tools,"ink",["182534","111216","722138","194c52","364998","815025"],ink_color)
	slider(tattoo,"size","Width (m)",.02,.25,.002)
	slider(tattoo,"angle","Rotation (°)",-180,180,1)
	slider(tattoo,"opacity","Opacity",.1,1.,.01)
	label(tattoo,"PLACED TATTOOS")
	placed.custom_minimum_size.y=108
	placed.size_flags_vertical=SIZE_EXPAND_FILL
	tattoo.add_child(placed)
	var edit=row(tattoo)
	button(edit,"Move / edit",edit_stamp)
	button(edit,"Remove",remove_stamp)
	button(edit,"Cancel",cancel_move)
	var clothes=page("Wardrobe")
	clothes.add_child(access)
	access.size_flags_vertical=SIZE_EXPAND_FILL
	access.build(self)
	traits.build(self,skin)
	tale.build()
	tabs.tab_changed.connect(func(i):
		cancel_move()
		access.clear()
		walking.disabled=i==3
		if i==3:
			walking.button_pressed=false
			rebuild_pick()
			status.text="Drag to paint allowed areas. Right drag to orbit." if kind!="Unique" else "Hover to preview and click to place. Select a placed tattoo to move or remove it."
		else:
			preview.set_detail("high" if i==4 else "auto")
			status.text=""
			if i==4:
				access.refresh()
				access.try_on())
	content.add_child(status)
	status.clip_text=true
	status.add_theme_color_override("font_color",ACCENT)
	add_child(confirm)
	confirm.title="People"
	confirm.dialog_text="You have unsaved changes"
	confirm.cancel_button_text="Cancel"
	confirm.add_button("Discard",false,"discard")
	confirm.custom_action.connect(func(_id):
		confirm.hide()
		next_action.call())
	confirm.ok_button_text="Save"
	confirm.confirmed.connect(func():
		if save(false):next_action.call())
	walk=JSON.parse_string(Layers.text(ui.library+"/animations/default/basic/walk.caj"))

func dice():
	var img=Image.create(42,20,false,Image.FORMAT_RGBA8)
	for i in 2:
		var p=Vector2i(1+i*22,1)
		img.fill_rect(Rect2i(p,Vector2i(18,18)),ACCENT)
		for dot in [Vector2i(3,3),Vector2i(12,12),Vector2i(8,8)]+([Vector2i(12,3),Vector2i(3,12)] if i else []):
			img.fill_rect(Rect2i(p+dot,Vector2i(3,3)),Color("132327"))
	return ImageTexture.create_from_image(img)

func add_png(stamp):
	for i in range(A.STAMPS.size(),designs.item_count):
		if designs.get_item_metadata(i).png==stamp.png:return i
	var icon=ImageTexture.create_from_image(A.PNG.unpack(stamp.png))
	var i=designs.add_item(stamp.design,icon)
	designs.set_item_metadata(i,stamp)
	designs.set_item_tooltip(i,stamp.design+" · Original PNG colours")
	return i

func load_pngs(folder):
	if not DirAccess.dir_exists_absolute(folder):return
	for file in DirAccess.get_files_at(folder):
		if file.get_extension().to_lower()!="png":continue
		var stamp=A.PNG.read(folder.path_join(file))
		if stamp:add_png(stamp)

func begin_png(path):
	png_pending=A.PNG.read(path)
	if not png_pending:
		status.text="Choose a transparent PNG with visible artwork (up to 24 MP, 8192 px per side and 32 MB)."
		return
	png_choice.dialog_text="Use “"+png_pending.design.left(32)+"” for one placement or keep it on this computer?\nPlaced tattoos are saved with the character."
	png_choice.popup_centered()

func accept_png(keep):
	png_choice.hide()
	if not png_pending:return
	if keep:
		if not A.PNG.persist(png_pending,local_folder):
			status.text="Could not save the tattoo locally."
			return
		select_stamp(add_png(png_pending))
	else:select_stamp(-1,png_pending)
	png_pending={}

func select_stamp(i,once={}):
	selected_stamp=i
	if i<0:
		custom_stamp=once
		designs.deselect_all()
	else:
		designs.select(i)
		designs.ensure_current_is_visible()
		custom_stamp=designs.get_item_metadata(i) if i>=A.STAMPS.size() else {}
	ink_tools.visible=custom_stamp.is_empty()
	status.text=custom_stamp.design+"  ·  Original PNG colours. Click to place." if custom_stamp else "Hover to preview and click to place."
	refresh_ink()

func guard(cb):
	if dirty:
		next_action=cb
		confirm.popup_centered()
	else:cb.call()

func open_picker():
	relist()
	chooser_tabs.current_tab=People.KINDS.find(kind)
	chooser.popup_centered()

func open_choice():
	var i=chooser_tabs.current_tab
	var items=collections[i]
	if not items.is_anything_selected():return
	var index=items.get_selected_items()[0]
	chooser.hide()
	if i==0:load_selected()
	else:guard(load_template.bind(items.get_item_metadata(index)))

func new_person(key):
	var data=A.random_adult()
	if key=="Unique":
		set_unique(data)
		return
	var bounds={}
	for k in A.CONTROLS:bounds[k]=[-1.,A.maximum(k)]
	for k in A.DETAILS:bounds[k]=[0.,1.]
	bounds.height=[.96,1.04]
	load_template(["",{"kind":key,"body":data,"ranges":bounds,"shuffle":random_switches.keys()+["hairstyle"],"hair_mode":"Natural"}])

func targets():
	return [scope] if scope else People.FRAMES

# Age, make-up, stubble and eyes. Left alone they follow the rest of the person. Groups
# leave them alone, because the hotel gives everybody it rolls a face to match their age.
func build_looks():
	label(looks_box,"LOOKS")
	for key in A.OPTIONAL:
		var line=row(looks_box)
		label(line,{"age":"Age","makeup":"Make-up","beard":"Stubble"}[key]).custom_minimum_size.x=104
		var bar=HSlider.new()
		bar.max_value=1.
		bar.step=.01
		bar.size_flags_horizontal=SIZE_EXPAND_FILL
		bar.size_flags_vertical=SIZE_SHRINK_CENTER
		line.add_child(bar)
		looks_bars[key]=bar
		bar.value_changed.connect(func(v):
			d[key]=v
			dirty=true
			update_tints())
	palette(looks_box,"eyes",A.EYES.values(),eye_color)
	button(looks_box,"Let these follow the person",func():
		for key in A.OPTIONAL+["eyes"]:d.erase(key)
		dirty=true
		update_tints()
		sync_looks())

func sync_looks():
	looks_box.visible=frames.is_empty()
	var own=A.looks(d)
	for key in looks_bars:looks_bars[key].set_value_no_signal(own[key])
	eye_color.color=Color(own.eyes)

func store_value(key,value):
	for model in targets():
		if frames:frames[model].values[key]=value

func bounds(model,key):
	var f=frames[model]
	var v=f.values[key]
	return f.ranges.get(key,[v,v])

func show_intervals(key):
	var field=inputs[key][1]
	field.scope=scope
	field.intervals=[bounds("mara",key),bounds("leo",key)] if frames else []
	field.track.queue_redraw()

func sync_controls():
	sync_looks()
	if frames:
		ranges={}
		for key in People.KEYS:
			var a=bounds(targets()[0],key)
			var b=bounds(targets()[-1],key)
			if frames[targets()[0]].ranges.has(key) or frames[targets()[-1]].ranges.has(key) or a!=b:
				ranges[key]=[minf(a[0],b[0]),maxf(a[1],b[1])]
	for key in People.KEYS:
		show_intervals(key)
		inputs[key][1].reset(d[key],ranges.get(key,[]),not frames.is_empty())
	for key in random_switches:
		var box=random_switches[key]
		box.visible=not frames.is_empty()
		if frames:
			box.disabled=key=="model" and scope!=""
			box.set_pressed_no_signal(key in shuffle if key=="model" else frames[d.model].random[key])
	selector.visible=not frames.is_empty()
	selector.text={"":"Both","mara":"Female","leo":"Male"}[scope]
	var colours=preload("res://clamp_slider.gd")
	var tint={"":colours.TEAL,"mara":colours.PINK,"leo":colours.BLUE}[scope]
	for state in ["normal","hover","pressed","hover_pressed"]:
		var style=StyleBoxFlat.new()
		style.set_corner_radius_all(6)
		style.bg_color=tint if state=="normal" else tint.lightened(.18)
		selector.add_theme_stylebox_override(state,style)
	family.disabled=scope!=""
	traits.refresh()
	hair_panel.refresh()

func select_scope(mode):
	scope=mode
	if mode:d.model=mode
	elif "model" not in shuffle:d.model=model_choice
	family.select(int(d.model=="leo"))
	var frame=frames[d.model]
	for key in frame.values:
		d[key]=frame.values[key]
		if frame.ranges.has(key):
			var limits=frame.ranges[key]
			d[key]=clampf(d[key],limits[0],limits[1])
	skin_color.color=Color(d.skin)
	hair_color.color=Color(d.hair)
	show_cut(A.Cuts.STYLES.find(d.hairstyle))
	sync_controls()
	if tabs.current_tab==4:access.refresh()
	refresh_model()

func set_unique(data,path=""):
	traits.limits={}
	scope=""
	frames={}
	kind="Unique"
	current_path=path
	ranges={}
	shuffle=[]
	base=data.duplicate(true)
	A.defaults(base)
	state=""
	what=""
	load_design(People.as_state(base))

# --- States -----------------------------------------------------------------

# The file as it would be saved now.
func whole()->Dictionary:
	d.name=title.text.strip_edges()
	d.wardrobe=access.rules.duplicate(true)
	var out
	if not state:
		out=d.duplicate(true)
		for key in ["states","state"]:if base.has(key):out[key]=base[key].duplicate(true) if base[key] is Dictionary else base[key]
	else:
		out=base.duplicate(true)
		out.name=d.name
		var part=People.changes(People.as_state(base),d)
		if what:part.what=what
		out.states[state]=part
	return out

func switch_state(to:String):
	var edited:bool=dirty
	if moving>=0:cancel_move()
	base=whole()
	state=to
	what=base.get("states",{}).get(to,{}).get("what","") if to else ""
	load_design(People.as_state(base,to))
	dirty=edited

func add_state(to:String):
	if not to:return
	if base.get("states",{}).has(to):
		status.text="They already have a state called "+to
		return
	base=whole()
	if not base.get("states") is Dictionary:base.states={}
	# Starts out the same as whatever is on screen.
	var now=People.changes(People.as_state(base),d) if state else {}
	base.states[to]=now
	state=to
	what=""
	load_design(People.as_state(base,to))
	dirty=true
	status.text="Change anything on any page. Only the differences are kept."

func drop_state():
	if not state:return
	var gone=state
	base.states.erase(gone)
	if base.get("state","")==gone:base.erase("state")
	base.name=title.text.strip_edges()
	state=""
	what=""
	load_design(People.as_state(base))
	dirty=true
	status.text="Removed "+gone+". Save to keep it that way."

func load_template(entry):
	current_path=entry[0]
	var spec=entry[1]
	kind=spec.kind
	scope=""
	frames=People.profiles(spec)
	traits.limits=traits.T.ranges(spec)
	model_choice=spec.body.model
	shuffle=["model"] if "model" in spec.get("shuffle",[]) else []
	random_ink.load_rules(spec.get("tattoo_rules",{}))
	load_design(spec.body.duplicate(true))

func generate():
	if moving>=0:
		status.text="Finish moving the tattoo first."
		return
	if kind=="Unique":
		guard(roll)
		return
	var modified=dirty
	d.name=title.text
	d.wardrobe=access.rules
	var view=[preview.yaw,preview.pitch,preview.distance,preview.target]
	var base=d.duplicate(true)
	base.model=model_choice
	load_design(People.sample({"body":base,"ranges":ranges,"shuffle":shuffle,"trait_ranges":traits.limits,"frames":frames},ui.library,random_ink.zones,scope))
	preview.yaw=view[0]
	preview.pitch=view[1]
	preview.distance=view[2]
	preview.target=view[3]
	preview._update_camera()
	dirty=modified

func open():
	ui._pause()
	show()
	if FileAccess.file_exists(ui.library+"/clothing/painted.json"):ui.landing.refresh_clothes()
	access.data=Access.catalogue(ui.landing.outfit)
	access.fabric.textures.clear()
	tabs.current_tab=0
	relist()
	if ui.body.selected>=2:
		set_unique(ui.saved_people[ui.body.selected-2],ui.saved_paths[ui.body.selected-2])
		collection.select(ui.body.selected-2)
	else:set_unique(A.preset(["mara","leo"][ui.body.selected]))

func close():
	access.clear()
	if FileAccess.file_exists(ui.library+"/characters/mara.json"):
		var menu=ui.landing
		for index in menu.entries.size():
			var path=ui.saved_paths[index] if index<ui.saved_paths.size() else menu.entries[index][3]
			if current_path and current_path==path:
				menu.select(index)
				break
	walking.button_pressed=false
	hide()
	clear_hover()
	d={}
	dirty=false
	preview.hide()
	preview.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func show_cut(i):
	hairstyle.select(i)
	hairstyle.text=""
	cut_name.text=A.Cuts.STYLES[i]

func choose_cut(i):
	show_cut(i)
	d.hairstyle=A.Cuts.STYLES[i]
	store_value("hairstyle",d.hairstyle)
	hair_panel.refresh()
	dirty=true
	refresh_model()

func request_delete():
	if not collection.is_anything_selected():return
	var i=collection.get_selected_items()[0]
	delete_path=ui.saved_paths[i]
	delete_dialog.dialog_text="Permanently delete “%s” for good?\n%s"%[ui.saved_people[i].name,delete_path.trim_prefix(Layers.root().get_base_dir()+"/")]
	delete_dialog.popup_centered()

func delete_selected():
	var path=delete_path
	delete_path=""
	var i=ui.saved_paths.find(path)
	if i<0:return
	var current=JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not A.valid(current) or current!=ui.saved_people[i]:
		status.text="The file changed. Check the refreshed collection before deleting."
	elif DirAccess.remove_absolute(path)!=OK:
		status.text="Could not delete "+path.get_file()
		return
	else:
		if path==last_saved:last_saved=""
		if path==current_path:current_path=""
		status.text="Deleted "+ui.saved_people[i].name+". The current preview is still available."
	ui.reload_people()
	relist()
	if collection.item_count:collection.select(mini(i,collection.item_count-1))

func relist():
	for items in collections:items.clear()
	for entry in People.templates(ui.library):
		var items=collections[People.KINDS.find(entry[1].kind)]
		var index=items.add_item(entry[1].body.name)
		items.set_item_metadata(index,entry)
		if index==0 or entry[0]==current_path:items.select(index)
	for i in ui.saved_people.size():collection.add_item(ui.saved_people[i].name+("" if not Layers.project else "   ·   "+(Layers.project.get_file() if ui.saved_paths[i].begins_with(Layers.project+"/") else "library")))
	delete_button.disabled=collection.item_count==0
	if collection.item_count:collection.select(maxi(0,ui.saved_paths.find(current_path)))

func use_selected():
	if collection.is_anything_selected():
		var i=collection.get_selected_items()[0]
		close()
		ui._change_body(i+2)

func load_selected():
	if collection.is_anything_selected():
		var design=ui.saved_people[collection.get_selected_items()[0]].duplicate(true)
		guard(set_unique.bind(design,ui.saved_paths[collection.get_selected_items()[0]]))

func roll():
	var data=A.random_adult()
	data.animation_styles=d.get("animation_styles",[]).duplicate()
	data.wardrobe=access.rules.duplicate(true)
	set_unique(data)
	status.text="New adult generated. Give them a name to keep this version."

func load_design(data):
	A.defaults(data)
	kind_label.text=kind
	var local=Layers.project!="" and current_path.begins_with(Layers.project+"/")
	project_label.text=(Layers.project.get_file() if local or not current_path else "Library") if Layers.project else ""
	to_project.visible=Layers.project!="" and kind=="Unique" and current_path!="" and not local
	cut_name.get_parent().visible=kind=="Unique"
	manual_ink.visible=kind=="Unique"
	random_ink.visible=kind!="Unique"
	reroll.text="Roll a new adult" if kind=="Unique" else "Test roll"
	access.rules=data.get("wardrobe",{}).duplicate(true)
	access.refresh()
	d=data
	dirty=false
	preview.show()
	preview.viewport.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	title.text=d.name
	skin_color.color=Color(d.skin)
	hair_color.color=Color(d.hair)
	family.select(int(d.model=="leo"))
	show_cut(A.Cuts.STYLES.find(d.hairstyle))
	sync_controls()
	moving=-1
	hover={}
	if selected_stamp<0:select_stamp(0)
	refresh_model()
	list_marks()
	tale.show(kind=="Unique")
	preview.view(.45)
	status.text=""

func save(as_copy=true):
	if moving>=0:
		status.text="Place or cancel the tattoo edit first."
		return false
	d.name=title.text.strip_edges()
	if not A.valid(d):
		status.text="Enter a character name and check the settings."
		return false
	var stem=d.name.to_snake_case().validate_filename()
	if not stem or stem.begins_with("."):
		status.text="Choose another name."
		return false
	d.wardrobe=access.rules.duplicate(true)
	# New people belong to the project if there is one. Groups and the library are shared.
	var folder=Layers.project.path_join("people/") if Layers.project and kind=="Unique" else ui.library+"/characters/"+("collection" if kind=="Unique" else kind.to_lower()+"s")+"/"
	if Layers.project and kind=="Unique" and stem in A.RESERVED:stem+="_"
	var path=folder+stem+".json"
	var n=2
	if not as_copy and current_path:path=current_path
	while (as_copy or not current_path) and FileAccess.file_exists(path):
		path=folder+stem+"_"+str(n)+".json"
		n+=1
	var copy=whole() if kind=="Unique" else d.duplicate(true)
	if n>2:copy.name=copy.name.left(26)+" "+str(n-1)
	if kind!="Unique":
		copy.tattoos=[]
		copy.model=model_choice
		for key in frames[model_choice].values:copy[key]=frames[model_choice].values[key]
		copy={"version":1,"kind":kind,"body":copy,"ranges":frames[model_choice].ranges,"shuffle":shuffle,"trait_ranges":traits.limits,"frames":frames,"tattoo_rules":random_ink.zones.export_settings()}
	if not ui.write_data(path,JSON.stringify(copy,"  ")+"\n"):
		status.text="Cannot write to "+folder
		return false
	last_saved=path
	current_path=path
	d.name=copy.name if kind=="Unique" else copy.body.name
	title.text=d.name
	if kind=="Unique":base=copy.duplicate(true)
	dirty=false
	ui.reload_people()
	if kind=="Unique":
		var local=Layers.project!="" and path.begins_with(Layers.project+"/")
		project_label.text=(Layers.project.get_file() if local else "Library") if Layers.project else ""
		to_project.visible=Layers.project!="" and not local
		tale.relate()
	relist()
	var index=ui.saved_paths.find(path)
	if index>=0:collection.select(index)
	if index>=0:collection.ensure_current_is_visible()
	status.text="Saved "+kind+"   ·   "+d.name+("   ·   "+path.trim_prefix(Layers.root().get_base_dir()+"/") if kind=="Unique" else "")

	return true

func refresh_model():
	pending=0.
	if preview.spec.get("id")!=d.model:
		var error=preview.load_body(ui.library+"/characters/"+d.model+".json")
		if error:
			status.text=error
			return
	A.apply(preview,d)
	refresh_ink()
	height_info.text="%.2f m   ·   %s"%[preview.spec.height_m,"Female" if d.model=="mara" else "Male"]
	if tabs.current_tab==3:rebuild_pick()
	if tabs.current_tab==4:access.try_on()

func _process(dt):
	if not visible or d.is_empty():return
	if pending>0:
		pending-=dt
		if pending<=0:refresh_model()
	if walking.button_pressed:
		time=fmod(time+dt*walk.fps,walk.frames)
		preview.pose(walk,time)
		if tabs.current_tab==4:access.jewels.follow()

func update_tints():
	traits.refresh_colours()
	for mesh in preview.detail_meshes.values():
		for i in mesh.get_surface_count():A.tint(mesh.surface_get_material(i),d)
	refresh_ink()

func list_marks():
	placed.clear()
	for t in d.tattoos:placed.add_item(t.design)
	if placed.item_count:placed.select(placed.item_count-1)

func edit_stamp():
	if not placed.is_anything_selected():return
	moving=placed.get_selected_items()[0]
	var t=d.tattoos[moving]
	if t.has("png"):select_stamp(-1,{"design":t.design,"png":t.png})
	else:select_stamp(A.STAMPS.find(t.design))
	ink_color.color=Color(t.ink)
	for key in placement:
		placement[key]=t[key]
		inputs[key][0].set_value_no_signal(t[key])
		inputs[key][1].refresh()
	status.text="Click the new position or cancel to keep the original."

func remove_stamp():
	if not placed.is_anything_selected():return
	d.tattoos.remove_at(placed.get_selected_items()[0])
	dirty=true
	cancel_move()
	list_marks()

func cancel_move():
	moving=-1
	clear_hover()
	if selected_stamp<0:select_stamp(0)
	status.text=""

func clear_hover():
	hover={}
	if d:refresh_ink()

func refresh_ink():
	if not d:return
	var stamps=[] if tabs.current_tab==1 else d.tattoos.duplicate()
	var show_mask=kind!="Unique" and tabs.current_tab==3 and random_ink.overlay.button_pressed
	random_ink.summary.text="Current roll   ·   %d tattoos"%stamps.size()
	if hover:
		hover.merge(placement,true)
		hover.erase("png")
		if custom_stamp:hover.merge(custom_stamp,true)
		else:hover.design=A.STAMPS[selected_stamp]
		hover.ink=ink_color.color.to_html(false)
		if moving>=0:stamps[moving]=hover
		else:stamps.append(hover)
	for mesh in preview.detail_meshes.values():
		for i in mesh.get_surface_count():
			var mat=mesh.surface_get_material(i)
			if mat.shader!=A.SKIN:continue
			A.ink(mat,stamps)
			mat.set_shader_parameter("show_regions",show_mask)
			if show_mask:mat.set_shader_parameter("allowed_grid",random_ink.zones.texture)

func rebuild_pick():
	# Build once in neutral pose. The BVH returns a triangle number in
	# deformed space, which indexes the same face on the template.
	preview.set_detail("high")
	var mesh=preview.body_mesh.mesh
	var template=preview.templates[preview.active_detail]
	faces=mesh.get_faces()
	rest.clear()
	hair_faces.clear()
	# Replacement hair removes some triangles but preserves body vertex IDs.
	for i in template.get_surface_count():
		var source=template.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var arrays=mesh.surface_get_arrays(i)
		var ids=arrays[Mesh.ARRAY_INDEX]
		for idx in ids:rest.append(source[idx])
		for j in range(0,ids.size(),3):
			hair_faces.append(int(i==0 and arrays[Mesh.ARRAY_TEX_UV][ids[j]].y<0))
	pick_mesh.create_from_faces(faces)

func triple(v):
	return [v.x,v.y,v.z]

func pick_input(e):
	if tabs.current_tab!=3 or not d:return
	var click=e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
	if kind!="Unique":
		if not click and not (e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT):return
	elif not click and not (e is InputEventMouseMotion and not e.button_mask):
		clear_hover()
		return
	var cam=preview.camera
	var hit=pick_mesh.intersect_ray(cam.project_ray_origin(e.position),cam.project_ray_normal(e.position))
	if not hit:
		clear_hover()
		return
	var j=hit.face_index*3
	if j>=rest.size() or hair_faces[hit.face_index]:
		clear_hover()
		return
	var w=Geometry3D.get_triangle_barycentric_coords(hit.position,faces[j],faces[j+1],faces[j+2])
	var at=(rest[j]*w.x+rest[j+1]*w.y+rest[j+2]*w.z)/preview.original_scale
	if kind!="Unique":
		random_ink.stroke(at)
		return
	var normal=(rest[j+1]-rest[j]).cross(rest[j+2]-rest[j]).normalized()
	if normal.dot(hit.normal)<0:normal=-normal
	hover={"at":triple(at),"normal":triple(normal),"up":triple(cam.global_basis.y)}
	refresh_ink()
	if click:
		if moving>=0:d.tattoos[moving]=hover
		else:d.tattoos.append(hover)
		dirty=true
		moving=-1
		var caption=hover.design
		hover={}
		if selected_stamp<0:select_stamp(0)
		list_marks()
		status.text="Placed "+caption
