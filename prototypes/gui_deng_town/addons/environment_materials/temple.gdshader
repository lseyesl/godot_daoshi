shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D grain_map : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform float metres = 2.5;
uniform float base_height = 32.0;
uniform float dampness = .45;
uniform bool puddle = false;
uniform float beat = -1.0;
uniform float bedding_depth = 0.;
uniform bool courtyard_soil = false;
uniform bool mineral = false;
varying vec3 world;
varying vec3 axis;
varying vec3 tint;

void vertex(){
	VERTEX.y-=bedding_depth;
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
	if(courtyard_soil){
		// Accumulated damp moss survives off the trodden central axis.
		float edge=smoothstep(1.1,4.2,abs(world.z+27.));
		float moss=smoothstep(.36,.63,coarse*.55+stain*.45+edge*.19);
		colour=mix(colour*.81,vec3(.17,.20,.12)*(.6+stone.g),moss*.66);
	}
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
	// A shallow wet patch spans the existing apron and the uneven stone courses.
	if(puddle && axis.y>.68 && world.y<32.28){
		vec2 q=world.xz-vec2(121.15,-28.9);
		float mask=1.-smoothstep(.78,1.,length(q/vec2(2.04,1.55))+.23*(coarse-.5));
		float ripple=0.;
		if(beat>=0.){
			float d=length(q+vec2(.42,1.11))-beat*1.64;
			ripple=pow(.5+.5*cos(21.*d),6.)*smoothstep(-1.,-.36,d)*(1.-smoothstep(.0,.16,d));
			ripple*=1.-smoothstep(1.4,2.5,beat);
		}
		ALBEDO=mix(ALBEDO,vec3(.083,.118,.139)+coarse*.062,mask*(.27+.24*dampness));
		ROUGHNESS=mix(ROUGHNESS,.36,mask*.74);
		EMISSION=vec3(.013,.022,.03)*mask+vec3(.45,.63,.67)*mask*ripple*.57;
	}
}
