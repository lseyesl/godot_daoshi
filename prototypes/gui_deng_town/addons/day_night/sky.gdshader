shader_type sky;
render_mode use_debanding;
uniform vec3 horizon : source_color;
uniform vec3 zenith : source_color;
uniform vec3 sun;
uniform vec3 moon;
uniform float rain;
void sky() {
	float y = max(0.,EYEDIR.y);
	vec3 sky_color = mix(horizon,zenith,smoothstep(0.,.82,y));
	float s = distance(EYEDIR,sun);
	float m = distance(EYEDIR,moon);
	vec3 solar = vec3(1.,.68,.37)*(.42*exp(-s*8.)+3.*(1.-smoothstep(.018,.022,s)));
	vec3 lunar = vec3(.49,.66,.82)*(.055*exp(-m*13.)+.64*(1.-smoothstep(.023,.026,m)));
	COLOR = sky_color + (solar*smoothstep(0.,.07,sun.y)+lunar*smoothstep(0.,.07,moon.y))*smoothstep(0.,.07,y)*(1.-rain);
}
