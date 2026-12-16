shader_type spatial;
render_mode cull_back, specular_disabled;

// Keep the mottling continuous across the separate pieces of the retreating thread.
varying vec3 world_point;
uniform vec3 dye : source_color = vec3(0.68, 0.045, 0.075);
uniform float breath;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = world_point;
	float grain = sin(3.2 * p.x + 1.9 * p.z + 2.1 * p.y)
		+ 0.55 * sin(5.1 * p.z - 2.7 * p.x + p.y);
	float glint = smoothstep(-0.85, 0.9, grain + 0.42 * breath);
	float near_view = 1.0 - smoothstep(4.5, 12.0, length(VERTEX));
	ALBEDO = dye;
	ROUGHNESS = 0.85;
	EMISSION = dye * (0.06 + 0.19 * glint);
	ALPHA = mix(0.16, 0.86, glint) * near_view;
}
