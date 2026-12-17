shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color;
uniform float drop;
void vertex() {
	// Measure cloth length from the held hem. Hang the first length vertically,
	// bending through a quarter circle before the remainder trails on the floor.
	float s = max(0.0, VERTEX.z + .92);
	float r = min(.18,drop);
	float line = drop-r;
	float t = clamp((s-line)/max(.0001,r),0.,1.5707963);
	float down = min(s,line)+r*sin(t);
	float run = r*(1.-cos(t))+max(0.,s-line-r*1.5707963);
	VERTEX.z = run-.92;
	VERTEX.y += .006-down;
	NORMAL = drop > .0001 ? vec3(0.,sin(t),cos(t)) : NORMAL;
}
void fragment() {
	ALBEDO = tint.rgb;
	ROUGHNESS = .94;
}
