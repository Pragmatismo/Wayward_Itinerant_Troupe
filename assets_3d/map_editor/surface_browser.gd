extends VBoxContainer
## Floor and finish palettes share controls, but keep separate view preferences.
const Cat=preload("res://catalog.gd")
const Walls=preload("res://wall_system.gd")
signal picked(id:String)
var selection:=Label.new()
var layout:=Button.new()
var scroll:=ScrollContainer.new()
var groups:=VBoxContainer.new()
var grid:={"Floor":false,"Wall":false}
var collapsed:={}
var icons:={}
var buttons:={}
var kind:=""
var choice:=""

func _ready():
	var header:=HBoxContainer.new()
	add_child(header)
	selection.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	selection.clip_text=true
	header.add_child(selection)
	header.add_child(layout)
	layout.pressed.connect(func():
		grid[kind]=not grid[kind]
		populate(kind,choice))
	picked.connect(func(id):selection.text=buttons[id].tooltip_text)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y=340
	add_child(scroll)
	groups.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(groups)

func category(id:String)->String:
	if kind=="Wall":
		if id.begins_with("Disco"):return "Dance floor"
		if id.begins_with("Spa"):return "Spa"
		if id.begins_with("Harbour"):return "Harbour"
		match Walls.STYLES[id][2]:
			2,4,5,15,16,19,20,21:return "Wallpaper"
			3,17,18:return "Wainscot & panels"
			6,7,8:return "Tiles"
			1,12,13,14:return "Exterior"
			9,10,11:return "Industrial"
		return "Industrial" if id=="Fair-faced concrete" else "Plain finishes"
	if id.begins_with("dance_"):return "Dance floor"
	if id.begins_with("paving_"):return "Paving"
	match Cat.entries[id].category.get_file():
		"carpets":return "Carpet"
		"tiles":return "Tiles"
		"beach":return "Beach"
		"roads":return "Roads"
		"paths":return "Paths & patios"
		"tennis":return "Tennis"
		"concrete":return "Industrial"
	return "Outdoor"

func populate(mode:String,selected:String):
	if kind!=mode:scroll.scroll_vertical=0
	kind=mode
	choice=selected
	var tiled:bool=grid[kind]
	layout.text="☰ List" if tiled else "▦ Grid"
	if kind=="Wall" and icons.is_empty():render_panels()
	for c in groups.get_children():
		groups.remove_child(c)
		c.queue_free()
	buttons.clear()
	var bins:={}
	var ids:=Walls.STYLES.keys() if kind=="Wall" else Cat.options("surface")
	for id in ids:
		var group:=category(id)
		if not bins.has(group):bins[group]=[]
		bins[group].append(id)
	if kind=="Floor":add_choice(groups,"erase",false)
	var names:=bins.keys()
	names.sort()
	for name in names:
		var header:=Button.new()
		header.alignment=HORIZONTAL_ALIGNMENT_LEFT
		header.toggle_mode=true
		groups.add_child(header)
		var items:Container=HFlowContainer.new() if tiled else VBoxContainer.new()
		groups.add_child(items)
		var key:String=kind+"/"+name
		var toggle:=func(open:bool):
			header.text=("▼  " if open else "▶  ")+name
			items.visible=open
			collapsed[key]=not open
		header.button_pressed=not collapsed.get(key,false)
		toggle.call(header.button_pressed)
		header.toggled.connect(toggle)
		for id in bins[name]:add_choice(items,id,tiled)
	selection.text=buttons[choice].tooltip_text if buttons.has(choice) else ""

func add_choice(parent:Container,id:String,tiled:bool):
	var button:=Button.new()
	var title:String=id if kind=="Wall" else ("Eraser" if id=="erase" else Cat.entries[id].title)
	button.tooltip_text=title
	button.toggle_mode=true
	button.button_pressed=id==choice
	button.clip_text=true
	button.alignment=HORIZONTAL_ALIGNMENT_LEFT
	if not tiled:button.text=title
	if id!="erase":
		var icon:Texture2D=icons[id] if kind=="Wall" else Cat.tile_texture(id)
		if not icon:
			var tint:=GradientTexture2D.new()
			tint.gradient=Gradient.new()
			tint.gradient.colors=PackedColorArray([Cat.tint(id),Cat.tint(id)])
			icon=tint
		button.icon=icon
		button.expand_icon=true
		button.add_theme_constant_override("icon_max_width",56 if tiled else 40)
		button.custom_minimum_size=Vector2(64,64) if tiled else Vector2(0,48)
		if tiled:button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(func():
		if buttons.has(choice):buttons[choice].button_pressed=false
		choice=id
		button.button_pressed=true
		picked.emit(id))
	parent.add_child(button)
	buttons[id]=button

# One offscreen render for the whole catalogue. The same wall materials and
# metre-based UVs show the entire height, including skirting and dado rails.
func render_panels():
	var atlas:=SubViewport.new()
	var columns:=ceili(sqrt(Walls.STYLES.size()))
	const PIXELS=128
	atlas.size=Vector2i.ONE*columns*PIXELS
	atlas.own_world_3d=true
	add_child(atlas)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=columns*Walls.HEIGHTS.Full
	camera.position=Vector3(camera.size*.5,-camera.size*.5,5)
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.94
	camera.environment=env
	atlas.add_child(camera)
	var i:=0
	for id in Walls.STYLES:
		var cell:=Vector2(i%columns,floori(float(i)/columns))
		var panel:=MeshInstance3D.new()
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for uv in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(uv.x,1-uv.y)*Walls.HEIGHTS.Full)
			st.add_vertex(Vector3(uv.x,-uv.y,0)*Walls.HEIGHTS.Full)
		panel.mesh=st.commit()
		panel.material_override=Walls.material(id,true)
		panel.position=Vector3(cell.x,-cell.y,0)*Walls.HEIGHTS.Full
		atlas.add_child(panel)
		var icon:=AtlasTexture.new()
		icon.atlas=atlas.get_texture()
		icon.region=Rect2(cell*PIXELS,Vector2.ONE*PIXELS)
		icon.filter_clip=true
		icons[id]=icon
		i+=1
	atlas.render_target_update_mode=SubViewport.UPDATE_ONCE
