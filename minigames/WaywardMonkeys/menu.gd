extends Control
## Stops everything, and is the way back to the party.
var g
var hint:=Label.new()
var fade:Tween
var told:={}             # what it has already been told, so nothing is said twice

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
	if g.stage:button(col,"Start this one again",func():g.main.stage(g.stage.n))
	button(col,"Back to the party",func():g.main.party({"kind":"title"}))
	button(col,"Leave",func():g.get_tree().quit())
	label(col,"WASD to move · Shift to run · Space to jump, longer for higher\nRight button to go over things: up walls, onto tables, onto a bar to stand on it\nLeft button to go under them: running, it swings you through and away. Walking, it hangs on\nLand along anything thin to run on it\nF to take what is in reach, out of a hand or off a nose included. Hold F to put it down\nTake it home to %s\nQ to dance, until you move. Some people will throw you a peanut. Anybody chasing you will mind very much\nRight button goes up people too, and space springs off them. Left button goes between their legs\nStay behind people, or up high, or under something, and keep still when the eye opens\nMind the cat. Steer for a tree, or turn as it leaps\nMind the nets. Turn or jump as they swing, and get out of the room\nAn open window is a way in. Doors are not for monkeys, but somebody will open one\nPicked up? Keep pressing space\nMouse to look · wheel for nearer and further · Esc for this\nOn a controller: sticks, A to jump, X or right trigger to run, left shoulder for under, right for over, B to take, Y to dance"%g.level.get("home","the tree"),15)
	hide()
	hint.text="WASD to move · Shift to run · Space to jump · Right button for over · Left button for under · F to take · Q to dance · Esc for the menu"
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top=-52
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_outline_color",Color("16241b"))
	hint.add_theme_constant_override("outline_size",8)
	g.screen.add_child(hint)
	show_for(9.)

func show_for(seconds:float):
	if fade:fade.kill()
	hint.modulate.a=1.
	fade=g.create_tween()
	fade.tween_interval(seconds)
	fade.tween_property(hint,"modulate:a",0.,1.)

# Something worth knowing, the first time or two that it matters.
func tell(id:String,text:String,seconds:=4.,times:=1):
	if told.get(id,0)>=times or hint.text==text and hint.modulate.a>0.:return
	told[id]=told.get(id,0)+1
	hint.text=text
	show_for(seconds)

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
