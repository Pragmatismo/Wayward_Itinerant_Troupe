extends RefCounted
## Everything on top of the water: rubber rings, air beds and rafts, whoever is lying on them, and the
## vines and ropes that hang over it. They go where the water goes, slowly, but never far from where they
## were put. What floats says so in its kit under floats, and what people do about it is in dip.gd.
##
## A game with something small in it that jumps about can ask for something to land on: follow() keeps a
## block under every float and on top of every head near somewhere, as canvas if it gives. struck() is
## what happens when something does.
const Cat=preload("res://catalog.gd")
const Reach=preload("res://runtime/water/reach.gd")
const Vines=preload("res://runtime/water/vines.gd")
const Dip=preload("res://runtime/water/dip.gd")
const Ripples=preload("res://runtime/water/ripples.gd")
const Voice=preload("res://runtime/guests/voice.gd")
const DEEP:=.5           # anything that floats wants this much under it
const TETHER:=3.         # this far from where it was put, it starts to come back
const NEAR:=16.
const FAR:=22.
const THINGS:=16         # the layer of that name in solid.gd
var g
var waters:=[]           # reach.gd
var known:={}            # where somebody has asked already, and it was not in the middle of any
var floats:=[]
var vines:=Vines.new()
var blocks:={}           # float or person -> body
var drops:=[]            # splashes in the air
var ripples:=Ripples.new()
var lost:=[]             # what somebody has dropped in, and where it has got to: {"o","w","v","snag"}
var rise:=3.
var running:AudioStreamPlayer   # the river, getting on with it
var listen:=0.
var time:=0.
var look:=1.
var voice
var count:={"rides":0,"struck":0,"tipped":0,"dunked":0,"jumped":0,"sticks":0,"swung":0}

static func spec(o)->Dictionary:
	var d=Cat.entries.get(o.f.get("model",""),{}).get("floats",{})
	return d

func clear():
	for p in g.people if g else []:if is_instance_valid(p) and p.swim.dip:p.swim.dip.over_()
	for b in blocks.values():if is_instance_valid(b):b.queue_free()
	blocks.clear()
	for d in drops:if is_instance_valid(d.node):d.node.queue_free()
	drops.clear()
	if is_instance_valid(running):running.queue_free()
	running=null
	ripples.clear()
	lost.clear()
	waters.clear()
	known.clear()
	floats.clear()

func enter(game):
	clear()
	g=game
	if voice==null:voice=Voice.new(g.base.path_join("people/voices/river.txt"))
	vines.enter(g)
	for o in g.world.objects.values():
		var d:=spec(o)
		if d.is_empty() or not is_instance_valid(o.node):continue
		var w=water(o.at,true)
		if w==null:continue
		# As near as it will go to where it was put.
		var home:Vector2=w.nearest(o.at,float(d.get("wide",1.))*.5)
		floats.append({"o":o,"d":d,"w":w,"home":home,"at":home,"v":Vector2.ZERO,"yaw":o.node.rotation.y,"spin":randf_range(-.08,.08),"dip":0.,"fall":0.,"tip":Vector2.ZERO,"tipping":Vector2.ZERO,"riders":[],"was":o.node.global_transform,"phase":randf()*9.})
		# Nobody bumps into it on foot.
		if o.get("body") and is_instance_valid(o.body):o.body.collision_layer=8
	for l in g.lanes:possible(l,"about")
	paint()
	ripples.enter(g,waters)

# The stretch of water somewhere is in, if it is in any.
func water(at:Vector2,near:=false):
	for w in waters:if w.has(at):return w
	var key:=[Reach.cell(at),near]
	if not known.has(key):known[key]=sound(at,near)
	return known[key]

func sound(at:Vector2,near:bool):
	for r in [.5,1.]:for i in 8:for w in waters:if w.has(at+Vector2.RIGHT.rotated(i*TAU/8.)*r):return w
	if g.world.terrain.water_level(at)==null and not near:return null
	var w:=Reach.new()
	if not w.survey(g.world,at,DEEP,func(o):return not spec(o).is_empty() or Vines.length(o)>0.):return null
	# Only the other side of a bulrush.
	for x in waters:if x.open.has(w.cells[0]):return x
	waters.append(w)
	return w

func paint():
	var mat=g.world.terrain.water_material
	if mat==null:return
	for w in waters:
		if not w.moves:continue
		var p:Array=w.picture()
		mat.set_shader_parameter("stream",p[0])
		mat.set_shader_parameter("stream_at",p[1])
		mat.set_shader_parameter("stream_size",p[2])
		mat.set_shader_parameter("streaming",true)
		return
	mat.set_shader_parameter("streaming",false)

# --- Every step -------------------------------------------------------------

func tick(dt:float):
	if dt<=0.:return
	time+=dt
	babble(dt)
	for f in floats:drift(f,dt)
	for x in lost.duplicate():carry(x,dt)
	ripples.tick(dt)
	rise-=dt
	if rise<=0. and waters:fish()
	look-=dt
	if look<=0.:
		look=1.
		# Pushed in, called away half way across, or only after a better look at a duck.
		for p in g.people:
			if p!=g.player and p.visible and not p.swim.phase and not p.job and not p.action and p.driver==null and p.orders=="Explore" and p.swim.immersed(p):fetch(p)
	vines.tick(dt)
	for d in drops.duplicate():
		d.t+=dt
		if d.t>1.3:
			d.node.queue_free()
			drops.erase(d)
		else:spread(d)

func drift(f:Dictionary,dt:float):
	if not is_instance_valid(f.o.node):return
	f.was=f.o.node.global_transform
	var d:Dictionary=f.d
	if d.get("moored",false):f.v=f.v.lerp((f.home-f.at)*.9,minf(1.,dt))
	else:
		var go:Vector2=f.w.going(f.at)*d.get("catches",1.)
		go+=Vector2(sin(time*.05+f.phase*3.),cos(time*.037+f.phase*5.))*.13
		var back:Vector2=f.home-f.at
		if back.length()>TETHER:go+=back.normalized()*minf(.5,(back.length()-TETHER)*.25)
		var side:float=f.w.room(f.at)
		if side<wide(f)+.5:go+=f.w.off(f.at)*.35
		for o in floats:
			if o==f:continue
			var by:Vector2=f.at-o.at
			var far:float=wide(f)+wide(o)+.25
			if by.length()<far and by.length()>.01:go+=by.normalized()*(far-by.length())*1.6
		for r in f.riders:if r!=null and is_instance_valid(r):go+=r.swim.dip.pull()
		f.v=f.v.lerp(go,minf(1.,dt*.9))
	var to:Vector2=f.at+f.v*dt
	if f.w.has(to):f.at=to
	else:f.v=f.w.off(f.at)*.3
	f.spin=lerpf(f.spin,sin(time*.13+f.phase)*.07,minf(1.,dt*.35))
	if d.get("moored",false):f.spin=lerpf(f.spin,angle_difference(f.yaw,f.o.node.get_meta("faces",f.yaw))*.4,minf(1.,dt))
	f.yaw+=f.spin*dt
	# Up and down, and from side to side. Heavier things take longer about it.
	var stiff:float=d.get("stiff",42.)
	var load_:float=.035*f.riders.filter(func(r):return r!=null).size()
	f.fall+=(-(f.dip+load_)*stiff-f.fall*3.2)*dt
	f.dip+=f.fall*dt
	f.tipping+=(-f.tip*stiff*.8-f.tipping*2.6)*dt
	f.tip+=f.tipping*dt
	var swell:=Vector2(sin(time*1.1+f.at.x*.7+f.phase),cos(time*.9+f.at.y*.8))*.022
	var tilt:Vector2=f.tip+swell
	var y:float=f.w.level+f.dip+sin(time*1.3+f.at.x+f.at.y)*.012
	f.o.node.global_transform=Transform3D(Basis(Vector3(tilt.y,0,-tilt.x).normalized() if tilt.length()>.0001 else Vector3.RIGHT,tilt.length())*Basis(Vector3.UP,f.yaw),Vector3(f.at.x,y,f.at.y))
	f.o.at=f.at

static func wide(f:Dictionary)->float:return float(f.d.get("wide",1.))*.5

# A free place on something near by, nearest first: [float, which seat].
func places(at:Vector2,far:float,kinds:Array)->Array:
	var out:=[]
	for f in floats:
		if kinds and f.d.get("how","") not in kinds and f.o.f.model not in kinds or f.at.distance_to(at)>far:continue
		for i in f.d.get("seats",[]).size():
			while f.riders.size()<=i:f.riders.append(null)
			if f.riders[i]==null or not is_instance_valid(f.riders[i]):out.append([f,i])
	out.sort_custom(func(a,b):return a[0].at.distance_squared_to(at)<b[0].at.distance_squared_to(at))
	return out

# --- Something has landed on it ------------------------------------------------

func struck(f:Dictionary,at:Vector3,hard:float):
	count.struck+=1
	var by=Vector2(at.x,at.z)-f.at
	var heavy:float=f.d.get("heavy",1.)
	f.fall-=hard*.13/heavy
	f.tipping+=by*hard*.55/heavy/maxf(.4,wide(f))
	f.v-=by.normalized()*hard*.05/heavy
	f.spin+=by.x*hard*.10/heavy
	splash(Vector3(at.x,f.w.level,at.z),.5+hard*.05)
	if f.d.get("bounce",1.)>0.:g.animals.noises.play(["boing_1","boing_2","boing_3"],at,.5,14.,clampf(1.25-heavy*.18,.7,1.2))
	# Whoever is nearest under it.
	var who=null
	var most:=.8
	for r in f.riders:
		if r==null or not is_instance_valid(r):continue
		var d:float=r.here.distance_to(Vector2(at.x,at.z))
		if d<most:
			most=d
			who=r
	if who!=null:who.swim.dip.landed_on(hard)
	return who

func dunk(p):
	if not is_instance_valid(p) or not p.swim.dip:return
	count.dunked+=1
	p.swim.dip.pushed_under()

# --- Something to land on -------------------------------------------------------

func follow(at:Vector2):
	var want:={}
	for f in floats:if f.at.distance_to(at)<NEAR+wide(f):want[f.o.f.id]=f
	for p in g.people:if p.visible and p.swim.dip and p.swim.dip.head_up() and p.here.distance_to(at)<NEAR:want[p]=p
	for k in blocks.keys():
		if want.has(k):continue
		if is_instance_valid(blocks[k]):blocks[k].queue_free()
		blocks.erase(k)
	for k in want:
		if not blocks.has(k):blocks[k]=make(want[k])
		var body:StaticBody3D=blocks[k]
		if want[k] is Dictionary:body.global_transform=want[k].o.node.global_transform
		else:body.global_transform=Transform3D(Basis(),k.swim.dip.crown())

func make(what)->StaticBody3D:
	var body:=StaticBody3D.new()
	body.collision_layer=THINGS
	body.collision_mask=0
	if what is Dictionary:
		body.set_meta("float",what)
		if what.d.get("bounce",1.)>0.:body.set_meta("canvas",true)
		for row in what.d.get("solid",[]):
			var c:=CollisionShape3D.new()
			if row.size()==3:
				c.shape=CylinderShape3D.new()
				c.shape.radius=row[0]
				c.shape.height=row[1]
				c.position.y=row[2]
			else:
				c.shape=BoxShape3D.new()
				c.shape.size=Vector3(row[3],row[4],row[5])
				c.position=Vector3(row[0],row[1],row[2])
			body.add_child(c)
		# It goes by this and not by what it is made of, and is as good as a table to hold on to.
		body.set_meta("thing",what.o.f.id)
	else:
		body.set_meta("swimmer",what)
		body.set_meta("canvas",true)
		var c:=CollisionShape3D.new()
		c.shape=CylinderShape3D.new()
		c.shape.radius=.24
		c.shape.height=.16
		c.position.y=-.08
		body.add_child(c)
	g.world.add_child(body)
	return body

# --- What people drop -----------------------------------------------------------

# Louder by the water. Only a river has anything to say. A pond just sits there.
func babble(dt:float):
	listen-=dt
	if listen>0. or not waters.any(func(w):return w.moves):return
	listen=.25
	var loud:float=g.talk.settings.values.animals
	if running==null:
		var it=g.animals.noises.stream("river")
		if it==null:return
		it.loop=true
		running=AudioStreamPlayer.new()
		running.stream=it
		running.volume_db=-60.
		g.world.add_child(running)
		running.play()
	var eye:=Vector2(g.cam.global_position.x,g.cam.global_position.z)
	var near:=30.
	for r in [0.,3.,6.,10.,15.,22.]:
		if range(8).any(func(i):return waters.any(func(w):return w.moves and w.has(eye+Vector2.RIGHT.rotated(i*TAU/8.)*r))):
			near=r
			break
	var want:=loud*.42*clampf(1.-near/26.,0.,1.)
	running.volume_db=linear_to_db(lerpf(db_to_linear(running.volume_db),want,.3)+.0001)

# Is there enough under there for it to float? How high up that is, or null.
func surface(at:Vector2)->Variant:
	if g==null or g.world.terrain.depth(at)<.3:return null
	var level=g.world.terrain.water_level(at)
	return level if level!=null and water(at)!=null else null

# Something small is on the water. Off it goes with the current, until it catches on the side.
func wash(o):
	if o==null or not is_instance_valid(o.node):return
	var w=water(o.at)
	if w==null or lost.any(func(x):return is_same(x.o,o)):return
	lost.append({"o":o,"w":w,"v":w.going(o.at)*.5,"snag":0.,"spin":randf_range(-.5,.5),"phase":randf()*9.,"side":[-1.,1.].pick_random()})
	splash(Vector3(o.at.x,w.level,o.at.y),.4)

func carry(x:Dictionary,dt:float):
	if not is_instance_valid(x.o.node) or not g.world.objects.has(x.o.f.id):
		lost.erase(x)
		return
	var at:Vector2=x.o.at
	var go:Vector2=x.w.going(at)
	# Towards one side or the other, a little at a time, as anything does.
	go+=go.orthogonal().normalized()*x.side*.045
	for f in floats:
		var by:Vector2=at-f.at
		var far:float=wide(f)+.12
		if by.length()<far and by.length()>.01:go+=by.normalized()*(far-by.length())*2.5
	x.v=x.v.lerp(go,minf(1.,dt*1.5))
	var to:Vector2=at+x.v*dt
	# In the reeds, or against a trunk. There it stays.
	if not x.w.has(to):
		x.v=x.v*.3+x.w.off(at)*.02
		x.snag+=dt
		if x.snag>6.:x.side=-x.side
		to=at+x.v*dt if x.w.has(at+x.v*dt) else at
	x.o.at=to
	x.o.node.rotate_y(x.spin*dt*clampf(x.v.length()*3.,.1,1.))
	x.o.node.global_position=Vector3(to.x,x.w.level-.015+sin(time*1.9+x.phase)*.014,to.y)
	x.o.f.points=[[snappedf(to.x,.001),snappedf(to.y,.001)]]

# Nobody saw it, but something had a fly.
func fish():
	rise=randf_range(1.2,4.5)
	var w=waters.pick_random()
	for i in 8:
		var q:Vector2=w.middle(w.cells.pick_random())
		if Vector2(g.cam.global_position.x,g.cam.global_position.z).distance_to(q)>26. or w.room(q)<1.:continue
		for k in 3:ripples.ring(Vector3(q.x,w.level,q.y),.02,.25+k*.22,1.1+k*.35,.5)
		if randf()<.16:splash(Vector3(q.x,w.level,q.y),.35)
		return

# --- Wet --------------------------------------------------------------------

static var bead:Mesh
func splash(at:Vector3,big:=1.):
	if big>.45:g.animals.noises.play(["splash_big_1","splash_big_2","splash_big_3"] if big>1.3 else ["splash_small_1","splash_small_2"],at,clampf(.25+big*.3,.3,1.),12.+big*8.,clampf(1.15-big*.08,.85,1.15))
	for k in 2:ripples.ring(at,.1+k*.05,(.5+k*.45)*sqrt(big),1.2+k*.4,.6)
	if g.cam.global_position.distance_to(at)>45. or drops.size()>24:return
	if bead==null:
		bead=SphereMesh.new()
		bead.radius=.5
		bead.height=1.
		bead.radial_segments=6
		bead.rings=3
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color("d3f4fb")
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		bead.material=m
	var n:=MultiMeshInstance3D.new()
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.multimesh=MultiMesh.new()
	n.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	n.multimesh.mesh=bead
	n.multimesh.instance_count=30
	g.world.add_child(n)
	n.global_position=at
	drops.append({"node":n,"t":0.,"big":big})
	spread(drops[-1])

func spread(d:Dictionary):
	var m:MultiMesh=d.node.multimesh
	for i in m.instance_count:
		var a:=i*2.4
		var up:float=(2.1+(i*7%10)*.16)*sqrt(d.big)
		var y:float=up*d.t-4.9*d.t*d.t
		var out:float=d.big*(.10+(.35+(i%5)*.16)*d.t)
		var s:float=(.035+.012*(i%4))*sqrt(d.big)*clampf(y*12.+.6,0.,1.)
		m.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(s,s*1.5,s)),Vector3(cos(a)*out,maxf(y,-.05),sin(a)*out)))

# --- People -------------------------------------------------------------------

# Could somebody do that from here? want is one of the things in dip.gd, or several with | between.
# A way in starts as far out as anybody can walk. This is the same one from where it is dry, if that is near.
func bank(lane:Dictionary)->Dictionary:
	if lane.get("dry",false):return lane
	if not lane.has("bank"):
		lane.bank=lane.duplicate()
		lane.bank.dry=true
		var way:Vector2=(lane.end-lane.deck).normalized()
		for i in range(0,17):
			var q:Vector2=lane.deck-way*i*.25
			if g.world.terrain.depth(q)>0.:continue
			q-=way*.15
			if g.world.routes.safe(q).distance_to(q)<.3:lane.bank.deck=q
			break
	return lane.bank

func possible(lane:Dictionary,want:String)->bool:
	if not lane.pool.get("natural",false) or lane.pool.has("beach"):return false
	var w=water(lane.end)
	if w==null or not w.has(lane.end):return false
	lane=bank(lane)
	if g.world.terrain.depth(lane.deck)>.3:return false
	return Array(want.split("|")).any(func(k):return Dip.can(self,lane,k))

# The ones where the first of those can be done come first.
func best(lanes:Array,want:String)->Array:
	var first:=want.get_slice("|",0)
	return lanes.filter(func(l):return possible(l,first))+lanes.filter(func(l):return not possible(l,first))

func take(p,lane:Dictionary,want:String)->bool:
	if not possible(lane,want):return false
	lane=bank(lane)
	if not p.swim.start(p,lane):return false
	p.swim.dip=Dip.new()
	p.swim.dip.setup(self,p,lane,Array(want.split("|")).filter(func(k):return Dip.can(self,lane,k)))
	return true

# What people do when nobody has said what they came for.
const ANYTHING:="about|back|ring|bed|sticks|handstand|splash|jump|swing|chat"
const POND:=160          # cells. Any less and there is only room to go in and out again
func swim(p,lane:Dictionary)->bool:
	if possible(lane,"about") and water(lane.end).cells.size()>POND:return take(p,lane,ANYTHING)
	return p.swim.start(p,lane)

# Whoever is nearest, and saw it.
func remark(at:Vector2,what:String):
	var near:Array=g.people.filter(func(p):return p.visible and not p.asleep and p.mind and p.here.distance_to(at)<16.)
	if near.is_empty():return
	near.sort_custom(func(x,y):return x.here.distance_squared_to(at)<y.here.distance_squared_to(at))
	var text:=line(what,near[0])
	if text:g.speech.say(near[0],text,2.6)

# Something to say, by what has just happened.
func line(what:String,p)->String:
	return voice.pick(what,g.register.of(p)).get("text","")

# Somebody is out of their depth with nothing to do there. See them to the bank.
func fetch(p)->bool:
	if g==null or g.world.terrain.water_level(p.here)==null:return false
	var w=water(p.here)
	if w==null or w.nearest(p.here,0.).distance_to(p.here)>1.5:return false
	var best:={}
	for l in g.lanes:
		if not possible(l,"about") or not w.has(l.end):continue
		if best.is_empty() or l.end.distance_squared_to(p.here)<best.end.distance_squared_to(p.here):best=l
	if best.is_empty():return false
	p.halt()
	p.swim.lane=bank(best)
	p.swim.swimmer=p
	p.swim.phase="play"
	p.swim.dip=Dip.new()
	p.swim.dip.setup(self,p,p.swim.lane,[])
	p.swim.dip.fetch()
	return true

# In it already, for a place that has been going a while before anybody looked.
func already(p,lanes:Array)->bool:
	var list:=lanes.filter(func(l):return possible(l,"about"))
	if list.is_empty():return false
	var lane:Dictionary=bank(list.pick_random())
	p.halt()
	p.swim.lane=lane
	p.swim.swimmer=p
	p.swim.phase="play"
	p.swim.dip=Dip.new()
	p.swim.dip.setup(self,p,lane,Array(ANYTHING.split("|")).filter(func(k):return Dip.can(self,lane,k)))
	p.swim.dip.plunge()
	return true
