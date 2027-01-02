extends RefCounted
## Furrow's End. Up on a horse from either side, off its head a good deal faster, along a cow from the
## wrong end, off a sheep, and home ahead of three sheepdogs. Run by check.gd with --level=farm.
const Plan=preload("res://plan.gd")
var c
var g
var m

func add(kind:String,at:Vector2,coat:="",does:="stand"):
	var a=g.animals.add(kind,at,coat)
	a.home={"at":at,"id":"%s%d"%[kind,g.animals.list.size()]}
	a.clear()
	a.rotation.y=0.
	a.rest(does,9999.)
	return a

func toward(p:Vector3):g.eye.yaw=atan2(p.x-m.position.x,p.z-m.position.z)+PI
func onto(a):
	await c.put(a.here.x+1.2,a.here.y,-90.)
	c.press("forward")
	c.press("scramble")
	var ok:bool=await c.until(func():
		toward(a.global_position)
		return m.beasts.who==a and m.standing and m.position.y-a.global_position.y>1.,200)
	c.press("forward",false)
	c.press("scramble",false)
	await c.frames(12)
	return ok

func test(check):
	c=check
	g=c.g
	m=g.monkey
	var kinds:={}
	for a in g.animals.list:kinds[a.kind]=kinds.get(a.kind,0)+1
	c.expect(kinds.get("horse",0)>=5 and kinds.get("cow",0)>=5 and kinds.get("sheep",0)>=4 and kinds.get("collie",0)==3,"Everybody who lives here is in: %s"%kinds)
	var field:Array=g.animals.list.filter(func(a):return a.home.has("area"))
	c.expect(field.size()>=8 and field.all(func(a):return g.animals.allowed(a,a.here)),"And those with a field are in it")
	# Somewhere with nothing else in it.
	for a in g.animals.list.duplicate():if a.home.has("area") and a.kind=="cow" or a.kind=="collie":g.animals.remove(a)
	g.animals.quarry=[]
	var at:=Vector2(3.5,20.)
	await c.put_home(0.)
	# --- A horse -------------------------------------------------------------
	var horse=add("horse",at,"Bay")
	await c.frames(3)
	for side in [1.,-1.]:
		await c.put(at.x+1.2*side,at.y,0.)
		c.press("forward")
		c.press("scramble")
		c.expect(await c.until(func():
			toward(horse.global_position)
			return m.beasts.who==horse and m.standing and m.position.y-horse.global_position.y>1.,200),"Up the %s side of a horse"%("left" if side>0 else "right"))
		c.press("forward",false)
		c.press("scramble",false)
		await c.frames(20)
	# It goes for a walk, and so do you.
	var from:Vector3=m.position
	var seat:Vector3=horse.to_local(m.position)
	horse.clear()
	horse.walk_to(at+Vector2(0,5.),false,{"daring":true})
	await c.frames(260)
	c.expect(m.beasts.who==horse and from.distance_to(m.position)>2.5 and seat.distance_to(horse.to_local(m.position))<.2,"Goes where it goes: %.1f m, and slides %.2f"%[from.distance_to(m.position),seat.distance_to(horse.to_local(m.position))])
	c.expect(m.body.clip!="run" and m.body.clip!="trot","Sitting still while it does: "+m.body.clip)
	horse.clear()
	horse.walk_to(at+Vector2(0,-5.),true,{"daring":true})
	await c.frames(300)
	c.expect(m.beasts.who==horse and m.position.y-horse.global_position.y>1.,"Still on at a canter, and round the corner")
	# Off it, at a run.
	c.press("forward")
	c.press("run")
	c.press("jump")
	c.expect(await c.until(func():
		toward(m.position+Vector3(4,0,0))
		return m.beasts.who==null and m.standing and m.position.y<g.world.ground(m.here).y+.1,200),"And off")
	for a in ["jump","run","forward"]:c.press(a,false)
	# Not on the head.
	var far:=[]
	var ways:=[]
	var tall:=0.
	for k in 6:
		await c.put_home(0.)
		horse.clear()
		horse.global_position=g.world.ground(at)
		horse.rotation.y=0.
		horse.rest("stand",9999.)
		await c.frames(8)
		if not await onto(horse):continue
		var n:int=m.beasts.count.tossed
		c.press("forward")
		c.press("scramble")
		var thrown:bool=await c.until(func():
			toward(m.position+Vector3(0,0,4))
			return m.beasts.count.tossed>n,400)
		var start:Vector3=m.position
		c.press("forward",false)
		c.press("scramble",false)
		if not thrown:continue
		var top:=[0.]
		await c.until(func():
			top[0]=maxf(top[0],m.position.y)
			return m.standing,260)
		var best:float=top[0]
		far.append(Vector2(m.position.x-start.x,m.position.z-start.z).length())
		tall=maxf(tall,best)
		ways.append(rad_to_deg(atan2(m.position.x-start.x,m.position.z-start.z)))
		await c.frames(70)
	c.expect(far.size()==6 and far.min()>3.5 and far.max()>8.,"Off its head and away: %s"%[far.map(func(v):return snappedf(v,.1))])
	c.expect(not ways.is_empty() and ways.max()-ways.min()>10. and ways.max()<48. and ways.min()>-48.,"Forwards, and never quite the same way twice: %s"%[ways.map(roundi)])
	g.animals.remove(horse)
	c.expect(tall<4.4,"And not up into the roof: %.1f"%tall)
	# --- A cow with its head down --------------------------------------------------
	var cow=add("cow",at,"Jersey","graze")
	await c.frames(40)
	await c.put(at.x,at.y+3.,180.)
	c.press("forward")
	c.press("run")
	var along:=[9.]
	var high:=[0.]
	for i in 130:
		if i==18:c.press("jump")
		toward(cow.global_position+Vector3(0,0,-4))
		await c.frames(1)
		if m.beasts.who==cow:
			along[0]=minf(along[0],m.position.z-cow.global_position.z)
			high[0]=maxf(high[0],m.position.y-cow.global_position.y)
	for a in ["forward","run","jump"]:c.press(a,false)
	c.expect(along[0]<-.2 and high[0]>1.,"Up a cow from the front and along it: %.1f along, %.1f up"%[along[0],high[0]])
	c.expect(m.beasts.count.tossed==far.size(),"She does not mind")
	g.animals.remove(cow)
	# --- A sheep ------------------------------------------------------------------
	var sheep=add("sheep",at)
	await c.frames(10)
	await c.put_home(0.)
	m.position=sheep.global_position+Vector3.UP*1.8
	m.velocity=Vector3.ZERO
	var top:=[0.]
	var b:int=m.beasts.count.bounced
	await c.frames(8)
	c.press("jump")
	await c.until(func():
		if m.beasts.count.bounced>b:top[0]=maxf(top[0],m.position.y-sheep.global_position.y)
		return false,70)
	c.press("jump",false)
	c.expect(m.beasts.count.bounced>b and top[0]>1.4,"Off a sheep: %.1f m"%top[0])
	g.animals.remove(sheep)
	await dogs(at)
	await boxes()

# Round behind, lie down, and wait. Then not wait.
func dogs(at:Vector2):
	await c.frames(60)
	var home:Vector2=g.animals.way_out
	c.expect(home.distance_to(Vector2(g.home().x,g.home().z))<1.,"The way out is home")
	var pack:=[]
	for i in 3:
		var a=add("collie",at+Vector2(-3+i*3,-7.))
		a.clear()
		pack.append(a)
	m.scare.lucky=0.
	m.scare.spare=0.
	m.scare.to("")
	await c.put(at.x,at.y,0.)
	g.animals.quarry=[m]
	var ring:=[false]
	var start:Vector2=m.here
	var nipped:bool=await c.until(func():
		var out:Vector2=(home-m.here).normalized()
		if pack.all(func(a):return a.hunt.doing=="hold"):
			var behind:Array=pack.filter(func(a):return (a.here-m.here).normalized().dot(out)<.45)
			if behind.size()==3:ring[0]=true
		return m.scare.count.tumbles>0,900)
	c.expect(ring[0],"All three behind, with the way home left open")
	c.expect(nipped,"Stand there too long and one of them comes in")
	await c.frames(60)
	c.expect((m.here-start).dot((home-start).normalized())>.4,"And it is that way: %.1f m nearer"%(m.here-start).dot((home-start).normalized()))
	# Up on something with legs, they see about the legs.
	m.scare.to("")
	m.scare.lucky=1e9
	for a in pack:
		a.hunt.stop(0.)
		a.global_position=g.world.ground(at+Vector2(-3+pack.find(a)*3,-6.))
	var cow=add("cow",at,"Jersey","graze")
	await c.frames(20)
	m.position=cow.global_position+Vector3.UP*1.5
	m.velocity=Vector3.ZERO
	var was:Vector2=cow.here
	c.expect(await c.until(func():return pack.any(func(a):return a.hunt.count.moved>0) and cow.here.distance_to(was)>1.,2400),"Sit on a cow and they move the cow: %.1f m"%cow.here.distance_to(was))
	c.expect(m.beasts.who==cow,"With you on it")
	g.animals.remove(cow)
	# Over a fence, without being asked.
	for a in pack:
		a.hunt.stop(0.)
		a.global_position=g.world.ground(Vector2(at.x-2+pack.find(a)*2,9.7))
	m.scare.lucky=0.
	await c.put(at.x,at.y-3.,0.)
	c.expect(await c.until(func():return pack.any(func(a):return a.hunt.count.leapt>0 and a.here.y>11.4),1500),"Straight over a fence")
	# Home, and that will do.
	m.scare.lucky=1e9
	await c.put_home(180.)
	c.expect(await c.until(func():return pack.all(func(a):return a.hunt.doing in ["off",""]),900),"That'll do: %s"%[pack.map(func(a):return a.hunt.doing)])
	g.animals.quarry=[]
	for a in pack:g.animals.remove(a)

# Somebody has left the top half open, and the bottom half is only a bolt.
func boxes():
	var all:Array=g.animals.cages.list.filter(func(q):return q.keeps.species=="horse")
	c.expect(all.size()>=3,"Loose boxes with a horse in each")
	var q:Dictionary=all[0]
	var horse=q.who[0]
	var door:Vector2=g.animals.cages.doorway(q)
	await c.put(door.x,door.y,0.)
	var side:Vector2=(door-q.o.at).normalized().orthogonal()
	await c.put(lerpf(q.o.at.x,door.x,.78)+side.x*.7,lerpf(q.o.at.y,door.y,.78)+side.y*.7,0.)
	g.monkey.loot.press()
	g.monkey.loot.release()
	c.expect(await c.until(func():return q.open,60),"F undoes the bolt")
	c.expect(await c.until(func():return horse.pen==null and horse.here.distance_to(q.o.at)>3.,900),"And out comes %s"%horse.title)

# With people in it: who they all are, and that they get on with it.
func busy(check):
	c=check
	g=c.g
	m=g.monkey
	m.scare.lucky=1e9
	g.animals.quarry=[]
	for job in ["farmer","milkmaid","stable_hand","gardener","horsewoman"]:
		c.expect(g.people.any(func(p):return p.mind and p.mind.has("shift") and p.mind.shift.job.id==job),"There is a %s"%job)
	# Two people by the lake with other things on their minds.
	var two:Array=g.people.filter(func(p):return p.mind and p.mind.has("together"))
	c.expect(two.size()==2,"Two people by the lake")
	var used:={}
	var near:=0
	for i in 200:
		await c.frames(60)
		if i>70 and ["chink","picnic_blanket","milking_stall"].all(func(k):return used.has(k)):break
		for s in g.sessions:if s.key=="t_chink":used.chink=true
		for a in g.animals.list:if a.def.has("wide") and g.animals.standing_in(a)!=null:near+=1
		for s in g.sessions:used[s.obj.f.get("model","?")]=used.get(s.obj.f.get("model","?"),0)+1
	print("INFO what they were at ",used)
	for id in ["picnic_blanket","milking_stall"]:c.expect(used.has(id),"Somebody was at the %s"%id.replace("_"," "))
	c.expect(used.has("chink"),"They drank to it")
	c.expect(near<70,"Nobody stands in anybody else: %d"%near)
	# What the duck house is for.
	var ducks:Array=g.animals.list.filter(func(a):return a.def.has("paddles"))
	c.expect(ducks.size()==7 and await c.until(func():return ducks.all(func(a):return a.hunt.open.has(a.hunt.cell(a.here))),200),"Seven ducks, all of them on the water")
	c.expect(await c.until(func():return ducks.all(func(a):return not a.def.paddles.has("follows") or a.hunt.count.line>4.),9000),"The little ones go along behind the brown one: %s"%[ducks.map(func(a):return a.hunt.count)])
	# Dogs have work to do as well, so somebody asks again now and then.
	var ask:=func()->bool:return g.people.filter(func(p):return g.animals.idle(p)).any(func(p):return g.animals.play(p,"stroke",PackedStringArray(["collie"])))
	if ask.call():
		var n:int=g.animals.count.stroked
		var tick:=[0]
		c.expect(await c.until(func():
			tick[0]+=1
			if tick[0]%700==0:ask.call()
			return g.animals.count.stroked>n,4200),"Somebody made a fuss of a dog")
	c.expect(used.has("field_fence") or used.has("field_gate") or used.has("loose_box"),"And somebody was looking at an animal")
	g.animals.quarry=[m]
	await preload("res://yard_check.gd").new().test(c)
	# --- A riding crop ------------------------------------------------------------
	g.animals.quarry=[]
	var lady=g.people.filter(func(p):return p.mind and p.mind.has("shift") and p.mind.shift.job.id=="horsewoman")[0]
	var jump:Vector2=g.world.objects.values().filter(func(o):return o.f.get("model","")=="horse_jump")[0].at
	for a in g.animals.list.duplicate():if a.def.has("wide") and a.pen==null and a.here.distance_to(jump)<9.:g.animals.remove(a)
	if lady.job:lady.job.finish()
	lady.position=g.world.ground(g.world.routes.safe(jump+Vector2(3.6,1.5)))
	m.loot.order.append(m.body.carry({"asset":"horseshoe","variant":"Iron","state":"Default"}))
	await c.put(jump.x,jump.y+1.6,0.)
	c.expect(not m.loot.holding().is_empty(),"Something that is not its own")
	m.scare.lucky=0.
	var batted:int=m.scare.count.get("batted",0)
	var hit:bool=await c.until(func():return m.scare.count.get("batted",0)>batted,1500)
	c.expect(hit,"A swish of the crop")
	c.expect(m.loot.holding().is_empty(),"And it drops the lot")
	m.scare.lucky=1e9
	await c.frames(200)
	g.animals.quarry=[m]
