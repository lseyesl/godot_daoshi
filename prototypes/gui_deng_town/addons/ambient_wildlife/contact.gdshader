shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
	float falloff = max(0.,1.-length(UV*2.-1.));
	ALBEDO=vec3(.009,.006,.005);
	ALPHA=.55*falloff;
}
