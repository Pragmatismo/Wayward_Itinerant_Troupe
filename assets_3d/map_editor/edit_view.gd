extends Control
const Preview=preload("res://preview.gd")
const Plan=preload("res://plan.gd")
var board
var stage:=SubViewport.new()
var container:=SubViewportContainer.new()
var scene
var angled:=false
var yaw:=35.0
var pitch:=38.0
var queued:=false
var aim_distance:=INF
# How high the pointer was when a group was picked up, so it stays under the pointer.
var drag_level:=0.

func _ready():
	clip_contents=true
	mouse_filter=MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_CLICK
	container.mouse_filter=MOUSE_FILTER_IGNORE
	container.stretch=true
	add_child(container)
	container.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	container.add_child(stage)
	stage.own_world_3d=true
	stage.handle_input_locally=false
	container.show_behind_parent=true
	resized.connect(update_camera)

# The picture is only drawn again when something in it changed. Rain keeps it going.
var awake:=0
func wake():
	awake=4
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func _process(_delta):
	if awake<=0 or board.preview_weather>0:return
	awake-=1
	if awake==0:stage.render_target_update_mode=SubViewport.UPDATE_DISABLED

func invalidate():
	if visible and not queued:
		queued=true
		rebuild.call_deferred()

# Everything drawn for one feature, with a key that says what it was drawn from.
var parts:={}
var base:=0

# Only what changed is drawn again. The ground, sky and scenery go together,
# and each wall, object, person or region stands alone.
func rebuild():
	queued=false
	if not visible:return
	var doc=board.doc.duplicate(false)
	doc.features=board.doc.features.filter(func(f):return board.shown(f.kind))
	if board.visibility_level==0:
		doc.floor_tiles={}
		doc.erase("natural_water")
		doc.erase("ceilings")
	var ground:=ground_key(doc)
	if not scene or base!=ground:
		base=ground
		new_ground(doc)
	var keys:=feature_keys(doc)
	for id in parts.keys():
		if parts[id].key!=keys.get(id):
			for node in parts[id].nodes:node.free()
			parts.erase(id)
	scene.ghost_id=board.active if board.relocating else ""
	for f in doc.features:
		if f.kind in ["Region","Floor","Wall","Object","Person","Portal"] and not parts.has(f.id):
			var before:int=scene.get_child_count()
			var edges:int=scene.boundaries.get_child_count()
			scene.add_feature(f,doc.features)
			var nodes:=[]
			for i in range(before,scene.get_child_count()):nodes.append(scene.get_child(i))
			for i in range(edges,scene.boundaries.get_child_count()):nodes.append(scene.boundaries.get_child(i))
			parts[f.id]={"key":keys[f.id],"nodes":nodes}
	scene.doors.clear()
	scene.openings.clear()
	sync_scene()

# Roofs and upper floors are put away, except on the Ceilings and Tower tabs or while one is selected.
func lift():
	board.Placement.lifted=board.lifted()
	for id in parts:
		for n in parts[id].nodes:
			if not n.has_meta("overhead"):continue
			var show_:bool=board.lifted() or board.active==id
			if n.visible!=show_:
				n.visible=show_
				wake()

# Weather, time of day and the depth overlay change without drawing anything again.
func sync_scene():
	if not scene:return
	scene.daylight.set_weather(board.preview_weather,board.preview_flashes)
	scene.daylight.set_time(board.preview_hour,board.doc.get("lighting","Daylight"))
	if scene.terrain.water_material:
		scene.terrain.water_material.set_shader_parameter("show_depth",board.land.show_depth and board.tool=="Landscaping")
	scene.visible=board.detail!=0
	update_camera()

func ground_key(doc:Dictionary)->int:
	var from:=[board.detail,board.visibility_level,doc.id,hash(doc.get("world",{}))]
	for field in ["floor_tiles","floor_turns","floor_parts","heights","natural_water","ceilings","ceiling_parts"]:from.append(hash(doc.get(field,{})))
	for f in doc.features:
		if f.kind=="Pool" or board.Cat.entries.get(f.get("model",""),{}).has("shelter"):from.append(hash(f))
	if not Plan.WorldData.active(doc):
		# The plain ground reaches a little past whatever is on it, in steps.
		var box:=Plan.bounds(doc,board.centre).grow(maxf(40,maxf(2,size.y/board.zoom)))
		for v in [box.position,box.end]:from.append(Vector2i((v/40.).round()))
	return hash(from)

func new_ground(doc:Dictionary):
	var old=scene
	scene=Preview.new()
	scene.editing=true
	scene.roster=board.roster
	scene.photos=board.photos
	scene.process_mode=Node.PROCESS_MODE_DISABLED
	stage.add_child(scene)
	scene.show_wall_items=board.visibility_level==2
	scene.detail=board.detail
	scene.footprints_only=board.detail<2
	scene.build(doc,board.centre,maxf(2,size.y/board.zoom))
	if not old:return
	# Carry everything standing on it across. The keys decide what still fits.
	for id in parts:
		for node in parts[id].nodes:
			var from:Node=node.get_parent()
			var to:Node=scene.boundaries if from==old.boundaries else scene
			from.remove_child(node)
			to.add_child(node)
	stage.remove_child(old)
	old.free()

func feature_keys(doc:Dictionary)->Dictionary:
	var keys:={}
	var look:=[board.detail,board.visibility_level]
	var ghost:String=board.active if board.relocating else ""
	var walls:=[]
	for f in doc.features:
		var own:=hash(f)
		if f.kind=="Wall":
			var p:=Plan.points(f)
			walls.append([f.id,own,Rect2(p[0],Vector2.ZERO).expand(p[1]).grow(.05)])
			continue
		var from:=[own,look,f.id==ghost]
		if f.kind in ["Person","Portal"]:from.append(scene.terrain.height(scene.terrain.heights,Plan.points(f)[0]))
		if f.kind=="Person":from.append(hash(board.doc.get("people",{}).get(f.id,{})))
		keys[f.id]=hash(from)
	# A wall is cut to fit whatever it meets, so its neighbours count too.
	for w in walls:
		var from:=[look]
		for other in walls:
			if w[2].intersects(other[2],true):from.append(other[1])
		keys[w[0]]=hash([w[1],from])
	return keys

# A different map. Nothing from the last one is worth keeping.
func forget():
	if scene:
		stage.remove_child(scene)
		scene.free()
		scene=null
	parts.clear()
	base=0

func update_camera():
	if not scene:return
	scene.centre=Vector3(board.centre.x,0,board.centre.y)
	scene.span=maxf(1,size.y/board.zoom)
	scene.spin=yaw if angled else 0.0
	scene.tilt=pitch if angled else 90.0
	scene.refresh()
	wake()
	queue_redraw()

func project(p:Vector2,h:=0.0)->Vector2:
	return scene.camera.unproject_position(Vector3(p.x,h,p.y))

func aim(pixel:Vector2, surfaces:bool)->Vector2:
	var start:Vector3=scene.camera.project_ray_origin(pixel)
	var dir:Vector3=scene.camera.project_ray_normal(pixel)
	var ground:=start-dir*(start.y/dir.y)
	if surfaces and not scene.terrain.cells.is_empty():
		var query:=PhysicsRayQueryParameters3D.create(start,start+dir*20000)
		query.collision_mask=2
		var hit:Dictionary=scene.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():ground=hit.position
		if board.tool=="Landscaping" and board.land.water_mode() and board.land.mode!="Drain":
			var level:float=board.land.stroke_level if board.land.drawing else board.land.surface(board.doc,Vector2(ground.x,ground.z))
			ground=start+dir*((level-start.y)/dir.y)
		if board.tool in ["Landscaping","Pool","Select"]:
			for pool in scene.terrain.pools:
				var at:Vector3=start+dir*((pool.feature.rim-start.y)/dir.y)
				if at.y>ground.y and Geometry2D.is_point_in_polygon(Vector2(at.x,at.z),pool.polygon):
					ground=at
	var distance:=start.distance_to(ground)
	if board.group.mode=="Drag":ground=start+dir*((drag_level-start.y)/dir.y)
	var target:=Vector2(ground.x,ground.z)
	if board.group.mode!="":return target
	# Anything not ticked lets the click through to what is behind it.
	var picking:bool=board.tool=="Select" and not board.dragging and not board.relocating
	if not surfaces or board.person_id!="" or board.tool=="Overlays":return target
	if board.tool=="Ceilings":
		var hit:Vector3=start+dir*((board.ceilings.height-start.y)/dir.y)
		return Vector2(hit.x,hit.z)
	board.support_ceiling=INF
	board.pointer_wall=""
	board.pointer_height=-1.0
	for f in board.doc.features:
		if not board.shown(f.kind) or (picking and not board.group.pickable(f.kind)):continue
		var pts:=Plan.points(f)
		if f.kind=="Wall" and board.visibility_level==2 and (board.tool in ["Object","Object library"] or board.dragging or board.relocating):
			var shelf=board.Placement.shelf_hit(f,start,dir)
			if shelf!=null and start.distance_to(shelf)<distance:
				distance=start.distance_to(shelf)
				target=Vector2(shelf.x,shelf.z)
				board.support_ceiling=shelf.y+.001
		elif f.kind=="Wall" and board.tool in ["Select","Wall"]:
			var delta:=pts[1]-pts[0]
			var basis:=Basis(Vector3.UP,-delta.angle())
			var mid:=(pts[0]+pts[1])/2
			var origin:=Vector3(mid.x,0,mid.y)
			var box:=AABB(Vector3(-delta.length()/2,0,-f.width/2),Vector3(delta.length(),f.height,f.width))
			var hit=box.intersects_segment(basis.inverse()*(start-origin),basis.inverse()*(ground-origin))
			if hit!=null:
				var pos:Vector3=origin+basis*hit
				if start.distance_to(pos)<distance:
					distance=start.distance_to(pos)
					board.pointer_wall=f.id
					board.pointer_side="A" if hit.z>=0 else "B"
					if angled:board.pointer_height=pos.y
					target=Geometry2D.get_closest_point_to_segment(Vector2(pos.x,pos.z),pts[0],pts[1])
		elif f.kind=="Person" and board.tool=="Select" and not board.dragging and not board.relocating:
			var h=scene.terrain.height(scene.terrain.heights,pts[0])
			var box=AABB(Vector3(pts[0].x-f.width*.5,h,pts[0].y-f.depth*.5),Vector3(f.width,f.height,f.depth))
			var hit=box.intersects_segment(start,ground)
			if hit!=null and start.distance_to(hit)<distance:
				distance=start.distance_to(hit)
				target=pts[0]
		elif f.kind=="Object" and board.tool in ["Select","Object","Object library"]:
			if (board.dragging or board.relocating) and board.active==f.id:continue
			var hit=board.Placement.surface_hit(f,start,dir,board.carrying() or board.dragging or board.tool=="Object")
			if hit!=null and start.distance_to(hit)<distance:
				distance=start.distance_to(hit)
				board.support_ceiling=INF
				target=Vector2(hit.x,hit.z)
	aim_distance=distance
	drag_level=start.y+dir.y*distance
	return target

var right_down:=false
var orbit_distance:=0.0

func follow(pixel:Vector2):
	if board.carrying():preview_at(pixel)
	elif board.group.carrying():board.group.hover(aim(pixel,true))

func preview_at(pixel:Vector2):
	var raw:=aim(pixel,true)
	board.cursor=board.snap_point(raw)
	board.preview_object(raw)
	board.support_ceiling=INF
	board.pointer_wall=""
	board.pointer_height=-1

func _gui_input(e):
	if not scene or not (e is InputEventMouseMotion or e is InputEventMouseButton):return
	if board.turn_input(e):
		accept_event()
		return
	if e is InputEventMouseButton and e.pressed:grab_focus()
	if angled and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
		if e.pressed:
			right_down=true
			orbit_distance=0
		elif right_down:
			right_down=false
			if orbit_distance<4:board.context_cancel.emit()
		accept_event()
		return
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_RIGHT and angled:
			orbit_distance+=e.relative.length()
			yaw-=e.relative.x*.3
			pitch=clampf(pitch+e.relative.y*.25,12,88)
			update_camera()
			follow(e.position)
			return
		if e.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			board.centre+=aim(e.position-e.relative,false)-aim(e.position,false)
			update_camera()
			follow(e.position)
			return
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if e.pressed:
			var anchor:=aim(e.position,false)
			board.zoom=clampf(board.zoom*(1.2 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.2),.02,240)
			update_camera()
			board.centre+=anchor-aim(e.position,false)
			update_camera()
			follow(e.position)
		accept_event()
		return
	var projected=e.duplicate()
	var target:=aim(e.position,board.tool!="World")
	board.group.pixel=e.position
	board.group.project=project
	if board.tool=="Select" and not board.carrying() and board.group.mode=="" and not (e.shift_pressed or e.ctrl_pressed or e.meta_pressed) and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var start:Vector3=scene.camera.project_ray_origin(e.position)
		var ray:Vector3=scene.camera.project_ray_normal(e.position)
		if board.pick_fitting(start,ray,aim_distance+.02 if angled else INF):
			board.group.pixel=null
			accept_event()
			return
	projected.position=board.screen(target)
	if board.carrying() and board.shown("Object") and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		# Project a screen drag onto a horizontal plane, ignoring raised props.
		var origin:=aim(e.position,false)
		var basis:=Transform2D(aim(e.position+Vector2.RIGHT*100,false)-origin,aim(e.position+Vector2.DOWN*100,false)-origin,Vector2.ZERO)
		board.cursor=board.snap_point(target)
		board.start_turn(target,e.position,basis)
	else:board._gui_input(projected)
	board.group.pixel=null
	board.support_ceiling=INF
	board.pointer_wall=""
	board.pointer_height=-1.0
	queue_redraw()
	accept_event()

func _draw():
	if not scene:return
	lift()
	var font:=ThemeDB.fallback_font
	if board.detail==0:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#142027"))
		for key in board.doc.floor_tiles if board.visibility_level>0 else {}:
			ring(board.rect_corners(Rect2(Vector2(Plan.cell_at(key)),Vector2.ONE)),0,Color("#617077"))
		board.land.outlines(board,self,project)
	if not angled and (board.detail==1 or board.tool=="Landscaping"):
		var interval:=1.0
		while interval*board.zoom<14:interval*=5
		var a:=aim(Vector2.ZERO,false)
		var b:=aim(size,false)
		for i in range(floori(a.x/interval),ceili(b.x/interval)+1):
			draw_line(project(Vector2(i*interval,a.y)),project(Vector2(i*interval,b.y)),Color("#667f872b"))
		for i in range(floori(a.y/interval),ceili(b.y/interval)+1):
			draw_line(project(Vector2(a.x,i*interval)),project(Vector2(b.x,i*interval)),Color("#667f872b"))
	for f in board.ordered():
		var pts:=Plan.points(f)
		var chosen:bool=board.active==f.id
		if chosen and board.dragging:pts=board.proposal
		if f.kind=="Pool":
			if chosen or board.detail==0:ring(pts,f.rim,Color("6adcee"))
			if chosen:
				for p in pts:draw_circle(project(p,f.rim),4,Color("fff3c4"))
			if f.filled and Vector2(f.flow[0],f.flow[1]).length()>0 and (chosen or board.tool in ["Landscaping","Pool"]):
				var site:=Plan.label_site(pts)
				var a:=Vector2(site.x,site.y)
				board.land.arrow(self,project(a,f.rim),project(a+Vector2(f.flow[0],f.flow[1])*2,f.rim))
			continue
		if f.kind=="Tower":
			if chosen or board.tool=="Tower" or board.detail==0:
				var base:float=maxf(scene.daylight.under(Vector2(Plan.label_site(pts).x,Plan.label_site(pts).y)),Plan.Walls.HEIGHTS.Full)
				var colour:=Color("ffda91") if chosen else Color(Plan.COLORS.Tower)
				for n in int(f.floors)+1:ring(pts,base+n*3.,colour if n in [0,int(f.floors)] else Color(colour,.28))
				for p in pts:draw_line(project(p,base),project(p,base+f.floors*3.),colour)
			continue
		if f.kind=="Object":
			var r:=Plan.footprint(f)
			r.position=pts[0]-r.size/2
			if board.resizing and chosen:r=board.resize_rect
			var colour:=Color("#51b9f1") if f.has("model") else Color("#8999d8")
			if chosen and board.relocating:colour.a=.35
			var corners:PackedVector2Array=board.rect_corners(r)
			var height:float=f.get("elevation",0)
			if board.detail<2 or chosen:ring(corners,height,colour)
			if board.detail<2:
				ring(corners,height+f.height,colour)
				for p in corners:draw_line(project(p,height),project(p,height+f.height),colour)
			if chosen and not f.has("model"):
				for p in corners:draw_rect(Rect2(project(p)-Vector2.ONE*3,Vector2.ONE*6),colour)
		elif board.detail==0:
			if f.kind=="Region":ring(pts,0,Color(f.get("colour","63bdaf")))
			elif f.kind=="Wall":
				for h in [0,f.height]:draw_line(project(pts[0],h),project(pts[1],h),Color("#dac39c"),2)
				for p in pts:draw_line(project(p),project(p,f.height),Color("#dac39c"))
			else:draw_circle(project(pts[0]),5,Color(Plan.COLORS[f.kind]))
		if f.kind=="Person" and chosen:
			var h=scene.terrain.height(scene.terrain.heights,pts[0])
			draw_circle(project(pts[0],h),15,Color("ffda91"),false,3)
			draw_line(project(pts[0],h),project(pts[0]+Vector2.DOWN.rotated(-deg_to_rad(f.get("rotation",0)))*.7,h),Color("ffda91"),3)
		if chosen and not (f.kind=="Object" and board.detail==2):
			var outline:=pts.duplicate()
			if f.kind=="Object":
				var r:=Plan.footprint(f)
				r.position=pts[0]-r.size/2
				outline=board.rect_corners(r)
			if outline.size()>1:
				var path:=PackedVector2Array()
				for p in outline:path.append(project(p))
				if f.kind!="Wall":path.append(path[0])
				draw_polyline(path,Color("#ffda91"),2,true)
		if f.kind=="Wall":
			if chosen and not board.fitting_id.is_empty():
				for it in f.inserts:
					if it.id!=board.fitting_id:continue
					if board.visibility_level<2 and it.asset in Plan.Walls.GROUPS["Wall items"]:continue
					var candidate:Dictionary=it if board.fitting_preview.is_empty() else board.fitting_preview
					draw_fitting_box(f,candidate)
			if board.detail==0:
				var axis:=pts[0].direction_to(pts[1])
				for it in f.inserts:
					if it.asset in Plan.Walls.GROUPS["Wall items"] and board.visibility_level<2:continue
					var spec:Array=Plan.Walls.dimensions(it)
					var centre:Vector2=pts[0]+axis*it.u
					var ends:Vector2=axis*float(spec[1])*.5
					var lines:=PackedVector2Array()
					for corner in [[-1,0],[1,0],[1,1],[-1,1],[-1,0]]:
						lines.append(project(centre+ends*corner[0],it.y+spec[2]*corner[1]))
					draw_polyline(lines,Color("#88b9bc"),2)
			continue
		var region:bool=f.kind=="Region"
		if not region and not board.object_labels:continue
		var pos:=pts[0]
		if region:
			var site:=Plan.label_site(pts)
			pos=Vector2(site.x,site.y)
		var pixels:=20 if region else 11
		if region:
			var clearance:float=Plan.inner_distance(pts,pos)*board.zoom*(sin(deg_to_rad(pitch)) if angled else 1.0)
			var extent:=font.get_string_size(f.name,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels)
			pixels=mini(pixels,floori(pixels*2*clearance/maxf(1,extent.length()+6)))
			if pixels<6:continue
		var at:=project(pos,0 if region else f.get("elevation",0)+f.get("height",0))
		at+=Vector2(-font.get_string_size(f.name,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x/2,4)
		draw_string_outline(font,at,f.name,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,3,Color("#20323a"))
		draw_string(font,at,f.name,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels,Color("#ffe4ad") if region else Color("#aab9c1"))
	board.group.draw(self,project,angled)
	if board.tool=="Portal":board.taxi_draw(self,project)
	if board.tool=="World":board.edges.overlay(board,self,project)
	if board.tool=="Overlays":board.overlays.paint_preview(board,self,project)
	if board.tool=="Ceilings":board.ceilings.paint_preview(board,self,project)
	if board.tool=="Landscaping":board.land.overlay(board,self,project)
	if not board.draft.is_empty():
		var line:=PackedVector2Array()
		for p in board.draft:line.append(project(p))
		line.append(project(board.cursor))
		draw_polyline(line,Color("#ffd289"),2,true)
	if board.stamping():
		board.road_preview(self,project)
		var rect:Rect2=board.stamp_rect(board.floor_pointer)
		var axis:=Vector2.RIGHT if board.floor_turns%2==0 else Vector2.DOWN
		var extent:=axis*rect.size*.5
		ring(board.rect_corners(rect),.02,Color("#fff0bf"))
		if not board.floor_id.begins_with("road_"):draw_line(project(rect.get_center()-extent),project(rect.get_center()+extent),Color("#fff0bf"),2)
	var cut=board.FloorCut.new(board.doc,board.floor_origin) if board.trim_walls and board.floor_stroke else null
	for key in board.pending_tiles:
		var p:=Vector2(Plan.cell_at(key))
		if cut:
			for part in cut.pieces(Vector2i(p)):
				if cut.blocked(board.floor_origin,part.center):continue
				var face:=PackedVector2Array()
				for v in part.poly:face.append(project(p+v))
				draw_colored_polygon(face,Color("#f6c97888"))
			continue
		draw_colored_polygon(PackedVector2Array([project(p),project(p+Vector2.RIGHT),project(p+Vector2.ONE),project(p+Vector2.DOWN)]),Color("#f6c97888"))


func ring(points:PackedVector2Array,height:float,colour:Color):
	var outline:=PackedVector2Array()
	for p in points:outline.append(project(p,height))
	outline.append(outline[0])
	draw_polyline(outline,colour,1.2,true)

func draw_fitting_box(wall:Dictionary,it:Dictionary):
	var tr:=Plan.Walls.fitting_transform(wall,it)
	var box:=Plan.Walls.fitting_box(wall,it)
	var colour:=Color("#ffda91")
	if not board.fitting_preview.is_empty():
		if Plan.Walls.valid_insert(wall,it,board.doc.features)!="":colour=Color("#ff716c")
	var pixels:=PackedVector2Array()
	for i in 8:pixels.append(scene.camera.unproject_position(tr*box.get_endpoint(i)))
	for i in 8:
		for bit in [1,2,4]:
			if (i & bit)==0:draw_line(pixels[i],pixels[i|bit],colour,2,true)
