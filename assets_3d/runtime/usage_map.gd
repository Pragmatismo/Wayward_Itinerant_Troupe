extends Control
## The map coloured by how much everything gets used. Blue has never been touched.
const Desk=preload("res://runtime/guests/window.gd")
const BAR=Vector2(690,64)
var u
var g
var on:=false
var ever:=true
var paints:={}
var tops:=[1,2,3,4]
var seen:=""
var wait:=0.
var chips:=[]
var keys:HBoxContainer
var which:Button

func setup(usage):
	u=usage
	g=u.g
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	keys=Desk.across(5)
	add_child(keys)
	which=Desk.key("",func():
		ever=not ever
		seen="",Color("29516b"))
	which.custom_minimum_size.x=84
	keys.add_child(which)
	keys.add_child(Desk.key("Graphs",func():g.ui.open_usage(),Color("29516b")))
	keys.add_child(Desk.key("×",func():show_map(false),Color("df6363")))

func show_map(yes:bool):
	on=yes
	visible=yes
	seen=""
	if yes:repaint()
	else:clear()

func floor_changed():
	seen=""
	wait=0.
	chips.clear()

func clear():
	for it in u.here():
		if it.thing is Dictionary and it.thing.has("node") and is_instance_valid(it.thing.node):it.thing.node.material_overlay=null

func paint(c:Color)->StandardMaterial3D:
	if not paints.has(c):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(c,.68)
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		paints[c]=mat
	return paints[c]

func repaint():
	var day:int=-1 if ever else u.today()
	seen=stamp()
	which.text="Only today" if ever else "So far"
	which.tooltip_text="Count today only" if ever else "Count everything since the start"
	chips.clear()
	var most:=1
	for it in u.here():
		if it.thing==null:continue
		var n:int=u.total([it],day)
		most=maxi(most,n)
		chips.append({"it":it,"n":n})
	tops=u.bands(most)
	chips.sort_custom(func(a,b):return a.n>b.n)
	for c in chips:
		c.colour=u.colour(c.n,tops)
		var o:Dictionary=c.it.thing
		if o.has("pool"):
			c.top=Vector3(o.at.x,o.pool.rim+.2,o.at.y)
			if o.pool.has("points"):
				var middle:=Vector2.ZERO
				var pts:PackedVector2Array=g.World.Plan.points(o.pool)
				for p in pts:middle+=p/pts.size()
				c.top=Vector3(middle.x,o.pool.rim+.1,middle.y)
				c.edge=pts
		elif is_instance_valid(o.node):
			o.node.material_overlay=paint(c.colour)
			var box:AABB=o.node.transform*o.node.get_aabb()
			c.top=Vector3(box.get_center().x,box.end.y+.12,box.get_center().z)
	chips=chips.filter(func(c):return c.has("top"))

func stamp()->String:return "%d %s %d"%[u.revision,ever,u.today()]

func _process(dt):
	# Hidden is not the same as switched off. Leave everybody's furniture alone.
	if not on:return
	wait-=dt
	if wait<=0.:
		wait=.5
		if seen!=stamp():repaint()
	keys.position=corner()+Vector2(BAR.x-keys.size.x-12,18)
	queue_redraw()

func corner()->Vector2:return Vector2(maxf(8.,(size.x-BAR.x)*.5),size.y-BAR.y-70.)

# Dark numbers on pale chips and pale on dark.
static func ink(c:Color)->Color:return Color("11253a") if c.get_luminance()>.3 else Color.WHITE

func _draw():
	if not g.player:return
	var font:Font=Desk.Art.font("body")
	var mouse:=get_local_mouse_position()
	var free:=get_viewport().gui_get_hovered_control()==null
	var taken:=[]
	var under:={}
	var near:=30.
	for c in chips:
		if g.cam.is_position_behind(c.top):continue
		var at:Vector2=g.cam.unproject_position(c.top)
		if c.has("edge"):
			var line:=PackedVector2Array()
			for p in c.edge:
				var q:=Vector3(p.x,c.top.y,p.y)
				if g.cam.is_position_behind(q):break
				line.append(g.cam.unproject_position(q))
			if line.size()==c.edge.size():
				if line.size()>2 and not Geometry2D.triangulate_polygon(line).is_empty():draw_colored_polygon(line,Color(c.colour,.3))
				line.append(line[0])
				draw_polyline(line,c.colour,3.,true)
		if not Rect2(Vector2.ZERO,size).grow(20).has_point(at):continue
		if free and at.distance_to(mouse)<near:
			near=at.distance_to(mouse)
			under=c
			under.spot=at
		var words:=str(c.n)
		var wide:=maxf(18.,font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+10.)
		var chip:=Rect2(at-Vector2(wide*.5,10),Vector2(wide,19))
		# Where it is crowded the busiest keep their numbers and the rest shrink to dots.
		if c.n==0 or taken.any(func(r):return r.intersects(chip)):
			draw_circle(at,5.,Color.WHITE,true,-1,true)
			draw_circle(at,3.7,c.colour,true,-1,true)
			continue
		taken.append(chip.grow(1))
		draw_style_box(pill(Color.WHITE),chip.grow(1.5))
		draw_style_box(pill(c.colour),chip)
		draw_string(font,Vector2(chip.position.x,at.y+4.5),words,HORIZONTAL_ALIGNMENT_CENTER,wide,13,ink(c.colour))
	legend(font)
	if under:tip(font,under)

var pills:={}
func pill(c:Color,r:=9)->StyleBoxFlat:
	var id:=[c,r]
	if not pills.has(id):pills[id]=Desk.box(c,r)
	return pills[id]

func legend(font:Font):
	var at:=corner()
	draw_style_box(pill(Color("19384df8"),16),Rect2(at,BAR))
	draw_string(font,at+Vector2(16,22),"Times used by guests "+("so far" if ever else "today"),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("b8d3de"))
	var x:=at.x+16
	var low:=1
	for i in 5:
		var words:="Never" if i==0 and ever else "Not today" if i==0 else str(low) if low>=tops[i-1] else "%d–%d"%[low,tops[i-1]]
		if i>1 and tops[i-1]==tops[i-2]:continue
		if i:low=tops[i-1]+1
		draw_style_box(pill(u.NEVER if i==0 else u.HEAT[i-1],4),Rect2(x,at.y+34,18,16))
		draw_string(font,Vector2(x+24,at.y+47),words,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("fff5da"))
		x+=38+font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x

func tip(font:Font,c:Dictionary):
	var it:Dictionary=c.it
	var lines:=[it.name+(" %d"%it.number if it.number else ""),it.place if it.place else "Not in a named place"]
	if it.guest:
		lines.append("%d so far by %d guests, %d today"%[it.guest,it.who.size(),u.total([it],u.today())])
		lines.append("Last: %s, %s"%[it.by,g.ui.when(it.last)])
	else:lines.append("Staff only so far" if it.staff else u.NOBODY)
	lines.append("Click for its graph")
	var wide:=0.
	for i in lines.size():wide=maxf(wide,font.get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,15 if i==0 else 13).x)
	var box:=Rect2(c.spot+Vector2(16,-20),Vector2(wide+24,lines.size()*18+14))
	box.position=box.position.clamp(Vector2(4,4),size-box.size-Vector2(4,4))
	draw_style_box(pill(Color("0d1d2e"),9),box)
	for i in lines.size():draw_string(font,box.position+Vector2(12,21+i*18),lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,15 if i==0 else 13,Color("fff5da") if i==0 else Color("b8d3de"))
	c.erase("spot")

# What the pointer is on, for a click.
func pointed(at:Vector2)->String:
	var best:=""
	var near:=30.
	for c in chips:
		if g.cam.is_position_behind(c.top):continue
		var far:float=g.cam.unproject_position(c.top).distance_to(at)
		if far<near:
			near=far
			best=c.it.key
	return best
