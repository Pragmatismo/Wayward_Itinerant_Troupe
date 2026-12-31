shader_type spatial;
// Clipped yew and box on any shape. The same leaves as a hedge, laid on from whichever way it faces.
uniform vec4 leaf : source_color;
varying vec3 pos;
varying vec3 facing;
void vertex(){pos=VERTEX;facing=NORMAL;}
float hash(vec2 p){return fract(sin(dot(p,vec2(17.13,51.71)))*4357.34);}
void fragment(){
	vec3 n=abs(facing);
	vec2 p=n.y>max(n.x,n.z)*1.15?pos.xz:(n.x>n.z?pos.zy+vec2(3.1,0.):pos.xy);
	vec3 c=leaf.rgb*.56;
	for(int i=0;i<3;i++){
		vec2 q=p*13.+vec2(float(i)*.37,float(i)*.53);
		float r=hash(floor(q));
		vec2 v=fract(q)-.5;
		v.x+=(r-.5)*v.y;
		float blade=length(v*vec2(1.57,1.));
		float edge=max(.025,min(.36,fwidth(blade)));
		float vein=1.-smoothstep(.006,.038,abs(v.x));
		c=mix(c,leaf.rgb*(.66+.80*r+.15*vein+.19*v.y),1.-smoothstep(.44-edge,.45+edge,blade));
	}
	float fade=smoothstep(.035,.13,length(fwidth(p)));
	ALBEDO=mix(c,leaf.rgb,fade)*(.80+.24*normalize(facing).y);
	ROUGHNESS=.92;
}
