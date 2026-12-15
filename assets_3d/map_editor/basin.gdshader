shader_type spatial;
render_mode cull_disabled;
void fragment(){
	vec2 p=UV*5.0;
	vec2 edge=abs(fract(p)-0.5);
	float grout=smoothstep(0.46,0.5,max(edge.x,edge.y))*(1.0-smoothstep(0.12,0.6,length(fwidth(p))));
	float tint=fract(sin(dot(floor(p),vec2(19.13,7.17)))*953.18);
	ALBEDO=mix(vec3(.045,.38,.52)*(0.85+tint*.25),vec3(.56,.72,.74),grout);
	ROUGHNESS=.56;
}
