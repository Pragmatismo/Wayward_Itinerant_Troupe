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

# It has not just gone through a wall, a floor or a ceiling.
var was_:=Vector3.ZERO
var did:=""
var face:=Vector3.ZERO
func through()->bool:
	var now:Vector3=g.monkey.tricks.heart()
	var from:=was_
	was_=now
	var before:=did
	var wall:=face
	face=g.monkey.tricks.wall
	did="%s %s %s fits %s"%[g.monkey.tricks.doing,g.monkey.position,g.monkey.velocity,g.monkey.tricks.fits(g.monkey.position)]
	if from==Vector3.ZERO or from.distance_to(now)>1. or from.is_equal_approx(now):return false
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,now,g.Solid.PLACE))
	# Climbing round a corner cuts it.
	if hit and g.monkey.tricks.doing=="scramble" and g.monkey.tricks.round_corner(from,wall,now,face):return false
	if hit:print("INFO through ",from," ",now," was ",before," now ",did," ",hit.collider.get_meta_list()," ",hit.normal)
	return not hit.is_empty()

func put(x:float,z:float,facing:float):
	for a in ["forward","back","left","right","run","jump","grab","scramble"]:Input.action_release(a)
	var m=g.monkey
	m.position=g.world.ground(Vector2(x,z))+Vector3.UP*.05
	m.velocity=Vector3.ZERO
	m.rotation.y=deg_to_rad(facing)
	m.asked=0.
	m.tricks.done()
	m.tricks.last=null
	m.tricks.breath=m.tricks.BREATH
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
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 4)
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
	await tricks()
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
	var bad:={"lost":0,"under":0,"blind":0,"through":0}
	was_=Vector3.ZERO
	var been:={}
	for i in 7200:
		if i%23==0:
			for a in ["forward","back","left","right","run","grab","scramble"]:press(a,randf()<(.75 if a in ["forward","run"] else .4 if a in ["grab","scramble"] else .22))
			press("jump",randf()<.35)
			g.eye.turn(Vector2(randf_range(-.6,.6),randf_range(-.2,.2)))
		await get_tree().physics_frame
		been[Vector2i(m.here/4.)]=true
		bad.through+=int(through())
		if not g.world.world_box.grow(41.).has_point(m.here) or not m.position.is_finite():bad.lost+=1
		if m.position.y<m.bottom()-.17:
			bad.under+=1
			print("INFO under ",m.position," ",m.bottom()," ",m.tricks.doing," ",m.standing," ",m.body.clip)
		var ray:=PhysicsRayQueryParameters3D.create(g.eye.at,g.cam.position,g.Solid.PLACE)
		if g.get_world_3d().direct_space_state.intersect_ray(ray):
			bad.blind+=1
			print("INFO blind ",m.position," ",m.tricks.doing," ",g.eye.at," ",g.cam.position)
	expect(bad.lost==0 and bad.under<30 and bad.blind<8 and bad.through==0,"Two minutes of anything at all %s, over %d places"%[bad,been.size()])
	print("INFO ",m.tricks.count)
	expect(g.solid.made.size()<400,"Only what is near is solid %d"%g.solid.made.size())

# Something of this kind that is standing on this level.
func one(model:String,which:=0):
	var all:Array=g.world.objects.values().filter(func(o):return o.f.get("model","")==model)
	return all[which] if which<all.size() else null

# Off at a run, and what is held down on the way.
func charge(x:float,z:float,facing:float,holding:Array,wait:=0):
	await put(x,z,facing)
	press("forward")
	await frames(wait)
	for a in holding:press(a)

func tricks():
	var m=g.monkey
	var T=m.tricks
	# --- Up the screens behind the food, and the toilets, and onto the roof of each.
	for wall in [[92.6,36.5,90.,2.2,"food stalls"],[83.75,42.1,90.,2.65,"toilets"]]:
		await charge(wall[0],wall[1],wall[2],["scramble"])
		var ok:=await until(func():return m.standing and m.position.y>1.5,400)
		press("scramble",false)
		await frames(20)
		expect(ok and absf(m.position.y-wall[3])<.08,"Scrambles onto the roof of the %s, %.2f"%[wall[4],m.position.y])
		press("forward",false)
	expect(m.standing and m.bottom()<.1,"A ceiling holds a monkey up")
	# Not without the button, and not up everything.
	await charge(92.6,36.5,90.,["jump"])
	await frames(90)
	expect(m.position.y<.1,"Not without trying")
	expect(g.solid.holds.thing("beer_chiller")==0 and g.solid.holds.thing("resort_tree")==2 and g.solid.holds.thing("garden_bench")==1,"Glass is not for climbing and trees are")
	# --- The breath runs out on planks and not on trees.
	await charge(92.6,36.5,90.,["scramble"])
	expect(await until(func():return T.doing=="scramble",200),"Has hold of the screen")
	press("forward",false)
	expect(await until(func():return T.doing=="",400) and m.position.y<.3,"Slides down when it is out of breath")
	var tree=null
	for o in g.world.objects.values():if o.f.get("model","")=="resort_tree" and o.f.variant=="Date palm · tall":tree=o if tree==null else tree
	await charge(tree.at.x+1.6,tree.at.y,270.,["scramble"])
	expect(await until(func():return T.doing=="scramble",200),"Has hold of a palm")
	expect(await until(func():return m.position.y>3.2,500),"Goes right up it %.1f"%m.position.y)
	press("forward",false)
	await frames(240)
	expect(m.position.y>2.5 and T.doing=="scramble","And stays there")
	var high:float=m.position.y
	press("back")
	expect(await until(func():return m.position.y<high-1.,300),"Comes down backwards")
	press("back",false)
	press("jump")
	await frames(3)
	press("jump",false)
	press("scramble",false)
	expect(T.count.kick>0 and Vector2(m.velocity.x,m.velocity.z).dot(m.here-tree.at)>0.,"Jumps off it, outwards")
	# --- Over the edge of a table in one go.
	await charge(83.,17.1,180.,["scramble"],14)
	press("jump")
	expect(await until(func():return m.standing and m.position.y>.6,200),"Pulls itself onto a table %.2f"%m.position.y)
	press("forward",false)
	# --- Along things.
	for ride in [["crowd_barrier",1.11],["garden_bench",.99]]:
		var o=one(ride[0])
		var way:Vector3=o.node.global_basis.x.normalized()
		var from:Vector3=o.node.global_position-way*(3.6 if ride[0]=="garden_bench" else 2.5)+(o.node.global_basis.z*-.23 if ride[0]=="garden_bench" else Vector3.ZERO)
		await put(from.x,from.z,rad_to_deg(atan2(way.x,way.z)))
		press("forward")
		press("run")
		await until(func():return (m.position-from).dot(way)>.35,60)
		press("jump")
		var got:=await until(func():return T.doing=="rail",90)
		press("jump",false)
		await frames(3)
		expect(got and absf(m.position.y-ride[1])<.05,"Lands on the %s and sticks, %.2f"%[ride[0],m.position.y])
		var at_:Vector3=m.position
		await until(func():return T.doing!="rail",120)
		expect((m.position-at_).dot(way)>.35 and m.pace>2.5,"Runs along it and off the end %.1f"%(m.position-at_).dot(way))
	# Stop on it, look about, and step off sideways.
	var b=one("crowd_barrier")
	await put(b.at.x,b.at.y,rad_to_deg(b.node.rotation.y)+90.)
	m.position.y=1.3
	expect(await until(func():return T.doing=="rail",60),"Lands on one from above")
	await frames(60)
	expect(T.doing=="rail" and m.body.clip=="balance","Balances")
	press("left")
	expect(await until(func():return T.doing=="" and m.position.y<.2,120),"Steps off when it turns away")
	press("left",false)
	# --- Swinging.
	var rim=g.world.objects.values().filter(func(o):return o.f.get("model","")=="picnic_table" and o.f.get("state")=="Up")[0]
	await put(rim.at.x+1.8,rim.at.y,270.)
	var bar:Dictionary={}
	for h in g.solid.holds.near(rim.node.global_position+Vector3.UP*1.8,3.):if h[2].y>1.7 and not h[1].rail and bar.is_empty():bar=h[1]
	expect(not bar.is_empty(),"A parasol has something to hold")
	var mid:Vector3=(bar.a+bar.b)*.5
	var out:Vector3=(mid-rim.node.global_position)*Vector3(1,0,1)
	out=out.normalized()
	await put(mid.x+out.x*1.3,mid.z+out.z*1.3,rad_to_deg(atan2(out.x,out.z)))
	m.rotation.y=atan2(out.x,out.z)
	g.eye.setup(g)
	m.position=mid-out*.5-Vector3.UP*.5
	m.velocity=out*4.
	press("grab")
	expect(await until(func():return T.doing=="swing",30),"Catches the edge of the parasol")
	press("forward")
	var far:=[0.]
	await until(func():
		far[0]=maxf(far[0],absf(T.angle))
		return far[0]>1.1 and T.spin>3.,400)
	expect(far[0]>.9,"Gets a swing going %.2f"%far[0])
	await until(func():return T.spin>3. and T.angle>.35,240)
	var before:Vector3=m.position
	press("grab",false)
	await frames(2)
	expect(T.doing=="" and m.velocity.y>1. and m.velocity.dot(out)>2.,"Lets go and flies %s"%m.velocity)
	await until(func():return m.standing,200)
	expect((m.position-before).dot(out)>1.2,"Some way, too %.1f"%(m.position-before).dot(out))
	press("forward",false)
	press("grab",false)
	# --- Thrown at a wall, it takes the speed of it up the wall.
	await put(92.,36.5,90.)
	m.position.y=1.
	m.velocity=Vector3(5.,1.,0.)
	press("scramble")
	press("forward")
	expect(await until(func():return T.doing=="scramble",60) and T.move.y>1.9,"Lands on a wall and goes on up it %.1f"%T.move.y)
	expect(await until(func():return m.standing and m.position.y>2.1,200),"And over the top")
	for a in ["scramble","forward"]:press(a,false)
	# --- All in one go: along a table, swing from its parasol, across to the hut and up onto the roof.
	await put(81.8,40.3,90.)
	m.position.y=.9
	await frames(20)
	press("forward")
	press("run")
	await until(func():return m.position.x>82.4,60)
	press("jump")
	press("grab")
	expect(await until(func():return T.doing=="swing",60),"Jumps from the table to the edge of the parasol")
	await until(func():return T.spin>2. and T.angle>.7 and T.fwd.x>0.,300)
	press("jump",false)
	press("grab",false)
	press("scramble")
	expect(await until(func():return m.standing and m.position.y>2.5,200),"And onto the roof %s"%m.position)
	for a in ["scramble","forward","run"]:press(a,false)
	# --- A table in the way. Left goes under it and right goes over it, and neither slows it down.
	for way in ["grab","scramble"]:
		await charge(83.,18.4,180.,["run",way])
		var seen:={"low":9.,"high":0.,"slow":9.}
		await until(func():
			if m.position.z<16.1 and m.position.z>14.3:
				seen.low=minf(seen.low,m.position.y)
				seen.high=maxf(seen.high,m.position.y)
				if T.doing!="pull_up":seen.slow=minf(seen.slow,m.pace)
			return m.position.z<14.2,200)
		expect(m.position.z<14.2 and (seen.high<.45 if way=="grab" else seen.high>.7) and seen.slow>2.8,"%s a table %s"%["Under" if way=="grab" else "Over",seen])
		for a in [way,"run","forward"]:press(a,false)
	# At a walk the same button hangs on, and the other gets up from there to stand on it.
	var bars=one("workout_bars")
	var at:Vector3=bars.node.global_position
	await put(at.x,at.z+.45,180.)
	press("jump")
	press("grab")
	expect(await until(func():return T.doing=="swing",60) and not T.quick,"Hangs on to a bar")
	press("jump",false)
	await frames(200)
	expect(T.doing=="swing","And stays there")
	press("scramble")
	expect(await until(func():return T.doing=="rail",60) and m.position.y>1.7,"Gets up to stand on it %.2f"%m.position.y)
	press("grab",false)
	press("scramble",false)
	await frames(60)
	expect(T.doing=="rail","And stands there")
	# --- Along a bench, swing from the shower, and on to the back of the next bench.
	var tap=one("outdoor_shower").node.global_position
	await put(tap.x-3.8,tap.z+.5,90.)
	m.position.y=1.05
	press("forward")
	press("run")
	await until(func():return m.position.x>tap.x-2.25,90)
	press("jump")
	press("grab")
	expect(await until(func():return T.quick,90),"Swings from the shower")
	expect(await until(func():return T.doing=="",60) and m.pace>5. and m.velocity.y>1.,"And lets go by itself, faster than it came %.1f"%m.pace)
	expect(await until(func():return T.doing=="rail",120) and m.position.x>tap.x+2.4,"Lands on the next bench %s"%m.position)
	for a in ["jump","grab","forward","run"]:press(a,false)
	# --- Sunglasses.
	var shades=one("sunglasses")
	expect(shades!=null and m.body.worn.is_empty(),"There is a pair of sunglasses")
	if shades:
		await put(shades.at.x-.25,shades.at.y,90.)
		m.position.y=.9
		await until(func():return not m.body.worn.is_empty(),30)
		expect(m.body.worn.has("sunglasses") and one("sunglasses")==null,"Helps itself to them")
		expect(await until(func():return m.body.clip=="shades_on",200),"Puts them on")
		expect(await until(func():return not m.body.unsettled(),90),"Properly")
		expect(await until(func():return m.body.clip=="cool",500),"And looks pleased about it")
	# --- Not through a wall to something on the other side.
	await put(84.2,40.2,90.)
	m.position.y=1.4
	await frames(1)
	expect(not T.clear(Vector3(84.76,2.1,40.2)),"Nothing is in reach through a wall")

func hotel():
	var m=g.monkey
	expect(g.player==null and g.people.size()>3,"%d people and nobody playing one"%g.people.size())
	# Into the thick of it, as far as it can get from there.
	var info:Array=g.config.maps[g.map_id].get("inside",[0.,5.])
	await put(info[0],info[1],90)
	var t:=Time.get_ticks_msec()
	var peak:=0
	var holes:=0
	was_=Vector3.ZERO
	for i in 5400:
		if i%40==0:
			for a in ["forward","left","right","run","grab","scramble"]:press(a,randf()<(.85 if a in ["forward","run"] else .35 if a in ["grab","scramble"] else .2))
			press("jump",randf()<.3)
		await get_tree().physics_frame
		peak=maxi(peak,g.people.size())
		holes+=int(through())
	print("INFO ",peak," people, ",snappedf((Time.get_ticks_msec()-t)/5400.,.1)," ms a step, ",g.solid.made.size()," solid things, ",g.behaviour.elapsed," s")
	expect(holes==0,"Not through walls or ceilings, %d"%holes)
	expect(m.position.is_finite() and m.position.y>m.bottom()-.1,"Still somewhere sensible %s"%m.position)
	for a in ["forward","left","right","run","jump","grab","scramble"]:press(a,false)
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
