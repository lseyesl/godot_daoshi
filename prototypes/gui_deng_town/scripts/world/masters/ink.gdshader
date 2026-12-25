shader_type spatial;
render_mode cull_disabled, diffuse_lambert;

// A single opaque surface. UV2.x identifies wood (0,1), folded sprays (4),
// crown masses (5) and the scholar tree's vermilion cords (6).
uniform int species = 0;
uniform sampler2D brush_atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ink_sprig : filter_linear_mipmap, repeat_enable;
uniform float wind_strength : hint_range(0., 2.) = .8;
uniform float wind_clock = -1.;
uniform vec2 wind_direction = vec2(.89, .46);

varying vec3 rest;
varying vec3 sky_normal;

void vertex() {
	rest = VERTEX;
	sky_normal = normalize(MODELVIEW_NORMAL_MATRIX * vec3(0., 1., 0.));
	if (wind_strength > 0.) {
		float t = wind_clock < 0. ? TIME : wind_clock;
		vec2 dir = wind_direction / max(length(wind_direction), .001);
		vec3 world = (MODEL_MATRIX * vec4(rest, 1.)).xyz;
		float phase = dot(world.xz, dir) * .31;
		float high = smoothstep(.7, 6., rest.y);
		float reach = smoothstep(.35, 3., length(rest.xz)) * smoothstep(.4, 2.1, rest.y);
		float sway = .043 * high * high * sin(t * 1.21 - phase * .38);
		sway += .049 * reach * sin(t * 1.94 - phase - rest.y * .18);
		if (UV2.x > 3.5 && UV2.x < 5.5) {
			// COLOR.a is attachment, never opacity. Only the tips move
			// relative to the wood. Willow weight spans the whole strand.
			float free_end = 1. - COLOR.a;
			float lag = species == 2 ? free_end * 1.3 : 0.;
			float amplitude = species == 2 ? .19 : (species == 0 ? .033 : .059);
			sway += free_end * amplitude * sin(t * 2.87 - phase - lag);
			sway += .012 * free_end * free_end * sin(t * 6.2 - phase * 2.6 - lag);
		}
		vec3 local_dir = transpose(mat3(MODEL_MATRIX)) * vec3(dir.x, 0., dir.y);
		float gust = .74 + .26 * sin(t * .94 - phase * .64);
		VERTEX += local_dir / max(.001, length(local_dir)) * (sway * gust * wind_strength);
	}
}

// Cool ink at the foot of each mass, warmer mineral pigments at the rim.
// Values here target the project's Compatibility renderer.
vec3 pigment(float value) {
	vec3 deep = vec3(.033, .078, .086);
	vec3 body = vec3(.105, .218, .196);
	vec3 tip = vec3(.338, .435, .292);
	if (species == 1) {
		deep = vec3(.053, .074, .064);
		body = vec3(.157, .219, .139);
		tip = vec3(.423, .448, .237);
	} else if (species == 2) {
		deep = vec3(.048, .093, .092);
		body = vec3(.153, .278, .208);
		tip = vec3(.463, .543, .326);
	} else if (species == 3) {
		deep = vec3(.175, .118, .087);
		body = vec3(.428, .317, .158);
		tip = vec3(.774, .633, .309);
	}
	return mix(mix(deep, body, smoothstep(.08, .55, value)), tip, smoothstep(.51, .96, value));
}

// Two oblique projections in rest space avoid a cylindrical UV seam.
// Stretch the dry strokes vertically, then break them into patches of lichen.
vec3 bark(vec3 p, vec3 tint, float sky) {
	vec2 plane = vec2(p.x + .62 * p.z, p.z - .73 * p.x);
	vec2 wash = texture(ink_sprig, vec2(plane.y, p.y + .36 * plane.x) * .49).rg;
	float width = species == 1 ? 1.14 : 1.92;
	vec2 grain = texture(ink_sprig, vec2(plane.x * width + wash.g * .14, p.y * .28 + plane.y * .08)).rg;
	float cut = 1. - smoothstep(.21, .4, grain.r);
	float relief = .78 + .49 * grain.g + .23 * (wash.r - .4) - .17 * cut;
	vec3 wood = mix(tint, vec3(.243, .189, .161), .53);
	float moss = smoothstep(.52, .79, wash.g * .78 + grain.g * .22 + .07 * (1. - sky));
	moss *= 1. - smoothstep(.06, species == 1 ? 2.35 : 1.38, p.y);
	return mix(wood, vec3(.228, .273, .159), moss * .76) * relief;
}

void fragment() {
	float part = UV2.x;
	float sky = sqrt(clamp(UV2.y, 0., 1.));
	ROUGHNESS = .94;
	SPECULAR = .09;
	if (part > 5.5) {
		ALBEDO = vec3(.486, .103, .071) * (.81 + .31 * COLOR.r);
	} else if (part > 4.5) {
		vec2 paper = vec2(rest.x + .46 * rest.z, -rest.y + .38 * rest.z);
		if (species == 2) paper = paper.yx * vec2(.68, 1.14);
		float dry = texture(ink_sprig, paper * .77 + UV.y).r;
		float wash = texture(ink_sprig, vec2(rest.z - .35 * rest.x, rest.y) * .36).g;
		float value = .48 * UV.x + .37 * sky + .39 * (dry - .4) + .21 * (wash - .4);
		ALBEDO = pigment(value) * (.89 + .27 * COLOR.g);
		NORMAL = normalize(mix(sky_normal, NORMAL * (FRONT_FACING ? 1. : -1.), .36));
	} else if (part > 3.5) {
		vec2 dab = texture(brush_atlas, UV).rg;
		// Compensate for areas that fill in as thin ink strokes mip down.
		float footprint = max(length(dFdx(UV)), length(dFdy(UV))) * float(textureSize(brush_atlas, 0).x);
		float coarse = smoothstep(1., 5., footprint);
		float cutoff = .38 + coarse * (species == 3 ? .155 : .13);
		// At 8 texels per tile the last mip starts erasing pine and willow tips.
		if (species == 0 || species == 2) {
			cutoff -= smoothstep(16., 32., footprint) * (species == 0 ? .04 : .03);
		}
		if (dab.r < cutoff) discard;
		float value = .31 * sky + .65 * dab.g / dab.r + .08;
		// Let adjacent curtains read as broad groups under the same branch.
		if (species == 2) {
			value += .104 * sin(dot(rest, vec3(3.65, .53, 2.3))) - .054;
		}
		ALBEDO = pigment(value) * (.84 + .4 * COLOR.g);
		NORMAL = normalize(mix(sky_normal, NORMAL * (FRONT_FACING ? 1. : -1.), .19));
	} else {
		ALBEDO = bark(rest, COLOR.rgb, sky);
	}
}
