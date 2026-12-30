extends RefCounted
## Several things at once: the tick boxes, the selection box, moving, copying and pasting.
const Plan=preload("res://plan.gd")
const Cat=preload("res://catalog.gd")
const Placement=preload("res://placement.gd")
const Land=preload("res://landscape.gd")
const KINDS=[["Wall","Walls"],["Fitting","Doors & fittings"],["Object","Objects"],["Person","People"],["Region","Regions"],["Tower","Towers"],["Pool","Pools"],["Portal","Portals"]]
const GOLD=Color("ffda91")
const GHOST=Color("8bd4ff")
const NO_ROOM=Color("ff716c")
var board
var allowed:={"Wall":true,"Fitting":true,"Object":true,"Person":true,"Region":true,"Tower":true,"Pool":true,"Portal":true}
# Feature ids. Empty when at most one thing is selected, which is board.active.
var members:={}
var clip:={}

# The box, in pixels of whichever view is showing.
var boxing:=false
var adding:=false
var clicked:=""
var box_from:=Vector2.ZERO
var box_to:=Vector2.ZERO
# Set by the 3D edit view while it forwards an event.
var pixel=null
var project:Callable

# Features on the pointer: a dragged group, a group picked up with M, or a paste.
var carry:=[]
var mode:=""
var grab:=Vector2.ZERO
var delta:=Vector2.ZERO
var placed:=false
var refused:=false

func pickable(kind:String)->bool:
	if board.filter_kind!="" and kind!=board.filter_kind and not (kind=="Fitting" and board.filter_kind=="Wall"):return false
	return allowed.get("Region" if kind=="Floor" else kind,true)

func title(kind:String)->String:
	for pair in KINDS:
		if pair[0]==("Region" if kind=="Floor" else kind):return pair[1]
	return kind

func carrying()->bool:return mode in ["Move","Paste"]

func features()->Array:
	return board.doc.features.filter(func(f):return members.has(f.id) or (members.is_empty() and f.id==board.active))

func choose(ids:Array):
	if ids.size()<2:
		board.choose(ids[0] if ids else "")
		return
	board.active=""
	board.fitting_id=""
	members.clear()
	for id in ids:members[id]=true
	board.inspected.emit()
	board.selected.emit()
	board.queue_redraw()

func toggle(id:String):
	var ids:=members.keys()
	if ids.is_empty() and board.active!="":ids=[board.active]
	if id in ids:ids.erase(id)
	else:ids.append(id)
	choose(ids)

# Unticking a kind also lets go of any that are selected.
func drop_unticked():
	var ids:=features().filter(func(f):return pickable(f.kind)).map(func(f):return f.id)
	if ids.size()<maxi(members.size(),1 if board.active!="" else 0):choose(ids)

func summary()->String:
	var count:={}
	for f in features():count[f.kind]=count.get(f.kind,0)+1
	var words:=PackedStringArray()
	for kind in count:
		var one:String={"Person":"person"}.get(kind,kind.to_lower())
		words.append("%d %s"%[count[kind],one if count[kind]==1 else title(kind).to_lower()])
	return ", ".join(words)

func cancel():
	boxing=false
	mode=""
	carry=[]
	placed=false
	refused=false

# ---------------------------------------------------------------- box
func begin_box(at:Vector2,add:bool,id:=""):
	boxing=true
	adding=add
	clicked=id
	box_from=at
	box_to=at

# A wall or an area has to be inside completely. Anything else goes by its middle.
func inside(box:Rect2)->Array:
	var ids:=[]
	for f in board.doc.features:
		if not board.shown(f.kind) or not pickable(f.kind):continue
		var height:float=f.get("elevation",f.get("rim",0.))
		if Array(Plan.points(f)).all(func(p):return box.has_point(project.call(p,height))):ids.append(f.id)
	return ids

func end_box():
	boxing=false
	if box_from.distance_to(box_to)<5:
		if adding and clicked!="":toggle(clicked)
		return
	var ids:=inside(Rect2(box_from,box_to-box_from).abs())
	if adding:
		var before:=members.keys()
		if before.is_empty() and board.active!="":before=[board.active]
		for id in before:if id not in ids:ids.append(id)
	choose(ids)
	board.message.emit("Nothing of the ticked kinds is inside that box." if ids.is_empty() else summary()+" selected")

# ---------------------------------------------------------------- moving
func step_by(raw:Vector2)->Vector2:
	var by:=raw-grab
	if board.step<=0 or board.edge_snap or Input.is_key_pressed(KEY_ALT):return by
	return by.snapped(Vector2.ONE*board.step)

func begin_drag(raw:Vector2):
	carry=features()
	mode="Drag"
	grab=raw
	delta=Vector2.ZERO
	placed=true

func pick_up():
	carry=features()
	mode="Move"
	centre_grab()

func centre_grab():
	var box:=Plan.footprint(carry[0])
	for f in carry:box=box.merge(Plan.footprint(f))
	grab=box.get_center()

func hover(raw:Vector2):
	delta=step_by(raw)
	placed=true
	refused=false

func drop(raw:Vector2):
	hover(raw)
	var problem:=paste() if mode=="Paste" else shift()
	if problem!="":
		board.message.emit(problem+" Try another spot, or right-click to cancel." if carrying() else problem)
		refused=true
		if mode=="Drag":cancel()
		return
	var note:="Pasted" if mode=="Paste" else "Moved"
	cancel()
	board.message.emit(note+". "+left_out)
	left_out=""

var left_out:=""

func moved(f:Dictionary,by:Vector2):
	var pts:=Plan.points(f)
	for i in pts.size():pts[i]+=by
	f.points=Plan.point_array(pts)

# How high everything ends up. Things on other things in the group ride along,
# things on the ground follow the ground, and the rest look for a new support.
func heights(group:Array,by:Vector2)->Dictionary:
	var out:={}
	var ids:={}
	for f in group:ids[f.id]=true
	var others:Dictionary=board.doc.duplicate(false)
	others.features=board.doc.features.filter(func(f):return not ids.has(f.id))
	var together:={"features":group.filter(func(f):return f.kind=="Object")}
	var items:Array=together.features.duplicate()
	items.sort_custom(func(a,b):return a.get("elevation",0.)<b.get("elevation",0.))
	for f in items:
		var at:=Plan.points(f)[0]
		var up:float=f.get("elevation",0.)
		var ground:=Land.support(origin_doc,at-by)
		var new_ground:=Land.support(others,at)
		if up<=ground+.005:
			out[f.id]=up+new_ground-ground
			continue
		var under:Dictionary={}
		var top:=ground+.005
		for other in items:
			if other.id==f.id or not out.has(other.id) or not Plan.footprint(other).has_point(at):continue
			var hit=Placement.surface_hit(other,Vector3(at.x,up+.01,at.y),Vector3.DOWN,true)
			if hit!=null and hit.y>top:
				top=hit.y
				under=other
		if under:out[f.id]=up+out[under.id]-under.get("elevation",0.)
		elif f.get("rests",0.)>ground+.005:
			var rest:=Placement.support(others,f,at)
			out[f.id]=up+rest-f.rests
		else:out[f.id]=up+new_ground-ground
	return out

# The map the group came from, so a paste knows how high the ground used to be.
var origin_doc:={}

# What each raised thing stands on outside the group.
func note_rests(group:Array):
	var ids:={}
	for f in group:ids[f.id]=true
	var others:Dictionary=board.doc.duplicate(false)
	others.features=board.doc.features.filter(func(f):return not ids.has(f.id))
	var found:={}
	for f in group:
		if f.kind!="Object" or f.get("elevation",0.)<=.005:continue
		var rest:=Placement.support(others,f,Plan.points(f)[0],f.elevation+.01)
		found[f.id]=rest
	return found

func shift()->String:
	if delta==Vector2.ZERO:return ""
	var group:=features()
	var was:={}
	var rests:Dictionary=note_rests(group)
	origin_doc=ground_only()
	for f in board.doc.features:was[f.id]=[f.points,f.get("elevation"),f.get("rim")]
	var walls:=group.filter(func(f):return f.kind=="Wall")
	# A joined wall that stays behind keeps its end on the wall that moved.
	var edited:=walls.map(func(f):return f.id)
	for other in board.doc.features:
		if other.kind!="Wall" or members.has(other.id):continue
		var q:=Plan.points(other)
		var touched:=false
		for i in 2:
			for f in walls:
				var p:=Plan.points(f)
				if q[i].distance_to(Geometry2D.get_closest_point_to_segment(q[i],p[0],p[1]))<.001:
					q[i]+=delta
					touched=true
					break
		if touched:
			other.points=Plan.point_array(q)
			edited.append(other.id)
	for f in group:moved(f,delta)
	settle(group,rests)
	var problem:=trouble(edited)
	if problem!="":
		for f in board.doc.features:
			f.points=was[f.id][0]
			if was[f.id][1]!=null:f.elevation=was[f.id][1]
			if was[f.id][2]!=null:f.rim=was[f.id][2]
		return problem
	board.edited.emit()
	board.selected.emit()
	return ""

func ground_only()->Dictionary:
	return {"heights":board.doc.get("heights",{}).duplicate(),"features":board.doc.features.filter(func(f):return f.kind=="Pool").duplicate(true)}

func settle(group:Array,rests:Dictionary):
	for f in group:if rests.has(f.id):f.rests=rests[f.id]
	var up:=heights(group,delta)
	for f in group:
		f.erase("rests")
		if up.has(f.id):f.elevation=up[f.id]
		if f.kind=="Pool":
			var p:=Plan.points(f)[0]
			f.rim+=Land.height(board.doc.get("heights",{}),p)-Land.height(origin_doc.get("heights",{}),p-delta)

func trouble(walls:Array)->String:
	for f in board.doc.features:
		if f.kind=="Wall" and f.id in walls and Plan.points(f)[0].distance_to(Plan.points(f)[1])<.02:return "That would squash a joined wall."
		if f.kind=="Pool" and Land.overlaps(board.doc,Plan.points(f),f.id):return "Pools cannot overlap."
	if walls.is_empty():return ""
	var clash:String=Plan.Walls.layout_conflict(board.doc.features,walls)
	return "" if clash=="" else clash+"."

# ---------------------------------------------------------------- copy and paste
func copy():
	var group:=features()
	if group.is_empty():
		board.message.emit("Select something to copy first.")
		return
	var photos:={}
	var people:={}
	for f in group:
		for it in f.get("inserts",[]):
			if board.photos.images.has(it.get("photo")):photos[it.photo]=board.photos.images[it.photo]
		if f.kind=="Person" and board.doc.get("people",{}).has(f.id):people[f.id]=board.doc.people[f.id].duplicate(true)
	clip={"features":group.duplicate(true),"photos":photos,"people":people,"rests":note_rests(group),"ground":ground_only()}
	board.message.emit(summary()+" copied · Ctrl+V to paste")

func begin_paste()->bool:
	if clip.is_empty():
		board.message.emit("Nothing copied yet. Select something and press Ctrl+C.")
		return false
	carry=clip.features
	mode="Paste"
	placed=false
	refused=false
	centre_grab()
	return true

func fresh_name(name:String,taken:Array)->String:
	var words:=name.rsplit(" ",true,1)
	var stem:=words[0] if words.size()>1 and words[1].is_valid_int() else name
	var n:=2
	while stem+" "+str(n) in taken:n+=1
	return stem+" "+str(n)

func paste()->String:
	var group:Array=clip.features.duplicate(true)
	var rests:={}
	var records:={}
	var shared:=0
	var kept:=[]
	for f in group:
		var old:String=f.id
		f.id=Plan.uid()
		moved(f,delta)
		if clip.rests.has(old):rests[f.id]=clip.rests[old]
		for it in f.get("inserts",[]):it.id=Plan.uid()
		if f.kind in ["Region","Portal","Tower"]:
			var taken:Array=(board.doc.features+kept).filter(func(o):return o.kind==f.kind).map(func(o):return o.name)
			if f.name in taken:f.name=fresh_name(f.name,taken)
		if clip.people.has(old):
			var record:Dictionary=clip.people[old].duplicate(true)
			var names:Array=(board.doc.get("people",{}).values()+records.values()).map(func(p):return p.name)
			if record.name in names:record.name=fresh_name(record.name,names)
			if not board.doc.get("overlays",{}).values().any(func(o):return o.get("team_id","")==record.get("team","")):record.team=""
			f.name=record.name
			records[f.id]=record
		if f.kind=="Wall" and doubled(f):
			shared+=1
			continue
		kept.append(f)
	if kept.is_empty():return "Those walls are already there."
	var before:Array=board.doc.features
	board.doc.features=before+kept
	origin_doc=clip.ground
	settle(kept,rests)
	var problem:=trouble(kept.filter(func(f):return f.kind=="Wall").map(func(f):return f.id))
	if problem!="":
		board.doc.features=before
		return problem
	if records:
		if not board.doc.has("people"):board.doc.people={}
		board.doc.people.merge(records)
	board.photos.images.merge(clip.photos)
	left_out="%d wall%s already there and shared."%[shared," was" if shared==1 else "s were"] if shared else ""
	mode=""
	board.edited.emit()
	choose(kept.map(func(f):return f.id))
	mode="Paste"
	return ""

# Copying a room next door puts one wall exactly on top of the old one. Share it.
func doubled(f:Dictionary)->bool:
	var p:=Plan.points(f)
	for other in board.doc.features:
		if other.kind!="Wall":continue
		var q:=Plan.points(other)
		if Array(p).all(func(v):return v.distance_to(Geometry2D.get_closest_point_to_segment(v,q[0],q[1]))<.002):return true
	return false

# ---------------------------------------------------------------- pointer
# Returns true when the event has been dealt with.
func input(e,raw:Vector2)->bool:
	var at:Vector2=e.position if pixel==null else pixel
	if e is InputEventMouseMotion:
		if boxing:
			if e.button_mask & MOUSE_BUTTON_MASK_LEFT:box_to=at
			else:boxing=false
		elif mode=="Drag" and not (e.button_mask & MOUSE_BUTTON_MASK_LEFT):cancel()
		elif mode!="":hover(raw)
		else:return false
		return true
	if not e is InputEventMouseButton or e.button_index!=MOUSE_BUTTON_LEFT:return false
	if e.pressed:
		if not carrying():return false
		drop(raw)
		return true
	if boxing:
		box_to=at
		end_box()
		return true
	if mode=="Drag":
		drop(raw)
		return true
	return carrying()

# ---------------------------------------------------------------- drawing
func draw(canvas:CanvasItem,view:Callable,raised:bool):
	if mode!="" and placed:
		for f in carry:outline(canvas,view,f,delta,(NO_ROOM if refused else GHOST) if carrying() else GOLD,raised)
	elif members:
		for f in features():outline(canvas,view,f,Vector2.ZERO,GOLD,raised)
	if boxing and box_from.distance_to(box_to)>=5:
		var box:=Rect2(box_from,box_to-box_from).abs()
		canvas.draw_rect(box,Color(GOLD,.12))
		canvas.draw_rect(box,GOLD,false,1.5)

static func corners(f:Dictionary)->PackedVector2Array:
	var p:=Plan.points(f)
	if f.kind=="Wall":
		var side:Vector2=(p[1]-p[0]).normalized().orthogonal()*f.width*.5
		return [p[0]+side,p[1]+side,p[1]-side,p[0]-side]
	if f.kind=="Object":
		var box:=Rect2(-f.width*.5,-f.depth*.5,f.width,f.depth)
		var yaw:=0.
		var model=Cat.mesh(Cat.appearance(f)) if f.has("model") else null
		if model:
			var size:AABB=model.get_aabb()
			box=Rect2(size.position.x,size.position.z,size.size.x,size.size.z)
			yaw=-deg_to_rad(f.get("rotation",0.))
		var out:=PackedVector2Array()
		for v in [box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)]:out.append(p[0]+v.rotated(yaw))
		return out
	if p.size()>1:return p
	var ring:=PackedVector2Array()
	for i in 12:ring.append(p[0]+Vector2.from_angle(TAU*i/12)*(.3 if f.kind=="Person" else .5))
	return ring

func outline(canvas:CanvasItem,view:Callable,f:Dictionary,by:Vector2,ink:Color,raised:bool):
	var base:float=f.get("elevation",f.get("rim",0.))
	var ring:=corners(f)
	var tops:Array=[base]
	if raised and f.kind in ["Object","Wall","Person"]:tops.append(base+f.get("height",0.))
	for h in tops:
		var line:=PackedVector2Array()
		for p in ring:line.append(view.call(p+by,h))
		line.append(line[0])
		canvas.draw_polyline(line,ink,2,true)
	if tops.size()>1 and ring.size()==4:
		for p in ring:canvas.draw_line(view.call(p+by,tops[0]),view.call(p+by,tops[1]),ink,1.2,true)
	if f.kind=="Wall":
		var ends:=Plan.points(f)
		var axis:=ends[0].direction_to(ends[1])
		for it in f.inserts:
			var half:Vector2=axis*float(Plan.Walls.dimensions(it)[1])*.5
			var middle:Vector2=ends[0]+axis*it.u+by
			canvas.draw_line(view.call(middle-half,base),view.call(middle+half,base),ink,5)
	elif f.kind=="Person":
		var at:=Plan.points(f)[0]+by
		canvas.draw_line(view.call(at,base),view.call(at+Vector2.DOWN.rotated(-deg_to_rad(f.get("rotation",0.)))*.6,base),ink,2)
