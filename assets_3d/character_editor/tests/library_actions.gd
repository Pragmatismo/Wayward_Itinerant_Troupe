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
				verify(slots.size()==(2 if v.contains("for two") else 6 if v.contains("for six") else 4),"bar seats")
				verify(Graph.blocked(d.actions.sit,"Bare",{},false)!="","bare table")
			for model in [0,1]:
				w.scene.models[w.scene.role]=model
				if d.asset=="massage_couch":w.scene.models.therapist=1-model
				for id in d.actions:
					w.select_track("actions",id)
					for t in [0,ui.clip.frames*.5,ui.clip.frames-1]:
						ui._seek(t)
						verify(ui.stage.rig.get_bone_global_pose(2).is_finite(),file+" "+id)
						previews+=1
					if d.asset in ["air_hockey","ruby_rush","lucky_tide","citrus_club","coin_pusher","arcade_redline"]:
						for role in d.roles:
							var actor=ui.stage if role=="guest" else w.scene.partners[role]
							var worst=0.
							for target in d.actions[id].contacts[role].R:
								if target[4]!=1:continue
								ui._seek(target[0])
								var rig=actor.rig
								var touch=rig.to_global(ui.stage.Attach.joint(rig,"fingers_R").origin)
								worst=maxf(worst,touch.distance_to(Vector3(target[1],target[2],target[3])))
							verify(worst<.05,d.asset+" "+role+" hand contact "+str(worst))
					if d.asset=="massage_couch" and id in ["knead","percussion","glide","spirals","compress","fan"]:
						var worst=0.
						for side in ["L","R"]:
							for target in d.actions[id].contacts.therapist[side]:
								if target[4]!=1:continue
								ui._seek(target[0])
								var rig=w.scene.partners.therapist.rig
								var touch=rig.to_global(ui.stage.Attach.joint(rig,"fingers_"+side).origin)
								worst=maxf(worst,touch.distance_to(Vector3(target[1],target[2],target[3])))
						verify(worst<.08,id+" therapist reach "+str(worst))
					if d.asset=="tennis_net":
						var partner=w.scene.partners.partner
						var ball=ui.stage.items[1]
						for hitter in [ui.stage,partner]:
							ui._seek(0 if hitter==ui.stage else (ui.clip.frames-1)*.5)
							var strings=hitter.items[0].to_global(Vector3(0,.015,-.168))
							var center=ball.to_global(Vector3(0,.0335,0))
							verify(strings.distance_to(center)<.06,id+" racket contact")
						ui._seek((ui.clip.frames-1)*.25)
						verify(ball.global_position.y>1.08 and absf(ball.global_position.z)<.04,id+" clears net")
					if d.asset=="golf_hole" and id=="putt":
						var tee=-.59 if v.begins_with("04") else 0.
						ui._seek(36)
						var origin=ui.stage.items[1].global_position
						verify(origin.distance_to(Vector3(tee,.115,2.32))<.01,v+" tee")
						verify(origin.distance_to(ui.stage.items[0].global_position)<.06,v+" putter strike")
						ui._seek(137)
						verify(ui.stage.items[1].global_position.distance_to(Vector3(-tee,.05,-2.3))<.02,v+" cup")
					if d.asset=="dumbbell_rack":
						for frame in [24,74,101,160]:
							ui._seek(frame)
							for side in ["L","R"]:
								var name="left_weight" if side=="L" else "right_weight"
								var grip=w.scene.parts[name].to_global(w.scene.pivots[name])
								var hand=ui.stage.rig.to_global(ui.stage.Attach.joint(ui.stage.rig,"hand_"+side).origin)
								verify(hand.distance_to(grip)<.15,id+" grip "+side+" "+str(frame)+" "+str(hand.distance_to(grip)))
					if d.asset in ["pool_table","pool_table_large"]:
						var radius=.026 if d.asset=="pool_table" else .0285
						for turn in [0,1]:
							ui._seek(68+120*turn)
							var player=ui.stage if turn==0 else w.scene.partners.partner
							var tip=player.items[0].to_global(Vector3(.731,.016,0))
							var ball=ui.stage.items[1].to_global(Vector3(0,radius,0))
							verify(absf(tip.distance_to(ball)-radius)<.005,file+" cue meets ball")
					if d.asset.begins_with("shower_"):
						ui._seek(40 if id=="enter" else 3)
						verify(is_instance_valid(w.scene.spray) and w.scene.spray.visible,file+" spray during wash")
						if id=="leave":
							ui._seek(ui.clip.frames-1)
							verify(not w.scene.spray.visible,file+" water turns off")
					if d.asset in ["microwave","small_fridge"]:
						ui._seek(55)
						verify(absf(w.scene.parts.door.rotation.y)>1.5,file+" door opens")
						ui._seek(ui.clip.frames-1)
						verify(w.scene.parts.door.transform.is_equal_approx(Transform3D.IDENTITY),file+" door closes")
					if d.asset=="activity_sunbathe" and id in ["turn_over","turn_back","flutter"]:
						for t in [0,ui.clip.frames*.5,ui.clip.frames-1]:
							ui._seek(t)
							var hem=ui.stage.items[0].position
							var shift=ui.stage.origin.position
							verify(absf(hem.y+shift.y)<.0001 and ui.stage.hem_height(hem,shift)<.0001,"Flat towel through "+id)
					if d.asset in ["pool_table","pool_table_large","microwave","small_fridge","bar_optics","four_hob_range"]:
						for j in ui.clip.get("props",[]).size():
							var prop=ui.clip.props[j]
							for row in prop["keys"]:
								if row[8]!=1:continue
								ui._seek(row[0])
								var grip=ui.stage.items[j].global_transform*ui.stage.Attach.transform_of(prop.grip_R)
								var hand=ui.stage.rig.to_global(ui.stage.Attach.socket(ui.stage.rig,"hand_R",ui.stage.spec.scale).origin)
								verify(hand.distance_to(grip.origin)<.06,file+" "+v+" grip at "+str(row[0]))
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
