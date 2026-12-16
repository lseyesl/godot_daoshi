shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
#include "leaf_color.gdshaderinc"
#include "wind.gdshaderinc"
uniform float bark_strength : hint_range(0.,1.) = 1.;
uniform float moss_amount : hint_range(0.,1.) = .72;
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
	float dry=noise3(q*vec3(2.81,2.25,2.81));
	float scar=1.-smoothstep(.14,.25,length(vec2(wash-.51,brush-.48)*vec2(2.,1.)));
	float cuts=smoothstep(.55,.81,grain*.76+dry*.24);
	float lip=smoothstep(.58,.84,1.-grain);
	float strand=noise3(q*vec3(3.6,.72,3.6)+brush*.56);
	float line=abs(strand-.52+.14*(dry-.5));
	float groove=(1.-smoothstep(.012,.053,line))*smoothstep(.33,.63,grain);
	float scales=smoothstep(.48,.58,dry)*smoothstep(.37,.62,grain);
	float value=.86+.25*wash+.22*(brush-.5)+lip*.16-cuts*(.29+.15*old)-scar*.09;
	value+=.18*(dry-.5)-groove*(.18+.20*old)+.12*scales*pine;
	vec3 wood=base*vec3(.86,.87,.94);
	wood=mix(wood,vec3(.34,.235,.159),.24);
	float moss=smoothstep(.45,.75,wash*.4+brush*.3+dry*.3+.07*(1.-sky));
	moss*=1.-smoothstep(.05,1.35+old,p.y);
	vec3 result=mix(wood,vec3(.235,.291,.165),moss*moss_amount);
	return mix(base,result*value,bark_strength*(part<.5?1.:.64));
}
void vertex(){
	local=VERTEX;
	VERTEX+=tree_wind(local,UV2.x,0.,MODEL_MATRIX,TIME);
	crown_normal=MODELVIEW_NORMAL_MATRIX*vec3(UV.x,.42+UV2.y,UV.y);
}
void fragment(){
	float sky=UV2.y;
	vec3 base=COLOR.rgb;
	ROUGHNESS=.94;
	SPECULAR=.13;
	if(UV2.x>1.5){
		ALBEDO=leaf_color(local,sky,base);
		NORMAL=normalize(mix(normalize(crown_normal),NORMAL,.13));
	}else{
		ALBEDO=bark_paint(local,base,sky,UV2.x);
	}
}
