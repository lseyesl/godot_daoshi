shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
#include "leaf_color.gdshaderinc"
#include "wind.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 local;
varying vec3 cluster;
void vertex(){
	local=VERTEX;
	VERTEX+=tree_wind(CUSTOM0.xyz,3.,CUSTOM0.w,MODEL_MATRIX,TIME);
	cluster=MODELVIEW_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec2 mask=texture(atlas,UV).rg;
	if(mask.r<.38){discard;}
	ALBEDO=leaf_color(local,UV2.y,COLOR.rgb)*(.61+.58*mask.g/mask.r);
	NORMAL=normalize(cluster);
	ROUGHNESS=.94;
	SPECULAR=.13;
}
