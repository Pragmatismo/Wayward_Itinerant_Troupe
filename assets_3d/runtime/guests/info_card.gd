extends "res://runtime/guests/window.gd"
## A small live card. Several can be out at once, wherever you like to keep them.
const Words=preload("res://runtime/talk/words.gd")
const Lib=preload("res://brochure/activity_library.gd")
var r:Dictionary
var tab:="ef3b4b"
var pinned:=false
var photo
var now:Label
var why:Label
var place:Label
var mood
var energy
var needs:HBoxContainer
var pin:Button
var find:Button
var follow:Button
var shown:=[]

func _ready():
	custom_minimum_size=Vector2(296,214)
	size=custom_minimum_size
	var p:Dictionary=g.register.party(r) if r.kind=="guest" else {}
	var company:Dictionary=g.register.maker.companies[p.company] if p else {}
	var strip:=Color(company.colour) if p else Color("23305c")
	var ink:=Color(company.ink) if p else Color("fff0cf")
	var col:=down(6)
	add_child(col)
	col.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var head:=PanelContainer.new()
	head.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var top:=box(strip,10,4)
	top.content_margin_left=9
	top.corner_radius_bottom_left=0
	top.corner_radius_bottom_right=0
	head.add_theme_stylebox_override("panel",top)
	col.add_child(head)
	var bar:=across(5)
	head.add_child(bar)
	bar.add_child(sticker(company.icon if p else "bed",22))
	place=text("",13,ink)
	place.size_flags_horizontal=SIZE_EXPAND_FILL
	place.clip_text=true
	bar.add_child(place)
	pin=key("",toggle_pin,Color(0,0,0,.0),ink)
	pin.icon=Art.sticker("pin",36)
	pin.add_theme_constant_override("icon_max_width",17)
	pin.tooltip_text="Keep this card out"
	bar.add_child(pin)
	bar.add_child(key("×",close,Color(0,0,0,.0),ink,17))
	var pad:=MarginContainer.new()
	pad.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pad.size_flags_vertical=SIZE_EXPAND_FILL
	for side in ["left","right"]:pad.add_theme_constant_override("margin_"+side,10)
	pad.add_theme_constant_override("margin_bottom",9)
	col.add_child(pad)
	var body:=down(6)
	pad.add_child(body)
	var upper:=across(10)
	upper.size_flags_vertical=SIZE_EXPAND_FILL
	body.add_child(upper)
	photo=Photo.new(74.,-.035)
	upper.add_child(photo)
	var side:=down(2)
	side.size_flags_horizontal=SIZE_EXPAND_FILL
	upper.add_child(side)
	var name:=text(r.name,18,INK,"title")
	name.clip_text=true
	name.tooltip_text=r.name
	while name.get_theme_font_size("font_size")>12 and Art.font("title").get_string_size(r.name,0,-1,name.get_theme_font_size("font_size")).x>184:
		name.add_theme_font_size_override("font_size",name.get_theme_font_size("font_size")-1)
	side.add_child(name)
	var with:=""
	if r.links:with=" · with "+", ".join(r.links.map(func(l):return l.first))
	var about:=text("%d%s"%[r.age,with if with else " · "+g.register.maker.card(r.job).a.trim_prefix("a ").trim_prefix("an ")],13,SOFT)
	about.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	side.add_child(about)
	now=text("",14)
	now.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	side.add_child(now)
	why=text("",12,SOFT)
	why.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	side.add_child(why)
	needs=across(3)
	side.add_child(needs)
	var bars:=across(12)
	body.add_child(bars)
	mood=Gauge.new("Mood",Color("2fb56a"),27)
	energy=Gauge.new("Energy",Color("ff8a1f"),27)
	bars.add_child(mood)
	bars.add_child(energy)
	var keys:=across(5)
	body.add_child(keys)
	find=key("Find",func():if g.register.actor(r):g.ui.locate(g.register.actor(r)))
	follow=key("Follow",func():if g.register.actor(r):g.watch(null if g.watching==g.register.actor(r) else g.register.actor(r)))
	keys.add_child(find)
	keys.add_child(follow)
	var open:=key("Filofax",func():desk.open_filofax(r),Color("ef3b4b"))
	open.size_flags_horizontal=SIZE_EXPAND_FILL
	keys.add_child(open)
	var more:=key("•••",inspect,Color("e7dfcd"),INK)
	more.tooltip_text="Sandbox controls"
	keys.add_child(more)
	moved.connect(func():
		if not pinned:toggle_pin())
	update()

func _draw():
	draw_style_box(box(PAPER,10,0,0,INK,7),Rect2(Vector2.ZERO,size))
	draw_style_box(box(Color(tab),5,0,2,Color.WHITE),Rect2(-6,size.y*.5-24,11,48))

func toggle_pin():
	pinned=not pinned
	pin.add_theme_stylebox_override("normal",box(Color(1,1,1,.35 if pinned else 0.),7,4))
	pin.tooltip_text="Unpin" if pinned else "Keep this card out"

func nudge():
	var t:=create_tween()
	t.tween_property(self,"position:x",position.x+7,.06)
	t.tween_property(self,"position:x",position.x,.12)

func inspect():
	var p=g.register.actor(r)
	if p:
		g.chosen=p
		g.ui.show_page("roles")

func close():
	desk.cards.erase(self)
	desk.queue_redraw()
	queue_free()

func _process(dt):
	refresh_left-=dt
	if refresh_left<=0.:
		refresh_left=.25
		update()

func update():
	photo.show_picture(r.get("photo"))
	var p=g.register.actor(r)
	find.disabled=p==null
	follow.disabled=p==null
	if r.kind=="staff":
		var work:Dictionary=p.mind.get("employment",{}) if p else {}
		place.text=g.shifts.definitions.get(r.job,{}).get("name","Staff")+(" · "+work.area if work.get("area") else "")+("" if p and p.mind.has("shift") else " · off duty")
	else:
		var group:Dictionary=g.register.party(r)
		place.text="Room %d · leaves %s"%[g.register.room(r),g.register.date(group.leaves).left(3)] if group.status=="Here" else "Room %d · %s"%[g.register.room(r),group.status]
	if p:
		var doing:PackedStringArray=g.ui.activity(p).split(" · ")
		now.text=doing[0]+(" · "+doing[1].replace("_"," ") if doing.size()>1 else "")
		var at:String=g.behaviour.place(p.here)
		why.text=g.pastimes.describe(p) if g.pastimes.has(p) else at if at else p.mind.why
		mood.show_value(g.behaviour.mood(p.mind)/100.,str(g.behaviour.mood(p.mind)))
		energy.show_value(p.mind.energy,str(roundi(p.mind.energy*100)))
	else:
		now.text={"upstairs":"Upstairs in the room","asleep":"Asleep upstairs","out":g.trips.whereabouts(r)[0],"left":"Gone home","expected":"On the way","away":r.get("absent",{}).get("why","Away"),"below":r.get("doing","Downstairs")}.get(r.where,"")
		why.text="Back down shortly" if r.where=="upstairs" else g.trips.whereabouts(r)[1] if r.where=="out" else ""
	var want:Array=p.mind.needs.keys() if p else []
	var next:Dictionary=g.planner.next(r) if p else {}
	if p and (p.mind.has("tired") or p.asleep):want.append("rest")
	# With nothing pressing, there is room for whatever is next in the planner.
	var stamp:=want if want or next.is_empty() else ["next",next.at,next.id,g.planner.company(r,next)]
	if stamp!=shown:
		shown=stamp.duplicate()
		empty(needs)
		for key_name in want:
			var s:=sticker({"hunger":"burger","thirst":"can","toilet":"loo","rest":"bed"}.get(key_name,"heart"),21)
			s.mouse_filter=Control.MOUSE_FILTER_PASS
			s.tooltip_text={"hunger":"Hungry","thirst":"Thirsty","toilet":"Needs the toilet","rest":"Fast asleep" if p.asleep else "Could do with a lie down"}.get(key_name,key_name)
			needs.add_child(s)
		if not want and next:
			needs.add_child(sticker(next.get("icon",Words.icon(next.id)),21))
			var line:=text("%s %s"%[Lib.clock(next.at),stamp[3]],12,SOFT)
			line.size_flags_horizontal=SIZE_EXPAND_FILL
			line.clip_text=true
			needs.add_child(line)
