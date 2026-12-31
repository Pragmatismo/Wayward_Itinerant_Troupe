extends Node3D
## Fireworks, over the water or anywhere else. Add it to a scene, call setup(where) and tick() it.
## They go up in ones, twos and handfuls. bang says when one goes off and where, for whoever wants
## to look up. sounds can have whistle and bangs in it: paths of streams, or the streams.
signal bang(at)
const COLOURS:=["ff5a4f","ffd35c","7fe0c8","ffffff","ff9ad0","8fb8ff","ffb04a","b6f07a"]
const UP:=1.25           # seconds from the ground
var place:=Vector3.ZERO
var gap:=[3.5,8.]        # seconds between one lot and the next
var high:=[20.,30.]
var wide:=11.            # how far along they go off from each other
var sounds:={}
var wait:=2.
var due:=[]              # [in how long, where it bursts, colour]
var dot:QuadMesh
var fade:=Gradient.new()
var glitter:=Shader.new()
var ball:=dots(110,5)
var flash:=OmniLight3D.new()
var bangs:=0

func setup(where:Vector3,what:={},noise:={}):
	place=where
	gap=what.get("every",gap)
	high=what.get("high",high)
	wide=what.get("wide",wide)
	sounds=noise
	var g:=GradientTexture2D.new()
	g.width=32
	g.height=32
	g.fill=GradientTexture2D.FILL_RADIAL
	g.fill_from=Vector2(.5,.5)
	g.fill_to=Vector2(1.,.5)
	g.gradient=Gradient.new()
	g.gradient.offsets=PackedFloat32Array([0.,.25,1.])
	g.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.8),Color(1,1,1,0)])
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo=true
	m.disable_fog=true
	m.albedo_texture=g
	dot=QuadMesh.new()
	dot.material=m
	fade.offsets=PackedFloat32Array([0.,.12,.6,1.])
	fade.colors=PackedColorArray([Color.WHITE,Color.WHITE,Color(1,1,1,.75),Color(1,1,1,0)])
	glitter.code=GLITTER
	add_child(flash)
	flash.omni_range=95.
	flash.omni_attenuation=.7
	flash.light_energy=0.

func tick(dt:float):
	flash.light_energy=maxf(0.,flash.light_energy-dt*4.5)
	flash.visible=flash.light_energy>0.
	wait-=dt
	if wait<=0.:
		wait=randf_range(gap[0],gap[1])
		var many:int=[1,1,2,3,5].pick_random()
		for i in many:launch(i*randf_range(.22,.5))
	for d in due.duplicate():
		d[0]-=dt
		if d[0]<=0.:
			due.erase(d)
			burst(d[1],d[2])

func launch(after:=0.):
	var at:=place+Vector3(randf_range(-wide,wide),randf_range(high[0],high[1]),randf_range(-wide,wide)*.4)
	due.append([after+UP,at,Color(COLOURS.pick_random())])
	if randf()<.6:noise("whistle",.5)
	var t:=create_tween()
	t.tween_interval(maxf(.001,after))
	t.tween_callback(rise.bind(at))

func rise(at:Vector3):
	var trail:=sparks(26,.55,Color("ffd9a0"),.16)
	trail.one_shot=false
	trail.explosiveness=0.
	trail.spread=8.
	trail.direction=Vector3.DOWN
	trail.initial_velocity_min=1.
	trail.initial_velocity_max=2.5
	trail.position=Vector3(at.x,place.y,at.z)
	var t:=trail.create_tween()
	t.tween_property(trail,"position",at,UP).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func():trail.emitting=false)
	t.tween_interval(.7)
	t.tween_callback(trail.queue_free)

func sparks(many:int,long:float,ink:Color,size:float)->CPUParticles3D:
	var p:=CPUParticles3D.new()
	p.amount=many
	p.lifetime=long
	p.one_shot=true
	p.explosiveness=.97
	p.spread=180.
	p.local_coords=false
	p.mesh=dot
	p.color=ink
	p.color_ramp=fade
	p.scale_amount_min=size*.7
	p.scale_amount_max=size*1.4
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func burst(at:Vector3,ink:Color):
	# A round one, one inside another, a ring, or gold that hangs about and falls.
	var kind:=randi()%4
	var second:=Color(COLOURS.pick_random())
	if kind==3:stars(at,Color("ffb347"),13.,3.4,5.2,1.)
	elif kind==2:
		stars(at,ink,19.,2.3,2.2,.05)
		stars(at,second,8.,2.1,2.2,1.)
	else:
		stars(at,ink,19.,2.5,2.4,1.)
		if kind==1:stars(at,second,9.5,2.2,2.4,1.)
	flash.position=at
	flash.light_color=ink.lerp(Color.WHITE,.35)
	flash.light_energy=3.2
	bangs+=1
	noise("bangs",1.)
	bang.emit(at)

# All of one colour, going out from the middle and slowing down. flat squashes the ball into a ring.
func stars(at:Vector3,ink:Color,speed:float,long:float,falls:float,flat:float):
	var q:=MeshInstance3D.new()
	q.mesh=ball
	q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.custom_aabb=AABB(Vector3.ONE*-16.,Vector3.ONE*32.)
	var m:=ShaderMaterial.new()
	m.shader=glitter
	for row in [["ink",ink],["speed",speed],["long",long],["falls",falls]]:m.set_shader_parameter(row[0],row[1])
	q.material_override=m
	add_child(q)
	q.transform=Transform3D(Basis.from_euler(Vector3(randf_range(-.9,.9),randf()*TAU,randf_range(-.9,.9)))*Basis.from_scale(Vector3(1.,flat,1.)),at)
	var t:=q.create_tween()
	t.tween_method(func(v:float):m.set_shader_parameter("age",v),0.,long,long)
	t.tween_callback(q.queue_free)

# Evenly spread directions, each with a few dots along its tail. NORMAL is the way it goes, UV the
# corner of the dot and UV2 how far back along the tail it is and how it twinkles.
static func dots(many:int,tail:int)->ArrayMesh:
	var t:=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in many:
		var y:=1.-2.*(i+.5)/many
		var way:=Vector3(sqrt(1.-y*y)*cos(i*2.39996),y,sqrt(1.-y*y)*sin(i*2.39996))*randf_range(.93,1.04)
		var twinkle:=randf()
		for k in tail:
			for c in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
				t.set_uv(c)
				t.set_uv2(Vector2(float(k)/tail,twinkle))
				t.set_color(Color(way.x*.4+.5,way.y*.4+.5,way.z*.4+.5))
				t.add_vertex(Vector3.ZERO)
	return t.commit()

const GLITTER:="""shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled,fog_disabled;
uniform vec3 ink:source_color;uniform float speed=10.;uniform float long=2.3;uniform float falls=2.4;uniform float age=0.;
varying float how;
void vertex(){
	float back=UV2.x*.62;float t=max(0.,age-back*(.25+age*.5));
	vec3 way=(COLOR.rgb-.5)/.4;
	vec3 at=(MODEL_MATRIX*vec4(way*speed*(1.-exp(-1.9*t))/1.9,1.)).xyz-vec3(0.,falls*t*t*.5,0.);
	float left=1.-age/long;
	float size=.52*(1.-UV2.x*.62)*(.55+.45*left);
	vec4 seen=VIEW_MATRIX*vec4(at,1.);
	// Never too small to see from the far side of the harbour.
	size=max(size,-seen.z*.0045);
	seen.xy+=UV*size;
	how=(1.-UV2.x)*(1.-UV2.x)*smoothstep(0.,.45,left)*mix(1.,.45+.55*sin(age*34.+UV2.y*60.),smoothstep(.45,.9,age/long));
	POSITION=PROJECTION_MATRIX*seen;
}
void fragment(){
	float d=1.-min(1.,length(UV));
	ALBEDO=mix(ink,vec3(1.),smoothstep(.72,1.,d)*.45)*d*d*max(how,0.)*2.1;
}
"""

func noise(kind:String,loud:float):
	var s=sounds.get(kind)
	if s is Array:s=s.pick_random() if s else null
	if s==null:return
	var p:=AudioStreamPlayer.new()
	p.stream=load(s) if s is String else s
	p.volume_db=linear_to_db(loud*randf_range(.55,.9))
	p.pitch_scale=randf_range(.86,1.12)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
