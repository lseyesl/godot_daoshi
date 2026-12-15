shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment(){
	float h = 1.0 - UV.y;
	float t = h * 9.0 - TIME * 2.25;
	float x = UV.x - 0.5 + h * (0.15*sin(t) + 0.08*sin(1.75*t + TIME));
	float a = exp(-pow(abs(x + 0.06) / (0.035 + 0.14*h),2.0));
	float b = exp(-pow(abs(x - 0.07 + 0.055*sin(t)) / (0.022 + 0.07*h),2.0));
	ALBEDO = vec3(0.89,0.94,0.91);
	ALPHA = (0.42*a + 0.31*b) * smoothstep(0.0,0.12,h) * (1.0-smoothstep(0.26,1.0,h)) * (0.76+0.24*sin(t));
}
