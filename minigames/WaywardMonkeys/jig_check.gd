extends RefCounted
## Dancing: that it stays where it is, stops for anything, gets a peanut out of people and a rise out of
## whoever is after it.
func test(c):
	var g=c.g
	var m=g.monkey
	var F=g.folk
	var J=m.jig
	g.animals.quarry=[]
	m.scare.lucky=0.
	m.scare.relax()
	c.expect(J.list().size()>=12 and J.list().all(func(id):return not m.Creature.moves("macaque")[id].has("goes")),"%d dances, and none of them goes anywhere"%J.list().size())
	# Somebody who likes it, with nothing else on and nobody about who does not.
	var who=null
	var most:=-INF
	for p in g.people:
		if p.visible and p.floor_id==g.map_id and p.mind and p!=g.player and not p.job and p.chat==null and not g.posse.keepers.has(p) and not F.busy.has(p) and not p.asleep and F.at_leisure(p):
			# Anybody with work to do walks off in the middle of it, and not round him.
			var rank:float=alone(g,p)-(100. if p.mind.has("shift") else 0.)
			if who==null or rank>most:
				who=p
				most=rank
	if not c.expect(who!=null,"There is somebody to dance for"):return
	g.behaviour.cancel(who)
	who.halt()
	F.nature_[who.identity.name]="aww"
	for q in g.people:if q!=who and F.nature(q) in ["aww","photo","laugh"]:J.tipped[q]=INF
	var at=null
	for i in 40:
		var q:Vector2=g.world.routes.safe(who.here+Vector2(0,2.6+i*.05).rotated(i*.8))
		if q.distance_to(who.here)>2. and g.posse.clear(who.global_position+Vector3.UP*1.4,g.world.ground(q)+Vector3.UP*.4) and g.world.terrain.depth(q)<=0. and q.distance_to(g.posse.home)>3.:
			at=q
			break
	if at==null:at=who.here+Vector2(0,2.)
	await c.put(at.x,at.y,0.)
	await c.until(func():return m.standing,60)
	who.halt()
	await c.frames(20)
	at=m.here
	c.press("dance")
	J.press()
	c.press("dance",false)
	c.expect(J.on and await c.until(func():return m.body.clip.begins_with("dance_"),30),"Off it goes: %s %s"%[m.body.clip,[m.standing,m.wet,m.tricks.doing,m.scare.stage,snappedf(m.pace,.1),who.identity.name,m.position]])
	var seen:float=F.sight(who)
	c.expect(await c.until(func():
		if not F.busy.has(who):who.rotation.y=atan2(m.here.x-who.here.x,m.here.y-who.here.y)
		return J.count.thrown>0,1400),"Somebody finds a peanut: %s, %s, sees it %.1f"%[F.nature(who),F.busy.values().map(func(k):return [k.kind,k.doing]),seen])
	c.expect(m.here.distance_to(at)<.3,"And it has not moved, %.2f"%m.here.distance_to(at))
	c.expect(await c.until(func():return J.count.caught>0,120) and m.body.held!=null,"Caught")
	c.expect(await c.until(func():return J.count.eaten>0,240) and m.body.held==null,"And eaten")
	c.expect(J.on and await c.until(func():return m.body.clip.begins_with("dance_"),60),"And on with the show")
	# Anything at all stops it. The nut comes down where it would have been.
	J.tossed(who.global_position+Vector3.UP,who)
	c.press("forward")
	await c.frames(12)
	c.press("forward",false)
	c.expect(not J.on and not m.body.clip.begins_with("dance_"),"It stops when it goes anywhere")
	var had:int=J.count.caught
	await c.frames(70)
	c.expect(J.count.caught==had and m.loot.laid.any(func(id):return g.world.objects.has(id) and g.world.objects[id].f.model=="peanut"),"And there is a peanut on the ground")
	# --- Somebody who does not ---------------------------------------------------
	var k=null
	for q in g.posse.keepers.values():
		if q.p.visible and not q.busy() and not q.d.has("by") and q.d.has("run") and (k==null or q.d.has("seeks")):k=q
	if k==null:return
	var before:Dictionary=k.d
	var by:Vector2=k.here()
	for i in 12:
		by=g.world.routes.safe(k.here()+Vector2(0,5.).rotated(i*.55))
		if g.world.terrain.depth(by)<=0. and by.distance_to(k.here())>3.:break
	await c.put(by.x,by.y,0.)
	k.bored=-INF
	if not c.expect(k.busy() or k.alert(),"%s is after it"%k.p.identity.name):return
	# As they would be if there were something in it.
	m.scare.spare=99.
	k.start("chase")
	k.shut=0.
	c.expect(k.enrage() and k.doing=="seething" and k.d.run>before.run*1.05 and is_instance_valid(k.steam),"Dance at them and steam comes out of their ears")
	c.expect(not k.enrage(),"Once is enough")
	await c.until(func():return k.fury<=0.,1500)
	c.expect(is_same(k.d,before) and not is_instance_valid(k.steam) or k.steam.is_queued_for_deletion(),"Then they are as they were")
	k.hand_back()
	m.scare.spare=0.

# How far somebody is from anybody who would mind.
func alone(g,p)->float:
	var far:=99.
	for k in g.posse.keepers.values():far=minf(far,k.p.here.distance_to(p.here))
	return far
