extends VBoxContainer
const Garments=preload("res://garment.gd")
const Canvas=preload("res://pattern_canvas.gd")
const TEAL=Color("79e3c6")
var wardrobe
var ui
var garments=Garments.new()
var browse=VBoxContainer.new()
var editor=VBoxContainer.new()
var diagram=Control.new()
var slots={}
var selected="tops"
var tree=Tree.new()
var groups={}
var collapsed={}
var details:Label
var remove_button:Button
var match_button:Button
var note:Label
var canvas=Canvas.new()
var painter=preload("res://model_paint.gd").new()
var title=LineEdit.new()
var tools={}
var size_bar=HSlider.new()
var sizes={"Brush":14,"Line":5,"Eraser":16,"Stamp":122,"Text":22,"Recolour":1}
var ink=ColorPickerButton.new()
var words=LineEdit.new()
var flip:Button
var undo:Button
var redo:Button
var file=FileDialog.new()
var message:Label
var discard=ConfirmationDialog.new()
var pending:Callable
var draft={}
var changed=false
var outer_mode=false
var finish_row=HBoxContainer.new()
var dye_row=HBoxContainer.new()
var rebuilding=false

func build(parent):
	wardrobe=parent
	ui=parent.ui
	size_flags_horizontal=SIZE_EXPAND_FILL
	add_child(browse)
	add_child(editor)
	editor.hide()
	diagram.custom_minimum_size.y=176
	browse.add_child(diagram)
	diagram.draw.connect(draw_body)
	diagram.gui_input.connect(pick_body)
	for key in Garments.SLOTS:
		var b=ui._button(diagram,"",func():wardrobe.guard(pick.bind(key)))
		b.add_theme_font_size_override("font_size",14)
		b.clip_text=true
		b.toggle_mode=true
		b.add_theme_color_override("font_pressed_color",TEAL)
		b.button_group=slots.tops.button_group if slots else ButtonGroup.new()
		slots[key]=b
	diagram.resized.connect(layout_diagram)
	var bar=ui._row(browse)
	details=ui._label(bar,"",TEAL)
	details.size_flags_horizontal=SIZE_EXPAND_FILL
	details.clip_text=true
	remove_button=ui._button(bar,"Remove",func():wardrobe.guard(remove_item))
	tree.custom_minimum_size.y=135
	tree.hide_root=true
	tree.item_selected.connect(func():
		var row=tree.get_selected()
		if row and not rebuilding:wardrobe.guard(choose.bind(row.get_metadata(0))))
	tree.item_collapsed.connect(func(row):
		if row.get_parent()==tree.get_root():collapsed[row.get_text(0)]=row.collapsed)
	wardrobe.panels[1].sort_bar(browse)
	browse.add_child(tree)
	var buttons=ui._row(browse)
	match_button=ui._button(buttons,"Match set",func():wardrobe.guard(pair))
	match_button.tooltip_text="Put on the matching bikini top or bottoms"
	note=ui._label(browse,"",ui.MUTED,14)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	build_editor()
	painter.setup(wardrobe.preview,canvas)

func layout_diagram():
	for key in slots:
		var right=key in ["full","feet"]
		var x=diagram.size.x*.5+57 if right else 0.
		var y={"tops":10,"bottoms":87,"full":37,"feet":116}[key]
		slots[key].position=Vector2(x,y)
		slots[key].size=Vector2(diagram.size.x*.5-57,51)

func draw_body():
	var c=diagram.size.x*.5
	var grey=Color("69808b")
	var dark=Color("31434c")
	var full=garments.worn.has("full") or selected=="full"
	var top=TEAL if selected in ["tops","full"] else (Color("6399bc") if full or garments.worn.has("tops") else grey)
	var pants=TEAL if selected in ["bottoms","full"] else (Color("6399bc") if full or garments.worn.has("bottoms") else grey)
	var feet=TEAL if selected=="feet" else (Color("6399bc") if garments.worn.has("feet") else grey)
	diagram.draw_circle(Vector2(c,16),12,grey)
	for side in [-1,1]:
		diagram.draw_line(Vector2(c+13*side,39),Vector2(c+37*side,88),grey,9,true)
		diagram.draw_line(Vector2(c+13*side,37),Vector2(c+23*side,58),top,15,true)
		diagram.draw_line(Vector2(c+10*side,90),Vector2(c+11*side,153),grey,13,true)
		diagram.draw_line(Vector2(c+10*side,82),Vector2(c+11*side,118),pants,17,true)
		diagram.draw_line(Vector2(c+11*side,145),Vector2(c+11*side,162),feet,14,true)
		diagram.draw_line(Vector2(c+9*side,162),Vector2(c+22*side,162),feet,9,true)
	diagram.draw_rect(Rect2(c-17,31,34,47),top)
	diagram.draw_rect(Rect2(c-18,80,36,16),pants)
	for key in slots:
		var side=1 if key in ["full","feet"] else -1
		var start=Vector2(c+57*side,slots[key].position.y+25)
		diagram.draw_line(start,Vector2(c+30*side,start.y),TEAL if selected==key else dark,2,true)

func pick_body(e):
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var p=e.position
		if absf(p.x-diagram.size.x*.5)<52:
			wardrobe.guard(pick.bind("feet" if p.y>140 else ("bottoms" if p.y>78 else "tops")))

func open():
	garments.read_catalogue(ui.library)
	for key in garments.worn.keys():
		if not garments.items.has(garments.worn[key]):garments.worn.erase(key)
	pick(selected)

func fit():
	painter.invalidate()
	garments.fit(wardrobe.preview)
	preview()

func preview():
	if outer_mode:
		var a=wardrobe.attached
		a.preview_settings(draft,canvas.atlas)
		painter.garment=a.pieces[a.selected]
		painter.invalidate()
		for key in a.pieces:a.pieces[key].visible=key==a.selected
		garments.display()
		return
	garments.display(draft,canvas.image)
	wardrobe.attached.show_layers(draft.is_empty())
	for piece in wardrobe.fittings.pieces.values():piece.visible=draft.is_empty()

func pick(key):
	rebuilding=true
	selected=key
	var restore=garments.worn.get(key,"")
	tree.clear()
	groups.clear()
	var root=tree.create_item()
	var row_to_select
	for family in garments.families.values():
		if family.slot!=key:continue
		var group=tree.create_item(root)
		groups[family.id]=group
		group.set_text(0,family.name)
		group.set_custom_color(0,TEAL)
		group.set_metadata(0,family.id+"_"+family.variants[0][4])
		for item in wardrobe.panels[1].ordered(garments.items.values()):
			if item.family!=family.id:continue
			var row=tree.create_item(group)
			row.set_metadata(0,item.id)
			row.set_text(0,("★  " if item.has("png") else "")+item.name)
			if item.has("design"):
				var icon=Image.create(24,14,false,Image.FORMAT_RGBA8)
				icon.fill(Color(item.design[1]))
				icon.fill_rect(Rect2i(15,0,6,14),Color(item.design[2]))
				icon.fill_rect(Rect2i(21,0,3,14),Color(item.design[3]))
				row.set_icon(0,ImageTexture.create_from_image(icon))
			if item.id==restore:row_to_select=row
		group.collapsed=collapsed.get(family.name,false)
	if row_to_select:
		row_to_select.select(0)
		tree.scroll_to_item(row_to_select)
	rebuilding=false
	update_slot()
	if wardrobe.close_up.button_pressed and wardrobe.preview.rig:wardrobe.frame_view(true)

func sync_selection():
	rebuilding=true
	tree.deselect_all()
	var id=garments.worn.get(selected,"")
	for group in groups.values():
		for row in group.get_children():
			if row.get_metadata(0)==id:row.select(0)
	rebuilding=false

func choose(id=""):
	if not id:id=tree.get_selected().get_metadata(0)
	var item=garments.items[id]
	if item.has("png") and not garments.textures.has(item.id) and not garments.art(item):
		note.text="Cannot read the saved artwork."
		return
	garments.equip(item)
	sync_selection()
	update_slot()
	preview()

func current():
	return garments.items.get(garments.worn.get(selected,""),{})

func update_slot():
	for key in slots:
		var item=garments.items.get(garments.worn.get(key,""),{})
		slots[key].text=Garments.SLOTS[key]+"\n"+item.get("name","—")
		slots[key].tooltip_text=item.get("name","")
	slots[selected].button_pressed=true
	diagram.queue_redraw()
	var item=current()
	details.text=Garments.SLOTS[selected]+"   /   "+item.get("name","Choose a cut or variant")
	remove_button.disabled=not item
	match_button.visible=item.get("family","").begins_with("bikini_") and item.has("design")
	note.text="Choose a family for its first design, or pick a variant. One-piece suits replace both separates."
	if item:note.text=""
	if wardrobe.panels[1].w:wardrobe.panels[1].select_piece(item)

func pair():
	var item=current()
	var other="bikini_top" if selected=="bottoms" else "bikini_bottom"
	garments.equip(garments.items[other+"_"+item.design[4]])
	update_slot()
	preview()

func remove_item():
	garments.worn.erase(selected)
	tree.deselect_all()
	update_slot()
	preview()

func build_editor():
	var bar=ui._row(editor)
	title.max_length=40
	title.placeholder_text="Variant name"
	title.size_flags_horizontal=SIZE_EXPAND_FILL
	title.text_changed.connect(func(_v):changed=true)
	bar.add_child(title)
	ui._button(bar,"Cancel",cancel)
	ui._button(bar,"Overwrite",save.bind(false))
	ui._button(bar,"Save as new variant",save.bind(true))
	editor.add_child(dye_row)
	editor.add_child(finish_row)
	var row=ui._row(editor)
	flip=ui._button(row,"Front  ⇄",turn)
	ui._button(row,"Fit",canvas.reset_view)
	var hint=ui._label(row,"Wheel zoom · MMB pan",ui.MUTED,13)
	hint.size_flags_horizontal=SIZE_EXPAND_FILL
	hint.clip_text=true
	hint.tooltip_text=hint.text
	undo=ui._button(row,"Undo",history.bind(false))
	redo=ui._button(row,"Redo",history.bind(true))
	canvas.custom_minimum_size.y=326
	canvas.clip_contents=true
	editor.add_child(canvas)
	canvas.changed.connect(painted)
	canvas.sampled.connect(func(c):
		ink.color=c
		canvas.colour=c
		canvas.update_mark())
	row=ui._row(editor)
	row.add_theme_constant_override("separation",3)
	for tool in Canvas.TOOLS:
		var button=ui._button(row,tool,set_tool.bind(tool))
		button.add_theme_font_size_override("font_size",14)
		button.toggle_mode=true
		button.button_group=tools.Brush.button_group if tools else ButtonGroup.new()
		button.size_flags_horizontal=SIZE_EXPAND_FILL
		tools[tool]=button
	row=ui._row(editor)
	ink.color=canvas.colour
	ink.edit_alpha=false
	ink.custom_minimum_size=Vector2(51,30)
	ink.color_changed.connect(func(c):
		canvas.colour=c
		canvas.update_mark())
	row.add_child(ink)
	size_bar.size_flags_horizontal=SIZE_EXPAND_FILL
	size_bar.min_value=1
	size_bar.step=1
	row.add_child(size_bar)
	var size_text=ui._label(row,"",TEAL,13)
	size_text.custom_minimum_size.x=45
	size_bar.value_changed.connect(func(v):
		canvas.diameter=int(v)
		sizes[canvas.tool]=int(v)
		size_text.text="%d px"%v
		canvas.update_mark())
	ui._button(row,"Import PNG…",func():file.popup_centered_ratio(.72))
	words.text=canvas.words
	words.max_length=32
	words.text_changed.connect(func(s):
		canvas.words=s
		canvas.update_mark())
	editor.add_child(words)
	file.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	file.access=FileDialog.ACCESS_FILESYSTEM
	file.filters=PackedStringArray(["*.png ; PNG artwork"])
	file.file_selected.connect(import_png)
	add_child(file)
	message=ui._label(editor,"",TEAL,13)
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	discard.title="Unsaved design"
	discard.dialog_text="Save changes to this design?"
	discard.add_button("Overwrite",false,"overwrite")
	discard.add_button("Save as new variant",false,"copy")
	discard.custom_action.connect(func(id):
		discard.hide()
		save(id=="copy")
		if not draft:pending.call())
	discard.ok_button_text="Discard"
	discard.confirmed.connect(func():
		finish()
		pending.call())
	add_child(discard)

func start_outer():
	outer_mode=true
	for child in wardrobe.attached.get_children():child.hide()
	editor.reparent(wardrobe.attached,false)
	start(true)

func start(editing):
	var panel=wardrobe.panels[2 if outer_mode else 1]
	draft=panel.data.duplicate(true)
	var img=panel.art()
	if not img:
		finish()
		note.text="Cannot open pattern."
		return
	if not editing:draft.erase("png")
	title.text=draft.name if editing else draft.name.left(33)+" copy"
	painter.family="outer" if outer_mode else draft.family
	painter.length_factor=draft.get("length",1.)
	var pattern={"family":painter.family}
	if outer_mode:
		pattern.slot=wardrobe.attached.selected
		var item=wardrobe.attached.worn[pattern.slot].item
		pattern.shape=item.get("shape",item.id)
	canvas.begin(img,pattern)
	painter.invalidate()
	wardrobe.preview.mouse_default_cursor_shape=CURSOR_CROSS
	for child in dye_row.get_children():
		dye_row.remove_child(child)
		child.queue_free()
	for k in ["metal","accent"]:
		var b=ui._button(dye_row,"Main" if k=="metal" else "Accent",func():
			canvas.colour=Color(draft[k])
			ink.color=canvas.colour
			canvas.update_mark())
		b.icon=panel.swatch(0,Color(draft[k]))
		var link=CheckBox.new()
		link.text="Linked"
		link.tooltip_text="Recolour all pixels of this exact colour when the palette changes"
		link.button_pressed=draft.linked[k]
		link.toggled.connect(func(on):draft.linked[k]=on;changed=true)
		dye_row.add_child(link)
	finish_row.visible=outer_mode
	for child in finish_row.get_children():
		finish_row.remove_child(child)
		child.queue_free()
	if outer_mode:
		for k in ["roughness","metallic"]:
			ui._label(finish_row,k.capitalize(),TEAL,14)
			var slider=HSlider.new()
			slider.size_flags_horizontal=SIZE_EXPAND_FILL
			slider.max_value=1.
			slider.step=.01
			slider.value=draft[k]
			slider.tooltip_text="Adjust and lock this finish"
			finish_row.add_child(slider)
			slider.value_changed.connect(func(v):
				draft[k]=v
				draft.ranges.erase(k)
				painter.garment.mesh.surface_get_material(0).set(k,v)
				changed=true)
	changed=panel.dirty
	panel.dirty=false
	browse.hide()
	editor.show()
	wardrobe.tabs.set_tab_disabled(0,true)
	wardrobe.tabs.set_tab_disabled(1 if outer_mode else 2,true)
	set_tool("Brush")
	sync_face()
	preview()
	title.select_all()
	title.grab_focus()

func set_tool(tool):
	tools[tool].button_pressed=true
	canvas.tool=tool
	words.visible=tool=="Text"
	size_bar.editable=tool!="Recolour"
	var preferred=sizes[tool]
	size_bar.max_value={"Text":90,"Stamp":450}.get(tool,128)
	size_bar.value=preferred
	canvas.update_mark()
	message.text={"Brush":"Draw on the model or pattern. Right-click the pattern to sample.","Line":"Drag between the ends of the line.","Text":"Type block capitals or numbers, then click to print.","Stamp":"Click or drag to stamp." if canvas.stamp else "Import a PNG to use as a stamp.","Eraser":"Erase fabric to reveal the body below.","Recolour":"Click a colour to replace it across all panels."}[tool]

func import_png(path):
	if canvas.load_stamp(path):set_tool("Stamp")
	else:message.text="Choose a visible PNG up to 24 MP, 8192 px per side and 32 MB."

func painted():
	flip.text=canvas.pages[canvas.side][0]+"  ⇄" if outer_mode else ["Front  ⇄","Back  ⇄"][canvas.side]
	changed=true
	undo.disabled=canvas.history.is_empty()
	redo.disabled=canvas.future.is_empty()
	if outer_mode:painter.garment.mesh.surface_get_material(0).albedo_texture=canvas.texture
	else:garments.display(draft,canvas.image)

func turn():
	canvas.side=(canvas.side+1)%canvas.pages.size() if outer_mode else 1-canvas.side
	canvas.reset_view()
	sync_face()

func sync_face():
	flip.text=canvas.pages[canvas.side][0]+"  ⇄" if outer_mode else ["Front  ⇄","Back  ⇄"][canvas.side]
	undo.disabled=canvas.history.is_empty()
	redo.disabled=canvas.future.is_empty()
	canvas.queue_redraw()
	if wardrobe.poses.selected!=3:
		wardrobe.preview.yaw=canvas.page_yaw()
		wardrobe.preview._update_camera()

func history(forward):
	if forward:canvas.restore(canvas.future,canvas.history)
	else:canvas.restore(canvas.history,canvas.future)
	sync_face()

func save(copy=null):
	draft.name=title.text.strip_edges()
	if not draft.name:
		message.text="Give the design a name."
		return
	if not canvas.image.get_used_rect().has_area():
		message.text="Add some fabric before saving."
		return
	if outer_mode:
		if wardrobe.attached.store(draft,canvas.atlas,copy==true):finish()
		else:message.text="Cannot save to the local wardrobe."
		return
	var saved=garments.save(draft,canvas.image,null if copy==null else not copy)
	if not saved:
		message.text="Cannot save to the local wardrobe."
		return
	garments.equip(saved)
	collapsed[garments.families[saved.family].name]=false
	finish()
	pick(saved.slot)
	note.text="Saved "+saved.name+" to your local wardrobe."

func cancel():
	guard(func():pass)

func guard(action):
	if changed:
		pending=action
		discard.popup_centered()
	else:
		finish()
		action.call()

func finish():
	painter.stop()
	painter.garment=null
	if outer_mode:
		outer_mode=false
		editor.reparent(self,false)
		for child in wardrobe.attached.get_children():child.show()
		wardrobe.attached.rebuild(wardrobe.attached.selected)
		wardrobe.attached.refresh()
	else:update_slot()
	wardrobe.tabs.set_tab_disabled(1,false)
	painter.family=""
	wardrobe.preview.mouse_default_cursor_shape=CURSOR_ARROW
	draft={}
	changed=false
	editor.hide()
	browse.show()
	wardrobe.tabs.set_tab_disabled(0,false)
	wardrobe.tabs.set_tab_disabled(2,false)
	canvas.history.clear()
	canvas.future.clear()
	preview()

func focus():
	var height={"tops":1.26,"full":1.16,"bottoms":.65,"feet":.16}[selected]
	return wardrobe.preview.origin.to_global(Vector3.UP*height*wardrobe.preview.spec.scale)

func distance():
	return {"tops":1.26,"full":1.41,"bottoms":1.83,"feet":.86}[selected]*wardrobe.preview.spec.scale
