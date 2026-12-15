shader_type spatial;
varying vec3 stone;
void vertex(){
	stone=VERTEX;
}
void fragment(){
	vec2 p=vec2(stone.x+stone.z*.68,stone.y+stone.z*.45);
	float u=p.x*5.7+p.y*8.2+sin(6.1*p.x+1.5*p.y)+.26*sin(18.0*p.y-11.0*p.x)+.06*sin(56.0*p.x+32.0*p.y);
	float seam=abs(sin(u));
	float vein=1.0-smoothstep(.01,.073+fwidth(u),seam);
	ALBEDO=mix(vec3(.79,.74,.66),vec3(.31,.37,.37),vein*.49+.14*(1.0-seam));
	ROUGHNESS=.26;
}
