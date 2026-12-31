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

func setup(world):
	var tex:=disc()
	var kinds:={}
	for o in world.objects.values():
		var f:Dictionary=o.f
		var parts:Array=Cat.entries.get(f.get("model",""),{}).get("variants",{}).get(f.get("variant",""),{}).get(f.get("state",""),[])
		var bulbs:Array=parts.filter(func(p):return p[0]=="bulb")
		if bulbs.is_empty():continue
		var middle:=Vector3.ZERO
		var tone:=Color.BLACK
		var flame:bool=f.model.contains("torch")
		for p in bulbs:
			var at:Vector3=o.node.global_transform*Vector3(p[2],p[3],p[4])
			middle+=at/bulbs.size()
			tone+=Color(p[1])/bulbs.size()
			if flame and p!=bulbs[0]:continue
			if not kinds.has(p[1]):
				var m:=StandardMaterial3D.new()
				m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
				m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
				m.albedo_texture=tex
				m.albedo_color=Color(p[1])
				m.disable_receive_shadows=true
				m.no_depth_test=false
				kinds[p[1]]=m
				halos.append([m,Color(p[1])])
			var q:=MeshInstance3D.new()
			var quad:=QuadMesh.new()
			quad.size=Vector2.ONE*clampf(p[5]*(5.5 if flame else 3.6),.16,1.)
			q.mesh=quad
			q.material_override=kinds[p[1]]
			q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(q)
			q.global_position=at
		var l:=OmniLight3D.new()
		l.light_color=tone.lerp(Color("ffb870"),.45)
		l.omni_range=4.6 if bulbs.size()>1 and not flame else 3.4
		l.omni_attenuation=1.1
		l.shadow_enabled=false
		add_child(l)
		l.global_position=middle
		lamps.append([l,1.5 if bulbs.size()>1 and not flame else 1.15,flame,randf()*9.])

func bonfire(at:Vector3):
	fire.light_color=Color("ffd9ad")
	fire.omni_range=8.
	fire.omni_attenuation=.7
	add_child(fire)
	fire.global_position=at

func dark(how:float):
	night=how
	for h in halos:h[0].albedo_color=h[1]*(.22+.50*how)

func tick(dt:float):
	time+=dt
	fire.light_energy=(.30+.25*maxf(0.,night))*(1.+.07*sin(time*7.)+.05*sin(time*16.3))
	for row in lamps:
		row[0].light_energy=row[1]*(.25+.95*maxf(0.,night))*(1.+(.14*sin(time*11.+row[3])+.10*sin(time*23.7+row[3]*2.)) if row[2] else 1.)
