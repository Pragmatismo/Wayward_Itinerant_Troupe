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
	# --- For people, in case any come.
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
	# --- Something in the shops.
	var n:=0
	for o in g.world.objects.values():if o.prop or g.monkey.loot.display(o):n+=1
	print("INFO ",n," things to take, or to take from")
	await loose()

func inside_out(kind:String,goes:int):await super("mall_escalators",goes)
func bells():pass
func birds():pass
