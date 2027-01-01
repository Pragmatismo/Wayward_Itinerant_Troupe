extends RefCounted
## What a stage at the hall does that the others do not: who has come and what in, the weather, and
## then the things a monkey can do here. Passing for a statue, a cake, a bell, and somebody's hose.
var c
var g
var m

func frames(n:int):for i in n:await c.get_tree().physics_frame

func test(check):
	c=check
	g=c.g
	m=g.monkey
	var expect:Callable=c.expect
	var l:Dictionary=g.level
	var missing:=0
	for p in g.people:
		var id:String=g.known(p)
		if not id:continue
		expect.call(p.visible==(id not in l.get("not_yet",[])),"%s has %scome"%[id,"" if p.visible else "not "])
		missing+=int(not p.visible)
		if id=="lady_crumpington":
			var on:String=p.outfit.outer.head[0].id
			expect.call((on=="worn_tiara")==l.get("wears",{}).is_empty(),"Her ladyship in a %s"%on)
	expect.call(missing==l.get("not_yet",[]).size(),"%d have not come yet"%missing)
	for k in g.posse.keepers.values():k.bored=INF
	g.posse.muster()
	for k in g.posse.keepers.values():k.bored=INF
	await weather(l,expect)
	if l.stage==0:await statue(expect)
	if l.stage==2:await hose(expect)
	if l.stage==3:await cake(expect)
	for k in g.posse.keepers.values():k.bored=-INF
	g.stage.seconds=0.
	g.stage.running=false
	g.stage.clock.text="0:00.0"
	await c.put(g.posse.home.x,g.posse.home.y+.2,180)

func weather(l:Dictionary,expect:Callable):
	var last:Array=l.weather[-1]
	if l.weather.size()<2:
		expect.call(g.weather==0 and not g.schedule.forecast_on,"A fine day for it")
		return
	expect.call(g.weather==0,"Fine to begin with")
	await frames(int((float(last[0])+22.)*60.))
	expect.call(g.schedule.SKIES[g.weather]==last[1] and g.downpour.raining,"And then it is not")
	var guests:Array=g.people.filter(func(p):return p.visible and p.mind and not p.mind.has("shift") and p!=g.player)
	var wet:Array=guests.filter(func(p):return g.downpour.open(p.here) and not p.mind.get("rain",{}).has("umbrella"))
	expect.call(g.downpour.count.ran>=10 and wet.size()<guests.size()*.34,"%d ran for it, %d umbrellas, and %d of %d are still out in it"%[g.downpour.count.ran,g.downpour.count.umbrellas,wet.size(),guests.size()])
	expect.call(g.puddles and g.puddles.wet>.15,"Puddles")
	print("INFO rain ",g.downpour.count," still out ",wet.map(func(p):return [p.mind.why,"" if not p.mind.has("rain") else "going" if p.mind.rain.is_empty() else "about to","job" if p.job else "","%d m"%p.here.distance_to(g.downpour.spots.get(p,p.here)),"may" if g.downpour.may(p) else "may not",p.moving()]))

func statue(expect:Callable):
	var plinth=g.world.objects.values().filter(func(o):return o.f.model=="garden_statue" and o.f.variant=="Nobody")[0]
	m.position=plinth.node.global_position+Vector3.UP*1.2
	m.velocity=Vector3.ZERO
	await c.until(func():return m.posing>.2,240)
	expect.call(m.posing>.2 and g.folk.statue() and m.body.clip=="ta_da","On the empty plinth, one arm out")
	var p=g.people.filter(func(q):return q.visible and q.mind and not q.asleep)[0]
	p.position=g.world.ground(g.world.routes.safe(m.here+Vector2(0,5)))
	var way:Vector2=m.here-p.here
	p.rotation.y=atan2(way.x,way.y)
	var still:float=g.folk.sight(p)
	m.posing=0.
	g.folk.spot_={"at":m.here,"ok":false}
	var plain:float=g.folk.sight(p)
	expect.call(plain>0. and still<plain*.2,"Nobody gives it a second look, %.3f instead of %.3f"%[still,plain])
	m.position=g.world.ground(Vector2(0,10))+Vector3.UP*.05
	await frames(70)
	expect.call(m.posing==0. and not g.folk.statue(),"Out on the gravel it is only a monkey")

func cake(expect:Callable):
	var give:=func():
		var what:Dictionary=c.main.saga.named("party_cake|Victoria sponge")
		what.state=g.World.Cat.entries.party_cake.variants["Victoria sponge"].keys()[0]
		m.loot.order.append(m.body.carry(what))
	await c.put(0.,20.4,180)
	g.animals.quarry=[]
	give.call()
	expect.call(m.loot.order==["head"],"A cake, on its head")
	c.press("forward")
	await frames(150)
	expect.call(m.loot.has() and m.loot.wobble<.1 and m.loot.count.topples==0,"Some way at a walk and it has not noticed")
	c.press("run")
	expect.call(await c.until(func():return m.loot.count.topples==1,420),"Running is what drops it")
	c.press("run",false)
	c.press("forward",false)
	await frames(60)
	var down:Array=g.world.objects.values().filter(func(o):return o.f.get("model","")=="party_cake" and o.at.distance_to(m.here)<5.)
	expect.call(not m.loot.has() and down.size()==1,"The right way up, by some miracle")
	for o in down:g.world.remove_prop(o)
	# --- And what time is it?
	g.folk.tolled=-INF
	g.folk.bell(m.position)
	var ran:int=g.folk.hurried.size()
	for i in 2:
		g.folk.hurried.clear()
		g.folk.tolled=-INF
		g.folk.bell(m.position)
		if i==0:expect.call(g.folk.hurried.size()>=ran and ran>0,"Twice they come running, %d of them"%ran)
	expect.call(g.folk.hurried.is_empty(),"And not a third time")

func hose(expect:Callable):
	var who=g.posse.keepers.keys().filter(func(p):return g.posse.keepers[p].rule=="gardener")
	if not expect.call(who.size()==1,"There is a gardener"):return
	var h=g.posse.keepers[who[0]]
	var tap=g.world.objects.values().filter(func(o):return o.f.model=="hose_reel")[0]
	var spot:Vector2=g.world.routes.safe(tap.at+Vector2(7.5,1.5))
	who[0].position=g.world.ground(spot)
	m.position=g.world.ground(g.world.routes.safe(spot+Vector2(3.8,1.6)))+Vector3.UP*.05
	await frames(6)
	h.bored=-INF
	h.dry=0.
	m.scare.lucky=0.
	if not h.busy():h.alert()
	h.tap=h.plug(who[0].here)
	h.hose_line()
	expect.call(h.tap.is_finite() and h.laid.size()>6,"The hose reaches, %d bits of it"%h.laid.size())
	# Round behind him, and on to it.
	h.start("chase")
	h.dry=0.
	var ok:=false
	for i in 400:
		if h.doing=="peering":
			ok=true
			break
		if h.laid.size()>6:m.position=h.laid[int(h.laid.size()/2.)]
		m.velocity=Vector3.ZERO
		if h.doing=="chase" and i%30==29:h.peer()
		await c.get_tree().physics_frame
	expect.call(ok,"Standing on it, and nothing comes out")
	for i in 50:
		m.position=h.laid[int(h.laid.size()/2.)]
		m.velocity=Vector3.ZERO
		await c.get_tree().physics_frame
	expect.call(h.doing=="peering" and h.kinked() and h.key=="hose_peer","He has a look down the end of it")
	m.position=g.world.ground(g.world.routes.safe(m.here+Vector2(0,5.)))+Vector3.UP*.05
	expect.call(await c.until(func():return h.doing=="served" and is_instance_valid(h.water) and h.water.visible,90),"And then something does")
	expect.call(await c.until(func():return not h.busy(),400),"He has had enough for now")
	h.bored=INF
