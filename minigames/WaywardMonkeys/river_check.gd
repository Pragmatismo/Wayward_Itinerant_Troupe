extends RefCounted
## The river: water that goes somewhere, things on it that give, people who can be landed on and trodden
## on, and vines.
var c
var g
var m
var A

func test(check):
	c=check
	g=c.g
	m=g.monkey
	A=g.afloat
	m.scare.lucky=1e9
	g.animals.quarry=[]
	await water()
	await floats()
	await vines()
	await adrift()
	await teeth()

func busy(check):
	c=check
	g=c.g
	m=g.monkey
	A=g.afloat
	m.scare.lucky=1e9
	g.animals.quarry=[]
	await bathers()
	await bankside()

func water():
	c.expect(A.waters.size()==1 and A.waters[0].moves,"One river, and it goes somewhere")
	var w=A.waters[0]
	var box:Rect2=load("res://plan.gd").WorldData.box(g.world.plan.world)
	var mid:Array=w.cells.filter(func(q):return w.room(w.middle(q))>3.)
	c.expect(mid.filter(func(q):return w.flow[q].x>0.).size()>mid.size()*.95,"All the same way")
	# A leaf, from one end to the other.
	var at:Vector2=w.middle(mid.reduce(func(a,b):return a if a.x<b.x else b))
	for i in 6000:
		at+=w.going(at)*.1
		if w.room(at)<1.:at+=w.off(at)*.04
	c.expect(at.x>box.end.x-4.,"A leaf gets to the other end of it: %s of %.1f, %s %s"%[at,box.end.x,w.going(at),w.room(at)])

func floats():
	c.expect(A.floats.size()>=12,"%d things floating"%A.floats.size())
	var start:Array=A.floats.map(func(f):return f.at)
	await c.frames(900)
	var gone:Array=range(start.size()).map(func(i):return start[i].distance_to(A.floats[i].at))
	c.expect(gone.any(func(d):return d>.4) and A.floats.all(func(f):return f.at.distance_to(f.home)<7. and f.w.has(f.at)),"They drift, and not far: %s"%[A.floats.filter(func(f):return f.at.distance_to(f.home)>=7. or not f.w.has(f.at)).map(func(f):return [f.o.f.model,f.home,f.at])])
	# Can it be crossed without getting wet? From anything near one side to anything near the other, a jump at a time.
	var spots:Array=A.floats.map(func(f):return [f.home,A.wide(f)])
	for o in g.world.objects.values():if o.f.get("model","") in ["river_rock","fallen_trunk"]:spots.append([o.at,1.2])
	for v in A.vines.list:spots.append([Vector2(v.top.x,v.top.z),1.4])
	for l in g.lanes:spots.append([l.deck,.3])
	var side:=func(q:Vector2)->float:return signf(q.y-A.waters[0].cells.filter(func(k):return k.x==roundi(q.x*2.)).reduce(func(s,k):return s+(k.y+.5)*.5,0.)/maxf(1.,A.waters[0].cells.filter(func(k):return k.x==roundi(q.x*2.)).size()))
	var north:Array=g.lanes.filter(func(l):return side.call(l.deck)<0.).map(func(l):return l.deck)
	var seen:={}
	var queue:=[]
	for q in north:
		seen[q]=true
		queue.append([q,.3])
	while queue:
		var from:Array=queue.pop_back()
		for s in spots:
			if seen.has(s[0]) or from[0].distance_to(s[0])-from[1]-s[1]>3.2:continue
			seen[s[0]]=true
			queue.append(s)
	c.expect(g.lanes.any(func(l):return side.call(l.deck)>0. and seen.has(l.deck)),"There is a way over with dry feet")
	# --- It gives ----------------------------------------------------------
	var soft=A.floats.filter(func(f):return f.d.how=="bed" and f.d.get("bounce",1.)>0. and f.riders.all(func(r):return r==null))[0]
	var n:int=A.count.struck
	c.press("jump")
	m.ask()
	var high:float=await drop(soft,1.6)
	c.press("jump",false)
	m.let_go()
	c.expect(high>1.0 and A.count.struck>n and m.rafting.count.bounced>0,"Off an air bed and %.1f up again"%high)
	var flat=A.floats.filter(func(f):return f.d.get("moored",false))[0]
	await drop(flat,.5)
	c.expect(m.standing and m.rafting.below()!=null,"And stands on a raft")
	# Off it goes, with the monkey on it.
	flat.v=Vector2(.9,0)
	flat.fall=-.6
	var from:Vector3=m.position
	var was:Vector2=flat.at
	await c.frames(60)
	var went:Vector2=flat.at-was
	c.expect(m.standing and went.length()>.25 and Vector2(m.position.x-from.x,m.position.z-from.z).distance_to(went)<.15,"Where the raft goes, it goes: %.2f and %.2f"%[went.length(),Vector2(m.position.x-from.x,m.position.z-from.z).length()])

# Onto the middle of something from this far up. How far up it gets after that.
func drop(f,high:float)->float:
	var at:Vector3=f.o.node.global_transform*Vector3(0,.25,.05)
	if f.d.how=="ring":at=f.o.node.global_transform*Vector3(A.wide(f)*.7,.2,0)
	await c.put(at.x,at.z,0.)
	m.position=Vector3(at.x,at.y+high,at.z)
	m.velocity=Vector3.ZERO
	m.standing=false
	A.follow(m.here)
	var most:=-INF
	var down:=false
	for i in 80:
		await c.frames(1)
		if m.hard==0. and m.velocity.y>.5:down=true
		if down:most=maxf(most,m.position.y-at.y)
		if m.standing:break
	return most

func vines():
	var list:Array=A.vines.list.filter(func(v):return not A.Cat.entries[v.o.f.model].get("people",false))
	c.expect(list.size()>=6,"%d vines"%list.size())
	var v=list.filter(func(q):return q.long>2.8)[0]
	await c.put(v.top.x,v.top.z,0.)
	m.position=v.top+Vector3.DOWN*(v.long*.7)+Vector3(-.35,-.44,0)
	m.velocity=Vector3(3.,1.,0)
	m.standing=false
	g.eye.yaw=0.
	c.press("grab")
	c.expect(await c.until(func():return m.tricks.doing=="vine",20) and is_same(v.held,m),"Hold of a vine")
	var wide:=0.
	# With it, every time.
	for i in 300:
		var right:bool=m.rafting.go.x>0.
		c.press("right",right)
		c.press("left",not right)
		await c.frames(1)
		wide=maxf(wide,absf(v.d.x))
		if m.tricks.doing!="vine":break
	c.expect(m.tricks.doing=="vine" and wide>.45,"Pushing swings it, %.2f"%wide)
	var at:float=m.rafting.down
	c.press("right",false)
	c.press("left",false)
	c.press("scramble")
	await c.frames(40)
	c.press("scramble",false)
	c.expect(m.rafting.down<at-.5,"Over goes up it")
	await c.until(func():return m.rafting.go.length()>3. and v.d.y<-.9 or m.tricks.doing!="vine",300)
	var from:Vector2=m.here
	c.press("grab",false)
	await c.frames(2)
	c.expect(m.tricks.doing=="" and v.held==null,"And lets go")
	await c.until(func():return m.standing or m.wet,120)
	c.expect(m.here.distance_to(from)>1.2,"%.1f metres, through the air"%m.here.distance_to(from))

# --- Dropped in -------------------------------------------------------------------

func adrift():
	var w=A.waters[0]
	var from:Vector2=w.nearest(Vector2(-12.,0.),3.)
	var o=g.animals.lay({"asset":"hat","variant":"Sun hat","state":""},Vector3(from.x,w.level,from.y))
	A.wash(o)
	c.expect(A.lost.size()==1,"A hat goes in")
	await c.frames(60*20)
	c.expect(o.at.x>from.x+2. and w.has(o.at) and absf(o.node.global_position.y-w.level)<.1,"And off down the river: %.1f metres"%(o.at.x-from.x))
	g.world.remove_prop(o)
	await c.frames(2)
	c.expect(A.lost.is_empty(),"Until somebody has it")

# --- What lives here ---------------------------------------------------------------

func teeth():
	var gulls:Array=g.animals.list.filter(func(a):return a.kind=="gull")
	c.expect(gulls.size()>=3 and gulls.all(func(a):return a.def.has("swoops")) and "gull" not in g.level.get("calm",[]),"%d gulls, and nobody has told them to behave"%gulls.size())
	var pike=g.animals.list.filter(func(a):return a.kind=="pike")
	if not c.expect(pike.size()==1,"Something in the deep part"):return
	pike=pike[0]
	var L=pike.hunt
	g.animals.quarry=[m]
	m.scare.lucky=0.
	m.scare.spare=0.
	L.bored=-INF
	await c.frames(30)
	c.expect(pike.global_position.y<L.r.level-.4,"Well down")
	# A swim, with something in its mouth.
	var at:Vector2=L.r.nearest(pike.here+Vector2(5.,0),2.)
	await c.put(at.x,at.y,0.)
	m.position=Vector3(at.x,L.r.level-.2,at.y)
	m.loot.take({"what":{"asset":"apple","variant":"","state":""},"from":Transform3D(Basis(),m.position),"at":m.position,"kind":"gift"})
	c.expect(m.loot.has(),"Something to lose")
	c.press("forward")
	c.expect(await c.until(func():return L.doing=="coming",400),"It is noticed")
	var high:=-INF
	var bit:bool=await c.until(func():return m.scare.count.get("bitten",0)>0,900)
	c.press("forward",false)
	c.expect(bit,"And it is not quick enough: %s %.1f"%[L.doing,pike.here.distance_to(m.here)])
	for i in 50:
		await c.frames(1)
		high=maxf(high,m.position.y-L.r.level)
	c.expect(high>1.2 and not m.loot.has(),"Out of the water, %.1f metres, and without the apple"%high)
	await c.frames(60)
	c.expect(A.lost.size()>0 or g.world.objects.values().any(func(o):return o.f.get("model","")=="apple"),"Which floats")
	# Standing about on top of it is not much better.
	m.scare.lucky=0.
	m.scare.spare=0.
	L.stop(0.)
	L.bored=-INF
	var f=A.floats.filter(func(q):return not q.d.get("moored",false) and q.d.how=="bed" and q.home.distance_to(L.home())<16.)[0]
	var n:int=L.count.bumped
	for i in 3:
		await drop(f,.3)
		m.velocity=Vector3.ZERO
		await c.until(func():return L.count.bumped>n or m.wet or not m.standing,60*25)
		if L.count.bumped>n:break
		m.scare.spare=0.
		L.bored=-INF
	c.expect(L.count.bumped>n,"Somebody is knocking from underneath, %s %s"%[L.doing,m.standing])
	c.expect(await c.until(func():return not m.standing,20),"And up it goes")
	m.scare.lucky=1e9
	g.animals.quarry=[]
	L.stop(99.)

# --- With people in it -----------------------------------------------------------

func bathers():
	var some:Array=g.people.filter(func(p):return p.visible and p.mind and not p.mind.has("shift") and p!=g.player)
	c.expect(some.size()>=6 and some.any(func(p):return p.swim.dip!=null),"%d of %d in it already"%[some.filter(func(p):return p.swim.dip!=null).size(),some.size()])
	var who:Array=some.slice(0,6)
	for p in who:
		p.halt()
		p.mind.erase("flow")
	# One thing at a time.
	for x in g.animals.list:if x.def.has("lurks"):x.hunt.nip=INF
	# Every one of them, and out again.
	for want in ["jump","ring","bed","sticks","handstand","swing"]:
		var p=who.pop_front()
		if p==null:break
		var list:Array=g.lanes.filter(func(l):return A.possible(l,want))
		if not c.expect(not list.is_empty(),"Somewhere to %s"%want):continue
		g.behaviour.cancel(p)
		p.halt()
		p.action={}
		if p.job:p.job.finish()
		p.mind.erase("flow")
		g.pastimes.changing.drop(p)
		list.shuffle()
		var off:=false
		for lane in list:
			p.position=g.world.ground(A.bank(lane).deck)
			off=A.take(p,lane,want)
			if off:break
		if not c.expect(off,"%s goes for a %s"%[p.identity.name,want]):continue
		var d=p.swim.dip
		d.left=2
		var did:={}
		var good:Array={"jump":["air"],"ring":["ride"],"bed":["ride"],"sticks":["dive_for"],"handstand":["handstand"],"swing":["rope_off"]}[want]
		await c.until(func():
			did[d.doing]=true
			return good.all(func(k):return did.has(k)) or p.swim.dip==null,60*50)
		c.expect(good.all(func(k):return did.has(k)),"And does: %s"%[did.keys()])
		if want in ["ring","bed"]:await soft_landing(p,d)
		elif want=="handstand":await head(p,d)
		if p.swim.dip:
			p.swim.leave(p)
			c.expect(await c.until(func():return p.swim.dip==null,60*70) and g.world.terrain.depth(p.here)<.8,"And out: %s %s %.2f deep %s"%[d.doing,p.here,g.world.terrain.depth(p.here),[p.swim.dip==null,d.since,d.ending,d.again,d.lane.deck]])

func soft_landing(p,d):
	var n:int=A.count.struck
	var f=d.f
	d.hold=99.
	await c.until(func():return d.doing=="ride" and not d.lounging.is_empty(),60)
	var at:Vector3=p.body.rig.global_transform*p.body.rig.get_bone_global_pose(p.body.rig.find_bone("spine_2" if p.body.rig.find_bone("spine_2")>=0 else "hips")).origin
	await c.put(at.x,at.z,0.)
	m.position=Vector3(at.x,f.w.level+1.5,at.z)
	m.velocity=Vector3.ZERO
	m.standing=false
	A.follow(m.here)
	c.expect(await c.until(func():return d.lounging.ends_with("_oof") or d.doing=="sink",70) and A.count.struck>n,"Landed on: %s %s"%[d.lounging,d.doing])
	for i in 3:d.landed_on(5.)
	c.expect(d.doing=="sink" and f.riders[0]!=p,"Once too often, and in they go")

func head(p,d):
	d.hold=99.
	d.start("tread")
	await c.frames(40)
	var n:int=A.count.dunked
	var at:Vector3=d.crown()
	await c.put(at.x,at.z,0.)
	m.position=d.crown()+Vector3.UP*.9
	m.velocity=Vector3.ZERO
	m.standing=false
	A.follow(m.here)
	c.expect(await c.until(func():return A.count.dunked>n,60) and d.doing=="under","Somebody's head, and under it goes")
	await c.until(func():return d.doing=="tread" or p.swim.dip==null,200)
	c.expect(p.swim.dip==null or d.y>A.waters[0].level-d.TOP*d.size()-.2,"And up again")

# --- And beside it ---------------------------------------------------------------------

func bankside():
	var guard:Array=g.people.filter(func(p):return p.mind and p.mind.has("shift") and p.mind.shift.job.id=="lifeguard")
	if c.expect(guard.size()==1,"Somebody to disapprove"):
		var p=guard[0]
		var seat=g.world.objects.values().filter(func(o):return o.f.model=="lifeguard_chair")[0]
		c.expect(await c.until(func():return p.job and p.job.phase!="approach" and m.people.head(p).y>2.2,60*200),"He goes up the chair, sooner or later: %s"%p.mind.why)
	var angler:Array=g.people.filter(func(p):return p.identity.name=="Walter Creel")
	if c.expect(angler.size()==1,"Somebody fishing"):
		c.expect(await c.until(func():return g.pastimes.of(angler[0]).get("party",{}).get("def",{}).get("id","")=="gone_fishing",60*30),"And that is all he is doing: %s"%angler[0].mind.why)
		c.expect(not angler[0].mind.has("changed"),"With his clothes on")
	c.expect(g.people.any(func(p):return p.mind.get("changed",{}).get("tag","")=="swimming" and (p.outfit.get("extras",{}).has("face") or p.outfit.get("outer",{}).has("head"))),"Somebody has kept their glasses on")
