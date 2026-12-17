extends SceneTree
const A=preload("res://appearance.gd")
var failures=0

func expect(ok,what):
	if not ok:
		failures+=1
		push_error(what)

func _initialize():call_deferred("run")

# Check actual skinned vertices on the two frames, including the decimated LOD.
func check_proportions(p,model):
	var neutral=A.preset(model)
	var controls=["build","waist","hips"]
	for level in p.templates:
		var src=p.templates[level].surface_get_arrays(0)
		var points=src[Mesh.ARRAY_VERTEX]
		var max_shift=0.
		var arm_count=0
		var foot_count=0
		var low=neutral.duplicate()
		var high=neutral.duplicate()
		low.feet=-1.
		high.feet=1.
		var edits=[]
		for key in controls:
			for amount in [-1.,A.maximum(key)]:
				var d=neutral.duplicate()
				d[key]=amount
				edits.append(d)
		var span=0.
		var width_change=0.
		var heel_shift=0.
		for point in points:
			var v=point/p.original_scale
			if v.y>=.69 and v.y<=1.16 and absf(v.x)>.20:
				arm_count+=1
				for d in edits:max_shift=maxf(max_shift,A.shape(v,d).distance_to(v))
			if v.y<.16:
				foot_count+=1
				var delta=A.shape(v,high)-A.shape(v,low)
				width_change=maxf(width_change,Vector2(delta.x,delta.y).length())
				if v.z<=.04:heel_shift=maxf(heel_shift,delta.length())
				span=maxf(span,delta.z)
		var note=model+" "+level
		expect(arm_count>0 and max_shift<.000001,"Stable hands and forearms "+note)
		expect(foot_count>0 and width_change<.000001 and heel_shift<.000001,"Foot width, height and heel fixed "+note)
		expect(is_equal_approx(span,.07),"Toe reach "+note)
		var mat=p.detail_meshes[level].surface_get_material(0)
		expect(mat.get_shader_parameter("strands")==A.BodyHair.sheet(),"One shared hair tile "+note)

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
	var legacy=A.preset()
	legacy.name="Legacy"
	for key in A.REGIONS+["chest","butt","hands","feet","hairstyle"]:legacy.erase(key)
	expect(A.valid(legacy) and legacy.hairstyle=="Original" and legacy.chest==0,"Legacy defaults")
	expect(A.SKINS.size()==10,"Pale swatches")
	w.roll()
	var p=w.preview
	for model in ["mara","leo"]:
		w.load_design(A.preset(model))
		check_proportions(p,model)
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
		for key in ["build","muscle","chest","butt","hands","feet"]+A.REGIONS:
			w.inputs[key][0].value=2.
			expect(is_equal_approx(w.d[key],A.maximum(key)),"Slider maximum "+key)
		for i in range(1,A.Cuts.STYLES.size()):
			w.hairstyle.select(i)
			w.hairstyle.item_selected.emit(i)
			expect(w.d.hairstyle==A.Cuts.STYLES[i],"Cut selection")
			for level in p.detail_meshes:
				var m=p.detail_meshes[level]
				expect(m.surface_get_array_index_len(0)<p.templates[level].surface_get_array_index_len(0),"Old locks removed")
				for key in A.REGIONS:
					expect(m.surface_get_material(0).get_shader_parameter(key)==1.,"Density "+key)
				expect(m.get_surface_count()==(2 if w.d.hairstyle=="Shaved" else 3),level+" "+w.d.hairstyle)
				if m.get_surface_count()==3:
					var a=m.surface_get_arrays(2)
					expect(a[Mesh.ARRAY_BONES][0]==p.rig.find_bone("head") and a[Mesh.ARRAY_WEIGHTS][0]==1.,"Head binding")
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
		if model=="leo":
			w.remove_stamp()
			w.local_folder="user://tattoo-test-"+str(Time.get_ticks_usec())
			var art=ui.library.path_join("characters/tattoos")
			var count=w.designs.item_count
			expect(count>=8,"Two colour stamps")
			w.begin_png(art.path_join("Hibiscus.png"))
			w.png_choice.confirmed.emit()
			w.pick_input(b)
			expect(w.d.tattoos[0].has("png") and w.custom_stamp.is_empty(),"One placement")
			expect(w.designs.item_count==count and not DirAccess.dir_exists_absolute(w.local_folder),"No permanent copy")
			w.edit_stamp()
			w.inputs.angle[0].value=70
			w.pick_input(b)
			expect(w.d.tattoos[0].angle==70 and w.d.tattoos[0].has("png"),"Edit embedded image")
			w.begin_png(art.path_join("Sunset Wave.png"))
			w.png_choice.custom_action.emit("keep")
			p.view(0.)
			b.position=p.camera.unproject_position(Vector3(.07,1.37,.12)*p.spec.scale)
			w.pick_input(b)
			var saved=w.local_folder.path_join("Sunset Wave.png")
			expect(FileAccess.file_exists(saved) and w.d.tattoos.size()==2,"Persistent copy")
			expect(w.d.tattoos[1].png==A.PNG.read(saved).png,"Read back PNG")
			w.select_stamp(0)
			w.designs.clear()
			for name in A.STAMPS:w.designs.add_item(name)
			w.load_pngs(w.local_folder)
			expect(w.designs.item_count==7 and w.designs.get_item_metadata(6).png==w.d.tattoos[1].png,"Reopen local folder")
			DirAccess.remove_absolute(saved)
			DirAccess.remove_absolute(w.local_folder)
			var opaque=Image.create(64,32,false,Image.FORMAT_RGBA8)
			expect(A.PNG.decode(opaque.save_png_to_buffer(),256)==null,"Empty PNG")
			opaque.fill(Color.RED)
			expect(A.PNG.decode(opaque.save_png_to_buffer(),256)==null,"Opaque PNG")
		w.tabs.current_tab=0
	var old=ui.library
	ui.library=ProjectSettings.globalize_path("user://designer-test-"+str(Time.get_ticks_usec()))
	w.title.text="Studio test"
	w.save()
	var file=w.last_saved
	w.save()
	expect(file!=w.last_saved and ui.saved_people.size()==2,"Save as distinct copies")
	expect(ui.saved_people[0].tattoos==JSON.parse_string(JSON.stringify(w.d.tattoos)) and ui.saved_people[0].hairstyle=="Curls","Tattoo round trip")
	DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(w.last_saved)
	for path in ["/characters/collection","/characters",""]:DirAccess.remove_absolute(ui.library+path)
	ui.library=old
	w.use_selected()
	ui._seek(15)
	expect(ui.body.selected>=2 and ui.stage.spec.id=="leo","Load saved design on timeline")
	expect(ui.stage.body_mesh.mesh.surface_get_material(0).get_shader_parameter("count")==2,"Tattoo retained on walk")
	var mat=ui.stage.body_mesh.mesh.surface_get_material(0)
	expect(mat.get_shader_parameter("pictures").get_width()==512 and mat.get_shader_parameter("columns")==2.,"Both PNGs on walk")
	ui.queue_free()
	await process_frame
	print("Designer failures ",failures)
	quit(int(failures>0))
