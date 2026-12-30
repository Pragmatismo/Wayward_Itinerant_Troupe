extends RefCounted
## Windows that open. The parts that move are made in wall_kit.py, which says how far each one
## turns or slides. They open away from the room, or into it with reverse_swing. CONTRIBUTING.md has a recipe.

# amount: 0 is shut, 1 is wide open.
static func pose(frame:Node3D,amount:float,inwards:=false):
	for part in frame.get_children():
		if not part.has_meta("turn"):continue
		if not part.has_meta("at"):part.set_meta("at",part.position)
		part.position=part.get_meta("at")+part.get_meta("slide")*amount
		part.rotation_degrees=part.get_meta("turn")*amount*(-1. if inwards else 1.)

static func register(frame:Node3D,it:Dictionary,dim:Array)->Dictionary:
	var panes:=[]
	for part in frame.get_children():
		if not part.has_meta("pane"):continue
		var box:Rect2=part.get_meta("pane")
		var body:=StaticBody3D.new()
		var col:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=Vector3(box.size.x,box.size.y,.05)
		col.shape=shape
		col.position=Vector3(box.position.x,box.position.y,0)
		body.add_child(col)
		body.set_meta("door_frame",frame)
		part.add_child(body)
		panes.append(body)
	return {"frame":frame,"panes":panes,"width":dim[1],"height":dim[2],"open":it.open,"amount":float(it.open),"reverse_swing":it.get("reverse_swing",false),"settled":it.has("reverse_swing")}

# Open, it is up out of the way of anybody walking past. Whoever fits through it still has to mind the glass.
static func set_open(d:Dictionary,amount:float):
	pose(d.frame,amount,d.reverse_swing)
	for body in d.panes:
		body.collision_layer=body.collision_layer|1 if amount<.02 else body.collision_layer&~1
