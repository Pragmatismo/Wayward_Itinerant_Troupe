extends RefCounted
const Plan=preload("res://plan.gd")
const W=Plan.WorldData
const Jetty=preload("res://jetty.gd")
const Guide=preload("res://overlay_guide.gd")
var panel:=VBoxContainer.new()
var side:=1
var handles:=[]
var grab:=Vector2.ZERO
var proposed:={}
var placing:=false
var new_kind:="Foot"
var selected_gate:=""

func cancel():
	handles.clear()
	proposed={}
	placing=false

func content(doc:Dictionary)->Rect2:
	if not doc.get("overlays",{}) and doc.features.is_empty() and doc.floor_tiles.is_empty() and not doc.get("heights",{}) and not doc.get("natural_water",{}) and not doc.get("ceilings",{}):return Rect2()
	var r:=Plan.content_bounds(doc)
	return Rect2(r.position.floor(),(r.end.ceil()-r.position.floor()).max(Vector2.ONE))

func enable(board,on:bool):
	var w:Dictionary=board.doc.get("world",{}).duplicate(true)
	if w.is_empty():
		var r:=content(board.doc).grow(6)
		if r.size==Vector2(12,12):r=Rect2(board.centre.round()-Vector2(20,15),Vector2(40,30))
		w={"enabled":true,"bounds":[r.position.x,r.position.y,r.end.x,r.end.y],"ground":"Soil","edges":[],"gates":[]}
		for i in 4:w.edges.append(W.DEFAULT.duplicate())
	w.enabled=on
	if on and not W.valid(w):
		board.message.emit("World bounds must fit the 150,000 m² navigation limit.")
	else:
		board.doc.world=w
		board.edited.emit()
		if on:board.view_fit()
	board.selected.emit()

# Keep gates fixed along the edge as its origin moves.
func resize(w:Dictionary,a:Array)->Dictionary:
	var next:=w.duplicate(true)
	for gate in next.gates:
		var axis:=1-int(gate.edge)%2
		gate.offset+=w.bounds[axis]-a[axis]
	next.bounds=a
	for i in 4:
		var e:Dictionary=next.edges[i]
		if e.has("jetty_at"):e.jetty_at=clampf(e.jetty_at+w.bounds[1-i%2]-a[1-i%2],0.,W.length(W.box(next),i))
	return next

func commit(board,next:Dictionary):
	var r:=content(board.doc)
	if not W.valid(next):
		board.message.emit("Keep gates inside the edge. Minimum 4 m per side, maximum 150,000 m².")
	elif r!=Rect2() and not W.box(next).encloses(r):
		board.message.emit("That edge would exclude map content. Move it first or choose a larger box.")
	else:
		board.doc.world=next
		board.edited.emit()
	board.selected.emit()
	board.queue_redraw()

func accommodate(board):
	if not W.active(board.doc):return
	var w:Dictionary=board.doc.world
	var r:=content(board.doc)
	if r==Rect2() or W.box(w).encloses(r):return
	var outer:=W.box(w).merge(r)
	var next:=resize(w,[outer.position.x,outer.position.y,outer.end.x,outer.end.y])
	if W.valid(next):
		board.doc.world=next
		board.message.emit("World expanded to include the new content.")
	else:
		w.enabled=false
		board.message.emit("Content exceeds the navigation limit. World edges turned off, all work kept.")

func mouse(board,event)->bool:
	if not W.active(board.doc):return false
	var w:Dictionary=board.doc.world
	if event is InputEventMouseButton:
		if event.button_index!=MOUSE_BUTTON_LEFT:return false
		if event.pressed:
			var raw:Vector2=board.world(event.position)
			var r:=W.box(w)
			var gap:float=11./board.zoom
			if not r.grow(gap).has_point(raw):return true
			for i in 4:
				if absf(raw[i%2]-w.bounds[i])<=gap and (i+2)%4 not in handles:handles.append(i)
			if handles.is_empty():
				board.message.emit("Click the coloured perimeter line or a corner handle.")
				return true
			side=handles[0]
			selected_gate=""
			if placing:
				cancel()
				add_gate(board,floori((raw-r.position)[1-side%2]))
				return true
			grab=raw
			proposed=w.duplicate(true)
			board.queue_redraw()
			return true
	elif not event is InputEventMouseMotion or handles.is_empty():return false
	if handles.is_empty():return true
	var delta:Vector2=(board.world(event.position)-grab).round()
	var a:Array=w.bounds.duplicate()
	for i in handles:
		var point:float=a[i]+delta[i%2]
		a[i]=minf(point,a[i+2]-4) if i<2 else maxf(point,a[i-2]+4)
	proposed=resize(w,a)
	if event is InputEventMouseButton:
		var next:=proposed
		cancel()
		commit(board,next)
	board.queue_redraw()
	return true

func overlay(board,node:Control,project:Callable):
	if not W.active(board.doc):return
	var w:Dictionary=proposed if proposed else board.doc.world
	var r:=W.box(w)
	var font:=ThemeDB.fallback_font
	for i in 4:
		var length:=W.length(r,i)
		var a:Vector2=project.call(W.point(r,i,0),0.)
		var b:Vector2=project.call(W.point(r,i,length),0.)
		var ink:=Color("ffcc79") if i==side or i in handles else Color("6be0d4")
		node.draw_line(a,b,Color("102833"),5,true)
		node.draw_line(a,b,ink,2,true)
		for p in [a,b,(a+b)*.5]:
			node.draw_circle(p,6,Color("11252a"))
			node.draw_circle(p,4,ink)
		var text:="%s  %d m"%[W.SIDES[i],length]
		tag(node,font,(a+b)*.5+Vector2(9,-6),text,ink)
	for i in 4:
		var e:Dictionary=w.edges[i]
		if not Jetty.on(e):continue
		var foot:=W.point(r,i,Jetty.place(e,W.length(r,i)))
		var out:Vector2=Jetty.OUT[i]
		var long:=Jetty.reach(e)
		var a:Vector2=project.call(foot-out*Jetty.LAND,0.)
		var end:Vector2=project.call(foot+out*long,0.)
		var wide:float=maxf(3.,a.distance_to(end)/(long+Jetty.LAND)*Jetty.HALF*2.)
		node.draw_line(a,end,Color("8a6840"),wide,true)
		var across:=Vector2(-out.y,out.x)*Jetty.HEAD.x
		var head:Vector2=foot+out*(long-Jetty.HEAD.y*.5)
		node.draw_line(project.call(head-across,0.),project.call(head+across,0.),Color("8a6840"),wide*Jetty.HEAD.y/Jetty.HALF*.5,true)
		tag(node,font,end+Vector2(10,16),"Jetty",Color("fff6cb"))
	for gate in w.gates:
		var p:Vector2=project.call(W.point(r,int(gate.edge),gate.offset),0.)
		var a:Vector2=project.call(W.point(r,int(gate.edge),gate.offset-W.half(gate)),0.)
		var b:Vector2=project.call(W.point(r,int(gate.edge),gate.offset+W.half(gate)),0.)
		node.draw_line(a,b,Color("ff9068"),6)
		node.draw_circle(p,7,Color("ff9068"))
		tag(node,font,p+Vector2(10,16),gate.name,Color("fff6cb"))

func tag(node,font,p,text,ink):
	node.draw_string_outline(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,13,4,Color("12232a"))
	node.draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,13,ink)

func add_gate(board,u:int):
	var w:Dictionary=board.doc.world.duplicate(true)
	var gate:={"kind":new_kind,"edge":side,"offset":u+.5,"target_map":"","target_point":""}
	if not W.fits(w,gate):
		board.message.emit("Leave enough room for the full opening between corners and other entrances.")
		return
	var number:=1
	while taken(board.doc,"Gate "+str(number)):number+=1
	selected_gate="Gate "+str(number)
	gate.name=selected_gate
	w.gates.append(gate)
	commit(board,w)

func taken(doc:Dictionary,title:String)->bool:
	for f in doc.features:
		if f.kind=="Portal" and f.name==title:return true
	for gate in doc.world.gates:
		if gate.name==title:return true
	return false

func choose(app,key:String,items:Array,current:String,apply:Callable):
	app.label(panel,key,12)
	var menu=app.option(panel,items,maxi(0,items.find(current)))
	menu.fit_to_longest_item=false
	menu.clip_text=true
	menu.item_selected.connect(func(i):apply.call(items[i]))

func field(parent:Control,value:String,hint:String)->LineEdit:
	var box:=LineEdit.new()
	parent.add_child(box)
	box.placeholder_text=hint
	box.tooltip_text=hint
	box.text=value
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	return box

func refresh(app):
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var b=app.board
	var toggle:=CheckButton.new()
	toggle.text="Outdoor boundaries"
	panel.add_child(toggle)
	toggle.button_pressed=W.active(b.doc)
	toggle.toggled.connect(func(on):enable(b,on))
	if not W.active(b.doc):
		app.label(panel,"Off for enclosed maps.\nEnable to fit around your work.",13)
		return
	var w:Dictionary=b.doc.world
	var r:=W.box(w)
	app.label(panel,"%d × %d m    ·    %d m²"%[r.size.x,r.size.y,r.get_area()],16)
	var grid:=GridContainer.new()
	grid.columns=2
	panel.add_child(grid)
	var inputs:=[]
	for i in 4:
		var col:=VBoxContainer.new()
		col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		grid.add_child(col)
		app.label(col,W.SIDES[i]+(" · X" if i%2==0 else " · Z"),12)
		inputs.append(field(col,str(int(w.bounds[i])),W.SIDES[i]))
	var apply:=func():
		var values:=[]
		for box in inputs:
			if not box.text.is_valid_int():
				app.notice("Enter whole metres for all four coordinates.")
				return
			values.append(int(box.text))
		commit(b,resize(w,values))
	app.button(panel,"Apply coordinates",apply)
	for input in inputs:input.text_submitted.connect(func(_text):apply.call())
	choose(app,"Unpainted ground",W.GROUND.keys(),w.ground,func(value):w.ground=value;b.edited.emit())
	panel.add_child(HSeparator.new())
	var row:=HBoxContainer.new()
	panel.add_child(row)
	for i in [1,2,3,0]:
		var tab=app.button(row,W.SIDES[i].left(1),select_side.bind(b,i))
		tab.tooltip_text=W.SIDES[i]
		tab.toggle_mode=true
		tab.button_pressed=i==side
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var e:Dictionary=w.edges[side]
	var names:=W.presets.keys()
	names.sort()
	var current:="Custom"
	for title in names:
		if W.presets[title]==W.plain(e):current=title
	choose(app,W.SIDES[side]+" edge preset",["Custom"]+names,current,func(value):
		if value!="Custom":
			var look:Dictionary=W.presets[value].duplicate(true)
			for key in ["jetty","jetty_at"]:
				if e.has(key):look[key]=e[key]
			w.edges[side]=look
			b.edited.emit()
			b.selected.emit())
	choose(app,"Scenery",W.LAND,e.landscape,func(value):
		e.landscape=value
		if value=="Beach":e.barrier="Invisible"
		b.edited.emit()
		b.selected.emit())
	if e.landscape=="Beach":app.label(panel,"Invisible opens the beach. Fences block access.",12)
	if Jetty.able(e):jetty_fields(app,b,r,e)
	choose(app,"Barrier",W.FENCES,e.barrier,func(value):e.barrier=value;b.edited.emit();b.selected.emit())
	app.label(panel,"Density (0–100)        Seed",12)
	var settings:=HBoxContainer.new()
	panel.add_child(settings)
	var density:=field(settings,str(int(e.density)),"Density 0–100")
	var seed_box:=field(settings,str(int(e.seed)),"Seed 0–999999")
	app.button(panel,"Apply density & seed",func():
		if not density.text.is_valid_int() or not seed_box.text.is_valid_int():
			app.notice("Enter whole numbers for density and seed.")
			return
		e.density=clampi(int(density.text),0,100)
		e.seed=clampi(int(seed_box.text),0,999999)
		b.edited.emit()
		b.selected.emit())
	app.button(panel,"Copy edge to all sides",func():
		for i in 4:
			if i!=side:w.edges[i]=W.plain(e)
		b.edited.emit())
	var title:=field(panel,"","New preset name")
	app.button(panel,"Save to world library",func():save_preset(b,title.text.strip_edges(),W.plain(e)))
	panel.add_child(HSeparator.new())
	visitors(app,b,w)
	panel.add_child(HSeparator.new())
	choose(app,"New entrance",["Foot","Small road","Double road"],new_kind,func(value):new_kind=value)
	app.button(panel,"Click an edge…" if placing else "+ Place gate",func():
		placing=not placing
		b.selected.emit()
		app.notice("Click a boundary to mark a future travel gate." if placing else "Gate placement cancelled."))
	for gate in w.gates:
		if gate.edge!=side:continue
		app.button(panel,"%s · %s m"%[gate.name,str(gate.offset)],select_gate.bind(b,gate.name))
		if selected_gate==gate.name:gate_fields(app,b,w,gate)

# Who might wander in. They come over whichever edges have their sort of scenery unless told otherwise.
func visitors(app,b,w:Dictionary):
	app.label(panel,"Wild visitors",16)
	var all:Dictionary=Guide.read_animals()
	for id in all:
		var d:Dictionary=all[id]
		var own:Dictionary=b.doc.get("animals",{}).get("visitors",{}).get(id,{})
		var suits:=range(4).filter(func(i):return w.edges[i].landscape in d.get("habitat",[]))
		var from:Array=own.edges.map(func(i):return int(i)) if own.has("edges") else suits
		var put:=func(field:String,value):
			var doc:Dictionary=b.doc
			if not doc.has("animals"):doc.animals={"visitors":{}}
			var mine:Dictionary=doc.animals.visitors.get_or_add(id,{})
			mine[field]=value
			# Back to how it would have been anyway.
			if mine.get("often","")=="sometimes":mine.erase("often")
			if mine.has("edges") and mine.edges==suits:mine.erase("edges")
			if mine.is_empty():doc.animals.visitors.erase(id)
			if doc.animals.visitors.is_empty():doc.erase("animals")
			b.edited.emit()
			b.selected.emit()
		choose(app,d.plural,["Never","Rarely","Sometimes","Often"],str(own.get("often","sometimes")).capitalize(),func(value):put.call("often",value.to_lower()))
		var row:=HBoxContainer.new()
		panel.add_child(row)
		for i in [1,2,3,0]:
			var tick=app.button(row,W.SIDES[i].left(1),func():
				var next:Array=from.duplicate()
				if i in next:next.erase(i)
				else:next.append(i)
				next.sort()
				put.call("edges",next))
			tick.tooltip_text="%s come in from the %s"%[d.plural,W.SIDES[i].to_lower()]
			tick.toggle_mode=true
			tick.button_pressed=i in from
			tick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	app.label(panel,"Lit edges are the ones they come over. Without a choice, it is wherever their sort of scenery is.",12).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

# On or off, and how far along.
func jetty_fields(app,b,r:Rect2,e:Dictionary):
	var toggle:=CheckButton.new()
	toggle.text="Jetty"
	toggle.tooltip_text="Boats for day trips tie up at the end"
	panel.add_child(toggle)
	toggle.button_pressed=e.get("jetty",false)
	var length:=W.length(r,side)
	toggle.toggled.connect(func(on):
		e.jetty=on
		if on:e.jetty_at=snappedf(Jetty.place(e,length),.5)
		b.edited.emit()
		b.selected.emit())
	if not e.get("jetty",false):return
	var from:="north" if side%2==0 else "west"
	var words:Label=app.label(panel,"",12)
	var slide:=HSlider.new()
	slide.min_value=minf(length*.5,3.5)
	slide.max_value=maxf(length*.5,length-3.5)
	slide.step=.5
	slide.value=Jetty.place(e,length)
	slide.tooltip_text="Slide it along the shore"
	panel.add_child(slide)
	var tell:=func():words.text="%.1f m from the %s end"%[e.jetty_at,from]
	tell.call()
	slide.value_changed.connect(func(v):
		e.jetty_at=v
		tell.call()
		b.queue_redraw())
	slide.drag_ended.connect(func(moved):
		if moved:b.edited.emit())

func select_side(board,index:int):
	side=index
	selected_gate=""
	board.selected.emit()
	board.queue_redraw()

func select_gate(board,title:String):
	selected_gate=title if title!=selected_gate else ""
	board.selected.emit()

func gate_fields(app,b,w,gate):
	var draft:Dictionary=gate.duplicate()
	var kind:String=gate.get("kind","Arch")
	var kinds:=W.WIDTHS.keys()
	if kind!="Arch":kinds.erase("Arch")
	choose(app,"Opening · %d m"%W.width(gate),kinds,kind,func(value):
		if value==kind:return
		var next:Dictionary=gate.duplicate()
		next.kind=value
		next.offset=floorf(gate.offset)+.5
		if value=="Foot" or kind=="Foot":next.route="Off"
		if not W.fits(w,next,gate.name):
			app.notice("Move this entrance away from the corner or another gate before widening it.")
		else:
			gate.merge(next,true)
			b.edited.emit()
		b.selected.emit())
	if kind!="Arch":
		choose(app,"Closure",W.CLOSURES,gate.get("closure","Open"),func(value):draft.closure=value)
		var finishes:=W.PATHS.keys() if kind=="Foot" else W.ROADS.keys()
		choose(app,"Continue beyond edge",["Off"]+finishes,gate.get("route","Off"),func(value):draft.route=value)
		if kind!="Foot":
			choose(app,"Centre marking",W.MARKS.keys(),gate.get("mark","Dashed" if kind=="Double road" else "Plain"),func(value):draft.mark=value)
	app.label(panel,"Centre in m from "+("north" if int(gate.edge)%2==0 else "west"),12)
	var offset:=field(panel,str(gate.offset),"Gate centre in metres")
	var inputs:={}
	for key in ["name","target_map","target_point"]:
		app.label(panel,key.capitalize(),12)
		inputs[key]=field(panel,gate[key],key.capitalize())
	app.button(panel,"Save gate",func():
		var title:String=inputs.name.text.strip_edges()
		if title=="" or (title!=gate.name and taken(b.doc,title)):
			app.notice("Choose a unique gate or portal name.")
			return
		if not offset.text.is_valid_float():
			app.notice("Enter a centre position in metres.")
			return
		draft.offset=floorf(float(offset.text))+(.0 if kind=="Arch" else .5)
		if not W.fits(w,draft,gate.name):
			app.notice("The full opening must fit between corners and neighbouring gates.")
			return
		if b.doc.has("taxi"):
			for endpoint in ["entry","exit"]:
				if b.doc.taxi[endpoint]==gate.name:b.doc.taxi[endpoint]=title
		gate.merge(draft,true)
		for key in inputs:gate[key]=inputs[key].text.strip_edges()
		selected_gate=title
		b.edited.emit()
		b.selected.emit())
	app.button(panel,"Remove gate",func():
		w.gates.erase(gate)
		b.edited.emit()
		b.selected.emit())

func save_preset(board,title:String,edge:Dictionary,folder:="") -> String:
	if title=="" or title=="Custom" or W.presets.has(title):
		board.message.emit("Enter a new, unique preset name.")
		return ""
	var dir:=folder if folder!="" else ProjectSettings.globalize_path("res://").path_join("../library/world").simplify_path()
	var stem:=title.to_snake_case().validate_filename().left(40)
	var path:=dir.path_join("edge_"+stem+"_"+title.sha256_text().left(8)+".world")
	if FileAccess.file_exists(path):
		board.message.emit("Preset file already exists.")
		return ""
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if not file:
		board.message.emit("Unable to write to the world library.")
		return ""
	file.store_string(JSON.stringify({title:edge},"  ")+"\n")
	file.close()
	W.read(path)
	if not W.presets.has(title):
		board.message.emit("Could not read back the preset.")
		return ""
	board.selected.emit()
	board.message.emit("Saved "+title+" to the shared world library.")
	return path
