shader_type spatial;
render_mode unshaded;
uniform float daylight = 1.;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float stripe=floor(world.z*10.);
	float n=fract(sin(stripe*17.717)*4373.53);
	float flow=fract(world.y*.14+TIME*(.62+n*.27)+n);
	float foam=smoothstep(.68,.98,flow)*smoothstep(.08,.22,1.-flow);
	ALBEDO=mix(vec3(.10,.15,.20),vec3(1.),daylight)*mix(vec3(.24,.49,.52),vec3(.85,.97,1.),.18+.48*n+foam);
}
