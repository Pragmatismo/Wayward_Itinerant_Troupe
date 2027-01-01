extends RefCounted
## The pictures. Anything with a film in its kit is a screen, and shows whatever is in the cinema
## folder, one after another, for ever. A project's own cinema folder comes first, and then the
## library's. The files are Ogg Theora, which is the only kind Godot plays by itself: .ogv, or .ogg
## with pictures in. Small ones are fine, and the screen is a good way off.
##
## Every screen on a map is showing the same film at the same moment, as it is the only print.
## It stops when there is nobody near enough to see it, and carries on from there. A region with a
## screen and rows of seats in it is kept dark while there is anything to show.
const Layers=preload("res://layers.gd")
const Cat=preload("res://catalog.gd")
const KINDS:=["ogv","ogg"]
const NEAR:=48.          # metres. Further off than this from every screen and nobody is watching
const LOUD:=8.           # full volume, this near
const QUIET:=.16         # what is left of it through a wall
const LIT:=1.5
var g
var reels:=[]            # every film there is, in order
var on:=-1
var player:VideoStreamPlayer
var screens:=[]          # [object, the picture, a light]
var bad:={}              # files that would not play
var wait:=0.
var count:=0             # films begun

func films()->Array:
	var folder:String=g.base.path_join("cinema")
	var out:=[]
	var own:String=Layers.mine(folder)
	var mine:Array=[] if not own or not DirAccess.dir_exists_absolute(own) else Array(DirAccess.get_files_at(own)).filter(func(f):return f.get_extension().to_lower() in KINDS)
	for name in mine if mine else Array(Layers.files(folder)):
		if name.get_extension().to_lower() in KINDS:out.append(Layers.at(folder.path_join(name)))
	out.sort_custom(func(a,b):return a.get_file().naturalnocasecmp_to(b.get_file())<0)
	return out

func enter():
	for s in screens:for n in s.slice(1):if is_instance_valid(n):n.queue_free()
	screens.clear()
	if is_instance_valid(player):player.queue_free()
	player=null
	on=-1
	g.world.daylight.darken([])
	reels=films()
	for o in g.world.objects.values():
		var film=Cat.entries.get(o.f.get("model",""),{}).get("film")
		if film is Dictionary:film=film.get(o.f.get("variant",""))
		if film is Array and is_instance_valid(o.node):hang(o,film)
	if screens and reels:g.world.daylight.darken(rooms())
	if screens.is_empty() or reels.is_empty() or DisplayServer.get_name()=="headless" and not OS.has_environment("CINEMA"):return
	player=VideoStreamPlayer.new()
	player.hide()
	player.finished.connect(next)
	g.add_child(player)
	next()

# Which rooms those are.
func rooms()->Array:
	var out:=[]
	for f in g.world.plan.features:
		if f.kind!="Region":continue
		var box:Rect2=g.world.Plan.footprint(f)
		var here:Array=screens.filter(func(s):return box.has_point(s[0].at))
		if here.is_empty() or not g.world.objects.values().any(func(o):return o.f.get("model","")=="cinema_seats" and box.has_point(o.at)):continue
		var s:Node3D=here[0][1]
		out.append([box,s.global_position,s.global_basis.z.normalized()])
	return out

func hang(o,film:Array):
	var q:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(film[3],film[4])
	q.mesh=quad
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color("15161a")
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	q.material_override=m
	q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.node.add_child(q)
	q.position=Vector3(film[0],film[1]+film[4]*.5,film[2])
	# Dark, for whatever shape the film turns out not to be.
	var dark:=q.duplicate()
	dark.material_override=m.duplicate()
	o.node.add_child(dark)
	dark.position=q.position-Vector3(0,0,.004)
	# What it does to the front row.
	var l:=OmniLight3D.new()
	l.light_color=Color("bcd4ff")
	l.omni_range=maxf(film[3],film[4])*1.5
	l.shadow_enabled=false
	l.light_energy=0.
	o.node.add_child(l)
	l.position=q.position+Vector3(0,0,film[4]*.8)
	screens.append([o,q,l,dark])

# The next one, or the same one again if that is all there is.
func next():
	if player==null:return
	for go in reels.size():
		on=(on+1)%reels.size()
		var path:String=reels[on]
		if bad.has(path):continue
		if not plays(path):
			bad[path]=true
			push_warning("%s is not an Ogg Theora film, so it cannot be shown"%path.get_file())
			continue
		var s:=VideoStreamTheora.new()
		s.file=path
		player.stream=s
		player.play()
		if player.is_playing():
			count+=1
			for row in screens:
				if not is_instance_valid(row[1]):continue
				row[1].material_override.albedo_color=Color.WHITE
				row[1].material_override.albedo_texture=player.get_video_texture()
			return
		bad[path]=true
	player.stream=null

# As big as it goes without stretching anybody.
func fit():
	var t:=player.get_video_texture()
	if t==null or t.get_height()<=0:return
	var long:=float(t.get_width())/t.get_height()
	for s in screens:
		if not is_instance_valid(s[1]):continue
		var all:Vector2=s[1].mesh.size
		s[1].scale=Vector3(minf(1.,all.y*long/all.x),minf(1.,all.x/long/all.y),1.)

# The first page of the file says what is in it.
static func plays(path:String)->bool:
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null:return false
	var head:=f.get_buffer(512).hex_encode()
	return head.begins_with("4f676753") and "theora".to_utf8_buffer().hex_encode() in head

func showing()->String:return reels[on].get_file().get_basename() if player and player.is_playing() else ""

func tick(dt:float):
	if player==null or player.stream==null:return
	wait-=dt
	var ear:Vector3=g.cam.global_position
	var best:=INF
	var at=null
	for s in screens:
		if not is_instance_valid(s[1]):continue
		var far:float=s[1].global_position.distance_to(ear)
		if far<best:
			best=far
			at=s[1]
		s[2].light_energy=LIT*(.72+.18*sin(player.stream_position*3.1)+.10*sin(player.stream_position*11.))*(1. if player.is_playing() and not player.paused else 0.)
	var when:float=player.stream_position
	g.world.daylight.screen_light(Color.from_hsv(fposmod(.58+.10*sin(when*.37)+.05*sin(when*1.9),1.),.22,.80+.14*sin(when*2.3)+.06*sin(when*9.)))
	player.paused=best>NEAR or g.get("monkey")==null and g.speed<=0.
	if at==null or wait>0.:return
	wait=.2
	fit()
	var to:Vector3=at.global_position+at.global_basis.z*.4
	var ray:=PhysicsRayQueryParameters3D.create(ear,to,4)
	var walled:bool=not g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	var loud:float=minf(1.,pow(LOUD/maxf(best,LOUD),1.4))*(QUIET if walled else 1.)*g.talk.settings.values.get("films",1.)
	player.volume_db=linear_to_db(maxf(.0001,loud))
