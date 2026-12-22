extends RefCounted
## Clear or bubbling water for tubs. Runs on its own clock with no tracks.
## The map editor's copy comes from tools/build.py --sync.
static var shader:Shader

# Row: ["spa_water", colour, x, surface y, z, width, 0, depth, yaw, rough, 0, 0, options].
# Options are jets 0 to 1, corner exponent (2 is round) and an under-water glow.
static func add(mesh:ArrayMesh,p:Array):
	var o:Dictionary=p[12]
	if not shader:
		shader=Shader.new()
		shader.code="""shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint:source_color;
uniform vec4 glow:source_color=vec4(0.);
uniform float jets=1.;
varying vec2 q;
vec2 hash(vec2 p){
	p=vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)));
	return fract(sin(p)*43758.5453);
}
// Distance to the nearest drifting bubble centre and that bubble's age.
vec2 cells(vec2 p,float t){
	vec2 n=floor(p),f=fract(p);
	float d=9.,age=0.;
	for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
		vec2 g=vec2(float(i),float(j)),h=hash(n+g);
		float a=fract(t*(.35+.5*h.x)+h.y);
		float e=length(g+.5+.38*sin(6.283*h+t)-f)/(.16+.40*sin(3.1416*a));
		if(e<d){d=e;age=a;}
	}
	return vec2(d,age);
}
void vertex(){
	q=VERTEX.xz;
	float edge=1.-smoothstep(.8,1.,UV.x);
	float swell=sin(q.x*9.+TIME*2.1)*cos(q.y*8.-TIME*1.7);
	float boil=sin(q.x*27.+TIME*6.)*sin(q.y*25.-TIME*7.)+.7*sin((q.x+q.y)*41.+TIME*9.);
	VERTEX.y+=edge*(.0035*swell+jets*(.007*swell+.006*boil));
}
void fragment(){
	float wave=sin(q.x*16.+sin(q.y*13.+TIME)+TIME*1.3)+cos(q.y*17.+sin(q.x*9.)-TIME);
	vec3 c=mix(tint.rgb,vec3(.80,.95,.96),smoothstep(1.35,2.,wave)*.45);
	float a=.46;
	c+=glow.rgb*glow.a*(1.-.6*UV.x)*(.85+.15*sin(TIME*1.1+q.x*3.));
	if(jets>0.){
		vec2 flow=q+normalize(q+vec2(.0001))*-.05*sin(TIME*.8);
		vec2 big=cells(flow*9.,TIME*1.2),small=cells(flow*21.+7.,TIME*1.9);
		float froth=max(1.-smoothstep(.55,1.,big.x),.85*(1.-smoothstep(.5,1.,small.x)));
		float patchy=.62+.38*sin(q.x*5.+TIME*.7)*sin(q.y*5.5-TIME*.6);
		froth*=patchy*jets;
		c=mix(c,vec3(.94,.985,.99),froth*.85);
		a=mix(a,.93,max(froth,.62*jets));
	}
	ALBEDO=c;
	EMISSION=glow.rgb*glow.a*.28*(1.-.5*UV.x);
	ALPHA=a;
	ROUGHNESS=.16;
	SPECULAR=.6;
}
"""
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var power:float=o.get("corner",2.)
	var rings:=12
	var sides:=64
	for i in rings+1:
		var r:=float(i)/rings
		for j in sides:
			var a:=TAU*j/sides
			var c:=cos(a)
			var s:=sin(a)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(r,float(j)/sides))
			st.add_vertex(Vector3(p[2]+p[5]*.5*r*signf(c)*pow(absf(c),2./power),p[3],p[4]+p[7]*.5*r*signf(s)*pow(absf(s),2./power)))
	for i in rings:
		for j in sides:
			var k:=(j+1)%sides
			for n in [i*sides+j,(i+1)*sides+j,(i+1)*sides+k,i*sides+j,(i+1)*sides+k,i*sides+k]:st.add_index(n)
	st.commit(mesh)
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("tint",Color(p[1]))
	mat.set_shader_parameter("jets",o.get("jets",1.))
	if o.has("glow"):
		var g:=Color(o.glow)
		g.a=1.
		mat.set_shader_parameter("glow",g)
	mesh.surface_set_material(mesh.get_surface_count()-1,mat)
