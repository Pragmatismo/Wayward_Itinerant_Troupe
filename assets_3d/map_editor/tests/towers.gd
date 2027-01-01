extends SceneTree
const Plan=preload("res://plan.gd")
const Tower=preload("res://tower.gd")
var failed:=false

func check(ok:bool,title:String):
	if not ok:
		failed=true
		push_error(title)
	else:print("OK ",title)

func _initialize():call_deferred("run")

func click(b,at:Vector2,twice:=false):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=b.screen(at)
	event.double_click=twice
	for down in [true,false]:
		event.pressed=down
		b._gui_input(event)

func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var b=app.board
	for x in range(0,12):for z in range(0,10):b.doc.get_or_add("ceilings",{})["%d,%d"%[x,z]]="Plaster@2650"
	app.set_tool("Tower")
	for q in [Vector2(1,1),Vector2(9,1),Vector2(9,7),Vector2(1,7)]:
		var move:=InputEventMouseMotion.new()
		move.position=b.screen(q)
		b._gui_input(move)
		click(b,q)
	b.finish()
	var all:Array=b.doc.features.filter(func(f):return f.kind=="Tower")
	check(all.size()==1 and Plan.points(all[0]).size()==4,"Drawn round four corners")
	var f:Dictionary=all[0]
	check(f.floors==Tower.FLOORS and Tower.LOOKS.has(f.look) and Plan.valid(b.doc),"Starts with sensible floors, and the map is valid")
	check(b.active==f.id,"Selected, to be changed")
	var spins=app.property_box.find_children("*","SpinBox",true,false)
	check(spins.size()==1,"There is somewhere to say how many floors")
	spins[0].value=5
	check(int(f.floors)==5,"And it listens")
	var saved=JSON.parse_string(JSON.stringify(b.doc))
	check(Plan.valid(saved) and saved.features[-1].floors==5.,"Survives being saved")
	saved.features[-1].floors=0
	check(not Plan.valid(saved),"No floors is not a tower")
	app.undo()
	# What it looks like, and who sees it.
	var view=load("res://preview.gd").new()
	root.add_child(view)
	view.build(b.doc,Vector2(5,5),20.)
	var tower=view.daylight.tower
	check(tower.node.get_child_count()==1 and not tower.node.visible,"Built, and out of the way until somebody is down there")
	view.daylight.set_first_person(true)
	check(tower.node.visible,"Seen from the ground")
	var floors:int=b.doc.features[-1].floors
	var box:AABB=tower.node.get_child(0).mesh.get_aabb()
	check(absf(box.position.y-2.65)<.01,"Stands on the roof")
	check(box.end.y>=2.65+floors*Tower.STOREY,"As high as it was asked to be")
	check(absf(box.size.x-8.-2.*Tower.PROUD)<.02,"Meets the outside of the walls")
	check(tower.node.get_child(0).mesh.get_surface_count()==1,"In one piece")
	check(Tower.evening(12.)==0. and Tower.evening(21.)>.5 and Tower.evening(3.)<.1,"Lights come on, and go off")
	for name_ in Tower.LOOKS:
		var other:=f.duplicate(true)
		other.look=name_
		tower.add(other,view.daylight.under)
	check(tower.paints.size()==1+Tower.LOOKS.size(),"Every look can be made")
	view.free()
	# A roof that is an object goes away in the same way.
	var lid:=Plan.feature("Object",PackedVector2Array([Vector2(30,0)]))
	lid.merge({"model":"mall_roof","variant":"All there","state":"Default","rotation":0.,"elevation":0.,"width":6.,"depth":17.6,"height":10.8},true)
	b.doc.features.append(lid)
	b.active=""
	app.set_tool("Select")
	check(lid not in b.ordered() and lid in b.ordered(true),"A roof is not in the way of what is under it")
	app.set_tool("Ceilings")
	check(lid in b.ordered(),"And is there when roofs are what it is about")
	var under_:=load("res://preview.gd").new() as Node3D
	root.add_child(under_)
	under_.build(b.doc,Vector2(30,0),20.)
	check(under_.daylight.over.size()==1 and not under_.daylight.over[0].visible,"Put away from above")
	under_.daylight.set_first_person(true)
	check(under_.daylight.over[0].visible and under_.daylight.sheltered(Vector3(30,1,0)),"Seen from underneath, and keeps the rain off")
	under_.free()
	# A shape that is not a box, drawn either way round.
	for flip in [false,true]:
		var points:=PackedVector2Array([Vector2(0,0),Vector2(10,0),Vector2(10,4),Vector2(5,4),Vector2(5,9),Vector2(0,9)])
		if flip:points.reverse()
		var t:=Tower.new()
		t.add(Plan.feature("Tower",points),func(_at):return 2.65)
		var mesh:Mesh=t.node.get_child(0).mesh
		var a:Array=mesh.surface_get_arrays(0)
		var right:=true
		for i in range(0,a[Mesh.ARRAY_VERTEX].size(),3):
			var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var n:Vector3=(v[i+2]-v[i]).cross(v[i+1]-v[i])
			if n.length()>.001 and n.normalized().dot(a[Mesh.ARRAY_NORMAL][i])<.9:right=false
		check(right,"Every wall faces out"+(" the other way round" if flip else ""))
		t.node.free()
	quit(int(failed))
