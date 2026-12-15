shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
uniform float clock_s;
uniform vec2 wind;
uniform vec2 drift;
uniform float strength;
uniform float extent;
uniform mat4 field_inverse;
uniform sampler2D shelter : hint_default_white, filter_linear, repeat_disable;
varying float opacity;

void vertex(){
	// A wrapping world-space volume. Camera motion only recycles distant streaks.
	vec3 size=vec3(28.,18.,28.);
	vec3 velocity=vec3(wind.x,-mix(9.,15.,INSTANCE_CUSTOM.w),wind.y);
	vec3 offset=mod(INSTANCE_CUSTOM.xyz*size+vec3(drift.x,velocity.y*clock_s,drift.y)-CAMERA_POSITION_WORLD+size*.5,size)-size*.5;
	vec3 centre=CAMERA_POSITION_WORLD+offset;
	float distance_m=length(offset);
	float open=1.;
	if(extent>0.){
		vec2 uv=(field_inverse*vec4(centre,1.)).xz/extent+.5;
		if(min(uv.x,uv.y)>=0. && max(uv.x,uv.y)<=1.){
			open=smoothstep(.25,.85,textureLod(shelter,uv,0.).a);
		}
	}
	opacity=open*strength*smoothstep(.85,2.8,distance_m)*(1.-smoothstep(9.,14.,distance_m));
	opacity*=1.-smoothstep(7.,9.,abs(offset.y));
	vec3 side=normalize(cross(normalize(velocity),INV_VIEW_MATRIX[2].xyz)+vec3(.00001));
	VERTEX=centre+side*(UV.x-.5)*(.009+.0012*distance_m)+velocity*(UV.y-.5)*.020;
}
void fragment(){
	float profile=max(0.,1.-abs(UV.x*2.-1.));
	ALBEDO=vec3(.65,.78,.86);
	ALPHA=opacity*profile*(.15+.46*UV.y);
}
