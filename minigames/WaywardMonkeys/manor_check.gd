extends RefCounted
## The garden with everybody in it: who is there, who the corgis think is in charge, a butler who is
## nearer than he was, a hose, and what a bell does to the catering.
var c
var g
var m

func on_shift(job:String)->Array:return g.people.filter(func(p):return p.mind and p.mind.has("shift") and p.mind.shift.job.id==job)
func called(id:String):
	for p in g.people:if p.identity.get("appearance",{}).get("person","")==id:return p
	return null
func frames(n:int):for i in n:await c.get_tree().physics_frame

# Turn the camera to him, or away.
func watch(p,at:bool):
	var way:Vector3=p.global_position-m.position
	g.eye.yaw=atan2(-way.x,-way.z)+(0. if at else PI)
	g.eye.pitch=-.12

func test(check):
	c=check
	g=c.g
	m=g.monkey
	var expect:Callable=c.expect
	var lady=called("lady_crumpington")
	var mayor=called("the_mayor")
	expect.call(lady!=null and mayor!=null,"Her ladyship and the mayor have come")
	if lady==null or mayor==null:return
	expect.call(lady.outfit.outer.has("head") and lady.outfit.outer.head[0].id=="worn_tiara" and mayor.outfit.extras.has("low"),"In the tiara, and in the chain")
	var worn:Array=g.animals.hats.wearing(mayor).map(func(r):return r.what.asset)
	expect.call("mayoral_chain" in worn and "hat" in worn,"And both would come off him %s"%[worn])
	var dogs:Array=g.animals.list.filter(func(a):return a.kind=="corgi")
	expect.call(dogs.size()>=5 and dogs.all(func(a):return g.animals.trust(a,lady)>.9 and g.animals.trust(a,mayor)<.5),"The corgis know whose they are")
	for q in g.level.hire:expect.call(on_shift(q.job).size()>=int(q.count),"%d of the %ss"%[on_shift(q.job).size(),q.job])
	# --- The butler.
	g.posse.muster()
	var man=on_shift("butler")[0]
	var k=g.posse.keepers.get(man)
	expect.call(k!=null and k.has_method("watched"),"The butler goes about it his own way")
	if k==null:return
	for o in g.posse.keepers.values():
		if o==k:continue
		if o.busy():o.hand_back()
		o.bored=INF
	g.animals.quarry=[]
	var start:Vector2=g.world.routes.safe(Vector2(0,-12))
	m.position=g.world.ground(Vector2(0,-9.5))+Vector3.UP*.05
	man.position=g.world.ground(g.world.routes.safe(Vector2(0,4.5)))
	await frames(4)
	k.bored=-INF
	g.posse.asked_for=INF
	expect.call(k.alert(),"Ahem")
	await frames(70)
	var near:Array=[]
	for at in [true,false]:
		var was:float=man.here.distance_to(m.here)
		for i in 80:
			watch(man,at)
			g.posse.asked_for=INF
			m.position=Vector3(0,m.position.y,-9.5)
			await c.get_tree().physics_frame
		near.append(was-man.here.distance_to(m.here))
	expect.call(near[1]>near[0]*1.6 and near[0]<4.,"He is nearer when nobody looks: %.1f m watched and %.1f not"%near)
	k.hand_back()
	k.bored=INF
	# --- The hose.
	var tap=g.world.objects.values().filter(func(o):return o.f.model=="hose_reel")[0]
	var gardener=on_shift("gardener")[0]
	var h=g.posse.keepers[gardener]
	var beds:Array=g.world.objects.values().filter(func(o):return o.f.model in h.d.around.things and o.at.distance_to(tap.at)>4. and o.at.distance_to(tap.at)<15.)
	var soaked:=false
	for bed in beds.slice(0,6):
		m.position=g.world.ground(g.world.routes.safe(bed.at+Vector2(1.3,1.)))+Vector3.UP*.05
		gardener.position=g.world.ground(g.world.routes.safe(bed.at+Vector2(5.4,1.6)))
		await frames(8)
		if not h.sees():continue
		h.bored=-INF
		h.dry=0.
		m.scare.lucky=0.
		if h.busy() or h.alert():soaked=await c.until(func():return h.count.wet>0,420)
		if soaked:break
		h.hand_back()
	expect.call(soaked,"Stands still by a flowerbed and is watered")
	if h.busy():h.hand_back()
	h.bored=INF
	# --- The bell.
	g.folk.tolled=-INF
	g.folk.bell(m.position)
	expect.call(g.folk.hurried.size()>=on_shift("footman").size(),"The bell goes and so do %d of the staff"%g.folk.hurried.size())
	expect.call(on_shift("footman").any(func(p):return p.stride>1.5),"At a run")
	# Everybody back to normal, for whatever is looked at next.
	for o in g.posse.keepers.values():o.bored=-INF
	print("INFO the garden with everybody in it: %s, %s"%[g.rounds.count,g.pastimes.count.started])
