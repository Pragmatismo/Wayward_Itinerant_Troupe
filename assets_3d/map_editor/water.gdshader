shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform vec2 current;
void fragment(){
	vec2 p=UV-current*TIME*.3;
	float wave=sin(p.x*6.0+sin(p.y*8.0+TIME)+TIME)+cos(p.y*11.0+sin(p.x*3.0)-TIME*.72);
	ALBEDO=mix(vec3(.018,.49,.62),vec3(.52,.91,.94),smoothstep(1.45,2.0,wave)*.5);
	ROUGHNESS=.32;
	ALPHA=.46;
}
