shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

uniform int family;
uniform float daylight = 1.;
uniform sampler2D paper : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 here;
varying vec3 axis;

void vertex(){
	here=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

float seed(vec2 id){
	vec3 p=fract(id.xyx*vec3(.133,.076,.149));
	p+=dot(p,p.zxy+24.4);
	return fract((p.y+p.z)*p.x);
}

// The same broad wash, broken bristle marks and cool shadow pigment run
// through the stone, lime and fired tiles. All marks stay put in stereo.
void fragment(){
	if(family==0 && distance(here.xz,vec2(7.,-26.))>24.){discard;}
	vec3 n=abs(axis);
	bool up=n.y>max(n.x,n.z);
	vec2 uv=up?here.xz:vec2(n.x>n.z?here.z:here.x,-here.y);
	// Use the existing plaster only as a height field. Two scales of
	// broken paint and a skewed, directional bristle pass suppress photo grain.
	vec3 dry=smoothstep(vec3(.29,.255,.205),vec3(.59,.555,.505),texture(paper,uv*vec2(.54,.89),.8).rgb);
	float wash=smoothstep(.354,.561,texture(paper,uv*.24+vec2(.32,.14),2.3).g);
	float line=smoothstep(.35,.56,texture(paper,uv*vec2(.28,3.1)+vec2(0.,.22*uv.x+wash*.04)).r);
	float light=smoothstep(.29,.87,wash*.53+dry.r*.47);
	float scuff=smoothstep(.53,.78,line)*smoothstep(.30,.68,dry.g);
	float tint=clamp(COLOR.r*1.3,0.,1.);
	float foot=1.-smoothstep(-.15,.95,here.y+.32*(wash-.5));
	float moss=0.;
	vec3 paint;
	float polish=.89;
	bool quay=family==5 && here.y<.09 && COLOR.g>.92*COLOR.r && COLOR.b<.95*COLOR.r;
	if(family<=2 || quay){
		// Blue limestone. Running bond along the deck, cut horizontally on
		// the quay. Distances and the thickness of the joint are in metres.
		vec2 size=up?vec2(.83,.48):vec2(.86,.33);
		vec2 q=uv+vec2(dry.b-.5,dry.g-.5)*.016;
		float row=floor(q.y/size.y);
		q.x+=size.x*(.47*mod(row,2.)+.11*seed(vec2(row,3.)));
		vec2 cell=floor(q/size);
		vec2 edge=fract(q/size)*size;
		vec2 seam=min(edge,size-edge);
		float gap=min(seam.x,seam.y);
		float aa=max(.002,.51*max(fwidth(uv.x),fwidth(uv.y)));
		float joint=1.-smoothstep(.008-aa,.008+aa,gap);
		float rim=(1.-smoothstep(.013,.032,min(edge.x,edge.y)))*(1.-joint);
		float value=seed(cell);
		bool blocks=family!=2;
		paint=mix(vec3(.263,.316,.337),vec3(.548,.524,.451),.39*value+.61*light);
		if(blocks){
			paint*=.88+.23*value;
			paint+=vec3(.185,.161,.12)*rim;
			paint=mix(paint,vec3(.143,.168,.176),joint*.82);
		}else{
			paint*=.72+.46*tint;
		}
		float stain=up?.012:.32*foot;
		moss=smoothstep(.69,.96,wash*.48+dry.g*.32+stain+.24*joint);
		paint*=1.-.21*foot*(up?.15:1.);
		polish=.78-.19*wash;
	}else if(family==3){
		// Limewashed plaster with a ragged capillary tide line.
		float streak=texture(paper,uv*vec2(2.3,.34)).r;
		paint=mix(vec3(.323,.369,.36),vec3(.566,.555,.503),.22+.62*light+.16*streak);
		paint*=1.-.39*foot;
		moss=foot*smoothstep(.43,.71,dry.g*.45+wash*.55);
	}else if(family==4 && COLOR.b>=COLOR.r*.8){
		// Preserve individual tiles and their raised lips already in the mesh.
		paint=mix(vec3(.126,.162,.19),vec3(.341,.392,.42),.41*light+.59*tint);
		paint*=.79+.29*max(0.,axis.y);
		moss=.27*smoothstep(.64,.89,dry.g*.33+.67*wash);
	}else{
		vec2 fibres=up?uv:uv.yx;
		float grain=smoothstep(.29,.53,texture(paper,fibres*vec2(.19,3.4)).g);
		vec3 tea=mix(vec3(.121,.088,.077),vec3(.418,.264,.195),.32*light+.47*tint+.21*grain);
		paint=mix(tea,COLOR.rgb,.38);
		paint*=.89+.21*grain-.16*foot;
		if(COLOR.g>COLOR.r*1.04)paint=COLOR.rgb;
	}
	paint=mix(paint,vec3(.225,.286,.155)*(.74+.55*dry.r),.81*moss);
	paint+=vec3(.048,.041,.031)*scuff;
	ALBEDO=paint*mix(vec3(.88,.94,1.),vec3(1.),daylight);
	ROUGHNESS=polish;
	SPECULAR=.18;
}
