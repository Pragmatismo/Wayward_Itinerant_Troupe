extends RefCounted
const Layers=preload("res://layers.gd")
const T=preload("res://temperament.gd")
var editor
var fields={}
var colours={}
var limits={}
var rolls={}
var styles

func build(w,skin):
	editor=w
	w.label(skin,"BODY HAIR COLOUR")
	for key in T.HAIR:
		var line=w.row(skin)
		var b=w.button(line,key,preview.bind(key))
		b.custom_minimum_size.x=160
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		var chip=ColorRect.new()
		chip.custom_minimum_size.x=34
		line.add_child(chip)
		var slider=preload("res://probability_slider.gd").new()
		slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.add_child(slider)
		var number=w.label(line,"")
		number.custom_minimum_size.x=110
		colours[key]=[b,chip,slider,number]
		slider.value_changed.connect(weight.bind(key))
	var panel=w.page("Personality")
	w.label(panel,"TEMPERAMENT")
	for key in T.TRAITS:
		if key=="fun":w.label(panel,"MAP PREFERENCES   ·   50 keeps the usual attraction")
		var line=w.row(panel)
		var names=T.TRAITS[key]
		w.label(line,names[0]).custom_minimum_size.x=158
		w.ui._label(line,names[1],w.ui.MUTED,14).custom_minimum_size.x=82
		var field=preload("res://clamp_slider.gd").new()
		line.add_child(field)
		field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		field.setup(0,100,1,50)
		fields[key]=field
		field.edited.connect(change.bind(key))
		w.ui._label(line,names[2],w.ui.MUTED,14).custom_minimum_size.x=116
		rolls[key]=w.label(line,"")
		rolls[key].custom_minimum_size.x=32

	w.label(panel,"ANIMATION STYLES   ·   First match wins")
	styles=VBoxContainer.new()
	panel.add_child(styles)

func refresh_styles():
	for child in styles.get_children():
		styles.remove_child(child)
		child.queue_free()
	var chosen=editor.d.get("animation_styles",[])
	var options=chosen.duplicate()
	for id in Layers.dirs(editor.ui.library+"/animations"):
		if id!="default" and id not in options and not id.begins_with("."):options.append(id)
	for id in options:
		var line=editor.row(styles)
		var i=chosen.find(id)
		editor.button(line,("✓  " if i>=0 else "+  ")+id.capitalize(),edit_style.bind(id,0))
		if i>0:editor.button(line,"↑",edit_style.bind(id,-1))
		if i>=0 and i+1<chosen.size():editor.button(line,"↓",edit_style.bind(id,1))
	editor.label(styles,"Default   ·   always last")

func edit_style(id,direction):
	var chosen=editor.d.get("animation_styles",[]).duplicate()
	var i=chosen.find(id)
	if i>=0:chosen.remove_at(i)
	if i<0:chosen.append(id)
	elif direction:chosen.insert(i+direction,id)
	editor.d.animation_styles=chosen
	editor.dirty=true
	refresh_styles()

func change(v,pair,key):
	if pair:limits[key]=pair.duplicate()
	else:limits.erase(key)
	editor.d.personality[key]=clampf(v,pair[0],pair[1]) if pair else v
	rolls[key].text=str(int(editor.d.personality[key])) if pair else ""
	editor.dirty=true

func weight(v,key):
	for model in editor.targets():editor.frames[model].body_palette[key]=v
	editor.dirty=true
	refresh_colours()

func preview(key):
	editor.d.body_hair=T.shade(key)
	editor.dirty=true
	editor.update_tints()
	refresh_colours()

func refresh_colours():
	var w=editor
	for key in colours:
		var c=colours[key]
		var shade=w.d.get("body_hair","")
		c[0].modulate=w.ui.TEAL if (shade in T.HAIR[key] or (not shade and not T.HAIR[key])) else Color.WHITE
		c[1].color=Color(T.HAIR[key][0] if T.HAIR[key] else w.d.hair)
		c[2].visible=w.kind!="Unique"
		c[3].visible=c[2].visible
		if c[2].visible:c[2].configure(w.frames.mara.body_palette[key],w.frames.leo.body_palette[key],w.scope,c[3])

func refresh():
	T.roll(editor.d,{})
	refresh_styles()
	for key in fields:
		var v=editor.d.personality[key]
		fields[key].reset(v,limits.get(key,[]),editor.kind!="Unique")
		rolls[key].text=str(int(v)) if limits.has(key) else ""
	refresh_colours()
