extends Node3D
## Lights that come on as it gets dark. Whatever on the map has a bulb in it gives out light, so
## anything put there in the map editor joins in.
const Cat=preload("res://catalog.gd")
var lamps:=[]            # [light, how bright, does it flicker, where the flicker is]
var halos:=[]            # materials
var time:=0.
var night:=-1.
var fire:=OmniLight3D.new()      # somebody has a bonfire going, behind whoever is watching

static func disc()->Texture2D:
	var g:=GradientTexture2D.new()
	g.width=64
	g.height=64
	g.fill=GradientTexture2D.FILL_RADIAL
	g.fill_from=Vector2(.5,.5)
	g.fill_to=Vector2(1.,.5)
	g.gradient=Gradient.new()
	g.gradient.offsets=PackedFloat32Array([0.,.18,.5,1.])
	g.gradient.colors=PackedColorArray([Color(1,1,1,1),Color(1,1,1,.55),Color(1,1,1,.14),Color(1,1,1,0)])
	return g

# Out in the street the night is painted over everything, so there it takes more to show. Nothing is
# painted over a room, so a lamp under a roof is only ever a warm patch on what can be seen already.
# Unless there is a film on, and then the dark is painted over that too, whatever time it is.
var strong:=1.
var big:=1.
const INDOORS:=.65       # and the more of them there are close together, the less each one does
const CROWD:=7.
const FILM:=3.2
var place=null

func setup(world):
	place=world
	var tex:=disc()
	var kinds:={}
	var inside:=[]
	for o in world.objects.values():
		var f:Dictionary=o.f
		var parts:Array=Cat.entries.get(f.get("model",""),{}).get("variants",{}).get(f.get("variant",""),{}).get(f.get("state",""),[])
		var bulbs:Array=parts.filter(func(p):return p[0]=="bulb")
		if bulbs.is_empty():continue
		var middle:=Vector3.ZERO
		var tone:=Color.BLACK
		var flame:bool=f.model.contains("torch")
		var first:Vector3=o.node.global_transform*Vector3(bulbs[0][2],bulbs[0][3],bulbs[0][4])
		var film:bool=world.daylight.in_the_dark(first)
		var roofed:bool=world.daylight.sheltered(first-Vector3.UP*.1) and not film
		for p in bulbs:
			var at:Vector3=o.node.global_transform*Vector3(p[2],p[3],p[4])
			middle+=at/bulbs.size()
			tone+=Color(p[1])/bulbs.size()
			if flame and p!=bulbs[0]:continue
			var key:=[p[1],roofed,film]
			if not kinds.has(key):kinds[key]=[]
			kinds[key].append(Transform3D(Basis.from_scale(Vector3.ONE*(minf(clampf(minf(p[5],p[7])*(5.5 if flame else 3.),.12,.6),room(at)) if roofed else clampf(p[5]*(5.5 if flame else 3.6),.16,1.)*(1.2 if film else big))),at))
		var l:=OmniLight3D.new()
		l.light_color=tone.lerp(Color("ffb870"),.45)
		# Further, for one up on a post.
		l.omni_range=maxf(4.6 if bulbs.size()>1 and not flame else 3.4,(middle.y-world.ground(Vector2(middle.x,middle.z)).y)*2.3)
		l.omni_attenuation=1.1
		l.shadow_enabled=false
		add_child(l)
		l.global_position=middle
		lamps.append([l,1.5 if bulbs.size()>1 and not flame else 1.15,flame,randf()*9.,film])
		if roofed:inside.append(lamps.size()-1)
		else:lamps[-1][1]*=FILM if film else strong
	for i in inside:
		var at:Vector3=lamps[i][0].position
		lamps[i][1]*=INDOORS/sqrt(inside.filter(func(k):return lamps[k][0].position.distance_squared_to(at)<CROWD*CROWD).size())

	for ink in kinds:
		var m:=glare(tex)
		m.albedo_color=Color(ink[0])
		if ink[1] or ink[2]:m.use_z_clip_scale=false
		halos.append([m,Color(ink[0])*(.45 if ink[1] else 1.),ink[1],ink[2]])
		var many:=MultiMesh.new()
		many.transform_format=MultiMesh.TRANSFORM_3D
		many.mesh=QuadMesh.new()
		many.instance_count=kinds[ink].size()
		for i in kinds[ink].size():many.set_instance_transform(i,kinds[ink][i])
		var q:=MultiMeshInstance3D.new()
		q.multimesh=many
		q.material_override=m
		q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)

# No bigger than there is room for under the ceiling, or it shows on top of the roof.
func room(at:Vector3)->float:
	var h:float=place.daylight.under(Vector2(at.x,at.z))
	return maxf(.1,(h-at.y)*2.) if h>at.y else INF

func glare(tex:Texture2D)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale=true
	m.albedo_texture=tex
	m.disable_receive_shadows=true
	if strong>1.:
		# In front of the lamp it belongs to.
		m.use_z_clip_scale=true
		m.z_clip_scale=.975
	return m

# A whole town of them: only the nearest few light anything up, and none of them by day.
const NEAREST:=8
var wait:=0.
func street(from:Vector3,how:float,dt:float,people:=[]):
	visible=how>.05 or place.daylight.in_the_dark(from)
	if not visible:return
	if absf(how-night)>.01:dark(how)
	carried(people)
	wait-=dt
	if wait<=0.:
		wait=.4
		lamps.sort_custom(func(a,b):return a[0].position.distance_squared_to(from)<b[0].position.distance_squared_to(from))
		for i in lamps.size():lamps[i][0].visible=i<NEAREST
	tick(dt)

# And whatever people are walking about with that has a light in it.
var hands:MultiMeshInstance3D
var where:={}
func carried(people:Array):
	if hands==null:
		hands=MultiMeshInstance3D.new()
		hands.multimesh=MultiMesh.new()
		hands.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		hands.multimesh.mesh=QuadMesh.new()
		hands.multimesh.instance_count=64
		var m:StandardMaterial3D=glare(disc())
		m.albedo_color=Color(1.,.62,.28)
		hands.material_override=m
		hands.custom_aabb=AABB(Vector3.ONE*-200.,Vector3.ONE*400.)
		add_child(hands)
	var n:=0
	for p in people:
		if n>=64 or not is_instance_valid(p) or not p.visible or not p.held or p.body.items.is_empty():continue
		var key:String=p.held.asset+"|"+p.held.get("variant","")
		if not where.has(key):
			var bulbs:Array=Cat.entries.get(p.held.asset,{}).get("variants",{}).get(p.held.get("variant",""),{}).get(p.held.get("state",""),[]).filter(func(q):return q[0]=="bulb")
			where[key]=null if bulbs.is_empty() else Vector3(bulbs[0][2],bulbs[0][3],bulbs[0][4])
		if where[key]==null:continue
		hands.multimesh.set_instance_transform(n,Transform3D(Basis.from_scale(Vector3.ONE*1.5),p.body.items[0].global_transform*where[key]))
		n+=1
	hands.multimesh.visible_instance_count=n

func bonfire(at:Vector3):
	fire.light_color=Color("ffd9ad")
	fire.omni_range=8.
	fire.omni_attenuation=.7
	add_child(fire)
	fire.global_position=at

func dark(how:float):
	night=how
	for h in halos:h[0].albedo_color=h[1]*(.72 if h[3] else .22+.50*how if how>.05 or strong<=1. else 0.)*(1. if h[2] else lerpf(1.,1.45,clampf(strong-1.,0.,1.)))

func tick(dt:float):
	time+=dt
	fire.light_energy=(.30+.25*maxf(0.,night))*(1.+.07*sin(time*7.)+.05*sin(time*16.3))
	for row in lamps:
		row[0].light_energy=row[1]*(1.2 if row[4] else .25+.95*night if night>.05 or strong<=1. else 0.)*(1.+(.14*sin(time*11.+row[3])+.10*sin(time*23.7+row[3]*2.)) if row[2] else 1.)
