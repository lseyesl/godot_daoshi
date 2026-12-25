shader_type spatial;
render_mode cull_disabled,world_vertex_coords;
uniform bool paint_tree=false;
uniform sampler2D ink_sprig : repeat_enable, filter_linear_mipmap;
varying vec2 wash;
uniform float amplitude=.08;
uniform float height=6.;
uniform float rate=1.;
uniform float strength=1.;
void vertex(){
	wash=vec2(VERTEX.x+.53*VERTEX.z,-VERTEX.y+.32*VERTEX.z);
	vec2 p=VERTEX.xz;
	float t=TIME*.95;
	float gust=.58+.25*sin(dot(p,vec2(.14,.09))-t)+.17*sin(dot(p,vec2(.33,-.19))-1.7*t);
	float tip=smoothstep(.03,1.,(VERTEX.y-MODEL_MATRIX[3].y)/height);
	float sway=sin(dot(p,vec2(.27,.19))-t*rate*1.8)+.28*sin(t*rate*4.6+p.x);
	VERTEX.xz+=vec2(.87,.49)*sway*tip*tip*amplitude*strength*gust;
}
void fragment(){
	ALBEDO=COLOR.rgb;
	if(paint_tree){
		float dab=texture(ink_sprig,wash*.74).r;
		float green=smoothstep(.0,.03,COLOR.g-COLOR.r);
		ALBEDO*=mix(vec3(.83,.85,.89),vec3(.66,.88,.94),green)*(.62+1.03*dab);
		ALBEDO+=vec3(.066,.054,.018)*green*smoothstep(.61,.88,dab);
	}
	ROUGHNESS=.94;
}
