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
float corner(vec3 q){
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	vec3 a=fract(i.xyx*vec3(.1031,.1030,.0973));
	vec3 b=fract((i.xyx+1.)*vec3(.1031,.1030,.0973));
	return mix(mix(corner(a),corner(vec3(b.x,a.y,b.z)),f.x),
		mix(corner(vec3(a.x,b.y,a.z)),corner(b),f.x),f.y);
}
void vertex(){
	eye_local=inverse(MODELVIEW_MATRIX)[3].xyz;
	face_local=VERTEX;
}
void fragment(){
	// Parametrize in metres. Exit faces also cover a camera inside the bank.
	float view_len=length(VERTEX);
	vec3 ray=(face_local-eye_local)/max(view_len,.001);
	float a=dot(ray,ray);
	float b=dot(eye_local,ray);
	float disc=b*b-a*(dot(eye_local,eye_local)-1.);
	if(disc<=0.)discard;
	float root=sqrt(disc);
	float lo=max(near_limit,(-b-root)/a);
	float hi=(-b+root)/a;
	if(hi<=lo || lo>=far_limit)discard;
	float z=textureLod(scene_depth,SCREEN_UV,0.).r;
	vec3 clip=vec3(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,z));
	vec4 stop=INV_PROJECTION_MATRIX*vec4(clip,1.);
	hi=min(hi,length(stop.xyz)/max(abs(stop.w),.00001));
	if(hi<=lo)discard;
	// Project the ray once. Noise coordinates are affine in distance t.
	vec3 step_world=mat3(INV_VIEW_MATRIX)*(VERTEX/view_len);
	vec2 slope=vec2(.32,.16);
	vec2 origin_uv=(CAMERA_POSITION_WORLD.xz-offset_m+CAMERA_POSITION_WORLD.y*slope)/shape.x+shape.z;
	vec2 delta_uv=(step_world.xz+step_world.y*slope)/shape.x;
	float mass=0.;
	int count=detail==0?2:5;
	for(int i=0;i<count;i++){
		float t=mix(lo,hi,(float(i)+.5)/float(count));
		vec3 p=eye_local+t*ray;
		vec2 uv=origin_uv+delta_uv*t;
		float n=field(uv);
		if(detail>0)n=mix(n,field(uv*2.7+9.),.28);
		float envelope=1.-smoothstep(1.-edge,1.,dot(p,p));
		mass+=envelope*mix(1.,smoothstep(.17,.81,n)*1.45,shape.y)*smoothstep(near_limit,near_limit+2.4,t);
	}
	float fade=1.-smoothstep(far_limit*.7,far_limit,lo);
	ALBEDO=fog_tint.rgb;
	ALPHA=min(.72,1.-exp(-mass*(hi-lo)*strength/float(count)))*fade;
}
