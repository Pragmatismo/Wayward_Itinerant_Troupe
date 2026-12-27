extends "res://runtime/guests/window.gd"
## The log book of what gets used. Pick things on the left, and the graphs on the right show
## them by the hour or by the day, above how many guests there were at the time.
const Lib=preload("res://brochure/activity_library.gd")
# Four that stay apart for colour-blind readers too, always given out in this order.
const LINES=[Color("2f6fd0"),Color("d9720b"),Color("12946a"),Color("b0459c")]
const LEFT=Rect2(24,24,380,592)
const RIGHT=Rect2(420,24,596,592)
const DAYS=14
const SORTS=["Most used","Least used","A to Z"]
var u
var each:=false
var daily:=false
var staff:=false
var day:=0
var need:=""
var sort:=0
var find:LineEdit
var picked:=[]      # row ids, at most four
var slots:={}       # row id -> which colour it keeps
var list:Rows
var roll:ScrollContainer
var plot:Plot
var heading:Label
var under:Label
var facts:HBoxContainer
var span:Label
var why:Label
var note:Label
var keys:={}
var seen:=""
var all:=[]
var shown:=[]
var reasons:={}

func _ready():
	u=g.usage
	custom_minimum_size=Vector2(1040,640)
	size=custom_minimum_size
	theme=tip_theme()
	position=((get_viewport_rect().size-size)*.5).floor().max(Vector2(4,4))
	day=u.today()
	left()
	right()
	var shut:=key("×",close,Color(0,0,0,.25),Color.WHITE,17)
	add_child(shut)
	shut.position=Vector2(1004,6)
	fill()

func left():
	var col:=down(8)
	add_child(col)
	col.position=LEFT.position+Vector2(16,14)
	col.size=LEFT.size-Vector2(32,28)
	col.custom_minimum_size=col.size
	col.add_child(text("What gets used",24,INK,"title"))
	var bar:=across(5)
	col.add_child(bar)
	keys.type=key("Kinds of thing",func():switch(false),INK,Color.WHITE,14)
	keys.each=key("Each one",func():switch(true),INK,Color.WHITE,14)
	keys.staff=key("Guests only",func():
		staff=not staff
		fill(),Color("e7dfcd"),INK,14)
	keys.staff.tooltip_text="Count guests only, or staff as well"
	for id in ["type","each","staff"]:bar.add_child(keys[id])
	bar=across(5)
	col.add_child(bar)
	find=LineEdit.new()
	find.placeholder_text="Find…"
	find.size_flags_horizontal=SIZE_EXPAND_FILL
	find.add_theme_font_override("font",Art.font("body"))
	find.add_theme_font_size_override("font_size",14)
	find.add_theme_color_override("font_color",INK)
	find.add_theme_color_override("font_placeholder_color",SOFT)
	find.add_theme_color_override("caret_color",INK)
	for state in ["normal","focus"]:find.add_theme_stylebox_override(state,box(Color.WHITE,7,6,1,LINE))
	find.text_changed.connect(func(_t):fill())
	find.text_submitted.connect(func(_t):find.release_focus())
	bar.add_child(find)
	var needs:=[["","Everything"]]
	for id in Lib.tree.get("needs",{}):needs.append([id,Lib.tree.needs[id].title])
	needs.append_array([["basics","Food, drink and basics"],["work","Work"],["other","Other"]])
	bar.add_child(menu(needs.map(func(n):return n[1]),func(i):
		need=needs[i][0]
		fill()))
	bar.add_child(menu(SORTS,func(i):
		sort=i
		fill()))
	note=text("",13,SOFT)
	col.add_child(note)
	roll=scroller()
	col.add_child(roll)
	list=Rows.new()
	list.page=self
	list.size_flags_horizontal=SIZE_EXPAND_FILL
	roll.add_child(list)
	col.add_child(text("Click a name to see it. Tick up to four to compare them.",12,SOFT))

func menu(names:Array,cb:Callable)->OptionButton:
	var m:=OptionButton.new()
	for n in names:m.add_item(n)
	m.focus_mode=FOCUS_NONE
	m.fit_to_longest_item=false
	m.clip_text=true
	m.custom_minimum_size.x=112
	m.add_theme_font_override("font",Art.font("body"))
	m.add_theme_font_size_override("font_size",13)
	for state in ["font_color","font_hover_color","font_pressed_color"]:m.add_theme_color_override(state,INK)
	for state in ["normal","hover","pressed"]:m.add_theme_stylebox_override(state,box(Color("e7dfcd"),7,6))
	m.item_selected.connect(cb)
	return m

func right():
	var col:=down(6)
	add_child(col)
	col.position=RIGHT.position+Vector2(20,14)
	col.size=RIGHT.size-Vector2(40,28)
	col.custom_minimum_size=col.size
	heading=text("",22,INK,"title")
	heading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(heading)
	under=text("",13,SOFT)
	under.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(under)
	facts=across(8)
	col.add_child(facts)
	var bar:=across(5)
	col.add_child(bar)
	keys.day=key("One day",func():spread(false),INK,Color.WHITE,14)
	keys.daily=key("Every day",func():spread(true),INK,Color.WHITE,14)
	bar.add_child(keys.day)
	bar.add_child(keys.daily)
	var gap:=Control.new()
	gap.size_flags_horizontal=SIZE_EXPAND_FILL
	gap.mouse_filter=MOUSE_FILTER_IGNORE
	bar.add_child(gap)
	keys.back=key("‹",func():turn(-1),Color("e7dfcd"),INK,16)
	keys.on=key("›",func():turn(1),Color("e7dfcd"),INK,16)
	for id in ["back","on"]:keys[id].add_theme_color_override("font_disabled_color",INK)
	span=text("",14)
	span.custom_minimum_size.x=190
	span.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for n in [keys.back,span,keys.on]:bar.add_child(n)
	plot=Plot.new()
	plot.page=self
	plot.size_flags_vertical=SIZE_EXPAND_FILL
	plot.size_flags_horizontal=SIZE_EXPAND_FILL
	col.add_child(plot)
	bar=across(8)
	col.add_child(bar)
	why=text("",13,SOFT,"body",true)
	why.custom_minimum_size.y=36
	bar.add_child(why)
	keys.map=key("Show on the map",func():
		u.overlay.ever=daily or day!=u.today()
		u.overlay.show_map(true)
		close(),Color("16a889"),Color.WHITE,15)
	bar.add_child(keys.map)

func switch(to:bool):
	if each==to:return
	each=to
	picked.clear()
	slots.clear()
	roll.scroll_vertical=0
	fill()

func spread(to:bool):
	daily=to
	day=u.today()
	fill()

func turn(by:int):
	day=clampi(day+by*(DAYS if daily else 1),first_day(),u.today())
	fill()

func first_day()->int:return floori(u.since/u.DAY)

# Straight to one thing, from the map.
func show_item(id:String):
	each=true
	picked=[id]
	slots={id:0}
	need=""
	find.text=""
	fill()
	for i in shown.size():
		if shown[i].id==id:roll.set_deferred("scroll_vertical",maxi(0,i*Rows.TALL-120))

func pick(id:String,also:bool):
	if not also:
		picked=[] if picked==[id] else [id]
		slots={id:0}
	elif id in picked:
		picked.erase(id)
		slots.erase(id)
	elif picked.size()<LINES.size():
		picked.append(id)
		for i in LINES.size():
			if i not in slots.values():
				slots[id]=i
				break
	fill()

func _process(dt):
	refresh_left-=dt
	if refresh_left>0.:return
	refresh_left=.5
	if seen!=stamp():fill()

func stamp()->String:return "%d %s %d"%[u.revision,g.map_id,floori(g.minutes/10.)]

func range_day()->int:return -1 if daily else day

func fill():
	seen=stamp()
	day=clampi(day,first_day(),u.today())
	all=u.rows(each)
	for row in all:
		row.n=u.total(row.items,range_day(),staff)
		row.ever=u.total(row.items,-1,staff)
	picked=picked.filter(func(id):return all.any(func(r):return r.id==id))
	var word:=find.text.strip_edges().to_lower()
	shown=all.filter(func(r):return (not need or r.need==need) and (not word or word in (r.name+" "+r.place).to_lower()))
	shown.sort_custom(func(a,b):
		if sort<2 and a.n!=b.n:return a.n>b.n if sort==0 else a.n<b.n
		return (a.name+a.place).naturalnocasecmp_to(b.name+b.place)<0)
	var never:=shown.filter(func(r):return r.ever==0).size()
	note.text="%d %s   ·   %d never used"%[shown.size(),"things" if each else "kinds",never]
	for id in [["type",not each],["each",each],["day",not daily],["daily",daily]]:keys[id[0]].modulate=Color.WHITE if id[1] else Color(1,1,1,.45)
	keys.staff.text="Guests and staff" if staff else "Guests only"
	list.custom_minimum_size.y=shown.size()*Rows.TALL
	list.queue_redraw()
	details()
	plot.gather()

func chosen()->Array:
	var out:=[]
	for id in picked:out.append(all.filter(func(r):return r.id==id)[0])
	return out

func details():
	var some:=chosen()
	var things:=[]
	for r in some if some else shown:things.append_array(r.items)
	var one:Dictionary=some[0] if some.size()==1 else {}
	heading.text=one.name if one else "%d compared"%some.size() if some else "Everything" if shown.size()==all.size() else "Everything listed"
	under.text=one.place if one and one.place else (", ".join(some.map(func(r):return r.name)) if some.size()>1 else g.config.maps[g.map_id].name)
	empty(facts)
	var when:=range_day()
	var last:Dictionary=u.latest(things)
	var spent:float=u.minutes(things,when)
	var guests:int=u.people(things,when)
	for f in [[str(u.total(things,when,staff)),"uses"],[str(guests),"different guest"+("" if guests==1 else "s")],[lasting(spent),"spent on it"],[g.ui.when(last.last) if last else "Never","last used"],[str(u.using(things)),"in use now"]]:
		var tile:=PanelContainer.new()
		tile.mouse_filter=MOUSE_FILTER_PASS
		tile.size_flags_horizontal=SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel",box(Color("f1e8d4"),7,7))
		var col:=down(-2)
		tile.add_child(col)
		var big:=text(f[0],17 if f[0].length()<8 else 14)
		big.custom_minimum_size.y=24
		big.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		col.add_child(big)
		col.add_child(text(f[1],12,SOFT))
		if f[1]=="last used" and last:tile.tooltip_text="%s, on %s"%[last.by,last.name]
		facts.add_child(tile)
	if daily:
		var from:=maxi(first_day(),day-DAYS+1)
		span.text="Day %d"%(from+1) if from==day else "Days %d to %d"%[from+1,day+1]
	else:span.text="Today, day %d"%(day+1) if day==u.today() else "Day %d"%(day+1)
	keys.back.disabled=day<=first_day() if not daily else day-DAYS<first_day()
	keys.on.disabled=day>=u.today()
	for id in ["back","on"]:keys[id].modulate.a=.3 if keys[id].disabled else 1.
	why.text=explain(one,last)

func explain(one:Dictionary,last:Dictionary)->String:
	if one.is_empty():return "Hover over the graph for the numbers."
	if last:return "Last used by %s."%last.by+("" if one.items.size()==1 else " %d of the %d have never been used."%[one.items.filter(func(it):return it.guest==0).size(),one.items.size()])
	# One example is enough for a whole kind.
	if one.items.size()>1:return "None of the %d has been used by a guest."%one.items.size()+(" The first one: "+look(one.items[0]) if one.items[0].thing else "")
	return look(one.items[0])

# Working out routes takes a moment, so keep each answer for a few hotel hours.
func look(it:Dictionary)->String:
	var old:Array=reasons.get(it.key,[-INF,"",-1])
	if g.minutes-old[0]>180. or g.minutes<old[0] or it.staff!=old[2]:
		old=[g.minutes,u.reason(it),it.staff]
		reasons[it.key]=old
	return old[1]

# Shorten the middle, so "Bar stool 3" and "Bar stool 4" still look different.
static func trim(f:Font,words:String,wide:float,points:int)->String:
	if f.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x<=wide:return words
	var end:=words.get_slice(" ",words.get_slice_count(" ")-1)
	end=" "+end if end.is_valid_int() else ""
	var start:=words.trim_suffix(end)
	while start and f.get_string_size(start+"…"+end,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>wide:start=start.left(-1)
	return start.strip_edges()+"…"+end

static func lasting(m:float)->String:
	return "%dh %02dm"%[int(m)/60,int(m)%60] if m>=60. else "%d min"%roundi(m)

func _draw():
	draw_style_box(box(Color("2c6c72"),14,0,8,Color("1c4a50"),16),Rect2(Vector2.ZERO,size))
	for r in [LEFT,RIGHT]:draw_style_box(box(PAPER,8,0,0,INK,6),r)

# --- The list ----------------------------------------------------------------

class Rows extends Control:
	const TALL:=34
	var page
	var over:=-1
	func _init():
		mouse_filter=MOUSE_FILTER_PASS
		mouse_exited.connect(func():
			over=-1
			queue_redraw())
	func _gui_input(e):
		if e is InputEventMouseMotion:
			var i:=int(e.position.y/TALL)
			if i!=over:
				over=i
				queue_redraw()
		elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			var i:=int(e.position.y/TALL)
			if i>=0 and i<page.shown.size():page.pick(page.shown[i].id,e.position.x<26 or e.ctrl_pressed or e.shift_pressed)
			accept_event()
	func _draw():
		var f:Font=page.Art.font("body")
		var most:=1
		for r in page.shown:most=maxi(most,r.n)
		if page.shown.is_empty():draw_string(f,Vector2(8,24),"Nothing like that here",HORIZONTAL_ALIGNMENT_LEFT,-1,15,page.SOFT)
		var wide:=size.x-8.
		for i in page.shown.size():
			var r:Dictionary=page.shown[i]
			var y:=float(i*TALL)
			var on:bool=r.id in page.picked
			if on or i==over:draw_style_box(page.box(Color("dceaf0") if on else Color("f1e8d4"),6),Rect2(0,y+1,wide,TALL-3))
			var tick:=Rect2(7,y+9,14,14)
			if on:
				draw_style_box(page.box(page.LINES[page.slots.get(r.id,0)],4),tick)
				draw_polyline(PackedVector2Array([tick.position+Vector2(3,7),tick.position+Vector2(6,10),tick.position+Vector2(11,4)]),Color.WHITE,2.,true)
			else:draw_style_box(page.box(Color.WHITE,4,0,1,Color("b9b09a")),tick)
			var name_wide:=wide-26.-118.
			draw_string(f,Vector2(28,y+(16 if r.place else 21)),page.trim(f,r.name,name_wide,14),HORIZONTAL_ALIGNMENT_LEFT,name_wide,14,page.INK,TextServer.JUSTIFICATION_NONE)
			if r.place:draw_string(f,Vector2(28,y+29),r.place,HORIZONTAL_ALIGNMENT_LEFT,name_wide,11,page.SOFT,TextServer.JUSTIFICATION_NONE)
			var x:=wide-112.
			if r.n:
				draw_style_box(page.box(page.LINES[page.slots[r.id]] if on else Color("7fa8c9"),3),Rect2(x,y+11,maxf(3.,66.*r.n/most),10))
				draw_string(f,Vector2(wide-44,y+21),str(r.n),HORIZONTAL_ALIGNMENT_RIGHT,38,14,page.INK)
			else:draw_string(f,Vector2(x,y+21),"never" if r.ever==0 else "not that day",HORIZONTAL_ALIGNMENT_RIGHT,106,13,Color("a8352a") if r.ever==0 else page.SOFT)

# --- The graphs ---------------------------------------------------------------

class Plot extends Control:
	const X:=36.
	const GAP:=54.
	var page
	var sets:=[]      # {"name","colour","values"}
	var stay:=[]
	var here:=[]
	var marks:=[]     # what to write under each column
	var off:=[]       # columns nobody was counting in
	var pointer:=-1
	func _init():
		mouse_filter=MOUSE_FILTER_PASS
		mouse_exited.connect(func():
			pointer=-1
			queue_redraw())
	func _gui_input(e):
		if e is InputEventMouseMotion and not page.held:
			var i:=floori((e.position.x-X)/step())
			pointer=i if i>=0 and i<marks.size() else -1
			queue_redraw()
	func step()->float:return (size.x-X-6.)/maxi(1,marks.size())
	func gather():
		var u=page.u
		sets.clear()
		stay.clear()
		here.clear()
		marks.clear()
		off.clear()
		var from:int=maxi(page.first_day(),page.day-page.DAYS+1)
		var days:=range(from,page.day+1)
		var some:Array=page.chosen()
		if some.is_empty():
			var things:=[]
			for r in page.shown:things.append_array(r.items)
			some=[{"id":"","name":"Everything","items":things}]
		for r in some:
			var values:Array=days.map(func(d):return u.total(r.items,d,page.staff)) if page.daily else u.hours(r.items,page.day,page.staff)
			sets.append({"name":r.name,"colour":page.LINES[page.slots.get(r.id,0)],"values":values})
		if page.daily:
			# Always leave room for a week, so two days do not look like a landslide.
			for i in maxi(7,days.size()):
				var d:int=from+i
				marks.append("Day %d"%(d+1))
				stay.append(u.guests_in_day(d) if i<days.size() else -1.)
				here.append(u.guests_in_day(d,"here") if i<days.size() else -1.)
				off.append(i>=days.size())
			for s in sets:s.values.resize(marks.size())
		else:
			for h in 24:
				marks.append("%02d:00"%h)
				stay.append(u.guests(page.day,h))
				here.append(u.guests(page.day,h,"here"))
				off.append(stay[-1]<0.)
		if pointer>=marks.size():pointer=-1
		queue_redraw()
	static func round_up(n:float)->int:
		for top in [4,8,12,20,40,60,80,100,120,160,200,300,400,600,800,1000,1600,2000,4000]:
			if n<=top:return top
		return ceili(n/4000.)*4000
	func frame(f:Font,r:Rect2,top:int):
		for i in 5:
			var y:=r.end.y-i*r.size.y/4.
			draw_line(Vector2(r.position.x,y),Vector2(r.end.x,y),page.SOFT if i==0 else Color("e6dcc6"),1.)
			draw_string(f,Vector2(0,y+4),str(top*i/4),HORIZONTAL_ALIGNMENT_RIGHT,X-7,12,page.SOFT)
		for i in marks.size():
			if off[i]:draw_rect(Rect2(r.position.x+i*step(),r.position.y,step(),r.size.y),Color("efe6d1",.75))
	func _draw():
		var f:Font=page.Art.font("body")
		var tall:=size.y-GAP-46.
		var a:=Rect2(X,24,size.x-X-6,tall*.63)
		var b:=Rect2(X,a.end.y+GAP,a.size.x,tall*.37)
		var most:=1.
		for s in sets:for v in s.values:most=maxf(most,v if v else 0)
		var top:=round_up(most)
		draw_string(f,Vector2(0,13),"Uses each day" if page.daily else "Uses each hour",HORIZONTAL_ALIGNMENT_LEFT,-1,13,page.INK)
		if sets.size()>1:
			var x:=110.
			var room:=(size.x-x)/sets.size()
			for s in sets:
				draw_style_box(page.box(s.colour,3),Rect2(x,4,11,11))
				draw_string(f,Vector2(x+16,14),page.trim(f,s.name,room-22,12),HORIZONTAL_ALIGNMENT_LEFT,room-22,12,page.INK,TextServer.JUSTIFICATION_NONE)
				x+=room
		frame(f,a,top)
		var wide:=step()
		if pointer>=0:
			for r in [a,b]:draw_rect(Rect2(r.position.x+pointer*wide,r.position.y,wide,r.size.y),Color(page.INK,.07))
		var inner:=minf(wide-3.,46.*sets.size())
		var bar:=inner/sets.size()
		for k in sets.size():
			for i in marks.size():
				var v:float=sets[k].values[i] if sets[k].values[i] else 0.
				if v<=0.:continue
				var h:=maxf(2.,v/top*a.size.y)
				var box:StyleBoxFlat=page.box(sets[k].colour,0)
				var bend:=int(minf(4.,minf(bar*.4,h)))
				box.corner_radius_top_left=bend
				box.corner_radius_top_right=bend
				draw_style_box(box,Rect2(a.position.x+i*wide+(wide-inner)*.5+k*bar,a.end.y-h,maxf(2.,bar-(1. if sets.size()>1 else 0.)),h))
		if sets.all(func(s):return s.values.all(func(v):return not v)):draw_string(f,Vector2(a.position.x,a.get_center().y),"Not used "+("in these days" if page.daily else "this day"),HORIZONTAL_ALIGNMENT_CENTER,a.size.x,16,page.SOFT)
		# Guests underneath on their own scale, sharing the same columns.
		most=1.
		for v in stay:most=maxf(most,v)
		top=round_up(most)
		draw_string(f,Vector2(0,b.position.y-12),"Guests, on average",HORIZONTAL_ALIGNMENT_LEFT,-1,13,page.INK)
		draw_style_box(page.box(Color("a9b8c4"),3),Rect2(150,b.position.y-22,11,11))
		draw_string(f,Vector2(166,b.position.y-12),"staying",HORIZONTAL_ALIGNMENT_LEFT,-1,12,page.INK)
		draw_style_box(page.box(Color("4b6478"),3),Rect2(232,b.position.y-22,11,11))
		draw_string(f,Vector2(248,b.position.y-12),"on this floor and awake",HORIZONTAL_ALIGNMENT_LEFT,-1,12,page.INK)
		frame(f,b,top)
		inner=minf(wide-3.,46.)
		for i in marks.size():
			for pair in [[stay,Color("a9b8c4")],[here,Color("4b6478")]]:
				var h:float=maxf(0.,pair[0][i])/top*b.size.y
				if h>0.:draw_rect(Rect2(b.position.x+i*wide+(wide-inner)*.5,b.end.y-h,inner,h),pair[1])
			var every:=1 if page.daily and marks.size()<=8 else 2 if page.daily else 3
			if i%every==0:draw_string(f,Vector2(b.position.x+i*wide-(0. if page.daily else 14.),b.end.y+15),marks[i],HORIZONTAL_ALIGNMENT_CENTER if page.daily else HORIZONTAL_ALIGNMENT_LEFT,wide*every if page.daily and every>1 else wide if page.daily else -1,12,page.SOFT)
		if pointer>=0:tip(f,a)
	func tip(f:Font,a:Rect2):
		var lines:=[["",marks[pointer] if page.daily else "%s to %02d:00"%[marks[pointer],(pointer+1)%24]]]
		if off[pointer]:lines.append(["","Not counted"])
		else:
			for s in sets:lines.append([s.colour,"%d   %s"%[s.values[pointer] if s.values[pointer] else 0,s.name if s.name.length()<30 else s.name.left(28)+"…"]])
			lines.append([Color("a9b8c4"),"%d   guests staying"%roundi(stay[pointer])])
			lines.append([Color("4b6478"),"%d   on this floor and awake"%roundi(here[pointer])])
		var wide:=0.
		for l in lines:wide=maxf(wide,f.get_string_size(l[1],HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+(16. if l[0] is Color else 0.))
		var at:=Vector2(X+(pointer+1)*step()+6,a.position.y+6)
		if at.x+wide+22>size.x:at.x=X+pointer*step()-wide-28
		draw_style_box(page.box(page.INK,7),Rect2(at,Vector2(wide+22,lines.size()*18+12)))
		for i in lines.size():
			var y:=at.y+20+i*18
			if lines[i][0] is Color:draw_style_box(page.box(lines[i][0],3,0,1,Color.WHITE),Rect2(at.x+10,y-9,10,10))
			draw_string(f,Vector2(at.x+(26 if lines[i][0] is Color else 10),y),lines[i][1],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("fff0cf"))
