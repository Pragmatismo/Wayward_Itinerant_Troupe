extends RefCounted
## Warm mud for baths, and the coat it leaves on whoever has been in it.
## The map editor's copy comes from tools/build.py --sync.
##
## Kit row: ["mud", colour, x, surface y, z, width, 0, depth, yaw, rough, 0, 0, options].
## Options are corner exponent (2 is round), stir 0 to 1 and steam 0 to 1.
##
## Clip track: "mud": {"guest": [[frame, cover, top], ...]}. Cover is how much of
## the skin is muddy, 0 to 1. Top is the height it reaches in metres on a standing
## body, so lowering it rinses from the shoulders down. The face stays clear.
const NECK=1.462
static var surface:Shader
static var vapour:Shader
static var smear:Shader
const NOISE="""
float hash(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float noise(vec3 p){
	vec3 n=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(mix(hash(n),hash(n+vec3(1,0,0)),f.x),mix(hash(n+vec3(0,1,0)),hash(n+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash(n+vec3(0,0,1)),hash(n+vec3(1,0,1)),f.x),mix(hash(n+vec3(0,1,1)),hash(n+vec3(1,1,1)),f.x),f.y),f.z);
}
"""

static func add(mesh:ArrayMesh,p:Array):
	var o:Dictionary=p[12]
	if not surface:
		surface=Shader.new()
		surface.code="shader_type spatial;\nrender_mode cull_disabled;\nuniform vec4 tint:source_color;\nuniform float stir=0.;\nvarying vec2 q;\nvarying float rim;\n"+NOISE+"""
// Fat slow bubbles: swell, burst into a ring, then settle.
float plop(vec2 p,float t){
	vec2 n=floor(p),f=fract(p);float h=0.;
	for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
		vec2 g=vec2(float(i),float(j));
		float a=hash(vec3(n+g,1.)),b=hash(vec3(n+g,2.)),c=hash(vec3(n+g,3.));
		if(c>.42)continue;
		float age=fract(t*(.10+.09*a)+b);
		float d=length(g+.25+.5*vec2(a,b)-f);
		float dome=smoothstep(0.,.55,age)*(1.-step(.62,age))*sqrt(max(0.,1.-d*d/.065));
		float ring=step(.62,age)*(1.-smoothstep(.62,1.,age))*exp(-pow((d-.12-.6*(age-.62))/.045,2.));
		h=max(h,dome);h+=ring*.45;
	}
	return h;
}
float height(vec2 p){
	float folds=noise(vec3(p*5.,TIME*.05))*.55+noise(vec3(p*13.,TIME*.08))*.22;
	float swirl=sin(length(p*vec2(1.,.7)+vec2(.1,-.05))*34.+noise(vec3(p*4.,0.))*7.)*.5+.5;
	return mix(folds,folds*.6+swirl*.42,.35+.65*stir)+plop(p*4.6,TIME)*.95;
}
void vertex(){
	q=VERTEX.xz;rim=UV.x;
	VERTEX.y+=(1.-smoothstep(.86,1.,UV.x))*.012*height(q);
}
void fragment(){
	float e=.006,h=height(q),x=height(q+vec2(e,0.)),z=height(q+vec2(0.,e));
	vec3 n=normalize(vec3(-(x-h)*.020/e,1.,-(z-h)*.020/e));
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
	vec3 c=tint.rgb*mix(.72,1.18,clamp(h*.8,0.,1.));
	c*=1.-.22*smoothstep(.93,1.,rim);
	ALBEDO=c;ROUGHNESS=mix(.30,.52,noise(vec3(q*9.,4.)));SPECULAR=.55;
}
"""
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var power:float=o.get("corner",2.)
	var rings:=20
	var sides:=72
	for i in rings+1:
		var r:=float(i)/rings
		for j in sides:
			var a:=TAU*j/sides
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(r,float(j)/sides))
			st.add_vertex(Vector3(p[2]+p[5]*.5*r*signf(cos(a))*pow(absf(cos(a)),2./power),p[3],p[4]+p[7]*.5*r*signf(sin(a))*pow(absf(sin(a)),2./power)))
	for i in rings:
		for j in sides:
			var k:=(j+1)%sides
			for n in [i*sides+j,(i+1)*sides+j,(i+1)*sides+k,i*sides+j,(i+1)*sides+k,i*sides+k]:st.add_index(n)
	st.commit(mesh)
	var mat:=ShaderMaterial.new()
	mat.shader=surface
	mat.set_shader_parameter("tint",Color(p[1]))
	mat.set_shader_parameter("stir",o.get("stir",0.))
	mesh.surface_set_material(mesh.get_surface_count()-1,mat)
	if o.get("steam",0.)>0.:steam(mesh,p,o.steam)

# Two crossed curtains of thin vapour. One draw call, no particles.
static func steam(mesh:ArrayMesh,p:Array,amount:float):
	if not vapour:
		vapour=Shader.new()
		vapour.code="shader_type spatial;\nrender_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;\nuniform float amount=1.;\n"+NOISE+"""
void fragment(){
	vec2 u=UV;float rise=TIME*.16;
	float w=noise(vec3(u.x*5.+sin(u.y*5.+TIME*.5)*.35,(u.y-rise)*3.2,UV2.x*9.+TIME*.05));
	w*=noise(vec3(u.x*11.,(u.y-rise*1.4)*6.,UV2.x*5.));
	float edge=smoothstep(0.,.28,u.x)*smoothstep(1.,.72,u.x)*smoothstep(0.,.12,u.y)*smoothstep(1.,.25,u.y);
	ALBEDO=vec3(.96,.97,.95);ALPHA=clamp(smoothstep(.16,.62,w)*edge*.42*amount,0.,.4);
}
"""
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k:=0
	for sheet in [[Vector3(-p[5]*.34,0,-p[7]*.30),Vector3(p[5]*.30,0,p[7]*.36)],[Vector3(p[5]*.34,0,-p[7]*.26),Vector3(-p[5]*.30,0,p[7]*.30)]]:
		for v in [[0,0],[1,0],[1,1],[0,1]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v[0],v[1]))
			st.set_uv2(Vector2(k*.37,0))
			st.add_vertex(Vector3(p[2],p[3]+.01+v[1]*.62,p[4])+sheet[0].lerp(sheet[1],v[0]))
		for n in [0,1,2,0,2,3]:st.add_index(k*4+n)
		k+=1
	st.commit(mesh)
	var mat:=ShaderMaterial.new()
	mat.shader=vapour
	mat.set_shader_parameter("amount",amount)
	mesh.surface_set_material(mesh.get_surface_count()-1,mat)

static func colour(kit:Dictionary,variant:String)->String:
	for parts in kit.get("variants",{}).get(variant,{}).values():
		for p in parts:
			if p[0]=="mud":return p[1]
	return "6d5a48"

static func check(track,frames,roles:Array)->String:
	if not track is Dictionary:return "Expected mud rows for each role."
	for role in track:
		if role not in roles or not track[role] is Array or track[role].is_empty():return "Unknown mud role or empty rows."
		var before:=-1
		for r in track[role]:
			if not r is Array or r.size()!=3 or not r.all(func(n):return typeof(n) in [TYPE_FLOAT,TYPE_INT] and is_finite(n)):return "Invalid mud key."
			if int(r[0])!=r[0] or r[0]<=before or r[0]>=frames or r[1]<0 or r[1]>1 or r[2]<0 or r[2]>1.6:return "Invalid mud key."
			before=r[0]
		if track[role][0][0]!=0:return "A mud track starts at frame zero."
	return ""

# The coat lies over skin, tattoos and painted clothes together. It belongs to
# this one body, so shared materials are never touched.
static func coat(body:MeshInstance3D,rows:Array,t:float,tint:String):
	var cover:=0.
	var top:=0.
	if rows:
		var a:Array=rows[0]
		var b:Array=rows[-1]
		for r in rows:
			if r[0]<=t:a=r
			else:
				b=r
				break
		if a[0]>=b[0]:b=a
		var u:float=0. if a==b else smoothstep(0.,1.,(t-a[0])/(b[0]-a[0]))
		cover=lerpf(a[1],b[1],u)
		top=lerpf(a[2],b[2],u)
	if cover<=.005 or top<=.01:
		if body.has_meta("mud"):
			body.material_overlay=null
			body.remove_meta("mud")
		return
	if not smear:
		smear=Shader.new()
		smear.code="shader_type spatial;\nrender_mode depth_draw_never;\nuniform vec4 tint:source_color;\nuniform float cover;\nuniform float top;\nvarying vec3 rest;\n"+NOISE+"""
void vertex(){rest=vec3(UV2,UV.x);VERTEX+=NORMAL*.0012;}
void fragment(){
	float big=noise(vec3(rest.xy*17.,rest.z*17.)),fine=noise(vec3(rest.xy*61.,rest.z*61.));
	float edge=rest.y+(big-.5)*.055+(fine-.5)*.018;
	// Hair and faces share the mesh. The neck line keeps both clean.
	if(UV.y<0. || rest.y>1.50 || edge>top){discard;}
	// It dries thin on knees, knuckles and collar bones first.
	float n=big*.65+fine*.35;
	float a=smoothstep(n-.10,n+.06,cover*1.25-.08);
	a*=1.-smoothstep(top-.012,top,edge)*.35;
	if(a<.03){discard;}
	ALBEDO=tint.rgb*mix(.80,1.16,fine*.6+big*.4);
	ALPHA=min(a,.985);
	ROUGHNESS=mix(.62,.34,cover);SPECULAR=.45;
}
"""
	var mat=body.material_overlay
	if not mat is ShaderMaterial or mat.shader!=smear:
		mat=ShaderMaterial.new()
		mat.shader=smear
		body.material_overlay=mat
		body.set_meta("mud",true)
	mat.set_shader_parameter("tint",Color(tint))
	mat.set_shader_parameter("cover",cover)
	mat.set_shader_parameter("top",minf(top,NECK))
