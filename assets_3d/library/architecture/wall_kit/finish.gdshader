shader_type spatial;
render_mode cull_disabled;
uniform int pattern = 0;
uniform vec4 base : source_color = vec4(0.71,0.69,0.65,1.0);
uniform vec4 accent : source_color = vec4(0.45,0.56,0.49,1.0);
uniform bool face = true;
void fragment(){
	vec2 p=UV;
	vec3 col=base.rgb;
	if(face && pattern==1){
		vec2 q=vec2(p.x/.245+0.5*mod(floor(p.y/.083),2.),p.y/.083);
		vec2 edge=min(fract(q),1.-fract(q))/max(fwidth(q),vec2(.01));
		float mortar=smoothstep(.15,1.3,min(edge.x,edge.y));
		col=mix(accent.rgb,base.rgb*(.94+.10*fract(sin(dot(floor(q),vec2(13.7,51.9)))*471.2)),mortar);
	}
	if(face && pattern==2){
		vec2 q=abs(fract(p/vec2(.19,.27))-.5);
		float line=1.-smoothstep(.018,.045+fwidth(q.x),abs(q.x+q.y-.48));
		col=mix(col,accent.rgb,line*.58);
	}
	if(face && pattern==4)col=mix(col,accent.rgb,step(.82,fract(p.x/.12))*.65);
	if(face && pattern==5)col=mix(col,accent.rgb,(1.-smoothstep(.09,.14,length(fract(p/.12)-.5)))*.7);
	if(face && pattern>=2 && pattern<=5 && p.y<.105)col=accent.rgb*.64;
	if(face && pattern==3 && p.y<1.04)col=accent.rgb*(p.y<.095?.61:1.);
	if(face && pattern==3 && abs(p.y-1.04)<.022)col=base.rgb*.78;
	if(face && pattern==6){
		vec2 tile=fract(p/.15);
		vec2 edge=min(tile,1.-tile);
		float grout=smoothstep(.012,.022+length(fwidth(p)),min(edge.x,edge.y));
		col=mix(accent.rgb,base.rgb,grout);
	}
	if(face && (pattern==7 || pattern==8)){
		vec2 uv=p/.20;
		vec2 e=.5-abs(fract(uv)-.5);
		float seam=min(e.x,e.y);
		float glaze=smoothstep(.009,.018+length(fwidth(uv))*.4,seam);
		col=mix(accent.rgb,base.rgb,glaze);
		if(pattern==8){
			float patch=.5+.25*sin(p.x*9.+sin(p.y*5.))+.25*cos(p.y*14.-p.x*5.);
			float grime=(.12+.68*exp(-seam*16.))*smoothstep(.15,.85,patch);
			col=mix(col,vec3(.20,.16,.095),grime);
		}
	}
	if(face && (pattern==9 || pattern==10)){
		vec2 blocks=p/vec2(.44,.215);
		blocks.x+=.5*mod(floor(blocks.y),2.);
		vec2 edge=.5-abs(fract(blocks)-.5);
		vec2 grout=smoothstep(vec2(.012,.018),vec2(.021,.028)+fwidth(blocks)*.5,edge);
		float joint=grout.x*grout.y;
		float variation=fract(sin(dot(floor(blocks),vec2(14.9,53.2)))*475.3);
		if(pattern==9)col=mix(accent.rgb,col*(.93+.11*variation),joint);
		else{
			col=p.y<1.15?accent.rgb:base.rgb;
			if(abs(p.y-1.15)<.025)col=base.rgb*.63;
			col*=mix(.84,1.,joint)*(.97+.045*variation);
		}
	}
	if(face && pattern==11){
		float u=fract(p.x/.65);
		float joint=smoothstep(.002,.008+fwidth(p.x),min(u,1.-u));
		col=mix(accent.rgb,base.rgb*(.92+.08*cos(u*6.283)+.019*sin(p.y*410.)),joint);
		METALLIC=.38;
	}
	float fleck=fract(sin(dot(floor(p*160.),vec2(31.7,13.4)))*253.7);
	ALBEDO=col*(1.+(fleck-.5)*.065/(1.+length(fwidth(p))*160.));
	ROUGHNESS=pattern==11?.39:pattern==8?.58:(pattern>=6 && pattern<=7?.32:.84);
}
