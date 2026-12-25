shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_gl : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool has_color=false;
uniform bool has_normal=false;
uniform bool has_rough=false;
uniform int kind=0;
uniform int mapping=2;
uniform vec4 tint : source_color=vec4(1.);
uniform float metres=1.;
uniform float angle=0.;
uniform vec2 shift=vec2(0.);
uniform float blend=1.;
uniform float vertex_mix=1.;
uniform float relief=.35;
uniform float rough=.8;
uniform float wet=0.;
uniform float puddle=0.;
uniform float moss=0.;
uniform float stain=0.;
uniform float aging=0.;
uniform float damage=0.;
uniform float wear=0.;
uniform int variation=17;
uniform sampler2D zones : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D pools : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D weather_data : hint_default_black, filter_linear, repeat_disable;
uniform vec2 rainfall=vec2(0.);
uniform float surface_water=-1.;
uniform mat4 field_inverse;
uniform float extent=0.;
uniform int mode=0;
varying vec3 pos;
varying vec3 up_axis;
varying vec3 coord;
varying vec3 face;
varying vec3 dimensions;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	up_axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	dimensions=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	coord=mapping==1?VERTEX*dimensions:pos;
	face=mapping==1?NORMAL:up_axis;
}
float rand2(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(rand2(i),rand2(i+vec2(1,0)),f.x),mix(rand2(i+vec2(0,1)),rand2(i+1.),f.x),f.y);
}
void fragment(){
	vec3 n=abs(face);
	vec2 plane=n.y>max(n.x,n.z)?coord.xz:(n.x>n.z?vec2(coord.z,-coord.y):vec2(coord.x,-coord.y));
	// Unit boxes batched by the building generator carry their length in the transform.
	if(kind==1 && mapping==1){
		if(dimensions.x>max(dimensions.y,dimensions.z))plane=vec2(n.y>n.z?coord.z:coord.y,coord.x);
		else if(dimensions.z>max(dimensions.x,dimensions.y))plane=vec2(n.y>n.x?coord.x:coord.y,coord.z);
	}
	float a=radians(angle);
	vec2 uv=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(mapping==0?UV:plane)/max(.01,metres)+shift;
	vec2 seed=vec2(float(variation)*.793,float(variation)*.317);
	vec2 p=pos.xz+vec2(.41,1.)*pos.y+seed;
	float broad=cloud(p*1.6)*.64+cloud(p*5.6)*.36;
	float fine=cloud(p*28.);
	float fleck=broad*.78+fine*.22;
	vec3 local=(field_inverse*vec4(pos,1.)).xyz;
	vec2 map_uv=local.xz/max(extent,.01)+.5;
	float inside=step(.01,extent)*step(0.,min(map_uv.x,map_uv.y))*step(max(map_uv.x,map_uv.y),1.);
	vec4 z=texture(zones,map_uv)*inside;
	float water=texture(pools,map_uv).r*inside;
	if(surface_water>=0.){
		vec4 c=texture(weather_data,map_uv)*inside;
		float dip=c.a*c.g*smoothstep(.18,.86,surface_water+.5*c.r);
		z.r=min(1.,c.r+surface_water*.46+dip*.55)*c.a*c.b;
		water=dip*c.b;
	}
	float ground=1.-smoothstep(.06,.65+.28*broad,abs(local.y));
	float contact=z.b*ground;
	float moisture=max(wet,z.r*(kind==2?ground:1.));
	float pool=puddle*ground*smoothstep(.96,.999,up_axis.y)*smoothstep(.12,.66,water*(.52+.96*broad)+water*.23*fine);
	float patch=smoothstep(.34,.76,fleck);
	vec3 tex=texture(albedo,uv).rgb;
	vec2 slope=texture(normal_gl,uv).rg*2.-1.;
	float grain=texture(roughness,uv).r;
	if(kind==2 && has_color){
		float grey=dot(tex,vec3(.25,.65,.1));
		tex=mix(vec3(.52)+vec3(grey-.22)*.46,tex,smoothstep(1.-damage,1.12-damage,fleck));
	}
	if(kind==3){
		vec2 tile=uv/vec2(.29,.32)+.5;
		vec2 f=fract(tile);
		float rib=cos(TAU*f.x);
		float lip=smoothstep(0.,.09,f.y);
		tex=vec3((.84+.18*rib+.19*rand2(floor(tile)+seed))*(.63+.37*lip));
		slope=vec2(.36*sin(TAU*f.x),-.22*(1.-lip));
	}
	vec3 base=tint.rgb*mix(vec3(1.),COLOR.rgb,vertex_mix);
	if(has_color || kind==3){
		vec3 under=kind==1?vec3(.22,.15,.09):(kind==0?vec3(.3):vec3(.68));
		base*=mix(under,tex,blend);
	}
	base=mix(base,vec3(dot(base,vec3(.3,.6,.1))*.78+.11),aging*.8);
	base*=1.+wear*(patch-.5)*.58;
	base*=1.-stain*(.12+.56*patch)-.15*contact;
	float growth=moss*smoothstep(.36,.77,fleck+.19*z.g+.15*contact);
	base=mix(base,vec3(.074,.116,.032)*(.56+fine),growth);
	base*=1.-.62*moisture;
	float grazing=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO=mix(base,base*.45+vec3(.028,.055,.078),pool);
	ROUGHNESS=clamp(rough*(has_rough?.38+.78*grain:1.)+.23*wear*(patch-.5)-.53*moisture,.06,1.);
	ROUGHNESS=mix(ROUGHNESS,.065,pool);
	SPECULAR=.3+.45*pool;
	EMISSION=vec3(.15,.21,.26)*grazing*pool;
	// Derivative frame also works for generated meshes without tangents.
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec2 du=dFdx(uv),dv=dFdy(uv);
	vec3 tx=cross(dy,NORMAL),ty=cross(NORMAL,dx);
	vec3 t=tx*du.x+ty*dv.x,b=tx*du.y+ty*dv.y;
	if(has_normal || kind==3){
		float inv=inversesqrt(max(1e-14,max(dot(t,t),dot(b,b))));
		NORMAL=normalize(NORMAL+(t*slope.x-b*slope.y)*inv*relief*(1.-pool));
	}
	if(rainfall.x>.001 && up_axis.y>.92 && z.a>.2){
		vec2 g=pos.xz*3.4;
		float time=rainfall.y*3.2+rand2(floor(g));
		float k=fract(time);
		float ring=length(fract(g)-.5)-k*(.11+.22*pool);
		float hit=exp(-ring*ring*850.)*(1.-k)*z.a*step(rand2(floor(g)+floor(time)),rainfall.x);
		EMISSION+=vec3(.18,.23,.28)*hit;
	}
	if(mode>0){
		float v=mode==1?moisture:(mode==2?z.g:(mode==3?contact:(mode==4?z.a:pool)));
		ALBEDO=vec3(0.);
		SPECULAR=0.;
		EMISSION=vec3(v);
	}
}
