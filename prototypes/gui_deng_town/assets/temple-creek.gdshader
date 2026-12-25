shader_type spatial;
render_mode cull_disabled;

varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// The ravine runs along the Z axis. Keep ripples continuous between bends.
	float broad = sin(world_point.z * 5.6 + world_point.x * 1.4 - TIME * 2.4);
	float cross_ripple = sin(world_point.x * 9.7 + world_point.z * 1.7 + TIME * 0.95);
	float glint = smoothstep(0.76, 1.0, broad * 0.74 + cross_ripple * 0.26);
	vec3 deep = vec3(0.055, 0.133, 0.154);
	vec3 shallow = vec3(0.123, 0.255, 0.277);
	ALBEDO = mix(deep, shallow, 0.43 + 0.18 * cross_ripple + 0.29 * glint);
	ROUGHNESS = 0.31 + 0.12 * cross_ripple;
	SPECULAR = 0.60;
	EMISSION = ALBEDO * (0.09 + glint * 0.18);
}
