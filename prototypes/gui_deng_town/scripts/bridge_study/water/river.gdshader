shader_type spatial;
render_mode cull_disabled, depth_draw_always, unshaded;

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
	VERTEX.y += smoothstep(0.,.85,seam) * (amplitude * .32 * wave + .042 * ring(p));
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

// The river ribbon, weather and depth reconstruction above follow
// addons/river_water. Short reflected rays are refined at the first crossing.
uniform float warmth = 0.;

vec4 reflected(vec3 start, vec3 dir, mat4 proj, mat4 inv) {
	vec4 a = proj * vec4(start,1.);
	vec4 b = proj * vec4(dir,0.);
	float near_hit = .02;
	float far_hit = .14;
	for (int i=0; i<14; i++) {
		vec4 h = a + b * far_hit;
		vec2 uv = .5 + .5 * h.xy / max(h.w,.001);
		vec2 e = min(uv,1.-uv);
		float edge = min(e.x,e.y);
		if (edge < .002 || h.w < .001) break;
		float past = -start.z - dir.z * far_hit - view_depth(uv,inv);
		if (past >= 0.) {
			if (past > .65 + .5 * far_hit) break;
			for (int j=0; j<2; j++) {
				float probe = .5 * (near_hit + far_hit);
				h = a + b * probe;
				vec2 xy = .5 + .5 * h.xy/h.w;
				float gap = -start.z - dir.z * probe - view_depth(xy,inv);
				if (gap >= 0.) {
					uv = xy;
					far_hit = probe;
					past = gap;
				} else near_hit = probe;
			}
			float weight = smoothstep(.0,.064,edge) * (1.-smoothstep(.21,.55+.2*far_hit,past));
			return vec4(textureLod(scene_color,uv,0.).rgb,weight);
		}
		near_hit = far_hit;
		far_hit = far_hit * 1.39 + .12;
	}
	return vec4(0.);
}

float grain(vec2 p) {
	vec3 h = fract(p.xyx * vec3(.1031,.103,.0973));
	h += dot(h,h.yzx + 33.33);
	return fract((h.x+h.y)*h.z);
}

// Along the quay, the horizontal strokes run mostly parallel to Z.
// Break each stroke before its neighbour and soften it below a pixel.
float brush(vec2 p) {
	vec2 cell = floor(p);
	vec2 q = fract(p) - .5;
	float seed = grain(cell);
	float width = .12+.36*seed;
	q.y += .18*sin(q.x*3.+seed*6.);
	return (1.-smoothstep(.45,1.,abs(q.x)/width)) *
		(1.-smoothstep(.03,.28,abs(q.y))) * smoothstep(.35,.95,seed);
}

void fragment() {
	float visible = 1. - smoothstep(10.,43.,-VERTEX.z);
	vec2 p = world.zx;
	vec2 flow = (world.xz-flow_bounds.xy)/max(flow_bounds.zw,vec2(.01));
	float wake = textureLod(flow_map,clamp(flow,vec2(0.),vec2(1.)),0.).a;
	float phase = p.y*15. + 1.14*sin(p.x*2.3+p.y*.8) + offset_m*2.;
	float wave = sin(phase) + .47*sin(phase*2.73+p.x*4.1-offset_m*1.7);
	vec2 paper = vec2(p.x-.23*offset_m,p.y+.037*wave);
	float detail = visible * (1.-smoothstep(.054,.18,fwidth(p.y)));
	float stroke = brush(paper*vec2(1.66,6.)) + .62*brush(paper*vec2(3.,13.)+.32);
	float ripple = ring(world.xz);
	float rain = 0.;
	if (rain_strength > .001 && visible > 0.) {
		rain = rain_wave(world.xz*1.64,0.).z*visible;
	}
	float slope = wave*(.006+.004*wake) + .007*stroke + ripple*.052 + .03*rain;
	vec3 n = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(slope,0.,.012*sin(phase*.42+p.x)+.37*slope));
	float gap = max(0.,view_depth(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z);
	float depth = gap*max(.09,dot(VIEW,NORMAL));
	float bank = min(UV.x,1.-UV.x)*UV2.x;
	// The ribbon extends under the town. Use its exposed quay line here.
	float quay = 4.18-.58*(1.-smoothstep(2.,6.,abs(world.z+22.5)))
		-1.7*(1.-smoothstep(3.,6.,abs(world.z+29.)));
	bank = mix(bank, min(world.x-quay,12.8-world.x), 1.-smoothstep(9.,14.,abs(world.z+26.)));
	float shade = 1. - smoothstep(.12,optical_depth,min(depth,bank));
	float bridge = 1.-smoothstep(1.15,2.43,abs(world.z+22.5));
	float willow = 1.-smoothstep(1.6,5.1,distance(world.xz,vec2(3.1,-30.)));
	float low = max(bridge*.86,max(willow*.65,shade));
	float grazing = pow(1.-clamp(dot(VIEW,n),0.,1.),3.);
	vec3 jade = mix(vec3(.095,.274,.255),vec3(.49,.665,.691),grazing);
	jade *= (1.-.46*low) * (1.+.049*wave*visible+.104*stroke*detail);
	vec3 water = jade * mix(vec3(.12,.22,.34),vec3(1.),daylight);
	vec4 mirror = vec4(0.);
	if (visible * reflection > .001) mirror = reflected(VERTEX,reflect(-VIEW,n),PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
	float blend = mirror.a * visible * min(.88,reflection*(1.18+.68*grazing));
	water = mix(water,mirror.rgb*vec3(.94,1.,.99),blend);
	vec3 light_tint = mix(vec3(.64,.852,.812),vec3(1.,.744,.435),warmth);
	float gleam = stroke*detail*(.14+.44*smoothstep(.41,1.11,wave))*(1.-low*.8);
	water += light_tint*(gleam+.21*rain+.26*max(ripple,0.))*mix(.087,1.,daylight);
	if (lantern.w > 0. && visible>0.) {
		vec3 source = lantern.xyz-world;
		vec3 eye = CAMERA_POSITION_WORLD-world;
		vec2 ray = eye.xz/max(.001,length(eye.xz));
		float across = dot(source.xz,vec2(-ray.y,ray.x));
		float along = -dot(source.xz,ray);
		float stripe = 1.-smoothstep(.03,.65,abs(across+.12*wave));
		float slope_diff = abs(source.y/max(.1,along)-eye.y/max(.1,length(eye.xz)));
		float shine = smoothstep(.0,1.,along)*(1.-smoothstep(.1,1.4,slope_diff));
		water += vec3(1.,.49,.15)*lantern.w*stripe*shine*(.04+.92*stroke)*visible;
	}
	ALBEDO = water;
}
