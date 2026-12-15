shader_type sky;
render_mode use_debanding;
uniform vec3 horizon : source_color;
uniform vec3 zenith : source_color;
uniform vec3 sun;
uniform vec3 moon;
uniform float rain;
uniform int quality=0;
uniform vec2 low_profile;
uniform vec2 high_profile;
uniform vec2 drift_low;
uniform vec2 drift_high;
uniform vec4 cloud_color : source_color;
uniform float softness;
uniform float cloud_amount;
uniform float cloud_density;
uniform float seed;
uniform vec4 stars;
uniform float twinkle;
uniform float star_seed;
uniform float twilight;
float hash2(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),f.x),f.y);
}
float layer(vec2 p,float cover){
	float a=noise2(p)*.57+noise2(p*2.17+8.)*.29+noise2(p*4.6)*.14;
	float edge=mix(softness,.27,rain);
	return smoothstep(-edge,edge,a+cover*1.52-1.26);
}
float starfield(vec3 d,float m){
	vec2 p=d.xz/(1.+abs(d.y))*94.+star_seed;
	vec2 i=floor(p);
	float id=hash2(i);
	vec2 center=.19+.62*vec2(hash2(i+65.),hash2(i-13.));
	float dist=length(fract(p)-center);
	float radius=stars.z*(.055+.074*hash2(i+16.));
	float light=1.-smoothstep(max(.0,radius-.064),radius+.072,dist);
	float flicker=1.+.085*sin(twinkle*(.7+id)+id*71.)*step(.001,twinkle);
	return step(id,stars.x)*stars.y*stars.w*light*flicker*smoothstep(.04,.21,m)*smoothstep(.045,.34,d.y);
}
uniform bool hybrid=false;
uniform vec4 weights;
uniform float map_gain;
uniform float cap;
uniform sampler2D pano0 : repeat_enable, filter_linear;
uniform sampler2D pano1 : repeat_enable, filter_linear;
uniform sampler2D pano2 : repeat_enable, filter_linear;
uniform sampler2D pano3 : repeat_enable, filter_linear;
uniform vec3 tune0;
uniform vec3 tune1;
uniform vec3 tune2;
uniform vec3 tune3;
uniform vec4 lunar_settings;
uniform sampler2D face_texture : filter_linear, repeat_disable;
uniform bool textured;
uniform float flash;
vec3 panorama(sampler2D src,vec2 p,vec3 tune,vec3 base){
	vec3 rgb=texture(src,vec2(p.x+tune.x,clamp(p.y,.001,.999))).rgb*tune.y;
	return mix(base,min(rgb,vec3(cap)),tune.z);
}
vec3 lunar_body(vec3 d,float m){
	float r=lunar_settings.x;
	vec3 right=normalize(cross(moon,vec3(0,1,0)));
	vec2 xy=vec2(dot(d,right),dot(d,cross(right,moon)))/r;
	float phase=TAU*lunar_settings.w;
	float z=sqrt(max(0.,1.-dot(xy,xy)));
	float side=xy.x*sin(phase)-z*cos(phase);
	float lit=smoothstep(-.055,.055,side)*(1.-smoothstep(.91,1.,m/r));
	float grain=.64+.28*noise2(xy*3.+17.)+.13*noise2(xy*9.);
	if(textured)grain=texture(face_texture,.5+xy*vec2(.5,-.5)).r;
	float halo=.095*exp(-m*10.)*lunar_settings.z*(.5-.5*cos(phase));
	return vec3(.74,.84,.95)*lunar_settings.y*(grain*lit+halo);
}
void sky() {
	float y = max(0.,EYEDIR.y);
	vec3 sky_color = mix(horizon,zenith,smoothstep(0.,.82,y));
	float s = distance(EYEDIR,sun);
	float m = distance(EYEDIR,moon);
	vec3 solar = vec3(1.,.68,.37)*(.42*exp(-s*8.)+3.*(1.-smoothstep(.018,.022,s)));
	vec3 lunar = vec3(.49,.66,.82)*(.055*exp(-m*13.)+.64*(1.-smoothstep(.023,.026,m)));
	COLOR = sky_color + (solar*smoothstep(0.,.07,sun.y)+lunar*smoothstep(0.,.07,moon.y))*smoothstep(0.,.07,y)*(1.-rain);
	if(quality>0){
		vec3 d=EYEDIR;
		vec2 uv=d.xz/(.35+y);
		float cover=mix(cloud_amount,.99,rain);
		float soft=0.;
		float thick=0.;
		if(cover>0.){
			thick=layer(uv*low_profile.x+seed-drift_low,cover)*low_profile.y;
			if(quality>1){
				soft=layer(uv*high_profile.x*vec2(.61,1.)-seed-drift_high,cover+.06)*high_profile.y;
			}
		}
		float mask=clamp((thick+soft*(1.-thick))*cloud_density,0.,1.)*smoothstep(.007,.09,y);
		lunar=lunar_body(d,m);
		vec3 bodies=(solar*smoothstep(0.,.07,sun.y)+lunar*smoothstep(0.,.07,moon.y))*smoothstep(.0,.07,y);
		if(stars.w>.001)bodies+=vec3(.81,.89,1.)*starfield(d,m)*smoothstep(.0,.48,stars.w)*(1.-.87*twilight);
		vec3 mist=mix(horizon,zenith,.23);
		vec3 lit=mix(mist,cloud_color.rgb, .47*(1.-.94*stars.w));
		lit=mix(lit,vec3(.84,.42,.22),twilight*(.09+.46*exp(-s*1.75))*(1.-rain));
		// Full overcast still needs a moving underside, independent of opacity.
		if(rain>.0){
			vec2 flow=uv*low_profile.x+seed-drift_low;
			float folds=noise2(flow)*.62+noise2(flow*2.17+8.)*.38;
			vec3 storm=mix(vec3(.075,.105,.16),vec3(.36,.414,.456),smoothstep(.21,.82,folds));
			storm*=1.-.69*stars.w;
			lit=mix(lit,storm,rain);
		}
		lit*=1.22-.29*thick+.12*soft+.32*(noise2(uv*low_profile.x+seed-drift_low)-.5);
		COLOR=mix(sky_color,lit,mask)+bodies*(1.-mask)*(1.-rain);
		COLOR+=flash*vec3(.52,.65,.86)*(.25+mask*.65);
		if(hybrid && (AT_CUBEMAP_PASS || weights.w>0.)){
			vec2 p=vec2(atan(d.x,d.z)/TAU+.5,acos(clamp(d.y,-1.,1.))/PI);
			vec3 base=pow(max(sky_color,vec3(0.)),vec3(2.2));
			vec3 hdr=mix(panorama(pano0,p,tune0,base),panorama(pano1,p,tune1,base),weights.x);
			if(weights.y>0.)hdr=mix(hdr,panorama(pano2,p,tune2,base),weights.y);
			if(weights.z>0.)hdr=mix(hdr,panorama(pano3,p,tune3,base),weights.z);
			vec3 radiance=pow(max(hdr*map_gain,vec3(0.)),vec3(1./2.2));
			COLOR=AT_CUBEMAP_PASS?radiance:mix(COLOR,radiance,weights.w*(1.-mask)*smoothstep(.0,.3,y));
		}
	}
}
