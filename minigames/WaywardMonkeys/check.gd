extends Node
## Headless tests.  godot --headless --path minigames/WaywardMonkeys --fixed-fps 60 -- --check
## With --level=hotel it leaves the monkey loose in the hotel for a while instead, and with
## --level=nets it goes where it is not wanted. --party=title goes to every party there is, and
## --stage=3 checks that what is on the third list can be found, and that taking it home counts.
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
	# It is not the monkey that decides where a net goes.
	if g.monkey.scare.stage in ["netted","held","thrown"]:return false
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

# Where it lives, wherever that is.
func put_home(facing:float):
	var h:Vector3=g.home()
	await put(h.x,h.z,facing)
	g.monkey.position=h+Vector3.UP*.05
	g.monkey.velocity=Vector3.ZERO
	await frames(4)

func press(a:String,on:=true):
	if on:Input.action_press(a)
	else:Input.action_release(a)
	if a=="jump":
		if on:g.monkey.ask()
		else:g.monkey.let_go()

func run(m):
	main=m
	g=m.game
	if g.menu:g.menu.hint.hide()
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 4)
	var map:String=g.config.maps[g.map_id].path
	var whole:=FileAccess.get_md5(map)
	if g.level.has("scene"):await masquerade()
	elif g.stage:await errand()
	elif g.level.has("visitors"):await folks()
	elif not g.level.get("guests",true):await nets()
	elif g.level.get("people",true):
		# Before the other, which ends up somewhere else.
		if g.level.get("hire",[]).any(func(h):return h.job=="butler"):await preload("res://manor_check.gd").new().test(self)
		if g.world.objects.values().any(func(o):return o.f.model=="mall_roof"):await preload("res://mall_check.gd").new().busy(self)
		if g.world.objects.values().any(func(o):return o.f.model=="loose_box"):await preload("res://farm_check.gd").new().busy(self)
		if g.world.objects.values().any(func(o):return o.f.model=="river_tree"):await preload("res://river_check.gd").new().busy(self)
		await preload("res://jig_check.gd").new().test(self)
		await hotel()
	elif g.world.objects.values().any(func(o):return o.f.model=="river_tree"):await preload("res://river_check.gd").new().test(self)
	elif g.world.objects.values().any(func(o):return o.f.model=="quay_wall"):await preload("res://port_check.gd").new().test(self)
	elif g.world.objects.values().any(func(o):return o.f.model=="marquee"):await preload("res://garden_check.gd").new().test(self)
	elif g.world.objects.values().any(func(o):return o.f.model=="mall_roof"):await preload("res://mall_check.gd").new().test(self)
	elif g.world.objects.values().any(func(o):return o.f.model=="loose_box"):await preload("res://farm_check.gd").new().test(self)
	else:await playground()
	expect(FileAccess.get_md5(map)==whole,"The map is as it was")
	print("Monkey failures ",failed)
	get_tree().quit(int(failed>0))

func playground():
	var m=g.monkey
	expect(g.people.is_empty() and g.player==null,"Nobody here")
	# The cat has its turn later.
	g.animals.quarry=[]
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
	await cat()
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

# The cat, sitting there, and the monkey this far off to one side of it.
func meet(at_:Vector2,off:Vector2):
	var c=g.animals.list.filter(func(a):return a.kind=="cat")[0]
	g.animals.quarry=[]
	c.hunt.stop(0.)
	c.clear()
	var at:Vector2=g.world.routes.safe(at_)
	c.global_position=g.world.ground(at)
	c.alarm=0.
	c.body.play("sit")
	c.rest("sit",90.)
	var q:Vector2=g.world.routes.safe(at+off)
	var way:=at-q
	g.monkey.scare.relax()
	g.monkey.scare.spare=0.
	await put(q.x,q.y,rad_to_deg(atan2(way.x,way.y)))
	g.animals.quarry=[g.monkey]
	return c

func cat():
	var m=g.monkey
	var S=m.scare
	var c=g.animals.list.filter(func(a):return a.kind=="cat")
	if not expect(c.size()==1 and c[0].hunt!=null,"There is a cat"):return
	c=c[0]
	var H=c.hunt
	var was:Dictionary=H.d
	# On its own patch it is fiercer than it is anywhere else.
	expect(H.own(c.home.at+Vector2(5,0)) and not H.own(c.home.at+Vector2(12,0)) and H.fierce.hiss>H.mild.hiss and H.mild.hiss==c.def.hunts.hiss,"A patch of its own round the basket")
	var tempers:=[H.mild,H.fierce]
	H.d=was.duplicate()
	H.d.eager=0.
	H.mild=H.d
	H.fierce={}
	# --- Too near.
	H.d.chase=0
	await meet(Vector2(78,21),Vector2(5,0))
	await frames(60)
	expect(H.doing=="" and S.stage=="","Nothing happens at a distance")
	press("forward")
	expect(await until(func():return S.stage=="fright",300) and H.doing=="hiss" and m.here.distance_to(c.here)<=H.d.hiss+.1,"Hisses at %.1f m"%m.here.distance_to(c.here))
	press("forward",false)
	expect(await until(func():return S.stage=="bolt",60),"Off it goes, by itself")
	var fast:=[0.]
	expect(await until(func():
		fast[0]=maxf(fast[0],m.pace)
		return S.stage=="",420),"Until it is over")
	expect(m.here.distance_to(c.here)>H.d.safe*.95 or S.up_high(c),"A safe distance away, %.1f"%m.here.distance_to(c.here))
	expect(fast[0]>m.RUN*1.25,"Faster than it can usually run, %.1f"%fast[0])
	expect(not S.hold_on or m.tricks.doing=="scramble","And you have it back")
	# --- You have some say in it.
	var ends:=[]
	for turn in ["left","right"]:
		seed(9)
		await meet(Vector2(78,21),Vector2(4,0))
		press("forward")
		await until(func():return S.stage=="bolt",300)
		press("forward",false)
		press(turn)
		var from:Vector2=m.here
		await frames(40)
		ends.append(m.here-from)
		press(turn,false)
	expect(ends[0].distance_to(ends[1])>.8,"It can be steered, %.1f m between them"%ends[0].distance_to(ends[1]))
	# --- Caught.
	H.d.chase=100
	H.d.aim=0.
	var dashed:int=H.count.dash
	var caught:=false
	for i in 6:
		await meet(Vector2(80,12) if i%2 else Vector2(78,21),Vector2(4,1.5))
		if m.body.loads.is_empty():
			m.body.carry({"asset":"sunglasses","variant":g.World.Cat.entries.sunglasses.variants.keys()[0],"state":"Default"})
			m.loot.order.append("eyes")
		press("forward")
		await until(func():return S.stage!="",300)
		press("forward",false)
		if await until(func():return S.stage=="tumble" or S.stage=="",500) and S.stage=="tumble":
			caught=true
			break
	expect(H.count.dash>dashed and H.count.pounce>0,"Dashes and pounces")
	if expect(caught,"Lands on it in the end"):
		expect(m.body.loads.is_empty(),"Off come the sunglasses")
		expect(H.doing=="won","The cat is pleased")
		await frames(70)
		var there=one("sunglasses")
		expect(there!=null and there.at.distance_to(m.here)<4.,"They are on the ground %s, it is at %s and %s"%[there.at if there else null,m.here,S.stage])
		expect(await until(func():return S.stage=="",700),"And it gets away")
		expect(await until(func():return H.doing=="",900) and c.now.get("do","")!="hunt","The cat goes back to being a cat")
	# --- Up a tree.
	H.d.chase=100
	var tree=null
	for o in g.world.objects.values():if o.f.get("model","")=="resort_tree" and o.f.variant=="Date palm · tall":tree=o if tree==null else tree
	await meet(tree.at+Vector2(4.4,0),Vector2(-1.9,0))
	await until(func():return S.stage=="bolt",60)
	var up:=await until(func():
		var to:Vector2=(tree.at-m.here).normalized().rotated(g.eye.yaw)
		for a in ["forward","back","left","right"]:press(a,false)
		if to.y<-.4:press("forward")
		elif to.y>.4:press("back")
		if to.x<-.4:press("left")
		elif to.x>.4:press("right")
		return m.tricks.doing=="scramble" or S.stage in ["","tumble"],300)
	for a in ["forward","back","left","right"]:press(a,false)
	if expect(up and m.tricks.doing=="scramble","Straight up a tree"):
		expect(await until(func():return S.stage=="",400) and S.up_high(c),"Safe up there, %.1f"%m.position.y)
		await frames(90)
		expect(m.tricks.doing=="scramble" and m.position.y>1.3,"And holds on without being told")
		press("jump")
		await frames(4)
		press("jump",false)
		expect(m.tricks.doing!="scramble","Until you jump off")
	# --- Creeping up. It keeps still when it is looked at.
	H.d.eager=99.
	await meet(Vector2(78,21),Vector2(6.5,0))
	expect(await until(func():return H.doing=="stalk",60),"Takes an interest")
	var from:Vector2=c.here
	await frames(60)
	expect(c.here.distance_to(from)<.05 and c.body.clip=="lurk","Not moving. Not a cat")
	g.eye.yaw+=PI
	g.eye.told=0.
	expect(await until(func():
		g.eye.told=0.
		return c.here.distance_to(from)>.8,400),"Closer when you look away")
	expect(await until(func():
		g.eye.told=0.
		return H.doing=="wiggle",900),"Gets ready")
	expect(await until(func():return H.doing=="dash",120) and S.stage!="","And here it comes")
	# --- Past it while it is asleep.
	H.d.eager=0.
	await meet(Vector2(78,21),Vector2(1.8,0))
	expect(await until(func():return S.stage!="",60),"Awake, this is too near")
	g.animals.quarry=[]
	H.stop(0.)
	S.relax()
	c.clear()
	c.body.play("sleep")
	c.rest("sleep",90.)
	await frames(20)
	g.animals.quarry=[m]
	m.velocity=Vector3.ZERO
	m.position=g.world.ground(c.here+Vector2(1.4,0))
	await frames(60)
	expect(H.doing=="" and S.stage=="","Asleep, it is not")
	# --- And a lot of it, with somebody hitting every button.
	H.d=was
	H.mild=tempers[0]
	H.fierce=tempers[1]
	var bad:={"under":0,"through":0,"long":0,"off":0}
	for i in 24:
		await meet([Vector2(86,30),Vector2(80,12),Vector2(76,29),Vector2(84,43),Vector2(78,21),Vector2(95,20)][i%6],Vector2.RIGHT.rotated(randf()*TAU)*randf_range(1.,3.))
		was_=Vector3.ZERO
		var t:=0
		for k in 420:
			if k%20==0:for a in ["forward","back","left","right","run","grab","scramble"]:press(a,randf()<.3)
			if k%47==0:m.ask()
			await get_tree().physics_frame
			bad.through+=int(through())
			bad.under+=int(m.position.y<m.bottom()-.17)
			t+=int(S.stage!="")
			var sink:float=c.global_position.y-g.world.ground(c.here).y
			bad.off+=int(sink<-.12 or not c.global_position.is_finite())
		bad.long+=int(t>=419)
	expect(bad.through==0 and bad.under<12 and bad.off==0 and bad.long<4,"Holds together %s"%bad)
	print("INFO cat ",H.count," ",S.count)
	for a in ["forward","back","left","right","run","grab","scramble","jump"]:press(a,false)
	g.animals.quarry=[]
	H.stop(0.)
	S.relax()
	await frames(5)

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
	expect(shades!=null and m.body.loads.is_empty(),"There is a pair of sunglasses")
	if shades:
		await put(shades.at.x-.25,shades.at.y,90.)
		m.position.y=.9
		await frames(8)
		press_take()
		expect(m.body.loads.has("eyes") and one("sunglasses")==null,"Helps itself to them")
		expect(await until(func():return m.body.clip=="shades_on",200),"Puts them on")
		expect(await until(func():return not m.body.unsettled(),90),"Properly")
		expect(await until(func():return m.body.clip=="cool",500),"And looks pleased about it")
	# --- Not through a wall to something on the other side.
	await put(84.2,40.2,90.)
	m.position.y=1.4
	await frames(1)
	expect(not T.clear(Vector3(84.76,2.1,40.2)),"Nothing is in reach through a wall")

# Everybody back to what they were doing.
func calm():
	await until(func():return g.posse.winner==null,600)
	await put(89.2,22.9,262)
	await until(func():return g.posse.keepers.values().all(func(k):return not k.busy()),1800)
	for k in g.posse.keepers.values():
		k.bored=-INF
		k.doubt=0.
	g.posse.heard.clear()
	g.monkey.scare.lucky=0.

func who(rule:String):
	for k in g.posse.keepers.values():if k.rule==rule:return k
	return null

# Somebody to try things out on, standing still in the open with nothing on their mind.
func dummy(at:Vector2,like:="ignore"):
	for k in g.folk.busy.values():if k.busy():k.hand_back()
	var p=null
	for q in g.people:if q.mind and not q.mind.has("shift") and q.visible and (p==null or q.identity.name<p.identity.name):p=q
	if p.job:p.job.finish()
	if p.chat!=null:p.chat.leave(p)
	p.mind.plan.clear()
	p.mind.needs.clear()
	p.halt()
	p.action={}
	p.position=g.world.ground(at)
	p.rotation.y=0.
	p.cooldown=60.
	g.folk.nature_[p.identity.name]=like
	g.folk.calm[p]=INF
	return p

func aside(but):
	# Everybody else well out of the way.
	var i:=0
	for q in g.people:
		if q==but or not q.mind:continue
		if q.job:q.job.finish()
		q.halt()
		q.position=g.world.ground(g.world.routes.safe(Vector2(100.,8.+i*1.6)))
		q.cooldown=60.
		g.folk.calm[q]=INF
		i+=1

func folks():
	var m=g.monkey
	var F=g.folk
	var L=m.loot
	var T=m.tricks
	g.animals.quarry=[]
	await frames(90)
	expect(g.people.size()>=8,"%d people about"%g.people.size())
	# Nobody with a net until the end.
	g.posse.wait=INF
	g.posse.keepers.clear()
	# --- Everything small has a way of being carried, and comes off again.
	var ways:={}
	for id in g.World.Props.assets:
		var kit:Dictionary=g.World.Cat.entries.get(id,{})
		if not kit.has("variants"):continue
		var what:={"asset":id,"variant":kit.variants.keys()[0],"state":""}
		var w:Dictionary=L.Creature.way(what)
		if w.is_empty():continue
		ways[w.slot]=ways.get(w.slot,0)+1
		if m.body.carry(what)!=w.slot or m.body.let_go(w.slot).get("asset","")!=id:expect(false,"Carries a "+id)
	expect(ways.get("mouth",0)>50 and ["eyes","head","neck","back","arm","tail","wrist"].all(func(s):return ways.has(s)),"Somewhere to put %s"%ways)
	for id in g.World.Cat.entries:if L.Creature.book().things.has(id) and L.Creature.book().things[id].has("plays"):expect(m.body.has_clip(L.Creature.book().things[id].plays),"Knows what to do with a "+id)
	expect(L.Creature.minded("lipstick")>.8 and L.Creature.minded("tail_comb")>.8 and L.Creature.minded("sunglasses")>.8 and L.Creature.minded("croissant")<.1,"People want their lipstick back more than their croissant")
	# --- Up somebody, on to their shoulders and off again.
	var spot:=Vector2(90.,14.)
	var p=dummy(spot)
	aside(p)
	await charge(spot.x+2.6,spot.y,270.,["run","scramble"])
	expect(await until(func():return T.doing=="person",90),"Runs up somebody %s"%m.position)
	expect(await until(func():return m.people.riding,90),"On to their shoulders")
	expect(F.busy.has(p) and p.driver!=null,"Who has noticed")
	await frames(12)
	expect(m.position.y>.9,"Up there %.2f"%m.position.y)
	press("jump")
	var top:=[0.]
	await until(func():
		top[0]=maxf(top[0],m.position.y)
		return m.standing,150)
	expect(top[0]>2.3 and m.people.count.spring==1,"Springs %.2f high"%top[0])
	expect(m.here.distance_to(spot)>1.8 and m.pace>3.5,"Lands running, %.1f away at %.1f"%[m.here.distance_to(spot),m.pace])
	for a in ["jump","forward","run","scramble"]:press(a,false)
	expect(await until(func():return p.driver==null,300),"They get over it")
	# --- Between somebody's legs.
	p=dummy(spot)
	await charge(spot.x+2.6,spot.y,270.,["run","grab"])
	expect(await until(func():return T.doing=="legs",90),"Between their legs")
	expect(await until(func():return T.doing=="",60) and m.here.x<spot.x-.4 and m.pace>4.5,"And out the other side at %.1f"%m.pace)
	for a in ["forward","run","grab"]:press(a,false)
	await until(func():return p.driver==null,200)
	# --- Helping itself.
	var table:=Vector2(87.,18.)
	await put(table.x,table.y,270)
	var c=L.place({"asset":"croissant","variant":"Butter","state":"Default"},g.world.ground(table+Vector2(-.35,0)))
	g.solid.follow(m.here,1.,true)
	await frames(10)
	expect(L.near.get("what",{}).get("asset","")=="croissant" and L.tag.visible,"Sees a croissant")
	press_take()
	expect(m.body.loads.has("mouth") and L.order==["mouth"] and not g.world.objects.has(c.f.id),"And has it in its mouth")
	await frames(20)
	expect(m.body.loads.mouth.node.global_position.distance_to(m.body.joint("head"))<.12,"Really in it")
	press("forward")
	press("run")
	await frames(40)
	expect(m.pace>4.4,"It does not slow it down")
	press("run",false)
	press("forward",false)
	await put(L.nest.x,L.nest.y,262)
	expect(await until(func():return L.count.home==1 and L.hoard.size()==1,240) and not L.has(),"Home with it")
	# --- Somebody's glasses, off their nose.
	var had:Array=[]
	for q in g.people:if q.mind and not q.mind.has("shift") and not L.on(q).filter(func(r):return r.kind=="worn").is_empty():had.append(q)
	if had:
		p=had[0]
		var who_=dummy(Vector2(100,30))
		who_.cooldown=1.
		p.halt()
		if p.job:p.job.finish()
		p.position=g.world.ground(spot)
		p.cooldown=60.
		F.calm[p]=INF
		var row:Dictionary=L.on(p).filter(func(r):return r.kind=="worn")[0]
		await put(spot.x+2.,spot.y,270)
		L.take(row)
		# Most would have minded.
		if not F.busy.has(p) or F.busy[p].kind!="robbed":F.hand(p,"robbed",{"what":L.holding()[0]})
		expect(L.on(p).filter(func(r):return r.kind=="worn" and r.what.slot==row.what.slot).is_empty() and L.holding().size()==1,"Takes %s straight off somebody"%row.what.asset)
		expect(await until(func():return F.busy.has(p) and F.busy[p].kind=="robbed",60),"They mind")
		expect(await until(func():return p.here.distance_to(spot)>.4,300),"And come after it")
		L.give_all_back()
		await frames(3)
		expect(not L.on(p).filter(func(r):return r.kind=="worn").is_empty(),"On again")
		await until(func():return p.driver==null,900)
	# --- Never stuck for long, whatever it has got itself into.
	var sofa_=one("sofa_modular")
	if sofa_:
		for dug in [.10,.25]:
			await put(sofa_.at.x,sofa_.at.y,0)
			m.position=g.world.ground(sofa_.at)+Vector3.UP*dug
			m.anchor=m.position
			if T.fits(m.position):continue
			var before:int=m.freed
			press("forward")
			await until(func():return T.fits(m.position),150)
			press("forward",false)
			expect(T.fits(m.position) and m.freed>=before,"Gets out of the middle of a sofa")
	await put(66.,20.6,180)
	var not_yet:int=m.freed
	press("forward")
	await frames(240)
	press("forward",false)
	expect(m.freed==not_yet,"Leaning on something is not being stuck")
	# --- Long legs: faster and faster in a straight line, no good at corners, and out of puff in the end.
	p=dummy(spot)
	aside(p)
	var racer=F.Guest.new()
	racer.setup(g.posse,p,{"run":3.8,"sprint":6.,"gathers":1.,"wind":3.,"turns":3.},"guest")
	racer.folk=F
	racer.speed=4.
	var onward:Vector2=racer.ahead()
	for i in 80:racer.stretch(onward,3.8,1./60.)
	expect(racer.stretch(onward,3.8,1./60.)>m.RUN+.8,"Faster than a monkey, given a clear run")
	for i in 20:racer.stretch(onward.rotated(1.2),3.8,1./60.)
	expect(racer.stretch(onward.rotated(1.2),3.8,1./60.)<m.RUN,"Not round a corner")
	for i in 420:racer.stretch(onward,3.8,1./60.)
	expect(racer.wind<=.4,"And not for ever")
	# --- Every hat there is, off somebody's head and on to its own.
	p=dummy(spot)
	aside(p)
	await until(func():return p.driver==null,300)
	var bare_:Dictionary=p.outfit
	for hat in g.outfits.outer_pool.head:
		var look:Dictionary=bare_.duplicate()
		look.outer=look.get("outer",{}).duplicate()
		look.outer.head=[hat,0]
		g.outfits.dress(p,look)
		var row:Array=L.on(p).filter(func(r):return r.kind=="worn" and r.what.slot=="head")
		if not expect(row.size()==1,"%s can be had"%hat.name):continue
		var worn:Dictionary=row[0].what
		g.animals.hats.undress(p,worn)
		expect(m.body.carry(worn)=="head" and not p.outfit.outer.has("head"),"%s goes on its head"%hat.name)
		L.order.append("head")
		L.give_all_back()
		expect(p.outfit.outer.head==look.outer.head,"%s goes back"%hat.name)
	g.outfits.dress(p,bare_)
	# --- They do not get changed because there is a monkey on them.
	p=dummy(spot)
	aside(p)
	var suit:Dictionary=g.outfits.bought("swimming",p.identity.name,p.identity.model)
	if expect(not suit.is_empty(),"Something to swim in"):
		if not p.before_swim:p.before_swim=p.outfit
		g.outfits.dress(p,suit)
		var trunks:Dictionary=p.outfit
		await up_somebody(p,spot)
		await frames(30)
		expect(p.outfit==trunks,"Still in their swimsuit")
		await off_somebody(p)
		g.behaviour.change_back(p,true)
	# --- Give them a moment, and then they do something about it.
	for sort in ["shoo","grab"]:
		p=dummy(spot,sort)
		aside(p)
		if not expect(await up_somebody(p,spot),"Up somebody who is more of a "+sort):continue
		var pushed:int=F.count.pushed
		m.scare.lucky=0.
		expect(await until(func():return m.people.riding,90),"On top")
		await frames(35)
		expect(T.doing=="person","There is time to take something")
		if sort=="shoo":
			expect(await until(func():return F.count.pushed>pushed,300),"Then they throw it off")
			expect(await until(func():return m.standing and m.scare.stage=="",240) and m.here.distance_to(p.here)>1.2,"And it lands %.1f away"%m.here.distance_to(p.here))
		else:
			expect(await until(func():return F.busy.has(p) and F.busy[p].doing=="march",300) and m.scare.stage=="held","Or lift it down and carry it off")
			expect(not F.busy.has(p) or F.busy[p].window.is_empty(),"Not to a window, out here")
			await until(func():return m.scare.stage=="" and p.driver==null,900)
			expect(not g.world.daylight.sheltered(m.position),"It stays out of doors")
		await off_somebody(p)
	# --- Their glasses, while up there, and away.
	p=dummy(spot,"shoo")
	var bare_was:Dictionary=p.outfit
	var specs:Dictionary=bare_was.duplicate()
	specs.extras=specs.get("extras",{}).duplicate()
	specs.extras.face=g.outfits.jewel_ids.sun_aviator
	g.outfits.dress(p,specs)
	if expect(await up_somebody(p,spot) and await until(func():return m.people.riding,90),"Up somebody in sunglasses"):
		var row:Array=L.on(p).filter(func(r):return r.what.slot=="face")
		if expect(row.size()==1,"They are right there"):
			L.take(row[0])
			F.hand(p,"robbed",{"what":L.holding()[-1]})
			expect(F.busy[p].doing=="climbed","One thing at a time")
			m.scare.lucky=3.
			press("jump")
			await until(func():return T.doing!="person",20)
			for a in ["jump","forward","run","scramble"]:press(a,false)
			expect(await until(func():return F.busy.has(p) and F.busy[p].kind=="robbed",60),"And now they want them back")
			L.give_all_back()
	await off_somebody(p)
	g.outfits.dress(p,bare_was)
	# --- Stop, thief.
	p=dummy(spot)
	aside(p)
	var pals:Array=g.people.filter(func(q):return q!=p and q.mind and not q.mind.has("shift")).slice(0,4)
	for i in pals.size():
		pals[i].position=g.world.ground(spot+Vector2(2.5,0).rotated(i*TAU/4.+.4))
		if pals[i].job:pals[i].job.finish()
		F.nature_[pals[i].identity.name]="grab"
	await put(spot.x+.8,spot.y,270)
	m.scare.lucky=5.
	var helped:int=F.count.helped
	for go in 6:
		if F.count.helped==helped:F.rally(p,{"asset":"mobile_phone","variant":""},1.)
	expect(F.count.helped>helped,"Others join in, %d"%(F.count.helped-helped))
	helped=F.count.helped
	F.rally(p,{"asset":"croissant","variant":""},.06)
	expect(F.count.helped==helped,"Nobody runs after a croissant")
	for q in pals:
		if F.busy.has(q):F.busy[q].hand_back()
		F.nature_.erase(q.identity.name)
	# --- Up on a table is not out of reach.
	var table_=one("restaurant_table_4")
	if table_:
		p=dummy(table_.at+Vector2(0,1.9),"grab")
		aside(p)
		await put(table_.at.x,table_.at.y,0)
		m.position=g.world.ground(table_.at)+Vector3.UP*.85
		m.scare.lucky=0.
		await frames(30)
		expect(m.position.y>.6,"Up on the table %.2f"%m.position.y)
		F.hand(p,"grab")
		expect(await until(func():return m.scare.stage=="held",420),"Reaches right across it, %s"%[F.count])
		await until(func():return p.driver==null and m.scare.stage=="",1500)
	# --- Just outside a door is outside.
	for q in g.world.doors:
		var inside:int=g.airing.side(q) if q.has("panels") else 0
		if inside==0:continue
		var out_:Vector3=q.frame.to_global(Vector3(0,0,-inside*.8))
		var from_:=Vector2(out_.x,out_.z)
		if not g.spacing.walkable(g.world.routes,from_):continue
		p=dummy(from_,"grab")
		aside(p)
		await frames(3)
		var k_=F.Guest.new()
		k_.setup(g.posse,p,{"run":3.},"guest")
		k_.folk=F
		await put(from_.x,from_.y,0)
		expect(k_.open_air(),"Out of doors by a door")
		k_.out()
		expect(k_.window.is_empty() and not g.world.daylight.sheltered(g.world.ground(k_.spot+Vector2(k_.way.x,k_.way.z)*1.5)+Vector3.UP*.5),"And that is where it stays")
	# --- Out of the window.
	p=dummy(Vector2(65.6,22.4),"grab")
	aside(p)
	await put(66.4,22.6,270)
	m.scare.lucky=0.
	F.hand(p,"grab")
	expect(await until(func():return m.scare.stage=="held",400),"Somebody picks it up: %s %s, %.2f away, %s"%[F.busy[p].doing if F.busy.has(p) else "not busy",F.count,p.here.distance_to(m.here),m.here])
	var k=F.busy.get(p)
	if k:
		expect(not k.window.is_empty(),"They look for a window")
		expect(await until(func():return m.scare.stage=="thrown",900),"And see it out")
		expect(await until(func():return m.scare.stage=="" and (m.standing or T.doing=="rail"),300) and (m.here.x<62. or m.here.y>27.),"It lands outside %s %s %s %s"%[m.position,m.scare.stage,T.doing,m.standing])
	await until(func():return p.driver==null,300)
	# Unless it wriggles.
	p=dummy(Vector2(65.6,22.4),"grab")
	await put(66.4,22.6,270)
	m.scare.lucky=0.
	F.hand(p,"grab")
	if expect(await until(func():return m.scare.stage=="held",400),"Picks it up again"):
		for i in 9:
			m.ask()
			await frames(5)
		expect(m.scare.stage!="held" and F.count.wriggled==1,"It can wriggle free")
	await until(func():return p.driver==null,300)
	# --- Out of sight.
	var cab=one("arcade_redline")
	await put(cab.at.x,cab.at.y-1.,0)
	m.position=Vector3(cab.at.x,cab.node.mesh.get_aabb().end.y+.1,cab.at.y)
	m.scare.lucky=0.
	await frames(40)
	p=dummy(Vector2(cab.at.x,cab.at.y-3.))
	expect(m.position.y>1.3 and F.hidden(),"Up on a machine, nobody thinks to look %.1f"%m.position.y)
	var up_there:float=F.sight(p)
	await put(cab.at.x,cab.at.y-1.2,180)
	expect(F.sight(p)>up_there*5.,"On the floor they do, %.2f and %.2f"%[up_there,F.sight(p)])
	# --- And two minutes of anything at all.
	F.calm.clear()
	F.nature_.clear()
	for q in g.people:q.cooldown=1.
	g.posse.wait=0.
	# --- Somebody with a net, with a monkey on their head.
	await frames(20)
	if not g.posse.keepers.is_empty():
		var who_net=g.posse.keepers.keys()[0]
		var net_=g.posse.keepers[who_net]
		for q in g.people:F.calm[q]=INF
		net_.bored=INF
		if net_.busy():net_.hand_back()
		if who_net.job:who_net.job.finish()
		who_net.halt()
		who_net.cooldown=60.
		# People do wander off.
		for go in 4:
			who_net.halt()
			who_net.position=g.world.ground(spot)
			await put(spot.x+.7,spot.y,270)
			m.scare.lucky=.5
			press("forward")
			press("scramble")
			if await until(func():return T.doing=="person",60):break
		expect(T.doing=="person","Up somebody with a net")
		expect(await until(func():return net_.doing=="mounted",30),"They drop everything")
		expect(await until(func():return T.doing!="person",300),"And shake it off")
		press("forward",false)
		press("scramble",false)
		# Right at their feet.
		for go in 3:
			await until(func():return m.standing and m.scare.stage=="",200)
			if net_.busy():net_.hand_back()
			who_net.position=g.world.ground(spot)
			who_net.rotation.y=PI*.5
			await put(spot.x+.38,spot.y,90)
			m.scare.lucky=0.
			g.posse.asked_for=g.behaviour.elapsed+30.
			net_.alert()
			if await until(func():return m.scare.stage=="netted",260):break
		expect(m.scare.stage=="netted","Not even under their feet, %s %s"%[net_.count,net_.swing])
		await until(func():return g.posse.winner==null and m.scare.stage=="",900)
	was_=Vector3.ZERO
	var holes:=0
	for i in 7200:
		if i%600==0 and g.posse.winner==null and m.scare.stage=="":
			var q:Vector2=[Vector2(66,12),Vector2(71.5,20),Vector2(77,14),Vector2(77,22),Vector2(78,30),Vector2(66,22)][i/600%6]
			m.position=g.world.ground(q)+Vector3.UP*.05
			T.done()
			g.solid.follow(m.here,1.,true)
			was_=Vector3.ZERO
		if i%40==0:
			for a in ["forward","left","right","run","grab","scramble"]:press(a,randf()<(.85 if a in ["forward","run"] else .35 if a in ["grab","scramble"] else .2))
			press("jump",randf()<.3)
			if randf()<.5:press_take()
		await get_tree().physics_frame
		holes+=int(through())
	for a in ["forward","left","right","run","jump","grab","scramble"]:press(a,false)
	expect(holes==0,"Not through walls or ceilings, %d"%holes)
	print("INFO folk ",F.count," ",m.people.count," ",L.count," ",m.scare.count," nets ",g.posse.count)
	expect(F.count.noticed>0,"People noticed")
	expect(L.order.size()==m.body.loads.size(),"It knows what it has")

# Up the back of somebody who is stood at a spot.
func up_somebody(p,at:Vector2)->bool:
	for a in ["jump","forward","run","scramble"]:press(a,false)
	g.monkey.scare.lucky=1.
	await charge(at.x+2.2,at.y,270.,["run","scramble"])
	return await until(func():return g.monkey.tricks.doing=="person" and g.monkey.people.who==p,90)

func off_somebody(p):
	for a in ["jump","forward","run","scramble"]:press(a,false)
	if g.monkey.tricks.doing:g.monkey.tricks.done()
	if g.folk.busy.has(p):g.folk.busy[p].hand_back()
	await until(func():return p.driver==null and g.monkey.scare.stage=="",300)

func press_take():
	g.monkey.loot.press()
	g.monkey.loot.release()

func nets():
	var m=g.monkey
	var posse=g.posse
	g.animals.quarry=[]
	await frames(120)
	var kinds:Array=posse.keepers.values().map(func(k):return k.rule)
	kinds.sort()
	expect(kinds==["chef","maintenance","waiter","waiter"],"Everybody the level asks for %s"%[kinds])
	expect(posse.rooms.chef.size()==1 and posse.inside("chef",Vector2(68,16)) and not posse.inside("chef",Vector2(68,24)) and posse.inside("waiter",Vector2(68,24)),"Each has a room, found by what is in it")
	# --- Windows. Shut, it is a wall. Open, it is a way in.
	var win=null
	for d in g.world.openings:if d.has("panes") and d.frame.position.distance_to(Vector3(72,d.frame.position.y,14))<.1:win=d
	expect(win!=null and g.airing.side(win)!=0,"There is a window, and it knows which side is out")
	for open in [false,true]:
		await calm()
		g.airing.fresh.erase(win.id)
		g.world.toggle(win,open)
		await frames(90)
		expect(is_equal_approx(win.amount,float(open)),"It %s"%("opens" if open else "shuts"))
		await charge(75.8,14.,270.,["run"])
		await until(func():return m.here.x<73.9,120)
		press("jump")
		await until(func():return m.here.x<71.2,70)
		expect((m.here.x<71.4)==open,"A jump at %s window gets to %.1f"%["an open" if open else "a shut",m.here.x])
		for a in ["jump","forward","run"]:press(a,false)
	# --- In the kitchen, and out again.
	var chef=who("chef")
	await calm()
	expect(chef.p.mind.has("shift") and chef.p.orders=="Explore" and chef.p.driver==null,"The chef is just a chef")
	await put(71.2,18.2,90)
	expect(chef.busy() and chef.p.driver==chef,"Until there is a monkey in the kitchen")
	expect(await until(func():return chef.bag!=null,120),"And out comes a net")
	await put(77.,18.2,90)
	expect(await until(func():return chef.doing=="stay_out",200),"Out of the kitchen is far enough %s"%chef.doing)
	expect(posse.inside("chef",chef.p.here,1.2),"And they do not follow %s"%chef.p.here)
	await put(89.2,22.9,262)
	expect(await until(func():return not chef.busy(),600) and chef.bag==null and chef.p.driver==null and chef.p.orders=="Explore","Then it never happened")
	expect(await until(func():return chef.p.job or chef.p.moving() or chef.p.action,1500),"And there is dinner to get on with")
	# --- Asking for it.
	await calm()
	for k in posse.keepers.values():if k!=chef:k.bored=INF
	await put(70.,18.,200)
	expect(await until(func():return m.scare.stage=="netted",1500),"Sat in the kitchen, it ends up in a net")
	expect(posse.winner==chef and posse.count.caught==1,"The chef's")
	await frames(60)
	expect(m.heart().distance_to(chef.bag.inside())<.35,"Really in it, %.2f"%m.heart().distance_to(chef.bag.inside()))
	expect(posse.card.visible and posse.small.text.length()>10 and not "{" in posse.small.text,"And says so: "+posse.small.text)
	expect(await until(func():return m.scare.stage!="netted",600) and m.here.distance_to(posse.home)<1.5,"Then it is back under its tree %s"%m.here)
	expect(chef.doing=="put_back" and chef.p.here.distance_to(m.here)<5.,"Tipped out by whoever caught it, %.1f m away"%chef.p.here.distance_to(m.here))
	expect(await until(func():return posse.winner==null and not chef.busy(),900) and m.scare.stage=="","Who then goes back to work")
	press("forward")
	await frames(40)
	expect(m.pace>1.,"And can run about again")
	press("forward",false)
	# --- Nobody can swing a net through a table.
	await calm()
	g.solid.follow(Vector2(68.,16.4),1.,true)
	await frames(3)
	var low:Vector3=g.world.ground(Vector2(68.,16.4))+Vector3.UP*.25
	expect(posse.clear(low,low+Vector3.RIGHT*.3) and not posse.clear(low,low+Vector3.UP*1.2),"Under a bench is under cover")
	# --- Somebody who goes looking.
	await calm()
	var man=who("maintenance")
	man.bored=-INF
	await until(func():return not man.p.job and not man.p.action,900)
	await out_of_doors(man)
	expect(not man.busy(),"A monkey in the garden is no concern of the caretaker's")
	m.body.carry({"asset":"purse","variant":"Plum","state":"Default"})
	m.loot.order.append("mouth")
	expect(await until(func():return man.busy(),400),"With somebody's purse it is")
	m.loot.let_go("mouth")
	expect(await until(func():return not man.busy(),900),"Drop it, and he lets it be %s"%man.doing)
	m.body.carry({"asset":"purse","variant":"Plum","state":"Default"})
	m.loot.order.append("mouth")
	man.bored=-INF
	await out_of_doors(man)
	expect(await until(func():return man.busy(),400),"He sees it for himself")
	await put(89.2,22.9,262)
	expect(await until(func():return not man.busy(),2400),"And gives up when it is home")
	var near:Vector2=g.world.routes.safe(posse.home+Vector2(-4.,0.))
	man.p.halt()
	man.p.position=g.world.ground(near)
	man.p.rotation.y=PI*.5
	man.bored=-INF
	await frames(200)
	expect(not man.busy(),"Its own tree is left alone")
	# --- Up out of the way.
	await calm()
	for k in posse.keepers.values():if k!=man:k.bored=INF
	man.p.position=g.world.ground(g.world.routes.safe(Vector2(77.4,34.)))
	await put(75.,34.,90)
	m.position.y=3.4
	await frames(30)
	man.last=m.here
	if not m.loot.has():
		m.body.carry({"asset":"purse","variant":"Plum","state":"Default"})
		m.loot.order.append("mouth")
	g.posse.asked_for=g.behaviour.elapsed
	expect(m.resting() and m.position.y>1.8,"Up on the shed %.1f"%m.position.y)
	man.alert()
	expect(await until(func():return man.doing in ["treed","strike"],900),"Which is a problem for him %s"%man.doing)
	if man.height()>man.TALLEST:expect(await until(func():return not man.busy(),2400),"In the end he has better things to do")
	m.loot.give_all_back()
	print("INFO nets ",posse.count," ",posse.keepers.values().map(func(k):return [k.rule,k.count]))
	# --- And loose in there, for as long as it lasts.
	for k in posse.keepers.values():k.bored=-INF
	await calm()
	was_=Vector3.ZERO
	var holes:=0
	for i in 4800:
		if i%600==0 and posse.winner==null:
			var q:Vector2=[Vector2(70,18),Vector2(68,25),Vector2(66,14.5),Vector2(74,20)][i/600%4]
			m.position=g.world.ground(q)+Vector3.UP*.05
			m.tricks.done()
			g.solid.follow(m.here,1.,true)
			was_=Vector3.ZERO
		if i%40==0:
			for a in ["forward","left","right","run","grab","scramble"]:press(a,randf()<(.85 if a in ["forward","run"] else .35 if a in ["grab","scramble"] else .2))
			press("jump",randf()<.3)
		await get_tree().physics_frame
		holes+=int(through())
		for k in posse.keepers.values():
			if not k.p.position.is_finite() or k.p.position.y<g.world.ground(k.p.here).y-.4:
				expect(false,"%s has gone through the floor %s"%[k.rule,k.p.position])
				return
	for a in ["forward","left","right","run","jump","grab","scramble"]:press(a,false)
	expect(holes==0,"Not through walls or ceilings, %d"%holes)
	print("INFO loose ",posse.count," ",posse.keepers.values().map(func(k):return [k.rule,k.count]))
	await calm()
	expect(posse.keepers.values().all(func(k):return not k.busy() and k.bag==null and k.p.driver==null),"And they all go back to work")

# Four metres in front of him, on the grass.
func out_of_doors(man):
	man.p.halt()
	for r in 12:
		man.p.position=g.world.ground(g.world.routes.safe(Vector2(77.4,34.)))
		man.p.rotation.y=r*TAU/12.
		var front:Vector2=g.world.routes.safe(man.p.here+man.ahead()*4.)
		if g.posse.clear(man.eye(),g.world.ground(front)+Vector3.UP*.3) and front.distance_to(g.posse.home)>9.:
			await put(front.x,front.y,0)
			break
	await frames(150)

# --- The Macaque Masquerade ---------------------------------------------------

# Every file in worlds says something that can be done.
func stories():
	var saga=main.saga
	var Saga=main.saga.get_script()
	var Way=Saga.Creature
	var kits:Dictionary=g.World.Cat.entries
	expect(saga.stages.size()>=6,"%d stages in %s"%[saga.stages.size(),saga.world.title])
	for text in saga.world.finery+saga.world.cast.lady.wears:
		var what:Dictionary=Saga.named(text)
		expect(kits.has(what.asset) and (what.variant=="" or kits[what.asset].variants.has(what.variant)) and not Way.way(what).is_empty(),"%s can be worn"%text)
	for key in ["before","drop","after","cheer","gasp","polite","tada","hero_1","lady_2","rival_3"]:
		expect(g.tunes.sound(key)!=null,"There is a %s"%key)
	expect(is_equal_approx(snappedf(g.tunes.sound("drop").get_length()*g.tunes.bpm/60.,.01),16.),"The drop is four bars")
	for s in saga.stages:
		var last:=0.
		for m in ["diamond","gold","silver","bronze"]:
			expect(s.medals[m]>last,"%s: %s is harder than the next"%[s.title,m])
			last=s.medals[m]
		for w in s.wants:expect(Saga.suits(without(w),Saga.named(w.show)),"%s: %s is what the picture shows"%[s.title,w.name])
		var slots:={}
		for text in s.rival.wears:
			var way:Dictionary=Way.way(Saga.named(text))
			expect(not way.is_empty() and not slots.has(way.get("slot","")),"%s: he can wear %s as well"%[s.title,text])
			slots[way.get("slot","")]=true
		var mine:={}
		for w in s.wants:mine[Way.way(Saga.named(w.show)).slot]=true
		expect(mine.size()==s.wants.size(),"%s: all of it can be worn at once"%s.title)
		for row in s.get("put",[]):for model in row.on:expect(kits.has(model),"%s: there is such a thing as a %s"%[s.title,model])
		expect(s.lines.all(func(l):return saga.world.cast.has(l[0])),"%s: only people who are there say anything"%s.title)
	expect(saga.medal(0,1.)=="diamond" and saga.medal(0,9999.)=="" and Saga.clock(61.27)=="1:01.2","Medals and clocks")

# What it is, never mind whose.
func without(w:Dictionary)->Dictionary:
	var d:=w.duplicate()
	d.erase("whose")
	return d

func masquerade():
	stories()
	var saga=main.saga
	# --- How it goes when nobody touches anything.
	for turn in [["diamond",3],["",0]]:
		var n:=1
		var seconds:float=float(saga.stages[n].medals.diamond)-1. if turn[0] else 9999.
		await main.party({"kind":"debrief","stage":n,"seconds":seconds,"wearing":saga.stages[n].wants.map(func(w):return saga.named(w.show))})
		g=main.game
		expect(g.hero.body.loads.size()==saga.stages[n].wants.size() and g.rival.body.loads.size()==2,"Everybody in what they came in")
		expect(g.guests.any(func(r):return r.part=="drum") and g.guests.any(func(r):return r.part=="seat") and g.guests.any(func(r):return r.part=="hang") and g.guests.size()>14,"%d others"%g.guests.size())
		expect(g.board.words.title=="Hush!","Not a word until the reveal")
		var early:=false
		for i in 1800:
			await get_tree().physics_frame
			if g.board.words.has("medal"):break
			early=early or g.tunes.playing=="after"
		expect(g.board.words.get("medal","?")==turn[0] and not early,"The board says %s"%g.board.words.get("medal"))
		expect(g.hero.position.distance_to(g.at(g.MARK.hero))<.05 and absf(fposmod(g.tunes.beat-g.tunes.since+.5,1.)-.5)<.1,"He is there in time for it")
		await frames(300)
		if turn[1]==3:
			expect(g.tunes.playing=="after" and g.guests.all(func(r):return r.how==3),"And everybody goes wild")
			expect(not g.rival.visible or g.rival.clip=="stomp","Montague does not stay for it")
			expect(g.guests.filter(func(r):return r.part=="hang" and r.position.y>g.floor_+.3).size()>=2,"Up in the boughs too")
			var ones:Array=g.guests.filter(func(r):return r.body.clip.begins_with("dance_") and r.body.moves("macaque")[r.body.clip].loop).map(func(r):return fposmod(r.body.clock,12.))
			expect(ones.size()>6 and ones.all(func(v):return absf(wrapf(v-ones[0],-6.,6.))<.8),"%d of them in time %s"%[ones.size(),g.guests.map(func(r):return [r.body.clip,snappedf(fposmod(r.body.clock,12.),.1),r.body.rate])])
			await until(func():return g.couples.size()>0 and g.couples[0].ready==2,900)
			var c:Dictionary=g.couples[0]
			await frames(20)
			expect(absf(c.a.position.distance_to(c.b.position)-c.apart)<.02 and c.a.body.joint("hand_L").distance_to(c.b.body.joint("hand_R"))<.09,"Two of them hand in hand, %.2f"%c.a.body.joint("hand_L").distance_to(c.b.body.joint("hand_R")))
			await until(func():return not g.crossing.is_empty() and g.crossing.has("going") or g.crossing.get("way","")=="strut",3000)
			expect(not g.crossing.is_empty(),"And somebody comes across the front")
			expect(await until(func():return g.crossing.is_empty(),1800),"And gets to the other side")
		else:expect(g.tunes.playing=="before","And claps politely")
	# --- The title, and everywhere there is to go from it.
	await main.party({"kind":"title"})
	g=main.game
	var f=g.front
	var buttons:=func()->Array:return f.col.get_children().filter(func(b):return b is Button)
	expect(buttons.call().any(func(b):return b.custom_minimum_size.y>90.),"One big button")
	f.roam()
	var places:Array=main.levels()
	expect(places.map(func(r):return r[0]).slice(0,saga.names().size())==saga.names() and buttons.call().size()==places.size()+1,"Every world to monkey around in, in order: %s"%[places.map(func(r):return r[1].title)])
	for r in places.filter(func(r):return r[0] in saga.names()):
		f.when(r)
		expect(buttons.call().size()==8,"%s at any time of the day"%r[1].title)
	# --- In a hurry, from the plea to the door.
	await main.party({"kind":"prep","stage":0})
	g=main.game
	var went:=[]
	g.main=Door.new(main,went)
	for i in 40:
		await frames(6)
		g.nudge()
		if went:break
		if g.closing:await frames(70)
	expect(went==[["stage",0]],"Straight through it and off to the hotel %s"%[went])
	# --- And at its own speed.
	for n in [0,saga.stages.size()-1]:
		await main.party({"kind":"prep","stage":n})
		g=main.game
		expect(await until(func():return g.hint.text!="",9000),"All said, and time to go: %s"%saga.stages[n].title)
		expect(g.board.words.rows.size()==saga.stages[n].wants.size() and g.pins.size()==saga.stages[n].wants.size(),"%d on the list, with pictures"%g.pins.size())
		expect(g.rival.body.loads.size()==saga.stages[n].rival.wears.size() and g.rival.position.distance_to(g.at(g.MARK.rival))<.05,"Montague is in his place in %d things"%g.rival.body.loads.size())
	# --- The end of the world.
	var last:int=saga.stages.size()-1
	await main.party({"kind":"debrief","stage":last,"seconds":100.,"wearing":["hat|Panama","croissant"].map(func(w):return saga.named(w))})
	g=main.game
	g.nudge()
	await until(func():return g.hint.text!="",1200)
	g.nudge()
	expect(await until(func():return not g.rival.body.loads.has("head"),1200),"Off comes his hat")
	expect(await until(func():return g.couples.size()==1 and g.couples[0].ready==2,2400) and g.couples[0].a==g.hero and g.couples[0].b==g.lady,"The final dance")
	expect(g.rival.how==3 and g.rival.body.clip.begins_with("dance_"),"Even he is dancing")
	expect(await until(func():return g.hint.text!="",3000),"The end")
	g.main=Door.new(main,went)
	g.nudge()
	expect(await until(func():return went.size()==2,200) and went[1][0]=="party","And round again")
	# One key press for every stage in between.
	await main.party({"kind":"debrief","stage":0,"seconds":60.,"wearing":[]})
	g=main.game
	g.nudge()
	await until(func():return g.hint.text!="",1200)
	var was:float=g.minutes
	g.nudge()
	expect(await until(func():return g.hero.clip=="offer" and g.lady.clip=="perch_reach",900),"He very nearly asks her to dance")
	expect(await until(func():return g.n==1 and g.board.words.has("rows"),2400) and g.minutes>was+5.,"Later on, and he is back in something better")
	expect(g.rival.visible and g.rival.position.distance_to(g.at(g.MARK.rival))<.05 and g.rival.body.loads.size()==saga.stages[1].rival.wears.size(),"There he stands, in %d things"%g.rival.body.loads.size())
	went.clear()
	g.main=Door.new(main,went)
	await until(func():return g.hint.text!="",300)
	g.nudge()
	expect(g.hero.clip=="run" and await until(func():return went==[["stage",1]],200),"And one more key sets off")
	# A key while somebody is on the way across the front.
	await main.party({"kind":"debrief","stage":0,"seconds":1.,"wearing":[]})
	g=main.game
	g.nudge()
	await until(func():return g.hint.text!="",900)
	g.break_up()
	g.cross_over()
	var over=g.crossing.get("who")
	if expect(over!=null,"Somebody comes to the front"):
		await frames(70)
		g.nudge()
		expect(g.crossing.is_empty() and not over.walking(),"Called back half way over")
		expect(await until(func():return over.position.distance_to(over.spot)<.02 and not over.hopping,300),"And goes back to its place")
	# In a hurry again, from the medal to the door.
	await main.party({"kind":"debrief","stage":1,"seconds":60.,"wearing":[]})
	g=main.game
	went.clear()
	g.main=Door.new(main,went)
	for i in 30:
		await frames(4)
		if went or g.closing:break
		g.nudge()
	expect(await until(func():return went==[["stage",2]],200) and g.rival.visible,"Straight through that as well %s"%[went])

# Says where the party would have gone, and does not go.
class Door:
	var saga
	var went
	func _init(real,list_:Array):
		saga=real.saga
		went=list_
	func stage(n:int):went.append(["stage",n])
	func party(scene:Dictionary):went.append(["party",scene.kind])
	func onward():went.append(["party","title"])

# What there is of something on this map just now, one way or another.
func about_(want:Dictionary)->Array:
	var out:=[]
	var Saga=main.saga.get_script()
	for o in g.world.objects.values():
		if o.prop and Saga.suits(want,g.animals.thing(o)):out.append(o.at)
		for row in g.monkey.loot.display(o):
			if Saga.suits(want,{"asset":row[0],"variant":row[1] if row.size()>1 else ""}):
				out.append(o.at)
				break
	for p in g.people:
		if p.visible:for row in g.monkey.loot.on(p):if Saga.suits(want,row.what):out.append(p.here)
	return out

# In the hotel, with a list.
func errand():
	var m=g.monkey
	var saga=main.saga
	var n:int=g.stage.n
	for w in saga.stages[n].wants:
		var where:=about_(w)
		var near:=INF
		for q in where:near=minf(near,q.distance_to(g.posse.home))
		expect(where.size()>=int(w.get("only",1 if w.get("variant",[]) else 5)),"%d of them: %s, the nearest %d m off"%[where.size(),w.name,near])
		print("INFO ",saga.stages[n].title," | ",w.name," | ",where.size()," | nearest ",roundi(near))
	print("INFO ",g.people.size()," people, minders ",g.posse.keepers.values().map(func(k):return k.rule))
	if saga.id=="garden":await preload("res://hall_check.gd").new().test(self)
	if saga.id=="farm":await preload("res://harvest_check.gd").new().test(self)
	if saga.id=="mall":await preload("res://saturday_check.gd").new().test(self)
	g.animals.quarry=[]
	await frames(60)
	expect(g.stage.seconds==0. and g.stage.clock.text=="0:00.0","The clock waits for the first step")
	press("forward")
	await frames(60)
	press("forward",false)
	expect(g.stage.seconds>.8,"And then it is off")
	# Home with something nobody asked for, then the first of it.
	await put_home(262)
	var give:=func(text:String):
		var what:Dictionary=saga.named(text)
		what.state=g.World.Cat.entries[what.asset].variants[what.variant if what.variant else g.World.Cat.entries[what.asset].variants.keys()[0]].keys()[0]
		m.loot.order.append(m.body.carry(what))
	var no_use:String=["wrist_watch","rubber_duck"].filter(func(a):return not saga.stages[n].wants.any(func(w):return saga.get_script().suits(w,saga.named(a))))[0]
	give.call(no_use)
	expect(await until(func():return not m.loot.has(),200) and g.stage.over<0. and g.stage.rows.all(func(r):return r.state==0),"A %s is no use to anybody"%no_use)
	var wants:Array=saga.stages[n].wants
	# Off whoever it has to come off.
	var fetch:=func(w:Dictionary):
		if not w.has("whose"):return give.call(w.show)
		var p=g.people.filter(func(q):return q.identity.name==w.whose)[0]
		var what:Dictionary=m.loot.on(p).filter(func(r):return saga.get_script().suits(w,r.what))[0].what
		g.animals.hats.undress(p,what)
		m.loot.order.append(m.body.carry(what))
	if wants.size()>1:
		fetch.call(wants[0])
		expect(await until(func():return g.stage.got[0],200) and g.stage.rows[0].state==2 and not m.loot.has(),"The first thing home, and a green tick")
	# The rest of it all at once, from out in the garden.
	await put(g.posse.home.x-9.,g.posse.home.y+2.,262)
	expect(not g.stage.ready_to_go(),"Not yet")
	for w in wants.slice(1 if wants.size()>1 else 0):fetch.call(w)
	await frames(20)
	expect(g.stage.rows.slice(1 if wants.size()>1 else 0).all(func(r):return r.state==1),"Ticked as soon as it is on")
	expect(g.stage.ready_to_go() and g.stage.shout.modulate.a>.1 and g.nest.beam.visible,"And a light to run to")
	var on_:int=m.body.loads.size()
	await put_home(262)
	expect(await until(func():return g.stage.over>=0.,60),"All of it home")
	expect(m.body.loads.size()==on_,"Still wearing it")
	var wearing:Array=g.stage.outfit()
	expect(wearing.size()>=wants.size() and wearing[0].get("wanted",false),"With something to show for it")
	expect(await until(func():return main.game!=g and main.game!=null and main.game.get("tunes")!=null and not main.game.shot.is_empty(),600),"And off to the party")
	var place=main.house
	g=main.game
	expect(g.scene.kind=="debrief" and g.hero.body.loads.size()==wearing.size(),"Wearing all of it, %d"%g.hero.body.loads.size())
	# --- The hotel is still there, holding its breath.
	expect(place!=null and place.asleep and not place.visible and place.monkey==null and place.nest==null,"The hotel waits")
	var before:float=place.behaviour.elapsed
	var there:int=place.people.size()
	var next:int=(n+1)%saga.stages.size()
	await until(func():return place.coming.is_empty(),3000)
	expect(place.behaviour.elapsed==before,"And nothing happens in it")
	print("INFO people ",there," -> ",place.people.size())
	for go in 2:
		var t:=Time.get_ticks_msec()
		await main.stage(next)
		print("INFO awake in ",Time.get_ticks_msec()-t," ms")
		g=main.game
		expect(g==place and g.visible and g.monkey!=null and g.stage.n==next,"The same hotel for the next one")
		expect(absf(fposmod(g.minutes,1440.)-saga.level(next).time*60.)<1.,"At the right time of day")
		expect(g.monkey.here.distance_to(g.posse.home)<1. and not g.monkey.loot.has() and g.stage.seconds==0. and g.monkey.loot.hoard.is_empty(),"With nothing on")
		for w in saga.stages[next].wants:
			var where:=about_(w)
			expect(where.size()>=int(w.get("only",1 if w.get("variant",[]) else 5)),"%d of them: %s"%[where.size(),w.name])
		var many:int=g.people.size()
		var things:int=g.world.objects.size()
		press("forward")
		await frames(900)
		press("forward",false)
		expect(g.people.all(func(p):return is_instance_valid(p)) and g.behaviour.elapsed>before+5.,"Everybody carries on")
		print("INFO ",many," people, ",things," things, minders ",g.posse.keepers.values().map(func(k):return k.rule))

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
	if g.level.get("guests") is float:
		var here_:int=g.bookings.heads(g.bookings.staying())
		expect(here_>=int(g.level.guests)-4,"%d staying from the start"%here_)
		print("INFO folk ",g.folk.count," nets ",g.posse.count)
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
