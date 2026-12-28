shader_type spatial;
// Wardrobe-only pass. UV2 and UV.x hold the pre-skinning adult template in metres.
render_mode depth_draw_never;
uniform sampler2D upper_print : source_color,filter_linear,repeat_disable;
uniform sampler2D lower_print : source_color,filter_linear,repeat_disable;
uniform sampler2D foot_print : source_color,filter_linear,repeat_disable;
// Start row, panel height, condition and saturation. Zero height means unequipped.
uniform vec4 upper_fit;
uniform vec4 lower_fit;
uniform vec4 foot_fit;
uniform float shoulder;
uniform float upper_length=1.;
uniform float lower_length=1.;
uniform float foot_length=1.;
varying vec3 rest;
void vertex(){
	rest=vec3(UV2,UV.x);
	// A hair's breadth nearer than the skin it is painted on, or the skin shows through.
	mat4 back=inverse(MODELVIEW_MATRIX);
	if(PROJECTION_MATRIX[3][3]>.5){VERTEX+=back[2].xyz*.002;}
	else{VERTEX=mix(VERTEX,back[3].xyz,.0004);}
}
// Each half turn occupies a panel. Split the two legs below the hip and
// reserve the outside columns of the shirt for the two sleeves.
vec2 pattern_point(vec3 p){
	float x=abs(p.x);
	float y=(1.53-p.y)*660.;
	float side=sign(p.x);
	float z=p.z;
	float col=256.;
	bool arm=p.y>.65 && x>shoulder-.017+clamp(1.31-p.y,0.,.44)*.148;
	if(arm){
		float axis=shoulder+clamp((1.445-p.y)*.23,0.,.119);
		z-=clamp((1.15-p.y)*.16,-.006,.052);
		col=256.+side*(201.+54.*atan(x-axis,max(.0001,abs(z)))*.63662);
	}else{
		z+=.02*smoothstep(.01,.28,p.y)*(1.-smoothstep(.3,.49,p.y));
		float angle=atan(x*.74,max(.0001,abs(z)))*.63662;
		angle=mix(angle,clamp(x/(shoulder-.017),0.,1.),smoothstep(1.345,1.475,p.y));
		float leg=atan(x-.098,max(.0001,abs(z)))*.63662;
		col+=side*mix(73.+72.*leg,145.*angle,smoothstep(.833,.945,p.y));
	}
	return vec2(z<0. ? 1024.-col : col,y);
}
vec4 panel(sampler2D art,vec4 fit,vec2 p,float stretch,float anchor){
	p.y=anchor+(p.y-anchor)/stretch;
	if(fit.y<1. || p.y<fit.x || p.y>=fit.x+fit.y){return vec4(0.);}
	vec4 dye=texture(art,vec2(p.x/1024.,(p.y-fit.x)/fit.y));
	float grey=dot(dye.rgb,vec3(.299,.587,.114));
	dye.rgb=mix(vec3(grey),dye.rgb,fit.w);
	dye.rgb=mix(dye.rgb*.74+vec3(.084,.074,.06),dye.rgb,fit.z);
	return dye;
}
vec4 over(vec4 a,vec4 b){
	float alpha=a.a+b.a*(1.-a.a);
	return vec4((a.rgb*a.a+b.rgb*b.a*(1.-a.a))/max(.0001,alpha),alpha);
}
void fragment(){
	if(UV.y<0. || rest.y>1.53){discard;}
	vec2 p=pattern_point(rest);
	vec4 fabric=over(panel(upper_print,upper_fit,p,upper_length,0.),over(panel(lower_print,lower_fit,p,lower_length,320.),panel(foot_print,foot_fit,p,foot_length,1000.)));
	if(fabric.a<.004){discard;}
	float weave=sin(p.x*2.6)*sin(p.y*2.6);
	float fine=1.-smoothstep(.5,2.,length(fwidth(p)));
	ALBEDO=fabric.rgb*(1.+.042*weave*fine);
	ROUGHNESS=.81;
	SPECULAR=.21;
	ALPHA=fabric.a;
}
