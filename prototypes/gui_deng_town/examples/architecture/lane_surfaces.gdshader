shader_type spatial;
render_mode cull_disabled;

uniform sampler2D brush : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform bool paving = false;
uniform bool washed_lime = false;
uniform bool stair_edge = false;
uniform float base_height = 0.0;
uniform bool night = false;
uniform vec4 lamps[6]; // world position and current flame power
varying vec3 world;
varying vec3 axis;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = abs(axis);
	vec2 p = n.y > max(n.x,n.z) ? world.xz : vec2(n.x>n.z ? world.z : world.x,-world.y);
	vec2 uv = p / (paving ? 1.69 : 1.38);
	vec3 stone = texture(brush,abs(2.*fract(uv*.5)-1.)).rgb;
	float mass = texture(field,p*.112).r;
	float broken = texture(field,p*.42+vec2(.19,.61)).r;
	float grain = texture(field,p*2.8).r;
	float rough = .69*mass+.21*broken+.10*grain;
	if (paving) {
		// Interrupt broad puddles at joints, leaving stair noses and risers legible.
		float bed = smoothstep(.24,.46,COLOR.r);
		float tread = smoothstep(-5.12,-4.9,world.z)*(1.-smoothstep(-1.1,-.91,world.z));
		float basin = texture(field,p*vec2(.044,.027)+vec2(.74,.33)).r;
		float water = smoothstep(.489,.565,.69*basin+.31*rough)*n.y*bed*(1.-.88*tread);
		float damp = smoothstep(.20,.79,mix(rough,basin,.5));
		vec3 dry = COLOR.rgb*vec3(.97,.98,.94)*(.44+.96*stone.g+.33*grain);
		ALBEDO = dry*mix(.86,.55,damp)*(1.-water*.27);
		ROUGHNESS = mix(.67-.21*damp,.26,water);
		SPECULAR = .38+.21*water;
		vec3 eye = normalize(CAMERA_POSITION_WORLD-world);
		float grazing = pow(1.-clamp(eye.y,0.,1.),2.);
		vec3 sky = night ? vec3(.029,.052,.083) : vec3(.26,.31,.32);
		EMISSION = sky*water*(.115+.49*grazing);
		// A broken reflection of each finite lantern, projected across the wet flags.
		if (night && n.y>.85) {
			float glint=0.;
			for (int i=0;i<6;i++) {
				vec3 delta = lamps[i].xyz-world;
				float dist = length(delta);
				if (dist>7. || delta.y<=0.) continue;
				vec3 half_dir = normalize(eye+delta/dist);
				vec2 h = half_dir.xz+(grain-.5)*vec2(.17,.094);
				vec2 along = normalize(eye.xz+vec2(.0001));
				float streak = dot(h,along);
				float across = dot(h,vec2(-along.y,along.x));
				glint += lamps[i].w*exp(-32.*streak*streak-310.*across*across)*(1.-smoothstep(3.,7.,dist));
			}
			EMISSION += vec3(1.,.31,.058)*glint*(.092+.53*water)*bed;
		}
	} else {
		// Ground-relative capillary staining and ragged islands of moss on the plinth.
		float h = world.y-base_height;
		if (stair_edge) h -= 1.28*clamp((-world.z-1.)*.25,0.,1.);
		float colony = texture(field,p*.069).r;
		h += (colony-.51)*.74;
		float wet = 1.-smoothstep(.09,.86,h+(.53-rough)*1.45);
		float growth = smoothstep(.35,.54,rough+.16-.35*h+.23*(grain-.5));
		float moss = wet*growth;
		vec3 base = mix(vec3(.52),stone,.9)*vec3(1.18,1.14,1.05);
		vec3 green = mix(vec3(.054,.086,.025),vec3(.28,.36,.088),smoothstep(.29,.73,grain));
		if (washed_lime) {
			vec3 lime = texture(brush,abs(2.*fract(p*.295)-1.)).rgb;
			float m = texture(brush,abs(2.*fract(p*.26+.17)-1.)).g;
			float fine = texture(brush,abs(2.*fract(p*1.83)-1.)).g;
			base = lime*vec3(.84,.82,.78)*(.62+.52*m);
			base = mix(base,vec3(.41,.32,.24),1.-smoothstep(.5,.81,.6*m+.4*fine))*vec3(.75,.78,.75);
		}
		ALBEDO = mix(base*(1.-.42*wet),green*(.64+.64*broken),moss);
		ROUGHNESS = .79-.31*wet+.39*moss;
	}
}
