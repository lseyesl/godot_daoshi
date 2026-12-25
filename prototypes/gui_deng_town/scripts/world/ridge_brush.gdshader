shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
varying vec3 up;
void vertex(){
	up=MODELVIEW_NORMAL_MATRIX*vec3(0.,1.,0.);
}
void fragment(){
	ROUGHNESS=.98;
	SPECULAR=.05;
	ALBEDO=COLOR.rgb*vec3(.68,.7,.75);
	if(UV2.x>3.5){
		vec2 wash=texture(atlas,UV).rg;
		if(wash.r<.29){discard;}
		float lightness=smoothstep(.29,.94,wash.g/wash.r);
		ALBEDO=mix(vec3(.043,.092,.09),vec3(.213,.31,.206),lightness)*(.76+COLOR.g);
		NORMAL=normalize(up);
	}
}
