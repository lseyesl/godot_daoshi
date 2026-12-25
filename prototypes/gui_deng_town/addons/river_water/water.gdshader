shader_type spatial;
render_mode cull_disabled, depth_draw_always;

uniform sampler2D scene_color : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 deep : source_color = vec3(.09,.24,.27);
uniform vec3 shallow : source_color = vec3(.32,.47,.45);
// Optional local lantern. World XYZ and radiance, zero disables.
uniform vec4 lantern = vec4(0.);
uniform float optical_depth = 1.65;
uniform float reflection = .55;
uniform float foam_width = .24;
uniform float daylight = 1.;
uniform vec2 mouth_center;
uniform float mouth_radius = 0.;
uniform float offset_m = 0.;
uniform float amplitude = .028;
uniform float frequency = 1.;
uniform sampler2D flow_map : filter_linear,repeat_disable;
uniform vec4 flow_bounds=vec4(0.);
uniform vec2 impact;
uniform float age = 10.;
uniform float rain_strength = 0.;
uniform float rain_seconds = 0.;

vec3 rain_wave(vec2 pos,float phase) {
	vec2 cell=floor(pos);
	float tick=rain_seconds*1.85+phase+fract(dot(cell,vec2(.33621,.73153)));
	vec3 seed=fract(vec3(cell,floor(tick))*.1031);
	seed+=dot(seed,seed.yzx+33.33);
	vec3 rand=fract((seed.xxy+seed.yzz)*seed.zyx);
	vec2 d=fract(pos)-(.35+.30*rand.xy);
	float r=length(d);
	float t=fract(tick);
	float edge=r-.285*t;
	float envelope=exp(-edge*edge*2100.)*(1.-t)*step(rand.z,rain_strength);
	return vec3(d/max(.001,r)*sin(edge*125.)*envelope,envelope);
}
varying vec3 world;

float ring(vec2 pos) {
	if(age>=2.95) return 0.;
	float d = distance(pos, impact);
	float front = d - age * 1.6;
	return sin(front*16.)*exp(-front*front*5.)*(1.-smoothstep(.2,2.95,age));
}
void vertex() {
	vec2 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	float v = (UV.y-offset_m)*frequency;
	float across = (UV.x-.5)*UV2.x;
	float wave = sin(v*2.7+across)*.61 + sin(v*5.3-across*2.1)*.39;
	float seam = min(min(UV.x,1.-UV.x)*UV2.x, UV2.y);
	VERTEX.y += smoothstep(0.,.85,seam) * (amplitude * wave + .042 * ring(p));
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// Reconstruct view-space depth in both Compatibility and Forward+.
float view_depth(vec2 uv, mat4 inv) {
	float z = textureLod(scene_depth,uv,0.).r;
	// Stock perspective, frustum and orthographic projections have no
	// contribution from screen XY to view Z/W. Preserve oblique projections.
	vec2 zw = inv[2].zw*mix(CLIP_SPACE_FAR,1.,z)+inv[3].zw;
	if(any(notEqual(vec4(inv[0].zw,inv[1].zw),vec4(0.)))) {
		zw += inv[0].zw*(uv.x*2.-1.)+inv[1].zw*(uv.y*2.-1.);
	}
	return -zw.x/zw.y;
}

// Reflect only opaque objects actually visible to the current camera.
vec4 trace(vec3 start, vec3 dir, mat4 proj, mat4 inv) {
	// Linear projection along the reflected ray, including asymmetric frusta.
	vec4 origin_clip = proj*vec4(start,1.);
	vec4 delta_clip = proj*vec4(dir,0.);
	float travel = .12;
	for(int i=0;i<18;i++) {
		travel = travel*1.24+.105;
		vec4 clip = origin_clip+delta_clip*travel;
		if(clip.w<=.0) break;
		vec2 uv = clip.xy/clip.w*.5+.5;
		vec2 edge = min(uv,1.-uv);
		if(min(edge.x,edge.y)<.002) break;
		float past = -(start.z+dir.z*travel)-view_depth(uv,inv);
		if(past>=0.) {
			float mask = (1.-smoothstep(.18,.35+travel*.27,past))*smoothstep(.0,.1,min(edge.x,edge.y));
			if(mask<=0.) return vec4(0.);
			return vec4(textureLod(scene_color,uv,0.).rgb,mask);
		}
	}
	return vec4(0.);
}

void fragment() {
	vec2 p = vec2((UV.x-.5)*UV2.x,UV.y-offset_m)*frequency;
	vec4 wake=vec4(.5,.5,0.,0.);
	if(flow_bounds.z>0.){
		vec2 uv=(world.xz-flow_bounds.xy)/flow_bounds.zw;
		if(all(greaterThan(uv,vec2(0.))) && all(lessThan(uv,vec2(1.)))){
			wake=textureLod(flow_map,uv,0.);
			p+=(wake.xy-.5)*vec2(1.25,.9);
		}
	}
	float distortion = sin(p.x*1.24+p.y*.63)+.62*sin(p.x*3.2-p.y*1.8);
	float w = sin(p.y*4.7+distortion*2.1)+.54*sin(p.y*9.4-p.x*5.1)+.28*sin(p.y*19.+p.x*7.);
	w*=1.-.64*wake.a;
	float visible = 1.-smoothstep(6.,39.,-VERTEX.z);
	float surge = ring(world.xz);
	vec3 normal = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(dot(normal,NORMAL)<0.) normal = -normal;
	normal = normalize(mix(NORMAL,normal,.12+.38*visible)+vec3(w*.029+surge*.065,.016*sin(p.x*4.+p.y*6.),0.));
	float rings=0.;
	if(rain_strength>.001 && visible>0.){
		vec3 hits=rain_wave(world.xz*1.64,.0)+rain_wave(world.zx*2.13+.41,.53).yxz;
		normal=normalize(normal+mat3(VIEW_MATRIX)*vec3(hits.x,0.,hits.y)*.26*visible);
		rings=hits.z*visible;
	}
	NORMAL = normal;
	float gap = max(0.,view_depth(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z);
	float depth = min(gap*max(.11,dot(VIEW,normal)),optical_depth);
	float bank = min(UV.x,1.-UV.x)*UV2.x;
	if (mouth_radius > .0) {
		float away = distance(mouth_center,world.xz);
		bank += 2.*(1.-smoothstep(mouth_radius-.55,mouth_radius+.55,away));
	}
	float shallows = (1.-smoothstep(.0,optical_depth,depth))*.78+.22*(1.-smoothstep(.0,1.3,bank));
	vec3 water = mix(deep,shallow,shallows)*mix(vec3(.42,.55,.74),vec3(1.),daylight);
	float shore = min(depth,bank);
	float flecks = smoothstep(.08,.91,w*.65+.38*sin(p.y*23.+p.x*21.));
	float foam = (1.-smoothstep(.01,.011+foam_width,shore))*flecks*step(.001,foam_width);
	foam=max(foam,(wake.b*.92+wake.a*.35)*flecks);
	float streak = sin(p.y*28.+2.3*distortion+sin(p.x*7.1+p.y));
	float glint = smoothstep(1.05,1.51,w)*smoothstep(.5,.97,streak)*.24*visible + max(surge,0.)*.55;
	float fade = 1.-smoothstep(23.,55.,-VERTEX.z);
	float fresnel = pow(1.-clamp(dot(VIEW,normal),0.,1.),3.);
	vec4 mirror = vec4(0.);
	if(reflection*fade>.001) {
		mirror = trace(VERTEX,reflect(-VIEW,normal),PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
	}
	float blend = mirror.a*reflection*fade*(.59+.41*fresnel);
	ALBEDO = mix(water,vec3(.49,.68,.63),min(1.,foam*.85+glint+.48*rings))*(1.-blend);
	ROUGHNESS = .42+.052*w*visible+foam*.26;
	SPECULAR = .29;
	EMISSION = mirror.rgb*blend*.68 + vec3(.18,.28,.31)*(foam*.32+glint)*mix(.14,.47,daylight);

	if(lantern.w>0. && fade>0. && distance(lantern.xyz,world)<24.){
		// Rough reflection stretched along the view, broken by the moving wave field.
		vec3 source = lantern.xyz-world;
		vec3 eye = CAMERA_POSITION_WORLD-world;
		vec2 ray = eye.xz/max(.001,length(eye.xz));
		float cross_dist = dot(source.xz,vec2(-ray.y,ray.x));
		float along = -dot(source.xz,ray);
		float spread = .32+.039*length(eye.xz);
		float stripe = 1.-smoothstep(.04,spread,abs(cross_dist+spread*.42*w));
		float slope = abs(source.y/max(.1,along)-eye.y/max(.1,length(eye.xz)));
		float falloff = smoothstep(.0,1.,along)*(1.-smoothstep(.1,1.65,slope));
		float dab = smoothstep(.15,.98,streak*.55+w*.64);
		EMISSION += vec3(1.,.49,.15)*lantern.w*stripe*falloff*(.08+.92*dab)
			*(1.-smoothstep(9.,24.,length(source)))*fade;
	}
}
