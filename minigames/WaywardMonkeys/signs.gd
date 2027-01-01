extends Control
## Who is after you and which way they are, for anybody not on the screen. It points the way,
## gets bigger as they get nearer, and turns red when a net is on its way down. And an eye at the
## top, which opens as somebody becomes sure they have seen a monkey. Shut, with a leaf over it,
## is hidden. While it is carrying anything, a green one points to the tree. When that is all it was
## sent for it turns gold.
const Guest=preload("res://guest.gd")
const INK:=Color("3a1410")
const NEAR:=Color("ffb03a")
const NOW:=Color("ff4a2e")
const EDGE:=64.
const PALE:=Color("fff4d6")
const LEAF:=Color("6fae5c")
const GOLD:=Color("ffd27a")
var g
var font:=ThemeDB.fallback_font
var lid:=0.              # how far open the eye is
var there:=0.            # and whether it is there at all
var leaf:=0.

func setup(game):
	g=game
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(dt):
	if g and g.folk:
		var had:bool=g.folk.spotted<1.6
		lid=move_toward(lid,1. if had else g.folk.seen,dt*(4. if had else 2.2))
		var tucked:bool=g.folk.hidden() and g.folk.seen<.5
		leaf=move_toward(leaf,1. if tucked else 0.,dt*3.)
		there=move_toward(there,1. if lid>.03 or tucked else 0.,dt*(3. if lid>.03 else 1.5))
	queue_redraw()

# Which way something is, round from the way you are looking, and where that meets the edge.
func round_(there_:Vector3)->Vector2:
	var flat:Vector3=g.cam.global_basis.inverse()*(there_-g.monkey.position)
	return Vector2(flat.x,flat.z).normalized()
func edge(way:Vector2)->Vector2:
	var half:=size*.5-Vector2.ONE*EDGE
	return size*.5+way*minf(half.x/maxf(absf(way.x),.001),half.y/maxf(absf(way.y),.001))

func home():
	var L=g.monkey.loot
	if not L.has() and not (g.stage and g.stage.ready_to_go()) or g.monkey.here.distance_to(L.nest)<4. and absf(g.monkey.position.y-L.nest_y)<2. or g.stage and g.stage.over>=0.:return
	var now:bool=g.stage and g.stage.ready_to_go()
	var tree:Vector3=g.home()+Vector3.UP*1.5
	var seen_:bool=g.cam.is_position_in_frustum(tree)
	var way:=round_(tree)
	var at:Vector2=(g.cam.unproject_position(tree)+Vector2(0,-34)).clamp(Vector2.ONE*EDGE,size-Vector2.ONE*EDGE) if seen_ else edge(way)
	if seen_:way=Vector2.DOWN
	var side:=way.orthogonal()
	var tint:=GOLD if now else LEAF
	var k:=1.45+.16*sin(Time.get_ticks_msec()*.008) if now else 1.
	for grow in [4.,0.]:
		var c:=INK if grow else tint
		draw_circle(at,16.*k+grow*.8,c)
		draw_colored_polygon(PackedVector2Array([at+way*(27.*k+grow*1.4),at+side*(14.*k+grow),at-side*(14.*k+grow)]),c)
	# A little tree.
	draw_rect(Rect2(at+Vector2(-1.8,1.)*k,Vector2(3.6,9.)*k),INK)
	draw_circle(at+Vector2(0,-3.)*k,6.6*k,INK)
	if not g.stage:return
	# And how far.
	var text:="%s  %d m"%["The party" if now else "Home",roundi(g.monkey.here.distance_to(L.nest))]
	var big:=24 if now else 18
	var wide:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,big).x
	var where:=Vector2(clampf(at.x-wide*.5,16.,size.x-wide-16.),at.y-30.*k if at.y>size.y*.5 else at.y+30.*k+big*1.2)
	draw_string_outline(font,where,text,HORIZONTAL_ALIGNMENT_LEFT,-1,big,8,INK)
	draw_string(font,where,text,HORIZONTAL_ALIGNMENT_LEFT,-1,big,GOLD if now else PALE)

func eye():
	if there<=0.:return
	var at:=Vector2(size.x*.5,50.)
	var open:=smoothstep(0.,1.,lid)
	var wide:=30.*(1.+.18*open)
	var tall:=lerpf(1.5,17.,open)
	var tint:=PALE.lerp(NEAR,clampf(lid*1.6,0.,1.)).lerp(NOW,clampf(lid*3.-2.,0.,1.))
	for ring in 2:
		var by:=4. if ring==0 else 0.
		var c:=INK if ring==0 else tint
		var line:PackedVector2Array=[]
		for i in 33:
			var t:=float(i)/32.*2.-1.
			line.append(at+Vector2(t*(wide+by),-(1.-t*t)*(tall+by)))
		for i in range(31,0,-1):
			var t:=float(i)/32.*2.-1.
			line.append(at+Vector2(t*(wide+by),(1.-t*t)*(tall+by)))
		draw_colored_polygon(line,Color(c,there))
	if open>.12:
		draw_circle(at,minf(tall*.86,10.5),Color(INK,there))
		draw_circle(at+Vector2(3.,-3.)*open,2.6*open,Color(PALE,there))
	if leaf>.02:
		# Tucked away behind a leaf.
		for ring in 2:
			var by:=3. if ring==0 else 0.
			var line:PackedVector2Array=[]
			var d:=Vector2(1.,-.35).normalized()
			var side:=d.orthogonal()
			for i in 25:
				var t:=float(i)/24.
				line.append(at+d*(t*2.-1.)*(27.+by)+side*sin(t*PI)*(11.+by)*leaf)
			for i in range(23,0,-1):
				var t:=float(i)/24.
				line.append(at+d*(t*2.-1.)*(27.+by)-side*sin(t*PI)*(11.+by)*leaf)
			draw_colored_polygon(line,Color(INK if ring==0 else LEAF,leaf*there))
		draw_line(at-Vector2(24.,-8.4),at+Vector2(24.,-8.4),Color(INK,leaf*there*.7),1.6,true)

func _draw():
	if g==null or g.posse.winner!=null:return
	eye()
	home()
	for k in g.posse.keepers.values()+(g.folk.busy.values() if g.folk else []):
		if not k.busy() or k.doing in ["stay_out","away","applaud","search"]:continue
		# Only the ones who are coming.
		if k is Guest and k.doing not in ["after","reach"]:continue
		var far:float=k.gap()
		if far>26.:continue
		var head:Vector3=k.p.global_position+Vector3.UP*1.2
		if g.cam.is_position_in_frustum(head):continue
		var way:=round_(head)
		var at:=edge(way)
		var striking:bool=k.doing in ["strike","reach"]
		var big:=lerpf(30.,15.,clampf(far/14.,0.,1.))*(1.25+.15*sin(Time.get_ticks_msec()*.03) if striking else 1.)
		var tint:=NOW if striking else NEAR
		var side:=way.orthogonal()
		var tip:=at+way*big*1.65
		for grow in [5.,0.]:
			var c:=INK if grow else tint
			draw_circle(at,big+grow*.8,c)
			draw_colored_polygon(PackedVector2Array([tip+way*grow*1.4,at+side*(big*.86+grow),at-side*(big*.86+grow)]),c)
		var s:=int(big*1.5)
		var wide:=font.get_string_size("!",HORIZONTAL_ALIGNMENT_LEFT,-1,s).x
		draw_string(font,at+Vector2(-wide*.5,s*.36),"!",HORIZONTAL_ALIGNMENT_LEFT,-1,s,INK)
