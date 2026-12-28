extends VBoxContainer
const Layers=preload("res://layers.gd")
const Builder=preload("res://outerwear_mesh.gd")
const SLOTS={"head":"Head","body":"Body","legs":"Legs","feet":"Feet"}
const ICONS={
	"head":'<path d="M12 29L16 12Q32 3 48 12L52 29Q60 30 62 38Q32 51 2 38Q4 30 12 29Z"/><path fill="#TRIM" d="M13 24Q32 30 51 24L53 31Q32 37 11 31Z"/>',
	"body":'<path d="M21 7L29 15V56H12L14 26L8 51L1 48L7 15ZM43 7L35 15V56H52L50 26L56 51L63 48L57 15Z"/><path fill="#TRIM" d="M21 7L29 19V38L15 14ZM43 7L35 19V38L49 14Z"/>',
	"legs":'<path d="M17 9H47L60 52Q32 62 4 52Z"/><path fill="#TRIM" d="M17 9H47L49 16H15ZM7 43Q32 51 57 43L59 48Q32 56 5 48Z"/>',
	"feet":'<path d="M10 9H35L36 32Q39 37 51 38Q59 39 59 49H7L9 32Z"/><path fill="#TRIM" d="M8 7H37V15H8ZM6 49H60V55H29V52H22V55H6Z"/>'
}
const TEAL=Color("79e3c6")
var wardrobe
var catalogue=[]
var folder="user://wardrobe/attached"
var buttons={}
var worn={}
var pieces={}
var design={}
var tucked:Mesh
var selected="head"
var choices=ItemList.new()
var remove:Button
var title:Label
var note:Label
var icons={}

func icon(key,base,trim):
	var id=key+base+trim
	if not icons.has(id):
		var art='<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" fill="#'+base+'">'+ICONS[key].replace("TRIM",trim)+'</svg>'
		var img=Image.new()
		img.load_svg_from_string(art)
		icons[id]=ImageTexture.create_from_image(img)
	return icons[id]

func build(parent):
	wardrobe=parent
	var ui=parent.ui
	size_flags_horizontal=SIZE_EXPAND_FILL
	add_theme_constant_override("separation",8)
	catalogue=JSON.parse_string(Layers.text(ui.library+"/clothing/attached.json"))
	ui._label(self,"3D clothing   ·   One optional item per slot",ui.MUTED,14)
	var grid=GridContainer.new()
	grid.columns=2
	add_child(grid)
	for key in SLOTS:
		var b=ui._button(grid,"",func():wardrobe.guard(pick.bind(key)))
		b.size_flags_horizontal=SIZE_EXPAND_FILL
		b.custom_minimum_size.y=68
		b.toggle_mode=true
		b.button_group=buttons.head.button_group if buttons else ButtonGroup.new()
		b.add_theme_font_size_override("font_size",14)
		b.add_theme_constant_override("icon_max_width",43)
		b.add_theme_color_override("font_pressed_color",TEAL)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		buttons[key]=b
	var row=ui._row(self)
	title=ui._label(row,"",TEAL,16)
	title.size_flags_horizontal=SIZE_EXPAND_FILL
	remove=ui._button(row,"Remove",func():wardrobe.guard(clear_slot))
	choices.custom_minimum_size.y=130
	choices.fixed_icon_size=Vector2i(48,48)
	choices.add_theme_constant_override("v_separation",8)
	choices.item_selected.connect(func(i):wardrobe.guard(wear.bind(choices.get_item_metadata(i).duplicate())))
	wardrobe.panels[2].sort_bar(self)
	add_child(choices)
	note=ui._label(self,"",ui.MUTED,14)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	pick(selected)

func fit(data):
	design=data
	tucked=null
	pieces.clear()
	for key in worn:rebuild(key)

# Fold bulky hair into the crown on a private copy of the preview mesh.
# Keep the original surfaces, vertex numbering and skin for the base editor.
func show_layers(on):
	for node in pieces.values():node.visible=on
	var stage=wardrobe.preview
	var original=stage.detail_meshes.high
	var body=stage.body_mesh
	if not on or not worn.has("head"):
		body.mesh=original
		return
	if not tucked:
		tucked=Builder.tuck_hair(original,stage.spec.scale)
	body.mesh=tucked

func rebuild(key):
	if pieces.has(key):
		pieces[key].free()
		pieces.erase(key)
	if not worn.has(key):return
	var entry=worn[key]
	var preview=wardrobe.preview
	var node=MeshInstance3D.new()
	node.name=entry.item.id
	var builder=Builder.new()
	node.mesh=builder.make(preview,design,entry.item,entry.variant,true)
	node.set_meta("pattern",builder.sheet)
	node.skin=preview.body_mesh.skin
	node.skeleton=NodePath("..")
	preview.rig.add_child(node)
	pieces[key]=node

func pick(key):
	selected=key
	buttons[key].button_pressed=true
	choices.clear()
	for item in wardrobe.panels[2].ordered(catalogue):
		if item.slot!=key:continue
		for i in item.variants.size():
			var v=item.variants[i]
			var row=choices.add_item(item.name+"   ·   "+v[0],icon(key,v[1],v[2]))
			choices.set_item_metadata(row,{"item":item,"variant":i})
			choices.set_item_tooltip(row,item.description)
			if worn.has(key) and worn[key].item.id==item.id and worn[key].variant==i:choices.select(row)
	refresh()
	if wardrobe.close_up.button_pressed:wardrobe.frame_view(true)

func refresh():
	for key in SLOTS:
		var b=buttons[key]
		if worn.has(key):
			var entry=worn[key]
			var v=entry.item.variants[entry.variant]
			b.text=SLOTS[key]+"   ·   "+v[0]+"\n"+entry.item.name
			b.icon=icon(key,v[1],v[2])
		else:
			b.text=SLOTS[key]+"\nEmpty"
			b.icon=icon(key,"8094a4","435765")
	title.text=SLOTS[selected]
	remove.disabled=not worn.has(selected)
	if wardrobe.panels[2].w:wardrobe.panels[2].select_piece(worn.get(selected,{}))
	note.text=worn[selected].item.description if not remove.disabled else "Select a piece to wear it over the base layer."
	if selected=="head":note.text+="\nHair tucks under hats during fitting."

func sync_selection():
	choices.deselect_all()
	for i in choices.item_count:
		if choices.get_item_metadata(i)==worn.get(selected,{}):choices.select(i)

func choose(row):
	wear(choices.get_item_metadata(row).duplicate())

func wear(entry):
	worn[selected]=entry
	sync_selection()
	rebuild(selected)
	show_layers(true)
	refresh()

func clear_slot():
	worn.erase(selected)
	rebuild(selected)
	show_layers(true)
	choices.deselect_all()
	refresh()

func focus():
	var height={"head":1.685,"body":1.22,"legs":.822,"feet":.17}[selected]
	return wardrobe.preview.origin.to_global(Vector3.UP*height*wardrobe.preview.spec.scale)

func distance():
	return {"head":.79,"body":1.48,"legs":1.1,"feet":.87}[selected]*wardrobe.preview.spec.scale

func load_local():
	catalogue=JSON.parse_string(Layers.text(wardrobe.ui.library+"/clothing/attached.json"))
	for item in catalogue:
		var file=folder.path_join(item.id+".json")
		if FileAccess.file_exists(file):
			var saved=JSON.parse_string(FileAccess.get_file_as_string(file))
			if saved is Dictionary and saved.has("variants") and saved.id==item.id:
				item.merge(saved,true)
		if worn.has(item.slot) and worn[item.slot].item.id==item.id:worn[item.slot].item=item

func preview_settings(data,image):
	var entry=worn[selected]
	var temp=entry.item.duplicate(true)
	temp.settings={str(entry.variant):data.duplicate(true)}
	temp.settings[str(entry.variant)].erase("art")
	var original=entry.item
	entry.item=temp
	rebuild(selected)
	entry.item=original
	var mat=pieces[selected].mesh.surface_get_material(0)
	mat.albedo_texture=ImageTexture.create_from_image(image)

func store(data,image,copy):
	var entry=worn[selected]
	var item=entry.item.duplicate(true)
	var i=entry.variant
	if copy:
		item.variants.append(item.variants[i].duplicate())
		i=item.variants.size()-1
	item.variants[i]=[data.name,data.metal,data.accent,item.variants[i][3]]
	if not item.has("settings"):item.settings={}
	data.art=Marshalls.raw_to_base64(image.save_png_to_buffer())
	item.settings[str(i)]=data
	if not wardrobe.ui.write_data(ProjectSettings.globalize_path(folder.path_join(item.id+".json")),JSON.stringify(item)):return false
	entry.item.merge(item,true)
	entry.variant=i
	rebuild(selected)
	pick(selected)
	return true
