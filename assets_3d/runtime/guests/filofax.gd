extends "res://runtime/guests/window.gd"
## Somebody's own ring binder. Me, Now and People today. Planner pages next.
const T=preload("res://temperament.gd")
const Lib=preload("res://brochure/activity_library.gd")
const LEATHER=["7a4326","5b2333","24405c","2f5a43","3a3440","a0522d"]
const SHADES={"energy":"d9541e","sociability":"c22f7d","rules":"2c5fb3","patience":"16807a","adventure":"7d49c9","tidiness":"1f77a8","spending":"a87400","temper":"d1273a","fun":"d23c94","pleasant":"2b8a4b",
	"love":"c22f4e","hate":"6b5a4e","secret":"7d49c9"}
const PAGES=[["Me","ffd23a"],["Now","86d6ff"],["People","ffb3d4"]]
const SHEET=Vector2(372,470)
var r:Dictionary
var page:="Me"
var left:MarginContainer
var right:MarginContainer
var tabs:VBoxContainer
var numbers:=false
var live:={}
var seen:=-1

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
	for i in tabs.get_child_count():
		tabs.get_child(i).position.x=0
		tabs.get_child(i).modulate=Color.WHITE if PAGES[i][0]==page else Color(.82,.8,.78)
	match page:
		"Me":me()
		"Now":now()
		"People":friends()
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
	if not r.links:pages[0].add_child(text("Nobody here yet. The rest of this page is for people "+{"she":"she","he":"he"}.get(r.says,"they")+" will meet.",15,SOFT,"body",true))
	for i in r.links.size():
		var l:Dictionary=r.links[i]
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
		v.add_child(text(l.says.capitalize(),13,SOFT))
		var natural:=Gauge.new("We click",Color("ff6fb5"),28)
		natural.show_value(l.click/100.,click_words(l.click))
		var past:=Gauge.new("What we've been through",Color("7d49c9"),28)
		past.show_value(l.bond/100.,bond_words(l.bond))
		v.add_child(natural)
		v.add_child(past)
		if them:
			var open:=key("Open their filofax",func():desk.open_filofax(them),Color("e7dfcd"),INK,12)
			open.size_flags_horizontal=SIZE_SHRINK_BEGIN
			v.add_child(open)

static func click_words(n:int)->String:return "Like that" if n>84 else "Very well" if n>68 else "Well enough" if n>50 else "Hard work" if n>34 else "Not at all"
static func bond_words(n:int)->String:return "Everything" if n>84 else "Plenty" if n>66 else "A fair bit" if n>46 else "Not much"

# --- Live -------------------------------------------------------------------

func _process(dt):
	refresh_left-=dt
	if refresh_left>0.:return
	refresh_left=.3
	if seen!=g.register.revision:
		seen=g.register.revision
		if page=="People":return turn(page)
	update()

# The lettering has one weight, so the important parts are picked out in colour.
static func picked_out(words:String)->String:
	return words.replace("[b]","[color=#c22f4e]").replace("[/b]","[/color]")

func put(node,words:String):
	words=picked_out(words)
	if node.text!=words:node.text=words

func update():
	if live.has("photo"):live.photo.show_picture(r.get("photo"))
	if not live.has("story"):return
	var p=g.register.actor(r)
	put(live.story,g.register.situation(r))
	var lines:PackedStringArray=[]
	if p:
		var at:String=g.behaviour.place(p.here)
		lines.append("[b]%s[/b]%s"%[g.ui.activity(p).replace("_"," "),", "+at if at else ""])
		var wants:Array=p.mind.needs.keys().map(func(k):return {"hunger":"hungry","thirst":"thirsty","toilet":"in need of the toilet"}.get(k,k))
		if wants:lines.append("[color=#d1273a]%s %s.[/color]"%[{"she":"She's","he":"He's"}.get(r.says,"They're"),g.register.and_list(wants)])
		live.mood.show_value(g.behaviour.mood(p.mind)/100.,str(g.behaviour.mood(p.mind)))
		live.energy.show_value(p.mind.energy,str(roundi(p.mind.energy*100)))
	else:lines.append("[b]%s[/b]"%{"upstairs":"Upstairs in the room","left":"Gone home","expected":"On the way"}.get(r.where,""))
	put(live.doing,"\n".join(lines))
	var past:PackedStringArray=[]
	if p:past.append_array(PackedStringArray(p.mind.history.slice(0,8)))
	elif r.has("saved"):past.append_array(PackedStringArray(r.saved.mind.history.slice(0,8)))
	for i in range(r.events.size()-1,-1,-1):past.append("[color=#6d7390]%s · %s[/color]"%[g.register.date(r.events[i].at),r.events[i].text])
	put(live.history,"\n".join(past))
