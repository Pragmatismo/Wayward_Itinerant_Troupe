shader_type spatial;
render_mode cull_disabled;
uniform vec2 extent;
uniform vec4 wire : source_color;
uniform bool weathered;
void fragment(){
	vec2 p=UV*extent;
	vec2 lattice=vec2(p.x+p.y,p.x-p.y)/.083;
	vec2 d=abs(fract(lattice)-.5);
	vec2 aa=clamp(fwidth(lattice)*.46,vec2(.001),vec2(.46));
	vec2 strand=1.-smoothstep(vec2(.041)-aa,vec2(.041)+aa,d);
	float mask=max(strand.x,strand.y);
	float far_view=smoothstep(.12,.68,max(aa.x,aa.y)*2.);
	float rust=smoothstep(.28,.95,UV.y+.25*sin(p.x*7.)+.16*cos(p.y*16.));
	ALBEDO=mix(wire.rgb,vec3(.25,.073,.026),weathered?rust:0.)*(.83+.34*strand.x);
	ROUGHNESS=weathered?.89:.52;
	ALPHA=mix(mask,.16,far_view);
}
