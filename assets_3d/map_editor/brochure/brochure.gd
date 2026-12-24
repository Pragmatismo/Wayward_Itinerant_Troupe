extends Control
## The brochure window. Works in the map editor, the sandbox and any game:
##
##   var window=preload("res://brochure/brochure.gd").new()
##   add_child(window)
##   window.open(base,Destination.from_game("res://game.json"))
##
## base is the assets_3d folder. For a leaflet without a window use page().
signal closed
const Lib=preload("res://brochure/activity_library.gd")
const Art=preload("res://brochure/art.gd")
const Sheet=preload("res://brochure/sheet.gd")
const Picture=preload("res://brochure/picture.gd")
const Survey=preload("res://brochure/survey.gd")
const MINT=Color("b9f2dc")
var place
var floor:=-1
var row:={}
var report:={}
var angle:={}
var sheet:=Sheet.new()
var holder:=Control.new()
var notes:=RichTextLabel.new()
var camera
var filmed:=-99
var choice:=OptionButton.new()
var name_box:=LineEdit.new()
var slogan_box:=LineEdit.new()
var message:=Label.new()
var tools:=HFlowContainer.new()
var spare:=0
var busy:=false
var again:=false

static func ready_art(base:String):
	Lib.read(base,true)
	Art.base=base

func _init():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	process_mode=PROCESS_MODE_ALWAYS
	var back:=ColorRect.new()
	back.color=Color("0d2430")
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(back)
	var column:=VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT,PRESET_MODE_MINSIZE,10)
	add_child(column)
	column.add_child(tools)
	tools.add_theme_constant_override("h_separation",8)
	choice.tooltip_text="The whole hotel, or just one floor"
	choice.item_selected.connect(func(i):choose(i-1 if choice.item_count>1 else 0))
	tools.add_child(choice)
	for pair in [[name_box,"Name",170],[slogan_box,"Slogan",250]]:
		pair[0].placeholder_text=pair[1]
		pair[0].custom_minimum_size.x=pair[2]
		pair[0].text_changed.connect(func(_t):write())
		tools.add_child(pair[0])
	press("New slogan",func():
		spare+=1
		slogan_box.text=Sheet.suggest(report,row.title.hash()+spare)
		write())
	for part in [["⟲","Turn the picture left",{"spin":15.}],["⟳","Turn the picture right",{"spin":-15.}],["▲","Look from higher up",{"tilt":7.}],["▼","Look from lower down",{"tilt":-7.}],["＋","Move closer",{"zoom":1.15}],["－","Move back",{"zoom":1./1.15}]]:
		press(part[0],turn.bind(part[2])).tooltip_text=part[1]
	var view:=press("Designer notes",func():pass)
	view.toggle_mode=true
	view.toggled.connect(func(on):
		notes.visible=on
		holder.visible=not on)
	press("Save brochure",save)
	press("Close",close)
	message.add_theme_color_override("font_color",MINT)
	tools.add_child(message)
	holder.size_flags_vertical=SIZE_EXPAND_FILL
	holder.clip_contents=true
	holder.resized.connect(settle)
	column.add_child(holder)
	holder.add_child(sheet)
	notes.bbcode_enabled=true
	notes.size_flags_vertical=SIZE_EXPAND_FILL
	notes.add_theme_font_size_override("normal_font_size",16)
	notes.add_theme_font_size_override("bold_font_size",16)
	notes.hide()
	column.add_child(notes)

func press(text:String,act:Callable)->Button:
	var b:=Button.new()
	b.text=text
	b.pressed.connect(act)
	tools.add_child(b)
	return b

func settle():
	var fit:=minf(holder.size.x/Sheet.PAGE.x,holder.size.y/Sheet.PAGE.y)
	sheet.scale=Vector2.ONE*fit
	sheet.position=(holder.size-Sheet.PAGE*fit)*.5

func open(base:String,destination,which:=-1):
	ready_art(base)
	place=destination
	choice.clear()
	if place.floors.size()>1:choice.add_item("Whole hotel")
	for f in place.floors:choice.add_item(f.name)
	choice.visible=place.floors.size()>1
	filmed=-99
	choose(which if place.floors.size()>1 else 0)

func choose(which:int):
	floor=which
	choice.select(which+1 if choice.item_count>1 else 0)
	row=place.words(floor)
	report=place.report(floor)
	angle=row.get("picture",{}).duplicate()
	name_box.text=row.title
	slogan_box.text=row.get("slogan","")
	slogan_box.placeholder_text=Sheet.suggest(report,row.title.hash())
	notes.text=remarks()
	sheet.show_report(report,row.title,row.get("slogan",""),null)
	message.text="Developing the photograph…"
	develop()

func write():
	row.title=name_box.text if name_box.text.strip_edges() else place.title
	row.slogan=slogan_box.text.strip_edges()
	sheet.show_report(report,row.title,row.slogan,sheet.picture)

func turn(change:Dictionary):
	if not camera or not is_instance_valid(camera.scene):return
	angle.spin=fposmod(angle.get("spin",camera.natural.spin)+change.get("spin",0.),360.)
	angle.tilt=clampf(angle.get("tilt",camera.natural.tilt)+change.get("tilt",0.),8.,88.)
	angle.zoom=clampf(angle.get("zoom",1.)*change.get("zoom",1.),.4,6.)
	develop()

# One photograph at a time. A change made meanwhile is taken straight after.
func develop():
	if busy:
		again=true
		return
	busy=true
	while true:
		again=false
		var wanted:int=place.photo_floor(floor)
		# Let the page appear before the slow part.
		for i in 2:await get_tree().process_frame
		if filmed!=wanted:
			if not camera:
				camera=Picture.new()
				add_child(camera)
			camera.load_map(place.floors[wanted].doc,report.places)
			filmed=wanted
		if again:continue
		camera.aim(angle)
		var photo:ImageTexture=await camera.shoot()
		if again:continue
		sheet.picture=photo
		sheet.queue_redraw()
		message.text=""
		break
	busy=false

func close():
	closed.emit()
	queue_free()

func _input(e):
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

# The page as a picture, for saving or for pinning up inside a game.
static func page(parent:Node,data:Dictionary,title:String,slogan:String,photo:Texture2D)->Image:
	var view:=SubViewport.new()
	view.size=Vector2i(Sheet.PAGE)
	view.process_mode=PROCESS_MODE_ALWAYS
	parent.add_child(view)
	var copy:=Sheet.new()
	view.add_child(copy)
	copy.show_report(data,title,slogan,photo)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	for i in 3:await RenderingServer.frame_post_draw
	var image:=view.get_texture().get_image()
	view.queue_free()
	image.convert(Image.FORMAT_RGB8)
	return image

func save():
	if not place.folder:
		message.text="Save the map first, then its brochure can sit beside it"
		return
	if busy:
		message.text="Wait for the photograph"
		return
	if not angle.is_empty():row.picture=angle
	var image:=await page(self,report,row.title,row.get("slogan",""),sheet.picture)
	var target:String=place.store(floor,row,report,image)
	message.text="Saved "+target.get_file() if target else "Could not save the brochure"

# --- Designer notes ---------------------------------------------------------

func remarks()->String:
	var t:="[font_size=26][color=#ffd23a]%s[/color][/font_size]\nWhat the brochure leaves out.\n\n"%row.title
	t+="[b]To put right[/b]\n"
	if report.problems.is_empty():t+="Nothing. Well done!\n"
	for line in report.problems:t+="  •  "+line+"\n"
	t+="\n[b]Gaps in the market[/b]\n"
	for need in Lib.ORDER:
		var have:={}
		for offer in report.needs[need].offers:have[Lib.activities[offer.id].branch]=true
		var branches:Dictionary=Lib.tree.needs[need].branches
		var none:=branches.keys().filter(func(b):return not have.has(b)).map(func(b):return branches[b].title.trim_suffix("!").to_lower())
		if none:t+="  •  %s: nothing for %s\n"%[Lib.tree.needs[need].title,", ".join(none)]
	t+="\n[b]Places guests will find[/b]   scores are out of 10\n[table=4]"
	for head in ["Place","Setting","Best for","What is there"]:t+="[cell][color=#b9f2dc]%s        [/color][/cell]"%head
	var places:Array=report.places.duplicate()
	places.sort_custom(func(a,b):return top(a)[1]>top(b)[1])
	for p in places:
		var best:Array=top(p)
		var things:=[]
		for id in p.offers:things.append(Lib.activities[id].name+(" ×%d"%p.offers[id].things if p.offers[id].things else ""))
		for cell in [p.name,"%.1f"%p.setting,"%s %.1f"%[Lib.tree.needs[best[0]].title,best[1]],", ".join(things)]:t+="[cell]%s        [/cell]"%cell
	return t+"[/table]\n"

static func top(p:Dictionary)->Array:
	var best:=["",-1.]
	for need in p.needs:
		if p.needs[need].score>best[1]:best=[need,p.needs[need].score]
	return best
