extends RefCounted
const Plan=preload("res://plan.gd")
const Terrain=preload("res://landscape.gd")
const Paint=preload("res://paint.gd")
var mode:="Set height"
var value:=.5
var width:=1
var origin:=Vector2.ZERO
var last:=Vector2i.ZERO
var pending:={}
var drawing:=false
var water_level:=0.
var dig_depth:=.35
var sample_start:=true
var stroke_level:=0.

func surface(doc:Dictionary,p:Vector2)->float:
	if mode!="Dig and fill" or not sample_start:return water_level
	var key:=Plan.cell_key(Vector2i(p.floor()))
	return Plan.metres(doc.get("natural_water",{}).get(key,Terrain.height(doc.get("heights",{}),p)))

var show_depth:=false

func water_mode()->bool:
	return mode in ["Dig and fill","Water only","Drain"]

func water_stroke(doc:Dictionary,heights:Dictionary,before:Dictionary):
	var levels:Dictionary=doc.get("natural_water",{})
	var cuts:={}
	for key in pending:
		if mode=="Drain":
			levels.erase(key)
			continue
		levels[key]=Plan.metres(stroke_level)
		if mode!="Dig and fill":continue
		var cell:=Plan.cell_at(key)
		for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
			cuts[cell+offset]=0
	# Feather deep cuts by at most half a metre per step. The outer ring
	# carries the surface over the sloped bank. Never raise an existing bed.
	var frontier:=cuts.keys()
	var ring:=0
	while not frontier.is_empty():
		var next:=[]
		var target:=maxf(-10000.,Plan.metres(stroke_level-dig_depth+ring*.5))
		for c in frontier:
			var key:=Plan.cell_key(c)
			if before.get(key,0)>target:
				if target==0:heights.erase(key)
				else:heights[key]=target
			for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
				var bank:=Plan.cell_key(c-offset)
				if not levels.has(bank):levels[bank]=Plan.metres(stroke_level)
			if target+.5>=stroke_level:continue
			for y in range(-1,2):
				for x in range(-1,2):
					var neighbour:Vector2i=c+Vector2i(x,y)
					if not cuts.has(neighbour):
						cuts[neighbour]=ring+1
						next.append(neighbour)
		frontier=next
		ring+=1
	if levels.is_empty():doc.erase("natural_water")
	else:doc.natural_water=levels


func cancel():
	drawing=false
	pending.clear()

func paint(board,p:Vector2):
	var c:=Vector2i(p.floor() if water_mode() else p.round())
	if mode=="Flow arrow":return
	if mode=="Ramp":
		pending=Paint.stroke(Vector2i(origin),c,width)
	else:pending.merge(Paint.stroke(last,c,width))
	last=c
	board.queue_redraw()

func begin(board,p:Vector2):
	drawing=true
	stroke_level=surface(board.doc,p)
	origin=p if mode=="Flow arrow" else p.round()
	last=Vector2i(p.floor() if water_mode() else origin)
	paint(board,p)

func finish(board,p:Vector2):
	paint(board,p)
	if mode=="Flow arrow":
		for f in board.doc.features:
			if f.kind!="Pool" or not Geometry2D.is_point_in_polygon(origin,Plan.points(f)):continue
			var v:=origin.direction_to(p)*.48 if origin.distance_to(p)>.15 else Vector2.ZERO
			f.flow=[Plan.metres(v.x),Plan.metres(v.y)]
			board.edited.emit()
			board.choose(f.id)
			cancel()
			return
		board.message.emit("Start the arrow inside a pool.")
	else:
		var heights:Dictionary=board.doc.get("heights",{})
		var before:=heights.duplicate()
		if water_mode():water_stroke(board.doc,heights,before)
		var start:=Terrain.height(before,origin)
		var delta:=Vector2(last)-origin
		for key in [] if water_mode() else pending.keys():
			var h:=value
			match mode:
				"Raise":h=before.get(key,0.0)+absf(value)
				"Lower":h=before.get(key,0.0)-absf(value)
				"Reset":h=0
				"Ramp":
					var t:=(Vector2(Plan.cell_at(key))-origin).dot(delta)/maxf(1,delta.length_squared())
					h=lerpf(start,value,clampf(t,0,1))
			h=Plan.metres(clampf(h,-10000,10000))
			if h==0:heights.erase(key)
			else:heights[key]=h
		if heights.is_empty():board.doc.erase("heights")
		else:board.doc.heights=heights
		# Move grounded objects and their stacks by the same local change.
		for f in board.doc.features:
			if f.kind!="Object":continue
			var at:=Plan.points(f)[0]
			var change:=Terrain.height(heights,at)-Terrain.height(before,at)
			if change!=0 and is_equal_approx(Terrain.support(board.doc,at),Terrain.height(heights,at)):
				f.elevation=Plan.metres(f.get("elevation",0)+change)
		board.edited.emit()
		board.selected.emit()
	cancel()
	board.queue_redraw()

static func arrow(node:Control,a:Vector2,b:Vector2):
	if a.distance_to(b)<2:return
	var d:=a.direction_to(b)
	for colour in [Color("154662"),Color("fff4c2")]:
		var w:=4 if colour.r<.5 else 2
		node.draw_line(a,b,colour,w,true)
		for sign in [-1,1]:node.draw_line(b,b-d.rotated(.53*sign)*10,colour,w,true)

# Outline-only views have no 3D water mesh. Sample each painted square at its centre.
func outlines(board,node:Control,project:Callable):
	if board.visibility_level==0:return
	var levels:Dictionary=board.doc.get("natural_water",{})
	var h:Dictionary=board.doc.get("heights",{})
	for key in levels:
		var c:=Vector2(Plan.cell_at(key))
		var d:=Terrain.depth_at(levels,h,c+Vector2(.5,.5))
		if d<=0:continue
		var poly:=PackedVector2Array()
		for v in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			poly.append(project.call(c+v,levels[key]))
		var tint:=Color("2ebad999")
		if show_depth and board.tool=="Landscaping":
			tint=Color(["ffce57bb","33f5d6bb","3358ffbb"][Terrain.band(d)])
		node.draw_colored_polygon(poly,tint)

func overlay(board,node:Control,project:Callable):
	var heights:Dictionary=board.doc.get("heights",{})
	for key in [] if water_mode() else heights.keys():
		var h:float=heights[key]
		var at:Vector2=project.call(Vector2(Plan.cell_at(key)),h)
		if not Rect2(Vector2.ZERO,node.size).has_point(at):continue
		var colour:=Color("efbb70") if h>0 else Color("63cde3")
		node.draw_circle(at,3,colour)
		if board.zoom>=36:
			var text:=String.num(h,2)
			node.draw_string_outline(ThemeDB.fallback_font,at+Vector2(4,-3),text,HORIZONTAL_ALIGNMENT_LEFT,-1,11,2,Color("132031"))
			node.draw_string(ThemeDB.fallback_font,at+Vector2(4,-3),text,HORIZONTAL_ALIGNMENT_LEFT,-1,11,colour)
	if mode=="Flow arrow":
		if drawing:
			for f in board.doc.features:
				if f.kind=="Pool" and Geometry2D.is_point_in_polygon(origin,Plan.points(f)):
					arrow(node,project.call(origin,f.rim),project.call(board.floor_pointer,f.rim))
					break
		return
	if water_mode():
		var level:=stroke_level if drawing else surface(board.doc,board.floor_pointer)
		var cell:=Vector2i(board.floor_pointer.floor())
		for key in pending if drawing else Paint.stroke(cell,cell,width):
			var quad:=PackedVector2Array()
			for v in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
				var pos:Vector2=Vector2(Plan.cell_at(key))+v
				quad.append(project.call(pos,Terrain.height(heights,pos) if mode=="Drain" else level))
			if mode!="Drain":node.draw_colored_polygon(quad,Color("3dcce780"))
			quad.append(quad[0])
			node.draw_polyline(quad,Color("ffab49" if mode=="Drain" else "e7ffff"),1.2)
		return
	var c:=Vector2i(board.floor_pointer.round())
	for key in pending if drawing else Paint.stroke(c,c,width):
		var at:Vector2=project.call(Vector2(Plan.cell_at(key)),heights.get(key,0))
		node.draw_circle(at,5,Color("ffffc6"),false,1.5)
