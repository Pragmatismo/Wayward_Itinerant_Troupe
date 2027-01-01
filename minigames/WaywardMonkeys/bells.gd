extends Node3D
## Bells. Any model with parts marked bell can be rung, by hand or by running into it. rung says
## when and where, for whoever wants to do something about it.
signal rung(at)
const Kit=preload("res://kit_mesh.gd")
const Cat=preload("res://catalog.gd")
const Tunes=preload("res://tunes.gd")
const REACH:=.55         # past the outside of it
const HIT:=2.6           # this fast into the side of one rings it
const SWING:=.62         # how far over it goes, in radians
const TOLL:=1.05         # seconds from side to side
const FADE:=.42          # how much is left of it after that
var g
var list:=[]             # {"o" what it is in, "at", "box", "node" once it hangs by itself, "since" it was rung, "tolls"}
var stroke:AudioStream
var tannoy:AudioStream    # for anything whose kit has a tannoy, which is heard all over
var chime:AudioStream     # and for whoever is supposed to be using it
var notice:=28.          # seconds to the next announcement. What they are is adverts in the level
var said:=-1
var count:=0

func setup(game):
	g=game
	stroke=Tunes.read("res://worlds/music/bell.ogg")
	tannoy=Tunes.read("res://worlds/music/tannoy.ogg")
	chime=Tunes.read("res://worlds/music/chime.ogg")
	for o in g.world.objects.values():
		if o.prop or not is_instance_valid(o.node) or not o.f.has("model"):continue
		var keys:PackedStringArray=Cat.appearance(o.f).split("|")
		if keys.size()!=3 or not Cat.entries.has(keys[0]):continue
		var rows:Array=Cat.entries[keys[0]].variants[keys[1]][keys[2]]
		var mine:=rows.filter(func(r):return word(r)=="bell")
		if mine.is_empty():continue
		var mesh:ArrayMesh=Kit.build(mine)
		var box:=mesh.get_aabb()
		list.append({"o":o,"keys":keys,"mesh":mesh,"rest":rows.filter(func(r):return word(r)!="bell"),"box":box,"at":o.node.global_transform*box.get_center(),"node":null,"was":null,"since":INF,"tolls":0,"tannoy":Cat.entries[keys[0]].get("tannoy",false),"word":"Say something" if Cat.entries[keys[0]].get("tannoy",false) else "Ring it"})

static func word(row:Array)->String:
	if row.size()<13:return ""
	return row[12] if row[12] is String else row[12].get("word","") if row[12] is Dictionary else ""

func far(b:Dictionary,p:Vector3)->float:
	if not is_instance_valid(b.o.node):return INF
	var q:Vector3=b.o.node.global_transform.affine_inverse()*p
	return q.distance_to(q.clamp(b.box.position,b.box.end))

func near(p:Vector3)->Dictionary:
	for b in list:if b.at.distance_to(p)<3. and far(b,p)<REACH:return b
	return {}

func pull(p:Vector3)->bool:
	var b:=near(p)
	if b:ring(b)
	return not b.is_empty()

func ring(b:Dictionary):
	if b.tannoy:return speak(b)
	# Hung on its own only once it has to move.
	if b.node==null:
		b.was=b.o.node.mesh
		b.o.node.mesh=Kit.build(b.rest,Cat.kit_texture(b.keys[0],b.keys[1],b.keys[2]))
		b.node=Node3D.new()
		b.o.node.add_child(b.node)
		b.node.position=b.box.get_center()+Vector3.UP*b.box.size.y*.5
		var hung:=MeshInstance3D.new()
		hung.mesh=b.mesh
		hung.position=-b.node.position
		b.node.add_child(hung)
	b.since=0.
	b.tolls=0
	count+=1
	rung.emit(b.at)

# Nobody was ready for that, least of all the monkey.
func speak(b:Dictionary):
	b.since=0.
	count+=1
	rung.emit(b.at)
	notice=maxf(notice,20.)
	heard(tannoy,-7.)

func heard(what:AudioStream,loud:float):
	if what==null:return
	var p:=AudioStreamPlayer.new()
	p.stream=what
	p.volume_db=loud
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

# Would customers please note. Only where there is something to say it over.
func announce(dt:float):
	var all:Array=g.level.get("adverts",[])
	if all.is_empty() or not g.menu or not list.any(func(b):return b.tannoy):return
	notice-=dt
	if notice>0. or g.menu.hint.modulate.a>0.:return
	notice=randf_range(38.,62.)
	said=(said+1)%all.size()
	heard(chime,-13.)
	g.menu.tell("advert%d"%said,"Bing bong.  “%s”"%all[said],6.5,99)

func tick(dt:float,m):
	announce(dt)
	for b in list:
		if b.tannoy:
			b.since+=dt
			continue
		if m and b.since>.6 and m.velocity.length()>HIT and b.at.distance_to(m.position)<2. and far(b,m.heart())<.24:ring(b)
		if b.since==INF:continue
		var was:float=b.since
		b.since+=dt
		var left:=pow(FADE,b.since/TOLL)
		if is_instance_valid(b.node):b.node.rotation.x=SWING*left*sin(b.since*PI/TOLL)
		if b.tolls<4 and b.since>=b.tolls*TOLL+.1:
			toll(b,pow(FADE,b.tolls))
			b.tolls+=1
		if left<.004:
			b.since=INF
			if is_instance_valid(b.node):b.node.rotation.x=0.

func toll(b:Dictionary,loud:float):
	if stroke==null:return
	var p:=AudioStreamPlayer3D.new()
	p.stream=stroke
	# A bigger one is deeper.
	p.pitch_scale=clampf(.62/maxf(.1,b.box.size.x),.5,2.)
	p.volume_db=linear_to_db(loud)
	p.unit_size=22.
	p.max_distance=160.
	add_child(p)
	p.global_position=b.at
	p.finished.connect(p.queue_free)
	p.play()

# As it was before anybody touched it.
func _exit_tree():
	for b in list:
		if b.node and is_instance_valid(b.o.node):
			b.o.node.mesh=b.was
			b.node.queue_free()
	list.clear()
