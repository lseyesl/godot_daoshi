shader_type spatial;
render_mode cull_disabled;

uniform sampler2D robe : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	// Opaque mesh. The baked color alpha selects the original sleeve UVs.
	ALBEDO = COLOR.rgb;
	if (COLOR.a > 0.5) {
		ALBEDO *= texture(robe, UV).rgb;
	}
	ROUGHNESS = 1.0;
}
