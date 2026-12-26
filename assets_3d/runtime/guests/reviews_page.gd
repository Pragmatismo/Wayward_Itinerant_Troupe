extends "res://runtime/guests/window.gd"
## The noticeboard behind the front desk. What people wrote is pinned up on the right and
## what it all adds up to is on the left.
const Words=preload("res://runtime/talk/words.gd")
const Lib=preload("res://brochure/activity_library.gd")
const GOLD=Color("f5a800")
const EMPTY=Color("ddd2ba")
const SIDE=Rect2(26,26,306,548)
const PAPERS={"card":"fffdf6","book":"fbf0d4","letter":"e6eef7"}
const KINDS={"card":"Comment card","book":"Visitors' book","letter":"Letter"}
const ICONS={"card":"ticket","book":"book","letter":"postbox"}
const SHOW={"All":[1,5],"Good":[4,5],"Middling":[3,3],"Bad":[1,2]}
const PENS=["23305c","1f5f8a","2b2b33","5a2a6b"]
var summary:VBoxContainer
var list:VBoxContainer
var roll:ScrollContainer
var tabs:HBoxContainer
var showing:="All"
var seen:=""

func _ready():
	custom_minimum_size=Vector2(968,600)
	size=custom_minimum_size
	theme=tip_theme()
	position=((get_viewport_rect().size-size)*.5).floor()
	summary=down(2)
	add_child(summary)
	summary.position=SIDE.position+Vector2(20,14)
	summary.size=SIDE.size-Vector2(40,28)
	summary.custom_minimum_size=summary.size
	var right:=down(10)
	add_child(right)
	right.position=Vector2(352,26)
	right.size=Vector2(590,548)
	right.custom_minimum_size=right.size
	tabs=across(6)
	right.add_child(tabs)
	for id in SHOW:tabs.add_child(key(id,func():
		showing=id
		fill(),Color("fffaf0"),INK,14))
	roll=scroller()
	right.add_child(roll)
	var inset:=MarginContainer.new()
	inset.mouse_filter=Control.MOUSE_FILTER_IGNORE
	inset.size_flags_horizontal=SIZE_EXPAND_FILL
	for side in ["left","top","right","bottom"]:inset.add_theme_constant_override("margin_"+side,6)
	roll.add_child(inset)
	list=down(12)
	list.size_flags_horizontal=SIZE_EXPAND_FILL
	inset.add_child(list)
	var shut:=key("×",close,Color(0,0,0,.25),Color.WHITE,17)
	add_child(shut)
	shut.position=Vector2(932,8)
	fill()

func _draw():
	draw_style_box(box(Color("c79a62"),14,0,9,Color("7d5230"),16),Rect2(Vector2.ZERO,size))
	# Cork.
	var dice:=RandomNumberGenerator.new()
	dice.seed=4
	for i in 420:draw_circle(Vector2(dice.randf_range(14,size.x-14),dice.randf_range(14,size.y-14)),dice.randf_range(.8,2.2),Color("a87b48") if i%3 else Color("ddb984"))
	draw_style_box(box(PAPER,5,0,0,INK,6),SIDE)
	pin(self,Vector2(SIDE.get_center().x,SIDE.position.y+3),Color("ef3b4b"))

static func pin(on:CanvasItem,at:Vector2,colour:Color):
	on.draw_circle(at+Vector2(1,3),7,Color(0,0,0,.22),true,-1,true)
	on.draw_circle(at,7,colour,true,-1,true)
	on.draw_circle(at-Vector2(2,2),2.2,colour.lightened(.6),true,-1,true)

func _process(dt):
	refresh_left-=dt
	if refresh_left>0.:return
	refresh_left=.5
	if seen!=stamp():fill()

func stamp()->String:return "%d %d %s %d"%[g.reviews.revision,g.reviews.post.size(),g.reviews.spread,floori(g.minutes/30.)]

func fill():
	seen=stamp()
	for b in tabs.get_children():b.modulate=Color.WHITE if b.text==showing else Color(1,1,1,.6)
	add_up()
	empty(list)
	var range_of:Array=SHOW[showing]
	var some:Array=g.reviews.list.filter(func(v):return v.stars>=range_of[0] and v.stars<=range_of[1])
	if some.is_empty():
		var panel:=PanelContainer.new()
		panel.add_theme_stylebox_override("panel",box(PAPER,4,18,0,INK,4))
		panel.add_child(text("Nothing here yet. Guests usually write something when they go home. A few fill in a card before that, and letters take a day or two." if g.reviews.list.is_empty() else "None like that.",16,SOFT,"body",true))
		list.add_child(panel)
	for v in some.slice(0,60):list.add_child(review(v))

# --- One review -------------------------------------------------------------

func review(v:Dictionary)->Control:
	var r:Dictionary=g.register.records.get(v.id,{})
	var paper:=Sheet.new()
	paper.colour=Color(["ef3b4b","2f7fe0","2fb56a","ff8a1f","7d49c9"][v.serial%5])
	paper.add_theme_stylebox_override("panel",box(Color(PAPERS[v.how]),4,14,0,INK,4))
	var col:=down(7)
	paper.add_child(col)
	var head:=across(11)
	col.add_child(head)
	var pic:=Photo.new(46.,.04 if v.serial%2 else -.04)
	pic.show_picture(r.get("photo"))
	head.add_child(pic)
	var who:=down(1)
	who.size_flags_horizontal=SIZE_EXPAND_FILL
	who.alignment=BoxContainer.ALIGNMENT_CENTER
	head.add_child(who)
	var name:=text(v.name,17,INK,"title")
	who.add_child(name)
	who.add_child(text("%s   ·   room %d"%[v.home,v.room],12,SOFT))
	who.add_child(text("%s, %s"%[KINDS[v.how],g.register.date(v.at)]+(", still staying" if v.mid else ""),12,SOFT))
	var side:=down(5)
	side.alignment=BoxContainer.ALIGNMENT_CENTER
	head.add_child(side)
	side.add_child(Stars.new(v.stars,21.))
	if r:
		var open:=key("Filofax",func():desk.open_filofax(r),Color(0,0,0,.07),INK,12)
		open.size_flags_horizontal=SIZE_SHRINK_END
		side.add_child(open)
	col.add_child(writing(v.bits,16,Color(PENS[hash(v.id)%PENS.size()])))
	if v.again:
		var foot:=across(7)
		col.add_child(foot)
		var ask:=text("Would you stay with us again?",12,SOFT)
		ask.size_flags_vertical=SIZE_SHRINK_CENTER
		foot.add_child(ask)
		var reply:=text(v.again.map(func(b):return b if b is String else "").reduce(func(a,b):return a+b,""),15,Color(PENS[hash(v.id)%PENS.size()]),"script")
		foot.add_child(reply)
	return paper

func writing(bits:Array,points:int,ink:Color)->RichTextLabel:
	var t:=prose(points)
	t.add_theme_color_override("default_color",ink)
	t.bbcode_enabled=false
	for bit in bits:
		if bit is Dictionary:t.add_image(Art.sticker(bit.s,96),int(points*1.6),int(points*1.6),Color.WHITE,INLINE_ALIGNMENT_CENTER,Rect2(),null,false,Words.name_of(bit.s))
		else:t.add_text(bit)
	return t

# --- All of them ------------------------------------------------------------

func add_up():
	empty(summary)
	var V=g.reviews
	summary.add_child(text("Reviews",28,Color("ef3b4b"),"script"))
	var v:float=V.rating()
	var top:=across(12)
	summary.add_child(top)
	top.add_child(text("%.1f"%v if v else "–",46,INK,"title"))
	var beside:=down(3)
	beside.alignment=BoxContainer.ALIGNMENT_CENTER
	top.add_child(beside)
	beside.add_child(Stars.new(v,25.))
	var n:int=V.list.size()
	beside.add_child(text(("Nothing written yet" if n==0 else "%d review%s"%[n,"" if n==1 else "s"] if n<=V.RECENT else "Last %d of %d"%[V.RECENT,n])+(", %d in the post"%V.post.size() if V.post else ""),13,SOFT))
	var bars:=Tally.new()
	bars.counts=range(5,0,-1).map(func(i):return V.list.slice(0,V.RECENT).filter(func(e):return e.stars==i).size())
	summary.add_child(bars)
	for part in [["They liked",1,"1b8a50"],["They didn't",-1,"c22f4e"]]:
		summary.add_child(text(part[0],18,INK,"script"))
		var found:Array=V.themes(part[1]).slice(0,3)
		if found.is_empty():summary.add_child(text("Nothing yet",13,SOFT))
		for t in found:
			var h:=across(6)
			summary.add_child(h)
			var label:=text(t.name,14)
			label.size_flags_horizontal=SIZE_EXPAND_FILL
			label.clip_text=true
			h.add_child(label)
			h.add_child(text(str(t.n),14,Color(part[2])))
	var team:Array=V.praised().slice(0,3)
	if team:
		summary.add_child(text("Mentioned by name",18,INK,"script"))
		var h:=across(5)
		summary.add_child(h)
		for t in team:h.add_child(key("%s %d"%[t.r.first,t.n],func():desk.open_filofax(t.r),Color("e7dfcd"),INK,13))
	var gap:=Control.new()
	gap.size_flags_vertical=SIZE_EXPAND_FILL
	gap.mouse_filter=Control.MOUSE_FILTER_IGNORE
	summary.add_child(gap)
	var change:=roundi((V.word_of_mouth()-1.)*100.)
	summary.add_child(text("Bookings: %s"%("not affected" if not V.spread else "no change yet" if change==0 else "%d%% %s, now word's got round"%[absi(change),"up" if change>0 else "down"]),13,SOFT,"body",true))
	var keys:=across(6)
	summary.add_child(keys)
	var word:=key("Word gets round",func():
		V.spread=not V.spread
		V.revision+=1
		fill(),Color("2fb56a") if V.spread else Color("e7dfcd"),Color.WHITE if V.spread else INK)
	word.tooltip_text="Good reviews bring a few more bookings and bad ones lose a few"
	keys.add_child(word)
	var ask:=key("Ask somebody",func():
		if V.ask().is_empty():g.note("Nobody has been here long enough to say")
		fill())
	ask.tooltip_text="Hand a comment card to somebody who is still here"
	keys.add_child(ask)

class Sheet extends PanelContainer:
	var colour:=Color.RED
	func _init():
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal=Control.SIZE_EXPAND_FILL
	func _draw():
		draw_circle(Vector2(size.x*.5+1,5),6,Color(0,0,0,.22),true,-1,true)
		draw_circle(Vector2(size.x*.5,2),6,colour,true,-1,true)
		draw_circle(Vector2(size.x*.5-2,0),2,colour.lightened(.6),true,-1,true)

# Part of a star counts as part of a star.
class Stars extends Control:
	var value:=0.
	var wide:=20.
	func _init(v:float,each:=20.):
		value=v
		wide=each
		custom_minimum_size=Vector2(each*5.,each)
		mouse_filter=Control.MOUSE_FILTER_IGNORE
	func _draw():
		for i in 5:
			var at:=Vector2((i+.5)*wide,wide*.53)
			draw_colored_polygon(shape(at,wide*.47,1.),EMPTY)
			var part:=clampf(value-i,0.,1.)
			if part>.04:draw_colored_polygon(shape(at,wide*.47,part),GOLD)
	static func shape(at:Vector2,r:float,part:float)->PackedVector2Array:
		var out:=PackedVector2Array()
		for i in 10:out.append(at+Vector2.UP.rotated(i*TAU/10.)*(r if i%2==0 else r*.48))
		if part>=1.:return out
		var cut:=at.x-r+part*r*2.
		var kept:=Geometry2D.intersect_polygons(out,PackedVector2Array([Vector2(at.x-r-1,at.y-r-1),Vector2(cut,at.y-r-1),Vector2(cut,at.y+r+1),Vector2(at.x-r-1,at.y+r+1)]))
		# A thin slice of a star can come in pieces. The biggest will do.
		kept.sort_custom(func(a,b):return a.size()>b.size())
		return kept[0] if kept else out

class Tally extends Control:
	var counts:=[]
	func _init():
		custom_minimum_size=Vector2(0,84)
		size_flags_horizontal=Control.SIZE_EXPAND_FILL
		mouse_filter=Control.MOUSE_FILTER_IGNORE
	func _draw():
		var f:=Art.font("body")
		var most:=maxi(1,counts.max())
		for i in 5:
			var y:=i*17.
			draw_string(f,Vector2(0,y+12),str(5-i),HORIZONTAL_ALIGNMENT_LEFT,-1,13,SOFT)
			draw_colored_polygon(Stars.shape(Vector2(17,y+8),6,1.),GOLD)
			draw_style_box(Paper.box(Color("eee6d3"),4),Rect2(30,y+3,size.x-58,10))
			if counts[i]:draw_style_box(Paper.box(GOLD,4),Rect2(30,y+3,maxf(8.,(size.x-58)*counts[i]/most),10))
			draw_string(f,Vector2(size.x-22,y+12),str(counts[i]),HORIZONTAL_ALIGNMENT_RIGHT,22,13,INK)
