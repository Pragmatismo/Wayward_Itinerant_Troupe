extends "res://runtime/guests/window.gd"
## Put something on. Choose what, where, who runs it and when. Used by the timetable.
const Lib=preload("res://brochure/activity_library.gd")
const DAYS=["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"]
const WIDE=520.
var board
var entry:={}          # what is being changed, or nothing if this is new
var what:=""
var place:=""
var leader:=""
var starts:=660
var long:=60
var weekly:=false
var day:=0
var col:VBoxContainer
var fits:={}           # "event/room" -> how many there is space for

func _ready():
	custom_minimum_size=Vector2(WIDE,460)
	size=custom_minimum_size
	day=board.day
	if entry:
		what=entry.event
		place=entry.place
		leader=entry.leader
		starts=entry.starts
		long=entry.ends-entry.starts
		weekly=not entry.has("date")
	else:choose(g.events.defs.keys().front())
	col=down(9)
	col.position=Vector2(26,20)
	col.custom_minimum_size.x=WIDE-52
	col.size.x=WIDE-52
	add_child(col)
	fill()

func _draw():draw_style_box(box(PAPER,10,0,3,Color("ef3b4b"),18),Rect2(Vector2.ZERO,size))

func _process(_dt):
	# Grow and shrink with what is written on it.
	var tall:=col.get_combined_minimum_size().y+42.
	if absf(tall-size.y)>1.:
		custom_minimum_size.y=tall
		size.y=tall
		queue_redraw()

func choose(id:String):
	what=id
	var d:Dictionary=g.events.defs[id]
	place=g.events.usual_room(d)
	leader=""
	long=int(d.get("minutes",60))
	var now:float=fposmod(g.minutes,1440.)
	starts=int(ceilf((now+50.)/15.)*15.) if day==g.schedule.today() else 660
	if starts+long>1439:starts=1439-long
	if col:fill()

func room_for(name:String)->int:
	var key:=what+"/"+name
	if not fits.has(key):
		var area:Dictionary=g.events.stage.room(name)
		var d:Dictionary=g.events.defs[what]
		var found:Dictionary=g.events.stage.find(area,d.spots,int(d.people[1])) if area else {}
		fits[key]=mini(int(d.people[1]),found.places.size()) if found else 0
	return fits[key]

func picker(names:Array,at:int,cb:Callable)->OptionButton:
	var pick:=OptionButton.new()
	pick.focus_mode=Control.FOCUS_NONE
	pick.fit_to_longest_item=false
	pick.clip_text=true
	pick.custom_minimum_size.x=218
	pick.add_theme_font_override("font",Art.font("body"))
	pick.add_theme_font_size_override("font_size",14)
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:pick.add_theme_color_override(state,INK)
	for state in ["normal","hover","pressed"]:
		var s:=box(Color("f1e9d8") if state=="normal" else Color("e7dfcd"),7)
		s.content_margin_left=10
		s.content_margin_right=10
		s.content_margin_top=5
		s.content_margin_bottom=5
		pick.add_theme_stylebox_override(state,s)
	for n in names:pick.add_item(n)
	pick.select(maxi(0,at))
	pick.item_selected.connect(cb)
	return pick

func row(words:String)->HBoxContainer:
	var h:=across(8)
	col.add_child(h)
	var l:=text(words,14,SOFT)
	l.custom_minimum_size.x=52
	l.size_flags_vertical=SIZE_SHRINK_CENTER
	h.add_child(l)
	return h

func aside(h:HBoxContainer,words:String,colour:=SOFT):
	var l:=text(words,13,colour)
	l.size_flags_vertical=SIZE_SHRINK_CENTER
	l.size_flags_horizontal=SIZE_EXPAND_FILL
	l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(l)

func fill():
	empty(col)
	var head:=across(8)
	col.add_child(head)
	var title:=text("Change this" if entry else "Put something on",24,Color("ef3b4b"),"script")
	title.size_flags_horizontal=SIZE_EXPAND_FILL
	head.add_child(title)
	var shut:=key("×",close,Color(0,0,0,.2),Color.WHITE,15)
	shut.size_flags_vertical=SIZE_SHRINK_CENTER
	head.add_child(shut)
	var d:Dictionary=g.events.defs[what]
	var flow:=HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",6)
	flow.add_theme_constant_override("v_separation",6)
	col.add_child(flow)
	for id in g.events.defs:
		var e:Dictionary=g.events.defs[id]
		var b:=key("",choose.bind(id),Color("ffe07a") if id==what else Color("f1e9d8"),INK)
		b.custom_minimum_size=Vector2(56,56)
		b.icon=Art.sticker(e.icon,88)
		b.expand_icon=true
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text=e.name
		flow.add_child(b)
	col.add_child(text(d.name,19,INK))
	col.add_child(text(d.get("about",""),14,SOFT,"body",true))
	# Where.
	var rooms:Array=g.events.stage.rooms()
	var h:=row("Where")
	if rooms.is_empty():aside(h,"Name some regions in the map editor first.",Color("ef3b4b"))
	else:
		if place not in rooms:place=rooms[0]
		h.add_child(picker(rooms,rooms.find(place),func(i):
			place=rooms[i]
			fill()))
		var n:=room_for(place)
		aside(h,"Room for %d"%n if n>=int(d.people[0]) else "Nowhere to do it in here" if n==0 else "Room for only %d"%n,Color("2fb56a") if n>=mini(6,int(d.people[1])) else Color("ff8a1f") if n else Color("ef3b4b"))
	# Who.
	var hotel:bool=d.get("leader",{}).get("from","outside")=="hotel"
	var ids:=[""]
	var names:=["Whoever is free" if hotel else "Somebody from outside"]
	var known=g.events.regulars.get(what,"")
	if known and g.register.records.has(known):names[0]=g.register.records[known].name+", again"
	var staff:Array=g.register.records.values().filter(func(r):return r.kind=="staff" and r.where!="left" and r.id!=known)
	staff.sort_custom(func(a,b):return [int(a.get("event","")!=what),a.name]<[int(b.get("event","")!=what),b.name])
	for r in staff:
		ids.append(r.id)
		names.append("%s · %s"%[r.name,g.shifts.definitions.get(r.job,{}).get("name","Staff").to_lower() if r.job!="run_event" else g.events.defs.get(r.get("event",""),{}).get("leader",{}).get("title","visitor")])
	h=row("Who")
	h.add_child(picker(names,ids.find(leader),func(i):
		leader=ids[i]
		fill()))
	var r:Dictionary=g.register.records.get(leader if leader else known if not hotel else "",{})
	aside(h,g.commute.way_words(r) if r else "A "+d.get("leader",{}).get("title","leader") if not hotel else "")
	# When.
	h=row("When")
	h.add_child(key("−",shift.bind(-15,0),Color("e7dfcd"),INK,14))
	var at:=text(Lib.clock(starts),15)
	at.custom_minimum_size.x=74
	at.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	at.size_flags_vertical=SIZE_SHRINK_CENTER
	h.add_child(at)
	h.add_child(key("+",shift.bind(15,0),Color("e7dfcd"),INK,14))
	var for_:=text("for",14,SOFT)
	for_.size_flags_vertical=SIZE_SHRINK_CENTER
	h.add_child(for_)
	h.add_child(key("−",shift.bind(0,-15),Color("e7dfcd"),INK,14))
	var t:=text(length(),15)
	t.custom_minimum_size.x=92
	t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	t.size_flags_vertical=SIZE_SHRINK_CENTER
	h.add_child(t)
	h.add_child(key("+",shift.bind(0,15),Color("e7dfcd"),INK,14))
	h=row("")
	var once:="Just today" if day==g.schedule.today() else "Just that day"
	for pair in [[once,false],["Every "+DAYS[g.schedule.weekday(day)],true]]:
		h.add_child(key(pair[0],func():
			weekly=pair[1]
			fill(),INK if weekly==pair[1] else Color("e7dfcd"),Color.WHITE if weekly==pair[1] else INK,13))
	var foot:=across(8)
	foot.alignment=BoxContainer.ALIGNMENT_END
	col.add_child(foot)
	if entry:foot.add_child(key("Cancel the event",func():
		g.events.cancel(entry)
		close(),Color("e7dfcd"),INK,14))
	var go:=key("That's it" if entry else "Book it",book,Color("ef3b4b"),Color.WHITE,16)
	go.disabled=rooms.is_empty()
	foot.add_child(go)

func length()->String:
	var h:=int(long/60.)
	var m:=long%60
	return ("%d min"%m if h==0 else "%d hour%s"%[h,"" if h==1 else "s"] if m==0 else "%dh %dm"%[h,m])

func shift(by:int,more:int):
	long=clampi(long+more,30,300)
	starts=clampi(starts+by,FIRST,1439-long)
	fill()
const FIRST=300

func book():
	var e:=entry
	if e.is_empty():e=g.events.book(what,place,starts,leader,day)
	e.event=what
	e.place=place
	e.leader=leader
	e.name=g.events.defs[what].name if not entry or e.get("activity")!=g.events.defs[what].activity else e.name
	e.starts=starts
	e.ends=starts+long
	if weekly:
		e.erase("date")
		if g.schedule.weekday(day) not in e.days:e.days.append(g.schedule.weekday(day))
	else:
		e.date=day
		e.days=[]
	g.events.changed(e)
	close()
