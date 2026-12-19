extends HBoxContainer
const Stage=preload("res://stage.gd")
const Graph=preload("res://interactions.gd")
var ui
var left=Stage.new()
var outfit=preload("res://wardrobe.gd").new()
var picker=OptionButton.new()
var cycle=Button.new()
var info=Label.new()
var entries=[]
var design={}
var style="default"
var look=""
var clock=0.
var walk
var coming=AcceptDialog.new()

func build(owner_ui):
	ui=owner_ui
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_theme_constant_override("separation",0)
	add_child(left)
	left.size_flags_horizontal=SIZE_EXPAND_FILL
	var center=CenterContainer.new()
	center.custom_minimum_size.x=550
	add_child(center)
	var col=VBoxContainer.new()
	center.add_child(col)
	col.add_theme_constant_override("separation",16)
	ui._label(col,"W A Y W A R D    /    3 D",ui.TEAL,15).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	ui._label(col,"Character Studio",Color.WHITE,36).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var grid=GridContainer.new()
	grid.columns=2
	grid.add_theme_constant_override("h_separation",12)
	grid.add_theme_constant_override("v_separation",12)
	col.add_child(grid)
	for i in 4:
		var button=ui._button(grid,["Character","Animation","Wardrobe","People"][i],launch.bind(i))
		button.custom_minimum_size=Vector2(236,149)
		button.add_theme_font_size_override("font_size",22)
		button.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		button.icon=icon_for(i)
		var bg=StyleBoxFlat.new()
		bg.bg_color=Color(["28565a","344969","59445c","384350"][i])
		bg.set_corner_radius_all(14)
		button.add_theme_stylebox_override("normal",bg)
		var hover=bg.duplicate()
		hover.bg_color=bg.bg_color.lightened(.15)
		button.add_theme_stylebox_override("hover",hover)
	ui._label(col,"DEMO CHARACTER",ui.TEAL,14)
	var row=ui._row(col)
	row.add_child(cycle)
	cycle.size_flags_horizontal=SIZE_EXPAND_FILL
	cycle.clip_text=true
	cycle.pressed.connect(func():select((picker.selected+1)%entries.size()))
	row.add_child(picker)
	picker.fit_to_longest_item=false
	picker.clip_text=true
	picker.item_selected.connect(select)
	ui._button(row,"Reroll",roll)
	col.add_child(info)
	info.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	info.modulate=ui.MUTED
	add_child(coming)
	coming.title="People"
	coming.dialog_text="Coming soon · Characters, groups and jobs"
	outfit.hide()
	ui.add_child(outfit)
	outfit.build(ui)
	outfit.preview.reparent(self,false)
	outfit.preview.size_flags_horizontal=SIZE_EXPAND_FILL
	outfit.read_catalogue()
	outfit.clothing.open()
	outfit.outfits.open()
	walk=outfit.walk
	rebuild()

func icon_for(i):
	var image=Image.create(74,62,false,Image.FORMAT_RGBA8)
	var ink=Color("c5f6e8")
	for y in 62:
		for x in 74:
			var v=Vector2(x-37,y)
			var a=absf(v.x)
			var mark=false
			match i:
				0,3:
					for dx in ([0] if i==0 else [-20,0,20]):
						var p=v-Vector2(dx,0 if dx==0 else 7)
						if dx!=0:p*=1.3
						if p.distance_to(Vector2(0,16))<10 or (p.y>=32 and p.y<48 and p.distance_to(Vector2(0,52))<23):mark=true
				1:mark=v.distance_to(Vector2(0,27))<23 and (v.distance_to(Vector2(0,27))>20 or (v.x>=-6 and v.x<12-absf(v.y-27)*1.65))
				2:mark=Geometry2D.is_point_in_polygon(Vector2(a,y),PackedVector2Array([Vector2(0,14),Vector2(9,6),Vector2(27,16),Vector2(21,27),Vector2(15,24),Vector2(15,48),Vector2(0,48)]))
			if mark:image.set_pixel(x,y,ink)
	return ImageTexture.create_from_image(image)

func rebuild():
	var previous=cycle.text
	entries=[]
	picker.clear()
	var cfg=ui.library+"/../minigames/Sunward/behaviour.json"
	var data=JSON.parse_string(FileAccess.get_file_as_string(cfg)) if FileAccess.file_exists(cfg) else {}
	for id in data.get("people",{}):
		var person=data.people[id]
		for d in ui.saved_people:
			if d.name==person.body:add_entry("NPC · "+person.name,d,person)
	for d in ui.saved_people:add_entry("Character · "+d.name,d,{})
	for id in data.get("roles",{}):
		var spec=data.roles[id]
		add_entry(("Job · " if id.begins_with("staff") else "Group · ")+spec.label,{},spec)
	add_entry("Group · Athlete",{},{"ranges":{"muscle":[.6,1.65],"build":[.15,1.15]},"outfits":["Boardwalk","Marina"]})
	add_entry("Group · Hippy",{},{"outfits":["Marina","Boardwalk"]})
	if entries.is_empty():add_entry("Group · Guest",{},{})
	var index=0
	for i in entries.size():
		if entries[i][0]==previous:index=i
	select(index)

func add_entry(label,d,spec):
	picker.add_item(label)
	entries.append([label,d,spec])

func select(i):
	picker.select(i)
	cycle.text=entries[i][0]
	picker.text=""
	roll()

func roll():
	var e=entries[picker.selected]
	design=e[1].duplicate(true) if e[1] else Stage.Appearance.random_adult()
	var spec=e[2]
	for k in spec.get("ranges",{}):
		if k in Stage.Appearance.CONTROLS:
			design[k]=clampf(randf_range(spec.ranges[k][0],spec.ranges[k][1]),-1,Stage.Appearance.maximum(k))
	style=spec.get("style","default")
	var options=spec.get("outfits",outfit.outfits.book.presets.keys()).duplicate()
	options=options.filter(func(k):return outfit.outfits.book.presets.has(k))
	if options.size()>1:options.erase(look)
	look=options.pick_random() if options else "Marina"
	info.text="Outfit   ·   "+look
	left.load_body(ui.library+"/characters/"+design.model+".json",design)
	outfit.draft_person=design
	outfit.people.clear()
	for i in ui.body.item_count+1:outfit.people.add_item(str(i))
	outfit.people.select(ui.body.item_count)
	outfit.outfits.titles.select(outfit.outfits.book.presets.keys().find(look))
	outfit.outfits.apply_look()
	for actor in [left,outfit.preview]:
		actor.view(0.)
		actor.distance=4.6
		actor._update_camera()
		actor.overlay.hide()
	clock=0.

func launch(i):
	match i:
		0:ui.designer.open()
		1:
			hide()
			ui.editor.show()
			ui.browser.styles.text=style
			ui.demo=design
			ui._change_body(int(design.model=="leo"))
			ui.action_graph("basic","idle")
		2:ui.wardrobe.open()
		3:coming.popup_centered()

func _process(dt):
	if not visible or ui.designer.visible or ui.wardrobe.visible or not left.rig:return
	clock=fmod(clock+dt,6.)
	var t=fmod(clock,3.)
	for actor in [left,outfit.preview]:
		actor.origin.position.z=.78*(minf(t,2.)-1.)*(1 if clock<3 else -1)
		actor.origin.rotation.y=(0. if clock<3 else PI)+PI*smoothstep(2.,3.,t)
		actor.pose(walk,fmod(clock*walk.fps,walk.frames))
	outfit.fittings.follow()
