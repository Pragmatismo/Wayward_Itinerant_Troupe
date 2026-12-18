shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
varying float style;
void vertex() {
	style = UV2.x;
}
void fragment() {
	vec2 p = UV;
	vec3 neutral = vec3(0.70,0.68,0.62);
	if (style > 1.5) {
		float board = floor(p.y*6.0);
		float grain = sin(21.0*p.x+board+sin(p.y*87.0))*0.015+sin(227.0*p.y+sin(p.x*7.0))*0.025;
		neutral = vec3(.53,.32,.18)*(1.0+grain+.09*sin(board*67.0));
		neutral *= mix(.47,1.0,smoothstep(0.0,.045,abs(fract(p.y*6.0+.5)-.5)));
	} else if (style > .5) {
		vec2 seams=abs(fract(p*2.0+.5)-.5);
		float stipple=sin(p.x*259.0)*sin(p.y*341.0)*.036;
		neutral = vec3(.67,.68,.66)*(1.0+stipple)*mix(.58,1.,smoothstep(.008,.027,min(seams.x,seams.y)));
	}
	ALBEDO = OUTPUT_IS_SRGB ? neutral : pow(neutral,vec3(2.2));
}
