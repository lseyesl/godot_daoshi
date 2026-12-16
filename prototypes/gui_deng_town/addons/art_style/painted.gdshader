shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D pigment : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.);
uniform float metres = 2.;
uniform float strength : hint_range(0.,1.) = .9;
uniform float roughness : hint_range(0.,1.) = .8;
uniform bool vertex_tint = false;
uniform sampler2D flecks : source_color, repeat_enable, filter_linear_mipmap;
uniform bool mineral = false;
uniform float wetness : hint_range(0.,1.) = 0.;
uniform bool paving = false;
uniform bool timber = false;
varying vec3 world;
varying vec3 axis;
varying vec3 paint;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	paint=COLOR.rgb;
}

void fragment(){
	vec3 n=abs(axis);
	vec2 plane=n.y>max(n.x,n.z)?world.xz:vec2(n.x>n.z?world.z:world.x,-world.y);
	vec2 uv=plane/metres;
	// Mirror alternate repeats to join non-periodic brush strokes.
	vec3 brush=texture(pigment,abs(fract(uv*.5)*2.-1.)).rgb;
	vec3 wash=texture(pigment,abs(fract(uv.yx*.177+.27)*2.-1.)).rgb;
	float value=dot(brush,vec3(.35,.5,.15));
	vec3 color=mix(vec3(.52),brush,strength)*tint.rgb;
	if(timber){
		color=mix(brush,vec3(value),.46)*tint.rgb;
		if(vertex_tint){
			float grain=mix(.25,1.,smoothstep(.015,.065,paint.r-paint.b));
			color=paint*mix(1.,clamp(value*3.65,.47,1.8),strength*grain);
			color*=mix(vec3(1.),vec3(1.32,1.04,.91),smoothstep(.06,.16,paint.r-paint.g));
		}
	}
	if(paving && vertex_tint){color*=.49+.6*paint.r;}
	ALBEDO=color*(.82+.4*wash.g);
	ROUGHNESS=clamp(roughness+(wash.g-.4)*.42,.15,1.);
	if(paving){
		// Recesses stay darker and collect the sky reflection first.
		float basin=1.-smoothstep(.14,.55,value*.71+wash.r*.29);
		float pool=smoothstep(.25,.86,wetness*(.32+basin));
		ROUGHNESS=mix(ROUGHNESS,.18,pool*.76);
		ALBEDO*=1.-wetness*(.09+.19*basin);
		float h=value*.011*(1.-.72*pool);
		vec3 dx=dFdx(world),dy=dFdy(world);
		vec3 a=cross(dy,axis),b=cross(axis,dx);
		float det=dot(dx,a);
		vec3 gradient=sign(det)*(dFdx(h)*a+dFdy(h)*b);
		NORMAL=normalize(mat3(VIEW_MATRIX)*(max(abs(det),.000001)*axis-gradient));
	}

	if(mineral){
		vec2 strata=vec2(world.x*.31+world.z*.24,world.y*1.9+world.x*.32+wash.r*.4);
		vec3 ridge=texture(flecks,abs(2.*fract(strata*.27)-1.)).rgb;
		float broken=smoothstep(.28,.54,ridge.r*.68+brush.g*.32);
		float cap=smoothstep(.22,.82,axis.y+.84*(wash.g-.56)+.34*(broken-.5));
		float gray=dot(paint,vec3(.3,.55,.15));
		vec3 base=mix(vec3(gray),paint,.42);
		vec3 slab=mix(vec3(.59,.66,.71),vec3(1.04,1.03,.98),broken);
		ALBEDO=base*slab*mix(vec3(1.),vec3(.98,1.03,.78),cap*broken);
		ALBEDO*=.70+.52*brush.r;
	}
}
