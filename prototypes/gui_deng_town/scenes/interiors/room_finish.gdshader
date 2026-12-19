shader_type spatial;
render_mode diffuse_burley;
// UV.x selects the finish on the combined timber mesh. Untagged props keep their paint.
uniform sampler2D wood : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lime : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float grade = 1.;
varying vec3 pos;
varying vec3 axis;

void vertex(){
	pos=VERTEX;
	axis=NORMAL;
}

void fragment(){
	vec3 n=abs(axis);
	vec2 p=n.y>max(n.x,n.z)?pos.xz:vec2(n.x>n.z?pos.z:pos.x,-pos.y);
	vec3 tint=COLOR.rgb;
	float rough=.86;
	if(UV.x>.5){
		if(abs(UV.x-2.)<.25 || UV.x>4.5){
			bool paper=UV.x>4.5;
			vec2 uv=p/(paper?1.1:2.8);
			vec3 brush=texture(lime,abs(fract(uv*.5)*2.-1.)).rgb;
			// Compatibility samples source textures in display space.
			float lime_value=OUTPUT_IS_SRGB?brush.g:sqrt(brush.g);
			float grit=clamp((lime_value-.77)*1.45,-.58,.27);
			float mottling=texture(lime,abs(fract(uv.yx*1.3+.21)*2.-1.)).g;
			if(!OUTPUT_IS_SRGB){mottling=sqrt(mottling);}
			grit+=.34*(mottling-.77);
			float h=mod(pos.y,3.);
			float moisture=(1.-smoothstep(.13,1.27,h+grit*.72))*(.39-grade*.18);
			tint*=1.+grit*(paper?.22:(grade<.5?1.16:(grade<1.5?.52:.27)));
			if(!paper){
				tint*=1.-moisture;
				float loss=1.-smoothstep(-.24,-.2,grit+(.18*h)-.11);
				tint=mix(tint,vec3(.31,.214,.145),loss*(1.-step(.5,grade))*.67);
			}
			rough=.97-grade*.065;
		}else if(UV.x>3.5){
			rough=.32;
			METALLIC=.48;
		}else{
			vec2 uv=p/vec2(.78,1.74);
			if(UV.x>2.5){uv.x+=UV.y;}
			float value=dot(texture(wood,abs(fract(uv*.5)*2.-1.)).rgb,vec3(.35,.5,.15));
			float grain=clamp((value-(OUTPUT_IS_SRGB?.285:.11))*4.,-.57,.53);
			tint*=1.+grain*(.48-grade*.13);
			rough=clamp(.93-grade*.255+grain*.12,.26,.98);
			if(UV.x>2.5){rough+=.04;}
		}
	}
	ALBEDO=tint;
	ROUGHNESS=rough;
}
