extends Control
## Everything lying on the desk: info cards, open filofaxes and the hotel register.
const Card=preload("res://runtime/guests/info_card.gd")
const Filofax=preload("res://runtime/guests/filofax.gd")
const Book=preload("res://runtime/guests/register_book.gd")
const Art=preload("res://brochure/art.gd")
const Lib=preload("res://brochure/activity_library.gd")
const Board=preload("res://runtime/guests/schedule_board.gd")
const Usage=preload("res://runtime/usage_page.gd")
const Reviews=preload("res://runtime/guests/reviews_page.gd")
const TABS=["ef3b4b","2f7fe0","2fb56a","ff8a1f","7d49c9","18b0a8","ff6fb5","9a5b34"]
var g
var cards:=[]
var book
var board
var pinned
var log_book
# Filofaxes stay open to changes while everything is still being tested.
var locked:=false
var portraits=preload("res://runtime/guests/portrait.gd").new()

func setup(game):
	g=game
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Art.base=g.base
	Lib.read(g.base)
	add_child(portraits)
	portraits.setup(g)

func own(window):
	window.g=g
	window.desk=self
	add_child(window)
	return window

# Clicking somebody swaps the loose card. Pinned cards stay where you put them.
func show_card(r:Dictionary):
	if r.is_empty():return
	cards=cards.filter(func(c):return is_instance_valid(c) and not c.is_queued_for_deletion())
	for c in cards:
		if c.r==r:
			c.move_to_front()
			c.nudge()
			return
	for c in cards.duplicate():
		if not c.pinned:
			cards.erase(c)
			c.queue_free()
	var used:=cards.map(func(c):return c.tab)
	var free:=TABS.filter(func(t):return t not in used)
	var card=Card.new()
	card.r=r
	card.tab=free[0] if free else TABS.pick_random()
	own(card)
	cards.append(card)
	card.position=space(card.custom_minimum_size)

# Beside the guest and staff panels, down and then along.
func space(wanted:Vector2)->Vector2:
	var room:=get_viewport_rect().size
	for x in range(282,int(room.x-wanted.x),int(wanted.x)+10):
		for y in range(118,int(room.y-wanted.y)-20,int(wanted.y)+10):
			var here:=Rect2(Vector2(x,y),wanted)
			if not cards.any(func(c):return is_instance_valid(c) and c.is_inside_tree() and c.get_rect().intersects(here) and c.position!=Vector2.ZERO):return here.position
	return Vector2(40+randf()*80,90+randf()*60)

func open_filofax(r:Dictionary,page:=""):
	if r.is_empty():return
	for child in get_children():
		if child is Filofax and child.r==r and not child.is_queued_for_deletion():
			child.move_to_front()
			if page:child.turn(page)
			return child
	var f=Filofax.new()
	f.r=r
	own(f)
	if page:f.turn(page)
	return f

func open_book():
	if is_instance_valid(book) and not book.is_queued_for_deletion():
		book.move_to_front()
		return
	book=own(Book.new())

func open_schedule():
	if is_instance_valid(board) and not board.is_queued_for_deletion():
		board.move_to_front()
		return
	board=own(Board.new())

func open_reviews():
	if is_instance_valid(pinned) and not pinned.is_queued_for_deletion():
		pinned.move_to_front()
		return
	pinned=own(Reviews.new())

func open_usage(key:=""):
	if is_instance_valid(log_book) and not log_book.is_queued_for_deletion():log_book.move_to_front()
	else:log_book=own(Usage.new())
	if key:log_book.show_item(key)

func _unhandled_input(e):
	if not (e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE):return
	var top:=get_children().filter(func(c):return c is Control and not c.is_queued_for_deletion() and not (c is Card and c.pinned))
	if top:
		top[-1].close()
		get_viewport().set_input_as_handled()

func _process(_dt):
	if cards:queue_redraw()

# A coloured pin over the head of anybody whose card is out.
func _draw():
	for c in cards:
		if not is_instance_valid(c) or c.is_queued_for_deletion():continue
		var p=g.register.actor(c.r)
		if not p or not p.is_visible_in_tree():continue
		var top:Vector3=p.global_position+Vector3.UP*2.12
		if g.cam.is_position_behind(top):continue
		var at:Vector2=g.cam.unproject_position(top)
		var colour:=Color(c.tab)
		draw_circle(at+Vector2(0,-15),11,Color.WHITE,true,-1,true)
		draw_colored_polygon(PackedVector2Array([at+Vector2(-8,-9),at+Vector2(8,-9),at+Vector2(0,3)]),Color.WHITE)
		draw_circle(at+Vector2(0,-15),8,colour,true,-1,true)
		draw_colored_polygon(PackedVector2Array([at+Vector2(-5,-9),at+Vector2(5,-9),at+Vector2(0,-1)]),colour)
