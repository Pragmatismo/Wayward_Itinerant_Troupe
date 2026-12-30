extends Control
## Stops everything. Also how to get to another level for now.
var g
var hint:=Label.new()

func setup(game):
	g=game
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=ColorRect.new()
	shade.color=Color(.05,.09,.07,.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var middle:=CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var col:=VBoxContainer.new()
	col.custom_minimum_size.x=460
	col.add_theme_constant_override("separation",10)
	middle.add_child(col)
	label(col,"Wayward Monkeys",38)
	button(col,"Carry on",toggle)
	for row in g.main.levels():
		var b:=button(col,row[1].title,func():g.main.start(row[0]))
		b.tooltip_text=row[1].get("about","")
	button(col,"Leave",func():g.get_tree().quit())
	label(col,"WASD to move · Shift to run · Space to jump, longer for higher\nRight button to go over things: up walls, onto tables, onto a bar to stand on it\nLeft button to go under them: running, it swings you through and away. Walking, it hangs on\nLand along anything thin to run on it\nMind the cat. Steer for a tree, or turn as it leaps\nMind the nets. Turn or jump as they swing, and get out of the room\nAn open window is a way in. Doors are not for monkeys\nMouse to look · wheel for nearer and further · Esc for this\nOn a controller: sticks, A to jump, X or right trigger to run, left shoulder to grab, right to scramble",15)
	hide()
	hint.text="WASD to move · Shift to run · Space to jump · Right button for over · Left button for under · Esc for the menu"
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top=-52
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_outline_color",Color("16241b"))
	hint.add_theme_constant_override("outline_size",8)
	g.screen.add_child(hint)
	var t:Tween=g.create_tween()
	t.tween_interval(9.)
	t.tween_property(hint,"modulate:a",0.,1.5)

func label(to:Node,text:String,size_:int):
	var l:=Label.new()
	l.text=text
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",size_)
	to.add_child(l)

func button(to:Node,text:String,what:Callable)->Button:
	var b:=Button.new()
	b.text=text
	b.custom_minimum_size.y=46
	b.pressed.connect(what)
	to.add_child(b)
	return b

func toggle():
	visible=not visible
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED
	if visible:find_children("*","Button",true,false)[0].grab_focus()
