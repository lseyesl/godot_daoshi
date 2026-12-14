shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform float daylight = 1.0;
float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec3 light=mix(vec3(.09,.15,.21),vec3(1.),daylight);
	if(UV2.y>0.5){
		// Radial turbulence and expanding foam around each impact.
		vec2 p=UV*2.-1.;
		float r=length(p);
		float n=grain(p*6.-TIME*.81)*.6+grain(p*16.+TIME)*.4;
		float wave=.5+.5*sin(r*28.-TIME*5.+n*7.);
		ALPHA=(1.-smoothstep(.34,1.,r+.34*(n-.5)))*(.45+.5*wave);
		ALBEDO=light*mix(vec3(.34,.59,.57),vec3(.96,1.,1.),n+.3*wave);
	}else{
		// V is flight time, so the falling water accelerates.
		float t=UV.y, u=UV.x, seed=UV2.x;
		float drift=grain(vec2(u*3.+seed,t*6.-TIME*1.8));
		float x=u+seed+(drift-.5)*(.04+.19*t);
		float n=grain(vec2(x*14.,t*5.-TIME*3.3));
		float fine=grain(vec2(x*61.,t*12.-TIME*7.8));
		float spray=grain(vec2(x*36.,t*52.-TIME*27.));
		float edge=min(u,1.-u);
		float froth=smoothstep(.52,1.,t);
		float air=clamp(.09+.49*n+.24*fine+.28*drift+.28*froth*spray,0.,1.);
		ALBEDO=light*mix(vec3(.10,.25,.27),vec3(.98,1.,1.),air);
		ALPHA=smoothstep(.0,.13,edge+.18*(n-.5)-.12*t*spray)*(.66+.34*fine);
	}
}
