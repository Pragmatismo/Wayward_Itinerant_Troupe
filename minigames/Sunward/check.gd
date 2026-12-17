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

func perform(id,steps,teleport=true):
	var o=find(id)
	var p=g.player
	if not expect(not o.is_empty(),id+" present"):return
	var data=g.graph_for(p,o)
	if not expect(not data.is_empty(),id+" animation"):return
	var slot=data.slots.keys()[0]
	for role in data.roles:
		var a=g.Session.anchor(o,data,slot,role).origin
		if teleport:g.jump_to(Vector2(a.x,a.z)+Vector2(.3,0),g.local_cast()[data.roles.find(role)] if data.roles.size()>1 else p)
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
	s.cancel()
	expect(await wait_until(func():return not p.job),id+" release")
	print(id,"  ",steps,"  ",o.f.state)

func run(game):
	g=game
	await get_tree().physics_frame
	g.speed=4
	var first=g.player
	var second=g.people[1]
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
	for o in g.active_objects:
		var d=g.graph_for(first,o)
		if not d:continue
		for slot in d.slots:
			for role in d.roles:
				var anchor=g.Session.anchor(o,d,slot,role).origin
				var q=Vector2(anchor.x,anchor.z)
				expect(not g.world.routes.route(first.here,q,.85).is_empty(),"approach route "+o.f.model+" "+str(q))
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
	g.arrange(g.config.setups[0])
	expect(first.role=="Bartender" and second.role=="Guest","bar role assignment")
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
		var partner=g.people[2]
		g.jump_to(couch.at+Vector2(0,-.8),second)
		g.jump_to(couch.at+Vector2(0,.8),partner)
		g.chosen=null
		g.massage_duration=1800.
		expect(g.interact(second,couch,"",true),"autonomous pair")
		expect(await wait_until(func():return second.job and second.job.key=="massage",360),"massage starts")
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
	for o in g.active_objects:
		var d=g.graph_for(first,o)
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
	g.ui.spawn(g.config.cast[1])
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
