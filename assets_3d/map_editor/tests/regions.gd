extends SceneTree
const Plan=preload("res://plan.gd")
var failures=0
func check(ok,message):
	if not ok:
		failures+=1
		push_error(message)

func _initialize():
	run.call_deferred()

func run():
	var ui=preload("res://planner.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	ui.set_tool("Region")
	var f=Plan.feature("Region",PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE]))
	var b=ui.board
	b.doc.features.append(f)
	b.active=f.id
	ui.changed()
	ui.refresh()
	check(Plan.permission(f,["guest"])==2,"old plans public")
	for control in ui.property_box.get_children():
		if control is LineEdit and control.placeholder_text.contains("@brian"):
			control.text="staff, @brian"
			control.focus_exited.emit()
			break
	check(f.get("access")=="staff, @brian","property editor")
	ui.undo()
	check(not b.item().has("access"),"undo")
	ui.redo()
	f=b.item()
	f.transit="guest"
	f.preferred="staff/bartender"
	ui.access_preview.text="guest"
	ui.preview_groups()
	check(b.access_preview==["guest"],"overlay")
	check(Plan.valid(JSON.parse_string(JSON.stringify(b.doc))),"round trip")
	check(Plan.permission(f,["guest/greaser"])==1,"subtype pass through")
	check(Plan.permission(f,["staff/cleaner"])==2,"parent access")
	check(Plan.permission(f,["staff/bartender"])==3,"preferred")
	check(Plan.permission(f,["@brian"])==2 and Plan.permission(f,["other"])==0,"private room")
	ui.set_tool("Wall")
	check(not b.access_preview,"clear preview")
	ui.queue_free()
	await process_frame
	print("Region checks ",failures)
	quit(int(failures>0))
