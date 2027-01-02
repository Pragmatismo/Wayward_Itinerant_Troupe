extends RefCounted
## What animals sound like. sounds in a species file says what goes with which clip, says in the
## clip says on which frames, and far is how many metres off people look round.
const Layers=preload("res://layers.gd")
const Creature=preload("res://runtime/animals/creature.gd")
const HUSH:=5.           # seconds before the same animal turns heads again
static var streams:={}
var h                    # animals.gd
var last:={}             # animal -> when it last turned heads
var count:=0

static func stream(id:String)->AudioStream:
	if not streams.has(id):
		var path:=Creature.root.path_join("sounds/%s.ogg"%id)
		streams[id]=AudioStreamOggVorbis.load_from_file(Layers.at(path)) if Layers.has(path) else null
	return streams[id]

# Whatever goes with this clip, if the clip has just got to it.
func follow(a,was:float,now:float):
	var d:Dictionary=a.def.get("sounds",{}).get(a.body.clip,{})
	if d.is_empty():return
	for f in Creature.moves(a.def.body).get(a.body.clip,{}).get("says",[0]):
		if was<=f and f<now or now<was and (f>=was or f<now):
			if d.has("rest") and h.g.behaviour.elapsed-a.get_meta("said",-INF)<d.rest:return
			a.set_meta("said",h.g.behaviour.elapsed)
			# In the middle of a hunt, it is about whatever it is after.
			make(a,d,a.hunt.prey if a.hunting() else null)
			return

# about is what set it off, if it was something.
func make(a,d:Dictionary,about=null):
	count+=1
	var far:float=d.get("far",8.)
	if far>=14. and h.g.behaviour.elapsed-last.get(a,-INF)>HUSH:
		last[a]=h.g.behaviour.elapsed
		h.heard(a,far,about)
	var loud:float=h.g.talk.settings.values.animals
	var it:=stream(d.play.pick_random())
	if it==null or loud<=0.:return
	var p:=AudioStreamPlayer3D.new()
	p.stream=it
	p.volume_db=linear_to_db(loud*d.get("loud",1.))
	# Somebody whistling for them is not one of them.
	p.pitch_scale=clampf(randf_range(.95,1.05)/(a.size_() if a.has_method("size_") else 1.),.5,2.)
	p.unit_size=maxf(1.,far*.28)
	p.max_distance=far*2.6
	a.add_child(p)
	p.position.y=.3
	p.finished.connect(p.queue_free)
	p.play()

# One of these, here. Nothing at all if there is no such sound.
func play(ids:Array,at:Vector3,loud:=.6,far:=18.,pitch:=1.):
	var volume:float=h.g.talk.settings.values.animals*loud
	if ids.is_empty() or volume<=0. or h.g.cam.global_position.distance_to(at)>far*2.6:return
	var it:=stream(ids.pick_random())
	if it==null:return
	var p:=AudioStreamPlayer3D.new()
	p.stream=it
	p.volume_db=linear_to_db(volume)
	p.pitch_scale=pitch*randf_range(.94,1.06)
	p.unit_size=maxf(1.,far*.28)
	p.max_distance=far*2.6
	h.g.world.add_child(p)
	p.global_position=at
	p.finished.connect(p.queue_free)
	p.play()

func forget(a):last.erase(a)
