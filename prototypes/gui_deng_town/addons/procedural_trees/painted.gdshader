shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
#include "leaf_color.gdshaderinc"
#include "wind.gdshaderinc"
uniform float bark_strength : hint_range(0.,1.) = 1.;
uniform float moss_amount : hint_range(0.,1.) = .72;
uniform sampler2D brush_atlas : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 local;
varying vec3 crown_normal;

// Solid object-space field, no UV seam at the back of the trunk.
vec3 bark_paint(vec3 p, vec3 base, float sky, float part){
	float old=species==1?1.:0.;
	float pine=species==0?1.:0.;
	float scale=species==2?29.:(species==1?12.:19.);
	float wash=noise3(p*vec3(2.6,1.5,2.6));
	float brush=noise3(p*vec3(17.,5.,17.));
	vec3 q=p*vec3(scale,2.5+pine*3.,scale);
	q.xz+=vec2(wash-.5,brush-.5)*vec2(2.4,.72);
	float grain=noise3(q);
	float dry=texture(ink_sprig,vec2(q.x+q.z,q.y)*.24).g;
	float scar=1.-smoothstep(.14,.25,length(vec2(wash-.51,brush-.48)*vec2(2.,1.)));
	float cuts=smoothstep(.55,.81,grain*.76+dry*.24);
	float lip=smoothstep(.58,.84,1.-grain);
	float strand=texture(ink_sprig,vec2(q.z-q.x,q.y*.34)*.18+brush*.06).r;
	float line=abs(strand-.52+.14*(dry-.5));
	float groove=(1.-smoothstep(.012,.053,line))*smoothstep(.33,.63,grain);
	float scales=smoothstep(.48,.58,dry)*smoothstep(.37,.62,grain);
	float value=.86+.25*wash+.22*(brush-.5)+lip*.16-cuts*(.29+.15*old)-scar*.09;
	value+=.18*(dry-.5)-groove*(.18+.20*old)+.12*scales*pine;
	vec3 wood=base*vec3(.86,.87,.94);
	wood=mix(wood,vec3(.22,.153,.105),.21);
	float moss=smoothstep(.45,.75,wash*.4+brush*.3+dry*.3+.07*(1.-sky));
	moss*=1.-smoothstep(.05,1.35+old,p.y);
	vec3 result=mix(wood,vec3(.235,.291,.165),moss*moss_amount);
	return mix(base,result*value,bark_strength*(part<.5?1.:.64));
}
void vertex(){
	local=VERTEX;
	VERTEX+=tree_wind(local,UV2.x,0.,MODEL_MATRIX,TIME);
	crown_normal=MODELVIEW_NORMAL_MATRIX*(UV2.x>3.5?vec3(0.,1.,0.):vec3(UV.x,.42+UV2.y,UV.y));
}
void fragment(){
	float sky=UV2.y;
	vec3 base=COLOR.rgb;
	ROUGHNESS=.94;
	SPECULAR=.13;
	if(UV2.x>4.5){
		vec2 uv=vec2(local.x+.47*local.z,-local.y+.38*local.z);
		vec3 strokes=texture(ink_sprig,uv*.79+UV.y).rgb;
		float wash=texture(ink_sprig,vec2(local.z-.35*local.x,local.y)*.38).g;
		float lightness=clamp(UV.x*.26+sqrt(sky)*.46+strokes.r*.65+wash*.15-.17,0.,1.);
		vec3 shadow=vec3(.023,.059,.065);
		vec3 mid=vec3(.081,.196,.169);
		vec3 sun=vec3(.24,.374,.25);
		if(species==1){mid=vec3(.096,.165,.112);sun=vec3(.291,.349,.17);}
		if(species==2){mid=vec3(.124,.247,.165);sun=vec3(.423,.486,.248);}
		if(species==3){shadow=vec3(.129,.052,.027);mid=vec3(.35,.194,.061);sun=vec3(.71,.48,.17);}
		ALBEDO=mix(mix(shadow,mid,smoothstep(.13,.59,lightness)),sun,smoothstep(.55,.95,lightness));
		NORMAL=normalize(mix(crown_normal,NORMAL*(FRONT_FACING?1.:-1.),.21));
	}else if(UV2.x>3.5){
		vec2 dab=texture(brush_atlas,UV).rg;
		if(dab.r<.38){discard;}
		float ink=dab.g/max(.01,dab.r);
		float exposure=clamp(.42*sqrt(sky)+.94*ink-(species==2?.085:.158),0.,1.);
		vec3 shadow=vec3(.033,.069,.063);
		vec3 mid=vec3(.108,.206,.175);
		vec3 sun=vec3(.313,.407,.229);
		if(species==1){mid=vec3(.131,.185,.083);sun=vec3(.39,.405,.155);}
		if(species==2){mid=vec3(.167,.292,.18);sun=vec3(.53,.55,.26);}
		if(species==3){shadow=vec3(.127,.068,.028);mid=vec3(.38,.205,.054);sun=vec3(.8,.55,.16);}
		ALBEDO=mix(mix(shadow,mid,smoothstep(.06,.65,exposure)),sun,smoothstep(.59,1.,exposure));
		ALBEDO*=.78+.51*base.g;
		NORMAL=normalize(mix(crown_normal,NORMAL*(FRONT_FACING?1.:-1.),.26));
	}else if(UV2.x>1.5){
		ALBEDO=leaf_color(local,sky,base);
		NORMAL=normalize(mix(normalize(crown_normal),NORMAL,.13));
	}else{
		ALBEDO=bark_paint(local,base,sky,UV2.x);
	}
}
