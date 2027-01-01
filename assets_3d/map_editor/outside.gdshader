shader_type spatial;
// Multiply only exposed opaque pixels. No copy of the screen colour or per-object materials.
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D roofs : filter_nearest, repeat_disable;
uniform vec2 corner;
uniform vec2 span;
uniform vec3 outdoor_tint = vec3(1.0);
// Rooms with a film on. Where each one is, x and z and then half its size, and where the screen is.
uniform int dark_rooms = 0;
uniform vec4 dark_room[4];
uniform vec3 dark_screen[4];
uniform vec3 dark_facing[4];
uniform vec3 dark_light = vec3(1.0);
uniform vec3 dark_shade = vec3(.31,.31,.43);

void vertex() {
	POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment() {
	float z=textureLod(scene_depth,SCREEN_UV,0.).r;
	if (z<=0.) discard;
	vec3 ndc=vec3(SCREEN_UV*2.-1.,z);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		ndc.z=ndc.z*2.-1.;
	#endif
	vec4 local=INV_PROJECTION_MATRIX*vec4(ndc,1.);
	vec3 point=(INV_VIEW_MATRIX*vec4(local.xyz/local.w,1.)).xyz;
	vec3 tint=outdoor_tint;
	vec2 uv=(point.xz-corner)/span;
	if (all(greaterThanEqual(uv,vec2(0.))) && all(lessThan(uv,vec2(1.)))) {
		float roof=textureLod(roofs,uv,0.).r;
		if (roof>0. && point.y<=roof+.025) {
			int room=-1;
			for (int i=0;i<dark_rooms;i++) {
				vec2 off=abs(point.xz-dark_room[i].xy);
				if (off.x<dark_room[i].z && off.y<dark_room[i].w) room=i;
			}
			if (room<0) discard;
			// The screen itself and its curtains, which are right up against the end.
			vec3 out_=point-dark_screen[room];
			if (abs(dot(out_,dark_facing[room]))<.75 && abs(out_.y)<2.9 && length(out_.xz)<5.9) discard;
			// Brighter the nearer the front, and nobody can see the ceiling.
			float near=1.-smoothstep(1.,15.,distance(point,dark_screen[room]));
			tint=mix(dark_shade*mix(1.,.55,smoothstep(2.5,5.,point.y)),dark_light,near*near*.62);
		}
	}
	ALBEDO=OUTPUT_IS_SRGB ? tint : pow(tint,vec3(2.2));
	ALPHA=1.;
}
