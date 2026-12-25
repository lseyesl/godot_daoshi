uniform sampler2D ink_sprig : repeat_enable, filter_linear_mipmap;
uniform vec4 shade : source_color;
uniform vec4 middle : source_color;
uniform vec4 light : source_color;
uniform int bands = 5;
uniform int species;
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
vec3 leaf_color(vec3 local, float sky, vec3 base){
	// Two oblique washes stay fixed to the branch in stereo and in wind.
	// Vertical strokes follow hanging willow leaves, flatter ones follow pine fans.
	vec2 paper=vec2(local.x+.53*local.z,-local.y+.32*local.z);
	if(species==2) paper=vec2(paper.y,-paper.x)*vec2(.84,1.32);
	if(species==0) paper.y*=1.34;
	vec3 ink=texture(ink_sprig,paper*.78).rgb;
	float under=texture(ink_sprig,vec2(local.z-.62*local.x,-local.y-.23*local.x)*.39).g;
	float dab=ink.r*.74+under*.26;
	float tone=clamp(sqrt(max(0.,sky))*.82+.52*(dab-.4)+.13*(base.g-.36),0.,1.);
	float steps=float(bands-1);
	float t=mix(tone,floor(tone*steps+.5)/steps,.6);
	vec3 palette=mix(mix(shade.rgb,middle.rgb,min(t*2.,1.)),light.rgb,max(0.,t*2.-1.));
	if(species==0) palette*=vec3(.71,.82,.94);
	if(species==2) palette*=vec3(.92,.99,1.01);
	if(species==3) palette=palette*vec3(1.45,.87,.48);
	// Cool mineral-green shadows, warm dry brush along the lit edge.
	vec3 jade=mix(vec3(.64,1.04,1.18),vec3(1.04,1.,.82),t);
	return palette*jade*(.67+.53*dab)+vec3(.094,.068,.023)*smoothstep(.64,.88,ink.r)*sky;
}
