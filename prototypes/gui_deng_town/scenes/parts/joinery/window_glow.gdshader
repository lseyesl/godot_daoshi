shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float dusk=0.;
uniform float pulse=1.;
void fragment(){
	// A low flame behind the paper. The opaque lattice still occludes this plane.
	vec2 q=(UV-vec2(.62,.66))*vec2(1.05,.81);
	float pool=1.-smoothstep(.04,.69,length(q));
	float grain=fract(sin(dot(floor(UV*vec2(95.,120.)),vec2(23.17,85.153)))*1942.39);
	ALBEDO=mix(vec3(.18,.094,.046),vec3(.79,.393,.128),pool)*pulse;
	ALPHA=dusk*(.21+.55*pool)*(.95+.05*grain);
}
