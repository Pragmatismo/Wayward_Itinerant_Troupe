extends Control
const Plan = preload("res://plan.gd")
const Cat=preload("res://catalog.gd")
const Paint=preload("res://paint.gd")
var edges:=preload("res://world_tools.gd").new()
var overlays:=preload("res://overlays.gd").new()
signal inspected
signal selected
signal context_cancel
signal fitting_started(wall:Dictionary,it:Dictionary)
signal person_drop(candidate:Dictionary)
var roster
var person_id:=""
signal ghost_changed
var library_panel:=false
var relocating:=false
var ghost:Dictionary={}
var turning:=false
var press_pixel:=Vector2.ZERO
var press_yaw:=0.0
var drag_basis:=Transform2D.IDENTITY

signal edited
signal message(text: String)
signal position_changed(at: Vector2)
var land:=preload("res://land_tools.gd").new()
var doc := Plan.blank()
var photos:=preload("res://photos.gd").new()
var group:=preload("res://selection.gd").new()
var active := "":
	set(id):
		active=id
		group.members.clear()
var fitting_id:=""
var fitting_preview:Dictionary={}
var tool := "Select"
var step := 1.0
var centre := Vector2.ZERO
var zoom := 32.0
var cursor := Vector2.ZERO
var draft := PackedVector2Array()
const FloorCut=preload("res://floor_cut.gd")
var use_stamp:=false
var floor_pointer:=Vector2.ZERO
var trim_walls:=false
# The same for wall finishes, and the stretch of each face the stroke has to stay inside.
var trim_paint:=false
var paint_runs:={}
var floor_origin:=Vector2.ZERO
var preview_hour:=12.0
var preview_weather:=0
var preview_flashes:=true
var ceilings:=preload("res://ceilings.gd").new()
var floor_stroke := false
var floor_start := Vector2i.ZERO
var last_cell := Vector2i.ZERO
var pending_tiles := {}
var floor_turns:=0
var floor_id := "staff_carpet_weave"
var brush := "Brush"
var brush_size := 1
var hook_occupied:=false
var curtain_style:="Opulent blue"
var curtains_open:=true
var boundary_styles:={"Hedge":"Box hedge","Chain-link":"Clean","Picket fence":"Ivory pickets","Timber screen":"Cedar slats"}
var wall_mode := "Build"
var wall_id := "Full"
var whole_wall := false
var paint_side := "Clicked face"
var support_ceiling:=INF
var pointer_wall := ""
var pointer_side := "A"
var pointer_height := -1.0
var library_variant:=""
var library_state:=""
var library_id := "staff_single_bed"
var resizing := false
var opposite := Vector2.ZERO
var resize_rect := Rect2()
var site_cache := {}
var visibility_level:=2
var detail:=2
var object_labels:=false
var edge_snap:=false
const Placement=preload("res://placement.gd")
const Walls=Plan.Walls
func shown(kind:String)->bool:
	return kind in ["Region","World","Overlays"] or (visibility_level>=1 and kind in ["Wall","Floor","Ceilings","Pool","Landscaping","Tower"]) or visibility_level==2

var filter_kind := ""
var wall_painting := false
var wall_snapshot := []
var wall_last := Vector2.ZERO

var dragging := false
var handle := -1
var grab_point:=Vector2.ZERO
var original := PackedVector2Array()
var proposal := PackedVector2Array()

func carrying()->bool:
	return relocating or person_id!="" or tool=="Object library"

func preview_object(raw:Vector2):
	if turning or not carrying() or not shown("Object"):return
	if person_id!="":
		if ghost.is_empty():
			ghost=Plan.feature("Person",[cursor])
			ghost.id=person_id
			ghost.name=doc.people[person_id].name
			ghost.rotation=roster.find_person(person_id).get("rotation",0.)
	elif relocating:
		var source:=item()
		if source.is_empty():
			cancel()
			return
		ghost=source.duplicate(true)
	else:
		if ghost.is_empty():ghost=Plan.feature("Object",[cursor])
		bind_model(ghost,library_id,library_variant,library_state)
	if ghost.kind=="Person":ghost.points=Plan.point_array([cursor])
	else:settle_object(ghost,cursor,raw)
	ghost_changed.emit()

func start_turn(raw:Vector2,pixel:Vector2,basis:=Transform2D.IDENTITY):
	preview_object(raw)
	if ghost.is_empty():return
	if ghost.kind!="Person" and not ghost.has("model"):
		drop_object()
		return
	turning=true
	press_pixel=pixel
	press_yaw=ghost.rotation
	drag_basis=basis

func turn_input(e)->bool:
	if not turning:return false
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
		if e.pressed:context_cancel.emit()
		return true
	var released:bool=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed
	if e is InputEventMouseMotion or released:
		var delta:Vector2=e.position-press_pixel
		var yaw:=press_yaw
		if delta.length()>=6:
			var direction:=drag_basis.basis_xform(delta)
			yaw=snappedf(rad_to_deg(atan2(direction.x,direction.y)),10)
		if not is_equal_approx(ghost.rotation,fposmod(yaw,360)):
			if ghost.kind=="Person":ghost.rotation=fposmod(yaw,360)
			else:Cat.set_rotation(ghost,yaw)
			ghost_changed.emit()
			message.emit("Facing %d° · Release to place · Right-click cancels"%ghost.rotation)
		if released:
			turning=false
			drop_object()
	return true

func drop_object():
	if ghost.is_empty() or not shown("Object"):return
	if person_id!="":
		person_drop.emit(ghost)
		return
	if relocating:
		item().merge(ghost,true)
		cancel()
		message.emit("Object moved.")
	else:
		doc.features.append(ghost)
		ghost={}
		ghost_changed.emit()
		message.emit("Click to place another or drag to turn · Right-click to select")
		active=""
	edited.emit()
	selected.emit()

func _init():group.board=self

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
	return p.snapped(Vector2.ONE*step)

func cancel():
	taxi_mode=""
	taxi_path.clear()
	edges.cancel()
	turning=false
	person_id=""
	relocating=false
	ghost={}
	ghost_changed.emit()
	land.cancel()
	ceilings.cancel()
	overlays.cancel()
	draft.clear()
	floor_stroke=false
	pending_tiles.clear()
	resizing=false
	if wall_painting:
		doc.features=wall_snapshot
		wall_painting=false
		wall_snapshot=[]
	dragging=false
	group.cancel()
	queue_redraw()

func choose(id: String, fitting:=""):
	fitting_id=fitting
	active=id
	if id!="":inspected.emit()
	selected.emit()
	queue_redraw()

func add_feature(kind: String, p: PackedVector2Array, pointer:Variant=null):
	var f := Plan.feature(kind,p)
	if kind=="Pool":f.rim=land.Terrain.height(doc.get("heights",{}),p[0])
	var n := 1
	for other in doc.features:
		if other.kind==kind: n+=1
	f.name="%s %d"%[kind,n]
	if kind=="Region": f.colour=Plan.choose_colour(doc.features,Plan.footprint(f).get_center())
	if (tool=="Object library" or library_panel) and Cat.entries.has(library_id):
		bind_model(f,library_id,library_variant,library_state)
	if kind=="Object":settle_object(f,p[0],pointer)
	doc.features.append(f)
	cancel()
	active=f.id
	edited.emit()
	selected.emit()

func settle_object(f:Dictionary,snapped:Vector2,pointer:Variant):
	if pointer!=null and not Input.is_key_pressed(KEY_ALT):
		# There is only one sensible place for a ladder, whatever the grid says.
		if Placement.pool_edge(doc,f,pointer) or edge_snap and Placement.bar_joint(doc,f,pointer):return
	var location:=snapped
	var elevation:=Placement.support(doc,f,snapped,support_ceiling)
	if step<=0 and pointer!=null and not pointer.is_equal_approx(snapped):
		var aimed:=Placement.support(doc,f,pointer,support_ceiling)
		if aimed>elevation+.001:
			location=pointer
			elevation=aimed
	f.points=Plan.point_array([location])
	f.elevation=elevation

func finish():
	if tool in ["Region","Floor","Pool","Tower"] and Plan.polygon_ok(draft):
		if tool=="Pool" and land.Terrain.overlaps(doc,draft):
			message.emit("Pools cannot overlap.")
			return
		add_feature(tool,draft)
	elif not draft.is_empty():
		message.emit("Use at least three corners and keep the outline from crossing itself.")

func view_fit():
	if not Plan.WorldData.active(doc) and not doc.get("overlays",{}) and doc.features.is_empty() and doc.floor_tiles.is_empty() and doc.get("heights",{}).is_empty() and doc.get("ceilings",{}).is_empty() and doc.get("natural_water",{}).is_empty():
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
		"Region","Floor","Pool","Tower": return Geometry2D.is_point_in_polygon(p,pts)
		"Wall": return p.distance_to(Geometry2D.get_closest_point_to_segment(p,pts[0],pts[1]))<maxf(f.width/2,7/zoom)
		_: return Plan.footprint(f).grow(7/zoom).has_point(p)

func pick_fitting(origin:Vector3,ray:Vector3,limit:=INF)->bool:
	var chosen_wall:=""
	var chosen_id:=""
	for wall in doc.features:
		if wall.kind!="Wall" or not shown("Wall") or group.members.has(wall.id) or not group.pickable("Fitting"):continue
		for it in wall.inserts:
			if visibility_level<2 and it.asset in Walls.GROUPS["Wall items"]:continue
			var local:=Walls.fitting_transform(wall,it).affine_inverse()
			var box:=Walls.fitting_box(wall,it)
			var hit=box.intersects_ray(local*origin,local.basis*ray)
			if hit==null:continue
			var distance:=Vector3(hit).distance_to(local*origin)
			if distance<limit:
				limit=distance
				chosen_wall=wall.id
				chosen_id=it.id
	if chosen_id.is_empty():return false
	choose(chosen_wall,chosen_id)
	return true

func _gui_input(e):
	if taxi_mode and e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if e.pressed:
			if e.button_index==MOUSE_BUTTON_RIGHT:cancel()
			else:taxi_click(world(e.position))
		return
	if group.pixel==null:group.project=func(p,_h):return screen(p)
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and group.input(e,world(e.position)):
		queue_redraw()
		return
	if turn_input(e):return
	if tool=="World" and edges.mouse(self,e):return
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			centre-=e.relative/zoom
		floor_pointer=world(e.position)
		cursor=snap_point(floor_pointer)
		position_changed.emit(floor_pointer if tool=="Landscaping" else cursor)
		if carrying():preview_object(floor_pointer)
		if overlays.drawing:overlays.drag(floor_pointer)
		if ceilings.drawing:ceilings.drag(floor_pointer)
		elif land.drawing:
			land.paint(self,floor_pointer)
		elif resizing:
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
					var delta := snap_point(original[0]+world(e.position)-grab_point)-original[0]
					for i in proposal.size(): proposal[i]+=delta
		queue_redraw()
		return
	if not e is InputEventMouseButton: return
	if e.pressed and visible: grab_focus()
	if e.button_index==MOUSE_BUTTON_LEFT and e.pressed and tool!="Select" and not shown("Object" if tool=="Object library" else tool):
		message.emit("Choose a visibility level that includes "+tool+" to edit it.")
		return
	var raw := world(e.position)
	cursor=snap_point(raw)
	if not e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT and overlays.drawing:
			overlays.release(self,raw)
			return
		if e.button_index==MOUSE_BUTTON_LEFT and ceilings.drawing:
			ceilings.release(self,raw)
			return
		if e.button_index==MOUSE_BUTTON_LEFT and land.drawing:
			land.finish(self,raw)
			return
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
			if trim_walls:FloorCut.new(doc,floor_origin).apply(pending_tiles,brush,floor_id,floor_turns)
			else:Paint.apply_tiles(doc,pending_tiles,floor_id,floor_turns)
			pending_tiles={}
			edited.emit()
			queue_redraw()
			return
		if e.button_index==MOUSE_BUTTON_LEFT and dragging:
			dragging=false
			var f := item()
			if not f.is_empty() and proposal!=original:
				if (f.kind in ["Floor","Region","Pool","Tower"] and not Plan.polygon_ok(proposal)) or (f.kind=="Wall" and proposal[0].distance_to(proposal[1])<.001):
					message.emit("That edit would collapse or cross the outline.")
				else:
					if f.kind=="Pool" and land.Terrain.overlaps(doc,proposal,f.id):
						message.emit("Pools cannot overlap.")
						return
					if f.kind=="Wall" and not Walls.sync_move(doc,f,original,proposal):
						message.emit("That move conflicts with a connected wall or fitting.")
						return
					f.points=Plan.point_array(proposal)
					if f.kind=="Object":settle_object(f,proposal[0],original[0]+raw-grab_point)
					edited.emit()
					selected.emit()
			queue_redraw()
		return
	match e.button_index:
		MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(1.2 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.2,e.position)
			if carrying():preview_object(world(e.position))
		MOUSE_BUTTON_RIGHT: context_cancel.emit()
		MOUSE_BUTTON_LEFT:
			if carrying():
				start_turn(raw,e.position)
				accept_event()
				return
			match tool:
				"Select":
					var more:bool=e.shift_pressed or e.ctrl_pressed or e.meta_pressed
					if visible and not more and pick_fitting(Vector3(raw.x,10001,raw.y),Vector3.DOWN):return
					if (e.double_click or e.shift_pressed) and edit_corner(raw,e.shift_pressed): return
					begin_move(raw,more,e.position)
				"Floor":
					floor_start=Vector2i(raw.floor())
					last_cell=floor_start
					floor_origin=raw
					if stamping():
						place_stamp(raw)
					elif trim_walls and brush in ["Fill","Rotate"]:
						if FloorCut.new(doc,raw).apply({},brush,floor_id,floor_turns):
							edited.emit()
							queue_redraw()
						elif brush=="Fill":message.emit("Fill needs an enclosed area or a connected painted surface.")
					elif brush=="Rotate":
						var key:=Plan.cell_key(floor_start)
						if doc.floor_tiles.has(key):
							var turns:=int(doc.get("floor_turns",{}).get(key,0))
							Paint.apply_tiles(doc,{key:true},doc.floor_tiles[key],(turns+1)%4)
							edited.emit()
							queue_redraw()
					elif brush=="Fill":
						var cells:=Paint.flood(doc,floor_start)
						if cells.is_empty(): message.emit("Fill needs a region, a closed wall loop or a connected painted area (up to 65,536 tiles).")
						else:
							Paint.apply_tiles(doc,cells,floor_id,floor_turns)
							edited.emit()
					else:
						floor_stroke=true
						pending_tiles=Paint.stroke(floor_start,floor_start,brush_size)
				"Overlays":overlays.begin(self,raw)
				"Ceilings":ceilings.begin(self,raw)
				"Landscaping":land.begin(self,raw)
				"Region","Pool","Tower":
					if (draft.size()>=3 and screen(draft[0]).distance_to(e.position)<9) or e.double_click:
						finish()
					elif draft.is_empty() or draft[-1]!=cursor:
						draft.append(cursor)
				"Wall":
					if wall_mode=="Build":
						var node:=wall_node(raw,cursor)
						if draft.is_empty():draft.append(node)
						elif draft[0].distance_to(node)>.02:
							draw_wall(draft[0],node)
							draft.clear()
					elif wall_mode=="Finishes":
						wall_snapshot=doc.features.duplicate(true)
						paint_runs.clear()
						wall_painting=repaint_at(raw)
						wall_last=raw
						if not wall_painting:wall_snapshot=[]
					else:place_insert(raw,true)
				"Object":
					if not begin_resize(raw): add_feature("Object",[cursor],raw)
				_: add_feature(tool,[cursor])
	queue_redraw()
	accept_event()

func edit_corner(raw: Vector2, remove: bool) -> bool:
	var f := item()
	if f.get("kind","") not in ["Region","Floor","Pool","Tower"]: return false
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
	if Plan.polygon_ok(points) and (f.kind!="Pool" or not land.Terrain.overlaps(doc,points,f.id)):
		f.points=Plan.point_array(points)
		edited.emit()
		selected.emit()
		queue_redraw()
	return true

func begin_move(raw: Vector2,more:=false,at:=Vector2.ZERO):
	if not more and begin_resize(raw): return
	handle=-1
	var passed:=""
	var f := item()
	if not f.is_empty() and not more:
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
			if not hit(candidate,raw):continue
			if group.pickable(candidate.kind):
				f=candidate
				break
			elif filter_kind=="" and passed=="":passed=group.title(candidate.kind)
	if group.pixel!=null:at=group.pixel
	if more:
		group.begin_box(at,true,f.get("id",""))
		return
	if not f.is_empty() and group.members.has(f.id):
		group.begin_drag(raw)
		return
	var held:=active
	choose(f.get("id",""))
	if f.is_empty() or (f.kind in ["Region","Floor","Pool","Tower"] and held!=f.id):
		# Bare floor, or an area not selected yet: a drag from here draws a box.
		if f.is_empty() and passed!="":message.emit(passed+" are not ticked under Select.")
		group.begin_box(at,false)
		return
	original=Plan.points(f)
	proposal=original.duplicate()
	dragging=true
	grab_point=raw

# Anything overhead is put away unless that is what is being worked on.
func lifted()->bool:return tool in ["Ceilings","Tower"]

func ordered(all:=false) -> Array:
	var result := []
	for kind in ["Tower","Floor","Region","Pool","Wall","Object","Person","Portal"]:
		for f in doc.features:
			if f.kind==kind and shown(kind) and (all or kind!="Object" or f.id==active or lifted() or not Cat.overhead(f)): result.append(f)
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
	land.outlines(self,self,func(p,_h):return screen(p))
	for f in ordered():
		if relocating and f.id==active:
			var rect:=Plan.footprint(f)
			draw_rect(Rect2(screen(rect.position),rect.size*zoom),Color("#8bd4ff44"))
		else:draw_feature(f)
	group.draw(self,func(p,_h):return screen(p),false)
	if tool=="Portal":taxi_draw(self,func(p,_h):return screen(p))
	if tool=="World":edges.overlay(self,self,func(p,_h):return screen(p))
	if tool=="Overlays":overlays.paint_preview(self,self,func(p,_h):return screen(p))
	if tool=="Ceilings":ceilings.paint_preview(self,self,func(p,_h):return screen(p))
	if tool=="Landscaping":land.overlay(self,self,func(p,_h):return screen(p))
	if tool=="Floor" and not floor_stroke and get_rect().size!=Vector2.ZERO and Rect2(Vector2.ZERO,size).has_point(get_local_mouse_position()):
		var under:=world(get_local_mouse_position()).floor()
		var width:=1 if brush in ["Fill","Rotate"] else brush_size
		var brush_rect:=Rect2(screen(under-Vector2.ONE*floori(width/2.0)),Vector2.ONE*width*zoom)
		if stamping():
			road_preview(self,screen)
			brush_rect=Rect2(screen(stamp_rect(floor_pointer).position),stamp_rect(floor_pointer).size*zoom)
		draw_rect(brush_rect,Color("#fff0bf"),false,1.5)
	if not draft.is_empty():
		var line := PackedVector2Array()
		for v in draft: line.append(screen(v))
		line.append(screen(cursor))
		draw_polyline(line,Color("#ffcf85"),2,true)
		draw_circle(line[0],5,Color("#ffcf85"))
		var length := draft[-1].distance_to(cursor)
		caption(screen(cursor)+Vector2(12,-12),"%.2f m"%length)
	if doc.features.is_empty() and doc.floor_tiles.is_empty() and doc.get("heights",{}).is_empty() and doc.get("ceilings",{}).is_empty() and doc.get("natural_water",{}).is_empty() and draft.is_empty() and tool not in ["World","Overlays"]:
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
	if f.kind=="Object":ink=Color("#559dc5") if f.has("model") else Color("#8796c4")
	var chosen: bool = f.id==active
	var edge := Color("#fff0bf") if chosen else ink
	var anchor := sp[0]
	match f.kind:
		"Region","Floor","Pool","Tower":
			if Geometry2D.triangulate_polygon(sp).size()>0:
				draw_colored_polygon(sp,Color(ink,.24 if f.kind=="Region" else .10 if f.kind=="Tower" and tool!="Tower" else .44))
			sp.append(sp[0])
			draw_polyline(sp,edge,2,true)
			anchor=(sp[0]+sp[1])/2
		"Wall":
			draw_line(sp[0],sp[1],edge,maxf(3,f.width*zoom)+2,true)
			var length:=p[0].distance_to(p[1])
			var direction:=sp[0].direction_to(sp[1])
			var normal:=Vector2(-direction.y,direction.x)
			for side in ["A","B"]:
				var offset:=normal*maxf(1,f.width*zoom/4)*(1 if side=="A" else -1)
				var face:Dictionary=f.faces[side]
				draw_line(sp[0]+offset,sp[1]+offset,Color(Walls.Catalog.COLOURS[f.finish] if f.has("boundary") else Walls.STYLES[face.base][0]),maxf(1,f.width*zoom/2))
				for key in face.blocks:
					var u:=float(key)
					if u<length:draw_line(sp[0]+direction*u*zoom+offset,sp[0]+direction*minf(u+1,length)*zoom+offset,Color(Walls.STYLES[face.blocks[key]][0]),maxf(2,f.width*zoom/2))
				var parts:Dictionary=face.get("parts",{})
				for key in parts:
					for part in parts[key]:
						var from:float=float(key)+part[0]
						if from<length:draw_line(sp[0]+direction*from*zoom+offset,sp[0]+direction*minf(float(key)+part[1],length)*zoom+offset,Color(Walls.STYLES[part[2]][0]),maxf(2,f.width*zoom/2))
			for it in f.inserts:
				if it.asset in Walls.GROUPS["Wall items"] and visibility_level<2:continue
				if chosen and it.id==fitting_id:
					var ghost:Dictionary=fitting_preview if not fitting_preview.is_empty() else it
					var tr:=Walls.fitting_transform(f,ghost)
					var box:=Walls.fitting_box(f,ghost)
					var outline:=PackedVector2Array()
					for index in [0,1,5,4,0]:
						var v:=tr*box.get_endpoint(index)
						outline.append(screen(Vector2(v.x,v.z)))
					draw_polyline(outline,Color("#ffda91"),3)
				var at:=sp[0]+direction*float(it.u)*zoom
				var half:=direction*float(Walls.dimensions(it)[1])*zoom/2
				draw_line(at-half,at+half,Color("#7ab7c9") if it.asset in Walls.GROUPS.Windows else Color("#dc965d"),4)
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
			if f.has("rotation"):draw_line(anchor,anchor+Vector2.DOWN.rotated(-deg_to_rad(f.rotation))*w,edge,2)
		"Portal":
			draw_polyline(PackedVector2Array([anchor+Vector2.UP*8,anchor+Vector2.RIGHT*8,anchor+Vector2.DOWN*8,anchor+Vector2.LEFT*8,anchor+Vector2.UP*8]),edge,2)
	if chosen and p.size()>1:
		for v in p: draw_rect(Rect2(screen(v)-Vector2.ONE*4,Vector2.ONE*8),edge)
	if f.kind=="Pool":
		if f.filled and Vector2(f.flow[0],f.flow[1]).length()>0 and Plan.polygon_ok(p):
			var site:=Plan.label_site(p)
			var centre_point:=screen(Vector2(site.x,site.y))
			land.arrow(self,centre_point,centre_point+Vector2(f.flow[0],f.flow[1])*72)
		return
	if f.kind=="Region" or f.kind=="Tower" and (tool=="Tower" or chosen):
		var words:String=f.name if f.kind=="Region" else "%s  ·  %d floors"%[f.name,f.floors]
		var coords:Array=f.points
		if not site_cache.has(f.id) or site_cache[f.id][0]!=coords:
			site_cache[f.id]=[coords.duplicate(true),Plan.label_site(Plan.points(f))]
		var site:Vector3=Plan.label_site(p) if dragging and chosen else site_cache[f.id][1]
		var font:=ThemeDB.fallback_font
		var available:=site.z*zoom
		var extent:=font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,20)
		var factor:=minf(1.0,2*available/maxf(1,extent.length()+6))
		if factor>.3:
			draw_set_transform(screen(Vector2(site.x,site.y)),0,Vector2.ONE*factor)
			caption(Vector2(-extent.x/2,(font.get_ascent(20)-font.get_descent(20))/2),words,20,Color("#ffe4ad"))
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		return
	if f.kind=="Wall" or not object_labels:return
	if zoom>=8 or chosen: caption(anchor+Vector2(7,-6),f.name,11,Color("#a1b0bb"))

func tile(key: String,id: String,low: Vector2,high: Vector2):
	if visibility_level==0:return
	var p:=Vector2(Plan.cell_at(key))
	if p.x<low.x-1 or p.y<low.y-1 or p.x>high.x or p.y>high.y:return
	var r:=Rect2(screen(p),Vector2.ONE*zoom)
	if not pending_tiles.has(key) and doc.get("floor_parts",{}).has(key):
		for part in doc.floor_parts[key]:
			if part.id=="":continue
			var poly:=Plan.points(part)
			var uv:=PackedVector2Array()
			for i in poly.size():
				uv.append((poly[i]-Vector2.ONE*.5).rotated(-part.turn*PI/2)+Vector2.ONE*.5)
				poly[i]=r.position+poly[i]*zoom
			if detail==0:
				poly.append(poly[0])
				draw_polyline(poly,Color("#506069"))
			else:
				var tex:=Cat.tile_texture(part.id)
				draw_colored_polygon(poly,Color.WHITE if tex else Cat.tint(part.id),uv,tex)
		return
	var texture:=Cat.tile_texture(id)
	if detail==0:draw_rect(r,Color("#506069"),false,1)
	elif texture:
		var turns:int=floor_turns if pending_tiles.has(key) else doc.get("floor_turns",{}).get(key,0)
		draw_set_transform(r.get_center(),turns*PI/2)
		draw_texture_rect(texture,Rect2(-r.size/2,r.size),false)
		draw_set_transform(Vector2.ZERO)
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

static func bind_model(f: Dictionary,id: String,variant:="",state:=""):
	var spec:Dictionary=Cat.entries[id]
	f.model=id
	if spec.has("variants"):
		var key:=Cat.appearance({"model":id,"variant":variant,"state":state})
		var fields:=key.split("|")
		f.variant=fields[1]
		f.rotation=0
		Cat.set_state(f,fields[2])
	else:
		f.width=spec.dimensions_m[0]
		f.height=spec.dimensions_m[1]
		f.depth=spec.dimensions_m[2]
	f.rotation=0
	f.elevation=0
	f.name=spec.title

func wall_node(raw:Vector2,fallback:Vector2)->Vector2:
	if Input.is_key_pressed(KEY_ALT) or not edge_snap:return fallback
	var radius:=minf(.35,10.0/zoom)
	var best:=fallback
	for f in doc.features:
		if f.kind!="Wall":continue
		var p:=Walls.pts(f)
		var near:=Geometry2D.get_closest_point_to_segment(raw,p[0],p[1])
		for end in p:
			if raw.distance_to(end)<radius:return end
		if raw.distance_to(near)<radius:
			radius=raw.distance_to(near)
			best=near
	return best

func draw_wall(a:Vector2,b:Vector2):
	var length:=a.distance_to(b)
	if length<.02 or length>4096:return
	var f:=Plan.feature("Wall",[a,b])
	f.height=Walls.HEIGHTS[wall_id]
	if wall_id=="Cubicle divider":
		f.cubicle=true
		f.width=.04
		f.name=wall_id
		for face in f.faces.values():face.base="Cubicle laminate"
	var family:=Walls.Boundaries.family(wall_id)
	if family!="":
		f.boundary=family
		f.name=wall_id
		f.width={"Hedge":.68,"Chain-link":.08,"Picket fence":.2,"Timber screen":.12}[family]
		f.finish=boundary_styles[family]
	var reason:=Walls.layout_conflict(doc.features+[f],[f.id])
	if reason!="":
		message.emit(reason)
		return
	doc.features.append(f)
	active=f.id
	edited.emit()
	selected.emit()

func wall_target(raw:Vector2)->Dictionary:
	var best:={}
	var distance:=INF
	for f in doc.features:
		if f.kind!="Wall" or (pointer_wall!="" and pointer_wall!=f.id):continue
		var p:=Walls.pts(f)
		var q:=Geometry2D.get_closest_point_to_segment(raw,p[0],p[1])
		var dist:=q.distance_to(raw)
		if dist>=distance or dist>maxf(f.width/2,7/zoom):continue
		var u:=p[0].distance_to(q)
		var side:="A" if (p[1]-p[0]).cross(raw-q)>=0 else "B"
		best={"wall":f,"u":u,"side":pointer_side if pointer_wall!="" else side}
		distance=dist
	return best

func repaint_at(raw:Vector2)->bool:
	var target:=wall_target(raw)
	if target.is_empty():return false
	var f:Dictionary=target.wall
	if f.has("boundary"):
		message.emit("Select this boundary to change its finish in Properties.")
		return false
	var sides:Array=["A","B"] if paint_side=="Both faces" else [target.side if paint_side=="Clicked face" else paint_side]
	for side in sides:
		var face:Dictionary=f.faces[side]
		var p:=Walls.pts(f)
		var length:=p[0].distance_to(p[1])
		var u:=minf(target.u,length-.0001)
		var run:=Vector2(0,length)
		if trim_paint:
			# Carry on past the next wall and the paint stays behind, as it does for floors.
			if not paint_runs.has(f.id+side):paint_runs[f.id+side]=Walls.stretch(f,side,u,doc.features)
			run=paint_runs[f.id+side]
			if u<run.x or u>run.y:continue
		if not whole_wall:Walls.paint(f,side,wall_id,maxf(run.x,floorf(u)),minf(run.y,floorf(u)+1))
		elif trim_paint:Walls.paint(f,side,wall_id,run.x,run.y)
		else:
			face.base=wall_id
			face.blocks.clear()
			face.erase("parts")
	active=f.id
	return true

func place_insert(raw:Vector2,interactive:=false):
	var target:=wall_target(raw)
	if target.is_empty():
		message.emit("Click an existing wall to place this fitting.")
		return
	if step>0 and not Input.is_key_pressed(KEY_ALT):
		var ends:=Walls.pts(target.wall)
		var aligned:=Geometry2D.get_closest_point_to_segment(snap_point(raw),ends[0],ends[1])
		target.u=ends[0].distance_to(aligned)
	var it:={"id":Plan.uid(),"asset":wall_id,"u":Plan.metres(target.u),"side":target.side,"open":false,"flip":false}
	if Walls.ITEMS[wall_id][0]==library_id and Cat.entries.get(library_id,{}).has("variants"):
		var look:=Cat.appearance({"model":library_id,"variant":library_variant,"state":library_state}).split("|")
		if look[1]!="Default":it.variant=look[1]
		if look[2]!="Default":it.state=look[2]
	var dim:=Walls.dimensions(it)
	var y:float=dim[3]
	if wall_mode=="Wall items" and pointer_height>=0:y=maxf(0,pointer_height-float(dim[2])/2)
	it.y=Plan.metres(y)
	if wall_id=="Coat hooks":it.occupied=hook_occupied
	if wall_id in Walls.Catalog.CURTAINS:
		it.variant=curtain_style
		it.open=curtains_open
	if interactive:
		fitting_started.emit(target.wall,it)
		return
	var reason:=Walls.valid_insert(target.wall,it,doc.features)
	if reason!="":
		message.emit(reason)
		return
	target.wall.inserts.append(it)
	fitting_id=it.id
	active=target.wall.id
	edited.emit()
	selected.emit()

func nearest_edge(p:Vector2)->Vector2:
	var best:=14.0/zoom
	var result:=p
	for f in doc.features:
		if not shown(f.kind) or ((dragging or relocating) and f.id==active):continue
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

# A pattern expands to ordinary floor cells so maps do not depend on the brush.
func stamping()->bool:
	return tool=="Floor" and use_stamp and brush=="Brush" and Cat.entries.get(floor_id,{}).has("stamp")

func stamp_rect(raw:Vector2)->Rect2:
	var rows:Array=Cat.entries[floor_id].stamp
	var extent:=Vector2(rows[0].size(),rows.size())
	if floor_turns%2:extent=Vector2(extent.y,extent.x)
	return Rect2((raw-extent*.5).round(),extent)

func stamp_cells(raw:Vector2)->Array:
	var cells:=[]
	var rows:Array=Cat.entries[floor_id].stamp
	var rect:=stamp_rect(raw)
	for j in rows.size():
		for i in rows[j].size():
			var item:Array=rows[j][i]
			if item.is_empty():continue
			var delta:=Vector2(i+.5-rows[j].size()*.5,j+.5-rows.size()*.5)
			var cell:=Vector2i((rect.get_center()+delta.rotated(floor_turns*PI/2)).floor())
			cells.append([cell,item[0],(floor_turns+int(item[1]))%4])
	return cells

func road_preview(target:Control,project:Callable):
	if not floor_id.begins_with("road_"):return
	var uv:=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
	for cell in stamp_cells(floor_pointer):
		var poly:=PackedVector2Array()
		for i in 4:
			poly.append(project.call(Vector2(cell[0])+uv[(i+cell[2])%4]))
		target.draw_colored_polygon(poly,Color(1,1,1,.82),uv,Cat.tile_texture(cell[1]))

func place_stamp(raw:Vector2):
	var rect:=stamp_rect(raw)
	for cell in stamp_cells(raw):
		Paint.apply_tiles(doc,{Plan.cell_key(cell[0]):true},cell[1],cell[2])
	edited.emit()
	message.emit("Pattern centre X %.1f, Z %.1f"%[rect.get_center().x,rect.get_center().y])
	queue_redraw()

var taxi_mode=""
var taxi_path:=PackedVector2Array()
var taxi_entry=""
var taxi_exit=""

func taxi_begin(clear:=false):
	cancel()
	tool="Portal"
	if clear:
		doc.erase("taxi")
		edited.emit()
	elif Plan.road_gates(doc).is_empty():message.emit("Add a small or double road gate under World first.")
	else:
		taxi_mode="gate"
		message.emit("Click a gold gate, add bends, then click an exit gate. Right-click cancels.")
	queue_redraw()

func taxi_click(q:Vector2):
	if taxi_mode=="stop":
		var best:=INF
		var stop:=Vector2.ZERO
		var idx:=0
		for i in range(1,taxi_path.size()):
			var at:=Geometry2D.get_closest_point_to_segment(q,taxi_path[i-1],taxi_path[i])
			if at.distance_to(q)<best:
				best=at.distance_to(q)
				stop=at
				idx=i
		if best>maxf(1.,12./zoom) or minf(stop.distance_to(taxi_path[0]),stop.distance_to(taxi_path[-1]))<3.:
			message.emit("Click the route at least 3 m from either gate.")
			return
		if stop.distance_to(taxi_path[idx-1])<.05:idx-=1
		elif stop.distance_to(taxi_path[idx])>.05:taxi_path.insert(idx,stop)
		doc.taxi={"points":Plan.point_array(taxi_path),"entry":taxi_entry,"exit":taxi_exit,"stop":idx}
		cancel()
		edited.emit()
		message.emit("Taxi stop saved.")
	else:
		var gates:=Plan.road_gates(doc)
		for key in gates:
			if gates[key].distance_to(q)>maxf(1.,12./zoom):continue
			if taxi_mode=="gate":
				taxi_entry=key
				taxi_mode="line"
			elif taxi_path.size()==1 and key==taxi_entry:return
			else:
				taxi_exit=key
				taxi_mode="stop"
				message.emit("Click the route to set the hotel stop.")
			taxi_path.append(gates[key])
			queue_redraw()
			return
		if taxi_mode=="line" and taxi_path[-1].distance_to(snap_point(q))>.1:taxi_path.append(snap_point(q))
	queue_redraw()

func taxi_draw(view:Control,project:Callable):
	var gates:=Plan.road_gates(doc)
	var line:=PackedVector2Array()
	for q in (taxi_path if taxi_mode else Plan.taxi_points(doc)):line.append(project.call(q,0.))
	if taxi_mode=="line":line.append(project.call(cursor,0.))
	if line.size()>1:
		view.draw_polyline(line,Color("#173247"),7,true)
		view.draw_polyline(line,Color("#ffd151"),3,true)
		for q in line:view.draw_circle(q,4,Color.WHITE)
	for q in gates.values():view.draw_circle(project.call(q,0.),9,Color("#ffc542"))
	var i:=int(doc.get("taxi",{}).get("stop",-1))
	if not taxi_mode and i>0 and i<line.size()-1:
		view.draw_circle(line[i],11,Color("#0f3440"))
		view.draw_circle(line[i],7,Color("#54ffc7"))
