extends Node
## Headless tests.  godot --headless --path minigames/WaywardMonkeys --fixed-fps 60 -- --check
## With --level=hotel it leaves the monkey loose in the hotel for a while instead.
var main
var g
var failed:=0

func expect(ok:bool,what:String)->bool:
	if not ok:
		failed+=1
		print("FAIL ",what)
	return ok

func frames(n:int):for i in n:await get_tree().physics_frame

func until(test:Callable,most:=600)->bool:
	for i in most:
		await get_tree().physics_frame
		if test.call():return true
	return false

func put(x:float,z:float,facing:float):
	for a in ["forward","back","left","right","run","jump"]:Input.action_release(a)
	var m=g.monkey
	m.position=g.world.ground(Vector2(x,z))+Vector3.UP*.05
	m.velocity=Vector3.ZERO
	m.rotation.y=deg_to_rad(facing)
	m.asked=0.
	g.solid.follow(m.here,1.,true)
	g.eye.setup(g)
	await frames(40)

func press(a:String,on:=true):
	if on:Input.action_press(a)
	else:Input.action_release(a)
	if a=="jump":
		if on:g.monkey.ask()
		else:g.monkey.let_go()

func run(m):
	main=m
	g=m.game
	g.menu.hint.hide()
	seed(4)
	var whole:=FileAccess.get_md5(g.config.maps[g.map_id].path)
	if g.level.get("people",true):await hotel()
	else:await playground()
	expect(FileAccess.get_md5(g.config.maps[g.map_id].path)==whole,"The map is as it was")
	print("Monkey failures ",failed)
	get_tree().quit(int(failed>0))

func playground():
	var m=g.monkey
	expect(g.people.is_empty() and g.player==null,"Nobody here")
	expect(g.world.objects.values().any(func(o):return o.f.id=="added0"),"What the level adds is there")
	await put(83,20.5,270)
	expect(m.standing and m.body.clip=="stand","Stands on the grass "+m.body.clip)
	# --- Going along.
	press("forward")
	await frames(40)
	expect(absf(m.pace-m.WALK)<.05 and m.body.clip=="trot","Walks at %.2f"%m.pace)
	press("run")
	await frames(30)
	expect(absf(m.pace-m.RUN)<.05 and m.body.clip=="run","Runs at %.2f"%m.pace)
	press("forward",false)
	var from:Vector2=m.here
	expect(await until(func():return m.pace<.05,40) and m.here.distance_to(from)<.8,"Stops in %.2f m"%m.here.distance_to(from))
	# --- Up and down.
	var tops:=[]
	for tap in [2,40]:
		await put(83,20.5,270)
		var top:=[0.,tap]
		press("jump")
		await until(func():
			top[0]=maxf(top[0],m.position.y)
			top[1]-=1
			if top[1]==0:press("jump",false)
			return m.standing and m.off<.01 and top[0]>.2,200)
		press("jump",false)
		tops.append(top[0])
	expect(absf(tops[1]-m.JUMP)<.08 and tops[0]<tops[1]*.62,"A tap is %.2f and a hold is %.2f"%tops)
	# --- On top of things, and back off.
	for spot in [[79.8,19.4],[78.2,18.2],[76.2,17.],[81.,11.6]]:
		var o=null
		for x in g.world.objects.values():if o==null or x.at.distance_to(Vector2(spot[0],spot[1]))<o.at.distance_to(Vector2(spot[0],spot[1])):o=x
		var high:float=o.node.mesh.get_aabb().end.y
		await put(o.at.x+(1.25 if high>.5 else 1.05),o.at.y,270)
		press("forward")
		press("jump")
		var up:=await until(func():return m.standing and m.position.y>.2,90)
		press("forward",false)
		press("jump",false)
		expect(up,"Lands on the %s, %.2f up"%[o.f.name,m.position.y])
		expect(high>.2,"Which is a real height")
	# --- Under them. To a person this is a wall of tables.
	await put(87.6,15.2,270)
	press("forward")
	var low:=[0.]
	expect(await until(func():
		low[0]=maxf(low[0],m.position.y)
		return m.here.x<79.4,700) and low[0]<.2,"Goes under three tables in a row, %.1f %.2f"%[m.here.x,low[0]])
	expect(not g.spacing.walkable(g.world.routes,Vector2(83,15.2)),"Where nobody else can")
	# --- A bit late and a bit early both count.
	await put(83,20.5,270)
	var before:int=m.jumps
	press("jump")
	await frames(4)
	press("jump",false)
	await until(func():return not m.standing,30)
	await until(func():return m.velocity.y<0. and m.position.y<.16,200)
	press("jump")
	await frames(20)
	expect(m.jumps==before+2,"Jumps again if asked just before landing")
	press("jump",false)
	# --- Under the landward end of the jetty is a place too. Nearer in it is too low, and further out it is solid.
	var j:Dictionary=g.world.terrain.jetties[0]
	var side:Vector2=j.out.orthogonal()
	for far in [2.2,2.5]:
		var spot:Vector2=j.foot+j.out*far+side*3.
		await put(spot.x,spot.y,0)
		var push:Vector2=-side
		g.eye.yaw=atan2(-push.x,-push.y)
		press("forward")
		var saw:=[false]
		var out:=await until(func():
			g.eye.yaw=atan2(-push.x,-push.y)
			saw[0]=saw[0] or m.beneath()
			return (m.here-spot).dot(push)>6.,900)
		expect(saw[0] and out,"Goes in under the jetty %.1f m out and comes out the other side %s"%[far,m.position])
	# --- It stays in the world whatever is pressed, and so does the camera.
	await put(89.2,22.9,262)
	var bad:={"lost":0,"under":0,"blind":0}
	var been:={}
	for i in 7200:
		if i%23==0:
			for a in ["forward","back","left","right","run"]:press(a,randf()<(.75 if a in ["forward","run"] else .22))
			press("jump",randf()<.35)
			g.eye.turn(Vector2(randf_range(-.6,.6),randf_range(-.2,.2)))
		await get_tree().physics_frame
		been[Vector2i(m.here/4.)]=true
		if not g.world.world_box.grow(41.).has_point(m.here) or not m.position.is_finite():bad.lost+=1
		if m.position.y<m.bottom()-.17:
			bad.under+=1
		var ray:=PhysicsRayQueryParameters3D.create(g.eye.at,g.cam.position,g.Solid.PLACE)
		if g.get_world_3d().direct_space_state.intersect_ray(ray):bad.blind+=1
	expect(bad.lost==0 and bad.under<30 and bad.blind<8,"Two minutes of anything at all %s, over %d places"%[bad,been.size()])
	expect(g.solid.made.size()<400,"Only what is near is solid %d"%g.solid.made.size())

func hotel():
	var m=g.monkey
	expect(g.player==null and g.people.size()>3,"%d people and nobody playing one"%g.people.size())
	# Into the thick of it, as far as it can get from there.
	var info:Array=g.config.maps[g.map_id].get("inside",[0.,5.])
	await put(info[0],info[1],90)
	var t:=Time.get_ticks_msec()
	var peak:=0
	for i in 5400:
		if i%40==0:
			for a in ["forward","left","right","run"]:press(a,randf()<(.85 if a in ["forward","run"] else .2))
			press("jump",randf()<.3)
		await get_tree().physics_frame
		peak=maxi(peak,g.people.size())
	print("INFO ",peak," people, ",snappedf((Time.get_ticks_msec()-t)/5400.,.1)," ms a step, ",g.solid.made.size()," solid things, ",g.behaviour.elapsed," s")
	expect(m.position.is_finite() and m.position.y>m.bottom()-.1,"Still somewhere sensible %s"%m.position)
	await main.start("playground")
	g=main.game
	await frames(60)
	expect(g.people.is_empty() and g.monkey.standing and g.level.title=="Playground","And off to another level")
	await main.start("hotel")
	g=main.game
	await frames(200)
	expect(g.people.size()>3,"And back")
	var doing:Array=g.people.filter(func(p):return p.job or p.moving() or p.action)
	expect(not doing.is_empty(),"%d of them are up to something"%doing.size())
