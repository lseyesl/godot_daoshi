shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D grain_map : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float metres = 2.5;
uniform float base_height = 32.0;
uniform float dampness = .45;
uniform bool mineral = false;
varying vec3 world;
varying vec3 axis;
varying vec3 tint;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=MODEL_NORMAL_MATRIX*NORMAL;
	tint=COLOR.rgb;
}

void fragment(){
	vec3 n=abs(normalize(axis));
	bool top=n.y>max(n.x,n.z);
	vec2 uv=(top?world.xz:vec2(n.x>n.z?world.z:world.x,-world.y))/metres;
	vec3 stone=texture(grain_map,uv).rgb;
	float coarse=texture(grain_map,uv*.31+vec2(.37,.61)).g;
	float stain=texture(grain_map,uv*vec2(2.8,.49)).r;
	float root=1.-smoothstep(.03,.31+.7*stain,world.y-base_height);
	float wet=dampness*(root*.67+.33*smoothstep(.24,.61,coarse));
	vec3 colour=tint*(.52+stone*.82)*(.86+coarse*.26);
	if(mineral){
		colour=mix(tint,stone*vec3(.73,.82,.82),.45);
		float shelf=smoothstep(.64,.89,axis.y);
		float layer=fract((world.y+.23*world.z+coarse*.74)*1.52);
		float seam=(1.-smoothstep(.0,.17,layer))*(1.-smoothstep(.12,.46,fwidth(layer)));
		colour*=.65+.59*stain-.19*seam;
		colour=mix(colour,vec3(.19,.24,.135)*(.53+coarse),shelf*smoothstep(.28,.58,stain)*.73);
	}
	ALBEDO=colour*(1.-wet*.39);
	ROUGHNESS=clamp(.95-.38*wet-.14*stain,.43,.97);
	SPECULAR=.29;
}
