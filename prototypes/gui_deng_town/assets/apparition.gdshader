shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform vec4 costume : source_color = vec4(0.45, 0.53, 0.52, 1.0);
uniform sampler2D costume_texture : source_color, hint_default_white, filter_linear_mipmap;
uniform vec4 spectral_tint : source_color = vec4(0.56, 0.73, 0.77, 1.0);
uniform float manifestation : hint_range(0.0, 1.0) = 0.0;
uniform float hem_erosion : hint_range(0.0, 1.0) = 0.0;
uniform float stage_floor = 0.0;
uniform float glow : hint_range(0.0, 2.0) = 0.55;
uniform float tint_mix : hint_range(0.0, 1.0) = 0.21;

varying vec3 world_point;

float grain(vec3 point) {
	return fract(sin(dot(point, vec3(12.9898, 78.233, 35.148))) * 43758.5453);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float height = max(0.0, world_point.y - stage_floor);
	float hem = mix(1.0, smoothstep(0.02, 0.43, height), hem_erosion);
	float fleck = grain(floor(world_point * 28.0 + vec3(0.0, -TIME * 2.0, 0.0)));
	if (fleck > manifestation * hem) {
		discard;
	}
	float contour = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.7);
	float patina = 0.86 + grain(floor(world_point * 46.0)) * 0.14;
	vec3 base_color = costume.rgb * COLOR.rgb * texture(costume_texture, UV).rgb;
	float value = dot(base_color, vec3(0.2126, 0.7152, 0.0722));
	vec3 surface = mix(base_color, spectral_tint.rgb * (0.21 + value * 0.51), tint_mix);
	ALBEDO = surface * patina;
	EMISSION = mix(surface, spectral_tint.rgb, 0.28) * glow * patina
		* (0.035 + value * 0.34 + contour * 0.27);
	ROUGHNESS = 0.89;
}
