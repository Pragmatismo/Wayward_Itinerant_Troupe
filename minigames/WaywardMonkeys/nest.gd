extends Node3D
## Home, and the way to the party. Paper lanterns round the tree, the band just about to be heard
## from there, and, once there is nothing left on the list to fetch, a light you can see over the
## roof of the hotel.
const Cat=preload("res://catalog.gd")
const Glow=preload("res://glow.gd")
const Tunes=preload("res://tunes.gd")
const RING:=[-2.2,-1.1,1.1,2.2]  # round from the way it faces, where the lanterns stand
const OUT:=1.75
var g
var beam:=MeshInstance3D.new()
var light:=ShaderMaterial.new()
var band:=AudioStreamPlayer3D.new()
var lit:=0.
var time:=0.

func setup(game):
	g=game
	var nest:=Vector2(g.level.start[0],g.level.start[1])
	var face:=deg_to_rad(g.level.get("face",0.))
	position=g.home()
	var tex:=Glow.disc()
	for i in RING.size():
		var way:=Vector2(sin(face+RING[i]),cos(face+RING[i]))
		var at:Vector3=g.world.ground(nest+way*OUT)+Vector3.UP*float(g.level.get("up",0.))
		# Not in the tree.
		if not g.posse.ray(global_position+Vector3.UP*.5,at+Vector3.UP*.5).is_empty():continue
		var node:=MeshInstance3D.new()
		node.mesh=Cat.mesh("party_lantern|%s|On a crook"%["Paper lanterns","Sea glass"][i%2])
		add_child(node)
		node.global_position=at
		node.rotation.y=face+RING[i]
		var halo:=MeshInstance3D.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2.ONE*.75
		halo.mesh=quad
		var m:=glowing(Color("ffb55c") if i%2==0 else Color("7fd8d0"),.55)
		m.albedo_texture=tex
		m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		halo.material_override=m
		halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(halo)
		halo.position=Vector3(.245,.89,0)
	# Up and out over the rooftops.
	var tube:=CylinderMesh.new()
	tube.top_radius=2.2
	tube.bottom_radius=.55
	tube.height=46.
	tube.cap_top=false
	tube.cap_bottom=false
	tube.radial_segments=20
	var soft:=Shader.new()
	soft.code="shader_type spatial;render_mode unshaded,blend_add,cull_back,depth_draw_never,shadows_disabled,fog_disabled;uniform vec3 tint:source_color;uniform float how=0.;varying float up;void vertex(){up=VERTEX.y/46.+.5;}void fragment(){float edge=abs(dot(normalize(NORMAL),normalize(VIEW)));ALBEDO=tint;ALPHA=how*pow(edge,2.4)*smoothstep(0.,.03,up)*(1.-smoothstep(.15,1.,up));}"
	light.shader=soft
	light.set_shader_parameter("tint",Color("ffc766"))
	beam.mesh=tube
	beam.material_override=light
	beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	beam.position.y=23.
	beam.hide()
	# Somebody has started without us.
	var tune:=Tunes.read(g.main.saga.WORLDS+"/music/"+g.main.saga.world.get("music",{}).get("before","before.ogg"))
	if tune:
		tune.loop=true
		band.stream=tune
		band.unit_size=3.
		band.max_distance=42.
		band.volume_db=-9.
		band.attenuation_filter_cutoff_hz=2600.
		add_child(band)
		band.position.y=1.
		band.play(randf()*tune.get_length())

static func glowing(c:Color,how:float)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.albedo_color=Color(c,how)
	m.disable_receive_shadows=true
	return m

func tick(dt:float,ready_:bool):
	time+=dt
	lit=move_toward(lit,1. if ready_ else 0.,dt*.8)
	beam.visible=lit>0.
	light.set_shader_parameter("how",lit*(.62+.10*sin(time*2.6)))
	band.volume_db=lerpf(-9.,2.,lit)
	band.max_distance=lerpf(42.,75.,lit)
