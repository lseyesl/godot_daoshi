shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
uniform vec4 shade : source_color;
uniform vec4 middle : source_color;
uniform vec4 light : source_color;
uniform int bands = 5;
uniform int species;
varying vec3 local;
varying vec3 crown_normal;

float hash3(vec3 p){
	p=fract(p*.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise3(vec3 p){
	vec3 k=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	vec3 x=vec3(1,0,0),y=x.zxy,z=x.yzx;
	return mix(mix(mix(hash3(k),hash3(k+x),f.x),mix(hash3(k+y),hash3(k+y+x),f.x),f.y),
		mix(mix(hash3(k+z),hash3(k+z+x),f.x),mix(hash3(k+y+z),hash3(k+y+z+x),f.x),f.y),f.z);
}
void vertex(){
	local=VERTEX;
	crown_normal=MODELVIEW_NORMAL_MATRIX*vec3(UV.x,.42+UV2.y,UV.y);
}
void fragment(){
	float sky=UV2.y;
	vec3 base=COLOR.rgb;
	ROUGHNESS=.94;
	SPECULAR=.13;
	if(UV2.x>1.5){
		vec3 p=local;
		p.y+=p.x*.37+p.z*.19;
		float dab=noise3(p*(species==2?vec3(13.,3.,9.):vec3(5.,14.,6.)));
		float tone=clamp(sqrt(sky)*.86+.18*(dab-.5)+.14*(base.g-.36),0.,1.);
		float steps=float(bands-1);
		float t=mix(tone,floor(tone*steps+.5)/steps,.6);
		vec3 palette=mix(mix(shade.rgb,middle.rgb,min(t*2.,1.)),light.rgb,max(0.,t*2.-1.));
		if(species==0) palette*=vec3(.71,.82,.94);
		if(species==2) palette*=vec3(.92,.99,1.01);
		if(species==3) palette=palette*vec3(1.45,.87,.48);
		ALBEDO=palette*(.64+.15*dab+.11*base.g);
		NORMAL=normalize(mix(normalize(crown_normal),NORMAL,.13));
	}else{
		ALBEDO=base;
	}
}
