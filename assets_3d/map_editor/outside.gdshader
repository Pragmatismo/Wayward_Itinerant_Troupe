shader_type spatial;
// Multiply only exposed opaque pixels. No copy of the screen colour or per-object materials.
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D roofs : filter_nearest, repeat_disable;
uniform vec2 corner;
uniform vec2 span;
uniform vec3 outdoor_tint = vec3(1.0);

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
	vec2 uv=(point.xz-corner)/span;
	if (all(greaterThanEqual(uv,vec2(0.))) && all(lessThan(uv,vec2(1.)))) {
		float roof=textureLod(roofs,uv,0.).r;
		if (roof>0. && point.y<=roof+.025) discard;
	}
	ALBEDO=OUTPUT_IS_SRGB ? outdoor_tint : pow(outdoor_tint,vec3(2.2));
	ALPHA=1.;
}
