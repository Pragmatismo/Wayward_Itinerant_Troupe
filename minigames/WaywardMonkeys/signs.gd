extends Control
## Who is after you and which way they are, for anybody not on the screen. It points the way,
## gets bigger as they get nearer, and turns red when a net is on its way down.
const INK:=Color("3a1410")
const NEAR:=Color("ffb03a")
const NOW:=Color("ff4a2e")
const EDGE:=64.
var g
var font:=ThemeDB.fallback_font

func setup(game):
	g=game
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(_dt):queue_redraw()

func _draw():
	if g==null or g.posse.winner!=null:return
	for k in g.posse.keepers.values():
		if not k.busy() or k.doing in ["stay_out","away","applaud","search"]:continue
		var far:float=k.gap()
		if far>26.:continue
		var head:Vector3=k.p.global_position+Vector3.UP*1.2
		if g.cam.is_position_in_frustum(head) and k.doing!="strike":continue
		# Round from the way you are looking.
		var flat:Vector3=g.cam.global_basis.inverse()*(head-g.monkey.position)
		if g.cam.is_position_in_frustum(head):continue
		var way:=Vector2(flat.x,flat.z).normalized()
		var half:=size*.5-Vector2.ONE*EDGE
		var at:=size*.5+way*minf(half.x/maxf(absf(way.x),.001),half.y/maxf(absf(way.y),.001))
		var striking:bool=k.doing=="strike"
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
