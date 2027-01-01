extends RefCounted
## What a stage at the Halcyon Centre does that the others do not: home is on the roof, there are ways in
## and out of it, and getting caught means the bins. Then whatever that stage is about.
var c
var g
var m

func on(o:Dictionary,p:Vector3)->Vector3:return o.node.global_transform*p
func all(model:String,look:="")->Array:
	return g.world.objects.values().filter(func(o):return o.f.get("model","")==model and (look=="" or look in o.f.get("variant","")))

func test(check):
	c=check
	g=c.g
	m=g.monkey
	var expect:Callable=c.expect
	var l:Dictionary=g.level
	var here:=0
	for p in g.people:
		var id:String=g.known(p)
		if not id:continue
		expect.call(p.visible==(id not in l.get("not_yet",[])),"%s has %scome"%[id,"" if p.visible else "not "])
		here+=int(p.visible)
	print("INFO ",here," of its own people in")
	m.scare.lucky=INF
	var h:Vector3=g.home()
	expect.call(m.position.y>3.5 and m.position.distance_to(h)<1.5 and m.loot.at_nest() and g.posse.at_home(),"It lives on the roof, %s"%m.position)
	expect.call(g.nest.get_child_count()>=4 and g.nest.position.y>3.5,"With lanterns round it")
	# Right underneath is somebody's lunch, and not home at all.
	await c.put(h.x,h.z,90.)
	expect.call(m.position.y<1. and not m.loot.at_nest() and not g.posse.at_home(),"And not in the food court")
	if l.stage==0:await skylights(expect)
	if l.stage==1:await bins(expect)
	if l.stage==3:await uproar(expect)
	if l.stage==4:await reel(expect)
	if l.stage==5:await tannoy(expect)
	m.scare.lucky=0.
	m.scare.relax()
	g.stage.seconds=0.
	g.stage.running=false
	g.stage.clock.text="0:00.0"
	await c.put_home(90.)

# In through every one of them, and out again the same way.
func skylights(expect:Callable):
	var list:=all("shop_roof","skylight")
	expect.call(list.size()==2,"%d skylights"%list.size())
	for o in list:
		var hole:Vector3=on(o,Vector3(.5,3.96,-8.5))
		m.position=hole+Vector3.UP*.9
		m.velocity=Vector3.ZERO
		m.tricks.done()
		g.solid.follow(m.here,1.,true)
		await c.until(func():return m.standing and m.position.y<2.6,200)
		expect.call(m.position.y<2.6,"Down through the skylight to %s"%m.position)
		# From the top of whatever there is to climb near by: a wall, or a ladder.
		var best:=0.
		var steps:=all("shelf_ladder","Long").filter(func(q):return q.at.distance_to(Vector2(hole.x,hole.z))<2.5)
		for go in (4 if steps else 90):
			var from:=hole+Vector3(randf_range(-.9,.9),0,randf_range(-.9,.9))
			if steps:m.position=g.world.ground(Vector2(on(steps[0],Vector3(0,0,.95)).x,on(steps[0],Vector3(0,0,.95)).z))+Vector3.UP*.05
			else:
				var hit:Dictionary=m.tricks.ray(Vector3(from.x,3.3,from.z),Vector3(from.x,1.5,from.z))
				if not hit:continue
				m.position=hit.position+Vector3.UP*.03
			m.velocity=Vector3.ZERO
			m.tricks.done()
			m.tricks.last=null
			m.tricks.breath=m.tricks.BREATH
			await c.frames(12)
			if steps:
				# All the way up it first.
				var top:Vector3=on(steps[0],Vector3(0,0,-3.))
				for a in ["forward","scramble"]:c.press(a)
				for i in 400:
					g.eye.yaw=atan2(top.x-m.position.x,top.z-m.position.z)+PI
					await c.frames(1)
					best=maxf(best,m.position.y)
					if m.position.y>3.9 and m.standing:break
				for a in ["forward","scramble"]:c.press(a,false)
				if m.position.y>3.9:break
			for a in ["forward","jump","grab"]:c.press(a)
			for i in 120:
				if m.tricks.doing=="swing":c.press("scramble")
				g.eye.yaw=atan2(hole.x-m.position.x,hole.z-m.position.z)+PI
				await c.frames(1)
				best=maxf(best,m.position.y)
				if m.position.y>3.9 and m.standing:break
			for a in ["forward","jump","grab","scramble"]:c.press(a,false)
			if m.position.y>3.9:break
		expect.call(best>3.9,"And out of it again, %.1f m up"%best)

# Caught, and out with the rubbish.
func bins(expect:Callable):
	var p=g.posse
	p.muster()
	var k=p.keepers.values().filter(func(q):return q.rule in ["Barry Grindle","Wayne Tripp","security_guard"])[0]
	p.winner=k
	p.put_out()
	p.winner=null
	var out:Array=g.level.out
	expect.call(m.here.distance_to(Vector2(out[0],out[1]))<1. and m.position.y<.5 and k.p.here.distance_to(m.here)<5.,"Out by the bins, with %s"%k.p.identity.name)
	var ivy:Array=all("wall_ivy").filter(func(o):return o.at.distance_to(m.here)<7.)
	expect.call(not ivy.is_empty(),"And there is a way back up")
	if ivy.is_empty():return
	m.scare.relax()
	m.scare.lucky=INF
	var o:Dictionary=ivy[0]
	var to:Vector3=on(o,Vector3(0,0,-1.5))
	m.position=g.world.ground(Vector2(on(o,Vector3(0,0,1.)).x,on(o,Vector3(0,0,1.)).z))+Vector3.UP*.05
	m.velocity=Vector3.ZERO
	g.solid.follow(m.here,1.,true)
	c.press("forward")
	c.press("scramble")
	var ok:=false
	for i in 600:
		g.eye.yaw=atan2(to.x-m.position.x,to.z-m.position.z)+PI
		await c.frames(1)
		if m.standing and m.position.y>3.8:
			ok=true
			break
	c.press("forward",false)
	c.press("scramble",false)
	expect.call(ok,"Up the ivy and on to the roof, %.1f m"%m.position.y)
	# What it puts down up here stays up here.
	var duck:Dictionary=c.main.saga.named("rubber_duck|Captain")
	duck.state=g.World.Cat.entries.rubber_duck.variants.Captain.keys()[0]
	m.loot.order.append(m.body.carry(duck))
	m.loot.put_down(m.loot.order[-1])
	await c.frames(60)
	expect.call(g.world.objects.values().any(func(q):return q.f.get("model","")=="rubber_duck" and q.node.global_position.y>3.7 and q.at.distance_to(m.here)<2.),"And a duck put down on it does not end up in the shop")

func uproar(expect:Callable):
	expect.call(not g.posse.uproar(),"Quiet to begin with")
	for q in g.animals.cages.list.slice(0,5):g.animals.cages.open(q,m)
	await c.frames(120)
	expect.call(g.posse.uproar(),"And then nobody is looking for a monkey")

func reel(expect:Callable):
	var it:Array=g.world.objects.values().filter(func(o):return o.f.get("model","")=="film_reel")
	expect.call(it.size()==1 and it[0].node.global_position.y>3.,"One reel, and it is up on a speaker")
	if it.is_empty():return
	m.position=it[0].node.global_position+Vector3(.25,.05,0)
	m.velocity=Vector3.ZERO
	g.solid.follow(m.here,1.,true)
	await c.frames(30)
	expect.call(m.loot.near.get("what",{}).get("asset","")=="film_reel","Within reach of whoever gets there")
	expect.call(g.world.daylight.in_the_dark(m.position),"In the dark")

func tannoy(expect:Callable):
	var b:Array=g.bells.list.filter(func(q):return q.tannoy)
	expect.call(b.size()==1,"A microphone that somebody has left on")
	if b.is_empty():return
	m.position=b[0].at+Vector3.UP*.1
	m.velocity=Vector3.ZERO
	g.folk.tolled=-INF
	await c.frames(10)
	m.loot.press()
	m.loot.release()
	expect.call(b[0].since<1. and g.folk.wow>0. and g.folk.up.size()>5,"%d people look at the ceiling"%g.folk.up.size())
