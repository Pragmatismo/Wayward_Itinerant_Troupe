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

func cancel():
	drawing=false
	pending.clear()

func paint(board,p:Vector2):
	var c:=Vector2i(p.round())
	if mode=="Flow arrow":return
	if mode=="Ramp":
		pending=Paint.stroke(Vector2i(origin),c,width)
	else:pending.merge(Paint.stroke(last,c,width))
	last=c
	board.queue_redraw()

func begin(board,p:Vector2):
	drawing=true
	origin=p if mode=="Flow arrow" else p.round()
	last=Vector2i(origin)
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
		var start:=Terrain.height(before,origin)
		var delta:=Vector2(last)-origin
		for key in pending:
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

func overlay(board,node:Control,project:Callable):
	var heights:Dictionary=board.doc.get("heights",{})
	for key in heights:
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
	var c:=Vector2i(board.floor_pointer.round())
	for key in pending if drawing else Paint.stroke(c,c,width):
		var at:Vector2=project.call(Vector2(Plan.cell_at(key)),heights.get(key,0))
		node.draw_circle(at,5,Color("ffffc6"),false,1.5)
