extends "res://port_check.gd"
## What the garden party is for: under the tablecloths, over the maze, off the marquee and on to the
## roof of the house. Everything is found on the map by what it is, so things can be moved about.

func test(check):
	c=check
	g=c.g
	m=g.monkey
	highs=["manor_house","orangery","garden_temple","marquee","bandstand","glasshouse","topiary_animal","hollow_oak","grand_fountain"]
	var expect:Callable=c.expect
	g.animals.quarry=[]
	var home:Vector3=g.world.ground(Vector2(g.level.start[0],g.level.start[1]))
	await put(home+Vector3.UP*.1,Vector3.ZERO,40)
	expect.call(m.standing and absf(m.position.y-home.y)<.1,"Stands on the lawn")
	var tree:Dictionary=all("hollow_oak")[0]
	await put(on(tree,Vector3(0,.1,2.6)),on(tree,Vector3.ZERO))
	expect.call(await go(on(tree,Vector3.ZERO),[],func():return m.position.distance_to(on(tree,Vector3(0,0,0)))<.45,240),"Goes in at its own front door %s"%[m.position-tree.node.position])
	# --- Canvas.
	for k in [["marquee",Vector3(1.2,5.2,1.9)],["garden_pavilion",Vector3(.2,4.4,.9)],["garden_parasol",Vector3(.7,4.0,.3)]]:
		var done:=0
		var those:=all(k[0])
		for o in those:
			await put(on(o,k[1]),on(o,k[1]+Vector3(0,0,4)),0)
			var before:int=m.bounces
			done+=int(await c.until(func():return m.bounces>before,120))
		expect.call(done==those.size() and done>0,"%d of %d %ss give a bounce"%[done,those.size(),k[0]])
	# --- Under the cloth and out at the other side.
	for k in ["long_tea_table","round_tea_table"]:
		var done:=0
		var those:=all(k)
		for o in those:
			# From whichever side is clear.
			var side:float=1. if m.tricks.ray(on(o,Vector3(0,.4,.8)),on(o,Vector3(0,.4,2.))).is_empty() else -1.
			await put(on(o,Vector3(.25,.05,1.35*side)),on(o,Vector3(.25,0,0)))
			if await go(on(o,Vector3(.25,0,-.1*side)),[],func():return absf((o.node.global_transform.affine_inverse()*m.position).z)<.2,200) and m.position.y<on(o,Vector3.ZERO).y+.3:done+=1
			else:print("INFO not under ",o.f.name," ",o.at," ",m.position)
		expect.call(done>=those.size()-1,"Hides under %d %ss of %d"%[done,k.replace("_"," "),those.size()])
	# --- Up the house.
	for kind in ["drainpipe","wall_creeper"]:
		var done:=0
		var those:=all(kind)
		for d in those:
			var high:float=d.node.mesh.get_aabb().end.y
			var foot:=on(d,Vector3(0,.05,.75))
			await put(foot,on(d,Vector3.ZERO))
			var best:=[0.]
			if await go(on(d,Vector3.ZERO),["scramble"],func():
				best[0]=maxf(best[0],m.position.y-foot.y)
				return best[0]>high-.75,420):done+=1
			else:print("INFO only ",snappedf(best[0],.01)," of ",high," up the ",d.f.variant," at ",d.at," ",m.position)
		expect.call(done==those.size(),"%d of %d %ss go all the way up"%[done,those.size(),kind.replace("_"," ")])
	# --- Steps, on foot.
	for s in all("grand_steps"):
		await put(on(s,Vector3(0,.05,1.2)),on(s,Vector3(0,0,-6)))
		expect.call(await go(on(s,Vector3(0,0,-6)),[],func():return (s.node.global_transform.affine_inverse()*m.position).z<-4.6,400) and m.position.y>s.node.position.y+1.1,"Up the %s steps %s"%[s.f.variant.to_lower(),m.position])
	var b:Dictionary=all("stone_bridge")[0]
	await put(on(b,Vector3(-3.6,.1,0)),on(b,Vector3(4,0,0)))
	expect.call(await go(on(b,Vector3(4,0,0)),[],func():return (b.node.global_transform.affine_inverse()*m.position).x>3.2,400) and m.position.y>-.2,"Over the bridge with dry feet %s"%m.position)
	# --- Lines.
	var ran:=0
	var lines:=all("street_line")
	for l in lines:
		var long:=float(str(l.f.variant).split(" · ")[1])
		await put(on(l,Vector3(-long*.5+.5,4.95,0)),on(l,Vector3(long,4.9,0)),0)
		c.press("forward")
		if await c.until(func():return m.tricks.doing=="rail",60) and await go(on(l,Vector3(long*2.,4.7,0)),[],func():return (l.node.global_transform.affine_inverse()*m.position).x>long*.5-.7,500) and m.position.y>l.node.position.y+4.:ran+=1
		else:print("INFO fell off ",l.f.variant," ",l.at," ",m.position)
	expect.call(ran>=lines.size()-1,"Runs all the way along %d lines of %d"%[ran,lines.size()])
	# --- On to the top of every bush, and the hedges.
	var up:=0
	var beasts:=all("topiary_animal")+all("topiary_shape")
	for t in beasts:
		var top:float=t.node.mesh.get_aabb().end.y
		var best:=[0.]
		var ok:=false
		# From any side, and with a jump if that is what it takes.
		for go_ in 8:
			var side:=Vector3(0,.05,2.1).rotated(Vector3.UP,go_*PI/2.)
			if not m.tricks.ray(on(t,Vector3(0,.4,0))+Vector3.UP*top,on(t,Vector3(0,.4,0))+Vector3.UP*top+Vector3.UP).is_empty():continue
			await put(on(t,side),on(t,Vector3.ZERO))
			var n:=[0]
			ok=await go(on(t,Vector3.ZERO),["scramble"],func():
				n[0]+=1
				if go_>3:
					if n[0]%70==12:c.press("jump")
					elif n[0]%70==40:c.press("jump",false)
				if m.standing or m.tricks.doing=="scramble":best[0]=maxf(best[0],m.position.y-t.node.position.y)
				return best[0]>minf(top*.6,1.6),260)
			c.press("jump",false)
			if ok:break
		if ok:up+=1
		else:print("INFO only ",snappedf(best[0],.01)," of ",snappedf(top,.01)," up the ",t.f.variant," at ",t.at)
	expect.call(up>=beasts.size()-3,"Climbs %d topiary of %d"%[up,beasts.size()])
	var over:=0
	var hedges:Array=g.world.plan.features.filter(func(f):return f.kind=="Wall" and f.get("boundary","")=="Hedge" and f.height>2. and Vector2(f.points[0][0],f.points[0][1]).distance_to(Vector2(f.points[1][0],f.points[1][1]))>2.)
	for f in hedges:
		var a:=Vector2(f.points[0][0],f.points[0][1])
		var z:=Vector2(f.points[1][0],f.points[1][1])
		var way:=(z-a).normalized()
		var mid:Vector2=a+way*1.5
		var out:=way.orthogonal()*1.1
		# From whichever side has nothing carved standing against it.
		g.solid.follow(mid,1.,true)
		if not m.tricks.ray(g.world.ground(mid+out)+Vector3.UP*4.,g.world.ground(mid+out)+Vector3.UP*.1).is_empty():out=-out
		await put(g.world.ground(mid+out)+Vector3.UP*.05,g.world.ground(mid))
		if await go(g.world.ground(mid-out*3.),["scramble"],func():return m.position.y>f.height-.05,400):over+=1
		else:print("INFO not up the hedge ",mid," ",m.position)
	expect.call(over>=hedges.size()-3 and hedges.size()>10,"Gets on top of %d hedges of %d"%[over,hedges.size()])
	# --- Somebody on foot can get to the middle of the maze and out.
	var middle:Dictionary=all("topiary_animal","Elephant")[0]
	var seen:={Vector2i.ZERO:true}
	var edge:=[Vector2i.ZERO]
	var from:Vector2=middle.at+Vector2(-1.5,1.5)
	var free:=false
	while edge and not free:
		var p:Vector2i=edge.pop_front()
		var at:=from+Vector2(p)*.75
		g.solid.follow(at,1.,true)
		for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			if seen.has(p+d):continue
			var to:=from+Vector2(p+d)*.75
			if not m.tricks.ray(g.world.ground(at)+Vector3.UP*.9,g.world.ground(to)+Vector3.UP*.9).is_empty():continue
			seen[p+d]=true
			edge.append(p+d)
			free=free or to.distance_to(from)>24.
	expect.call(free,"There is a way into the maze, and out of it")
	# --- A flag, off a car.
	var car:Dictionary=all("limousine")[0]
	var flags:Array=g.world.objects.values().filter(func(o):return o.f.get("model",o.f.get("asset",""))=="car_flag")
	expect.call(flags.size()==all("limousine").size()*2,"Every car has its flags, %d"%flags.size())
	await put(on(car,Vector3(1.25,.1,2.1)),on(car,Vector3(0,.1,2.1)))
	c.press("scramble")
	await go(on(car,Vector3(.3,.1,2.1)),["scramble"],func():return m.loot.near.get("what",{}).get("asset","")=="car_flag",120)
	m.loot.press()
	m.loot.release()
	expect.call(m.loot.holding().any(func(w):return w.asset=="car_flag"),"Has a flag off a car %s"%[m.loot.holding()])
	for slot in m.loot.order.duplicate():m.loot.put_down(slot)
	# --- Up the clock tower, off the roof.
	var tower:Dictionary=all("manor_house","Stables, with a clock")[0]
	await put(on(tower,Vector3(-2.2,6.6,.1)),on(tower,Vector3(0,6.6,.1)),30)
	expect.call(await go(on(tower,Vector3(0,6.,.1)),["scramble"],func():return m.standing and m.position.y>on(tower,Vector3(0,7.6,0)).y,500),"Up the clock tower %s"%[tower.node.global_transform.affine_inverse()*m.position])
	# --- Being a statue.
	var plinth:Dictionary=all("garden_statue","Nobody")[0]
	await put(on(plinth,Vector3(0,1.4,0)),on(plinth,Vector3(0,1,5)),60)
	expect.call(m.standing and m.position.y>on(plinth,Vector3(0,1.05,0)).y,"Stands where a statue ought to be")
	await residents()
	print("INFO ",m.tricks.count," bounces ",m.bounces," let out ",m.freed)
	await loose()

# --- Those who live here. The rest of the time they are kept out of it.
func residents():
	var A=g.animals
	# Nobody who is only visiting.
	A.due.clear()
	for a in A.list.duplicate():if not a.home.has("id"):A.remove(a)
	var dogs:Array=A.list.filter(func(a):return a.kind=="corgi")
	c.expect(dogs.size()==all("corgi_bed").size() and dogs.size()>1,"A corgi for every bed, %d"%dogs.size())
	c.expect(A.list.filter(func(a):return a.kind=="peacock").size()==all("peacock_perch").size(),"And a peacock for every perch")
	A.quarry=[m]
	var home:Vector3=g.world.ground(Vector2(-8,4))
	var alarms:int=g.posse.count.alarms
	# Past a peacock at a run.
	var cock=A.list.filter(func(a):return a.kind=="peacock")[0]
	cock.clear()
	cock.global_position=home+Vector3(5,0,0)
	cock.told=-INF
	A.noises.last.clear()
	await put(home+Vector3(8.5,.1,.5),home,5)
	c.press("run")
	var screamed:=await go(home+Vector3(-3,0,.5),[],func():return g.posse.count.alarms>alarms,200)
	c.press("run",false)
	c.expect(screamed,"The peacock gives it away")
	# Something to follow, and somebody to follow it.
	var dog=dogs[0]
	for a in A.list:
		if a!=dog:
			a.clear()
			a.set_process(false)
			if a.hunt:a.hunt.full=INF
			a.told=INF
	# Whatever it was in the middle of, and nothing to eat within reach.
	dog.hunt.stop(0.)
	for o in g.world.objects.values():if o.prop and A.edible(o.f.model,dog):g.world.remove_prop(o)
	dog.clear()
	dog.hunt.full=-INF
	dog.hunt.bored=-INF
	A.scent.clear()
	m.scare.spare=0.
	await put(home+Vector3(0,.1,0),home+Vector3(-5,0,0),20)
	await go(home+Vector3(-5,0,-1),[],func():return m.position.distance_to(home+Vector3(-5,0,-1))<.6,300)
	dog.global_position=home+Vector3(1,0,.4)
	dog.rotation.y=PI*.5
	dog.clear()
	c.expect(await c.until(func():return dog.hunting(),400),"A corgi gets the scent %s of %d, %s %s %.1f, %s"%[dog.now,A.scent.get(m,[]).size(),dog.body.clip,dog.alarm,dog.hunt.bored-g.behaviour.elapsed,dog.global_position-m.position])
	c.expect(await c.until(func():return m.scare.count.tumbles>0,900),"And the monkey gets the corgi %s %s %.2f m, %s"%[dog.hunt.doing,dog.hunt.count,dog.here.distance_to(m.here),m.scare.stage])
	# Bought off.
	dog.hunt.stop(0.)
	dog.hunt.bored=-INF
	await c.until(func():return m.standing and m.scare.stage=="",600)
	var before:int=dog.hunt.count.bribed
	A.lay({"asset":"sausage_roll","variant":"","state":""},g.world.ground(dog.here+Vector2(1.5,1.5)),false)
	c.expect(await c.until(func():return dog.hunt.count.bribed>before,900),"Unless there is a sausage roll")
	A.quarry=[]

# No houses from the harbour here, and nothing with wings yet.
func inside_out(kind:String,goes:int):await super("manor_house",goes*2)
func birds():pass
