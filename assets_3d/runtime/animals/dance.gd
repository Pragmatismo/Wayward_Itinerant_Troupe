extends RefCounted
## Monkeys that cannot help themselves. The clips are made by source/generators/animal_dances.py,
## all on the same beat, so any number of them can be at it together. How often one gets the urge
## is "dance" in the settings, from never to nothing else.
const FRAMES:=12.        # of a clip to one beat of the music
const PLAIN:=120.        # beats a minute at which a clip plays at its own speed
const BPM:=140.          # what they hear in their heads, when there is nothing else playing
const CATCHING:=9.       # metres
static var known_:={}

# The dances there are, by how far gone somebody has to be: 1, 2 or 3. how is all of them if it is 0.
static func known(moves:Dictionary,how:=0)->Array:
	var key:=moves.size()*10+how
	if not known_.has(key):
		var twos:=moves.values().map(func(c):return c.get("with",""))
		known_[key]=moves.keys().filter(func(id):
			var c:Dictionary=moves[id]
			return id.begins_with("dance_") and (how==0 or int(c.how)==how) and not c.has("with") and not c.has("hangs") and id not in twos)
	return known_[key]

# On to this one, wherever the music has got to.
static func step(body,id:String,beat:float,bpm:=BPM,ease_:=.16):
	var long:=float(body.moves(body.kind)[id].frames)
	var now:=fposmod(beat*FRAMES,long)
	if body.clip==id and absf(wrapf(body.clock-now,-long*.5,long*.5))<1.5:
		body.rate=bpm/PLAIN
		return
	body.play(id,bpm/PLAIN,ease_,true)
	body.clock=now

static func dancing(a)->bool:return a.now.get("dance",false)

# Does it feel like it? If so it has a routine, and so has anybody else who saw.
static func fancies(herd,a)->bool:
	var odds:float=herd.g.talk.settings.values.dance
	if odds<=0. or not a.body.has_clip("dance_sway") or a.aloft():return false
	var on:Array=herd.list.filter(func(b):return b!=a and dancing(b) and b.here.distance_to(a.here)<CATCHING)
	if randf()>=(maxf(odds,.6) if on else odds):return false
	routine(herd,a,on[0].body.clip if on and randf()<.5 else "")
	return true

static func routine(herd,a,like:=""):
	var moves:Dictionary=herd.moves(a.def.body)
	# To whoever is watching, if anybody is.
	var crowd:Array=herd.about(a.global_position,10.)
	crowd.sort_custom(func(p,q):return p.here.distance_squared_to(a.here)<q.here.distance_squared_to(a.here))
	var how:=1
	for i in randi_range(3,6):
		var id:String=like if like and i==0 else known(moves,how).pick_random()
		var once:bool=moves[id].has("goes") or id=="dance_flip"
		var s:={"do":"rest","clip":id,"left":(4. if once else 8.)*60./BPM,"dance":true}
		if crowd:s.look=crowd[0]
		a.next(s)
		how=mini(3,how+int(randf()<.6))
	if randf()<.5:a.act("bow",Callable(),{"dance":true})
	a.call_(func():a.say("happy"))
	herd.count.danced=herd.count.get("danced",0)+1
