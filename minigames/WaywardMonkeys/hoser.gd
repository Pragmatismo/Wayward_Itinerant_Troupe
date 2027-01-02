extends "res://keeper.gd"
## A gardener with a hose. From across a flowerbed he turns it on you: it comes round after you more
## slowly than you can run, so keep going sideways, or get something solid in between. It knocks you
## off whatever you are on and washes something loose. Close to, he has a broom. The hose lies across
## the grass behind him once he has used it, and nothing comes out while somebody is standing on it.
##
## In chasers.json: by "hoser". hose has from, the things it is plugged into; long, how far it will go
## from one of those; and near and far, how close he likes to be.
const THROWS:=.32        # seconds before there is any water in it
const LASTS:=2.1
const FOLLOWS:=3.7       # metres a second, the end of the jet across the ground
const WIDE:=.40
const Spray=preload("res://spray.gd")
const TREAD:=.26         # near enough to the hose to be standing on it
const PEERS:=7.          # as long as he will look down the end of it
var water                # spray.gd
var tap:=Vector3.INF
var jet:=Vector3.ZERO
var dry:=0.
var wetted:=0
var laid:=[]             # where it lies

func setup(who,p_,data:Dictionary,id:String):
	super(who,p_,data,id)
	count.wet=0
	count.kinked=0
	count.served=0

func reach_of()->Dictionary:return d.get("hose",{})

# The nearest thing it could be coming out of, if it is long enough to get here.
func plug(q:Vector2)->Vector3:
	var best:=Vector3.INF
	var most:float=reach_of().get("long",18.)
	for o in g.world.objects.values():
		if o.f.get("model","") not in reach_of().get("from",[]) or not is_instance_valid(o.node):continue
		var far:float=o.at.distance_to(q)
		if far<most:
			most=far
			best=o.node.global_position
	return best

# The hose follows him about, once it is out.
func drive(who,dt:float)->bool:
	var out:bool=super(who,dt)
	if busy() and tap.is_finite():
		if p.here.distance_to(Vector2(tap.x,tap.z))>float(reach_of().get("long",18.))*1.2:
			tap=Vector3.INF
			laid.clear()
			if water:water.roll_up()
		else:hose_line()
	return out

# Somebody is standing on it, and not right at his feet.
func kinked()->bool:
	var m=quarry()
	if not tap.is_finite() or laid.size()<4 or not m.standing or m.scare.stage in ["tumble","netted","held","thrown"]:return false
	for i in laid.size()-3:
		var near:Vector3=Geometry3D.get_closest_point_to_segment(m.position,laid[i],laid[i+1])
		if near.distance_to(m.position)<TREAD:return true
	return false

func peer():
	count.kinked+=1
	if water:water.off()
	play("hose_peer",1.,.2)
	say("kinked",2.4)
	if g.menu:g.menu.tell("kinked","You are standing on his hose. Wait until he is looking down the end of it",4.5,2)
	start("peering")

# It has stopped. He looks to see why.
func peering(dt:float):
	slow(dt)
	if kinked():
		if since>PEERS:
			dry=4.
			start("chase")
		elif talk<=0.:say("kinked",2.2)
		return
	if since<.55:
		dry=.8
		return start("chase")
	count.served+=1
	play("hose_face",1.,.05)
	say("served",2.6)
	start("served")

func served(dt:float):
	slow(dt)
	if since<1.7:
		var nozzle:Vector3=p.body.items[0].global_position if p.body.items else p.global_position+Vector3.UP*1.35
		squirt(nozzle,p.global_position+Vector3.UP*1.62+Basis(Vector3.UP,p.rotation.y)*Vector3(0,0,.08),dt)
	elif water:water.off()
	if since>2.9:
		# That will do. He is going to go and stand somewhere else.
		dry=9.
		bored=g.behaviour.elapsed+float(d.get("sulk",7))*1.6
		hand_back()

func chase(dt:float):
	dry-=dt
	var far:=gap()
	if dry<=0. and shut<.1 and rest<=0. and far>float(reach_of().get("near",2.4)) and far<float(reach_of().get("far",8.)) and not posse.over(self) and quarry().scare.lucky<=0.:
		tap=plug(p.here)
		if tap.is_finite() and posse.clear(p.global_position+Vector3.UP*1.05,quarry().heart()):
			# Behind it, to begin with.
			var m=quarry()
			jet=m.heart()-Vector3(m.velocity.x,0,m.velocity.z)*.45+Vector3(randf_range(-.6,.6),0,randf_range(-.6,.6))
			play("hose_aim",1.,.16)
			clip.loop=true
			say("hose",1.6)
			wetted=0
			if kinked():return peer()
			return start("hosing")
	super(dt)

func hosing(dt:float):
	slow(dt)
	var m=quarry()
	face(Vector2(jet.x,jet.z)-p.here,dt,14.)
	jet=jet.move_toward(m.heart(),FOLLOWS*dt*(1.+.04*maxf(0.,gap()-4.)))
	var nozzle:Vector3=p.global_position+Vector3.UP*1.04+Basis(Vector3.UP,p.rotation.y)*Vector3(-.05,0,.62)
	if kinked():return peer()
	if since>THROWS:
		var hit:Dictionary=posse.ray(nozzle,jet)
		var ends:Vector3=hit.position if hit else jet
		squirt(nozzle,ends,dt)
		if ends.distance_to(m.heart())<WIDE and since>THROWS+.12 and soak(m,ends-nozzle):
			wetted+=1
			count.wet+=1
			count.got+=1
			say("hit",2.)
			since=maxf(since,LASTS-.45)
	if since>LASTS or posse.over(self):
		dry=randf_range(1.4,2.6)
		turn_off()
		if wetted==0:
			misses+=1
			if randf()<.6:say("miss")
		start("chase")

# Off whatever it was on, and something it was carrying goes with it.
func soak(m,way:Vector3)->bool:
	if m.scare.stage in ["tumble","netted","held","thrown"] or m.scare.lucky>0.:return false
	var flat:=Vector2(way.x,way.z).normalized()
	if m.loot.order and randf()<float(reach_of().get("washes",.75)):m.loot.put_down(m.loot.order[-1],Vector3(flat.x,.3,flat.y)*1.4)
	var middle:Vector3=m.tricks.heart()
	if m.tricks.doing:m.tricks.done()
	if not m.tricks.fits(m.position):m.tricks.settle(middle)
	m.scare.thrown(Vector3(flat.x*3.6,2.1,flat.y*3.6))
	m.scare.butter=.4
	return true

func turn_off():
	if water:water.off()

func put_down():
	super()
	if water:water.clear()
	water=null
	tap=Vector3.INF
	laid.clear()

func wet()->Object:
	if water==null:water=Spray.new(g)
	return water
func squirt(from:Vector3,to:Vector3,_dt:float):wet().squirt(from,to)

# From where it is plugged in to his hand, by way of most of the lawn.
func hose_line():laid=wet().lay(tap,p.global_position+Vector3.UP*.62+Basis(Vector3.UP,p.rotation.y)*Vector3(-.10,0,.30))
