extends Control
const Plan = preload("res://plan.gd")
const Cat=preload("res://catalog.gd")
const Paint=preload("res://paint.gd")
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
var floor_start := Vector2i.ZERO
var last_cell := Vector2i.ZERO
var pending_tiles := {}
var floor_id := "staff_carpet_weave"
var brush := "Brush"
var brush_size := 1
var wall_id := "blank"
var library_id := "staff_single_bed"
var resizing := false
var opposite := Vector2.ZERO
var resize_rect := Rect2()
var site_cache := {}
var visibility_level:=2
var detail:=1
var object_labels:=true
var edge_snap:=false
const Placement=preload("res://placement.gd")
const Runs=preload("res://wall_runs.gd")
func shown(kind:String)->bool:
	return kind=="Region" or (visibility_level>=1 and kind in ["Wall","Floor"]) or visibility_level==2

var filter_kind := ""
var wall_painting := false
var wall_snapshot := []
var wall_last := Vector2.ZERO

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
	if Input.is_key_pressed(KEY_ALT): return p
	if edge_snap:return nearest_edge(p)
	if step<=0:return p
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
	pending_tiles.clear()
	resizing=false
	if wall_painting:
		doc.features=wall_snapshot
		wall_painting=false
		wall_snapshot=[]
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
	if kind=="Region": f.colour=Plan.choose_colour(doc.features,Plan.footprint(f).get_center())
	if tool=="Object library" and Cat.entries.has(library_id):
		bind_model(f,library_id)
	if kind=="Object":f.elevation=Placement.support(doc,f,p[0])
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
	if doc.features.is_empty() and doc.floor_tiles.is_empty():
		centre=Vector2.ZERO
		zoom=32
	else:
		var r := Plan.bounds(doc)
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
		if resizing:
			resize_rect=Rect2(opposite,cursor-opposite).abs()
		elif wall_painting:
			var end:=world(e.position)
			var steps:=clampi(ceili(wall_last.distance_to(end)*4),1,4096)
			for i in range(1,steps+1): repaint_at(wall_last.lerp(end,float(i)/steps))
			wall_last=end
		elif floor_stroke:
			var cell:=Vector2i(world(e.position).floor())
			if brush=="Line": pending_tiles=Paint.stroke(floor_start,cell,brush_size)
			else: pending_tiles.merge(Paint.stroke(last_cell,cell,brush_size))
			last_cell=cell
		elif dragging:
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
	if e.button_index==MOUSE_BUTTON_LEFT and e.pressed and tool!="Select" and not shown("Object" if tool=="Object library" else tool):
		message.emit("Choose a visibility level that includes "+tool+" to edit it.")
		return
	var raw := world(e.position)
	cursor=snap_point(raw)
	if not e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and resizing:
			resizing=false
			var f:=item()
			if not f.is_empty() and minf(resize_rect.size.x,resize_rect.size.y)>=.05:
				f.points=Plan.point_array([resize_rect.get_center()])
				f.width=resize_rect.size.x
				f.depth=resize_rect.size.y
				edited.emit()
				selected.emit()
			queue_redraw()
			return
		if e.button_index==MOUSE_BUTTON_LEFT and wall_painting:
			wall_painting=false
			wall_snapshot=[]
			edited.emit()
			selected.emit()
			return
		if e.button_index==MOUSE_BUTTON_LEFT and floor_stroke:
			floor_stroke=false
			Paint.apply_tiles(doc,pending_tiles,floor_id)
			pending_tiles={}
			edited.emit()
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
					if f.kind=="Object":f.elevation=Placement.support(doc,f,proposal[0])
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
				"Floor":
					floor_start=Vector2i(raw.floor())
					last_cell=floor_start
					if brush=="Fill":
						var cells:=Paint.flood(doc,floor_start)
						if cells.is_empty(): message.emit("Fill needs a region, a closed wall loop or a connected painted area (up to 65,536 tiles).")
						else:
							Paint.apply_tiles(doc,cells,floor_id)
							edited.emit()
					else:
						floor_stroke=true
						pending_tiles=Paint.stroke(floor_start,floor_start,brush_size)
				"Region":
					if (draft.size()>=3 and screen(draft[0]).distance_to(e.position)<9) or e.double_click:
						finish()
					elif draft.is_empty() or draft[-1]!=cursor:
						draft.append(cursor)
				"Wall":
					if draft.is_empty():
						wall_snapshot=doc.features.duplicate(true)
						if repaint_at(raw):
							wall_painting=true
							wall_last=raw
						else:
							wall_snapshot=[]
							if wall_id!="erase": draft.append(cursor)
					elif draft[0].distance_to(cursor)>.001:
						draw_wall(draft[0],cursor)
						draft.clear()
						edited.emit()
						selected.emit()
				"Object":
					if not begin_resize(raw): add_feature("Object",[cursor])
				"Object library":
					if Cat.entries.has(library_id): add_feature("Object",[cursor])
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
	if begin_resize(raw): return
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
			if filter_kind!="" and candidate.kind!=filter_kind: continue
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
			if f.kind==kind and shown(kind): result.append(f)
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
	for key in doc.floor_tiles:
		if not pending_tiles.has(key): tile(key,doc.floor_tiles[key],low,high)
	for key in pending_tiles:
		if floor_id!="erase": tile(key,floor_id,low,high)
	for f in ordered(): draw_feature(f)
	if tool=="Floor" and not floor_stroke and get_rect().size!=Vector2.ZERO and Rect2(Vector2.ZERO,size).has_point(get_local_mouse_position()):
		var under:=world(get_local_mouse_position()).floor()
		var width:=1 if brush=="Fill" else brush_size
		var brush_rect:=Rect2(screen(under-Vector2.ONE*floori(width/2.0)),Vector2.ONE*width*zoom)
		draw_rect(brush_rect,Color("#fff0bf"),false,1.5)
	if not draft.is_empty():
		var line := PackedVector2Array()
		for v in draft: line.append(screen(v))
		line.append(screen(cursor))
		draw_polyline(line,Color("#ffcf85"),2,true)
		draw_circle(line[0],5,Color("#ffcf85"))
		var length := draft[-1].distance_to(cursor)
		caption(screen(cursor)+Vector2(12,-12),"%.2f m"%length)
	if doc.features.is_empty() and doc.floor_tiles.is_empty() and draft.is_empty():
		caption(size/2+Vector2(14,-12),"Choose a tool to start drawing")
	var scale_m := unit
	while scale_m*zoom < 45: scale_m*=2
	var base := Vector2(16,size.y-16)
	draw_line(base,base+Vector2(scale_m*zoom,0),Color.WHITE,2)
	caption(base-Vector2(0,6),"%.2f m"%scale_m)

func caption(pos: Vector2, value: String, pixels:=13, colour:=Color("#dbe9e7")):
	var font := ThemeDB.fallback_font
	draw_string_outline(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,3,Color("#152129"))
	draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,colour)

func draw_feature(f: Dictionary):
	var p := proposal if dragging and f.id==active else Plan.points(f)
	var sp := PackedVector2Array()
	for v in p: sp.append(screen(v))
	var ink := Color(f.get("colour",Plan.COLORS[f.kind]))
	if f.kind=="Wall" and Cat.entries.has(f.get("wall_type","")): ink=Cat.tint(f.wall_type)
	if f.kind=="Object":ink=Color("#559dc5") if f.has("model") else Color("#8796c4")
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
			draw_line(sp[0],sp[1],edge,maxf(3,f.width*zoom)+2,true)
			var ids:=Runs.finishes(f)
			for i in ids.size():
				var colour:=Cat.tint(ids[i]) if detail>0 else ink
				draw_line(sp[0].lerp(sp[1],float(i)/ids.size()),sp[0].lerp(sp[1],float(i+1)/ids.size()),colour,maxf(1,f.width*zoom),true)
			anchor=(sp[0]+sp[1])/2
		"Object":
			var dims := Vector2(f.width,f.depth)*zoom
			if resizing and chosen:
				anchor=screen(resize_rect.get_center())
				dims=resize_rect.size*zoom
			draw_rect(Rect2(anchor-dims/2,dims),Color(ink,.65))
			draw_rect(Rect2(anchor-dims/2,dims),edge,false,2)
			if chosen and not f.has("model"):
				for corner in rect_corners(Rect2(anchor-dims/2,dims)):
					draw_rect(Rect2(corner-Vector2.ONE*4,Vector2.ONE*8),edge)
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
	if f.kind=="Region":
		var coords:Array=f.points
		if not site_cache.has(f.id) or site_cache[f.id][0]!=coords:
			site_cache[f.id]=[coords.duplicate(true),Plan.label_site(Plan.points(f))]
		var site:Vector3=Plan.label_site(p) if dragging and chosen else site_cache[f.id][1]
		var font:=ThemeDB.fallback_font
		var available:=site.z*zoom
		var extent:=font.get_string_size(f.name,HORIZONTAL_ALIGNMENT_LEFT,-1,20)
		var factor:=minf(1.0,2*available/maxf(1,extent.length()+6))
		if factor>.3:
			draw_set_transform(screen(Vector2(site.x,site.y)),0,Vector2.ONE*factor)
			caption(Vector2(-extent.x/2,(font.get_ascent(20)-font.get_descent(20))/2),f.name,20,Color("#ffe4ad"))
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		return
	if f.kind=="Wall" or not object_labels:return
	if zoom>=8 or chosen: caption(anchor+Vector2(7,-6),f.name,11,Color("#a1b0bb"))

func tile(key: String,id: String,low: Vector2,high: Vector2):
	if visibility_level==0:return
	var p:=Vector2(Plan.cell_at(key))
	if p.x<low.x-1 or p.y<low.y-1 or p.x>high.x or p.y>high.y:return
	var r:=Rect2(screen(p),Vector2.ONE*zoom)
	var texture:=Cat.tile_texture(id)
	if detail==0:draw_rect(r,Color("#506069"),false,1)
	elif texture:draw_texture_rect(texture,r,false)
	else:draw_rect(r,Cat.tint(id).darkened(.12))

func rect_corners(r: Rect2) -> PackedVector2Array:
	return [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]

func begin_resize(raw: Vector2) -> bool:
	var f:=item()
	if f.get("kind")!="Object" or f.has("model"):return false
	var rect:=Plan.footprint(f)
	var corners:=rect_corners(rect)
	for i in 4:
		if corners[i].distance_to(raw)*zoom<=8:
			opposite=corners[(i+2)%4]
			resize_rect=rect
			resizing=true
			return true
	return false

static func bind_model(f: Dictionary,id: String):
	var spec:Dictionary=Cat.entries[id]
	f.model=id
	f.width=spec.dimensions_m[0]
	f.height=spec.dimensions_m[1]
	f.depth=spec.dimensions_m[2]
	f.rotation=0
	f.elevation=0
	f.name=spec.title

func wall_style(f: Dictionary):
	f.wall_type=wall_id
	if Cat.entries.has(wall_id):
		var spec:Dictionary=Cat.entries[wall_id]
		f.height=spec.dimensions_m[1]
		f.width=spec.dimensions_m[2]
		f.name=spec.title
	else:
		f.height=2
		f.width=.2
		f.name="Blank wall"

func draw_wall(a: Vector2,b: Vector2):
	var length:=a.distance_to(b)
	var count:=maxi(1,roundi(length))
	if count>4096:
		message.emit("Draw wall runs of up to 4096 metres at a time.")
		return
	var f:=Plan.feature("Wall",[a,b])
	wall_style(f)
	f.finishes=Runs.finishes(f)
	doc.features.append(f)

func repaint_at(raw: Vector2,along:=Vector2.ZERO) -> bool:
	for i in doc.features.size():
		var f: Dictionary=doc.features[i]
		if f.kind!="Wall":continue
		var p:=Plan.points(f)
		if along!=Vector2.ZERO and absf(along.dot((p[1]-p[0]).normalized()))<.999:continue
		var q:=Geometry2D.get_closest_point_to_segment(raw,p[0],p[1])
		var slop:=minf(.25,6.0/zoom)
		if q.distance_to(raw)>maxf(f.width/2,slop):continue
		if minf(raw.distance_to(p[0]),raw.distance_to(p[1]))<slop*.75:continue
		var ids:=Runs.finishes(f)
		var index:=clampi(floori(ids.size()*p[0].distance_to(q)/p[0].distance_to(p[1])),0,ids.size()-1)
		if wall_id!="erase":
			ids[index]=wall_id
			f.finishes=ids
			return true
		doc.features.remove_at(i)
		for interval in [[0,index],[index+1,ids.size()]]:
			if interval[1]<=interval[0]:continue
			var rest:=f.duplicate(true)
			rest.id=Plan.uid()
			rest.points=Plan.point_array([p[0].lerp(p[1],float(interval[0])/ids.size()),p[0].lerp(p[1],float(interval[1])/ids.size())])
			rest.finishes=ids.slice(interval[0],interval[1])
			doc.features.append(rest)
		return true
	return false

func nearest_edge(p:Vector2)->Vector2:
	var best:=14.0/zoom
	var result:=p
	for f in doc.features:
		if not shown(f.kind) or (dragging and f.id==active):continue
		var corners:PackedVector2Array
		if f.kind=="Object":corners=rect_corners(Plan.footprint(f))
		elif f.kind=="Wall":
			var pts:=Plan.points(f)
			var offset:Vector2=(pts[1]-pts[0]).normalized().orthogonal()*f.width/2
			corners=[pts[0]+offset,pts[1]+offset,pts[1]-offset,pts[0]-offset]
		else:continue
		for i in corners.size():
			var q:=Geometry2D.get_closest_point_to_segment(p,corners[i],corners[(i+1)%corners.size()])
			if p.distance_to(q)<best:
				best=p.distance_to(q)
				result=q
	return result
