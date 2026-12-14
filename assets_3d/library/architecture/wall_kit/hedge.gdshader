shader_type spatial;
render_mode cull_disabled;
uniform vec4 leaf : source_color;
uniform bool face;
uniform int variety;
varying vec3 pos;
void vertex(){pos=VERTEX;}
float hash(vec2 p){return fract(sin(dot(p,vec2(17.13,51.71)))*4357.34);}
void fragment(){
	vec2 p=face?vec2(pos.x+pos.z*1.13,pos.y):pos.xz;
	if(face) {
		// Use the run coordinate except on its short end caps.
		p.x=mix(p.x,UV.x,step(.001,abs(dFdx(UV.x))+abs(dFdy(UV.x))));
	}
	vec3 c=leaf.rgb*.61;
	for(int i=0;i<3;i++){
		vec2 q=p*(variety==2?7.:12.)+vec2(float(i)*.37,float(i)*.53);
		float r=hash(floor(q));
		vec2 v=fract(q)-.5;
		v.x+=(r-.5)*v.y;
		float blade=length(v*vec2(1.57,1.));
		float edge=max(.025,min(.36,fwidth(blade)));
		float mask=1.-smoothstep(.44-edge,.45+edge,blade);
		float vein=1.-smoothstep(.006,.038,abs(v.x));
		c=mix(c,leaf.rgb*(.68+.83*r+.17*vein+.19*v.y),mask);
		if(variety==3 && r>.955){
			float petal=.22+.046*cos(5.*atan(v.y,v.x+.00001));
			c=mix(c,vec3(.96,.31,.42),1.-smoothstep(petal-.024,petal+.024,length(v)));
		}
	}
	float fade=smoothstep(.035,.13,length(fwidth(p)));
	ALBEDO=mix(c,leaf.rgb,fade)*(face?mix(.52,1.,smoothstep(.0,.22,pos.y)):1.09);
	ROUGHNESS=.91;
}
