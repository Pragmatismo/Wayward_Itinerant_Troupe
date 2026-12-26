extends "res://runtime/guests/window.gd"
## The hotel's timetable. Drag the ends of a bar to change the hours, or the middle to
## move it. Behind the scenes adds shifts, meals, comings and goings and the weather.
const Lib=preload("res://brochure/activity_library.gd")
const FROM=300 # The day on the board runs from 5am to 5am.
const SPAN=1440.
const NAMES=184.
const WIDE=690.
const SIDE=196.
const STEP=15.
const SKY_ICONS=["sun","rain","rain","rain","storm","storm","cloud","sun"]
const SKY_COLOURS=["ffe07a","bfdcf5","9cc6ee","78aade","8f94b8","6f7299","dfe6ee","ffe9a6"]
const DAYS=["S","M","T","W","T","F","S"]
var S
var day:=0
var following:=true
var backstage:=false
var seen:=-1
var seen_people:=-1
var list:VBoxContainer
var date:Label
var behind:Button
var needle:Control
var roll:ScrollContainer
var dragging:=false

func _ready():
	S=g.schedule
	theme=tip_theme()
	custom_minimum_size=Vector2(1140,660)
	size=custom_minimum_size
	position=((get_viewport_rect().size-size)*.5).floor()
	var col:=down(8)
	add_child(col)
	col.position=Vector2(30,26)
	col.size=size-Vector2(60,52)
	col.custom_minimum_size=col.size
	var head:=across(8)
	col.add_child(head)
	head.add_child(sticker("calendar",42))
	var title:=text("Hotel schedule",28,Color("ef3b4b"),"script")
	title.size_flags_horizontal=SIZE_EXPAND_FILL
	head.add_child(title)
	behind=key("Behind the scenes",func():
		backstage=not backstage
		fill(),Color("e7dfcd"),INK)
	behind.tooltip_text="Shifts, meals, comings and goings, and the weather to come"
	behind.size_flags_vertical=SIZE_SHRINK_CENTER
	head.add_child(behind)
	for step in [-1,0,1]:
		if step==0:
			date=text("",15)
			date.custom_minimum_size.x=190
			date.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			date.size_flags_vertical=SIZE_SHRINK_CENTER
			head.add_child(date)
			continue
		var b:=key("‹" if step<0 else "›",move_day.bind(step),INK,Color.WHITE,17)
		b.size_flags_vertical=SIZE_SHRINK_CENTER
		head.add_child(b)
	col.add_child(Hours.new())
	roll=scroller()
	col.add_child(roll)
	list=down(3)
	list.size_flags_horizontal=SIZE_EXPAND_FILL
	roll.add_child(list)
	var note:=text("Drag the ends of a bar to change the hours. Click an event's name to change the rest. Shifts follow by themselves.",12,SOFT)
	col.add_child(note)
	needle=Needle.new()
	needle.board=self
	add_child(needle)
	var shut_key:=key("×",close,Color(0,0,0,.25),Color.WHITE,17)
	add_child(shut_key)
	shut_key.position=Vector2(1104,-2)
	day=S.today()
	fill()

func _draw():
	draw_style_box(box(Color("b9834e"),14,0,4,Color("8a5a30"),16),Rect2(Vector2.ZERO,size))
	draw_style_box(box(PAPER,6,0,0,INK,4),Rect2(16,14,size.x-32,size.y-28))
	for at in [Vector2(26,24),Vector2(size.x-64,24),Vector2(26,size.y-24),Vector2(size.x-26,size.y-24)]:
		draw_circle(at+Vector2(1,2),7,Color(0,0,0,.2),true,-1,true)
		draw_circle(at,7,Color("ef3b4b"),true,-1,true)
		draw_circle(at-Vector2(2,2),2.2,Color("ffb0b6"),true,-1,true)

func move_day(step:int):
	day=maxi(0,day+step)
	following=day==S.today()
	fill()

func _process(dt):
	refresh_left-=dt
	needle.queue_redraw()
	if refresh_left>0. or dragging:return
	refresh_left=.4
	if following and day!=S.today():
		day=S.today()
		fill()
	elif seen!=S.revision or backstage and seen_people!=g.register.revision:fill()

func heading(words:String):
	var l:=text(words,18,INK,"script")
	list.add_child(l)

func fill():
	seen=S.revision
	seen_people=g.register.revision
	date.text=g.register.date(day*1440.)+("  (today)" if day==S.today() else "")
	behind.modulate=Color.WHITE if backstage else Color(1,1,1,.6)
	empty(list)
	if backstage:scenes()
	heading("Open")
	var staffed:Array=S.order.filter(func(n):return S.team(n).size()>0)
	for name in staffed:place(name)
	for name in S.order:
		if name not in staffed and S.rows[name].activities:place(name)
	heading("What's on")
	var lined:Array=S.events.filter(func(e):return not e.has("date") or e.date==day)
	for e in lined:event(e)
	var more:=across(10)
	list.add_child(more)
	more.add_child(key("+ Put something on",open_pad.bind({}),Color("ef3b4b"),Color.WHITE,15))
	more.add_child(adder())
	outings()

func open_pad(e:Dictionary):
	for c in get_children():
		if c.has_method("room_for"):c.queue_free()
	if g.events.defs.is_empty():return
	var pad=load("res://runtime/guests/event_pad.gd").new()
	pad.g=g
	pad.desk=desk
	pad.board=self
	pad.entry=e
	add_child(pad)
	pad.position=Vector2((size.x-pad.WIDE)*.5,90)

func line(icon:String,words:String,tall:=36.,under:="")->Array:
	var h:=across(8)
	h.custom_minimum_size.y=tall
	list.add_child(h)
	var tag:=across(7)
	tag.custom_minimum_size.x=NAMES
	h.add_child(tag)
	if icon:tag.add_child(sticker(icon,int(minf(28,tall-4))))
	else:
		var gap:=Control.new()
		gap.custom_minimum_size.x=28
		gap.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tag.add_child(gap)
	var name:=text(words,15 if tall>30 else 13,INK if tall>30 else SOFT)
	name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	name.size_flags_horizontal=SIZE_EXPAND_FILL
	name.size_flags_vertical=SIZE_SHRINK_CENTER
	if under:
		var two:=down(-3)
		two.size_flags_horizontal=SIZE_EXPAND_FILL
		two.size_flags_vertical=SIZE_SHRINK_CENTER
		tag.add_child(two)
		two.add_child(name)
		var below:=text(under,11,SOFT)
		below.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		two.add_child(below)
	else:tag.add_child(name)
	var lane:=Lane.new()
	lane.board=self
	lane.custom_minimum_size=Vector2(WIDE,tall)
	h.add_child(lane)
	var side:=across(4)
	side.custom_minimum_size.x=SIDE
	side.alignment=BoxContainer.ALIGNMENT_BEGIN
	h.add_child(side)
	return [lane,side]

func small(words:String,cb:Callable,tip:="",on:=false)->Button:
	var b:=key(words,cb,INK if on else Color("e7dfcd"),Color.WHITE if on else INK,12)
	b.size_flags_vertical=SIZE_SHRINK_CENTER
	b.tooltip_text=tip
	return b

func place(name:String):
	var r:Dictionary=S.rows[name]
	var made:=line(r.icon,name)
	var lane=made[0]
	var side:HBoxContainer=made[1]
	if r.always:lane.bars=[{"from":FROM,"to":FROM+1440,"colour":Color("cfe9d6"),"words":"Always open","ink":INK}]
	else:
		lane.bars=[{"from":r.opens,"to":r.closes,"colour":Color("2fb56a"),"words":"%s to %s"%[Lib.clock(r.opens),Lib.clock(r.closes)],"ink":Color.WHITE,"row":r,"keys":["opens","closes"]}]
	side.add_child(small("24h",func():
		r.always=not r.always
		S.touch(),"Never closes",r.always))
	var people:Array=S.team(name)
	if people:
		side.add_child(small("−",func():change_staff(r,people.size(),-1),"Fewer on duty at once"))
		var n:=text("All staff" if r.staff is String else "%d at a time"%r.staff,13)
		n.custom_minimum_size.x=74
		n.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		n.size_flags_vertical=SIZE_SHRINK_CENTER
		side.add_child(n)
		side.add_child(small("+",func():change_staff(r,people.size(),1),"More on duty at once"))
	if backstage and people:
		var rota:Dictionary=S.rota(name,day)
		for who in people:
			var row:=line("",who.name,25.)
			row[0].who=who
			row[0].tooltip_text="Open %s's filofax"%who.first
			for span in rota.get(who.id,[]):row[0].bars.append({"from":span[0],"to":span[1],"colour":Color("86d6ff") if not who.has("hours") else Color("ffd23a"),"words":"%s to %s"%[Lib.clock(span[0]),Lib.clock(span[1])],"ink":INK})
			if S.away(who,day):row[0].empty_words=who.absent.why
			elif row[0].bars.is_empty():row[0].empty_words="Day off"

# All, then one fewer than all, down to one.
func change_staff(r:Dictionary,total:int,step:int):
	var n:int=total if r.staff is String else r.staff
	n=clampi(n+step,1,total)
	r.staff="all" if n==total and step>0 else n
	S.touch()

func event(e:Dictionary):
	var under:=""
	var on=null
	if e.has("event"):
		on=g.events.running(e) if day==S.today() else null
		var who:Dictionary=on.record if on and on.record else g.register.records.get(e.leader if e.leader else g.events.regulars.get(e.event,""),{})
		under=" · ".join([on.room() if on else g.events.where(e),who.name if who else ""].filter(func(v):return v!=""))
	var made:=line(g.events.defs[e.event].icon if e.has("event") else Lib.activities[e.activity].icon,e.name,36.,under)
	var lane=made[0]
	if e.has("event"):
		var tag:Control=lane.get_parent().get_child(0)
		tag.mouse_filter=Control.MOUSE_FILTER_STOP
		tag.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		tag.tooltip_text="Change where, when or who"
		tag.gui_input.connect(func(input):
			if input is InputEventMouseButton and input.pressed and input.button_index==MOUSE_BUTTON_LEFT:open_pad.call_deferred(e))
	if S.on_day(e,day):
		lane.bars=[{"from":e.starts,"to":e.ends,"colour":Color("e6489b"),"words":"%s to %s"%[Lib.clock(e.starts),Lib.clock(e.ends)],"ink":Color.WHITE,"row":e,"keys":["starts","ends"]}]
		if on and on.started():lane.bars[0].words+="   ·   on now, %d there"%on.people.size()
	else:lane.empty_words="Not today"
	var side:HBoxContainer=made[1]
	side.add_theme_constant_override("separation",2)
	if e.has("date"):
		var just:=text("Just today" if e.date==S.today() else "Just this once",13,SOFT)
		just.size_flags_vertical=SIZE_SHRINK_CENTER
		just.custom_minimum_size.x=82
		side.add_child(just)
		side.add_child(small("Every week",func():
			e.erase("date")
			e.days=[S.weekday(day)]
			S.touch(),"Do it again next week"))
	else:for d in 7:
		var b:=small(DAYS[d],func():
			if d in e.days:e.days.erase(d)
			else:e.days.append(d)
			S.touch(),["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"][d],d in e.days)
		for state in ["normal","hover","pressed"]:
			var s:StyleBoxFlat=b.get_theme_stylebox(state)
			s.content_margin_left=4
			s.content_margin_right=4
		b.custom_minimum_size.x=22
		side.add_child(b)
	side.add_child(small("×",func():
		g.events.cancel(e),"Cancel this event"))

# Boats and minibuses. How often, and what is on the day being looked at.
func outings():
	var T=g.trips
	heading("Day trips")
	var ways:Array=T.ways()
	if ways.is_empty():
		list.add_child(text("Nothing can collect them yet. In the map editor, add a jetty to a beach or ocean edge, or draw a taxi stop.",13,SOFT))
		return
	var today:bool=day==S.today()
	var past:bool=day<S.today()
	var lined:Array=[] if past else T.on(day)
	for o in lined:
		var made:=line(T.trip(o).get("icon","compass"),T.title(o),36.,{"boat":"Boat from the jetty","bus":"Minibus from the taxi stop"}[o.by])
		var lane=made[0]
		lane.get_parent().get_child(0).tooltip_text=T.trip(o).get("about","")
		lane.get_parent().get_child(0).mouse_filter=Control.MOUSE_FILTER_STOP
		var words:String=T.words_for(o)
		var off:bool=o.stage=="called off"
		var bar:={"from":o.starts,"to":o.ends,"colour":Color("b9b3a4") if off else Color("2a7f9e"),"words":"%s to %s%s"%[Lib.clock(o.starts),Lib.clock(o.ends),"   ·   "+words if words else ""],"ink":Color.WHITE}
		if o.stage=="":bar.merge({"row":o,"keys":["starts","ends"]})
		lane.bars=[bar]
		if o.stage=="":made[1].add_child(small("Somewhere else",func():T.swap(o),"Draw another trip from the list"))
		if o.stage in ["","gather"]:made[1].add_child(small("×",func():T.cancel(o),"Call it off"))
	if lined.is_empty():list.add_child(text("Nobody is being taken anywhere.",13,SOFT))
	var h:=across(8)
	list.add_child(h)
	var late:bool=past or today and fposmod(g.minutes,1440.)>590.
	for by in ways:
		if late or lined.any(func(o):return o.by==by and o.stage!="called off"):continue
		h.add_child(key("+ By boat" if by=="boat" else "+ By minibus",func():T.put_on(day,by),Color("2a7f9e"),Color.WHITE,14))
	var how:=text("How often",13,SOFT)
	how.size_flags_vertical=SIZE_SHRINK_CENTER
	h.add_child(how)
	for word in T.OFTEN:h.add_child(small(word,func():T.set_often(word),"From tomorrow",word==T.often))

func adder()->Control:
	var h:=across(8)
	var pick:=OptionButton.new()
	pick.focus_mode=Control.FOCUS_NONE
	pick.add_theme_font_override("font",Art.font("body"))
	pick.add_theme_font_size_override("font_size",13)
	pick.add_item("+ Something simpler…")
	pick.tooltip_text="Extra time for something the hotel does anyway"
	var ids:=[""]
	for name in S.order:
		for id in S.rows[name].activities:
			pick.add_item(Lib.activities[id].name)
			ids.append(id)
	pick.item_selected.connect(func(i):
		if i<1:return
		S.events.append({"name":Lib.activities[ids[i]].name+" special","activity":ids[i],"starts":900,"ends":1020,"days":[S.weekday(day)]})
		S.touch())
	h.add_child(pick)
	return h

# --- Behind the scenes ------------------------------------------------------

func scenes():
	heading("Behind the scenes")
	guests()
	var sky:=line("cloud","Weather")
	var plan:Array=S.forecast(day)
	for i in plan.size():sky[0].bars.append(sky_bar(plan[i],plan[i+1] if i+1<plan.size() else [FROM+1440,0]))
	sky[1].add_child(small("Forecast",func():
		S.forecast_on=not S.forecast_on
		S.sky_key=""
		S.touch(),"Follow the forecast. Off leaves the weather to you.",S.forecast_on))
	var meals:=line("burger","Getting hungry")
	for entry in g.behaviour.data.get("schedule",[]):
		if entry[0]=="hunger":meals[0].bars.append({"from":entry[1],"to":entry[2],"colour":Color("ffb06b"),"words":"%s to %s"%[Lib.clock(entry[1]),Lib.clock(entry[2])],"ink":INK})
	var doors:=line("taxi","Comings and goings")
	for p in g.bookings.due():
		if floori(p.due/1440.)==day:doors[0].dots.append([fposmod(p.due,1440.),Color("2f7fe0"),"%s, due about %s"%[desk.Book.title_of(p),Lib.clock(p.due)]])
	for p in g.register.parties.values():
		for pair in [["arrived","2fb56a","arrived"],["leaves","ef3b4b","going home"]]:
			if not p.has(pair[0]) or floori(p[pair[0]]/1440.)!=day:continue
			doors[0].dots.append([fposmod(p[pair[0]],1440.),Color(pair[1]),"%s, %s, %s"%[desk.Book.title_of(p),pair[2],Lib.clock(p[pair[0]])]])

# How many guests there is room for, and how many to expect this time of year.
func guests():
	var B=g.bookings
	var h:=across(8)
	h.custom_minimum_size.y=36
	list.add_child(h)
	var tag:=across(7)
	tag.custom_minimum_size.x=NAMES
	h.add_child(tag)
	tag.add_child(sticker("bed",28))
	var name:=text("Guests",15)
	name.size_flags_vertical=SIZE_SHRINK_CENTER
	tag.add_child(name)
	var crowd:=Crowd.new()
	crowd.board=self
	h.add_child(crowd)
	var side:=across(4)
	side.custom_minimum_size.x=SIDE
	h.add_child(side)
	var room_for:=text("Room for",12,SOFT)
	room_for.size_flags_vertical=SIZE_SHRINK_CENTER
	side.add_child(room_for)
	side.add_child(small("−",func():change_limit(-5),"Fewer rooms"))
	var n:=text(str(B.limit),14)
	n.custom_minimum_size.x=28
	n.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	n.size_flags_vertical=SIZE_SHRINK_CENTER
	side.add_child(n)
	side.add_child(small("+",func():change_limit(5),"More rooms"))

func change_limit(by:int):
	g.bookings.limit=clampi(g.bookings.limit+by,5,140)
	S.touch()

func sky_bar(entry:Array,following_one:Array)->Dictionary:
	var kind:int=entry[1]
	return {"from":maxf(FROM,entry[0]),"to":following_one[0],"colour":Color(SKY_COLOURS[kind]),"words":S.SKIES[kind],"ink":INK,"icon":SKY_ICONS[kind]}

# --- Drawing ----------------------------------------------------------------

class Hours extends Control:
	func _init():
		custom_minimum_size=Vector2(0,20)
		mouse_filter=Control.MOUSE_FILTER_IGNORE
	func _draw():
		for i in range(0,25,3):
			var words:=Lib.clock(FROM+i*60)
			var f:=Art.font("body")
			draw_string(f,Vector2(NAMES+8+i/24.*WIDE-f.get_string_size(words,0,-1,12).x*.5,15),words,HORIZONTAL_ALIGNMENT_LEFT,-1,12,SOFT)

class Needle extends Control:
	var board
	func _init():
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
	func _draw():
		if not board or board.day!=board.S.today():return
		var t:=fposmod(board.g.minutes-FROM,1440.)
		var x:float=30+NAMES+8+t/1440.*WIDE
		var top:float=board.roll.global_position.y-board.global_position.y
		draw_line(Vector2(x,top-4),Vector2(x,top+board.roll.size.y),Color("ef3b4b"),2.,true)
		draw_circle(Vector2(x,top-5),5,Color("ef3b4b"),true,-1,true)

# Drag along the bar to say how busy it should be.
class Crowd extends Control:
	var board
	var pulling:=false
	func _init():
		custom_minimum_size=Vector2(WIDE,36)
		mouse_filter=Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape=Control.CURSOR_HSIZE
		tooltip_text="Drag to set how busy this time of year is"
	func _process(_dt):queue_redraw()
	func _draw():
		var B=board.g.bookings
		var f:=Art.font("body")
		var wide:float=B.busy*.01*WIDE
		draw_style_box(Paper.box(Color("f1e9d8"),6),Rect2(0,4,WIDE,28))
		if wide>8.:draw_style_box(Paper.box(Color("ffd9a0"),6),Rect2(0,4,wide,28))
		var here:int=B.heads(B.staying())
		var now:=clampf(float(here)/B.limit,0.,1.)*WIDE
		if now>8.:draw_style_box(Paper.box(Color("ff8a1f"),6),Rect2(0,22,now,10))
		draw_line(Vector2(wide,2),Vector2(wide,34),INK,3.,true)
		draw_circle(Vector2(wide,18),7,INK,true,-1,true)
		draw_circle(Vector2(wide,18),3,Color.WHITE,true,-1,true)
		var words:="%s, %d%% full   ·   %d staying, %d on the way"%[B.words(B.busy),B.busy,here,B.heads(B.due())]
		var long:=f.get_string_size(words,0,-1,13).x
		var x:=wide+16. if wide+long+24.<WIDE else maxf(10.,wide-long-16.)
		draw_string(f,Vector2(x,18),words,HORIZONTAL_ALIGNMENT_LEFT,-1,13,INK)
	func _gui_input(e):
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			pulling=e.pressed
			board.dragging=pulling
			accept_event()
		if pulling and e is InputEventMouse:
			board.g.bookings.busy=clampi(roundi(e.position.x/WIDE*20.)*5,0,100)
			accept_event()

class Lane extends Control:
	var board
	var bars:=[]
	var dots:=[]
	var who:={}
	var empty_words:=""
	var held:={}
	var part:=0
	var start:=0.
	var before:=[]
	func _init():mouse_filter=Control.MOUSE_FILTER_PASS
	func x_of(minute:float)->float:return (minute-FROM)/SPAN*WIDE
	func spot(b:Dictionary)->Rect2:
		var a:=clampf(x_of(b.from),0.,WIDE)
		return Rect2(a,4,maxf(6.,clampf(x_of(b.to),0.,WIDE)-a),size.y-8)
	func _draw():
		draw_style_box(Paper.box(Color("f1e9d8"),6),Rect2(0,4,WIDE,size.y-8))
		for i in range(1,8):draw_line(Vector2(i/8.*WIDE,5),Vector2(i/8.*WIDE,size.y-5),Color("e0d6bf"),1.)
		var f:=Art.font("body")
		for b in bars:
			var r:=spot(b)
			draw_style_box(Paper.box(b.colour,6),r)
			if b.has("row"):
				for x in [r.position.x+5,r.end.x-5]:draw_line(Vector2(x,r.position.y+6),Vector2(x,r.end.y-6),Color(1,1,1,.75),2.,true)
			var points:=13 if size.y>30 else 11
			var words:String=b.words
			var left:=r.position.x+12
			if b.has("icon"):
				draw_texture_rect(Art.sticker(b.icon,52),Rect2(r.position+Vector2(3,1),Vector2(26,26)),false)
				left+=20
			if f.get_string_size(words,0,-1,points).x<r.end.x-left-6:draw_string(f,Vector2(left,size.y*.5+points*.36),words,HORIZONTAL_ALIGNMENT_LEFT,-1,points,b.ink)
		if empty_words:draw_string(f,Vector2(10,size.y*.5+4),empty_words,HORIZONTAL_ALIGNMENT_LEFT,-1,11 if size.y<30 else 13,SOFT)
		for d in dots:
			draw_circle(Vector2(x_of(d[0] if d[0]>=FROM else d[0]+1440),size.y*.5),8,Color.WHITE,true,-1,true)
			draw_circle(Vector2(x_of(d[0] if d[0]>=FROM else d[0]+1440),size.y*.5),6,d[1],true,-1,true)
	func under(x:float)->Dictionary:
		for b in bars:
			if b.has("row") and x>=spot(b).position.x-4 and x<=spot(b).end.x+4:return b
		return {}
	func side_of(b:Dictionary,x:float)->int:
		var r:=spot(b)
		if x<r.position.x+minf(12.,r.size.x*.3):return -1
		return 1 if x>r.end.x-minf(12.,r.size.x*.3) else 0
	func _get_cursor_shape(at:=Vector2.ZERO)->int:
		if who:return Control.CURSOR_POINTING_HAND
		var b:=under(at.x)
		return Control.CURSOR_ARROW if b.is_empty() else (Control.CURSOR_HSIZE if side_of(b,at.x) else Control.CURSOR_DRAG)
	func _get_tooltip(at:Vector2)->String:
		for d in dots:
			if absf(x_of(d[0] if d[0]>=FROM else d[0]+1440)-at.x)<9:return d[2]
		return tooltip_text
	func _gui_input(e):
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				if who:
					board.desk.open_filofax(who,"Work")
					accept_event()
					return
				held=under(e.position.x)
				if held.is_empty():return
				part=side_of(held,e.position.x)
				start=e.position.x
				before=[held.from,held.to]
				board.dragging=true
			elif not held.is_empty():
				held={}
				board.dragging=false
				board.S.touch()
			accept_event()
		elif e is InputEventMouseMotion and not held.is_empty():
			drag(e.position.x-start)
			accept_event()
	func drag(moved:float):
		var by:=roundi(moved/WIDE*1440./STEP)*STEP
		var a:float=before[0]
		var b:float=before[1]
		if part<=0:a+=by
		if part>=0:b+=by
		if part==0:
			var fix:=maxf(0.,FROM-a)-maxf(0.,b-FROM-1440.)
			a+=fix
			b+=fix
		a=clampf(a,FROM,FROM+1440-STEP) if part<=0 else a
		b=clampf(b,FROM+STEP,FROM+1440) if part>=0 else b
		if b-a<STEP*2:return
		held.from=a
		held.to=b
		held.row[held.keys[0]]=int(a)
		held.row[held.keys[1]]=int(b)
		held.words="%s to %s"%[Lib.clock(a),Lib.clock(b)]
		queue_redraw()
