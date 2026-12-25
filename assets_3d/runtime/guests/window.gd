extends Control
## Something on the desk. Drag it by any empty part. The last one touched is on top.
const Art=preload("res://brochure/art.gd")
const Paper=preload("res://runtime/guests/paper.gd")
const INK=Color("23305c")
const SOFT=Color("6d7390")
const PAPER=Color("fffaf0")
const LINE=Color("d9cfb8")
var g
var desk
var held:=false
var grip:=Vector2.ZERO
var refresh_left:=0.
signal moved

func _init():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter=Control.MOUSE_FILTER_STOP

func _gui_input(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		held=e.pressed
		grip=e.global_position-position
		move_to_front()
		accept_event()
	elif e is InputEventMouseMotion and held:
		position=e.global_position-grip
		stay_in()
		moved.emit()
		accept_event()
	elif e is InputEventMouseButton:accept_event()

func stay_in():
	var room:=get_viewport_rect().size
	position=position.clamp(Vector2(60-size.x,0),room-Vector2(60,40))

func close():queue_free()

# --- Small parts ------------------------------------------------------------

static func box(fill:Color,radius:=8,pad:=0,edge:=0,edge_colour:=INK,shadow:=0)->StyleBoxFlat:
	return Paper.box(fill,radius,pad,edge,edge_colour,shadow)

static func text(words:String,points:=15,colour:=INK,kind:="body",wrap:=false)->Label:
	var l:=Label.new()
	l.text=words
	l.add_theme_font_override("font",Art.font(kind))
	l.add_theme_font_size_override("font_size",points)
	l.add_theme_color_override("font_color",colour)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return l

# Rich text that still lets you drag the page underneath.
static func prose(points:=16)->RichTextLabel:
	var t:=RichTextLabel.new()
	t.bbcode_enabled=true
	t.fit_content=true
	t.scroll_active=false
	t.mouse_filter=Control.MOUSE_FILTER_PASS
	t.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	t.add_theme_font_override("normal_font",Art.font("body"))
	t.add_theme_font_size_override("normal_font_size",points)
	t.add_theme_color_override("default_color",INK)
	t.add_theme_constant_override("line_separation",3)
	return t

static func sticker(id:String,pixels:=28)->TextureRect:
	var t:=TextureRect.new()
	t.texture=Art.sticker(id,pixels*2)
	t.custom_minimum_size=Vector2(pixels,pixels)
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return t

static func key(words:String,cb:Callable,fill:=INK,colour:=Color.WHITE,points:=13)->Button:
	var b:=Button.new()
	b.text=words
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",Art.font("body"))
	b.add_theme_font_size_override("font_size",points)
	for state in ["font_color","font_hover_color","font_pressed_color"]:b.add_theme_color_override(state,colour)
	for state in [["normal",fill],["hover",fill.lightened(.14)],["pressed",fill.darkened(.12)]]:
		var s:=box(state[1],7)
		s.content_margin_left=9
		s.content_margin_right=9
		s.content_margin_top=4
		s.content_margin_bottom=4
		b.add_theme_stylebox_override(state[0],s)
	b.pressed.connect(cb)
	return b

static func across(gap:=6)->HBoxContainer:
	var h:=HBoxContainer.new()
	h.add_theme_constant_override("separation",gap)
	h.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return h

static func down(gap:=6)->VBoxContainer:
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",gap)
	v.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return v

static func scroller()->ScrollContainer:
	var s:=ScrollContainer.new()
	s.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical=Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var bar:=s.get_v_scroll_bar()
	bar.custom_minimum_size.x=6
	for id in ["scroll","scroll_focus"]:bar.add_theme_stylebox_override(id,StyleBoxEmpty.new())
	for id in ["grabber","grabber_highlight","grabber_pressed"]:bar.add_theme_stylebox_override(id,Paper.box(LINE,3))
	return s

static func empty(node:Node):
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func tip_theme()->Theme:
	var t:=Theme.new()
	t.set_stylebox("panel","TooltipPanel",box(INK,7,8))
	t.set_font("font","TooltipLabel",Art.font("body"))
	t.set_font_size("font_size","TooltipLabel",15)
	t.set_color("font_color","TooltipLabel",Color("fff0cf"))
	return t

# A labelled bar that fills towards one end of a trait or a feeling.
class Gauge extends Control:
	var words:=""
	var right:=""
	var value:=.5
	var tint:=Color("2f7fe0")
	var centred:=false
	var changed:=Callable()
	var pulling:=false
	func _init(name:="",colour:=Color("2f7fe0"),tall:=30):
		words=name
		tint=colour
		custom_minimum_size=Vector2(60,tall)
		size_flags_horizontal=Control.SIZE_EXPAND_FILL
		mouse_filter=Control.MOUSE_FILTER_PASS
	func _gui_input(e):
		if not changed.is_valid():return
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:pulling=e.pressed
		elif not (e is InputEventMouseMotion and pulling):return
		if pulling:changed.call(clampf(e.position.x/size.x,0.,1.))
		accept_event()
	func show_value(v:float,note:=""):
		if is_equal_approx(v,value) and note==right:return
		value=v
		right=note
		queue_redraw()
	func _draw():
		var f:=Art.font("body")
		draw_string(f,Vector2(0,13),words,HORIZONTAL_ALIGNMENT_LEFT,-1,13,INK)
		if right:draw_string(f,Vector2(0,13),right,HORIZONTAL_ALIGNMENT_RIGHT,size.x,13,SOFT)
		var r:=Rect2(0,18,size.x,8)
		draw_style_box(Paper.box(Color("e7dfcd"),4),r)
		if centred:
			var mid:=size.x*.5
			var to:=size.x*value
			draw_rect(Rect2(minf(mid,to),18,absf(to-mid),8),tint)
			draw_circle(Vector2(clampf(to,5,size.x-5),22),6,tint)
			draw_line(Vector2(mid,16),Vector2(mid,28),SOFT,1.5)
		elif value>.01:draw_style_box(Paper.box(tint,4),Rect2(0,18,maxf(8,size.x*value),8))

# A photograph with a white border, stuck on slightly crooked.
class Photo extends Control:
	var picture:Texture2D
	var tilt:=0.
	var edge:=6.
	func _init(wide:=84.,lean:=0.):
		tilt=lean
		edge=wide*.065
		custom_minimum_size=Vector2(wide,wide*1.2)
		mouse_filter=Control.MOUSE_FILTER_IGNORE
	func show_picture(p):
		if picture==p:return
		picture=p
		queue_redraw()
	func _draw():
		var s:=custom_minimum_size
		draw_set_transform(s*.5,tilt)
		var r:=Rect2(-s*.5,s)
		draw_style_box(Paper.box(Color.WHITE,3,0,0,INK,4),r)
		var inside:=Rect2(r.position+Vector2.ONE*edge,Vector2(s.x-edge*2,s.y-edge*3.2))
		if picture:
			var size_of:=picture.get_size()
			var cut:=Vector2(size_of.x,size_of.x*inside.size.y/inside.size.x)
			draw_texture_rect_region(picture,inside,Rect2(Vector2(0,(size_of.y-cut.y)*.35),cut))
		else:
			draw_rect(inside,Color("cfd9e6"))
			var c:=inside.get_center()
			draw_circle(c-Vector2(0,inside.size.y*.1),inside.size.x*.19,Color("8fa1ba"))
			draw_style_box(Paper.box(Color("8fa1ba"),int(inside.size.x*.2)),Rect2(c.x-inside.size.x*.33,c.y+inside.size.y*.14,inside.size.x*.66,inside.size.y*.36))
