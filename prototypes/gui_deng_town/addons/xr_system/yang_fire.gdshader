shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D glyph : source_color, filter_linear_mipmap, repeat_disable;
uniform int lit = 3;
uniform int lent = 0;

void vertex() {
	// Both eyes share one wrist anchor and orientation. Keep world occlusion.
	vec3 wrist = MODEL_MATRIX[3].xyz;
	vec3 eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec3 to_eye = eye - wrist;
	float d = max(length(to_eye), 0.001);
	vec3 anchor = wrist + to_eye * min(0.25, 0.046 / d);
	vec3 world = anchor + mat3(MAIN_CAM_INV_VIEW_MATRIX) * VERTEX;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	float x = UV.x * 3.0;
	int column = int(floor(x));
	// Match the desktop lamps: the last remaining flame is in the middle.
	int slot = column == 1 ? 0 : (column == 2 ? 1 : 2);
	bool warm = slot < lit;
	bool borrowed = !warm && slot < lit + lent;
	vec2 p = vec2(fract(x), UV.y);
	float tip = clamp((0.72 - p.y) * 1.45, 0.0, 1.0);
	p.x += tip * 0.065 * sin(TIME * (lit == 1 ? 6.0 : 3.2) + 2.0 * float(column));
	vec4 ink = textureGrad(glyph, p, dFdx(UV)*vec2(3.0,1.0), dFdy(UV)*vec2(3.0,1.0));
	vec3 color = ink.rgb;
	if (p.y < 0.745) {
		if (borrowed) {
			color = color.brg * vec3(0.64, 0.87, 1.0);
		} else if (!warm) {
			ink.a = 0.0;
		}
	}
	ALBEDO = color;
	ALPHA = ink.a;
}
