extends VBoxContainer
const People=preload("res://people_library.gd")
var editor
var sliders={}
var labels={}
var choices={}
var hint:Label

func build(w):
	editor=w
	hint=w.ui._label(self,"",w.ui.MUTED,14)
	for section in ["palette","styles"]:
		w.label(self,"COLOUR PALETTES" if section=="palette" else "HAIRSTYLES")
		sliders[section]={}
		labels[section]={}
		choices[section]={}
		for key in (People.HAIR_PALETTES.keys() if section=="palette" else People.A.Cuts.STYLES):
			if key=="Fixed":continue
			var row=w.row(self)
			var b=w.button(row,key,preview.bind(section,key))
			b.custom_minimum_size.x=260
			b.alignment=HORIZONTAL_ALIGNMENT_LEFT
			choices[section][key]=b
			if section=="palette":
				var colors=People.HAIR_PALETTES[key]
				var strip=Image.create(96,18,false,Image.FORMAT_RGB8)
				for x in 96:strip.fill_rect(Rect2i(x,0,1,18),Color(colors[int(x*colors.size()/96)]))
				b.icon=ImageTexture.create_from_image(strip)
			var slider=HSlider.new()
			slider.size_flags_horizontal=SIZE_EXPAND_FILL
			slider.size_flags_vertical=SIZE_SHRINK_CENTER
			slider.step=1
			row.add_child(slider)
			sliders[section][key]=slider
			var value=w.ui._label(row,"",w.ui.TEAL,14)
			value.custom_minimum_size.x=110
			labels[section][key]=value
			slider.value_changed.connect(set_weight.bind(section,key))

func set_weight(v,section,key):
	for model in editor.targets():editor.frames[model][section][key]=v
	editor.dirty=true
	refresh()

func preview(section,key):
	if section=="styles":editor.choose_cut(People.A.Cuts.STYLES.find(key))
	else:
		editor.d.hair=People.HAIR_PALETTES[key].pick_random()
		editor.hair_color.color=Color(editor.d.hair)
		editor.store_value("hair",editor.d.hair)
		editor.update_tints()
		editor.dirty=true
	refresh()

func refresh():
	var group=editor.kind!="Unique"
	hint.text="Click to preview. Zero excludes a choice. All zero uses the fixed preview." if group else "Click a palette or hairstyle to try it."
	for section in sliders:
		for key in sliders[section]:
			var slider=sliders[section][key]
			var label=labels[section][key]
			slider.visible=group
			label.visible=group
			choices[section][key].modulate=editor.ui.TEAL if key==editor.d.hairstyle else Color.WHITE
			if not group:continue
			var a=editor.frames[editor.targets()[0]][section][key]
			var b=editor.frames[editor.targets()[-1]][section][key]
			slider.set_value_no_signal((a+b)*.5)
			label.text="%d%%"%a if a==b else "F %d  /  M %d"%[a,b]
