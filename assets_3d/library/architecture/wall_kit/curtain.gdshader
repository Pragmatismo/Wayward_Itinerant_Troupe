shader_type spatial;
render_mode cull_disabled;
// UV is metres of flat cloth: across, then down from the rail. Vertex colour darkens the folds.
uniform int pattern = 0;
uniform vec4 base : source_color = vec4(.12,.24,.56,1.);
uniform vec4 accent : source_color = vec4(.87,.68,.32,1.);
uniform vec4 lining : source_color = vec4(.86,.81,.7,1.);
uniform float hem = 100.;
void fragment(){
	vec3 col=base.rgb;
	if(pattern==1){
		// Damask: a leafy lozenge on a half-drop repeat, only a shade off the ground.
		vec2 q=UV/vec2(.26,.36);
		q.y+=.5*mod(floor(q.x),2.);
		vec2 c=fract(q)-.5;
		float r=length(c*vec2(1.25,1.));
		float a=atan(c.y,c.x);
		float leaf=smoothstep(.02,-.02,r-.25-.1*cos(a*4.)*cos(a*2.));
		float heart=smoothstep(.02,-.02,r-.09);
		float vine=smoothstep(.035,.01,abs(abs(c.x)+abs(c.y)-.47));
		col=mix(col,base.rgb*1.65+vec3(.02,.03,.05),max(leaf-heart,vine*.75)*.6);
		col=mix(col,accent.rgb,heart*.55);
	}
	if(pattern==2){
		// The sort of print that hides a spilt drink.
		vec2 q=UV/vec2(.17,.13);
		vec2 cell=floor(q);
		float n=fract(sin(dot(cell,vec2(12.98,78.23)))*4375.5);
		vec2 c=fract(q)-.5+vec2(.25*(n-.5),0.);
		float t=(n-.5)*2.4;
		c=mat2(vec2(cos(t),sin(t)),vec2(-sin(t),cos(t)))*c;
		col=mix(col,accent.rgb,step(abs(c.x),.27)*step(abs(c.y),.06)*.6);
		col=mix(col,base.rgb*.8,step(length(c-vec2(.05,.24)),.07)*.8);
	}
	if(pattern==1 && UV.y>hem-.1 && UV.y<hem-.055)col=accent.rgb;
	if(UV.y>hem-.012)col*=.75;
	if(!FRONT_FACING)col=lining.rgb;
	ALBEDO=col*COLOR.r;
	ROUGHNESS=.93;
}
