shader_type spatial;
render_mode cull_disabled;
#include "ground.gdshaderinc"
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 n=mat3(INV_VIEW_MATRIX)*NORMAL;
	if(n.y<0.) n=-n;
	vec3 tint=COLOR.rgb;
	float rough=.96;
	town_ground(world,CAMERA_POSITION_WORLD,n,tint,rough);
	ALBEDO=tint;
	ROUGHNESS=rough;
	NORMAL=mat3(VIEW_MATRIX)*n;
}
