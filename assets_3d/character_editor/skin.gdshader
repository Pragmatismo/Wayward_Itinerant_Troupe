shader_type spatial;
// UV2 and the spare UV channel contain the undeformed adult template in metres.
uniform vec4 skin : source_color;
uniform vec4 hair : source_color;
uniform vec4 base : source_color;
uniform sampler2D portrait : source_color;
uniform bool face;
uniform float variation;
uniform float freckles;
uniform float marks;
uniform float arm_hair;
uniform float leg_hair;
uniform float chest_hair;
uniform float belly_hair;
uniform float pubic_hair;
uniform sampler2D pictures : source_color,filter_linear_mipmap,repeat_disable;
uniform float columns=1.0;
uniform float pattern;
uniform sampler2D flash : filter_linear_mipmap,repeat_disable;
uniform int count;
uniform vec4 center[8];
uniform vec4 across[8];
uniform vec4 down[8];
uniform vec4 ink[8];
varying vec3 rest;
void vertex(){
	rest=vec3(UV2,face ? COLOR.a*0.4-0.2 : UV.x);
}
float hash3(vec3 p){
	p=fract(p*vec3(0.1031,0.1030,0.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float spot(vec3 p,float rate,float size){
	vec3 c=floor(p);
	float n=hash3(c+pattern);
	vec3 offset=vec3(hash3(c+1.3),hash3(c+3.9),hash3(c+7.1));
	float d=length(fract(p)-0.23-0.54*offset);
	return step(1.0-rate,n)*(1.0-smoothstep(size*0.58,size,d));
}
float band(float a,float w){return 1.0-smoothstep(0.0,w,abs(a));}
// Short tapered strokes follow the template, with a softer tint at a distance.
float strands(vec3 p,float amount,float detail){
	vec3 cell=vec3(p.x*235.0,p.y*68.0,p.z*235.0);
	cell.x+=.18*sin(cell.y*2.8+pattern);
	cell.z+=.23*sin(cell.y*2.4+pattern);
	vec3 f=fract(cell)-.5;
	float n=hash3(floor(cell)+pattern);
	float h=1.0-smoothstep(.03,.21,length(f.xz)+.13*abs(f.y));
	float strand=h*step(n,amount)*band(f.y,.5);
	return clamp(amount*.24+strand*detail,.0,.91);
}
void fragment(){
	vec3 p=rest;
	float x=abs(p.x);
	vec3 c=skin.rgb;
	float detail=1.0-smoothstep(0.002,0.009,length(fwidth(p)));
	bool locks=!face && UV.y<0.0;
	if(face){
		vec3 src=texture(portrait,UV).rgb;
		// Preserve eyes, brow and lip contrast from the original painted face.
		vec2 a=vec2(abs(UV.x-.5)*296.0,240.0-UV.y*252.0);
		float eye=band((a.x-35.0)*.67,24.0)*band(a.y-105.0,14.0);
		float lip=band(a.x,34.0)*band(a.y-38.0,13.0);
		float mask=max(smoothstep(.1,.58,eye),lip*.72);
		c=mix(src*c/max(base.rgb,vec3(.01)),src,mask);
	}else if(locks){
		c=hair.rgb*(-UV.y);
	}else{
		c*=UV.y;
		float arm=smoothstep(.17,.24,x);
		float joint=mix(band(p.y-.50,.075),band(p.y-1.156,.068),arm);
		float neck=band(p.y-1.512,.09);
		float collar=band(p.y-1.44+.012*cos(p.x*21.0),.013)*smoothstep(.04,.1,p.z);
		float palm=arm*band(p.y-.799,.116)+band(p.y,.033);
		float front=smoothstep(.025,.087,p.z);
		float navel=band(p.y-1.093,.009)*band(x,.007)*front;
		float wrist=arm*band(p.y-.892+.006*sin(80.0*p.z),.005);
		float elbow=arm*band(p.y-1.15,.012)*smoothstep(.008,.029,p.z);
		float ankle=band(p.y-.10,.038);
		float knee=band(p.y-.494,.036)*smoothstep(.025,.05,p.z);
		float tendons=band(x-.103,.056)*band(p.y-.145,.08)*cos(x*220.0);
		float clavicle=collar*.105-band(p.y-1.423+.012*cos(p.x*21.0),.012)*front*.043;
		float contour=clavicle-.09*neck-.26*navel-.075*wrist-.065*elbow-.046*ankle+.038*knee+.026*tendons;
		c*=vec3(1.0)+variation*(vec3(.082,-.072,-.082)*joint+vec3(contour));
		c=mix(c,vec3(.94,.64,.5),.14*palm);
	}
	if(!locks){
		if(!face){
			float limb=smoothstep(.175,.226,x);
			float frontal=smoothstep(.018,.082,p.z);
			float amount=arm_hair*limb*smoothstep(.86,.96,p.y)*(1.0-smoothstep(1.23,1.46,p.y));
			amount+=leg_hair*(1.0-limb)*smoothstep(.09,.21,p.y)*(1.0-smoothstep(.73,.91,p.y));
			amount+=frontal*(chest_hair*band(p.y-1.33,.17)*band(x,.183)
				+belly_hair*band(p.y-1.127,.19)*band(x,.101)
				+pubic_hair*band(p.y-.893,.099)*band(x,.032+.076*smoothstep(.81,.96,p.y))*1.85);
			if(amount>.001)c=mix(c,hair.rgb*.69,strands(p,amount,detail));
		}
		float hot=max(band(p.y-1.409,.24),band(p.y-1.65,.036));
		float grain=hash3(floor(p*730.0)+pattern)-.5;
		c*=1.0+variation*detail*(grain*.052+.024*sin(71.0*p.x+18.0*p.z)*sin(53.0*p.y));
		float warmth=sin(37.0*p.x+pattern)*cos(42.0*p.z+29.0*p.y);
		c*=vec3(1.0)+vec3(.016,-.011,-.019)*variation*warmth;
		float specks=spot(p*94.0,freckles*(.055+.58*hot),.155);
		float mole=spot(p*17.0,marks*.18,.058);
		c*=1.0-(.38*specks+.56*mole)*detail;
		for(int i=0;i<count;i++){
			vec3 delta=p-center[i].xyz;
			vec3 u=across[i].xyz;
			vec3 v=down[i].xyz;
			float depth=abs(dot(delta,cross(u,v)));
			vec2 uv=vec2(dot(delta,u),dot(delta,v))/center[i].w+.5;
			if(depth<across[i].w && all(greaterThan(uv,vec2(0.0))) && all(lessThan(uv,vec2(1.0)))){
				float slot=down[i].w;
				if(slot<0.0){
					uv.x=(uv.x-slot-1.0)/columns;
					vec4 art=texture(pictures,uv);
					c=mix(c,art.rgb,art.a*ink[i].w);
				}else{
					uv.x=(uv.x+slot)/6.0;
					c=mix(c,ink[i].rgb,texture(flash,uv).a*ink[i].w);
				}
			}
		}
	}
	ALBEDO=clamp(c,vec3(0.0),vec3(1.0));
	ROUGHNESS=locks ? .54 : .86;
	SPECULAR=locks ? .4 : .18;
}
