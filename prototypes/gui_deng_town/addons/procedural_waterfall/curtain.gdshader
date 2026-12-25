shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float daylight = 1.0;
uniform float flow = .68;
uniform float mist = 1.;
float corner(vec3 q){
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	// Four corners share two columns and two rows of hash inputs.
	vec3 a=fract(i.xyx*vec3(.1031,.1030,.0973));
	vec3 b=fract((i.xyx+1.)*vec3(.1031,.1030,.0973));
	return mix(mix(corner(a),corner(vec3(b.x,a.y,b.z)),f.x),
		mix(corner(vec3(a.x,b.y,a.z)),corner(b),f.x),f.y);
}
void fragment(){
	vec3 light=mix(vec3(.35,.48,.56),vec3(1.),daylight);
	if(UV2.y>1.5){
		vec2 q=vec2(UV.x*4.+UV2.x,UV.y*2.-TIME*.84);
		float cloud=.68*grain(q)+.32*grain(q*3.2);
		// Keep the white impact core visible through the mist at the lower pavilion.
		float far_view=smoothstep(10.,32.,length(VERTEX));
		float edge=abs(UV.x*2.-1.+.13*(cloud-.5));
		ALPHA=mist*mix(.82,.34,far_view)*(1.-smoothstep(.12,.95,edge+UV.y*.48+(.48-cloud)*.65))
			*(1.-smoothstep(.05,.91,UV.y))*smoothstep(.2,.7,cloud);
		ALBEDO=light*vec3(.8,.94,1.);
	}else if(UV2.y>0.5){
		// Radial turbulence and expanding foam around each impact.
		vec2 p=UV*2.-1.;
		float r=length(p);
		float n=grain(p*6.-TIME*.81)*.6+grain(p*16.+TIME)*.4;
		float wave=.5+.5*sin(r*21.-TIME*6.+n*3.);
		float ring=smoothstep(.74,.99,wave)*smoothstep(.46,.72,r);
		ALPHA=(1.-smoothstep(.34,1.,r+.34*(n-.5)))*(.37+.28*wave+.35*n)
			+.42*ring*(1.-smoothstep(.78,1.,r));
		ALBEDO=light*mix(vec3(.34,.59,.57),vec3(.96,1.,1.),n+.3*wave);
	}else{
		// V is flight time, so the falling water accelerates.
		float t=UV.y, u=UV.x, seed=UV2.x;
		float drift=grain(vec2(u*3.+seed,t*6.-TIME*1.8));
		float x=u+seed+(drift-.5)*(.06+.21*t);
		float strand=grain(vec2(x*9.,t*2.-TIME*1.3));
		float gap=smoothstep(.14,.49,strand+.17*(1.-t));
		float n=grain(vec2(x*14.,t*5.-TIME*3.3));
		float detail=1.-smoothstep(9.,30.,length(VERTEX));
		float fine=.5, spray=.5;
		if(detail>0.){
			fine=mix(.5,grain(vec2(x*61.,t*12.-TIME*7.8)),detail);
			spray=mix(.5,grain(vec2(x*36.,t*52.-TIME*27.)),detail);
		}
		float edge=min(u,1.-u)+.18*(flow-.68);
		float froth=smoothstep(.35,.98,t);
		float air=clamp(.02+.38*n+.19*fine+.22*strand+.14*drift+.46*froth*spray,0.,1.);
		ALBEDO=light*mix(vec3(.10,.25,.27),vec3(.98,1.,1.),air);
		ALPHA=smoothstep(.0,.13,edge+.18*(n-.5)-.12*t*spray)*(.57+.43*fine)*mix(.29,1.,gap);
	}
	ALPHA=clamp(ALPHA*min(flow*1.46,1.32),0.,1.);
}
