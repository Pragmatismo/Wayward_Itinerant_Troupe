extends RefCounted
## What the Old Harbour is for: off awnings, up drainpipes, along the washing and over the boats.
## Everything is found on the map by what it is, so things can be moved about.
var c      # check.gd
var g
var m
var highs:=["market_hall","chapel","harbour_light","boat_shed","quay_crane","fishing_boat","bell_tower"]  # to be let go from the top of

# Where something is on a model that is out there, in the world.
func on(o:Dictionary,p:Vector3)->Vector3:return o.node.global_transform*p
func all(model:String,look:="")->Array:
	return g.world.objects.values().filter(func(o):return o.f.get("model","")==model and (look=="" or look in "%s|%s"%[o.f.get("variant",""),o.f.get("state","")]))

# Nothing over it for a good way.
func open(p:Vector3)->bool:
	g.solid.follow(Vector2(p.x,p.z),1.,true)
	return m.tricks.ray(p,p+Vector3.UP*6.).is_empty()

# Put down somewhere, facing something.
func put(at:Vector3,to:Vector3,pause:=12):
	for a in ["forward","back","left","right","run","jump","grab","scramble"]:Input.action_release(a)
	m.position=at
	m.velocity=Vector3.ZERO
	m.tricks.done()
	m.tricks.last=null
	m.tricks.breath=m.tricks.BREATH
	m.hard=0.
	g.solid.follow(m.here,1.,true)
	face(to)
	await c.frames(pause)

func face(to:Vector3):
	var way:Vector3=to-m.position
	m.rotation.y=atan2(way.x,way.z)
	g.eye.yaw=m.rotation.y+PI
	g.eye.told=0.

# Towards somewhere, holding things down, until something is so.
func go(to:Vector3,held:Array,test:Callable,most:=400)->bool:
	for a in held+["forward"]:c.press(a)
	var ok:=false
	for i in most:
		face(to)
		await c.get_tree().physics_frame
		if test.call():
			ok=true
			break
	for a in held+["forward"]:c.press(a,false)
	return ok

func test(check):
	c=check
	g=c.g
	m=g.monkey
	var expect:Callable=c.expect
	# The birds have their turn at the end.
	g.animals.quarry=[]
	await put(g.world.ground(Vector2(g.level.start[0],g.level.start[1]))+Vector3.UP*.1,Vector3.ZERO,40)
	expect.call(m.standing and m.position.y>-.1,"Stands on the quay")
	# --- Awnings and stalls.
	var s:Dictionary=all("market_stall","Open").filter(func(o):return open(on(o,Vector3(.1,2.6,.1))))[0]
	var up:=[]
	for jump in [false,true]:
		await put(on(s,Vector3(.1,4.0,.1)),on(s,Vector3(.1,4.,3.)),0)
		var before:int=m.bounces
		if jump:c.press("jump")
		await c.until(func():return m.bounces>before,120)
		var from:float=m.position.y
		var top:=[from]
		await c.until(func():
			top[0]=maxf(top[0],m.position.y)
			return m.velocity.y<0.,120)
		c.press("jump",false)
		up.append(top[0]-from)
	expect.call(up[0]>.4 and up[1]>up[0]+.9,"Bounces %.2f off a stall, and %.2f with the button held"%up)
	await put(on(s,Vector3(0,.05,1.9)),on(s,Vector3(0,0,0)))
	expect.call(await go(on(s,Vector3(0,0,-4.)),[],func():return (s.node.global_transform.affine_inverse()*m.position).z<-1.5,400) and m.position.y<on(s,Vector3.ZERO).y+.3,"Goes under the counter and out at the back")
	var tried:=[0,0]
	for a in all("house_awning","Out"):
		await put(on(a,Vector3(.2,4.0,1.22)),on(a,Vector3(.2,4.,5.)),0)
		var before:int=m.bounces
		tried[1]+=1
		tried[0]+=int(await c.until(func():return m.bounces>before,120))
	expect.call(tried[0]>=tried[1]-1,"%d awnings of %d give a bounce"%tried)
	# --- Straight up.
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
		expect.call(done>=those.size()-1,"%d of %d %ss go all the way up"%[done,those.size(),kind.replace("_"," ")])
	# --- Along the washing.
	var ran:=0
	var lines:=all("street_line")
	for l in lines:
		var long:=float(str(l.f.variant).split(" · ")[1])
		await put(on(l,Vector3(-long*.5+.5,4.95,0)),on(l,Vector3(long,4.9,0)),0)
		c.press("forward")
		if not await c.until(func():return m.tricks.doing=="rail",60):
			print("INFO not on ",l.f.variant," ",l.at," ",m.position," ",m.tricks.doing)
			continue
		if await go(on(l,Vector3(long*2.,4.7,0)),[],func():return (l.node.global_transform.affine_inverse()*m.position).x>long*.5-.7,500) and m.position.y>l.node.position.y+4.:ran+=1
		else:print("INFO fell off ",l.f.variant," ",l.at," ",m.position)
	expect.call(ran>=lines.size()-1,"Runs all the way along %d lines of %d"%[ran,lines.size()])
	# --- Along the ridge of a roof.
	var along:=0
	var ridges:=0
	for h in all("harbour_house"):
		var a:=ridge(h)
		if a.is_empty():continue
		ridges+=1
		await put(a.a.lerp(a.b,.12)+Vector3.UP*.15,a.b,0)
		if await go(a.b,["run"],func():return m.position.distance_to(a.b)<.7,300):along+=1
	expect.call(along>=ridges-3 and ridges>5,"Runs along %d roofs of %d"%[along,ridges])
	# --- In the water and out again.
	var out:=0
	var walls:=all("quay_wall","Four")+all("quay_wall","Steps")+all("quay_wall","tyres")
	var tried_:=0
	for w in walls:
		# Somewhere along it that has no boat in the way.
		var spots:=[-1.5,-.5,.5,1.5].map(func(x):return on(w,Vector3(x,-1.4,2.2))).filter(func(p):
			g.solid.follow(Vector2(p.x,p.z),1.,true)
			return m.tricks.fits(p) and m.tricks.ray(p+Vector3.UP*.3,p+(w.node.global_transform.basis*Vector3(0,0,-1.6))+Vector3.UP*.3).is_empty())
		if spots.is_empty():continue
		tried_+=1
		var in_:Vector3=w.node.global_transform.basis*Vector3(0,0,-5.)
		await put(spots[0],spots[0]+in_,30)
		if await go(spots[0]+in_,["scramble"],func():return m.standing and m.position.y>-.05,500):out+=1
		else:print("INFO still in the water at ",w.at," ",m.position)
	expect.call(out>=tried_-3 and tried_>8,"Gets out of the water at %d places of %d"%[out,tried_])
	# --- Boats.
	var aboard:=0
	for b in all("fishing_boat"):
		await put(on(b,Vector3(0,1.5,1.45)),on(b,Vector3(0,1.4,.85)))
		var deck:float=m.position.y-b.node.position.y
		if await go(on(b,Vector3(0,0,.85)),["scramble"],func():return m.position.y-b.node.position.y>4.,420):aboard+=1
		else:print("INFO mast of ",b.f.variant," ",deck," ",m.position-b.node.position)
	expect.call(aboard==all("fishing_boat").size(),"Up the mast of %d boats"%aboard)
	# --- The tower, one ledge at a time.
	var t:Dictionary=all("bell_tower")[0]
	await put(on(t,Vector3(2.3,.1,-.6)),on(t,Vector3(0,0,-.6)))
	var got:=await go(on(t,Vector3(0,0,-.6)),["scramble"],func():return m.position.y>on(t,Vector3(0,9.2,0)).y,1500)
	expect.call(got,"Up to the bell, %.1f m"%(m.position.y-t.node.position.y))
	print("INFO ",m.tricks.count," bounces ",m.bounces," let out ",m.freed)
	await loose()

# The rail along the top, if there is one.
func ridge(h:Dictionary)->Dictionary:
	var best:={}
	for r in g.solid.holds.of(g.World.Cat.appearance(h.f)):
		if r.rail and r.a.distance_to(r.b)>2.5 and (best.is_empty() or r.a.y>best.a.y):best=r
	return {"a":on(h,best.a),"b":on(h,best.b)} if best and best.a.y>4. else {}

# Up at the front of a house and on top of it, trying everything at once.
func inside_out(kind:String,goes:int):
	var into:=0
	var those:=all(kind)
	var before:int=m.freed
	for go_ in goes:
		var o:Dictionary=those[go_%those.size()]
		var b:AABB=o.node.mesh.get_aabb()
		var high:=go_%2==0
		await put(on(o,Vector3(randf_range(b.position.x,b.end.x),b.end.y+.2 if high else 1.,b.end.z+(-randf()*3. if high else .8))),o.node.position,10)
		if g.solid.within(m.heart()):continue
		for i in 600:
			if i%17==0:
				for a in ["forward","back","left","right","run","grab","scramble"]:c.press(a,randf()<(.75 if a in ["forward","run"] else .55 if a in ["grab","scramble"] else .25))
				c.press("jump",randf()<.35)
				g.eye.turn(Vector2(randf_range(-.8,.8),randf_range(-.2,.2)))
			await c.get_tree().physics_frame
			into+=int(m.sunk==3)
	c.expect(into==0,"Never inside a %s, however hard it tries. %d times, and let out %d"%[kind.replace("_"," "),into,m.freed-before])
	# And if it ever were.
	var o:Dictionary=those[0]
	await put(on(o,Vector3(0,.1,o.node.mesh.get_aabb().end.z+1.2)),o.node.position,30)
	m.position=on(o,Vector3(0,2.,0))
	c.expect(await c.until(func():return not g.solid.within(m.heart()) and m.tricks.fits(m.position),90),"Put back outside %s"%m.position)

# Every bell there is, by hand and by running into it.
func bells():
	c.expect(g.bells.list.size()>0,"There is something to ring")
	for b in g.bells.list:
		var n:int=g.bells.count
		var side:Vector3=b.at+Vector3(0,-b.box.size.y*.5-.25,b.box.size.z*.5+.3)
		var floor_:Dictionary=m.tricks.ray(side+Vector3.UP*.2,side+Vector3.DOWN*2.)
		await put(floor_.position+Vector3.UP*.05 if floor_ else side,b.at,12)
		if g.bells.near(m.heart()).is_empty():m.position=side
		m.loot.press()
		m.loot.release()
		c.expect(g.bells.count==n+1 and b.node!=null,"Rings at a pull %s"%b.at)
		await c.until(func():return b.tolls>=3,240)
		c.expect(b.tolls>=3 and b.o.node.mesh!=b.was,"And again, more quietly")
		m.position=b.at+Vector3(0,-.2,b.box.size.z*.5+.75)
		m.velocity=Vector3(0,1.5,-5.)
		c.expect(await c.until(func():return g.bells.count==n+2,30),"Rings when it is run into")

# Anything at all, from all over the place.
func loose():
	var bad:={"lost":0,"under":0,"through":0,"inside":0,"stuck":0}
	var starts:=[g.world.ground(Vector2(g.level.start[0],g.level.start[1]))]
	for k in highs:
		for o in all(k).slice(0,1):starts.append(on(o,Vector3(0,o.node.mesh.get_aabb().end.y+.3,0)))
	var time:=Time.get_ticks_msec()
	var been:={}
	var steps:=0
	for from in starts:
		await put(from+Vector3.UP*.1,from+Vector3.FORWARD)
		c.was_=Vector3.ZERO
		var held:Vector3=m.position
		var still:=0
		for i in 1500:
			if i%23==0:
				for a in ["forward","back","left","right","run","grab","scramble"]:c.press(a,randf()<(.8 if a in ["forward","run"] else .4 if a in ["grab","scramble"] else .2))
				c.press("jump",randf()<.35)
				g.eye.turn(Vector2(randf_range(-.6,.6),randf_range(-.2,.2)))
			await c.get_tree().physics_frame
			steps+=1
			been[Vector2i(m.here/3.)]=true
			bad.through+=int(c.through())
			bad.inside+=int(m.sunk==3)
			if not g.world.world_box.has_point(m.here) or not m.position.is_finite():bad.lost+=1
			if m.position.y<m.bottom()-.17:
				bad.under+=1
				print("INFO under ",m.position," ",m.bottom()," ",m.tricks.doing)
			still=0 if m.position.distance_to(held)>.4 else still+1
			if still==0:held=m.position
			if still==420:
				bad.stuck+=1
				print("INFO stuck ",m.position," ",m.tricks.doing," ",m.velocity)
	print("INFO loose ",snappedf(float(Time.get_ticks_msec()-time)/steps,.01)," ms a step, ",g.solid.made.size()," solid things, ",been.size()," places, let out ",m.freed)
	c.expect(bad.lost==0 and bad.under<40 and bad.through==0 and bad.inside==0 and bad.stuck==0,"Anything at all, all over the place %s"%bad)
	await inside_out("harbour_house",16)
	await bells()
	await birds()

# --- What comes down out of the sky -----------------------------------------
func birds():
	var expect:Callable=c.expect
	var A=g.animals
	var S=m.scare
	var nests:Array=all("gull_nest")
	expect.call(nests and A.list.filter(func(a):return a.kind=="gull").size()>=nests.size() and A.list.any(func(a):return a.kind=="pelican"),"Gulls on their nests, and a pelican")
	var place:=Vector3.INF
	for i in 60:
		var q:Vector2=g.world.routes.safe(Vector2(randf_range(-12.,12.),randf_range(3.,8.)))
		if open(g.world.ground(q)+Vector3.UP*.4):
			place=g.world.ground(q)+Vector3.UP*.1
			break
	for kind in ["gull","pelican"]:
		A.quarry=[]
		var a=A.list.filter(func(x):return x.kind==kind)[0]
		var H=a.hunt
		for x in A.list:
			if x.hunt:x.hunt.stop(400.)
		H.d=H.d.duplicate()
		H.d.grips=100
		await put(place,place+Vector3.BACK,60)
		S.spare=0.
		S.lucky=0.
		m.loot.nest=Vector2(500,500)
		g.posse.home=Vector2(500,500)
		m.body.carry({"asset":"hat","variant":"Sailor's cap","state":"Tidy"},m.global_transform)
		m.loot.order=["head"]
		expect.call(m.tempting(a)>.8,"A hat is worth having")
		a.clear()
		a.global_position=place+Vector3(9.,5.,0.)
		H.bored=0.
		H.goes=0
		H.prey=m
		A.quarry=[m]
		H.start("rise")
		var from:=[0.]
		expect.call(await c.until(func():return H.doing=="circle",600),kind+" goes up and round")
		expect.call(await c.until(func():return H.doing=="stoop",900) and H.mark.visible,"And comes down, with a shadow")
		expect.call(await c.until(func():return S.stage=="thrown",400) and H.count.hit==1,"Knocks it over %s"%[H.count])
		expect.call(H.count.took==1 and a.holding().get("asset","")=="hat" and m.loot.order.is_empty(),"And has the hat")
		expect.call(await c.until(func():return H.doing=="",2400) and a.holding().is_empty(),"Takes it home")
		var hats:Array=g.world.objects.values().filter(func(o):return o.f.model=="hat")
		expect.call(hats.size()==1 and hats[0].node.global_position.y>g.world.ground(hats[0].at).y+1.,"And leaves it up there, %.1f m up"%(hats[0].node.global_position.y-g.world.ground(hats[0].at).y if hats else 0.))
		for o in hats:
			if g.solid.made.has(o.f.id):g.solid.forget(o.f.id)
			g.world.remove_prop(o)
		await c.until(func():return S.stage=="" and m.standing,300)
		# With something over its head it is left alone.
		var cover:Dictionary=all("market_stall","Open")[0]
		await put(on(cover,Vector3(0,.05,.1)),on(cover,Vector3(0,0,3.)),30)
		S.spare=0.
		S.lucky=0.
		expect.call(m.under(6.) and not H.open(m),"Not under a stall")
		# And it can be dodged.
		var hits:=0
		for go in 6:
			await put(place,place+Vector3.RIGHT,20)
			S.spare=0.
			S.lucky=0.
			A.quarry=[m]
			a.clear()
			a.global_position=place+Vector3(0,6.5,-9.)
			a.rotation.y=0.
			H.prey=m
			H.speed=6.
			H.goes=9
			var was:int=H.count.hit
			H.start("stoop")
			c.press("forward")
			c.press("run")
			await c.until(func():return H.fixed or H.doing!="stoop",300)
			# Off to one side.
			c.press("forward",false)
			c.press("left" if go%2 else "right")
			await c.until(func():return H.doing!="stoop",300)
			for k in ["forward","left","right","run"]:c.press(k,false)
			hits+=H.count.hit-was
			await c.until(func():return S.stage=="" and m.standing,300)
			H.stop(400.)
		print("INFO ",kind," hit ",hits," of 6 who turned at the last moment ",H.count)
		expect.call(hits<=3,"Can be dodged")
