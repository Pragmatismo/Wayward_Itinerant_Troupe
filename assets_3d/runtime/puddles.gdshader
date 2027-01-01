shader_type spatial;
// A flat patch with an untidy edge. INSTANCE_CUSTOM.x is how full it is, .y is which one.
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx, shadows_disabled;
uniform float rain;
uniform vec3 mud : source_color = vec3(.17,.20,.21);
uniform vec3 above : source_color = vec3(.62,.70,.76);
varying vec2 at;
varying flat float full;
varying flat float seed;

void vertex() {
	at=UV*2.-1.;
	full=INSTANCE_CUSTOM.x;
	seed=INSTANCE_CUSTOM.y*40.;
}
void fragment() {
	float a=atan(at.y,at.x);
	float edge=.74+.10*sin(a*3.+seed)+.08*sin(a*5.-seed*1.7)+.04*sin(a*9.+seed*2.3);
	float r=length(at)/(edge*max(full,.001));
	float body=1.-smoothstep(.90,1.,r);
	if (body<.01) discard;
	// Rings, wherever a drop has just landed.
	float ring=0.;
	for (int i=0;i<4;i++) {
		float t=TIME*1.3+float(i)*.27+seed;
		vec2 c=(fract(sin(vec2(floor(t)*12.9+float(i)*7.,floor(t)*78.2+float(i)*3.))*437.5)-.5)*1.1;
		float d=length(at-c);
		float w=fract(t)*.42;
		ring+=(1.-smoothstep(.0,.035,abs(d-w)))*(1.-fract(t));
	}
	float sky=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.2);
	ALBEDO=mix(mud,above,clamp(.22+sky*.62+ring*rain*.34,0.,1.));
	ROUGHNESS=.12;
	SPECULAR=.6;
	ALPHA=body*mix(.52,.86,sky);
}
