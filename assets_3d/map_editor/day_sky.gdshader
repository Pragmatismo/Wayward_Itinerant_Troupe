shader_type sky;
uniform vec3 sun_dir=vec3(0.,1.,0.);
uniform float daylight=1.0;
uniform float twilight=0.0;
uniform float phase=0.0;
uniform float breeze_offset=0.0;
uniform float fair_style=0.0;
uniform float rain=0.0;
uniform float storm=0.0;
uniform float drift=0.0;
uniform float lightning=0.0;
uniform vec2 strike=vec2(1.,0.);

float hash21(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float noise2d(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+vec2(1)),f.x),f.y);
}

// Two wind-driven layers cover the whole dome, including the sun and moon.
vec3 storm_clouds(vec3 d) {
	float h=max(d.y,0.);
	vec2 uv=d.xz/(h+.19)*vec2(1.85,2.35);
	vec2 wind=vec2(-1.,.32)*drift*(1.+storm);
	vec2 broad=uv+wind;
	float bank=noise2d(broad);
	vec2 low=uv*2.8+wind*4.2+bank;
	float wisps=.68*noise2d(low)+.32*noise2d(low*2.35);
	float mass=smoothstep(.19,.81,.58*bank+.42*wisps+.09*storm);
	vec3 pale=mix(vec3(.043,.065,.105),vec3(.57,.64,.72),daylight);
	vec3 dark=mix(vec3(.006,.011,.026),vec3(.075,.115,.176),daylight);
	vec3 cloud=mix(pale,dark,mass)*mix(1.,.51,storm);
	vec3 haze=mix(vec3(.029,.046,.076),vec3(.46,.54,.63),daylight);
	haze+=twilight*vec3(.09,.034,.021);
	vec3 colour=mix(haze*(1.-storm*.49),cloud,smoothstep(.0,.32,h));
	if (lightning>0.) {
		vec3 source=normalize(vec3(strike.x,.48,strike.y));
		float glow=pow(max(dot(d,source),0.),5.);
		colour+=vec3(.68,.79,1.)*lightning*(.12+.83*glow)*mix(.68,.54+.62*wisps,smoothstep(.0,.12,h));
	}
	return colour;
}

vec3 fair_sky(vec3 d) {
	float h=max(d.y,0.0);
	float facing=dot(d,sun_dir);
	vec3 high=mix(vec3(.006,.012,.048),vec3(.055,.36,.79),daylight);
	vec3 low=mix(vec3(.038,.066,.135),vec3(.72,.91,1.),daylight);
	low=mix(low,vec3(1.,.31,.085),twilight*(.52+.48*max(0.,facing)));
	high=mix(high,vec3(.18,.095,.29),twilight*.72);
	vec3 col=mix(low,high,pow(h,.54));
	if (daylight<.97 && h>.01) {
		vec2 stars=d.xz/(1.0+h)*280.;
		vec2 cell=floor(stars);
		float lum=hash21(cell);
		vec2 spot=fract(stars)-.25-.5*vec2(hash21(cell+31.),hash21(cell-23.));
		float size=.09+.13*hash21(cell+2.);
		col+=vec3(.86,.89,1.)*step(.981,lum)*(1.-smoothstep(.0,size,length(spot)))*smoothstep(.02,.3,h)*(1.-daylight);
	}
	float above=smoothstep(-.028,.01,d.y);
	vec3 warm=mix(vec3(1.,.95,.74),vec3(1.,.49,.14),twilight);
	col+=above*warm*(smoothstep(.99950,.99960,facing)+.34*pow(max(facing,0.),55.));
	col+=above*vec3(.74,.83,1.)*(.91*smoothstep(.99935,.99945,-facing)+.10*pow(max(-facing,0.),90.));
	// Deeper cloud cover obscures the sun, stars and moon without changing
	// the clock. Share the fair-weather cloud noise for the storm layers.
	float cloud_mass=.45;
	if (h>.012) {
		vec2 uv=d.xz/(h+.14)*vec2(2.7,4.6)+vec2(cos(phase),sin(phase))*2.5;
		uv.x+=breeze_offset;
		float clouds=.65*noise2d(uv)+.25*noise2d(uv*2.4)+.10*noise2d(uv*5.9);
		clouds+=max(-fair_style,0.)*.28;
		cloud_mass=clouds;
		vec3 tint=mix(vec3(.056,.076,.14),vec3(1.),daylight);
		col=mix(col,mix(tint,vec3(1.,.52,.37),twilight),smoothstep(.56,.76,clouds)*.74*smoothstep(.012,.16,h));
	}
	if (rain>0.) {
		vec3 zenith=mix(vec3(.008,.015,.032),vec3(.13,.185,.255),daylight);
		vec3 horizon=mix(vec3(.029,.046,.076),vec3(.52,.59,.66),daylight);
		horizon+=twilight*vec3(.11,.035,.013);
		vec3 overcast=mix(horizon,zenith,sqrt(h));
		overcast*=1.+(cloud_mass-.52)*.98*smoothstep(.015,.31,h);
		col=mix(col,overcast*(1.26-.42*rain),min(1.,rain*1.32+.14));
	}
	return col;
}

void sky() {
	if (rain>=.99) {
		COLOR=storm_clouds(EYEDIR);
	} else {
		COLOR=fair_sky(EYEDIR);
	}
}
