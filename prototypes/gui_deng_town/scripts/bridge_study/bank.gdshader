shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D paper : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying float slope;
void vertex(){
	p = VERTEX;
	slope = NORMAL.y;
}
void fragment(){
	vec2 uv = vec2(p.x + p.z*.73, p.y*2.3 + p.z*.36);
	float grain = texture(paper,uv*.45).r;
	float wash = texture(paper,uv*.17 + grain*.04).g;
	float moss = smoothstep(.89,1.26,slope*.8 + grain*.55 + wash*.34);
	vec3 pigment = mix(COLOR.rgb,vec3(.31,.43,.16),moss);
	ALBEDO = pigment*(.31 + .72*wash + .46*grain + .20*smoothstep(.45,.6,grain))*mix(.52,1.,smoothstep(-.83,-.37,p.y+grain*.1));
	ROUGHNESS=.91;
	SPECULAR=.12;
}
