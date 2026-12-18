shader_type spatial;
// One camera-local batch. The seed in each instance origin is fixed in world
// space so the drops keep falling along the same paths as the camera moves.
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D roofs : filter_nearest, repeat_disable;
uniform vec2 corner;
uniform vec2 span;
uniform vec3 focus;
uniform bool first_person = false;
uniform float intensity;
uniform float daylight;
varying vec3 drop_point;
varying float strength;

void vertex() {
	vec3 seed=MODEL_MATRIX[3].xyz;
	vec3 centre=first_person ? CAMERA_POSITION_WORLD : focus;
	bool ortho=PROJECTION_MATRIX[3][3]>.5;
	float extent=ortho ? clamp(3.3/PROJECTION_MATRIX[1][1],20.,64.) : 22.;
	vec3 box=vec3(extent,8.,extent);
	vec3 fall=vec3(.075+.12*intensity,-1.,-.047);
	float rate=6.2+intensity*2.8+seed.y*1.8;
	vec3 offset=mod((seed-.5)*2.*box+fall*TIME*rate-centre+box,2.*box)-box;
	// Fade at the wrap boundary and very close to a perspective camera.
	vec3 edge=abs(offset/box);
	float fade=1.-smoothstep(.72,1.,max(max(edge.x,edge.z),edge.y));
	vec3 p=centre+offset;
	float distance_z=-(VIEW_MATRIX*vec4(p,1.)).z;
	float pixel=2.*(ortho ? 1. : max(distance_z,.01))/(VIEWPORT_SIZE.y*PROJECTION_MATRIX[1][1]);
	float width=clamp(.012,pixel*1.6,pixel*3.);
	float size=(.15+.15*intensity)*(.7+.5*seed.z);
	// A ribbon facing the camera, aligned with gravity rather than the screen.
	vec3 along=mat3(VIEW_MATRIX)*fall;
	vec2 side=vec2(-along.y,along.x);
	side=length(side)>.001 ? normalize(side) : vec2(1.,0.);
	drop_point=p+fall*(UV.y-.5)*size+mat3(INV_VIEW_MATRIX)*vec3(side*(UV.x-.5)*width,0.);
	strength=fade*(.34+.24*seed.x)*smoothstep(.4,1.6,distance_z);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(drop_point,1.);
}

bool under_cover(vec3 p) {
	vec2 uv=(p.xz-corner)/span;
	if (any(lessThan(uv,vec2(0.))) || any(greaterThanEqual(uv,vec2(1.)))) return false;
	float roof=textureLod(roofs,uv,0.).r;
	return roof>0. && p.y<=roof+.025;
}

void fragment() {
	if (strength<.01 || under_cover(drop_point)) discard;
	// In cutaway views also suppress the foreground rain projected over a
	// sheltered surface. In Walk, keep the rain outside the window visible.
	if (!first_person) {
		float z=textureLod(scene_depth,SCREEN_UV,0.).r;
		if (z>0.) {
			vec3 ndc=vec3(SCREEN_UV*2.-1.,z);
			#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
				ndc.z=ndc.z*2.-1.;
			#endif
			vec4 v=INV_PROJECTION_MATRIX*vec4(ndc,1.);
			if (under_cover((INV_VIEW_MATRIX*vec4(v.xyz/v.w,1.)).xyz)) discard;
		}
	}
	vec3 colour=mix(vec3(.53,.67,.84),vec3(.83,.92,1.),daylight);
	ALBEDO=OUTPUT_IS_SRGB ? colour : pow(colour,vec3(2.2));
	ALPHA=strength*(1.-smoothstep(.08,.5,abs(UV.x-.5)))*smoothstep(0.,.7,UV.y)*(1.-smoothstep(.87,1.,UV.y));
}
