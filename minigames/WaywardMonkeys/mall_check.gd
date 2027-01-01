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
	await curtains(expect)
	await poles(expect)
	await pets(expect)
	# --- Something in the shops.
	var n:=0
	for o in g.world.objects.values():if o.prop or g.monkey.loot.display(o):n+=1
	print("INFO ",n," things to take, or to take from")
	await loose()

# The same place with everybody in it.
func busy(check):
	c=check
	g=c.g
	m=g.monkey
	var expect:Callable=c.expect
	m.scare.lucky=INF
	await c.frames(40)
	# --- Who works here.
	for q in g.level.hire:
		var who:Array=g.people.filter(func(p):return p.mind and p.mind.has("shift") and p.mind.shift.job.id==q.job)
		expect.call(who.size()>=int(q.count),"%d of the %ss"%[who.size(),q.job])
	var guards:Array=g.people.filter(func(p):return p.mind and p.mind.has("shift") and p.mind.shift.job.id=="security_guard")
	expect.call(guards.size()>0 and guards.all(func(p):return g.posse.rules.people.has(p.identity.name) or g.posse.rules.people.has("security_guard")),"%d in security, who mind about monkeys"%guards.size())
	expect.call(g.shop.shops.filter(func(q):return q.get("stall")==null and q.get("tills",[])).size()>=3 if g.get("shop") else true,"Somebody behind the tills")
	var crowd:Dictionary=g.schedule.data.get("guests",{}).get("crowd",{}) if g.schedule.get("data") is Dictionary else {}
	expect.call(crowd.keys().all(func(q):return g.behaviour.sources.has("Group · "+q)),"Everybody it is meant to draw there exists: %s"%[crowd.keys()])
	await upstairs(expect)
	m.scare.lucky=0.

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
	await put(on(o,Vector3(0,.05,.75)),on(o,Vector3.ZERO),30)
	expect.call(m.loot.tag.visible and m.loot.tag.text=="Open it","It can be opened: %s"%m.loot.tag.text)
	m.loot.press()
	m.loot.release()
	await c.frames(60)
	expect.call(bird[0].open,"And it is")
	await put(g.world.ground(Vector2(g.level.start[0],g.level.start[1]))+Vector3.UP*.1,Vector3.ZERO)
	await c.until(func():return cages.list.all(func(q):return q.open),60*80)
	var shut:int=cages.list.filter(func(q):return not q.open).size()
	expect.call(shut<=1,"Then everything else is, but for %d"%shut)
	var all_out:Array=g.animals.list.filter(func(a):return a.home.has("cage"))
	expect.call(all_out.all(func(a):return not g.solid.within(a.global_position+Vector3.UP*.15) or a.position.y>3.3),"%d of them, and none in a wall"%all_out.size())
	# --- And the one that came out last.
	if not snake[0].open:cages.open(snake[0])
	var s=snake[0].who[0]
	g.animals.quarry=[m]
	m.scare.lucky=0.
	m.scare.spare=0.
	m.scare.relax()
	await c.frames(30)
	for i in 16:
		var at:Vector2=g.world.routes.safe(s.here+Vector2.RIGHT.rotated(i*TAU/16.)*2.6)
		await put(g.world.ground(at)+Vector3.UP*.05,s.position)
		if s.hunt.sees(m) and m.here.distance_to(s.here)>1.5:break
	s.hunt.stop(0.)
	s.hunt.bored=-INF
	s.hunt.scared=-INF
	s.hunt.prey=m
	s.hunt.start("glide_")
	var was:int=m.scare.count.frights
	expect.call(await c.until(func():return m.scare.stage!="" or m.scare.count.frights>was,1500),"One look at %s is enough: %s"%[s.def.get("name","it"),m.scare.stage])
	expect.call(m.scare.dread()>1.,"Worse than a cat, by %.1f"%m.scare.dread())
	g.animals.quarry=[]
	s.hunt.stop(60.)
	m.scare.relax()
	m.scare.lucky=INF

# --- Things to go up and to swing on ------------------------------------------

func aim(at:Vector3):g.eye.yaw=atan2(at.x-m.position.x,at.z-m.position.z)+PI
func towards(at:Vector3,test:Callable,most:=300)->bool:
	for i in most:
		aim(at)
		await c.frames(1)
		if test.call():return true
	return false
func let_go():for a in ["forward","run","jump","grab","scramble"]:c.press(a,false)

# At a run off whatever it is on, round that bar, and down on something the other side.
func swing(bar:Vector3,to:Vector3)->bool:
	var T=m.tricks
	for a in ["forward","run"]:c.press(a)
	await towards(bar,func():return ((bar-m.position)*Vector3(1,0,1)).length()<1.75 or not m.standing,60)
	for a in ["jump","grab"]:c.press(a)
	if not await towards(bar,func():return T.doing=="swing",70):
		let_go()
		return false
	c.press("jump",false)
	var way:Vector3=((to-bar)*Vector3(1,0,1)).normalized()
	await towards(to,func():return T.spin>2. and T.angle>.55 and T.fwd.dot(way)>0.)
	c.press("grab",false)
	await towards(to,func():return m.standing or T.doing=="rail",200)
	let_go()
	await c.frames(30)
	return absf(m.position.y-to.y)<.2

# Up the curtains, and along both walls without touching the floor.
func curtains(expect:Callable):
	for o in all("cinema_screen"):
		var back:Transform3D=o.node.global_transform.affine_inverse()
		var boxes:Array=all("wall_speaker").filter(func(q):return Vector2(q.at).distance_to(o.at)<20.)
		for side in [-1.,1.]:
			var row:Array=boxes.filter(func(q):return (back*q.node.global_position).x*side>0.)
			row.sort_custom(func(a,b):return (back*a.node.global_position).z<(back*b.node.global_position).z)
			if row.is_empty():continue
			await put(on(o,Vector3(side*5.,-.2,1.8)),on(o,Vector3(side*5.,0,0)))
			for a in ["forward","scramble"]:c.press(a)
			var top:float=on(o,Vector3(0,5.4,0)).y
			expect.call(await towards(on(o,Vector3(side*5.,0,-.6)),func():return m.standing and m.position.y>top,500),"Up the curtain, to %.1f m"%m.position.y)
			let_go()
			await c.frames(30)
			var at:Vector3=row[0].node.global_transform*Vector3(0,1.,.35)
			for a in ["forward","run"]:c.press(a)
			var off:Vector3=m.position
			await towards(at,func():return m.position.distance_to(off)>.12,30)
			c.press("jump")
			await towards(at,func():return not m.standing,20)
			await towards(at,func():return m.standing,200)
			let_go()
			await c.frames(30)
			expect.call(absf(m.position.y-at.y)<.2,"From there to the first speaker %s"%m.position)
			for i in range(1,row.size()):
				var from:Vector3=row[i-1].node.global_position
				var to:Vector3=row[i].node.global_transform*Vector3(0,1.,.35)
				var arms:Array=all("lamp_arm").filter(func(q):return q.node.global_position.distance_to((from+to)*.5)<2.6)
				expect.call(arms.size()==1 and await swing(arms[0].node.global_transform*Vector3(0,0,.7),to),"Round the lamp and on to speaker %d %s"%[i+1,m.position])

# Poles in a row, as far as they go.
func poles(expect:Callable):
	var T=m.tricks
	var left:=all("pennant_pole")
	var most:=0
	while left:
		# The next one along is a pole's own side to side.
		var row:=[left.pop_back()]
		var across:Vector3=row[0].node.global_basis.x.normalized()
		var more:=true
		while more:
			more=false
			for q in left.duplicate():
				for r in row:
					if absf(absf((q.node.global_position-r.node.global_position).dot(across))-3.2)<.3 and q.node.global_position.distance_to(r.node.global_position)<3.6:
						row.append(q)
						left.erase(q)
						more=true
						break
		if row.size()<2:continue
		row.sort_custom(func(a,b):return a.node.global_position.dot(across)<b.node.global_position.dot(across))
		let_go()
		await put(g.world.ground(Vector2(g.level.start[0],g.level.start[1]))+Vector3.UP*.1,Vector3.ZERO)
		var grip:Callable=func(i:int)->Vector3:return row[i].node.global_transform*Vector3(0,0,.95)
		m.position=grip.call(0)-across*.4-Vector3.UP*.5
		g.solid.follow(m.here,1.,true)
		await c.frames(1)
		m.velocity=across*4.
		m.rotation.y=atan2(across.x,across.z)
		for a in ["forward","run","grab"]:c.press(a)
		var n:=0
		while n<row.size():
			var at:Vector3=grip.call(n)
			if not await towards(m.position+across*9.,func():return T.doing=="swing" and absf((T.heart()-at).dot(across))<1.,110):break
			n+=1
			await towards(m.position+across*9.,func():return T.spin>2. and T.angle>.55 and T.fwd.dot(across)>0.)
			c.press("grab",false)
			await c.frames(2)
			c.press("grab")
		let_go()
		most=maxi(most,n)
		expect.call(n==row.size(),"%d of %d poles without coming down"%[n,row.size()])
	print("INFO ",most," poles in a row")

# Somebody who is up there about something else.
func upstairs(expect:Callable):
	var who:Array=g.posse.keepers.values().filter(func(k):return k.d.has("upstairs"))
	expect.call(who.size()>0 or not g.posse.rules.people.values().any(func(d):return d.has("upstairs")),"%d with something to do upstairs"%who.size())
	for k in who:
		expect.call(k.up!=null and absf(k.p.position.y-k.up.y)<.05 and not k.busy(),"%s is upstairs, looking"%k.p.identity.name)
		if k.up==null:continue
		if k.d.upstairs.has("stray"):
			var s=k.stray
			expect.call(is_instance_valid(s) and absf(s.global_position.y-k.up.y)<.1,"And so is what he is looking for")
			var near:=[INF,0.]
			for i in 1500:
				await c.frames(1)
				var far:float=s.here.distance_to(k.here())
				near[0]=minf(near[0],far)
				if i>600:near[1]=maxf(near[1],far)
			print("INFO ",s.name_()," keeps %.1f to %.1f m behind"%[near[0],near[1]])
			expect.call(near[1]<7. and near[0]>.6,"Never far behind: %.1f to %.1f m"%[near[0],near[1]])
		# Not his department. He comes anyway, as far as the stairs.
		m.scare.lucky=0.
		await put(k.up.at(k.up.safe(k.here()+k.ahead()*7.))+Vector3.UP*.05,k.p.position)
		expect.call(k.alert(),"He minds about a monkey all the same")
		expect.call(await c.until(func():return k.doing=="chase",300),"And is after it")
		await put(g.world.ground(k.here())+Vector3.UP*.05,k.p.position)
		expect.call(await c.until(func():return not k.busy(),900) and k.p.position.y>k.up.y-.1,"But not downstairs")
		m.scare.lucky=INF
		m.scare.relax()
