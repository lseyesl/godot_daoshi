shader_type spatial;
render_mode diffuse_burley;
// UV.x selects the finish on the combined timber mesh. Untagged props keep their paint.
uniform sampler2D wood : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lime : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float grade = 1.;
varying vec3 pos;
varying vec3 axis;

uniform int history=0;
uniform float half_width;
uniform float depth;
// Room-space masks stay fixed across camera motion and streaming.
float stain(vec2 delta,vec2 radius,float grit){
	return 1.-smoothstep(.68,1.,length(delta/radius)+grit*.6);
}

vec3 wall_history(vec3 color,float grit,float h){
	vec2 wall=vec2(pos.x,h);
	if(history==1){
		// Two campaigns of lime repairs, trowelled over the damage by the basin.
		float first=0.;
		vec2 patch_uv=vec2(pos.x+pos.z,h);
		float edge_noise=texture(lime,patch_uv*vec2(.82,1.63)).g;
		grit+=.41*(edge_noise-.73);
		float recent=0.;
		if(pos.y>3. && pos.z<.23){
			first=stain(wall-vec2(-.38,.51),vec2(1.25,.42),grit);
			recent=max(stain(wall-vec2(.23,.58),vec2(.58,.20),grit),
				stain(wall-vec2(-.10,.48),vec2(.41,.19),grit));
			recent=max(recent,stain(wall-vec2(.44,.69),vec2(.48,.135),grit));
		}else if(pos.x< -half_width+.23){
			first=stain(vec2(pos.z,h)-vec2(1.38,1.19),vec2(1.1,.91),grit);
			recent=stain(vec2(pos.z,h)-vec2(1.46,1.04),vec2(.73,.54),grit);
		}
		color=mix(color,vec3(.58,.505,.39)*(1.+grit*.59),smoothstep(.08,.38,first));
		color=mix(color,vec3(.713,.646,.525)*(1.+grit*.43),smoothstep(.14,.54,recent));
	}else if(history==2){
		// Heat above the flue. The old shelf protected a lighter strip of plaster.
		if(pos.z<.23){
			float smoke=stain(wall-vec2(-half_width+.62,2.52),vec2(1.12,1.55),grit);
			color*=1.-smoke*vec3(.51,.56,.61);
		}else if(pos.z>depth-.23){
			float shadow=1.-smoothstep(-.01,.025,max(abs(pos.x-.08)-.65,abs(h-1.66)-.164)+grit*.04);
			color*=vec3(1.,.92,.82)*(1.+shadow*.21);
			color*=1.-.21*stain(wall-vec2(-.53,1.06),vec2(.86,.47),grit);
		}
	}else if(history==3 && pos.y>3. && (pos.z<.23 || pos.x< -half_width+.23)){
		// A roof leak on the cabinet side. Its narrow tails run down under the beam.
		float u=pos.z<.23?pos.x+.23:pos.z-.59;
		float d=abs(u);
		float bleed=texture(lime,vec2(u*1.43,h*.16)).g;
		float edge=.19+.42*(.85-bleed)+.14*grit;
		edge+=.36*(1.-smoothstep(.001,.055,abs(u-.281)));
		edge+=.22*(1.-smoothstep(.003,.042,abs(u+.052)));
		float drip=smoothstep(2.67-edge-.135,2.67-edge+.087,h+grit*.29);
		color*=1.-vec3(.27,.36,.46)*drip*(1.-smoothstep(.13,.82,d));
	}
	return color;
}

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
			if(!paper){tint=wall_history(tint,grit,h);}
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
			if(history==2 && pos.z>depth-2. && pos.y<1.){
				float burnish=stain(pos.xz-vec2(-.48,depth-1.23),vec2(.84,.6),grain);
				tint*=1.+burnish*vec3(.24,.21,.12);
				rough-=.18*burnish;
			}
			if(history==3 && pos.y>3. && pos.z<1.16){
				float dust=smoothstep(.68,.94,axis.y)*(.18+grain*.09);
				tint=mix(tint,vec3(.62,.53,.41),dust);
				rough+=dust;
			}
		}
	}
	ALBEDO=tint;
	ROUGHNESS=rough;
}
