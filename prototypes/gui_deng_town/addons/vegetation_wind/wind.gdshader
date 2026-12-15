shader_type spatial;
render_mode cull_disabled,world_vertex_coords;
uniform float amplitude=.08;
uniform float height=6.;
uniform float rate=1.;
uniform float strength=1.;
void vertex(){
	vec2 p=VERTEX.xz;
	float t=TIME*.95;
	float gust=.58+.25*sin(dot(p,vec2(.14,.09))-t)+.17*sin(dot(p,vec2(.33,-.19))-1.7*t);
	float tip=smoothstep(.03,1.,(VERTEX.y-MODEL_MATRIX[3].y)/height);
	float sway=sin(dot(p,vec2(.27,.19))-t*rate*1.8)+.28*sin(t*rate*4.6+p.x);
	VERTEX.xz+=vec2(.87,.49)*sway*tip*tip*amplitude*strength*gust;
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.94;
}
