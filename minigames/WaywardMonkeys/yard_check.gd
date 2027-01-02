extends RefCounted
## The shoes over the stable doors, a tap that has been left with a hose on it, and three ways of making somebody let go
## of a riding crop. Run by check.gd with --level=farm, on the farm as it is.
var c
var g
var m

func first(model:String,ok:=func(_o):return true):
	for o in g.world.objects.values():if o.f.get("model","")==model and is_instance_valid(o.node) and ok.call(o):return o
	return null

func clear_decks():
	m.scare.relax()
	m.scare.spare=0.
	m.scare.butter=0.
	for s in m.loot.order.duplicate():m.loot.let_go(s)

func test(check):
	c=check
	g=c.g
	m=g.monkey
	g.animals.quarry=[]
	for a in g.animals.list.duplicate():if a.kind=="collie":g.animals.remove(a)
	m.scare.lucky=1e9
	# One thing at a time.
	for k in g.posse.keepers.values():
		if k.busy():k.hand_back()
		k.armed=false
	await shoes()
	await crop()
	m.scare.lucky=1e9
	g.animals.quarry=[m]

# --- Over the door ----------------------------------------------------------------

func shoes():
	var up:Array=m.loot.nailed.filter(func(id):return g.world.objects.has(id) and g.world.objects[id].f.model=="horseshoe")
	c.expect(up.size()>=4,"%d horseshoes, nailed up"%up.size())
	var got:=0
	var kept:=0
	var far:=0.
	var tried:=0
	for id in up:
		var shoe=g.world.objects[id]
		var at:Vector3=shoe.node.global_position
		var a=null
		for q in g.animals.list:if q.pen!=null and q.def.has("toss") and q.here.distance_to(shoe.at)<1.6:a=q
		if a==null:continue
		tried+=1
		clear_decks()
		var out:Vector3=Vector3(sin(a.rotation.y),0,cos(a.rotation.y))
		var stand:Vector3=at+out*1.25
		await c.put(stand.x,stand.z,rad_to_deg(atan2(-out.x,-out.z)))
		g.eye.yaw=atan2(-out.x,-out.z)+PI
		await c.frames(6)
		c.expect(m.loot.seek().get("o")!=shoe,"Not from down there")
		# A jump alone will not do it.
		c.press("jump")
		var cheat:bool=await c.until(func():return m.loot.seek().get("o")==shoe,50)
		c.press("jump",false)
		c.expect(not cheat,"Nor with a jump")
		await c.until(func():return m.standing,60)
		m.loot.order.append(m.body.carry({"asset":"cow_bell","variant":"Default","state":"Default"}))
		var had:int=m.loot.order.size()
		var n:int=m.beasts.count.tossed
		c.press("forward")
		c.press("scramble")
		c.press("jump")
		for p in g.people:if p.here.distance_to(Vector2(stand.x,stand.z))<2.5:p.position=g.world.ground(g.world.routes.safe(Vector2(stand.x-7.,stand.z)))
		var on:bool=await c.until(func():return m.beasts.who==a,120)
		c.press("jump",false)
		if await c.until(func():
			if m.loot.seek().get("o")==shoe:
				c.press_take()
				return true
			return not on or m.beasts.count.tossed>n,300) and m.loot.holding().any(func(w):return w.asset=="horseshoe"):got+=1
		await c.until(func():return m.beasts.count.tossed>n,300)
		c.press("forward",false)
		c.press("scramble",false)
		var from:Vector2=m.here
		await c.until(func():return m.standing and m.scare.stage=="",240)
		far=maxf(far,m.here.distance_to(from))
		if m.loot.holding().any(func(w):return w.asset=="horseshoe") and m.loot.order.size()>=had:kept+=1
	c.expect(tried>=3 and got>=tried-1,"Up on his head, and there it is: %d of %d"%[got,tried])
	c.expect(kept==got,"And it has still got everything when it comes down: %d of %d"%[kept,got])
	c.expect(far>6.,"A long way off, %.1f m"%far)
	clear_decks()

# --- Without her crop ---------------------------------------------------------------

func lady():
	for k in g.posse.keepers.values():if k.d.get("tool","")=="riding_crop":return k
	return null

func again(k):
	for o in g.world.objects.values():
		if o.prop and o.f.model=="riding_crop" and o.f.id not in m.loot.laid:
			g.world.remove_prop(o)
			if g.solid.made.has(o.f.id):g.solid.forget(o.f.id)
	if k.busy():k.hand_back()
	k.armed=true
	k.bored=INF
	k.p.body.without=[]
	if k.p.job:k.p.job.finish()
	clear_decks()

func crop():
	var k=lady()
	if not c.expect(k!=null and k.d.get("blinded",false),"Somebody with a crop"):return
	var jump=first("horse_jump")
	for a in g.animals.list.duplicate():if a.def.has("wide") and a.pen==null and a.here.distance_to(jump.at)<12.:g.animals.remove(a)
	var spot:Vector2=g.world.routes.safe(jump.at+Vector2(-2.5,3.))
	# On her head, with both hands over her eyes.
	again(k)
	k.p.position=g.world.ground(spot)+Vector3.UP*.02
	k.p.rotation.y=0.
	await c.put(spot.x,spot.y+.62,180.)
	g.eye.yaw=PI+PI
	m.scare.lucky=1e9
	k.bored=INF
	c.press("forward")
	c.press("scramble")
	var covered:bool=await c.until(func():
		g.eye.yaw=atan2(k.p.position.x-m.position.x,k.p.position.z-m.position.z)+PI
		# She has somewhere to be, and it is not here.
		if m.tricks.doing=="" and m.standing and m.here.distance_to(k.p.here)>1.4:m.position=k.p.position+Vector3(0,.05,.62)
		return k.doing=="blinded",500)
	c.expect(covered,"She cannot see a thing: %s %s"%[k.doing,m.people.who!=null])
	var seen:=[false]
	var down:bool=await c.until(func():
		if m.body.clip=="blindfold":seen[0]=true
		return k.doing=="toppled",300)
	c.press("forward",false)
	c.press("scramble",false)
	c.expect(down and seen[0],"And over she goes")
	c.expect(await c.until(func():return k.lying()!=null,160) and not k.armed,"Without her crop")
	c.expect(not k.p.body.items.any(func(i):return i.visible and "riding_crop" in str(i.get_meta("recipe",""))),"It is not in her hand as well")
	var o=k.lying()
	if o==null:return
	# There is time to get there.
	await c.put(o.at.x,o.at.y+.25,180.)
	await c.frames(4)
	c.press_take()
	c.expect(m.loot.holding().any(func(w):return w.asset=="riding_crop"),"Which is now somebody else's")
	c.expect(k.doing=="toppled","Before she is up")
	var away:Vector2=g.world.routes.safe(spot+Vector2(4.,2.))
	await c.put(away.x,away.y,0.)
	c.expect(await c.until(func():return k.doing in ["bereft","fetch"],300),"She would like it back: %s"%k.doing)
	var swung:bool=await c.until(func():return k.doing=="strike",240)
	c.expect(not swung and not k.armed,"And can only say so")
	# Put it down, and she has it.
	k.bored=-INF
	m.loot.put_down(m.loot.order[-1])
	m.scare.lucky=1e9
	await c.put(away.x+7.,away.y+5.,0.)
	c.expect(await c.until(func():
		if not k.busy():k.alert()
		return k.armed,900),"Leave it lying and she is armed again: %s"%k.doing)
	# A tap.
	var tap:Dictionary={}
	for t in g.taps.list:if tap.is_empty() or t.at.distance_to(k.p.position)<tap.at.distance_to(k.p.position):tap=t
	if c.expect(not tap.is_empty(),"There is a tap"):
		again(k)
		var f:Vector3=tap.o.node.global_basis.orthonormalized().z
		var behind:Vector3=tap.o.node.global_position-f*.05+tap.o.node.global_basis.orthonormalized().x*.45
		await c.put(behind.x,behind.z,0.)
		await c.frames(10)
		c.expect(m.loot.near.is_empty() and m.loot.tag.text=="Turn it on","F to turn it on: %s"%m.loot.tag.text)
		var far:Vector2=g.world.routes.safe(Vector2(tap.at.x,tap.at.z)+Vector2(f.x,f.z)*5.)
		k.p.position=g.world.ground(far)+Vector3.UP*.02
		c.press_take()
		c.expect(tap.left>0.,"On")
		m.scare.lucky=0.
		k.bored=-INF
		k.alert()
		c.expect(await c.until(func():
			if not k.busy():k.alert()
			return k.doing=="toppled" and not k.armed,500),"She comes straight down it, and straight over: %s"%k.doing)
		m.scare.lucky=1e9
		c.expect(await c.until(func():return tap.left<=0.,700) and tap.spray==null,"It goes off by itself")
		# Anybody else loses a hat.
		var who=null
		for p in g.people:if p.visible and p.mind and not p.mind.has("shift") and not p.job and g.animals.hats.wearing(p).any(func(r):return r.what.slot=="head") and g.folk.at_leisure(p) and not g.taps.wet.has(p):who=p
		if who!=null:
			g.behaviour.cancel(who)
			who.position=g.world.ground(Vector2(tap.at.x,tap.at.z)+Vector2(f.x,f.z)*3.5)+Vector3.UP*.02
			who.halt()
			await c.put(behind.x,behind.z,0.)
			c.press_take()
			c.expect(await c.until(func():
				who.position=g.world.ground(Vector2(tap.at.x,tap.at.z)+Vector2(f.x,f.z)*3.5)+Vector3.UP*.02
				return not g.animals.hats.wearing(who).any(func(r):return r.what.slot=="head"),300),"Somebody has lost a hat")
			await c.until(func():return tap.left<=0.,700)
	# Through the air, from a horse.
	again(k)
	k.p.position=g.world.ground(spot)+Vector3.UP*.02
	await c.put(k.p.position.x,k.p.position.z+2.4,180.)
	await c.frames(3)
	m.position.y+=.6
	m.scare.thrown(Vector3(0,2.6,-9.))
	m.scare.flung=true
	c.expect(await c.until(func():return k.doing=="toppled",90) and await c.until(func():return not k.armed,60),"And one monkey, at some speed")
	await c.frames(120)
	again(k)
	for other in g.posse.keepers.values():other.armed=true
	k.bored=-INF
