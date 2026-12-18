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

func paint_preview(board,node:Control,project:Callable):
	if board.visibility_level==0:return
	if overlay:
		for key in board.doc.get("ceilings",{}):
			var base:=Vector2(Plan.cell_at(key))
			for part in faces(board.doc,key):
				if part.id=="":continue
				var pts:=PackedVector2Array()
				var style:=str(part.id).split("@")
				for v in polygon(part):pts.append(project.call(base+v,float(style[1])*.001))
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
