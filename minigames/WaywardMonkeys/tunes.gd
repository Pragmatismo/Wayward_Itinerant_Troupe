extends Node
## The band. Everything at the party happens on the beat, and this is what knows where that is.
## The files are named in world.json with how fast they are, so any others will do in their place:
## "before" and "after" go round and round, and "drop" is played once in between.
var bpm:=140.
var beat:=0.             # since the party began
var playing:=""
var since:=0.            # the beat that one started on
var long:=INF            # in beats
var sounds:={}
var loud:=1.
var follow:=DisplayServer.get_name()!="headless"   # nobody is listening, so nobody minds
var band:=AudioStreamPlayer.new()

static func read(path:String)->AudioStream:
	# Straight from the file, so it can be swapped for another without opening Godot.
	return AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path(path)) if FileAccess.file_exists(path) else null

func setup(m:Dictionary,folder:String):
	bpm=float(m.get("bpm",140.))
	add_child(band)
	for file in DirAccess.get_files_at(folder):if file.get_extension()=="ogg":sounds[file.get_basename()]=folder.path_join(file)
	for key in ["before","drop","after"]:if m.has(key):sounds[key]=folder.path_join(m[key])

func seconds(beats:float)->float:return beats*60./bpm

func sound(name:String)->AudioStream:
	if sounds.get(name) is String:sounds[name]=read(sounds[name])
	return sounds.get(name)

# From now.
func strike_up(name:String):
	var s:=sound(name)
	playing=name
	since=beat
	long=INF
	band.stop()
	if s==null:return
	if s is AudioStreamOggVorbis:s.loop=name!="drop"
	long=s.get_length()*bpm/60.
	band.stream=s
	band.volume_db=linear_to_db(loud)
	band.play()

# Once, over the top. high is how many times faster, for a voice.
func effect(name:String,gain:=1.,high:=1.):
	var s:=sound(name)
	if s==null:return
	var p:=AudioStreamPlayer.new()
	p.stream=s
	p.pitch_scale=high
	p.volume_db=linear_to_db(gain*loud)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func tick(dt:float):
	beat+=dt*bpm/60.
	if not follow or not band.playing:return
	# What is coming out of the speakers is what everybody is dancing to.
	var heard:=(band.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency())*bpm/60.
	var off:=heard-fposmod(beat-since,long)
	if long<INF and playing!="drop":off=wrapf(off,-long*.5,long*.5)
	beat+=clampf(off,-.5,.5)*minf(1.,dt*3.) if absf(off)<1. else off if absf(off)<4. else 0.

func fade(over:float):
	var t:=create_tween()
	t.tween_property(band,"volume_db",-50.,over)
