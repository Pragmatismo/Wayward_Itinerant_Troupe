shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform vec2 current;
uniform bool natural = false;
uniform bool show_depth = false;
void fragment(){
	vec2 p=UV-current*TIME*.3;
	float wave=sin(p.x*6.0+sin(p.y*8.0+TIME)+TIME)+cos(p.y*11.0+sin(p.x*3.0)-TIME*.72);
	ALBEDO=mix(vec3(.018,.49,.62),vec3(.52,.91,.94),smoothstep(1.45,2.0,wave)*.5);
	ROUGHNESS=.32;
	ALPHA=.46;
	if (natural) {
		float d=UV2.x;
		if (d<=0.0001) discard;
		float deep=smoothstep(0.0,1.55,d);
		ALBEDO=mix(vec3(.07,.66,.56),vec3(.01,.15,.34),deep)
			+vec3(.32,.31,.26)*smoothstep(1.32,2.,wave);
		ALPHA=mix(.24,.77,deep);
		if (show_depth) {
			vec3 band=d<.099999 ? vec3(.98,.72,.22) : (d<=.750001 ? vec3(.04,.91,.78) : vec3(.05,.19,.95));
			ALBEDO=band;
			EMISSION=band*.35;
			ALPHA=.85;
		}
	}
}
