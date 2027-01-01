extends Control
const Plan = preload("res://plan.gd")
const Canvas = preload("res://canvas.gd")
const Brief = preload("res://brief.gd")
const Preview = preload("res://preview.gd")
const Cat=preload("res://catalog.gd")
const Tower=preload("res://tower.gd")
var roof_panel:=VBoxContainer.new()
var land_panel:=VBoxContainer.new()
var select_panel:=VBoxContainer.new()
const HELP = {
	"World":"Drag an edge or corner in whole metres. Click an edge to style it.",
	"Ceilings":"Paint coverage above rooms. Walk inside to see the actual ceiling.",
	"Landscaping":"Sculpt terrain, paint natural water or draw a pool.",
	"Select":"Drag a feature to move it, or drag from bare floor to box several. Shift adds.",
	"Overlays":"Paint one layer. None erases. Right-click cancels a stroke.",
	"Tower":"Click round the part of the building that goes up. Walk in 3D view to see it.",
	"Region":"Click corners. Click the first corner or press Enter to close.",
	"Floor":"R rotates the brush. Choose Rotate to turn a painted tile.",
	"Wall":"Choose a height and click two endpoints. Use the wall tabs to finish or furnish the run.",
	"Object":"Click to place a placeholder. Drag its corners to resize.",
	"Object library":"Choose a model and click to place it.",
	"Person":"Add a Studio person or group member, then choose Place on map.",
	"Portal":"Click to place a portal. Enter its destination in Properties."
}
var edit_view:=preload("res://edit_view.gd").new()
var board := Canvas.new()
var sheet := VBoxContainer.new()
var scroll:ScrollContainer
var fitting_buttons:Dictionary={}
var moving:Dictionary={}
var move_offset:=Vector2.ZERO
var property_box := VBoxContainer.new()
var taxi_tools:=VBoxContainer.new()
var feature_list := ItemList.new()
var list_title:=Label.new()
var palette:=ItemList.new()
var surfaces:=preload("res://surface_browser.gd").new()
var browser:=preload("res://object_browser.gd").new()
var model_card:=preload("res://model_card.gd").new()
const Walls=Plan.Walls
var wall_tabs:=VBoxContainer.new()
var hook_state:=CheckButton.new()
# Not an HBoxContainer: update_palette treats those in this panel as rows of tabs.
var curtain_row:=VBoxContainer.new()
var boundary_style:=OptionButton.new()
var wall_brush:=VBoxContainer.new()
var stamp_button:=CheckBox.new()
var trim_button:=CheckBox.new()
var trim_paint:=CheckBox.new()
var paint_tools:=HBoxContainer.new()
var turn_button:=Button.new()
var tab:="Region"
var previous_tab:=""
var roster:=preload("res://map_people.gd").new()
var ghost:=preload("res://placement_ghost.gd").new()
var property_heading:=VBoxContainer.new()
var return_scroll:=0

var lighting_controls:Array[OptionButton]=[]
var weather_controls:Array[OptionButton]=[]
var flash_controls:Array[CheckBox]=[]
var hour_controls:=[]
var hour_labels:=[]

var region_overlay:=CheckButton.new()
var tools_row := HBoxContainer.new()
var status := Label.new()
var coords := Label.new()
const Layers=preload("res://layers.gd")
const Lib=preload("res://brochure/activity_library.gd")
var project_pick:=OptionButton.new()
var project_list:=[]
var project_name:=ConfirmationDialog.new()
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

func _process(delta:float):
	if board.preview_weather<3:return
	var view=preview if is_instance_valid(preview) else edit_view.scene
	if is_instance_valid(view):view.daylight.tick_weather(delta)

func _ready():
	get_window().min_size=Vector2i(900,590)
	get_tree().auto_accept_quit=false
	Cat.read_library()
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
	header.add_child(project_pick)
	project_pick.item_selected.connect(pick_project)
	header.add_child(filename)
	for part in [["New",request_new],["Open",request_open],["Save",save],["Save as",save_as],["Export brief",export_as]]:
		button(header,part[0],part[1])
	var toolbar := strip(sheet)
	tools_row.add_theme_constant_override("separation",2)
	toolbar.add_child(tools_row)
	for tool in ["Select","Region","Overlays","Floor","Wall","Ceilings","Tower","Landscaping","Object","Object library","Person","Portal","World"]:
		var b := button(tools_row,"People" if tool=="Person" else tool,set_tool.bind(tool))
		b.set_meta("tool",tool)
		b.toggle_mode=true
	spacer(toolbar)
	button(toolbar,"Brochure",open_brochure).tooltip_text="See this map or hotel as a holiday leaflet"
	var labels:=CheckButton.new()
	labels.text="Object labels"
	labels.button_pressed=board.object_labels
	toolbar.add_child(labels)
	labels.toggled.connect(func(on):board.object_labels=on;board.queue_redraw();edit_view.queue_redraw())
	button(toolbar,"3D view",open_preview)
	var views:=strip(sheet)
	add_lighting_control(views)
	var layers:=option(views,["Regions","Regions, floors & walls","Everything"],2)
	var details:=option(views,["Outlines","Surfaces & outlines","Rendered models"],board.detail)
	var angle:=Button.new()
	angle.text="Top down"
	angle.tooltip_text="Switch between top down and 3D edit"
	angle.toggle_mode=true
	views.add_child(angle)
	layers.item_selected.connect(func(i):
		board.cancel()
		board.visibility_level=i
		if not board.shown(board.item().get("kind","")):board.choose("")
		update_view_mode())
	details.item_selected.connect(func(i):board.detail=i;update_view_mode())
	angle.toggled.connect(func(on):
		edit_view.angled=on
		angle.text="3D edit" if on else "Top down"
		update_view_mode())
	var main := HSplitContainer.new()
	main.size_flags_vertical=Control.SIZE_EXPAND_FILL
	main.split_offset=920
	sheet.add_child(main)
	board.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var workspace:=Control.new()
	workspace.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	main.add_child(workspace)
	workspace.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edit_view.board=board
	workspace.add_child(edit_view)
	edit_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edit_view.hide()
	workspace.add_child(ghost)
	ghost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.ghost_changed.connect(func():ghost.show_object(board,edit_view))
	ghost.visibility_changed.connect(sync_pointer)
	board.context_cancel.connect(cancel_action)
	board.inspected.connect(inspect_selection)
	board.fitting_started.connect(begin_position.bind(true))
	for control in [edit_view,board]:
		control.mouse_exited.connect(func():
			if moving.is_empty():ghost.hide())

	scroll = ScrollContainer.new()
	scroll.custom_minimum_size.x=236
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(scroll)
	scroll.resized.connect(resize_browser)
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,10)
	margin.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation",8)
	margin.add_child(side)
	list_title.add_theme_font_size_override("font_size",17)
	side.add_child(list_title)
	side.add_child(roster)
	roster.setup(self)
	side.add_child(select_panel)
	select_controls()
	side.add_child(board.overlays.panel)
	side.add_child(board.edges.panel)
	side.add_child(roof_panel)
	ceiling_controls()
	side.add_child(land_panel)
	land_controls()
	side.add_child(wall_tabs)
	for modes in [["Build","Finishes"],["Doors","Windows","Wall items"]]:
		var row:=HBoxContainer.new()
		wall_tabs.add_child(row)
		for mode in modes:
			var b:=button(row,mode,wall_tab.bind(mode))
			b.toggle_mode=true
			b.add_theme_font_size_override("font_size",12)
	wall_tabs.add_child(hook_state)
	hook_state.text="Start with clothes"
	hook_state.toggled.connect(func(on):board.hook_occupied=on)
	wall_tabs.add_child(curtain_row)
	var fabrics:=option(curtain_row,Walls.Curtains.STYLES.keys(),0)
	fabrics.item_selected.connect(func(i):board.curtain_style=fabrics.get_item_text(i))
	var drawn:=CheckButton.new()
	drawn.text="Open"
	drawn.button_pressed=board.curtains_open
	drawn.toggled.connect(func(on):board.curtains_open=on)
	curtain_row.add_child(drawn)
	wall_tabs.add_child(boundary_style)
	boundary_style.item_selected.connect(func(i):
		board.boundary_styles[Walls.Boundaries.family(board.wall_id)]=boundary_style.get_item_text(i))
	wall_tabs.add_child(wall_brush)
	var scope:=option(wall_brush,["Paint metre block","Paint whole wall"],0)
	scope.item_selected.connect(func(i):board.whole_wall=i==1)
	var faces:=option(wall_brush,["Clicked face","Both faces","A","B"],0)
	faces.item_selected.connect(func(i):board.paint_side=faces.get_item_text(i))
	wall_tabs.add_child(trim_paint)
	trim_paint.text="Trim to walls"
	trim_paint.tooltip_text="Stop paint where another wall joins this face. With Paint whole wall it covers just this room's stretch."
	trim_paint.toggled.connect(func(on):board.trim_paint=on)
	side.add_child(paint_tools)
	var sizes:=OptionButton.new()
	side.add_child(stamp_button)
	stamp_button.text="Full court · 11 × 24 m"
	stamp_button.tooltip_text="Click the net centre to replace the outlined floor. R turns the court."
	stamp_button.toggled.connect(func(on):
		board.use_stamp=on
		trim_button.disabled=on
		sizes.disabled=on or board.brush in ["Fill","Rotate"]
		board.queue_redraw()
		edit_view.queue_redraw())
	side.add_child(trim_button)
	trim_button.text="Trim to walls"
	trim_button.tooltip_text="Start painting on the side to keep. Walls stop the stroke at their centre lines."
	trim_button.toggled.connect(func(on):board.trim_walls=on)
	var brush:=OptionButton.new()
	for mode in ["Brush","Line","Fill","Rotate"]:brush.add_item(mode)
	paint_tools.add_child(brush)

	for size_m in [1,3,5]:sizes.add_item("%d × %d"%[size_m,size_m],size_m)
	paint_tools.add_child(sizes)
	sizes.item_selected.connect(func(i):board.brush_size=sizes.get_item_id(i))
	palette.custom_minimum_size.y=220
	palette.fixed_icon_size=Vector2i(26,26)
	paint_tools.add_child(turn_button)
	turn_button.tooltip_text="Rotate floor brush clockwise (R)"
	turn_button.pressed.connect(rotate_floor)
	brush.item_selected.connect(func(i):
		board.cancel()
		board.brush=brush.get_item_text(i)
		sizes.disabled=board.brush in ["Fill","Rotate"]
		update_floor_button()
		notice("Click a painted tile to turn it 90° clockwise." if board.brush=="Rotate" else "Press R to rotate the floor brush."))
	side.add_child(palette)
	side.add_child(surfaces)
	surfaces.picked.connect(apply_style)
	side.add_child(browser)
	browser.picked.connect(func(id,v,state):
		board.cancel()
		board.active=""
		board.fitting_id=""
		board.filter_kind=""
		board.tool="Object library"
		notice("Click to place or drag to turn in 10° steps. Right-click to select.")
		board.library_id=id
		board.library_variant=v
		board.library_state=state
		if Cat.entries[id].placement=="wall":
			notice("Click a wall, adjust the fitting, then click to place.")
			board.tool="Wall"
			board.wall_mode="Wall items"
			board.wall_id=Cat.entries[id].title
			board.hook_occupied=state=="Occupied"
		hook_state.visible=false
		if model_card.is_node_ready():model_card.display(Cat.appearance(browser.current)))
	browser.choose([board.library_id,"Default"])
	side.add_child(model_card)
	palette.item_selected.connect(pick_style)
	feature_list.custom_minimum_size.y=130
	side.add_child(feature_list)
	side.add_child(taxi_tools)
	taxi_tools.add_child(HSeparator.new())
	button(taxi_tools,"Draw taxi route",board.taxi_begin)
	button(taxi_tools,"Clear taxi route",board.taxi_begin.bind(true))
	feature_list.item_selected.connect(func(i):
		board.cancel()
		board.tool="Select"
		board.filter_kind="Object" if tab=="Object library" else ("Pool" if tab=="Landscaping" else tab)
		notice("Drag to move or reshape. Click the tab again to place another.")
		board.choose(feature_list.get_item_metadata(i)))
	side.add_child(property_heading)
	property_heading.add_child(HSeparator.new())
	label(property_heading,"Properties",17)
	side.add_child(property_box)
	var nav := strip(sheet)
	label(nav,"Snap")
	nav.add_child(snap)
	for title in ["Off","0.25 m","0.5 m","1 m","5 m"]: snap.add_item(title)
	snap.add_item("Wall / object edges")
	snap.select(3)
	snap.item_selected.connect(func(i): board.edge_snap=i==5; board.step=[0,.25,.5,1,5,0][i])
	undo_btn=button(nav,"Undo",undo)
	redo_btn=button(nav,"Redo",redo)
	button(nav,"Fit",func():board.view_fit();edit_view.update_camera())
	button(nav,"−",func(): board.zoom_by(1/1.2,board.size/2);edit_view.update_camera())
	button(nav,"+",func(): board.zoom_by(1.2,board.size/2);edit_view.update_camera())
	spacer(nav)
	nav.add_child(coords)
	var foot := strip(sheet)
	foot.add_child(status)
	board.position_changed.connect(func(p):
		coords.text="X %.2f     Z %.2f m"%[p.x,p.y]
		if tab=="Landscaping":
			var h:Dictionary=board.doc.get("heights",{})
			var d:=board.land.Terrain.depth_at(board.doc.get("natural_water",{}),h,p)
			coords.text+="    Y %.2f m"%board.land.Terrain.height(h,p)
			if d>0:coords.text+="    %.0f cm · "%(100*d)+["Walk","Wade","Swim"][board.land.Terrain.band(d)])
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
	add_lighting_control(preview_ui)
	region_overlay.text="Regions"
	region_overlay.button_pressed=true
	preview_ui.add_child(region_overlay)
	region_overlay.toggled.connect(func(on):if is_instance_valid(preview): preview.boundaries.visible=on)
	label(preview_ui,"  WASD · RMB orbit · Wheel zoom · Space use · Esc")
	preview_ui.hide()
	add_child(project_name)
	project_name.title="New project"
	project_name.ok_button_text="Create"
	var field:=LineEdit.new()
	field.placeholder_text="Name"
	field.custom_minimum_size.x=320
	field.max_length=40
	project_name.add_child(field)
	project_name.register_text_enter(field)
	project_name.confirmed.connect(func():new_project(field.text))
	project_name.canceled.connect(list_projects)
	var kept:=Layers.remembered()
	use_project("" if kept=="-" else kept)
	start_doc(Plan.blank(),"")
	set_tool("Region")
	update_view_mode()

# --- Projects ---------------------------------------------------------------

func list_projects():
	project_list=[""]+Layers.projects()
	if Layers.project and Layers.project not in project_list:project_list.append(Layers.project)
	project_pick.clear()
	for folder in project_list:project_pick.add_item("Project · "+folder.get_file() if folder else "No project")
	project_pick.add_item("New project…")
	project_pick.select(project_list.find(Layers.project))
	var home:=Layers.owner(path)
	project_pick.disabled=home!=""
	project_pick.tooltip_text="This map is in "+home if home else "Whose people and special versions of things to use. Save the map in the project's maps folder to keep it there."

func pick_project(i:int):
	if i<project_list.size():
		use_project(project_list[i])
		roster.refresh()
	else:project_name.popup_centered()

func use_project(folder:String):
	var own:=Layers.holds.has("library") or Layers.holds.has("activities")
	if folder!=Layers.project:
		Layers.use(folder)
		Layers.remember(folder)
		if own or Layers.holds.has("library") or Layers.holds.has("activities"):
			Cat.reset()
			browser.reread()
		if roster.people:
			roster.reload_sources()
			roster.clear_models()
	list_projects()

func new_project(title:String)->bool:
	var id:=title.strip_edges().validate_filename()
	var folder:=Layers.root().path_join("../minigames").simplify_path().path_join(id)
	if not id or id.begins_with(".") or DirAccess.dir_exists_absolute(folder):
		notice("Choose another name for the project.")
		list_projects()
		return false
	for sub in ["maps","people"]:DirAccess.make_dir_recursive_absolute(folder.path_join(sub))
	if not write_file(folder.path_join("game.json"),JSON.stringify({"title":title.strip_edges(),"notes":"","start":"","player_group":"Guest","states":{},"changes":[]},"  ",false)+"\n"):return false
	use_project(folder)
	roster.refresh()
	notice("Made %s. Save a map in its maps folder and it is ready to play."%id)
	return true

func option(row:Control,items:Array,index:int)->OptionButton:
	var box:=OptionButton.new()
	for title in items:box.add_item(title)
	box.select(index)
	row.add_child(box)
	return box

func add_lighting_control(row:Control):
	var control:=option(row,["Studio","Daylight","Time of day"],0)
	control.tooltip_text="Studio keeps all surfaces neutral. Time of day uses the preview clock."
	lighting_controls.append(control)
	var slider:=HSlider.new()
	slider.custom_minimum_size.x=110
	slider.max_value=1439
	slider.step=1
	slider.tooltip_text="Preview time · Does not change the game clock"
	row.add_child(slider)
	hour_controls.append(slider)
	hour_labels.append(label(row,"12:00"))
	var weather:=option(row,preload("res://daylight.gd").WEATHER,board.preview_weather)
	weather.tooltip_text="Preview weather · Does not change the map or sandbox"
	weather_controls.append(weather)
	var flashes:=CheckBox.new()
	flashes.text="Flashes"
	flashes.tooltip_text="Lightning flashes during storms"
	flashes.focus_mode=Control.FOCUS_NONE
	row.add_child(flashes)
	flash_controls.append(flashes)
	flashes.toggled.connect(func(on):
		board.preview_flashes=on
		sync_lighting())
	weather.item_selected.connect(func(i):
		board.preview_weather=i
		sync_lighting())
	slider.value_changed.connect(func(n):
		board.preview_hour=n/60.
		sync_lighting())
	control.item_selected.connect(func(index):
		board.doc.lighting=Plan.LIGHTING[index]
		sync_lighting()
		changed())

func sync_lighting():
	var preset:String=board.doc.get("lighting","Daylight")
	for control in lighting_controls:control.select(Plan.LIGHTING.find(preset))
	for choice in weather_controls:choice.select(board.preview_weather)
	for flashes in flash_controls:
		flashes.visible=board.preview_weather>=preload("res://daylight.gd").STORM
		flashes.set_pressed_no_signal(board.preview_flashes)
	for slider in hour_controls:
		slider.visible=preset=="Time of day"
		slider.set_value_no_signal(board.preview_hour*60.)
	for caption in hour_labels:
		caption.visible=preset=="Time of day"
		caption.text=preload("res://daylight.gd").clock_text(board.preview_hour*60.+.00001)
	for view in [preview,edit_view.scene]:
		if is_instance_valid(view):
			view.daylight.set_weather(board.preview_weather,board.preview_flashes)
			view.daylight.set_time(board.preview_hour,preset)
	edit_view.wake()

func update_view_mode():
	edit_view.visible=edit_view.angled or (board.detail>0 and board.visibility_level>0)
	board.visible=not edit_view.visible
	board.queue_redraw()
	edit_view.invalidate()

func notice(value: String): status.text=value

func sync_pointer():
	if not moving.is_empty():return
	if ghost.is_visible_in_tree() and board.carrying():
		Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
	elif Input.mouse_mode==Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func resize_browser():
	var height:=maxf(205,scroll.size.y-350) if tab=="Object library" else 190.0
	surfaces.scroll.custom_minimum_size.y=maxf(220,scroll.size.y-238)
	browser.tree.custom_minimum_size.y=height
	browser.grid_scroll.custom_minimum_size.y=height

func show_tab(value:String):
	tab=value
	board.library_panel=value=="Object library"
	for b in tools_row.get_children():b.set_pressed_no_signal(b.get_meta("tool",b.text)==value)

func inspect_selection():
	if tab=="Select":return
	previous_tab=tab
	return_scroll=scroll.scroll_vertical
	show_tab("Select")
	board.tool="Select"
	board.filter_kind=""
	update_palette()
	scroll.scroll_vertical=0
	notice("M to move. Right-click to return to "+previous_tab+".")

func idle_select():
	board.tool="Select"
	board.filter_kind=""
	board.choose("")
	browser.tree.deselect_all()
	palette.deselect_all()
	browser.brush.text=browser.brush.text.trim_prefix("Placing · ")
	notice("Click a feature to edit it or choose another item.")

func cancel_action():
	if tab in ["World","Overlays"]:
		board.cancel()
		refresh()
		return
	var was_moving:=board.relocating
	var was_group:String=board.group.mode
	board.cancel()
	if was_group!="":
		edit_view.queue_redraw()
		notice("Paste cancelled." if was_group=="Paste" else "Move cancelled.")
		return
	if was_moving:
		edit_view.invalidate()
		notice("Move cancelled.")
		return
	if tab=="Select" and previous_tab!="":
		show_tab(previous_tab)
		previous_tab=""
		update_palette(true)
		scroll.set_deferred("scroll_vertical",return_scroll)
	if board.tool=="Select" or tab=="Object library" or (tab=="Wall" and board.wall_mode in ["Doors","Windows","Wall items"]):
		idle_select()
	else:
		board.tool="Select"
		board.choose("")
		notice("Click to select or choose a tool to resume drawing.")

func pointer_group():
	# Show the ghost straight away if the pointer is already over the map.
	var pixel:=board.get_local_mouse_position()
	if Rect2(Vector2.ZERO,board.size).has_point(pixel):
		if edit_view.visible and edit_view.scene:edit_view.follow(pixel)
		else:board.group.hover(board.world(pixel))
	board.queue_redraw()
	edit_view.queue_redraw()

func start_paste():
	board.cancel()
	if not board.group.begin_paste():return
	inspect_selection()
	board.tool="Select"
	notice("Click to place the copy or right-click to cancel.")
	pointer_group()

func start_move():
	if board.group.members and not board.group.carrying():
		board.cancel()
		board.group.pick_up()
		notice("Move the group · Click to place or right-click to cancel.")
		pointer_group()
		return
	var f:=board.item()
	if f.is_empty() or board.relocating or board.person_id!="":return
	if f.kind=="Wall":
		for it in f.inserts:
			if it.id==board.fitting_id:
				begin_position(f,it)
				return
	if f.kind!="Object" and not (f.kind=="Person" and roster.roster().has(f.id)):return
	board.cancel()
	board.tool="Select"
	board.relocating=true
	edit_view.invalidate()
	var pixel:=board.get_local_mouse_position()
	if Rect2(Vector2.ZERO,board.size).has_point(pixel):
		if edit_view.visible and edit_view.scene:edit_view.preview_at(pixel)
		else:
			var raw:=board.world(pixel)
			board.cursor=board.snap_point(raw)
			board.preview_object(raw)
	notice("Move object · Click to place or right-click to cancel.")

func set_tool(value: String):
	if value=="People":value="Person"
	board.cancel()
	previous_tab=""
	show_tab(value)
	board.tool="Select" if value=="Person" else value
	if value=="Person" and roster.prepare():roster.reload_sources()
	if value=="Landscaping" and board.land.mode=="Pool":board.tool="Pool"
	board.filter_kind=""
	board.active=""
	board.fitting_id=""
	update_palette()
	if value=="Object library" or (value=="Wall" and board.wall_mode in ["Doors","Windows","Wall items"]):
		idle_select()
	else:refresh()
	notice(HELP[value]+"    ·    MMB pan   /   Wheel zoom")
	board.grab_focus()

func wall_tab(mode:String):
	board.cancel()
	board.wall_mode=mode
	board.tool="Wall"
	board.wall_id="Full" if mode=="Build" else ("Unfinished" if mode=="Finishes" else Walls.GROUPS[mode][0])
	update_palette()
	if mode in ["Doors","Windows","Wall items"]:idle_select()
	notice({"Build":"Click two endpoints. Nearby walls join automatically.","Finishes":"Choose a finish, face and brush size."}.get(mode,"Choose a fitting, click a wall, then adjust and click again."))

func rotate_floor():
	if turn_button.disabled:return
	board.floor_turns=(board.floor_turns+1)%4
	update_floor_button()
	board.queue_redraw()
	edit_view.queue_redraw()

func update_floor_button():
	stamp_button.text=Cat.entries.get(board.floor_id,{}).get("stamp_title","Full court · 11 × 24 m")
	stamp_button.tooltip_text="Click to place the outlined pattern. R rotates it."
	stamp_button.visible=tab=="Floor" and board.brush=="Brush" and Cat.entries.get(board.floor_id,{}).has("stamp")
	if not stamp_button.visible:stamp_button.button_pressed=false
	turn_button.disabled=board.floor_id=="erase" or board.brush=="Rotate"
	turn_button.text="↻ %d°"%(90*board.floor_turns)
	turn_button.icon=null
	if turn_button.disabled:return
	var texture:=Cat.tile_texture(board.floor_id)
	if texture:
		var image:=texture.get_image()
		if image.is_compressed() and image.decompress()!=OK:return
		image.clear_mipmaps()
		image.resize(26,26,Image.INTERPOLATE_LANCZOS)
		for i in board.floor_turns:image.rotate_90(CLOCKWISE)
		turn_button.icon=ImageTexture.create_from_image(image)

func update_boundary_style():
	curtain_row.visible=board.wall_mode=="Windows" and board.wall_id in Walls.Catalog.CURTAINS
	var family:=Walls.Boundaries.family(board.wall_id)
	boundary_style.visible=board.wall_mode=="Build" and family!=""
	if not boundary_style.visible:return
	boundary_style.clear()
	var choices:Array=Walls.Catalog.FINISHES[family]
	for style in choices:boundary_style.add_item(style)
	boundary_style.select(choices.find(board.boundary_styles[family]))

func update_palette(returning:=false):
	update_boundary_style()
	hook_state.visible=false
	wall_tabs.visible=tab=="Wall"
	wall_brush.visible=board.wall_mode=="Finishes"
	trim_paint.visible=wall_brush.visible
	for row in wall_tabs.get_children():
		if row is HBoxContainer:
			for b in row.get_children():b.set_pressed_no_signal(b.text==board.wall_mode)
	var placement:String={"Floor":"surface","Wall":"edge","Object library":"object"}.get(tab,"")
	paint_tools.visible=tab=="Floor"
	trim_button.visible=paint_tools.visible
	if tab=="Floor":update_floor_button()
	else:
		stamp_button.visible=false
		stamp_button.button_pressed=false
	browser.wall_only=tab=="Wall" and board.wall_mode=="Wall items"
	browser.visible=tab=="Object library" or browser.wall_only
	browser.mounts.visible=not browser.wall_only
	if browser.visible and not returning:browser.populate()
	resize_browser()
	property_heading.visible=tab not in ["Object library","Ceilings","World","Overlays","Person"]
	property_box.visible=property_heading.visible
	if browser.wall_only and browser.current.get("model","")!=Walls.ITEMS[board.wall_id][0]:
		browser.restore_choice(Walls.ITEMS[board.wall_id][0])
	if tab=="Object library" and Cat.entries.get(board.library_id,{}).get("placement")=="wall":
		board.tool="Wall"
		board.wall_id=Cat.entries[board.library_id].title
		board.wall_mode="Wall items"
	surfaces.visible=tab=="Floor" or (tab=="Wall" and board.wall_mode=="Finishes")
	palette.visible=placement!="" and not browser.visible and not surfaces.visible
	model_card.visible=browser.visible
	if model_card.visible:model_card.display(Cat.appearance(browser.current))
	roof_panel.visible=tab=="Ceilings"
	land_panel.visible=tab=="Landscaping"
	select_panel.visible=tab=="Select"
	board.edges.panel.visible=tab=="World"
	taxi_tools.visible=tab=="Portal"
	feature_list.visible=tab not in ["Floor","Wall","Object library","Ceilings","World","Overlays","Person"]
	board.overlays.panel.visible=tab=="Overlays"
	roster.visible=tab=="Person"
	list_title.text={"Region":"Regions","Tower":"Towers","Object":"Requested objects","Object library":"Object library","Floor":"Floor tiles","Wall":"Walls","Select":"Selection","Person":"People","Portal":"Portals"}.get(tab,tab)
	palette.clear()
	if surfaces.visible:
		surfaces.populate(tab,board.floor_id if tab=="Floor" else board.wall_id)
	if not palette.visible:return
	var ids:Array=Walls.HEIGHTS.keys() if board.wall_mode=="Build" else Walls.GROUPS[board.wall_mode]
	for id in ids:
		var title:String=id+("  ·  %s m"%Walls.HEIGHTS[id] if board.wall_mode=="Build" else "")
		var icon:Texture2D
		if board.wall_mode in ["Doors","Windows"]:
			icon=load("res://object_icons/"+Walls.ITEMS[id][0]+".svg")
		if not icon:
			var swatch:=GradientTexture2D.new()
			swatch.width=16
			swatch.height=16
			var grad:=Gradient.new()
			var colour:=Color(Walls.STYLES[id][0]) if Walls.STYLES.has(id) else Cat.tint(id)
			var family:=Walls.Boundaries.family(id)
			if family!="":colour=Color(Walls.Catalog.COLOURS[board.boundary_styles[family]])
			grad.colors=PackedColorArray([colour.lightened(.08),colour.darkened(.16)])
			swatch.gradient=grad
			icon=swatch
		var i:=palette.add_item(title,icon)
		palette.set_item_metadata(i,id)
		if id==board.wall_id:palette.select(i)

func pick_style(i: int):
	apply_style(palette.get_item_metadata(i))

func apply_style(id:String):
	board.cancel()
	board.tool=tab
	match tab:
		"Wall":
			board.wall_id=id
			if board.wall_mode in ["Doors","Windows"]:
				notice("Click a wall, adjust the fitting, then click to place.")
			update_boundary_style()
			hook_state.visible=id=="Coat hooks"
		"Floor":
			board.floor_id=id
			update_floor_button()
			if id.begins_with("road_") and stamp_button.visible:stamp_button.button_pressed=true
		"Object library":
			board.library_id=id
			model_card.display(id)
	board.grab_focus()

func start_doc(doc: Dictionary, new_path: String):
	board.cancel()
	Plan.normalize_positions(doc)
	board.photos=preload("res://photos.gd").new()
	board.photos.images=doc.get("photos",{})
	roster.current=""
	roster.clear_models()
	board.doc=doc.duplicate(false)
	board.doc.erase("photos")
	board.pointer_wall=""
	board.pointer_height=-1.0
	board.site_cache.clear()
	edit_view.forget()
	board.active=""
	board.fitting_id=""
	path=new_path
	if Layers.owner(path):use_project(Layers.owner(path))
	else:list_projects()
	last=JSON.stringify(board.doc)
	saved=last
	previous.clear()
	future.clear()
	board.view_fit()
	refresh()

func changed():
	board.edges.accommodate(board)
	Plan.normalize_positions(board.doc)
	if tab=="Overlays":edit_view.queue_redraw()
	else:edit_view.invalidate()
	var current := JSON.stringify(board.doc)
	if current!=last:
		previous.append(last)
		if previous.size()>100: previous.pop_front()
		future.clear()
		last=current
	update_title()
	if tab=="Floor":refresh()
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
	var kept:Array=board.group.members.keys()
	if board.item().is_empty(): board.active=""
	if kept:
		var here:={}
		for f in board.doc.features:here[f.id]=true
		for id in kept:if here.has(id):board.group.members[id]=true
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
	fitting_buttons.clear()
	sync_lighting()
	edit_view.invalidate()
	update_title()
	feature_list.clear()
	for c in property_box.get_children():
		property_box.remove_child(c)
		c.queue_free()
	if tab=="Person":
		roster.refresh()
		return
	if tab=="Overlays":
		board.overlays.refresh(self)
		return
	if tab=="World":
		board.edges.refresh(self)
		return
	if tab=="Object library":return
	for f in board.doc.features:
		var kind:String=tab
		if tab=="Landscaping":kind="Pool"
		if tab=="Select":kind=board.item().get("kind","")
		if f.kind!=kind:continue
		if tab=="Object" and f.has("model"):continue
		var i := feature_list.add_item("%s   ·   %s"%[f.name,f.kind])
		feature_list.set_item_metadata(i,f.id)
		if f.id==board.active:
			feature_list.select(i)
			feature_list.ensure_current_is_visible()
	if board.group.members:
		var note:=label(property_box,board.group.summary()+" selected")
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var row:=HBoxContainer.new()
		property_box.add_child(row)
		button(row,"Move",start_move)
		button(row,"Copy",board.group.copy)
		button(row,"Delete",remove_selected)
		return
	var f := board.item()
	if f.is_empty():
		if tab=="Floor":label(property_box,"%d painted tiles"%board.doc.floor_tiles.size())
		elif tab=="Wall":label(property_box,"Select a wall to inspect its fittings.")
		else:label(property_box,"Select a feature to edit it.")
		return
	if f.kind=="Person" and roster.roster().has(f.id):
		label(property_box,f.name)
		label(property_box,"ID  "+f.id,12)
		button(property_box,"Edit in People",func():
			roster.current=f.id
			set_tool("Person"))
		var angle=SpinBox.new()
		angle.max_value=360
		angle.suffix="°"
		angle.value=f.get("rotation",0)
		property_box.add_child(angle)
		angle.value_changed.connect(func(v):f.rotation=v;changed())
		button(property_box,"Unplace",remove_selected)
		return
	for key in ["name","width","depth","height","elevation","target_map","target_point","notes"]:
		if f.get("cubicle",false) and key in ["width","height"]:continue
		if f.get("boundary")=="Chain-link" and key=="width":continue
		if not f.has(key) or (f.has("model") and key in ["width","depth","height"]): continue
		var title: String={"asset":"Requested asset","target_map":"Destination map","target_point":"Destination point"}.get(key,key.capitalize())
		if key in ["width","depth","height","elevation"]: title+=" (m)"
		label(property_box,title,12)
		var input := LineEdit.new()
		input.text=str(f[key])
		property_box.add_child(input)
		var apply := commit_field.bind(f,key,input)
		input.focus_exited.connect(apply)
		input.text_submitted.connect(func(_text): board.grab_focus())
	var pts := Plan.points(f)
	if f.kind in ["Region","Floor","Pool","Tower"]:
		label(property_box,"Area   %.2f m²"%Plan.area(pts))
	if f.kind=="Pool":pool_controls(f)
	if f.kind=="Tower":tower_controls(f)
	if f.kind=="Region":
		var picker:=ColorPickerButton.new()
		picker.color=Color(f.get("colour",Plan.REGION_PALETTE[0]))
		picker.edit_alpha=false
		picker.text="Region colour"
		property_box.add_child(picker)
		picker.color_changed.connect(func(c):f.colour=c.to_html(false); board.queue_redraw();edit_view.invalidate())
		picker.popup_closed.connect(changed)
	if f.kind=="Object":
		if f.has("model"):
			var spec:Dictionary=Cat.entries.get(f.model,{})
			if spec.has("variants"):
				var appearance:=Cat.appearance(f).split("|")
				var options:Array=spec.variants[appearance[1]].keys()
				if appearance[1]!="Default":label(property_box,appearance[1])
				if options.size()>1:
					var picker:=option(property_box,options,options.find(appearance[2]))
					picker.item_selected.connect(func(i):Cat.set_state(f,options[i]);changed();refresh())
			if Lib.staffable(f.model):
				label(property_box,"Customer service",12)
				if Lib.shelf(f.model):label(property_box,"Game default is staffed in a shop and self-service anywhere else",11).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				var modes:=Plan.SERVICE_MODES
				var service:=option(property_box,modes.values(),modes.keys().find(f.get("service_mode","")))
				service.item_selected.connect(func(i):
					if i==0:f.erase("service_mode")
					else:f.service_mode=modes.keys()[i]
					changed())
			label(property_box,"Rotation (degrees)",12)
			var angle:=SpinBox.new()
			angle.min_value=-360
			angle.max_value=360
			angle.step=.1
			angle.value=f.get("rotation",0)
			property_box.add_child(angle)
			angle.value_changed.connect(func(value):Cat.set_rotation(f,value);changed())
			button(property_box,"Rotate 90°",func():
				Cat.set_rotation(f,f.get("rotation",0)+90)
				changed()
				refresh())
		else:
			label(property_box,"Requested asset · awaiting model",12)
			var models:=OptionButton.new()
			models.fit_to_longest_item=false
			for id in Cat.options("object"):
				models.add_item(Cat.entries[id].title)
				models.set_item_metadata(models.item_count-1,id)
			property_box.add_child(models)
			if models.item_count:
				button(property_box,"Replace with model",func():
					var original_name:String=f.name
					var base_height:float=f.get("elevation",0)
					board.bind_model(f,models.get_item_metadata(models.selected))
					f.elevation=base_height
					f.name=original_name
					changed()
					refresh())
	if f.kind=="Wall":
		label(property_box,"Length   %.2f m"%pts[0].distance_to(pts[1]))
		if f.has("boundary"):
			label(property_box,f.boundary+" finish")
			var choices:Array=Walls.Catalog.FINISHES[f.boundary]
			var finish:=option(property_box,choices,choices.find(f.finish))
			finish.item_selected.connect(func(i):
				f.finish=choices[i]
				changed())
		wall_fittings(f)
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
		x_field.text=String.num(pts[i].x,3)
		z_field.text=String.num(pts[i].y,3))
	button(property_box,"Set point position",func():
		if not x_field.text.is_valid_float() or not z_field.text.is_valid_float():
			notice("Enter two coordinates in metres.")
			return
		var point := Vector2(x_field.text.to_float(),z_field.text.to_float())
		if not point.is_finite(): return
		var revised := pts.duplicate()
		revised[point_choice.selected]=point
		if (f.kind in ["Region","Floor","Pool","Tower"] and not Plan.polygon_ok(revised)) or (f.kind=="Wall" and revised[0].distance_to(revised[1])<.001):
			notice("That position would collapse or cross the outline.")
			return
		if f.kind=="Pool" and board.land.Terrain.overlaps(board.doc,revised,f.id):
			notice("Pools cannot overlap.")
			return
		if f.kind=="Wall" and not Walls.sync_move(board.doc,f,pts,revised):
			notice("That edit conflicts with a connected wall or fitting.")
			return
		f.points=Plan.point_array(revised)
		changed()
		refresh())
	button(property_box,"Delete feature",remove_selected)

func tower_controls(f:Dictionary):
	label(property_box,"Floors above",12)
	var many:=SpinBox.new()
	many.min_value=1
	many.max_value=Tower.MOST
	many.value=f.get("floors",Tower.FLOORS)
	property_box.add_child(many)
	label(property_box,"Walls and windows",12)
	var looks:Array=Tower.LOOKS.keys()
	var pick:=option(property_box,looks,maxi(0,looks.find(f.get("look",""))))
	pick.item_selected.connect(func(i):f.look=looks[i];changed())
	var tall:=label(property_box,"%.1f m above the roof"%Tower.high(f))
	many.value_changed.connect(func(n):
		f.floors=int(n)
		tall.text="%.1f m above the roof"%Tower.high(f)
		changed())
	label(property_box,"Seen in Walk, and in first person in the game. Hidden in every other view.",11).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func wall_fittings(f:Dictionary):
	for it in f.inserts:
		var heading:=HBoxContainer.new()
		property_box.add_child(heading)
		var name_button:=button(heading,it.asset,select_fitting.bind(it.id))
		name_button.alignment=HORIZONTAL_ALIGNMENT_LEFT
		name_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		name_button.toggle_mode=true
		name_button.set_pressed_no_signal(board.fitting_id==it.id)
		fitting_buttons[it.id]=name_button
		var remove:=button(heading,"×",func():
			f.inserts.erase(it)
			if board.fitting_id==it.id:board.fitting_id=""
			changed()
			refresh())
		remove.tooltip_text="Remove "+it.asset
		remove.custom_minimum_size=Vector2(26,26)
		remove.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		for state in ["normal","hover","pressed"]:
			var circle:=style("#684348" if state=="hover" else "#38494e",14)
			for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:circle.set_content_margin(side,0)
			remove.add_theme_stylebox_override(state,circle)
		var problem:=Walls.valid_insert(f,it,board.doc.features)
		if problem!="":label(property_box,problem,12)
		var row:=HBoxContainer.new()
		property_box.add_child(row)
		var along:=coordinate_field(row,"Along",it.u)
		var height:=coordinate_field(row,"Base",it.y)
		height.editable=it.asset not in Walls.GROUPS.Doors
		for field in [along,height]:
			field.focus_entered.connect(select_fitting.bind(it.id))
			field.text_submitted.connect(func(_text):
				if not along.text.is_valid_float() or not height.text.is_valid_float():
					notice("Enter a number in metres.")
					return
				apply_position(f,it,float(along.text),float(height.text)))
		button(property_box,"Move position",begin_position.bind(f,it))

		var spec:Dictionary=Cat.entries.get(Walls.ITEMS[it.asset][0],{})
		if it.asset=="Picture frame":
			picture_controls(it,spec)
		elif spec.has("variants"):
			var look:=Walls.fitting_appearance(it).split("|")
			if look[1]!="Default":label(property_box,look[1],12)
			var states:Array=spec.variants[look[1]].keys()
			if states.size()>1:
				var picker:=option(property_box,states,states.find(look[2]))
				picker.item_selected.connect(func(i):
					it.state=states[i]
					board.fitting_id=it.id
					changed()
					refresh())
		if it.asset=="Coat hooks":
			button(property_box,"Clear hooks" if it.get("occupied",false) else "Hang clothes",func():it.occupied=not it.get("occupied",false);changed();refresh())
		if it.asset in Walls.Catalog.CURTAINS:
			var fabrics:Array=Walls.Curtains.STYLES.keys()
			var fabric:=option(property_box,fabrics,fabrics.find(Walls.Curtains.style_of(it)))
			fabric.item_selected.connect(func(i):
				it.variant=fabrics[i]
				board.fitting_id=it.id
				changed()
				refresh())
			button(property_box,"Close curtains" if it.open else "Open curtains",func():it.open=not it.open;changed();refresh())
			button(property_box,"Hang on the other side",func():it.side="B" if it.side=="A" else "A";changed();refresh())
		if it.asset in Walls.Catalog.OPENING:
			button(property_box,"Close window" if it.open else "Open window",func():it.open=not it.open;changed();refresh())
			if it.asset!="Sash window":
				button(property_box,"Open inwards" if not it.get("reverse_swing",false) else "Open outwards",func():
					it.reverse_swing=not it.get("reverse_swing",false)
					changed()
					refresh())
		if it.asset in Walls.GROUPS.Doors:
			button(property_box,"Close door" if it.open else "Open door",func():it.open=not it.open;changed();refresh())
			if it.asset not in Walls.Catalog.SHUTTERS and it.asset!="Elevator doors" and not it.asset.ends_with("double doors"):button(property_box,"Swap hinge side",func():it.flip=not it.flip;changed();refresh())
			if it.asset not in Walls.Catalog.SHUTTERS and it.asset!="Elevator doors":
				button(property_box,"Reverse swing" if not it.get("reverse_swing",false) else "Restore swing",func():
					it.reverse_swing=not it.get("reverse_swing",false)
					changed()
					refresh())
	if fitting_buttons.has(board.fitting_id):
		reveal_fitting.call_deferred(board.fitting_id)

func picture_controls(it:Dictionary,spec:Dictionary):
	var look:=Walls.fitting_appearance(it).split("|")
	var styles:Array=spec.variants.keys()
	var style:=option(property_box,styles,styles.find(look[1]))
	style.item_selected.connect(func(i):
		it.variant=styles[i]
		board.fitting_id=it.id
		changed()
		refresh())
	var prints:Array=spec.variants[look[1]].keys()
	var index:=prints.find(look[2])
	var thumb:=TextureRect.new()
	thumb.custom_minimum_size=Vector2(144,96)
	thumb.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	property_box.add_child(thumb)
	if it.has("photo"):
		index=prints.size()
		prints.append("Imported photo")
		thumb.texture=board.photos.texture(it.photo)
	else:thumb.texture=Cat.kit_texture(look[0],look[1],look[2])
	var art:=option(property_box,prints,index)
	art.item_selected.connect(func(i):
		if i>=spec.variants[look[1]].size():return
		it.erase("photo")
		it.state=prints[i]
		board.fitting_id=it.id
		changed()
		refresh())
	button(property_box,"Import photo…",func():
		select_fitting(it.id)
		action="photo"
		dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
		dialog.filters=PackedStringArray(["*.jpg,*.jpeg,*.png,*.webp ; Pictures"])
		dialog.title="Import picture into map"
		dialog.current_file=""
		dialog.popup_centered_ratio(.75))

func import_picture(target:String):
	for it in board.item().get("inserts",[]):
		if it.id!=board.fitting_id or it.asset!="Picture frame":continue
		var key:String=board.photos.import_file(target)
		if key.is_empty():
			notice("Could not read the picture. Choose a JPEG, PNG or WebP file.")
			return
		it.photo=key
		changed()
		refresh()
		notice("Photo added to this map.")
		return

func reveal_fitting(id:String):
	if board.fitting_id==id and fitting_buttons.has(id):scroll.ensure_control_visible(fitting_buttons[id])

func select_fitting(id:String):
	board.fitting_id=id
	for key in fitting_buttons:fitting_buttons[key].set_pressed_no_signal(key==id)
	board.queue_redraw()
	edit_view.queue_redraw()

func apply_position(wall:Dictionary,it:Dictionary,u:float,y:float)->bool:
	if not is_finite(u) or not is_finite(y):return false
	var candidate:=it.duplicate()
	candidate.u=Plan.metres(u)
	candidate.y=Plan.metres(y)
	var reason:=Walls.valid_insert(wall,candidate,board.doc.features)
	if reason!="":
		notice(reason)
		return false
	it.merge(candidate,true)
	changed()
	refresh()
	return true

func begin_position(wall:Dictionary,it:Dictionary,placing:=false):
	if not placing:select_fitting(it.id)
	moving={"wall":wall,"it":it,"placing":placing}
	move_offset=Vector2.ZERO
	board.fitting_preview=it.duplicate()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	update_fitting()

func update_fitting():
	var it:=board.fitting_preview
	var reason:=Walls.valid_insert(moving.wall,it,board.doc.features)
	ghost.show_fitting(board,edit_view,moving.wall,reason=="")
	notice("%.3f m along · %.3f m base · "%[it.u,it.y]+("Click to place · Right-click cancels" if reason=="" else reason))

func end_position(commit:bool):
	var candidate:=board.fitting_preview
	var placing:bool=moving.placing
	if commit and placing:
		var reason:=Walls.valid_insert(moving.wall,candidate,board.doc.features)
		if reason!="":
			notice(reason)
			return
		moving.wall.inserts.append(candidate)
		changed()
		refresh()
	elif commit and not apply_position(moving.wall,moving.it,candidate.u,candidate.y):return
	ghost.clear()
	moving={}
	board.fitting_preview={}
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	edit_view.invalidate()
	board.queue_redraw()
	if placing and not commit:idle_select()
	else:notice("Fitting positioned." if commit else "Move cancelled.")

func position_input(event):
	if event is InputEventMouseMotion:
		var ends:=Plan.points(moving.wall)
		var direction:=ends[0].direction_to(ends[1])
		var screen_axis:=direction
		if edit_view.visible and edit_view.scene:
			screen_axis=edit_view.project(ends[0]+direction)-edit_view.project(ends[0])
		move_offset+=Vector2(event.relative.x*(-1 if screen_axis.x<0 else 1),-event.relative.y)/board.zoom
		var it:Dictionary=moving.it
		board.fitting_preview.u=Plan.metres(it.u+move_offset.x)
		if it.asset not in Walls.GROUPS.Doors and not (it.asset in Walls.Catalog.CURTAINS and Walls.Curtains.tall(it.asset)):board.fitting_preview.y=Plan.metres(it.y+move_offset.y)
		update_fitting()
		edit_view.queue_redraw()
		board.queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:end_position(true)
		elif event.button_index==MOUSE_BUTTON_RIGHT:end_position(false)
	elif event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:end_position(false)


func coordinate_field(parent: Control, axis: String, value: float) -> LineEdit:
	label(parent,axis,12)
	var field := LineEdit.new()
	field.custom_minimum_size.x=52
	field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	field.text=String.num(value,3)
	parent.add_child(field)
	return field

func commit_field(f: Dictionary,key: String,input: LineEdit):
	if f!=board.item(): return
	var value: Variant=input.text.strip_edges()
	if key in ["width","depth","height","elevation"]:
		if not value.is_valid_float() or not is_finite(value.to_float()) or (key!="elevation" and value.to_float()<=0) or absf(value.to_float())>10000:
			input.text=str(f[key])
			notice("Enter a dimension greater than zero and at most 10,000 m.")
			return
		value=Plan.metres(value.to_float())
		if key!="elevation" and value<=0:return
		input.text=String.num(value,3)
	if key=="name" and value=="": value=f.kind
	if f.get(key,"")==value: return
	var original=f.get(key,"")
	f[key]=value
	if f.kind=="Wall" and key in ["width","height"]:
		var reason:=Walls.layout_conflict(board.doc.features,[f.id])
		if reason!="":
			f[key]=original
			input.text=str(original)
			notice(reason)
			return
	if key=="name":
		input.text=value
		for i in feature_list.item_count:
			if feature_list.get_item_metadata(i)==f.id:
				feature_list.set_item_text(i,"%s   ·   %s"%[value,f.kind])
	changed()

func guard_remove_person(id):
	var prompt=ConfirmationDialog.new()
	add_child(prompt)
	prompt.dialog_text="Remove "+roster.roster()[id].name+" and their placement from this map?"
	prompt.ok_button_text="Remove"
	prompt.confirmed.connect(func():
		board.cancel()
		var f=roster.find_person(id)
		if f:board.doc.features.erase(f)
		board.doc.people.erase(id)
		board.active=""
		changed()
		refresh())
	prompt.visibility_changed.connect(func():
		if not prompt.visible:prompt.queue_free())
	prompt.popup_centered()

func remove_selected():
	if board.group.members:
		var gone:Dictionary=board.group.members.duplicate()
		board.cancel()
		board.doc.features=board.doc.features.filter(func(f):return not gone.has(f.id))
		board.choose("")
		changed()
		notice("%d things deleted. Undo brings them back."%gone.size())
		return
	var f := board.item()
	if f.is_empty(): return
	board.cancel()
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
	elif Layers.project: dialog.current_dir=Layers.project.path_join("maps") if DirAccess.dir_exists_absolute(Layers.project.path_join("maps")) else Layers.project
	elif dialog.current_dir.begins_with("res:"): dialog.current_dir=OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if which!="open":
		var stem := "untitled" if path.is_empty() else path.get_file().get_basename()
		dialog.current_file=stem+(".html" if which=="export" else ".map")
	dialog.popup_centered_ratio(.75)

func file_chosen(target: String):
	match action:
		"photo": import_picture(target)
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
		notice("A valid version 3 Wayward map is required.")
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
	Plan.normalize_positions(board.doc)
	var data:Dictionary=board.doc.duplicate(false)
	var images:Dictionary=board.photos.used(data)
	if not images.is_empty():data.photos=images
	if write_file(target,JSON.stringify(data,"  ")+"\n"):
		path=target
		if Layers.owner(path):use_project(Layers.owner(path))
		saved=last
		update_title()
		notice("Saved "+target.get_file())

func open_preview():
	board.cancel()
	preview=Preview.new()
	preview.roster=roster
	preview.photos=board.photos
	add_child(preview)
	var focus: Vector2=board.centre
	var f := board.item()
	if f.get("kind","") in ["Person","Portal"]: focus=Plan.points(f)[0]
	var visible_doc:=board.doc.duplicate(false)
	visible_doc.features=board.ordered(true)
	if board.visibility_level==0:
		visible_doc.floor_tiles={}
		visible_doc.erase("natural_water")
		visible_doc.erase("ceilings")
	preview.build(visible_doc,focus,board.size.y/board.zoom)
	sync_lighting()
	preview.boundaries.visible=region_overlay.button_pressed
	sheet.hide()
	preview_ui.show()

var brochure
func open_brochure():
	board.cancel()
	Plan.normalize_positions(board.doc)
	var shown:Dictionary=board.doc.duplicate(false)
	shown.photos=board.photos.used(shown)
	brochure=preload("res://brochure/brochure.gd").new()
	add_child(brochure)
	brochure.closed.connect(func():
		brochure=null
		sheet.show()
		board.grab_focus())
	sheet.hide()
	var place=preload("res://brochure/destination.gd").from_map(path,shown)
	var which:=-1
	for i in place.floors.size():
		if is_same(place.floors[i].doc,shown):which=i
	brochure.open(ProjectSettings.globalize_path("res://").path_join("..").simplify_path(),place,-1 if which==place.start else which)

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
	if not moving.is_empty():
		position_input(e)
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(brochure):return
	if not e is InputEventKey or not e.pressed or e.echo: return
	if is_instance_valid(preview):
		if e.keycode==KEY_ESCAPE:
			close_preview()
			get_viewport().set_input_as_handled()
		return
	if dialog.visible or confirm.visible or roster.dialog.visible: return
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
	elif not ctrl and e.keycode==KEY_R and board.tool=="Floor":rotate_floor()
	elif ctrl and e.keycode==KEY_Z:
		if e.shift_pressed: redo()
		else: undo()
	elif ctrl and e.keycode==KEY_Y: redo()
	elif ctrl and e.keycode==KEY_C: board.group.copy()
	elif ctrl and e.keycode==KEY_V: start_paste()
	elif e.keycode==KEY_DELETE: remove_selected()
	elif e.keycode==KEY_ESCAPE: cancel_action()
	elif not ctrl and e.keycode==KEY_M:start_move()
	elif e.keycode==KEY_ENTER: board.finish()
	else: return
	get_viewport().set_input_as_handled()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not moving.is_empty():end_position(false)
		if is_instance_valid(board) and board.turning:cancel_action()
		if is_instance_valid(ghost) and ghost.is_node_ready():ghost.hide()
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		var focus := get_viewport().gui_get_focus_owner()
		if focus: focus.release_focus()
		guard(func(): get_tree().quit())

func select_controls():
	label(select_panel,"What can be selected",12)
	var ticks:=GridContainer.new()
	ticks.columns=2
	select_panel.add_child(ticks)
	var boxes:=[]
	for pair in board.group.KINDS:
		var tick:=CheckBox.new()
		tick.text=pair[1]
		tick.button_pressed=true
		tick.add_theme_font_size_override("font_size",12)
		tick.toggled.connect(func(on):
			board.group.allowed[pair[0]]=on
			board.group.drop_unticked())
		ticks.add_child(tick)
		boxes.append(tick)
	var row:=HBoxContainer.new()
	select_panel.add_child(row)
	button(row,"All",func():for t in boxes:t.button_pressed=true)
	button(row,"None",func():for t in boxes:t.button_pressed=false)
	button(row,"Paste",start_paste)

func ceiling_controls():
	var tool=board.ceilings
	var modes:=["Brush","Rectangle","Room"]
	var picker:=option(roof_panel,["Brush","Rectangle","Fill enclosed room"],0)
	var styles:=option(roof_panel,Plan.FINISHES,0)
	styles.item_selected.connect(func(i):tool.finish=Plan.FINISHES[i])
	var row:=HBoxContainer.new()
	roof_panel.add_child(row)
	label(row,"Height (m)")
	var h:=SpinBox.new()
	h.min_value=1.8
	h.max_value=20
	h.step=.05
	h.value=tool.height
	h.value_changed.connect(func(n):tool.height=n)
	row.add_child(h)
	var width:=option(roof_panel,["1 m","3 × 3 m","5 × 5 m","9 × 9 m"],0)
	width.item_selected.connect(func(i):tool.width=[1,3,5,9][i])
	for entry in [["Erase","erase"],["Trim at walls","trim"],["Show coverage","overlay"]]:
		var toggle:=CheckButton.new()
		toggle.text=entry[0]
		toggle.button_pressed=tool.get(entry[1])
		toggle.toggled.connect(func(on):
			tool.set(entry[1],on)
			board.queue_redraw()
			edit_view.queue_redraw())
		roof_panel.add_child(toggle)
		if entry[1]=="trim":
			picker.item_selected.connect(func(i):
				tool.cancel()
				tool.mode=modes[i]
				width.visible=i==0
				toggle.visible=i!=2
				board.queue_redraw()
				edit_view.queue_redraw())
	var hint:=label(roof_panel,"Room fill follows walls across doors and windows. Height is measured from map zero. Teal = plaster, blue = acoustic tiles, amber = timber.",13)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func land_controls():
	var modes:=["Set height","Raise","Lower","Ramp","Reset","Pool","Flow arrow","Dig and fill","Water only","Drain"]
	var picker:=option(land_panel,modes,0)
	var value_row:=HBoxContainer.new()
	land_panel.add_child(value_row)
	var title:=label(value_row,"Height (m)")
	var value:=SpinBox.new()
	value.min_value=-100
	value.max_value=100
	value.step=.05
	value.value=board.land.value
	value_row.add_child(value)
	value.value_changed.connect(func(n):
		if board.land.water_mode():board.land.water_level=n
		else:board.land.value=n)
	var sample:=CheckBox.new()
	sample.text="Use starting height"
	sample.button_pressed=board.land.sample_start
	land_panel.add_child(sample)
	sample.toggled.connect(func(on):
		board.land.sample_start=on
		value_row.visible=not on
		board.queue_redraw()
		edit_view.queue_redraw())
	var depth_row:=HBoxContainer.new()
	land_panel.add_child(depth_row)
	label(depth_row,"Dig depth (m)")
	var depth:=SpinBox.new()
	depth.min_value=.01
	depth.max_value=5
	depth.step=.01
	depth.value=board.land.dig_depth
	depth_row.add_child(depth)
	depth.value_changed.connect(func(n):board.land.dig_depth=n)
	var overlay:=CheckBox.new()
	overlay.text="Water depth overlay"
	land_panel.add_child(overlay)
	overlay.toggled.connect(func(on):
		board.land.show_depth=on
		edit_view.invalidate()
		board.queue_redraw())
	var width:=option(land_panel,["1 corner","3 × 3 corners","5 × 5 corners","9 × 9 corners"],0)
	width.item_selected.connect(func(i):board.land.width=[1,3,5,9][i])
	var hint:=label(land_panel,"",13)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var choose:=func(i):
		board.cancel()
		board.land.mode=modes[i]
		board.tool="Pool" if i==5 else "Landscaping"
		board.filter_kind=""
		board.grab_focus()
		title.text="End (m)" if i==3 else ("Step (m)" if i in [1,2] else "Height (m)")
		if i>=7:title.text="Surface (m)"
		value.set_value_no_signal(board.land.water_level if i>=7 else board.land.value)
		depth_row.visible=i==7
		sample.visible=i==7
		value_row.visible=i<4 or i==8 or (i==7 and not board.land.sample_start)
		edit_view.queue_redraw()
		width.visible=i<5 or i>=7
		for j in 4:
			var span:int=[1,3,5,9][j]
			width.set_item_text(j,("%d × %d m" if i>=7 else "%d × %d corners")%[span,span])
		hint.text=["Drag to flatten at this height.","Raise each point once per stroke.","Lower each point once per stroke.","Drag from the starting height to the chosen end height.","Drag to restore zero height.","Click corners. Close on the first point or press Enter.","Drag inside a pool to set a gentle current. Click to clear.","Drag to dig. Banks extend beyond the brush. Start in water to match its level.","Paint a level surface above existing terrain.","Remove water and keep the bed."][i]
		board.queue_redraw()
	picker.item_selected.connect(choose)
	choose.call(0)
	label(land_panel,"Gold · Walk below 10 cm\nTurquoise · Wade 10–75 cm\nBlue · Swim above 75 cm",12)
	label(land_panel,"Getting in and out of a pool",12)
	var gear:=HBoxContainer.new()
	land_panel.add_child(gear)
	for it in [["Steps","pool_steps","Tiled steps"],["Ladder","pool_steps","Steel ladder"],["Board","diving_board","Low springboard"],["High board","diving_board","High springboard"]]:
		var add:=button(gear,it[0],func():
			set_tool("Object library")
			browser.choose([it[1],it[2]])
			notice("Point at the edge of a pool. It turns to face the water. Hold Alt to place it freely."))
		add.tooltip_text="Place against the edge of a pool"
	label(land_panel,"Pools",14)

func pool_controls(f:Dictionary):
	for key in ["rim","basin_depth"]:
		var row:=HBoxContainer.new()
		property_box.add_child(row)
		var field:=coordinate_field(row,"Rim (m)" if key=="rim" else "Depth (m)",f[key])
		var apply:=func():
			if f!=board.item():return
			var n:=Plan.metres(field.text.to_float())
			if field.text.is_valid_float() and is_finite(n) and absf(n)<=10000 and (key=="rim" or n>=.15):
				f[key]=n
				changed()
			field.text=String.num(f[key],3)
		field.focus_exited.connect(apply)
		field.text_submitted.connect(func(_text):field.release_focus())
	var filled:=CheckButton.new()
	filled.text="Water"
	filled.button_pressed=f.filled
	property_box.add_child(filled)
	filled.toggled.connect(func(on):f.filled=on;changed())
	if Vector2(f.flow[0],f.flow[1]).length()>0:
		button(property_box,"Clear current",func():f.flow=[0,0];changed();refresh())
