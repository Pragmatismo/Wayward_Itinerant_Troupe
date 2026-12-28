shader_type spatial;
// UV2 and the spare UV channel contain the undeformed adult template in metres. COLOR.rg say
// which way the resting surface faces: r outwards from the middle, g sideways as opposed to
// front or back, b forwards.
//
// The maps in characters/skin hold bumps as slopes, and where it is dark, red or hairy. Every
// colour is somebody's own. Eyes are worked out here, so they can be any colour, look about
// and blink.
uniform vec4 skin : source_color;
uniform vec4 hair : source_color;
uniform vec4 body_hair : source_color;
uniform vec4 base : source_color;
uniform vec4 iris : source_color = vec4(.2,.09,.03,1.);
uniform vec4 brow : source_color = vec4(.05,.03,.02,1.);
uniform bool face;
uniform bool broad;                  // the frame with the wider shoulders
uniform float variation;
uniform float freckles;
uniform float marks;
uniform float age;                   // 0 at twenty, 1 at eighty
uniform float makeup;
uniform float beard;                 // how much stubble shows
uniform float tone=.5;               // how much the muscles show
uniform sampler2D lattice : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D form : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D paint : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D years : filter_linear_mipmap_anisotropic,repeat_disable;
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
// 1 with their eyes closed. Asleep, on the massage table, or in the middle of a kiss. Less
// than nothing holds them open for a photograph.
instance uniform float shut=0.;
varying vec3 rest;
varying flat float wink;
varying flat vec2 gaze;
varying float glow;                  // how much light gets through here, for light()
varying float matte;                 // 0 is wet
varying vec3 comb;                   // which way the hair lies, or nothing
void vertex(){
	rest=vec3(UV2,face ? COLOR.a*0.4-0.2 : UV.x);
	// Somebody's own rhythm, never two people at once. Now and then two quick ones.
	float t=TIME+pattern*3.17;
	float beat=floor(t/4.3);
	float r=fract(sin(beat*12.9898+pattern)*43758.5453);
	float since=t-beat*4.3-r*3.4;
	float close=smoothstep(0.,.07,since)*(1.-smoothstep(.11,.27,since));
	if(r>.82){close=max(close,smoothstep(.36,.42,since)*(1.-smoothstep(.45,.6,since)));}
	wink=shut<0. ? 0. : max(close,shut);
	float look=floor(t*.62);
	float gx=fract(sin(look*78.233+pattern)*9471.13)-.5;
	float gy=fract(sin(look*39.425+pattern)*5713.71)-.5;
	gaze=vec2(gx*3.4*step(.25,abs(gx)),gy*1.3);
}
// The same as smoothstep, and allowed to run downhill.
float ease(float a,float b,float v){float t=clamp((v-a)/(b-a),0.,1.);return t*t*(3.-2.*t);}
float hash3(vec3 p){
	p=fract(p*vec3(0.1031,0.1030,0.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise3(vec3 p){
	vec3 n=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(mix(hash3(n),hash3(n+vec3(1,0,0)),f.x),mix(hash3(n+vec3(0,1,0)),hash3(n+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash3(n+vec3(0,0,1)),hash3(n+vec3(1,0,1)),f.x),mix(hash3(n+vec3(0,1,1)),hash3(n+vec3(1,1,1)),f.x),f.y),f.z);
}
// One mark in a cell at most, no two alike in size or strength, with a soft uneven edge.
float spot(vec3 p,float rate,float size){
	vec3 c=floor(p);
	float n=hash3(c+pattern);
	if(n<1.-rate){return 0.;}
	vec3 offset=vec3(hash3(c+1.3),hash3(c+3.9),hash3(c+7.1));
	float own=hash3(c+11.7);
	float d=length(fract(p)-.3-.4*offset)*(1.+.35*(noise3(p*9.)-.5));
	size*=.55+.75*own;
	return (1.-ease(size*.35,size,d))*(.45+.55*hash3(c+5.2));
}
float band(float a,float w){return 1.0-ease(0.0,w,abs(a));}
// Texture coordinates are in neutral metres. The two projections wrap
// the same pattern around the limbs without a cylindrical seam.
float hair_coverage(vec3 p,float side){
	float x=abs(p.x);
	float limb=ease(.185,.215,x);
	float front=ease(.015,.083,p.z);
	float arms=arm_hair*limb*ease(.875,.95,p.y)*(1.0-ease(1.19,1.435,p.y));
	float legs=leg_hair*(1.0-limb)*ease(.10,.19,p.y)*(1.0-ease(.70,.91,p.y));
	float pecs=band(x-.054,.119)*band(p.y-1.333+.27*x,.139);
	float sternum=band(x,.055)*band(p.y-1.32,.18);
	float chest=chest_hair*max(pecs,sternum);
	float belly=belly_hair*band(p.y-1.114,.184)*band(x,.044+.061*band(p.y-1.104,.107));
	float lower=pubic_hair*band(p.y-.895,.099)*band(x,.039+.076*ease(.81,.96,p.y));
	float density=clamp(arms+legs+front*(chest+belly+1.65*lower),0.0,1.0);
	if(density<=0.0){return 0.0;}
	float torso=(1.0-ease(.15,.209,x))*ease(.78,.855,p.y)*front;
	float curl=torso*(.46+.54*band(p.y-.89,.134));
	// Fan out across the chest, following the arm and shin further out.
	float sweep=.18*limb+.39*torso*band(p.y-1.31,.20);
	float bend=ease(0.0,.067,x)*sign(p.x)*(sweep*(p.y-1.30)+.008*sin(p.y*18.0))+.002*sin(p.y*56.0+8.0*p.x);
	vec2 offset=fract(pattern*vec2(.377,.143));
	vec2 uv=vec2(p.x+bend,-p.y)*7.3+offset;
	vec2 lateral=vec2(p.z+.06*p.y,-p.y)*7.3+offset+vec2(.37,.19);
	vec3 strands_rgb=mix(texture(strands,uv).rgb,texture(strands,lateral).rgb,side);
	// Reveal fine hairs first, then the denser layer and shorter curls.
	vec3 weights=vec3(ease(0.0,.48,density),ease(.34,1.0,density),curl*ease(.13,.87,density));
	float coverage=dot(strands_rgb,weights);
	if(curl>.5){
		vec3 undercoat=texture(strands,uv*1.36+vec2(.41,.23)).rgb;
		coverage+=dot(undercoat,weights)*ease(.5,.98,curl)*density;
	}
	return min(.92,coverage*.94);
}
// Slopes on a surface with its own way across and up, straight from the maps.
vec3 lean(vec3 n,vec3 at,vec2 uv,vec2 slope){
	vec3 px=dFdx(at),py=dFdy(at);
	vec2 ux=dFdx(uv),uy=dFdy(uv);
	vec3 r1=cross(py,n),r2=cross(n,px);
	float det=dot(px,r1);
	vec3 grad=sign(det)*(dot(slope,ux)*r1+dot(slope,uy)*r2);
	return normalize(abs(det)*n-grad+n*1e-12);
}
vec2 slope_of(vec4 t){return (t.rg*255.-128.)/127.*.9;}
void fragment(){
	vec3 p=rest;
	float x=abs(p.x);
	vec3 c=skin.rgb;
	float size=length(fwidth(p));
	float detail=1.0-ease(0.0012,0.006,size);
	bool locks=!face && UV.y<0.0;
	// Fair skin shows its blood. Dark skin shows it less and catches more light.
	float fair=ease(.05,.55,dot(skin.rgb,vec3(.30,.59,.11)));
	float own=fract(sin(pattern*7.31)*431.7),other=fract(sin(pattern*3.77)*917.3);
	vec3 n=NORMAL;
	float rough=.56,gloss=.36;
	glow=1.;
	matte=1.;
	comb=vec3(0.);
	if(locks){
		// Streaks that follow the hair down, finer than the shape of the lock.
		float round=atan(p.x,p.z+.01);
		float fine=noise3(vec3(round*92.,p.y*17.,p.z*30.))*.6+noise3(vec3(round*230.,p.y*31.,p.z*60.))*.4;
		float soft=noise3(vec3(round*23.,p.y*9.,3.+pattern));
		float shade=-UV.y;
		c=hair.rgb*shade*1.36*(1.+(.85*detail+.2)*(fine-.5)+.5*(soft-.5));
		// Grey does not arrive evenly.
		c=mix(c,vec3(dot(c,vec3(.33)))*1.5+.03,clamp((age-.42)*1.2,0.,.4)*ease(.52,.68,fine)*(1.-ease(.2,.4,hair.r)));
		vec3 down_=(VIEW_MATRIX*vec4(.12*(soft-.5),-1.,.0,0.)).xyz;
		comb=normalize(down_-n*dot(down_,n)+n*((fine-.5)*.42+(soft-.5)*.25));
		rough=.6;gloss=.3;glow=.3;
	}else{
		float dark=0.,blood=0.,soften=0.,lips=0.;
		vec2 lay;
		float eye=0.;
		if(face){
			vec2 mm=vec2((UV.x-.5)*296.,240.-UV.y*252.);
			float a=abs(mm.x),sidex=mm.x<0. ? -1. : 1.;
			lay=mm*.001;
			// Nobody has quite the same brows or mouth. Slide and stretch them where they are.
			vec2 q=mm;
			float browzone=band(mm.y-129.,17.)*ease(4.,12.,a);
			q.y-=browzone*(2.6*(own-.5)-(q.y-127.)*.34*(other-.5)+(a-36.)*.06*(own+other-1.));
			float lipzone=band(mm.y-38.,17.)*band(mm.x,44.);
			float full=.36*(other-.42)+.12*makeup-.30*age;
			q.y=mix(q.y,37.6+(q.y-37.6)/(1.+full),lipzone);
			q.x*=1.-.10*(own-.5)*lipzone;
			vec2 uv=vec2(q.x/296.+.5,(240.-q.y)/252.);
			vec4 f=texture(form,uv),art=texture(paint,uv),old=texture(years,UV);
			float lines=ease(.1,1.,age);
			dark=f.b+old.b*lines*1.05;
			blood=art.a;
			vec2 s=slope_of(f)*.9+slope_of(old)*lines*1.1;
			lips=art.g;
			c*=1.;
			// --- eyes, in millimetres from the middle of each
			float w=max(.32,fwidth(mm.y)*.8);
			float big=1.+.10*(fract(pattern*.377)-.5);
			vec2 e=vec2(a-36.,mm.y-(broad ? 104. : 105.))/big;
			float u=e.x/(broad ? 19. : 20.);
			e.y-=(broad ? .5 : 1.15)*u+1.7*(fract(pattern*.731)-.5)*u;
			if(abs(u)<1.35 && abs(e.y)<22.){
				float arch=max(0.,1.-u*u);
				float open=(broad ? 7.9 : 9.2)*(1.-.17*age)*(.93+.14*fract(pattern*.193));
				float top=open*arch*(1.-.16*u);
				float low=-(broad ? 6.1 : 6.6)*arch*(1.+.20*u);
				float lid=mix(top,low+.25,wink);
				float span=ease(1.02,.98,abs(u));
				eye=span*ease(-w,w,lid-e.y)*ease(-w,w,e.y-low);
				// The lid itself, lowered or not.
				float cover=span*ease(-w,w,top-e.y+.5)*ease(-w,w,e.y-lid);
				blood+=.32*cover;dark+=.10*cover;
				float shadow=makeup*span*ease(8.,1.,abs(e.y-lid-3.2*arch))*step(lid,e.y);
				c=mix(c,c*vec3(.50,.36,.40),.62*shadow);
				if(eye>.0){
					vec2 g=e-vec2(-1.2+gaze.x*sidex,.7+gaze.y);
					float r=length(g),wide=broad ? 7.3 : 7.9;
					float turn=atan(g.y,g.x);
					vec3 white=mix(vec3(.80,.755,.70),vec3(.72,.62,.50),.35*age+.18*(1.-fair));
					// A little red at the corners, and shade under the lid and round the ball.
					float vein=ease(.60,.80,noise3(vec3(e*vec2(.45,1.6),pattern)))*ease(.35,.95,abs(u));
					white=mix(white,vec3(.62,.20,.15),.30*vein*detail+.20*ease(.6,1.,abs(u)));
					white=mix(white,vec3(.60,.25,.20),ease(-.80,-.96,u));
					float ring=ease(wide+.35+w,wide-.45-w,r);
					float fibre=noise3(vec3(turn*7.,r*.35,pattern))*.6+noise3(vec3(turn*17.,r*.6,pattern+9.))*.4;
					vec3 col=iris.rgb*(.62+.95*fibre);
					col=mix(col,iris.rgb*vec3(1.9,1.35,.75)+vec3(.03,.012,.0),.55*ease(5.2,2.9,r)*(.4+.6*fibre));
					col*=1.-.72*ease(wide-1.7,wide-.1,r);
					col*=.72+.62*ease(3.,-5.,g.y);
					float hole=ease(wide*.40+w*.6,wide*.40-w*.6,r);
					col=mix(col,vec3(.004,.003,.004),hole);
					vec3 ball=mix(white,col,ring);
					ball*=1.-.66*ease(3.6,-.3,lid-e.y)-.20*ease(1.4,0.,e.y-low);
					// The window everybody has in their eye.
					ball+=vec3(.62)*ease(1.35+w,.75,length((g-vec2(2.3*sidex,2.5))*vec2(1.,.85)));
					c=mix(c,ball,eye);
				}
				// Lashes. Longer at the outside, and a line of them rather than a line.
				float out_=e.y-lid;
				float hairs=.5+.5*sin(u*78.+3.*sin(u*9.));
				float reach=(.55+.75*makeup+(broad ? .15 : .5))*sqrt(arch+.03)+(1.1+1.4*makeup)*ease(.1,1.,u)*hairs*detail;
				float sweep=mix(1.,-1.,ease(.5,.8,wink));
				float lash=span*ease(reach+w,reach-w*.4,out_*sweep)*ease(-.75-w,-.25,out_*sweep);
				float rim=span*(.30+.35*makeup)*ease(.95+w,.1,abs(e.y-low+.35))*(1.-wink)*ease(-.9,.2,u);
				float wing=makeup*ease(.55,.9,makeup)*ease(.85,.95,u)*ease(1.32,1.0,u)*ease(1.2+w,.2,abs(e.y-12.*(u-1.)-.6));
				c=mix(c,vec3(.018,.010,.009),clamp(max(max(lash*.93,rim),wing),0.,1.));
				eye*=1.-lash;
				// No bumps from the map across the ball, which is smooth and wet.
				s=mix(s,vec2(0.),max(eye,.6*cover));
				dark*=1.-eye;blood*=1.-eye;
			}
			// --- lips, brows and beard
			vec3 lip=mix(c*vec3(.80,.46,.44),c*vec3(.62,.44,.44),1.-fair);
			vec3 stain=mix(vec3(.48,.055,.07),vec3(.36,.05,.12),other)*(own>.62 ? vec3(1.) : vec3(1.25,2.6,2.2));
			lip=mix(lip,mix(stain,stain*(.35+c),.5),.72*makeup*ease(.25,.6,makeup));
			c=mix(c,lip,lips*.86*(1.-.35*age));
			c=mix(c,c*vec3(.24,.13,.13),art.b);
			soften=lips;
			c=mix(c,brow.rgb,clamp(art.r*1.15,0.,.94)*(1.-eye)*(1.-.35*age*step(.5,own)));
			// Rouge, only if they are wearing it.
			blood+=.40*makeup*art.a;
			if(beard>0.){
				float stub=noise3(vec3(mm*1.9,pattern))*.5+noise3(vec3(mm*4.3,3.))*.5;
				float grown=old.a*beard*(.55+.8*ease(.42,.72,stub)*detail);
				c=mix(c,mix(brow.rgb,c,.30),clamp(grown,0.,.75)*.8);
			}
			// Fade the bumps out where the face joins the neck and scalp.
			s*=ease(-10.,4.,mm.y)*ease(214.,196.,mm.y);
			n=lean(n,VERTEX,lay,s);
			rough-=.10*band(mm.x,30.)*band(mm.y-140.,50.)+.12*band(mm.x,13.)*band(mm.y-82.,34.);
			rough=mix(rough,.40-.12*makeup,lips);gloss=mix(gloss,.46,lips);
		}else{
			c*=mix(1.,UV.y,.85);
			float arm=ease(.17,.24,x);
			float back=1.-ease(-.22,.22,COLOR.b*2.-1.);
			vec2 uv=vec2(clamp(x/.48,.002,.998)*.5,1.-p.y/1.92);
			vec4 f=mix(texture(form,uv),texture(form,uv+vec2(.5,0.)),back);
			float flank=COLOR.g;
			vec2 s=slope_of(f)*vec2(p.x<0. ? -1. : 1.,1.)*tone*(1.-.75*flank);
			dark=f.b*(.5+.5*tone);
			blood=f.a*(1.-.35*flank);
			lay=p.xy;
			float hand=arm*(1.-ease(.86,.91,p.y));
			float inner=ease(.45,.2,COLOR.r);
			float palm=max(hand*inner,(1.-ease(.006,.022,p.y)));
			// Knuckles, on the outside of the hand.
			float knuckle=hand*(1.-inner)*(band(p.y-.792,.013)+.8*band(p.y-.757,.009)+.5*band(p.y-.732,.007));
			blood+=.55*knuckle+.35*palm+.25*hand;
			dark+=.10*knuckle*(.5+.5*sin(p.y*1500.))*detail;
			// Veins and tendons on the back of the hand, more so with the years.
			float cord=hand*(1.-inner)*ease(.80,.84,p.y);
			float vein=band(noise3(vec3(p.z*62.,p.y*24.,pattern))-.5,.10)*(cord+.45*arm*inner*band(p.y-1.0,.13));
			c=mix(c,c*vec3(.72,.88,.98),vein*(.22+.5*age)*fair*detail);
			c=mix(c,mix(c,vec3(.72,.42,.31),.62),palm*(.30+.55*(1.-fair)));
			// Creased and a little thinner with age, where it gets the sun.
			float worn=ease(.35,1.,age)*(hand*(1.-inner)+band(p.y-1.47,.10)*.7+band(p.y-1.55,.06));
			float wrinkle=sin(p.y*430.+15.*noise3(p*vec3(26.,34.,26.)+pattern))*ease(.34,.66,noise3(p*vec3(31.,58.,31.)+3.));
			s.y+=worn*.10*wrinkle*detail;
			dark+=.12*worn*ease(.2,1.,wrinkle)*detail;
			n=lean(n,VERTEX,lay,s);
		}
		// --- what all skin has
		vec3 lookup=face ? vec3(p.x*sign(1.),p.y,p.z) : p;
		vec2 front_uv=face ? lay*8.33 : p.xy*8.33;
		vec4 t=texture(lattice,front_uv);
		vec2 g=slope_of(t);
		if(!face){
			vec4 sideways=texture(lattice,vec2(p.z,p.y)*8.33+.37);
			t=mix(t,sideways,COLOR.g);
			g*=1.-COLOR.g;
		}
		vec4 wider=texture(lattice,front_uv*.23+vec2(fract(pattern*.137),fract(pattern*.071)));
		float skinlike=1.-eye;
		float pores=detail*skinlike*(face ? .55+.55*band(p.y-1.645,.03)*band(x,.05)+.35*age : .75);
		n=lean(n,VERTEX,face ? lay : p.xy,g*pores*(1.-.8*lips)*.85);
		c*=1.-.13*t.a*pores*(1.-.6*lips);
		// Colour is never flat: redder here, yellower there, a little darker where the sun has been.
		float patchy=(wider.b-.5)*2.,fine=(t.b-.5)*2.;
		float amount=variation*skinlike;
		c*=1.+amount*(.050*patchy+.040*fine);
		c*=mix(vec3(1.),vec3(1.05,.955,.92),amount*clamp(fine*.7+patchy*.5,-.45,1.));
		float outdoors=max(band(p.y-1.44,.12)*ease(-.02,.05,p.z),max(ease(.17,.24,x)*(face ? 0. : 1.),face ? band(p.y-1.66,.07) : 0.));
		c*=mix(vec3(1.),vec3(.955,.91,.86),amount*.8*outdoors*fair);
		vec3 flush=mix(vec3(1.05,.70,.64),vec3(1.18,.72,.63),fair);
		c=mix(c,c*flush,clamp(blood*skinlike*(.34+.34*variation)*mix(.45,1.,fair),0.,1.));
		// Shade in the hollows is red-brown, not grey.
		c*=mix(vec3(1.),vec3(.52,.33,.27),clamp(dark*(.55+.25*variation)*skinlike,0.,.95));
		// Sunspots and freckles.
		float hot=max(band(p.y-1.415,.17)*(face ? 0. : 1.),face ? band(p.y-1.648,.036)*band(x,.085) : 0.);
		if(!face){hot=max(hot,.55*ease(.17,.24,x)*COLOR.r);}
		float specks=max(spot(p*225.,freckles*(.03+.80*hot),.36),spot(p*128.+4.,freckles*(.02+.42*hot),.30))*ease(0.,.25,freckles);
		c=mix(c,c*mix(vec3(.50,.34,.27),vec3(.78,.60,.48),fair),specks*(.35+.6*freckles)*detail*skinlike*(1.-lips));
		float spots=spot(p*62.+9.,ease(.45,1.,age)*(.08+.34*max(hot,face ? .5 : 0.)),.34);
		c=mix(c,c*vec3(.70,.55,.45),spots*.42*fair*skinlike*(1.-lips));
		float mole=spot(p*15.,marks*.16,.055);
		c=mix(c,c*vec3(.34,.22,.18),mole*mix(.6,1.,detail)*skinlike*(1.-lips));
		// Older skin is drier, thinner and paler.
		c=mix(c,vec3(dot(c,vec3(.33)))*vec3(1.09,.98,.90),.16*age*skinlike*(1.-lips));
		rough+=.09*age+.05*(1.-fair)*0.-.05*(1.-fair);
		gloss+=.10*(1.-fair);
		if(face && eye>0.){rough=mix(rough,.07,eye);gloss=mix(gloss,.62,eye);n=normalize(mix(n,NORMAL,eye));}
		// Deep skin is never as dark as its paint, because it catches the light.
		c*=mix(vec3(1.),vec3(1.40,1.33,1.18),(1.-fair)*skinlike);
		glow=(1.-eye)*mix(.6,1.,fair);
		matte=1.-eye;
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
	// The sky lights the tops of things and the ground warms the undersides.
	float up=(INV_VIEW_MATRIX*vec4(n,0.)).y;
	c*=mix(vec3(.80,.74,.70),vec3(1.05,1.05,1.06),ease(-.9,.75,up)*matte+1.-matte);
	NORMAL=n;
	// Clothing can cover the completed skin and hair here.
	ALBEDO=clamp(c,vec3(0.0),vec3(1.0));
	ROUGHNESS=clamp(rough,.05,1.);
	SPECULAR=gloss;
}
// Light gets under skin and comes out again a little further round, mostly red. That is the
// difference between a person and a painted doll. Hair and eyes only have the shine.
void light(){
	float nl=dot(NORMAL,LIGHT);
	vec3 wrap=mix(vec3(0.),vec3(.42,.17,.10),glow);
	vec3 soft=max((vec3(nl)+wrap)/(1.+wrap),0.);
	soft*=soft*.35+.65;
	DIFFUSE_LIGHT+=soft*ATTENUATION*LIGHT_COLOR/PI*1.12;
	if(dot(comb,comb)>.5){
		// Hair shines in a band across the strands, once at the surface and once deeper in.
		vec3 h=normalize(LIGHT+VIEW);
		float th=dot(comb,h);
		float edge=clamp(nl*2.+.35,0.,1.);
		float one=pow(max(0.,1.-th*th),64.),two=pow(max(0.,1.-(th+.16)*(th+.16)),22.);
		SPECULAR_LIGHT+=(vec3(.085)*one+ALBEDO*.42*two)*edge*ATTENUATION*LIGHT_COLOR/PI;
	}else if(nl>0.){
		vec3 h=normalize(LIGHT+VIEW);
		float nh=max(dot(NORMAL,h),0.),vh=max(dot(VIEW,h),0.),nv=max(dot(NORMAL,VIEW),.05);
		float a=ROUGHNESS*ROUGHNESS;
		float a2=a*a;
		float d=nh*nh*(a2-1.)+1.;
		float k=(ROUGHNESS+1.)*(ROUGHNESS+1.)*.125;
		float shine=a2/(PI*d*d)/(4.*(nl*(1.-k)+k)*(nv*(1.-k)+k));
		float f0=.08*SPECULAR_AMOUNT;
		shine*=f0+(1.-f0)*pow(1.-vh,5.);
		SPECULAR_LIGHT+=min(shine,24.)*nl*ATTENUATION*LIGHT_COLOR/PI*2.;
	}
}
