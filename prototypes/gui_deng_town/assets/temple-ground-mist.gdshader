shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 mist_color : source_color = vec4(0.31, 0.43, 0.46, 0.38);
varying vec3 world_point;

float hash_noise(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 x = fract(point);
	vec2 t = x * x * (3.0 - 2.0 * x);
	return mix(mix(hash_noise(cell), hash_noise(cell + vec2(1.0, 0.0)), t.x),
		mix(hash_noise(cell + vec2(0.0, 1.0)), hash_noise(cell + vec2(1.0)), t.x), t.y);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 drift = world_point.xz * vec2(0.53, 0.37) + TIME * vec2(-0.085, 0.052);
	float broken = noise(drift) * 0.75 + noise(drift * 1.76 + 4.9) * 0.25;
	float edge = 1.0 - smoothstep(0.29, 0.50, length((UV - 0.5) * vec2(1.0, 0.98)));
	float fade = smoothstep(0.65, 3.40, length(VERTEX));
	ALBEDO = mist_color.rgb;
	ALPHA = mist_color.a * edge * fade * smoothstep(0.19, 0.86, broken);
}
