extends VBoxContainer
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
	catalogue=JSON.parse_string(FileAccess.get_file_as_string(ui.library+"/clothing/attached.json"))
	ui._label(self,"3D clothing   ·   One optional item per slot",ui.MUTED,14)
	var grid=GridContainer.new()
	grid.columns=2
	add_child(grid)
	for key in SLOTS:
		var b=ui._button(grid,"",pick.bind(key))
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
	remove=ui._button(row,"Remove",clear_slot)
	choices.custom_minimum_size.y=246
	choices.fixed_icon_size=Vector2i(48,48)
	choices.add_theme_constant_override("v_separation",8)
	choices.item_selected.connect(choose)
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
		tucked=ArrayMesh.new()
		for i in original.get_surface_count():
			var a=original.surface_get_arrays(i)
			var positions=a[Mesh.ARRAY_VERTEX]
			var uv=a[Mesh.ARRAY_TEX_UV]
			if i!=1:
				for j in positions.size():
					if uv[j].y>=0.:continue
					var p=positions[j]/stage.spec.scale
					if p.y<1.66:continue
					var cap=Vector3(p.x,minf(p.y,1.818),p.z+.006)
					var radius=Vector2(cap.x/.104,cap.z/.114).length()
					var limit=1.-.38*smoothstep(1.748,1.82,cap.y)
					var factor=limit/maxf(limit,radius)
					cap.x*=factor
					cap.z=cap.z*factor-.006
					positions[j]=p.lerp(cap,smoothstep(1.66,1.71,p.y))*stage.spec.scale
			a[Mesh.ARRAY_VERTEX]=positions
			tucked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			tucked.surface_set_material(i,original.surface_get_material(i))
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
	node.mesh=Builder.new().make(preview,design,entry.item,entry.variant)
	node.skin=preview.body_mesh.skin
	node.skeleton=NodePath("..")
	preview.rig.add_child(node)
	pieces[key]=node

func pick(key):
	selected=key
	buttons[key].button_pressed=true
	choices.clear()
	for item in catalogue:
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
	note.text=worn[selected].item.description if not remove.disabled else "Select a piece to wear it over the base layer."
	if selected=="head":note.text+="\nHair tucks under hats during fitting."

func choose(row):
	worn[selected]=choices.get_item_metadata(row)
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
