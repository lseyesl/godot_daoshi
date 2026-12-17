shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D diffuse_tex : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D detail_tex : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap,repeat_enable;
uniform sampler2D exposed_brick : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D zones : filter_linear,repeat_disable;
uniform vec4 bounds;
uniform vec4 condition;
uniform float fade;
uniform bool street_wall = false;
uniform float night;
uniform float dew=0.;
uniform bool overcast_finish=false;
uniform int mode;
uniform int family;
uniform float metres;
varying vec3 pos;
varying vec3 axis;
varying vec3 authored;
varying vec2 part;

void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	authored=COLOR.rgb;
	part=UV2;
}
float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float clouds(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	// Select the dominant plane of each flat face. Keep texture scale independent of mesh size.
	vec3 n=abs(axis);
	bool top=n.y>max(n.x,n.z);
	vec2 plane=top?pos.xz:(n.x>n.z?vec2(pos.z,-pos.y):vec2(pos.x,-pos.y));
	vec2 uv=plane/metres;
	vec2 mask_uv=(pos.xz-bounds.xy)/bounds.zw;
	vec4 influence=texture(zones,mask_uv)*step(0.,min(mask_uv.x,mask_uv.y))*step(max(mask_uv.x,mask_uv.y),1.);
	float noise=clouds(plane*.83+17.)*.62+clouds(plane*3.5)*.38;
	float grain=clouds(plane*10.);
	// Same elevation profile as terraces.gd. Contact fades above each terrace.
	float road=3.*smoothstep(10.,20.,-pos.x)+3.*smoothstep(21.,31.,-pos.x)+.5*smoothstep(15.,20.,pos.x)
		+(1.-smoothstep(6.,12.,abs(pos.x)))*smoothstep(2.,11.,pos.z)*(1.-smoothstep(12.,19.,pos.z));
	float height=max(0.,pos.y-road);
	float contact=1.-smoothstep(.02,.65+noise*.5,height);
	if(family==4){
		contact=influence.b;
	}else{
		float outside=influence.a;
		influence.rg*=outside*(1.-smoothstep(.4,2.1,height));
		contact*=outside*(.35+.65*influence.b);
	}
	float wet=clamp(influence.r*condition.z*(.46+noise)+contact*.45,0.,1.);
	float moss=smoothstep(.58,1.,noise*.54+grain*.19+influence.g*condition.y*.51+contact*.25+max(axis.y,0.)*.12)*clamp(influence.g+contact,0.,1.);
	vec3 tex=vec3(1.);
	float r=.92;
	vec3 normal_detail=vec3(0.);
	if(family!=3 && family!=5){
		tex=texture(diffuse_tex,uv).rgb;
		if(family!=0){r=texture(rough_tex,uv).r;}
		normal_detail=texture(detail_tex,uv).rgb*2.-1.;
	}
	vec3 base=authored;
	vec3 glow=vec3(0.);
	if(family==0){
		float cracks=smoothstep(.60,.76,noise*.59+grain*.11+condition.x*.45+contact*.105);
		base=mix(tex*vec3(.96,.97,.94),texture(exposed_brick,uv*1.1).rgb*.85,cracks);
		base*=.86+authored.r*.25;
		// Reduce relief where broken plaster replaces the base layer.
		normal_detail*=.63*(1.-cracks*.78);
		if(street_wall){
			// Broken capillary tide line above the street plinth.
			float tide=1.-smoothstep(.18,.56+noise*.44,height+grain*.12);
			wet=max(wet,tide*.55);
			moss=max(moss,tide*smoothstep(.39,.78,noise*.62+grain*.38)*.84);
			normal_detail*=.29;
			base=mix(base,tex*.85,.5);
		}
		float streak=clouds(plane*vec2(6.,.65)+1.7);
		base*=1.-smoothstep(.59,.85,streak)*(.055+.16*contact)*condition.w;
	}else if(family==1){
		base=mix(tex*vec3(.78,.57,.42),authored,.47);
	}else if(family==2){
		base=mix(tex*vec3(.83,.90,.86),authored,.19);
	}else if(family==3){
		// Inn spans Z. Tile courses follow the existing 25 cm ribs on both pitches.
		float pitch=abs(pos.x+3.);
		float rib=floor((pos.z+.085)*4.);
		float row=pitch*3.33+hash(vec2(rib,1.))*.045;
		float local=fract(row);
		float fired=hash(vec2(rib,floor(row)));
		float coverage=1.-smoothstep(.12,.5,fwidth(row));
		float lap=(1.-smoothstep(.015,.12,local))*coverage;
		float lip=smoothstep(.80,.98,local)*coverage;
		float facing=smoothstep(.45,.85,axis.y);
		float aged=smoothstep(.57,.84,noise*.74+grain*.26);
		float glaze=(.89+.17*fired-.31*lap+.11*lip)*(.90+.2*grain);
		base=authored*vec3(.80,.94,.99)*mix(.84,glaze,facing);
		moss=aged*condition.y*facing*(.65+lap);
		r=mix(.88,.67+.13*fired+.08*aged,facing);
	}else if(family==4){
		base=tex*vec3(.59,.65,.64)*(.42+.61*authored.r);
		wet=clamp(wet+.25*smoothstep(.47,.68,noise),0.,1.);
	}else if(family==5){
		base=vec3(.28,.19,.115)*(.58+noise*.52);
		glow=vec3(1.,.45,.135)*(.025+.615*night)*(.56+.48*noise);
		wet=0.;moss=0.;r=.9;
	}
	base=mix(base,vec3(dot(base,vec3(.299,.587,.114))),fade*.35);
	base*=1.-condition.w*(.7-noise)*.4;
	if(overcast_finish && (family==0 || family==2)){
		float colony=clouds(plane*.58+vec2(.79,4.));
		float band=1.-smoothstep(.10,.67,height+(.5-colony)*.89);
		float seep=band*influence.a*smoothstep(.18,.77,colony+.17*grain);
		base*=1.-seep*(.12+.21*dew);
		r=mix(r,.54,seep*dew);
		moss=max(moss,band*influence.a*smoothstep(.27,.59,noise+.19*(grain-.5)));
	}
	base=mix(base,vec3(.115,.156,.075)*(.58+grain),moss*.83);
	if(family!=5){
		float exposure=influence.a*(family==4?1.:max(contact,max(axis.y,0.)));
		wet=mix(wet,1.,dew*exposure*smoothstep(.24,.72,noise)*.78);
	}
	base*=1.-.24*wet;
	float occlusion=1.-contact*.29;
	ALBEDO=base*occlusion;
	EMISSION=glow;
	ROUGHNESS=clamp(mix(.91,r,.66)-wet*.50,.19,1.);
	if(overcast_finish && family==4 && top){
		// Keep drained stones legible. Shelter and accumulated rain control wet patches.
		float basin=clouds(pos.xz*vec2(.71,.51)+4.2);
		float pool=smoothstep(.46,.62,basin*.67+noise*.33)*influence.a*min(1.,.32+dew);
		float grazing=1.-abs(dot(normalize(VIEW),NORMAL));
		ALBEDO*=1.-.27*pool;
		ROUGHNESS=mix(ROUGHNESS,.23,pool);
		EMISSION+=mix(vec3(.24,.28,.29),vec3(.029,.052,.083),night)*pool*(.09+.45*grazing*grazing);
	}
	// Derivative basis also works on the indexed town kit without UV tangents.
	if(family!=5 && family!=3){
		vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
		vec2 tx=dFdx(uv),ty=dFdy(uv);
		vec3 t=dx*ty.y-dy*tx.y;
		vec3 b=dy*tx.x-dx*ty.x;
		float inv=sign(tx.x*ty.y-ty.x*tx.y)*inversesqrt(max(1.e-16,max(dot(t,t),dot(b,b))));
		NORMAL=normalize(NORMAL+(t*normal_detail.x-b*normal_detail.y)*inv*.52);
	}
	if(mode>0){
		vec3 debug=base;
		if(mode==2){debug=vec3(ROUGHNESS);}
		if(mode==3){debug=vec3(wet);}
		if(mode==4){debug=vec3(moss);}
		if(mode==5){debug=vec3(contact);}
		if(mode==6){debug=fract((float(family)+1.)*vec3(.72,.39,.26));}
		if(mode==7){debug=fract((part.x+1.)*vec3(.618,.412,.276));}
		if(mode==8){debug=axis*.5+.5;}
		if(mode==9){debug=vec3(occlusion);}
		ALBEDO=vec3(0.);SPECULAR=0.;EMISSION=debug;
	}
}
