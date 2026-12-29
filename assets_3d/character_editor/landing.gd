extends HBoxContainer
const Stage=preload("res://stage.gd")
const Graph=preload("res://interactions.gd")
var ui
var left=Stage.new()
var outfit=preload("res://wardrobe.gd").new()
var picker=OptionButton.new()
var project:OptionButton
var cycle=Button.new()
var info=Label.new()
var entries=[]
var design={}
var style="default"
var look=""
var clock=0.
var walk
const People=preload("res://people_library.gd")
const Access=preload("res://personal_wardrobe.gd")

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
	var wide=HBoxContainer.new()
	wide.add_theme_constant_override("separation",12)
	col.add_child(wide)
	for i in [3,2,1,4,5,6]:
		var button=ui._button(wide if i>4 else grid,["","Animation","Clothing","People","Behaviour","Jobs","Pastimes"][i],launch.bind(i))
		button.custom_minimum_size=Vector2(236,54 if i>4 else 135)
		button.add_theme_font_size_override("font_size",22)
		button.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if i<5:button.icon=icon_for(i)
		var bg=StyleBoxFlat.new()
		bg.bg_color=Color(["28565a","344969","59445c","384350","405a46","725132","6b3f55"][i])
		bg.set_corner_radius_all(14)
		button.add_theme_stylebox_override("normal",bg)
		var hover=bg.duplicate()
		hover.bg_color=bg.bg_color.lightened(.15)
		button.add_theme_stylebox_override("hover",hover)
	ui._label(col,"PROJECT",ui.TEAL,14)
	project=OptionButton.new()
	project.fit_to_longest_item=false
	project.tooltip_text="Whose own people and special versions of things to use. New ones are saved there."
	col.add_child(project)
	project.item_selected.connect(func(i):ui.use_project(project.get_item_metadata(i)))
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
	outfit.hide()
	ui.add_child(outfit)
	outfit.build(ui)
	outfit.preview.reparent(self,false)
	outfit.preview.size_flags_horizontal=SIZE_EXPAND_FILL
	walk=outfit.walk
	refresh_clothes()
	rebuild()

func refresh_clothes():
	outfit.read_catalogue()
	outfit.clothing.open()
	outfit.attached.load_local()
	outfit.outfits.book.read(ui.library,"user://wardrobe")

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
				4:mark=(a<11 and y<17) or (absf(a-21)<10 and y>41) or (a<2 and y<30) or (a<23 and abs(y-29)<2) or (absf(a-21)<2 and y>=29)
				1:mark=v.distance_to(Vector2(0,27))<23 and (v.distance_to(Vector2(0,27))>20 or (v.x>=-6 and v.x<12-absf(v.y-27)*1.65))
				2:mark=Geometry2D.is_point_in_polygon(Vector2(a,y),PackedVector2Array([Vector2(0,14),Vector2(9,6),Vector2(27,16),Vector2(21,27),Vector2(15,24),Vector2(15,48),Vector2(0,48)]))
			if mark:image.set_pixel(x,y,ink)
	return ImageTexture.create_from_image(image)

func list_projects():
	var all=[""]+ui.Layers.projects()
	if ui.Layers.project and ui.Layers.project not in all:all.append(ui.Layers.project)
	project.clear()
	for folder in all:
		project.add_item(folder.get_file() if folder else "None · library only")
		project.set_item_metadata(project.item_count-1,folder)
	project.select(all.find(ui.Layers.project))

func rebuild():
	list_projects()
	var previous=cycle.text
	entries=[]
	picker.clear()
	for d in ui.saved_people:add_entry("Unique · "+d.name,d,{})
	for entry in People.templates(ui.library):
		var spec=entry[1]
		add_entry(spec.kind+" · "+spec.body.name,{},spec,entry[0])
	if entries.is_empty():add_entry("Unique · New",{},{})

	var index=0
	for i in entries.size():
		if entries[i][0]==previous:index=i
	select(index)

func add_entry(label,d,spec,path=""):
	picker.add_item(label)
	entries.append([label,d,spec,path])

func select(i):
	picker.select(i)
	cycle.text=entries[i][0]
	picker.text=""
	roll()

func roll():
	var e=entries[picker.selected]
	design=e[1].duplicate(true) if e[1] else (People.sample(e[2],ui.library) if e[2] else Stage.Appearance.random_adult())
	var spec=e[2]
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
	if design.has("wardrobe"):
		var chosen=Access.Rules.choose(Access.catalogue(outfit),design.wardrobe,design.model)
		var recipe=Access.Rules.recipe(chosen)
		info.text="Wardrobe   ·   %d pieces"%chosen.size()
		outfit.outfits.apply_recipe(outfit,recipe)
	else:outfit.outfits.apply_look(outfit,look)
	for actor in [left,outfit.preview]:
		actor.view(0.)
		actor.distance=4.6
		actor._update_camera()
		actor.overlay.hide()
	clock=0.

func launch(i):
	if i in [5,6]:
		hide()
		ui.jobs=load("res://jobs.gd" if i==5 else "res://pastimes.gd").new()
		ui.add_child(ui.jobs)
		ui.jobs.build(ui)
		return
	if i==4:
		hide()
		var tool=preload("res://behaviour_editor.gd").new()
		ui.pathways=tool
		ui.add_child(tool)
		tool.build(ui)
		return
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
		3:
			ui.designer.open()
			var index=picker.selected
			if index>=0 and index<ui.saved_people.size():ui.designer.set_unique(ui.saved_people[index],ui.saved_paths[index])
			elif index>=ui.saved_people.size() and entries[index][2]:ui.designer.load_template([entries[index][3],entries[index][2]])

func _process(dt):
	if not visible or ui.designer.visible or ui.wardrobe.visible or not left.rig:return
	clock=fmod(clock+dt,6.)
	var t=fmod(clock,3.)
	for actor in [left,outfit.preview]:
		actor.origin.position.z=.78*(minf(t,2.)-1.)*(1 if clock<3 else -1)
		actor.origin.rotation.y=(0. if clock<3 else PI)+PI*smoothstep(2.,3.,t)
		actor.pose(walk,fmod(clock*walk.fps,walk.frames))
	outfit.fittings.follow()
