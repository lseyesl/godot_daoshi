shader_type spatial;
render_mode cull_disabled;
uniform sampler2D strokes:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D patches:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform int kind;
uniform vec3 pigment_scale = vec3(1.);
uniform float ground_y = 0.;
uniform float wood_weathering : hint_range(0.,1.) = 0.;
varying vec3 world;
varying vec3 face;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 n=abs(face);
	vec2 p=n.y>max(n.x,n.z)?world.xz:vec2(n.x>n.z?world.z:world.x,-world.y);
	vec2 uv=p*(kind==0?vec2(1.74,.38):kind==1?vec2(.32,1.8):vec2(.59));
	if(kind==1) uv=uv.yx;
	vec3 brush=texture(strokes,abs(2.*fract(uv*.5)-1.)).rgb;
	vec3 patch=texture(patches,abs(2.*fract(p*.26+.17)-1.)).rgb;
	float k=texture(patches,abs(2.*fract(p*1.83)-1.)).g;
	float marks=.6*patch.g+.4*k;
	float wear=smoothstep(.826,.956,marks);
	float grain=brush.r;
	float foot=1.-smoothstep(.05,1.15,world.y-ground_y+.8*(marks-.58));
	vec3 col;
	if(kind<=1){
		vec3 vermilion=kind==0?vec3(.50,.205,.137):vec3(.385,.176,.115);
		col=mix(vermilion*clamp(.46+1.14*grain,.49,1.32),vec3(.43,.32,.23),wear*.74);
		col*=.55+.58*k;
		float scar=1.-smoothstep(.42,.66,marks);
		col=mix(col,vec3(.26,.20,.14),scar*.85);
		if(wood_weathering>0.){
			float streak=texture(patches,vec2(p.x*2.7,p.y*.26)).g;
			float patchiness=.46*streak+.34*grain+.20*k;
			float peel=smoothstep(.46,.61,patchiness+.29*wood_weathering);
			vec3 bare=mix(vec3(.115,.096,.069),vec3(.46,.385,.276),grain);
			col=mix(col,bare,peel*wood_weathering);
			col*=1.-wood_weathering*foot*.28;
		}
	}else if(kind==2){
		col=mix(vec3(.18,.19,.21),vec3(.49,.47,.39),smoothstep(.19,.47,grain));
		col=mix(col,vec3(.40,.37,.24),wear*.41);
	}else if(kind==3){
		col=brush*vec3(.84,.82,.78)*(.62+.52*patch.g);
		col=mix(col,vec3(.41,.32,.24),1.-smoothstep(.5,.81,marks));
	}else{
		col=COLOR.rgb*vec3(1.09,.99,.86)*(.37+.86*grain+.62*(k-.78));
		col=mix(col,vec3(.28,.31,.15),wear*.43);
	}
	if(kind==0) foot=1.-smoothstep(.78,1.54,world.y-ground_y+1.2*(marks-.78));
	float moss=foot*smoothstep(.69,.92,marks)*((kind==5)?.085:.84);
	ALBEDO=pigment_scale*mix(col,vec3(.24,.25,.118)*(.55+k),moss);
	ROUGHNESS=clamp(.69+.25*(k-.5)+moss*.2,.35,.96);
}
