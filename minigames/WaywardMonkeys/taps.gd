extends RefCounted
## Taps somebody has left a hose on. Turn one on and the other end of it goes off like a snake, and whoever is in the
## way is soaked. Anybody who is after the monkey goes flat on their face in it, and lets go of whatever was in their
## hand. Anybody else shrieks and loses their hat.
##
## Any kit with squirts in it is one: tap, where the handle is; from, how far in front the loose end gets to; up, how
## high that holds its head; far, how far the water goes; wide, how many degrees either side it swings; and for, seconds.
## It has an Off and an On. Metres.
const Cat=preload("res://catalog.gd")
const REACH:=.62
const HIGH:=.9
const WIDE:=.46          # of the middle of it is wet
const DRY:=5.            # and nobody is soaked twice running
const Spray=preload("res://spray.gd")
var g
var list:=[]             # {"o","d" squirts,"at" the handle,"left" seconds of it,"spray","aim"}
var wet:={}              # who -> when they will be worth soaking again
var count:={"on":0,"down":0,"soaked":0}

func setup(game):
	g=game
	for o in g.world.objects.values():
		if o.prop or not is_instance_valid(o.node):continue
		var d=Cat.entries.get(o.f.get("model",""),{}).get("squirts")
		if d is Dictionary:list.append({"o":o,"d":d,"at":o.node.global_transform*Vector3(d.tap[0],d.tap[1],d.tap[2]),"left":0.,"spray":null,"aim":0.})

func clear():
	for t in list:
		if t.spray:t.spray.clear()
		if t.left>0. and is_instance_valid(t.o.node):look(t,"Off")
	list.clear()

func look(t:Dictionary,state:String):t.o.node.mesh=Cat.mesh("%s|%s|%s"%[t.o.f.model,t.o.f.get("variant","Default"),state])

func near(p:Vector3)->Dictionary:
	for t in list:if Vector2(t.at.x-p.x,t.at.z-p.z).length()<REACH and absf(t.at.y-p.y)<HIGH:return t
	return {}

func turn(p:Vector3)->bool:
	var t:=near(p)
	if t.is_empty():return false
	if t.left>0.:t.left=minf(t.left,.01)
	else:
		t.left=float(t.d.for)
		t.aim=0.
		count.on+=1
		look(t,"On")
		if g.menu:g.menu.tell("tap","It is on. Stand behind it, and let them come to you",4.,2)
	g.animals.noises.play(["splash_small_1","splash_small_2"],t.at,.8,16.)
	return true

func tick(dt:float):
	for t in list:
		if t.left<=0.:continue
		t.left-=dt
		if t.left<=0.:
			look(t,"Off")
			t.spray.clear()
			t.spray=null
			continue
		if t.spray==null:t.spray=Spray.new(g)
		t.aim+=dt
		var b:Basis=t.o.node.global_basis.orthonormalized()
		var swing:=deg_to_rad(t.d.wide)*sin(t.aim*1.9)
		var ahead:=(b*Vector3(sin(swing),0,cos(swing))).normalized()
		var base:Vector3=t.o.node.global_position
		var out:=(b*Vector3(sin(swing*.4),0,cos(swing*.4))).normalized()*float(t.d.from)
		var end:Vector3=g.world.ground(Vector2(base.x+out.x,base.z+out.z))+Vector3.UP*(float(t.d.up)+.06*sin(t.aim*13.))
		t.spray.lay(base+b*Vector3(0,.1,.1),end,.10)
		var full:=smoothstep(0.,.5,t.aim)*smoothstep(0.,.4,t.left)
		var to:Vector3=end+ahead*float(t.d.far)*full
		to.y=g.world.ground(Vector2(to.x,to.z)).y+.35
		var hit:Dictionary=g.posse.ray(end,to,g.Solid.PLACE)
		if hit:to=hit.position
		t.spray.squirt(end,to)
		if full>.6:soak(end,to,Vector2(ahead.x,ahead.z))

func soak(from:Vector3,to:Vector3,way:Vector2):
	var a:=Vector2(from.x,from.z)
	var b:=Vector2(to.x,to.z)
	var now:float=g.behaviour.elapsed
	for p in g.local_cast():
		if not g.monkey.people.there(p) or now<wet.get(p,-INF) or Geometry2D.get_closest_point_to_segment(p.here,a,b).distance_to(p.here)>WIDE or absf(p.position.y-from.y)>2.:continue
		wet[p]=now+DRY
		g.animals.noises.play(["splash_big_1","splash_big_2"],p.global_position+Vector3.UP,.7,20.)
		if g.posse.keepers.has(p):
			if g.posse.keepers[p].topple(way,"wet"):count.down+=1
		else:
			count.soaked+=1
			g.folk.soaked(p,way)
	# No dog minds, but it does take them off whatever they were doing.
	for x in g.animals.list:
		if x.hunt==null or not x.hunting() or x.def.get("fly",0.) or now<wet.get(x,-INF) or Geometry2D.get_closest_point_to_segment(x.here,a,b).distance_to(x.here)>WIDE:continue
		wet[x]=now+DRY
		x.hunt.stop(6.)
		if x.body.has_clip("shake"):x.act("shake")
