extends SceneTree
const Studio=preload("res://studio.tscn")
const Graph=preload("res://interactions.gd")
var ui
var w
var failures:=0

func check(ok,description):
	if not ok:
		failures+=1
		push_error(description)

func _initialize():
	run.call_deferred()

func play(id):
	w.choose(id)
	check(w.key==id,"Did not start "+id)
	w.advance(10)
	check(w.kind=="nodes","Did not finish "+id)

func run():
	ui=Studio.instantiate()
	root.add_child(ui)
	ui.landing.hide()
	ui.editor.show()
	await process_frame
	ui._pause()
	w=ui.interactions
	ui.browser.browse(2)
	check(ui.browser.entries.has("wardrobe"),"Object list")
	ui.browser.styles.text="drunk, greaser"
	ui.browser.refresh()
	ui.browser.hide()
	check(Graph.resolve(["drunk","greaser"],"object","jukebox").contains("greaser"),"Priority")
	check(Graph.resolve(["greaser"],"object","wardrobe").contains("default"),"Fallback")
	var path="user://interaction-check.caj"
	for name in ["staff_chair","bar_table","sun_lounger","jukebox","golf_kiosk","wardrobe","massage_couch","salon_chair","operating_table","exam_bed","beauty_couch","greaser"]:
		var file=Graph.resolve([name],"object","jukebox" if name=="greaser" else name)
		var doc=JSON.parse_string(FileAccess.get_file_as_string(file))
		check(not Graph.validate(doc),name)
		w.open(doc,path)
		for v in Graph.objects[doc.asset].variants:
			w.change_variant(v)
			for id in doc.actions:
				w.select_track("actions",id)
				for t in [0,ui.clip.frames/2,ui.clip.frames-1]:
					ui._seek(t)
					check(ui.stage.rig.get_bone_global_pose(2).is_finite(),"Nonfinite pose")
		await process_frame
		print(name," edit size ",ui.get_child(1).get_combined_minimum_size())
		check(ui.get_child(1).get_combined_minimum_size().x<=1280,"Editor width")
		if name=="salon_chair":
			var alone=Graph.staffed(doc,1)
			check(alone.roles==["guest"] and alone.actions.has("sit") and not alone.actions.has("haircut"),"A sitter without a stylist")
			check(not Graph.validate(alone.merged({"optional_roles":[]},true)),"Trimmed cast stays valid")
			check(Graph.offered(doc.actions.haircut,"Hairdresser") and not Graph.offered(doc.actions.haircut,"Pedicure"),"Treatments follow the chair")
		if name=="operating_table":
			check(doc.story and w.scene.partners.size()==2 and Graph.route(Graph.staffed(doc,1),"Default","standing","asleep").is_empty(),"Nobody goes under without a nurse")
		if name=="massage_couch":
			check(w.scene.partners.size()==1,"Missing partner")
			w.role.item_selected.emit(1)
			check(w.scene.role=="therapist","Role switch")
		if name=="sun_lounger":
			w.change_variant("Striped sling")
			w.select_track("nodes","seated")
			ui._select("head")
			ui.values[1].value=19
			w.flush()
			for edge in ["sit","stand"]:
				w.select_track("actions",edge)
				var t=0 if edge=="stand" else ui.clip.frames-1
				check(Graph.Motion.sample(ui.clip,"head",t)[1]==19,"Shared pose")
			check(w.dirty(),"Dirty graph")
			w.save()
			check(not w.dirty(),"Save interaction")
			var parsed=JSON.parse_string(FileAccess.get_file_as_string(path))
			check(not Graph.validate(parsed) and parsed.nodes.seated.roles.guest.head[0][2]==19,"Round trip")
		for i in w.forms.MENU.size():
			w.forms.open(i)
			w.forms.hide()
		w.enter_test()
		if name=="sun_lounger":check(w.graph.get_connection_list().size()==3 and w.links.all(func(link):return link.both),"Paired transitions")
		await process_frame
		print(name," graph size ",ui.get_child(1).get_combined_minimum_size())
		check(ui.get_child(1).get_combined_minimum_size().x<=1280,"Test width")
		check(w.buttons.size()==doc.actions.size(),"Graph buttons")
		match name:
			"staff_chair":
				play("sit")
				w.repeat_section.button_pressed=true
				for id in ["magazine","solitaire","telephone","nails","notes"]:
					w.choose(id)
					w.advance(12)
					check(w.key==id and ui.time>=20 and ui.time<158,"Loop markers "+id)
					check(is_instance_valid(w.scene.desk_item) and w.scene.desk_item.visible,"Visible held prop "+id)
					w.repeat_section.button_pressed=false
					w.advance(11)
					check(w.active=="seated" and not is_instance_valid(w.scene.desk_item),"Release "+id)
					w.repeat_section.button_pressed=true
				w.repeat_section.button_pressed=false
				var broken=doc.duplicate(true)
				broken.actions.magazine.loop_end=1
				check(Graph.validate(broken)!="","Reject reversed loop markers")
			"sun_lounger":
				play("sit")
				check(w.buttons.drink.disabled,"Block missing drink")
				w.adjust("beer_bottle",1)
				play("drink")
				check(w.inventory.is_empty(),"Consume")
				play("recline")
				play("sleep")
				w.interrupt()
				for i in 4:
					w.advance(4)
				check(w.active=="standing","Fast exit")
			"golf_kiosk":
				w.choose("collect")
				w.advance(.7)
				w.interrupt()
				check(w.inventory.is_empty(),"Cancelled reward")
				play("collect")
				check(w.inventory.size()==2,"Two items")
				play("return_gear")
				check(w.inventory.is_empty(),"Returned items")
			"wardrobe":
				w.choose("open_tidy")
				w.advance(1.3)
				check(absf(w.scene.parts.left_door.rotation.y)>.4,"Moving panel")
				w.interrupt()
				check(w.state=="Closed tidy","Cancel opening")
				play("open_tidy")
				check(w.state=="Open tidy","Persistent door")
				play("close_tidy")
			"massage_couch":
				play("mount")
				play("massage")
				play("rise")
			"greaser":
				play("slap")
				check(w.scene.fixture.transform.is_equal_approx(Transform3D.IDENTITY),"Restore cabinet")
				play("lean")
				play("leave")
			"jukebox":
				play("play")
				check(str(w.log_lines).contains("jukebox_selection"),"Scheduled music")
		w.leave_test()
		ui.back_to_walk()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await process_frame
	print("Interaction checks: ",failures," failures")
	quit(1 if failures else 0)
