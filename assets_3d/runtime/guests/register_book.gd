extends "res://runtime/guests/window.gd"
## The big book on the front desk. Who is here, who is due and who sent them.
const Filofax=preload("res://runtime/guests/filofax.gd")
const SHEET=Vector2(452,540)
const STATUS={"Here":"2fb56a","Expected":"2f7fe0","Left":"8d8778"}
var list:VBoxContainer
var detail:VBoxContainer
var shown:="Guests"
var picked:=""
var seen:=-1
var tally:Label
var tabs:HBoxContainer

func _ready():
	custom_minimum_size=Vector2(968,596)
	size=custom_minimum_size
	theme=tip_theme()
	position=((get_viewport_rect().size-size)*.5).floor()
	var l:=page_at(Vector2(28,28))
	var r:=page_at(Vector2(488,28))
	var head:=across(8)
	l.add_child(head)
	head.add_child(sticker("book",40))
	var title:=text("Register",28,Color("ef3b4b"),"script")
	title.size_flags_horizontal=SIZE_EXPAND_FILL
	head.add_child(title)
	tabs=across(5)
	head.add_child(tabs)
	for id in ["Guests","Staff"]:
		var b:=key(id,func():
			shown=id
			picked=""
			fill(),Color("e7dfcd"),INK)
		b.size_flags_vertical=SIZE_SHRINK_CENTER
		tabs.add_child(b)
	tally=text("",13,SOFT)
	l.add_child(tally)
	var roll:=scroller()
	l.add_child(roll)
	list=down(4)
	list.size_flags_horizontal=SIZE_EXPAND_FILL
	roll.add_child(list)
	detail=r
	var shut:=key("×",close,Color(0,0,0,.25),Color.WHITE,17)
	add_child(shut)
	shut.position=Vector2(934,4)
	fill()

func page_at(at:Vector2)->VBoxContainer:
	var v:=down(8)
	add_child(v)
	v.position=at+Vector2(20,16)
	v.size=SHEET-Vector2(40,32)
	v.custom_minimum_size=v.size
	return v

func _draw():
	var skin:=Color("264d3f")
	draw_style_box(box(skin,14,0,3,skin.darkened(.3),16),Rect2(Vector2.ZERO,size))
	draw_style_box(box(Color("d9b25a"),0),Rect2(size.x*.5-9,0,18,size.y))
	draw_rect(Rect2(size.x*.5-7,0,14,size.y),skin.darkened(.12))
	for x in [28.,488.]:
		for i in [3,2,1]:draw_style_box(box(Color("e9e0cb").darkened(i*.03),4),Rect2(x+(i*2 if x>100 else -i*2),28+i*2,SHEET.x,SHEET.y))
		draw_style_box(box(PAPER,4),Rect2(Vector2(x,28),SHEET))
		# The fold.
		for i in 14:draw_rect(Rect2(x+SHEET.x-1-i*2 if x<100 else x+i*2,28,2,SHEET.y),Color(.35,.25,.1,.10*(1.-i/14.)))

func _process(dt):
	refresh_left-=dt
	if refresh_left>0.:return
	refresh_left=.5
	if seen!=g.register.revision:fill()

func fill():
	seen=g.register.revision
	empty(list)
	for b in tabs.get_children():b.modulate=Color.WHITE if b.text==shown else Color(1,1,1,.55)
	var R=g.register
	if shown=="Staff":
		var team:Array=R.records.values().filter(func(r):return r.kind=="staff")
		tally.text="%d on the staff"%team.size()
		if not picked and team:picked=team[0].id
		var last:=""
		team.sort_custom(func(a,b):return a.job<b.job)
		for r in team:
			if r.job!=last:
				last=r.job
				list.add_child(text(g.shifts.definitions.get(r.job,{}).get("name","Staff"),13,SOFT))
			var p=R.actor(r)
			list.add_child(entry(r.id,Color("23305c"),"bed",r.name,"%d, from %s"%[r.age,r.home],"On duty" if p and p.mind.has("shift") else ("Off duty" if p else "Asleep" if r.where=="asleep" else r.get("absent",{}).get("why","Away")),"2fb56a" if p and p.mind.has("shift") else "8d8778"))
	else:
		var all:Array=R.parties.values()
		all.sort_custom(func(a,b):
			var x:=[int(a.status=="Left"),-a.get("arrived",INF)]
			var y:=[int(b.status=="Left"),-b.get("arrived",INF)]
			return x<y)
		var staying:=all.filter(func(p):return p.status=="Here")
		var heads:=0
		for p in staying:heads+=p.members.size()
		tally.text="%s   ·   %d guests in %d rooms"%[R.date(g.minutes,true),heads,R.rooms.size()]
		if not picked and all:picked=all[0].id
		var day:=""
		for p in all:
			var when:String="Expected" if p.status=="Expected" else "Gone home" if p.status=="Left" else "Arrived "+R.date(p.arrived)
			if when!=day:
				day=when
				list.add_child(text(when,13,SOFT))
			var c:Dictionary=R.maker.companies[p.company]
			list.add_child(entry(p.id,Color(c.colour),c.icon,title_of(p),"%s   ·   %d nights"%["Room "+" & ".join(p.keys.map(func(n):return str(n))) if p.keys.size()<3 else "Rooms %d to %d"%[p.keys[0],p.keys[-1]],p.nights],p.status,STATUS[p.status]))
	show_detail()

static func title_of(p:Dictionary)->String:
	var m:Array=p.members
	if m.size()==1:return m[0].name
	var same:=m.all(func(r):return r.surname==m[0].surname)
	if m.size()==2:return ("%s & %s %s"%[m[0].first,m[1].first,m[0].surname]) if same else "%s & %s"%[m[0].name,m[1].name]
	if p.kind=="family":return "%s family, %d of them"%[m[-1].surname,m.size()]
	return "%s, party of %d"%[m[0].name,m.size()]

# One line in the book. The whole line is the button.
func entry(id:String,colour:Color,icon:String,name:String,note:String,status:String,tint:String)->Control:
	var b:=Button.new()
	b.focus_mode=Control.FOCUS_NONE
	b.custom_minimum_size=Vector2(0,48)
	b.size_flags_horizontal=SIZE_EXPAND_FILL
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal",box(Color("fff0cf") if id==picked else Color(1,1,1,0),8,0,1 if id==picked else 0,LINE))
	b.add_theme_stylebox_override("hover",box(Color("fff6df"),8,0,1,LINE))
	b.add_theme_stylebox_override("pressed",box(Color("ffe6ad"),8))
	b.pressed.connect(func():
		picked=id
		fill())
	var h:=across(9)
	b.add_child(h)
	h.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	h.offset_left=5
	h.offset_right=-8
	var tag:=PanelContainer.new()
	tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tag.size_flags_vertical=SIZE_SHRINK_CENTER
	tag.add_theme_stylebox_override("panel",box(colour,8,4))
	tag.add_child(sticker(icon,29))
	h.add_child(tag)
	var v:=down(-1)
	v.size_flags_horizontal=SIZE_EXPAND_FILL
	v.alignment=BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var n:=text(name,15)
	n.clip_text=true
	n.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(n)
	var second:=text(note,12,SOFT)
	second.clip_text=true
	v.add_child(second)
	var s:=text(status,12,Color(tint))
	s.size_flags_vertical=SIZE_SHRINK_CENTER
	h.add_child(s)
	return b

func show_detail():
	empty(detail)
	var R=g.register
	var people:=[]
	if shown=="Staff":
		if R.records.has(picked):people=[R.records[picked]]
	elif R.parties.has(picked):
		var p:Dictionary=R.parties[picked]
		people=p.members
		detail.add_child(Filofax.ticket(R,p))
		var facts:=GridContainer.new()
		facts.columns=4
		facts.mouse_filter=Control.MOUSE_FILTER_IGNORE
		facts.add_theme_constant_override("h_separation",14)
		facts.add_theme_constant_override("v_separation",1)
		detail.add_child(facts)
		var rows:=[["Arrived" if p.has("arrived") else "Due",R.date(p.get("arrived",p.get("due",p.booked)))+("" if p.has("arrived") or not p.has("due") else ", "+g.schedule.Lib.clock(p.due))],["Leaves",R.date(p.leaves) if p.has("leaves") else "%d nights"%p.nights],["Nights",str(p.nights)],["Room" if p.keys.size()==1 else "Rooms",", ".join(p.keys.map(func(n):return str(n)))]]
		for row in rows:facts.add_child(text(row[0],12,SOFT))
		for row in rows:facts.add_child(text(row[1],14))
		var why:=across(6)
		detail.add_child(why)
		why.add_child(text("Reason for visit",12,SOFT))
		why.add_child(text(R.maker.reasons[p.reason].short,14))
	if not people:
		detail.add_child(text("Nobody yet. Send a taxi, or add some guests from the sandbox.",15,SOFT,"body",true))
		return
	var roll:=scroller()
	detail.add_child(roll)
	var col:=down(10)
	col.size_flags_horizontal=SIZE_EXPAND_FILL
	var inset:=MarginContainer.new()
	inset.mouse_filter=Control.MOUSE_FILTER_IGNORE
	inset.size_flags_horizontal=SIZE_EXPAND_FILL
	for side in ["left","top","right","bottom"]:inset.add_theme_constant_override("margin_"+side,5)
	roll.add_child(inset)
	inset.add_child(col)
	for r in people:
		var h:=across(12)
		col.add_child(h)
		var pic:=Photo.new(66.,-.03 if people.find(r)%2 else .03)
		pic.show_picture(r.get("photo"))
		h.add_child(pic)
		var v:=down(2)
		v.size_flags_horizontal=SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(text(r.name,16,INK,"title"))
		var job:String=R.maker.card(r.job).a
		v.add_child(text("%d   ·   %s"%[r.age,job.left(1).to_upper()+job.substr(1)],13,SOFT))
		var keys:=across(6)
		v.add_child(keys)
		keys.add_child(key("Filofax",func():desk.open_filofax(r),Color("ef3b4b"),Color.WHITE,12))
		keys.add_child(key("Info card",func():desk.show_card(r),INK,Color.WHITE,12))
		if people.size()==1:
			var story:=Filofax.prose(15)
			story.text=Filofax.picked_out(R.situation(r))
			col.add_child(story)
		if R.actor(r) and R.actor(r).floor_id==g.map_id:keys.add_child(key("Find",func():if R.actor(r):g.ui.locate(R.actor(r)),Color("e7dfcd"),INK,12))
		elif r.where in ["upstairs","asleep","left","out"]:keys.add_child(text({"upstairs":"Upstairs","asleep":"Asleep","out":"Out for the day"}.get(r.where,"Gone home"),12,SOFT))
