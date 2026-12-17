shader_type spatial;
render_mode cull_disabled;
uniform sampler2D brush : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float repeat_per_metre = 4.0;
uniform float strength : hint_range(0,1) = 0.85;
uniform vec3 pigment : source_color = vec3(.38,.41,.5);
uniform float gloss = .17;

void fragment() {
	vec3 base = COLOR.rgb;
	vec3 ink = texture(brush, UV * repeat_per_metre).rgb;
	float value = max(max(base.r,base.g),base.b);
	// Preserve dark pupils, white eye glints and bright gold irises.
	float mask = smoothstep(.04,.12,value)*(1.0-smoothstep(.72,.96,value));
	float light = smoothstep(.52,.96,ink.r);
	float stain = 1.0-smoothstep(.12,.51,ink.r);
	vec3 wash = mix(base, pigment, .16 + .29*light);
	wash *= 1.0 + .32*light - .49*stain;
	wash += vec3(.14,.081,.022)*max(0.0,ink.r-ink.b);
	ALBEDO = mix(base,wash,mask*strength);
	ROUGHNESS = 1.0-gloss;
	SPECULAR = .26;
}
