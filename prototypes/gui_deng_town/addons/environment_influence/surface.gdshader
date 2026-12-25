shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D zones : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D pools : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D weather_data : hint_default_black, filter_linear, repeat_disable;
uniform vec2 rainfall = vec2(0.);
uniform float surface_water = -1.;
uniform mat4 field_inverse;
uniform float extent = 32.;
uniform int mode = 0;
uniform float metres = 2.5;
uniform vec3 tint : source_color = vec3(1.);
uniform bool paved = false;
uniform bool wall = false;
uniform float relief = 0.;
varying vec3 pos;
varying vec3 axis;

void vertex() {
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment() {
	vec3 local=(field_inverse*vec4(pos,1.)).xyz;
	vec2 uv=local.xz/extent+.5;
	float inside=step(0.,min(uv.x,uv.y))*step(max(uv.x,uv.y),1.);
	vec4 z=texture(zones,uv)*inside;
	float water=texture(pools,uv).r*inside;
	if(surface_water>=0.){
		vec4 c=texture(weather_data,uv)*inside;
		float pond=c.a*c.g*smoothstep(.18,.86,surface_water+.5*c.r);
		z.r=min(1.,c.r+surface_water*.46+pond*.55)*c.a*c.b;
		water=pond*c.b;
	}
	vec3 n=abs(axis);
	vec2 plane=n.y>max(n.x,n.z)?pos.xz:(n.x>n.z?vec2(pos.z,-pos.y):vec2(pos.x,-pos.y));
	vec2 tex=plane/metres;
	vec3 base=texture(albedo_map,tex).rgb*tint;
	if(paved) base*=COLOR.rgb;
	float broad=cloud(plane*2.3)*.63+cloud(plane*6.4)*.37;
	float fleck=cloud(plane*26.);
	float ground=1.-smoothstep(.05,.68+.39*broad,abs(local.y));
	float contact=z.b*ground;
	float wet=z.r*(wall?ground:1.)*(.64+.36*broad);
	float moss=smoothstep(.55,.89,broad*.48+fleck*.25+z.g*.59+contact*.25)*z.g*ground;
	float dip=water*ground*smoothstep(.96,.999,axis.y);
	float pool=smoothstep(.34,.49,dip*(.44+.88*broad)+.16*fleck);
	float drip=cloud(plane*vec2(9.,.85)+3.);
	base*=1.-contact*(.21+.38*drip);
	base*=1.-wet*.40;
	base=mix(base,vec3(.073,.105,.038)*(.65+fleck*.54),moss*.8);
	float grazing=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	base=mix(base,base*.46+vec3(.035,.061,.077),pool*.83);
	EMISSION=vec3(.11,.16,.19)*grazing*pool;
	ALBEDO=base;
	ROUGHNESS=mix(.9-.55*wet,.082,pool);
	SPECULAR=.32+.36*pool;
	if(relief>0.0 && n.y>.7) {
		vec2 slope=texture(grain_map,tex).rg*2.-1.;
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(slope.x,0.,-slope.y,0.)).xyz*relief*(1.-pool));
	}
	// Brief bright stone impacts broaden into rings only in standing water.
	if(rainfall.x>.001 && axis.y>.92 && z.a>.25 && -VERTEX.z<12.) {
		vec2 grid=pos.xz*2.75;
		vec2 cell=floor(grid);
		float t=rainfall.y*3.25+hash(cell);
		vec2 id=cell+floor(t)*vec2(.37,2.18);
		vec2 d=fract(grid)-.3-.4*vec2(hash(id),hash(id+8.31));
		float age=fract(t);
		float radius=length(d)-age*mix(.105,.32,pool);
		float hit=step(hash(id-6.7),rainfall.x)*z.a*(1.-age)*(1.-smoothstep(6.,12.,-VERTEX.z));
		float line=exp(-radius*radius*940.)*hit;
		EMISSION+=vec3(.22,.27,.3)*line;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(d.x,0.,d.y)*line);
	}
	if(mode>0) {
		float v=mode==1?z.r:(mode==2?z.g:(mode==3?contact:(mode==4?z.a:pool)));
		ALBEDO=vec3(0.);
		SPECULAR=0.;
		EMISSION=vec3(v);
	}
}
