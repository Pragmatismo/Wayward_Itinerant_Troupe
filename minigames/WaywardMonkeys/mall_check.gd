extends "res://port_check.gd"
## What the mall is for: in at the front, up to a floor that nobody has been to, and out through the
## roof. Everything is found on the map by what it is, so things can be moved about.

func test(check):
	c=check
	g=c.g
	m=g.monkey
	highs=["mall_bridge","mall_roof","mall_escalators","mall_planter","mall_gallery","cinema_screen"]
	var expect:Callable=c.expect
	g.animals.quarry=[]
	# --- Who works here.
	for q in g.level.hire:
		var who:Array=g.people.filter(func(p):return p.mind and p.mind.has("shift") and p.mind.shift.job.id==q.job)
		expect.call(who.size()>=int(q.count),"%d of the %ss"%[who.size(),q.job])
	var guards:Array=g.people.filter(func(p):return p.mind and p.mind.has("shift") and p.mind.shift.job.id=="security_guard")
	expect.call(guards.size()>0 and guards.all(func(p):return g.posse.rules.people.has(p.identity.name) or g.posse.rules.people.has("security_guard")),"%d in security, who mind about monkeys"%guards.size())
	expect.call(g.shop.shops.filter(func(q):return q.stall==null and q.tills).size()>=3 if g.get("shop") else true,"Somebody behind the tills")
	var crowd:Dictionary=g.schedule.data.get("guests",{}).get("crowd",{}) if g.schedule.get("data") is Dictionary else {}
	expect.call(crowd.keys().all(func(q):return g.behaviour.sources.has("Group · "+q)),"Everybody it is meant to draw there exists: %s"%[crowd.keys()])
	# Out of the way of the rest of this.
	m.scare.lucky=INF
	# --- On foot.
	var door:Dictionary=all("mall_entrance")[0]
	var front:Vector3=on(door,Vector3(0,0,3))
	var shut:Array=all("mall_front","Shutter down")+all("mall_front","To let")
	for f in g.world.plan.features:
		if f.kind!="Region":continue
		var at:Vector2=g.world.Plan.footprint(f).get_center()
		var box:Rect2=g.world.Plan.footprint(f)
		var closed:bool=shut.any(func(o):return box.grow(.3).has_point(o.at))
		var way:PackedVector2Array=g.world.routes.route(Vector2(front.x,front.z),g.world.routes.safe(at),.8,0.)
		if not closed:expect.call(way.size()>1 and way[-1].distance_to(at)<3.5,"On foot from the door to %s, %d corners"%[f.name,way.size()])
	# --- Overhead, and out of the way from above.
	var over:Array=all("mall_roof")+all("mall_bridge")+all("mall_gallery")
	expect.call(over.all(func(o):return o.node.visible),"There is a roof, from in here")
	g.world.daylight.set_first_person(false)
	expect.call(over.all(func(o):return not o.node.visible),"And none from up there")
	g.world.daylight.set_first_person(true)
	expect.call(g.world.daylight.sheltered(on(all("mall_roof")[0],Vector3(0,.2,0))) and not g.world.daylight.sheltered(front+Vector3(-4,.2,0)),"Dry inside and not out")
	# --- The pictures.
	expect.call(g.cinema.screens.size()==all("cinema_screen").size() and g.cinema.films().size()>0,"%d films for %d screen"%[g.cinema.films().size(),g.cinema.screens.size()])
	expect.call(g.cinema.films().all(func(f):return g.cinema.plays(f)),"And the projector will take all of them")
	# --- Up the escalators, as nobody else has since 1985.
	for o in all("mall_escalators"):
		for z in [-.78,.78]:
			await put(on(o,Vector3(-3.9,.15,z)),on(o,Vector3(5,0,z)))
			expect.call(await go(on(o,Vector3(6.,4,z)),[],func():return m.standing and m.position.y>on(o,Vector3(0,4.1,0)).y,700),"Walks up the escalator to %s"%m.position)
	for b in all("mall_bridge"):
		await put(on(b,Vector3(0,4.4,5.)),on(b,Vector3(0,4.3,-5)))
		expect.call(await go(on(b,Vector3(0,4.3,-6.6)),[],func():return (b.node.global_transform.affine_inverse()*m.position).z<-6. and m.position.y>4.1,500),"Across a bridge and on to the other side %s"%m.position)
	# --- Up a tree, and up the outside.
	for t in all("mall_planter","The old fig"):
		var best:=[0.]
		for a in 6:
			var side:=Vector3(0,.7,1.6).rotated(Vector3.UP,a*TAU/6.)
			await put(on(t,side),on(t,Vector3.ZERO))
			if await go(on(t,Vector3.ZERO),["scramble"],func():
				best[0]=maxf(best[0],m.position.y)
				return best[0]>3.9,400):break
		expect.call(best[0]>3.9,"Up the fig, %.1f m"%best[0])
	var up:=0
	for d in all("drainpipe"):
		var high:float=d.node.mesh.get_aabb().end.y+d.node.position.y
		var best:=[0.]
		await put(on(d,Vector3(0,.05,.75)),on(d,Vector3.ZERO))
		if await go(on(d,Vector3.ZERO),["scramble"],func():
			best[0]=maxf(best[0],m.position.y)
			return best[0]>high-2.,500):up+=1
		else:print("INFO only ",snappedf(best[0],.1)," of ",high," at ",d.at)
	expect.call(up==all("drainpipe").size(),"%d of %d drainpipes"%[up,all("drainpipe").size()])
	# --- In through the roof.
	for r in all("mall_roof","One pane out"):
		await put(on(r,Vector3(-.75,10.4,-2.6)),on(r,Vector3(0,9,0)),90)
		expect.call(m.position.y<8.,"Down through the one with no glass in it, to %s"%m.position)
	await pets(expect)
	# --- Something in the shops.
	var n:=0
	for o in g.world.objects.values():if o.prop or g.monkey.loot.display(o):n+=1
	print("INFO ",n," things to take, or to take from")
	await loose()

func inside_out(kind:String,goes:int):await super("mall_escalators",goes)
func bells():pass
func birds():pass

# The pet shop. One cage is enough, as the parrots see to the rest.
func pets(expect:Callable):
	var cages=g.animals.cages
	expect.call(cages.list.size()>5 and cages.list.all(func(q):return not q.open and q.who.size()>0),"%d cages, and something in all of them"%cages.list.size())
	var bird:Array=cages.list.filter(func(q):return q.who.any(func(a):return a.def.get("undoes",false)))
	var snake:Array=cages.list.filter(func(q):return q.who.any(func(a):return a.def.has("winds")))
	if bird.is_empty() or snake.is_empty():return
	var o:Dictionary=bird[0].o
	await put(on(o,Vector3(0,.05,1.1)),on(o,Vector3.ZERO),30)
	expect.call(m.loot.tag.visible and m.loot.tag.text=="Open it","It can be opened: %s"%m.loot.tag.text)
	m.loot.press()
	m.loot.release()
	await c.frames(60)
	expect.call(bird[0].open,"And it is")
	await put(g.world.ground(Vector2(g.level.start[0],g.level.start[1]))+Vector3.UP*.1,Vector3.ZERO)
	await c.wait_until(func():return cages.list.all(func(q):return q.open),60*80)
	var shut:int=cages.list.filter(func(q):return not q.open).size()
	expect.call(shut<=1,"Then everything else is, but for %d"%shut)
	var all_out:Array=g.animals.list.filter(func(a):return a.home.has("cage"))
	expect.call(all_out.all(func(a):return not g.solid.within(a.global_position+Vector3.UP*.15) or a.position.y>3.3),"%d of them, and none in a wall"%all_out.size())
	# --- And the one that came out last.
	if not snake[0].open:cages.open(snake[0])
	var s=snake[0].who[0]
	m.scare.lucky=0.
	m.scare.spare=0.
	m.scare.relax()
	await c.frames(30)
	var at:Vector2=g.world.routes.safe(s.here+Vector2(2.6,0))
	await put(g.world.ground(at)+Vector3.UP*.05,s.position)
	s.hunt.stop(0.)
	s.hunt.bored=-INF
	s.hunt.scared=-INF
	s.hunt.prey=m
	s.hunt.start("glide_")
	var was:int=m.scare.count.frights
	expect.call(await c.wait_until(func():return m.scare.stage!="" or m.scare.count.frights>was,1500),"One look at %s is enough: %s"%[s.def.get("name","it"),m.scare.stage])
	expect.call(m.scare.dread()>1.,"Worse than a cat, by %.1f"%m.scare.dread())
	s.hunt.stop(60.)
	m.scare.relax()
	m.scare.lucky=INF
