shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D strokes : repeat_enable, filter_linear;
uniform float amount : hint_range(0.,1.) = .75;

void fragment(){
	// Short directional dabs. Reject samples across silhouettes and fine highlights.
	vec2 uv=SCREEN_UV;
	vec2 tex=uv/SCREEN_PIXEL_SIZE/650.;
	float grain=texture(strokes,tex).r-.77;
	float tooth=texture(strokes,tex*1.89+vec2(.2,.6)).g-.65;
	vec2 step_uv=SCREEN_PIXEL_SIZE*vec2(1.5,-1.+grain*4.);
	vec3 base=texture(screen,uv).rgb;
	vec3 sum=base;
	float weight=1.;
	for(int i=-2;i<=2;i++){
		if(i==0) continue;
		vec3 d=texture(screen,uv+step_uv*(float(i)+tooth)).rgb;
		float w=1.-smoothstep(.06,.22,length(d-base));
		sum+=d*w;
		weight+=w;
	}
	vec3 paint=sum/weight;
	paint*=1.+.29*grain+.18*tooth;
	paint=mix(paint, floor(paint*32.+.5)/32.,.25);
	COLOR=vec4(mix(base,paint,amount),1.);
}
