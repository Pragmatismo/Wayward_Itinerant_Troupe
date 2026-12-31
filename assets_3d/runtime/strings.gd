extends RefCounted
## Music out of anything somebody is really playing. Every instrument has its own file, all the same
## length and all keeping the same time, so a quartet with somebody missing is a trio.
const Layers=preload("res://layers.gd")
const TUNES:={"quartet_seat":{"Violin":"waltz_violin","Second violin":"waltz_second_violin","Viola":"waltz_viola","Cello":"waltz_cello"}}
const PLAYS:=["waltz","lively","slow"]
const FAR:=46.
var g
var players:={}          # object id -> AudioStreamPlayer3D
var streams:={}
var wait:=0.
var began:=0.            # so that somebody who comes in late comes in at the right place
var clock:=0.

func file(o)->String:return TUNES.get(o.f.get("model",""),{}).get(o.f.get("variant",""),"")

# Is anybody getting a tune out of it at the moment?
func playing(o)->bool:
	return file(o)!="" and g.sessions.any(func(s):return s.obj==o and s.phase=="actions" and s.key in PLAYS)

func stream(id:String)->AudioStream:
	if not streams.has(id):
		var path:String=g.base.path_join("music/%s.ogg"%id)
		streams[id]=AudioStreamOggVorbis.load_from_file(Layers.at(path)) if Layers.has(path) else null
		if streams[id]:streams[id].loop=true
	return streams[id]

func tick(dt:float):
	clock+=dt
	wait-=dt
	if wait>0.:return
	wait=.15
	var on:={}
	for s in g.sessions:
		if s.obj and s.phase=="actions" and s.key in PLAYS and file(s.obj) and is_instance_valid(s.obj.node):on[s.obj.f.id]=s.obj
	for id in players.keys():
		if on.has(id) and is_instance_valid(players[id]):continue
		if is_instance_valid(players[id]):players[id].queue_free()
		players.erase(id)
	var loud:float=g.talk.settings.values.get("music",1.)
	if on.is_empty():began=clock
	for id in on:
		if not players.has(id):
			var it:=stream(file(on[id]))
			if it==null:continue
			var p:=AudioStreamPlayer3D.new()
			p.stream=it
			p.unit_size=9.
			p.max_distance=FAR
			on[id].node.add_child(p)
			p.position.y=1.1
			p.play(fposmod(clock-began,it.get_length()))
			players[id]=p
		players[id].volume_db=linear_to_db(maxf(.0001,loud))
