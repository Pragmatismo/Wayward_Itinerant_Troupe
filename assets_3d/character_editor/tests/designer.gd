extends SceneTree
const A=preload("res://appearance.gd")
var failures=0

func expect(ok,what):
	if not ok:
		failures+=1
		push_error(what)

func _initialize():call_deferred("run")

func run():
	var ui=load("res://studio.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	var w=ui.designer
	w.open()
	await process_frame
	await process_frame
	expect(w.get_combined_minimum_size().x<=1280 and w.get_combined_minimum_size().y<=800,"Window fit")
	expect(A.sheet().get_width()==1152 and A.SKIN.get_shader_uniform_list().size()>=15,"Tattoo atlas and skin uniforms")
	for i in 64:
		var sample=A.random_adult()
		sample.name="Test"
		expect(A.valid(sample),"Random adult recipe")
	expect(not A.valid({"model":"unknown"}),"Invalid recipe rejected")
	w.roll()
	var p=w.preview
	for model in ["mara","leo"]:
		w.load_design(A.preset(model))
		var initial=p.rig.get_bone_global_rest(1).origin.y
		w.inputs.height[0].value=1.04
		w.inputs.build[0].value=.77
		w.refresh_model()
		expect(is_equal_approx(p.rig.get_bone_global_rest(1).origin.y,initial*1.04),"Rig scaled")
		expect((p.rig.get_bone_global_rest(1)*p.body_mesh.skin.get_bind_pose(1)).origin.length()<.0001,"Bind pose")
		for level in p.detail_meshes:
			var m=p.detail_meshes[level]
			expect(m.get_surface_count()==2 and m.surface_get_material(0) is ShaderMaterial,"Skin "+level)
			expect(m.get_aabb().size.y>p.templates[level].get_aabb().size.y,"Changed height "+level)
		w.tabs.current_tab=2
		p.view(0)
		await process_frame
		var e=InputEventMouseMotion.new()
		e.position=p.camera.unproject_position(Vector3(.07,1.37,.12)*p.spec.scale)
		w.pick_input(e)
		expect(w.hover.has("at") and w.d.tattoos.is_empty(),"Preview before placement")
		var b=InputEventMouseButton.new()
		b.pressed=true
		b.button_index=MOUSE_BUTTON_LEFT
		b.position=e.position
		w.pick_input(b)
		expect(w.d.tattoos.size()==1 and w.d.tattoos[0].at[2]>0,"Front placement")
		w.edit_stamp()
		w.inputs.angle[0].value=36
		p.view(PI)
		b.position=p.camera.unproject_position(Vector3(-.06,1.36,-.11)*p.spec.scale)
		w.pick_input(b)
		expect(w.d.tattoos.size()==1 and w.d.tattoos[0].at[2]<0 and w.d.tattoos[0].angle==36,"Move to back")
		w.pick_input(b)
		w.remove_stamp()
		expect(w.d.tattoos.size()==1,"Remove")
		w.tabs.current_tab=0
	var old=ui.library
	ui.library=ProjectSettings.globalize_path("user://designer-test-"+str(Time.get_ticks_usec()))
	w.title.text="Studio test"
	w.save()
	var file=w.last_saved
	w.save()
	expect(file!=w.last_saved and ui.saved_people.size()==2,"Save as distinct copies")
	expect(ui.saved_people[0].tattoos.size()==1,"Tattoo round trip")
	DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(w.last_saved)
	for path in ["/characters/collection","/characters",""]:DirAccess.remove_absolute(ui.library+path)
	ui.library=old
	w.use_selected()
	ui._seek(15)
	expect(ui.body.selected>=2 and ui.stage.spec.id=="leo","Load saved design on timeline")
	expect(ui.stage.body_mesh.mesh.surface_get_material(0).get_shader_parameter("count")==1,"Tattoo retained on walk")
	ui.queue_free()
	await process_frame
	print("Designer failures ",failures)
	quit(int(failures>0))
