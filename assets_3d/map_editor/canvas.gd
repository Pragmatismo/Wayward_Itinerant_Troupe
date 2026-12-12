extends Control
const Plan = preload("res://plan.gd")
signal selected
signal edited
signal message(text: String)
signal position_changed(at: Vector2)
var doc := Plan.blank()
var active := ""
var tool := "Select"
var step := 1.0
var centre := Vector2.ZERO
var zoom := 32.0
var cursor := Vector2.ZERO
var draft := PackedVector2Array()
var floor_stroke := false
var floor_start := Vector2.ZERO
var dragging := false
var handle := -1
var start := Vector2.ZERO
var original := PackedVector2Array()
var proposal := PackedVector2Array()

func _ready():
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_CROSS

func item() -> Dictionary:
	for f in doc.features:
		if f.id==active: return f
	return {}

func world(s: Vector2) -> Vector2:
	return centre+(s-size/2)/zoom

func screen(w: Vector2) -> Vector2:
	return size/2+(w-centre)*zoom

func snap_point(p: Vector2) -> Vector2:
	if step<=0 or Input.is_key_pressed(KEY_ALT): return p
	var best := 8.0/zoom
	var result := p.snapped(Vector2.ONE*step)
	for f in doc.features:
		if dragging and f.id==active: continue
		var corners := Plan.points(f)
		for v in corners:
			if p.distance_to(v)<best:
				best=p.distance_to(v)
				result=v
		if f.kind in ["Region","Floor","Wall"]:
			for i in (1 if f.kind=="Wall" else corners.size()):
				var q := Geometry2D.get_closest_point_to_segment(p,corners[i],corners[(i+1)%corners.size()])
				if p.distance_to(q)<best*.8:
					best=p.distance_to(q)
					result=q
	return result

func cancel():
	draft.clear()
	floor_stroke=false
	dragging=false
	queue_redraw()

func choose(id: String):
	active=id
	selected.emit()
	queue_redraw()

func add_feature(kind: String, p: PackedVector2Array):
	var f := Plan.feature(kind,p)
	var n := 1
	for other in doc.features:
		if other.kind==kind: n+=1
	f.name="%s %d"%[kind,n]
	doc.features.append(f)
	cancel()
	active=f.id
	edited.emit()
	selected.emit()

func finish():
	if tool in ["Region","Floor"] and Plan.polygon_ok(draft):
		add_feature(tool,draft)
	elif not draft.is_empty():
		message.emit("Use at least three corners and keep the outline from crossing itself.")

func view_fit():
	if doc.features.is_empty():
		centre=Vector2.ZERO
		zoom=32
	else:
		var r := Plan.footprint(doc.features[0])
		for f in doc.features: r=r.merge(Plan.footprint(f))
		centre=r.get_center()
		zoom=clampf(minf(size.x/(r.size.x+4),size.y/(r.size.y+4)),.02,160)
	queue_redraw()

func zoom_by(factor: float, pivot: Vector2):
	var anchor := world(pivot)
	zoom=clampf(zoom*factor,.02,240)
	centre+=anchor-world(pivot)
	queue_redraw()

func hit(f: Dictionary,p: Vector2) -> bool:
	var pts := Plan.points(f)
	match f.kind:
		"Region","Floor": return Geometry2D.is_point_in_polygon(p,pts)
		"Wall": return p.distance_to(Geometry2D.get_closest_point_to_segment(p,pts[0],pts[1]))<maxf(f.width/2,7/zoom)
		_: return Plan.footprint(f).grow(7/zoom).has_point(p)

func _gui_input(e):
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			centre-=e.relative/zoom
		cursor=snap_point(world(e.position))
		position_changed.emit(cursor)
		if dragging:
			if not (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
				dragging=false
			else:
				proposal=original.duplicate()
				if handle>=0:
					proposal[handle]=cursor
				else:
					var delta := cursor-start
					for i in proposal.size(): proposal[i]+=delta
		queue_redraw()
		return
	if not e is InputEventMouseButton: return
	if e.pressed: grab_focus()
	var raw := world(e.position)
	cursor=snap_point(raw)
	if not e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and floor_stroke:
			floor_stroke=false
			var end := snap_point(raw)
			if absf(end.x-floor_start.x)>.005 and absf(end.y-floor_start.y)>.005:
				add_feature("Floor",[floor_start,Vector2(end.x,floor_start.y),end,Vector2(floor_start.x,end.y)])
			queue_redraw()
			return
		if e.button_index==MOUSE_BUTTON_LEFT and dragging:
			dragging=false
			var f := item()
			if not f.is_empty() and proposal!=original:
				if (f.kind in ["Floor","Region"] and not Plan.polygon_ok(proposal)) or (f.kind=="Wall" and proposal[0].distance_to(proposal[1])<.001):
					message.emit("That edit would collapse or cross the outline.")
				else:
					f.points=Plan.point_array(proposal)
					edited.emit()
					selected.emit()
			queue_redraw()
		return
	match e.button_index:
		MOUSE_BUTTON_WHEEL_UP: zoom_by(1.2,e.position)
		MOUSE_BUTTON_WHEEL_DOWN: zoom_by(1/1.2,e.position)
		MOUSE_BUTTON_RIGHT: cancel()
		MOUSE_BUTTON_LEFT:
			match tool:
				"Select":
					if (e.double_click or e.shift_pressed) and edit_corner(raw,e.shift_pressed): return
					begin_move(raw)
				"Region","Floor":
					if tool=="Floor" and draft.is_empty():
						floor_start=cursor
						floor_stroke=true
					if (draft.size()>=3 and screen(draft[0]).distance_to(e.position)<9) or e.double_click:
						finish()
					elif draft.is_empty() or draft[-1]!=cursor:
						draft.append(cursor)
				"Wall":
					if draft.is_empty(): draft.append(cursor)
					elif draft[0].distance_to(cursor)>.001: add_feature(tool,[draft[0],cursor])
				_: add_feature(tool,[cursor])
	queue_redraw()
	accept_event()

func edit_corner(raw: Vector2, remove: bool) -> bool:
	var f := item()
	if f.get("kind","") not in ["Region","Floor"]: return false
	var points := Plan.points(f)
	var threshold := 9.0/zoom
	for i in points.size():
		if remove and points[i].distance_to(raw)<threshold:
			if points.size()==3:
				message.emit("A polygon needs at least three corners.")
				return true
			points.remove_at(i)
			break
		if not remove:
			var q := Geometry2D.get_closest_point_to_segment(raw,points[i],points[(i+1)%points.size()])
			if q.distance_to(raw)<threshold:
				points.insert(i+1,q)
				break
	if points==Plan.points(f): return false
	if Plan.polygon_ok(points):
		f.points=Plan.point_array(points)
		edited.emit()
		selected.emit()
		queue_redraw()
	return true

func begin_move(raw: Vector2):
	handle=-1
	var f := item()
	if not f.is_empty():
		var pts := Plan.points(f)
		if pts.size()>1:
			for i in pts.size():
				if pts[i].distance_to(raw)*zoom<9:
					handle=i
					break
	if handle<0:
		f={}
		var layers := ordered()
		layers.reverse()
		for candidate in layers:
			if hit(candidate,raw):
				f=candidate
				break
	choose(f.get("id",""))
	if f.is_empty(): return
	original=Plan.points(f)
	proposal=original.duplicate()
	dragging=true
	start=snap_point(raw)

func ordered() -> Array:
	var result := []
	for kind in ["Floor","Region","Wall","Object","Person","Portal"]:
		for f in doc.features:
			if f.kind==kind: result.append(f)
	return result

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("#142027"))
	var low := world(Vector2.ZERO)
	var high := world(size)
	var unit := 1.0
	while unit*zoom < 12: unit*=5
	for axis in 2:
		for i in range(ceili(low[axis]/unit),floori(high[axis]/unit)+1):
			var pos := screen(Vector2.ONE*i*unit)[axis]
			var a := Vector2(pos,0) if axis==0 else Vector2(0,pos)
			var b := Vector2(pos,size.y) if axis==0 else Vector2(size.x,pos)
			draw_line(a,b,Color("#496064") if i==0 else (Color("#31434a") if i%5==0 else Color("#213139")))
	for f in ordered(): draw_feature(f)
	if floor_stroke:
		draw_rect(Rect2(screen(floor_start),screen(cursor)-screen(floor_start)).abs(),Color("#cab58e55"))
	if not draft.is_empty():
		var line := PackedVector2Array()
		for v in draft: line.append(screen(v))
		line.append(screen(cursor))
		draw_polyline(line,Color("#ffcf85"),2,true)
		draw_circle(line[0],5,Color("#ffcf85"))
		var length := draft[-1].distance_to(cursor)
		caption(screen(cursor)+Vector2(12,-12),"%.2f m"%length)
	if doc.features.is_empty() and draft.is_empty():
		caption(size/2+Vector2(14,-12),"Choose a tool to start drawing")
	var scale_m := unit
	while scale_m*zoom < 45: scale_m*=2
	var base := Vector2(16,size.y-16)
	draw_line(base,base+Vector2(scale_m*zoom,0),Color.WHITE,2)
	caption(base-Vector2(0,6),"%.2f m"%scale_m)

func caption(pos: Vector2, value: String):
	var font := ThemeDB.fallback_font
	draw_string_outline(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,13,4,Color("#152129"))
	draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#dbe9e7"))

func draw_feature(f: Dictionary):
	var p := proposal if dragging and f.id==active else Plan.points(f)
	var sp := PackedVector2Array()
	for v in p: sp.append(screen(v))
	var ink := Color(Plan.COLORS[f.kind])
	var chosen: bool = f.id==active
	var edge := Color("#fff0bf") if chosen else ink
	var anchor := sp[0]
	match f.kind:
		"Region","Floor":
			if Geometry2D.triangulate_polygon(sp).size()>0:
				draw_colored_polygon(sp,Color(ink,.24 if f.kind=="Region" else .44))
			sp.append(sp[0])
			draw_polyline(sp,edge,2,true)
			anchor=(sp[0]+sp[1])/2
		"Wall":
			draw_line(sp[0],sp[1],edge,maxf(3,f.width*zoom),true)
			anchor=(sp[0]+sp[1])/2
		"Object":
			var dims := Vector2(f.width,f.depth)*zoom
			draw_rect(Rect2(anchor-dims/2,dims),Color(ink,.65))
			draw_rect(Rect2(anchor-dims/2,dims),edge,false,2)
		"Person":
			var w := maxf(8,f.width*zoom)
			draw_set_transform(anchor,0,Vector2(1,f.depth/f.width))
			draw_circle(Vector2.ZERO,w/2,ink)
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
			draw_circle(anchor,w*.22,edge)
		"Portal":
			draw_polyline(PackedVector2Array([anchor+Vector2.UP*8,anchor+Vector2.RIGHT*8,anchor+Vector2.DOWN*8,anchor+Vector2.LEFT*8,anchor+Vector2.UP*8]),edge,2)
	if chosen and p.size()>1:
		for v in p: draw_rect(Rect2(screen(v)-Vector2.ONE*4,Vector2.ONE*8),edge)
	if zoom>=8 or chosen: caption(anchor+Vector2(9,-8),f.name)
