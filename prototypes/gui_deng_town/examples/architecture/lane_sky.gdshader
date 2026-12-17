shader_type sky;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform bool night = false;

// A continuous layer of low stratus. No solar disc or hard horizon line.
void sky() {
	float elevation = max(EYEDIR.y,0.);
	vec2 p = EYEDIR.xz / (.24 + elevation) * vec2(.13,.084);
	float bank = texture(clouds,p).r * .71 + texture(clouds,p*2.7).r * .29;
	float breaks = smoothstep(.24,.76,bank);
	vec3 low = night ? vec3(.108,.146,.186) : vec3(.606,.634,.63);
	vec3 high = night ? vec3(.034,.053,.084) : vec3(.344,.393,.41);
	vec3 base = mix(low,high,smoothstep(.11,.85,elevation));
	COLOR = base * (1. + (breaks-.5)*.25*smoothstep(.0,.29,elevation));
}
