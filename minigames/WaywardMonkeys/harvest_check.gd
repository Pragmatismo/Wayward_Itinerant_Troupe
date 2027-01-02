extends RefCounted
## What a stage at Furrow's End does that the others do not: who has the morning off, whose cap it is, and
## getting hold of the things that are not lying about on a table.
var c
var g
var m

func all(model:String,look:="")->Array:
	return g.world.objects.values().filter(func(o):return o.f.get("model","")==model and (look=="" or look in o.f.get("variant","")))

func test(check):
	c=check
	g=c.g
	m=g.monkey
	var l:Dictionary=g.level
	var here:=0
	for p in g.people:
		var id:String=g.known(p)
		if not id:continue
		c.expect(p.visible==(id not in l.get("not_yet",[])),"%s has %scome"%[id,"" if p.visible else "not "])
		here+=int(p.visible)
	print("INFO ",here," of its own people in")
	var dogs:Array=g.animals.list.filter(func(a):return a.kind=="collie")
	var off:bool="collie" in l.get("resting",[])
	c.expect(dogs.size()==3 and dogs.all(func(a):return (a.hunt.full==INF)==off),"The dogs are %s"%("in bed" if off else "up"))
	g.animals.quarry=[]
	m.scare.lucky=INF
	# Everything that only comes from one place can be got at from there.
	for w in g.stage.wants:
		if w.has("whose"):await cap(w)
		elif w.has("asset"):await lift(w)
	m.scare.lucky=0.
	m.scare.relax()
	m.loot.give_all_back()
	g.stage.look()
	g.stage.seconds=0.
	g.stage.running=false
	g.stage.clock.text="0:00.0"
	g.stage.lost=0.
	await c.put_home(180.)

# Stood next to one, it can have it.
func lift(w:Dictionary):
	var S=g.main.saga.get_script()
	var ones:Array=g.world.objects.values().filter(func(o):return o.prop and S.suits(w,g.animals.thing(o)) and o.f.id not in m.loot.hoard)
	if ones.is_empty():return
	# Anything nailed up wants a horse. yard_check.gd does those.
	var loose:Array=ones.filter(func(q):return q.f.id not in m.loot.nailed or q.node.global_position.y>5.)
	if loose.is_empty():return
	var o=loose[0]
	var at:Vector3=o.node.global_position
	# What it is standing on is only solid from near by.
	g.solid.follow(Vector2(at.x,at.z),1.,true)
	await c.frames(3)
	var tries:=[]
	for i in 8:
		for far in [.3,.5]:
			var q:Vector3=at+Vector3(cos(i*TAU/8.)*far,.35,sin(i*TAU/8.)*far)
			var hit:Dictionary=m.tricks.ray(q,q+Vector3.DOWN*1.1)
			var y:float=hit.position.y if hit else g.world.ground(Vector2(q.x,q.z)).y
			if at.y-y<.7:tries.append(Vector3(q.x,y+.04,q.z))
	var got:=false
	for q in tries:
		m.tricks.done()
		m.position=q
		m.velocity=Vector3.ZERO
		g.solid.follow(m.here,1.,true)
		await c.frames(12)
		var t:Dictionary=m.loot.seek()
		if t and S.suits(w,t.what):
			got=m.loot.take(t)
			break
	c.expect(got,"%s can be reached, at %s, %d ways"%[w.name,at,tries.size()])
	for slot in m.loot.order.duplicate():m.loot.give_back(m.loot.let_go(slot))

# His, and not just anybody's.
func cap(w:Dictionary):
	var S=g.main.saga.get_script()
	var p=g.people.filter(func(q):return q.identity.name==w.whose)[0]
	var rows:Array=m.loot.on(p).filter(func(r):return r.who==p and r.what.asset==w.asset[0])
	c.expect(rows.size()==1 and S.suits(w,rows[0].what),"%s has his hat on"%w.whose)
	c.expect(not S.suits(w,S.named(w.show)),"Another like it will not do")
