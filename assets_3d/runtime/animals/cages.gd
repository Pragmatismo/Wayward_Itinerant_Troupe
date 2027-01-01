extends RefCounted
signal opened(cage,by)    # by is whoever did it, or nothing
## Animals that live in something with a door on it, and what happens when somebody opens it.
## A kit says so with keeps:
##   {"species":"budgie","spots":[[x,y,z,yaw]...],"states":["Shut","Open"],"out":[x,z]}
## with one animal for each spot, or keeps by variant. coats is which it may be, size how big, does
## what it gets up to in there, latch where the latch is, and calm leaves it with nothing to hunt. Anything that undoes latches (undoes in its
## file) goes round the rest of the shop once it is out.
const Cat=preload("res://catalog.gd")
const ROUND:=13.         # metres it looks for the next one
const LATER:=1.6         # seconds before it starts
const AWAY:=170.         # hotel minutes before they think of their supper
const ESCAPES:=.0003     # how likely it is to let itself out, each second
var h                    # animals.gd
var g
var list:=[]             # {"o","keeps","who","open","since"}
var count:={"opened":0,"out":0,"back":0}

func setup(herd):
	h=herd
	g=h.g

static func keeps(f:Dictionary)->Dictionary:
	var k:Dictionary=Cat.entries.get(f.get("model",""),{}).get("keeps",{})
	return k.get(f.get("variant",""),{}) if k and not k.has("species") else k

func clear():list.clear()

func enter():
	clear()
	for o in g.world.objects.values():
		var k:=keeps(o.f)
		if k.is_empty() or not h.species.has(k.species) or not is_instance_valid(o.node):continue
		var c:={"o":o,"keeps":k,"who":[],"open":false,"since":0.}
		seed(hash(o.f.id))
		var coats:Array=k.get("coats",h.species[k.species].get("coats",[]))
		var names:Array=h.species[k.species].names.duplicate()
		names.shuffle()
		for i in k.spots.size():
			var a=h.add(k.species,o.at,coats[(i+hash(o.f.id))%coats.size()] if coats else "",o.f.name if k.spots.size()==1 and o.f.name!=Cat.entries[o.f.model].title else names[i%names.size()] if names else "")
			if a==null:break
			# Too young to mind about anything.
			if k.get("calm",false):a.hunt=null
			if k.has("size"):
				a.traits.size=k.size
				a.body.scale=Vector3.ONE*a.def.get("size",1.)*k.size
			a.home={"at":o.at,"id":o.f.id,"cage":c,"spot":i}
			c.who.append(a)
			put_in(a,c)
		randomize()
		list.append(c)
		if c.who and o.f.state==k.states[1]:g.world.change(o,k.states[0])

func spot(a,c:Dictionary)->Transform3D:
	var s:Array=c.keeps.spots[a.home.spot]
	return c.o.node.global_transform*Transform3D(Basis(Vector3.UP,deg_to_rad(s[3] if s.size()>3 else 0.)),Vector3(s[0],s[1],s[2]))

func put_in(a,c:Dictionary):
	a.clear()
	a.empty_hands()
	a.pen=c
	a.loose=-INF
	a.alarm=0.
	var at:=spot(a,c)
	a.global_position=at.origin
	a.rotation.y=at.basis.get_euler().y
	if a.body.has_method("coil"):a.body.coil(at.origin,.25,2.2)
	pass_time(a)

# What there is to do in there.
func pass_time(a):
	var able:Array=a.pen.keeps.get("does",["stand","roost","preen","sit","sleep","groom","eat","lie","sniff","taste","bob","talk","flap","look_out"]).filter(func(c):return a.body.has_clip(c))
	var pick:String=able.pick_random()
	a.body.play(pick,1.,.4,true)
	a.idle_left=randf_range(3.,9.) if pick!="sleep" else randf_range(8.,20.)
	if pick=="talk":h.company.repeat(a,true)

func inside(a,dt:float):
	a.idle_left-=dt
	# It has had nothing to do all week but look at that latch.
	if a.def.get("undoes",0.)>0. and randf()<dt*h.temper.get(a.kind,{}).get("escapes",ESCAPES):return open(a.pen,a)
	if a.idle_left<=0.:pass_time(a)
	# Somebody at the glass is the best thing that has happened all day.
	if a.looking<=0. and randf()<dt*.5:
		for p in h.about(a.global_position,3.):if randf()<.5:a.regard(p)

func near(at:Vector3,far:=1.3)->Dictionary:
	var best:={}
	var least:=far
	for c in list:
		if c.open or c.who.is_empty() or not is_instance_valid(c.o.node):continue
		var q:Vector3=c.o.node.global_transform.affine_inverse()*at
		var box:AABB=c.o.node.mesh.get_aabb()
		var d:float=q.distance_to(q.clamp(box.position,box.end))
		if d<least:
			least=d
			best=c
	return best

func doorway(c:Dictionary)->Vector2:
	var out:Array=c.keeps.get("out",[0,.8])
	var q:Vector3=c.o.node.global_transform*Vector3(out[0],0,out[1])
	return Vector2(q.x,q.z)

func open(c:Dictionary,by=null):
	if c.open or not is_instance_valid(c.o.node):return
	c.open=true
	c.since=g.minutes
	count.opened+=1
	g.world.change(c.o,c.keeps.states[1])
	var i:=0
	for a in c.who:
		if not is_instance_valid(a) or a.pen!=c:continue
		h.later.append([g.behaviour.elapsed+.25+i*randf_range(.12,.34)*(1. if c.who.size()<5 else .6),burst.bind(a,c,by,i==0)])
		i+=1
	if i:g.note("Something has got out")
	opened.emit(c,by)

# Out, and as far as possible.
func burst(a,c:Dictionary,by,first:bool):
	if not is_instance_valid(a) or a.pen!=c:return
	count.out+=1
	a.pen=null
	a.loose=g.minutes
	a.pest=maxf(a.pest,.3)
	a.clear()
	var front:Vector2=h.stand(a,doorway(c))
	var bold:={"scared":true,"daring":true}
	a.say("happy" if randf()<.5 else "cross")
	a.noise("call",null)
	if a.flies():
		if a.global_position.y-g.world.ground(a.here).y>.3:a.hop(g.world.ground(front)+Vector3.UP*.9,bold)
		if first and a.def.get("undoes",0.)>randf() and others(a):
			a.call_(tour.bind(a))
			return
		a.fly_to(h.landing(a,front+(front-c.o.at).normalized().rotated(randf_range(-1.,1.))*randf_range(6.,16.),true),bold)
		return
	a.hop(g.world.ground(front),bold)
	if a.def.family=="snakes":
		# No hurry. Everybody else is in one.
		a.call_(func():h.company.lurk(a))
		return
	var at:=front
	for i in randi_range(2,4):
		var to:Vector2=h.stand(a,at+(front-c.o.at).normalized().rotated(randf_range(-1.2,1.2))*randf_range(4.,9.))
		if a.walk_to_from(at,to,true,bold):at=to

func others(a)->Array:
	var out:=list.filter(func(c):return not c.open and c.who and is_instance_valid(c.o.node) and c.o.at.distance_to(a.here)<ROUND and way_there(a,c))
	# It is not stupid. That one goes last.
	out.sort_custom(func(p,q):return p.o.at.distance_to(a.here)+50.*float(p.keeps.species in a.def.get("fears",[]))<q.o.at.distance_to(a.here)+50.*float(q.keeps.species in a.def.get("fears",[])))
	return out

# Without going all the way round the outside.
func way_there(a,c:Dictionary)->bool:
	var path:PackedVector2Array=g.world.routes.route(g.world.routes.safe(a.here),g.world.routes.safe(doorway(c)),.8,0.)
	var far:=0.
	for i in range(1,path.size()):far+=path[i].distance_to(path[i-1])
	return path.size()>0 and far<ROUND*1.7

# It has watched how it is done for long enough.
func tour(a):
	var left:=others(a)
	if left.is_empty():
		a.say("happy")
		a.fly_to(h.landing(a,a.here+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(8.,16.),true),{"daring":true})
		return
	var c:Dictionary=left[0]
	var bold:={"bold":true,"daring":true}
	var box:AABB=c.o.node.mesh.get_aabb()
	var latch:Array=c.keeps.get("latch",[0,box.end.y,box.end.z*.5])
	a.fly_to(c.o.node.global_transform*Vector3(latch[0],latch[1],latch[2]),bold.merged({"tight":true}))
	a.call_(func():if is_instance_valid(c.o.node):a.rotation.y=atan2(doorway(c).x-c.o.at.x,doorway(c).y-c.o.at.y),bold)
	a.rest("unlatch",.9,bold)
	a.call_(func():
		open(c,a)
		a.say("happy"),bold)
	a.rest("bob",.7,bold)
	a.call_(tour.bind(a),bold)

# Home time. False if it cannot get there.
func go_home(a)->bool:
	var c:Dictionary=a.home.cage
	if not is_instance_valid(c.o.node) or not c.open:return false
	var to:=spot(a,c).origin
	if a.flies():a.fly_to(to,{"tight":true})
	else:
		var front:Vector2=h.stand(a,doorway(c))
		if front.distance_to(a.here)>.5 and not a.walk_to(front):return false
		a.hop(to)
	a.call_(func():
		count.back+=1
		put_in(a,c)
		shut(c))
	return true

func shut(c:Dictionary):
	if c.open and c.who.all(func(a):return not is_instance_valid(a) or a.pen==c):
		c.open=false
		g.world.change(c.o,c.keeps.states[0])

# Everybody in, as if nothing had happened.
func tidy():
	for c in list:
		for a in c.who:if is_instance_valid(a) and a in h.list and a.pen!=c:put_in(a,c)
		if is_instance_valid(c.o.node):shut(c)

func homesick(a)->bool:return a.home.has("cage") and a.pen==null and g.minutes-a.loose>AWAY
