extends RefCounted
## Corgis and peacocks: who follows whom, what gets fetched, who is shown whose tail, and what a
## nose is for. godot --headless --path sandbox --fixed-fps 60 -- --check --pets
var c
var g
var A

# Stands in for whatever is being hunted. See runtime/animals/hunter.gd.
class Runner extends Node3D:
	var kind:="macaque"
	var velocity:=Vector3.ZERO
	var wet:=false
	var up:=false
	var frights:=0
	var falls:=0
	var here:Vector2:
		get:return Vector2(global_position.x,global_position.z)
	func heart()->Vector3:return global_position+Vector3.UP*.2
	func resting()->bool:return true
	func clear(_a,_b)->bool:return true
	func watching(_a)->bool:return false
	func frighten(_a):frights+=1
	func tumble(_a,_way)->bool:
		falls+=1
		return true

func fresh(kind:String,at:Vector2,coat:=""):
	var a=A.add(kind,at,coat)
	a.cooldown=INF
	a.traits.merge({"timid":0.,"friendly":95.},true)
	return a

func until(f:Callable,n:int)->bool:return await c.wait_until(f,n)

func test(check):
	c=check
	g=c.g
	A=g.animals
	var expect:Callable=c.expect
	seed(5)
	# --- Every clip, noise and coat that a species file mentions.
	for id in ["corgi","peacock","peahen"]:
		var d:Dictionary=A.species[id]
		var moves:Dictionary=A.moves(d.body)
		var bad:=[]
		for k in d.sounds:
			if not moves.has(k) and k!="whine":bad.append(k)
			for s in d.sounds[k].play:if A.Noises.stream(s)==null:bad.append(s)
		for k in d.get("greets",[])+d.get("takes",{}).keys():if not moves.has(k):bad.append(k)
		expect.call(bad.is_empty(),"%s has everything it needs %s"%[d.name,bad])
		expect.call(A.Creature.model(d.body).coats.size()>1,"%s comes in %s"%[d.name,", ".join(A.Creature.model(d.body).coats)])
	expect.call(["corgi_bed","peacock_perch","peahen_nest"].all(func(k):
		var e:Dictionary=g.World.Cat.entries[k]
		return e.variants.keys().all(func(v):return v in A.Creature.model(A.species[e.home.species].body).coats)),"Every bed is in the colour of whoever sleeps in it")
	# --- They come with the furniture.
	var bed=c.thing("corgi_bed","Tricolour",Vector2(10,-10))
	var perch=c.thing("peacock_perch","White",Vector2(-10,-10))
	var nest=c.thing("peahen_nest","Brown",Vector2(-6,-12))
	var bowl=c.thing("dog_bowl","Silver",Vector2(6,-10))
	bowl.state="Dinner"
	c.lawn([bed,perch,nest,bowl],24,func(doc):for e in doc.world.edges:e.landscape="Empty")
	await c.get_tree().physics_frame
	g.mess.enter(g)
	g.jump_to(Vector2(20,-20))
	g.minutes=floorf(g.minutes/1440.)*1440.+720.
	g.delivery.desks=[]
	A.floor_changed()
	A.due.clear()
	var by:={}
	for a in A.list:by[a.kind]=a
	expect.call(A.list.size()==3 and by.has("corgi") and by.has("peacock") and by.has("peahen"),"A bed, a perch and a nest bring one each")
	expect.call(by.corgi.body.coat=="Tricolour" and by.peacock.body.coat=="White" and by.corgi.title!="","In the right colours, and called "+by.corgi.title)
	await until(func():return by.peacock.body.clip=="roost",30)
	expect.call(by.peacock.global_position.y>1.2 and by.peacock.body.clip=="roost","He starts on his perch %.2f"%by.peacock.global_position.y)
	# --- A bowl.
	var dog=by.corgi
	dog.clear()
	dog.cooldown=INF
	dog.hunger=1.
	A.company.do("bowl",dog)
	expect.call(await until(func():return A.company.count.bowls>0,1500) and dog.hunger<.2,"Finds its dinner")
	# --- At somebody's heels.
	A.clear()
	var p=g.behaviour.spawn("","","",Vector2(0,0))
	p.mind.needs={}
	p.direct("Stay")
	dog=fresh("corgi",Vector2(6,2))
	A.company.heel(dog,p,g.behaviour.elapsed+40.)
	expect.call(await until(func():return dog.here.distance_to(p.here)<1.9,900),"Comes to heel %.1f"%dog.here.distance_to(p.here))
	p.go(g.world.routes.safe(Vector2(-13,6)),.5)
	var most:=[0.]
	await until(func():
		most[0]=maxf(most[0],dog.here.distance_to(p.here))
		return not p.moving(),1500)
	expect.call(most[0]<6.5 and p.here.distance_to(Vector2(-13,6))<2.,"And goes along with them, never more than %.1f m behind"%most[0])
	expect.call(await until(func():return dog.here.distance_to(p.here)<2.1 and dog.now.get("do","")=="rest",500),"And waits when they do")
	# --- A ball.
	dog.clear()
	p.direct("Explore")
	p.halt()
	p.cooldown=INF
	expect.call(A.company.fetch(p,dog),"Somebody throws a ball")
	expect.call(await until(func():return dog.holding().get("asset","")=="tennis_ball",1200),"It gets it")
	expect.call(await until(func():return A.company.count.fetched>0,1200) and dog.here.distance_to(p.here)<2.,"And brings it back")
	var offered:Array=A.offers(p).map(func(o):return o[3])
	A.company.clear()
	dog.clear()
	dog.global_position=g.world.ground(p.here+Vector2(1.2,0))
	offered=A.offers(p).map(func(o):return o[3])
	expect.call("fetch" in offered and "stroke" in offered and "feed" in offered,"The player could do any of that %s"%[offered])
	# --- A treat, which is not a peanut.
	A.later.clear()
	await until(func():return p.action.is_empty(),400)
	dog.rest("sit",30.,{"bold":true})
	var before:int=A.count.fed
	expect.call(A.feed(p,dog) and await until(func():return A.count.fed>before,900),"It is fed a biscuit")
	# --- Two of them, and then the birds.
	dog.clear()
	var other=fresh("corgi",dog.here+Vector2(3,1))
	A.company.do("romp",dog)
	var went:=[0.]
	var from:Vector2=other.here
	expect.call(await until(func():
		went[0]=maxf(went[0],other.here.distance_to(from))
		return went[0]>2.5 and A.company.count.romps>0,1200),"They have a romp")
	A.remove(other)
	dog.clear()
	var gull=fresh("gull",dog.here+Vector2(5,0))
	A.company.do("chase",dog)
	expect.call(await until(func():return gull.now.get("do","")=="fly" or gull.aloft(),900),"It sees off a gull")
	A.remove(gull)
	dog.clear()
	var cat=fresh("cat",dog.here+Vector2(4,0))
	A.company.do("chase",dog)
	expect.call(await until(func():return cat.body.clip=="hiss",900) and await until(func():return dog.here.distance_to(cat.here)>3.,600),"A cat sees off the corgi")
	A.remove(cat)
	# --- Something to chew.
	dog.clear()
	var toy=A.lay({"asset":"squeaky_monkey","variant":"Pink","state":""},g.world.ground(dog.here+Vector2(2,2)),false)
	expect.call(toy!=null and A.company.odds("toy",dog)>0.,"It has seen the toy")
	A.company.do("toy",dog)
	expect.call(await until(func():return dog.body.clip=="chew",1200),"And has it")
	dog.clear()
	dog.drop_it()
	expect.call(g.world.objects.values().any(func(o):return o.f.get("model","")=="squeaky_monkey"),"And leaves it where it was")
	A.remove(dog)
	# --- The tail.
	var cock=fresh("peacock",p.here+Vector2(4,0),"Blue")
	var hen=fresh("peahen",p.here+Vector2(5,3))
	p.mind.erase("creature")
	A.company.do("show",cock)
	expect.call(await until(func():return cock.body.clip in ["fan","fan_turn","fan_rattle","fan_bow","fan_call"],600),"Up goes the tail")
	expect.call(p.mind.has("gaze") and p.mind.gaze.at.distance_to(cock.here)<1.,"People look")
	expect.call(hen.now.get("clip","") in ["admire","peck"],"She is having her lunch, or nearly")
	expect.call(await until(func():return cock.now.is_empty() and cock.todo.is_empty(),4000),"And puts it away again")
	var feathers:int=A.company.count.feathers
	for i in 60:A.company.shed(cock)
	expect.call(A.company.count.feathers-feathers==3,"Leaves three feathers about, and no more")
	# --- Something with no business there.
	var cries:=[]
	var heard:=func(a,far,about):cries.append([a.kind,far,about])
	A.cried.connect(heard)
	var m:=Runner.new()
	g.world.add_child(m)
	m.position=g.world.ground(cock.here+Vector2(9,0))
	A.quarry=[m]
	for i in 60:await c.get_tree().physics_frame
	expect.call(cries.is_empty(),"Nobody minds from over there")
	m.position=g.world.ground(cock.here+Vector2(2.2,0))
	m.velocity=Vector3(3,0,0)
	expect.call(await until(func():return cries.any(func(x):return x[0]=="peacock" and x[1]>40. and x[2]==m),120),"He screams the place down")
	expect.call(await until(func():return cock.body.clip=="fan_call",300),"With his tail up")
	A.remove(cock)
	A.remove(hen)
	# --- A nose. It walks about, goes out of sight, and is found all the same.
	cries.clear()
	A.scent.clear()
	var trail:=[Vector2(4,-2),Vector2(6,2),Vector2(8,6),Vector2(3,9),Vector2(-3,10),Vector2(-9,8)]
	m.position=g.world.ground(trail[0])
	for to in trail:
		for i in 90:
			var step:=Vector2(to-m.here).limit_length(.07)
			m.position=g.world.ground(m.here+step)
			m.velocity=Vector3(step.x,0,step.y)*60.
			await c.get_tree().physics_frame
			if m.here.distance_to(to)<.1:break
	m.velocity=Vector3.ZERO
	dog=fresh("corgi",Vector2(4.4,-2.6))
	dog.rotation.y=PI
	expect.call(A.scent[m].size()>20,"It leaves a trail, %d steps of it"%A.scent[m].size())
	expect.call(await until(func():return dog.hunt.doing=="trail",600),"The corgi picks it up")
	var near:=[INF]
	expect.call(await until(func():
		for t in trail.slice(1,4):if dog.here.distance_to(t)<1.3:near[0]=minf(near[0],dog.here.distance_to(t))
		return dog.hunt.doing=="found",1800) and near[0]<1.3,"Goes round by the way it went %s"%[near])
	expect.call(await until(func():return cries.any(func(x):return x[0]=="corgi"),200),"Tells everybody")
	expect.call(await until(func():return m.falls>0,900) and m.frights==0,"And knocks it over, out of love")
	# --- And what to do about it.
	dog.hunt.stop(0.)
	m.position=g.world.ground(dog.here+Vector2(3,0))
	A.scent.clear()
	await until(func():return dog.hunt.doing in ["found","chase"],300)
	var roll=A.lay({"asset":"sausage_roll","variant":"","state":""},g.world.ground(dog.here+Vector2(0,3)),false)
	expect.call(await until(func():return dog.hunt.doing=="treat",200),"A sausage roll is a different matter")
	expect.call(await until(func():return not g.world.objects.has(roll.f.id),900),"It eats it")
	m.position=g.world.ground(dog.here+Vector2(1.5,0))
	m.velocity=Vector3(4,0,0)
	var falls:int=m.falls
	for i in 600:await c.get_tree().physics_frame
	expect.call(m.falls==falls and not dog.hunting(),"And has forgotten what it was doing")
	A.cried.disconnect(heard)
	A.quarry=[]
	m.queue_free()
	A.clear()
	# --- A morning of all of them together, left to themselves.
	g.world.plan.animals={}
	for x in [["corgi",5],["peacock",1],["peahen",2],["cat",1],["gull",2]]:
		for i in x[1]:A.add(x[0],Vector2(randf_range(-9,9),randf_range(-9,9)))
	g.speed=4
	var clips:={}
	await until(func():
		for a in A.list:clips[a.body.clip]=true
		return false,3600)
	g.speed=1
	print("INFO %s"%[A.company.count])
	print("INFO clips seen: %s"%", ".join(clips.keys()))
	expect.call(clips.size()>22,"They find plenty to do, %d sorts of thing"%clips.size())
	expect.call(A.list.filter(func(a):return a.kind=="corgi").size()==5,"And are all still there")
	print("pet checks: %d failures"%c.failed)
	c.get_tree().quit(int(c.failed>0))
