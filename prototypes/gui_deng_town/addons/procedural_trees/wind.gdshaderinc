// All parts use the same continuous bend at their junctions. Card roots
// sample the same displacement as the exact leaf vertex that owns them.
uniform float wind_strength : hint_range(0.,2.) = 0.;
uniform float wind_clock = -1.;
uniform vec2 wind_direction = vec2(.89,.46);
vec3 tree_wind(vec3 point, float part, float lever, mat4 model, float time){
	if(wind_strength<=0.) return vec3(0.);
	float t=wind_clock<0.?time:wind_clock;
	vec3 world=(model*vec4(point,1.)).xyz;
	vec2 d=wind_direction/max(length(wind_direction),.001);
	float phase=dot(world.xz,d)*.41;
	float gust=.73+.27*sin(t*1.13-phase);
	float height=smoothstep(.25,6.,point.y);
	float outer=smoothstep(.35,2.8,length(point.xz))*smoothstep(.15,1.6,point.y);
	float trunk=.06*height*height*sin(t*1.38-phase*.35);
	float branch=outer*.085*sin(t*2.35-phase-point.y*.36);
	float leaf=0.;
	if(part>1.5){
		float lag=species==2?(6.-point.y)*.79:0.;
		float wave=sin(t*3.3-phase-lag);
		leaf=smoothstep(.05,1.,point.y)*((species==2?.13:.038)*wave+.044*lever*sin(t*9.+phase*5.+lag));
	}
	vec3 local_dir=normalize(transpose(mat3(model))*vec3(d.x,0.,d.y)+vec3(.000001));
	return local_dir*(trunk+branch+leaf)*gust*wind_strength*min(1.,length(wind_direction)*100.);
}
