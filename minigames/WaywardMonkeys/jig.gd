extends RefCounted
## It gets the urge. One button, and it does one of its dances where it stands until it is told to do
## something else. Pressed again, it does another. The dances are everything dance.gd knows that stays
## in one place, so a new one turns up here by itself.
##
## Anybody who is after it takes it personally: see enrage() in keeper.gd. Anybody who was going to be
## charmed by a monkey anyway finds a peanut in their pocket, and it catches that. Who, and what they
## say, is tips in folk.json.
const Dance=preload("res://runtime/animals/dance.gd")
const Tunes=preload("res://tunes.gd")
const CHEW:=2.5          # seconds to a peanut
const LOUD:=-15.
const NEST:=13.          # nearer home than this there is music already
var m
var g
var on:=false
var clip:=""
var last:=""
var since:=0.
var beat:=0.
var wait:=0.
var bpm:=Dance.BPM
var coming:={}           # {"t" before it gets here, "by"}
var chewing:=0.
var tipped:={}           # person -> not again before this
var band:=AudioStreamPlayer.new()   # only it can hear this
var count:={"danced":0,"thrown":0,"caught":0,"eaten":0,"enraged":0}

func setup(monkey):
	m=monkey
	g=m.g
	m.add_child(band)
	var tune:Dictionary=g.main.saga.world.get("music",{}) if g.get("main") and g.main.get("saga") else {}
	bpm=float(tune.get("bpm",Dance.BPM))
	var s:=Tunes.read("res://worlds/music/"+tune.get("after","after.ogg"))
	if s:
		s.loop=true
		band.stream=s
	band.volume_db=-60.

func list()->Array:return Dance.known(m.Creature.moves("macaque")).filter(func(id):return not m.Creature.moves("macaque")[id].has("goes"))
func able()->bool:return m.standing and not m.wet and not m.glad and m.tricks.doing=="" and m.scare.stage=="" and m.pace<1.2

func press():
	if not able():return
	var all:=list()
	all.erase(last)
	clip=all.pick_random()
	last=clip
	count.danced+=1
	if on:return
	on=true
	since=0.
	wait=.4
	m.loot.pressed=-1.
	if band.stream and not band.playing:band.play(randi()%8*4.*60./bpm)
	beat=band.get_playback_position()*bpm/60. if band.playing else 0.

func stop():
	on=false
	swallow()

# Down in one.
func swallow():
	if chewing>0.:
		count.eaten+=1
		chewing=0.
		var n=m.body.drop()
		if n:n.queue_free()

func tick(dt:float,busy:bool):
	if on and (busy or not able()):stop()
	if band.stream:
		var want:=LOUD if on and (g.nest==null or not g.posse.at_home()) and m.here.distance_to(g.posse.home)>NEST else LOUD-9. if on else -60.
		band.volume_db=move_toward(band.volume_db,want,dt*(160. if on else 70.))
		if not on and band.volume_db<=-59. and band.playing:band.stop()
	if coming:
		coming.t-=dt
		if coming.t<-.2:coming={}
	if not on:return
	since+=dt
	beat+=dt*bpm/60.
	# What is playing is what it is dancing to.
	if band.playing and DisplayServer.get_name()!="headless":
		var off:=band.get_playback_position()*bpm/60.-beat
		beat+=off if absf(off)>1. else off*minf(1.,dt*3.)
	if chewing>0.:
		chewing-=dt
		if chewing<=0.:
			chewing=.001
			swallow()
	wait-=dt
	if wait>0. or g.folk==null:return
	wait=.25
	for k in g.posse.keepers.values()+g.folk.busy.values():
		if k.busy() and k.gap()<16. and k.enrage():
			count.enraged+=1
			if g.menu:g.menu.tell("danced","Now they are really cross. Faster, too, and not so careful",4.5,2)
	g.folk.admire(self)

# What it looks like just now.
func pose(dt:float):
	if coming and coming.t<m.Creature.moves("macaque").catch_it.on/24. or m.body.clip=="catch_it" and not m.body.ended:
		m.body.play("catch_it",1.,.08)
		if coming and is_instance_valid(coming.by):turn(coming.by.here-m.here,dt)
	elif chewing>0.:m.body.play("eat",1.35,.2)
	else:Dance.step(m.body,clip,beat,bpm,.14)

func turn(way:Vector2,dt:float):m.rotation.y=lerp_angle(m.rotation.y,atan2(way.x,way.y),minf(1.,dt*9.))

# --- Peanuts ----------------------------------------------------------------

func ready()->bool:return on and coming.is_empty() and chewing<=0.

# From here, by them. It is in the air for as long as animals.toss() says.
func tossed(from:Vector3,by):
	var nut:={"asset":"peanut","variant":"","state":""}
	var to:Vector3=m.heart()+Vector3.UP*.34
	coming={"t":clampf(.35+from.distance_to(to)*.11,.45,1.2),"by":by}
	count.thrown+=1
	g.animals.toss(g.animals.picture("peanut"),from,to,.7,func():
		coming={}
		if not is_instance_valid(m) or g.monkey!=m:return
		if on and m.heart().distance_to(to)<.6:
			count.caught+=1
			chewing=CHEW+.4
			m.body.hold(g.animals.picture("peanut"),"hand_R",Transform3D(Basis(),Vector3(0,-.03,.02)))
			if g.menu:g.menu.tell("peanut","For the artiste",3.)
		else:m.loot.place(nut.merged({"laid":true}),g.world.ground(Vector2(to.x,to.z))))
