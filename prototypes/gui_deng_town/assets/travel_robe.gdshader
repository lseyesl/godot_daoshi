shader_type spatial;
render_mode cull_disabled;

uniform sampler2D cloth : source_color, filter_linear_mipmap;
// UV2 anchors the weave. ShenDrape owns all motion.
void fragment() {
	vec2 p = UV2;
	float streak = sin(71.0*p.x + 2.0*sin(12.0*p.y)) * sin(21.0*p.y + 37.0*p.x);
	float thread = sin(282.0*p.x + 9.0*p.y) * sin(91.0*p.y);
	float detail = 1.0 - smoothstep(0.005, 0.014, length(fwidth(p)));
	vec3 dye = max(texture(cloth, UV).rgb, vec3(0.16, 0.20, 0.22)) * COLOR.rgb;
	float worn = smoothstep(1.25, 1.52, p.y) + 0.6 * (1.0 - smoothstep(0.47, 0.53, p.y));
	dye = mix(dye, vec3(0.43, 0.46, 0.45), 0.12*worn);
	float mud = 1.0 - smoothstep(0.46, 0.59, p.y + 0.025*streak);
	ALBEDO = mix(dye, vec3(0.26, 0.215, 0.16), 0.45 * mud) * (1.0 + 0.072*streak + detail*0.045*thread);
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 3.0);
	EMISSION = vec3(0.055, 0.078, 0.091) * (0.14 + rim);
	ROUGHNESS = 0.94;
	SPECULAR = 0.13;
}
