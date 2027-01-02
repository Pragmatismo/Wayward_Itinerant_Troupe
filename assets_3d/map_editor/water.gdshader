shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform vec2 current;
uniform sampler2D roofs : filter_nearest, repeat_disable;
uniform vec2 corner;
uniform vec2 span = vec2(1.);
varying vec3 world_point;
void vertex() {
	world_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
uniform vec3 outdoor_tint = vec3(1.0);
uniform float rain = 0.;
uniform bool natural = false;
uniform bool show_depth = false;
// Which way a river is going, a cell at a time. runtime/water works it out.
uniform bool streaming = false;
uniform sampler2D stream : filter_linear, repeat_disable;
uniform vec2 stream_at;
uniform vec2 stream_size = vec2(1.);
float ripple(vec2 p) {
	return sin(p.x*6.0+sin(p.y*8.0+TIME)+TIME)+cos(p.y*11.0+sin(p.x*3.0)-TIME*.72);
}
void fragment(){
	vec2 p=UV-current*TIME*.3;
	float wave=ripple(p);
	if (streaming) {
		// The same water twice, half a turn apart, and always the one that has gone less far.
		vec2 go=texture(stream,(world_point.xz-stream_at)/stream_size).xy;
		float a=fract(TIME*.16);
		float b=fract(TIME*.16+.5);
		// Ripples go with it, a good way further than it does, or nobody would notice.
		vec2 w=world_point.xz*.42;
		vec2 run=go*6.;
		float still=wave;
		wave=mix(ripple(w-run*a),ripple(w-run*b+vec2(3.7,1.9)),abs(a*2.-1.));
		wave=mix(still,wave,smoothstep(.01,.10,length(go)));
	}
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
	if (!show_depth) {
		vec2 uv=(world_point.xz-corner)/span;
		float roof=0.;
		if (all(greaterThanEqual(uv,vec2(0.))) && all(lessThan(uv,vec2(1.)))) {
			roof=textureLod(roofs,uv,0.).r;
		}
		if (roof<=0. || world_point.y>roof+.025) {
			// Short expanding rings on exposed pool and shoreline surfaces.
			if (rain>0.) {
				vec2 cell=world_point.xz*2.6;
				vec2 tile=floor(cell);
				float offset=fract(52.982*fract(dot(tile,vec2(.06711,.00584))));
				float age=fract(TIME*(.93+offset*.41)+offset*18.);
				float radius=length(fract(cell)-.5-.16*sin(tile.yx+offset*37.));
				float ring=1.-smoothstep(.012,.05,abs(radius-.38*age));
				ALBEDO+=vec3(.42,.51,.55)*ring*(1.-age)*step(offset,rain)*smoothstep(0.,.12,age);
			}
			ALBEDO*=OUTPUT_IS_SRGB ? outdoor_tint : pow(outdoor_tint,vec3(2.2));
		}
	}
}
