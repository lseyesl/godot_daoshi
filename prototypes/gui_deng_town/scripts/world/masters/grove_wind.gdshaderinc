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

// Preserve brush coverage across mip levels for both collections.
vec2 brush_sample(vec2 uv) {
	vec2 dab = texture(brush_atlas, uv).rg;
	// Compensate for areas that fill in as thin ink strokes mip down.
	float footprint = max(length(dFdx(uv)), length(dFdy(uv))) * float(textureSize(brush_atlas, 0).x);
	float coarse = smoothstep(1., 5., footprint);
	float cutoff = .38 + coarse * (species == 3 ? .155 : .13);
	// At 8 texels per tile the last mip starts erasing pine and willow tips.
	if (species == 0 || species == 2) {
		cutoff -= smoothstep(16., 32., footprint) * (species == 0 ? .04 : .03);
	}
	if (dab.r < cutoff) discard;
	return dab;
}
