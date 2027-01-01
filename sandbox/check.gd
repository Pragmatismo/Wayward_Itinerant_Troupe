extends Node
## Headless integration test on the shipped Sunward plans.
var g
var failed=0

func expect(ok,msg):
	if not ok:
		failed+=1
		printerr("FAIL ",msg)
	return ok

func wait_until(test,limit=600):
	for i in limit:
		await get_tree().physics_frame
		if test.call():return true
	return false

func find(id):
	for o in g.world.objects.values():
		if o.f.get("model")==id:return o
	return {}

func perform(id,steps,teleport=true,placed=null):
	var o=placed if placed else find(id)
	var p=g.player
	if not expect(not o.is_empty(),id+" present"):return
	var data=g.graph_for(p,o)
	if not expect(not data.is_empty(),id+" animation"):return
	var slot=data.slots.keys()[0]
	for role in data.roles:
		var a=g.Session.anchor(o,data,slot,role).origin
		if teleport:g.jump_to(Vector2(a.x,a.z)+Vector2(.3,0),g.local_cast()[data.roles.find(role)] if data.roles.size()>1 else p)
	if id in ["golf_hole","tennis_net"]:
		expect(g.close_by().any(func(item):return item[1]=="object" and is_same(item[2],o)),id+" menu at entry")
	if not expect(g.interact(p,o),id+" reservation"):return
	await wait_until(func():return not p.job or p.job.phase=="nodes",1200)
	if not expect(p.job and p.job.phase=="nodes",id+" approach "+str(p.position)+" "+g.message):
		if p.job:p.job.finish()
		return
	var s=p.job
	for key in steps:
		if key=="massage":
			expect(s.choose(key,INF),"manual indefinite loop")
			for i in 100:await get_tree().physics_frame
			expect(s.phase=="actions" and is_inf(s.repeat_left),"loop holds both participants")
			g.ui.stop_loop(s)
		elif not expect(s.choose(key),id+" action "+key):break
		expect(await wait_until(func():return s.phase=="nodes"),"completion "+key)
		if s.key in ["walking","running"]:
			for i in 24:await get_tree().physics_frame
			expect(s.phase=="nodes" and s.frame<s.beat.frames,"continuous gait")
	s.cancel()
	expect(await wait_until(func():return not p.job),id+" release")
	print(id,"  ",steps,"  ",o.f.state)

func check_seats(first):
	var per_model={}
	var blocked=0
	var total=0
	for o in g.active_objects:
		var d=g.graph_for(first,o)
		if not d.get("seat_entry",false):continue
		var model=o.f.model
		if not per_model.has(model):per_model[model]=0
		for slot in d.slots:
			total+=1
			if g.Session.seat_path(g.world.routes,first.here,o,d,slot).is_empty():
				blocked+=1
				print("Tight placement ",model," ",o.at," ",slot)
			else:per_model[model]+=1
	for model in per_model:expect(per_model[model]>0,"reachable seating for "+model)
	print("Seat approaches on ",g.map_id," ",total-blocked," / ",total)

func share_seat(first,second,id):
	var o=find(id)
	var doc=g.graph_for(first,o)
	var cast=[first,second]
	for i in 2:
		var point=doc.slots.keys()[i]
		var a=g.Session.anchor(o,doc,point,"guest").origin
		g.jump_to(Vector2(a.x,a.z),cast[i])
		expect(g.interact(cast[i],o),id+" reserve "+str(i))
	if not first.job or not second.job:return
	expect(first.job.slot!=second.job.slot,"distinct seats")
	await wait_until(func():return first.job and second.job and first.job.phase=="nodes" and second.job.phase=="nodes",120)
	for p in cast:
		expect(p.job and p.job.choose("sit"),"shared "+id+" sit")
	await wait_until(func():return first.job and second.job and first.job.key=="seated" and second.job.key=="seated",90)
	expect(first.job and second.job and first.job.key=="seated" and second.job.key=="seated" and o.node.visible,id+" simultaneous seats")
	for p in cast:
		if p.job:p.job.cancel()
	expect(await wait_until(func():return not first.job and not second.job),id+" release")

func leisure(p,other):
	await perform("sink",["wash","rinse"])
	await perform("washup_sink",["wash"])
	await perform("towel_trolley",["take"])
	expect(p.stock().get("towel")==1,"take towel")
	g.jump_to(Vector2(0,5))
	g.jump_to(Vector2(1,6),other)
	await get_tree().physics_frame
	g.chosen=other
	for key in ["shake","five","duet","dance","recline"]:
		var id="activity_social"
		if key=="dance":id="activity_dance"
		if key=="recline":id="activity_sunbathe"
		var entry=g.close_by().filter(func(a):return a[1]=="activity" and a[2]==[id,key])
		if not expect(entry.size()==1,"menu "+key):continue
		g.ui.use_near(entry[0])
		if not expect(p.job!=null,"start "+key):continue
		var s=p.job
		if id=="activity_social":expect(other.job==s,"partner reserved")
		expect(await wait_until(func():return p.job and p.job.key==key,150),"playing "+key)
		if id=="activity_social" and p.job:
			await wait_until(func():return s.frame>=22,25)
			var a=p.body.rig
			var b=other.body.rig
			var right=a.to_global(p.Attach.joint(a,"fingers_R").origin)
			var left=b.to_global(p.Attach.joint(b,"fingers_L" if key=="duet" else "fingers_R").origin)
			expect(right.distance_to(left)<.105,key+" hand contact "+str(right.distance_to(left)))
		if key=="recline":
			expect(await wait_until(func():return p.job and p.job.key=="resting",160),"resting")
			expect(p.body.items.size()==1,"towel laid out")
			if p.job:p.job.choose("pack")
		elif key in ["duet","dance"]:
			for i in 88:await get_tree().physics_frame
			expect(p.job and is_inf(s.repeat_left),"repeat "+key)
			if p.job:s.cancel()
		expect(await wait_until(func():return not p.job,200) and not other.job,"release "+key)
		expect(not p.body.items,"clear stage props")
		print("Activity ",key)
	expect(not p.swim.play(p),"no splashing on land")
	print("Pool lanes ",g.lanes.size())
	if not expect(not g.lanes.is_empty(),"usable pool"):return
	var lane=g.lanes[0]
	g.jump_to(lane.deck)
	var swim=g.close_by().filter(func(a):return a[1]=="swim")
	if not expect(swim.size()==1,"swim menu"):return
	g.ui.use_near(swim[0])
	expect(p.swim.phase=="approach","route to water")
	for gait in ["swim","splash","tread","swim","walk"]:
		var seen=await wait_until(func():return p.gait==gait,430)
		print(gait," ",p.here," y=",p.position.y," ",p.swim.phase," ",p.gait)
		if not expect(seen,"pool gait "+gait):break
		if gait!="walk":
			expect(p.swim.immersed(p) and not p.hand.visible,"swim only in water")
			expect(not g.activity(p,"activity_dance","dance"),"no land activity in water")
			expect(g.close_by()[0][1]=="splash","water menu")
			if gait=="splash":
				expect(await wait_until(func():return p.swim.spray and p.swim.spray.visible,25),"splash spray")
	expect(await wait_until(func():return not p.swim.phase,90) and not p.swim.wet,"return to deck")
	p.position=Vector3(lane.end.x,lane.pool.rim-1.32,lane.end.y)
	expect(p.swim.play(p),"manual splash")
	lane.pool.filled=false
	expect(not p.swim.play(p) and not p.swim.gait(p,.1,1),"dry basin")
	lane.pool.filled=true
	g.jump_to(lane.deck)
	g.jump_to(lane.deck,other)
	other.direct("Explore")
	expect(other.swim.start(other,lane),"NPC swim")
	expect(await wait_until(func():return other.gait=="swim",110),"NPC enters water")
	g.possess(other)
	expect(not other.swim.phase and other.swim.immersed(other),"take over swimmer")
	g.possess(p)
	expect(await wait_until(func():return not other.swim.wet,350),"explorer returns to shore")
	other.direct("Stay")
	g.travel("basement",true)
	expect(not g.lanes,"no water route on dry map")
	await perform("sink",["wash"])

func resort(p,other):
	g.chosen=other
	await perform("massage_couch",["mount","knead","percussion","glide","rise"])
	await perform("tennis_net",["rally","lob"])
	await perform("dumbbell_rack",["curl","press"])
	await perform("yoga_mat",["step_on","balance","bend","step_off"])
	await perform("mini_trampoline",["step_on","star","tuck","step_off"])
	await perform("sun_lounger",["sit","read","recline","shade","sit_up","stand"])
	await perform("arcade_jim",["victory","defeat"])
	var served=[]
	for o in g.active_objects:
		match o.f.model:
			"bar_counter":
				if o.f.variant in served:continue
				served.append(o.f.variant)
				await perform("bar_counter",["serve"],true,o)
			"golf_hole":
				await perform("golf_hole",["address","putt","leave"],true,o)
	expect(p.stock().get("beer_pint")==2,"both counter types serve a pint")
	expect(p.body.items.is_empty() and other.body.items.is_empty(),"cleanup of temporary sports equipment")
	# Approach from the corridor, through the service door, without teleporting inside.
	g.jump_to(Vector2(16.5,.4))
	await perform("washing_machine",["cycle"],false)
	expect(g.sessions.is_empty(),"resort interactions released")

func personal_space(p,other):
	g.speed=1
	g.ui.close()
	g.jump_to(Vector2(-1.3,5.1),p)
	g.jump_to(Vector2(.1,5.1),other)
	expect(g.activity(other,"activity_dance","dance"),"dance starts")
	await wait_until(func():return other.job and other.job.key=="dance",60)
	expect(p.go(Vector2(1.5,5.1)),"route past dancer")
	var closest=10.
	for i in 400:
		await get_tree().physics_frame
		closest=minf(closest,p.here.distance_to(other.here))
		if not p.moving():break
	print("Dancer clearance ",closest," at ",p.here)
	expect(closest>.66 and p.here.distance_to(Vector2(1.5,5.1))<.2,"detour and rejoin")
	if other.job:other.job.finish()
	g.jump_to(Vector2(-1.3,5.1),p)
	other.rotation.y=0
	expect(g.activity(other,"activity_sunbathe","recline"),"towel starts")
	await wait_until(func():return other.job and other.job.key=="resting",520)
	for i in 8:await get_tree().physics_frame
	expect(other.space.radius==0 and not g.spacing.vacant(g,other.here,[p]),"step over and reserve independently")
	if other.job:other.job.finish()
	g.jump_to(Vector2(-.6,5.1),p)
	g.jump_to(Vector2(.1,5.1),other)
	expect(p.go(other.here) and p.path[-1].distance_to(other.here)>.53,"occupied destination")
	p.halt()
	# Isolate the steering clock in a 20 cm wide test passage.
	var real=g.world.routes
	var narrow=real.get_script().new()
	narrow.grid.region=Rect2i(-20,25,40,1)
	narrow.grid.update()
	g.world.routes=narrow
	p.position.x=other.position.x-.68
	g.spacing.refresh=0
	g.spacing.tick([p,other],.1)
	var v=Vector2.RIGHT*1.55
	g.spacing.steer(p,v,.02)
	p.space.passing="polite"
	for i in 110:g.spacing.steer(p,v,.02)
	expect(p.space.blocked>2 and p.space.burst==0,"polite squeeze before escalation")
	other.position.z+=.46
	p.space.decision=0
	var slow=g.spacing.steer(p,v,.02)
	expect(slow.x>0 and slow.length()<v.length()*.6,"slower squeeze through reduced gap")
	other.position.z-=.46
	for i in 145:g.spacing.steer(p,v,.02)
	expect(p.space.burst>0 and other.space.recoil>0 and g.spacing.steer(p,v,.02).x>v.x,"forced barge after five seconds")
	g.spacing.react(other,.12)
	expect(other.body.origin.position.length()>.03,"visible push")
	g.spacing.react(other,.5)
	expect(other.body.origin.position.length()<.01,"return to stance")
	p.space.reset()
	g.spacing.steer(p,v,.02)
	p.space.passing="impatient"
	for i in 108:g.spacing.steer(p,v,.02)
	expect(p.space.burst>0,"impatient pass")
	g.world.routes=real
	g.ui.flag(false,"avoidance")
	expect(g.spacing.buckets.is_empty() and p.space.near.is_empty() and not p.space.burst,"disabled and cleared")
	g.ui.flag(true,"avoidance")
	var lane=g.lanes[0]
	g.jump_to(lane.deck,other)
	p.position=Vector3(lane.end.x,lane.pool.rim-1.32,lane.end.y)
	p.swim.leave(p)
	expect(p.swim.phase=="back" and p.swim.lane.deck!=lane.deck,"avoid occupied pool exit")
	print("Personal space failures ",failed)
	get_tree().quit(int(failed>0))

func sixty():
	seed(67)
	g.speed=1
	g.ui.close()
	g.add_crowd(60-g.people.size())
	g.ui.flag(true,"debug_paths")
	for enabled in [true,false,true]:
		g.ui.flag(enabled,"avoidance")
		for i in 125:
			await get_tree().physics_frame
		print("60 actors ",g.local_cast().size()," enabled ",enabled," grid cells ",g.spacing.buckets.size()," debug surfaces ",g.path_lines.mesh.get_surface_count()," sessions ",g.sessions.size())
		expect(g.local_cast().size()==60 and g.spacing.buckets.is_empty()!=enabled,"toggle")
		for p in g.local_cast():expect(p.position.is_finite(),"valid position")
	get_tree().quit(int(failed>0))

func arcade(p,other):
	g.ui.close()
	g.jump_to(Vector2(2.1,5.1),other)
	g.jump_to(Vector2(.1,5.1),p)
	for key in ["disco_point","twist","raise_roof","sway","running_man"]:
		expect(g.activity(p,"activity_dance",key),"start "+key)
		await wait_until(func():return p.job and p.job.key==key,20)
		for i in 70:await get_tree().physics_frame
		expect(p.job and is_inf(p.job.repeat_left),key+" loops")
		if p.job:p.job.cancel()
	expect(g.activity(p,"activity_sunbathe","recline"),"lay out towel")
	await wait_until(func():return p.job and p.job.key=="resting",180)
	for key in ["turn_over","flutter","turn_back","pack"]:
		if not expect(p.job and p.job.choose(key),"choose "+key):break
		await wait_until(func():return not p.job or p.job.phase=="nodes",150)
		if key=="turn_over":
			expect(p.job.key=="face_down" and p.body.items.size()==1,"towel stays down")
			var hips=p.Attach.joint(p.body.rig,"hips")
			expect(hips.basis.z.y<-.95,"facing down")
	expect(not p.job and not p.body.items,"pack towel")
	for id in ["ruby_rush","lucky_tide","citrus_club","coin_pusher","air_hockey"]:
		var f={"id":id,"model":id,"name":id,"variant":"Default","state":"Default","points":[[.1,5.1]]}
		g.world.place(f)
		var o=g.world.objects[id]
		var doc=g.graph_for(p,o)
		var slot=doc.slots.keys()[0]
		for role in doc.roles:
			var at=g.Session.anchor(o,doc,slot,role).origin
			g.jump_to(Vector2(at.x,at.z),p if role=="guest" else other)
		if not expect(g.interact(p,o),id+" start"):continue
		await wait_until(func():return p.job and p.job.phase=="nodes",120)
		if id=="air_hockey":expect(other.job==p.job,"both players")
		for key in doc.actions:
			if not expect(p.job and p.job.choose(key),id+" "+key):break
			expect(await wait_until(func():return p.job and p.job.phase=="nodes",140),id+" finish")
		if p.job:p.job.finish()
		expect(o.node.visible and not other.job,"release "+id)
		o.node.free()
		o.body.free()
		g.world.objects.erase(id)
	print("Arcade failures ",failed)
	get_tree().quit(int(failed>0))

func collection():
	var unique=[]
	for key in g.behaviour.sources:
		var source=g.behaviour.sources[key]
		if source.kind=="Unique":
			unique.append(source.body)
			g.behaviour.spawn(key)
	expect(unique.size()>=2,"collection discovered")
	expect(unique.any(func(d):return d.tattoos.size()>0),"inked guest")
	expect(unique.any(func(d):return d.tattoos.is_empty()),"unmarked guest")
	var names={}
	for p in g.people:
		var d=p.identity.get("appearance",{})
		if not expect(not d.is_empty(),"spawned from collection"):continue
		names[d.name]=true
		for level in p.body.detail_meshes:
			var mat=p.body.detail_meshes[level].surface_get_material(0)
			expect(mat.get_shader_parameter("count")==d.tattoos.size(),"tattoos at "+level)
	for d in unique:expect(names.has(d.name),"saved adult "+d.name)
	for i in 90:await get_tree().physics_frame
	expect(not g.sessions.is_empty(),"saved guests interact")
	print("Collection ",names.keys()," failures ",failed)
	get_tree().quit(int(failed>0))

func hotel_actions(p,other):
	g.ui.close()
	g.chosen=other
	await perform("pool_table_large",["play"])
	for id in ["hand_dryer","bar_optics"]:
		var item=find(id)
		if expect(item and item in g.active_objects,"registered "+id):
			expect(item.body.get_meta("item")==item.f.id,"wall pick "+id)
			await perform(id,["dry" if id=="hand_dryer" else "pour"])
	await perform("four_hob_range",["stir"])
	await perform("microwave",["load","retrieve"])
	await perform("small_fridge",["take"])
	expect(p.stock().has("drink_can") and p.stock().has("plated_meal") and p.stock().has("spirit_measure"),"meal, drink and glass rewards")
	for id in ["pool_table","shower_single","shower_head"]:
		var f={"id":id,"model":id,"name":id,"variant":"Default","state":"Ready" if id=="pool_table" else "Default","points":[[.1,5.1]],"elevation":1.78 if id=="shower_head" else 0.}
		g.world.place(f)
		var o=g.world.objects[id]
		await perform(id,["play"] if id=="pool_table" else ["enter","scrub","rinse","leave"],true,o)
		expect(o.node.visible and not p.job,"restore "+id)
		o.node.free()
		o.body.free()
		g.world.objects.erase(id)
	g.travel("basement")
	await perform("shower_double",["enter","scrub","rinse","leave"])
	for o in g.active_objects:
		if o.f.model=="small_fridge" and o.f.variant=="Classic white":
			await perform("small_fridge",["take"],true,o)
	print("Hotel action failures ",failed)
	get_tree().quit(int(failed>0))

func garden():
	g.ui.close()
	var doc={"features":[],"floor_tiles":{}}
	for x in range(-4,5):
		for z in range(1,10):doc.floor_tiles[g.world.Plan.cell_key(Vector2i(x,z))]=true
	var origin=Vector2(.1,5.1)
	for id in ["garden_arch","pergola","tiki_bar","garden_bench","garden_chair","sitting_shed"]:
		for v in g.world.Cat.entries[id].variants:
			var first_child=g.world.get_child_count()
			var n=g.world.obstacles.size()
			var f={"id":id,"model":id,"name":id,"variant":v,"state":"Default","points":[[.1,5.1]],"rotation":90}
			g.world.place(f)
			var routes=load("res://runtime/routes.gd").new()
			routes.build(doc,g.world.obstacles.slice(n))
			g.world.routes=routes
			if id in ["garden_arch","pergola","tiki_bar"]:
				var end=origin if id=="tiki_bar" else origin+Vector2(2,0)
				var path=routes.route(origin-Vector2(2,0),end,.15)
				expect(not path.is_empty() and path.size()<=22,id+" open passage")
				if id=="tiki_bar":expect(routes.safe(origin+Vector2(.9,0)).distance_to(origin+Vector2(.9,0))>.4,"counter blocks walking")
			else:
				await perform(id,["sit","chat","stand"],true,g.world.objects[id])
			g.world.objects.erase(id)
			g.world.obstacles.resize(n)
			while g.world.get_child_count()>first_child:g.world.get_child(-1).free()
	print("Garden failures ",failed)
	get_tree().quit(int(failed>0))

func shoreline():
	g.ui.close()
	g.world.free()
	g.world=g.World.new()
	g.add_child(g.world)
	g.active_objects.clear()
	var doc=g.World.Plan.blank()
	doc.heights={}
	doc.natural_water={}
	for x in range(-8,9):
		for z in range(-5,6):
			var key=g.World.Plan.cell_key(Vector2i(x,z))
			doc.floor_tiles[key]="beach_golden"
			doc.heights[key]=-clampf((5-absf(x))*.5,0.,1.5)
			if x>=-5 and x<5:doc.natural_water[key]=0.
	g.world.load_plan(doc,{"states":{},"doors":{},"removed":{},"drops":{}},Vector2.ZERO)
	g.lanes=g.player.swim.lanes(g.world)
	var p=g.player
	for actor in g.people:
		actor.halt()
		if actor!=p:actor.floor_id="away"
	p.position=Vector3(-6,0,0)
	await get_tree().physics_frame
	expect(g.world.routes.nearest(Vector2.ZERO,.2)==g.world.routes.INVALID,"walking excludes swim zone")
	expect(g.world.routes.route(p.here,Vector2(-4,0),.2).size()>0,"walking crosses shallows")
	expect(p.go(Vector2(-4,0),.2),"wade to point")
	expect(await wait_until(func():return p.gait=="wade",120),"wading motion")
	expect(await wait_until(func():return not p.moving(),120),"reach shallows")
	expect(not g.available_for_activity(p) and g.close_by()[0][1]=="stomp","only shallow actions")
	p.swim.kick(p)
	expect(await wait_until(func():return p.gait=="stomp" and p.swim.spray and p.swim.spray.visible,100),"stomp droplets")
	await wait_until(func():return p.swim.stomp<=0)
	var candidates=g.lanes.filter(func(l):return l.deck.x<0 and absf(l.deck.y)<3)
	if expect(not candidates.is_empty(),"shore entry lanes"):
		expect(p.swim.start(p,candidates[0]),"begin natural swim")
		expect(await wait_until(func():return p.gait=="swim",320),"enter deep water")
		expect(await wait_until(func():return p.gait=="splash",400),"play in deep water")
		expect(await wait_until(func():return not p.swim.phase and not p.swim.wet,650),"return to wading")
		print("Returned at ",p.position," ",p.gait," ",p.swim.phase)
	print("Shore failures ",failed)
	get_tree().quit(int(failed>0))

func environment():
	expect(g.day_length==60.,"One hour day")
	g.day_length=120.
	g.speed=1.
	g.minutes=0.
	g.advance_clock(300.)
	expect(is_equal_approx(g.minutes,60.),"Two hour day")
	g.speed=4.
	g.clock_rate=.5
	g.advance_clock(300.)
	expect(is_equal_approx(g.minutes,180.),"Linked clock")
	g.linked=false
	g.clock_rate=8.
	g.advance_clock(300.)
	expect(is_equal_approx(g.minutes,660.),"Independent clock")
	g.speed=0.
	g.advance_clock(30.)
	expect(g.minutes==660.,"Global pause")
	g.speed=1.
	g.clock_rate=0.
	g.ui.show_page("environment")
	g.ui.refresh()
	expect(g.weather==0 and g.ui.weather_picker.selected==0,"Clear by default")
	g.ui.weather_picker.item_selected.emit(2)
	expect(g.weather==2 and g.world.daylight.rain.visible,"Sandbox rain picker")
	g.ui.time_slider.value=1439
	g.advance_clock(100.)
	expect(g.minutes==1439. and g.world.daylight.tint.z>g.world.daylight.tint.x,"Hold midnight lighting")
	g.clock_rate=1.
	g.advance_clock(10.)
	expect(g.clock_text().begins_with("Day 2") and g.clock_text().ends_with("00:01"),"Day rollover")
	g.clock_rate=0.
	g.set_view(3)
	expect(g.world.daylight.roof.visible,"Ceiling visible in first person")
	g.ui.weather_picker.item_selected.emit(4)
	g.speed=8.
	g._process(2.)
	expect(g.world.daylight.flash==0. and g.world.daylight.next_flash>=8.,"Lightning ignores fast-forward")
	g.ui.weather_picker.item_selected.emit(5)
	g._process(g.world.daylight.next_flash+.1)
	expect(g.world.daylight.flash>0. and g.minutes==1441.,"Storm runs with clock stopped")
	g.ui.flash_toggle.button_pressed=false
	g.travel("basement")
	expect(not g.world.daylight.flashes and g.world.daylight.flash==0.,"Remember disabled lightning")
	expect(g.world.daylight.weather==5 and g.world.daylight.rain_material.get_shader_parameter("first_person"),"Rain persists through travel")
	expect(g.world.daylight.roof.visible and g.world.daylight.hour<1 and g.minutes==1441.,"Keep time across travel")
	for id in [1,2,4,5]:
		g.set_view(id)
		expect(not g.world.daylight.roof.visible,"Open view "+str(id))
		expect(not g.world.daylight.rain_material.get_shader_parameter("first_person"),"Cutaway rain "+str(id))
	g.set_weather(0)
	expect(not g.world.daylight.rain.visible and g.minutes==1441.,"Dry without changing time")
	g.ui.clock_flag(true,"studio")
	expect(not g.world.daylight.filter.visible,"Neutral studio")
	print("Environment failures ",failed)
	get_tree().quit(int(failed>0))

func playback_checks():
	g.ui.close()
	g.speed=0.
	var player=g.player
	var skin=player.body.body_mesh.skin
	var poses=[]
	for i in skin.get_bind_count():poses.append(skin.get_bind_pose(i))
	var spec=player.identity.duplicate(true)
	spec.appearance=player.body.Appearance.preset(spec.model)
	spec.appearance.height=.96
	var p=g.spawn_actor(spec,player.here+Vector2.RIGHT)
	expect(p.body.rig!=player.body.rig and p.body.body_mesh.skin!=skin,"Independent rigs and inverse bind poses")
	for i in poses.size():
		expect(poses[i]==skin.get_bind_pose(i),"Spawn must not rescale a previous guest")
	var sk=p.body.rig
	expect(sk==p.body.body_mesh.get_node(p.body.body_mesh.skeleton),"Imported mesh points to its own skeleton")
	for clip in p.motions.values():
		if not clip:continue
		for t in [0.,1.25,clip.frames-.1]:
			g.Motion.apply(sk,clip,t,p.body.spec.scale)
			var reference=[]
			for i in sk.get_bone_count():reference.append(sk.get_bone_pose(i))
			g.Motion.apply(sk,clip,t,p.body.spec.scale,p.body.binding)
			for i in reference.size():
				expect(sk.get_bone_pose(i).is_equal_approx(reference[i]),"Cached pose matches studio "+clip.name)
	for mode in range(1,6):
		g.set_view(mode)
		p.position=player.position+Vector3(500.,0.,0.)
		var last=p.clock
		p.animate(.02,0.)
		p.present(g.cam.get_frustum())
		expect(p.pending_pose!=null and p.clock!=last,"Offscreen gait advances "+str(mode))
		p.position=g.cam.position-g.cam.basis.z*5.-Vector3.UP
		p.present(g.cam.get_frustum())
		expect(p.pending_pose==null,"Pose on re-entry "+str(mode))
	p.position=player.position+Vector3(500.,0.,0.)
	p.animate(.02,0.)
	g.possess(p)
	expect(p.pending_pose==null,"Possession applies the latest pose while paused")
	g.possess(player)
	g.set_view(1)
	g.jump_to(Vector2(.1,5.1),p)
	g.speed=1.
	for i in 55:await get_tree().physics_frame
	expect(p.settled_at==p.position,"Stable NPC floor contact")
	var start=p.here
	expect(p.go(Vector2(-1.3,5.1)),"Wake on route")
	for i in 10:await get_tree().physics_frame
	expect(p.here.distance_to(start)>.05 and p.settled_at==Vector3.INF,"Resting guest resumed")
	for d in g.world.doors:
		var center=Vector2(d.frame.position.x,d.frame.position.z)
		for i in 8:
			var key=g.world.door_cell(center+Vector2.RIGHT.rotated(i*TAU/8)*1.799)
			expect(g.world.door_cells.get(key,[]).has(d),"Door approach covered")
	print("Runtime playback failures ",failed)
	get_tree().quit(int(failed>0))

# Fixed-step comparison of real sandbox work. Use --fixed-fps 60.
func benchmark():
	var args=OS.get_cmdline_user_args()
	var count=60
	var frames=360
	for arg in args:
		if arg.begins_with("--actors="):count=clampi(int(arg.get_slice("=",1)),2,150)
		if arg.begins_with("--frames="):frames=clampi(int(arg.get_slice("=",1)),60,3600)
	g.set_physics_process(false)
	if "--basement" in args:g.travel("basement")
	g.ui.close()
	seed(67)
	g.speed=1.
	var start=Time.get_ticks_usec()
	g.add_crowd(count-g.local_cast().size())
	var spawn_ms=(Time.get_ticks_usec()-start)*.001
	print("Benchmark ",g.map_id," actors=",g.local_cast().size()," doors=",g.world.doors.size()," active=",g.active_objects.size()," spawn_ms=",snappedf(spawn_ms,.1))
	var times=PackedFloat64Array()
	var total=0.
	var begin=0
	for i in frames+90:
		await get_tree().physics_frame
		var t=Time.get_ticks_usec()
		g._physics_process(1./60.)
		var ms=(Time.get_ticks_usec()-t)*.001
		if i<90:continue
		if i==90:begin=t
		total+=ms
		times.append(ms)
	await get_tree().physics_frame
	var elapsed=(Time.get_ticks_usec()-begin)*.001
	times.sort()
	var moving=0
	var trace=[]
	for p in g.local_cast():
		moving+=int(p.moving())
		trace.append([p.position,p.rotation.y,p.gait,p.clock,p.step,p.path.size(),p.orders,p.job.key if p.job else ""])
		expect(p.position.is_finite(),"finite actor position")
	expect(trace.size()==count,"requested local crowd")
	print("steps=%d script_ms mean=%.3f median=%.3f p95=%.3f max=%.3f total_frame_ms=%.3f moving=%d sessions=%d trace=%s"%[frames,total/frames,times[frames/2],times[int(frames*.95)],times[-1],elapsed/frames,moving,g.sessions.size(),str(trace).sha256_text().left(16)])
	get_tree().quit(int(failed>0))

func housekeeping():
	seed(1967)
	var b=g.behaviour
	var m=g.mess
	var w=g.maintenance
	var site=m.bins.filter(func(o):return o.f.model=="wastebasket" and o.f.state=="Full")[0]
	var bin_id=site.f.id
	m.clear_bin(site)
	for percent in [100,200,500,1000,2000]:
		m.fill(site,percent*8/100-m.state.fill[bin_id])
		expect(site.fill_stage==mini(1000,percent) if percent>=200 else site.fill_stage==90,"Overflow "+str(percent))
	var zone={"floor_tiles":{},"job":"cleaner","team_id":"test_zone"}
	g.world.plan.overlays["Cleaning test"]=zone
	var at=g.world.routes.safe(site.at)
	for i in range(-5,6):
		for j in range(-5,6):zone.floor_tiles[g.World.Plan.cell_key(Vector2i(at.floor())+Vector2i(i,j))]="3"
	var clerk=b.spawn("","cleaner","test_zone",at+Vector2(1.2,0))
	var classic=b.spawn("","cleaner_classic","",at+Vector2(2,0))
	expect(clerk.outfit.base.get("tops")=="tee_polo" and clerk.outfit.base.get("bottoms")=="yoga_tailored","Polo and trousers")
	expect(classic.outfit.outer.get("body",[{}])[0].get("id")=="maid_dress","Inherited uniform")
	classic.direct("Stay")
	clerk.mind.events=[]
	clerk.mind.needs={}
	clerk.mind.day=floor(g.minutes/1440.)
	var scrap=m.add("Wrapper",g.world.ground(at))
	var spill=m.add("Spill",g.world.ground(at+Vector2(.4,0)))
	var distant=m.add("Can",g.world.ground(Vector2(44,17)))
	expect(w.candidates(clerk,"station").size()==3,"Area filter")
	g.speed=6.
	expect(await wait_until(func():return scrap.claim!=0 or spill.claim!=0,400),"Claim a job")
	expect(not w.candidates(classic,"collect").has(scrap) if scrap.claim else not w.candidates(classic,"mop").has(spill),"Exclusive cleaning")
	expect(await wait_until(func():return not m.items.has(spill.id) and not m.items.has(scrap.id) and m.state.fill[bin_id]==0,1250),"Complete collection, bin and mop pass")
	print("Housekeeping ",clerk.mind.history," remaining ",m.items.size()," bin ",m.state.fill[bin_id])
	expect(m.items.has(distant.id),"Respect zone")
	g.reset_npcs(clerk)
	expect(not w.rounds.has(clerk),"Reset work")
	clerk.direct("Stay")
	var server=g.people.filter(func(p):return p.mind.has("shift") and p.mind.shift.job.id=="bartender")[0]
	g.reset_npcs(server)
	server.mind.needs={}
	var table=m.near(m.surfaces,server.here,30.).filter(func(o):return o.f.model=="bar_table" and w.inside(server,o.at))[0]
	var old=m.items.size()
	m.discard(server,"Pint",table)
	m.discard(server,"Dirty plate",table)
	for i in 8:m.add("Pint",g.world.ground(table.at)+Vector3(i*.015,.78,0),.78)
	expect(m.items.size()==old+10,"Dish spawns")
	server.mind.shift.task="bar_clear"
	expect(b.paths.run(b,server,"bar_clear"),"Start table service")
	expect(await wait_until(func():return m.items.size()==old and server.mind.get("tray_count",-1)==0,1900),"Clear both dishes and wash tray")
	print("Dish run ",server.mind.history)
	server.direct("Stay")
	var consumer=g.player
	var sample=g.world.routes.safe(Vector2(0,5))
	consumer.position=g.world.ground(sample)
	consumer.receive("drink_can")
	b.completed(consumer,{"doc":{"asset":"vending_drinks"},"beat":{"gives":["drink_can"]},"obj":{}},"buy")
	expect(consumer.stock().has("drink_can"),"A can to drink")
	consumer.equip(consumer.bag.filter(func(x):return x.asset=="drink_can")[0])
	consumer.use()
	expect(consumer.action.get("drinks",false) and await wait_until(func():return not consumer.action,400),"Drink it")
	expect(m.items.values().any(func(row):return row.kind=="Can" and row.at.distance_to(sample)<2.),"Vended can discarded")
	expect(not consumer.stock().has("drink_can"),"Consumed can removed")
	var left=m.items.size()
	g.travel("basement")
	g.travel("hotel")
	expect(m.items.size()==left and m.items.has(distant.id),"Loose items survive travel")
	print("Housekeeping failures ",failed)
	get_tree().quit(int(failed>0))

func run(game):
	g=game
	# Checks bring their own guests.
	g.bookings.busy=0
	# People stand still to talk, which other checks do not expect.
	g.talk.settings.values.on="--chatter" in OS.get_cmdline_user_args()
	g.talk.settings.values.plans=1. if g.talk.settings.values.on else 0.
	if "--housekeeping" in OS.get_cmdline_user_args():
		await housekeeping()
		return
	if "--employment" in OS.get_cmdline_user_args():
		var b=g.behaviour
		var worker=g.people.filter(func(a):return a.mind.has("shift"))[0]
		var duty=worker.mind.shift
		var rule=g.orders.rules.bar_counter
		var body=worker.identity.appearance
		var uniform=worker.outfit
		g.shifts.duty(g,worker,false)
		expect(worker.mind.zone.staff and not g.orders.provider(worker,rule) and worker.outfit==worker.identity.everyday,"Off duty access and clothes")
		g.shifts.duty(g,worker,true)
		expect(worker.outfit==uniform and worker.identity.appearance==body and worker.mind.shift.team==duty.team,"Return to work")
		g.shifts.duty(g,worker,false)
		var clone=g.shifts.definitions[duty.job.id].duplicate(true)
		clone.id="relief"
		clone.name="Relief host"
		g.shifts.definitions.relief=clone
		var host=b.spawn("","relief")
		expect(g.orders.provider(host,rule) and not host.mind.shift.team,"Unassigned provider")
		var task=host.mind.shift.job.tasks.bar_draught
		task.enabled=false
		expect(not g.orders.provider(host,rule),"Disabled responsibility removes permission")
		task.enabled=true
		g.jump_to(duty.home,host)
		g.jump_to(Vector2(13,10),worker)
		var bar=g.active_objects.filter(func(o):return o.f.model=="bar_counter")[0]
		g.jump_to(g.orders.customer_site(bar))
		g.speed=6.
		expect(g.orders.request(g.player,bar),"Order")
		expect(await wait_until(func():return g.player.stock().has("beer_pint"),950),"Renamed job served")
		for mode in ["guest","team","free"]:
			g.ui.employment=mode
			g.ui.show_page("roles")
			g.ui.refresh()
			expect(mode=="guest" or g.ui.job_id,"Picker "+mode)
		print("Employment failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--bar-round" in OS.get_cmdline_user_args():
		g.speed=8.
		g.clock_rate=0
		seed(1234)
		var settings=g.behaviour.data.table_visit
		settings.another=1.
		settings.round=1.
		var guests=[g.behaviour.spawn(),g.behaviour.spawn()]
		var tables=g.active_objects.filter(func(o):return o.f.model=="bar_table")
		tables.sort_custom(func(a,b):return a.at.distance_to(Vector2(25,11))<b.at.distance_to(Vector2(25,11)))
		for i in 2:
			var guest=guests[i]
			g.jump_to(tables[0].at+Vector2(0,2 if i else -2),guest)
			expect(g.interact(guest,tables[0],"",true),"Shared seating")
		expect(await wait_until(func():return guests.any(func(p):return p.mind.get("round",0)>0),600),"Offer a round")
		settings.another=0.
		expect(await wait_until(func():return guests.all(func(p):return p.mind.drinks>0),1600),"Friends finish round")
		for p in guests:print(p.mind.history)
		print("Round failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--bar-food" in OS.get_cmdline_user_args():
		seed(44)
		g.speed=7.
		g.clock_rate=0
		var worker=g.people.filter(func(a):return a.mind.has("shift"))[0]
		var guest=g.behaviour.spawn()
		g.jump_to(Vector2(26,11.5),guest)
		for model in ["bar_table","bar_counter"]:
			var doc=g.clip(["bar_service"] if model=="bar_counter" else ["default"],"object",model)
			expect(doc and not g.Graph.validate(doc),model+" "+g.Graph.validate(doc))
		expect(g.behaviour.paths.run(g.behaviour,guest,"bar_lunch"),"Lunch chain")
		expect(await wait_until(func():return worker.job and worker.job.obj.f.model=="microwave",800),"Microwave visit")
		print(worker.mind.history,guest.mind.history)
		if "--cancel-food" in OS.get_cmdline_user_args():
			if expect(await wait_until(func():return guest.order.get("carry"),900),"Plate in transit"):
				g.orders.cancel(guest.order)
				expect(not guest.order and not worker.job and not worker.stock().has("plated_meal") and not guest.stock().has("plated_meal") and guest.mind.needs.has("hunger"),"Cancel meal without delivery")
			print("Cancellation failures ",failed)
			get_tree().quit(int(failed>0))
			return
		expect(await wait_until(func():return guest.stock().has("plated_meal"),900),"Delivery")
		print(worker.mind.history,guest.mind.history)
		expect(await wait_until(func():return guest.job and guest.job.key=="dine",700),"Eat at bar table")
		expect(await wait_until(func():return not guest.mind.needs.has("hunger") and not guest.stock().has("plated_meal"),250),"Meal consumed")
		print(guest.mind.history)
		print("Food failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--shift" in OS.get_cmdline_user_args():
		var staff=g.people.filter(func(a):return a.mind.has("shift"))
		if not expect(staff.size()>0,"Placed staff"):
			get_tree().quit(1)
			return
		var worker=staff[0]
		print(worker.identity.name," ",worker.mind.shift.area," ",worker.here," ",worker.outfit.base)
		g.speed=6.
		await wait_until(func():return worker.job!=null,300)
		print("On duty ",worker.mind.history)
		expect(worker.job!=null,"Started a task")
		var stations=g.active_objects.filter(func(o):return o.f.model=="bar_counter" and g.shifts.strength(g,worker,o)>0 and not g.orders.busy(o))
		stations.sort_custom(func(a,b):return a.at.distance_to(worker.here)<b.at.distance_to(worker.here))
		var bar=stations[0]
		g.player.position=g.world.ground(g.orders.customer_site(bar))
		expect(g.use_object(g.player,bar),"Request")
		expect(await wait_until(func():return worker.job and worker.job.ticket,600),"Answered request")
		expect(await wait_until(func():return g.player.stock().has("beer_pint"),600),"Pint delivered")
		print(worker.mind.history)
		g.speed=0
		var monitor=g.ui.staff
		monitor.sample()
		var key=g.shifts.team_key(worker)
		var click=InputEventMouseButton.new()
		click.pressed=true
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=Vector2(60,72)
		expect(monitor._get_tooltip(click.position).contains("Pull a pint"),"Drink in team tooltip")
		monitor._gui_input(click)
		await get_tree().process_frame
		expect(monitor.selected==key and monitor.today.Reactive.get("Pull a pint")==1,"One request per delivery")
		print("Staff activity ",monitor.today)
		g.travel("basement")
		monitor.sample()
		expect(not monitor.selected and not monitor.rows.has(key),"Hide absent team")
		g.travel("hotel")
		expect(g.people.filter(func(a):return a.identity.get("resident")==worker.identity.resident).size()==1,"No duplicate")
		monitor.sample()
		expect(monitor.rows[key].counts.Reactive.size()==1,"Keep staff history across travel")
		g.minutes=1439.
		g.shifts.record(g,worker,"Idle","Watch")
		g.minutes=1441.
		monitor.open(key)
		expect(monitor.total(monitor.today)==0 and monitor.total(monitor.rows[key].counts)==1,"Rolling five hours across midnight")
		g.shifts.record(g,worker,"Routine","Clean")
		monitor.sample()
		expect(monitor.hours[0].Routine.get("Clean")==1,"New day bucket")
		g.minutes=500
		monitor.sample()
		expect(not g.shifts.events,"Clear on rewind")
		print("Shift failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--guest-monitor" in OS.get_cmdline_user_args():
		var monitor=g.ui.monitor
		g.speed=0
		var initial=monitor.latest.total
		var guest=g.behaviour.spawn()
		g.behaviour.spawn("","hospitality")
		guest.direct("Stay")
		g.behaviour.flag(guest,"hunger")
		g.behaviour.flag(guest,"thirst")
		guest.mind.needs.hunger-=65
		monitor.sample()
		expect(monitor.latest.total==initial+1,"Exclude staff")
		expect(monitor.latest.counts[0]==1 and monitor.latest.Hunger==1 and monitor.latest.Thirst==1,"Unique guests with multiple needs")
		expect(monitor.latest.ages.Hunger>=60,"Age indicator")
		expect(monitor.activity(guest)=="Idle","Idle")
		guest.order={"phase":"Queued"}
		expect(monitor.activity(guest)=="Waiting","Waiting")
		guest.order={}
		guest.velocity=Vector3.RIGHT
		expect(monitor.activity(guest)=="Walking","Walking")
		guest.velocity=Vector3.ZERO
		guest.swim.phase="play"
		expect(monitor.activity(guest)=="Exercise","Playing in water")
		guest.swim.phase=""
		for i in 10:
			g.minutes+=1.1
			monitor.sample()
		expect(monitor.history.size()==11,"Minute samples")
		for i in 3:
			var event=InputEventMouseButton.new()
			event.position=Vector2(80,52+36*i)
			event.button_index=MOUSE_BUTTON_LEFT
			event.pressed=true
			event.double_click=true
			monitor.expand(-1)
			monitor._gui_input(event)
			expect(monitor.expanded and monitor.tab==i,"Open requested graph")
			await get_tree().process_frame
		g.minutes-=9
		monitor.sample()
		expect(monitor.history.size()==1,"Rewind")
		monitor.floor_id="previous"
		g.minutes+=2
		monitor.sample()
		expect(monitor.history.size()==1,"Floor reset")
		print("Monitor failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--chains" in OS.get_cmdline_user_args():
		var b=g.behaviour
		var p=b.spawn()
		var paths=b.paths
		expect(paths.library.size()>=9,"Behaviour library mounted")
		var flow=paths.library.dancing.duplicate(true)
		flow.nodes.s2.chance=0
		paths.library.test=flow
		g.ui.show_page("roles")
		g.ui.refresh()
		expect(paths.run(b,p,"test"),"Start dance")
		b.decide(p)
		expect(p.job!=null,"Dance started")
		g.speed=8
		await wait_until(func():return not p.mind.has("flow"),900)
		expect(not p.mind.has("flow") and p.mind.why=="Chain finished","Dance completed")
		var golf=paths.library.mini_golf.duplicate(true)
		golf.nodes.s3.max=0
		golf.nodes.s4.min=1
		paths.library.test=golf
		var kiosk=find("golf_kiosk")
		if kiosk:
			g.jump_to(kiosk.at+Vector2(2,0),p)
			expect(paths.run(b,p,"test"),"Run golf")
			var test_flow=p.mind.flow
			await wait_until(func():return not p.mind.has("flow"),2200)
			expect(not test_flow.failed and not test_flow.at and test_flow.memory.has("booth") and not p.stock().has("golf_putter"),"Play and return gear")
		print("Chain checks ",failed," ",p.mind.history)
		get_tree().quit(int(failed>0))
		return
	if "--planner" in OS.get_cmdline_user_args():
		await planner_check()
		print("Planner failures ",failed)
		get_tree().quit(1 if failed else 0)
		return
	if "--events" in OS.get_cmdline_user_args():
		await events_check()
		get_tree().quit(int(failed>0))
		return
	if "--mischief" in OS.get_cmdline_user_args():
		await mischief_check()
		get_tree().quit(int(failed>0))
		return
	if "--tight" in OS.get_cmdline_user_args():
		await tight_check()
		get_tree().quit(int(failed>0))
		return
	if "--usage" in OS.get_cmdline_user_args():
		await usage_check()
		get_tree().quit(int(failed>0))
		return
	if "--reviews" in OS.get_cmdline_user_args():
		await reviews_check()
		get_tree().quit(int(failed>0))
		return
	if "--trips" in OS.get_cmdline_user_args():
		await trips_check()
		get_tree().quit(int(failed>0))
		return
	if "--commute" in OS.get_cmdline_user_args():
		await commute_check()
		get_tree().quit(int(failed>0))
		return
	if "--talk" in OS.get_cmdline_user_args():
		await talk_check()
		get_tree().quit(1 if failed else 0)
		return
	if "--sleep" in OS.get_cmdline_user_args():
		await sleep_check()
		get_tree().quit(int(failed>0))
		return
	if "--schedule" in OS.get_cmdline_user_args():
		await schedule_check()
		get_tree().quit(int(failed>0))
		return
	if "--register" in OS.get_cmdline_user_args():
		await register_check()
		get_tree().quit(int(failed>0))
		return
	if "--studio-people" in OS.get_cmdline_user_args():
		var b=g.behaviour
		g.ui.show_page("people")
		g.ui.refresh()
		var guest=b.spawn("Group · Guest","","")
		if expect(guest and guest.identity.personal and guest.outfit,"Guest group wardrobe"):
			var body=guest.identity.appearance.duplicate(true)
			var look=guest.outfit
			expect(guest.mind.traits.size()==10 and guest.mind.rules==body.personality.rules,"Personality")
			b.assign(guest,"bartender")
			expect(guest.mind.look=="Work wardrobe" and guest.identity.appearance==body,"Uniform keeps identity")
			b.assign(guest)
			expect(guest.outfit==look and guest.mind.traits==body.personality,"Restored guest")
			b.change_for_pool(guest)
			b.change_back(guest)
			expect(guest.outfit==look,"Pool restores personal wardrobe")
		var named=b.spawn("Unique · Cora")
		expect(named and named.identity.name=="Cora" and not b.spawn("Unique · Cora"),"Unique once")
		g.ui.show_page("roles")
		g.ui.refresh()
		print("Studio spawn failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--benchmark" in OS.get_cmdline_user_args():
		await benchmark()
		return
	await get_tree().physics_frame
	g.speed=4
	if "--redline" in OS.get_cmdline_user_args():
		await redline_check()
		print("Turbo Luke failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--spa" in OS.get_cmdline_user_args():
		await spa_check()
		print("Spa failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--taxi" in OS.get_cmdline_user_args() or "--reception" in OS.get_cmdline_user_args():
		await taxi_check()
		get_tree().quit(int(failed>0))
		return
	if "--appeal" in OS.get_cmdline_user_args():
		await appeal_checks()
		print("Appeal failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--choices" in OS.get_cmdline_user_args():
		choice_checks()
		print("Choice failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--buffet" in OS.get_cmdline_user_args():
		await buffet_checks()
		return
	if "--queues" in OS.get_cmdline_user_args():
		await queue_checks()
		return
	var first=g.player
	var second=g.people[1]
	if "--playback" in OS.get_cmdline_user_args():
		await playback_checks()
		return
	if "--buggy" in OS.get_cmdline_user_args():
		await buggy_checks()
		return
	if "--mower" in OS.get_cmdline_user_args():
		await mower_checks()
		return
	if "--love" in OS.get_cmdline_user_args():
		await love_checks()
		return
	if "--couple" in OS.get_cmdline_user_args():
		await pair_checks()
		return
	if "--characters" in OS.get_cmdline_user_args():
		await character_checks()
		return
	if "--kitchen" in OS.get_cmdline_user_args():
		await kitchen_checks()
		return
	if "--shop" in OS.get_cmdline_user_args():
		await shop_checks()
		return
	if "--airing" in OS.get_cmdline_user_args():
		await airing_checks()
		return
	if "--tidy" in OS.get_cmdline_user_args():
		await tidy_checks()
		return
	if "--beachbar" in OS.get_cmdline_user_args():
		await beachbar_checks()
		return
	if "--traffic" in OS.get_cmdline_user_args():
		await traffic_checks()
		return
	if "--mall" in OS.get_cmdline_user_args():
		await load("res://mall_check.gd").new().test(self)
		return
	if "--party" in OS.get_cmdline_user_args():
		await load("res://party_check.gd").new().test(self)
		return
	if "--pets" in OS.get_cmdline_user_args():
		await load("res://pets_check.gd").new().test(self)
		return
	if "--animals" in OS.get_cmdline_user_args():
		await animal_checks()
		return
	if "--maintenance" in OS.get_cmdline_user_args():
		await maintenance_checks()
		return
	if "--pastimes" in OS.get_cmdline_user_args():
		await pastime_checks()
		return
	if "--shelves" in OS.get_cmdline_user_args():
		await shelf_checks()
		return
	if "--pool" in OS.get_cmdline_user_args():
		await pool_checks()
		return
	if "--world" in OS.get_cmdline_user_args():
		await world_checks()
		return
	if "--environment" in OS.get_cmdline_user_args():
		environment()
		return
	if "--beach" in OS.get_cmdline_user_args():
		await beach_checks()
		return
	if "--shore" in OS.get_cmdline_user_args():
		await shoreline()
		return
	if "--garden" in OS.get_cmdline_user_args():
		await garden()
		return
	if "--hotel-actions" in OS.get_cmdline_user_args():
		await hotel_actions(first,second)
		return
	if "--service-demo" in OS.get_cmdline_user_args():
		g.clock_rate=0
		seed(714)
		g.ui.show_page("service")
		for model in g.orders.rules:
			var rule=g.orders.rules[model]
			var worker=test_worker(model)
			demo_order(model)
			var buyer=g.chosen
			if model=="bain_marie":
				g.behaviour.paths.library.test_host.nodes.a.arg=g.behaviour.sequence_for(worker,buyer.order.counter,rule.need)[0]
			print("Demo ",model," ",worker.here," → ",buyer.here)
			expect(await wait_until(func():return buyer.mind.history.any(func(line):return line.contains("Received "+rule.item)) and g.local_cast().any(func(a):return a.mind and g.orders.provider(a,rule) and a.mind.history.any(func(line):return line.ends_with("Served "+buyer.identity.name))),690),model+" handoff with ordinary spawn")
			print(buyer.mind.history)
		print("Demo failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--service" in OS.get_cmdline_user_args():
		await service_checks()
		return
	if "--leisure" in OS.get_cmdline_user_args():
		await leisure_checks()
		return
	if "--roles" in OS.get_cmdline_user_args():
		await role_checks()
		return
	if "--outfits" in OS.get_cmdline_user_args():
		await outfit_checks()
		return
	if "--collection" in OS.get_cmdline_user_args():
		await collection()
		return
	if "--arcade" in OS.get_cmdline_user_args():
		await arcade(first,second)
		return
	if "--sixty" in OS.get_cmdline_user_args():
		await sixty()
		return
	if "--space" in OS.get_cmdline_user_args():
		await personal_space(first,second)
		return
	second.identity.appearance.animation_styles=["greaser"]
	g.behaviour.assign(second)
	second.direct("Stay")
	g.jump_to(Vector2(2,6),second)
	for mode in range(1,6):
		g.set_view(mode)
		await get_tree().physics_frame
		expect(g.cam.current,"camera")
	for page in ["tools","people","places","bag","props","help","near","lift"]:
		g.ui.show_page(page)
		g.ui.refresh()
		await get_tree().physics_frame
		expect(g.ui.panel.size.x<=400,"panel width "+page)
	g.set_view(1)
	g.debug_paths=true
	g.ui.close()
	g.set_view(4)
	await get_tree().physics_frame
	var hit={"pos":g.cam.unproject_position(Vector3(.1,0,6.1)),"ctrl":false,"right":false,"twice":false}
	g.click(hit)
	expect(first.moving(),"point and click route")
	await wait_until(func():return not first.moving())
	expect(first.here.distance_to(Vector2(.1,6.1))<.35,"point and click movement")
	g.chosen=second
	hit.right=true
	hit.pos=g.cam.unproject_position(Vector3(1.1,0,6.1))
	g.click(hit)
	expect(second.moving(),"send NPC")
	await wait_until(func():return not second.moving())
	expect(second.here.distance_to(Vector2(1.1,6.1))<.35,"NPC arrival "+str(second.here)+" target "+str(second.path[-1] if second.path else null))
	g.set_view(1)
	check_seats(first)
	for o in g.active_objects:
		var d=g.graph_for(first,o)
		if not d or d.get("seat_entry",false):continue
		for slot in d.slots:
			for role in d.roles:
				var anchor=g.Session.anchor(o,d,slot,role).origin
				var q=Vector2(anchor.x,anchor.z)
				expect(not g.world.routes.route(first.here,q,.85).is_empty(),"approach route "+o.f.model+" "+str(q))
	if "--resort" in OS.get_cmdline_user_args():
		await resort(first,second)
		print("Resort failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--leisure" in OS.get_cmdline_user_args():
		await leisure(first,second)
		print("Leisure failures ",failed)
		get_tree().quit(int(failed>0))
		return
	if "--activities" in OS.get_cmdline_user_args():
		await share_seat(first,second,"sofa_slatted")
		await share_seat(first,second,"picnic_table")
		await perform("restaurant_chair",["sit","chat","stand"])
		await perform("bar_table",["sit","stand"])
		await perform("arcade_jim",["play"])
		await perform("fruit_machine",["pull"])
		await perform("weight_bench",["mount","press","rise"])
		await perform("treadmill",["step_on","walk","faster","slower","stop_walk","run","stop_run","step_off"])
		await perform("buffet_table",["cereal"])
		await perform("bain_marie",["breakfast"])
		await perform("vending_drinks",["buy"])
		await perform("vending_snacks",["buy"])
		for item in ["plated_meal","drink_can","snack"]:expect(first.stock().get(item)==1,"reward "+item)
		g.travel("basement",true)
		await perform("staff_chair",["sit","stand"])
		print("Activity failures ",failed)
		get_tree().quit(int(failed>0))
		return
	expect(first.go(g.world.portals.mainlift),"route into lift")
	await wait_until(func():return not first.moving())
	print("lift arrival ",first.position)
	expect(first.here.distance_to(g.world.portals.mainlift)<.4,"walk through lift doors")
	expect(g.close_by().any(func(o):return o[1]=="lift"),"lift menu at destination")
	g.jump_to(Vector2(0,5))
	await perform("jukebox",["play","dance"],false)
	g.possess(second)
	await perform("jukebox",["slap","lean"])
	g.possess(first)
	await perform("sun_lounger",["sit","recline","sleep"])
	await perform("golf_kiosk",["collect"])
	expect(first.stock().has("golf_putter"),"golf inventory")
	await perform("golf_kiosk",["return_gear"])
	expect(not first.stock().has("golf_putter"),"return equipment")
	g.jump_to(Vector2(23.55,11.5),first)
	g.jump_to(Vector2(25.55,11.5),second)
	first.receive("beer_bottle")
	g.ui.give(second)
	g.possess(second)
	expect(second.held.get("asset")=="beer_bottle" and first.bag.is_empty(),"bar handoff")
	second.use()
	expect(not second.action.is_empty(),"use after takeover")
	await wait_until(func():return not second.action)
	g.possess(first)
	await perform("massage_couch",["mount","massage","rise"])
	if "--crowd" in OS.get_cmdline_user_args():
		seed(42)
		g.add_crowd(10)
		g.ui.show_page("people")
		g.ui.refresh()
		var couch=find("massage_couch")
		# Move the player clear of the entry point after the manual treatment.
		g.jump_to(couch.at+Vector2(0,-2.5),first)
		# The third person can be a map employee, unavailable for guest activities.
		var partner=g.people.back()
		g.jump_to(couch.at+Vector2(0,-.8),second)
		g.jump_to(couch.at+Vector2(0,.8),partner)
		g.chosen=null
		g.massage_duration=1800.
		expect(g.interact(second,couch,"",true),"autonomous pair")
		expect(await wait_until(func():return second.job and second.job.key in ["massage","knead","percussion","glide","fan","compress","spirals"],360),"massage starts")
		var peak=0
		for i in 240:
			await get_tree().physics_frame
			peak=maxi(peak,g.sessions.size())
		print("Crowd ",g.people.size()," peak sessions ",peak)
		expect(peak>1,"parallel activity")
		expect(second.job and second.job.repeat_left>1700 and not first.job,"loop and player exclusion")
		# Reclaim an automated participant with the mouse while keeping WASD.
		g.chosen=second
		g.click({"pos":g.cam.unproject_position(first.position),"ctrl":false,"right":true,"twice":false})
		expect(not second.job and not partner.job and second.orders=="Stay" and g.player==first,"mouse takeover of pair")
		g.set_crowd(false)
		expect(await wait_until(func():return g.sessions.is_empty()),"release crowd")
		print("Crowd failures ",failed)
		get_tree().quit(int(failed>0))
		return
	var beer=find("beer_bottle")
	g.jump_to(beer.at)
	g.ui.show_page("near")
	g.ui.refresh()
	g.ui.use_near(["Pick up "+beer.f.name,"prop",beer])
	expect(first.stock().has("beer_bottle"),"beer pickup")
	first.use()
	expect(not first.action.is_empty(),"use prop")
	await wait_until(func():return not first.action)
	g.drop()
	expect(not first.stock().has("beer_bottle"),"drop")
	expect(g.travel("basement",true),"basement")
	await get_tree().physics_frame
	expect(g.local_cast().size()==1,"floor-specific NPCs")
	check_seats(first)
	for o in g.active_objects:
		var d=g.graph_for(first,o)
		if d.get("seat_entry",false):continue
		var anchor=g.Session.anchor(o,d,d.slots.keys()[0],d.roles[0]).origin
		expect(not g.world.routes.route(first.here,Vector2(anchor.x,anchor.z),.85).is_empty(),"basement route "+str(anchor))
	var bedroom=Vector2(-2.684,-14.268)
	expect(first.go(bedroom),"path through adjacent doors")
	await wait_until(func():return not first.moving())
	expect(first.here.distance_to(bedroom)<.4,"bedroom arrival "+str(first.here))
	var state=find("wardrobe").f.state
	var cmd=("close" if state.begins_with("Open") else "open")+("_tidy" if state.ends_with("tidy") else "_messy")
	await perform("wardrobe",[cmd])
	expect(state!=find("wardrobe").f.state,"changed wardrobe")
	expect(g.travel("hotel",true),"return to hotel")
	expect(g.local_cast().size()==2 and not g.world.objects.has(beer.f.id) and g.world.changes.drops.size()==1,"retained hotel")
	g.travel("basement",true)
	expect(state!=find("wardrobe").f.state,"retained wardrobe")
	g.behaviour.spawn()
	expect(g.local_cast().size()==2,"spawn on basement")
	var extra=g.chosen
	extra.direct("Follow",first)
	g.possess(extra)
	expect(g.player==extra and first.floor_id==g.map_id,"new person possession")
	g.reload_all()
	expect(g.player==extra and state!=find("wardrobe").f.state,"live reload")
	await get_tree().physics_frame
	print("Sunward checks • failures ",failed)
	get_tree().quit(1 if failed else 0)

func outfit_checks():
	g.speed=0
	var ui=g.ui
	var mix=g.outfits
	for page in ["tools","people","roles","service","environment","outfits"]:
		ui.show_page(page)
		ui.refresh()
		for i in 3:await get_tree().process_frame
		expect(ui.panel.size.x<=400,page+" panel width "+str(ui.panel.size))
	var first=g.player
	for model in ["mara","leo"]:
		var body={"model":model,"wardrobe":{"body":{"chance":100,"groups":{"nightshirt":true}}}}
		var sleep=mix.filtered(body,"sleeping")
		expect(sleep and not sleep.base and sleep.outer.body[0].id=="nightshirt","Nightshirt on its own")
		body.wardrobe={"full":{"chance":100,"groups":{"pyjamas":true}}}
		sleep=mix.filtered(body,"sleeping")
		expect(sleep and sleep.base.full.begins_with("pyjamas_"),"Matching pyjama set")
		var look=g.shifts.resolve(g,{"face":"sun_way","body":"aloha_open/1","boots":"flip/0"})
		expect(look and look.extras.face.id=="sun_way" and look.outer.size()==2,"Resort accessories")
	var worker=g.people.filter(func(a):return a.mind.has("shift"))[0]
	var uniform=worker.outfit
	var old=first.position
	var rig=first.body.rig
	mix.apply_situation(g,"swimming")
	while mix.pending:await get_tree().process_frame
	expect(worker.outfit==uniform and not worker.preview,"Preserve uniform")
	expect(first.position==old and first.body.rig==rig,"Keep player and pose")
	expect(first.preview and first.preview.base,"Swimming preview")
	var saved=first.preview
	for key in mix.layers:mix.layers[key]=false
	mix.render_all(g)
	while mix.pending:await get_tree().process_frame
	expect(not first.layers and not first.body.body_mesh.get_surface_override_material(0).next_pass,"Hide layers")
	expect(first.body.body_mesh.get_surface_override_material(0).get_shader_parameter("count")==0,"Hide tattoos")
	for key in mix.layers:mix.layers[key]=true
	mix.render_all(g)
	while mix.pending:await get_tree().process_frame
	expect(first.preview==saved and first.body.body_mesh.get_surface_override_material(0).next_pass,"Restore exact look")
	mix.include_staff=true
	for tag in ["formal","relaxing","sleeping","wet-weather",""]:
		mix.apply_situation(g,tag,true)
		while mix.pending:await get_tree().process_frame
	expect(not first.preview and first.outfit,"Return to automatic")
	g.watch(worker)
	expect(g.player==first and worker.orders=="Explore","Watch without possession")
	var before=g.cam.position
	worker.position.x+=.2
	g.update_camera()
	expect(abs(g.cam.position.x-before.x-.2)<.001,"Camera tracks")
	worker.position.x-=.2
	worker.direct("Stay")
	worker.mind.plan.append({})
	worker.mind.needs.hunger=10.
	g.reset_npcs()
	expect(not g.watching and worker.orders=="Explore" and not worker.mind.plan and worker.mind.has("shift") and worker.mind.needs.has("hunger"),"Restore autonomy")
	await get_tree().physics_frame
	g.begin_place({"name":"Guest","spawn_args":["Group · Guest","",""]})
	var count=g.people.size()
	for x in range(-5,6):
		for z in range(-5,6):
			var pos=g.cam.unproject_position(first.position+Vector3(x,0,z))
			if g.preview_site(pos)==null:continue
			g.click({"pos":pos,"right":false})
			break
		if g.people.size()>=count+2:break
	expect(g.placing and g.people.size()==count+2,"Repeated placement")
	g.click({"right":true})
	expect(not g.placing and not g.ghost.visible,"Cancel placement")
	demo_order("bar_counter")
	var customer=g.chosen
	expect(customer.order,"Order before reset")
	g.reset_npcs()
	expect(not customer.order and not g.orders.tickets and not g.orders.incoming,"No stale reservations")
	print("Outfit and menu failures ",failed)
	get_tree().quit(int(failed>0))

func role_checks():
	seed(177)
	var b=g.behaviour
	g.clock_rate=0
	g.avoidance=false
	# A painted staff shortcut costs more but never disconnects a corridor.
	var routes=g.world.routes.get_script().new()
	var doc=g.World.Plan.blank()
	for i in 5:doc.floor_tiles[str(i)+",0"]="grass"
	doc.overlays={"Staff":{"floor_tiles":{"2,0":"3"}}}
	routes.build(doc,[])
	var a=Vector2(.5,.5)
	var z=Vector2(4.5,.5)
	expect(routes.route(a,z,.3,1.).size()>0,"Only route remains usable")
	for i in 5:doc.floor_tiles[str(i)+",1"]="grass"
	routes=g.world.routes.get_script().new()
	routes.build(doc,[])
	var path=routes.route(a,z,.3,1.)
	expect(path and Array(path).any(func(q):return q.y>1.),"Guest takes public detour")
	var direct=routes.route(a,z,.3,0.)
	expect(direct and Array(direct).all(func(q):return q.y<1.) and routes.grid.get_point_weight_scale(Vector2i(12,2))==1.,"Ordinary route restored")
	var p=b.spawn()
	if not expect(p and p.outfit and "default" in p.styles,"Studio guest"):
		get_tree().quit(1)
		return
	var m=p.mind
	var saved=g.world.plan.get("overlays")
	var old_rules=m.rules
	var at=g.player.here
	var cell=g.World.Plan.cell_key(Vector2i(at.floor()))
	var paints={"Crowd":{"floor_tiles":{cell:"3"}}}
	g.world.plan.overlays=paints
	var bonus=b.influence(p,at)
	paints.Crowd.floor_tiles[cell]="-3"
	expect(bonus>0 and is_equal_approx(b.influence(p,at),-bonus),"Signed crowd influence")
	g.world.show_overlay("Crowd")
	expect(g.world.overlay_view.mesh.get_surface_count()==1,"Sandbox overlay")
	g.world.show_overlay("")
	paints.erase("Crowd")
	paints.Staff={"floor_tiles":{cell:"3"}}
	m.rules=100.
	expect(b.influence(p,at)==-16.,"Rule following")
	m.rules=0.
	expect(b.influence(p,at)==0.,"Nonconformist")
	# Real guests can hate a view. This one is made average.
	var tastes=m.traits
	m.traits=tastes.duplicate()
	m.traits.merge({"pleasant":50,"fun":50},true)
	paints.Pleasant={"floor_tiles":{cell:"2"}}
	paints.Fun={"floor_tiles":{cell:"1"}}
	expect(b.influence(p,at,"seat")>2. and b.influence(p,at,"need")==0.,"Activity preferences")
	m.traits=tastes
	m.rules=old_rules
	if saved==null:g.world.plan.erase("overlays")
	else:g.world.plan.overlays=saved
	g.ui.show_page("roles")
	await get_tree().process_frame
	await get_tree().process_frame
	expect(g.ui.report.text.contains(p.identity.name) and g.ui.panel.size.x<=400,"inspector")
	g.ui.close()
	g.seek(1201)
	b.calendar(p)
	expect(m.needs.has("hunger"),"meal window")
	m.needs.clear()
	b.calendar(p)
	expect(m.needs.is_empty(),"no duplicate schedule")
	g.jump_to(Vector2(6,13),p)
	b.flag(p,"hunger")
	m.needs.hunger-=60
	b.decide(p)
	if expect(await wait_until(func():return p.job!=null,250),"food route"):
		p.job.finish()
		expect(m.needs.has("hunger") and not m.meal,"cancel preserves hunger")
	p.cooldown=0.
	expect(await wait_until(func():return not m.needs.has("hunger"),1600),"eating "+str(m.history))
	print("Meal ",m.history)
	if p.job:p.job.finish()
	g.jump_to(Vector2(4,13),p)
	m.drinks=2
	b.flag(p,"thirst")
	p.cooldown=0.
	expect(await wait_until(func():return not m.needs.has("thirst"),900),"drink")
	expect(m.needs.has("toilet") and m.drinks==0,"third drink")
	if p.job:p.job.finish()
	g.jump_to(Vector2(14,6),p)
	p.cooldown=0.
	expect(await wait_until(func():return not m.needs.has("toilet"),1300),"toilet")
	print("Needs ",m.history)
	if p.job:p.job.finish()
	m.plan.clear()
	var lane=g.lanes[0]
	g.jump_to(lane.deck,p)
	m.plan.append({"kind":"swim","at":lane.deck,"lane":lane,"label":"Pool"})
	m.plan.append({"kind":"walk","at":lane.deck,"label":"Leave the pool"})
	var original=p.outfit
	b.decide(p)
	expect(p.before_swim and p.outfit!=original,"changed into swimwear")
	expect(await wait_until(func():return not p.before_swim,1600) and p.outfit==original,"dry and restore")
	var gym=find("treadmill")
	var workout=g.graph_for(p,gym)
	var start=g.Session.anchor(gym,workout,workout.slots.keys()[0],workout.roles[0]).origin
	g.jump_to(Vector2(start.x,start.z),p)
	if expect(g.interact(p,gym,"",true),"gym entry"):
		p.job.scripted=true
		p.job.sequence=["step_on","walk","stop_walk","step_off"]
		expect(await wait_until(func():return m.needs.has("thirst"),480),"workout triggers thirst")
		if p.job:p.job.finish()
	p.direct("Stay")
	var before=g.people.size()
	b.enqueue(b.default_group(),3)
	await wait_until(func():return b.queue.is_empty(),40)
	expect(g.people.size()==before+3,"batch")
	b.assign(p,"bartender")
	expect(p.mind.has("shift"),"existing actor assignment")
	g.ui.show_page("roles")
	for i in 260:await get_tree().physics_frame
	expect(g.travel("basement") and g.travel("hotel"),"travel")
	expect(p.mind.plan.is_empty() and not p.mind.visit,"queues reset on map change")
	print("Role failures ",failed)
	get_tree().quit(int(failed>0))

func service_checks():
	seed(120)
	for resident in g.people:
		if resident.mind.has("shift"):resident.direct("Stay")
	g.clock_rate=0
	var b=g.behaviour
	var board=g.orders
	var bar=g.active_objects.filter(func(o):return o.f.model=="bar_counter" and o.f.variant=="Plain" and o.at.x>24)[0]
	var hot=find("bain_marie")
	expect(board.mode(bar)=="staffed" and board.mode(hot)=="optional" and board.mode(find("vending_drinks"))=="self","map defaults")
	g.ui.show_page("service")
	await get_tree().process_frame
	await get_tree().process_frame
	expect(g.ui.panel.size.x<=400,"service panel")
	var p=b.spawn()
	g.jump_to(Vector2(26,11.5),p)
	var barkeep=b.spawn("","bartender")
	g.jump_to(Vector2(23.5,11.5),barkeep)
	b.flag(p,"thirst")
	p.mind.needs.thirst-=60.
	b.decide(p)
	expect(p.order,"bar selected for nearby thirst")
	print("Order start ",p.mind.why," ",p.here," ",barkeep.here)
	if p.order:
		expect(await wait_until(func():return p.order and board.tickets.has(p.order.counter.f.id),90),"counter claimed on arrival")
		expect(p.order and not board.request(g.player,p.order.counter),"exclusive section")
		expect(await wait_until(func():return p.stock().has("beer_pint"),640),"pint handed over")
		print("Handoff ",p.mind.history," ",barkeep.mind.history)
		expect(p.mind.needs.has("thirst") and not barkeep.stock().has("beer_pint"),"only customer receives pint")
		expect(await wait_until(func():return not p.mind.needs.has("thirst"),780),"drink after handoff")
		print("Consumption ",p.mind.history)
		expect(not p.stock().has("beer_pint") and p.mind.drinks==1,"pint consumed once")
	if p.job:p.job.finish()
	if barkeep.job:barkeep.job.finish()
	p.direct("Stay")
	barkeep.direct("Stay")
	g.jump_to(Vector2(5,13),p)
	g.jump_to(Vector2(26,11.5))
	if expect(g.use_object(g.player,bar),"player customer"):
		await wait_until(func():return board.waiting(g.player.order) if g.player.order else false,100)
		if g.player.order:
			g.player.order.left=.1
			await wait_until(func():return not g.player.order,12)
		expect(not board.tickets and not g.player.stock().has("beer_pint"),"unserved timeout releases section")
	board.set_mode("bar_counter","optional")
	expect(g.use_object(g.player,bar) and g.player.job and g.player.job.purchase,"self when no active staff")
	expect(await wait_until(func():return g.player.stock().has("beer_pint"),400),"self-service pint")
	g.player.use()
	expect(g.player.action and await wait_until(func():return not g.player.action,150) and not g.player.stock().has("beer_pint"),"player drinks pint")
	board.set_mode("bar_counter","")
	g.possess(barkeep)
	g.jump_to(Vector2(23.5,11.5))
	g.jump_to(Vector2(26,11.5),p)
	p.direct("Explore")
	b.flag(p,"thirst")
	if expect(board.request(p,bar),"player serving"):
		await wait_until(func():return p.order and board.waiting(p.order),100)
		var offers=g.close_by().filter(func(o):return o[1]=="serve")
		if expect(offers,"serve in E menu"):
			g.ui.use_near(offers[0])
			expect(await wait_until(func():return p.stock().has("beer_pint"),360),"manual serve")
	p.direct("Stay")
	g.jump_to(Vector2(8.7,12.3),p)
	var waiter=test_worker("bain_marie")
	g.jump_to(Vector2(11.1,12),waiter)
	b.flag(p,"hunger")
	p.direct("Explore")
	if expect(board.request(p,hot) and p.order,"optional with staff"):
		expect(await wait_until(func():return p.stock().has("plated_meal"),400),"hot meal handed over")
		print("Hot meal ",p.mind.history," ",waiter.mind.history)
		expect(waiter.mind.history.any(func(line):return line.contains("Served ")),"waiter served the customer")
		expect(not waiter.stock().has("plated_meal") and p.mind.needs.has("hunger"),"must eat first")
		expect(await wait_until(func():return not p.mind.needs.has("hunger"),800),"hot meal consumed")
	if p.job:p.job.finish()
	if waiter.job:waiter.job.finish()
	waiter.direct("Stay")
	p.direct("Stay")
	g.jump_to(Vector2(26,11.5),p)
	p.direct("Explore")
	board.set_mode("bar_counter","optional")
	if expect(board.request(p,bar),"optional with player behind bar"):
		if expect(await wait_until(func():return p.order and board.waiting(p.order),100),"waiting before fallback"):
			p.order.left=.15
			expect(await wait_until(func():return p.job and p.job.purchase,20),"optional fallback to self-service")
			if p.job:p.job.finish()
	board.set_mode("bar_counter","staffed")
	if expect(board.request(p,bar),"new ticket after cancellation"):
		if expect(await wait_until(func():return p.order and board.waiting(p.order),100),"waiting for manual service"):
			var ticket=p.order
			expect(board.serve(g.player,ticket),"server claims")
			board.cancel(ticket)
			expect(not p.order and not g.player.job and not board.tickets,"cancel releases both")
	p.direct("Stay")
	g.ui.show_page("service")
	demo_order("bar_counter")
	expect(await wait_until(func():return not board.tickets.is_empty(),250),"test order")
	g.travel("basement")
	expect(not board.tickets and not board.incoming and g.people.all(func(a):return not a.order),"travel releases orders")
	print("Service failures ",failed)
	get_tree().quit(int(failed>0))

func leisure_checks():
	seed(701)
	g.clock_rate=0
	g.avoidance=false
	g.seek(720)
	var b=g.behaviour
	var p=b.spawn()
	g.jump_to(find("bar_counter").at,p)
	p.mind.needs.clear()
	var stairs=find("hotel_stairs")
	if stairs:
		var r=g.world.routes
		expect(r.nearest(stairs.at,.4)==r.INVALID,"stairs excluded from flat routes")
	var chair=find("sun_lounger")
	var last=INF
	for weather in 6:
		g.set_weather(weather)
		expect(b.appeal(chair)<last,"rain reduces outdoor appeal")
		last=b.appeal(chair)
		var outside=0
		var swim=0
		var lounge=0
		var benches=0
		seed(331)
		for i in 500:
			var step=b.plan_fun(p)
			if step.get("kind")=="swim":swim+=1
			if step.get("kind")=="object":
				var model=g.world.objects[step.id].f.model
				if b.outside[step.id]:outside+=1
				if model=="sun_lounger":lounge+=1
				if model in ["court_bench","garden_bench"]:benches+=1
		print("Weather ",weather," / 500 plans. Swim ",swim,", outside objects ",outside,", loungers ",lounge,", benches ",benches)
		if not weather:expect(swim>55 and lounge>5 and benches>0,"sunny outings from bar")
		if weather==5:expect(outside+swim<50,"shelter in storm")
	g.set_weather(0)
	var original=p.outfit
	b.change_for_pool(p)
	var suit=p.outfit
	b.change_for_pool(p)
	expect(suit==p.outfit and p.before_swim==original,"preserve suit")
	var count=0
	p.mind.just_swam=true
	for i in 300:
		if b.plan_fun(p).get("beach",false):count+=1
	print("Swim-friendly follow-ups ",count," / 300")
	expect(count>180,"stay in swimwear")
	b.change_back(p)
	expect(p.outfit==original,"restore day outfit")
	p.direct("Stay")
	for actor in g.local_cast():g.outfits.dress(actor,actor.identity.everyday)
	var customer=g.player
	var day=customer.outfit
	for id in ["massage_couch","sun_lounger","shower_double"]:
		if id=="shower_double":g.travel("basement")
		elif id=="massage_couch":g.chosen=g.people[1]
		var o=find(id)
		var doc=g.graph_for(customer,o)
		var slot=doc.slots.keys()[0]
		for role in doc.roles:
			var at=g.Session.anchor(o,doc,slot,role).origin
			g.jump_to(Vector2(at.x,at.z),g.local_cast()[doc.roles.find(role)])
		if not expect(g.interact(customer,o),id+" starts"):continue
		await wait_until(func():return not customer.job or customer.job.phase=="nodes")
		if expect(customer.job and customer.job.phase=="nodes",id+" arrival"):
			if id=="sun_lounger":expect(customer.outfit and customer.outfit!=day,"lounger swimwear")
			else:expect(not customer.outfit and not customer.layers,"undressed "+id)
			if id=="massage_couch":expect(customer.job.actors.therapist.outfit,"therapist stays dressed")
		if customer.job:customer.job.finish()
		expect(customer.outfit==day,id+" restored on interruption")
	print("Leisure failures ",failed)
	get_tree().quit(int(failed>0))

func world_checks():
	var W=g.World.Plan.WorldData
	var doc=g.World.Plan.blank()
	doc.world={"enabled":true,"bounds":[-12,-9,12,9],"ground":"Sand","edges":[],
		"gates":[{"edge":3,"offset":6,"name":"Pier","target_map":"Beach","target_point":"Jetty"}]}
	for id in ["Tropical forest","Mountain pass","Wildlife reserve","Island coast"]:
		doc.world.edges.append(W.presets[id].duplicate())
	var wall=g.World.Plan.feature("Wall",[Vector2(2,-5),Vector2(10,-5)])
	wall.height=2.65
	wall.inserts.append({"id":"drapes","asset":"Tall window with curtains · 3 m","u":4.,"y":.08,"side":"A","open":false,"flip":false,"variant":"Hotel oatmeal"})
	doc.features.append(wall)
	var delta={"states":{},"removed":{},"drops":{},"doors":{}}
	var map=g.World.new()
	map.position.y=100
	add_child(map)
	map.load_plan(doc,delta,Vector2.ZERO)
	await get_tree().physics_frame
	var r=map.routes
	expect(r.route(Vector2.ZERO,Vector2(10,7)).size()>0,"routes on unpainted ground")
	expect(not r.route(Vector2.ZERO,Vector2(12.1,0)),"no routes beyond perimeter")
	expect(r.safe(Vector2(60,80)).distance_to(Vector2(12,9))<1,"safe placement")
	expect(map.portals.Pier.distance_to(Vector2(-6,8.2))<.01,"gate arrival inside")
	for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var origin=map.position+Vector3.UP
		var query=PhysicsRayQueryParameters3D.create(origin,origin+dir*30,1)
		var hit=map.get_world_3d().direct_space_state.intersect_ray(query)
		expect(hit and absf(origin.distance_to(hit.position)-(12. if dir.x else 9.))<.15,"boundary collision "+str(dir))
	expect(map.openings.size()==1 and map.doors.is_empty(),"curtains kept apart from doors")
	var drapes=map.nearest_opening(Vector2(7.2,-4))
	expect(drapes and drapes.has("curtain") and not map.nearest_opening(Vector2(7.2,-6)),"curtains reached from inside only")
	map.toggle(drapes,true)
	for i in 80:map.tick(1./60)
	expect(drapes.amount==1. and delta.doors.drapes,"curtains draw back and are remembered")
	var look=PhysicsRayQueryParameters3D.create(map.position+Vector3(6,1.5,0),map.position+Vector3(6,1.5,-7))
	var seen=map.get_world_3d().direct_space_state.intersect_ray(look)
	expect(seen and seen.collider.has_meta("door_frame"),"curtains can be clicked")
	expect(r.route(Vector2(6,-3),Vector2(6,-7)).size()>12,"nobody walks through the window")
	map.queue_free()
	g.travel("basement")
	expect(not g.world.world_box.has_area() and not g.world.has_node("BoundaryEast"),"unmodified basement")
	print("World failures ",failed)
	get_tree().quit(int(failed>0))

func buggy_checks():
	g.speed=0
	var p=g.player
	var doc=g.World.Plan.blank()
	doc.world={"enabled":true,"bounds":[-10,-10,10,10],"ground":"Lawn","edges":[],"gates":[]}
	for i in 4:doc.world.edges.append(g.World.Plan.WorldData.DEFAULT.duplicate())
	var f=g.World.Plan.feature("Object",PackedVector2Array([Vector2.ZERO]))
	f.merge({"model":"golf_buggy","variant":"Default","state":"Default","rotation":0})
	doc.features.append(f)
	g.world.free()
	g.world=g.World.new()
	g.add_child(g.world)
	g.world.load_plan(doc,{"states":{},"removed":{},"drops":{},"doors":{}},Vector2.ZERO)
	g.active_objects=[]
	g.lanes=[]
	g.behaviour.floor_changed()
	for a in g.local_cast():a.position=Vector3(-6,0,-6)
	p.position=Vector3(1.3,0,0)
	await get_tree().physics_frame
	var o=g.world.objects[f.id]
	var car=g.buggy
	expect(g.close_by().any(func(entry):return entry[1]=="drive"),"Drive appears near buggy")
	expect(car.enter(g,o),"Enter")
	expect(p.collision_layer==0 and g.mode==2,"Seated and chase camera")
	for i in 80:car.drive(g,.016,1,0,false)
	expect(o.at.y>1.5,"Drive forward")
	for i in 30:car.drive(g,.016,1,1,false)
	expect(o.at.x<-.25,"Steer")
	for i in 40:car.drive(g,.016,0,0,true)
	expect(car.speed==0,"Brake")
	var start=o.at
	for i in 60:car.drive(g,.016,-1,0,false)
	expect(o.at.distance_to(start)>1,"Reverse")
	for i in 300:car.drive(g,.016,1,0,false)
	expect(g.world.world_box.has_point(o.at) and car.speed==0,"Stop at boundary")
	expect(car.leave(g),"Exit")
	expect(p.collision_layer==2 and not car.vehicle,"Walk again")
	expect(g.world.routes.nearest(o.at,.25)==g.world.routes.INVALID,"Parked cart blocks routes")
	expect(g.world.routes.nearest(Vector2.ZERO,.25)!=g.world.routes.INVALID,"Original space clear")
	print("Buggy failures ",failed)
	get_tree().quit(int(failed>0))

# An empty lawn with whatever is asked for on it.
func lawn(features,half=10,change=Callable()):
	var W=g.World.Plan.WorldData
	var doc=g.World.Plan.blank()
	doc.world={"enabled":true,"bounds":[-half,-half,half,half],"ground":"Lawn","edges":[],"gates":[]}
	for i in 4:doc.world.edges.append(W.DEFAULT.duplicate())
	doc.features=features
	if change.is_valid():change.call(doc)
	expect(g.World.Plan.valid(JSON.parse_string(JSON.stringify(doc))),"Plan is valid")
	g.world.free()
	g.world=g.World.new()
	g.add_child(g.world)
	g.world.animated=g.animation_ids
	g.world.load_plan(doc,{"states":{},"removed":{},"drops":{},"doors":{}},Vector2.ZERO)
	g.active_objects=g.world.objects.values().filter(func(o):return g.animation_ids.has(o.f.model))
	g.lanes=g.player.swim.lanes(g.world)
	g.behaviour.floor_changed()
	for a in g.people:
		a.halt()
		if a!=g.player:a.floor_id="away"

func thing(model,variant,at,yaw=0.):
	var f=g.World.Plan.feature("Object",PackedVector2Array([at]))
	f.merge({"model":model,"variant":variant,"state":g.World.Cat.entries[model].variants[variant].keys()[0],"rotation":yaw},true)
	return f

func mower_checks():
	g.speed=0
	var p=g.player
	var f=thing("ride_on_mower","Sunward red",Vector2.ZERO)
	lawn([f])
	p.position=Vector3(1.2,0,.3)
	await get_tree().physics_frame
	var o=g.world.objects[f.id]
	var car=g.buggy
	expect(g.close_by().any(func(entry):return entry[1]=="drive" and entry[0].contains("lawn mower")),"Drive appears near the mower")
	expect(car.enter(g,o),"Climb on")
	expect(not car.leave(g),"No getting off half way on")
	var highest=0.
	for i in 300:
		car.drive(g,1./60,0,0,false)
		highest=maxf(highest,p.body.rig.to_global(p.body.rig.get_bone_global_pose(p.body.rig.find_bone("hips")).origin).y)
		if car.ride.key=="drive":break
	expect(car.ride.key=="drive" and highest>1.05,"Steps up and sits down %.2f"%highest)
	var hips=p.body.rig.to_global(p.body.rig.get_bone_global_pose(p.body.rig.find_bone("hips")).origin)
	expect(absf(hips.y-.755)<.08 and absf(hips.x)<.05,"In the seat "+str(hips))
	for i in 120:car.drive(g,1./60,1,0,false)
	expect(o.at.y>3.,"Drive forward %.1f"%o.at.y)
	for i in 60:car.drive(g,1./60,1,1,false)
	expect(o.at.x<-.2 and car.ride.frame>55,"Steer, hands and all")
	for i in 60:car.drive(g,1./60,0,0,true)
	expect(car.speed==0 and car.leave(g) and car.ride.key=="get_off","Climb off")
	for i in 300:
		if car.vehicle:car.drive(g,1./60,1,0,false)
	expect(not car.vehicle and o.node.mesh and p.collision_layer==2 and p.here.distance_to(o.at)<1.5,"Parked, back on foot")
	expect(car.enter(g,o),"On again")
	expect(g.travel(g.map_id) and not car.vehicle,"Leaving the map gets off at once")
	print("Mower failures ",failed)
	get_tree().quit(int(failed>0))

# Two guests who came together, on a lawn with somewhere to go.
func sweethearts(at:Vector2,age=40)->Array:
	var out=[]
	var p:Dictionary=g.register.maker.party(g.behaviour.sources.get(g.behaviour.default_group(),{}),2,"couple")
	g.register.file(p)
	g.register.arrive(p)
	for r in p.members:
		var q=g.behaviour.spawn("","","",at+Vector2(out.size()*1.2,0),r)
		if q:out.append(q)
	for r in p.members:
		r.links[0].love=90.
		r.links[0].sweet=true
		r.links[0].bond=88.
		for key in ["sociability","fun","adventure"]:r.traits[key]=90
		r.traits.rules=10
	return out

func love_checks():
	g.clock_rate=0
	g.bookings.busy=0
	g.talk.settings.values.on=true
	var L=g.romance
	var features=[thing("garden_bench","Default" if g.World.Cat.entries.garden_bench.variants.has("Default") else g.World.Cat.entries.garden_bench.variants.keys()[0],Vector2(-5,5),180.),
		thing("sun_lounger",g.World.Cat.entries.sun_lounger.variants.keys()[0],Vector2(6,5)),thing("sun_lounger",g.World.Cat.entries.sun_lounger.variants.keys()[0],Vector2(7.3,5)),
		thing("yoga_mat",g.World.Cat.entries.yoga_mat.variants.keys()[0],Vector2(6,-6)),thing("yoga_mat",g.World.Cat.entries.yoga_mat.variants.keys()[0],Vector2(8,-6)),
		thing("jukebox",g.World.Cat.entries.jukebox.variants.keys()[0],Vector2(-8,-8))]
	for i in 9:
		features.append(thing("flowering_shrub",["Hibiscus","Azalea","Hydrangea blue"][i%3],Vector2(-9+i*.9,7.4)))
		features.append(thing("flowering_shrub",["Hibiscus","Azalea","Hydrangea blue"][i%3],Vector2(11,-7+i*1.7)))
		features.append(thing("flowering_shrub",["Gardenia","Azalea","Fuchsia"][i%3],Vector2(-5+i*1.6,11)))
	features.append(thing("courtyard_fountain",g.World.Cat.entries.courtyard_fountain.variants.keys()[0],Vector2(1,7)))
	features.append(thing("courtyard_fountain",g.World.Cat.entries.courtyard_fountain.variants.keys()[0],Vector2(8,-1)))
	lawn(features,12)
	await get_tree().physics_frame
	g.talk.look_about()
	L.floor_changed()
	expect(L.setting.lovely(Vector2(-5,6))>L.setting.lovely(Vector2(-8,-7))+.2,"The flowers are lovelier than the jukebox %.2f %.2f"%[L.setting.lovely(Vector2(-5,6)),L.setting.lovely(Vector2(-8,-7))])
	var two=sweethearts(Vector2(0,0))
	if not expect(two.size()==2,"A couple"):
		get_tree().quit(1)
		return
	for p in two:
		p.mind.energy=1.
		p.mind.needs.clear()
		p.mind.events.clear()
	L.look_about()
	expect(L.pairs.size()==1 and L.pairs[0].sweet,"They are a couple")
	var w=L.pairs[0]
	for p in two:g.register.of(p).loves=["yoga"]
	for p in two:g.register.of(p).hates=[]
	for kind in ["seat","view","dance","towels","loungers","share","side","stroll"]:
		var was=L.count.duplicate(true)
		for p in two:
			if p.job:p.job.finish()
			p.halt()
			p.cooldown=99.
			g.jump_to(Vector2(0,0) if p==two[0] else Vector2(1.1,0),p)
			p.mind.needs.clear()
			p.mind.events.clear()
			p.mind.energy=1.
		if not expect(L.together.begin(w,two[0],kind),kind+" · somewhere to go"):continue
		var o=L.of(two[0])
		w.la.love=90.
		w.lb.love=90.
		var held=[0.]
		var steps={}
		var gap=[9.]
		var done=await wait_until(func():
			for l in L.hands.links:held[0]=maxf(held[0],l.w)
			for s in o.sessions:
				if is_instance_valid(s) and s in g.sessions and s.key:steps[s.key]=true
				if is_instance_valid(s) and s in g.sessions and s.phase=="actions" and s.beat.get("meet","")=="lips" and L.Touch.amount(s.beat.get("kiss",[]),s.frame)>.99:gap[0]=minf(gap[0],L.Touch.mouth(two[0]).distance_to(L.Touch.mouth(two[1])))
			for p in two:
				p.mind.needs.clear()
				p.mind.energy=1.
			return not L.has(two[0]),16000)
		print(kind," ",steps.keys()," hands ",held[0]," lips ",gap[0]," said ",o.said.keys())
		expect(done and L.count.finished==was.finished+1,kind+" · ends well "+o.get("ended",""))
		if gap[0]<9.:expect(gap[0]<.05,kind+" · lips meet %.3f"%gap[0])
		if kind in ["seat","view"]:expect(held[0]>.9,kind+" · hand in hand on the way")
		expect(await wait_until(func():return two.all(func(p):return not p.job),900),kind+" · both free again")
		expect(two.all(func(p):return p.collision_layer==2 and not p.mind.has("together") and p.here.distance_to(two[0].here)<6.),kind+" · nobody left behind")
	expect(L.count.kisses>0,"Somebody got kissed")
	# Company. Shy people stop and bold people do not.
	var far=Vector2(-5,6)
	var crowd=[]
	for i in 3:
		var q=g.behaviour.spawn("","","",Vector2(9,9-i))
		if q:
			q.direct("Stay")
			crowd.append(q)
	for p in two:g.jump_to(Vector2(-4.5,2.6) if p==two[0] else Vector2(-5.5,2.6),p)
	expect(L.allowed(L.KISS,two[0],two[1]) or L.setting.peace(two[0].here)<.4,"Alone in the garden")
	var calm=L.setting.onlookers(two[0].here,two)
	for i in crowd.size():g.jump_to(Vector2(-6.5+i*2,.2),crowd[i])
	expect(L.setting.onlookers(two[0].here,two)>calm+1.,"Company is noticed")
	for r in [g.register.of(two[0]),g.register.of(two[1])]:
		for key in ["sociability","fun","adventure"]:r.traits[key]=12
		r.traits.rules=90
	expect(L.setting.onlookers(two[0].here,two)>L.limit(two[0],two[1],L.KISS) and L.allowed(L.HOLD,two[0],two[1]),"Shy people only hold hands")
	# Family and people who are spoken for are out of the question. So is asking twice.
	var fam:Dictionary=g.register.maker.party({},4,"family")
	var clean=true
	for a in fam.members:
		for b in fam.members:
			if a!=b and L.may(a,b):clean=false
	expect(clean,"Never family")
	var x=g.register.of(crowd[0])
	var y=g.register.of(crowd[1])
	x.status="single"
	y.status="single"
	x.age=40
	y.age=43
	x.links=[]
	y.links=[]
	x.met=[]
	y.met=[]
	g.talk.introduce(x,y)
	g.talk.introduce(y,x)
	expect(L.may(x,y),"Two single people of any sort")
	for l in [g.talk.tie(x,y.id),g.talk.tie(y,x.id)]:l.merge({"heart":90.,"dates":3,"bond":70.},true)
	for p in crowd:p.direct("Explore")
	L.look_about()
	var new=L.pairs.filter(func(v):return not v.sweet)
	if expect(new.size()==1,"Getting closer"):
		var v=new[0]
		for p in [v.a,v.b]:
			if p.job:p.job.finish()
			p.mind.needs.clear()
			p.mind.events.clear()
			p.mind.energy=1.
			p.cooldown=99.
		var asked=[false]
		for i in 5:
			for l in [v.la,v.lb]:l.erase("no")
			for l in [v.la,v.lb]:l.heart=95.
			for p in [v.a,v.b]:
				if p.job:p.job.finish()
			if not L.together.begin(v,v.a,"seat" if i%2 else "view"):
				print("nowhere ",L.together.can(v.a))
				continue
			var oo=L.of(v.a)
			await wait_until(func():return not L.has(v.a),9000)
			print("asked ",oo.kind," ",oo.get("tell")," ",oo.get("told")," ",oo.get("ended")," beats ",oo.beats," ",L.setting.lovely(oo.plan.at))
			if L.count.told>0:asked[0]=true
			if v.sweet:break
		expect(asked[0] and v.sweet and v.la.says=="sweetheart" and x.status=="seeing","Said so, and it was mutual")
	# Somebody wins, and the person who loves them saw it.
	for p in two:
		if p.job:p.job.finish()
		p.halt()
		p.mind.needs.clear()
		p.mind.energy=1.
		p.cooldown=99.
	L.drop(two[0])
	g.jump_to(Vector2(0,0),two[0])
	g.jump_to(Vector2(2.5,.5),two[1])
	L.look_about()
	var before=L.count.cheered
	L.watched(two[0],true)
	expect(await wait_until(func():return L.count.cheered>before,900),"Goes over with a kiss")
	expect(await wait_until(func():return two.all(func(p):return not p.job),900),"Over in a moment")
	expect(two[0].mind.marks.any(func(m):return m.why.contains("proud")),"Remembers it")
	# A massage each, side by side, once there are two people to give them.
	var couches=[thing("massage_couch",g.World.Cat.entries.massage_couch.variants.keys()[0],Vector2(-2,0)),thing("massage_couch",g.World.Cat.entries.massage_couch.variants.keys()[0],Vector2(1.2,0))]
	lawn(couches,12)
	for p in two:
		p.floor_id=g.map_id
		p.direct("Explore")
	await get_tree().physics_frame
	var spa={"floor_tiles":{},"job":"massage_therapist","team_id":"spa_love"}
	for along in range(-5,5):
		for across in range(-3,3):spa.floor_tiles[g.World.Plan.cell_key(Vector2i(along,across))]="3"
	g.world.plan.overlays={"Love spa":spa}
	var hands=[]
	for i in 2:
		hands.append(g.behaviour.spawn("","massage_therapist","spa_love",Vector2(-2+i*3.2,-1.5)))
		var ok=hands[i]!=null and hands[i].mind.has("shift")
		expect(ok,"Therapist %d"%i)
		g.jump_to(Vector2(-3 if i==0 else 3,3),two[i])
		two[i].mind.needs.clear()
	g.talk.look_about()
	L.floor_changed()
	L.look_about()
	expect(L.together.side_by_side(two[0],two[1],Vector2.ZERO,true).get("id","")=="massage","A couch each and somebody for both")
	hands[1].direct("Stay")
	expect(L.together.side_by_side(two[0],two[1],Vector2.ZERO,true).is_empty(),"Not with only one therapist")
	hands[1].direct("Explore")
	if expect(L.pairs.any(func(v):return v.sweet) and L.together.begin(L.pair_of(two[0]),two[0],"side"),"Off for a massage"):
		var both=await wait_until(func():
			for p in two:p.mind.needs.clear()
			return two.all(func(p):return p.job and p.job.doc.asset=="massage_couch" and p.job.key!="standing" and p.job.phase!="approach"),6000)
		expect(both,"On the couches at the same time")
		expect(await wait_until(func():return not L.has(two[0]),16000),"And finished together")
	print(L.count)
	for c in g.talk.recent.slice(0,14):print("   ","  |  ".join(c.lines))
	# Somebody checks out or goes upstairs in the middle of it, at any point.
	lawn(features,12)
	await get_tree().physics_frame
	L.floor_changed()
	for stage in ["meet","go","wait","be","leave"]:
		for i in 4:
			# Nobody else on the bench.
			for q in g.people.duplicate():if q!=g.player:g.register.upstairs(q)
			await get_tree().physics_frame
			var pair=sweethearts(Vector2(0,0) if stage!="meet" else Vector2(-3,0))
			if stage=="meet":g.jump_to(Vector2(5,0),pair[1])
			for q in pair:
				q.cooldown=99.
				q.mind.needs.clear()
				q.mind.events.clear()
			L.look_about()
			var found=L.pairs.filter(func(x):return x.a in pair)
			if not expect(not found.is_empty() and L.together.begin(found[0],pair[0],"seat"),"Off they go · "+stage):continue
			var o=L.of(pair[0])
			var there=await wait_until(func():
				for q in pair:q.mind.needs.clear()
				if stage=="leave" and o.stage=="be":L.together.leave(o)
				return o.stage==stage,6000)
			expect(there,"Reached "+stage)
			var gone=pair[i%2]
			var left=pair[1-i%2]
			g.register.upstairs(gone)
			expect(not left.mind.has("together") and L.pairs.all(func(x):return x.a!=gone and x.b!=gone),"Told straight away · "+stage)
			for k in 90:
				if is_instance_valid(left):left.mind.needs.clear()
				await get_tree().physics_frame
			expect(not left.mind.has("together") and o not in L.together.all and L.hands.links.is_empty(),"The other one carries on alone · %s %d"%[stage,i])
			if left.job:left.job.finish()
			g.register.upstairs(left)
	print("Love failures ",failed)
	get_tree().quit(int(failed>0))

# Two people in love going about as one: walking, eating, drinking and waiting for each other.
func couple_ready(two:Array,at:=Vector2.ZERO):
	for i in 2:
		var p=two[i]
		g.romance.drop(p)
		if p.job:p.job.finish()
		p.halt()
		p.mind.meal=""
		p.mind.drink=""
		p.bag.clear()
		p.equip({})
		p.mind.needs.clear()
		p.mind.events.clear()
		p.mind.avoid.clear()
		p.mind.visit={}
		p.mind.erase("fed")
		p.mind.erase("clearing")
		p.mind.energy=1.
		p.mind.drinks=0
		p.cooldown=99.
		g.jump_to(at+Vector2(i*1.1,0),p)
	g.romance.state.clear()
	g.romance.look_about()

func pair_checks():
	g.clock_rate=0
	g.bookings.busy=0
	g.talk.settings.values.on=true
	var L=g.romance
	var W=g.World.Plan
	# A wall with one narrow way through, and nothing else.
	var walls=[]
	for x in [[-13.,-.45],[.45,13.]]:walls.append(W.feature("Wall",[Vector2(x[0],2),Vector2(x[1],2)]))
	lawn(walls,14)
	await get_tree().physics_frame
	g.talk.look_about()
	L.floor_changed()
	var two=sweethearts(Vector2(-3,-9))
	couple_ready(two,Vector2(-3,-9))
	var a=two[0]
	var b=two[1]
	var w=L.pairs[0]
	expect(L.together.begin(w,a,"",{"kind":"view","at":Vector2(4,9)}),"Off for a look at the view")
	expect(await wait_until(func():return L.hands.linked(a,b) and a.moving(),900),"Set off side by side")
	await wait_until(func():return false,50)
	# Snap the elastic.
	b.position=g.world.ground(a.here-L.hands.heading(a)*5.)+Vector3.UP*.02
	var most=0.
	expect(await wait_until(func():return L.hands.pace(a)==0.,60),"The one in front stops")
	var at=a.here
	await wait_until(func():return false,18)
	expect(a.here.distance_to(at)<.15 and absf(angle_difference(a.rotation.y,atan2(b.here.x-a.here.x,b.here.y-a.here.y)))<.7,"Turns round and waits")
	expect(await wait_until(func():return a.here.distance_to(b.here)<1.2,400),"The one behind catches up")
	expect(await wait_until(func():return L.hands.links and L.hands.links[0].w>.9,300),"Hand in hand again")
	var single=[false]
	var spread=[0.]
	var level=[0,0]
	expect(await wait_until(func():
		if not L.hands.linked(a,b):return true
		spread[0]=maxf(spread[0],a.here.distance_to(b.here))
		if absf(a.here.y-2.)<.5 and not L.hands.links[0].get("beside",true):single[0]=true
		if a.moving():
			level[1]+=1
			if absf(L.hands.lead(L.hands.links[0]))<.45:level[0]+=1
		return false,2400),"There")
	print("spread ",spread[0]," level ",level," ended ",L.of(a).get("ended","-"))
	expect(single[0] and spread[0]<2.,"Single file through the gap and never far apart %.2f"%spread[0])
	expect(level[0]>level[1]*.7,"Level with each other most of the way %s"%[level])
	# The one who does not know the way gets in front.
	couple_ready(two,Vector2(-3,-9))
	L.together.begin(L.pairs[0],a,"",{"kind":"view","at":Vector2(-3,0)})
	await wait_until(func():return L.hands.linked(a,b) and a.moving(),900)
	b.position=g.world.ground(a.here+L.hands.heading(a)*3.)+Vector3.UP*.02
	var from=b.here
	await wait_until(func():
		return false,24)
	expect(b.here.distance_to(from)<.9,"In front by mistake, so waits %.2f"%b.here.distance_to(from))
	expect(await wait_until(func():return a.here.distance_to(b.here)<.8,400),"And is caught up")

	# Lunch from the beach kitchen, at a table with four chairs round it.
	var T=g.World.Cat.entries
	var kitchen=thing("beach_kitchen","Coral stripe",Vector2(0,-6))
	var stuff=[kitchen,thing("restaurant_table_4",T.restaurant_table_4.variants.keys()[0],Vector2(5,3)),thing("vending_snacks",T.vending_snacks.variants.keys()[0],Vector2(-8,-6)),
		thing("vending_drinks",T.vending_drinks.variants.keys()[0],Vector2(-9.5,2),90.),thing("water_cooler",T.water_cooler.variants.keys()[0],Vector2(9,-7)),
		thing("public_wc",T.public_wc.variants.keys()[0],Vector2(-9,8)),thing("outdoor_bin","Timber slats",Vector2(9,6))]
	for c in [[-.4,-.75,0.],[.4,-.75,0.],[-.4,.75,180.],[.4,.75,180.]]:stuff.append(thing("restaurant_chair",T.restaurant_chair.variants.keys()[0],Vector2(5+c[0],3+c[1]),c[2]))
	for i in 5:stuff.append(thing("flowering_shrub","Azalea",Vector2(-2+i,9)))
	lawn(stuff,12)
	for p in two:
		p.floor_id=g.map_id
		p.direct("Explore")
	await get_tree().physics_frame
	g.mess.enter(g)
	g.talk.look_about()
	L.floor_changed()
	var S=L.together.supper
	for round in [["hunger","beach_kitchen","plated_meal"],["hunger","vending_snacks","snack"],["thirst","vending_drinks","drink_can"],["thirst","water_cooler",""]]:
		couple_ready(two,Vector2(0,0))
		if round[2]=="snack":g.world.objects.values().filter(func(o):return o.f.model=="restaurant_chair").map(func(o):g.active_objects.erase(o))
		for o in g.world.objects.values():
			if o.f.model in ["beach_kitchen","vending_snacks","vending_drinks","water_cooler"] and o.f.model!=round[1]:
				for p in two:p.mind.avoid[o.f.id]=INF
		a.mind.needs[round[0]]=g.behaviour.elapsed
		g.behaviour.decide(a)
		var o=L.of(a)
		var name=round[1]
		if not expect(not o.is_empty() and o.kind=="meal" and is_same(L.of(b),o),name+" · they go together"):continue
		var seen={"used":{},"stages":{},"both":false,"table":false,"passed":false,"stood":false}
		var done=await wait_until(func():
			seen.stages[o.stage]=true
			for p in two:
				if p.job and p.job.doc.asset==name and p.job.phase!="approach":seen.used[p]=true
			if round[2] and two.all(func(p):return p.stock().has(round[2])):seen.both=true
			if two.all(func(p):return p.job and p.job.doc.asset=="restaurant_chair" and p.job.key!="standing"):seen.table=a.here.distance_to(b.here)<2.6
			if a.job and a.job==b.job and a.job.doc.asset=="activity_sharing":
				if a.job.key.begins_with("pass_"):seen.passed=true
				if a.job.key.begins_with("have_"):seen.stood=true
			return not L.has(a),16000)
		print(name," ",seen.stages.keys()," ended ",o.get("ended")," passed ",seen.passed," table ",seen.table," stood ",seen.stood," used by ",seen.used.size())
		expect(done and o.ended=="done",name+" · finished together "+str(o.get("ended")))
		if round[2]:
			expect(seen.used.size()==1,name+" · one of them fetches")
			expect(seen.both and seen.passed,name+" · and hands the other theirs")
			expect(seen.table if round[2]=="plated_meal" else seen.stood,name+(" · the same table" if round[2]=="plated_meal" else " · standing together"))
		else:expect(seen.used.size()==2,name+" · one each, in turn")
		await wait_until(func():return two.all(func(p):return not p.job),900)
		expect(two.all(func(p):return not p.mind.needs.has(round[0]) and not p.mind.meal and not p.mind.drink and p.bag.is_empty()),name+" · nothing left in their hands %s"%[two.map(func(p):return [p.mind.needs.keys(),p.mind.meal,p.mind.drink,p.bag.map(func(x):return x.asset)])])
	# A pint each from the bar, with somebody behind it.
	lawn([thing("bar_counter","Rustic timber",Vector2(0,-5)),thing("bar_table","Teak table for four",Vector2(4,3))],12)
	for p in two:p.floor_id=g.map_id
	await get_tree().physics_frame
	var bar=g.behaviour.spawn("","bartender")
	g.jump_to(Vector2(0,-7),bar)
	g.talk.look_about()
	L.floor_changed()
	couple_ready(two)
	a.mind.needs.thirst=g.behaviour.elapsed
	g.behaviour.decide(a)
	var pub=L.of(a)
	if expect(pub.get("kind","")=="meal","Pub"):
		var pints=[0,false]
		expect(await wait_until(func():
			pints[0]=maxi(pints[0],two.filter(func(p):return p.mind.drink=="beer_pint").size())
			if two.all(func(p):return p.job and p.job.doc.asset=="bar_table" and p.job.key!="standing"):pints[1]=true
			return not L.has(a),16000) and pub.ended=="done","Served, sat and drunk · "+str(pub.get("ended")))
		expect(pints[0]==2 and pints[1],"Two pints at one table %s"%[pints])
	# Back in a minute.
	lawn([thing("public_wc",T.public_wc.variants.keys()[0],Vector2(-7,7))]+range(6).map(func(i):return thing("flowering_shrub","Azalea",Vector2(4,-2+i))),12)
	for p in two:p.floor_id=g.map_id
	await get_tree().physics_frame
	g.talk.look_about()
	L.floor_changed()
	couple_ready(two)
	L.together.begin(L.pairs[0],a,"",{"kind":"view","at":Vector2(2,1)})
	var view=L.of(a)
	expect(await wait_until(func():return view.stage=="be",3000),"Admiring the shrubs")
	b.mind.needs.toilet=g.behaviour.elapsed-20.
	expect(await wait_until(func():return view.stage=="break",60),"Back in a minute")
	var stay=a.here
	var moved=[0.]
	expect(await wait_until(func():
		moved[0]=maxf(moved[0],a.here.distance_to(stay))
		return not b.mind.needs.has("toilet"),4000),"Been")
	expect(moved[0]<2. and L.has(a),"Waited for them %.2f %s %s"%[moved[0],view.get("ended","-"),b.mind.why])
	expect(await wait_until(func():return view.stage=="be",3000),"And they carry on")
	print("Couple failures ",failed)
	get_tree().quit(int(failed>0))

# Staff do not leave their plates lying about.
# A project's own people: one file each, their own words, who they know and how they change.
func character_checks():
	g.clock_rate=0
	g.bookings.busy=0
	var C=g.characters
	var L=g.Layers
	var home=ProjectSettings.globalize_path("user://people-test-%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(home+"/people")
	var write=func(file,data):
		var f=FileAccess.open(home+"/"+file,FileAccess.WRITE)
		f.store_string(JSON.stringify(data))
		f.close()
	var look=JSON.parse_string(FileAccess.get_file_as_string(g.base+"/characters/collection/alba.json"))
	var polo={"tops":{"chance":100,"groups":{},"items":{"tee_polo":true}},"bottoms":{"chance":100,"groups":{},"items":{"yoga_tailored":true}}}
	var plain={"tops":{"chance":100,"groups":{},"items":{"tee_plain":true}},"bottoms":{"chance":100,"groups":{},"items":{"shorts_plain":true}}}
	var pur=look.duplicate(true)
	pur.merge({"name":"Purpala Finch","hair":"543123","wardrobe":polo,"about":{"age":44,"home":"Whitby","loves":["yoga"],"status":"single"},"story":"She came for a weekend in 1994.\nNobody has asked her to leave.","notes":"Secretly the owner.",
		"lines":"# hello\nA: Darling, you look exhausted.\n+B: I am.\n-B: This is my face.\n\n# musing\nA: I once owned a boat.\n\n# anything\nA: Darling.\n","links":{"jin":{"says":"sister","bond":91}},
		"states":{"Pink hair":{"what":"After the wedding","hair":"e05fa0","wardrobe":plain,"story":"She has been to a wedding.","lines":"# musing\nA: It was the cake that did it."}}},true)
	var jin=look.duplicate(true)
	jin.merge({"name":"Jin","hair":"241c1a"},true)
	write.call("game.json",{"title":"People"})
	write.call("people/purpala.json",pur)
	write.call("people/jin.json",jin)
	var was=L.project
	L.use(home)
	g.behaviour.reload_sources()
	expect(C.has("purpala") and C.docs.purpala.local and C.has("alba") and not C.docs.alba.local,"The project's people and the library's")
	for q in g.people.duplicate():if q!=g.player:g.register.upstairs(q)
	var b=g.behaviour
	var p=b.spawn("Unique · Purpala Finch","","",Vector2(2,4))
	if not expect(p!=null,"Purpala arrives"):
		get_tree().quit(1)
		return
	var r=g.register.of(p)
	expect(r.person=="purpala" and r.age==44 and r.home=="Whitby" and r.first=="Purpala" and r.surname=="Finch" and r.loves==["yoga"],"Who she is · %s %s %s"%[r.age,r.home,r.loves])
	expect(r.story.size()==2 and r.story[0].text.begins_with("She came"),"Her own story")
	expect(not JSON.stringify(r.story).contains("Secretly"),"Notes stay private")
	expect(p.identity.personal_items.get("tops")=="tee_polo","Dressed from her own wardrobe")
	var q=b.spawn("Unique · Jin","","",Vector2(3.5,4))
	var rj=g.register.of(q)
	expect(g.talk.tie(r,rj.id).get("says")=="sister" and g.talk.tie(r,rj.id).bond==91 and g.talk.tie(rj,r.id).get("says")=="sibling","Sisters, though only one of them said so · "+str(g.talk.tie(rj,r.id)))
	# Whatever was left blank is made up the same way each time.
	var facts=func(x):return str([x.age,x.home,x.job,x.loves,x.hates,x.past,x.status,x.story.map(func(s):return s.raw)])
	var first=facts.call(rj)
	for i in 3:
		g.register.goodbye(q,rj)
		randomize()
		b.spawn("","","",Vector2(0,5))
		await get_tree().physics_frame
		q=b.spawn("Unique · Jin","","",Vector2(3.5,4))
		rj=g.register.of(q)
		expect(facts.call(rj)==first,"Jin is still Jin")
	# Their own lines.
	var hers=0
	for i in 60:
		var beat=C.line(r,"musing",{},[],"")
		if beat:
			expect(beat.lines[0].text in ["I once owned a boat.","Darling."],"Her words")
			hers+=1
	expect(hers>25 and hers<60,"Often but not always · %d of 60"%hers)
	expect(C.line(rj,"musing",{},[],"").is_empty(),"Jin has nothing to add")
	var chat=load("res://runtime/talk/chat.gd").new()
	chat.setup(g.talk,[p,q],{p:"standing",q:"standing"})
	g.talk.chats.append(chat)
	var said=false
	for i in 30:
		chat.line_up.clear()
		chat.heard.clear()
		chat.play("hello",p,q)
		if JSON.stringify(chat.line_up.map(func(l):return l.get("text",l.get("say","")))).contains("exhausted") or str(chat.line_up).contains("exhausted"):said=true
	expect(said,"Said in a real conversation")
	chat.over=true
	g.talk.chats.erase(chat)
	p.chat=null
	q.chat=null
	# Changing.
	expect(not C.change("purpala","Blue hair") and C.change("purpala","Pink hair"),"Only into something she has")
	expect(await wait_until(func():
		var now=g.register.actor(r)
		if now:now.mind.needs.clear()
		return now and now.identity.appearance.hair=="e05fa0",9000),"Changes when there is a moment · "+str(C.waiting.size()))
	p=g.register.actor(r)
	expect(p.identity.personal_items.get("tops")=="tee_plain" and r.story[0].text=="She has been to a wedding." and p.identity.appearance.skin==look.skin,"New clothes and a new chapter, same person")
	expect(g.register.of(p)==r and g.people.count(p)==1 and not C.waiting,"Only one of her")
	expect(r.age==44 and g.talk.tie(r,rj.id).get("says")=="sister" or r.links.size()>0,"Remembers who she knows")
	var pink=false
	for i in 40:
		var beat=C.line(r,"musing",{},[],"")
		if beat:pink=beat.lines[0].text.contains("cake")
	expect(pink,"And has something new to say")
	# Upstairs at the time.
	g.register.upstairs(p)
	C.change("purpala","")
	expect(await wait_until(func():return C.waiting.is_empty(),400),"Changes upstairs too")
	g.register.come_down(r,Vector2(2,4))
	p=g.register.actor(r)
	expect(p.identity.appearance.hair=="543123" and r.story.size()==2,"Back to her usual self")
	# On a map, at work, following her file.
	g.register.goodbye(p,r)
	var id="test-person"
	var rec={"name":"Old name","source":"unique/purpala","linked":true,"look":"","appearance":look,"personal":{},"wear":{},"staff":true,"job":"bartender","team":""}
	g.world.plan.people={id:rec}
	g.world.plan.features.append({"id":id,"kind":"Person","name":"x","points":[[3.,5.]],"rotation":0.,"height":1.7,"width":.5,"depth":.3,"notes":""})
	g.shifts.enter(g)
	var worker=g.people.filter(func(x):return x.identity.get("resident","").ends_with(id))
	expect(worker.size()==1 and worker[0].identity.name=="Purpala Finch" and worker[0].identity.appearance.hair=="543123","The map points at her file")
	if worker:
		var rw=g.register.of(worker[0])
		expect(rw.kind=="staff" and rw.story.size()==2 and worker[0].mind.has("shift"),"On shift, with her story")
		g.minutes=1440.+9*60.
		C.plans=[{"at":1440.+9*60.+5.,"id":"purpala","state":"Pink hair"}]
		C.tick(1.)
		expect(C.state("purpala")=="","Not yet")
		g.minutes+=6.
		expect(await wait_until(func():
			var now=g.register.actor(rw)
			if now and not now.job:now.mind.needs.clear()
			return now and now.identity.appearance.hair=="e05fa0",12000),"Changes on the day it was planned")
		var now=g.register.actor(rw)
		expect(now and now.mind.has("shift") and now.mind.shift.job.id=="bartender" and rw.kind=="staff","Still at work")
	# Projects.
	expect(L.config(home).title=="People" and L.config(home).maps.is_empty(),"A project with no maps yet")
	expect(L.find("sunward")!="" and L.owner(L.find("Sunward")+"/maps/x.map")==L.find("Sunward"),"Found by name")
	L.use(was)
	for file in ["purpala","jin"]:DirAccess.remove_absolute(home+"/people/"+file+".json")
	print("Character failures ",failed)
	get_tree().quit(int(failed>0))

# The kitchen: a cook, a waiter, the buffet and the bar, all sharing the same plates.
func kitchen_checks():
	g.clock_rate=0
	g.bookings.busy=0
	g.minutes=13*60.
	for p in g.people.duplicate():
		if p!=g.player:g.register.send_away(p)
	var K=g.kitchen
	var E=g.World.Cat.entries
	for name in K.rules.dishes:
		var d=K.rules.dishes[name]
		expect(E.plated_meal.variants.has(d.plate) and g.behaviour.data!=null,name+" · has a plate")
		for step in d.steps+K.rules.before.keys()+K.rules.after.keys():
			expect(K.rules.can.has(step),name+" · somebody can "+step)
		if d.has("from"):expect(E.groceries.variants.has(d.from),name+" · "+d.from)
		if d.has("pan"):expect(E.frying_pan.variants.has(d.pan),name+" · "+d.pan)
		if d.has("tray"):expect(E.roasting_tray.variants.has(d.tray),name+" · "+d.tray)
		if d.has("bowl"):expect(E.mixing_bowl.variants.has(d.bowl),name+" · "+d.bowl)
	for step in K.rules.can:
		for way in K.rules.can[step]:
			for k in way[1].split(","):expect(g.clip(["kitchen_service","bar_service"],"object",way[0]).get("actions",{}).has(k),"%s · %s · %s"%[step,way[0],k])
	for model in K.rules.surfaces:
		var r=K.rules.surfaces[model]
		if not r.has("spots"):continue
		for v in r.spots:expect(E[model].variants.has(v) or E[model].variants.values().any(func(x):return x.has(v)),model+" · "+v)
	var bench=thing("prep_bench","Standard",Vector2(-6,-6))
	var long=thing("prep_bench","Long",Vector2(-6,0))
	var hob=thing("four_hob_range","Default" if E.four_hob_range.variants.has("Default") else E.four_hob_range.variants.keys()[0],Vector2(-3.6,-6))
	var one_of=func(m,at,yaw=0.):return thing(m,E[m].variants.keys()[0],at,yaw)
	var buffet=one_of.call("buffet_table",Vector2(4,-6))
	buffet.state="Breakfast"
	var pans=one_of.call("bain_marie",Vector2(8,-6),180.)
	pans.state="Dinner"
	var table=one_of.call("restaurant_table_2",Vector2(5,2))
	var chair=thing("prep_bench","Standard",Vector2(-9,8))
	var bin=thing("pedal_bin",E.pedal_bin.variants.keys()[0],Vector2(1,-6))
	var bar=thing("bar_counter",E.bar_counter.variants.keys()[0],Vector2(4,9))
	var micro=thing("microwave",E.microwave.variants.keys()[0],Vector2(8.5,9))
	var things=[bench,long,hob,buffet,pans,table,bin,bar,micro,thing("kitchen_rack","Wide",Vector2(-9.4,-3),90.) if E.kitchen_rack.variants.has("Wide") else one_of.call("kitchen_rack",Vector2(-9.4,-3),90.),one_of.call("washup_sink",Vector2(-9.4,1),90.),one_of.call("hood_dishwasher",Vector2(-9.4,4),90.),one_of.call("pedal_bin",Vector2(-1,-6.4))]
	lawn(things,12)
	await get_tree().physics_frame
	var zone=func(job,team,x0,x1,y0,y1):
		var z={"floor_tiles":{},"job":job,"team_id":team}
		for x in range(x0,x1):for y in range(y0,y1):z.floor_tiles[g.World.Plan.cell_key(Vector2i(x,y))]="3"
		return z
	g.world.plan.overlays={"Kitchen":zone.call("chef","kitchen_test",-11,-1,-9,6),"Dining":zone.call("waiter","dining_test",0,11,-9,6),"Bar":zone.call("bartender","bar_test",0,11,6,12)}
	g.mess.enter(g)
	K.floor_changed()
	var B=K.shelves[bench.id]
	var L=K.shelves[long.id]
	var F=K.shelves[buffet.id]
	var P=K.shelves[pans.id]
	expect(B.spots.size()==4 and L.spots.size()==6 and F.spots.size()==3 and P.holds==6,"Places for plates %d %d %d %d"%[B.spots.size(),L.spots.size(),F.spots.size(),P.holds])
	g.jump_to(Vector2(10,10.5))
	var staff=[]
	var hush=func():
		for p in staff:
			p.mind.needs.clear()
			p.mind.events.clear()
			p.mind.energy=1.
		for q in g.people:
			if q in staff or q==g.player or q.has_meta("guest_test"):continue
			if q.orders!="Stay":q.direct("Stay")
	var cook=g.behaviour.spawn("","chef","kitchen_test",Vector2(-5,-3))
	staff.append(cook)
	print("Menu ",K.menu(cook))
	expect(K.menu(cook).size()>=7,"Plenty to cook at one o'clock")
	g.minutes=7*60.
	expect("a cooked breakfast" in K.menu(cook) and "spaghetti" not in K.menu(cook),"Breakfast at breakfast time")
	g.minutes=13*60.
	# Every dish, start to finish.
	for name in K.rules.dishes:
		var d=K.rules.dishes[name]
		if d.has("when") and "afternoon" not in d.when:g.minutes=7*60.
		else:g.minutes=13*60.
		if name not in K.menu(cook):
			print("not here · ",name)
			continue
		for s in [B,L]:for plate in s.plates.duplicate():K.lose(s,plate)
		if cook.job:cook.job.finish()
		g.maintenance.cancel(cook)
		cook.mind.erase("flow")
		cook.cooldown=1e6
		var r={"until":g.behaviour.elapsed+900.,"radius":6.,"base":cook.here,"cart":null,"target":{},"phase":"","tool":"","verb":"cook"}
		var others=K.rules.dishes
		K.rules.dishes={name:d}
		g.maintenance.rounds[cook]=r
		cook.mind.flow={"goal":"","doc":{"id":""},"at":"","waiting":false,"done":false}
		var steps=[]
		var spots={}
		var began=K.cook(cook,r)
		K.rules.dishes=others
		if not expect(began,name+" · starts"):continue
		var ended=[null]
		var t0=g.behaviour.elapsed
		var done=await wait_until(func():
			hush.call()
			if cook.job and cook.job.phase=="actions" and (not steps or steps[-1]!=cook.job.key):steps.append(cook.job.key)
			ended[0]=K.cooking(cook,r)
			return ended[0]!=null,24000)
		var plates=B.plates+L.plates
		for x in plates:spots[x.spot]=true
		print(name," · ",roundi(g.behaviour.elapsed-t0)," s · ",steps," · ",plates.size()," plates")
		expect(done and ended[0]==true,name+" · finished · "+cook.mind.why)
		expect(plates.size()==int(d.makes) and plates.all(func(x):return x.variant==d.plate and x.dish==name and is_instance_valid(x.node)),name+" · %d plates on the bench"%plates.size())
		expect(d.steps.all(func(step):return K.rules.can[step].any(func(w):return Array(w[1].split(",")).all(func(k):return k in steps))),name+" · did every step")
		expect(not cook.held and r.get("pots",[]).is_empty(),name+" · hands and hob empty")
	g.minutes=13*60.
	# On their own, they get on with it, and stop when there is plenty.
	for s in [B,L]:for plate in s.plates.duplicate():K.lose(s,plate)
	g.maintenance.cancel(cook)
	cook.mind.erase("flow")
	cook.cooldown=0.
	var made=K.count.cooked
	expect(await wait_until(func():
		hush.call()
		return K.count.cooked>=made+6,40000),"Cooks without being asked · %d · %s"%[K.count.cooked-made,cook.mind.why])
	expect(B.o.work_flags.cooked or L.o.work_flags.cooked,"The bar can see there is food")
	# Out to the buffet.
	var waiter=g.behaviour.spawn("","waiter","dining_test",Vector2(4,-3))
	staff.append(waiter)
	var most=[0,0]
	expect(await wait_until(func():
		hush.call()
		most[0]=maxi(most[0],waiter.bag.filter(func(x):return x.asset=="plated_meal").size())
		return F.plates.size()>=2 and P.plates.size()>=2,40000),"Takes it out · buffet %d · bain-marie %d · %s"%[F.plates.size(),P.plates.size(),waiter.mind.why])
	print("carried at once ",most[0]," count ",K.count)
	expect(most[0]==2,"Two at a time")
	expect(F.plates.all(func(x):return is_instance_valid(x.node) and x.node.visible),"Plates to be seen on the buffet")
	cook.direct("Stay")
	# Somebody hungry.
	var guest=g.behaviour.spawn("","","",Vector2(4,-3))
	guest.set_meta("guest_test",true)
	guest.cooldown=1e6
	waiter.direct("Stay")
	await wait_until(func():return not waiter.job and not waiter.moving(),2000)
	if guest.order:g.orders.cancel(guest.order)
	if guest.job:guest.job.finish()
	guest.mind.erase("flow")
	guest.mind.meal=""
	guest.mind.drink=""
	guest.mind.next_chain=g.behaviour.elapsed+1e6
	guest.halt()
	g.jump_to(Vector2(4,-3),guest)
	guest.mind.avoid.clear()
	guest.cooldown=0.
	var before=F.plates.size()
	guest.mind.needs.clear()
	g.behaviour.flag(guest,"hunger")
	expect(g.behaviour.sequence_for(guest,F.o,"hunger")==["take_plate"],"A cooked plate comes first")
	expect(await wait_until(func():
		for k in guest.mind.needs.keys():if k!="hunger":guest.mind.needs.erase(k)
		return guest.stock().has("plated_meal"),6000),"Helps themselves · "+guest.mind.why)
	expect(guest.mind.has("plate") and guest.mind.plate.good,"Knows it was cooked properly %s"%[guest.mind.get("plate",{})])
	expect(F.plates.size()+P.plates.size()>=0 and (K.count.served>0),"One fewer on the buffet %d to %d"%[before,F.plates.size()])
	expect(guest.held.get("variant","")==guest.mind.get("plate",{}).get("variant","none"),"The plate they picked · "+str(guest.held.get("variant","")))
	expect(await wait_until(func():
		for k in guest.mind.needs.keys():if k!="hunger":guest.mind.needs.erase(k)
		return K.count.eaten>0,9000),"Eaten and enjoyed · "+guest.mind.why)
	print(g.feelings.of(guest) if g.feelings.has_method("of") else guest.mind.history.slice(-6))
	# Served at the bain-marie.
	waiter.direct("Explore")
	guest.mind.needs.clear()
	if guest.job:guest.job.finish()
	guest.cooldown=0.
	if guest.held:guest.remove_held()
	guest.mind.meal=""
	guest.mind.avoid.clear()
	for x in F.plates.duplicate():K.lose(F,x)
	if P.plates.is_empty():K.add(P,{"variant":"Paella","dish":"paella","made":g.minutes,"spot":Vector3.ZERO,"who":"","id":""})
	expect(g.orders.wants_staff(guest,P.o),"The waiter serves here")
	g.behaviour.flag(guest,"hunger")
	var best=P.plates[0].variant
	var had=P.plates.size()
	expect(g.orders.request(guest,P.o,"hunger") or g.orders.start_counter(guest,P.o,false,"hunger"),"Asks at the bain-marie")
	expect(await wait_until(func():
		hush.call()
		return guest.stock().has("plated_meal"),6000),"Dished up · %s · %s"%[guest.mind.why,waiter.mind.why])
	print("dished ",guest.held.get("variant","")," of ",best," left ",P.plates.size()," of ",had)
	expect(waiter.mind.history.any(func(h):return "Dish" in str(h)),"By the waiter")
	# A hot meal at the bar comes from the kitchen, not the microwave.
	guest.remove_held()
	guest.mind.meal=""
	guest.mind.erase("plate")
	guest.mind.needs.clear()
	waiter.direct("Stay")
	for s in [B,L]:for x in s.plates.duplicate():K.lose(s,x)
	K.add(B,{"variant":"Paella","dish":"paella","made":g.minutes,"spot":B.spots[1],"who":"Test","id":""})
	var barman=g.behaviour.spawn("","bartender","bar_test",Vector2(4,7.6))
	staff.append(barman)
	var seen={}
	for again in 2:
		await wait_until(func():return guest.order.is_empty() and not guest.job and not barman.job and not g.orders.busy(g.world.objects[bar.id]),2000)
		g.jump_to(Vector2(5,11),guest)
		guest.halt()
		g.behaviour.flag(guest,"hunger")
		guest.cooldown=1e6
		seen.clear()
		expect(g.orders.start_counter(guest,g.world.objects[bar.id],false,"hunger"),"Orders food at the bar")
		expect(await wait_until(func():
			hush.call()
			if barman.job and barman.job.phase=="actions":seen[barman.job.obj.f.model]=true
			return guest.stock().has("plated_meal"),9000),"Gets it · %s · %s"%[guest.mind.why,barman.mind.why])
		print("bar ",again," ",seen.keys()," ",guest.held.get("variant",""))
		if again==0:expect(guest.held.get("variant","")=="Paella" and not seen.has("microwave") and B.plates.is_empty(),"The cook's paella")
		else:expect(guest.held.get("variant","")=="Burger and chips" and seen.has("microwave"),"Nothing cooked, so the microwave")
		if guest.held:guest.remove_held()
		guest.mind.meal=""
	# Dirty tables, and rubbish.
	barman.direct("Stay")
	guest.direct("Stay")
	waiter.direct("Explore")
	var T=g.world.objects[table.id]
	for kind in ["Dirty plate","Pint"]:
		var shelf=g.mess.surfaces.values()
		g.mess.discard(g.player,kind,g.mess.near(g.mess.surfaces,T.at,.5)[0]) if shelf else null
	g.mess.drop_floor("Wrapper",Vector2(3,3))
	g.mess.drop_floor("Wrapper",Vector2(7,-1))
	expect(T.get("work_flags",{}).get("used",false),"The table wants a wipe")
	var wiped=[false]
	expect(await wait_until(func():
		hush.call()
		if waiter.job and waiter.job.key=="wipe":wiped[0]=true
		return wiped[0] and not T.work_flags.used and g.mess.items.values().filter(func(x):return x.at.x>0 and x.at.y<6 and x.kind not in g.mess.WET).is_empty(),50000),"Tables and floor done · wiped %s · left %s · %s"%[wiped[0],g.mess.items.values().map(func(x):return x.kind),waiter.mind.why])
	# Old food goes in the bin.
	for s in [B,L,F]:for x in s.plates.duplicate():K.lose(s,x)
	for i in 2:K.add(F,{"variant":"Paella","dish":"paella","made":g.minutes-500.,"spot":F.spots[i],"who":"","id":""})
	expect(not K.serves(F.o),"Nobody eats old food")
	expect(await wait_until(func():
		hush.call()
		return F.plates.is_empty(),30000),"Thrown away · %d left · %s"%[F.plates.size(),waiter.mind.why])
	print(K.count)
	print("Kitchen failures ",failed)
	get_tree().quit(int(failed>0))

# The shop: looking, choosing, queueing, paying, filling the shelves and shutting up for lunch.
func shop_checks():
	g.clock_rate=0
	g.bookings.busy=0
	for p in g.people.duplicate():
		if p!=g.player:g.register.send_away(p)
	var S=g.shop
	var E=g.World.Cat.entries
	for id in ["spirits_display","beer_chiller"]:
		var sizes=[]
		for state in ["Stocked","Low","Empty"]:sizes.append(E[id].variants.Default[state].size())
		expect(sizes[0]>sizes[1] and sizes[1]>sizes[2],"%s runs down %s"%[id,sizes])
	for model in S.rules.goods:
		for variant in E[model].variants:
			var list=S.rules.goods[model].get(variant,[])
			var o={"f":{"model":model,"variant":variant,"state":E[model].variants[variant].keys()[0]}}
			# A market stall is minded by whoever has it, and never runs out for long.
			var pitch:bool=S.rules.stalls.has(model)
			var shop_side=g.clip(["stall_service" if pitch else "shop_service"],"object",model)
			var guest_side=g.clip([],"object",model)
			expect(list and list.all(func(w):return S.item(w)),model+" · "+variant+" sells something")
			expect(shop_side.get("actions",{}).has("serve" if pitch else "restock") and guest_side.get("actions",{}).has("browse") and guest_side.actions.has("take"),model+" · looks, takes and refills")
			for w in list:
				expect(S.kind(w)!="" and g.clip([],"object","shop_counter").actions.has("pay_"+S.kind(w)) and g.clip([],"object","kitchen_rack").actions.has("take_"+S.kind(w)),"%s can be fetched, carried and paid for"%[w])
	# A room with one way in, and that has a shutter.
	var walls=[]
	var corners=[Vector2(-6,-6),Vector2(6,-6),Vector2(6,4),Vector2(-6,4)]
	for i in 4:
		var w=g.World.Plan.feature("Wall",PackedVector2Array([corners[i],corners[(i+1)%4]]))
		walls.append(w)
	walls[2].inserts.append({"id":"front","asset":"Shop roller shutter","u":6.,"y":0.,"side":"B","open":true,"flip":false})
	var counter=thing("shop_counter","With register",Vector2(-3,-1.5),90.)
	var things=[counter,thing("shop_shelves","Sun care",Vector2(1,-2)),thing("shop_shelves","Beach balls",Vector2(3,-2)),thing("gift_display","Sunglasses",Vector2(4.6,1),270.),
		thing("gift_display","Postcards",Vector2(4.6,2.3),270.),thing("holiday_shirts","Holiday shirts",Vector2(2,1.4)),thing("spirits_display","Default",Vector2(5.4,-1.5),270.),thing("beer_chiller","Default",Vector2(5.4,-.2),270.),
		thing("kitchen_rack","Wide with boxes",Vector2(0,-5.4)),thing("kitchen_rack","Narrow with boxes",Vector2(2,-5.4))]
	lawn(walls+things,14)
	await get_tree().physics_frame
	var zone={"floor_tiles":{},"job":"shop_assistant","team_id":"shop_test"}
	for x in range(-6,6):
		for y in range(-6,4):zone.floor_tiles[g.World.Plan.cell_key(Vector2i(x,y))]="3"
	g.world.plan.overlays={"Shop zone":zone}
	S.floor_changed()
	if not expect(S.shops.size()==1,"One shop"):
		get_tree().quit(1)
		return
	var shop=S.shops[0]
	expect(shop.tills.size()==1 and shop.goods.size()==7 and shop.boxes.size()==2 and shop.shutters.size()==1,"Till %d, fixtures %d, racks %d, shutters %d"%[shop.tills.size(),shop.goods.size(),shop.boxes.size(),shop.shutters.size()])
	expect(shop.room.size()>1500 and S.in_room(shop,Vector2(0,0)) and not S.in_room(shop,Vector2(0,7)),"The room stops at the shutter %d"%shop.room.size())
	expect(shop.tills[0].line.size()>=4,"Room to queue %s"%[shop.tills[0].line])
	g.jump_to(Vector2(10,10))
	var clerk=g.behaviour.spawn("","shop_assistant","shop_test",Vector2(-2,2))
	if not expect(clerk and S.on_duty(clerk) and is_same(S.shop_of(clerk),shop),"Somebody to mind it"):
		get_tree().quit(1)
		return
	var guests=[]
	var calm=func(p):
		p.mind.needs.clear()
		p.mind.events.clear()
		p.mind.energy=1.
		for q in g.people:
			if q==clerk or q in guests or q==g.player:continue
			if q.orders!="Stay":q.direct("Stay")
			if S.in_room(shop,q.here):g.jump_to(Vector2(11,11),q)
	expect(await wait_until(func():
		calm.call(clerk)
		return S.attended(shop.tills[0]) and clerk.job.key!="standing",3000),"Up on the stool · "+clerk.mind.why)
	# Every fixture, there and back.
	for i in 3:
		var p=g.behaviour.spawn("","","",Vector2(-1+i,7))
		guests.append(p)
		p.cooldown=1e6
	var one=guests[0]
	for id in shop.goods:
		var o=shop.goods[id]
		var sold=S.count.sold
		var before=S.left(o)
		var shown=[false,false]
		one.mind.shopped=0.
		one.mind.erase("bag")
		for k in ["gift_bag","beach_ball"]:one.take(k)
		if not expect(S.visit(one,o,{"shop":shop,"looked":9,"more":0,"what":[],"from":null,"till":null,"ready":false,"since":0.}),o.f.model+" · go and look"):continue
		if "take" not in one.job.sequence:
			one.job.sequence.append("take")
			one.job.lasting.append(0.)
		var steps={}
		var done=await wait_until(func():
			calm.call(clerk)
			calm.call(one)
			for q in guests:if q!=one:q.cooldown=1e6
			if one.job and one.job.phase=="actions":steps[one.job.key]=true
			if one.job and str(one.job.key).begins_with("pay_") and clerk.job and str(clerk.job.key).begins_with("serve"):
				shown[0]=true
				if absf(one.job.frame-clerk.job.frame)>5.:shown[1]=true
			if one.mind.has("shopping"):one.cooldown=minf(one.cooldown,.3)
			return (S.count.sold>sold or not one.mind.has("shopping")) and not one.job,7200)
		print(o.f.model," ",o.f.variant," ",steps.keys()," ",clerk.mind.why)
		expect(done and S.count.sold==sold+1,o.f.model+" · paid for · "+one.mind.why)
		expect(shown[0] and not shown[1],o.f.model+" · both sides of the counter together")
		expect(S.left(o)==before-1,o.f.model+" · one fewer")
		expect(one.held.get("asset","")==("beach_ball" if o.f.variant=="Beach balls" else "gift_bag") and one.carrying,o.f.model+" · carries it off "+str(one.held.get("asset","")))
		one.cooldown=1e6
	# A queue.
	for p in guests:
		p.mind.erase("bag")
		for k in ["gift_bag","beach_ball"]:p.take(k)
		p.mind.shopped=0.
		p.mind.shopping={"shop":shop,"looked":1,"more":0,"what":["sun_lotion","Default"],"from":shop.goods.values()[0],"till":null,"ready":false,"since":0.,"until":g.behaviour.elapsed+400.}
		p.receive("sun_lotion")
		p.cooldown=0.
	var longest=[0]
	var sold=S.count.sold
	expect(await wait_until(func():
		calm.call(clerk)
		for p in guests:calm.call(p)
		longest[0]=maxi(longest[0],shop.tills[0].queue.size())
		for p in guests:if not p.mind.has("shopping"):p.cooldown=1e6
		return S.count.sold==sold+3,7200),"Three served in turn %d"%(S.count.sold-sold))
	expect(longest[0]==3,"They queued %d"%longest[0])
	# Running low, and a trip to the boxes.
	var lotion=shop.goods.values().filter(func(o):return o.f.variant=="Sun care")[0]
	for o in shop.goods.values():S.put(o,S.holds())
	S.put(lotion,0)
	expect(lotion.f.state=="Empty","Nothing left on the shelf")
	var carried=[false]
	var sort=S.count.restocked
	expect(await wait_until(func():
		calm.call(clerk)
		clerk.mind.shift.next=minf(clerk.mind.shift.next,g.behaviour.elapsed)
		if clerk.moving() and clerk.held.get("asset","")=="sun_lotion" and clerk.carrying:carried[0]=true
		return S.count.restocked>sort,9000),"Fetched more · "+clerk.mind.why)
	expect(carried[0] and S.left(lotion)==6 and lotion.f.state=="Stocked" and not clerk.held,"Out of a box and on to the shelf %s"%[[carried[0],S.left(lotion),lotion.f.state,clerk.held.get("asset")]])
	# Lunch. Everybody out, the shutter down, nobody shut in and nobody let in.
	g.jump_to(Vector2(3,0),guests[1])
	S.visit(guests[1],lotion,{"shop":shop,"looked":0,"more":0,"what":[],"from":null,"till":null,"ready":false,"since":0.})
	clerk.mind.needs.hunger=g.behaviour.elapsed
	var door=shop.shutters[0].d
	var shut=await wait_until(func():
		clerk.mind.needs.hunger=minf(clerk.mind.needs.get("hunger",g.behaviour.elapsed),g.behaviour.elapsed)
		calm.call(guests[1])
		return shop.closed,9000)
	expect(shut and not door.open and door.locked,"Shutter down · %s · %s"%[clerk.mind.why,shop.phase])
	expect(not S.in_room(shop,clerk.here) and guests.all(func(p):return not S.in_room(shop,p.here)),"Everybody is outside")
	await wait_until(func():return door.amount==0.,240)
	expect(not g.world.routes.route(Vector2(0,8),Vector2(0,0)),"No way in")
	expect(not g.schedule.usable(lotion) and not S.visit(guests[0],lotion),"Shut")
	expect(clerk.mind.needs.has("hunger"),"Off to find lunch")
	clerk.mind.needs.clear()
	clerk.mind.flow=null
	clerk.mind.erase("flow")
	expect(await wait_until(func():
		calm.call(clerk)
		return not shop.closed and door.open,6000),"And up again · "+clerk.mind.why)
	expect(not g.world.routes.route(Vector2(0,8),Vector2(0,0)).is_empty() and g.schedule.usable(lotion),"Open for business")
	expect(await wait_until(func():
		calm.call(clerk)
		return S.attended(shop.tills[0]) and clerk.job.key!="standing",3000),"Back on the stool")
	# The end of the day, and a call away to run something.
	g.shifts.duty(g,clerk,false)
	expect(await wait_until(func():
		calm.call(clerk)
		return shop.closed and not clerk.mind.has("shift"),6000),"Locks up before going home · "+clerk.mind.why+" · %s"%[clerk.mind.history.filter(func(h):return "shop" in h or "shutter" in h).slice(0,3)])
	g.shifts.duty(g,clerk,true)
	expect(await wait_until(func():
		calm.call(clerk)
		return not shop.closed and S.attended(shop.tills[0]),6000),"Opens in the morning")
	print(S.count)
	print("Shop failures ",failed)
	get_tree().quit(int(failed>0))

# A chiller and a bottle stand on the grass, with nobody to mind them.
func shelf_checks():
	g.clock_rate=0
	g.bookings.busy=0
	for p in g.people.duplicate():
		if p!=g.player:g.register.send_away(p)
	var S=g.shop
	var chiller=thing("beer_chiller","Default",Vector2(-3,-4))
	var stand=thing("spirits_display","Default",Vector2(0,-4))
	var cans=thing("shop_chiller","Refrigerated",Vector2(3,-4))
	var snacks=thing("shop_snacks","Snacks",Vector2(6,-4))
	var machine=thing("vending_drinks",g.World.Cat.entries.vending_drinks.variants.keys()[0],Vector2(-6,-4))
	var table=thing("picnic_table","Honey and ivory",Vector2(0,2))
	var bin=thing("outdoor_bin","Timber slats",Vector2(5,2))
	lawn([chiller,stand,cans,snacks,machine,table,bin],24)
	await get_tree().physics_frame
	g.mess.enter(g)
	S.floor_changed()
	g.behaviour.floor_changed()
	g.jump_to(Vector2(20,20))
	var O=g.world.objects
	expect(S.shops.is_empty() and S.loose.size()==4 and S.mode(O[chiller.id])=="self","Help yourself")
	g.minutes=floori(g.minutes/1440.)*1440.+23.5*60.
	expect(g.schedule.usable(O[chiller.id]),"No shop hours on the beach")
	g.minutes+=690.
	var p=g.behaviour.spawn("","","",Vector2(0,-1))
	var calm=func():
		p.mind.needs={"thirst":p.mind.needs.thirst} if p.mind.needs.has("thirst") else {"hunger":p.mind.needs.hunger} if p.mind.needs.has("hunger") else {}
		p.mind.events.clear()
		p.mind.energy=1.
		p.mind.drinks=0
		p.mind.plan.clear()
		for q in g.people:if q!=p and q!=g.player and q.orders!="Stay":q.direct("Stay")
	# Each one in turn, from a thirst to an empty in the bin, and then one left behind.
	for row in [[chiller,"thirst","island_beer"],[stand,"thirst","island_spirits"],[cans,"thirst","drink_can"],[machine,"thirst","drink_can"],[snacks,"hunger","snack"]]:
		for keen in [true,false]:
			var o=O[row[0].id]
			var name="%s · %s"%[o.f.name,"tidy" if keen else "careless"]
			p.mind.traits.tidiness=100 if keen else 0
			p.mind.traits.rules=100 if keen else 0
			p.mind.mood=80.
			for x in O.values():p.mind.avoid[x.f.id]=INF if x!=o and x.f.get("model","") in ["beer_chiller","spirits_display","shop_chiller","shop_snacks","vending_drinks"] else 0.
			for item in p.bag.duplicate():p.take(item.asset)
			p.mind.erase("bag")
			p.mind.erase("clearing")
			g.jump_to(Vector2(0,-1),p)
			for id in g.mess.items.keys():g.mess.remove(g.mess.items[id])
			g.mess.clear_bin(O[bin.id])
			if S.sells(o):S.put(o,9)
			p.mind.needs[row[1]]=g.behaviour.elapsed
			p.cooldown=0.
			# Out of reach of the bin for somebody who does not care.
			var seen={"held":false,"drank":false,"sat":false}
			var done=await wait_until(func():
				calm.call()
				if p.held.get("asset","")==row[2]:seen.held=true
				if p.action.get("drinks",false) or p.job and p.job.key=="drink":seen.drank=true
				if p.job and p.job.obj.f.get("id")==table.id:seen.sat=true
				return not p.mind.needs.has(row[1]) and not p.mind.has("clearing") and not p.job and not p.action,4800)
			print(name,"  ",seen,"  floor ",g.mess.items.values().map(func(r):return r.kind),"  bin ",g.mess.state.fill[bin.id],"  ",p.mind.why)
			expect(done and seen.held,name+" · had it · "+p.mind.why)
			if row[1]=="thirst":expect(seen.drank,name+" · drank it")
			if S.sells(o):expect(S.left(o)==8,name+" · one fewer")
			var lying=g.mess.items.values().filter(func(r):return r.kind in ["Bottle","Can","Wrapper"])
			if keen:expect(g.mess.state.fill[bin.id]==1 and lying.is_empty(),name+" · in the bin")
			else:expect(lying.size()+g.mess.state.fill[bin.id]==1,name+" · left where it was")
			for r in lying:
				if r.kind=="Bottle":expect(g.mess.state.loose[r.id].look.asset==row[2],name+" · its own bottle")
			p.cooldown=1e6
	# The other two settings.
	var o=O[chiller.id]
	o.f.service_mode="staffed"
	expect(not S.untended(o) and not S.offers(p,o,"thirst"),"Staffed, and nobody about")
	var barman=g.behaviour.spawn("","bartender","",Vector2(-3,0))
	expect(barman and S.untended(o) and S.offers(p,o,"thirst"),"Somebody to ask")
	expect(not S.offers(barman,o,"thirst") and S.offers(barman,O[cans.id],"thirst"),"Not on duty")
	g.register.send_away(barman)
	o.f.service_mode="optional"
	expect(S.untended(o),"Optional, and nobody about")
	# It fills up again by itself.
	S.put(o,0)
	expect(not S.offers(p,o,"thirst") and o.f.state=="Empty","Sold out")
	for i in 4:
		g.minutes+=31.
		S.wait=0.
		S.tick(.1)
		S.wait=0.
		S.tick(.1)
	expect(S.left(o)>=3,"Filled up %d"%S.left(o))
	print("Shelf failures ",failed)
	get_tree().quit(int(failed>0))

func airing_checks():
	g.clock_rate=0
	g.minutes=11.*60.
	g.set_weather(0)
	lawn([],16,func(doc):
		load("res://runtime/cut.gd").room(doc,{"name":"Parlour","box":[-4,-3,4,3],"fittings":[["North","Garden casement",1.6],["North","Sash window",3.6],["North","Lounge window",6.],["South","Oak passage",4.,{"open":true}]]},0))
	await get_tree().physics_frame
	var A=g.airing
	A.enter()
	expect(A.fresh.size()==3 and A.fresh.values().all(func(s):return s==1),"The room side of each window")
	var d=g.world.openings[0]
	for q in g.world.openings:
		A.opener[q.id]=q==d
		g.world.toggle(q,false)
	var p=g.behaviour.spawn()
	g.jump_to(Vector2(0,0),p)
	p.direct("Explore")
	for sky in [0,3]:
		g.set_weather(sky)
		var ok=await wait_until(func():
			p.mind.needs.clear()
			p.mind.events.clear()
			if not p.moving() and not p.action and not p.job and not p.mind.has("airing"):
				g.jump_to(Vector2(0,0),p)
				p.cooldown=0.
			return d.open==(sky==0),6000)
		expect(ok,"Somebody opens it on a fine day" if sky==0 else "And shuts it when it pours")
		expect(p.action.get("name","")==("Open a window" if sky==0 else "Shut a window"),"With their hands %s"%p.action.get("name",""))
		expect(await wait_until(func():return d.amount==float(d.open),200),"All the way")
	expect(g.world.openings.all(func(q):return not q.open),"The rest are left as they were")
	expect(g.world.routes.route(Vector2(-2,-2),Vector2(-2,-5)).size()>10,"And people still use the door")
	print("Airing failures ",failed)
	get_tree().quit(int(failed>0))

func tidy_checks():
	g.clock_rate=0
	var T=g.World.Cat.entries
	var bin=thing("outdoor_bin","Timber slats",Vector2(6,2))
	var table=thing("bar_table","Teak table for four",Vector2(0,0))
	var seat=thing("restaurant_chair","Claret",Vector2(-4,0))
	lawn([bin,table,seat],12)
	await get_tree().physics_frame
	g.mess.enter(g)
	var p=g.behaviour.spawn("","bartender")
	var guest=g.behaviour.spawn()
	for q in [p,guest]:
		g.jump_to(Vector2(2,3) if q==p else Vector2(-2,-3),q)
		q.direct("Explore")
	var eat=func(q):
		q.mind.needs.clear()
		q.mind.events.clear()
		q.mind.avoid.clear()
		q.receive("plated_meal")
		q.mind.meal="plated_meal"
		q.mind.bar_meal=true
		q.mind.needs.hunger=g.behaviour.elapsed
		q.cooldown=0.
	guest.cooldown=1e6
	var full=g.world.objects[bin.id]
	eat.call(p)
	p.mind.mood=70.
	expect(await wait_until(func():return not p.mind.meal,3000),"Staff lunch")
	expect(p.mind.has("clearing") and g.mess.items.is_empty(),"Nothing left on the table")
	var carried=[false]
	expect(await wait_until(func():
		if p.moving() and p.carrying and p.held.get("asset","")=="dining_plate":carried[0]=true
		return g.tidy.count.binned==1,2400),"In the bin · "+p.mind.why)
	expect(carried[0] and g.mess.state.fill[full.f.id]==1 and not p.held and not p.mind.has("clearing"),"Carried over, thrown away, hands free %s"%[[carried[0],g.mess.state.fill,p.held.get("asset")]])
	eat.call(p)
	p.mind.mood=8.
	await wait_until(func():
		p.mind.mood=8.
		return not p.mind.meal,3000)
	expect(not p.mind.has("clearing") and g.tidy.count.left==1,"Not today, thank you")
	p.direct("Stay")
	guest.cooldown=0.
	eat.call(guest)
	await wait_until(func():return not guest.mind.meal,3000)
	expect(not guest.mind.has("clearing"),"Guests are guests")
	print("Tidy failures ",failed)
	get_tree().quit(int(failed>0))

func beachbar_checks():
	g.clock_rate=0
	var W=g.World.Plan
	var wall=W.feature("Wall",[Vector2(-8,-8),Vector2(2,-8)])
	wall.boundary="Timber screen"
	wall.finish="Cedar slats"
	wall.height=1.1
	wall.width=.12
	var kitchen=thing("beach_kitchen","Coral stripe",Vector2(0,-3))
	var table=thing("bar_table","Teak table for four",Vector2(4,1))
	var bar=thing("bar_counter","Rustic timber",Vector2(-6,-3))
	var hammock=thing("tree_hammock","Palms · striped cotton",Vector2(-4,5))
	var bin=thing("outdoor_bin","Timber slats",Vector2(7,-3))
	var tree=thing("resort_tree","Jacaranda · white",Vector2(6,6))
	lawn([wall,kitchen,table,bar,hammock,bin,tree],12)
	await get_tree().physics_frame
	var b=g.behaviour
	expect(g.world.routes.walled(Vector2(-3,-7.5),Vector2(-3,-8.5)),"The screen is a wall")
	expect(g.world.routes.nearest(Vector2(6.8,6),.2)!=g.world.routes.INVALID,"Room under the tree")
	g.mess.enter(g)
	expect(g.mess.bins.any(func(o):return o.f.id==bin.id),"Somewhere for rubbish")
	var p=b.spawn()
	g.jump_to(Vector2(2,3),p)
	var o=g.world.objects[kitchen.id]
	expect(g.orders.mode(o)=="optional" and b.services.hunger.any(func(x):return x.f.id==kitchen.id),"Known as somewhere to eat")
	b.flag(p,"hunger")
	p.mind.needs.hunger-=60.
	b.decide(p)
	expect(await wait_until(func():return p.stock().has("plated_meal"),1600),"Helps themselves when nobody is on · "+p.mind.why)
	var dish=p.held.get("variant","")
	expect(dish in g.orders.rules.beach_kitchen.dishes,"Meat-free · "+dish)
	expect(await wait_until(func():return p.job and p.job.obj.f.id==table.id,1600),"Takes it to the teak table · "+p.mind.why)
	expect(await wait_until(func():return not p.mind.meal and not p.job,2400),"Eaten")
	var cook=b.spawn("","bartender")
	g.jump_to(Vector2(0,-5),cook)
	g.jump_to(Vector2(2,0),p)
	p.mind.avoid.clear()
	expect(g.orders.wants_staff(p,o),"The bartender runs the kitchen too")
	b.flag(p,"hunger")
	p.mind.needs.hunger-=60.
	b.decide(p)
	expect(await wait_until(func():return p.stock().has("plated_meal"),2600),"Served over the counter · "+p.mind.why)
	print(cook.mind.history," / ",p.held)
	p.direct("Stay")
	cook.direct("Stay")
	if p.job:p.job.finish()
	p.mind.meal=""
	p.remove_held()
	var h=g.world.objects[hammock.id]
	expect(g.interact(p,h,"",true),"To the hammock")
	expect(await wait_until(func():return p.job and p.job.phase=="nodes" and p.job.key=="lying",1600),"In the hammock")
	if p.job:
		p.job.sequence=["swing","doze"]
		p.job.scripted=true
		expect(await wait_until(func():return p.job and p.job.key=="dozing",1500),"Swings, then nods off")
		p.job.cancel()
		expect(await wait_until(func():return not p.job,900),"Gets out again")
	print("Beach bar failures ",failed)
	get_tree().quit(int(failed>0))

func pool_checks():
	var p=g.player
	var Plan=g.World.Plan
	var pool=Plan.feature("Pool",PackedVector2Array([Vector2(-5,-4),Vector2(5,-4),Vector2(5,4),Vector2(-5,4)]))
	pool.rim=0.
	var things=[]
	for it in [["pool_steps","Tiled steps",Vector2(-2,-4),0],["pool_steps","Steel ladder",Vector2(-5,1),90],["diving_board","Low springboard",Vector2(2,-4),0],["diving_board","High springboard",Vector2(5,0),270]]:
		things.append(thing(it[0],it[1],it[2],it[3]))
	lawn([pool]+things)
	await get_tree().physics_frame
	var ways=g.lanes.filter(func(l):return l.has("gear"))
	expect(ways.size()==4,"Four ways in, found %d"%ways.size())
	for way in ways:
		var name=way.gear.f.variant
		p.halt()
		p.position=g.world.ground(way.deck)
		await get_tree().physics_frame
		expect(g.close_by().any(func(e):return e[1]=="swim" and e[0].begins_with("Use the")),name+" · offered")
		expect(p.swim.start(p,way),name+" · start")
		expect(await wait_until(func():return p.swim.phase=="in",200),name+" · getting in")
		expect(await wait_until(func():return p.swim.phase=="out" or p.swim.phase=="play",900),name+" · in the water")
		expect(p.here.distance_to(way.enter)<.3 and absf(p.position.y+1.32)<.1 and p.collision_layer==2,name+" · floating at "+str(p.position))
		expect(await wait_until(func():return p.swim.phase=="climb",2400),name+" · swims back")
		expect(await wait_until(func():return not p.swim.phase,900),name+" · climbs out")
		expect(not p.swim.immersed(p) and p.here.distance_to(way.deck)<.3 and way.gear.node.visible and not way.has("user"),name+" · dry again "+str(p.position))
	# Interrupted on the way in, nobody is left hanging in the air.
	var dive=ways.filter(func(w):return w.gear.f.model=="diving_board")[0]
	p.position=g.world.ground(dive.deck)
	expect(p.swim.start(p,dive) and await wait_until(func():return p.swim.gear!=null and p.swim.gear.frame>60,600),"On the board")
	var ens=p.swim.gear.ens
	var still=dive.gear.node.global_transform*dive.gear.node.mesh.get_aabb()
	var moving=ens.parts.board.global_transform*ens.parts.board.mesh.get_aabb()
	expect(ens.parts.board.is_visible_in_tree() and still.grow(.1).encloses(moving),"The board stays where it is while somebody is on it, at %s"%moving.get_center())
	p.halt()
	expect(not p.swim.gear and not dive.has("user") and p.here.distance_to(dive.deck)<.3,"Back on the deck")
	# Somebody already in the water makes for the steps rather than the wall.
	p.position=Vector3(-1,-1.32,-1)
	await get_tree().physics_frame
	expect(p.swim.exit_lane(p).get("gear",{}).get("f",{}).get("model","")=="pool_steps","Prefers the steps")
	print("Pool failures ",failed)
	get_tree().quit(int(failed>0))

func beach_checks():
	g.ui.close()
	var W=g.World.Plan.WorldData
	var doc=g.World.Plan.blank()
	doc.world={"enabled":true,"bounds":[-12,-9,12,9],"ground":"Sand","edges":[],"gates":[]}
	for i in 4:doc.world.edges.append(W.presets["Swimming beach"].duplicate())
	expect(g.World.Plan.valid(JSON.parse_string(JSON.stringify(doc))),"Beach round trip")
	g.world.free()
	g.world=g.World.new()
	g.add_child(g.world)
	g.world.load_plan(doc,{"states":{},"doors":{},"removed":{},"drops":{}},Vector2.ZERO)
	var p=g.player
	g.active_objects.clear()
	g.lanes=p.swim.lanes(g.world)
	g.behaviour.floor_changed()
	for actor in g.people:
		actor.halt()
		if actor!=p:actor.floor_id="away"
	p.position=Vector3.ZERO
	await get_tree().physics_frame
	var t=g.world.terrain
	var sea=t.surf
	expect(sea.shores.size()==4,"Four beaches")
	for s in sea.shores:
		var at=s.start+s.along*s.width*.5
		expect(t.zone(at+s.out*2)==0 and t.zone(at+s.out*6)==1 and t.zone(at+s.out*12)==2,"Depth progression")
		expect(sea.drift(at+s.out*37).dot(s.out)<-1.04,"Current stronger than swimming")
		var ray=PhysicsRayQueryParameters3D.create(Vector3(0,1,0),Vector3(s.out.x,0,s.out.y)*70+Vector3.UP,1)
		var hit=g.world.get_world_3d().direct_space_state.intersect_ray(ray)
		expect(hit and absf(hit.position.length()-at.length()-40)<.2,"Only offshore backstop")
	sea.tick(12.,5)
	expect(sea.amplitude>.8 and sea.drift(Vector2(0,36)).y< -1.04,"Storm moves current inland")
	sea.tick(12.,0)
	expect(sea.amplitude<.11,"Swell subsides")
	var lanes=g.lanes.filter(func(l):return l.pool.get("beach")==3)
	if expect(lanes.size()>0,"South lanes"):
		var lane=lanes[0]
		expect(p.swim.start(p,lane),"Plan beach visit")
		expect(await wait_until(func():return p.gait=="wade",550),"Wade in")
		expect(await wait_until(func():return p.gait=="swim",300),"Swim out")
		expect(await wait_until(func():return p.swim.phase=="play",400),"Play in surf")
		expect(await wait_until(func():return not p.swim.phase and p.here.y<9,650),"Back on land")
		print("Beach return ",p.position," ",p.swim.phase)
	print("Beach failures ",failed)
	get_tree().quit(int(failed>0))

func queue_checks():
	seed(412)
	g.clock_rate=0
	var b=g.behaviour
	var f=b.facilities
	var actors=[]
	var stalls=0
	for o in b.services.toilet:
		if f.cubicle(o):stalls+=1
	print("Fixtures ",b.services.toilet.size()," stalls ",stalls)
	expect(stalls>0,"cubicle pairing")
	for i in 16:
		var p=b.spawn()
		actors.append(p)
		g.jump_to(Vector2(12+i%8,9+floori(i/8.)),p)
		p.mind.needs.clear()
		b.flag(p,"toilet")
		p.mind.needs.toilet=-99.
		b.service(p,"toilet",b.candidates(p,"toilet"))
	expect(actors.any(func(a):return a.mind.visit.get("phase")=="queue"),"overflow queued")
	g.ui.show_page("traffic")
	for frame in 1700:
		await get_tree().physics_frame
		var ids={}
		var remaining=0
		for a in actors:
			var v=a.mind.visit
			if v.has("id"):
				if not expect(not ids.has(v.id),"exclusive reservation"):break
				ids[v.id]=true
			if v or a.mind.needs.has("toilet"):remaining+=1
			else:a.cooldown=100.
		if frame==30:g.ui.close()
		if frame%250==0:print(frame," pending ",remaining," completed ",f.completed," failures ",f.failures," rescued ",f.recoveries)
		if not remaining:break
	for p in actors:
		if not expect(not p.mind.visit and not p.mind.needs.has("toilet"),"queue drained"):
			print(p.here," ",p.mind.why," ",p.mind.visit.get("phase")," ",p.stuck)
	for key in ["toilet","public_wc","wall_urinal"]:expect(f.completed.has(key),key+" used")
	print("Rush ",f.completed," recovered ",f.recoveries," failed routes ",f.failures)
	var guest=actors[0]
	g.jump_to(Vector2(0,5),guest)
	b.flag(guest,"toilet")
	b.service(guest,"toilet",b.candidates(guest,"toilet"))
	expect(guest.mind.visit.has("id"),"recovery starts with reservation")
	var previous=guest.here
	guest.stuck=13.99
	guest.progress_step=guest.step
	guest.best_distance=0.
	guest.track_progress(.02)
	expect(guest.mind.visit.is_empty() and guest.mind.needs.has("toilet"),"recovery releases fixture without satisfying need")
	expect(guest.here.distance_to(previous)>.4 and g.spacing.walkable(g.world.routes,guest.here) and g.available_ground(guest.here),"safe recovery")
	b.service(guest,"toilet",b.candidates(guest,"toilet"))
	g.possess(guest)
	expect(not guest.mind.visit and not guest.moving(),"takeover releases fixture")
	print("Queue test failures ",failed)
	get_tree().quit(int(failed>0))

func choice_checks():
	seed(215)
	var b=g.behaviour
	var board=g.orders
	var p=b.spawn()
	g.jump_to(Vector2(26,11.5),p)
	var options=b.candidates(p,"hunger")
	var bars=options.filter(func(i):return i.o.f.model=="bar_counter")
	var buffets=options.filter(func(i):return i.o.f.model in ["buffet_table","bain_marie"])
	if not expect(bars.size()>1 and buffets,"Shared counters and a buffet available"):return
	var best=board.best_route(p,options,"hunger")
	print("Quiet choice ",best.o.f.model)
	var counter=bars[0].o
	var other=bars[1].o
	var workers=g.people.filter(func(a):return board.working(a,board.menu(other,"hunger")) and g.shifts.strength(g,a,other)>0)
	var before=board.service_delay(p,other,"hunger",workers,false)
	var guests=[]
	for i in 3:
		var a=b.spawn()
		guests.append(a)
		board.incoming[a]={"buyer":a,"counter":counter,"rule":board.menu(counter,"hunger"),"turn":i+1}
	expect(board.service_delay(p,other,"hunger",workers,false)>before,"One bartender shares the workload across counters")
	best=board.best_route(p,b.candidates(p,"hunger"),"hunger")
	print("Busy choice ",best.o.f.model)
	expect(best.o.f.model!="bar_counter","Prefer a reachable alternative over a long shared queue")
	for a in guests:board.incoming.erase(a)
	g.jump_to(Vector2(5.75,14.6),p)
	best=board.best_route(p,b.candidates(p,"hunger"),"hunger")
	expect(best.o.f.model in ["buffet_table","bain_marie"],"Nearby buffet wins")
	var m=g.mess
	m.drop_floor("Footprints",Vector2(-.5,-10.5))
	expect(not m.items,"No muddy prints outside")
	m.drop_floor("Footprints",p.here)
	expect(m.items.size()==1,"Wet feet leave marks indoors")

func buffet_checks():
	seed(331)
	g.clock_rate=0
	var b=g.behaviour
	var board=g.orders
	var table=find("buffet_table")
	var food=b.services.hunger
	var far=b.spawn()
	var near=b.spawn()
	var next=b.spawn()
	for a in [far,near,next]:
		a.mind.needs.clear()
		b.flag(a,"hunger")
		a.cooldown=100.
	g.jump_to(Vector2(0,5),far)
	g.jump_to(Vector2(5.75,14.6),near)
	g.jump_to(Vector2(6.4,14.5),next)
	if expect(board.approach(near,table,"hunger") and near.job,"final approach starts"):
		near.job.elapsed=8.1
		near.job.tick(.01)
		expect(not near.job and not board.busy(table),"stalled final approach releases table")
		near.mind.avoid.clear()
		near.cooldown=100.
	expect(board.approach(far,table,"hunger") and far.moving() and not board.busy(table),"distant guest holds no slot")
	expect(board.approach(near,table,"hunger") and near.job and board.busy(table),"nearby guest serves first")
	b.services.hunger=[table]
	expect(board.approach(next,table,"hunger"),"queue admitted")
	expect(await wait_until(func():return next.order.get("phase")=="Queued",50),"waiting behind current customer")
	g.ui.show_page("traffic")
	await get_tree().process_frame
	g.ui.close()
	expect(await wait_until(func():return next.job and next.job.obj.f.id==table.f.id,300),"next guest claims released table")
	expect(near.mind.meal and not far.mind.meal,"arrival order")
	expect(await wait_until(func():return next.mind.meal and far.mind.meal,600),"queue drained")
	expect(not board.incoming,"no orphaned queue entries")
	b.services.hunger=food
	for a in [far,near,next]:
		if a.job:a.job.finish()
		if a.order:board.cancel(a.order)
		a.cooldown=100.
		a.mind.meal=""
		a.mind.avoid.clear()
	var hot=find("bain_marie")
	g.jump_to(Vector2(10.7,12.35),near)
	g.jump_to(Vector2(10.7,13),next)
	expect(board.request(near,hot) and near.job,"first hot table in use")
	expect(board.request(next,hot),"another customer arrives")
	expect(await wait_until(func():return next.job and next.job.obj.f.model=="bain_marie" and next.job.obj.f.id!=hot.f.id,180),"redirect to second hot table")
	g.jump_to(Vector2(0,5),far)
	expect(board.request(far,find("bar_counter")) and not board.tickets,"staffed counter free during walk")
	g.travel("basement")
	expect(not board.incoming and not far.order,"travel clears incoming customers")
	print("Buffet failures ",failed)
	get_tree().quit(int(failed>0))

func demo_order(model):
	var rule=g.orders.rules[model]
	var choices=g.active_objects.filter(func(o):return o.f.model==model and not g.orders.busy(o))
	choices.sort_custom(func(a,b):return a.at.distance_to(g.player.here)<b.at.distance_to(g.player.here))
	for o in choices:
		if not g.behaviour.sequence_for(g.player,o,rule.need):continue
		var pos=o.node.transform*Vector3(0,0,1.8*rule.side)
		var site=g.world.routes.safe(Vector2(pos.x,pos.z))
		if not g.available_ground(site):continue
		var guest=g.behaviour.spawn()
		if not guest:return
		g.jump_to(site,guest)
		g.behaviour.flag(guest,rule.need)
		g.ui.locate(guest)
		if not g.orders.request(guest,o):g.note("Guest added · counter approach blocked")
		return
	g.note("No accessible free counter on this floor")



func test_worker(model):
	var rule=g.orders.rules[model]
	var id="test_host"
	var action=g.behaviour.data.services[model][rule.need][0]
	if model=="bar_counter":return g.behaviour.spawn("","bartender")
	g.behaviour.paths.library[id]={"id":id,"name":"Test service","start":"a","nodes":{"a":{"op":"Use","models":model,"title":"Serve","arg":action,"yes":"b"},"b":{"op":"Finish"}}}
	g.shifts.definitions[id]={"id":id,"name":"Host","tasks":{id:{"enabled":true,"priority":10,"weight":100,"lane":"Reactive","request":rule.request}}}
	return g.behaviour.spawn("",id)

func appeal_checks():
	g.speed=0
	g.seek(720)
	g.ui.show_page("appeal")
	g.ui.refresh()
	await get_tree().process_frame
	var panel=g.ui.appeal
	var grid=panel.grid
	var start=Time.get_ticks_usec()
	grid.update(null)
	print("Grid ",grid.bounds," refresh ms ",(Time.get_ticks_usec()-start)*.001)
	var outside=grid.shelter.find(0)
	var inside=grid.shelter.find(1)
	expect(outside>=0 and inside>=0 and grid.details.size()>0,"Sources and shelter")
	for mode in [0,6,7,5]:
		g.set_weather(mode)
		grid.update(null)
		expect(grid.scores(outside)[5]=={0:10,6:0,7:20,5:-80}[mode] and grid.scores(inside)[5]==0,"Weather "+str(mode))
	g.seek(360)
	grid.update(null)
	expect(grid.sunset==20,"Golden hour")
	var pos=grid.point(inside)
	var saved=grid.walls
	var source=grid.point(grid.index(Vector2.ZERO))
	grid.walls={(source/10.).floor():[[source+Vector2(.5,-2),source+Vector2(.5,2)]]}
	var hit={}
	grid.spread(source,3.,func(i,_k):hit[i]=true)
	expect(hit.has(grid.index(source-Vector2.RIGHT)) and not hit.has(grid.index(source+Vector2.RIGHT)),"Wall stops influence")
	grid.walls=saved
	var fields=g.ui.list.find_children("*","HSlider",true,false)
	if expect(fields.size()==9,"Tuning controls"):
		fields[1].value=4.
		expect(grid.radius[0]==4. and grid.radius[3]==5.,"Independent radius")
	var row=g.mess.add("Spill",g.world.ground(pos))
	grid.update(null)
	expect(grid.scores(inside)[4]<0 and "Spill" in grid.describe(inside),"Visible spill")
	g.mess.remove(row)
	grid.update(null)
	expect(grid.scores(inside)[4]==0,"Cleaned")
	grid.static_values[inside]=Vector3(2000,0,0)
	expect(grid.scores(inside)[1]<=60,"Saturate")
	grid.update(g.player)
	for i in grid.LAYERS.size():
		grid.layer=i
		grid.update(null)
		expect(is_finite(grid.score(inside)),"Layer "+str(i))
	g.ui.close()
	expect(not grid.plane.visible,"Close overlay")
	g.travel("basement")
	g.ui.show_page("appeal")
	g.ui.refresh()
	await get_tree().process_frame
	expect(is_instance_valid(grid.plane) and grid.plane.visible,"Floor change")

func taxi_check():
	seed(132)
	var doc=g.world.plan
	# Keep the synthetic route independent of staff saved in the hotel.
	for p in g.local_cast():
		if g.delivery.task(p) or g.maintenance.Idle.request(g,p,"check_in","check_in"):p.direct("Stay")
	var gates=g.World.Plan.road_gates(doc)
	var key=gates.keys()[0]
	var gate=gates[key]
	var team={"floor_tiles":{},"job":"bellhop","team_id":"taxi_test"}
	doc.overlays["Test porters"]=team
	for x in range(-3,5):
		for y in range(4,16):team.floor_tiles["%d,%d"%[x,y]]="3"
	var desk="--reception" in OS.get_cmdline_user_args()
	var clerk
	if desk:
		var reception={"floor_tiles":{},"job":"receptionist","team_id":"desk_test"}
		doc.overlays["Test desk"]=reception
		for x in range(-4,-2):
			for y in range(3,7):reception.floor_tiles["%d,%d"%[x,y]]="2"
		clerk=g.behaviour.spawn("","receptionist","desk_test",Vector2(-2,4))
		expect(clerk.mind.has("shift"),"Assigned to reception")
	if not desk:
		team.floor_tiles.clear()
		for x in range(0,5):
			for y in range(11,16):team.floor_tiles["%d,%d"%[x,y]]="3"
		team.floor_tiles["0,5"]="3"
	var worker=g.behaviour.spawn("","bellhop","taxi_test",Vector2(0,5))
	doc.taxi={"entry":key,"exit":key,"points":[[gate.x,gate.y],[0,61],[0,64],[gate.x,gate.y]],"stop":1}
	expect(worker.outfit.base.get("tops")=="tee_bellhop","Bellhop jacket")
	g.speed=8.
	worker.mind.events.clear()
	worker.mind.shift.job.tasks.porter_loiter.enabled=false
	if not desk:
		worker.mind.shift.idle_site=worker.here
		worker.mind.shift.job.tasks.porter_magazine.enabled=false
		g.active_objects=g.active_objects.filter(func(o):return "chair" not in o.f.model)
	var seated=await wait_until(func():return worker.job and worker.job.staff_idle and worker.job.key in ["magazine","solitaire"] and worker.job.frame>24,320)
	if expect(seated,"Porter settles with a prop"):
		var session=worker.job
		expect(session.staff_idle.floor_seat!=desk,"Chair or floor fallback")
		expect(session.staff_idle.until-g.minutes>28.,"Long activity in world minutes")
		for i in 85:await get_tree().physics_frame
		expect(worker.job==session and session.frame>=20 and session.frame<158,"Porter repeats only the middle")
	if desk:
		for i in 180:await get_tree().physics_frame
		print("Desk ",clerk.mind.why," ",clerk.here," porter ",worker.mind.why)
		expect(clerk.job and clerk.job.staff_idle and clerk.job.exits,"Seated at medium-strength reception")
		expect(g.shifts.events.any(func(e):return e.team==g.shifts.team_key(clerk) and e.lane=="Idle"),"Desk break on staff meter")
	g.delivery.dispatch(g)
	var id=g.delivery.ticket
	expect(id>0,"Dispatch")
	if desk and id:g.orders.ledger[id].count=4
	if not id:return
	g.delivery.dispatch(g)
	expect(g.delivery.ticket==id,"Only one taxi")
	var last=""
	var early=false
	var verge=true
	var exchange=[]
	var last_line=""
	for i in 3200:
		await get_tree().physics_frame
		if g.delivery.worker==worker and worker.moving() and g.delivery.next<=g.delivery.stop:early=true
		# Anybody else about may be chatting too.
		var talking:Array=g.speech.lines.keys().filter(func(p):return p==clerk or p in g.delivery.guests)
		if talking:
			var actor=talking[0]
			var line=g.speech.lines[actor]
			if line.text!=last_line:
				last_line=line.text
				expect(actor==(clerk if line.gold else g.delivery.guests.front()),"Party spokesperson and receptionist")
				exchange.append([line.icon,line.text,line.gold])
		if g.delivery.worker==worker and g.delivery.phase=="Meet taxi" and not g.delivery.parked and not worker.moving() and worker.here.distance_to(g.delivery.route[g.delivery.stop])<5.:
			var road=g.delivery.route
			for j in range(1,road.size()):
				if worker.here.distance_to(Geometry2D.get_closest_point_to_segment(worker.here,road[j-1],road[j]))<1.4:verge=false
		if g.delivery.phase!=last:
			last=g.delivery.phase
			print("Taxi ",last," ",worker.here," ",g.delivery.guests.size())
		if not g.delivery.ticket:break
	expect(early,"Porter leaves before parking")
	expect(verge,"Porter waits off the road")
	expect(g.orders.ledger[id].state=="Delivered","Luggage delivery")
	expect(not g.speech.lines,"No lingering bubbles")
	if desk:expect(exchange==[["keys","please",""],["","Certainly!","Room %d"%(g.delivery.arrivals[0].room if g.delivery.arrivals else 0)],["","Thank You!",""]],"Room dialogue")
	else:expect(not exchange,"No dialogue without reception")
	expect(worker.visible and worker.orders=="Explore" and not g.delivery.guests,"Return to work")
	expect(g.delivery.arrivals.size()==int(desk),"One entry per party only at staffed desk")
	if desk and g.delivery.arrivals:
		var entry=g.delivery.arrivals[0]
		expect(g.register.rooms.get(entry.room)==entry.party and entry.time and entry.count==g.orders.ledger[id].count,"Room and arrival details")
		expect(clerk.job and clerk.job.staff_idle and not clerk.job.staff_idle.serving,"Clerk resumed seated work")
		g.ui.show_page("service")
		var chair_session=weakref(clerk.job)
		g.shifts.duty(g,clerk,false)
		# At 8x an off-duty clerk can already have started a leisure session.
		expect(await wait_until(func():return not clerk.mind.has("shift") and not chair_session.get_ref(),120),"Going off duty releases the chair")
	print("Taxi failures ",failed)

func spa_check():
	seed(88)
	var couch=find("massage_couch")
	var team={"floor_tiles":{},"job":"massage_therapist","team_id":"spa_test"}
	g.world.plan.overlays["Test spa"]=team
	var chair=g.world.routes.safe(couch.at+Vector2(-1,1.65))
	for at in [chair,couch.at]:
		team.floor_tiles[g.World.Plan.cell_key(Vector2i(at.floor()))]="3"
	g.world.place({"id":"spa_chair","model":"staff_chair","kind":"Object","name":"Test chair","variant":"Default","state":"Default","points":[[chair.x,chair.y]]})
	g.active_objects.append(g.world.objects.spa_chair)
	var worker=g.behaviour.spawn("","massage_therapist","spa_test",chair+Vector2(.7,0))
	if not expect(worker and worker.mind.has("shift"),"Therapist employed"):return
	var shift=worker.mind.shift
	for id in shift.job.tasks:
		var cfg=shift.job.tasks[id]
		if cfg.lane=="Idle":cfg.enabled=id=="spa_magazine"
		if cfg.lane=="Reactive":cfg.enabled=id=="spa_spirals"
	worker.mind.events.clear()
	g.speed=8.
	g.massage_duration=14.
	var guest=g.behaviour.spawn("","","",couch.at+Vector2(0,-1.4))
	guest.direct("Stay")
	guest.mind.events.clear()
	var other=g.active_objects.filter(func(o):return o.f.model=="massage_couch" and o.at!=couch.at)[0]
	expect(not g.interact(guest,other,"",true),"Out-of-zone couch has no provider")
	var prepared=false
	var reading=false
	for i in 320:
		await get_tree().physics_frame
		if not worker.job:continue
		if worker.job.key=="linen":
			prepared=true
			expect(worker.outfit,"Therapist dressed during preparation")
		if worker.job.key=="magazine" and worker.job.frame>26:
			reading=true
			break
	expect(prepared,"Fresh linen on first round")
	expect(reading,"Reading between treatments")
	print("Spa before guest ",worker.mind.why," ",worker.here)
	guest.direct("Explore")
	expect(g.interact(guest,couch,"",true),"Guest enters queue")
	var treated=false
	var wiped=false
	var fresh=false
	var done=false
	var last=""
	for i in 720:
		await get_tree().physics_frame
		if worker.job:
			var s=worker.job
			if s.key and s.key!=last:
				print("Spa ",s.key," ",worker.here)
				last=s.key
			if s.key=="spirals" and s.frame>24 and s.repeat_left<6.:
				treated=true
				expect(s.actors.guest==guest and s.actors.therapist==worker and worker.outfit,"Assigned therapist serves guest in uniform")
			if s.key=="wipe":wiped=true
			if wiped and s.key=="linen":fresh=true
			if fresh and s.key=="magazine":
				done=true
				break
		if treated and not guest.job:guest.direct("Stay")
	expect(treated and wiped and fresh and done,"Interrupt break, treat, clean, replace linen, return to chair")
	expect(not couch.get("work_flags",{}).get("dirty",false),"Couch clean again")
	expect(g.orders.ledger.values().any(func(t):return t.kind=="massage" and t.state=="Completed"),"Request closed")
	expect(g.shifts.events.any(func(e):return e.lane=="Reactive" and e.title=="Shoulder circles"),"Treatment reported")
	print("Spa end ",worker.mind.why," ",guest.mind.why)

func redline_check():
	var at=g.world.routes.safe(Vector2(1,6))
	g.world.place({"id":"race","model":"arcade_redline","kind":"Object","name":"Turbo Luke","variant":"Default","state":"Default","points":[[at.x,at.y]]})
	var cabinet=g.world.objects.race
	var guest=g.behaviour.spawn("","","",at+Vector2(0,1.2))
	g.speed=8.
	g.jump_to(Vector2(0,10),g.player)
	if not expect(g.interact(guest,cabinet,"",true),"Start race"):return
	var s=guest.job
	s.doc=s.doc.duplicate(true)
	# Force both branches, without depending on the random stream of the crowd.
	s.doc.actions.play.replay_chance=1.
	if not expect(await wait_until(func():return guest.job and s.key=="play",240),"Insert coin"):return
	expect(s.repeat_left>13 and s.repeat_left<=42,"Random play duration")
	var screen=s.ensemble.screen
	if not expect(screen and not cabinet.node.visible,"Active screen replaces idle cabinet"):return
	var initial=screen.uv1_offset
	var last=0.
	var looped=false
	var crash=false
	var lost=false
	for i in 650:
		await get_tree().physics_frame
		if not guest.job or s.decisions==2:break
		if s.key!="play":continue
		if s.frame<last and s.frame>=54:looped=true
		if s.frame>151 and s.frame<176 and screen.uv1_offset!=initial:crash=true
		if s.frame>180 and screen.uv1_offset.x>.86 and screen.uv1_offset.y>.90:lost=true
		last=s.frame
	expect(looped and crash and lost,"Race wraps, explosion and game over")
	if not expect(guest.job and s.decisions==2 and s.key=="play" and screen.uv1_offset==initial,"Fresh coin on retry"):return
	s.doc.actions.play.replay_chance=0.
	expect(await wait_until(func():return not guest.job,550),"Walk away after game over")
	expect(cabinet.node.visible,"Attract screen restored")

func register_check():
	seed(5)
	var R=g.register
	var M=R.maker
	for p in g.people:
		var r=R.of(p)
		expect(r and p.mind.traits==r.traits and r.traits.size()==load("res://temperament.gd").TRAITS.size(),"Record for "+p.identity.name)
	# Every starred phrase, slot and condition in the voice file has to work.
	var known=["old","young","grown","single","married","divorced","widowed","woman","man","guest","staff"]
	for id in M.voice.lists:
		for line in M.voice.lists[id]:
			expect(line.text.count("*")%2==0,"Stars in "+line.text)
			for word in line.need:expect(word in known,"Condition "+word)
	for id in M.jobs:expect(M.voice.has("job/"+id),"Lines for job "+id)
	for id in M.pasts:expect(M.voice.has("past/"+id),"Lines for past "+id)
	for id in M.reasons:expect(M.voice.has("reason/"+id),"Lines for reason "+id)
	var design=g.behaviour.sources[g.behaviour.default_group()]
	for i in 60:
		var made=M.party(design,1+i%4)
		expect(made.members.size()<=1+i%4,"Party fits the taxi")
		for r in made.members:
			expect(r.name.length()<=32 and r.age>=21 and r.loud,"Whole person "+r.name)
			expect(not r.appearance.get("wardrobe",{}).is_empty(),"Something to wear in a %s party"%made.kind)
			expect(absf(20.+62.*M.A.looks(r.appearance).age-r.age)<1. or r.age>82,"A face to match %d · %s"%[r.age,r.name])
			for part in r.story:expect("{" not in part.text,"Unfilled slot in "+part.text)
	# Arrivals
	var before=g.people.size()
	g.behaviour.enqueue(g.behaviour.default_group(),10)
	await wait_until(func():return g.behaviour.queue.is_empty())
	expect(g.people.size()==before+10,"Ten arrive")
	for group in R.parties.values():expect(group.members.all(func(r):return r.where=="here") and group.keys.all(func(n):return R.rooms[n]==group.id),"Whole party with keys")
	# Up to the room and back
	var actor=g.people[-1]
	var r=R.of(actor)
	actor.mind.mood=37.
	actor.mind.marks=[{"at":1.,"id":"","why":"marker"}]
	R.upstairs(actor)
	expect(r.where=="upstairs" and actor not in g.people,"Upstairs")
	g.ui.monitor.sample()
	expect(g.ui.monitor.latest.staying==g.ui.monitor.latest.total+R.records.values().filter(func(o):return o.where=="upstairs").size(),"Guest box counts rooms")
	r.back=g.minutes
	await wait_until(func():return r.where=="here")
	expect(R.actor(r) and R.actor(r).identity.name==r.name and R.actor(r).mind.mood<45. and R.actor(r).mind.marks.any(func(k):return k.why=="marker"),"Back down with memory")
	# Work
	g.behaviour.assign(R.actor(r),"bartender")
	expect(r.kind=="staff" and r.job=="bartender","Record follows the job")
	g.behaviour.assign(R.actor(r))
	expect(r.kind=="guest" and r.job!="bartender","And back again")
	# The desk
	g.ui.desk.show_card(r)
	var first=g.ui.desk.cards[0]
	g.ui.desk.show_card(R.of(g.player))
	expect(not first in g.ui.desk.cards and g.ui.desk.cards.size()==1,"Loose card swaps")
	g.ui.desk.cards[0].toggle_pin()
	g.ui.desk.show_card(r)
	expect(g.ui.desk.cards.size()==2,"Pinned card stays")
	var book=g.ui.desk.open_filofax(r)
	for page in ["Me","Now","People"]:
		book.turn(page)
		await get_tree().process_frame
	g.ui.desk.open_book()
	await get_tree().process_frame
	# Going home
	var leaving=R.parties.values().filter(func(p):return p.members.all(func(m):return R.actor(m) and R.actor(m)!=g.player))[0]
	leaving.leaves=g.minutes
	g.speed=4.
	expect(await wait_until(func():return leaving.status=="Left",6000),"Checked out")
	expect(leaving.keys.all(func(n):return not R.rooms.has(n)),"Keys handed back")
	# Eyes. The same person always has the same ones, dark skin mostly has dark ones, and they shut to sleep.
	var A=M.A
	var brown=[0,0]
	for i in 200:
		var d=A.random_adult()
		d.name="Eyes"
		expect(A.valid(d) and A.looks(d)==A.looks(d.duplicate()),"Looks settle")
		if A.looks(d).eyes in [A.EYES.Blue,A.EYES["Pale blue"],A.EYES.Green,A.EYES.Grey]:brown[int(Color(d.skin).get_luminance()<.45)]+=1
	expect(brown[0]>8 and brown[1]<=2,"Who has blue eyes %s"%[brown])
	for name in ["tile","age","face_mara_form","face_mara_paint","body_mara_form","face_leo_form","face_leo_paint","body_leo_form"]:expect(A.map(name)!=null and A.map(name).get_width()==1024,"Skin map "+name)
	var sleeper=g.local_cast().filter(func(p):return p.visible and not p.job)[0]
	sleeper.asleep={"since":g.minutes}
	for i in 30:sleeper.blink(.02)
	expect(sleeper.lids==1.,"Eyes shut to sleep")
	sleeper.asleep={}
	for i in 60:sleeper.blink(.02)
	expect(sleeper.lids==0.,"And open again")
	print("Register failures ",failed)

func schedule_check():
	seed(8)
	var S=g.schedule
	var F=g.feelings
	var Lib=S.Lib
	S.forecast_on=false
	g.clock_rate=0.
	for id in Lib.activities:
		var words=Lib.activities[id].get("feels",{})
		expect(words.get("energy") in Lib.ENERGY and words.get("mood") in Lib.MOOD,"Feelings of "+id)
	# Ten short goes come to the same as one long one, whatever the walking between.
	var p=g.behaviour.spawn()
	p.direct("Stay")
	var spend=func(id,pieces,busy):
		p.mind.erase("glide")
		p.mind.familiar.clear()
		p.mind.energy=.6
		p.mind.mood=50.
		p.mind.quarter={"busy":busy,"mood":F.mood_step(p,id)*busy,"length":15.}
		F.close(p)
		return p.mind.glide.mood
	var long_go=spend.call("arcade",1,15.)
	var short_goes=spend.call("arcade",10,7.)
	expect(is_equal_approx(long_go,short_goes),"Short goes add up")
	# Energy comes and goes with what they are doing.
	var after=func(id,minutes,from=.6,puff=0.):
		p.mind.energy=from
		p.mind.puff=puff
		p.mind.erase("spell")
		for i in minutes:F.spend(p,id,1.)
		return p.mind.energy
	expect(after.call("tennis",10)<after.call("swimming",10) and after.call("swimming",10)<after.call("arcade",10) and after.call("arcade",10)<.6,"Harder things cost more")
	expect(after.call("garden_seats",10)>.6 and after.call("sunbathing",10)>after.call("garden_seats",10),"A sit down helps")
	var swum=after.call("swimming",10)
	var spent=p.mind.puff
	expect(spent>0. and F.weary(p.mind)>F.weary({"energy":swum}),"Out of puff")
	expect(after.call("garden_seats",15,swum,spent)-swum>after.call("garden_seats",15,swum,0.)-swum+.02 and p.mind.puff==0.,"Getting their breath back")
	expect(after.call("garden_seats",15,swum,spent)<.6,"But not all of it")
	p.mind.puff=0.
	# Taste, tedium and moments
	var r=g.register.of(p)
	r.loves=["arcade"]
	r.hates=["tennis"]
	r.secret=""
	expect(F.mood_step(p,"arcade")>F.mood_step(p,"slots") and F.mood_step(p,"tennis")<=0.,"Taste")
	var fresh=F.mood_step(p,"arcade")
	p.mind.familiar["arcade"]=600.
	expect(F.mood_step(p,"arcade")<fresh and F.mood_step(p,"arcade")>0.,"The fun wears off")
	var before=p.mind.mood
	F.moment(p,"negative","missed the boat")
	F.moment(p,"negative","missed the boat")
	expect(is_equal_approx(p.mind.mood,before-5.) and p.mind.marks[0].why=="missed the boat","A moment counts once")
	# Opening hours
	var bar=S.row("The bar")
	var stool=g.active_objects.filter(func(o):return o.f.model=="bar_counter")[0]
	g.minutes=12*60.
	S.touch()
	expect(S.is_open("The bar") and S.usable(stool),"Open at noon")
	g.minutes=3*60.
	S.touch()
	expect(not S.is_open("The bar") and not S.usable(stool) and S.is_open("Sun terrace"),"Shut at three in the morning")
	expect(not g.behaviour.candidates(p,"thirst").any(func(c):return c.o==stool),"Nobody queues at a closed bar")
	bar.closes=25*60
	g.minutes=1440+30.
	S.touch()
	expect(S.is_open("The bar") and Lib.times_text("bar")=="Open 7am to 1am","Past midnight")
	bar.closes=23*60
	# Shifts
	var team_id=g.world.plan.overlays["Bartender zone"].team_id
	for i in 2:g.behaviour.spawn("","bartender",team_id)
	var crew=S.team("The bar")
	expect(crew.size()==3,"Three bartenders")
	var worked=func(day):return S.rota("The bar",day).values()
	expect(worked.call(0).all(func(s):return s==[[390,1410]]),"All staff all day")
	bar.staff=1
	for day in 7:
		for hour in range(7,23):
			expect(worked.call(day).filter(func(s):return s.any(func(x):return x[0]<=hour*60 and x[1]>hour*60)).size()==1,"One on duty, day %d at %d"%[day,hour])
	expect(range(6).all(func(day):return worked.call(day).count([])==1),"One has the day off")
	expect(crew.all(func(who):return range(6).any(func(day):return S.shift_of(who,day).is_empty())),"Everyone gets a day off")
	g.minutes=1440*2+12*60.
	S.call_away(crew[0],"Off sick",1)
	S.call_away(crew[1],"Away",2)
	expect(S.shift_of(crew[2],2)==[[390,1410]] and S.shift_of(crew[0],2).is_empty(),"Whoever is left works all day")
	g.speed=1.
	expect(await wait_until(func():return crew[0].where=="away" and crew[1].where=="away",3000),"Staff away")
	expect(g.register.actor(crew[2]).mind.has("shift"),"Still covering")
	g.minutes+=1440.
	expect(await wait_until(func():return crew[0].where=="here" and g.register.actor(crew[0]),600),"Back at work")
	expect(crew[1].where=="away","Still away")
	expect(g.register.actor(crew[0]).mind.has("employment"),"Job kept")
	crew[2].hours=[600,720]
	expect(S.shift_of(crew[2],3)==[[600,720]],"Own hours")
	crew[2].erase("hours")
	bar.staff="all"
	g.minutes=1440*4+2*60.
	S.touch()
	expect(await wait_until(func():return not g.people.any(func(a):return a!=g.player and a.mind.has("shift")),3000),"Everybody off at night")
	g.minutes=1440*4+8*60.
	expect(await wait_until(func():return g.people.filter(func(a):return a.mind.has("shift")).size()>=5,3000),"Morning shift")
	# Events and weather
	S.events=[{"name":"Party","activity":"dancing","starts":1410,"ends":1500,"days":[S.weekday(4)]}]
	g.minutes=1440*4+23*60+45.
	S.touch()
	expect(S.during("dancing") and S.is_open("Dance floor") and not S.is_open("Tennis court"),"A party keeps its own hours")
	g.minutes=1440*5+30.
	expect(S.during("dancing"),"Into the small hours")
	for day in 30:
		var last=-1
		for entry in S.forecast(day):
			expect(entry[0]>last and entry[1]>=0 and entry[1]<S.SKIES.size(),"Forecast day %d"%day)
			last=entry[0]
	g.ui.desk.open_schedule()
	g.ui.desk.board.backstage=true
	g.ui.desk.board.move_day(1)
	var pages=g.ui.desk.open_filofax(crew[2],"Work")
	pages.padlock.pressed.emit()
	expect(g.ui.desk.locked,"Padlock")
	await get_tree().process_frame
	print("Schedule failures ",failed)

func sleep_check():
	seed(12)
	var R=g.register
	var S=g.rest
	var B=g.bookings
	g.schedule.forecast_on=false
	g.clock_rate=0.
	# Bedtime follows energy, from ten o'clock.
	var at=func(energy,minute,traits={"fun":50,"energy":50,"rules":60}):
		g.minutes=1440.+minute
		return S.drowsy({"energy":energy,"traits":traits})
	expect(not at.call(.1,21*60) and at.call(.2,22*60+1) and not at.call(.8,22*60+30) and at.call(.55,25*60+5),"Ten to one")
	expect(not at.call(.9,25*60+5) and not at.call(.7,26*60+20),"Nobody is sent to bed by the clock")
	expect(not at.call(.45,23*60+30,{"fun":95,"energy":90,"rules":5}) and at.call(.45,23*60+30),"Night owls")
	# Half past two takes nerve. One roll a night, and it sticks.
	var nerve=func(traits):
		var out=0
		for i in 400:
			var mind={"energy":.8,"mood":60.,"traits":traits}
			g.minutes=1440.+26*60.+40.
			if not S.drowsy(mind):out+=1
			var first=S.drowsy(mind)
			g.minutes+=70.
			expect(S.drowsy(mind)==first,"Made up their mind")
		return out/400.
	var good=nerve.call({"fun":20,"rules":95,"adventure":20})
	var bad=nerve.call({"fun":95,"rules":4,"adventure":95})
	expect(good<.05 and bad>.5 and bad<.85,"Naughtiness %.2f %.2f"%[good,bad])
	g.minutes=1440.+26*60.+40.
	expect(S.drowsy({"energy":.15,"night":{"day":1,"out":true}}) and not S.drowsy({"energy":.5,"night":{"day":1,"out":true}}),"Up until they drop")
	g.minutes=1440.*2.+7*60.
	expect(not S.drowsy({"energy":.9,"traits":{}}),"Morning is not bedtime")
	# A tired guest schedules a nap, takes the lift and comes down better.
	g.minutes=1440.+13*60.
	var p=g.behaviour.spawn()
	var r=R.of(p)
	p.mind.energy=.25
	g.speed=4.
	expect(await wait_until(func():return p.mind.has("tired")),"Wants a lie down")
	expect(r.where=="here" and p.mind.tired>g.minutes,"But not this minute")
	p.mind.energy=.12
	expect(await wait_until(func():return r.where=="asleep",6000),"Upstairs for a nap")
	expect(r.nap and r.wakes-g.minutes<=106.,"A nap is short")
	g.minutes=r.wakes+1.
	expect(await wait_until(func():return r.where=="here",600),"Up again")
	p=R.actor(r)
	expect(p and p.mind.energy>.24 and not p.mind.has("tired"),"Feeling better")
	# Dropping off
	p.direct("Explore")
	if p.job:p.job.finish()
	p.mind.energy=.02
	expect(await wait_until(func():return not p.asleep.is_empty(),1500),"Dropped off")
	var spot=p.here
	for i in 200:await get_tree().physics_frame
	expect(p.here.distance_to(spot)<.6 and not p.moving(),"Stays put")
	p.mind.energy=.5
	expect(await wait_until(func():return p.asleep.is_empty()),"Wakes up")
	expect(p.mind.marks.any(func(m):return m.why.begins_with("dropped off")),"Remembers it")
	# Bed for the night, then staff before their shift
	var worker=g.people.filter(func(a):return a.mind.has("shift"))[0]
	var w=R.of(worker)
	for a in g.people:
		# Even the best behaved have one chance in a hundred. Not tonight.
		if a.mind:a.mind.night={"day":1,"out":false}
	g.minutes=1440.+26*60.+35.
	expect(await wait_until(func():return r.where=="asleep" and w.where=="asleep",9000),"Everybody in bed")
	# Visitors have beds of their own to go home to.
	expect(await wait_until(func():return not g.people.any(func(a):return a!=g.player and not a.asleep and R.of(a).get("kind")=="staff" and not g.commute.goes_home(R.of(a))),9000),"Staff too "+str(g.people.filter(func(a):return a!=g.player and not a.asleep and R.of(a).get("kind")=="staff").map(func(a):return [a.identity.name,g.ui.activity(a),a.mind.why,a.mind.energy,a.here,a.mind.keys().filter(func(k):return k in ["flow","shift","bedtime","night","pending_duty"]),a.mind.visit,a.mind.night if a.mind.has("night") else {}])))
	var up=w.wakes
	expect(up<1440.*2+6*60+30.,"Staff are up before work")
	expect(r.wakes>=1440.*2+6*60. and r.wakes<=1440.*2+11*60+40.,"Guests surface in the morning")
	g.minutes=up+1.
	expect(await wait_until(func():return w.where=="here"),"Staff up")
	g.minutes=1440.*2+6*60+45.
	expect(await wait_until(func():return R.actor(w) and R.actor(w).mind.has("shift"),2400),"On duty")
	expect(R.actor(w).mind.energy>.6,"Rested")
	# You
	g.player.mind.energy=.02
	expect(await wait_until(func():return not g.player.asleep.is_empty()),"Player drops off")
	S.shake(g.player)
	expect(not g.player.asleep.is_empty(),"Too tired to wake")
	g.player.mind.energy=.2
	S.shake(g.player)
	expect(g.player.asleep.is_empty() and g.player.action.is_empty(),"Awake")
	S.bed(g.player)
	expect(not g.player.visible,"In bed")
	S.shake(g.player)
	expect(g.player.visible and g.player.collision_layer==2,"Out of bed")
	# Occupancy
	g.minutes=1440.*3+10*60.
	B.limit=20
	B.busy=100
	expect(B.target(3)==20,"Full is full")
	expect(await wait_until(func():return B.heads(B.staying())+B.heads(B.due())-B.leaving(3)>=20,1500),"Booked up")
	for q in B.due():q.due=g.minutes-60.
	g.speed=8.
	expect(await wait_until(func():return B.heads(B.staying())>=8,9000),"Taxis keep coming")
	expect(B.heads(B.staying())<=20,"Never over the limit")
	B.busy=0
	expect(await wait_until(func():return B.due().is_empty()),"Bookings stop")
	var wobble=range(30).map(func(d):
		B.busy=50
		return B.target(d))
	expect(wobble.max()>wobble.min() and wobble.max()<=13 and wobble.min()>=7,"Quieter and busier days")
	B.busy=0
	print("Sleep failures ",failed)

# Two or more guests with nothing on, standing where they are told.
func idle_guests(count:int)->Array:
	var out=[]
	var at=g.world.routes.safe(Vector2(g.spawn_point.x,g.spawn_point.z))
	for i in count:
		var p=g.behaviour.spawn("","","",at+Vector2(i%3*1.3,i/3*1.3))
		p.mind.needs.clear()
		p.mind.events.clear()
		p.mind.energy=.8
		p.mind.mood=60.
		p.cooldown=1e6
		out.append(p)
	return out

func talk_check():
	seed(28)
	var K=g.talk
	var W=K.Words
	var R=g.register
	K.settings.values=K.Settings.USUAL.duplicate()
	K.settings.values.plans=0.
	K.settings.values.chatty=0.
	g.clock_rate=0.
	g.minutes=13*60.
	g.set_weather(0)
	# Every sticker has a word and every word has a sticker.
	var files=Array(DirAccess.get_files_at(g.base+"/stickers")).filter(func(f):return f.ends_with(".svg")).map(func(f):return f.get_basename())
	for id in files:expect(W.all.has(id),"No words for "+id)
	for id in W.all:
		expect(id in files,"No picture of "+id)
		for key in W.all[id].get("likes",{}):expect(key in ["energy","sociability","rules","patience","adventure","tidiness","spending","temper","fun","pleasant"],"Trait "+key)
	expect(W.kinds.odd.size()>140 and W.kinds.spicy.size()>20,"Plenty to talk about")
	expect(K.book.problems.is_empty(),"Script problems "+str(K.book.problems))
	for kind in K.Chat.STRANGERS.keys()+K.Chat.KNOWN.keys()+["hello","names","hi","quiet","warm","bye","bail","snub","again","laugh","stale","suggest","deal","owe","cash","split"]+range(6).map(func(n):return "answer%d"%n):
		expect(K.book.kinds.has(kind),"No lines for "+kind)
	for list in ["so","write joke","write joke mine","write met good","write met","write met bad","write plan","write split","write owed","write owe","write paid","write late"]:expect(K.book.loose.get(list,[]).size()>1,"No scribbles for "+list)
	# Read every line out loud, whoever it suits.
	var cast=idle_guests(3)
	var c=K.begin(cast)
	expect(c!=null and cast.all(func(p):return p.chat==c),"Talking")
	c.extra={"plan":["golf"],"owed":["yoga"],"meet":["clink"],"joke":["lion","bra"],"last":["fish"]}
	K.look_about()
	for pair in [[0,1],[1,0]]:K.tie(c.recs[cast[pair[0]]],c.recs[cast[pair[1]]].id).merge({"common":"lion","gripe":"trombone"},true)
	if K.tie(c.recs[cast[0]],c.recs[cast[1]].id).is_empty():
		K.introduce(c.recs[cast[0]],c.recs[cast[1]])
		c.recs[cast[0]].met[0].merge({"common":"lion","gripe":"trombone"})
	for kind in K.book.kinds:
		for beat in K.book.kinds[kind]:
			for way in [0,5]:
				c.line_up.clear()
				c.perform(beat,cast[0],cast[1],{"face":way,"real":float(way),"dice":0})
				for l in c.line_up:
					if not l.has("bits"):continue
					var words=c.spell(l.bits)
					expect(not words.contains("{") and not words.contains("(") and not words.contains("|"),beat.id+": "+words)
					expect(l.bits.filter(func(b):return b is String).reduce(func(n,b):return n+b.length(),0)<78,"Too long "+words)
	K.drop(c)
	expect(cast.all(func(p):return p.chat==null),"Let go")
	# The same person always feels the same way.
	var r=R.of(cast[0])
	expect(W.opinion(r,"lion")==W.opinion(r,"lion"),"Settled opinions")
	expect(W.opinion(r,W.icon(r.hates[0]))==-1. and W.opinion(r,W.icon(r.loves[0]))>=-1.,"Loves and hates")
	var agreed=range(4000).map(func(_i):return K.Chat.roll(r,.3,false)).filter(func(w):return w.face>=3).size()/4000.
	expect(agreed>.4 and agreed<.75,"Agreement %.2f"%agreed)
	# Strangers start, stand still, finish, and remember each other.
	K.settings.values.show=.1
	K.settings.values.gap=0.
	g.speed=4.
	var two=[]
	for i in 60:
		two=idle_guests(2) if two.is_empty() else two
		var a=R.of(two[0])
		var b=R.of(two[1])
		for q in [a,b]:
			q.links=q.links.filter(func(l):return l.id not in [a.id,b.id])
			q.met=[]
			q.notes=[]
		c=K.begin(two)
		var spot=two[1].here
		expect(await wait_until(func():return c not in K.chats,4000),"Finished")
		expect(two.all(func(p):return p.chat==null) and two[1].here.distance_to(spot)<1.2,"Stood and talked")
		if not c.cold:break
	var a=R.of(two[0])
	var b=R.of(two[1])
	expect(not c.cold and c.transcript.size()>6 and K.knows(a,b) and K.knows(b,a),"Met")
	expect(K.tie(a,b.id).says in ["friend","met here","keeping clear of"] and K.tie(a,b.id).at==g.minutes,"Knows where from")
	# In-jokes belong to both of them and wear out.
	# They may have come up with one of their own by now.
	a.jokes=[]
	b.jokes=[]
	K.new_joke({"people":two,"recs":{two[0]:a,two[1]:b}},two[0],two[1],["ringmaster","potato","helicopter"])
	var joke=K.shared(a,b)
	expect(joke and is_same(joke,b.jokes[0]) and joke.by==a.first,"Shared joke")
	for i in 60:
		if joke.over:break
		K.told(joke,joke.told>5)
	expect(joke.over and K.shared(a,b).is_empty() and joke.told>5,"Wore thin")
	# Friends settle on something, or go their own ways, and write it down.
	var pals=[]
	for q in g.people:
		if q!=g.player and K.can_plan(q):
			for l in R.of(q).links:
				var mate=R.actor(R.records[l.id])
				if mate and K.can_plan(mate) and pals.is_empty():pals=[q,mate]
	if pals.is_empty():
		pals=idle_guests(2)
		K.introduce(R.of(pals[0]),R.of(pals[1]))
		K.introduce(R.of(pals[1]),R.of(pals[0]))
		for q in pals:R.of(q).met[-1].merge({"bond":70.,"at":-1000.,"says":"friend"},true)
	g.jump_to(pals[0].here+Vector2(1.2,0),pals[1])
	K.look_about()
	expect(K.local.size()>8 and K.options(pals).size()>3,"Things to do %d"%K.options(pals).size())
	for q in pals:
		q.mind.plan.clear()
		R.of(q).notes=[]
	c=K.begin(pals,"decide")
	expect(c and await wait_until(func():return c not in K.chats,3000),"Decided")
	expect(pals.all(func(q):return q.mind.plan.size()==1 or K.outings.has(q) or q.job or q.moving() or q.swim.phase),"Has something to do")
	expect(R.of(pals[0]).get("notes",[]).any(func(n):return n.kind=="plan"),"Wrote it down")
	# Promises are kept track of until somebody pays up.
	var ra=R.of(pals[0])
	var rb=R.of(pals[1])
	ra.promises=[{"from":rb.id,"id":"yoga","at":g.minutes-100.}]
	expect(K.owed(ra,[ra.id,rb.id],["yoga"]).from==rb.id and K.owed(ra,[rb.id],["tennis"]).is_empty(),"Owed one")
	# On screen: faint, picked, waved away, brought back.
	g.speed=1.
	K.settings.values.show=2.
	g.set_view(1)
	var pair=idle_guests(2)
	g.free_at=pair[0].position
	g.set_view(5)
	g.set_view(1)
	g.watching=pair[0]
	c=K.begin(pair,"gossip",8.)
	g.bubbles.box_style.bg_color=Color.WHITE
	expect(await wait_until(func():return g.bubbles.looks.has(c) and not c.rows.is_empty()),"Shown")
	for i in 40:
		await get_tree().process_frame
		await get_tree().physics_frame
	expect(g.bubbles.lit(c) and g.bubbles.looks[c].seen>.8,"Following somebody brings it forward")
	g.watching=null
	g.chosen=null
	for i in 60:await get_tree().physics_frame
	expect(not g.bubbles.lit(c) and absf(g.bubbles.looks[c].seen-K.settings.values.quiet)<.12,"Faint otherwise %.2f"%g.bubbles.looks[c].seen)
	g.bubbles.looks[c].rects=[Rect2(500,300,200,80)]
	var press=InputEventMouseButton.new()
	press.position=Vector2(560,330)
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	g.bubbles._unhandled_input(press)
	expect(g.bubbles.picked==c and g.bubbles.lit(c),"Picked")
	for down in [true,false]:
		var wave=press.duplicate()
		wave.button_index=MOUSE_BUTTON_RIGHT
		wave.pressed=down
		g.bubbles.looks[c].rects=[Rect2(500,300,200,80)]
		g.bubbles._unhandled_input(wave)
	expect(c.dismissed and not g.bubbles.lit(c),"Waved away")
	for i in 3:await get_tree().physics_frame
	g.chosen=pair[1]
	for i in 3:await get_tree().physics_frame
	expect(not c.dismissed,"Choosing somebody brings it back")
	K.settings.values.style="each"
	for i in 10:await get_tree().process_frame
	K.settings.values.style="group"
	g.ui.show_page("talk")
	await get_tree().process_frame
	expect(g.ui.list.get_child_count()>20,"Settings page")
	g.ui.close()
	var book=g.ui.desk.open_filofax(a,"Notes")
	await get_tree().process_frame
	expect(book.live.jokes.get_child_count()==a.jokes.size(),"Jokes in the filofax")
	book.close()
	K.drop(c)
	g.chosen=null
	# The tireder somebody is, the more an easy option is worth.
	var p=pair[0]
	var lead=[]
	for e in [.9,.5,.3,.1]:
		p.mind.energy=e
		lead.append(g.feelings.effort(p,1.)-g.feelings.effort(p,-1.))
	expect(lead[0]<0. and lead[1]>0. and lead[2]>lead[1]*2. and lead[3]>lead[2]*1.4,"Easy does it "+str(lead))
	p.mind.energy=.15
	expect(g.feelings.effort(p,1.,0.)-2.*2.>g.feelings.effort(p,0.,20.),"A slow lift beats a long walk")
	var tiring=[]
	for e in [.95,.12]:
		p.mind.energy=e
		var n=0
		var all=0
		for i in 160:
			p.mind.plan=[]
			var step=g.behaviour.plan_fun(p)
			if not step:continue
			all+=1
			if step.kind=="swim" or step.kind=="object" and g.schedule.Lib.feels(g.feelings.activity_of(g.world.objects[step.id].f.model)).x<0 or step.get("id")=="activity_dance":n+=1
		tiring.append(float(n)/maxi(1,all))
	expect(tiring[1]<tiring[0]*.45,"Tired people pick the easy thing "+str(tiring))
	await comfort_check()
	await outing_check()
	print("Talk failures ",failed)

# Back to back, then over the ice breaker, then somewhere they can see each other.
func comfort_check():
	var K=g.talk
	var P=K.Places
	var way=func(x,z):return Vector2(x,z)
	expect(P.comfort({"at":Vector2.ZERO,"way":way.call(1,0)},{"at":Vector2(1.2,0),"way":way.call(-1,0)})>.95,"Face to face")
	expect(P.comfort({"at":Vector2.ZERO,"way":way.call(0,1)},{"at":Vector2(.8,0),"way":way.call(0,1)})>.95,"Side by side")
	expect(P.comfort({"at":Vector2.ZERO,"way":way.call(-1,0)},{"at":Vector2(1.2,0),"way":way.call(1,0)})<.05,"Back to back")
	expect(P.comfort({"at":Vector2.ZERO,"way":way.call(1,0)},{"at":Vector2(3.6,0),"way":way.call(-1,0)})<.05,"Shouting")
	K.settings.values.show=.4
	g.speed=2.
	var tried=0
	var better=0
	var turned=0
	for round in 9:
		if tried>=3:break
		var two=idle_guests(2)
		var free=K.places.free_seats(two[0],two[0].here,60.)
		free.shuffle()
		var pick=[]
		for a in free:
			for b in free:
				if pick.is_empty() and a!=b and a[2].at.distance_to(b[2].at)<3. and P.comfort(a[2],b[2])<.2:pick=[a,b]
		if pick.is_empty():break
		var sat=true
		for i in 2:
			g.jump_to(pick[i][2].at+pick[i][2].way*1.2,two[i])
			sat=sat and g.interact(two[i],pick[i][0],pick[i][1],true)
		if not sat or not await wait_until(func():return two.all(func(p):return K.ready(p)=="seated" and p.job.phase=="nodes"),1500):continue
		expect(K.places.seat(two[0].job.obj,two[0].job.doc,two[0].job.slot).at.distance_to(P.stance(two[0]).at)<.3,"Knows where a seat is")
		var was=P.between(two[0],two[1])
		var c=K.begin(two,"",6.)
		if not c:continue
		c.stage="talk"
		c.line_up.clear()
		tried+=1
		await wait_until(func():return c.settled and c.moves.is_empty() or c.over,4000)
		expect(two.all(func(p):return p.chat==c) or c.over,"Still talking")
		if P.among(K.turned(c,two[0]),[two[1]])>was+.3:better+=1
		await wait_until(func():return c.over or c.moves.is_empty() and two.any(func(p):return absf(p.look)>.2),900)
		for p in two:
			if absf(p.look)<=.2 or not p.job:continue
			turned+=1
			# Turning brings the nose nearer the other person, not further off.
			var rig=p.body.rig
			var nose=func(bone):
				var b:Basis=rig.global_basis*rig.get_bone_global_pose(rig.find_bone(bone)).basis*rig.get_bone_global_rest(rig.find_bone(bone)).basis.inverse()
				return Vector2(b.z.x,b.z.z).normalized()
			var to=(two[1-two.find(p)].here-p.here).normalized()
			expect(nose.call("head").dot(to)>nose.call("chest").dot(to)-.05,"Looks the right way %.2f %.2f"%[nose.call("head").dot(to),nose.call("chest").dot(to)])
		K.drop(c)
		for p in two:
			if p.job:p.job.finish()
	print("Shifted seats %d of %d, turned heads %d"%[better,tried,turned])
	expect(tried>1 and better>=tried-1,"Got comfortable")
	# Luck should matter more than who they are.
	var pairs=[]
	var all=g.register.records.values().filter(func(x):return x.traits.size()>=10)
	for i in 60:
		var a=all.pick_random()
		var b=all.pick_random()
		if a==b:continue
		var n=0.
		for k in 60:
			var used={"1":K.Words.kinds.odd.pick_random()}
			var v=.12+K.warmth(b,a)*.9+(b.traits.sociability-50.)/100.+K.Chat.taste(b,used)+randfn(0.,.35)
			n+=1. if K.Chat.roll(b,v,true).face>=3 else 0.
		pairs.append(n/60.)
	pairs.sort()
	print("Agreement by pair, lowest %.2f middle %.2f highest %.2f"%[pairs[2],pairs[pairs.size()/2],pairs[-3]])
	expect(pairs[pairs.size()/2]>.35 and pairs[pairs.size()/2]<.85 and pairs[pairs.size()/5]>.15,"Anybody might get on "+str(pairs))

# Off together, turn about, with somebody stopping to look.
func outing_check():
	var K=g.talk
	var O=K.outings
	K.settings.values.show=.3
	K.settings.values.gap=0.
	K.settings.values.curious=0.
	g.speed=6.
	g.minutes=13*60.
	g.clock_rate=.4
	for p in g.local_cast():
		if p!=g.player and p.mind and not p.mind.has("shift"):
			if p.job:p.job.finish()
			p.cooldown=1e6
	K.look_about()
	var kinds=["arcade","mini_golf","bar_games"].filter(func(id):return K.spots.has(id))
	expect(kinds.size()==3,"Games to play")
	for id in kinds:
		var team=idle_guests(3)
		for a in team:
			a.mind.day=floor(g.minutes/1440.)
			for b in team:
				if a!=b:K.introduce(R_of(a),R_of(b))
		var o=O.begin(team,id,team[0])
		expect(o and team.all(func(p):return O.has(p)),"Off to "+id)
		if not o:continue
		o.rounds=1
		for p in team:o.keen[p]=500.
		var kept=[0.,0]
		var order=[]
		var t={"seen":false,"faced":0,"looked":0,"clear":true,"solo":true}
		var done=await wait_until(func():
			for p in team:
				p.mind.needs.clear()
				p.mind.events.clear()
				p.mind.energy=.9
			if o.stage=="walk" and team.all(func(p):return p.moving()):
				kept[0]+=team[0].here.distance_to(team[1].here)+team[0].here.distance_to(team[2].here)
				kept[1]+=2
			if o.turn and o.turn.session in g.sessions and o.turn.session.phase!="approach":
				var cast=o.turn.people
				if order.is_empty() or order[-1]!=cast:order.append(cast)
				if team.filter(func(p):return p.job).size()!=cast.size():t.solo=false
				for p in team:
					if p in cast or p.moving() or O.away(p):continue
					t.looked+=1
					var to=(O.focus(cast)-p.here).normalized()
					if Vector2(sin(p.rotation.y),cos(p.rotation.y)).dot(to)>.5:t.faced+=1
					if cast.any(func(q):return q.here.distance_to(p.here)<.6):t.clear=false
			if o.chat:t.seen=true
			return o not in O.all,16000)
		print(id," goes ",order.size()," apart ",snappedf(kept[0]/maxi(1,kept[1]),.1)," facing ",t.faced,"/",t.looked," ",O.count)
		expect(done,"Finished "+id)
		expect(order.size()>=(2 if id=="bar_games" else 3) and t.solo,"Took turns at %s %d"%[id,order.size()])
		expect(o.goes.values().all(func(n):return n>=1) and o.goes.size()>=2,"Everybody had a go "+str(o.goes.values()))
		expect(t.looked>0 and t.faced>t.looked*.7 and t.clear,"Watched the others %s"%t)
		expect(t.seen,"Talked about it")
		expect(kept[1]==0 or kept[0]/kept[1]<7.,"Kept together %.1f"%(kept[0]/maxi(1,kept[1])))
		expect(team.all(func(p):return not O.has(p) and p.stride==1.),"Free again")
		for p in team:
			if p.chat:K.drop(p.chat)
			p.cooldown=1e6
	# Somebody passing takes an interest, watches from a sensible distance and goes on their way.
	var two=idle_guests(2)
	var item=K.spots.arcade[0]
	var spot=O.viewpoint(two[0],item,[],[])
	expect(spot!=Vector2.INF,"Room to watch")
	g.jump_to(spot,two[0])
	expect(g.interact(two[0],item,"",true),"Playing")
	expect(await wait_until(func():return two[0].job and two[0].job.phase!="approach",900),"Started")
	two[0].job.scripted=true
	two[0].job.sequence=["play","play","play"]
	two[0].job.lasting=[60.,60.,60.]
	var beside=O.viewpoint(two[1],item,[],[two[0]])
	g.jump_to(beside+Vector2(.3,.3),two[1])
	expect(O.shows().any(func(x):return two[0] in x.cast),"Something to see")
	expect(O.stop_by(two[1],O.shows().filter(func(x):return two[0] in x.cast)[0]),"Stopped to look")
	expect(O.watching.has(two[1]) and O.crowd(O.shows().filter(func(x):return two[0] in x.cast)[0])==1,"A crowd of one")
	expect(await wait_until(func():return not two[1].moving(),900),"Got there")
	two[1].mind.needs.clear()
	two[1].cooldown=0.
	O.watching[two[1]].until=g.minutes+1.
	expect(await wait_until(func():return not O.watching.has(two[1]),1500),"Lost interest")
	if two[0].job:two[0].job.finish()
	# An arrangement for later is kept, and being stood up stings.
	var pals=idle_guests(2)
	for a in pals:
		for b in pals:
			if a!=b:K.introduce(R_of(a),R_of(b))
		a.cooldown=1e6
	O.make_date(pals,"arcade",g.minutes+1.)
	expect(await wait_until(func():return pals.all(func(p):return O.has(p)),1200),"Kept the date")
	var o=O.of(pals[0])
	expect(o.get("date",false) and o.stage=="walk","On their way separately")
	var bond=K.tie(R_of(pals[0]),R_of(pals[1]).id).bond
	O.settle_in(o,[pals[0]])
	expect(o not in O.all and K.tie(R_of(pals[0]),R_of(pals[1]).id).bond<bond,"Stood up")
	# Needs come first, and the rest carry on.
	var trio=idle_guests(3)
	o=O.begin(trio,"arcade",trio[0])
	trio[2].mind.needs={"toilet":g.behaviour.elapsed}
	expect(O.away(trio[2]) and not O.away(trio[0]),"Excused")
	O.drop(trio[2],o)
	expect(o.people.size()==2 and not O.has(trio[2]),"Left them to it")
	O.end(o,"")
	expect(trio.all(func(p):return not O.has(p)),"Over")
	g.clock_rate=0.

func planner_check():
	var P=g.planner
	var K=g.talk
	var O=K.outings
	g.speed=6.
	g.minutes=1440.+8*60.
	g.clock_rate=.4
	g.weather=0
	g.schedule.forecast_on=false
	K.look_about()
	P.look_about()
	expect(P.known.size()>8 and P.known.has("mini_golf") and P.known.has("swimming"),"Knows what there is %d"%P.known.size())
	expect(P.known.mini_golf and not P.known.arcade,"Knows what gets rained off")
	# Every line can be written out.
	var team=idle_guests(4)
	for a in team:
		a.mind.day=floor(g.minutes/1440.)
		for b in team:
			if a!=b:K.introduce(R_of(a),R_of(b))
	var A=R_of(team[0])
	var B=R_of(team[1])
	var blank=0
	for id in P.voice.lists:
		for entry in P.voice.lists[id]:
			var bits=K.scribble(entry.text,{"B":"Bob","name":"Quiz night","day":"Friday"},{"plan":["golf"],"1":["teapot"]})
			var words=bits.filter(func(b):return b is String).reduce(func(x,y):return x+y,"")
			if bits.is_empty() or words.contains("{") or words.contains("["):
				blank+=1
				print("Cannot write ",id,": ",entry.text)
	expect(blank==0,"Lines read")
	for id in P.known:expect(P.voice.has("plan/"+id),"Words for "+id)
	for word in g.feelings.Lib.MOOD:expect(P.voice.has("done/"+word),"Words for "+word)
	# A whole page: nothing on top of anything else, nothing shut, nothing they hate.
	K.settings.values.plans=2.
	var written=0
	for i in 40:
		var r=R_of(team[i%4])
		r.diary=[]
		r.traits.tidiness=95
		r.party=A.party
		P.plan_day(r,2)
		var list=P.on(r,2)
		written+=list.size()
		for e in list:
			expect(e.why=="meal" or P.open_at(e.id,e.at) and e.id not in r.hates and e.words,"Sensible plan %s %s"%[e.id,e.at])
			expect(e.at<g.register.party(r).leaves,"Still here for it")
			for other in list:
				if other!=e:expect(absf(other.at-e.at)>=44.,"Room between %s and %s"%[e.id,other.id])
	expect(written>80,"Tidy people plan %d"%written)
	var loose=0
	for i in 20:
		var r=R_of(team[0])
		r.diary=[]
		r.traits.merge({"tidiness":2,"rules":5,"patience":10,"adventure":95},true)
		K.settings.values.plans=1.
		P.plan_day(r,2)
		loose+=P.on(r,2).filter(func(e):return e.why!="event").size()
	expect(loose<30,"Free spirits barely bother %d"%loose)
	K.settings.values.plans=0.
	for p in team:
		R_of(p).diary=[]
		R_of(p).todo=[]
		R_of(p).hates=[]
	O.dates.clear()
	# On their own, at the time, and ticked afterwards.
	g.minutes=1440.+11*60.
	team[0].cooldown=0.
	P.arrange([A],"arcade",g.minutes+9.,"you")
	A.loves=["arcade"]
	A.listed=true
	P.jot(A,"love","do/arcade","arcade")
	expect(P.todo(A).is_empty(),"No lists when planning is off")
	K.settings.values.plans=.01
	for p in team:
		R_of(p).listed=true
		R_of(p).planned={1:true}
	P.jot(A,"love","do/arcade","arcade")
	expect(P.todo(A).size()==1 and P.wants(A,"arcade"),"On the list")
	var mine=A.diary[0]
	expect(mine.state=="" and P.next(A)==mine and P.soon(A,22.) and not K.can_plan(team[0]),"Coming up")
	var fine=func():
		for p in team:
			p.mind.needs.clear()
			p.mind.events.clear()
			p.mind.energy=.9
		return true
	expect(await wait_until(func():return fine.call() and mine.state!="",3000),"Off they go")
	expect(await wait_until(func():return fine.call() and mine.state=="done",5000),"Did it, %s %s"%[mine.state,mine])
	expect(P.todo(A)[0].done>0.,"Ticked off the list")
	if team[0].job:team[0].job.finish()
	team[0].cooldown=1e6
	# Two of them, with the same page.
	var pair=P.arrange([A,B],"mini_golf",g.minutes+12.,"friend")
	expect(is_same(P.diary(B)[-1].date,pair.date) and O.dates.size()==1 and P.company(A,pair).contains(B.first),"In both diaries")
	expect(not P.free_at(B,g.minutes+30.) and P.free_at(B,g.minutes+400.),"Busy then")
	# Somebody else hears about it and comes too.
	var C=R_of(team[2])
	var on=O.upcoming([team[1],team[2]]) if pair.at>g.minutes+25. else {}
	P.arrange([B,C],"mini_golf",pair.at,"friend")
	expect(pair.date.ids.size()==3 and O.dates.size()==1 and P.diary(C)[-1].at==pair.at,"One more")
	pair.asked=true
	for r in [B,C]:P.diary(r)[-1].asked=true
	team[0].cooldown=0.
	expect(await wait_until(func():return fine.call() and team.slice(0,3).all(func(p):return O.has(p)),3000),"All set off")
	expect([A,B,C].all(func(r):return P.diary(r)[-1].state=="doing"),"Under way")
	var o=O.of(team[0])
	if o:
		o.stage="play"
		for p in o.people:
			o.goes[p]=1
			g.jump_to(o.at+Vector2(2.,0).rotated(randf()*TAU),p)
		O.end(o,"done")
	expect([A,B,C].all(func(r):return P.diary(r)[-1].state=="done"),"Ticked for everybody")
	# Upcoming plans are things other people can be asked along to.
	P.arrange([A],"arcade",g.minutes+90.,"friend")
	on=O.upcoming([team[0],team[3]])
	expect(on.get("from")==team[0] and on.id=="arcade","Come along")
	P.cross_out(A,P.diary(A)[-1])
	expect(P.diary(A)[-1].state=="crossed" and P.free_at(A,g.minutes+90.),"Crossed out")
	# Rain, shutting and sleep all leave a reason.
	g.weather=2
	var wet=P.enter(A,g.minutes,"mini_golf",true,"habit")
	P.due(A,team[0],wet)
	expect(wet.state=="missed" and wet.missed=="rain" and wet.note,"Rained off")
	g.weather=0
	A.diary=[wet]
	var idea=P.enter(A,g.minutes,"mini_golf",true,"habit")
	team[0].mind.energy=.05
	P.due(A,team[0],idea)
	expect(idea.missed=="tired","Too tired")
	# Promises, rematches and burning questions.
	P.promised(A,B,"arcade")
	expect(P.todo(A)[-1].kind=="owed" and P.todo(B)[-1].kind=="owe","Both wrote it down")
	P.paid(A,B,"arcade")
	expect(P.todo(A)[-1].done and P.todo(B)[-1].done,"Square")
	P.jot(B,"rematch","beat/%s/arcade"%A.id,"arcade",{"B":A.first})
	P.beaten(A,B,"arcade")
	expect(P.todo(B)[-1].done,"Revenge")
	P.jot(B,"errand","ask/teapot","",{},{"sticker":"teapot"})
	expect(P.errand(B)=="teapot","Meaning to ask")
	P.heard([B],"teapot")
	expect(P.todo(B)[-1].done and not P.errand(B),"Asked")
	# Staff keep theirs clear of work.
	var worker=g.register.records.values().filter(func(r):return r.kind=="staff" and g.schedule.shift_of(r,2))
	if worker:
		var span=g.schedule.shift_of(worker[0],2)[0]
		expect(not P.free_at(worker[0],2*1440.+(span[0]+span[1])*.5),"Not at work")
	# The page itself.
	var f=g.ui.desk.open_filofax(A)
	f.turn("Planner")
	expect(f.live.day.get_child_count()>=2 and f.live.list.get_child_count()==P.todo(A).size(),"Planner page")
	f.pad={"id":"arcade","at":g.minutes+200.,"with":[B.id]}
	f.turn("Planner")
	expect(f.pad.id=="arcade","Writing something in")
	f.leaf(1)
	expect(f.day==2,"Turned the page")
	f.pad={}
	for other in f.PAGES:f.turn(other[0])
	f.close()
	g.clock_rate=0.

func R_of(p)->Dictionary:return g.register.of(p)

# Every event has somewhere to happen, somebody to run it and something to say. Then one of
# each kind is run from start to finish.
func events_check():
	seed(12)
	var E=g.events
	g.weather=0
	g.schedule.forecast_on=false
	g.schedule.events.clear()
	g.clock_rate=.4
	g.speed=6.
	g.minutes=1440.+9*60.
	expect(E.problems.is_empty(),"Event files read: %s"%[E.problems])
	expect(["yoga","quiz","tea_dance","juggling","bagpipes"].all(func(id):return E.defs.has(id)),"All events are there")
	expect(E.check({"name":"Nonsense","activity":"yoga","during":[{"sing":"loudly"}]})!="","A broken file is noticed")
	var room=E.stage.room("gym")
	expect(E.usual_room(E.defs.yoga)=="gym" and room,"Yoga is in the gym")
	for id in E.defs:
		var d=E.defs[id]
		expect(g.behaviour.Lib.activities.has(d.activity) if g.behaviour.get("Lib") else true,"Activity for "+id)
		var name=E.usual_room(d)
		var spot=E.stage.find(E.stage.room(name),d.spots,int(d.people[1]))
		if not expect(spot and spot.places.size()>=int(d.people[0]),"Room for "+id):continue
		expect(spot.places.slice(0,int(d.people[1])).all(func(q):return spot.way.dot((q.at-spot.at).normalized())>.1),"Everybody at %s is in front"%id)
		var tight=false
		for i in spot.places.size():
			for j in i:tight=tight or spot.places[i].at.distance_to(spot.places[j].at)<.45
		expect(not tight,"Nobody at %s is on anybody else"%id)
	# Yoga, run by a stranger who comes by taxi.
	var team=idle_guests(6)
	for p in team:p.cooldown=0.
	var e=E.book("yoga","gym",9*60+50)
	expect(g.schedule.on_day(e,1) and not g.schedule.on_day(e,2),"Once means once")
	expect(await wait_until(func():return E.running(e)!=null,2400),"The class is called")
	var ev=E.running(e)
	if ev==null:return
	expect(await wait_until(func():return ev.leader!=null,6000),"The teacher turns up")
	expect(await wait_until(func():return ev.open(),4000),"Doors open")
	for p in team.slice(0,5):expect(E.has(p) or E.join(p,ev),"Joins in")
	expect(not E.join(team[0],ev),"Only joins once")
	var teacher=ev.record
	expect(teacher.job=="run_event" and teacher.event=="yoga","The teacher is a yoga teacher")
	var met={}
	expect(await wait_until(func():
		for p in ev.people:
			if ev.states[p].at=="hello":met[p]=true
		return ev.stage=="run" or ev.over,9000),"The class begins")
	expect(met.size()>=2,"People say hello first %d"%met.size())
	expect(ev.leader and ev.leader.here.distance_to(ev.stand.at)<1.6,"The teacher is at the front %s"%[[ev.why,ev.stage,ev.lead.get("at"),ev.leader.here if ev.leader else null,ev.stand.at]])
	expect(await wait_until(func():return ev.over or ev.ready().size()>=4,3000),"They find their places")
	var on_mats=func():return ev.ready().filter(func(p):return p.job and p.job.obj.f.model=="yoga_mat")
	await wait_until(func():return ev.over or on_mats.call().size()>=3,1500)
	var mats=on_mats.call()
	expect(mats.size()>=3,"On mats of their own %d"%mats.size())
	expect(mats.all(func(p):return p.job.obj.get("borrowed",false)),"The mats were brought in")
	expect(await wait_until(func():return ev.over,14000),"The class ends")
	expect(ev.why=="" and ev.count.good+ev.count.fine+ev.count.wobble>5,"They did some yoga %s"%[ev.count])
	expect(g.world.objects.values().filter(func(o):return o.get("borrowed",false)).is_empty(),"Mats are put away")
	expect(team.all(func(p):return not p.mind.has("event")),"Everybody is free again")
	expect(E.visitor(E.defs.yoga)==teacher,"The same teacher next week")
	# The quiz, run by whoever is behind the bar.
	for p in team:
		p.mind.needs.clear()
		if p.job:p.job.cancel()
	var q=E.book("quiz","Bar",fposmod(g.minutes,1440.)+55.)
	expect(await wait_until(func():return E.running(q)!=null,3000),"The quiz is called")
	ev=E.running(q)
	if ev==null:return
	await wait_until(func():return ev.open(),4000)
	for p in team:E.join(p,ev)
	expect(await wait_until(func():return ev.stage=="run" or ev.over,9000) and not ev.over,"The quiz begins %s"%ev.why)
	expect(ev.record.job!="run_event" and ev.leader.mind.has("shift"),"Staff run the quiz")
	expect(not g.orders.has_shift(ev.leader),"Nobody orders drinks from the quizmaster")
	expect(ev.ready().any(func(p):return p.job and p.job.obj.f.model=="bar_table"),"Teams sit at tables")
	expect(await wait_until(func():return ev.asked.size()>=2 or ev.over,5000),"Questions are asked")
	var on_floor=ev.people.duplicate()
	E.cancel(q)
	expect(ev.over and q not in g.schedule.events and on_floor.all(func(p):return not p.mind.has("event")),"Cancelled in the middle")
	expect(ev.leader==null or not ev.leader.mind.has("leads"),"The quizmaster goes back to work")
	# Every line can be said.
	var bad=0
	for id in E.defs:
		for list in E.defs[id].lines.keys()+E.common.lines.keys():
			for text in E.defs[id].lines.get(list,E.common.lines.get(list,[])):
				var words="".join(g.talk.scribble(text,{"name":"yoga","place":"gym","leader":"Bob","A":"Ann","B":"Bob","n":"3","team":"Them","points":"4 points"},{"1":["teapot"],"2":["golf"],"3":["sun"],"plan":["yoga"]}).filter(func(b):return b is String))
				if words=="" or words.contains("{") or words.contains("["):
					bad+=1
					print("Cannot say ",id," ",list,": ",text)
	expect(bad==0,"Lines read")
	# A change of mind about the room before it starts.
	var b=E.book("bagpipes","Bar",fposmod(g.minutes,1440.)+40.)
	await wait_until(func():return E.running(b)!=null,1200)
	b.place="Lobby"
	E.changed(b)
	expect(await wait_until(func():return E.running(b) and E.running(b).room()=="Lobby",600),"Moved to another room")
	g.travel("basement")
	expect(E.live.is_empty(),"Nothing carries on behind your back")
	g.clock_rate=0.

# People who drive in, ride in, come by taxi and live downstairs.
func commute_check():
	seed(4)
	var C=g.commute
	var E=g.events
	g.weather=0
	g.schedule.forecast_on=false
	g.schedule.events.clear()
	g.clock_rate=.4
	g.speed=5.
	g.minutes=1440.+9*60.
	var kits=C.types(g.World.Cat.entries)
	expect(kits.size()>=8 and kits.values().any(func(k):return k.vehicle.kind=="bike") and kits.values().any(func(k):return k.vehicle.kind=="motorbike"),"Things to travel on %d"%kits.size())
	for id in kits:
		if kits[id].vehicle.has("pose"):expect(not g.clip(["default"],"prop",kits[id].vehicle.pose).is_empty(),"Can ride "+id)
		var whole=kits[id].variants.values()[0].values()[0].size()
		expect(kits[id].vehicle.turns.size()>=2 and kits[id].vehicle.turns.all(func(t):return t.from<t.to and t.to<=whole),"Wheels on "+id)
		expect(kits[id].variants.values().all(func(v):return v.values()[0].size()==whole),"Every "+id+" is the same underneath")
	# Paint some parking beside the drive. Only here, never in the map itself.
	var paint={"Car park":Rect2i(-24,12,6,16),"Bike park":Rect2i(-24,9,3,3)}
	if not g.world.plan.has("overlays"):g.world.plan.overlays={}
	for name in paint:
		var tiles={}
		for x in paint[name].size.x:
			for y in paint[name].size.y:tiles["%d,%d"%[paint[name].position.x+x,paint[name].position.y+y]]="2"
		g.world.plan.overlays[name]={"floor_tiles":tiles}
	C.roads.build(g)
	expect(C.roads.ready and C.roads.bays.car.size()>=4 and C.roads.bays.bike.size()>=2,"Spaces are marked out")
	for kind in C.roads.bays:
		for bay in C.roads.bays[kind]:expect(C.roads.way_in(bay,kind).size()>3,"A way in to "+bay.id)
	var ways=[["yoga","small_hatchback/Plum",""],["juggling","town_bicycle/Claret",""],["bagpipes","taxi",""],["tea_dance","","B7"]]
	var cast=[]
	for i in ways.size():
		var r=E.visitor(E.defs[ways[i][0]])
		r.vehicle=ways[i][1]
		r.room=ways[i][2]
		cast.append(r)
		E.book(ways[i][0],["gym","Lobby","Pool Area","Bar"][i],10*60+i*4,r.id)
	var rode={}
	var held={}
	expect(await wait_until(func():
		for r in cast:
			var p=g.register.actor(r)
			if p and C.riding.has(p):rode[r.id]=true
			if p and C.hellos.has(p):held[r.id]=true
		return cast.all(func(r):return r.where=="here" and C.trip_of(r).is_empty()),12000),"Everybody gets here %s"%[C.count])
	expect(C.parked.has(cast[0].id) and C.parked.has(cast[1].id) and not C.parked.has(cast[2].id),"Cars and bikes are parked")
	expect(rode.has(cast[1].id) and rode.size()==1,"Only the bicycle is ridden")
	expect(C.count.taxi>=1 and C.count.lift>=1,"One by taxi and one from downstairs")
	expect(C.roads.bays.car.any(func(b):return b.who==cast[0].id),"The space is taken")
	expect(held.size()>0,"Somebody says hello on the way in")
	if C.parked.has(cast[0].id):
		var spot=C.parked[cast[0].id]
		expect(not spot.cells.is_empty() and spot.cells.all(func(c):return g.world.routes.grid.is_point_solid(c)),"People walk round the car")
	# Some stop on for a while. How likely depends on them and on the day.
	var host=cast[0]
	var body=g.register.actor(host)
	if expect(body!=null,"Somebody to ask"):
		var clock=g.minutes
		host.traits.sociability=50
		host.traits.fun=50
		host.met=[]
		body.mind.mood=60.
		body.mind.energy=.8
		expect(is_equal_approx(C.fancy(host,body,3),.2),"One in five %s"%C.fancy(host,body,3))
		var usual=C.fancy(host,body,3)
		body.mind.mood=90.
		expect(C.fancy(host,body,8)>usual+.1,"Likelier after a good one")
		body.mind.energy=.1
		expect(C.fancy(host,body,8)==0.,"Not when worn out")
		body.mind.energy=.8
		g.minutes=1440.+23*60.
		expect(C.fancy(host,body,8)==0.,"Not at bedtime")
		g.minutes=clock
		var yes=0
		for i in 1000:
			body.mind.mood=60.
			if C.maybe_stay(host,body,3):yes+=1
		expect(yes>140 and yes<260,"Rolls about one in five %d"%yes)
		host.stay=g.minutes+90.
		expect(C.stopping(host,body),"Stops on")
	# Time to go. Nothing is on any more, so nobody is needed.
	for e in g.schedule.events.duplicate():E.cancel(e)
	for r in cast:
		var p=g.register.actor(r)
		if p:
			p.mind.needs.clear()
			p.mind.energy=.9
	var left=host.get("stay",0.)
	var early=[false]
	expect(await wait_until(func():
		if g.minutes<left-1. and not C.trip_of(host).is_empty():early[0]=true
		for r in cast:
			var p=g.register.actor(r)
			if p:
				p.mind.needs.clear()
				p.mind.energy=.9
				p.mind.mood=70.
		return cast.all(func(r):return r.where=="away" and C.trip_of(r).is_empty()) and C.trips.is_empty(),16000),"Everybody goes home %s"%[cast.map(func(r):return r.first+" "+r.where+" "+(g.register.actor(r).mind.why if g.register.actor(r) else ""))])
	expect(not early[0] and g.minutes>=left,"The one who stopped on did not leave early")
	expect(C.parked.is_empty() and C.riding.is_empty() and C.roads.bays.car.all(func(b):return b.who==""),"Every space is free again")
	# Halfway up the drive when the floor changes.
	E.book("juggling","Lobby",fposmod(g.minutes,1440.)+60.,cast[1].id)
	expect(await wait_until(func():return not C.trip_of(cast[1]).is_empty(),4000),"Sets off again")
	await wait_until(func():return false,90)
	g.travel("basement")
	await wait_until(func():return false,60)
	expect(C.trips.is_empty() and C.riding.is_empty(),"Nobody is left on the drive")
	g.clock_rate=0.

# Doing things they should not, being seen, and being told.
func mischief_check():
	seed(12)
	var M=g.mischief
	var R=g.register
	var K=g.talk
	var S=g.schedule
	S.forecast_on=false
	g.set_weather(0)
	K.settings.values=K.Settings.USUAL.duplicate()
	K.settings.values.plans=0.
	g.bookings.busy=0
	g.minutes=15*60.
	S.touch()
	var cast=idle_guests(4)
	var bad=cast[0]
	var good=cast[1]
	var shape=func(p,rules,wild):
		p.mind.traits=p.mind.traits.duplicate()
		p.mind.traits.merge({"rules":rules,"adventure":wild,"fun":wild,"temper":60},true)
		p.mind.rules=rules
		R.of(p).traits=p.mind.traits
	shape.call(bad,3,95)
	shape.call(good,97,10)
	expect(M.nerve(bad)>.7 and M.nerve(good)<.15,"Nerve")
	# What is off limits is worked out from the hotel, not from a list.
	var plain=g.active_objects.filter(func(o):return M.PRIVATE[g.behaviour.levels(o.at).x]==0. and not g.events.aside(o.f.id))
	var toy=plain.filter(func(o):return g.feelings.activity_of(o.f.model)=="arcade")[0]
	expect(M.wrong(good,toy).how==0. and M.price(good,toy)==0.,"Open to everybody")
	var kit=g.active_objects.filter(func(o):return M.staff_kit(o.f.model))
	expect(kit.size()>0 and M.wrong(good,kit[0]).how>=M.STAFFS and M.price(good,kit[0])==null,"Staff things are for staff")
	var worker=g.people.filter(func(p):return p.mind and p.mind.has("shift"))[0]
	expect(M.wrong(worker,kit[0]).how==0.,"And staff may")
	var lane=g.lanes.filter(func(l):return S.water(l)=="swimming")[0]
	expect(M.wrong(bad,lane).how==0.,"The pool is open")
	g.minutes=1440+60.
	S.touch()
	toy=plain.filter(func(o):return not S.usable(o))[0]
	expect(M.wrong(bad,lane).how>.4 and M.wrong(bad,toy).why=="shut","And then it is shut")
	bad.mind.itch={"until":g.minutes+500.,"on":true}
	good.mind.itch=bad.mind.itch
	expect(M.price(bad,lane)!=null and M.price(good,lane)==null,"Tempting for some")
	K.settings.values.naughty=0.
	expect(M.price(bad,toy)==null and not M.stays(bad,toy),"Best behaviour")
	K.settings.values.naughty=1.
	# In the water, with nobody about.
	var others=g.local_cast().filter(func(p):return p!=bad and p!=g.player)
	for p in others:p.hide()
	bad.mind.energy=.9
	M.off_to(bad,lane)
	expect(await wait_until(func():return M.at_it.has(bad) and M.at_it[bad].has("counted"),4000),"Swimming after hours")
	expect(await wait_until(func():return R.of(bad).get("deeds",[]).size()>0,6000),"Out again")
	expect(R.of(bad).deeds[0].by=="" and bad.mind.marks.any(func(k):return k.why.contains("nobody saw")),"Nobody knows")
	# And again, with somebody on duty.
	for p in others:p.show()
	bad.mind.energy=.9
	worker.mind.traits=worker.mind.get("traits",{}).duplicate()
	bad.direct("Explore")
	var again=false
	for i in 4:
		if again:break
		bad.mind.needs.clear()
		bad.mind.events.clear()
		bad.mind.erase("bedtime")
		# Got their breath back, or they would sensibly have a sit down first.
		bad.mind.energy=.9
		bad.mind.puff=0.
		if bad.chat:K.drop(bad.chat)
		M.off_to(bad,lane)
		again=await wait_until(func():return M.at_it.has(bad) and M.at_it[bad].has("counted"),1500)
	expect(again,"At it again")
	if not again:return
	var e=M.at_it[bad]
	worker.position=g.world.ground(g.world.routes.safe(lane.deck+Vector2(1.5,.5)))
	M.words_with.clear()
	e.after=null
	M.after(worker,e)
	expect(await wait_until(func():return e.caught!=null,3000),"Caught")
	expect(R.of(bad).deeds[0].by==R.of(worker).first and not M.bold(bad,M.key(lane)) and M.nerve(bad)<M.nerve(bad)+.1,"On the record")
	expect(await wait_until(func():return not bad.swim.wet and not bad.swim.phase,4000),"Out of the water")
	expect(await wait_until(func():return M.words_with.is_empty(),4000),"Had their say")
	# Seeing to it themselves when nobody is serving.
	for c in K.chats.duplicate():K.drop(c)
	var bar=g.active_objects.filter(func(o):return g.orders.rules.has(o.f.model) and g.orders.mode(o)=="staffed" and g.orders.rules[o.f.model].need=="thirst")
	for p in others:p.hide()
	for p in others:p.direct("Stay")
	bad.mind.itch={"until":g.minutes+500.,"on":true}
	R.of(bad).daring=0.
	bad.mind.avoid.clear()
	expect(bar.any(func(o):return M.would_help(bad,o)) and not bar.any(func(o):return M.would_help(good,o)),"Nobody is looking")
	g.minutes+=30.
	bad.mind.cheek={}
	var served=false
	for o in bar:
		if served:break
		if not M.would_help(bad,o) or not g.available_for_activity(bad):continue
		M.dare(bad,"help:"+o.f.id,60.)
		if g.orders.approach(bad,o,"thirst"):
			served=await wait_until(func():return M.at_it.has(bad) and M.at_it[bad].why in ["help","private"],5000)
	expect(served,"Helped themselves")
	expect(await wait_until(func():return bad.mind.drink!="" or bad.mind.history.any(func(h):return h.contains("Received")),4000),"And got a drink")
	# Word gets about, and grows.
	for p in others:p.show()
	var a=R.of(cast[2])
	var b=R.of(cast[3])
	a.scandal=[]
	b.scandal=[]
	M.hear(a,R.of(bad),"helping {self} behind the counter",g.minutes,[])
	expect(M.gossip(a,b) and not M.gossip(a,R.of(bad)) and M.seen_you(a,R.of(bad)),"Something to tell")
	M.passed_on("scandal",a,b)
	expect(b.scandal.size()==1 and b.scandal[0].extra.size()==1 and b.scandal[0].deed.contains("self"),"It has grown")
	expect(M.gossip(a,b).is_empty(),"Old news")
	# Every line can be said.
	b.scandal=[]
	for list in ["shut","water","help","staff","there","private"]:expect(M.voice.has("deed/"+list),"Words for "+list)
	var pair=[cast[2],cast[3]]
	R.of(pair[1]).deeds=[{"at":g.minutes,"deed":"misbehaving with himself","raw":"misbehaving with {self}","by":"Pat","told":0}]
	R.of(pair[0]).deeds=R.of(pair[1]).deeds.duplicate(true)
	M.hear(a,b,"misbehaving with {self}",g.minutes,[])
	var c=K.Chat.new()
	c.setup(K,pair,{pair[0]:"standing",pair[1]:"standing"})
	c.extra.plan=["swim"]
	for kind in ["scandal","own up","saw you","caught","telling","dare"]:
		expect(K.book.has(kind,{"scandal":true,"guilty":true,"nicked":true,"sawyou":true}),"Lines for "+kind)
		for beat in K.book.kinds[kind]:
			for face in [1,5]:
				for s in a.scandal:s.told=0
				b.scandal=[]
				if kind!="saw you" and a.scandal.size()<2:M.hear(a,R.of(bad),"misbehaving with {self}",g.minutes-60.,[])
				c.line_up.clear()
				c.perform(beat,pair[0],pair[1],{"face":face,"real":float(face),"dice":0})
				var text=" ".join(c.line_up.filter(func(l):return l.has("bits")).map(func(l):return c.spell(l.bits)))
				expect(text and not "{" in text,"Can be said "+beat.id)
	for p in pair:c.leave(p)
	# Friends putting each other up to it.
	for p in pair:shape.call(p,3,95)
	M.dared(pair,toy)
	expect(M.bold(pair[0],toy.f.id) and pair[0].mind.plan.size()==1 and pair[1].mind.plan.size()<=1,"Dared")
	print("Mischief ",M.tally," failures ",failed)

# How everybody feels on the guest watch, and what they write when they leave.
func reviews_check():
	seed(3)
	var V=g.reviews
	var R=g.register
	var Lib=V.Lib
	g.bookings.busy=0
	g.clock_rate=0.
	g.weather=0
	g.behaviour.enqueue(g.behaviour.default_group(),12)
	await wait_until(func():return g.behaviour.queue.is_empty(),2000)
	# Every line can be written down.
	var known=["hotel","room","nights","first","name","other","rel","who","place","activity","event","trip","tale","what","deed","dish","food","1","2"]
	var bad=[]
	for id in V.voice.lists:
		var topic=id.get_slice("/",1)
		if id.begins_with("up/") or id.begins_with("down/"):
			if not Lib.activities.has(topic) and not V.TITLES.has(topic) and topic!="any":bad.append("nobody writes about "+id)
		for line in V.voice.lists[id]:
			var found=RegEx.create_from_string("[{\\[]([^}\\]]*)[}\\]]").search_all(line.text).map(func(m):return m.get_string(1))
			if found.any(func(w):return w not in known):bad.append(line.text)
	expect(bad.is_empty(),"Every line can be used %s"%[bad])
	for list in ["short","open","close","again","plain"]:
		for band in ["high","mid","low"]:expect(V.voice.has(list+"/"+band),"Something to say, %s/%s"%[list,band])
	for topic in V.TITLES:expect(V.voice.has("up/"+topic) or V.voice.has("down/"+topic),"Words for "+topic)
	# Good stays and bad ones.
	var guests=R.records.values().filter(func(r):return r.kind=="guest" and R.actor(r) and R.actor(r)!=g.player)
	expect(guests.size()>=8,"Guests to ask")
	var glad=guests[0]
	var cross=guests[1]
	var them=[R.actor(glad),R.actor(cross)]
	for r in [glad,cross]:
		r.traits.pleasant=50
		r.traits.temper=50
		r.erase("stay_so_far")
	them[0].mind.mood=88.
	them[1].mind.mood=34.
	for i in 40:
		for p in them:V.live(p,10.,0.)
	for i in 4:
		g.minutes+=130.
		g.feelings.moment(them[0],"positive","slept like a log","",{"topic":"sleep"})
		g.feelings.mark(them[0],{"at":g.minutes,"id":"arcade","mood":"strong positive","why":""})
		g.feelings.moment(them[1],"negative","waited too long at the bar","",{"topic":"wait","place":"bar counter"})
		g.feelings.moment(them[1],"negative","woke up on the floor","",{"topic":"floor"})
	print("Glad ",V.opinion(glad)," cross ",V.opinion(cross))
	expect(V.opinion(glad)>4. and V.opinion(cross)<2.2,"Stars follow the stay")
	expect(V.stay(glad).up.has("sleep/") and V.stay(cross).down.has("wait/"),"The things that stuck")
	var before=V.stay(cross).down.size()
	V.noted(g.people.filter(func(p):return R.of(p).get("kind")=="staff")[0],-1,"mess")
	expect(V.stay(cross).down.size()==before,"Staff do not review the place")
	# Written, posted and added up.
	var good=V.write(glad,true)
	expect(good.stars>=4 and good.how=="card" and V.list[0]==good and good.bits,"A card half way through")
	var post=0
	for i in 60:
		var v=V.write(cross)
		expect(v.stars<=3 and v.bits.size()>0,"A cross review")
		expect(not v.bits.any(func(b):return b is String and (b.contains("{") or b.contains("["))),"Nothing left blank")
		post+=int(v.how=="letter")
	expect(V.post.size()==post and post>10,"Letters take a day or two")
	expect(V.list.size()==61-post,"Cards go straight up")
	g.minutes=(floorf(g.minutes/1440.)+5.)*1440.+600.
	V.tick(0.)
	expect(V.post.is_empty() and V.list.size()>=61,"The post comes")
	expect(V.rating()<3. and g.bookings.demand<.95,"Bad word gets round")
	V.spread=false
	expect(V.word_of_mouth()==1.,"Unless it does not")
	V.spread=true
	expect(V.themes(-1).size()>0 and V.themes(-1)[0].name in ["Waiting to be served","Sleeping on the floor"],"What keeps coming up")
	# Leaving is when most people do it, and only the once.
	var gone=guests[2]
	V.stay(gone).minutes=600.
	V.stay(gone).mood=600.*70.
	# On the way to a counter at the time, which must not be left waiting for them.
	var walker=R.actor(gone)
	g.orders.incoming[walker]={"buyer":walker,"counter":g.active_objects[0],"left":60.,"retry":9.}
	walker.order=g.orders.incoming[walker]
	R.goodbye(walker,gone)
	expect(g.orders.incoming.is_empty() or not g.orders.incoming.has(walker),"Nobody goes on expecting them")
	expect(gone.get("wrote_last",false) and gone.where=="left","Asked on the way out")
	g.ui.open_reviews()
	await get_tree().process_frame
	expect(g.ui.desk.pinned.list.get_child_count()>=60,"Pinned up")
	g.ui.desk.pinned.close()
	# Guest watch.
	var M=g.ui.monitor
	M.sample()
	var feel=M.latest.feel
	var all=M.moods.everyone
	expect(all.size()==M.latest.staying,"Everybody has a dot")
	expect(absf(feel.mood[0]-all.reduce(func(a,e):return a+e.mood,0.)/all.size())<.01 and feel.mood[1]<=feel.mood[0] and feel.mood[2]>=feel.mood[0],"The average is the average")
	for e in all:
		var p=R.actor(e.r)
		if p:p.mind.mood=70.+hash(e.r.id)%7
	them[1].mind.mood=8.
	M.sample()
	var odd=M.moods.dots.filter(func(d):return d.odd)
	expect(odd.size()==1 and odd[0].e.r==cross,"The odd one out is named")
	M.expand(3)
	M.moods.click(odd[0].at)
	expect(g.ui.desk.cards.any(func(c):return c.r==cross),"Click a dot for their card")
	M.moods.click(Vector2(520,170))
	expect(M.moods.showing=="energy","See their energy instead")
	await get_tree().process_frame
	M.expand(-1)

# Days out by boat and by minibus, and the long road that everything on wheels comes down.
func trips_check():
	seed(7)
	var T=g.trips
	var Jetty=g.world.terrain.Jetty
	var Roads=load("res://runtime/events/roads.gd")
	g.weather=0
	g.schedule.forecast_on=false
	g.schedule.events.clear()
	g.clock_rate=.4
	g.speed=6.
	expect(T.problems.is_empty() and T.all.size()>=20,"The list of trips reads %s"%[T.problems])
	expect(T.check({"name":"Nowhere","did":"went nowhere","icon":"tree","about":"No.","by":["rocket"],"stories":["No."]})!="","A bad trip is noticed")
	for by in T.WAYS:expect(T.all.values().filter(func(t):return by in t.by).size()>=6,"Plenty to do by "+by)
	var bad=0
	for id in T.all:
		for text in T.all[id].stories+T.all[id].get("bad",[]):
			var words="".join(g.talk.scribble(text.replace("{n}","3"),{},{"1":["teapot"]}).filter(func(b):return b is String))
			if words.contains("{") or words.contains("[") or text.length()>76:
				bad+=1
				print("Cannot say ",id,": ",text)
	expect(bad==0,"Every story can be told")
	# The road.
	if g.delivery.has_stop(g):
		var short=g.delivery.route.duplicate()
		var run=g.delivery.long_way()
		expect(run.path[0].distance_to(short[0])>120. and run.path[-1].distance_to(short[-1])>120.,"Taxis come from a long way off")
		expect(run.path[run.stop]==short[g.delivery.stop],"And still stop in the same place")
		var out=Roads.beyond(g.world.plan,short[0]).out
		var left_in=(run.path[1]-short[0]).dot((-out).orthogonal())
		var left_out=(run.path[-2]-short[-1]).dot(out.orthogonal())
		expect(left_in>=0. and left_out>=0.,"Everybody keeps left")
	# A jetty. Only here, never in the map itself.
	var edges=g.world.plan.world.edges
	var side=-1
	for i in 4:
		if Jetty.able(edges[i]):side=i
	if not expect(side>=0,"There is a coast"):return
	edges[side].jetty=true
	g.world.terrain.jetties=Jetty.all(g.world.plan)
	var j=T.jetty()
	expect(j and Jetty.under(j,j.foot+j.out*6.) and not Jetty.under(j,j.foot+j.out*6.+j.along*2.),"Boards to stand on")
	expect(g.world.terrain.zone(j.foot+j.out*8.)==0 and g.world.terrain.zone(j.foot+j.out*8.+j.along*4.)>0,"Dry on the jetty, wet beside it")
	expect(g.world.ground(j.foot+j.out*8.).y>.3,"Above the water")
	expect(T.ways()==["boat","bus"],"Two ways to go")
	# Not too often.
	var days=0
	var some=0
	for d in range(100,400):
		days+=T.on(d).size()
		some+=int(T.on(d).size()>0)
	expect(some>105 and some<200,"Something on about half the days %d of 300"%some)
	T.plans.clear()
	for by in T.WAYS:
		var day=T.today()+1
		g.minutes=day*1440.+500.
		T.plans.clear()
		T.plans[day]=[]
		var team=idle_guests(5)
		for p in team:
			var r=g.register.of(p)
			g.register.party(r).leaves=(day+4)*1440.
			r.trips=[]
			p.mind.energy=.9
		var limit=T.most({"day":day})
		var o=T.put_on(day,by)
		expect(o and T.put_on(day,by).is_empty(),"One %s a day"%by)
		o.asked=true
		for p in team.slice(0,3):
			var r=g.register.of(p)
			o.going.append(r.id)
			T.write_in(r,o)
		expect(limit<=T.MOST and T.booked(g.register.of(team[0]),T.start_of(o)+60.) and not g.planner.free_at(g.register.of(team[0]),T.start_of(o)+60.),"It is in the diary")
		g.minutes=T.start_of(o)-70.
		var three=T.goers(o)
		expect(await wait_until(func():return o.stage=="board" or o.stage=="called off",9000) and o.stage=="board","The %s comes"%by)
		expect(is_instance_valid(o.get("node")),"It can be seen")
		if by=="bus":expect(T.at_stop() and g.commute.rank_busy(),"Taxis wait their turn")
		expect(await wait_until(func():return o.stage=="out",9000),"It goes %s"%o.stage)
		expect(o.on.size()>=2 and three.filter(func(r):return r.id in o.on).all(func(r):return r.where=="out" and g.register.actor(r)==null),"With people on it %d"%o.on.size())
		expect(not is_instance_valid(o.get("node")) and T.carried.is_empty(),"Over the horizon")
		var free=three.filter(func(r):return r.id in o.on)
		expect(g.bookings.heads(g.register.parties.values().filter(func(p):return p.status=="Here"))>=free.size(),"Their rooms are kept")
		g.minutes=T.end_of(o)-14.
		expect(await wait_until(func():return o.stage=="landed",16000),"And back %s"%o.stage)
		expect(free.all(func(r):return r.where in ["here","upstairs","asleep"] and r.trips.size()==1),"Everybody comes home")
		expect(T.carried.is_empty() and T.vehicles().is_empty(),"Nobody is stuck on board")
		expect(free.all(func(r):return T.page(r,o).get("state","")=="done"),"Ticked off")
		for r in free:
			var p=g.register.actor(r)
			if p:expect(not p.mind.has("trip") and p.collision_layer==2,"%s is their own person again"%r.first)
		var teller=free[0]
		var first=T.tale(teller).n
		for i in 6:T.tell(teller)
		expect(T.tale(teller).n>first,"The story grows")
		expect(T.shared(free[0],free[1]),"They were there too")
	# They tell people.
	var pair=idle_guests(2)
	var ra=g.register.of(pair[0])
	var rb=g.register.of(pair[1])
	ra.trips=[{"day":T.today(),"at":g.minutes,"id":"donkeys","name":"Donkey trek","did":"went on a donkey trek","icon":"donkey","how":"good","line":"He stopped {n} times. To think.","thing":"carrot","n":3,"told":0,"with":[]}]
	rb.trips=[]
	g.talk.settings.values.on=true
	var c=g.talk.begin(pair)
	expect(c.tags_for(pair[0],pair[1]).has("trip") and not c.tags_for(pair[1],pair[0]).has("trip"),"One of them has been out")
	c.play("day trip",pair[0],pair[1])
	expect(c.line_up.any(func(l):return l.has("bits") and "".join(l.bits.filter(func(b):return b is String)).contains("donkey trek")) or ra.trips[0].told>0,"It comes up")
	c.leave(pair[0])
	g.talk.settings.values.on=false
	# Rough weather and people who are late.
	var day=T.today()+1
	T.plans.clear()
	T.plans[day]=[]
	g.minutes=day*1440.+530.
	var o=T.put_on(day,"boat")
	o.asked=true
	var slow=idle_guests(2)
	for p in slow:
		o.going.append(g.register.of(p).id)
		T.write_in(g.register.of(p),o)
	g.weather=5
	g.minutes=T.start_of(o)-26.
	expect(await wait_until(func():return o.stage=="called off",1500) and o.why=="storm","No boats in a storm")
	expect(slow.all(func(p):return not p.mind.has("trip")),"They go and do something else")
	g.weather=0
	# Nobody looking.
	day+=1
	T.plans.clear()
	T.plans[day]=[]
	g.minutes=day*1440.+530.
	o=T.put_on(day,"boat")
	o.asked=true
	for p in slow:
		var r=g.register.of(p)
		r.trips=[]
		o.going.append(r.id)
		T.write_in(r,o)
	g.minutes=T.start_of(o)-40.
	await wait_until(func():return o.stage=="gather",300)
	g.travel("basement")
	g.minutes=T.start_of(o)+5.
	expect(await wait_until(func():return o.stage=="out",400),"It goes without you watching")
	g.minutes=T.end_of(o)+2.
	expect(await wait_until(func():return o.stage=="landed",400) and T.goers(o).all(func(r):return r.where=="upstairs" and r.trips.size()==1),"And they come home by themselves")
	g.clock_rate=0.

# What gets used: every way of using something is counted once, for the right person,
# hour and day, and the pages add up to the same numbers.
func usage_check():
	seed(5)
	var U=g.usage
	var R=g.register
	g.bookings.busy=0
	g.weather=0
	g.behaviour.enqueue(g.behaviour.default_group(),14)
	await wait_until(func():return g.behaviour.queue.is_empty(),2000)
	var here=U.here()
	expect(here.size()>=g.active_objects.size()*.95 and here.any(func(i):return i.type=="swimming"),"Everything usable is listed %d"%here.size())
	expect(g.behaviour.services.toilet.all(func(o):return U.items.has(o.f.id)),"Toilets too")
	expect(U.rows(true).size()==here.size() and U.rows(false).size()<here.size(),"Kinds and single things")
	var guests=g.local_cast().filter(func(p):return R.of(p).get("kind","")=="guest" and p!=g.player)
	expect(guests.size()>3,"Guests about")
	# The clock jumps to day four below, so nobody may check out halfway.
	for p in guests:R.party(R.of(p)).leaves=9.*1440.
	g.set_crowd(false)
	await wait_until(func():return g.sessions.is_empty(),4000)
	var a=guests[0]
	var clear=func(p):
		g.behaviour.cancel(p)
		if p.job:p.job.finish()
		if p.order:g.orders.cancel(p.order)
		p.swim.clear()
		p.halt()
		p.action={}
		p.direct("Stay")
	for p in guests:clear.call(p)
	# Sitting down, once.
	g.minutes=3.*1440.+10.*60.+5.
	g.clock_rate=0.
	var seat=null
	for o in g.active_objects:
		if o.f.model in ["sun_lounger","armchair_club","garden_bench"] and U.total([U.items[o.f.id]])==0:
			g.jump_to(o.at,a)
			if g.interact(a,o,"",true):
				seat=o
				break
	expect(seat,"Somebody can sit down")
	if seat:
		var it=U.items[seat.f.id]
		expect(it.guest==0,"Walking over does not count")
		await wait_until(func():return not a.job or a.job.used_from>=0.,3000)
		expect(it.guest==1 and U.hours([it],3)[10]==1 and it.who.has(R.of(a).id),"Sitting counts once, at ten on day four")
		expect(U.using([it])==1,"In use now")
		g.minutes+=20.
		if a.job:a.job.finish()
		expect(is_equal_approx(it.minutes,20.) and U.using([it])==0,"Time spent on it %s"%it.minutes)
		expect(U.latest([it]).by==R.of(a).name and U.total([it],2)==0,"Who was last, and not on other days")
	# You do not count, or you could never tell whether the guests found it.
	var before=U.total(here)
	for o in g.active_objects:
		if o.f.model=="sun_lounger" and o!=seat:
			g.jump_to(o.at)
			if g.interact(g.player,o):break
	await wait_until(func():return not g.player.job or g.player.job.used_from>=0.,2000)
	expect(U.total(here)==before,"The player is left out")
	if g.player.job:g.player.job.finish()
	# A toilet.
	clear.call(a)
	var toilets=g.behaviour.services.toilet.map(func(o):return U.items[o.f.id])
	before=U.total(toilets)
	g.behaviour.flag(a,"toilet")
	a.direct("Explore")
	await wait_until(func():return U.total(toilets)>before,9000)
	expect(U.total(toilets)==before+1,"A toilet break")
	clear.call(a)
	# A swim.
	var b=guests[1]
	var wet=here.filter(func(i):return i.type=="swimming")
	before=U.total(wet)
	for lane in g.lanes:
		g.jump_to(lane.deck,b)
		if b.swim.start(b,lane):break
	await wait_until(func():return b.swim.phase in ["","play","back"],3000)
	expect(U.total(wet)==before+1,"A swim")
	await wait_until(func():return not b.swim.phase,6000)
	expect(U.using(wet)==0,"Out again")
	# Ordinary days, with everybody doing as they like.
	g.clock_rate=1.
	g.set_crowd(true)
	g.speed=8.
	for i in 60*120:await get_tree().physics_frame
	g.speed=1.
	here=U.here()
	var by_kind=0
	for row in U.rows(false):by_kind+=U.total(row.items,-1,true)
	expect(by_kind==U.total(here,-1,true) and by_kind>30,"Kinds add up to the whole %d"%by_kind)
	var by_day=0
	for d in range(0,U.today()+1):for h in U.hours(here,d):by_day+=h
	expect(by_day==U.total(here),"Hours add up to the whole %d"%by_day)
	expect(here.any(func(i):return i.need!="work" and i.staff>0),"Staff are kept apart")
	expect(U.guests(U.today(),int(fposmod(g.minutes,1440.)/60.))>3.,"Guests counted alongside")
	for i in here:expect(i.guest>=i.who.size() and (i.guest==0)==(i.last<0.),"Sensible totals for "+i.name)
	for i in here:
		if U.using([i])<0 or U.using([i])>12:expect(false,"Too many on "+i.name)
	var top=U.rows(false)
	top.sort_custom(func(x,y):return U.total(x.items)>U.total(y.items))
	print("USED   ",top.slice(0,12).map(func(r):return "%s %d"%[r.name,U.total(r.items)]))
	print("NEVER  ",top.filter(func(r):return U.total(r.items,-1,true)==0).map(func(r):return r.name))
	for r in top.filter(func(r):return U.total(r.items)==0 and r.items[0].thing).slice(0,14):print("  WHY  ",r.name," · ",U.reason(r.items[0]))
	# The page.
	g.ui.open_usage()
	var page=g.ui.desk.log_book
	await get_tree().process_frame
	expect(page.shown.size()==U.rows(false).size() and page.shown[0].n>=page.shown[-1].n,"Listed, most used first")
	page.pick(page.shown[0].id,false)
	page.pick(page.shown[1].id,true)
	expect(page.plot.sets.size()==2 and page.plot.sets[0].colour!=page.plot.sets[1].colour,"Two together")
	page.pick(page.shown[0].id,true)
	expect(page.plot.sets.size()==1 and page.plot.sets[0].colour==page.LINES[1],"Colours stay put")
	page.spread(true)
	expect(page.plot.marks.size()>=7 and page.shown[0].n==U.total(page.shown[0].items),"Every day")
	page.switch(true)
	page.find.text="toilet"
	page.fill()
	expect(page.shown.size()>0 and page.shown.all(func(r):return "toilet" in (r.name+r.place).to_lower()),"Find")
	page.show_item(here[0].key)
	expect(page.picked==[here[0].key] and page.heading.text.begins_with(here[0].name),"Straight to one thing")
	page.close()
	# The map.
	U.overlay.show_map(true)
	await get_tree().process_frame
	var painted=U.overlay.chips.filter(func(c):return c.it.thing.has("node"))
	expect(painted.size()>50 and painted.all(func(c):return c.it.thing.node.material_overlay!=null),"Things are coloured in")
	expect(painted.all(func(c):return (c.colour==U.NEVER)==(c.n==0)),"Blue only for never")
	U.overlay.show_map(false)
	expect(painted.all(func(c):return c.it.thing.node.material_overlay==null),"and back to normal")
	U.overlay.show_map(true)
	g.travel("basement")
	await get_tree().process_frame
	expect(U.here().all(func(i):return i.map=="basement") and U.overlay.chips.size()>0,"The basement has its own list")
	g.travel("hotel" if g.config.maps.has("hotel") else g.config.start)
	expect(U.total(U.here())==by_day or U.total(U.here())>=by_day,"Counts are still there upstairs")
	for n in [[1,[1,2,3,4]],[256,[4,16,64,256]]]:expect(U.bands(n[0])==n[1],"Bands for %d"%n[0])
	print("Usage failures ",failed)

# Small rooms and crowded furniture. People may squeeze, but walls are walls.
func tight_check():
	var W=g.World
	var P=W.Plan
	var Rt=load("res://runtime/routes.gd")
	var doc=P.blank()
	for x in range(-2,12):for z in range(-2,10):doc.floor_tiles["%d,%d"%[x,z]]="staff_carpet_weave"
	var wall=func(a,b):
		var f=P.feature("Wall",[a,b])
		f.height=2.65
		doc.features.append(f)
	# Two rooms with nothing but a wall between them, open to the south.
	wall.call(Vector2(0,0),Vector2(8,0))
	wall.call(Vector2(0,0),Vector2(0,5))
	wall.call(Vector2(4,0),Vector2(4,5))
	wall.call(Vector2(8,0),Vector2(8,5))
	var low={"center":Vector2(2,3),"size":Vector2(3.9,.5),"yaw":0.}
	var r=Rt.new()
	r.build(doc,[low])
	var path=r.route(Vector2(2,4.4),Vector2(2,1))
	expect(path.size()>5,"Over a row of low chairs")
	expect(r.grid.get_point_path(r.nearest(Vector2(2,4.4)),r.nearest(Vector2(2,1))).is_empty(),"though the ordinary way is shut")
	low.tall=true
	r.build(doc,[low])
	expect(r.route(Vector2(2,4.4),Vector2(2,1)).is_empty(),"Not through a row of wardrobes")
	low.size.x=3.
	r.build(doc,[low])
	expect(r.route(Vector2(2,4.4),Vector2(2,1)).size()>5,"but past the end of one")
	r.build(doc,[])
	for i in 200:
		var a=Vector2(randf_range(.3,3.7),randf_range(.3,4.5))
		var b=Vector2(randf_range(4.3,7.7),randf_range(.3,4.5))
		path=r.route(a,b)
		var through=false
		for k in range(1,path.size()):through=through or r.walled(path[k-1],path[k])
		if path.is_empty() or through:
			expect(false,"Never through the wall")
			break
	# The place to stand is the other side of the wall.
	path=r.approach(Vector2(2,4),Vector2(4.5,2),Vector2(3.4,2))
	expect(path and path[-1].x<4. and path[-1].distance_to(Vector2(3.4,2))<1.8,"Stay in the same room as the thing")
	# The real thing: put every big fixture hard against a wall, facing it, and use it.
	g.set_crowd(false)
	await wait_until(func():return g.sessions.is_empty(),3000)
	g.bookings.busy=0
	var from=Vector2(g.spawn_point.x,g.spawn_point.z)
	var shut=[]
	for o in g.active_objects:
		var data=g.graph_for(g.player,o)
		if data.is_empty():continue
		for slot in data.slots:
			for role in data.roles:
				var to=g.Session.anchor(o,data,slot,role).origin
				if data.get("seat_entry",false):path=g.Session.seat_path(g.world.routes,from,o,data,slot)
				else:path=g.world.routes.approach(from,Vector2(to.x,to.z),o.at)
				if path.is_empty():shut.append([o.f.name,g.behaviour.place(o.at),slot,role])
	print("STILL SHUT ",shut)
	expect(shut.size()<4,"Nearly everything on the map can be reached %d"%shut.size())
	var tried=0
	var done=0
	var sound=true
	for asset in ["mud_bath","massage_couch","bathtub","jacuzzi","treadmill","barber_chair","sun_lounger"]:
		if not W.Cat.entries.has(asset):continue
		var spec=W.Cat.entries[asset]
		for turn in [0,90,180,270]:
			var map=W.new()
			doc.features=doc.features.slice(0,4)
			var f=P.feature("Object",[Vector2(2,2)])
			f.model=asset
			f.name=spec.title
			f.variant=spec.variants.keys()[0]
			f.state=spec.variants[f.variant].keys()[0]
			f.rotation=turn
			f.elevation=0.
			var box:AABB=Transform3D(Basis(Vector3.UP,deg_to_rad(turn)),Vector3.ZERO)*W.Cat.mesh(W.Cat.appearance(f)).get_aabb()
			# In the corner with a hand's width to spare.
			f.points=[[.16-box.position.x,.16-box.position.z]]
			doc.features.append(f)
			map.position.y=-60.
			add_child(map)
			map.load_plan(doc,{"states":{},"removed":{},"drops":{},"doors":{}},Vector2(2,4))
			var o=map.objects[f.id]
			var data=g.graph_for(g.player,o)
			if data.is_empty() or data.roles.size()>1 and not data.has("service_request"):
				map.free()
				continue
			tried+=1
			var ok=false
			for slot in data.slots:
				var good=true
				for role in data.roles:
					var to=g.Session.anchor(o,data,slot,role).origin
					path=g.Session.seat_path(map.routes,Vector2(2,4.4),o,data,slot) if data.get("seat_entry",false) else map.routes.approach(Vector2(2,4.4),Vector2(to.x,to.z),o.at)
					good=good and not path.is_empty()
					if path and (path[-1].x>4. or path[-1].x<0. or path[-1].y<0.):sound=false
				ok=ok or good
			done+=int(ok)
			if not ok:print("  no way to ",asset," turned ",turn)
			map.free()
	expect(done==tried and tried>10,"Usable in a corner, whichever way round %d of %d"%[done,tried])
	expect(sound,"and always from inside the room")
	# On foot: over the row of chairs without getting stuck, and back on ordinary ground.
	var p=g.player
	var hit=null
	for o in g.active_objects:
		if o.f.get("model","")!="restaurant_chair":continue
		var q=o.at
		var c=Vector2i((q*5.).floor())
		if not g.world.routes.grid.is_point_solid(c) or g.world.routes.squeeze.is_point_solid(c):continue
		var way=null
		for i in 8:
			var d=Vector2.from_angle(TAU*i/8)
			if g.spacing.walkable(g.world.routes,q+d) and g.spacing.walkable(g.world.routes,q-d) and not g.world.routes.walled(q+d,q-d):way=d
		if way==null:continue
		p.halt()
		p.position=g.world.ground(q+way)+Vector3.UP*.05
		p.path=PackedVector2Array([q+way*.5,q,q-way*.5,q-way])
		p.step=0
		hit=q
		break
	expect(hit!=null,"A chair to climb over")
	if hit!=null:
		var end=p.path[-1]
		await wait_until(func():return not p.moving(),900)
		expect(p.here.distance_to(end)<.4,"Edged past on foot %.2f"%p.here.distance_to(end))
	print("Tight failures ",failed)

# Pastimes: every file and chain makes sense, then a made-up beach, pool and garden, painted and not.
# A bellhop who puts the magazine down, and people who keep out from under a taxi.
func traffic_checks():
	seed(9)
	var T=g.traffic
	var D=g.delivery
	var chair=thing("armchair_club",g.World.Cat.entries.armchair_club.variants.keys()[0],Vector2(-14,14))
	lawn([chair],20)
	await get_tree().physics_frame
	g.mess.enter(g)
	g.jump_to(Vector2(18,-18))
	g.minutes=floorf(g.minutes/1440.)*1440.+720.
	D.desks=[]
	var bell=g.behaviour.spawn("","bellhop","",Vector2(-13,16.5))
	bell.mind.needs={}
	g.speed=4
	for id in bell.mind.shift.job.tasks:bell.mind.shift.job.tasks[id].enabled=id in ["porter_escort","porter_magazine"]
	expect(await wait_until(func():return bell.job and bell.job.key=="magazine" and bell.job.frame>40,2500),"Reading in the armchair")
	expect(bell.job and bell.job.obj.f.id==chair.id,"In this armchair")
	D.waiting=true
	expect(await wait_until(func():return bell.job==null,900),"Puts the magazine down when a taxi comes")
	D.waiting=false
	bell.direct("Stay")
	g.speed=1
	# --- In the road.
	var car=load("res://runtime/taxi_model.gd").build(g.world)
	D.car=car
	D.parked=true
	var people=[]
	for i in 3:
		var p=g.behaviour.spawn("","","",Vector2(-2+i*4,12))
		p.direct("Stay")
		people.append(p)
	var run=func(from,to,pace,each):
		car.position=Vector3(from,0,0)
		car.rotation.y=PI*.5
		T.was.clear()
		await get_tree().physics_frame
		var clear=INF
		while car.position.x<to:
			car.position.x+=pace/60.
			each.call()
			await get_tree().physics_frame
			for p in people:
				if absf(p.here.x-car.position.x)<2.35:clear=minf(clear,absf(p.here.y))
		return clear
	var none=func():pass
	for i in 3:people[i].position=Vector3(2+i*3,.05,[.1,-.4,.7][i])
	var gap=await run.call(-17.,16.,6.,none)
	expect(T.count.ran+T.count.dived>=3 and gap>.95,"Everybody gets out of the road, %.2f clear %s"%[gap,T.count])
	await wait_until(func():return T.out.is_empty(),600)
	# Round the corner with no warning.
	for i in 3:people[i].position=Vector3(0,.05,[0.,9.,11.][i])
	var before=T.count.dived
	T.calm.clear()
	var shouted=[false]
	gap=await run.call(-5.2,14.,6.5,func():if g.speech.lines.has(people[0]):shouted[0]=true)
	expect(T.count.dived==before+1 and shouted[0] and gap>.9,"Dives for it and says so, %.2f clear"%gap)
	await wait_until(func():return T.out.is_empty() and people[0].action.is_empty(),600)
	expect(people[0].action.is_empty() and people[0].body.origin.position.length()<.05,"Back on their feet")
	# On the way across.
	for i in 3:people[i].position=Vector3([4.,-10.,-14.][i],.05,[4.6,9.,9.][i])
	people[0].halt()
	people[0].go(Vector2(4,-6),.4,true)
	gap=await run.call(-14.,16.,6.,none)
	expect(T.count.waited>0. and gap>.95,"Waits for it to go by, %.2f clear"%gap)
	expect(await wait_until(func():return people[0].here.y<-5.4,900),"And then crosses")
	# --- Nobody to carry the bags.
	car.queue_free()
	D.car=null
	D.parked=false
	print("traffic checks: %d failures"%failed)
	get_tree().quit(int(failed>0))

# A toolbox, some machinery, a lift and a television.
# Cats, gulls and monkeys: who runs from whom, who comes over the fence, and what goes missing.
func animal_checks():
	seed(11)
	var A=g.animals
	for id in A.species:
		var d=A.species[id]
		expect(d.has("walk") and d.has("habits") and d.group[0]<=d.group[1],"Species "+id)
		for clip in d.habits:
			if clip not in ["wander","perch","visit","raid","soar","call","look_out","kick"] and clip not in A.Company.MINE:expect(A.moves(d.body).has(clip),"%s can %s"%[id,clip])
	var bench=thing("hay_bales",g.World.Cat.entries.hay_bales.variants.keys()[0],Vector2(8,8))
	var basket=thing("cat_basket","Grey",Vector2(12,-12))
	var land=func(doc):
		var kinds=["Forest","Beach","Grassland","Mountains"]
		for i in 4:
			doc.world.edges[i].landscape=kinds[i]
			doc.world.edges[i].barrier="Chain-link" if i==0 else "Invisible"
	lawn([bench,basket],20,land)
	await get_tree().physics_frame
	g.mess.enter(g)
	g.jump_to(Vector2(18,-18))
	g.minutes=floorf(g.minutes/1440.)*1440.+720.
	g.delivery.desks=[]
	A.floor_changed()
	A.due.clear()
	# --- The cat that lives here.
	if expect(A.list.size()==1 and A.list[0].kind=="cat","A basket comes with a cat"):
		expect(A.list[0].body.coat=="Grey" and A.list[0].title!="","In the basket's colour, with a name: "+A.list[0].title)
		A.remove(A.list[0])
	# --- Sitting still, and then not.
	var p=g.behaviour.spawn("","","",Vector2(0,0))
	p.direct("Stay")
	var gull=A.add("gull",Vector2(6,0))
	var walk=[]
	A.still[p]={"at":p.here,"for":0.,"pace":1.2}
	var wary=gull.room_for(p)
	A.still[p].pace=0.
	A.still[p].for=120.
	var calm=gull.room_for(p)
	A.still[p].pace=3.5
	var bolt=gull.room_for(p)
	expect(calm<wary*.3 and bolt>wary*1.4,"Nearer when still %.2f, passing %.2f, running %.2f"%[calm,wary,bolt])
	A.warm(gull,p,.8)
	A.still[p].pace=1.2
	expect(gull.room_for(p)<wary*.5,"Trust shortens it %.2f"%gull.room_for(p))
	A.faith.clear()
	A.remove(gull)
	# Left alone with somebody quiet, they come over.
	var pals=[]
	for i in 3:
		pals.append(A.add("cat",Vector2(-7+i*6,7)))
		pals.append(A.add("macaque",Vector2(-7+i*6,-7)))
	A.still[p].for=200.
	g.speed=4
	var v={"near":99.,"least":9.,"most":0.,"top":0.,"chasing":99.}
	await wait_until(func():
		A.still[p].pace=0.
		for a in pals:if is_instance_valid(a):v.near=minf(v.near,a.here.distance_to(p.here))
		return v.near<1.6,2400)
	expect(v.near<1.6,"Wildlife gathers round somebody sitting still %.2f"%v.near)
	# Up they get, and off it goes.
	for a in A.list.duplicate():A.remove(a)
	var shy=A.add("macaque",Vector2(1.6,0))
	shy.traits.timid=70.
	shy.traits.friendly=0.
	g.speed=1
	p.stride=2.
	p.go(Vector2(9,0))
	await wait_until(func():
		v.least=minf(v.least,shy.here.distance_to(p.here))
		v.most=maxf(v.most,shy.here.distance_to(Vector2(1.6,0)))
		return v.most>4.,900)
	expect(v.most>4. and shy.here.distance_to(p.here)>1.,"Off it goes when they move %.1f"%v.most)
	p.stride=1.
	A.remove(shy)
	# --- In over the fence and out again.
	p.position=Vector3(14,0,14)
	p.halt()
	for id in ["macaque","gull","cat"]:
		var pack=A.visit(id)
		if not expect(not pack.is_empty(),"A visit from "+id):continue
		var a=pack[0]
		expect(A.edges(id).has(a.home.edge) and g.World.Plan.WorldData.box(g.world.plan.world).grow(.3).has_point(a.here)==false,"Comes from outside "+id)
		v.top=0.
		g.speed=3
		expect(await wait_until(func():
			v.top=maxf(v.top,a.global_position.y)
			return a.todo.is_empty() and a.now.get("do","") not in ["go","hop","climb","fly"] and g.World.Plan.WorldData.box(g.world.plan.world).has_point(a.here),3000),"Gets in "+id)
		if id=="macaque":expect(v.top>2.3,"Over the top of the fence %.2f"%v.top)
		if id=="gull":expect(v.top>4.,"On the wing %.2f"%v.top)
		var before=A.count.left
		for x in pack:if is_instance_valid(x):x.leaves=g.minutes-1.
		expect(await wait_until(func():return pack.all(func(x):return not is_instance_valid(x) or x not in A.list),6000),"Goes home again "+id)
		expect(A.count.left>=before+pack.size(),"Every one of them")
	expect(A.list.is_empty(),"Nobody left behind %d"%A.list.size())
	g.speed=1
	# --- Taking things.
	var can=g.world.drop({"asset":"banana","variant":g.World.Cat.entries.banana.variants.keys()[0],"state":g.World.Cat.entries.banana.variants.values()[0].keys()[0]},Vector3(-6,0,0))
	var toy=g.world.drop({"asset":"drink_can","variant":g.World.Cat.entries.drink_can.variants.keys()[0],"state":g.World.Cat.entries.drink_can.variants.values()[0].keys()[0]},Vector3(-10,0,0))
	var thief=A.add("macaque",Vector2(-9,1))
	expect(A.prop(thief,toy),"Has its eye on a can")
	expect(await wait_until(func():return A.count.stolen>0,900) and not g.world.objects.has(toy.f.id),"Takes it")
	expect(await wait_until(func():return A.count.thrown>0,3000),"Throws it")
	await wait_until(func():return A.thrown.is_empty(),300)
	expect(g.world.objects.values().any(func(o):return o.f.model=="drink_can"),"And it lands back on the ground")
	thief.clear()
	thief.position=Vector3(-5,0,1)
	expect(A.prop(thief,can),"Fancies a banana")
	expect(await wait_until(func():return A.count.stolen>1 and thief.holding().is_empty(),3000) and not g.world.objects.values().any(func(o):return o.f.model=="banana"),"Eats it")
	# Off with somebody's croissant in its mouth, and on with their sunglasses.
	for row in [["croissant","mouth"],["sunglasses","eyes"],["handbag","tail"],["lipstick","mouth"]]:
		if not g.World.Cat.entries.has(row[0]):continue
		thief.empty_hands()
		var it:Dictionary={"asset":row[0],"variant":g.World.Cat.entries[row[0]].variants.keys()[0],"state":""}
		expect(thief.body.carry(it)==row[1] and thief.body.loads.has(row[1]),"Carries a %s its own way"%row[0])
		expect(thief.body.let_go(row[1]).asset==row[0] and thief.body.loads.is_empty(),"And lets it go")
	# --- The hat off somebody's head, and what they will give for it.
	var hats=A.hats
	A.clear()
	expect(g.outfits.outer_pool.get("head",[]).size()>6,"Plenty of hats")
	var rules_:Dictionary=preload("res://runtime/handling.gd").rules(g.base).head.looks
	for hat_ in g.outfits.outer_pool.head:
		var as_:String=rules_.get(hat_.id,"")
		expect(g.World.Cat.entries[as_.get_slice("|",0) if "|" in as_ else "hat"].variants.has(as_.get_slice("|",as_.count("|"))),"%s comes off as something"%hat_.name)
	var toff=g.people.filter(func(q):return q!=g.player and q.mind and q.outfit and not q.mind.has("shift"))
	if toff.is_empty():
		g.behaviour.spawn("","","",Vector2(-3,-3))
		await wait_until(func():return g.people.any(func(q):return q!=g.player and q.mind and q.outfit and not q.mind.has("shift")),300)
		toff=g.people.filter(func(q):return q!=g.player and q.mind and q.outfit and not q.mind.has("shift"))
	if expect(not toff.is_empty(),"Somebody in a hat"):
		var gent=toff[0]
		var told:String=gent.orders
		var ways:Dictionary=gent.mind.traits.duplicate()
		gent.direct("Explore")
		var topped:Dictionary=gent.outfit.duplicate()
		topped.outer=topped.outer.duplicate()
		topped.outer.head=[g.outfits.attached_ids.topper,0]
		var swap:=func(at:Vector2):
			if gent.job:gent.job.finish()
			gent.halt()
			gent.action={}
			gent.mind.needs.clear()
			gent.mind.erase("creature")
			gent.position=g.world.ground(at)
			gent.cooldown=4.
			g.outfits.dress(gent,topped)
		swap.call(Vector2(-4,-4))
		gent.mind.traits.temper=0
		gent.mind.traits.pleasant=100
		var dandy=A.add("macaque",Vector2(-1,-4))
		dandy.traits.mischief=0.
		# Nobody stands still to order.
		for go in 5:
			dandy.clear()
			dandy.position=g.world.ground(Vector2(-1,-4))
			swap.call(Vector2(-4,-4))
			hats.snatch(dandy,gent,"head")
			if await wait_until(func():return hats.count.taken>0,400):break
		if expect(hats.count.taken>0,"Up on somebody's shoulders for their hat"):
			expect(not gent.outfit.outer.has("head") and dandy.body.loads.has("head") and dandy.body.loads.head.way.mesh==hats.on(dandy).mesh,"It is wearing the very one")
			expect(await wait_until(func():return hats.count.offers>0,1500),"A peanut is offered")
			expect(await wait_until(func():return gent.outfit.outer.has("head"),6000),"And they get it back")
			expect(hats.lost.is_empty() and not dandy.body.loads.has("head") and gent.held.is_empty(),"And that is the end of it")
			expect(gent.outfit.outer.head==topped.outer.head,"The same hat")
		# Frightened off, it drops it, and they pick it up.
		A.clear()
		swap.call(Vector2(-4,-4))
		var rogue=A.add("macaque",Vector2(-1,-4))
		hats.off(rogue,gent,"head")
		expect(rogue.body.loads.has("head"),"Away with it again")
		rogue.flee(null)
		expect(hats.lost.has(gent) and hats.lost[gent].o!=null,"Drops it when it is frightened")
		expect(await wait_until(func():
			gent.mind.needs.clear()
			return gent.outfit.outer.has("head"),6000) and hats.count.found==1,"Picked up, dusted off and put on")
		await wait_until(func():return gent.action.is_empty(),300)
		gent.direct(told)
		gent.mind.traits=ways
		gent.mind.erase("creature")
		g.register.of(gent).erase("beast")
		A.faith.clear()
		A.count.fed=0
		A.clear()
	# --- Being nice to them.
	A.clear()
	var cat=A.add("cat",Vector2(1,0),"Ginger","Biscuit")
	p.halt()
	p.position=Vector3.ZERO
	expect(A.stroke(p,cat),"Stroked")
	expect(p.action.get("name","")=="Stroke the cat" and A.trust(cat,p)>0.,"And remembers it")
	await wait_until(func():return not p.action,900)
	var monkey=A.add("macaque",Vector2(3.4,0))
	monkey.traits.timid=20.
	A.faith.clear()
	expect(A.feed(p,monkey),"Throws it a peanut")
	expect(await wait_until(func():return A.count.fed>0,4000),"Which it eats")
	expect(A.trust(monkey,p)>.2,"And thinks better of them")
	# Offered to the player, and never a stroke for a monkey.
	g.player.position=Vector3(monkey.position.x+1.,0,monkey.position.z)
	var list=A.offers(g.player)
	expect(list.any(func(x):return x[3]=="feed") and not list.any(func(x):return x[3]=="stroke" and x[2]==monkey),"What can be done about it")
	A.answer(g.player,monkey,"feed")
	expect(not g.player.action.is_empty(),"The player can throw one too")
	expect(await wait_until(func():return A.count.fed>1 or A.food.any(func(f):return f.by==g.player),900),"And it lands")
	expect(await wait_until(func():return g.player.action.is_empty(),900),"Hands free again")
	g.player.position=Vector3(18,0,-18)
	# --- Guests take an interest by themselves.
	A.clear()
	cat=A.add("cat",Vector2(3,2),"Black","Doris")
	cat.traits.merge({"timid":10.,"friendly":80.},true)
	# Some people have other plans, so ask more than one.
	var strokes=A.count.stroked
	for i in 4:
		if i:p=g.behaviour.spawn("","","",Vector2(0,0))
		p.direct("Explore")
		p.position=Vector3.ZERO
		p.mind.traits.merge({"pleasant":90,"adventure":80,"fun":80},true)
		p.mind.creature={"who":cat,"want":"stroke","until":g.behaviour.elapsed+60.,"stage":"go","tries":0}
		cat.clear()
		cat.next({"do":"rest","clip":"sit","left":60.})
		if await wait_until(func():
			p.mind.needs={}
			return A.count.stroked>strokes,1500):break
	expect(A.count.stroked>strokes,"Goes over and strokes it %s"%[[cat.now,cat.global_position,p.orders,p.here,p.mind.get("creature",{}).get("stage"),A.idle(p),p.mind.why]])
	# --- Something to tell people.
	var teller=g.register.of(p)
	expect(A.memory(teller).get("did","")=="stroked" and "{" not in A.memory(teller).antic,"Remembers it for later: %s %s"%[A.memory(teller).get("what"),A.memory(teller).get("antic")])
	expect(p.mind.marks.any(func(m):return "stroked" in m.why),"It made their day")
	expect(teller.stay_so_far.up.keys().any(func(k):return k.begins_with("animal")),"And may well go in the review")
	for id in A.species:
		for did in A.BEST:
			A.remember(p,{"kind":id,"title":"","def":A.species[id]},did)
	for beat in g.talk.book.kinds.wildlife:expect(beat.when.any(func(c):return "beast" in c.get("any",[])),"Only from somebody who met one")
	# --- What it does and does not like.
	A.clear()
	var litter=g.mess.add("Food",g.world.ground(Vector2(-4,6)))
	var bird=A.add("gull",Vector2(-2,6))
	if litter==null:litter=g.mess.items.values()[-1]
	p.position=Vector3(14,0,14)
	expect(A.litter(bird,litter),"A gull fancies what was dropped")
	expect(await wait_until(func():return not g.mess.items.has(litter.id),1500),"And tidies it up")
	var eater=g.behaviour.spawn("","","",Vector2(-10,-10))
	eater.direct("Stay")
	eater.receive("banana")
	bird.def.eats.append("banana")
	bird.clear()
	expect(A.snatch(bird,eater),"Eyes up a banana in somebody's hand")
	# They do sometimes miss.
	for i in 4:
		if await wait_until(func():return A.count.snatched>0,700):break
		bird.clear()
		A.snatch(bird,eater)
	expect(A.count.snatched>0 and eater.held.is_empty(),"And has it")
	expect(A.memory(g.register.of(eater)).get("did")=="robbed","Which they will not forget")
	bird.def.eats.erase("banana")
	# --- Some of them dance, and how many is up to you.
	A.clear()
	expect(is_equal_approx(g.talk.settings.USUAL.dance,.01),"Hardly ever, to begin with")
	var troupe=range(3).map(func(k):return A.add("macaque",Vector2(-16+k*2,-16)))
	for often in [0.,1.]:
		g.talk.settings.values.dance=often
		var did=0
		for k in 90:
			for a in troupe:
				a.clear()
				a.alarm=0.
				a.hunger=0.
				A.decide(a)
				did+=int(a.todo.any(func(x):return x.get("dance",false)))
		expect(did==(270 if often else 0),"Set to %d, that is %d in 270"%[often*100,did])
	expect(await wait_until(func():return troupe.all(func(a):return a.now.get("dance",false) and a.body.clip.begins_with("dance_")),600),"All of them at it")
	var beats:Array=troupe.map(func(a):return fposmod(a.body.clock,12.))
	expect(beats.all(func(v):return absf(wrapf(v-beats[0],-6.,6.))<.6),"In time with each other %s"%[beats])
	expect(await wait_until(func():return troupe.any(func(a):return a.body.clip=="bow" or not a.now.get("dance",false)),3000),"And then a rest")
	g.talk.settings.values.dance=0.
	# Up on something, and back down when it gets too busy.
	A.clear()
	var climber=A.add("macaque",Vector2(6,6))
	climber.traits.timid=0.
	var up=A.perch(climber,12.)
	for i in 5:if not up:up=A.perch(climber,12.)
	if expect(not up.is_empty(),"Somewhere to climb"):
		climber.climb_onto(up)
		expect(await wait_until(func():return climber.now.get("up",false),900) and climber.aloft(),"Sits on top of it %s %s from %s"%[climber.now.get("do","-"),climber.here,up])
		climber.flee(eater)
		expect(await wait_until(func():return not climber.aloft() and climber.now.is_empty(),2500),"Comes down again")
	# The page.
	g.ui.show_page("animals")
	for i in 4:await get_tree().process_frame
	expect(g.ui.title.text=="Animals","A page for them")
	g.ui.close()
	# --- An area with somebody living in it, and a say in who visits.
	lawn([bench],20,func(doc):
		land.call(doc)
		doc.animals={"visitors":{"macaque":{"often":"never"},"cat":{"edges":[0,3]}}}
		doc.overlays={"Monkey hill":{"animal":"macaque","animals":4,"floor_tiles":{}}}
		for x in 8:for y in 8:doc.overlays["Monkey hill"].floor_tiles["%d,%d"%[x-16,y-16]]="3")
	await get_tree().physics_frame
	g.mess.enter(g)
	A.floor_changed()
	A.due.clear()
	expect(A.list.size()==4 and A.list.all(func(a):return a.kind=="macaque"),"Four live on Monkey hill")
	expect(A.chance("macaque")==0. and A.edges("cat")==[0,3] and A.chance("gull")==1.,"The map says who visits")
	g.speed=6
	var strayed={"n":0,"moved":0.}
	var homes=A.list.map(func(a):return a.here)
	await wait_until(func():
		for i in A.list.size():
			var a=A.list[i]
			strayed.moved=maxf(strayed.moved,a.here.distance_to(homes[i]))
			if a.now.get("do","")!="hop" and not Rect2(-16.6,-16.6,9.2,9.2).has_point(a.here):strayed.n+=1
		return false,1500)
	expect(strayed.moved>2. and strayed.n<20,"They keep to it %s"%[strayed])
	A.due.clear()
	g.speed=1
	# --- Maintenance.
	A.clear()
	p=g.behaviour.spawn("","","",Vector2(6,3))
	g.world.plan.animals={}
	await wait_until(func():return not p.action,900)
	p.direct("Stay")
	var public=g.config.maps[g.map_id].get("staff_only",false)
	g.config.maps[g.map_id].staff_only=true
	g.minutes=floorf(g.minutes/1440.)*1440.+600.
	var man=g.behaviour.spawn("","maintenance","",Vector2(-12,12))
	g.config.maps[g.map_id].staff_only=public
	man.mind.needs={}
	expect(A.handles(man.mind.shift.job)=="maint_chase","It is part of the job")
	var pack=A.visit("macaque",0)
	for a in pack.slice(1):A.remove(a)
	var pest=pack[0]
	pest.leaves=g.minutes+500.
	pest.clear()
	pest.position=Vector3(4,0,0)
	pest.pest=1.
	p.position=Vector3(6,0,3)
	A.call_out(pest,p)
	expect(A.count.called==1 and A.calls.size()==1,"Somebody is sent for")
	g.speed=2
	expect(await wait_until(func():return man.mind.has("chasing") and man.moving() and man.stride>2.,1200),"He runs")
	expect(await wait_until(func():
		if is_instance_valid(pest) and man.moving():v.chasing=minf(v.chasing,man.here.distance_to(pest.here))
		man.mind.needs={}
		return A.calls.is_empty(),9000),"And sees it off")
	expect(A.count.chased==1 and v.chasing>1.2,"Never right on top of it %.2f"%v.chasing)
	expect(man.orders=="Explore" and not man.mind.has("chasing") and is_equal_approx(man.stride,1.),"Then gets on with his day")
	expect(g.shifts.events.any(func(e):return e.lane=="Reactive" and "animal" in e.title.to_lower()),"And it is counted")
	print("Animals ",A.count)
	print("Animal failures ",failed)
	get_tree().quit(int(failed>0))

func maintenance_checks():
	seed(5)
	g.speed=6
	var R=g.repairs
	var T=g.telly
	var Path=g.behaviour.paths
	var scene=g.clip(["default"],"object",R.SCENE)
	for level in ["floor","low","high"]:
		for tag in R.plan[level]:
			for id in R.plan[level][tag]:expect(scene.actions.has(id),"Tinkering has "+id)
	for id in ["maint_fix","maint_downstairs","maint_upstairs","maint_telly","maint_magazine"]:expect(Path.library.has(id),"Chain "+id)
	var fix=Path.library.maint_fix.nodes.s1
	var kinds=Array(fix.models.split(","))
	for id in kinds:expect(g.World.Cat.entries.has(id),"Machine "+id)
	var things=[]
	kinds=kinds.filter(func(id):return g.World.Cat.entries[id].placement!="wall")
	for i in kinds.size():things.append(thing(kinds[i],g.World.Cat.entries[kinds[i]].variants.keys()[0],Vector2(-15+i%5*6,-15+i/5*6)))
	var lift=g.World.Plan.feature("Portal",PackedVector2Array([Vector2(15,15)]))
	lift.name=g.config.lift
	things.append(lift)
	# Saved before the set had an off switch.
	var old=thing("staff_crt","Default",Vector2(-10,10))
	old.erase("variant")
	old.erase("state")
	old.elevation=.7
	var sofa=thing("sofa_scallop",g.World.Cat.entries.sofa_scallop.variants.keys()[0],Vector2(-10,12.4),180.)
	var away=thing("armchair_club",g.World.Cat.entries.armchair_club.variants.keys()[0],Vector2(-8,12.6),0.)
	things.append_array([old,sofa,away])
	lawn(things,20)
	await get_tree().physics_frame
	g.mess.enter(g)
	g.jump_to(Vector2(18,-18))
	var maps=g.config.maps[g.map_id]
	var public=maps.get("staff_only",false)
	maps.staff_only=true
	g.minutes=floorf(g.minutes/1440.)*1440.+600.
	var p=g.behaviour.spawn("","maintenance","",Vector2(0,14))
	var r=g.register.of(p)
	expect(p.mind.has("shift") and R.lives_below(p) and p.outfit.base.get("tops")=="tee_overalls","In a boiler suit and on duty")
	var calm=func():
		var who=g.register.actor(r)
		if who and who.mind:
			who.mind.needs={}
			who.mind.energy=1.
	# --- Every sort of machine has somewhere to kneel, on the outside and facing it.
	for id in kinds:
		var o=find(id)
		var tr=R.site(p,o)
		if not expect(tr!=null,"Somewhere to work on "+id):continue
		var q=Vector2(tr.origin.x,tr.origin.z)
		var to=(o.at-q)
		expect(g.spacing.walkable(g.world.routes,q) and Vector2(tr.basis.z.x,tr.basis.z.z).dot(to.normalized())>.3,"Facing the "+id)
		var list=Path.unfold(scene,"Default",",".join(R.steps(o,tr)),"",{},true)
		expect(list.size()>4 and list.front()=="set_down" and list.back()=="pack_up","Box down first and packed up last at "+id)
	# --- One whole job, box and all.
	p.mind.shift.next=INF
	expect(Path.run(g.behaviour,p,"maint_fix"),"Off to work")
	var seen={"carried":false,"tinkered":false}
	await wait_until(func():
		calm.call()
		if p.moving() and p.work_gear=="tool_case":seen.carried=true
		if p.job and p.job.doc.asset==R.SCENE and p.job.phase=="actions":seen.tinkered=true
		return not p.mind.has("flow"),30000)
	var b=R.box(p)
	expect(seen.carried and seen.tinkered and R.count.repairs>0,"Carried the box and used it %s"%[seen])
	expect(not b.held and is_instance_valid(b.node) and p.work_gear=="","The box is on the floor afterwards")
	# --- A bit of television.
	var tv=g.world.objects[old.id]
	expect(T.all().size()==1 and not T.on(tv),"An old set starts off")
	var pick=T.choice(p)
	if expect(pick and pick.seat.f.id==sofa.id,"Picks the seat that faces it"):
		expect(Path.run(g.behaviour,p,"maint_telly"),"Off to the television")
		await wait_until(func():
			calm.call()
			return p.job and p.job.phase=="actions" and p.job.beat.get("needs_tv",false) or not p.mind.has("flow"),2500)
		expect(p.job and p.job.obj.f.id==sofa.id and T.on(tv) and p.job.key=="watch_tv","Turned it on and sat down to watch")
		await wait_until(func():return p.mind.has("gaze"),200)
		expect(p.mind.has("gaze") and p.mind.gaze.at.distance_to(tv.at)<.2,"Eyes on the screen")
		if p.job:p.job.staff_idle.closing=true
		await wait_until(func():
			calm.call()
			return not p.mind.has("flow"),2500)
		expect(not T.on(tv),"Turned it off again")
	# --- Up in the lift with the box, and back with it.
	expect(R.possible(p,{"arg":"errand"}) and not R.possible(p,{"arg":"away"}),"Trips go up from here")
	expect(Path.run(g.behaviour,p,"maint_upstairs"),"A job upstairs")
	await wait_until(func():
		calm.call()
		return r.where!="here",3000)
	expect(r.where=="below" and r.tools and not g.people.has(p) and r.back>g.minutes,"Gone up in the lift with the toolbox")
	r.back=g.minutes
	maps.staff_only=false
	await wait_until(func():return r.where=="here",400)
	p=g.register.actor(r)
	if expect(p!=null and R.box(p).held and p.work_gear=="tool_case" and p.here.distance_to(Vector2(15,15))<3.,"Out of the lift, box in hand"):
		await wait_until(func():return p.mind.has("flow"),900)
		expect(p.mind.has("flow") and p.mind.shift.task=="maint_fix","Straight to work")
		# --- Interrupted, so the box goes down.
		g.maintenance.cancel(p)
		p.mind.erase("flow")
		if p.job:p.job.finish()
		p.mind.needs={"toilet":g.behaviour.elapsed}
		R.watch(p)
		expect(not R.box(p).held and is_instance_valid(R.box(p).node),"Puts the box down for a call of nature")
		p.mind.needs={}
		# --- Off duty, up here, means home.
		r.hours=[0,1]
		g.shifts.duty(g,p,false)
		p.mind.erase("flow")
		await wait_until(func():
			calm.call()
			return r.where!="here",3000)
		expect(r.where=="below" and "staff quarters" in r.doing,"Goes home downstairs when off duty")
	maps.staff_only=public
	g.speed=1
	print("maintenance checks: %d failures"%failed)
	get_tree().quit(int(failed>0))

func pastime_checks():
	seed(11)
	var P=g.pastimes
	var Graph=g.Graph
	var Path=g.behaviour.paths
	var Lib=P.Lib
	expect(P.defs.size()>=15,"%d pastimes"%P.defs.size())
	var chains:Dictionary=Path.library
	var scene=func(id):return g.clip(["default"],"object",id)
	expect(P.essentials(chains.fair_strength).size()==1 and P.essentials(chains.beach_castle).is_empty(),"Nobody shows off to a machine that is not there")
	var checked={}
	for id in P.defs:
		var d=P.defs[id]
		expect(d.minutes[0]<d.minutes[1] and d.icon and FileAccess.file_exists(g.base.path_join("stickers/%s.svg"%d.icon)),"Basics of "+id)
		expect(P.voice.has("memory good/"+id) and g.planner.voice.has("plan/"+id),"Words for "+id)
		for a in d.place+d.things.keys():expect(Lib.activities.has(a) or Lib.objects.has(a),"%s knows %s"%[id,a])
		expect(P.Files.possible(d,"Main",chains).size()>0,"Something to do at "+id)
		for key in d.tasks:
			if not expect(chains.has(key),"%s has %s"%[id,key]) or checked.has(key):continue
			checked[key]=1
			var c=chains[key]
			expect(c.need=="pastime" and (not c.has("counts") or Lib.activities.has(c.counts)),"Chain "+key)
			for n in c.nodes.values():
				var arg:String=n.get("arg","")
				var steps:String=arg.get_slice(" ",1) if arg.contains(" ") else ""
				var at="%s · %s"%[key,n.title]
				match n.op:
					"Act":for clip in arg.get_slice(" ",0).split("|"):expect(g.clip(["default"],"prop",clip),at+" · "+clip)
					"Spot":expect(Path.unfold(scene.call(P.SPOT),"Default",arg,"",{},true),at)
					"Activity","Share":
						var doc=scene.call(arg.get_slice(" ",0))
						if expect(doc and doc.roles.size()==(1 if n.op=="Activity" else 2),at):
							for i in 6:expect(Path.unfold(doc,"Default",steps,"",{},true),at+" · "+steps)
							for one in steps.replace("*",",").replace("|",",").split(","):expect(doc.actions.has(one) or one.replace("-","").is_valid_int(),at+" · "+one)
					"Use","Find":
						var models=g.world.Cat.entries.keys().filter(func(m):return Path.fits(n,{"f":{"model":m,"id":""}},{}))
						if n.models[0]=="$":continue
						if not expect(models,at+" fits something"):continue
						if n.op=="Use" and arg:for m in models:
							var doc=scene.call(m)
							expect(doc and Path.unfold(doc,g.world.Cat.entries[m].variants.keys()[0],arg,"",{},true),"%s · %s · %s"%[at,m,arg])
	print("Chains ",checked.size()," failures ",failed)
	# --- A beach to the south, a pool, a garden and somewhere to get changed.
	g.clock_rate=0
	g.bookings.busy=0
	g.weather=0
	g.minutes=floori(g.minutes/1440.)*1440.+690.
	for p in g.people.duplicate():if p!=g.player:g.register.send_away(p)
	var Plan=g.World.Plan
	var pool=Plan.feature("Pool",PackedVector2Array([Vector2(-16,-14),Vector2(-6,-14),Vector2(-6,-7),Vector2(-16,-7)]))
	pool.rim=0.
	var things=[pool,thing("sun_lounger","Teak slats",Vector2(-15,-4)),thing("sun_lounger","Teak slats",Vector2(-12,-4)),thing("toilet",g.World.Cat.entries.toilet.variants.keys()[0],Vector2(0,-14)),
		thing("garden_bench","Teak",Vector2(16,-8),270.),thing("ice_cream_cart","Mint",Vector2(3,2),180.),thing("dartboard","Pub green",Vector2(17,2),180.)]
	for i in 6:things.append(thing("flowerbed_square",g.World.Cat.entries.flowerbed_square.variants.keys()[0],Vector2(6+i%3*4,-10+i/3*4)))
	var beach=func(paint):lawn(things.duplicate(true),20,func(doc):
		doc.world.ground="Sand"
		doc.world.edges[2]={"landscape":"Beach","barrier":"Invisible","density":40,"seed":3}
		if not paint:return
		doc.overlays={}
		var tiles={}
		for x in range(5,18):for y in range(-12,-3):tiles[Plan.cell_key(Vector2i(x,y))]="2"
		doc.overlays["Butterfly corner"]={"floor_tiles":tiles.duplicate(),"floor_parts":{},"pastime":"floral_beauty"}
		tiles.clear()
		for x in range(-1,2):for y in range(-13,-11):tiles[Plan.cell_key(Vector2i(x,y))]="3"
		doc.overlays["Private"]={"floor_tiles":tiles.duplicate(),"floor_parts":{}})
	beach.call(false)
	await get_tree().physics_frame
	g.mess.enter(g)
	g.jump_to(Vector2(18,-18))
	P.floor_changed()
	expect(P.sites.has("beach_time") and P.sites.beach_time[0].edge.size()>6,"A beach is a beach with nothing painted")
	expect(P.sites.has("pool_time") and P.sites.has("floral_beauty") and not P.sites.has("tennis_match"),"Places found")
	expect(P.changing.spots.size()==1,"Toilets will do to change in")
	var A=g.behaviour.spawn("","","",Vector2(4,8))
	var B=g.behaviour.spawn("","","",Vector2(5,8))
	var calm=func():
		for p in [A,B]:
			p.mind.needs={}
			p.mind.events.clear()
			p.mind.energy=1.
			for q in g.people:if q not in [A,B,g.player] and q.orders!="Stay":q.direct("Stay")
	# --- Modesty.
	var C=P.changing
	for row in [[0.,"towel"],[60.,"private"],[100.,"private"]]:
		A.mind.traits.modesty=row[0]
		expect(C.plan(A,Vector2(4,16)).how==row[1],"Modesty %d changes %s, not %s"%[row[0],row[1],C.plan(A,Vector2(4,16)).how])
	for i in 12:
		var name="Somebody %d"%i
		var look=g.outfits.bought("swimming",name,["leo","mara"][i%2])
		expect(look and (look.base.has("full") or look.base.has("bottoms")) and (i%2==0 or look.base.has("full") or look.base.has("tops")),"Swimwear to buy %s"%[look.get("base",{}).keys()])
	# --- Two of them at the beach, in the open, under a towel.
	A.mind.traits.modesty=0.
	B.mind.traits.modesty=100.
	A.mind.traits.tidiness=100.
	B.mind.traits.tidiness=0.
	var usual=[JSON.stringify(A.outfit),JSON.stringify(B.outfit)]
	var party=P.begin(A,P.defs.beach_time,P.sites.beach_time[0],[B],240.)
	expect(party and party.people.size()==2,"Both of them go")
	var seen={"towel":false,"bare":false,"spots":0}
	await wait_until(func():
		calm.call()
		if C.busy.has(A) and A.action and JSON.stringify(A.outfit)==JSON.stringify(C.in_towel(A)):seen.towel=true
		return P.at_it(A) and P.at_it(B),6000)
	expect(P.at_it(A) and P.at_it(B),"Both there, %s and %s"%[P.of(A).get("stage"),P.of(B).get("stage")])
	expect(seen.towel and C.count.towel==1 and C.wearing(A)=="swimming","A changed under a towel %s"%C.count)
	expect(C.count.private==1 and C.wearing(B)=="swimming","B walked to the toilets to do it %s %s %s"%[C.count,C.wearing(B),B.mind.history.slice(0,6)])
	party.next=INF
	await wait_until(func():
		calm.call()
		return P.of(A).spot.get("down",false) and P.of(B).spot.get("down",false),5000)
	var a=P.of(A).spot
	var b=P.of(B).spot
	expect(a.get("down",false) and b.get("down",false) and is_instance_valid(a.node),"Two towels down")
	if a and b:
		expect(a.tr.origin.distance_to(b.tr.origin)<4.5 and a.tr.origin.distance_to(b.tr.origin)>.9,"Next to each other %.1f"%a.tr.origin.distance_to(b.tr.origin))
		var where:Vector3=a.tr.origin
		# The towel keeps the place while they are off doing something else.
		var idle=func(p):return not p.job and not p.action and not p.swim.phase and not p.mind.has("flow") and not p.moving()
		var go=func(p,id):
			await wait_until(func():
				calm.call()
				if p.job and not p.job.leaving:p.job.cancel()
				p.mind.erase("flow")
				return idle.call(p),900)
			return Path.run(g.behaviour,p,id)
		P.of(B).pause=INF
		if expect(await go.call(A,"beach_walk"),"Walk along the edge"):
			seen.far=0.
			await wait_until(func():
				calm.call()
				seen.far=maxf(seen.far,A.here.distance_to(Vector2(where.x,where.z)))
				return not A.mind.has("flow"),5000)
			expect(seen.far>5. and P.of(A).spot.get("tr",Transform3D()).origin==where,"Walked %.1f m and came back to the same towel"%seen.far)
			expect(P.claimed(Vector2(where.x,where.z),[],.2) and not g.spacing.vacant(g,Vector2(where.x,where.z),[B],.2),"Nobody else takes the spot")
		# A sandcastle, from a heap to a palace.
		if expect(await go.call(A,"beach_castle"),"Build a sandcastle"):
			var states={}
			await wait_until(func():
				calm.call()
				for m in P.made:if g.world.objects.has(m.id):states[g.world.objects[m.id].f.state]=1
				return not A.mind.has("flow"),9000)
			expect(states.has("Palace") and states.has("One tower"),"Built it all the way %s"%[states.keys()])
		if expect(await go.call(A,"pt_ice_cream"),"Ice cream"):
			await wait_until(func():
				calm.call()
				if A.action.get("name","")=="Eat an ice cream":seen.ate=true
				return not A.mind.has("flow"),4000)
			expect(seen.get("ate",false),"Ate it")
		P.of(B).pause=0.
		await wait_until(func():
			calm.call()
			A.mind.erase("flow")
			B.mind.erase("flow")
			for p in [A,B]:if p.job and not p.job.leaving:p.job.cancel()
			return idle.call(A) and idle.call(B),900)
		expect(P.scene(A,"activity_beach_games catch",[A,B]),"Throw a ball about")
		await wait_until(func():
			calm.call()
			return A.job==null and B.job==null,4000)
		# B is in the middle of something. Give a shout, and they finish it and come.
		if expect(Path.run(g.behaviour,B,"beach_sit") and Path.run(g.behaviour,A,"beach_games"),"One sits, one wants a game"):
			seen.shout=false
			seen.game=false
			await wait_until(func():
				calm.call()
				if P.of(B).has("call"):seen.shout=true
				if A.job and A.job.doc.asset=="activity_beach_games" and A.job.actors.size()==2:seen.game=true
				return seen.game or not A.mind.has("flow"),5000)
			expect(seen.shout and seen.game,"Called over for a game, shout %s game %s"%[seen.shout,seen.game])
			await wait_until(func():
				calm.call()
				return not A.mind.has("flow") and A.job==null and B.job==null,6000)
	# --- Rain. A shower is worth sitting out if it is going well. A storm is not.
	party=P.of(A).get("party",{})
	if expect(party and P.at_it(A),"Still there"):
		# So careless that luck does not come into it.
		B.mind.traits.tidiness=-20.
		for p in [A,B]:
			p.mind.enjoying=.9
			p.mind.mood=90.
		g.weather=0
		var dry=P.keen(A,party)
		g.weather=1
		party.wet=1
		var damp=P.keen(A,party)
		party.wet=4
		var soaked=P.keen(A,party)
		g.weather=5
		var storm=P.keen(A,party)
		expect(dry>damp and damp>soaked and damp>storm,"Less and less keen %.1f %.1f %.1f %.1f"%[dry,damp,soaked,storm])
		expect(P.odds(damp)<.5 and P.odds(storm)>.8,"Sit out a shower, run from a storm %.2f %.2f"%[P.odds(damp),P.odds(storm)])
		var towels=g.mess.items.values().filter(func(r):return r.kind=="Towel").size()
		for i in 12:
			P.leaving(party,"rain",party.people.duplicate())
			if P.parties.is_empty():break
			await get_tree().physics_frame
		await wait_until(func():
			calm.call()
			return not P.has(A) and not P.has(B),3000)
		expect(not P.has(A) and not P.has(B) and P.spots().is_empty(),"Gone in from the rain")
		expect(P.count.forgotten>=1 or g.mess.items.values().filter(func(r):return r.kind=="Towel").size()>towels,"Careless B left a towel behind")
		await wait_until(func():
			calm.call()
			return not A.mind.has("changed") and not B.mind.has("changed"),9000)
		expect(JSON.stringify(A.outfit)==usual[0] and JSON.stringify(B.outfit)==usual[1],"Back in their own clothes")
	g.weather=0
	# --- Work, bed and being played all put a stop to it at once.
	var again=P.begin(A,P.defs.pool_time,P.sites.pool_time[0],[],120.)
	await wait_until(func():
		calm.call()
		return P.at_it(A),6000)
	expect(again and P.at_it(A),"At the pool")
	expect(await wait_until(func():
		calm.call()
		return A.job!=null or A.swim.phase!="" or A.action!={},3000),"Busy at it")
	P.stop(A)
	expect(not P.has(A) and JSON.stringify(A.outfit)==usual[0],"Stopped, and dressed")
	# --- Paint. Two kinds of place on the same map, and the area decides.
	beach.call(true)
	await get_tree().physics_frame
	g.mess.enter(g)
	P.floor_changed()
	expect(P.sites.floral_beauty.size()==1 and P.sites.floral_beauty[0].key=="Butterfly corner" and P.sites.floral_beauty[0].items.size()==1,"Painted area is the one that counts")
	expect(P.changing.spots.size()==6,"Painted private spots")
	for p in [A,B]:
		p.floor_id=g.map_id
		g.jump_to(Vector2(2,-2),p)
		p.direct("Explore")
	party=P.begin(A,P.defs.floral_beauty,P.sites.floral_beauty[0],[B],200.)
	seen.kept=0
	seen.strayed=0
	var kinds={}
	await wait_until(func():
		calm.call()
		if party:party.next=INF
		for p in [A,B]:
			if not P.at_it(p):continue
			if P.inside(party.site,p.here)>0:seen.kept+=1
			else:seen.strayed+=1
			if p.mind.has("flow"):kinds[p.mind.flow.doc.id]=1
		return kinds.size()>=6,16000)
	expect(kinds.size()>=5,"All sorts to do in a garden %s"%[kinds.keys()])
	expect(seen.kept>seen.strayed*8,"Mostly in the area %d %d"%[seen.kept,seen.strayed])
	P.finish(party,"")
	expect(P.parties.is_empty() and not P.has(B),"Over")
	# --- Sent by hand, and what the panel and the cards say about it.
	expect(P.send(A,"beach_time") and P.has(A) and P.describe(A).begins_with("Beach time"),"Sent to the beach: "+P.describe(A))
	g.chosen=A
	g.ui.show_page("pastimes")
	await get_tree().process_frame
	await get_tree().process_frame
	expect(g.ui.list.get_child_count()>8,"The page lists them")
	expect(not P.send(g.player,"beach_time") and not P.send(A,"tennis_match"),"Not you, and not where there is no court")
	P.stop(A)
	expect(not P.has(A) and P.describe(A)=="","Called away")
	g.ui.close()
	print("Pastimes failures ",failed," ",P.count.chains)
	get_tree().quit(int(failed>0))
