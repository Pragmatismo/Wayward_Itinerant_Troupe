shader_type spatial;
// UV2 and the spare UV channel contain the undeformed adult template in metres.
uniform vec4 skin : source_color;
uniform vec4 hair : source_color;
uniform vec4 body_hair : source_color;
uniform vec4 base : source_color;
uniform sampler2D portrait : source_color;
uniform bool face;
uniform float variation;
uniform float freckles;
uniform float marks;
uniform sampler2D strands : filter_linear_mipmap,repeat_enable;
uniform float arm_hair;
uniform float leg_hair;
uniform float chest_hair;
uniform float belly_hair;
uniform float pubic_hair;
uniform sampler2D pictures : source_color,filter_linear_mipmap,repeat_disable;
uniform float columns=1.0;
uniform float pattern;
uniform sampler2D flash : filter_linear_mipmap,repeat_disable;
uniform int count;
uniform sampler2D placements : filter_nearest,repeat_disable;
uniform sampler2D allowed_grid : filter_nearest,repeat_disable;
uniform bool show_regions=false;
uniform vec4 center[8];
uniform vec4 across[8];
uniform vec4 down[8];
uniform vec4 ink[8];
varying vec3 rest;
void vertex(){
	rest=vec3(UV2,face ? COLOR.a*0.4-0.2 : UV.x);
}
float hash3(vec3 p){
	p=fract(p*vec3(0.1031,0.1030,0.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float spot(vec3 p,float rate,float size){
	vec3 c=floor(p);
	float n=hash3(c+pattern);
	vec3 offset=vec3(hash3(c+1.3),hash3(c+3.9),hash3(c+7.1));
	float d=length(fract(p)-0.23-0.54*offset);
	return step(1.0-rate,n)*(1.0-smoothstep(size*0.58,size,d));
}
float band(float a,float w){return 1.0-smoothstep(0.0,w,abs(a));}
// Texture coordinates are in neutral metres. The two projections wrap
// the same pattern around the limbs without a cylindrical seam.
float hair_coverage(vec3 p,float side){
	float x=abs(p.x);
	float limb=smoothstep(.185,.215,x);
	float front=smoothstep(.015,.083,p.z);
	float arms=arm_hair*limb*smoothstep(.875,.95,p.y)*(1.0-smoothstep(1.19,1.435,p.y));
	float legs=leg_hair*(1.0-limb)*smoothstep(.10,.19,p.y)*(1.0-smoothstep(.70,.91,p.y));
	float pecs=band(x-.054,.119)*band(p.y-1.333+.27*x,.139);
	float sternum=band(x,.055)*band(p.y-1.32,.18);
	float chest=chest_hair*max(pecs,sternum);
	float belly=belly_hair*band(p.y-1.114,.184)*band(x,.044+.061*band(p.y-1.104,.107));
	float lower=pubic_hair*band(p.y-.895,.099)*band(x,.039+.076*smoothstep(.81,.96,p.y));
	float density=clamp(arms+legs+front*(chest+belly+1.65*lower),0.0,1.0);
	if(density<=0.0){return 0.0;}
	float torso=(1.0-smoothstep(.15,.209,x))*smoothstep(.78,.855,p.y)*front;
	float curl=torso*(.46+.54*band(p.y-.89,.134));
	// Fan out across the chest, following the arm and shin further out.
	float sweep=.18*limb+.39*torso*band(p.y-1.31,.20);
	float bend=smoothstep(0.0,.067,x)*sign(p.x)*(sweep*(p.y-1.30)+.008*sin(p.y*18.0))+.002*sin(p.y*56.0+8.0*p.x);
	vec2 offset=fract(pattern*vec2(.377,.143));
	vec2 uv=vec2(p.x+bend,-p.y)*7.3+offset;
	vec2 lateral=vec2(p.z+.06*p.y,-p.y)*7.3+offset+vec2(.37,.19);
	vec3 strands_rgb=mix(texture(strands,uv).rgb,texture(strands,lateral).rgb,side);
	// Reveal fine hairs first, then the denser layer and shorter curls.
	vec3 weights=vec3(smoothstep(0.0,.48,density),smoothstep(.34,1.0,density),curl*smoothstep(.13,.87,density));
	float coverage=dot(strands_rgb,weights);
	if(curl>.5){
		vec3 undercoat=texture(strands,uv*1.36+vec2(.41,.23)).rgb;
		coverage+=dot(undercoat,weights)*smoothstep(.5,.98,curl)*density;
	}
	return min(.92,coverage*.94);
}
void fragment(){
	vec3 p=rest;
	float x=abs(p.x);
	vec3 c=skin.rgb;
	float detail=1.0-smoothstep(0.002,0.009,length(fwidth(p)));
	bool locks=!face && UV.y<0.0;
	if(face){
		vec3 src=texture(portrait,UV).rgb;
		// Preserve eyes, brow and lip contrast from the original painted face.
		vec2 a=vec2(abs(UV.x-.5)*296.0,240.0-UV.y*252.0);
		float eye=band((a.x-35.0)*.67,24.0)*band(a.y-105.0,14.0);
		float lip=band(a.x,34.0)*band(a.y-38.0,13.0);
		float mask=max(smoothstep(.1,.58,eye),lip*.72);
		c=mix(src*c/max(base.rgb,vec3(.01)),src,mask);
	}else if(locks){
		c=hair.rgb*(-UV.y);
	}else{
		c*=UV.y;
		float arm=smoothstep(.17,.24,x);
		float joint=mix(band(p.y-.50,.075),band(p.y-1.156,.068),arm);
		float neck=band(p.y-1.512,.09);
		float collar=band(p.y-1.44+.012*cos(p.x*21.0),.013)*smoothstep(.04,.1,p.z);
		float palm=arm*band(p.y-.799,.116)+band(p.y,.033);
		float front=smoothstep(.025,.087,p.z);
		float navel=band(p.y-1.093,.009)*band(x,.007)*front;
		float wrist=arm*band(p.y-.892+.006*sin(80.0*p.z),.005);
		float elbow=arm*band(p.y-1.15,.012)*smoothstep(.008,.029,p.z);
		float ankle=band(p.y-.10,.038);
		float knee=band(p.y-.494,.036)*smoothstep(.025,.05,p.z);
		float tendons=band(x-.103,.056)*band(p.y-.145,.08)*cos(x*220.0);
		float clavicle=collar*.105-band(p.y-1.423+.012*cos(p.x*21.0),.012)*front*.043;
		float contour=clavicle-.09*neck-.26*navel-.075*wrist-.065*elbow-.046*ankle+.038*knee+.026*tendons;
		c*=vec3(1.0)+variation*(vec3(.082,-.072,-.082)*joint+vec3(contour));
		c=mix(c,vec3(.94,.64,.5),.14*palm);
	}
	if(!locks){
		float hot=max(band(p.y-1.409,.24),band(p.y-1.65,.036));
		float grain=hash3(floor(p*730.0)+pattern)-.5;
		c*=1.0+variation*detail*(grain*.052+.024*sin(71.0*p.x+18.0*p.z)*sin(53.0*p.y));
		float warmth=sin(37.0*p.x+pattern)*cos(42.0*p.z+29.0*p.y);
		c*=vec3(1.0)+vec3(.016,-.011,-.019)*variation*warmth;
		float specks=spot(p*94.0,freckles*(.055+.58*hot),.155);
		float mole=spot(p*17.0,marks*.18,.058);
		c*=1.0-(.38*specks+.56*mole)*detail;
		for(int i=0;i<count;i++){
			vec4 origin, horizontal, vertical, pigment;
			if(count<=8){
				origin=center[i];
				horizontal=across[i];
				vertical=down[i];
				pigment=ink[i];
			}else{
				ivec2 loc=ivec2((i%64)*4,i/64);
				origin=texelFetch(placements,loc,0);
				horizontal=texelFetch(placements,loc+ivec2(1,0),0);
				vertical=texelFetch(placements,loc+ivec2(2,0),0);
				pigment=texelFetch(placements,loc+ivec2(3,0),0);
			}
			vec3 delta=p-origin.xyz;
			vec3 u=horizontal.xyz;
			vec3 v=vertical.xyz;
			float depth=abs(dot(delta,cross(u,v)));
			vec2 uv=vec2(dot(delta,u),dot(delta,v))/origin.w+.5;
			if(depth<horizontal.w && all(greaterThan(uv,vec2(0.0))) && all(lessThan(uv,vec2(1.0)))){
				float slot=vertical.w;
				if(slot<0.0){
					float tile=-slot-1.0;
					uv=(uv+vec2(mod(tile,columns),floor(tile/columns)))/vec2(columns,float(textureSize(pictures,0).y)/256.0);
					vec4 art=texture(pictures,uv);
					c=mix(c,art.rgb,art.a*pigment.w);
				}else{
					uv.x=(uv.x+slot)/6.0;
					c=mix(c,pigment.rgb,texture(flash,uv).a*pigment.w);
				}
			}
		}
		// Skin effects (including tan) belong below this final hair pass.
		if(!face && (arm_hair+leg_hair+chest_hair+belly_hair+pubic_hair)>0.0){
			float coverage=hair_coverage(p,COLOR.g);
			c=mix(c,body_hair.rgb*.7,coverage);
		}
	}
	if(show_regions && !face && !locks){
		ivec3 cell=ivec3(floor(p*100.0+vec3(48.0,0.0,24.0)));
		if(all(greaterThanEqual(cell,ivec3(0))) && all(lessThan(cell,ivec3(96,192,48)))){
			ivec2 pixel=cell.xy+ivec2((cell.z%8)*96,(cell.z/8)*192);
			c=mix(c,vec3(.018,.8,.19),.46*texelFetch(allowed_grid,pixel,0).r);
		}
	}
	// Clothing can cover the completed skin and hair here.
	ALBEDO=clamp(c,vec3(0.0),vec3(1.0));
	ROUGHNESS=locks ? .54 : .86;
	SPECULAR=locks ? .4 : .18;
}
