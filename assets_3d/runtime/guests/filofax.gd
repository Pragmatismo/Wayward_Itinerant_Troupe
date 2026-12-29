extends "res://runtime/guests/window.gd"
## Somebody's own ring binder.
const T=preload("res://temperament.gd")
const Lib=preload("res://brochure/activity_library.gd")
const LEATHER=["7a4326","5b2333","24405c","2f5a43","3a3440","a0522d"]
const SHADES={"energy":"d9541e","sociability":"c22f7d","rules":"2c5fb3","patience":"16807a","adventure":"7d49c9","tidiness":"1f77a8","spending":"a87400","temper":"d1273a","fun":"d23c94","pleasant":"2b8a4b","modesty":"b0567a",
	"love":"c22f4e","hate":"6b5a4e","secret":"7d49c9"}
const PAGES=[["Me","ffd23a"],["Now","86d6ff"],["Planner","ffb27a"],["People","ffb3d4"],["Notes","d0bdff"],["Work","b9e08a"]]
const Words=preload("res://runtime/talk/words.gd")
const PENS=["23305c","1f4fae","7a2d86","0f6f5c"]
const MOODS={"strong positive":"1f8f4e","positive":"2fa866","no effect":"6d7390","negative":"d9762b","strong negative":"d1273a"}
const SHEET=Vector2(372,470)
var r:Dictionary
var page:="Me"
var left:MarginContainer
var right:MarginContainer
var tabs:VBoxContainer
var numbers:=false
var padlock:Button
var live:={}
var seen:=-1
var day:=-1        # the page the planner is open at
var pad:={}         # something about to be written in

func _ready():
	custom_minimum_size=Vector2(844,518)
	size=custom_minimum_size
	theme=tip_theme()
	var open:int=desk.get_children().filter(func(c):return c.get_script()==get_script()).size()
	position=((get_viewport_rect().size-size)*.5+Vector2(46,30)*(open-1)).floor()
	left=sheet(Vector2(24,24))
	right=sheet(Vector2(434,24))
	tabs=down(5)
	add_child(tabs)
	tabs.position=Vector2(806,54)
	for entry in PAGES:
		var b:=key(entry[0],turn.bind(entry[0]),Color(entry[1]),INK,14)
		b.custom_minimum_size=Vector2(70,40)
		tabs.add_child(b)
	var shut:=key("×",close,Color(0,0,0,.25),Color.WHITE,17)
	add_child(shut)
	shut.position=Vector2(784,-4)
	padlock=key("",func():
		desk.locked=not desk.locked
		for other in desk.get_children():
			if other.get_script()==get_script():other.turn(other.page),Color(0,0,0,.18))
	padlock.add_theme_constant_override("icon_max_width",24)
	add_child(padlock)
	padlock.position=Vector2(738,-6)
	turn(page)

func sheet(at:Vector2)->MarginContainer:
	var m:=MarginContainer.new()
	m.mouse_filter=Control.MOUSE_FILTER_IGNORE
	m.position=at+Vector2(20,18)
	m.size=SHEET-Vector2(40,34)
	m.custom_minimum_size=m.size
	add_child(m)
	return m

func _draw():
	var skin:=Color(LEATHER[hash(r.id)%LEATHER.size()])
	draw_style_box(box(skin,20,0,3,skin.darkened(.25),14),Rect2(Vector2.ZERO,Vector2(822,size.y)))
	var stitch:=skin.lightened(.35)
	for y in [9.,size.y-9.]:
		for x in range(20,800,11):draw_line(Vector2(x,y),Vector2(x+6,y),stitch,1.6,true)
	for x in [9.,813.]:
		for y in range(20,int(size.y)-20,11):draw_line(Vector2(x,y),Vector2(x,y+6),stitch,1.6,true)
	for x in [24.,434.]:
		for i in [2,1]:draw_style_box(box(Color("e9e0cb").darkened(i*.03),6),Rect2(x+i*2,24+i*2,SHEET.x,SHEET.y))
		draw_style_box(box(PAPER,6),Rect2(Vector2(x,24),SHEET))
	# Six rings down the spine.
	for i in 6:
		var y:=66.+i*77.
		for x in [386.,444.]:draw_circle(Vector2(x,y),5,skin.darkened(.3))
		draw_arc(Vector2(415,y),29,PI*1.06,PI*1.94,20,Color("8d97a8"),6,true)
		draw_arc(Vector2(415,y-1),29,PI*1.1,PI*1.9,20,Color("e4eaf2"),2.4,true)

func turn(to:String):
	page=to
	live.clear()
	empty(left)
	empty(right)
	padlock.icon=Art.sticker("lock" if desk.locked else "unlock",48)
	padlock.tooltip_text="Locked. Press to make changes." if desk.locked else "Unlocked. Drag mood and energy, change working hours or write in the planner."
	tabs.get_child(PAGES.size()-1).visible=r.kind=="staff"
	for i in tabs.get_child_count():
		tabs.get_child(i).position.x=0
		tabs.get_child(i).modulate=Color.WHITE if PAGES[i][0]==page else Color(.82,.8,.78)
	match page:
		"Me":me()
		"Now":now()
		"Planner":planner()
		"People":friends()
		"Notes":notes()
		"Work":work()
	seen=g.register.revision
	update()

# --- Me ---------------------------------------------------------------------

func me():
	var col:=down(4 if numbers else 9)
	left.add_child(col)
	var top:=across(12)
	col.add_child(top)
	if not numbers:
		live.photo=Photo.new(136.,-.04)
		top.add_child(live.photo)
	var who:=down(3)
	who.size_flags_horizontal=SIZE_EXPAND_FILL
	top.add_child(who)
	if numbers:who.add_child(text(r.name,24,Color("ef3b4b"),"script"))
	else:
		who.add_child(text(r.first,28,Color("ef3b4b"),"script"))
		if r.surname:who.add_child(text(r.surname,17,INK,"title"))
	var look:=key("Show the numbers" if not numbers else "Back to the photo",func():
		numbers=not numbers
		turn("Me"),Color("e7dfcd"),INK,12)
	if numbers:
		look.size_flags_vertical=SIZE_SHRINK_CENTER
		top.add_child(look)
		for id in T.TRAITS:
			var v:float=r.traits[id]
			var bar:=Gauge.new(T.TRAITS[id][0],Color(SHADES[id]),33)
			bar.centred=true
			bar.tooltip_text="%s  ←   %s   →  %s"%[T.TRAITS[id][1],T.TRAITS[id][0],T.TRAITS[id][2]]
			bar.show_value(v/100.,"%s   %d"%[T.TRAITS[id][1 if v<50 else 2] if absf(v-50)>12 else "In between",v])
			col.add_child(bar)
	else:
		var job:String=g.register.maker.card(r.job).a
		for line in [[str(r.age),"Age"],[r.home,"From"],[job.left(1).to_upper()+job.substr(1),"Job"]]:
			who.add_child(text(line[1],11,SOFT))
			who.add_child(text(line[0],15,INK,"body",true))
		var likes:=across(7)
		col.add_child(likes)
		likes.add_child(text("Loves",13,SOFT))
		for id in r.loves.slice(0,2):likes.add_child(badge(id))
		if r.hates:
			var no:=across(7)
			col.add_child(no)
			no.add_child(text("Not for me",13,SOFT))
			no.add_child(badge(r.hates[0]))
		var gap:=Control.new()
		gap.size_flags_vertical=SIZE_EXPAND_FILL
		gap.mouse_filter=Control.MOUSE_FILTER_IGNORE
		col.add_child(gap)
		look.size_flags_horizontal=SIZE_SHRINK_BEGIN
		col.add_child(look)
	var page_two:=down(8)
	right.add_child(page_two)
	page_two.add_child(text("About me",24,INK,"script"))
	page_two.add_child(text("As told to the video dating people",12,SOFT))
	var roll:=scroller()
	page_two.add_child(roll)
	var words:=prose(15)
	words.add_theme_constant_override("line_separation",1)
	words.add_theme_constant_override("paragraph_separation",9)
	words.text=bio()
	var inset:=MarginContainer.new()
	inset.mouse_filter=Control.MOUSE_FILTER_IGNORE
	inset.size_flags_horizontal=SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_right",10)
	inset.add_child(words)
	roll.add_child(inset)

func badge(id:String)->Control:
	var a:Dictionary=Lib.activities.get(id,{})
	var h:=across(3)
	h.mouse_filter=Control.MOUSE_FILTER_PASS
	h.tooltip_text=a.get("name",id)
	h.add_child(sticker(a.get("icon","heart"),26))
	h.add_child(text(a.get("name",id.capitalize()),13))
	return h

# Starred phrases light up. Hover one to see the number behind it.
func bio()->String:
	var out:PackedStringArray=[]
	if r.get("own_story",""):return "\n".join(r.story.map(func(s):return s.text.replace("[","[lb]").replace("*","")))
	for part in r.story:
		var tint:String=SHADES.get(part.about,"23305c")
		var tip:=""
		if T.TRAITS.has(part.about):
			var v:float=r.traits[part.about]
			tip="%s %d of 100 · %s"%[T.TRAITS[part.about][0],v,T.TRAITS[part.about][1 if v<50 else 2]]
		elif part.about in ["love","hate"]:
			var a:Dictionary=Lib.activities.get(part.list.get_slice("/",1),{})
			tip=("Loves " if part.about=="love" else "Avoids ")+str(a.get("name","")).to_lower()
		elif part.about=="secret":tip="Secretly curious"
		var bits:PackedStringArray=part.text.split("*")
		var line:=""
		for i in bits.size():
			if i%2==0:line+=bits[i]
			elif tip:line+="[hint=%s][color=#%s]%s[/color][/hint]"%[tip,tint,bits[i]]
			else:line+=bits[i]
		out.append(line)
	# Breathe every few sentences instead of one brick of text.
	var text_out:=""
	for i in out.size():
		text_out+=out[i]
		if i<out.size()-1:text_out+="\n" if i%3==(0 if out.size()<8 else 2) or i==out.size()-2 else " "
	return text_out

# --- Now --------------------------------------------------------------------

func now():
	var col:=down(10)
	left.add_child(col)
	col.add_child(text("Right now",24,INK,"script"))
	live.story=prose(16)
	col.add_child(live.story)
	var line:=down(4)
	col.add_child(line)
	live.doing=prose(16)
	line.add_child(live.doing)
	var other:=down(9)
	right.add_child(other)
	var p:Dictionary=g.register.party(r) if r.kind=="guest" else {}
	if p:other.add_child(slip(p))
	var bars:=across(16)
	other.add_child(bars)
	live.mood=Gauge.new("Mood",Color("2fb56a"),30)
	live.energy=Gauge.new("Energy",Color("ff8a1f"),30)
	bars.add_child(live.mood)
	bars.add_child(live.energy)
	if not desk.locked:
		live.mood.changed=func(v):if g.register.actor(r):g.register.actor(r).mind.mood=v*100.
		live.energy.changed=func(v):if g.register.actor(r):g.register.actor(r).mind.energy=v
	live.feel=prose(14)
	other.add_child(live.feel)
	other.add_child(text("Lately",18,INK,"script"))
	var roll:=scroller()
	other.add_child(roll)
	live.history=prose(14)
	roll.add_child(live.history)

func slip(p:Dictionary)->Control:return ticket(g.register,p)

# The booking slip everyone gets from their travel company.
static func ticket(register,p:Dictionary)->PanelContainer:
	var c:Dictionary=register.maker.companies[p.company]
	var panel:=PanelContainer.new()
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",box(Color(c.colour),9,9))
	var h:=across(9)
	panel.add_child(h)
	h.add_child(sticker(c.icon,48))
	var v:=down(0)
	v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var ink:=Color(c.ink)
	v.add_child(text(c.name,16,ink,"title",true))
	v.add_child(text(c.scheme,13,ink))
	v.add_child(text(c.strap,12,Color(ink,.8)))
	return panel

# --- People -----------------------------------------------------------------

func friends():
	var pages:=[down(12),down(12)]
	left.add_child(pages[0])
	right.add_child(pages[1])
	pages[0].add_child(text("People I know",24,INK,"script"))
	pages[1].add_child(text("",24,INK,"script"))
	var met:Array=r.get("met",[]).duplicate()
	met.sort_custom(func(a,b):return a.bond>b.bond)
	if not r.links and not met:pages[0].add_child(text("Nobody yet. The rest of this page is for people "+{"she":"she","he":"he"}.get(r.says,"they")+" will meet.",15,SOFT,"body",true))
	var known:Array=r.links+met
	# Friends and family get a photograph. Everybody else gets a line in the address book.
	var pictured:=known.slice(0,maxi(2,r.links.size()))
	var rest:=known.slice(pictured.size())
	if rest:pages[1].add_child(address_book(rest))
	for i in pictured.size():
		var l:Dictionary=pictured[i]
		var them:Dictionary=g.register.records.get(l.id,{})
		var h:=across(12)
		pages[0 if i<2 else 1].add_child(h)
		var pic:=Photo.new(82.,.03 if i%2 else -.03)
		pic.show_picture(them.get("photo"))
		h.add_child(pic)
		var v:=down(3)
		v.size_flags_horizontal=SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(text(l.name,16,INK,"title",true))
		v.add_child(text(l.says.left(1).to_upper()+l.says.substr(1),13,SOFT))
		var natural:=Gauge.new("We click",Color("ff6fb5"),28)
		natural.show_value(l.click/100.,click_words(l.click))
		var past:=Gauge.new("What we've been through",Color("7d49c9"),28)
		past.show_value(l.bond/100.,bond_words(roundi(l.bond)))
		v.add_child(natural)
		v.add_child(past)
		if them:
			var open:=key("Open their filofax",func():desk.open_filofax(them),Color("e7dfcd"),INK,12)
			open.size_flags_horizontal=SIZE_SHRINK_BEGIN
			v.add_child(open)

func address_book(list:Array)->Control:
	var v:=down(5)
	for l in list.slice(0,8):
		var h:=across(6)
		h.mouse_filter=MOUSE_FILTER_PASS
		h.tooltip_text="%s · %s%s"%[l.name,l.says,", "+l.where if l.get("where","") else ""]
		var who:=key(l.first,func():desk.open_filofax(g.register.records.get(l.id,{})),Color("e7dfcd"),INK,13)
		who.custom_minimum_size.x=92
		h.add_child(who)
		h.add_child(text(l.says.left(1).to_upper()+l.says.substr(1),13,Color("c22f4e") if l.bond<22 else Color("1b8a50") if l.bond>=48 else SOFT))
		for id in ["common","gripe"]:
			if l.get(id,""):
				var s:=sticker(l[id],22)
				h.add_child(s)
				if id=="gripe":s.modulate=Color(1,.72,.72)
		v.add_child(h)
	return v

# --- Planner ----------------------------------------------------------------

# One page to a day. Ink is a promise, pencil is an idea. What was not done is crossed
# out with a reason and what was gets a tick.
func planner():
	if day<0:day=g.planner.today()
	var col:=down(6)
	left.add_child(col)
	var top:=across(6)
	col.add_child(top)
	var back:=key("‹",leaf.bind(-1),Color("e7dfcd"),INK,16)
	var on:=key("›",leaf.bind(1),Color("e7dfcd"),INK,16)
	back.disabled=day<=0
	top.add_child(back)
	var name:=text(g.register.date(day*1440.),22,Color("ef3b4b") if day==g.planner.today() else INK,"script")
	name.size_flags_horizontal=SIZE_EXPAND_FILL
	name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(name)
	top.add_child(on)
	var roll:=scroller()
	col.add_child(roll)
	live.day=down(7)
	live.day.size_flags_horizontal=SIZE_EXPAND_FILL
	roll.add_child(inset(live.day))
	live.stamp=""
	if pad:return write_in()
	var other:=down(6)
	right.add_child(other)
	var head:=across(6)
	other.add_child(head)
	var title:=text("To do",24,INK,"script")
	title.size_flags_horizontal=SIZE_EXPAND_FILL
	head.add_child(title)
	if not desk.locked and r.where!="left":
		var pen:=key("Write something in",func():
			var from:=maxf(day*1440.+600.,ceilf((g.minutes+15.)/30.)*30.)
			pad={"id":"","at":from,"with":[]}
			turn("Planner"),Color("e7dfcd"),INK,12)
		pen.size_flags_vertical=SIZE_SHRINK_CENTER
		head.add_child(pen)
	var list:=scroller()
	other.add_child(list)
	live.list=down(6)
	live.list.size_flags_horizontal=SIZE_EXPAND_FILL
	list.add_child(inset(live.list))

# Keeps things clear of the scroll bar.
static func inset(node:Control)->MarginContainer:
	var m:=MarginContainer.new()
	m.mouse_filter=MOUSE_FILTER_IGNORE
	m.size_flags_horizontal=SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_right",9)
	m.add_child(node)
	return m

func leaf(by:int):
	day=maxi(0,day+by)
	turn("Planner")

func write_day():
	var stamp:="%d/%d/%d"%[r.get("pages",0),floori(g.minutes/10.),day]
	if live.stamp==stamp:return
	live.stamp=stamp
	empty(live.day)
	var pen:=Color(PENS[hash(r.id)%PENS.size()])
	var rows:Array=g.planner.on(r,day).map(func(e):return [e.at,e])
	if r.kind=="staff":
		for span in g.schedule.shift_of(r,day):rows.append([day*1440.+span[0],span])
	rows.sort_custom(func(a,b):return a[0]<b[0])
	var line_drawn:bool=day!=g.planner.today()
	for row in rows:
		if not line_drawn and row[0]>g.minutes:
			line_drawn=true
			live.day.add_child(Rule.new(Lib.clock(g.minutes)))
		live.day.add_child(entry(row[1],pen) if row[1] is Dictionary else shift_band(row[1]))
	if not line_drawn and rows:live.day.add_child(Rule.new(Lib.clock(g.minutes)))
	if rows.is_empty():
		var staying:bool=r.kind=="staff" or g.register.party(r).get("leaves",INF)>day*1440.
		live.day.add_child(text("Nothing written in." if staying else "Home by now.",15,SOFT,"body",true))
	if not live.has("list"):return
	empty(live.list)
	var list:Array=g.planner.todo(r)
	for item in list.filter(func(x):return not x.done)+list.filter(func(x):return x.done):
		var h:=across(8)
		h.add_child(Tick.new(item.done>0.,true))
		h.add_child(scrawl(item.words,17,SOFT if item.done else pen,item.done>0.))
		live.list.add_child(h)
	if list.is_empty():live.list.add_child(text("No list. It'll come back to them.",15,SOFT,"body",true))

func entry(e:Dictionary,pen:Color)->Control:
	var gone:bool=e.state in ["missed","crossed"]
	var ink:=pen if e.ink or e.state=="done" else Color("8b8f9c")
	if gone or e.state=="blank":ink=Color("a9a397")
	var h:=across(7)
	h.mouse_filter=MOUSE_FILTER_PASS
	h.tooltip_text={"doing":"On it now","done":"Done","missed":"Didn't happen","crossed":"Crossed out","blank":""}.get(e.state,"In ink, so they mean it" if e.ink else "In pencil. See how it goes")
	var when:=text(Lib.clock(e.at),13,ink if gone else INK)
	when.custom_minimum_size=Vector2(56,24)
	when.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	when.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	when.size_flags_vertical=SIZE_SHRINK_BEGIN
	h.add_child(when)
	var mark:=sticker(e.get("icon",Words.icon(e.id)),26)
	mark.size_flags_vertical=SIZE_SHRINK_BEGIN
	if gone:mark.modulate=Color(1,1,1,.4)
	h.add_child(mark)
	var v:=down(0)
	v.size_flags_horizontal=SIZE_EXPAND_FILL
	h.add_child(v)
	var who:String=g.planner.company(r,e)
	v.add_child(scrawl(e.words+([" "+who] if who else []),18,ink,gone))
	if e.note:v.add_child(scrawl(e.note,14,Color("b3261e") if gone else Color("2b8a4b")))
	if e.state=="done":h.add_child(Tick.new(true,false))
	elif not desk.locked and (e.state=="" and e.why!="meal" or e.state=="crossed" and e.at>g.minutes):
		var b:=key("×" if e.state=="" else "↺",func():
			if e.state=="":g.planner.cross_out(r,e)
			else:g.planner.put_back(r,e)
			live.stamp=""
			update(),Color(0,0,0,0),SOFT,15)
		b.tooltip_text="Cross it out" if e.state=="" else "Put it back"
		b.size_flags_vertical=SIZE_SHRINK_BEGIN
		h.add_child(b)
	return h

func shift_band(span:Array)->Control:
	var panel:=PanelContainer.new()
	panel.mouse_filter=MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",box(Color("b9e08a"),7,6))
	panel.add_child(text("Work, %s to %s"%[Lib.clock(span[0]),Lib.clock(span[1])],14))
	return panel

# Choose a sticker, a time and who with.
func write_in():
	var col:=down(9)
	right.add_child(col)
	col.add_child(text("Write something in",22,INK,"script"))
	var grid:=HFlowContainer.new()
	grid.mouse_filter=MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation",4)
	grid.add_theme_constant_override("v_separation",4)
	col.add_child(grid)
	for id in g.planner.known:
		var b:=key("",func():
			pad.id=id
			turn("Planner"),Color("ffd23a") if pad.id==id else Color("efe7d5"))
		b.icon=Art.sticker(Words.icon(id),64)
		b.add_theme_constant_override("icon_max_width",27)
		b.tooltip_text=Lib.activities[id].name+". "+Lib.times_text(id)
		grid.add_child(b)
	var h:=across(8)
	col.add_child(h)
	h.add_child(key("−",slip_time.bind(-30.),Color("e7dfcd"),INK,16))
	var when:=text("%s, %s"%[Lib.clock(pad.at),g.register.date(pad.at)],17)
	when.size_flags_horizontal=SIZE_EXPAND_FILL
	when.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(when)
	h.add_child(key("+",slip_time.bind(30.),Color("e7dfcd"),INK,16))
	var friends_:Array=(r.links+r.get("met",[]).filter(func(l):return l.bond>=35)).filter(func(l):return g.register.records.get(l.id,{}).get("where","left") not in ["left","expected"]).slice(0,8)
	if friends_:
		col.add_child(text("With",13,SOFT))
		var row:=HFlowContainer.new()
		row.mouse_filter=MOUSE_FILTER_IGNORE
		col.add_child(row)
		for l in friends_:
			row.add_child(key(l.first,func():
				if l.id in pad.with:pad.with.erase(l.id)
				elif pad.with.size()<5:pad.with.append(l.id)
				turn("Planner"),Color("ffb3d4") if l.id in pad.with else Color("efe7d5"),INK))
	var warning:=""
	if pad.id and not g.planner.open_at(pad.id,pad.at):warning="It'll be shut then."
	elif pad.id in r.hates:warning="%s can't stand it."%r.first
	if warning:col.add_child(text(warning,14,Color("d1273a"),"body",true))
	var keys:=across(8)
	col.add_child(keys)
	var go:=key("Write it in",func():
		var cast:Array=[r]+pad.with.map(func(id):return g.register.records[id])
		g.planner.arrange(cast,pad.id,pad.at,"you",true)
		day=floori(pad.at/1440.)
		pad={}
		turn("Planner"),Color("2fb56a"))
	go.disabled=not pad.id
	if go.disabled:go.modulate=Color(1,1,1,.5)
	keys.add_child(go)
	keys.add_child(key("Never mind",func():
		pad={}
		turn("Planner"),Color("e7dfcd"),INK))

func slip_time(by:float):
	pad.at=maxf(pad.at+by,ceilf((g.minutes+5.)/30.)*30.)
	turn("Planner")

# Drawn by hand, more or less.
class Tick extends Control:
	var ticked:=false
	var boxed:=false
	func _init(yes:bool,square:bool):
		ticked=yes
		boxed=square
		custom_minimum_size=Vector2(22,24)
		mouse_filter=MOUSE_FILTER_IGNORE
	func _draw():
		if boxed:draw_polyline(PackedVector2Array([Vector2(3,5),Vector2(17,4),Vector2(18,19),Vector2(4,20),Vector2(3,5)]),SOFT,1.7,true)
		if ticked:draw_polyline(PackedVector2Array([Vector2(5,12),Vector2(9.5,18),Vector2(21,2)]),Color("2b8a4b"),2.6,true)

# Where today has got to.
class Rule extends Control:
	var words:=""
	func _init(at:String):
		words=at
		custom_minimum_size=Vector2(60,12)
		mouse_filter=MOUSE_FILTER_IGNORE
	func _draw():
		var red:=Color("ef3b4b")
		draw_string(Art.font("body"),Vector2(0,10),words,HORIZONTAL_ALIGNMENT_RIGHT,56,11,red)
		draw_line(Vector2(62,6),Vector2(size.x-4,6),red,1.6,true)
		draw_circle(Vector2(62,6),3,red)

# --- Notes ------------------------------------------------------------------

# Scribbled down at the time. Plans and promises on one side, things that were
# funny on the other. Everybody has their own pen.
func notes():
	live.count=-1
	var col:=down(8)
	left.add_child(col)
	col.add_child(text("Notes",24,INK,"script"))
	var roll:=scroller()
	col.add_child(roll)
	live.notes=down(7)
	live.notes.size_flags_horizontal=SIZE_EXPAND_FILL
	roll.add_child(live.notes)
	var other:=down(8)
	right.add_child(other)
	other.add_child(text("You had to be there",24,INK,"script"))
	var roll_two:=scroller()
	other.add_child(roll_two)
	live.jokes=down(10)
	live.jokes.size_flags_horizontal=SIZE_EXPAND_FILL
	roll_two.add_child(live.jokes)

func write_notes():
	var count:int=r.get("notes",[]).size()+r.get("jokes",[]).size()*1000+(int(r.notes[0].at) if r.get("notes") else 0)
	for j in r.get("jokes",[]):count+=j.told*7+(3 if j.over else 0)
	if live.count==count:return
	live.count=count
	empty(live.notes)
	empty(live.jokes)
	var pen:=Color(PENS[hash(r.id)%PENS.size()])
	var day:=-1
	for n in r.get("notes",[]).slice(0,40):
		if floori(n.at/1440.)!=day:
			day=floori(n.at/1440.)
			live.notes.add_child(text(g.register.date(n.at),12,SOFT))
		live.notes.add_child(scrawl(n.bits,16,Color("b3261e") if n.kind=="promise" else pen))
	if not r.get("notes"):live.notes.add_child(text("Nothing written down yet.",15,SOFT,"body",true))
	for j in r.get("jokes",[]):
		var mine:bool=j.by_id==r.id
		var list:Array=g.talk.book.loose.get("write joke mine" if mine else "write joke",["[joke]"])
		var with:=""
		for other in g.register.records.values():
			if other!=r and other.get("jokes",[]).any(func(k):return is_same(k,j)):with=other.first
		var bits:Array=g.talk.scribble(list[j.line%list.size()],{"B":j.by if not mine else (with if with else "They"),"place":j.place if j.place else "breakfast"},{"joke":j.stickers})
		var v:=down(0)
		v.add_child(scrawl(bits,18,pen if not j.over else SOFT))
		v.add_child(text(("%s, %s"%[g.register.date(j.at),Lib.clock(j.at)])+(" · wore a bit thin" if j.over else " · told %s"%("once more" if j.told==1 else "%d times since"%j.told) if j.told else ""),11,SOFT))
		live.jokes.add_child(v)
	if not r.get("jokes"):live.jokes.add_child(text("No jokes shared yet. Give it an evening.",15,SOFT,"body",true))

# Handwriting with stickers stuck in it.
func scrawl(bits:Array,points:int,ink:Color,struck:=false)->RichTextLabel:
	var t:=prose(points)
	t.add_theme_font_override("normal_font",Art.font("script"))
	t.add_theme_color_override("default_color",ink)
	t.add_theme_constant_override("line_separation",-5)
	t.bbcode_enabled=false
	if struck:t.push_strikethrough()
	for bit in bits:
		if bit is Dictionary:
			t.add_image(Art.sticker(bit.s,96),int(points*1.7),int(points*1.7),Color.WHITE,INLINE_ALIGNMENT_CENTER,Rect2(),null,false,Words.name_of(bit.s))
		else:t.add_text(bit)
	return t

static func click_words(n:int)->String:return "Like that" if n>84 else "Very well" if n>68 else "Well enough" if n>50 else "Hard work" if n>34 else "Not at all"
static func bond_words(n:int)->String:return "Everything" if n>84 else "Plenty" if n>66 else "A fair bit" if n>46 else "Not much"

# --- Work -------------------------------------------------------------------

func work():
	if r.kind!="staff":return turn("Me")
	var S=g.schedule
	var name:String=S.place_for(r.job)
	var row:Dictionary=S.row(name)
	var col:=down(10)
	left.add_child(col)
	col.add_child(text("Work",24,INK,"script"))
	var top:=across(8)
	col.add_child(top)
	top.add_child(sticker(row.icon,40))
	var v:=down(0)
	top.add_child(v)
	var ev:Dictionary=g.events.defs.get(r.get("event",""),{}) if r.job=="run_event" else {}
	if ev:
		top.get_child(0).texture=Art.sticker(ev.icon,80)
		v.add_child(text(ev.leader.get("title","visitor").capitalize(),16,INK,"title"))
		v.add_child(text("Comes in for "+ev.name.to_lower(),14,SOFT))
	else:
		v.add_child(text(g.shifts.definitions.get(r.job,{}).get("name","Staff"),16,INK,"title"))
		v.add_child(text(name,14,SOFT))
	var ride:=across(8)
	col.add_child(ride)
	ride.add_child(sticker({"car":"car","bike":"bicycle","motorbike":"scooter"}.get(g.commute.kind(r),"taxi" if r.get("vehicle","")=="taxi" or ev and not r.get("room","") else "bed"),28))
	var how:=text(g.commute.way_words(r),15)
	how.size_flags_vertical=SIZE_SHRINK_CENTER
	ride.add_child(how)
	if r.has("stay") and r.where=="here":col.add_child(text("Stopping on until about "+S.Lib.clock(int(fposmod(r.stay,1440.)/15.)*15),14,INK,"body",true))
	if ev:
		for e in S.events.filter(func(e):return e.has("event") and (e.leader==r.id or not e.leader and e.event==r.get("event",""))):
			col.add_child(text("%s · %s, %s"%[g.events.where(e),S.Lib.clock(e.starts),"once" if e.has("date") else ", ".join(e.days.map(func(d):return ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"][d]))],14,INK,"body",true))
		return
	col.add_child(text("Follows the hotel schedule" if not r.has("hours") else "Keeps their own hours",15))
	if r.has("hours"):
		for i in 2:
			var h:=across(8)
			col.add_child(h)
			var l:=text(["Starts","Finishes"][i],14,SOFT)
			l.custom_minimum_size.x=70
			h.add_child(l)
			if not desk.locked:h.add_child(key("−",nudge_hours.bind(i,-30),Color("e7dfcd"),INK,15))
			var t:=text(S.Lib.clock(r.hours[i]),17)
			t.custom_minimum_size.x=74
			t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			h.add_child(t)
			if not desk.locked:h.add_child(key("+",nudge_hours.bind(i,30),Color("e7dfcd"),INK,15))
	if S.away(r,S.today()):
		col.add_child(text("%s until %s"%[r.absent.why,g.register.date(r.absent.until*1440.)],15,Color("d1273a"),"body",true))
	if not desk.locked:
		var keys:=HFlowContainer.new()
		keys.mouse_filter=Control.MOUSE_FILTER_IGNORE
		col.add_child(keys)
		if r.has("hours"):keys.add_child(key("Follow the hotel schedule",func():
			r.erase("hours")
			S.touch()
			turn("Work")))
		else:keys.add_child(key("Give them their own hours",func():
			var mine:Array=S.shift_of(r,S.today())
			r.hours=mine[0].duplicate() if mine else [540,1020]
			S.touch()
			turn("Work")))
		var gone:=HFlowContainer.new()
		gone.mouse_filter=Control.MOUSE_FILTER_IGNORE
		col.add_child(gone)
		if S.away(r,S.today()):gone.add_child(key("Back to work",func():
			S.call_back(r)
			turn("Work"),Color("2fb56a")))
		else:
			for entry in [["Off sick today","Off sick",1],["Away for two days","Away for a couple of days",2]]:
				gone.add_child(key(entry[0],func():
					S.call_away(r,entry[1],entry[2])
					turn("Work"),Color("e7dfcd"),INK))
	var week:=down(9)
	right.add_child(week)
	week.add_child(text("This week",24,INK,"script"))
	for d in range(S.today(),S.today()+7):
		var h:=across(8)
		week.add_child(h)
		var when:=text(g.register.date(d*1440.),14,INK if d==S.today() else SOFT)
		when.custom_minimum_size.x=150
		h.add_child(when)
		var spans:Array=S.shift_of(r,d)
		h.add_child(text(r.absent.why if S.away(r,d) else (S.span_text(spans) if spans else "Day off"),14,INK if spans else Color("2fa866")))

func nudge_hours(which:int,by:int):
	var h:Array=r.hours
	h[which]=clampi(h[which]+by,0,1800)
	if h[1]-h[0]<30:h[1-which]=h[which]+(30 if which==0 else -30)
	g.schedule.touch()
	turn("Work")

# --- Live -------------------------------------------------------------------

func _process(dt):
	refresh_left-=dt
	if refresh_left>0.:return
	refresh_left=.3
	if seen!=g.register.revision:
		seen=g.register.revision
		if page in ["People","Work"]:return turn(page)
	update()

# The lettering has one weight, so the important parts are picked out in colour.
static func picked_out(words:String)->String:
	return words.replace("[b]","[color=#c22f4e]").replace("[/b]","[/color]")

func put(node,words:String):
	words=picked_out(words)
	if node.text!=words:node.text=words

# What the thing they are doing is like, in the same words the activity files use.
func feeling(p)->String:
	if p.asleep:return "Fast asleep.  [color=#a35a10]very restful[/color]"
	var id:String=g.feelings.doing(p)
	if id=="waiting":return "Waiting about.  [color=#%s]negative[/color]"%MOODS.negative
	if not id:return "Nothing much on"+(". Tired." if p.mind.energy<.3 else ".")
	var mood:String=g.feelings.word(g.feelings.mood_step(p,id))
	return "%s.  [color=#a35a10]%s[/color], [color=#%s]%s[/color]"%[Lib.activities[id].name,Lib.ENERGY[Lib.feels(id).x+2],MOODS[mood],mood]

# How the holiday is going for them, out of five.
func verdict()->String:
	if r.kind!="guest":return ""
	if r.get("reviews"):return "\nGave the hotel [color=#a35a10]%d out of 5[/color]."%r.reviews[0].stars
	if g.reviews.stay(r).minutes<30.:return ""
	return "\nWould give the hotel [color=#a35a10]%d out of 5[/color] so far."%roundi(g.reviews.opinion(r))

func memory(entry:Dictionary)->String:
	var name:String=Lib.activities[entry.id].name if entry.id else ""
	var why:String=entry.why
	var words:=(name+(", "+why if why else "")) if name else why.left(1).to_upper()+why.substr(1)
	return "[color=#6d7390]%s[/color]  %s  [color=#%s]%s[/color]"%[Lib.clock(entry.at),words,MOODS.get(entry.get("mood",""),"6d7390"),entry.get("mood","")]

func update():
	if live.has("photo"):live.photo.show_picture(r.get("photo"))
	if live.has("notes"):write_notes()
	if live.has("day"):write_day()
	if not live.has("story"):return
	var p=g.register.actor(r)
	put(live.story,g.register.situation(r))
	var lines:PackedStringArray=[]
	if p:
		var at:String=g.behaviour.place(p.here)
		lines.append("[b]%s[/b]%s"%[g.ui.activity(p).replace("_"," "),", "+at if at else ""])
		var wants:Array=p.mind.needs.keys().map(func(k):return {"hunger":"hungry","thirst":"thirsty","toilet":"in need of the toilet"}.get(k,k))
		if p.mind.has("tired") and not p.asleep:wants.append("ready for a lie down")
		if g.pastimes.has(p):lines.append(g.pastimes.describe(p))
		if wants:lines.append("[color=#d1273a]%s %s.[/color]"%[{"she":"She's","he":"He's"}.get(r.says,"They're"),g.register.and_list(wants)])
		live.mood.show_value(g.behaviour.mood(p.mind)/100.,str(g.behaviour.mood(p.mind)))
		live.energy.show_value(p.mind.energy,str(roundi(p.mind.energy*100)))
	else:lines.append("[b]%s[/b]"%{"upstairs":"Upstairs in the room","asleep":"Asleep upstairs","out":g.trips.whereabouts(r)[0],"left":"Gone home","expected":"On the way","away":r.get("absent",{}).get("why","Away"),"below":r.get("doing","Downstairs")}.get(r.where,""))
	put(live.doing,"\n".join(lines))
	put(live.feel,(feeling(p) if p else "")+verdict())
	var past:PackedStringArray=[]
	var mind:Dictionary=p.mind if p else r.get("saved",{}).get("mind",{})
	for entry in mind.get("marks",[]).slice(0,14):past.append(memory(entry))
	if past.is_empty():past.append_array(PackedStringArray(mind.get("history",[]).slice(0,4)))
	for i in range(r.events.size()-1,-1,-1):past.append("[color=#6d7390]%s · %s[/color]"%[g.register.date(r.events[i].at),r.events[i].text])
	put(live.history,"\n".join(past))
