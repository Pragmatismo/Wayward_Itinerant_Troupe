extends RefCounted
## One sheet of bedding that folds back, creases and rests on whoever is in bed.
## The kit part "quilt" supplies the size and colours. An optional bedding track
## in a CAJ moves it. This file is copied to map_editor by tools/build.py --sync.
const EDGE=.05
const LIMBS=[
	["hips","hips",.135],["hips","chest",.125],["chest","neck",.12],
	["thigh_L","shin_L",.082],["thigh_R","shin_R",.082],
	["shin_L","foot_L",.062],["shin_R","foot_R",.062],
	["foot_L","toe_L",.05],["foot_R","toe_R",.05]]
# Only for a kit whose cover has "arms":true, with the arms laid under it.
const ARMS=[["upper_arm_L","forearm_L",.052],["upper_arm_R","forearm_R",.052],
	["forearm_L","hand_L",.045],["forearm_R","hand_R",.045]]
static var shader:Shader

# Columns after the frame number in a bedding track.
# turn: metres of cloth folded back from its top edge, corner: extra on the -X
# side, mess: 0 neat to 1 slept in, lift: metres of air under a shaken duvet.
const CODE="""shader_type spatial;
render_mode cull_disabled;
uniform vec3 size;
uniform vec3 at;
uniform float thick=.05;
uniform float puff=0.;
uniform float cell=.24;
uniform vec4 tint:source_color;
uniform vec4 lining:source_color;
uniform vec4 band:source_color;
uniform vec4 stripe=vec4(0.);
uniform vec4 fold=vec4(0.);
uniform int count=0;
uniform vec4 limb[26];
// Centre and size of a surgical opening, in metres of cloth from the top edge.
uniform vec4 site=vec4(0.);
uniform vec4 inside:source_color;
varying vec3 cloth;
varying vec3 facing;
float over(float a,float b){
	float h=max(.07-abs(a-b),0.)/.07;
	return max(a,b)+h*h*.0175;
}
float body(vec2 p){
	float top=0.;
	for(int i=0;i<count;i++){
		vec4 a=limb[i*2],b=limb[i*2+1];
		vec2 d=b.xz-a.xz;
		float u=clamp(dot(p-a.xz,d)/max(dot(d,d),.0001),0.,1.);
		float r=a.w,off=distance(p,a.xz+d*u);
		float slope=off<r*.8?r-sqrt(r*r-off*off):r*.4+(off-r*.8)*1.33;
		top=over(top,mix(a.y,b.y,u)+r-slope);
	}
	return max(0.,top-.0175);
}
float turned(float s){
	return fold.x+fold.y*smoothstep(-size.x*.35,size.x*.5,-s);
}
vec2 hang(float past){
	// Distance along a rounded edge, returned as outward run and drop.
	float a=clamp(past/.05,0.,1.5707963);
	return vec2(.05*sin(a),.05*(1.-cos(a))+max(0.,past-.05*1.5707963));
}
vec3 sheet(vec2 m){
	float s=m.x,t=m.y,mess=fold.z,air=fold.w;
	float f=turned(s)+mess*.05*sin(s*5.+.6);
	float layer=smoothstep(0.,.07,f-t);
	float z=t<f?2.*f-t:t;
	float half_w=size.x*.5;
	float wide=abs(s)-half_w;
	vec2 side=hang(wide);
	float x=sign(s)*(min(abs(s),half_w)+side.x+layer*thick*.5*smoothstep(0.,.05,wide));
	vec2 foot=hang(z-size.z);
	// A layer folded right over the end hangs outside the one beneath.
	z=min(z,size.z)+foot.x+layer*max(thick,.012)*smoothstep(0.,.05,z-size.z);
	// Keep the tucked foot and hanging sides over the mattress.
	float loose=mess*(1.-smoothstep(size.z*.45,size.z*.9,t));
	x+=loose*(.035*sin(t*4.1+.5)+.02*sin(t*9.+s*3.))*(1.-.75*smoothstep(-.12,.02,wide));
	z+=loose*(.05*sin(s*4.3+1.)-.02);
	vec2 p=vec2(x,at.z+z);
	float down=max(side.y,foot.y);
	float flat_=1.-smoothstep(0.,.09,down);
	float y=body(p)+thick*(1.+layer)+.014*exp(-pow((t-f)/.05,2.))*step(.001,f);
	// Roll every free edge down so the cloth has some thickness.
	float rim=clamp(t/.035,0.,1.);
	y-=thick*.9*(1.-sqrt(1.-(1.-rim)*(1.-rim)));
	y+=puff*abs(sin(3.14159*s/cell)*sin(3.14159*t/cell))*flat_;
	float w=sin(s*7.+2.2*sin(t*3.1))*sin(t*8.3+1.7*sin(s*4.))+.6*sin(s*15.+t*11.+2.*sin(t*5.));
	float ridge=exp(-pow((s*.8+t*.5-.55+.08*sin(t*7.))/.075,2.))+.8*exp(-pow((s*.9-t*.45+.5+.07*sin(s*9.))/.07,2.));
	y+=mess*(.016*(w+1.6)+.042*ridge)*(.25+.75*flat_);
	float near=smoothstep(-half_w,half_w,-s);
	float arch=sin(3.14159*clamp(.12+.8*t/size.z,0.,1.));
	y+=air*(.3+.7*near)*arch;
	down*=1.+mess*.30*sin(t*5.+s);
	return vec3(at.x+p.x,max(.02,at.y+y-down),p.y);
}
void vertex(){
	vec2 m=UV;
	cloth=vec3(m,turned(m.x));
	VERTEX=sheet(m);
	vec3 a=sheet(m+vec2(.012,0.))-sheet(m-vec2(.012,0.));
	vec3 b=sheet(m+vec2(0.,.012))-sheet(m-vec2(0.,.012));
	NORMAL=normalize(cross(b,a)+vec3(0.,.00001,0.));
	// The folded section shows its underside. Keep its normal outward for
	// shadows and bypass the automatic flip on back faces.
	if(m.y<cloth.z)NORMAL=-NORMAL;
	facing=MODELVIEW_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 c=tint.rgb;
	if(stripe.x>0.&&fract(cloth.x/stripe.x+.5)<stripe.y)c=band.rgb;
	if(stripe.z<stripe.w&&cloth.y>stripe.z&&cloth.y<stripe.w)c=band.rgb;
	if(site.z>0.){
		vec2 d=abs(cloth.xy-site.xy)-site.zw*.5;
		float edge=max(d.x,d.y);
		if(edge<.022)c=band.rgb;
		if(edge<0.)c=inside.rgb;
	}
	if(cloth.y<cloth.z-.004)c=lining.rgb;
	NORMAL=normalize(facing);
	ALBEDO=c;
	ROUGHNESS=.93;
	SPECULAR=.2;
}
"""

# Standard kit row with an options dictionary at index 12. Its box covers the
# duvet from the lowest hem to the top surface when neatly laid out.
static func add(mesh:ArrayMesh,p:Array):
	var o:Dictionary=p[12]
	var size:=Vector3(p[5],p[6],p[7])
	var thick:float=o.get("thick",.05)
	var at:=Vector3(p[2],p[3]+size.y*.5-thick,p[4]-size.z*.5)
	var drop:=size.y-thick
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var ids:=PackedInt32Array()
	var reach:=size.x*.5+drop
	var end:float=size.z+o.get("foot",drop*.6)
	var cols:=44
	var rows:=52
	for j in rows+1:
		var t:=end*j/rows
		for i in cols+1:
			var s:=lerpf(-reach,reach,float(i)/cols)
			var past:=maxf(absf(s)-size.x*.5,0)
			# Neutral vertices give the editor correct bounds and picking.
			v.append(at+Vector3(clampf(s,-size.x*.5,size.x*.5)+signf(s)*minf(past,EDGE),thick-maxf(0,maxf(past,t-size.z)-.02),minf(t,size.z+EDGE)))
			n.append(Vector3.UP)
			uv.append(Vector2(s,t))
			if i<cols and j<rows:
				var k:=j*(cols+1)+i
				ids.append_array([k,k+1,k+cols+1,k+1,k+cols+2,k+cols+1])
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=n
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=ids
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	if not shader:
		shader=Shader.new()
		shader.code=CODE
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.set_meta("bedding",o.get("fold",[0,0,0,0]))
	mat.set_shader_parameter("size",size)
	mat.set_shader_parameter("at",at)
	mat.set_shader_parameter("thick",thick)
	mat.set_shader_parameter("puff",o.get("puff",0.))
	mat.set_shader_parameter("tint",Color(p[1]))
	mat.set_shader_parameter("lining",Color(o.get("lining",p[1])))
	mat.set_shader_parameter("band",Color(o.get("band",p[1])))
	var s:Array=o.get("stripe",[0,0,0,0])
	mat.set_shader_parameter("stripe",Vector4(s[0],s[1],s[2],s[3]))
	var gap:Array=o.get("site",[0,0,0,0])
	mat.set_shader_parameter("site",Vector4(gap[0],gap[1],gap[2],gap[3]))
	mat.set_shader_parameter("inside",Color(o.get("inside",p[1])))
	mat.set_meta("arms",o.get("arms",false))
	settle(mat)
	mesh.surface_set_material(mesh.get_surface_count()-1,mat)

# A plump unit cushion with a flat seam and slightly drawn-in sides.
static var plump:ArrayMesh
static func pillow()->ArrayMesh:
	if plump:return plump
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=14
	var point:=func(i,j,face):
		var u:float=sin(PI*.5*(2.*i/n-1.))
		var v:float=sin(PI*.5*(2.*j/n-1.))
		var fill:=pow(maxf(0.,(1.-pow(absf(u),3.2))*(1.-pow(absf(v),3.2))),.55)
		return Vector3(u*(.5-.022*(1.-v*v)),face*(.05+.45*fill),v*(.5-.035*(1.-u*u)))
	for face in [1.,-1.]:
		for i in n:
			for j in n:
				var q:=[[i,j],[i+1,j],[i+1,j+1],[i,j+1]]
				for k in ([0,1,2,0,2,3] if face>0 else [0,2,1,0,3,2]):
					st.set_smooth_group(0)
					st.add_vertex(point.call(q[k][0],q[k][1],face))
	st.index()
	st.generate_normals()
	plump=st.commit()
	return plump

static func find(mesh:Mesh)->ShaderMaterial:
	if mesh:
		for i in mesh.get_surface_count():
			var mat=mesh.surface_get_material(i)
			if mat is ShaderMaterial and mat.has_meta("bedding"):return mat
	return null

# Return to the shape saved with the kit state.
static func settle(mat:ShaderMaterial):
	var f:Array=mat.get_meta("bedding")
	mat.set_shader_parameter("fold",Vector4(f[0],f[1],f[2],f[3]))
	mat.set_shader_parameter("count",0)

static func sample(rows:Array,t:float)->Vector4:
	var a:Array=rows[0]
	for b in rows:
		if b[0]>t:
			var w:=smoothstep(0.,1.,clampf((t-a[0])/maxf(1.,b[0]-a[0]),0.,1.))
			return Vector4(a[1],a[2],a[3],a[4]).lerp(Vector4(b[1],b[2],b[3],b[4]),w)
		a=b
	return Vector4(a[1],a[2],a[3],a[4])

# Capsules around the lower body and, when lying down, the torso.
static func capsules(rig:Skeleton3D,frame:Transform3D,size:float,arms:=false)->PackedVector4Array:
	var out:=PackedVector4Array()
	var at:=func(bone):return frame*rig.get_bone_global_pose(rig.find_bone(bone)).origin
	var hips:Vector3=at.call("hips")
	var upright:float=(at.call("neck").y-hips.y)/size
	for limb in LIMBS+ARMS if arms else LIMBS:
		for bone in [limb[0],limb[1]]:
			var p:Vector3=at.call(bone)
			# Let the cloth slip off the torso as someone sits up.
			if limb[1] in ["chest","neck"] or limb in ARMS:p.y-=smoothstep(.10,.36,upright)*1.2
			out.append(Vector4(p.x,p.y,p.z,limb[2]*size))
	return out

static func cover(mat:ShaderMaterial,rows:Array,t:float,rig:Skeleton3D,frame:Transform3D,size:float):
	if rows.is_empty():
		settle(mat)
		return
	mat.set_shader_parameter("fold",sample(rows,t))
	var limbs:=capsules(rig,frame,size,mat.get_meta("arms",false))
	var origin:Vector3=mat.get_shader_parameter("at")
	# Shader heights are measured from the mattress.
	for i in limbs.size():
		limbs[i].x-=origin.x
		limbs[i].y-=origin.y
	# Someone standing beside the bed or perched on its edge does not lift it.
	var half:float=mat.get_shader_parameter("size").x*.5
	var inside:=half-absf(limbs[0].x)
	var settled:=smoothstep(.02,.26,inside)*smoothstep(-.12,.02,limbs[0].y)
	for i in limbs.size():limbs[i].y-=(1.-settled)*1.2
	mat.set_shader_parameter("limb",limbs)
	mat.set_shader_parameter("count",limbs.size()/2)
