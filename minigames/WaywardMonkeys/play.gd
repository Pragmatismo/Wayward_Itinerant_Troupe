extends "res://runtime/sandbox.gd"
## The living hotel, with a monkey in it. Everybody goes about their day as they do in the
## sandbox. There is no person being played, only this.
const Glow=preload("res://glow.gd")
const Fireworks=preload("res://runtime/fireworks.gd")
const Bells=preload("res://bells.gd")
const Solid=preload("res://runtime/solid.gd")
const Cut=preload("res://runtime/cut.gd")
const Monkey=preload("res://monkey.gd")
const Eye=preload("res://eye.gd")
const Controls=preload("res://controls.gd")
const Menu=preload("res://menu.gd")
const Posse=preload("res://posse.gd")
const Folk=preload("res://folk.gd")
const Errand=preload("res://errand.gd")
const Nest=preload("res://nest.gd")
var main
var level:Dictionary
var solid:=Solid.new()
var monkey
var eye:=Eye.new()
var menu
var posse:=Posse.new()
var folk=null
var stage=null           # what it has been sent for, if it has
var nest=null            # where it is going with it all
var bells=null           # anything with a bell in it
var rockets=null         # fireworks, if there are any
var lamps=null           # the street lamps, where a level wants them
var screen:=CanvasLayer.new()
var asleep:=false
var coming:=[]           # parties on their way in
var turn:=0              # whose turn it is in the first of them
var leader=null
var pause:=0.
var hired:={}            # job -> how many a level has brought in

func begin(m,l:Dictionary,cfg:Dictionary):
	main=m
	level=l
	minutes=float(level.get("time",10.))*60.
	Controls.setup()
	animals.temper=Posse.read().get("animals",{})
	# Animals this level has that leave a monkey alone.
	for kind in level.get("calm",[]):animals.temper[kind]={"swoops":{"eager":0,"tempted":0},"tracks":{"what":[]},"tells":{"what":[]}}
	start(main.base,cfg)

func read_map(id)->Dictionary:
	var cut:Dictionary=level.get("cut",{}).duplicate()
	cut.people=cut.get("people",level.get("people",true))
	var doc:=Cut.make(super(id),cut)
	if level.get("people",true):Posse.prepare(doc,level)
	return doc

func arrive():
	mode=2
	cam.near=.03
	cam.far=350.
	world.daylight.set_first_person(true)
	add_child(screen)
	screen.add_child(speech)
	if level.get("people",true):settle()
	solid.enter(world)
	if level.get("lamps",false):
		lamps=Glow.new()
		lamps.strong=9.
		lamps.big=2.4
		add_child(lamps)
		lamps.setup(world)
	if asleep:return doze()
	fill_up()
	move_in()

# --- The same hotel, more than once ----------------------------------------------
# It is kept while there is a party on, with everybody in it holding still, so that the next stage
# has nothing to wait for. main.gd says when.

func suits(l:Dictionary)->bool:
	return l.project==level.project and l.map==level.map and l.get("people",true) and not l.has("cut") and not l.has("script")

func doze():
	asleep=true
	hide()
	screen.hide()
	process_mode=Node.PROCESS_MODE_DISABLED

func put_to_bed():
	move_out()
	doze()

# As many as this are wanted for next time. They check in one at a time.
func expect_guests(n:int):
	if not asleep or coming or n<=0:return
	coming=bookings.invite(n)

func gather(dt:float):
	if coming.is_empty():return
	pause-=dt
	if pause>0. or not bookings.Appearance.prepared(coming[0].members[turn].appearance):return
	pause=.35
	show_next()

func show_next():
	var p:Dictionary=coming[0]
	leader=bookings.show(p.members[turn],leader)
	turn+=1
	if turn<p.members.size():return
	coming.pop_front()
	turn=0
	leader=null

func fill_up():
	while coming:show_next()
	# Nobody new turns up unless the level wants a hotel full.
	if not level.get("people",true) or not level.get("guests",true):bookings.busy=0
	elif level.get("guests") is float:bookings.fill(int(level.guests))
	for id in level.get("doing",{}):pastimes.under_way(id,float(level.doing[id]))

# Later the same day, or else tomorrow.
func wake(l:Dictionary):
	level=l
	asleep=false
	process_mode=Node.PROCESS_MODE_INHERIT
	show()
	screen.show()
	cam.current=true
	var t:=float(level.get("time",10.))*60.
	minutes=floorf(minutes/1440.)*1440.+t+(1440. if t<fposmod(minutes,1440.)-1. else 0.)
	update_light()
	thin_out()
	fill_up()
	move_in()

# Fewer people about than last time: the rest have gone home.
func thin_out():
	var wanted_:={}
	for h in level.get("hire",[]):wanted_[h.job]=wanted_.get(h.job,0)+int(h.get("count",1))
	for p in people.duplicate():
		var r:Dictionary=register.of(p) if p.mind else {}
		if not r.get("hired",false) or not p.mind.has("shift"):continue
		var job:String=p.mind.shift.job.id
		if hired.get(job,0)<=wanted_.get(job,0):continue
		hired[job]-=1
		register.goodbye(p,r)
	if not level.get("guests") is float:return
	var parties:Array=bookings.staying().filter(func(q):return q.members.all(func(r):return register.actor(r)!=player and not r.get("hired",false)))
	parties.shuffle()
	var many:int=bookings.heads(parties)
	while many>int(level.guests)+3 and parties:
		var q:Dictionary=parties.pop_back()
		many-=q.members.size()
		for r in q.members:register.goodbye(register.actor(r),r)

# The monkey, and everything that comes with it.
func move_in():
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if level.has("stage"):
		stage=Errand.new()
		stage.setup(self)
	monkey=Monkey.new()
	add_child(monkey)
	monkey.setup(self,Vector2(level.start[0],level.start[1]),deg_to_rad(level.get("face",0.)))
	animals.quarry=[monkey]
	posse=Posse.new()
	if level.get("people",true):
		folk=Folk.new()
		folk.setup(self)
		if level.get("strew",true):monkey.loot.strew()
	if not folk and level.get("strew",false):monkey.loot.strew()
	monkey.loot.fit_out()
	bells=Bells.new()
	add_child(bells)
	bells.setup(self)
	if folk:bells.rung.connect(folk.bell)
	posse.setup(self)
	animals.cried.connect(posse.tattled)
	solid.follow(monkey.here,1.,true)
	eye=Eye.new()
	eye.setup(self)
	menu=Menu.new()
	screen.add_child(menu)
	menu.setup(self)
	if level.has("fireworks"):light_the_fuse(level.fireworks)
	if stage:
		nest=Nest.new()
		add_child(nest)
		nest.setup(self)

func move_out():
	if monkey==null:return
	animals.cried.disconnect(posse.tattled)
	posse.dismiss()
	monkey.loot.clear_up()
	animals.quarry=[]
	for a in animals.list:
		if a.hunt and a.hunt.doing:a.hunt.stop(0.)
	bells.free()
	bells=null
	monkey.loot.tag.free()
	monkey.free()
	monkey=null
	if nest:nest.free()
	nest=null
	if rockets:rockets.free()
	rockets=null
	folk=null
	stage=null
	menu=null
	for c in screen.get_children():if c!=speech:c.free()

func _physics_process(dt):
	if not monkey or menu.visible:return
	advance_clock(dt)
	if level.get("people",true):
		posse.tick(dt)
		folk.tick(dt)
		live(dt)
		folk.look_up(dt)
	else:quiet(dt)
	if rockets:rockets.tick(dt)
	bells.tick(dt,monkey)
	if lamps:lamps.street(monkey.position,1.-world.daylight.sky.get_shader_parameter("daylight"),dt,people)
	solid.follow(monkey.here,dt)
	eye.steer(dt)
	var push:=Controls.push()
	if stage:
		stage.tick(dt,push.length()>.2 or monkey.jumping)
		nest.tick(dt,stage.ready_to_go() or stage.over>=0.)
		if stage.over>=0.:
			push=Vector2.ZERO
			monkey.glad=true
	monkey.tick(dt,push.rotated(-eye.yaw),Controls.quick(),Controls.grab(),Controls.scramble())
	eye.follow(dt)
	world.daylight.set_focus(monkey.position)
	appear(dt)

# And everybody looks at them. Nobody looks at a monkey.
func light_the_fuse(f:Dictionary):
	rockets=Fireworks.new()
	add_child(rockets)
	var noise:={"whistle":[],"bangs":[]}
	for row in [["whistle","whistle"],["bang_1","bangs"],["bang_2","bangs"]]:
		var s=preload("res://tunes.gd").read("res://worlds/music/%s.ogg"%row[0])
		if s:noise[row[1]].append(s)
	rockets.setup(world.ground(Vector2(f.at[0],f.at[1])),f,noise)
	if folk:rockets.bang.connect(folk.bang)

# Nobody but the animals.
func quiet(dt:float):
	behaviour.elapsed+=dt
	animals.tick(dt)
	world.tick(dt)

func _unhandled_input(e):
	if not monkey:return
	if e.is_action_pressed("menu"):menu.toggle()
	elif menu.visible:return
	elif e.is_action_pressed("take"):monkey.loot.press()
	elif e.is_action_released("take"):monkey.loot.release()
	elif e.is_action_pressed("jump"):monkey.ask()
	elif e.is_action_released("jump"):monkey.let_go()
	else:eye.input(e)
