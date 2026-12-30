extends RefCounted
const Plan=preload("res://plan.gd")
const Paint=preload("res://paint.gd")
const Cut=preload("res://floor_cut.gd")
const QUAD=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]
var mode:="Brush"
var width:=1
var height:float=Plan.Walls.HEIGHTS.Full
var finish:="Plaster"
var erase:=false
var trim:=true
var overlay:=true
var pending:={}
var origin:=Vector2.ZERO
var last:=Vector2i.ZERO
var drawing:=false

func cancel():
	drawing=false
	pending.clear()

func begin(board,p:Vector2):
	origin=p
	last=Vector2i(p.floor())
	drawing=true
	if mode=="Room":release(board,p)
	else:drag(p)

func drag(p:Vector2):
	var current:=Vector2i(p.floor())
	if mode=="Rectangle":
		pending.clear()
		var first:=Vector2i(origin.floor())
		var low:=first.min(current)
		var high:=first.max(current)
		if (high.x-low.x+1)*(high.y-low.y+1)>Paint.LIMIT:return
		for x in range(low.x,high.x+1):
			for z in range(low.y,high.y+1):pending[Plan.cell_key(Vector2i(x,z))]=true
	elif mode=="Brush":
		pending.merge(Paint.stroke(last,current,width))
	last=current

func release(board,p:Vector2):
	drag(p)
	var layer:=Plan.ceiling_layer(board.doc)
	var material:="erase" if erase else "%s@%d"%[finish,roundi(height*1000)]
	var ok:=true
	if mode=="Room" or trim:
		ok=Cut.new(layer,origin).apply(pending,mode,material,0)
	else:Paint.apply_tiles(layer,pending,material)
	if ok:
		for pair in [["floor_tiles","ceilings"],["floor_parts","ceiling_parts"]]:
			if layer.get(pair[0],{}).is_empty():board.doc.erase(pair[1])
			else:board.doc[pair[1]]=layer[pair[0]]
		board.edited.emit()
	else:board.message.emit("Room fill needs an enclosed wall loop." if mode=="Room" else "Choose a smaller area.")
	cancel()
	board.queue_redraw()

static func faces(doc:Dictionary,key:String)->Array:
	if doc.get("ceiling_parts",{}).has(key):return doc.ceiling_parts[key]
	return [{"id":doc.ceilings[key]}]

static func polygon(part:Dictionary)->PackedVector2Array:
	return Plan.points(part) if part.has("points") else PackedVector2Array(QUAD)

# A ceiling left at the usual height comes down to rest on whatever walls are holding it up, so a
# roof over tall screens sits on the screens. Any other height is somebody's choice and is kept.
# Returns the cells that come down and what to, in metres.
const HOLDS:=1.8         # anything lower is a railing, and holds nothing up
static var rested:=[0,{}]
static func resting(doc:Dictionary)->Dictionary:
	var full:float=Plan.Walls.HEIGHTS.Full
	var walls:Array=doc.features.filter(func(f):return f.kind=="Wall" and f.get("boundary","") not in ["Chain-link","Hedge"] and not f.get("cubicle",false) and f.height>=HOLDS)
	if not walls.any(func(f):return f.height<full-.01) or not doc.get("ceilings",{}):return {}
	var now:=hash([doc.ceilings,doc.get("ceiling_parts",{}),walls.map(func(f):return [f.points,f.height])])
	if rested[0]==now:return rested[1]
	var usual:="@%d"%roundi(full*1000)
	var there:=func(p:Vector2)->bool:
		var key:=Plan.cell_key(Vector2i(p.floor()))
		if not doc.ceilings.has(key):return false
		for part in faces(doc,key):
			if str(part.id).ends_with(usual) and (not part.has("points") or Geometry2D.is_point_in_polygon(p-p.floor(),polygon(part))):return true
		return false
	# One roof is everything joined to it. Two that only meet at a wall are two.
	var roof:={}
	var tops:=[]
	for key in doc.ceilings:
		if roof.has(key):continue
		var id:=tops.size()
		tops.append(0.)
		roof[key]=id
		var todo:=[Plan.cell_at(key)]
		while todo:
			var c:Vector2i=todo.pop_back()
			for way in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var next:=Plan.cell_key(c+way)
				if roof.has(next) or not doc.ceilings.has(next):continue
				var edge:=Vector2(c)+Vector2.ONE*.5+Vector2(way)*.5
				for u in [-.3,0.,.3]:
					var at:Vector2=edge+Vector2(way).orthogonal()*u
					if there.call(at-Vector2(way)*.02) and there.call(at+Vector2(way)*.02):
						roof[next]=id
						todo.append(c+way)
						break
	for f in walls:
		var p:PackedVector2Array=Plan.points(f)
		var side:Vector2=p[0].direction_to(p[1]).orthogonal()*(f.width*.5+.04)
		for i in ceili(p[0].distance_to(p[1])*2.)+1:
			var at:Vector2=p[0].lerp(p[1],float(i)/ceili(p[0].distance_to(p[1])*2.))
			for q in [at+side,at-side]:
				if there.call(q):
					var id:int=roof[Plan.cell_key(Vector2i(q.floor()))]
					tops[id]=maxf(tops[id],f.height)
	var out:={}
	for key in roof:if tops[roof[key]]>0. and tops[roof[key]]<full-.01:out[key]=tops[roof[key]]
	rested=[now,out]
	return out

func paint_preview(board,node:Control,project:Callable):
	if board.visibility_level==0:return
	if overlay:
		var low:=resting(board.doc)
		for key in board.doc.get("ceilings",{}):
			var base:=Vector2(Plan.cell_at(key))
			for part in faces(board.doc,key):
				if part.id=="":continue
				var pts:=PackedVector2Array()
				var style:=str(part.id).split("@")
				for v in polygon(part):pts.append(project.call(base+v,low.get(key,float(style[1])*.001) if style[1]==str(roundi(Plan.Walls.HEIGHTS.Full*1000)) else float(style[1])*.001))
				var tint:=Color(["56e0db6b","86adff75","efac6575"][Plan.FINISHES.find(style[0])])
				node.draw_colored_polygon(pts,tint)
	if mode=="Room":return
	var c:=Vector2i(board.floor_pointer.floor())
	var cells:=pending if drawing else Paint.stroke(c,c,width if mode=="Brush" else 1)
	var cut:=Cut.new(Plan.ceiling_layer(board.doc),origin if drawing else board.floor_pointer) if trim else null
	for key in cells:
		var cell:=Plan.cell_at(key)
		for piece in cut.pieces(cell) if cut else [{"poly":QUAD}]:
			if cut and cut.blocked(cut.start,piece.center):continue
			var pts:=PackedVector2Array()
			for v in piece.poly:pts.append(project.call(Vector2(cell)+v,height))
			node.draw_colored_polygon(pts,Color("ef7958aa" if erase else "ffdf8faa"))
