extends SceneTree
## Exercise the actual studio, including variant changes, preview IK and named parts.
const Graph=preload("res://interactions.gd")
const Studio=preload("res://studio.tscn")
var failures=0

func verify(ok,what):
	if not ok:
		failures+=1
		push_error(what)

func _initialize():
	run.call_deferred()

func run():
	var ui=Studio.instantiate()
	root.add_child(ui)
	await process_frame
	ui._pause()
	var w=ui.interactions
	var docs=0
	var actions=0
	var previews=0
	for file in DirAccess.get_files_at(Graph.root+"/default/object"):
		if not file.ends_with(".caj"):continue
		var path=Graph.resolve([],"object",file.get_basename())
		var d=JSON.parse_string(FileAccess.get_file_as_string(path))
		var problem=Graph.validate(d)
		verify(not problem,file+" "+problem)
		if problem:continue
		docs+=1
		actions+=d.actions.size()
		w.open(d,path)
		for v in Graph.objects[d.asset].variants:
			if not d.variants.get(v,{}).get("enabled",true):continue
			w.change_variant(v)
			var slots=Graph.slots_for(d,v)
			verify(w.slot.item_count==slots.size(),file+" point count")
			w.scene.slot=slots.keys()[-1]
			if d.asset=="bar_table":
				verify(slots.size()=={"Round for two":2,"Square for four":4,"Rectangle for six":6}[v],"bar seats")
				verify(Graph.blocked(d.actions.sit,"Bare",{},false)!="","bare table")
			for model in [0,1]:
				w.scene.models[w.scene.role]=model
				for id in d.actions:
					w.select_track("actions",id)
					for t in [0,ui.clip.frames*.5,ui.clip.frames-1]:
						ui._seek(t)
						verify(ui.stage.rig.get_bone_global_pose(2).is_finite(),file+" "+id)
						previews+=1
					if d.asset=="weight_bench" and id=="press":
						ui._seek(61)
						var tr=w.scene.parts.barbell.transform
						var center=tr*Vector3(0,1.105,-.466)
						verify(absf(center.y-.785)<.002,"press travel")
						for side in ["L","R"]:
							var wrist=ui.stage.rig.to_global(ui.stage.Attach.joint(ui.stage.rig,"hand_"+side).origin)
							var aim=center+Vector3.RIGHT*(.312 if side=="L" else -.312)
							verify(wrist.distance_to(aim)<.145,"press contact "+side+" "+str(wrist.distance_to(aim)))
			await process_frame
		ui.back_to_walk()
	print("Default graphs ",docs," actions ",actions," sampled poses ",previews," failures ",failures)
	quit(int(failures>0))
