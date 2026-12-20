extends HBoxContainer
const Rules=preload("res://wardrobe_rules.gd")
const SLOTS=Rules.SLOTS
const J=preload("res://jewellery.gd")
const G=preload("res://garment.gd")
const Outer=preload("res://outerwear_mesh.gd")
const COLOURS=["305a50","61512e","","61512e","513c61"]
var editor
var slots={}
var diagram=Control.new()
var list=VBoxContainer.new()
var area="tops"
var filter=OptionButton.new()
var caption:Label
var percentages:Button
var slot_row:HBoxContainer
var probability_title:Label
var data={}
var rules={}
var worn={}
var nodes=[]
var tucked=false
var fabric=G.new()
var jewels=J.new()

static func catalogue(w):
	return Rules.catalogue(w.clothing.garments,w.attached.catalogue,w.catalogue)

func build(owner_ui):
	editor=owner_ui
	var ui=editor.ui
	custom_minimum_size.y=420
	add_theme_constant_override("separation",18)
	diagram.size_flags_horizontal=SIZE_EXPAND_FILL
	diagram.size_flags_stretch_ratio=1.35
	diagram.custom_minimum_size.x=400
	add_child(diagram)
	diagram.draw.connect(figure)
	diagram.resized.connect(layout)
	for key in SLOTS:
		var b=ui._button(diagram,"",select_area.bind(key))
		b.add_theme_font_size_override("font_size",12)
		b.clip_text=true
		slots[key]=b
	var right=VBoxContainer.new()
	right.size_flags_horizontal=SIZE_EXPAND_FILL
	right.custom_minimum_size.x=368
	add_child(right)
	var row=ui._row(right)
	for name in ["Show all","Show selected","Show unselected"]:filter.add_item(name)
	filter.item_selected.connect(func(_i):refresh())
	row.add_child(filter)
	ui._button(row,"Try outfit",try_on)
	percentages=ui._button(row,"%",refresh)
	percentages.custom_minimum_size.x=38
	percentages.toggle_mode=true
	percentages.button_pressed=true
	percentages.tooltip_text="Show or hide wear probability and relative weights"
	probability_title=ui._label(right,"Wear probability",ui.TEAL,13)
	probability_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	slot_row=ui._row(right)
	caption=ui._label(slot_row,"",ui.TEAL)
	caption.size_flags_horizontal=SIZE_EXPAND_FILL
	var scroll=ScrollContainer.new()
	scroll.size_flags_vertical=SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	list.size_flags_horizontal=SIZE_EXPAND_FILL
	scroll.add_child(list)

func layout():
	var step=diagram.size/Vector2(5,6)
	for key in SLOTS:
		var pos=SLOTS[key]
		var b=slots[key]
		b.size=Vector2(step.x-6,step.y-12)
		b.position=Vector2(pos[1],pos[2])*step+Vector2(3,6)

func figure():
	var unit=diagram.size/Vector2(5,6)
	var c=Color("76939e")
	diagram.draw_circle(unit*Vector2(2.5,.64),unit.x*.29,c)
	diagram.draw_rect(Rect2(unit*Vector2(2.15,1.12),unit*Vector2(.7,1.87)),c)
	for s in [-1,1]:
		diagram.draw_line(unit*Vector2(2.5+.26*s,1.22),unit*Vector2(2.5+.84*s,2.73),c,unit.x*.19,true)
		diagram.draw_line(unit*Vector2(2.5+.18*s,3.08),unit*Vector2(2.5+.36*s,5.65),c,unit.x*.26,true)
		diagram.draw_line(unit*Vector2(2.5+.36*s,5.56),unit*Vector2(2.5+.6*s,5.56),c,unit.x*.18,true)

func select_area(key):
	area=key
	refresh()
	if editor.has_method("slot_changed"):editor.slot_changed()

func probability(parent,field,key=""):
	if not percentages.button_pressed:return
	var slider=preload("res://probability_slider.gd").new()
	slider.custom_minimum_size.x=112
	slider.tooltip_text="Chance to wear this slot" if field=="chance" else "Relative weight among available choices"
	parent.add_child(slider)
	var value=editor.ui._label(parent,"",editor.ui.TEAL,13)
	value.custom_minimum_size.x=98
	var target=area
	var mode=editor.scope
	var sync=func():
		var rule=rules.get(target,{})
		slider.configure(Rules.probability_value(rule,target,field,key,"mara"),
			Rules.probability_value(rule,target,field,key,"leo"),mode,value)
	sync.call()
	slider.value_changed.connect(func(v):
		if not rules.has(target):rules[target]={"groups":{},"items":{}}
		var entry=rules[target]
		if mode:
			if not entry.has("overrides"):entry.overrides={}
			if not entry.overrides.has(mode):entry.overrides[mode]={}
			entry=entry.overrides[mode]
		else:
			# A shared edit resets only this slider, preserving other differences.
			for frame in entry.get("overrides",{}).values():
				if field=="chance":frame.erase(field)
				else:frame.get(field,{}).erase(key)
		if field=="chance":entry.chance=v
		else:
			if not entry.has(field):entry[field]={}
			entry[field][key]=v
		sync.call()
		editor.dirty=true)

func refresh():
	probability_title.visible=percentages.button_pressed
	for child in slot_row.get_children():
		if child!=caption:
			slot_row.remove_child(child)
			child.queue_free()
	probability(slot_row,"chance")
	for b in list.get_children():
		list.remove_child(b)
		b.queue_free()
	for key in slots:
		var b=slots[key]
		var count=0
		var names=[]
		for item in data[key]:
			if Rules.allows(rules,key,item):
				count+=1
				names.append(item[3])
		b.text=str(count) if count else SLOTS[key][0]
		b.tooltip_text=SLOTS[key][0]+"  ·  "+", ".join(names)
		var bg=StyleBoxFlat.new()
		bg.bg_color=Color(COLOURS[SLOTS[key][1]])
		bg.set_corner_radius_all(7)
		if key==area:
			bg.set_border_width_all(2)
			bg.border_color=editor.ui.TEAL
		b.add_theme_stylebox_override("normal",bg)
	caption.text=SLOTS[area][0]+"  ·  "+("Base layer" if area in G.SLOTS else ("Attached" if SLOTS[area][1]==4 else "Jewellery"))
	var groups={}
	for item in data[area]:
		if not groups.has(item[0]):groups[item[0]]=[]
		groups[item[0]].append(item)
	for key in groups:
		var shown=[]
		var count=0
		for item in groups[key]:
			var yes=Rules.allows(rules,area,item)
			if yes:count+=1
			if filter.selected==0 or (filter.selected==1)==yes:shown.append(item)
		if not shown:continue
		var group=CheckBox.new()
		group.text=shown[0][1]+"   "+str(count)+"/"+str(groups[key].size())
		group.button_pressed=rules.get(area,{}).get("groups",{}).get(key,false)
		group.modulate=editor.ui.TEAL
		group.tooltip_text="Include or exclude this whole category, including future designs"
		group.toggled.connect(change.bind(key,""))
		var line=editor.ui._row(list)
		group.size_flags_horizontal=SIZE_EXPAND_FILL
		group.clip_text=true
		line.add_child(group)
		if count:probability(line,"group_weights",key)
		for item in shown:
			var box=CheckBox.new()
			box.text=item[3]
			var row=editor.ui._row(list)
			var chip=ColorRect.new()
			chip.custom_minimum_size=Vector2(14,14)
			chip.size_flags_vertical=SIZE_SHRINK_CENTER
			chip.color=Color(item[4])
			row.add_child(chip)
			box.size_flags_horizontal=SIZE_EXPAND_FILL
			box.clip_text=true
			box.tooltip_text=item[3]
			box.add_theme_constant_override("h_separation",12)
			box.button_pressed=Rules.allows(rules,area,item)
			box.toggled.connect(change.bind(key,item[2]))
			row.add_child(box)
			if box.button_pressed:probability(row,"item_weights",item[2])
	if list.get_child_count()==0:editor.ui._label(list,"No matching items",editor.ui.MUTED)

func change(on,group,id):
	if not rules.has(area):rules[area]={"groups":{},"items":{}}
	var rule=rules[area]
	if id:rule.items[id]=on
	else:
		rule.groups[group]=on
		for item in data[area]:
			if item[0]==group:rule.items.erase(item[2])
	editor.dirty=true
	refresh.call_deferred()
	try_on(area,id if on else "")

func clear():
	for node in nodes+jewels.pieces.values():
		if is_instance_valid(node):node.free()
	nodes.clear()
	jewels.pieces.clear()
	if editor.preview.body_mesh:
		editor.preview.body_mesh.set_surface_override_material(0,null)
		if tucked:editor.preview.body_mesh.mesh=editor.preview.detail_meshes.high
	tucked=false

func try_on(requested="",id=""):
	clear()
	var stage=editor.preview
	var w=editor.ui.landing.outfit
	if requested and id:
		# Checking a piece previews just that piece, even at zero probability.
		worn[requested]=id
		if requested=="body" and id.begins_with("nightshirt/"):
			for key in ["tops","bottoms","full","legs"]:worn.erase(key)
		elif requested in ["tops","bottoms","full","legs"] and worn.get("body","").begins_with("nightshirt/"):
			worn.erase("body")
		if requested=="full":
			worn.erase("tops")
			worn.erase("bottoms")
		elif requested in ["tops","bottoms"]:worn.erase("full")
	else:
		worn=Rules.choose(data,rules,editor.d.model)
		if editor.has_method("uniform_selection"):worn=editor.uniform_selection(worn)
	var look=Rules.recipe(worn)
	fabric.items=w.clothing.garments.items
	fabric.worn=look.base
	fabric.fit(stage)
	fabric.display()
	jewels.fit(stage,editor.d)
	for key in look.extras:jewels.wear(key,w.catalogue[look.extras[key]])
	if look.outer.has("head"):
		stage.body_mesh.mesh=Outer.tuck_hair(stage.detail_meshes.high,stage.spec.scale)
		tucked=true
	for key in look.outer:
		var pair=look.outer[key]
		for item in w.attached.catalogue:
			if item.id!=pair[0]:continue
			var node=MeshInstance3D.new()
			node.mesh=Outer.new().make(stage,editor.d,item,pair[1])
			node.skin=stage.body_mesh.skin
			node.skeleton=NodePath("..")
			stage.rig.add_child(node)
			nodes.append(node)
