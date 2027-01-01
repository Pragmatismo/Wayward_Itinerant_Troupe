extends "res://play.gd"
## The Macaque Masquerade, before and after each stage. The same place every time, seen from the
## front: a sign board with Marigold on top of it, Marmaduke to the left, Montague to the right and
## everybody else round the edges. All of it happens on the beat of tunes.gd.
##
## Where things go comes from the map. The board says where the front is. Anything whose kit has a
## "troupe" in it gets a monkey to sit on it, hang off it or play it, and anything with a bulb in it
## lights up. So the map can be rearranged in the map editor and the party follows.
##
## scene is {"kind":"title"}, {"kind":"prep","stage":0} or
## {"kind":"debrief","stage":0,"seconds":61.2,"wearing":[...]}.
const Saga=preload("res://saga.gd")
const Tunes=preload("res://tunes.gd")
const Board=preload("res://board.gd")
const Reveller=preload("res://reveller.gd")
const Front=preload("res://front.gd")
const Plan=preload("res://plan.gd")
# From the middle of the foot of the board: right, up, and out towards whoever is watching.
const SHOTS:={
	"wide":[Vector3(0,1.10,3.95),Vector3(0,.80,0),63.],
	"title":[Vector3(-.75,1.15,4.1),Vector3(-1.02,.84,0),63.],
	"start":[Vector3(1.9,1.75,5.6),Vector3(0,.70,0),63.],
	"lady":[Vector3(-.62,1.50,1.75),Vector3(.02,1.50,0),46.],
	"rival":[Vector3(.35,.62,3.3),Vector3(1.0,.40,1.3),46.],
	"ask":[Vector3(1.35,.80,3.25),Vector3(-.17,.88,.35),55.],
	"couple":[Vector3(.55,.72,2.75),Vector3(0,.42,1.05),50.]}
const MARK:={"hero":Vector3(-1.02,0,1.32),"rival":Vector3(1.02,0,1.32)}
const WING:={"hero":Vector3(-3.0,0,1.05),"rival":Vector3(3.6,0,1.05)}
const ASK:=Vector3(-.62,0,.88) # under where Marigold sits, to ask her to dance
# Where the ones with nothing to sit on go, best first.
const RING:=[Vector3(-1.52,0,.10),Vector3(1.52,0,.10),Vector3(-1.38,0,-.50),Vector3(1.38,0,-.50),Vector3(-1.98,0,-.32),Vector3(1.98,0,-.32),Vector3(-2.45,0,-.02),Vector3(2.45,0,-.02),Vector3(-1.62,0,-1.15),Vector3(1.62,0,-1.15),Vector3(-2.3,0,-1.5),Vector3(2.3,0,-1.5),Vector3(-2.9,0,-1.7),Vector3(2.9,0,-1.7)]
const FRONT_Z:=.78       # and where they cross over
var saga
var scene:={}
var n:=0
var tunes:=Tunes.new()
var glow:=Glow.new()
var board:=Board.new()
var pane:=SubViewport.new()
var pins:=[]
var face:=Transform3D()  # the front of the board
var out:=0.              # the way the front faces
var floor_:=0.
var hero
var rival
var lady
var guests:=[]
var cues:=[]             # [beat, what]
var press:=Callable()    # what a button does just now
var talk_:={}            # the lines being said
var shot:={}
var shout:=0.            # how much the camera nods
var couples:=[]          # two dancing together
var crossing:={}
var next_turn:=INF       # when somebody else comes to the front
var medal:=""
var closing:=false
var who:=Label.new()
var words:=Label.new()
var hint:=Label.new()
var veil:=ColorRect.new()
var front=null

func arrive():
	saga=main.saga
	scene=level.scene
	n=clampi(scene.get("stage",0),0,saga.stages.size()-1)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	mode=2
	cam.near=.05
	cam.far=350.
	cam.keep_aspect=Camera3D.KEEP_WIDTH
	world.daylight.set_first_person(true)
	animals.clear()
	add_child(screen)
	add_child(tunes)
	tunes.setup(saga.world.get("music",{}),saga.WORLDS+"/music")
	add_child(glow)
	glow.setup(world)
	set_stage()
	glow.bonfire(at(Vector3(0,1.7,3.6)))
	invite()
	captions()
	light_up()
	frame("start",0.)
	call("begin_"+scene.kind)
	main.expect(n+1 if scene.kind=="debrief" else saga.reached() if scene.kind=="title" else n)

# --- The place --------------------------------------------------------------

func set_stage():
	var kit:={}
	for o in world.objects.values():
		var k:Dictionary=World.Cat.entries.get(o.f.get("model",""),{})
		if not k.has("board"):continue
		face=Transform3D(o.node.global_basis.orthonormalized(),o.node.global_position)
		kit=k
	if kit.is_empty():
		push_warning("There is no sign board on this map")
		kit=World.Cat.entries.party_board
	floor_=face.origin.y
	out=atan2(face.basis.z.x,face.basis.z.z)
	pane.size=Vector2i(Board.SIZE)
	pane.transparent_bg=true
	pane.disable_3d=true
	pane.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	pane.add_child(board)
	add_child(pane)
	var q:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(kit.board.size[0],kit.board.size[1])
	q.mesh=quad
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture=pane.get_texture()
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.render_priority=2
	q.material_override=m
	q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	slate=Rect2(kit.board.at[0]-kit.board.size[0]*.5,kit.board.at[1]-kit.board.size[1]*.5,kit.board.size[0],kit.board.size[1])
	depth=kit.board.at[2]
	q.global_transform=face*Transform3D(Basis(),Vector3(kit.board.at[0],kit.board.at[1],depth+.004))
	seat=Vector3(kit.troupe.seat[0][0],kit.troupe.seat[0][1],kit.troupe.seat[0][2])
var slate:=Rect2()
var depth:=0.
var seat:=Vector3.ZERO

func at(v:Vector3)->Vector3:return face*v
# Which way to face to look at a place on the set.
func towards(from:Vector3,to:Vector3)->float:
	var a:Vector3=at(to)-at(from)
	return atan2(a.x,a.z)

# The things themselves, up on the board beside their names.
func pin(rows:Array):
	for p in pins:p.queue_free()
	pins.clear()
	if rows.is_empty():return
	var tall:float=Board.tall(rows.size())
	for i in rows.size():
		var what:Dictionary=Saga.named(rows[i])
		if not World.Cat.entries.has(what.asset):continue
		var node:MeshInstance3D=animals.likeness(what)
		var box:AABB=node.mesh.get_aabb()
		var size:float=tall/Board.SIZE.y*slate.size.y*.92/maxf(maxf(box.size.x,box.size.y),box.size.z)
		add_child(node)
		var y:=Board.line_at(i,rows.size())
		var tip:=Basis.from_euler(Vector3(.42,.35*(-1. if i%2 else 1.),0))
		var where:=Vector3(slate.position.x+slate.size.x*(150./Board.SIZE.x),slate.end.y-slate.size.y*y/Board.SIZE.y,depth+.06)
		node.global_transform=face*Transform3D(tip*Basis().scaled(Vector3.ONE*size),where)*Transform3D(Basis(),-box.get_center())
		node.set_meta("rest",node.global_transform)
		pins.append(node)

# By lantern light, rather than by the moon.
func light_up():
	var night:float=1.-world.daylight.sky.get_shader_parameter("daylight")
	glow.dark(night)
	world.daylight.tint=world.daylight.tint.lerp(Vector3(.92,.70,.55),smoothstep(.35,1.,night)*.86)
	world.daylight.apply_tint()

# --- Everybody --------------------------------------------------------------

func bring(part:String,coat:String,where:Vector3,facing:float):
	var r=Reveller.new()
	add_child(r)
	r.setup(self,part,coat,where,facing)
	return r

func invite():
	var c:Dictionary=saga.world.cast
	hero=bring("hero",c.hero.coat,at(WING.hero),out+.6)
	rival=bring("rival",c.rival.coat,at(WING.rival),out-.6)
	lady=bring("lady",c.lady.coat,at(seat),out)
	hero.wear(c.hero.get("wears",[]))
	lady.wear(c.lady.get("wears",[]))
	lady.do("pine")
	# Nobody else has come in his.
	var coats:Array=Reveller.Creature.model("macaque").coats.filter(func(k):return k!=c.rival.coat)
	var dice:=RandomNumberGenerator.new()
	dice.seed=hash(saga.id)
	for o in world.objects.values():
		var jobs:Dictionary=World.Cat.entries.get(o.f.get("model",""),{}).get("troupe",{})
		for kind in jobs:
			for spot in jobs[kind]:
				if World.Cat.entries[o.f.model].has("board"):continue
				var where:Vector3=o.node.global_transform*Vector3(spot[0],spot[1],spot[2])
				var r=bring(kind,coats[dice.randi()%coats.size()],where,o.node.global_rotation.y if kind=="drum" else out)
				if kind=="seat":r.turn=towards(face.affine_inverse()*where,Vector3(0,0,1.9)) if where.y<floor_+.9 else out
				elif kind=="hang":
					# Hands on the bough. Until there is something to shout about it waits underneath.
					r.set_meta("bough",where-Vector3.UP*.725*r.body.scale.y-Vector3(sin(out),0,cos(out))*.05)
					r.spot=Vector3(where.x,floor_,where.z)+Vector3(sin(out),0,cos(out))*.10
					r.position=r.spot
				r.rotation.y=r.turn
				r.home_turn=r.turn
				guests.append(r)
	# And whoever else could make it, more of them each time.
	var taken:=[MARK.hero,MARK.rival]
	var more:int=int(saga.world.get("crowd",6))+n
	for q in RING:
		if more<=0:break
		var place:Vector3=at(q)
		if not roomy(place) or guests.any(func(r):return Vector2(r.spot.x-place.x,r.spot.z-place.z).length()<.42):continue
		var r=bring("crowd",coats[dice.randi()%coats.size()],world.ground(Vector2(place.x,place.z)),out-q.x*.18)
		guests.append(r)
		more-=1
	dress(dice)

# Clear of trees and everything else that stands on the ground.
func roomy(place:Vector3)->bool:
	for o in world.objects.values():
		if not is_instance_valid(o.node) or o.f.get("model","") in ["dance_mat","wildflowers"]:continue
		var kit:Dictionary=World.Cat.entries.get(o.f.get("model",""),{})
		# What they are standing on is not in the way.
		if kit.has("decks"):continue
		var box:AABB=o.node.mesh.get_aabb()
		var q:Vector3=o.node.global_transform.affine_inverse()*place
		var near:float=.24 if box.size.y<2.2 else 0.
		if box.size.y>=2.2:
			# Only the trunk, or the poles.
			if Vector2(q.x,q.z).length()<.45 and not kit.get("id","")=="lantern_string":return false
			continue
		if q.x>box.position.x-near and q.x<box.end.x+near and q.z>box.position.z-near and q.z<box.end.z+near:return false
	return true

# A flower to begin with, and by the end you can hardly see them.
func dress(dice:RandomNumberGenerator):
	var list:Array=saga.world.get("finery",[])
	if list.is_empty():return
	var on:=float(n)/maxf(1.,saga.stages.size()-1.)
	for r in guests:
		for k in 1+int(on*3.5):
			if dice.randf()>.45+.5*on:continue
			var pick:int=clampi(int(dice.randf()*list.size()*lerpf(.35,1.,on)),0,list.size()-1)
			var what:Dictionary=Saga.named(list[pick])
			if r.part in ["seat","drum"] and Reveller.Creature.way(what).get("slot","")=="tail":continue
			r.add(what)

func everyone()->Array:return guests+[hero,rival,lady]

# How everybody takes it: 0 is good manners, and 3 is the other thing.
func mood(how:int):
	for i in guests.size():
		var r=guests[i]
		r.how=how
		r.look=null
		if r.part=="hang" and r.has_meta("bough"):
			var up:bool=how>=2
			if up and r.clip!="dance_branch":
				r.clip="dance_branch"
				r.turn=out
				r.due=INF
				r.hop(r.get_meta("bough"),.9+.3*(i%2),.12,func():
					r.do("dance_branch",.06)
					r.due=INF)
			elif not up and r.position.y>floor_+.3:r.hop(r.spot,.8,.05,func():r.due=0.)
			elif not up:r.due=tunes.beat
			continue
		r.due=tunes.beat+(0. if how>=3 else (i%4)*.5)
	shout=[0.,.0,.4,1.][how]

func stare(whom):
	for r in guests:r.look=whom
	lady.look=whom

func step_out(r):
	if r.part=="hang" and r.position.y>floor_+.3:return
	if r.how<=0:
		r.do("applaud" if r!=guests[-1] else "sleep",.3)
		r.due=tunes.beat+16.
	elif r.part=="hang":
		r.do(["dance_sway","dance_step","dance_flap"].pick_random())
		r.due=tunes.beat+8.
	elif r.part in ["hero","rival","lady","crowd","drum","seat"]:r.improvise()

# --- Two of them, and one of them at the front ----------------------------------------

func pair_up(a,b,middle:Vector3,clip:String,spin:=.35):
	var twos:Dictionary=a.body.moves("macaque")
	couples.append({"a":a,"b":b,"at":middle,"turn":randf()*TAU,"spin":spin,"apart":twos[clip].apart*(a.body.scale.x+b.body.scale.x)*.5,"ready":0})
	var c:Dictionary=couples[-1]
	for k in 2:
		var r=[a,b][k]
		r.due=INF
		r.look=null
		var where:Vector3=middle+Vector3(sin(c.turn+k*PI),0,cos(c.turn+k*PI))*c.apart*.5
		r.turn=c.turn+PI+k*PI
		r.hop(where,2.,.10,func():
			r.do(clip if k==0 else twos[clip].with,.1)
			c.ready+=1)

func break_up():
	for c in couples:
		for r in [c.a,c.b]:
			if r.part!="crowd":continue
			r.turn=r.home_turn
			r.hop(r.spot,2.,.10,func():r.due=0.)
	couples.clear()

func whirl(dt:float):
	for c in couples:
		if c.ready<2:continue
		c.turn+=c.spin*dt*tunes.bpm/60.
		for k in 2:
			var r=[c.a,c.b][k]
			var way:float=c.turn+k*PI
			r.position=c.at+Vector3(sin(way),0,cos(way))*c.apart*.5
			r.turn=way+PI
			r.rotation.y=r.turn

# From one side to the other in front of everybody, however it cares to.
func cross_over():
	next_turn=tunes.beat+20.
	if crossing:return
	var free:Array=guests.filter(func(r):return r.part=="crowd" and not r.hopping and not r.walking() and not couples.any(func(c):return r in [c.a,c.b]))
	if free.is_empty():return
	var r=free.pick_random()
	var side:=signf((face.affine_inverse()*r.spot).x)
	if side==0.:side=1.
	var way:String=["strut","dance_cartwheel","dance_worm"].pick_random() if r.how>=3 else "strut"
	r.due=INF
	crossing={"who":r,"way":way,"side":side}
	r.turn=towards(Vector3(side,0,0),Vector3(-side,0,0))
	r.hop(at(Vector3(side*1.75,0,FRONT_Z)),2.,.12,func():
		if way=="strut":
			r.go(at(Vector3(-side*1.75,0,FRONT_Z)),"strut",crossed)
			return
		if way=="dance_cartwheel":
			# It goes to its own left, so somebody going the other way has their back to us.
			r.turn=out if side<0. else out+PI
			r.rotation.y=r.turn
		r.do(way,.08)
		r.body.clock=0.
		crossing.going=tunes.beat)

# Over, or called back half way.
func crossed():
	if crossing.is_empty():return
	var r=crossing.who
	crossing={}
	r.to=Vector3.INF
	r.turn=r.home_turn
	r.hop(r.spot,3.,.22,func():r.due=0.)

func carry_on_over(dt:float):
	if not crossing.has("going"):return
	var r=crossing.who
	var pace:=.16
	if crossing.way=="dance_cartwheel":
		var b:float=r.body.clock/12.
		pace=.80 if b>.4 and b<2. else 0.
	r.position+=face.basis.x*-crossing.side*pace*dt*tunes.bpm/60.
	if -crossing.side*(face.affine_inverse()*r.position).x>1.75 or tunes.beat-crossing.going>24.:crossed()

# --- What happens when ------------------------------------------------------

func on(beats:float,what:Callable):
	cues.append([tunes.beat+beats,what])
	cues.sort_custom(func(a,b):return a[0]<b[0])
# On the first beat of a bar, at least this many beats from now.
func bar(beats:float)->float:
	var since:float=fposmod(tunes.beat-tunes.since,4.)
	return ceilf((beats+since)/4.)*4.-since

func then_press(what:Callable,text:=""):
	press=what
	hint.text=text
	hint.modulate.a=0.

func begin_title():
	tunes.strike_up("before")
	board.write({"title":"You are invited","small":saga.world.get("invite","")})
	rival.position=at(MARK.rival)
	rival.wear(saga.stages[0].rival.wears)
	rival.do("preen")
	rival.turn=towards(MARK.rival,Vector3(-.4,0,3.4))
	mood(1)
	frame("title",0.)
	front=Front.new()
	screen.add_child(front)
	front.setup(self)

func begin_prep():
	tunes.strike_up("before")
	hero.position=at(MARK.hero)
	hero.turn=towards(MARK.hero,Vector3(0,0,.4))
	hero.rotation.y=hero.turn
	hero.do("stroll")
	hero.do("dance_step")
	mood(1)
	if n==0 and saga.world.get("plea",[]):
		# Just the two of them, and forty of their closest friends.
		board.write({})
		hero.look=lady
		hero.do("sit",.01)
		lady.look=hero
		frame("wide",0.)
		frame("lady",6.)
		on(5.,converse.bind(saga.world.plea,enter_rival))
		then_press(func():
			cues.clear()
			converse(saga.world.plea,enter_rival))
	else:
		frame("wide",8.)
		on(bar(2.),enter_rival)
		then_press(enter_rival)

# In he comes, wearing something better.
func enter_rival():
	cues.clear()
	frame("wide",6.)
	hush()
	pin([])
	board.write({"title":rival_name(),"small":"has arrived"})
	come_in("strut")
	stare(rival)
	hero.look=rival
	hero.turn=towards(MARK.hero,MARK.rival+Vector3(0,0,1.))
	hero.do("applaud",.3)

# As far as his place, and there he is, and there is the next list. The rest is only talk, so a
# button sets off from here on.
func come_in(walk:String,from:Vector3=WING.rival):
	rival.wear(saga.stages[n].rival.wears)
	rival.position=at(from)
	rival.show()
	rival.look=null
	rival.due=0.
	rival.go(at(MARK.rival),walk,func():
		rival.turn=towards(MARK.rival,Vector3(-.3,0,3.6))
		rival.do("ta_da")
		tunes.effect("tada",.7)
		on(1.,func():
			tunes.effect("gasp",.8)
			lady.do("swoon")
			hero.do("gasp"))
		on(2.,func():
			list()
			ready())
		on(5.,func():
			rival.do("preen")
			mood(1)
			lady.do("pine")
			banter()))
	then_press(func():
		cues.clear()
		hush()
		for row in [[rival,MARK.rival],[hero,MARK.hero]]:
			row[0].to=Vector3.INF
			row[0].then=Callable()
			row[0].position=at(row[1])
		rival.turn=towards(MARK.rival,Vector3(-.3,0,3.6))
		rival.do("preen")
		hero.turn=towards(MARK.hero,Vector3(0,0,.4))
		lady.do("pine")
		frame("wide",3.)
		mood(1)
		list()
		ready()
		on(2.,banter))

func banter():converse([["rival",saga.stages[n].rival.get("says","")]]+saga.stages[n].get("lines",[]),Callable(),true)

func rival_name()->String:return saga.world.cast.rival.get("called","Mr "+saga.world.cast.rival.name)

func list():
	var s:Dictionary=saga.stages[n]
	var best:float=saga.time(n)
	board.write({"title":s.title,"small":s.get("hint",""),"rows":s.wants.map(func(w):return w.name),
		"foot":"Diamond in %s%s"%[Saga.about(s.medals.diamond),"      Your best %s"%Saga.clock(best) if best<INF else ""]})
	pin(s.wants.map(func(w):return w.show))

func ready():
	hero.do("dance_step",.3)
	hero.look=null
	lady.look=hero
	then_press(leave,"Space to set off")

func leave():
	if closing:return
	closing=true
	press=Callable()
	hint.text=""
	hush()
	hero.look=null
	hero.go(at(WING.hero),"run")
	lady.do("adore")
	tunes.effect("hero_%d"%randi_range(1,3))
	curtain(func():main.stage(n))

func begin_debrief():
	medal=saga.medal(n,scene.seconds)
	tunes.strike_up("before")
	var joy:int=Saga.joy(medal)
	board.write({"title":"Hush!","small":"Somebody is coming"})
	rival.wear(saga.stages[n].rival.wears)
	rival.position=at(MARK.rival)
	rival.turn=towards(MARK.rival,Vector3(-.3,0,3.6))
	rival.rotation.y=rival.turn
	rival.do("preen")
	hero.wear(scene.get("wearing",[]))
	mood(1)
	stare(hero)
	rival.look=hero
	frame("wide",10.)
	# How it comes in is how well it did, and that is all anybody is told for now.
	var walk:String=["shuffle","stroll","stroll","strut"][joy]
	var from:Vector3=WING.hero if walk!="shuffle" else Vector3(-2.3,0,1.22)
	hero.position=at(from)
	hero.do("stand")
	var long:float=hero.stroll(at(from),at(MARK.hero),walk)
	on(2.,func():hero.go(at(MARK.hero),walk,func():
		hero.turn=out+.12
		hero.do("pose" if joy>=2 else "dance_step",.3)))
	var d:float=maxf(8.,ceilf((2.+long-11.)/4.)*4.)
	on(d,func():
		tunes.strike_up("drop")
		board.write({"title":"And…"})
		if joy>0:mood(2 if joy>1 else 1))
	on(d+8.,func():stare(hero))
	# Nobody breathes.
	on(d+14.6,func():for r in guests+[lady,rival]:r.body.rate=0.)
	on(d+15.,func():hero.do("ta_da",.08))
	on(d+16.,verdict)
	then_press(verdict)

# And there it is.
func verdict():
	cues.clear()
	hush()
	var joy:int=Saga.joy(medal)
	if hero.walking() or hero.position.distance_to(at(MARK.hero))>.05:
		hero.to=Vector3.INF
		hero.then=Callable()
		hero.position=at(MARK.hero)
		hero.turn=out+.12
		hero.rotation.y=hero.turn
		hero.do("ta_da",.05)
	frame("wide",0.)
	for r in everyone():
		if r.body.rate==0.:r.do(r.clip)
	tunes.strike_up("after" if joy>0 else "before")
	var record:bool=scene.get("record",false)
	board.write({"medal":medal,"title":saga.stages[n].title,"time":Saga.clock(scene.seconds),
		"small":"your best yet!" if record else "your best is %s"%Saga.clock(minf(saga.time(n),scene.seconds)),"record":record,
		"foot":next_up(joy)},joy==0)
	mood(joy)
	rival.look=hero
	lady.look=hero
	if joy>0:
		tunes.effect("cheer",.5+.25*joy)
		petals(40*joy*joy)
		# Struck dumb, but not for long, and he is not staying for the dancing.
		rival.do("gasp",.05)
		on(2.5,func():rival.do("stamp",.1))
		on(4.,storm_off.bind("stomp"))
		lady.do(["","adore","adore","perch_wild"][joy],.1)
		hero.how=joy
		hero.look=null
		on(4.,func():hero.due=tunes.beat)
		if joy>=2:
			var pals:Array=guests.filter(func(r):return r.part=="crowd")
			if pals.size()>=5:on(8.,func():pair_up(pals[2],pals[3],at(Vector3(0,0,1.60)),"dance_jive"))
			on(40.,break_up)
		next_turn=tunes.beat+(12. if joy<2 else 44.)
	else:
		tunes.effect("polite",.9)
		rival.do("preen")
		rival.look=null
		lady.do("swoon")
		on(8.,func():
			lady.do("pine",.3)
			storm_off("strut"))
		on(4.,func():hero.do("applaud",.3))
	var praise:Array=saga.world.says[medal if medal else "none"]
	var talk:Array=[saga.stages[n].get("says",{}).get(medal,praise.pick_random())]
	# He has the last word on his way out, and then she can say what she thinks.
	if joy>0 and saga.world.get("grumbles",[]):talk.push_front(["rival",saga.world.grumbles.pick_random()])
	on(4.5,func():converse(talk,Callable(),true))
	then_press(after_that)
	on(8.,func():then_press(after_that,"Space to go on" if n+1<saga.stages.size() else "Space for the final dance"))

func next_up(joy:int)->String:
	var s:Dictionary=saga.stages[n]
	if joy==0:return "Bronze is %s"%Saga.about(s.medals.bronze)
	var i:int=Saga.MEDALS.find(medal)
	return "%s is %s"%[Saga.MEDALS[i-1].capitalize(),Saga.about(s.medals[Saga.MEDALS[i-1]])] if i>0 else "Nobody could have been quicker"

func after_that():
	press=Callable()
	cues.clear()
	hush()
	n+=1
	hint.text=""
	break_up()
	crossed()
	next_turn=INF
	hero.due=INF
	if rival.visible and not rival.walking():storm_off("stomp" if Saga.joy(medal)>0 else "strut")
	if n>=saga.stages.size():
		n-=1
		return ask(finale)
	# The evening gets on.
	var from:float=minutes
	var to:float=saga.stages[n].get("party",18.)*60.
	var t:=create_tween()
	t.tween_method(func(m:float):
		seek(m)
		light_up(),from,maxf(from,to),4.)
	ask(back_again)

# Out at the side, and out of sight.
func storm_off(walk:String):
	rival.look=null
	rival.due=INF
	rival.go(at(WING.rival),walk,func():rival.hide())

# The evening could end here, very nicely. It never does.
func ask(then_:Callable):
	mood(1)
	stare(hero)
	hero.look=lady
	frame("ask",6.)
	board.write({})
	hero.go(at(ASK),"stroll",func():
		hero.turn=towards(ASK,seat)
		hero.do("offer",.3)
		say("hero",saga.world.get("asks",""))
		on(1.,func():
			lady.turn=lerp_angle(out,towards(seat,ASK),.45)
			lady.do("perch_reach",.4))
		on(6.,then_))
	then_press(func():
		cues.clear()
		hush()
		hero.to=Vector3.INF
		hero.then=Callable()
		then_.call())

# What she sees over his shoulder.
func spotted(i:int):
	var list_:Array=saga.world.get("spotted",[])
	if i<list_.size():say("lady",list_[i])
	stare(rival)
	hero.look=rival
	lady.turn=out
	lady.do("perch",.3)
	hero.do("gasp",.2)
	on(3.,func():
		hero.go(at(MARK.hero),"stroll",func():
			hero.turn=towards(MARK.hero,MARK.rival+Vector3(0,0,1.))
			hero.do("sulk",.3)))

func back_again():
	tunes.strike_up("before")
	board.write({"title":rival_name(),"small":"has changed"})
	# He is well on his way by the time anybody is looking.
	come_in("strut",Vector3(2.9,0,1.05))
	frame("wide",5.)
	spotted(n-1)

# He has nothing left to put on.
func finale():
	tunes.strike_up("before")
	frame("wide",5.)
	rival.position=at(WING.rival)
	rival.show()
	rival.look=null
	rival.go(at(MARK.rival),"stroll",give_up)
	spotted(n)
	press=Callable()

func give_up():
	hero.do("pose",.3)
	hero.due=INF
	stare(rival)
	rival.look=null
	rival.turn=towards(MARK.rival,Vector3(-.3,0,3.6))
	frame("rival",4.)
	var hat:Dictionary=rival.body.moves("macaque").hat_down
	var b0:float=bar(3.)
	on(b0,func():rival.do("hat_down",.1))
	on(b0+hat.off/12.,func():
		var from:Vector3=rival.body.bone_at("head")*Vector3(0,.09,0)
		var what:Dictionary=rival.body.let_go("head")
		if what.is_empty():return
		var where:Vector3=rival.position+Vector3(sin(rival.turn),0,cos(rival.turn))*.10
		animals.toss(animals.likeness(what),from,where,.02,func():
			var left:MeshInstance3D=animals.likeness(what)
			left.scale=Vector3(.55,.24,.55)
			add_child(left)
			left.global_position=where+Vector3.UP*.02
			tunes.effect("gasp",.9)))
	on(b0+5.,func():say("rival",saga.world.finale.rival))
	on(b0+10.,func():
		mood(3)
		tunes.effect("cheer",.7)
		rival.do("give_in",.2)
		frame("wide",6.))
	on(b0+18.,func():
		rival.how=3
		rival.due=tunes.beat
		board.write(saga.world.finale.board)
		pin([]))
	# Down she comes.
	on(b0+20.,func():
		lady.look=null
		# Not with his mouth full.
		for slot in ["mouth","arm"]:
			var from:Transform3D=hero.body.bone_at("head")
			var what:Dictionary=hero.body.let_go(slot)
			if what:animals.toss(animals.likeness(what),from.origin,hero.position+Vector3(-.6,0,.1).rotated(Vector3.UP,out),.3)
		hero.go(at(Vector3(-.16,0,1.05)),"stroll")
		lady.hop(at(Vector3(.35,0,1.05)),2.2,.28,func():
			lady.do("bow",.1)
			lady.turn=towards(Vector3(.35,0,1.05),MARK.hero)))
	on(b0+28.,func():
		frame("couple",10.)
		pair_up(hero,lady,at(Vector3(0,0,1.05)),"dance_waltz",.16)
		petals(260))
	on(b0+32.,func():converse(saga.world.finale.lines,Callable(),true))
	on(b0+60.,func():
		frame("wide",8.)
		board.write(saga.world.finale.end)
		petals(260)
		tunes.effect("cheer",.8)
		next_turn=tunes.beat+8.
		then_press(func():curtain(func():main.onward()),"Space, when you can bear to"))

# --- Talking ----------------------------------------------------------------

func say(part:String,text:String)->float:
	if not text:return 0.
	var r={"hero":hero,"rival":rival,"lady":lady}[part]
	var long:=1.7+text.length()*.050
	who.text=saga.world.cast[part].name
	words.text="“%s”"%text
	who.modulate.a=1.
	words.modulate.a=1.
	spoken=long
	r.say(minf(1.5,.5+text.length()*.02))
	tunes.effect("%s_%d"%[part,randi_range(1,3)],.8,randf_range(.96,1.05))
	return long
var spoken:=0.

func hush():
	talk_={}
	spoken=0.

# One after another. A button gets on to the next.
# Unless there is something else a button would do, while they chat among themselves.
func converse(lines:Array,after:=Callable(),aside:=false):
	talk_={"lines":lines,"i":-1,"left":0.,"after":after,"aside":aside}
	if not aside:then_press(line)
	line()

func line():
	if talk_.is_empty():return
	talk_.i+=1
	if talk_.i>=talk_.lines.size():
		var last_:=talk_
		talk_={}
		if not last_.aside:press=Callable()
		if last_.after.is_valid():last_.after.call()
		return
	talk_.left=say(talk_.lines[talk_.i][0],talk_.lines[talk_.i][1])

func captions():
	veil.color=Color("0d1620")
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.add_child(veil)
	create_tween().tween_property(veil,"modulate:a",0.,.7)
	for row in [[who,27,-150,-116,Color("ffd27a")],[words,29,-114,-40,Color("fff6e0")],[hint,20,-36,-6,Color("d6e6dc")]]:
		var l:Label=row[0]
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_left=150
		l.offset_right=-150
		l.offset_top=row[2]
		l.offset_bottom=row[3]
		l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing",-4)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size",row[1])
		l.add_theme_color_override("font_color",row[4])
		l.add_theme_color_override("font_outline_color",Color("141c26"))
		l.add_theme_constant_override("outline_size",10)
		l.modulate.a=0.
		screen.add_child(l)

func curtain(after:Callable):
	closing=true
	press=Callable()
	tunes.fade(.9)
	var t:=create_tween()
	t.tween_interval(.25)
	t.tween_property(veil,"modulate:a",1.,.6)
	t.tween_callback(after)

func petals(many:int):
	var p:=CPUParticles3D.new()
	p.amount=many
	p.one_shot=true
	p.explosiveness=.55
	p.lifetime=6.
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents=Vector3(2.4,.25,1.3)
	p.direction=Vector3.DOWN
	p.spread=60.
	p.initial_velocity_min=.05
	p.initial_velocity_max=.35
	p.gravity=Vector3(0,-.42,0)
	p.damping_min=.15
	p.damping_max=.35
	p.angular_velocity_min=-220.
	p.angular_velocity_max=220.
	p.angle_max=360.
	p.scale_amount_min=.6
	p.scale_amount_max=1.3
	var g:=Gradient.new()
	g.interpolation_mode=Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets=PackedFloat32Array([0.,.25,.5,.75])
	g.colors=PackedColorArray([Color("f27f9b"),Color("ffd76a"),Color("fff4e2"),Color("8fd8c4")])
	p.color_initial_ramp=g
	var quad:=QuadMesh.new()
	quad.size=Vector2(.034,.024)
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	m.render_priority=3
	quad.material=m
	p.mesh=quad
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_transform=face*Transform3D(Basis(),Vector3(0,2.5,.9))
	p.emitting=true
	p.finished.connect(p.queue_free)

# --- The camera -------------------------------------------------------------

func frame(what:String,beats:float):
	var s:Array=SHOTS[what]
	shot={"from":[shot.at,shot.look,shot.wide] if shot else s,"to":s,"t":0.,"long":maxf(.001,tunes.seconds(beats)),"at":shot.get("at",s[0]),"look":shot.get("look",s[1]),"wide":shot.get("wide",s[2])}
	if beats<=0.:shot.t=1.

func watch_them(dt:float):
	shot.t=minf(1.,shot.t+dt/shot.long)
	var t:float=shot.t*shot.t*shot.t*(shot.t*(shot.t*6.-15.)+10.)
	shot.at=shot.from[0].lerp(shot.to[0],t)
	shot.look=shot.from[1].lerp(shot.to[1],t)
	shot.wide=lerpf(shot.from[2],shot.to[2],t)
	var nod:=Vector3.DOWN*.012*shout*pow((1.+cos(tunes.beat*TAU))*.5,2.)
	cam.global_position=at(shot.at+nod)
	cam.look_at(at(shot.look+nod*.4))
	cam.fov=shot.wide

# --- Every moment -----------------------------------------------------------

func _physics_process(dt):
	if board.get_parent()==null or shot.is_empty():return
	behaviour.elapsed+=dt
	tunes.tick(dt)
	while cues and cues[0][0]<=tunes.beat:
		var c:Array=cues.pop_front()
		c[1].call()
		if closing and not is_inside_tree():return
	for r in everyone():
		if r.due<=tunes.beat and not r.hopping and not r.walking() and (r in guests or r.due>0.):step_out(r)
		r.tick(dt)
	whirl(dt)
	if crossing:carry_on_over(dt)
	elif tunes.beat>next_turn:cross_over()
	animals.airborne(dt)
	if talk_:
		talk_.left-=dt
		if talk_.left<=0.:line()
	spoken-=dt
	for l in [who,words]:l.modulate.a=move_toward(l.modulate.a,1. if spoken>0. else 0.,dt*4.)
	hint.modulate.a=move_toward(hint.modulate.a,.65+.35*cos(tunes.beat*PI) if hint.text else 0.,dt*2.5)
	board.tick(dt)
	for i in pins.size():pins[i].global_transform=pins[i].get_meta("rest")*Transform3D(Basis(Vector3.UP,sin(tunes.beat*PI*.5+i)*.16),Vector3.ZERO)
	glow.tick(dt)
	world.tick(dt)
	watch_them(dt)

func _unhandled_input(e):
	if closing or front and front.visible:return
	if e.is_action_pressed("menu"):return curtain(func():main.party({"kind":"title"}))
	if e.is_action_pressed("jump") or e.is_action_pressed("take") or e.is_action_pressed("ui_accept") or e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:nudge()

# Get on with it.
func nudge():if press.is_valid() and not closing:press.call()
