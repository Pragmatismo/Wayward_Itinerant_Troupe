shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform float phase;
uniform float amplitude = 0.1;
uniform vec3 outdoor_tint = vec3(1.0);
uniform float rain;
varying vec2 coast;
varying float depth;
varying float crest;
void vertex(){
	float x=VERTEX.x;
	float d=-VERTEX.z;
	coast=vec2(x,d);
	float a=d*.88+phase+.48*sin(x*.21+phase*.24)+.18*sin(x*.51-phase*.31);
	crest=sin(a);
	float size=amplitude*smoothstep(1.,11.,d)*(1.-smoothstep(38.,52.,d));
	// A thin sheet of swash runs higher up the wet sand in storms.
	float wash=(.035+.055*amplitude)*sin(phase+2.64+.45*sin(x*.21+phase*.24));
	VERTEX.y+=size*crest+wash*(1.-smoothstep(2.,6.,d));
	depth=VERTEX.y+min(.05*d,.15)+clamp((d-3.)*.15,0.,2.4);
	NORMAL=normalize(vec3(-.08*size*cos(x*.21),1.,.88*size*cos(a)));
}
void fragment(){
	if(depth<0.) discard;
	float d=coast.y;
	float ripple=sin(coast.x*3.1+sin(d*4.)+phase)+cos(d*6.+coast.x*.7-phase);
	float grain=sin(coast.x*11.+d*4.+ripple)+sin(d*15.+phase*2.);
	float deep=smoothstep(.0,2.3,depth);
	vec3 sea=mix(vec3(.06,.73,.63),vec3(.015,.19,.37),deep);
	sea+=vec3(.15,.24,.22)*smoothstep(1.5,2.,ripple)*(.55+.45*rain);
	float lip=1.-smoothstep(.018,.098,depth+.014*grain);
	float breaking=smoothstep(.51,.95,crest+.13*ripple+.075*grain);
	float surf=smoothstep(2.,5.,d)*(1.-smoothstep(8.,14.,d));
	float foam=max(lip,breaking*max(surf,.62*amplitude*(1.-smoothstep(26.,48.,d))));
	sea=mix(sea,vec3(.92,1.,.99),foam);
	ALBEDO=sea*(OUTPUT_IS_SRGB ? outdoor_tint : pow(outdoor_tint,vec3(2.2)));
	ROUGHNESS=.38;
	ALPHA=max(.91*foam,mix(.16,.98,smoothstep(0.,1.8,depth)));
}
