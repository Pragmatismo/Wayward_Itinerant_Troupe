extends Control
## The way in: the title over the party, the stages with how well each has gone, and the places to
## run about in with nothing to do.
const Saga=preload("res://saga.gd")
const Board=preload("res://board.gd")
var party
var col:=VBoxContainer.new()

func setup(p):
	party=p
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=TextureRect.new()
	var g:=GradientTexture2D.new()
	g.fill_from=Vector2(0,0)
	g.fill_to=Vector2(1,0)
	g.gradient=Gradient.new()
	g.gradient.offsets=PackedFloat32Array([0.,.62])
	g.gradient.colors=PackedColorArray([Color(.03,.06,.09,.86),Color(.03,.06,.09,0.)])
	shade.texture=g
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	col.grow_vertical=Control.GROW_DIRECTION_BOTH
	col.offset_left=70
	col.custom_minimum_size.x=430
	col.add_theme_constant_override("separation",9)
	add_child(col)
	first()

func clear():for c in col.get_children():
	col.remove_child(c)
	c.queue_free()

func text(what:String,big:int,ink:Color)->Label:
	var l:=Label.new()
	l.text=what
	l.add_theme_font_size_override("font_size",big)
	l.add_theme_color_override("font_color",ink)
	l.add_theme_color_override("font_outline_color",Color("141c26"))
	l.add_theme_constant_override("outline_size",10)
	col.add_child(l)
	return l

func button(what:String,then:Callable)->Button:
	var b:=Button.new()
	b.text=what
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size=Vector2(400,46)
	b.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	b.add_theme_font_size_override("font_size",21)
	for look in [["normal",Color(.06,.12,.15,.72)],["hover",Color(.13,.26,.29,.92)],["focus",Color(1,.82,.48,.20)],["pressed",Color(.20,.38,.38,1)]]:
		var s:=StyleBoxFlat.new()
		s.bg_color=look[1]
		s.set_corner_radius_all(8)
		s.content_margin_left=16
		b.add_theme_stylebox_override(look[0],s)
	b.pressed.connect(then)
	col.add_child(b)
	return b

func start():(col.get_children().filter(func(c):return c is Button)[0]).grab_focus.call_deferred()

func first():
	clear()
	text("Wayward Monkeys",54,Color("fff4d6"))
	text("Macaque Masquerade",30,Color("ffd27a"))
	var saga=party.saga
	text(saga.world.title,21,Color("cfe0d4"))
	text("",4,Color.WHITE)
	var at:int=saga.reached()
	if at<=0:button("Begin",go.bind(0))
	elif at<saga.stages.size():button("Carry on:  %s"%saga.stages[at].title,go.bind(at))
	else:button("From the beginning",go.bind(0))
	button("Choose a stage",stages)
	for row in saga.titles():if row[0]!=saga.id:button("Go to:  %s"%row[1],func():leave(func():party.main.visit(row[0])))
	big("Monkey around","with nothing to do",roam)
	button("Leave",func():get_tree().quit())
	start()

# Straight there without the story, for anybody after a better time.
func stages():
	clear()
	var saga=party.saga
	text(saga.world.title,34,Color("ffd27a"))
	for i in saga.stages.size():
		var s:Dictionary=saga.stages[i]
		var open:bool=i<=saga.reached()
		var m:String=saga.medal(i,saga.time(i))
		var b:=button("%d   %s"%[i+1,s.title] if open else "%d   …"%(i+1),go.bind(i))
		b.disabled=not open
		if saga.done(i):
			var l:=Label.new()
			l.text="%s  %s"%[Saga.clock(saga.time(i)),"●"]
			l.add_theme_color_override("font_color",Board.METAL[m])
			l.add_theme_font_size_override("font_size",20)
			l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
			l.grow_horizontal=Control.GROW_DIRECTION_BEGIN
			l.grow_vertical=Control.GROW_DIRECTION_BOTH
			l.offset_right=-14
			b.add_child(l)
	button("Back",first)
	start()

# One that cannot be missed.
func big(what:String,under:String,then:Callable)->Button:
	var b:=button("",then)
	b.custom_minimum_size=Vector2(400,101)
	for look in [["normal",Color(.72,.36,.16,.94)],["hover",Color(.88,.47,.20,1.)],["focus",Color(1,.82,.48,.25)],["pressed",Color(.58,.28,.12,1.)]]:
		var s:=StyleBoxFlat.new()
		s.bg_color=look[1]
		s.set_corner_radius_all(14)
		if look[0]!="focus":
			s.set_border_width_all(3)
			s.border_color=Color("ffd27a")
		b.add_theme_stylebox_override(look[0],s)
	var two:=VBoxContainer.new()
	two.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	two.alignment=BoxContainer.ALIGNMENT_CENTER
	two.mouse_filter=Control.MOUSE_FILTER_IGNORE
	two.add_theme_constant_override("separation",-4)
	for row in [[what,36,Color("fff4d6")],[under,22,Color("ffe3ae")]]:
		var l:=Label.new()
		l.text=row[0]
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size",row[1])
		l.add_theme_color_override("font_color",row[2])
		l.add_theme_color_override("font_outline_color",Color("3a1a10"))
		l.add_theme_constant_override("outline_size",8)
		two.add_child(l)
	b.add_child(two)
	return b

# Everywhere there is, with nothing to fetch.
func roam():
	clear()
	text("Monkey around",34,Color("ffd27a"))
	for row in party.main.levels():
		# With no stages there is only the one time of day to go at.
		var b:=button(row[1].title,when.bind(row) if row[0] in Saga.names() else func():leave(func():party.main.start(row[0])))
		b.tooltip_text=row[1].get("about","")
	button("Back",first)
	start()

# And how it is there at any time of the day that there is a stage for.
func when(row:Array):
	clear()
	text(row[1].title,34,Color("ffd27a"))
	button("Any old time",func():leave(func():party.main.start(row[0])))
	var there=Saga.new()
	if row[0] in Saga.names():
		there.open(row[0])
		for i in there.stages.size():button(there.stages[i].title,func():leave(func():party.main.idle(row[0],i)))
	button("Back",roam)
	start()

func go(n:int):leave(func():party.main.party({"kind":"prep","stage":n}))

func leave(then:Callable):
	if party.closing:return
	for b in col.get_children():if b is Button:b.disabled=true
	party.curtain(then)
