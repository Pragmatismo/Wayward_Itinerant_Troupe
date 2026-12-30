// The floors above. One flat wall with windows worked out from where you are on it: UV is bays
// along and storeys up. Lights itself like the water does, so that a lit window can stay bright.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, fog_disabled;
uniform vec3 outdoor_tint = vec3(1.0);
uniform float evening = 0.0;          // how many have the light on, 0 to 1
uniform vec3 wall : source_color = vec3(.8);
uniform vec3 trim : source_color = vec3(.95);
uniform vec3 cloth : source_color = vec3(.5);
uniform bool blocks = false;          // stone, rather than render
uniform bool balconies = true;
uniform vec3 sun = vec3(.47,.85,.3);
varying vec3 out_;
void vertex() { out_=NORMAL; }

float dice(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
// 1 inside the box, soft by a pixel.
float box(vec2 p,vec2 a,vec2 b,vec2 px) {
	vec2 q=smoothstep(a-px,a+px,p)*(1.-smoothstep(b-px,b+px,p));
	return q.x*q.y;
}
void fragment() {
	float light=.70+.34*max(dot(normalize(out_),normalize(sun)),0.);
	vec3 col=wall;
	vec3 glow=vec3(0.);
	vec2 px=max(fwidth(UV)*.5,vec2(.0005));
	float near=1.-smoothstep(.10,.45,max(px.x,px.y));
	float salt=round(UV2.y);
	if (UV2.x<.5) {
		vec2 cell=floor(UV);
		vec2 p=fract(UV);
		vec2 who=cell+salt*17.;
		if (blocks) {
			vec2 s=vec2(UV.x*4.+.5*mod(floor(UV.y*6.),2.),UV.y*6.);
			vec2 e=abs(fract(s)-.5);
			float joint=max(smoothstep(.47,.5,e.x),smoothstep(.45,.5,e.y));
			col*=1.-.20*joint*near+(dice(floor(s)+salt)-.5)*.10*near;
		}
		// A ledge at each floor.
		col=mix(col,trim,box(vec2(.5,p.y),vec2(0.,.0),vec2(1.,.055),vec2(.001,px.y)));
		col*=1.-.22*(smoothstep(.93,1.,p.y));
		// A door onto the balcony, or a window.
		vec2 a=balconies ? vec2(.20,.06) : vec2(.24,.30);
		vec2 b=balconies ? vec2(.80,.80) : vec2(.76,.80);
		col=mix(col,trim,box(p,a-vec2(.035,.03),b+vec2(.035,.03),px));
		float pane=box(p,a,b,px);
		vec2 in_=(p-a)/(b-a);
		vec3 glass=mix(vec3(.16,.26,.33),vec3(.50,.66,.74),smoothstep(-.1,1.2,in_.y+.25*in_.x+.3*dice(who+3.)));
		// Curtains, drawn a bit, a lot or not at all.
		float drawn=dice(who+9.);
		float open=drawn<.45 ? .13 : drawn<.8 ? .26 : .5;
		float curtain=1.-smoothstep(open-.02,open+.02,min(in_.x,1.-in_.x));
		float folds=.86+.14*sin(in_.x*62.);
		vec3 fabric=mix(cloth,vec3(.93,.90,.82),step(.5,dice(who+5.)))*mix(.9,folds,near);
		glass=mix(glass,fabric*.8,curtain);
		float bar=box(vec2(in_.x,.5),vec2(.485,0.),vec2(.515,1.),vec2(px.x*2.,.01));
		glass=mix(glass,trim,bar);
		// Under the balcony above it is always a bit dark.
		glass*=balconies ? 1.-.28*smoothstep(.55,1.,in_.y) : 1.;
		col=mix(col,glass,pane);
		float on=step(dice(who+1.7),evening);
		vec3 warm=mix(vec3(1.,.74,.40),vec3(1.,.88,.64),dice(who+2.3));
		warm*=mix(1.,.72,curtain)*mix(1.,.45,bar);
		glow=warm*on*pane;
		if (balconies) {
			float rail=box(p,vec2(.10,.05),vec2(.90,.36),px);
			float bars=mix(.45,step(.5,fract(p.x*26.)),near*(1.-smoothstep(.010,.03,px.x)));
			float top=box(p,vec2(.09,.335),vec2(.91,.375),px);
			float foot=box(p,vec2(.07,.0),vec2(.93,.07),px);
			float cover=max(max(top,foot),rail*bars);
			vec3 iron=mix(trim,trim*.86,rail*(1.-top)*(1.-foot));
			col=mix(col,iron,cover);
			glow*=1.-cover;
		}
	} else {
		// The parapet, the roof and whatever is up there.
		col=UV2.x>2.5 ? wall*.86 : UV2.x>1.5 ? vec3(.55,.54,.51) : trim;
	}
	col*=light;
	vec3 seen=col*outdoor_tint;
	seen=mix(seen,max(seen,glow),clamp(length(glow),0.,1.));
	ALBEDO=OUTPUT_IS_SRGB ? seen : pow(max(seen,vec3(0.)),vec3(2.2));
	ALPHA=1.;
}
