extends "res://ceilings.gd"
## Sparse independent paint maps. Reuse the ceiling brush and floor split format.
const Terrain=preload("res://landscape.gd")
const MODES=["Brush","Line","Rectangle","Fill","Room","Region"]
const Guide=preload("res://overlay_guide.gd")
var guide:=Guide.new()
var panel:=VBoxContainer.new()
var key:="Staff"
var kind:="Everyday"
# What a new area will be, until something is painted in it.
var making:={}
var strength:=2
var negative:=false
var opacity:=1.
var coverage:ArrayMesh
var slope:=Vector2.ZERO

func layer(doc:Dictionary)->Dictionary:
	return doc.get("overlays",{}).get(key,{"floor_tiles":{}})

func select_layer(app,id:String):
	cancel()
	key=id
	refresh(app)
	app.board.queue_redraw()
	app.edit_view.queue_redraw()

func custom(app,text:String):
	var id:=text.strip_edges()
	if id.is_empty() or id.length()>48:
		app.notice("Use a layer name of 1–48 characters.")
		return
	for existing in Plan.layers(app.board.doc):
		if existing.nocasecmp_to(id)==0:
			select_layer(app,existing)
			return
	if not app.board.doc.has("overlays"):app.board.doc.overlays={}
	app.board.doc.overlays[id]={"floor_tiles":{}}
	app.board.edited.emit()
	select_layer(app,id)

func made(doc:Dictionary)->bool:return key in Plan.CORE or doc.get("overlays",{}).has(key)
func purpose(doc:Dictionary)->Array:
	if not made(doc):
		for field in ["job","pastime","animal"]:if making.has(field):return [field.capitalize(),making[field]]
	return Guide.kind_of(doc,key)

# An area for this job or pastime: the first there is, or a new one to paint.
func choose(app,sort:String,id:String,another:=false):
	kind=sort
	var there:=Guide.areas(app.board.doc,sort,id)
	making={}
	if there and not another:return select_layer(app,there[0])
	var title:String=guide.title(app,sort,id).strip_edges().left(34)+(" zone" if sort=="Job" else "")
	var taken:=Plan.layers(app.board.doc).map(func(k):return k.to_lower())
	var fresh:=title
	var n:=2
	while fresh.to_lower() in taken:
		fresh="%s %d"%[title,n]
		n+=1
	making={"pastime":id} if sort=="Pastime" else {"animal":id,"animals":3} if sort=="Animal" else {"team_id":Plan.uid(),"job":id}
	select_layer(app,fresh)

func rename(app,text:String):
	var title:=text.strip_edges()
	if not made(app.board.doc):
		if title and title.length()<=48 and title.to_lower() not in Plan.layers(app.board.doc).map(func(k):return k.to_lower()):select_layer(app,title)
		return
	app.roster.rename_team(key,title)

func remove(app):
	app.board.doc.get("overlays",{}).erase(key)
	key="Staff"
	app.board.edited.emit()
	refresh(app)
	redraw(app)

func refresh(app):
	coverage=null
	guide.stale=true
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var doc:Dictionary=app.board.doc
	if not made(doc) and making.is_empty():key="Staff"
	if made(doc):making={}
	var what:=purpose(doc)
	if made(doc) and not (kind=="My own" and key=="Staff"):kind=what[0]
	var studio:bool=guide.ready(app)
	var sorts=app.option(panel,Guide.TITLES,Guide.KINDS.find(kind))
	sorts.item_selected.connect(func(i):
		kind=Guide.KINDS[i]
		making={}
		if kind in ["Job","Pastime","Animal"] and studio:
			var rows:=guide.names(app,kind)
			var busy:=rows.filter(func(row):return not Guide.areas(doc,kind,row[1]).is_empty())
			if rows:return choose(app,kind,(busy if busy else rows)[0][1])
		var mine:=Plan.layers(doc).filter(func(k):return Guide.kind_of(doc,k)[0]=="My own")
		select_layer(app,mine[0] if kind=="My own" and mine else "Staff"))
	var team:bool=kind=="Job"
	match kind:
		"Everyday":
			var box=app.option(panel,Plan.CORE,Plan.CORE.find(key))
			box.item_selected.connect(func(i):select_layer(app,Plan.CORE[i]))
		"Job","Pastime","Animal":
			var rows:=guide.names(app,kind)
			var box=app.option(panel,rows.map(func(row):
				var n:=Guide.areas(doc,kind,row[1]).size()
				return row[0]+(" · %d area%s"%[n,"" if n==1 else "s"] if n else "")),rows.map(func(row):return row[1]).find(what[1]))
			box.fit_to_longest_item=false
			box.item_selected.connect(func(i):choose(app,kind,rows[i][1]))
			var words:String=guide.about(app,kind,what[1])
			if words:app.label(panel,words,13).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			var there:=Guide.areas(doc,kind,what[1])
			if there.size()>1 or there and not made(doc):
				var list:=there+([] if made(doc) else [key+" · new"])
				var which=app.option(panel,list,there.find(key) if made(doc) else there.size())
				which.item_selected.connect(func(i):if i<there.size():select_layer(app,there[i]))
			name_row(app)
			var row:=HBoxContainer.new()
			panel.add_child(row)
			if made(doc):app.button(row,"+ Another area",func():choose(app,kind,what[1],true)).tooltip_text="The same thing somewhere else."
			if made(doc) and kind!="Job":app.button(row,"Remove",func():remove(app))
			if kind=="Animal":
				app.label(panel,"How many live here",13)
				var many=app.option(panel,range(1,13).map(func(n):return str(n)),int(layer(doc).get("animals",making.get("animals",3)))-1)
				many.item_selected.connect(func(i):
					if made(doc):
						doc.overlays[key].animals=i+1
						app.board.edited.emit()
					else:making.animals=i+1)
			if team:app.button(row,"Return to People",app.set_tool.bind("Person"))
		_:
			var mine:=Plan.layers(doc).filter(func(k):return Guide.kind_of(doc,k)[0]=="My own")
			if mine:
				var box=app.option(panel,mine,mine.find(key))
				box.item_selected.connect(func(i):select_layer(app,mine[i]))
				if key in mine:
					name_row(app)
					app.button(panel,"Remove",func():remove(app))
			var row:=HBoxContainer.new()
			panel.add_child(row)
			var field:=LineEdit.new()
			field.placeholder_text="New custom layer"
			field.max_length=48
			field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			row.add_child(field)
			field.text_submitted.connect(func(text):custom(app,text))
			app.button(row,"+ Add",func():custom(app,field.text))
	var tip=app.label(panel,{
		"Staff":"Guests avoid these areas according to how closely they follow rules.",
		"Pleasant":"Encourages relaxation, sitting and walks.",
		"Keep Clear":"Low discourages lingering. Medium keeps queues and activities away. High also moves idle guests aside. Paths stay open.",
		"Fun":"Attracts guests seeking entertainment.",
		"Private":"Somewhere to get changed. High is a proper changing room, low is behind a bush. The more modest people are, the further they go to be out of sight. With none painted they use toilets and showers.",
		"Car park":"Where staff and visitors leave their cars. Each space is about 3 × 6 m and needs a road beside it.",
		"Bike park":"Bicycles, scooters and motorbikes. Each space is about 1 × 2 m and needs a road or path beside it.",
		"Crowd":"Red attracts and blue discourages guests as more people gather nearby."
	}.get(key,"Paint where they should be. They work where it is strongest and fill in elsewhere." if team else "Paint where it happens. People keep to the strongest parts. With no area painted, it goes on wherever the right things are." if kind=="Pastime" else "Paint where they live. They stay inside it and go where they like within it. Any strength will do." if kind=="Animal" else "Custom layer for future game logic."),13)
	tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if key=="Crowd":
		var sign_box=app.option(panel,["+ Better when busy","− Worse when busy"],int(negative))
		sign_box.item_selected.connect(func(i):negative=i==1;redraw(app))
	var parking:bool=key in Plan.PARKING
	if parking:
		var count:int=layer(app.board.doc).get("floor_tiles",{}).size()
		var each:=15. if key=="Car park" else 2.
		app.label(panel,"Nothing painted yet" if count==0 else "Room for about %d"%int(count/each),13)
		var paint_box=app.option(panel,["Erase","Paint"],mini(strength,1))
		paint_box.item_selected.connect(func(i):strength=i*2;redraw(app))
	else:app.label(panel,"Strength",13)
	var levels=null if parking else app.option(panel,["None · erase","Low · occasional","Medium · general","High · core"] if team else ["None · erase","Low","Medium","High"],strength)
	if levels:levels.item_selected.connect(func(i):strength=i;redraw(app))
	app.label(panel,"Tool",13)
	var pick=app.option(panel,["Brush","Line","Rectangle","Flood fill","Fill enclosed room","Fill region · click inside"],MODES.find(mode))
	pick.item_selected.connect(func(i):mode=MODES[i];select_layer(app,key))
	if mode in ["Brush","Line"]:
		var sizes=app.option(panel,["1 m","3 × 3 m","5 × 5 m","9 × 9 m"],[1,3,5,9].find(width))
		sizes.item_selected.connect(func(i):width=[1,3,5,9][i];redraw(app))
	if mode in ["Brush","Line","Rectangle"]:
		var toggle:=CheckButton.new()
		toggle.text="Trim at walls"
		toggle.button_pressed=trim
		toggle.toggled.connect(func(on):trim=on;redraw(app))
		panel.add_child(toggle)
	app.label(panel,"Overlay opacity",13)
	var slider:=HSlider.new()
	slider.value=opacity*100
	slider.value_changed.connect(func(v):opacity=v*.01;redraw(app))
	panel.add_child(slider)
	if kind in ["Job","Pastime"] and studio:
		panel.add_child(HSeparator.new())
		guide.report(app,panel,key,kind,what[1])

func name_row(app):
	var row:=HBoxContainer.new()
	panel.add_child(row)
	var field:=LineEdit.new()
	field.text=key
	field.max_length=48
	field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(field)
	field.text_submitted.connect(func(v):rename(app,v))
	app.button(row,"Rename",func():rename(app,field.text))

func redraw(app):
	app.board.queue_redraw()
	app.edit_view.queue_redraw()

func begin(board,p:Vector2):
	cancel()
	origin=p
	last=Vector2i(p.floor())
	drawing=true
	if mode in ["Fill","Room","Region"]:release(board,p)
	else:drag(p)

func drag(p:Vector2):
	if mode=="Line":pending=Paint.stroke(Vector2i(origin.floor()),Vector2i(p.floor()),width)
	else:super.drag(p)

# Insert polygon edges as temporary clipping lines. Keep all pieces inside
# the chosen polygon, including disconnected parts of concave outlines.
func region_fill(data:Dictionary,material:String)->bool:
	var places:=Plan.regions_at(data.features,origin)
	if places.is_empty():return false
	var poly:=Plan.points(places[0])
	var box:=Plan.footprint(places[0])
	var lo:=Vector2i(box.position.floor())
	var hi:=Vector2i(box.end.ceil())
	if (hi-lo).x*(hi-lo).y>Paint.LIMIT:return false
	var cut:=Cut.new(data,origin)
	cut.walls.clear()
	for i in poly.size():cut.walls.append([poly[i-1],poly[i]])
	for x in range(lo.x,hi.x):
		for y in range(lo.y,hi.y):
			var cell:=Vector2i(x,y)
			var pieces:=cut.pieces(cell)
			var hit:=false
			for part in pieces:
				if Geometry2D.is_point_in_polygon(part.center,poly):
					part.id="" if material=="erase" else material
					hit=true
			if hit:cut.save_cell(Plan.cell_key(cell),pieces)
	return true

func value()->int:
	return -strength if key=="Crowd" and negative else strength

func release(board,p:Vector2):
	drag(p)
	var data:=layer(board.doc).duplicate(false)
	data.features=board.doc.features
	var material:="erase" if strength==0 else str(value())
	var ok:=true
	if pending.size()>Paint.LIMIT or (mode=="Rectangle" and pending.is_empty()):ok=false
	elif mode=="Region":ok=region_fill(data,material)
	elif mode in ["Fill","Room"] or trim:
		var cut:=Cut.new(data,origin)
		# Labels never constrain ordinary painting. Only Fill region uses them.
		cut.region.clear()
		if mode=="Fill" and Plan.WorldData.active(board.doc):
			var box:=Plan.WorldData.box(board.doc.world)
			if box.has_point(origin):cut.region=board.rect_corners(box)
		ok=cut.apply(pending,mode,material,0)
	else:Paint.apply_tiles(data,pending,material)
	data.erase("features")
	cancel()
	if ok:
		coverage=null
		guide.stale=true
		data.merge(making)
		making={}
		if not board.doc.has("overlays"):board.doc.overlays={}
		board.doc.overlays[key]=data
		board.edited.emit()
		# What it is good for has changed.
		if kind!="Everyday" or key in Plan.PARKING:select_layer.call_deferred(board.roster.app,key)
	else:board.message.emit("Click in a region." if mode=="Region" else "Choose an enclosed area or a smaller stroke.")
	board.queue_redraw()

func draw_piece(board,node,project,base,poly,colour):
	var pts:=PackedVector2Array()
	for v in poly:
		var at:Vector2=base+v
		pts.append(project.call(at,Terrain.height(board.doc.get("heights",{}),at)+.025))
	if Geometry2D.triangulate_polygon(pts).size():node.draw_colored_polygon(pts,colour)

# Cache one batch in map coordinates. Orthographic pan, zoom and mouse
# motion only change the transform. A new angle also changes height offsets.
func batch(data:Dictionary,heights:Dictionary)->ArrayMesh:
	var vertices:=PackedVector2Array()
	var colours:=PackedColorArray()
	var parts:Dictionary=data.get("floor_parts",{})
	for cell in data.floor_tiles:
		var base:=Vector2(Plan.cell_at(cell))
		for part in parts.get(cell,[{"id":data.floor_tiles[cell]}]):
			if part.id=="":continue
			var ink:=Plan.layer_colour(int(part.id))
			var poly:=polygon(part)
			for i in range(2,poly.size()):
				for j in [0,i-1,i]:
					var at:=base+poly[j]
					if heights:at+=slope*Terrain.height(heights,at)
					vertices.append(at)
					colours.append(ink)
	var mesh:=ArrayMesh.new()
	if vertices.size():
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_COLOR]=colours
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func paint_preview(board,node:Control,project:Callable):
	var data:=layer(board.doc)
	var origin_px:Vector2=project.call(Vector2.ZERO,.025)
	var tr:=Transform2D((project.call(Vector2.RIGHT*100,.025)-origin_px)*.01,
		(project.call(Vector2.DOWN*100,.025)-origin_px)*.01,origin_px)
	if absf(tr.determinant())<.000001:return
	var tilt:Vector2=tr.affine_inverse()*project.call(Vector2.ZERO,1.025)
	if coverage==null or (board.doc.get("heights",{}) and tilt.distance_to(slope)>.001):
		slope=tilt
		coverage=batch(data,board.doc.get("heights",{}))
	if opacity and coverage.get_surface_count():
		node.draw_mesh(coverage,null,tr,Color(1,1,1,opacity))
	if kind in ["Job","Pastime"] and guide.files!=null:
		var what:=purpose(board.doc)
		guide.draw(board.roster.app,node,project,key,what[0],what[1])
	if mode in ["Fill","Room","Region"]:return
	var c:=Vector2i(board.floor_pointer.floor())
	var cells:=pending if drawing else Paint.stroke(c,c,width if mode!="Rectangle" else 1)
	var preview:=data.duplicate(false)
	preview.features=board.doc.features
	var cut:=Cut.new(preview,origin if drawing else board.floor_pointer) if trim else null
	var tint:=Plan.layer_colour(value()) if strength else Color.WHITE
	tint.a=.53
	for cell in cells:
		var at:=Plan.cell_at(cell)
		for part in cut.pieces(at) if cut else [{"poly":QUAD}]:
			if cut and cut.blocked(cut.start,part.center):continue
			draw_piece(board,node,project,Vector2(at),part.poly,tint)
