shader_type spatial;
// Coats, feathers and eyes. Colour comes from the model. COLOR.a says how shiny it is.
render_mode diffuse_burley,specular_schlick_ggx;
// Eyes shut, from 0 to 1, and what colour the lids are.
instance uniform float shut=0.;
instance uniform vec3 lid=vec3(.5);
varying vec3 rest;
varying float gloss;
float hash(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float grain(vec3 p){
	vec3 i=floor(p);vec3 f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){
	rest=vec3(UV,UV2.x);
	gloss=COLOR.a;
}
void fragment(){
	// Hairs run from nose to tail, so the grain is stretched that way.
	float hair=grain(rest*vec3(520.,430.,110.))*.6+grain(rest*vec3(210.,190.,60.))*.4;
	float close=clamp(1.6-length(VERTEX)*.16,0.,1.)*(1.-gloss);
	vec3 c=pow(COLOR.rgb,vec3(1.75));
	float asleep=step(.9,gloss)*step(.5,shut);
	c=mix(c,pow(lid,vec3(1.75))*.8,asleep);
	ALBEDO=c*mix(1.,.80+hair*.40,close);
	ROUGHNESS=mix(.92,.16,gloss*(1.-asleep));
	SPECULAR=mix(.22,.6,gloss*(1.-asleep));
	// Light catches the ends of the fur round the outline.
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	EMISSION=c*edge*.22*(1.-gloss);
}
