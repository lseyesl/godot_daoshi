shader_type spatial;
render_mode unshaded, fog_disabled, cull_front, shadows_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 fog_tint : source_color;
uniform float strength;
uniform float edge;
uniform float near_limit;
uniform float far_limit;
uniform vec3 shape;
uniform vec2 offset_m;
uniform int detail;
varying vec3 eye_local;
varying vec3 face_local;
float hash2(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),f.x),f.y);
}
void vertex(){
	eye_local=inverse(MODELVIEW_MATRIX)[3].xyz;
	face_local=VERTEX;
}
void fragment(){
	// Parametrize in metres. Exit faces also cover a camera inside the bank.
	vec3 ray=(face_local-eye_local)/max(length(VERTEX),.001);
	float a=dot(ray,ray);
	float b=dot(eye_local,ray);
	float disc=b*b-a*(dot(eye_local,eye_local)-1.);
	if(disc<=0.)discard;
	float lo=max(near_limit,(-b-sqrt(disc))/a);
	float hi=(-b+sqrt(disc))/a;
	if(hi<=lo || lo>=far_limit)discard;
	float z=textureLod(scene_depth,SCREEN_UV,0.).r;
	vec3 clip=vec3(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,z));
	vec4 stop=INV_PROJECTION_MATRIX*vec4(clip,1.);
	hi=min(hi,length(stop.xyz)/max(abs(stop.w),.00001));
	if(hi<=lo)discard;
	vec3 dir=normalize(VERTEX);
	vec3 step_world=mat3(INV_VIEW_MATRIX)*dir;
	float mass=0.;
	int count=detail==0?2:5;
	for(int i=0;i<5;i++){
		if(i>=count)break;
		float t=mix(lo,hi,(float(i)+.5)/float(count));
		vec3 p=eye_local+t*ray;
		vec3 world=CAMERA_POSITION_WORLD+step_world*t;
		vec2 uv=(world.xz-offset_m+world.y*vec2(.32,.16))/shape.x+shape.z;
		float n=field(uv);
		if(detail>0)n=mix(n,field(uv*2.7+9.),.28);
		float envelope=1.-smoothstep(1.-edge,1.,dot(p,p));
		mass+=envelope*mix(1.,smoothstep(.17,.81,n)*1.45,shape.y)*smoothstep(near_limit,near_limit+2.4,t);
	}
	float fade=1.-smoothstep(far_limit*.7,far_limit,lo);
	ALBEDO=fog_tint.rgb;
	ALPHA=min(.72,1.-exp(-mass*(hi-lo)*strength/float(count)))*fade;
}
