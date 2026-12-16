shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D pigment : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.);
uniform float metres = 2.;
uniform float strength : hint_range(0.,1.) = .9;
uniform float roughness : hint_range(0.,1.) = .8;
uniform bool vertex_tint = false;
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
		float h=value*.011;
		vec3 dx=dFdx(world),dy=dFdy(world);
		vec3 a=cross(dy,axis),b=cross(axis,dx);
		float det=dot(dx,a);
		vec3 gradient=sign(det)*(dFdx(h)*a+dFdy(h)*b);
		NORMAL=normalize(mat3(VIEW_MATRIX)*(max(abs(det),.000001)*axis-gradient));
	}
}
