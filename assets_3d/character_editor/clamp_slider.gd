extends HBoxContainer
## One control for a fixed value or an inclusive interval.
signal edited(value,limits)
var bar=HSlider.new()
var track=Control.new()
var toggle=Button.new()
var numbers=[LineEdit.new(),LineEdit.new()]
var pair=[]
var grab=-1
var intervals=[]
var scope=""
const PINK=Color("ff99b2")
const BLUE=Color("69aaff")
const TEAL=Color("79e3c6")

func setup(lo,hi,step,value,limits=[],allow=true):
	bar.min_value=lo
	bar.max_value=hi
	bar.step=step
	bar.value=value
	for node in [bar,track]:
		node.size_flags_horizontal=SIZE_EXPAND_FILL
		node.custom_minimum_size=Vector2(88,26)
		add_child(node)
	track.mouse_default_cursor_shape=CURSOR_HSIZE
	track.draw.connect(draw_track)
	track.gui_input.connect(drag)
	track.focus_mode=FOCUS_ALL
	for i in 2:
		var box=numbers[i]
		add_child(box)
		box.custom_minimum_size.x=60
		box.alignment=HORIZONTAL_ALIGNMENT_CENTER
		box.add_theme_font_size_override("font_size",14)
		box.add_theme_color_override("font_uneditable_color",TEAL)
		box.editable=false
		box.tooltip_text="Double-click to enter a value"
		box.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.double_click and e.pressed:
				box.editable=true
				box.grab_focus()
				box.select_all.call_deferred()
			elif e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
				box.editable=false
				refresh()
				box.release_focus()
				box.accept_event())
		box.text_submitted.connect(func(_v):box.release_focus())
		box.focus_exited.connect(commit.bind(i))
	move_child(numbers[0],0)
	add_child(toggle)
	toggle.toggle_mode=true
	toggle.custom_minimum_size=Vector2(32,28)
	toggle.draw.connect(draw_icon)
	toggle.toggled.connect(set_range)
	bar.value_changed.connect(func(v):
		refresh()
		edited.emit(v,[]))
	reset(value,limits,allow)

func reset(value,limits,allow=true):
	pair=limits.duplicate() if allow else []
	bar.set_value_no_signal(value)
	toggle.visible=allow
	toggle.set_pressed_no_signal(not pair.is_empty())
	grab=-1
	refresh()

func refresh():
	track.visible=not pair.is_empty() or not intervals.is_empty()
	bar.visible=not track.visible
	toggle.tooltip_text="Lock to current value" if pair else "Set a minimum and maximum"
	numbers[0].text=str(snappedf(pair[0] if pair else bar.value,bar.step))
	numbers[1].visible=not pair.is_empty()
	if pair:numbers[1].text=str(snappedf(pair[1],bar.step))
	track.queue_redraw()
	toggle.queue_redraw()

func set_range(on):
	pair=[bar.value,bar.value] if on else []
	refresh()
	edited.emit(bar.value,pair.duplicate())

func commit(i):
	var box=numbers[i]
	if not box.editable:return
	box.editable=false
	if box.text.is_valid_float():
		var v=snappedf(box.text.to_float(),bar.step)
		if pair:adjust(i,v)
		else:bar.value=v
	refresh()

func draw_icon():
	var c=toggle.size*.5
	if pair:
		toggle.draw_line(c-Vector2(8,0),c+Vector2(8,0),TEAL,2)
		for i in [-7,7]:toggle.draw_rect(Rect2(c+Vector2(i-2,-6),Vector2(4,12)),TEAL)
	else:
		toggle.draw_arc(c-Vector2(0,2),4,PI,TAU,16,Color.WHITE,2,true)
		toggle.draw_rect(Rect2(c-Vector2(6,1),Vector2(12,9)),Color.WHITE)
		toggle.draw_circle(c+Vector2(0,3),1.6,Color("253544"))

func x(v):
	return 10+(track.size.x-20)*inverse_lerp(bar.min_value,bar.max_value,v)

func segment(bounds,y,color):
	var left=x(bounds[0])
	track.draw_rect(Rect2(left-1,y-7,maxf(2,x(bounds[1])-left+2),14),color)

func draw_track():
	if not pair and not intervals:return
	var y=track.size.y*.5
	track.draw_line(Vector2(10,y),Vector2(track.size.x-10,y),Color("445b68"),14)
	var ink=TEAL
	if intervals:
		var f=intervals[0]
		var m=intervals[1]
		segment(f,y,PINK)
		segment(m,y,BLUE)
		var shared=[maxf(f[0],m[0]),minf(f[1],m[1])]
		if shared[0]<=shared[1]:segment(shared,y,TEAL)
		ink=PINK if scope=="mara" else (BLUE if scope=="leo" else TEAL)
	else:segment(pair,y,TEAL)
	if not pair:
		track.draw_rect(Rect2(x(bar.value)-4,y-11,8,22),ink)
		return
	for i in 2:
		var p=Vector2(x(pair[i])+(-4 if i==0 else 4),y)
		track.draw_rect(Rect2(p-Vector2(4,9),Vector2(8,18)),Color.WHITE if grab==i else ink)
		track.draw_line(p-Vector2(0,5),p+Vector2(0,5),Color("223742"),2)

func drag(e):
	if not pair and not intervals:return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		grab=int(not pair.is_empty() and e.position.x>=(x(pair[0])+x(pair[1]))*.5) if e.pressed else -1
		track.queue_redraw()
	elif not e is InputEventMouseMotion:return
	if grab<0:return
	var t=(e.position.x-10)/(track.size.x-20)
	var v=snappedf(lerpf(bar.min_value,bar.max_value,t),bar.step)
	if pair:adjust(grab,v)
	else:bar.value=v

func adjust(i,v):
	pair[i]=clampf(v,bar.min_value if i==0 else pair[0],bar.max_value if i==1 else pair[1])
	bar.set_value_no_signal(pair[i])
	refresh()
	edited.emit(pair[i],pair.duplicate())
