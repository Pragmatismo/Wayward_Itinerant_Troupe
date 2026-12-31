extends "res://runtime/sandbox.gd"
## The living hotel, with a monkey in it. Everybody goes about their day as they do in the
## sandbox. There is no person being played, only this.
const Solid=preload("res://runtime/solid.gd")
const Cut=preload("res://runtime/cut.gd")
const Monkey=preload("res://monkey.gd")
const Eye=preload("res://eye.gd")
const Controls=preload("res://controls.gd")
const Menu=preload("res://menu.gd")
const Posse=preload("res://posse.gd")
const Folk=preload("res://folk.gd")
const Errand=preload("res://errand.gd")
var main
var level:Dictionary
var solid:=Solid.new()
var monkey
var eye:=Eye.new()
var menu
var posse:=Posse.new()
var folk=null
var stage=null           # what it has been sent for, if it has
var screen:=CanvasLayer.new()

func begin(m,l:Dictionary,cfg:Dictionary):
	main=m
	level=l
	minutes=float(level.get("time",10.))*60.
	Controls.setup()
	animals.temper=Posse.read().get("animals",{})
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
	# Nobody new turns up unless the level wants a hotel full.
	if not level.get("guests",true):bookings.busy=0
	elif level.get("guests") is float:bookings.fill(int(level.guests))
	solid.enter(world)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if level.has("stage"):
		stage=Errand.new()
		stage.setup(self)
	monkey=Monkey.new()
	add_child(monkey)
	monkey.setup(self,Vector2(level.start[0],level.start[1]),deg_to_rad(level.get("face",0.)))
	animals.quarry=[monkey]
	if level.get("people",true):
		folk=Folk.new()
		folk.setup(self)
		if level.get("strew",true):monkey.loot.strew()
	posse.setup(self)
	solid.follow(monkey.here,1.,true)
	eye.setup(self)
	menu=Menu.new()
	screen.add_child(menu)
	menu.setup(self)

func _physics_process(dt):
	if not monkey or menu.visible:return
	advance_clock(dt)
	if level.get("people",true):
		posse.tick(dt)
		folk.tick(dt)
		live(dt)
	else:quiet(dt)
	solid.follow(monkey.here,dt)
	eye.steer(dt)
	if stage:stage.tick(dt,Controls.push().length()>.2 or monkey.jumping)
	monkey.tick(dt,Controls.push().rotated(-eye.yaw),Controls.quick(),Controls.grab(),Controls.scramble())
	eye.follow(dt)
	world.daylight.set_focus(monkey.position)
	appear(dt)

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
